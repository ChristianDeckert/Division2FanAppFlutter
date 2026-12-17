import 'package:damage_engine/damage_engine.dart';
import 'package:dps_calculator/app/launch_reveal.dart';
import 'package:dps_calculator/features/builds/model/build.dart';
import 'package:dps_calculator/features/calculator/state/calculator_state_store.dart';
import 'package:dps_calculator/features/calculator/state/calculator_store.dart';
import 'package:dps_calculator/features/media/background_video.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/store_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Video rotation', () {
    test('continuesTheV1Order', () {
      expect(BackgroundVideo.next(after: null), BackgroundVideo.darkzoneEast);
      expect(BackgroundVideo.next(after: 'division2-dz-east'), BackgroundVideo.streets);
      expect(BackgroundVideo.next(after: 'division2-streets'), BackgroundVideo.night);
      expect(BackgroundVideo.next(after: 'division2-night'), BackgroundVideo.darkzoneEast);
    });

    test('allVideosAreBundled', () async {
      final assets = (await AssetManifest.loadFromAssetBundle(rootBundle)).listAssets();
      for (final video in BackgroundVideo.values) {
        expect(assets, contains(video.asset), reason: '${video.rawValue} missing');
      }
    });
  });

  group('Calculator store', () {
    test('startsWithTheExampleBuild', () async {
      final store = makeStore(await makePreferences());
      expect(store.state.input, DamageInput.example);
      expect(store.state.restoreNotice, isNull);
      final report = require(store.state.report);
      expect(report[Target.healthInCover].averageHit, 6510);
    });

    test('invalidInputProducesIssuesInsteadOfNumbers', () async {
      final store = makeStore(await makePreferences());
      store.setInput(InputField.weaponDamage, 0);
      expect(store.state.report, isNull);
      expect(store.state.issues.map((issue) => issue.field), [InputField.weaponDamage]);
    });

    test('glassCannonRaisesEveryTargetByTwentyFivePercent', () async {
      final store = makeStore(await makePreferences());
      final before = require(store.state.report);
      final glassCannon = modifier('glass-cannon');
      store.notifier.setActive(true, glassCannon);
      final after = require(store.state.report);
      for (final target in Target.values) {
        expect((after[target].sustainedDPS / before[target].sustainedDPS - 1.25).abs(), lessThan(1e-9));
      }
      expect((require(store.state.dpsGain(of: glassCannon)) - 0.25).abs(), lessThan(1e-9));
    });

    test('activatingAStackingModifierStartsAtMaxStacks', () async {
      final store = makeStore(await makePreferences());
      final striker = modifier('strikers-gamble');
      store.notifier.setActive(true, striker);
      expect(store.state.selectionFor(striker)?.stacks, 100);
      store.notifier.setVariant('both', striker);
      store.notifier.setStacks(200, striker);
      store.notifier.setVariant('four', striker);
      expect(store.state.selectionFor(striker)?.stacks, 100);
    });

    test('weaponPresetFillsOnlyFireRateMagazineAndReload', () async {
      final store = makeStore(await makePreferences());
      store.notifier.applyPreset(WeaponClass.rifle);
      expect(store.state.input.weaponClass, WeaponClass.rifle);
      expect(store.state.input.rpm, 320);
      expect(store.state.input.magazineSize, 20);
      expect(store.state.input.headshotDamage, DamageInput.example.headshotDamage);
      expect(store.state.input.critDamage, DamageInput.example.critDamage);
    });

    // iOS injects a store whose load() throws; on Android load() throws for a document that is
    // JSON but not a builds document.
    test('unreadableSavedStateIsResetAndReported', () async {
      final store = makeStore(await makePreferences({CalculatorStateStore.key: '{"version":2}'}));
      expect(store.state.input, DamageInput.example);
      expect(store.state.restoreNotice, const RestoreNotice(stateWasReset: true, droppedModifierCount: 0));
    });

    test('unknownSavedModifiersAreDroppedAndReported', () async {
      final build = Build.example.copyWith(
        selections: const [
          ModifierSelection(modifierID: 'glass-cannon', variantID: 'normal', stacks: 1),
          ModifierSelection(modifierID: 'removed-talent', variantID: 'normal', stacks: 1),
        ],
      );
      final store = makeStore(await preferencesWithBuildA(build));
      expect(store.state.selections.map((selection) => selection.modifierID), ['glass-cannon']);
      expect(store.state.restoreNotice, const RestoreNotice(stateWasReset: false, droppedModifierCount: 1));
    });

    test('savesAndRestoresThroughUserDefaults', () async {
      final preferences = await makePreferences();

      final first = makeStore(preferences);
      first.setInput(InputField.critChance, 42);
      first.setInput(InputField.accuracy, 75);
      first.setOverdrive(OverdriveEvent.deadeye);
      first.notifier.setSelectedTarget(Target.armorOutOfCover);
      first.notifier.setActive(true, modifier('vigilance'));
      first.notifier.saveNow();

      final second = await relaunch(preferences);
      expect(second.state.input.critChance, 42);
      expect(second.state.input.accuracy, 75);
      expect(second.state.options.overdrive, OverdriveEvent.deadeye);
      expect(second.state.selectedTarget, Target.armorOutOfCover);
      expect(second.state.selections.map((selection) => selection.modifierID), ['vigilance']);
      expect(second.state.restoreNotice, isNull);
    });

    test('restoresStateSavedByBuild12', () async {
      const saved = '''
{"version":1,"input":{"weaponClass":"rifle","weaponDamage":90000,"rpm":320,"magazineSize":20,
"reloadSeconds":2.45,"critChance":42,"critDamage":120,"headshotDamage":80,"damageToArmor":6,
"damageToHealth":0,"damageToTargetOutOfCover":0,"weaponDamageBonusOnCard":0,"totalWeaponDamage":0,
"amplifiedDamage":0,"headshotRate":30,"armorShare":60,"outOfCoverShare":70},
"selections":[{"modifierID":"vigilance","variantID":"normal","stacks":1}],
"options":{"redlineOverdrive":true,"totalWeaponDamageIsSeparateMultiplier":true},
"selectedTarget":"armorOutOfCover"}''';
      final preferences = await makePreferences({CalculatorStateStore.key: documentFromBuild12State(saved)});

      final store = makeStore(preferences);
      expect(store.state.restoreNotice, isNull);
      expect(store.state.selectedSlot, BuildSlot.a);
      expect(store.state.input.weaponClass, WeaponClass.rifle);
      expect(store.state.input.critChance, 42);
      expect(store.state.input.accuracy, 100);
      expect(store.state.options.overdrive, OverdriveEvent.redline);
      expect(store.state.selectedTarget, Target.armorOutOfCover);
      expect(store.state.selections.map((selection) => selection.modifierID), ['vigilance']);
      expect(require(store.state.report).critChanceCap, 85);
    });

    test('overdriveEventAndAccuracyReachTheReport', () async {
      final store = makeStore(await makePreferences());
      final plain = require(store.state.report);
      store.setOverdrive(OverdriveEvent.vanguard);
      expect(
        (require(store.state.report).effectiveReloadSeconds - plain.effectiveReloadSeconds / 1.5).abs(),
        lessThan(1e-9),
      );
      store.setInput(InputField.accuracy, 50);
      final halved = require(store.state.report)[Target.healthInCover];
      expect(halved.averageHit, plain[Target.healthInCover].averageHit);
      expect((halved.burstDPS - plain[Target.healthInCover].burstDPS / 2).abs(), lessThan(1e-6));
    });

    test('corruptUserDefaultsDataIsReported', () async {
      final store = makeStore(await makePreferences({CalculatorStateStore.key: 'not json'}));
      expect(store.state.restoreNotice?.stateWasReset, isTrue);
    });
  });

  group('Launch reveal', () {
    test('revealsAfterTheShowcase', () {
      fakeAsync((async) {
        final container = ProviderContainer.test();
        container.read(launchRevealProvider.notifier).start(delay: const Duration(milliseconds: 50));
        expect(container.read(launchRevealProvider), isFalse);
        async.elapse(const Duration(milliseconds: 500));
        expect(container.read(launchRevealProvider), isTrue);
      });
    });

    test('tapRevealsImmediately', () {
      fakeAsync((async) {
        final container = ProviderContainer.test();
        container.read(launchRevealProvider.notifier).start(delay: const Duration(seconds: 60));
        container.read(launchRevealProvider.notifier).reveal();
        expect(container.read(launchRevealProvider), isTrue);
        expect(async.pendingTimers, isEmpty);
      });
    });
  });

  group('Modifier selection rules', () {
    test('upgradingAMaxedGearSetKeepsItMaxed', () async {
      final store = makeStore(await makePreferences());
      final striker = modifier('strikers-gamble');
      store.notifier.setActive(true, striker);
      final fourPiece = require(store.state.report)[Target.mixed].sustainedDPS;
      store.notifier.setVariant('chest', striker);
      expect(store.state.selectionFor(striker)?.stacks, 200);
      expect(require(store.state.report)[Target.mixed].sustainedDPS, greaterThan(fourPiece));
    });

    test('partialStacksAreKeptWhenSwitchingVariant', () async {
      final store = makeStore(await makePreferences());
      final optimist = modifier('optimist');
      store.notifier.setActive(true, optimist);
      expect(store.state.selectionFor(optimist)?.stacks, 5);
      store.notifier.setVariant('perfect', optimist);
      expect(store.state.selectionFor(optimist)?.stacks, 5);
    });

    test('modifiersForAnotherWeaponClassAreLeftOut', () async {
      final preferences = await makePreferences();
      final store = makeStore(preferences);
      final probe = makeStore(preferences)..notifier.applyPreset(WeaponClass.submachineGun);
      final plainSMG = require(probe.state.report)[Target.mixed].sustainedDPS;
      final strega = modifier('strega');
      store.notifier.setActive(true, strega);
      store.notifier.applyPreset(WeaponClass.submachineGun);
      expect(store.state.isActive(strega), isTrue);
      expect(store.state.isApplicable(strega), isFalse);
      expect(store.state.dpsGain(of: strega), isNull);
      expect(require(store.state.report)[Target.mixed].sustainedDPS, plainSMG);
      store.notifier.applyPreset(WeaponClass.assaultRifle);
      expect(require(store.state.dpsGain(of: strega)), greaterThan(0));
    });
  });
}
