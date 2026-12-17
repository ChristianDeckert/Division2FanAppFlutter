import 'package:meta/meta.dart';

import 'damage_input.dart';
import 'damage_report.dart';
import 'damage_timeline.dart';
import 'modifier.dart';

/// Weapon damage model (community consensus, TU8 through Y8S3):
///
///     hit = weaponDamage
///         × (100 + WD_card + WD_conditional) / (100 + WD_card)
///         × (1 + TWD)
///         × Π (1 + amplifier_i)
///         × (1 + CHD·crit + HSD·headshot)
///         × (1 + (armor ? DtA : DtH))
///         × (1 + DtTOC·outOfCover)
///
/// Averages weight the four crit/headshot combinations by the capped crit chance and the
/// headshot rate, so conditional effects (e.g. headshot-only amplifiers) stay exact. Accuracy
/// scales DPS and magazine damage; overdrive event bonuses count like unconditional effects.
///
/// Every sum and product runs in the same order as in the Swift engine, so both platforms
/// compute bit-identical doubles from the same build.
abstract final class DamageEngine {
  /// Throws `InvalidInputError` with every issue of `input`.
  static DamageReport evaluate(
    DamageInput input, {
    List<ActiveModifier> modifiers = const [],
    ModelOptions options = const ModelOptions(),
  }) {
    final issues = input.issues;
    if (issues.isNotEmpty) throw InvalidInputError(issues: issues);
    return Evaluation(
      input: input,
      modifiers: modifiers,
      options: options,
    ).report();
  }

  /// Expected damage over `seconds` of nonstop fire at `target`; see `DamageTimeline`.
  /// Throws `TimelineError`, and `ArgumentError` when `seconds` is not positive.
  static DamageTimeline timeline(
    DamageInput input, {
    List<ActiveModifier> modifiers = const [],
    ModelOptions options = const ModelOptions(),
    required Target target,
    int seconds = DamageTimeline.defaultSeconds,
  }) => simulateTimeline(
    input,
    modifiers: modifiers,
    options: options,
    target: target,
    seconds: seconds,
  );
}

/// Swift's `min`: `y` only when it is smaller, so equal values and signed zeros match.
double _min(double x, double y) => y < x ? y : x;

final class _Hit {
  const _Hit({
    required this.isCrit,
    required this.isHeadshot,
    required this.layer,
    required this.isOutOfCover,
  });

  final bool isCrit;
  final bool isHeadshot;
  final Layer layer;
  final bool isOutOfCover;

  bool satisfies(HitCondition condition) => switch (condition) {
    HitCondition.always => true,
    HitCondition.headshotOnly => isHeadshot,
    HitCondition.vsArmor => layer == Layer.armor,
    HitCondition.vsHealth => layer == Layer.health,
    HitCondition.outOfCoverOnly => isOutOfCover,
  };
}

typedef _MixedWeight = ({Target target, double weight});

@internal
final class Evaluation {
  /// Evaluates with `stacks` in place of the selected stacks (`null` keeps the selected ones).
  Evaluation({
    required this.input,
    required this.modifiers,
    required this.options,
    List<double>? stacks,
  }) : stacks =
           stacks ??
           [for (final modifier in modifiers) modifier.stacks.toDouble()] {
    if (this.stacks.length != modifiers.length) {
      throw ArgumentError('One stack count per modifier');
    }
  }

  final DamageInput input;
  final List<ActiveModifier> modifiers;
  final ModelOptions options;

  /// Stacks of each modifier, in the order of `modifiers`.
  final List<double> stacks;

  List<double> _effectValues(
    Bucket bucket,
    bool Function(HitCondition condition) include,
  ) {
    final values = <double>[];
    for (var index = 0; index < modifiers.length; index++) {
      final modifier = modifiers[index];
      for (final effect in modifier.variant.effects) {
        if (effect.bucket == bucket && include(effect.condition)) {
          values.add(modifier.value(of: effect, stacks: stacks[index]));
        }
      }
    }
    final eventBonus = options.overdrive.bonuses[bucket];
    if (eventBonus != null && include(HitCondition.always)) {
      values.add(eventBonus);
    }
    return values;
  }

  double _sum(Bucket bucket, _Hit hit) =>
      _effectValues(bucket, hit.satisfies).fold(0, (sum, value) => sum + value);

  double _alwaysSum(Bucket bucket) => _effectValues(
    bucket,
    (condition) => condition == HitCondition.always,
  ).fold(0, (sum, value) => sum + value);

