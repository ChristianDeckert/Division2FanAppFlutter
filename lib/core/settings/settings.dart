import 'dart:developer' as developer;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Overridden in bootstrap with the instance loaded before the first frame.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw StateError('sharedPreferencesProvider must be overridden in bootstrap'),
);

/// Preference keys, the same names as on iOS.
abstract final class SettingsKey {
  static const recentVideo = 'recentVideo';
  static const soundtrackEnabled = 'soundtrackEnabled';
  static const videoEnabled = 'videoEnabled';
}

/// An on/off setting that is on until the player turns it off.
class BoolSetting extends Notifier<bool> {
  BoolSetting(this.key);

  final String key;

  @override
  bool build() => ref.read(sharedPreferencesProvider).getBool(key) ?? true;

  /// Shows [value] at once; if it can't be saved, logs the failure and turns the switch back, so
  /// the screen never shows a setting that the next launch would forget.
  Future<void> set(bool value) async {
    final previous = state;
    state = value;
    try {
      if (await ref.read(sharedPreferencesProvider).setBool(key, value)) return;
      developer.log('Saving the setting $key failed', name: 'settings', level: 1000);
    } on Object catch (error, stackTrace) {
      developer.log('Saving the setting $key failed', name: 'settings', error: error, stackTrace: stackTrace, level: 1000);
    }
    if (ref.mounted) state = previous;
  }
}

final soundtrackEnabledProvider =
    NotifierProvider<BoolSetting, bool>(() => BoolSetting(SettingsKey.soundtrackEnabled));

final videoEnabledProvider = NotifierProvider<BoolSetting, bool>(() => BoolSetting(SettingsKey.videoEnabled));
