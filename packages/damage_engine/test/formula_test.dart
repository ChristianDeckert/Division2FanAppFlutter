import 'package:damage_engine/damage_engine.dart';
import 'package:test/test.dart';

import 'support/test_support.dart';

Matcher isClose(double expected, {double tolerance = 1e-6}) =>
    isCloseTo(expected, tolerance: tolerance);

const base = DamageInput(
  weaponClass: WeaponClass.assaultRifle,
  weaponDamage: 1000,
  rpm: 600,
  magazineSize: 30,
  reloadSeconds: 2,
  critChance: 50,
  critDamage: 50,
  headshotDamage: 100,
  damageToArmor: 10,
  damageToHealth: 20,
  damageToTargetOutOfCover: 10,
  headshotRate: 20,
  armorShare: 60,
  outOfCoverShare: 70,
);

ActiveModifier modifier(
  List<Effect> effects, {
  int maxStacks = 1,
  int stacks = 1,
  String id = 'test',
}) {
  final variant = ModifierVariant(
    id: 'normal',
    label: 'Normal',
    effects: effects,
    maxStacks: maxStacks,
    occupies: const [],
  );
  final definition = ModifierDefinition(
    id: id,
    name: id,
    kind: ModifierDefinitionKind.gearTalent,
    summary: '',
    stackLabel: null,
    defaultStacks: null,
    variants: [variant],
    weaponClasses: null,
    patch: 'test',
    sourceIDs: const [],
    confidence: ModifierDefinitionConfidence.community,
    note: null,
    combinesWith: null,
    ramp: null,
  );
  return ActiveModifier(
    definition: definition,
    variant: variant,
    stacks: stacks,
  );
}