  ({double weapon, double total}) _weaponFactors({
    required double conditionalWD,
    required double twd,
  }) {
    final card = input.weaponDamageBonusOnCard;
    if (options.totalWeaponDamageIsSeparateMultiplier) {
      return (
        weapon: (100 + card + conditionalWD) / (100 + card),
        total: 1 + twd / 100,
      );
    }
    return (
      weapon: (100 + card + conditionalWD + twd) / (100 + card),
      total: 1,
    );
  }

  double _amplifiedFactor(List<double> amplifiers) => amplifiers.fold(
    1 + input.amplifiedDamage / 100,
    (product, amplifier) => product * (1 + amplifier / 100),
  );

  double _damage(_Hit hit) {
    final factors = _weaponFactors(
      conditionalWD: _sum(Bucket.weaponDamage, hit),
      twd: input.totalWeaponDamage + _sum(Bucket.totalWeaponDamage, hit),
    );
    final amplified = _amplifiedFactor(
      _effectValues(Bucket.amplified, hit.satisfies),
    );
    final critDamage = input.critDamage + _sum(Bucket.critDamage, hit);
    final headshotDamage =
        input.headshotDamage + _sum(Bucket.headshotDamage, hit);
    final precision =
        1 +
        (hit.isCrit ? critDamage : 0.0) / 100 +
        (hit.isHeadshot ? headshotDamage : 0.0) / 100;
    final layer = switch (hit.layer) {
      Layer.armor =>
        1 + (input.damageToArmor + _sum(Bucket.damageToArmor, hit)) / 100,
      Layer.health =>
        1 + (input.damageToHealth + _sum(Bucket.damageToHealth, hit)) / 100,
    };
    final cover = hit.isOutOfCover
        ? 1 +
              (input.damageToTargetOutOfCover +
                      _sum(Bucket.damageToTargetOutOfCover, hit)) /
                  100
        : 1.0;
    return input.weaponDamage *
        factors.weapon *
        factors.total *
        amplified *
        precision *
        layer *
        cover;
  }

  double get uncappedCritChance =>
      input.critChance + _alwaysSum(Bucket.critChance);

  double get critChance =>
      _min(uncappedCritChance, options.critChanceCap) / 100;

  double get headshotRate => input.headshotRate / 100;

  double get accuracy => input.accuracy / 100;

  double get rpm => input.rpm * (1 + _alwaysSum(Bucket.rateOfFire) / 100);

  /// Average number of shots per magazine. A refill puts two rounds back, so each shot uses
  /// `1 − 2·p` rounds on average.
  double get magazineSize {
    final roundsUsedPerShot =
        1 - 2 * _alwaysSum(Bucket.magazineRefillChance) / 100;
    // The bundled catalog keeps every refill source together below 50 % (the iOS CatalogTests
    // check it); at 50 % the magazine never empties.
    if (!(roundsUsedPerShot > 0)) {
      throw StateError('Magazine refill chance must stay below 50 %');
    }
    return input.magazineSize *
        (1 + _alwaysSum(Bucket.magazineSize) / 100) /
        roundsUsedPerShot;
  }

  double get reloadSeconds =>
      input.reloadSeconds / (1 + _alwaysSum(Bucket.reloadSpeed) / 100);

  double get timeToEmptySeconds => magazineSize * 60 / rpm;

  TargetResult result({required Layer layer, required bool isOutOfCover}) {
    double hit({required bool crit, required bool head}) => _damage(
      _Hit(
        isCrit: crit,
        isHeadshot: head,
        layer: layer,
        isOutOfCover: isOutOfCover,
      ),
    );
    final body = hit(crit: false, head: false);
    final critBody = hit(crit: true, head: false);
    final head = hit(crit: false, head: true);
    final critHead = hit(crit: true, head: true);
    final c = critChance;
    final h = headshotRate;
    final average =
        (1 - c) * (1 - h) * body +
        c * (1 - h) * critBody +
        (1 - c) * h * head +
        c * h * critHead;
    final burst = average * accuracy * rpm / 60;
    final magazineDamage = magazineSize * average * accuracy;
    final sustained = magazineDamage / (timeToEmptySeconds + reloadSeconds);
    return TargetResult(
      body: body,
      critBody: critBody,
      head: head,
      critHead: critHead,
      averageHit: average,
      burstDPS: burst,
      sustainedDPS: sustained,
      magazineDamage: magazineDamage,
    );
  }

