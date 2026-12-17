import 'dart:math' as math;

import 'package:damage_engine/damage_engine.dart';
import 'package:damage_engine/json_decoding.dart';
import 'package:test/test.dart';

import 'support/test_support.dart';

void main() {
  final catalog = loadModifierCatalog();

  group('Bundled modifier catalog', () {
    test('idsAreUnique', () {
      final ids = catalog.modifiers.map((modifier) => modifier.id).toList();
      expect(ids.toSet().length, ids.length);
      final sourceIDs = catalog.sources.map((source) => source.id).toList();
      expect(sourceIDs.toSet().length, sourceIDs.length);
    });

    for (final modifier in catalog.modifiers) {
      test('entryIsWellFormed(${modifier.id})', () {
        expect(modifier.name, isNotEmpty);
        expect(modifier.summary, isNotEmpty);
        expect(modifier.variants, isNotEmpty);
        expect(
          modifier.variants.map((variant) => variant.id).toSet().length,
          modifier.variants.length,
        );
        expect(modifier.sourceIDs, isNotEmpty);
        for (final sourceID in modifier.sourceIDs) {
          expect(
            catalog.source(id: sourceID),
            isNotNull,
            reason: 'unknown source $sourceID in ${modifier.id}',
          );
        }
        final defaultStacks = modifier.defaultStacks;
        if (defaultStacks != null) {
          expect(
            defaultStacks,
            inInclusiveRange(1, modifier.defaultVariant.maxStacks),
          );
        }
        final ramp = modifier.ramp;
        if (ramp != null) {
          expect(
            ramp.amount,
            greaterThan(0),
            reason: '${modifier.id} ramp gains nothing',
          );
          expect(
            modifier.variants.every((variant) => variant.isStacking),
            isTrue,
            reason: '${modifier.id} ramps a variant without stacks',
          );
        }
        for (final variant in modifier.variants) {
          expect(variant.maxStacks, greaterThanOrEqualTo(1));
          expect(variant.effects, isNotEmpty);
          expect(
            variant.occupies.toSet().length,
            variant.occupies.length,
            reason: '${modifier.id}/${variant.id} repeats a slot',
          );
          if (variant.isStacking) {
            expect(
              modifier.stackLabel,
              isNotNull,
              reason: '${modifier.id} stacks but has no stack label',
            );
          }
          for (final effect in variant.effects) {
            expect(effect.value, greaterThan(0));
            if (!effect.bucket.isPerHit) {
              expect(
                effect.condition,
                HitCondition.always,
                reason:
                    '${modifier.id}: ${effect.bucket.rawValue} cannot be conditional',
              );
            }
          }
        }
      });
    }

    for (final modifier in catalog.modifiers) {
      test('slotsFitTheKind(${modifier.id})', () {
        for (final variant in modifier.variants) {
          final slots = variant.occupies.toSet();
          final label =
              '${modifier.id}/${variant.id}: '
              '${variant.occupies.map((slot) => slot.rawValue).toList()}';
          switch (modifier.kind) {
            case ModifierDefinitionKind.weaponTalent ||
                ModifierDefinitionKind.exoticWeapon:
              expect(slots, {GearSlot.weaponTalent}, reason: label);
            case ModifierDefinitionKind.gearTalent:
              expect(
                slots,
                anyOf(equals({GearSlot.chest}), equals({GearSlot.backpack})),
                reason: label,
              );
            case ModifierDefinitionKind.gearSet
                when modifier.id == 'eclipse-protocol-backpack':
              expect(slots, {GearSlot.backpack}, reason: label);
            case ModifierDefinitionKind.gearSet:
              const expected = <String, Set<GearSlot>>{
                'four': {GearSlot.gearSet},
                'chest': {GearSlot.gearSet, GearSlot.chest},
                'backpack': {GearSlot.gearSet, GearSlot.backpack},
                'both': {GearSlot.gearSet, GearSlot.chest, GearSlot.backpack},
              };
              expect(slots, expected[variant.id], reason: label);
            case ModifierDefinitionKind.exoticGear:
              expect(slots, contains(GearSlot.exoticArmor), reason: label);
              expect(
                {
                  GearSlot.exoticArmor,
                  GearSlot.chest,
                  GearSlot.backpack,
                }.containsAll(slots),
                isTrue,
                reason: label,
              );
            case ModifierDefinitionKind.augment:
              expect(slots, isEmpty, reason: label);
          }
        }
      });
    }

    test('slotValuesOutsideTheFiveSlotsAreRejected', () {
      const variant =
          '{"id":"normal","label":"Normal","effects":[{"bucket":"weaponDamage","value":1}],"maxStacks":1';
      const gloves = '$variant,"occupies":["gloves"]}';
      const missing = '$variant}';
      expect(
        () => ModifierVariant.fromJson(decodeJsonText(gloves)),
        throwsA(isA<DecodingError>()),
      );
      expect(
        () => ModifierVariant.fromJson(decodeJsonText(missing)),
        throwsA(isA<DecodingError>()),
      );
    });

    test('combiningEntriesPointAtEachOtherAndShareTheirSlots', () {
      final combining = catalog.modifiers
          .where((modifier) => modifier.combinesWith != null)
          .toList();
      expect(combining.map((modifier) => modifier.id).toList()..sort(), [
        'memento-short-term',
        'memento-trophies',
      ]);
      for (final modifier in combining) {
        for (final partnerID in modifier.combinesWith ?? const <String>[]) {
          final partner = require(
            catalog.definition(id: partnerID),
            'unknown $partnerID in ${modifier.id}',
          );
          expect(partner.id, isNot(modifier.id));
          expect(
            partner.combines(modifier),
            isTrue,
            reason: '$partnerID does not combine back with ${modifier.id}',
          );
          expect(
            partner.variants.expand((variant) => variant.occupies).toSet(),
            modifier.variants.expand((variant) => variant.occupies).toSet(),
          );
        }
      }
    });

    // Chest or backpack as listed in div2hub/game-data gear_talents.csv (Perfect Companion only
    // exists on the Henri chest).
    test('gearTalentSlotsFollowTheDataset', () {
      const expected = <String, ({GearSlot normal, GearSlot? perfect})>{
        'glass-cannon': (normal: GearSlot.chest, perfect: GearSlot.chest),
        'spotter': (normal: GearSlot.chest, perfect: GearSlot.chest),
        'intimidate': (normal: GearSlot.chest, perfect: GearSlot.chest),
        'focus': (normal: GearSlot.chest, perfect: GearSlot.chest),
        'obliterate': (normal: GearSlot.chest, perfect: GearSlot.chest),
        'spark': (normal: GearSlot.chest, perfect: GearSlot.chest),
        'gunslinger': (normal: GearSlot.chest, perfect: GearSlot.chest),
        'overwatch': (normal: GearSlot.chest, perfect: GearSlot.chest),
        'opportunistic': (
          normal: GearSlot.backpack,
          perfect: GearSlot.backpack,
        ),
        'vigilance': (normal: GearSlot.backpack, perfect: null),
        'composure': (normal: GearSlot.backpack, perfect: GearSlot.backpack),
        'companion': (normal: GearSlot.backpack, perfect: GearSlot.chest),
        'concussion': (normal: GearSlot.backpack, perfect: GearSlot.backpack),
        'wicked': (normal: GearSlot.backpack, perfect: null),
      };
      final gearTalents = catalog.modifiers
          .where(
            (modifier) => modifier.kind == ModifierDefinitionKind.gearTalent,
          )
          .toList();
      expect(
        gearTalents.map((talent) => talent.id).toSet(),
        expected.keys.toSet(),
      );
      for (final talent in gearTalents) {
        final slots = require(expected[talent.id]);
        expect(talent.variant(id: 'normal')?.occupies, [
          slots.normal,
        ], reason: talent.id);
        final perfect = slots.perfect;
        expect(
          talent.variant(id: 'perfect')?.occupies,
          perfect == null ? null : [perfect],
          reason: talent.id,
        );
      }
    });

    // How stacks build up, from the talent text in div2hub/game-data (gear_talents.csv,
    // weapon_talents.csv). Modifiers that stack on kills, skills, distance, cover, status effects
    // or the magazine position have no ramp and apply at their selected stacks.
    test('rampsFollowTheTalentText', () {
      const expected = <String, StackRamp>{
        // "Weapon hits amplify total weapon damage by 0.65%, stacking up to 100 times."
        'strikers-gamble': StackRamp(per: StackRampTrigger.hit, amount: 1),
        // "Weapon hits on pulsed enemies add and refresh a stack" (target assumed pulsed)
        'heartbreaker': StackRamp(per: StackRampTrigger.hit, amount: 1),
        // "Shooting builds stacks to a max of 50."
        'tipping-scales': StackRamp(per: StackRampTrigger.shot, amount: 1),
        // "Critical hits increase total weapon damage by 1% for 10s. Stacks up to 20 times."
        'obliterate': StackRamp(per: StackRampTrigger.crit, amount: 1),
        // "Critical hits add a stack of 3% reload speed bonus."
        'fast-hands': StackRamp(per: StackRampTrigger.crit, amount: 1),
        // "Landing headshots adds a stack of bonus +10% weapon damage"
        'rifleman': StackRamp(per: StackRampTrigger.headshot, amount: 1),
        // "Gain 10% critical hit damage for every 0.5s you are firing."
        'strained': StackRamp(per: StackRampTrigger.firingSecond, amount: 2),
        // "Increases total weapon damage by 5% every second you are aiming"
        'focus': StackRamp(per: StackRampTrigger.second, amount: 1),
        // "While you have bonus armour, gain 3 stacks each second"
        'intimidate': StackRamp(per: StackRampTrigger.second, amount: 3),
        // "Reloading grants +1.2% weapon damage for 10s."
        'pumped-up': StackRamp(per: StackRampTrigger.reload, amount: 1),
        // "Hitting a shot with a Rifle or MMR grants a stack. ... Reloading will grant ... +4% Weapon
        // Damage per stack"
        'breaking-point': StackRamp(
          per: StackRampTrigger.reloadedHit,
          amount: 1,
        ),
        // "Weapon hits build stacks. Upon reaching 50 stacks, ... grant ... a stack of ... +65% Weapon Damage"
        'apex-protocol': StackRamp(per: StackRampTrigger.hit, amount: 1.0 / 50),
      };
      final ramps = uniqueKeysWithValues([
        for (final modifier in catalog.modifiers)
          if (modifier.ramp case final ramp?) (modifier.id, ramp),
      ]);
      expect(ramps, expected);
    });

    test('strikersGambleIsFullAfterOneHundredHits', () {
      final resolution = catalog.resolve(const [
        ModifierSelection(
          modifierID: 'strikers-gamble',
          variantID: 'four',
          stacks: 100,
        ),
      ]);
      final report = DamageEngine.evaluate(
        DamageInput.example,
        modifiers: resolution.active,
      );
      final timeline = DamageEngine.timeline(
        DamageInput.example,
        modifiers: resolution.active,
        target: Target.mixed,
      );
      // Shot 100 is the 11th of the 4th magazine, after three magazines of 30 and three reloads.
      final expected =
          3 * (report.timeToEmptySeconds + report.effectiveReloadSeconds) +
          10 * 60 / report.effectiveRPM;
      final full = require(timeline.stacksFullSeconds);
      expect((full - expected).abs(), lessThan(1e-9));
      expect(
        timeline.rampingModifiers.map((modifier) => modifier.id).toList(),
        ['strikers-gamble'],
      );
    });

    test('breakingPointPaysOutOnTheFirstReload', () {
      final input = DamageInput.example.copyWith(
        weaponClass: WeaponClass.rifle,
      );
      final resolution = catalog.resolve(const [
        ModifierSelection(
          modifierID: 'breaking-point',
          variantID: 'four',
          stacks: 20,
        ),
      ]);
      final report = DamageEngine.evaluate(input, modifiers: resolution.active);
      final plain = DamageEngine.timeline(input, target: Target.mixed);
      final timeline = DamageEngine.timeline(
        input,
        modifiers: resolution.active,
        target: Target.mixed,
      );
      // The first magazine's 30 hits grant all 20 stacks, but the bonus starts with the reload.
      expect(
        (timeline.points[0].damage - plain.points[0].damage).abs(),
        lessThan(1e-9),
      );
      final full = require(timeline.stacksFullSeconds);
      expect(
        (full - (report.timeToEmptySeconds + report.effectiveReloadSeconds))
            .abs(),
        lessThan(1e-9),
      );
    });

    test('resolveReportsUnknownSelections', () {
      const selections = [
        ModifierSelection(
          modifierID: 'glass-cannon',
          variantID: 'perfect',
          stacks: 1,
        ),
        ModifierSelection(
          modifierID: 'no-such-talent',
          variantID: 'normal',
          stacks: 1,
        ),
        ModifierSelection(
          modifierID: 'glass-cannon',
          variantID: 'no-such-variant',
          stacks: 1,
        ),
      ];
      final resolution = catalog.resolve(selections);
      expect(
        resolution.active.map((modifier) => modifier.definition.id).toList(),
        ['glass-cannon'],
      );
      expect(resolution.unknown.length, 2);
    });

    // The engine requires this: at a 50 % chance to refill 2 rounds the magazine never empties.
    test('refillSourcesTogetherStayBelowFiftyPercent', () {
      final maximum = catalog.modifiers
          .map(
            (modifier) => modifier.variants
                .map(
                  (variant) => variant.effects
                      .where(
                        (effect) =>
                            effect.bucket == Bucket.magazineRefillChance,
                      )
                      .map(
                        (effect) => effect.scalesWithStacks
                            ? effect.value * variant.maxStacks.toDouble()
                            : effect.value,
                      )
                      .fold(0.0, (sum, value) => sum + value),
                )
                .fold(0.0, math.max),
          )
          .fold(0.0, (sum, value) => sum + value);
      expect(maximum, greaterThan(0));
      expect(maximum, lessThan(50));
    });

    test('paradoxAtSixPercentStretchesTheMagazine', () {
      final paradox = require(catalog.definition(id: 'paradox'));
      final stacks = paradox.initialStacks(paradox.defaultVariant);
      expect(stacks, 12);
      final resolution = catalog.resolve([
        ModifierSelection(
          modifierID: 'paradox',
          variantID: 'normal',
          stacks: stacks,
        ),
      ]);
      final report = DamageEngine.evaluate(
        DamageInput.example,
        modifiers: resolution.active,
      );
      // 6 % chance to refill 2 rounds: each shot uses 0.88 rounds
      expect((report.effectiveMagazineSize - 30 / 0.88).abs(), lessThan(1e-9));
    });

    test('glassCannonPerfectIsThirtyPercent', () {
      final resolution = catalog.resolve(const [
        ModifierSelection(
          modifierID: 'glass-cannon',
          variantID: 'perfect',
          stacks: 1,
        ),
      ]);
      final plain = DamageEngine.evaluate(DamageInput.example);
      final boosted = DamageEngine.evaluate(
        DamageInput.example,
        modifiers: resolution.active,
      );
      final ratio =
          boosted[Target.mixed].sustainedDPS / plain[Target.mixed].sustainedDPS;
      expect((ratio - 1.30).abs(), lessThan(1e-9));
    });
  });
}
