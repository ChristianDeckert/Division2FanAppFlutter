import 'package:damage_engine/damage_engine.dart';
import 'package:dps_calculator/features/builds/model/build.dart';
import 'package:dps_calculator/features/calculator/state/calculator_state_store.dart';
import 'package:dps_calculator/features/calculator/state/calculator_store.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/store_support.dart';

/// The v1 state of builds 11 and 12: no accuracy, gun or overdrive event yet.
const build12State = '''
{"version":1,"input":{"weaponClass":"lightMachineGun","weaponDamage":70000,"rpm":700,"magazineSize":100,
"reloadSeconds":3.85,"critChance":25,"critDamage":60,"headshotDamage":65,"damageToArmor":6,
"damageToHealth":0,"damageToTargetOutOfCover":22,"weaponDamageBonusOnCard":0,"totalWeaponDamage":0,
"amplifiedDamage":0,"headshotRate":10,"armorShare":60,"outOfCoverShare":70},
"selections":[{"modifierID":"glass-cannon","variantID":"perfect","stacks":1}],
"options":{"redlineOverdrive":false,"totalWeaponDamageIsSeparateMultiplier":false},
"selectedTarget":"healthOutOfCover"}''';

/// The iOS key of that state. The Android app never reads it.
const legacyKey = 'calculatorState.v1';

