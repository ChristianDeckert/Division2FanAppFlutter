import 'dart:developer' as developer;

import 'package:audio_session/audio_session.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

enum SoundEffect {
  soundtrack('precinct-siege-sample', 0.2),
  lootDrop('loot-drop-epic', 0.15);

  const SoundEffect(this.rawValue, this.volume);

  final String rawValue;
  final double volume;

  String get asset => 'assets/media/$rawValue.mp3';
}

/// The soundtrack and the loot sound. Like the iOS ambient category, they mix with whatever the
/// player is listening to: the players never request the audio focus.
class AudioService {
  final Map<SoundEffect, AudioPlayer> _players = {};
  final Set<SoundEffect> _pausedInBackground = {};
  bool _sessionConfigured = false;

  Future<void> _configureSession() async {
    if (_sessionConfigured) return;
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration(
      androidAudioAttributes: AndroidAudioAttributes(
        contentType: AndroidAudioContentType.music,
        usage: AndroidAudioUsage.game,
      ),
    ));
    _sessionConfigured = true;
  }

  bool isPlaying(SoundEffect effect) => _players[effect]?.playing ?? false;

  Future<void> play(SoundEffect effect) async {
    AudioPlayer? player;
    try {
      await _configureSession();
      await stop(effect);
      player = AudioPlayer(handleAudioSessionActivation: false);
      _players[effect] = player;
      await player.setAsset(effect.asset);
      await player.setVolume(effect.volume);
      _start(effect, player);
    } on Object catch (error) {
      developer.log('Playing ${effect.rawValue} failed: $error', name: 'audio', level: 1000);
      // A newer play of the same effect may already own the slot.
      if (player != null && identical(_players[effect], player)) _players.remove(effect);
      await player?.dispose();
    }
  }

  /// play() completes only when playback ends, so it must not hold up the caller.
  void _start(SoundEffect effect, AudioPlayer player) {
    player.play().catchError((Object error) {
      developer.log('Playing ${effect.rawValue} failed: $error', name: 'audio', level: 1000);
    });
  }

  Future<void> stop(SoundEffect effect) async {
    _pausedInBackground.remove(effect);
    await _players.remove(effect)?.dispose();
  }

  /// Android keeps playing in the background; iOS suspends the app. Pause like iOS.
  Future<void> pauseForBackground() async {
    for (final MapEntry(key: effect, value: player) in _players.entries.toList()) {
      if (!player.playing) continue;
      _pausedInBackground.add(effect);
      try {
        await player.pause();
      } on Object catch (error) {
        developer.log('Pausing ${effect.rawValue} failed: $error', name: 'audio', level: 1000);
      }
    }
  }

  void resumeFromBackground() {
    for (final effect in _pausedInBackground) {
      final player = _players[effect];
      if (player != null) _start(effect, player);
    }
    _pausedInBackground.clear();
  }

  Future<void> dispose() async {
    for (final player in _players.values) {
      await player.dispose();
    }
    _players.clear();
    _pausedInBackground.clear();
  }
}

final audioServiceProvider = Provider<AudioService>((ref) {
  final service = AudioService();
  ref.onDispose(service.dispose);
  return service;
});
