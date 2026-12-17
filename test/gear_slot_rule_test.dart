import 'package:damage_engine/damage_engine.dart';
import 'package:dps_calculator/features/calculator/state/calculator_state_store.dart';
import 'package:dps_calculator/features/calculator/state/calculator_store.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/store_support.dart';

void main() {
  group('One modifier per gear slot in the store', () {
    test('secondBackpackTalentSwitchesTheFirstOff', () async {
      final store = makeStore(await makePreferences());
      store.notifier.setActive(true, modifier('vigilance'));
      store.notifier.setActive(true, modifier('glass-cannon'));
      expect(store.state.slotReplacements, isEmpty);
      store.notifier.setActive(true, modifier('composure'));
      expect(store.state.selections.map((selection) => selection.modifierID), ['glass-cannon', 'composure']);
      expect(store.state.slotReplacements, const [SlotReplacement(modifierName: 'Vigilance', slot: GearSlot.backpack)]);
    });

    test('exoticWeaponReplacesTheWeaponTalent', () async {
      final store = makeStore(await makePreferences());
      store.notifier.setActive(true, modifier('optimist'));
      store.notifier.setActive(true, modifier('strega'));
      expect(store.state.selections.map((selection) => selection.modifierID), ['strega']);
      expect(
        store.state.slotReplacements,
        const [SlotReplacement(modifierName: 'Optimist', slot: GearSlot.weaponTalent)],
      );
    });

    test('upgradingAGearSetVariantSwitchesOffChestAndBackpackTalents', () async {
      final store = makeStore(await makePreferences());
      final striker = modifier('strikers-gamble');
      store.notifier.setActive(true, modifier('glass-cannon'));
      store.notifier.setActive(true, modifier('vigilance'));
      store.notifier.setActive(true, striker);
      expect(store.state.slotReplacements, isEmpty);
      store.notifier.setVariant('both', striker);
      expect(store.state.selections.map((selection) => selection.modifierID), ['strikers-gamble']);
      expect(store.state.selectionFor(striker)?.variantID, 'both');
      expect(store.state.slotReplacements, const [
        SlotReplacement(modifierName: 'Glass Cannon', slot: GearSlot.chest),
        SlotReplacement(modifierName: 'Vigilance', slot: GearSlot.backpack),
      ]);
    });

    test('perfectCompanionMovesToTheChest', () async {
      final store = makeStore(await makePreferences());
      final companion = modifier('companion');
      store.notifier.setActive(true, modifier('glass-cannon'));
      store.notifier.setActive(true, companion);
      expect(store.state.selections, hasLength(2));
      store.notifier.setVariant('perfect', companion);
      expect(store.state.selections.map((selection) => selection.modifierID), ['companion']);
      expect(store.state.slotReplacements, const [SlotReplacement(modifierName: 'Glass Cannon', slot: GearSlot.chest)]);
    });

    test('bothPartsOfMementoStayOn', () async {
      final store = makeStore(await makePreferences());
      store.notifier.setActive(true, modifier('memento-trophies'));
      store.notifier.setActive(true, modifier('memento-short-term'));
      expect(store.state.selections, hasLength(2));
      expect(store.state.slotReplacements, isEmpty);
      store.notifier.setActive(true, modifier('sarru'));
      expect(store.state.selections.map((selection) => selection.modifierID), ['sarru']);
      expect(
        store.state.slotReplacements.map((replacement) => replacement.slot),
        [GearSlot.exoticArmor, GearSlot.exoticArmor],
      );
    });

    test('noticeLastsUntilTheNextSwitchOrDismissal', () async {
      final store = makeStore(await makePreferences());
      store.notifier.setActive(true, modifier('vigilance'));
      store.notifier.setActive(true, modifier('composure'));
      expect(store.state.slotReplacements, isNotEmpty);
      store.notifier.setStacks(1, modifier('composure'));
      expect(store.state.slotReplacements, isNotEmpty);
      store.notifier.dismissSlotReplacements();
      expect(store.state.slotReplacements, isEmpty);

      store.notifier.setActive(true, modifier('vigilance'));
      expect(store.state.slotReplacements, isNotEmpty);
      store.notifier.setActive(true, modifier('glass-cannon'));
      expect(store.state.slotReplacements, isEmpty);

      store.notifier.setActive(true, modifier('spotter'));
      store.notifier.clearModifiers();
      expect(store.state.slotReplacements, isEmpty);
    });

    /// Composure (+15 % total weapon damage) replacing Vigilance (+25 %): 1.15 / 1.25 − 1 = −8 %.
    test('dpsGainCountsWhatGetsReplaced', () async {
      final store = makeStore(await makePreferences());
      final composure = modifier('composure');
      store.notifier.setActive(true, modifier('vigilance'));
      expect(store.state.modifiersReplaced(byActivating: composure).map((replaced) => replaced.id), ['vigilance']);
      expect((require(store.state.dpsGain(of: composure)) - (1.15 / 1.25 - 1)).abs(), lessThan(1e-9));
      expect(store.state.modifiersReplaced(byActivating: modifier('glass-cannon')), isEmpty);
    });

    // Android has no v1 key: the state's input, selections and options are read from the v2
    // document iOS migrates them into.
    test('savedBuild12StateWithTwoTalentsPerSlotKeepsTheFirst', () async {
      const saved = '''
{"version":1,"input":{"weaponClass":"assaultRifle","weaponDamage":5000,"rpm":650,"magazineSize":30,
"reloadSeconds":2.17,"critChance":30,"critDamage":80,"headshotDamage":110,"damageToArmor":8,
"damageToHealth":5,"damageToTargetOutOfCover":10,"weaponDamageBonusOnCard":0,"totalWeaponDamage":0,
"amplifiedDamage":0,"headshotRate":0,"armorShare":60,"outOfCoverShare":70},
"selections":[{"modifierID":"vigilance","variantID":"normal","stacks":1},
{"modifierID":"composure","variantID":"normal","stacks":1},
{"modifierID":"removed-talent","variantID":"normal","stacks":1},
{"modifierID":"glass-cannon","variantID":"normal","stacks":1},
{"modifierID":"spotter","variantID":"perfect","stacks":1},
{"modifierID":"optimist","variantID":"normal","stacks":5}],
"options":{"redlineOverdrive":false,"totalWeaponDamageIsSeparateMultiplier":true},
"selectedTarget":"mixed"}''';
      final preferences = await makePreferences({CalculatorStateStore.key: documentFromBuild12State(saved)});

      final store = makeStore(preferences);
      expect(
        store.state.selections.map((selection) => selection.modifierID),
        ['vigilance', 'glass-cannon', 'optimist'],
      );
      expect(store.state.input.weaponName, isNull);
      expect(
        store.state.restoreNotice,
        const RestoreNotice(droppedModifierCount: 1, switchedOffModifiers: ['Composure', 'Spotter']),
      );

      final relaunched = await relaunch(preferences);
      expect(relaunched.state.restoreNotice, isNull, reason: 'the cleaned-up state was saved');
      expect(
        relaunched.state.selections.map((selection) => selection.modifierID),
        ['vigilance', 'glass-cannon', 'optimist'],
      );
    });
  });
}