void main() {
  group('Build slots', () {
    test('emptySlotsShowTheExampleBuildUntilSomethingChanges', () async {
      final store = makeStore(await makePreferences());
      expect(BuildSlot.values.every(store.state.isEmpty), isTrue);
      store.setInput(InputField.critChance, 42);
      expect(store.state.isEmpty(BuildSlot.a), isFalse);

      store.notifier.selectBuild(BuildSlot.b);
      expect(store.state.selectedSlot, BuildSlot.b);
      expect(store.state.input, DamageInput.example);
      expect(store.state.isEmpty(BuildSlot.b), isTrue, reason: 'looking at a slot does not fill it');
      store.notifier.selectBuild(BuildSlot.a);
      expect(store.state.input.critChance, 42);
      expect(store.state.isEmpty(BuildSlot.b), isTrue);
    });

    test('eachSlotKeepsItsOwnInputsModifiersAndOptions', () async {
      final store = makeStore(await makePreferences());
      store.setInput(InputField.critChance, 42);
      store.notifier.setActive(true, modifier('glass-cannon'));
      store.notifier.selectBuild(BuildSlot.c);
      store.setInput(InputField.weaponDamage, 90000);
      store.setOverdrive(OverdriveEvent.deadeye);

      store.notifier.selectBuild(BuildSlot.a);
      expect(store.state.input.critChance, 42);
      expect(store.state.input.weaponDamage, DamageInput.example.weaponDamage);
      expect(store.state.selections.map((selection) => selection.modifierID), ['glass-cannon']);
      expect(store.state.options.overdrive, OverdriveEvent.none);

      store.notifier.selectBuild(BuildSlot.c);
      expect(store.state.input.weaponDamage, 90000);
      expect(store.state.selections, isEmpty);
      expect(store.state.options.overdrive, OverdriveEvent.deadeye);
    });

    test('theTargetStaysWhenSwitchingBuilds', () async {
      final store = makeStore(await makePreferences());
      store.notifier.setSelectedTarget(Target.armorInCover);
      store.notifier.selectBuild(BuildSlot.d);
      expect(store.state.selectedTarget, Target.armorInCover);
    });

    test('switchingBuildsClearsTheSlotReplacementBanner', () async {
      final store = makeStore(await makePreferences());
      store.notifier.setActive(true, modifier('glass-cannon'));
      store.notifier.setActive(true, modifier('spotter'));
      expect(store.state.slotReplacements, isNotEmpty);
      store.notifier.selectBuild(BuildSlot.b);
      expect(store.state.slotReplacements, isEmpty);
    });

    test('renameTrimsAndAnEmptyNameClearsIt', () async {
      final store = makeStore(await makePreferences());
      store.notifier.rename(BuildSlot.a, to: '  Striker AR ');
      expect(store.state.currentBuild.name, 'Striker AR');
      expect(store.state.isEmpty(BuildSlot.a), isFalse, reason: 'naming an empty slot keeps it');
      store.notifier.rename(BuildSlot.a, to: ' ');
      expect(store.state.currentBuild.name, isNull);

      store.notifier.rename(BuildSlot.c, to: 'Later');
      expect(store.state.buildIn(BuildSlot.c).name, 'Later');
      expect(store.state.buildIn(BuildSlot.c).input, DamageInput.example);
      expect(store.state.selectedSlot, BuildSlot.a);
    });

    test('duplicateCopiesTheBuildAndSwitchesToTheCopy', () async {
      final store = makeStore(await makePreferences());
      store.notifier.rename(BuildSlot.a, to: 'Base');
      store.setInput(InputField.critChance, 55);
      store.notifier.setActive(true, modifier('vigilance'));
      store.notifier.duplicate(BuildSlot.a, into: BuildSlot.c);
      expect(store.state.selectedSlot, BuildSlot.c);
      expect(store.state.currentBuild, store.state.buildIn(BuildSlot.a));
      expect(store.state.currentBuild.name, 'Base');

      store.setInput(InputField.critChance, 10);
      expect(store.state.buildIn(BuildSlot.a).input.critChance, 55, reason: 'the copy is independent');
    });

    test('duplicateIntoTheSelectedSlotLoadsTheCopy', () async {
      final store = makeStore(await makePreferences());
      store.notifier.selectBuild(BuildSlot.b);
      store.setInput(InputField.rpm, 900);
      store.notifier.selectBuild(BuildSlot.a);
      store.notifier.duplicate(BuildSlot.b, into: BuildSlot.a);
      expect(store.state.selectedSlot, BuildSlot.a);
      expect(store.state.input.rpm, 900);
    });

    test('resetEmptiesTheSlot', () async {
      final store = makeStore(await makePreferences());
      store.notifier.rename(BuildSlot.a, to: 'Gone');
      store.setInput(InputField.critChance, 42);
      store.notifier.setActive(true, modifier('glass-cannon'));
      store.notifier.selectBuild(BuildSlot.b);
      store.setInput(InputField.rpm, 900);

      store.notifier.resetBuild(BuildSlot.a);
      expect(store.state.isEmpty(BuildSlot.a), isTrue);
      expect(store.state.selectedSlot, BuildSlot.b);
      expect(store.state.input.rpm, 900, reason: 'resetting another slot leaves the current build alone');

      store.notifier.resetBuild(BuildSlot.b);
      expect(store.state.isEmpty(BuildSlot.b), isTrue);
      expect(store.state.currentBuild, Build.example);
    });

    test('toolbarResetEmptiesTheCurrentBuildAndResetsTheTarget', () async {
      final store = makeStore(await makePreferences());
      store.setInput(InputField.critChance, 42);
      store.notifier.setSelectedTarget(Target.healthOutOfCover);
      store.notifier.selectBuild(BuildSlot.b);
      store.setInput(InputField.rpm, 900);
      store.notifier.reset();
      expect(store.state.isEmpty(BuildSlot.b), isTrue);
      expect(store.state.input, DamageInput.example);
      expect(store.state.selectedTarget, Target.mixed);
      expect(store.state.isEmpty(BuildSlot.a), isFalse);
    });

    test('importReplacesTheSlotAndSelectsIt', () async {
      final store = makeStore(await makePreferences());
      store.notifier.selectBuild(BuildSlot.b);
      store.setInput(InputField.rpm, 900);
      store.notifier.selectBuild(BuildSlot.a);
      final imported = Build.example.copyWith(
        name: () => 'Imported',
        input: Build.example.input.copyWith(critChance: 12),
      );
      store.notifier.importBuild(imported, into: BuildSlot.b);
      expect(store.state.selectedSlot, BuildSlot.b);
      expect(store.state.currentBuild, imported);
      expect(store.state.firstEmptySlot, BuildSlot.a);
    });

    test('compareListsTheCurrentAndEveryFilledBuild', () async {
      final store = makeStore(await makePreferences());
      store.notifier.selectBuild(BuildSlot.c);
      store.notifier.setActive(true, modifier('glass-cannon'));
      store.notifier.selectBuild(BuildSlot.b);

      final summaries = store.state.buildSummaries();
      expect(
        summaries.map((summary) => summary.slot),
        [BuildSlot.b, BuildSlot.c],
        reason: 'B is current, C holds a build, A and D are empty',
      );
      final current = require(summaries[0].report)[Target.mixed];
      final withGlassCannon = require(summaries[1].report)[Target.mixed];
      // Glass Cannon amplifies every hit by 25 %, so every value of C is 1.25 times B's.
      expect((withGlassCannon.sustainedDPS / current.sustainedDPS - 1.25).abs(), lessThan(1e-12));
      expect((withGlassCannon.burstDPS / current.burstDPS - 1.25).abs(), lessThan(1e-12));
      expect((withGlassCannon.averageHit / current.averageHit - 1.25).abs(), lessThan(1e-12));
    });

    test('compareShowsInvalidBuildsWithoutNumbers', () async {
      final store = makeStore(await makePreferences());
      store.notifier.selectBuild(BuildSlot.b);
      store.setInput(InputField.weaponDamage, 0);
      store.notifier.selectBuild(BuildSlot.a);
      final invalid = store.state.buildSummaries().where((summary) => summary.slot == BuildSlot.b).firstOrNull;
      expect(invalid, isNotNull);
      expect(invalid?.report, isNull);
    });

    test('savesAndRestoresAllSlotsThroughUserDefaults', () async {
      final preferences = await makePreferences();

      final first = makeStore(preferences);
      first.notifier.rename(BuildSlot.a, to: 'Rifle');
      first.notifier.applyPreset(WeaponClass.rifle);
      first.notifier.selectBuild(BuildSlot.d);
      first.notifier.setActive(true, modifier('vigilance'));
      first.notifier.setSelectedTarget(Target.healthInCover);
      first.notifier.saveNow();

      final second = await relaunch(preferences);
      expect(second.state.restoreNotice, isNull);
      expect(second.state.selectedSlot, BuildSlot.d);
      expect(second.state.selectedTarget, Target.healthInCover);
      expect(second.state.selections.map((selection) => selection.modifierID), ['vigilance']);
      expect(second.state.buildIn(BuildSlot.a).name, 'Rifle');
      expect(second.state.buildIn(BuildSlot.a).input.weaponClass, WeaponClass.rifle);
      expect(second.state.isEmpty(BuildSlot.b) && second.state.isEmpty(BuildSlot.c), isTrue);
    });

    // Android has no v1 key to migrate: the state's input, selections and options are read from
    // the v2 document iOS migrates them into. iOS's check that the v1 key stays is iOS-only.
    test('migratesTheBuild12StateIntoSlotA', () async {
      final preferences = await makePreferences({CalculatorStateStore.key: documentFromBuild12State(build12State)});

      final store = makeStore(preferences);
      expect(store.state.restoreNotice, isNull);
      expect(store.state.selectedSlot, BuildSlot.a);
      expect(store.state.selectedTarget, Target.healthOutOfCover);
      expect(store.state.input.weaponClass, WeaponClass.lightMachineGun);
      expect(store.state.input.damageToTargetOutOfCover, 22);
      expect(store.state.input.accuracy, 100);
      expect(
        store.state.options,
        const ModelOptions(overdrive: OverdriveEvent.none, totalWeaponDamageIsSeparateMultiplier: false),
      );
      expect(store.state.selections, const [
        ModifierSelection(modifierID: 'glass-cannon', variantID: 'perfect', stacks: 1),
      ]);
      expect(store.state.currentBuild.name, isNull);
      expect([BuildSlot.b, BuildSlot.c, BuildSlot.d].every(store.state.isEmpty), isTrue);

      store.notifier.saveNow();
      await persisted(preferences);
      final document = require(savedDocument(preferences));
      expect(document.version, 2);
      expect(document.builds[BuildSlot.a], store.state.currentBuild);

      store.setInput(InputField.critChance, 40);
      store.notifier.saveNow();
      final relaunched = await relaunch(preferences);
      expect(relaunched.state.input.critChance, 40, reason: 'the saved v2 document is read back');
    });

    test('corruptV2DocumentIsReportedAndNotReplacedByTheV1State', () async {
      final preferences = await makePreferences({legacyKey: build12State, CalculatorStateStore.key: 'not json'});

      final store = makeStore(preferences);
      expect(store.state.restoreNotice?.stateWasReset, isTrue);
      expect(store.state.input, DamageInput.example);
    });

    test('unknownDocumentVersionIsReported', () async {
      final preferences = await makePreferences({CalculatorStateStore.key: '{"version":3,"slots":[]}'});

      expect(() => CalculatorStateStore(preferences).load(), throwsA(isA<UnsupportedStateVersionError>()));
      expect(makeStore(preferences).state.restoreNotice?.stateWasReset, isTrue);
    });

    test('unreadableDocumentIsKeptWhenTheResetStateIsSaved', () async {
      const newer = '{"version":3,"slots":[]}';
      final preferences = await makePreferences({CalculatorStateStore.key: newer});

      final store = makeStore(preferences);
      store.notifier.rename(BuildSlot.a, to: 'After reset');
      store.notifier.saveNow();

      await persisted(preferences);
      expect(preferences.getString(CalculatorStateStore.key), isNot(newer));
      expect(preferences.getString(CalculatorStateStore.unreadableKey), newer);
    });

    test('everySavedBuildIsCleanedUpOnLaunch', () async {
      final withUnknownModifier = Build.example.copyWith(
        selections: const [ModifierSelection(modifierID: 'removed-talent', variantID: 'normal', stacks: 1)],
      );
      final withUnknownGun = Build.example.copyWith(
        input: Build.example.input.copyWith(weaponName: () => 'Prototype Gun'),
      );
      final preferences = await preferencesWithDocument(
        BuildsDocument(
          builds: {BuildSlot.b: withUnknownModifier, BuildSlot.d: withUnknownGun},
          selectedSlot: BuildSlot.a,
          selectedTarget: Target.mixed,
        ),
      );

      final store = makeStore(preferences);
      expect(
        store.state.restoreNotice,
        const RestoreNotice(droppedModifierCount: 1, unknownWeaponNames: ['Prototype Gun']),
      );
      expect(store.state.buildIn(BuildSlot.b).selections, isEmpty);
      expect(store.state.buildIn(BuildSlot.d).input.weaponName, isNull);
      await persisted(preferences);
      expect(
        savedDocument(preferences)?.builds[BuildSlot.b]?.selections.isEmpty,
        isTrue,
        reason: 'the cleaned builds are saved',
      );
      expect(store.state.isEmpty(BuildSlot.a), isTrue);
    });
  });
}
