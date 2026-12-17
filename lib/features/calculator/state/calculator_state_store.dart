import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/settings/settings.dart';

import 'package:damage_engine/json_decoding.dart';

import '../../builds/model/build.dart';

final calculatorStateStoreProvider = Provider<CalculatorStateStore>(
  (ref) => CalculatorStateStore(ref.watch(sharedPreferencesProvider)),
);

/// A saved document of another version than this app reads, e.g. one a newer version wrote.
final class UnsupportedStateVersionError implements Exception {
  const UnsupportedStateVersionError(this.version);

  final int version;

  @override
  String toString() => 'UnsupportedStateVersionError(version: $version)';
}

/// SharedPreferences reported that it could not write the builds.
final class StateNotSavedError implements Exception {
  const StateNotSavedError();

  @override
  String toString() => 'StateNotSavedError: SharedPreferences did not write ${CalculatorStateStore.key}';
}

/// Keeps the builds as the JSON of a `BuildsDocument`, the same keys as on iOS.
final class CalculatorStateStore {
  CalculatorStateStore(this._preferences);

  static const key = 'calculatorBuilds.v2';

  /// A document that could not be read is copied here before `load()` throws, so saving the
  /// reset state can't destroy builds that, for example, a newer app version wrote.
  static const unreadableKey = 'calculatorBuilds.v2.unreadable';

  final SharedPreferences _preferences;

  /// `null` when nothing was saved yet. Throws when the saved document can't be read.
  BuildsDocument? load() {
    final text = _preferences.getString(key);
    if (text == null) return null;
    try {
      final json = decodeJsonText(text);
      final version = JsonObject(json).decode('version', decodeInt);
      if (version != BuildsDocument.currentVersion) throw UnsupportedStateVersionError(version);
      return BuildsDocument.fromJson(json);
    } on Object {
      // Not awaited, so loading stays synchronous: the copy is requested before the reset state
      // can be saved over the original, and SharedPreferences writes in request order.
      unawaited(_keepUnreadable(text));
      rethrow;
    }
  }

  Future<void> save(BuildsDocument document) async {
    final saved = await _preferences.setString(key, jsonEncode(document.toJson()));
    if (!saved) throw const StateNotSavedError();
  }

  Future<void> _keepUnreadable(String text) async {
    try {
      final saved = await _preferences.setString(unreadableKey, text);
      if (!saved) {
        developer.log('Keeping the unreadable builds under $unreadableKey failed', name: 'calculator', level: 1000);
      }
    } on Object catch (error, stackTrace) {
      developer.log(
        'Keeping the unreadable builds under $unreadableKey failed',
        name: 'calculator',
        error: error,
        stackTrace: stackTrace,
        level: 1000,
      );
    }
  }
}
