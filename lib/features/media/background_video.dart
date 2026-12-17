import 'dart:developer' as developer;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import '../../core/theme/hud_theme.dart';

enum BackgroundVideo {
  darkzoneEast('division2-dz-east'),
  streets('division2-streets'),
  night('division2-night');

  const BackgroundVideo(this.rawValue);

  final String rawValue;

  String get asset => 'assets/media/$rawValue.mp4';

  /// The same order as on iOS: the stored value is the raw name of the last video played.
  static BackgroundVideo next({required String? after}) {
    final recent = BackgroundVideo.values.where((video) => video.rawValue == after).firstOrNull;
    return switch (recent) {
      BackgroundVideo.darkzoneEast => BackgroundVideo.streets,
      BackgroundVideo.streets => BackgroundVideo.night,
      BackgroundVideo.night || null => BackgroundVideo.darkzoneEast,
    };
  }
}

/// Plays one looping, muted gameplay video behind every screen.
class BackgroundVideoController {
  final ValueNotifier<VideoPlayerController?> player = ValueNotifier(null);
  BackgroundVideo? _current;
  bool _wantsPlayback = false;

  Future<void> load(BackgroundVideo video) async {
    if (_current == video) return;
    _current = video;
    // Muted and mixing, so the video never takes the audio focus from the player's music.
    final controller = VideoPlayerController.asset(
      video.asset,
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
    );
    try {
      await controller.initialize();
      await controller.setLooping(true);
      await controller.setVolume(0);
    } on Object catch (error) {
      developer.log('Background video ${video.rawValue} failed to load: $error', name: 'video', level: 1000);
      await controller.dispose();
      return;
    }
    final previous = player.value;
    player.value = controller;
    await previous?.dispose();
    if (_wantsPlayback) await _apply(controller.play, 'play');
  }

  Future<void> play() async {
    _wantsPlayback = true;
    final controller = player.value;
    if (controller != null) await _apply(controller.play, 'play');
  }

  Future<void> pause() async {
    _wantsPlayback = false;
    final controller = player.value;
    if (controller != null) await _apply(controller.pause, 'pause');
  }

  Future<void> _apply(Future<void> Function() action, String name) async {
    try {
      await action();
    } on Object catch (error) {
      developer.log('Background video $name failed: $error', name: 'video', level: 1000);
    }
  }

  Future<void> dispose() async {
    await player.value?.dispose();
    player.dispose();
  }
}

final backgroundVideoProvider = Provider<BackgroundVideoController>((ref) {
  final controller = BackgroundVideoController();
  ref.onDispose(controller.dispose);
  return controller;
});

/// Full-screen video behind everything, dimmed so it reads as atmosphere. Text never sits
/// directly on it; panels and chips carry their own backgrounds.
class VideoBackdrop extends ConsumerWidget {
  const VideoBackdrop({required this.isEnabled, this.isShowcasing = false, super.key});

  final bool isEnabled;

  /// Lighter dimming while nothing is drawn on top (the cold-start showcase).
  final bool isShowcasing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.watch(backgroundVideoProvider);
    final fade = isShowcasing ? 0.4 : 1.0;
    return ExcludeSemantics(
      child: Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: Colors.black),
          if (isEnabled)
            ValueListenableBuilder<VideoPlayerController?>(
              valueListenable: controller.player,
              builder: (context, player, _) {
                if (player == null || !player.value.isInitialized) return const SizedBox.shrink();
                return FittedBox(
                  fit: BoxFit.cover,
                  clipBehavior: Clip.hardEdge,
                  child: SizedBox(
                    width: player.value.size.width,
                    height: player.value.size.height,
                    child: VideoPlayer(player),
                  ),
                );
              },
            ),
          AnimatedContainer(
            duration: const Duration(milliseconds: 800),
            color: Colors.black.withValues(alpha: isShowcasing ? Hud.showcaseDimming : Hud.videoDimming),
          ),
          AnimatedOpacity(
            duration: const Duration(milliseconds: 800),
            opacity: fade,
            child: const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x1A000000), Color(0x59000000), Color(0xBF000000)],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
