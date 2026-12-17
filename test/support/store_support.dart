import 'dart:convert';
import 'dart:io';

import 'package:damage_engine/damage_engine.dart';
import 'package:damage_engine/json_decoding.dart';
import 'package:dps_calculator/app/game_data.dart';
import 'package:dps_calculator/core/settings/settings.dart';
import 'package:dps_calculator/features/builds/model/build.dart';
import 'package:dps_calculator/features/calculator/state/calculator_state_store.dart';
import 'package:dps_calculator/features/calculator/state/calculator_store.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The catalogs the app bundles. `flutter test` runs in the package root, so the asset files are
/// read directly instead of through `rootBundle`.
final GameData gameData = GameData(
  modifiers: ModifierCatalog.fromJsonString(File('assets/data/modifiers.json').readAsStringSync()),
  weapons: WeaponCatalog.fromJsonString(File('assets/data/weapons.json').readAsStringSync()),
);

ModifierCatalog get catalog => gameData.modifiers;

WeaponCatalog get weapons => gameData.weapons;

/// Swift's `try #require(value)`: fails the test when `value` is `null`.
T require<T extends Object>(T? value, [String? reason]) {
  expect(value, isNotNull, reason: reason);
  return value!;
}

ModifierDefinition modifier(String id) => require(catalog.definition(id: id), 'modifier $id');

Weapon gun(String name, WeaponClass weaponClass) =>
    require(weapons.weapon(named: name, of: weaponClass), 'gun $name');

/// Empty preferences holding only `values`, like a new `UserDefaults` suite. Replaces the
/// preferences of any earlier call.
Future<SharedPreferences> makePreferences([Map<String, Object> values = const {}]) async {
  SharedPreferences.setMockInitialValues(values);
  return SharedPreferences.getInstance();
}

/// Preferences with `document` saved, like `InMemoryCalculatorStateStore(document:)`.
Future<SharedPreferences> preferencesWithDocument(BuildsDocument document) =>
    makePreferences({CalculatorStateStore.key: jsonEncode(document.toJson())});

/// `build` saved in slot A, or nothing saved when it is `null`, like
/// `InMemoryCalculatorStateStore(buildA:)`.
Future<SharedPreferences> preferencesWithBuildA(Build? build) => build == null
    ? makePreferences()
    : preferencesWithDocument(
        BuildsDocument(builds: {BuildSlot.a: build}, selectedSlot: BuildSlot.a, selectedTarget: Target.mixed),
      );

/// The single state iOS builds 11 and 12 saved under `calculatorState.v1`, as the v2 document iOS
/// migrates it into: build A, with the state's `input`, `selections` and `options` JSON kept
/// verbatim. The Android app never wrote a v1 state, so it only reads the v2 key.
String documentFromBuild12State(String v1State) {
  final state = decodeJsonText(v1State);
  expect(state['version'], 1);
  return jsonEncode({
    'version': BuildsDocument.currentVersion,
    'builds': {
      'A': {'input': state['input'], 'selections': state['selections'], 'options': state['options']},
    },
    'selectedSlot': 'A',
    'selectedTarget': state['selectedTarget'],
  });
}

/// The document saved in `preferences`, or `null` when there is none.
BuildsDocument? savedDocument(SharedPreferences preferences) {
  final text = preferences.getString(CalculatorStateStore.key);
  return text == null ? null : BuildsDocument.fromJson(decodeJsonText(text));
}

/// Swift's `CalculatorStore(catalog:weapons:stateStore:)` on top of `preferences`. The container
/// is disposed when the test ends.
CalculatorTestStore makeStore(SharedPreferences preferences) => CalculatorTestStore(
  ProviderContainer.test(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(preferences),
      gameDataProvider.overrideWithValue(gameData),
    ],
  ),
);

/// Waits for the writes still under way and reads `preferences` back from storage, as the next
/// launch would, then starts a new store on them.
Future<CalculatorTestStore> relaunch(SharedPreferences preferences) async {
  await persisted(preferences);
  return makeStore(preferences);
}

/// Waits for the writes still under way and reloads `preferences` from storage, so what a test
/// reads afterwards was really written.
Future<void> persisted(SharedPreferences preferences) async {
  await pumpEventQueue();
  await preferences.reload();
}

/// The calculator store of one container: `notifier` changes it, `state` is what it shows.
final class CalculatorTestStore {
  CalculatorTestStore(this.container);

  final ProviderContainer container;

  CalculatorStore get notifier => container.read(calculatorStoreProvider.notifier);

  CalculatorState get state => container.read(calculatorStoreProvider);

  /// Swift's `store.input.<field> = value`.
  void setInput(InputField field, double value) => notifier.setInputField(field, value);

  /// Swift's `store.options.overdrive = overdrive`.
  void setOverdrive(OverdriveEvent overdrive) => notifier.setOptions(state.options.copyWith(overdrive: overdrive));
}
