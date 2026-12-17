import 'dart:math' as math;

import 'package:damage_engine/damage_engine.dart';
import 'package:test/test.dart';

import 'support/test_support.dart';

Matcher isClose(double expected, {double tolerance = 1e-9}) =>
    isCloseTo(expected, tolerance: tolerance);

// 240 RPM fires a shot every 0.25 s, so 8 rounds last 2 s; with a 1 s reload one magazine
// cycle takes 3 s. All times are exact binary fractions.
const steady = DamageInput(
  weaponClass: WeaponClass.assaultRifle,
  weaponDamage: 1000,
  rpm: 240,
  magazineSize: 8,
  reloadSeconds: 1,
);

ActiveModifier modifier(
  List<Effect> effects, {
  required StackRamp? ramp,
  required int maxStacks,
  int? stacks,
  String id = 'ramping',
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
    stackLabel: 'stacks',
    defaultStacks: null,
    variants: [variant],
    weaponClasses: null,
    patch: 'test',
    sourceIDs: const [],
    confidence: ModifierDefinitionConfidence.community,
    note: null,
    combinesWith: null,
    ramp: ramp,
  );
  return ActiveModifier(
    definition: definition,
    variant: variant,
    stacks: stacks ?? maxStacks,
  );
}

// +10 % total weapon damage per stack: a body hit deals 1000 × (1 + 0.1 × stacks).
ActiveModifier tenPercentPerStack({
  required StackRampTrigger per,
  double amount = 1,
  required int maxStacks,
}) => modifier(
  [const Effect(bucket: Bucket.totalWeaponDamage, value: 10)],
  ramp: StackRamp(per: per, amount: amount),
  maxStacks: maxStacks,
);

List<double> damages(DamageTimeline timeline, int count) =>
    timeline.points.take(count).map((point) => point.damage).toList();

