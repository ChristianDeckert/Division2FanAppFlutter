import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/l10n/l10n.dart';
import '../../core/settings/settings.dart';
import '../../features/media/audio_service.dart';
import '../../features/builds/build_link_listener.dart';
import '../../features/calculator/state/calculator_store.dart';
import '../../features/media/background_video.dart';
import '../launch_reveal.dart';

/// `--dart-define=SKIP_LAUNCH_REVEAL=true` for screenshots and UI tests.
const _skipLaunchReveal = bool.fromEnvironment('SKIP_LAUNCH_REVEAL');

/// The three tabs over the shared background video. Owns the media lifecycle: the video rotates
/// per launch, pauses in the background, with animations off or when switched off.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({required this.shell, super.key});

  final StatefulNavigationShell shell;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  late final AppLifecycleListener _lifecycle;
  bool _isResumed = true;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onStateChange: (state) {
        _isResumed = state == AppLifecycleState.resumed;
        _updatePlayback();
        if (!_isResumed) ref.read(calculatorStoreProvider.notifier).saveNow();
      },
      // Hidden, not merely inactive: the notification shade shouldn't stop the music.
      onHide: () => unawaited(ref.read(audioServiceProvider).pauseForBackground()),
      onShow: () => ref.read(audioServiceProvider).resumeFromBackground(),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) {
      _updatePlayback();
      return;
    }
    _started = true;
    _startVideo();
    _startSoundtrack();
    _startReveal();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _startVideo() {
    final prefs = ref.read(sharedPreferencesProvider);
    final next = BackgroundVideo.next(after: prefs.getString(SettingsKey.recentVideo));
    unawaited(_rememberVideo(prefs, next));
    unawaited(ref.read(backgroundVideoProvider).load(next));
    _updatePlayback();
  }

  /// A lost write only means the next launch may repeat this video; logged, nothing to show.
  Future<void> _rememberVideo(SharedPreferences prefs, BackgroundVideo video) async {
    try {
      if (await prefs.setString(SettingsKey.recentVideo, video.rawValue)) return;
      developer.log('Saving the recent video failed', name: 'video', level: 1000);
    } on Object catch (error) {
      developer.log('Saving the recent video failed: $error', name: 'video', level: 1000);
    }
  }

  void _updatePlayback() {
    final video = ref.read(backgroundVideoProvider);
    final animationsOff = MediaQuery.disableAnimationsOf(context);
    if (ref.read(videoEnabledProvider) && !animationsOff && _isResumed) {
      unawaited(video.play());
    } else {
      unawaited(video.pause());
    }
  }

  void _startSoundtrack() {
    final audio = ref.read(audioServiceProvider);
    if (!ref.read(soundtrackEnabledProvider) || audio.isPlaying(SoundEffect.soundtrack)) return;
    unawaited(audio.play(SoundEffect.soundtrack));
  }

  /// The showcase only makes sense with a moving video; TalkBack users get the content at once.
  /// Runs after the first frame: changing a provider while the tree builds is an error.
  void _startReveal() {
    final reveal = ref.read(launchRevealProvider.notifier);
    final skip = _skipLaunchReveal ||
        !ref.read(videoEnabledProvider) ||
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (skip) {
        reveal.reveal();
      } else {
        reveal.start();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(videoEnabledProvider, (_, _) => _updatePlayback());
    final l10n = context.l10n;
    final revealed = ref.watch(launchRevealProvider);
    return BuildLinkListener(
      onImported: () => widget.shell.goBranch(0),
      child: Stack(
        fit: StackFit.expand,
        children: [
          VideoBackdrop(isEnabled: ref.watch(videoEnabledProvider), isShowcasing: !revealed),
          Scaffold(
            backgroundColor: Colors.transparent,
            body: widget.shell,
            bottomNavigationBar: NavigationBar(
              selectedIndex: widget.shell.currentIndex,
              onDestinationSelected: (index) =>
                  widget.shell.goBranch(index, initialLocation: index == widget.shell.currentIndex),
              destinations: [
                NavigationDestination(icon: const Icon(Icons.gps_fixed), label: l10n.calculator),
                NavigationDestination(icon: const Icon(Icons.map_outlined), label: l10n.map),
                NavigationDestination(icon: const Icon(Icons.info_outline), label: l10n.intel),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