void main() {
  group('Per-hit formula', () {
    test('healthInCoverHitTypes', () {
      final result = DamageEngine.evaluate(base)[Target.healthInCover];
      // 1000 × (1 + DtH 0.2)
      expect(result.body, isClose(1200));
      // × (1 + CHD 0.5)
      expect(result.critBody, isClose(1800));
      // × (1 + HSD 1.0)
      expect(result.head, isClose(2400));
      // crit and headshot add: × (1 + 0.5 + 1.0)
      expect(result.critHead, isClose(3000));
    });

    test('armorUsesOnlyDamageToArmor', () {
      final result = DamageEngine.evaluate(base)[Target.armorInCover];
      expect(result.body, isClose(1100));
      expect(result.critHead, isClose(1000 * 2.5 * 1.1));
    });

    test('outOfCoverMultipliesSeparately', () {
      final result = DamageEngine.evaluate(base)[Target.healthOutOfCover];
      expect(result.body, isClose(1000 * 1.2 * 1.1));
    });

    test('averageWeightsCritAndHeadshotIndependently', () {
      final result = DamageEngine.evaluate(base)[Target.healthInCover];
      // 0.4·1200 + 0.4·1800 + 0.1·2400 + 0.1·3000 = 1200 × (1 + 0.5·0.5 + 0.2·1.0)
      expect(result.averageHit, isClose(1740));
    });
  });

  group('Crit chance cap', () {
    test('capsAtSixtyPercent', () {
      final input = base.copyWith(critChance: 70);
      final report = DamageEngine.evaluate(input);
      expect(report.effectiveCritChance, 60);
      expect(report.critChanceIsCapped, isTrue);
    });

    test('redlineAddsTheEventBonusesAndRaisesTheCap', () {
      var input = base.copyWith(critChance: 50);
      const redline = ModelOptions(overdrive: OverdriveEvent.redline);
      final report = DamageEngine.evaluate(input, options: redline);
      // 50 + 25 event bonus = 75, under the raised cap of 85
      expect(report.effectiveCritChance, 75);
      expect(report.critChanceCap, 85);
      // crit damage 50 + 50 event bonus
      expect(report[Target.healthInCover].critBody, isClose(1200 * 2.0));
      expect(report.effectiveMagazineSize, isClose(37.5));
      expect(report.effectiveReloadSeconds, isClose(1.6));
      input = input.copyWith(critChance: 70);
      expect(
        DamageEngine.evaluate(input, options: redline).effectiveCritChance,
        85,
      );
    });

    test('modifierCritChanceCountsTowardsCap', () {
      final coyote = modifier([
        const Effect(bucket: Bucket.critChance, value: 25),
      ]);
      final report = DamageEngine.evaluate(base, modifiers: [coyote]);
      expect(report.uncappedCritChance, 75);
      expect(report.effectiveCritChance, 60);
    });
  });

  group('Overdrive events', () {
    test('deadeyeAddsHeadshotDamageAndJoinsTheWeaponDamagePool', () {
      final input = base.copyWith(weaponDamageBonusOnCard: 50);
      final report = DamageEngine.evaluate(
        input,
        options: const ModelOptions(overdrive: OverdriveEvent.deadeye),
      );
      final result = report[Target.healthInCover];
      // 1000 × (100 + 50 + 30) / (100 + 50) × (1 + DtH 0.2)
      expect(result.body, isClose(1440));
      // × (1 + HSD 1.0 + event 0.6)
      expect(result.head, isClose(1440 * 2.6));
      // × (1 + CHD 0.5 + HSD 1.6)
      expect(result.critHead, isClose(1440 * 3.1));
      final conditional = require(
        report
            .breakdown(Target.healthInCover)
            .where(
              (step) => step.kind == BreakdownStepKind.conditionalWeaponDamage,
            )
            .firstOrNull,
      );
      expect(conditional.value, isClose(1.2));
      expect(report.critChanceCap, 60);
      expect(report.effectiveMagazineSize, isClose(30));
      expect(report.effectiveReloadSeconds, isClose(2));
    });

    test('vanguardOnlySpeedsUpTheReload', () {
      final report = DamageEngine.evaluate(
        base,
        options: const ModelOptions(overdrive: OverdriveEvent.vanguard),
      );
      // 2 s / (1 + 0.5)
      expect(report.effectiveReloadSeconds, isClose(4.0 / 3));
      expect(report.critChanceCap, 60);
      expect(report[Target.healthInCover].averageHit, isClose(1740));
      // 30 × 1740 / (3 s + 4/3 s)
      expect(report[Target.healthInCover].sustainedDPS, isClose(156600.0 / 13));
    });

    test('noEventMatchesTheDefaultOptions', () {
      final plain = DamageEngine.evaluate(base);
      final none = DamageEngine.evaluate(
        base,
        options: const ModelOptions(overdrive: OverdriveEvent.none),
      );
      for (final target in Target.values) {
        expect(none[target], plain[target]);
      }
    });
  });

  group('Damage per second', () {
    test('burstAndSustained', () {
      final result = DamageEngine.evaluate(base)[Target.healthInCover];
      expect(result.burstDPS, isClose(1740 * 10));
      // 30 × 1740 / (30 × 0.1 s + 2 s reload)
      expect(result.sustainedDPS, isClose(10440));
    });

    test('accuracyScalesDPSButNotHits', () {
      final input = base.copyWith(accuracy: 80);
      final result = DamageEngine.evaluate(input)[Target.healthInCover];
      expect(result.body, isClose(1200));
      expect(result.averageHit, isClose(1740));
      // 1740 × 0.8 × 600 / 60
      expect(result.burstDPS, isClose(13920));
      // 30 × 1740 × 0.8 / (3 s + 2 s)
      expect(result.magazineDamage, isClose(41760));
      expect(result.sustainedDPS, isClose(8352));
    });

    test('accuracyMustBeAPercentage', () {
      var input = base.copyWith(accuracy: 101);
      expect(input.issues, [
        const InputIssue(
          field: InputField.accuracy,
          problem: InputIssueProblem.outOfRange(ClosedRange(0, 100)),
        ),
      ]);
      input = input.copyWith(accuracy: 0);
      expect(input.issues, isEmpty);
    });

    test('fullMagazineDamageAndTimeToEmpty', () {
      final report = DamageEngine.evaluate(base);
      // 30 rounds × 60 / 600 RPM
      expect(report.timeToEmptySeconds, isClose(3));
      // 30 × 1740
      expect(report[Target.healthInCover].magazineDamage, isClose(52200));
      final expectedMixed =
          0.6 * 0.3 * report[Target.armorInCover].magazineDamage +
          0.6 * 0.7 * report[Target.armorOutOfCover].magazineDamage +
          0.4 * 0.3 * report[Target.healthInCover].magazineDamage +
          0.4 * 0.7 * report[Target.healthOutOfCover].magazineDamage;
      expect(report[Target.mixed].magazineDamage, isClose(expectedMixed));
    });

    test('refillChanceStretchesTheMagazine', () {
      final paradox = modifier(
        [const Effect(bucket: Bucket.magazineRefillChance, value: 0.5)],
        maxStacks: 12,
        stacks: 10,
      );
      final report = DamageEngine.evaluate(base, modifiers: [paradox]);
      // 5 % chance to refill 2 rounds: each shot uses 0.9 rounds, 30 / 0.9 shots
      expect(report.effectiveMagazineSize, isClose(100.0 / 3));
      expect(report.timeToEmptySeconds, isClose(10.0 / 3));
      // 100/3 × 1740 per magazine over 10/3 s + 2 s reload
      expect(report[Target.healthInCover].magazineDamage, isClose(58000));
      expect(report[Target.healthInCover].sustainedDPS, isClose(10875));
      expect(report[Target.healthInCover].burstDPS, isClose(17400));
    });

    test('refillChanceStacksWithMagazineSize', () {
      final mods = [
        modifier([
          const Effect(bucket: Bucket.magazineSize, value: 20),
        ], id: 'mag'),
        modifier([
          const Effect(bucket: Bucket.magazineRefillChance, value: 5),
        ], id: 'refill'),
      ];
      final report = DamageEngine.evaluate(base, modifiers: mods);
      // 30 × 1.2 / (1 − 2 × 0.05)
      expect(report.effectiveMagazineSize, isClose(40));
      expect(report.timeToEmptySeconds, isClose(4));
      // 40 × 1740 / (4 s + 2 s)
      expect(report[Target.healthInCover].sustainedDPS, isClose(11600));
    });

    test('rateOfFireMagazineAndReloadModifiers', () {
      final mods = [
        modifier([
          const Effect(bucket: Bucket.rateOfFire, value: 20),
        ], id: 'rof'),
        modifier([
          const Effect(bucket: Bucket.magazineSize, value: 20),
        ], id: 'mag'),
        modifier([
          const Effect(bucket: Bucket.reloadSpeed, value: 100),
        ], id: 'reload'),
      ];
      final report = DamageEngine.evaluate(base, modifiers: mods);
      expect(report.effectiveRPM, isClose(720));
      expect(report.effectiveMagazineSize, isClose(36));
      expect(report.effectiveReloadSeconds, isClose(1));
      // 36 × 1740 / (36 × 60/720 + 1)
      expect(report[Target.healthInCover].sustainedDPS, isClose(36 * 1740 / 4));
    });

    test('mixedIsWeightedAverageOfFixedTargets', () {
      final report = DamageEngine.evaluate(base);
      final expected =
          0.6 * 0.3 * report[Target.armorInCover].sustainedDPS +
          0.6 * 0.7 * report[Target.armorOutOfCover].sustainedDPS +
          0.4 * 0.3 * report[Target.healthInCover].sustainedDPS +
          0.4 * 0.7 * report[Target.healthOutOfCover].sustainedDPS;
      expect(report[Target.mixed].sustainedDPS, isClose(expected));
    });
  });

  group('Buckets', () {
    test('amplifiersMultiplyWithEachOther', () {
      final glassCannon = modifier([
        const Effect(bucket: Bucket.amplified, value: 25),
      ], id: 'gc');
      final spotter = modifier([
        const Effect(bucket: Bucket.amplified, value: 15),
      ], id: 'spotter');
      final plain = DamageEngine.evaluate(base);
      final boosted = DamageEngine.evaluate(
        base,
        modifiers: [glassCannon, spotter],
      );
      for (final target in Target.values) {
        expect(
          boosted[target].sustainedDPS,
          isClose(plain[target].sustainedDPS * 1.25 * 1.15),
        );
      }
    });

    test('totalWeaponDamageAddsWithinItsBucket', () {
      final vigilance = modifier([
        const Effect(bucket: Bucket.totalWeaponDamage, value: 25),
      ], id: 'vigilance');
      final composure = modifier([
        const Effect(bucket: Bucket.totalWeaponDamage, value: 15),
      ], id: 'composure');
      final plain = DamageEngine.evaluate(base)[Target.healthInCover];
      final boosted = DamageEngine.evaluate(
        base,
        modifiers: [vigilance, composure],
      )[Target.healthInCover];
      expect(boosted.body, isClose(plain.body * 1.40));
    });

    test('totalWeaponDamageFoldedIntoWeaponDamagePool', () {
      final input = base.copyWith(
        weaponDamageBonusOnCard: 100,
        totalWeaponDamage: 40,
      );
      const folded = ModelOptions(totalWeaponDamageIsSeparateMultiplier: false);
      final result = DamageEngine.evaluate(
        input,
        options: folded,
      )[Target.healthInCover];
      // (100 + 100 + 40) / (100 + 100)
      expect(result.body, isClose(1200 * 1.2));
    });

    test('conditionalWeaponDamageRescalesTheCardPool', () {
      final input = base.copyWith(weaponDamageBonusOnCard: 50);
      final closeAndPersonal = modifier([
        const Effect(bucket: Bucket.weaponDamage, value: 30),
      ]);
      final result = DamageEngine.evaluate(
        input,
        modifiers: [closeAndPersonal],
      )[Target.healthInCover];
      // (100 + 50 + 30) / (100 + 50)
      expect(result.body, isClose(1200 * 1.2));
    });

    test('headshotOnlyAmplifierLeavesBodyShotsAlone', () {
      final mantis = modifier([
        const Effect(
          bucket: Bucket.amplified,
          value: 65,
          condition: HitCondition.headshotOnly,
        ),
      ]);
      final plain = DamageEngine.evaluate(base)[Target.healthInCover];
      final boosted = DamageEngine.evaluate(
        base,
        modifiers: [mantis],
      )[Target.healthInCover];
      expect(boosted.body, isClose(plain.body));
      expect(boosted.critBody, isClose(plain.critBody));
      expect(boosted.head, isClose(plain.head * 1.65));
      expect(boosted.critHead, isClose(plain.critHead * 1.65));
    });

    test('vsHealthConditionSkipsArmor', () {
      final naked = modifier([
        const Effect(
          bucket: Bucket.headshotDamage,
          value: 50,
          condition: HitCondition.vsHealth,
        ),
      ]);
      final report = DamageEngine.evaluate(base, modifiers: [naked]);
      expect(report[Target.armorInCover].head, isClose(1000 * 2.0 * 1.1));
      expect(report[Target.healthInCover].head, isClose(1000 * 2.5 * 1.2));
    });

    test('stacksScaleLinearlyAndNonScalingEffectsStayFixed', () {
      final huntersFury = modifier(
        [
          const Effect(
            bucket: Bucket.amplified,
            value: 35,
            scalesWithStacks: false,
          ),
          const Effect(bucket: Bucket.amplified, value: 5),
        ],
        maxStacks: 5,
        stacks: 4,
      );
      final plain = DamageEngine.evaluate(base)[Target.healthInCover];
      final boosted = DamageEngine.evaluate(
        base,
        modifiers: [huntersFury],
      )[Target.healthInCover];
      expect(boosted.body, isClose(plain.body * 1.35 * 1.20));
    });

    test('stacksAreClampedToTheVariantRange', () {
      expect(
        modifier(
          [const Effect(bucket: Bucket.amplified, value: 1)],
          maxStacks: 100,
          stacks: 500,
        ).stacks,
        100,
      );
      expect(
        modifier(
          [const Effect(bucket: Bucket.amplified, value: 1)],
          maxStacks: 100,
          stacks: -3,
        ).stacks,
        0,
      );
      expect(
        modifier(
          [const Effect(bucket: Bucket.amplified, value: 1)],
          maxStacks: 1,
          stacks: 0,
        ).stacks,
        1,
      );
    });
  });

  group('Breakdown and validation', () {
    test('breakdownStepsMultiplyToTheAverageHit', () {
      final mods = [
        modifier([const Effect(bucket: Bucket.amplified, value: 25)], id: 'gc'),
        modifier([
          const Effect(
            bucket: Bucket.amplified,
            value: 65,
            condition: HitCondition.headshotOnly,
          ),
        ], id: 'mantis'),
        modifier([
          const Effect(bucket: Bucket.totalWeaponDamage, value: 25),
        ], id: 'vigilance'),
      ];
      final report = DamageEngine.evaluate(base, modifiers: mods);
      for (final target in Target.values) {
        final product = report
            .breakdown(target)
            .map((step) => step.value)
            .fold(1.0, (product, value) => product * value);
        expect(product, isClose(report[target].averageHit));
      }
    });

    test('invalidInputThrowsWithEveryIssue', () {
      final input = base.copyWith(weaponDamage: 0, headshotRate: 120);
      expect(
        () => DamageEngine.evaluate(input),
        throwsA(
          const InvalidInputError(
            issues: [
              InputIssue(
                field: InputField.weaponDamage,
                problem: InputIssueProblem.mustBePositive,
              ),
              InputIssue(
                field: InputField.headshotRate,
                problem: InputIssueProblem.outOfRange(ClosedRange(0, 100)),
              ),
            ],
          ),
        ),
      );
    });
  });

  group('Reference example', () {
    // The old app's example build (without the removed "damage to elites"). Values are checked
    // by hand in Docs/DamageModel.md.
    test('oldExampleBuild', () {
      final report = DamageEngine.evaluate(DamageInput.example);
      final health = report[Target.healthInCover];
      expect(health.body, isClose(5250));
      expect(health.critBody, isClose(9450));
      expect(health.head, isClose(11025));
      expect(health.critHead, isClose(15225));
      expect(health.averageHit, isClose(6510));
      expect(health.burstDPS, isClose(70525));
      expect(health.sustainedDPS, isClose(39540.6, tolerance: 1e-5));
      expect(health.magazineDamage, isClose(195300));
      expect(report.timeToEmptySeconds, isClose(1800.0 / 650));
    });
  });
}
