import 'package:meta/meta.dart';

import 'json_coding.dart';

enum Layer {
  armor('armor'),
  health('health');

  const Layer(this.rawValue);

  final String rawValue;
}

enum Target {
  armorInCover._('armorInCover'),
  armorOutOfCover._('armorOutOfCover'),
  healthInCover._('healthInCover'),
  healthOutOfCover._('healthOutOfCover'),
  mixed._('mixed');

  const Target._(this.rawValue);

  /// The fixed target for `layer` in or out of cover.
  factory Target({required Layer layer, required bool outOfCover}) =>
      switch ((layer, outOfCover)) {
        (Layer.armor, false) => Target.armorInCover,
        (Layer.armor, true) => Target.armorOutOfCover,
        (Layer.health, false) => Target.healthInCover,
        (Layer.health, true) => Target.healthOutOfCover,
      };

  static Target fromRaw(String rawValue) =>
      enumFromRaw(values, rawValue, (value) => value.rawValue, 'Target');

  static Target fromJson(Object? json) => decodeEnum(json, fromRaw);

  final String rawValue;

  String get id => rawValue;

  /// `null` for the mixed fight.
  Layer? get layer => switch (this) {
    Target.armorInCover || Target.armorOutOfCover => Layer.armor,
    Target.healthInCover || Target.healthOutOfCover => Layer.health,
    Target.mixed => null,
  };

  /// `null` for the mixed fight.
  bool? get isOutOfCover => switch (this) {
    Target.armorOutOfCover || Target.healthOutOfCover => true,
    Target.armorInCover || Target.healthInCover => false,
    Target.mixed => null,
  };

  String toJson() => rawValue;
}

@immutable
final class TargetResult {
  const TargetResult({
    required this.body,
    required this.critBody,
    required this.head,
    required this.critHead,
    required this.averageHit,
    required this.burstDPS,
    required this.sustainedDPS,
    required this.magazineDamage,
  });

  static const zero = TargetResult(
    body: 0,
    critBody: 0,
    head: 0,
    critHead: 0,
    averageHit: 0,
    burstDPS: 0,
    sustainedDPS: 0,
    magazineDamage: 0,
  );

  final double body;
  final double critBody;
  final double head;
  final double critHead;
  final double averageHit;
  final double burstDPS;
  final double sustainedDPS;

  /// Damage of one full (effective) magazine, misses included.
  final double magazineDamage;

  TargetResult operator +(TargetResult other) => TargetResult(
    body: body + other.body,
    critBody: critBody + other.critBody,
    head: head + other.head,
    critHead: critHead + other.critHead,
    averageHit: averageHit + other.averageHit,
    burstDPS: burstDPS + other.burstDPS,
    sustainedDPS: sustainedDPS + other.sustainedDPS,
    magazineDamage: magazineDamage + other.magazineDamage,
  );

  TargetResult operator *(double weight) => TargetResult(
    body: body * weight,
    critBody: critBody * weight,
    head: head * weight,
    critHead: critHead * weight,
    averageHit: averageHit * weight,
    burstDPS: burstDPS * weight,
    sustainedDPS: sustainedDPS * weight,
    magazineDamage: magazineDamage * weight,
  );

  @override
  bool operator ==(Object other) =>
      other is TargetResult &&
      other.body == body &&
      other.critBody == critBody &&
      other.head == head &&
      other.critHead == critHead &&
      other.averageHit == averageHit &&
      other.burstDPS == burstDPS &&
      other.sustainedDPS == sustainedDPS &&
      other.magazineDamage == magazineDamage;

  @override
  int get hashCode => Object.hash(
    body,
    critBody,
    head,
    critHead,
    averageHit,
    burstDPS,
    sustainedDPS,
    magazineDamage,
  );

  @override
  String toString() =>
      'TargetResult(body: $body, critBody: $critBody, head: $head, critHead: $critHead, '
      'averageHit: $averageHit, burstDPS: $burstDPS, sustainedDPS: $sustainedDPS, '
      'magazineDamage: $magazineDamage)';
}

/// One factor of the average hit. The factors multiply to `TargetResult.averageHit`;
/// `critsHeadshotsAndConditional` holds whatever the always-on factors don't explain.
@immutable
final class BreakdownStep {
  const BreakdownStep({required this.kind, required this.value});

  final BreakdownStepKind kind;
  final double value;

  BreakdownStepKind get id => kind;

  @override
  bool operator ==(Object other) =>
      other is BreakdownStep && other.kind == kind && other.value == value;

  @override
  int get hashCode => Object.hash(kind, value);

  @override
  String toString() => 'BreakdownStep(${kind.rawValue}: $value)';
}

/// Swift's `BreakdownStep.Kind`.
enum BreakdownStepKind {
  weaponDamage('weaponDamage'),
  conditionalWeaponDamage('conditionalWeaponDamage'),
  totalWeaponDamage('totalWeaponDamage'),
  amplified('amplified'),
  armorOrHealth('armorOrHealth'),
  outOfCover('outOfCover'),
  critsHeadshotsAndConditional('critsHeadshotsAndConditional');

  const BreakdownStepKind(this.rawValue);

  final String rawValue;
}

@immutable
final class DamageReport {
  const DamageReport({
    required this.results,
    required this.breakdowns,
    required this.effectiveCritChance,
    required this.uncappedCritChance,
    required this.critChanceCap,
    required this.effectiveRPM,
    required this.effectiveMagazineSize,
    required this.effectiveReloadSeconds,
    required this.timeToEmptySeconds,
  });

  final Map<Target, TargetResult> results;
  final Map<Target, List<BreakdownStep>> breakdowns;
  final double effectiveCritChance;
  final double uncappedCritChance;
  final double critChanceCap;
  final double effectiveRPM;

  /// Average shots per magazine, after magazine size and refill modifiers.
  final double effectiveMagazineSize;
  final double effectiveReloadSeconds;

  /// Firing time of one full effective magazine at the effective rate of fire.
  final double timeToEmptySeconds;

  bool get critChanceIsCapped => uncappedCritChance > critChanceCap;

  /// Swift's `report[target]`.
  TargetResult operator [](Target target) {
    final result = results[target];
    if (result == null) {
      throw StateError(
        'DamageEngine computes every Target; missing ${target.rawValue}',
      );
    }
    return result;
  }

  /// Swift's `breakdown(for:)`.
  List<BreakdownStep> breakdown(Target target) {
    final steps = breakdowns[target];
    if (steps == null) {
      throw StateError(
        'DamageEngine computes a breakdown for every Target; missing ${target.rawValue}',
      );
    }
    return steps;
  }
}