  /// The average hit on `target`; Mixed fight weights the fixed targets like `report()`.
  double averageHit(Target target) {
    final layer = target.layer;
    final isOutOfCover = target.isOutOfCover;
    if (layer != null && isOutOfCover != null) {
      return result(layer: layer, isOutOfCover: isOutOfCover).averageHit;
    }
    return _mixedWeights.fold(
      0,
      (sum, entry) => sum + averageHit(entry.target) * entry.weight,
    );
  }

  /// Probability of each fixed target inside the "mixed fight" scenario. A list, not a map:
  /// summing in a fixed order keeps equal inputs at bit-identical results.
  List<_MixedWeight> get _mixedWeights {
    final armor = input.armorShare / 100;
    final outOfCover = input.outOfCoverShare / 100;
    return [
      (target: Target.armorInCover, weight: armor * (1 - outOfCover)),
      (target: Target.armorOutOfCover, weight: armor * outOfCover),
      (target: Target.healthInCover, weight: (1 - armor) * (1 - outOfCover)),
      (target: Target.healthOutOfCover, weight: (1 - armor) * outOfCover),
    ];
  }

  List<BreakdownStep> _breakdown(Target target, double average) {
    final factors = _weaponFactors(
      conditionalWD: _alwaysSum(Bucket.weaponDamage),
      twd: input.totalWeaponDamage + _alwaysSum(Bucket.totalWeaponDamage),
    );
    final amplified = _amplifiedFactor(
      _effectValues(
        Bucket.amplified,
        (condition) => condition == HitCondition.always,
      ),
    );
    final armor =
        1 + (input.damageToArmor + _alwaysSum(Bucket.damageToArmor)) / 100;
    final health =
        1 + (input.damageToHealth + _alwaysSum(Bucket.damageToHealth)) / 100;
    final outOfCover =
        1 +
        (input.damageToTargetOutOfCover +
                _alwaysSum(Bucket.damageToTargetOutOfCover)) /
            100;
    final targetLayer = target.layer;
    final targetIsOutOfCover = target.isOutOfCover;
    final armorShare = targetLayer == null
        ? input.armorShare / 100
        : (targetLayer == Layer.armor ? 1.0 : 0.0);
    final coverShare = targetIsOutOfCover == null
        ? input.outOfCoverShare / 100
        : (targetIsOutOfCover ? 1.0 : 0.0);
    final layerFactor = armorShare * armor + (1 - armorShare) * health;
    final coverFactor = coverShare * outOfCover + (1 - coverShare);
    final explained =
        input.weaponDamage *
        factors.weapon *
        factors.total *
        amplified *
        layerFactor *
        coverFactor;
    return List.unmodifiable([
      BreakdownStep(
        kind: BreakdownStepKind.weaponDamage,
        value: input.weaponDamage,
      ),
      BreakdownStep(
        kind: BreakdownStepKind.conditionalWeaponDamage,
        value: factors.weapon,
      ),
      BreakdownStep(
        kind: BreakdownStepKind.totalWeaponDamage,
        value: factors.total,
      ),
      BreakdownStep(kind: BreakdownStepKind.amplified, value: amplified),
      BreakdownStep(kind: BreakdownStepKind.armorOrHealth, value: layerFactor),
      BreakdownStep(kind: BreakdownStepKind.outOfCover, value: coverFactor),
      BreakdownStep(
        kind: BreakdownStepKind.critsHeadshotsAndConditional,
        value: average / explained,
      ),
    ]);
  }

  DamageReport report() {
    final results = <Target, TargetResult>{};
    for (final layer in Layer.values) {
      for (final isOutOfCover in const [false, true]) {
        results[Target(layer: layer, outOfCover: isOutOfCover)] = result(
          layer: layer,
          isOutOfCover: isOutOfCover,
        );
      }
    }
    results[Target.mixed] = _mixedWeights.fold(
      TargetResult.zero,
      (partial, entry) => partial + results[entry.target]! * entry.weight,
    );
    final breakdowns = {
      for (final MapEntry(key: target, value: result) in results.entries)
        target: _breakdown(target, result.averageHit),
    };
    return DamageReport(
      results: Map.unmodifiable(results),
      breakdowns: Map.unmodifiable(breakdowns),
      effectiveCritChance: critChance * 100,
      uncappedCritChance: uncappedCritChance,
      critChanceCap: options.critChanceCap,
      effectiveRPM: rpm,
      effectiveMagazineSize: magazineSize,
      effectiveReloadSeconds: reloadSeconds,
      timeToEmptySeconds: timeToEmptySeconds,
    );
  }
}