void main() {
  group('DPS over time', () {
    test('withoutRampsEachSecondOfFireDealsBurstDPS', () {
      final timeline = DamageEngine.timeline(
        steady,
        target: Target.healthInCover,
      );
      expect(timeline.points.length, 30);
      // Seconds 1–2 fire 4 shots of 1000 each, second 3 is the reload.
      expect(damages(timeline, 6), [4000, 4000, 0, 4000, 4000, 0]);
      expect(timeline.reloads.length, 10);
      for (final (index, reload) in timeline.reloads.indexed) {
        expect(reload.start, (3 * index + 2).toDouble());
        expect(reload.end, (3 * index + 3).toDouble());
      }
      // 10 magazines of 8000 in 30 s
      expect(timeline.points.lastOrNull?.cumulativeDamage, 80000);
      expect(timeline.sustainedDPS, isClose(8000.0 / 3));
      expect(timeline.rollingWindowSeconds, 3);
      // Since the first shot until the window is full, then over the last 3 s.
      expect(
        timeline.points.take(3).map((point) => point.rollingDPS).toList(),
        [4000, 4000, 8000.0 / 3],
      );
      for (final point in timeline.points.skip(2)) {
        expect(point.rollingDPS, isClose(8000.0 / 3));
      }
      expect(timeline.rampingModifiers, isEmpty);
      expect(timeline.stacksFullSeconds, 0);
      expect(timeline.firstSecondHolding(0.95), 1);
    });

    for (final target in Target.values) {
      test('longRunAverageConvergesToSustainedDPS(${target.rawValue})', () {
        // Paradox-like refills make the magazine fractional (30 / 0.88 shots).
        final refill = modifier(
          [const Effect(bucket: Bucket.magazineRefillChance, value: 0.5)],
          ramp: null,
          maxStacks: 12,
        );
        final stacking = modifier(
          [const Effect(bucket: Bucket.amplified, value: 2)],
          ramp: null,
          maxStacks: 15,
          id: 'plain',
        );
        final modifiers = [refill, stacking];
        final report = DamageEngine.evaluate(
          DamageInput.example,
          modifiers: modifiers,
        );
        final timeline = DamageEngine.timeline(
          DamageInput.example,
          modifiers: modifiers,
          target: target,
          seconds: 600,
        );
        expect(timeline.sustainedDPS, report[target].sustainedDPS);
        final last = require(timeline.points.lastOrNull);
        expect(
          last.cumulativeDamage / 600,
          isClose(report[target].sustainedDPS, tolerance: 0.01),
        );
        expect(
          last.rollingDPS,
          isClose(report[target].sustainedDPS, tolerance: 1e-6),
        );
        expect(timeline.points[0].rollingDPS, isClose(report[target].burstDPS));
      });
    }

    test('reloadsStartWhenTheMagazineIsEmpty', () {
      final report = DamageEngine.evaluate(DamageInput.example);
      final timeline = DamageEngine.timeline(
        DamageInput.example,
        target: Target.mixed,
      );
      final cycle = report.timeToEmptySeconds + report.effectiveReloadSeconds;
      expect(
        timeline.reloads.length,
        ((30 - report.timeToEmptySeconds) / cycle).ceil(),
      );
      for (final (index, reload) in timeline.reloads.indexed) {
        final start = index * cycle + report.timeToEmptySeconds;
        expect(reload.start, isClose(start));
        expect(
          reload.end,
          isClose(math.min(start + report.effectiveReloadSeconds, 30)),
        );
      }
      // 2.77 s of fire, then a reload until 4.94 s: second 4 lies inside it.
      expect(timeline.points[3].damage, 0);
      for (final point in timeline.points.where(
        (point) => timeline.reloads.any(
          (reload) =>
              reload.start <= (point.second - 1).toDouble() &&
              point.second.toDouble() <= reload.end,
        ),
      )) {
        expect(point.damage, 0, reason: 'second ${point.second}');
      }
    });

    test('hitRampReachesItsCapAfterTheExpectedNumberOfShots', () {
      final timeline = DamageEngine.timeline(
        steady,
        modifiers: [
          tenPercentPerStack(per: StackRampTrigger.hit, maxStacks: 4),
        ],
        target: Target.healthInCover,
      );
      // Shots 0–3 carry 0–3 stacks: 1000 + 1100 + 1200 + 1300. From shot 4 on: 1400 each.
      expect(
        damages(timeline, 5).map((damage) => damage.roundToDouble()).toList(),
        [4600, 5600, 0, 5600, 5600],
      );
      expect(timeline.stacksFullSeconds, 1);
      expect(timeline.sustainedDPS, isClose(8 * 1400 / 3.0));
      final rolling = timeline.points
          .take(4)
          .map((point) => point.rollingDPS)
          .toList();
      expect(rolling[0], isClose(4600));
      expect(rolling[1], isClose(10200 / 2.0));
      expect(rolling[2], isClose(10200 / 3.0));
      expect(rolling[3], isClose((15800 - 4600) / 3.0));
      // 3400 at 3 s is below 95 % of 3733; from 4 s on it holds.
      expect(timeline.firstSecondHolding(0.95), 4);
      expect(
        timeline.rampingModifiers.map((modifier) => modifier.id).toList(),
        ['ramping'],
      );
    });

    test('missesSlowHitRampsButNotShotRamps', () {
      final input = steady.copyWith(accuracy: 50);
      final perHit = DamageEngine.timeline(
        input,
        modifiers: [
          tenPercentPerStack(per: StackRampTrigger.hit, maxStacks: 4),
        ],
        target: Target.healthInCover,
      );
      // Expected stacks 0, 0.5, 1, 1.5; half the shots hit: 0.5 × (1000 + 1050 + 1100 + 1150)
      expect(perHit.points[0].damage, isClose(2150));
      // 8 shots for 4 expected hits: full with the first shot after the first reload.
      expect(perHit.stacksFullSeconds, 3);
      final perShot = DamageEngine.timeline(
        input,
        modifiers: [
          tenPercentPerStack(per: StackRampTrigger.shot, maxStacks: 4),
        ],
        target: Target.healthInCover,
      );
      expect(perShot.points[0].damage, isClose(2300));
      expect(perShot.stacksFullSeconds, 1);
    });

    test('critRampOnReloadSpeedShortensLaterReloads', () {
      final input = steady.copyWith(critChance: 50);
      final fastHands = modifier(
        [const Effect(bucket: Bucket.reloadSpeed, value: 12.5)],
        ramp: const StackRamp(per: StackRampTrigger.crit, amount: 1),
        maxStacks: 8,
      );
      final timeline = DamageEngine.timeline(
        input,
        modifiers: [fastHands],
        target: Target.healthInCover,
      );
      // First reload after 4 expected crits: 1 s / 1.5. Second after 8: 1 s / 2.
      expect(timeline.reloads[0].start, isClose(2));
      expect(timeline.reloads[0].end, isClose(2 + 1 / 1.5));
      expect(timeline.reloads[1].start, isClose(4 + 1 / 1.5));
      expect(timeline.reloads[1].end, isClose(4.5 + 1 / 1.5));
    });

    test('timeRampsCountFightTimeOrFiringTime', () {
      final fightTime = DamageEngine.timeline(
        steady,
        modifiers: [
          tenPercentPerStack(per: StackRampTrigger.second, maxStacks: 10),
        ],
        target: Target.healthInCover,
      );
      final firingTime = DamageEngine.timeline(
        steady,
        modifiers: [
          tenPercentPerStack(per: StackRampTrigger.firingSecond, maxStacks: 10),
        ],
        target: Target.healthInCover,
      );
      // Second 4 fires at 3, 3.25, 3.5, 3.75 s; after 2, 2.25, 2.5, 2.75 s of firing.
      expect(fightTime.points[3].damage, isClose(1000 * (4 + 0.1 * 13.5)));
      expect(firingTime.points[3].damage, isClose(1000 * (4 + 0.1 * 9.5)));
      expect(fightTime.stacksFullSeconds, 10);
      // 10 s of firing: 5 magazines and 5 reloads.
      expect(firingTime.stacksFullSeconds, 15);
    });

    test('reloadRampGainsAStackPerReload', () {
      final pumpedUp = modifier(
        [const Effect(bucket: Bucket.weaponDamage, value: 10)],
        ramp: const StackRamp(per: StackRampTrigger.reload, amount: 1),
        maxStacks: 2,
      );
      final timeline = DamageEngine.timeline(
        steady,
        modifiers: [pumpedUp],
        target: Target.healthInCover,
      );
      expect(
        damages(timeline, 9).map((damage) => damage.roundToDouble()).toList(),
        [4000, 4000, 0, 4400, 4400, 0, 4800, 4800, 0],
      );
      expect(timeline.stacksFullSeconds, 6);
    });

    test('reloadedHitRampPaysOutHitsOnTheNextReload', () {
      final input = steady.copyWith(accuracy: 50);
      final breakingPoint = modifier(
        [const Effect(bucket: Bucket.weaponDamage, value: 10)],
        ramp: const StackRamp(per: StackRampTrigger.reloadedHit, amount: 1),
        maxStacks: 6,
      );
      final timeline = DamageEngine.timeline(
        input,
        modifiers: [breakingPoint],
        target: Target.healthInCover,
      );
      // Each magazine lands 4 expected hits of 0.5 × 1000 × (1 + 0.1 × stacks), 4 shots per second.
      // Stacks: 0 in the first magazine, 4 after the first reload, min(6, 8) after the second.
      expect(
        damages(timeline, 9).map((damage) => damage.roundToDouble()).toList(),
        [2000, 2000, 0, 2800, 2800, 0, 3200, 3200, 0],
      );
      expect(timeline.stacksFullSeconds, 6);
    });

    test('mixedFightWeighsTheFixedTargets', () {
      final input = DamageInput.example.copyWith(headshotRate: 20);
      final modifiers = [
        tenPercentPerStack(per: StackRampTrigger.headshot, maxStacks: 5),
      ];
      final mixed = DamageEngine.timeline(
        input,
        modifiers: modifiers,
        target: Target.mixed,
      );
      const weights = <(Target, double)>[
        (Target.armorInCover, 0.6 * 0.3),
        (Target.armorOutOfCover, 0.6 * 0.7),
        (Target.healthInCover, 0.4 * 0.3),
        (Target.healthOutOfCover, 0.4 * 0.7),
      ];
      final expected = List<double>.filled(30, 0);
      for (final (target, weight) in weights) {
        final fixed = DamageEngine.timeline(
          input,
          modifiers: modifiers,
          target: target,
        );
        expect(fixed.reloads, mixed.reloads);
        for (final (index, point) in fixed.points.indexed) {
          expected[index] += point.damage * weight;
        }
      }
      final pairs = math.min(mixed.points.length, expected.length);
      for (var index = 0; index < pairs; index++) {
        expect(mixed.points[index].damage, isClose(expected[index]));
      }
    });

    test('rampsWithoutSelectedStacksOrOnSingleStackVariantsAreIgnored', () {
      final unselected = modifier(
        [const Effect(bucket: Bucket.amplified, value: 5)],
        ramp: const StackRamp(per: StackRampTrigger.hit, amount: 1),
        maxStacks: 5,
        stacks: 0,
        id: 'unselected',
      );
      final single = modifier(
        [const Effect(bucket: Bucket.amplified, value: 5)],
        ramp: const StackRamp(per: StackRampTrigger.hit, amount: 1),
        maxStacks: 1,
        id: 'single',
      );
      final timeline = DamageEngine.timeline(
        steady,
        modifiers: [unselected, single],
        target: Target.healthInCover,
      );
      expect(timeline.rampingModifiers, isEmpty);
      expect(timeline.stacksFullSeconds, 0);
      expect(timeline.points[0].damage, isClose(4 * 1050));
    });

    test('stacksOutOfReachLeaveTheTimelineBelowSustained', () {
      final timeline = DamageEngine.timeline(
        steady,
        modifiers: [
          tenPercentPerStack(per: StackRampTrigger.hit, maxStacks: 1000),
        ],
        target: Target.healthInCover,
      );
      expect(timeline.stacksFullSeconds, isNull);
      expect(timeline.firstSecondHolding(0.95), isNull);
    });

    test('invalidInputIsRejected', () {
      final input = steady.copyWith(weaponDamage: 0);
      expect(
        () => DamageEngine.timeline(input, target: Target.mixed),
        throwsA(
          const TimelineError.invalidInput([
            InputIssue(
              field: InputField.weaponDamage,
              problem: InputIssueProblem.mustBePositive,
            ),
          ]),
        ),
      );
    });

    test('absurdRateOfFireIsRejected', () {
      final input = steady.copyWith(rpm: 10000000, magazineSize: 1000000);
      expect(
        () => DamageEngine.timeline(input, target: Target.mixed),
        throwsA(
          const TimelineError.tooManySteps(limit: DamageTimeline.stepLimit),
        ),
      );
    });
  });
}
