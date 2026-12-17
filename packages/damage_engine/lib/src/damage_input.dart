import 'package:collection/collection.dart';
import 'package:meta/meta.dart';

import 'json_coding.dart';
import 'modifier.dart';
import 'weapon_class.dart';

/// The stats a player enters. All percentages are percent points (`30` means 30 %) and are the
/// totals shown on the in-game Weapon Stats page, read outside of combat. Crit damage therefore
/// already includes the 25 % base, and headshot damage includes the weapon's built-in bonus.
@immutable
final class DamageInput {
  const DamageInput({
    required this.weaponClass,
    this.weaponName,
    required this.weaponDamage,
    required this.rpm,
    required this.magazineSize,
    required this.reloadSeconds,
    this.critChance = 0,
    this.critDamage = 25,
    this.headshotDamage = 0,
    this.damageToArmor = 0,
    this.damageToHealth = 0,
    this.damageToTargetOutOfCover = 0,
    this.weaponDamageBonusOnCard = 0,
    this.totalWeaponDamage = 0,
    this.amplifiedDamage = 0,
    this.accuracy = 100,
    this.headshotRate = 0,
    this.armorShare = 60,
    this.outOfCoverShare = 70,
  });

  /// Decodes what the iOS app saves. Only `weaponName` and `accuracy` may be missing; every
  /// other key is required. `nonConformingFloats` reads infinity and NaN written as strings, as
  /// the share links do.
  factory DamageInput.fromJson(
    Map<String, dynamic> json, {
    NonConformingFloatStrategy? nonConformingFloats,
  }) {
    final container = JsonObject(json);
    double number(Object value) => decodeDouble(value, nonConformingFloats);
    return DamageInput(
      weaponClass: container.decode('weaponClass', WeaponClass.fromJson),
      // Builds 11 and 12 had no gun picker: their state means no gun was picked.
      weaponName: container.decodeIfPresent('weaponName', decodeString),
      weaponDamage: container.decode('weaponDamage', number),
      rpm: container.decode('rpm', number),
      magazineSize: container.decode('magazineSize', number),
      reloadSeconds: container.decode('reloadSeconds', number),
      critChance: container.decode('critChance', number),
      critDamage: container.decode('critDamage', number),
      headshotDamage: container.decode('headshotDamage', number),
      damageToArmor: container.decode('damageToArmor', number),
      damageToHealth: container.decode('damageToHealth', number),
      damageToTargetOutOfCover: container.decode(
        'damageToTargetOutOfCover',
        number,
      ),
      weaponDamageBonusOnCard: container.decode(
        'weaponDamageBonusOnCard',
        number,
      ),
      totalWeaponDamage: container.decode('totalWeaponDamage', number),
      amplifiedDamage: container.decode('amplifiedDamage', number),
      // Builds 11 and 12 saved no accuracy; they computed as if every shot hit.
      accuracy: container.decodeIfPresent('accuracy', number) ?? 100,
      headshotRate: container.decode('headshotRate', number),
      armorShare: container.decode('armorShare', number),
      outOfCoverShare: container.decode('outOfCoverShare', number),
    );
  }

  static const example = DamageInput(
    weaponClass: WeaponClass.assaultRifle,
    weaponDamage: 5000,
    rpm: 650,
    magazineSize: 30,
    reloadSeconds: 2.17,
    critChance: 30,
    critDamage: 80,
    headshotDamage: 110,
    damageToArmor: 8,
    damageToHealth: 5,
    damageToTargetOutOfCover: 10,
  );

  final WeaponClass weaponClass;

  /// The gun from `WeaponCatalog` whose base stats were filled in, `null` when none was picked.
  final String? weaponName;
  final double weaponDamage;
  final double rpm;
  final double magazineSize;
  final double reloadSeconds;

  final double critChance;
  final double critDamage;
  final double headshotDamage;

  final double damageToArmor;
  final double damageToHealth;
  final double damageToTargetOutOfCover;

  /// The weapon damage pool already baked into `weaponDamage`. Only needed to rescale
  /// conditional weapon damage talents, which join that same additive pool.
  final double weaponDamageBonusOnCard;
  final double totalWeaponDamage;
  final double amplifiedDamage;

  /// Share of shots that hit. Scales DPS and magazine damage, not the damage of a hit.
  final double accuracy;
  final double headshotRate;
  final double armorShare;
  final double outOfCoverShare;

  /// Swift's `input[field]`.
  double operator [](InputField field) => switch (field) {
    InputField.weaponDamage => weaponDamage,
    InputField.rpm => rpm,
    InputField.magazineSize => magazineSize,
    InputField.reloadSeconds => reloadSeconds,
    InputField.critChance => critChance,
    InputField.critDamage => critDamage,
    InputField.headshotDamage => headshotDamage,
    InputField.damageToArmor => damageToArmor,
    InputField.damageToHealth => damageToHealth,
    InputField.damageToTargetOutOfCover => damageToTargetOutOfCover,
    InputField.weaponDamageBonusOnCard => weaponDamageBonusOnCard,
    InputField.totalWeaponDamage => totalWeaponDamage,
    InputField.amplifiedDamage => amplifiedDamage,
    InputField.accuracy => accuracy,
    InputField.headshotRate => headshotRate,
    InputField.armorShare => armorShare,
    InputField.outOfCoverShare => outOfCoverShare,
  };

  /// Swift's `input[field] = value`, as a copy.
  DamageInput copyWithField(InputField field, double value) => switch (field) {
    InputField.weaponDamage => copyWith(weaponDamage: value),
    InputField.rpm => copyWith(rpm: value),
    InputField.magazineSize => copyWith(magazineSize: value),
    InputField.reloadSeconds => copyWith(reloadSeconds: value),
    InputField.critChance => copyWith(critChance: value),
    InputField.critDamage => copyWith(critDamage: value),
    InputField.headshotDamage => copyWith(headshotDamage: value),
    InputField.damageToArmor => copyWith(damageToArmor: value),
    InputField.damageToHealth => copyWith(damageToHealth: value),
    InputField.damageToTargetOutOfCover => copyWith(
      damageToTargetOutOfCover: value,
    ),
    InputField.weaponDamageBonusOnCard => copyWith(
      weaponDamageBonusOnCard: value,
    ),
    InputField.totalWeaponDamage => copyWith(totalWeaponDamage: value),
    InputField.amplifiedDamage => copyWith(amplifiedDamage: value),
    InputField.accuracy => copyWith(accuracy: value),
    InputField.headshotRate => copyWith(headshotRate: value),
    InputField.armorShare => copyWith(armorShare: value),
    InputField.outOfCoverShare => copyWith(outOfCoverShare: value),
  };

  /// `weaponName` is a function so the gun can also be dropped: `copyWith(weaponName: () => null)`.
  DamageInput copyWith({
    WeaponClass? weaponClass,
    String? Function()? weaponName,
    double? weaponDamage,
    double? rpm,
    double? magazineSize,
    double? reloadSeconds,
    double? critChance,
    double? critDamage,
    double? headshotDamage,
    double? damageToArmor,
    double? damageToHealth,
    double? damageToTargetOutOfCover,
    double? weaponDamageBonusOnCard,
    double? totalWeaponDamage,
    double? amplifiedDamage,
    double? accuracy,
    double? headshotRate,
    double? armorShare,
    double? outOfCoverShare,
  }) => DamageInput(
    weaponClass: weaponClass ?? this.weaponClass,
    weaponName: weaponName == null ? this.weaponName : weaponName(),
    weaponDamage: weaponDamage ?? this.weaponDamage,
    rpm: rpm ?? this.rpm,
    magazineSize: magazineSize ?? this.magazineSize,
    reloadSeconds: reloadSeconds ?? this.reloadSeconds,
    critChance: critChance ?? this.critChance,
    critDamage: critDamage ?? this.critDamage,
    headshotDamage: headshotDamage ?? this.headshotDamage,
    damageToArmor: damageToArmor ?? this.damageToArmor,
    damageToHealth: damageToHealth ?? this.damageToHealth,
    damageToTargetOutOfCover:
        damageToTargetOutOfCover ?? this.damageToTargetOutOfCover,
    weaponDamageBonusOnCard:
        weaponDamageBonusOnCard ?? this.weaponDamageBonusOnCard,
    totalWeaponDamage: totalWeaponDamage ?? this.totalWeaponDamage,
    amplifiedDamage: amplifiedDamage ?? this.amplifiedDamage,
    accuracy: accuracy ?? this.accuracy,
    headshotRate: headshotRate ?? this.headshotRate,
    armorShare: armorShare ?? this.armorShare,
    outOfCoverShare: outOfCoverShare ?? this.outOfCoverShare,
  );

  /// Every field that holds an invalid value, in `InputField` order.
  List<InputIssue> get issues => [
    for (final field in InputField.values) ?_issue(field),
  ];

  InputIssue? _issue(InputField field) {
    final value = this[field];
    if (!value.isFinite) {
      return InputIssue(field: field, problem: InputIssueProblem.notANumber);
    }
    if (field.mustBePositive && value <= 0) {
      return InputIssue(
        field: field,
        problem: InputIssueProblem.mustBePositive,
      );
    }
    if (!field.allowedRange.contains(value)) {
      return InputIssue(
        field: field,
        problem: InputIssueProblem.outOfRange(field.allowedRange),
      );
    }
    return null;
  }

  /// The keys and order of Swift's synthesized `encode(to:)`; a missing gun is left out.
  /// Without `nonConformingFloats`, an infinite or NaN value stays a double, which `jsonEncode`
  /// rejects like Swift's default `JSONEncoder` does.
  Map<String, dynamic> toJson({
    NonConformingFloatStrategy? nonConformingFloats,
  }) {
    Object number(double value) => nonConformingFloats?.encode(value) ?? value;
    return {
      'weaponClass': weaponClass.toJson(),
      'weaponName': ?weaponName,
      'weaponDamage': number(weaponDamage),
      'rpm': number(rpm),
      'magazineSize': number(magazineSize),
      'reloadSeconds': number(reloadSeconds),
      'critChance': number(critChance),
      'critDamage': number(critDamage),
      'headshotDamage': number(headshotDamage),
      'damageToArmor': number(damageToArmor),
      'damageToHealth': number(damageToHealth),
      'damageToTargetOutOfCover': number(damageToTargetOutOfCover),
      'weaponDamageBonusOnCard': number(weaponDamageBonusOnCard),
      'totalWeaponDamage': number(totalWeaponDamage),
      'amplifiedDamage': number(amplifiedDamage),
      'accuracy': number(accuracy),
      'headshotRate': number(headshotRate),
      'armorShare': number(armorShare),
      'outOfCoverShare': number(outOfCoverShare),
    };
  }

  @override
  bool operator ==(Object other) =>
      other is DamageInput &&
      other.weaponClass == weaponClass &&
      other.weaponName == weaponName &&
      other.weaponDamage == weaponDamage &&
      other.rpm == rpm &&
      other.magazineSize == magazineSize &&
      other.reloadSeconds == reloadSeconds &&
      other.critChance == critChance &&
      other.critDamage == critDamage &&
      other.headshotDamage == headshotDamage &&
      other.damageToArmor == damageToArmor &&
      other.damageToHealth == damageToHealth &&
      other.damageToTargetOutOfCover == damageToTargetOutOfCover &&
      other.weaponDamageBonusOnCard == weaponDamageBonusOnCard &&
      other.totalWeaponDamage == totalWeaponDamage &&
      other.amplifiedDamage == amplifiedDamage &&
      other.accuracy == accuracy &&
      other.headshotRate == headshotRate &&
      other.armorShare == armorShare &&
      other.outOfCoverShare == outOfCoverShare;

  @override
  int get hashCode => Object.hash(
    weaponClass,
    weaponName,
    weaponDamage,
    rpm,
    magazineSize,
    reloadSeconds,
    critChance,
    critDamage,
    headshotDamage,
    damageToArmor,
    damageToHealth,
    damageToTargetOutOfCover,
    weaponDamageBonusOnCard,
    totalWeaponDamage,
    amplifiedDamage,
    accuracy,
    headshotRate,
    armorShare,
    outOfCoverShare,
  );

  @override
  String toString() => 'DamageInput(${toJson()})';
}

enum InputField {
  weaponDamage('weaponDamage'),
  rpm('rpm'),
  magazineSize('magazineSize'),
  reloadSeconds('reloadSeconds'),
  critChance('critChance'),
  critDamage('critDamage'),
  headshotDamage('headshotDamage'),
  damageToArmor('damageToArmor'),
  damageToHealth('damageToHealth'),
  damageToTargetOutOfCover('damageToTargetOutOfCover'),
  weaponDamageBonusOnCard('weaponDamageBonusOnCard'),
  totalWeaponDamage('totalWeaponDamage'),
  amplifiedDamage('amplifiedDamage'),
  accuracy('accuracy'),
  headshotRate('headshotRate'),
  armorShare('armorShare'),
  outOfCoverShare('outOfCoverShare');

  const InputField(this.rawValue);

  final String rawValue;

  String get id => rawValue;

  ClosedRange get allowedRange => switch (this) {
    InputField.accuracy ||
    InputField.headshotRate ||
    InputField.armorShare ||
    InputField.outOfCoverShare ||
    InputField.critChance => const ClosedRange(0, 100),
    _ => const ClosedRange(0, double.maxFinite),
  };

  bool get mustBePositive => switch (this) {
    InputField.weaponDamage ||
    InputField.rpm ||
    InputField.magazineSize => true,
    _ => false,
  };

  String toJson() => rawValue;
}

/// Swift's `ClosedRange<Double>`: `lowerBound...upperBound`, both included.
@immutable
final class ClosedRange {
  const ClosedRange(this.lowerBound, this.upperBound);

  final double lowerBound;
  final double upperBound;

  bool contains(double value) => lowerBound <= value && value <= upperBound;

  @override
  bool operator ==(Object other) =>
      other is ClosedRange &&
      other.lowerBound == lowerBound &&
      other.upperBound == upperBound;

  @override
  int get hashCode => Object.hash(lowerBound, upperBound);

  @override
  String toString() => '$lowerBound...$upperBound';
}

@immutable
final class InputIssue {
  const InputIssue({required this.field, required this.problem});

  final InputField field;
  final InputIssueProblem problem;

  @override
  bool operator ==(Object other) =>
      other is InputIssue && other.field == field && other.problem == problem;

  @override
  int get hashCode => Object.hash(field, problem);

  @override
  String toString() => 'InputIssue(${field.rawValue}: $problem)';
}

/// Swift's `InputIssue.Problem`. Build one with `InputIssueProblem.mustBePositive`,
/// `.outOfRange(range)` or `.notANumber`; tell them apart with a switch over the subclasses.
@immutable
sealed class InputIssueProblem {
  const InputIssueProblem();

  const factory InputIssueProblem.outOfRange(ClosedRange range) =
      OutOfRangeProblem;

  static const mustBePositive = MustBePositiveProblem();
  static const notANumber = NotANumberProblem();
}

final class MustBePositiveProblem extends InputIssueProblem {
  const MustBePositiveProblem();

  @override
  bool operator ==(Object other) => other is MustBePositiveProblem;

  @override
  int get hashCode => (MustBePositiveProblem).hashCode;

  @override
  String toString() => 'mustBePositive';
}

final class OutOfRangeProblem extends InputIssueProblem {
  const OutOfRangeProblem(this.range);

  final ClosedRange range;

  @override
  bool operator ==(Object other) =>
      other is OutOfRangeProblem && other.range == range;

  @override
  int get hashCode => Object.hash(OutOfRangeProblem, range);

  @override
  String toString() => 'outOfRange($range)';
}

final class NotANumberProblem extends InputIssueProblem {
  const NotANumberProblem();

  @override
  bool operator ==(Object other) => other is NotANumberProblem;

  @override
  int get hashCode => (NotANumberProblem).hashCode;

  @override
  String toString() => 'notANumber';
}

/// Thrown by `DamageEngine.evaluate` with every issue of the input.
@immutable
final class InvalidInputError implements Exception {
  const InvalidInputError({required this.issues});

  final List<InputIssue> issues;

  @override
  bool operator ==(Object other) =>
      other is InvalidInputError &&
      const ListEquality<InputIssue>().equals(other.issues, issues);

  @override
  int get hashCode => const ListEquality<InputIssue>().hash(issues);

  @override
  String toString() => 'InvalidInputError($issues)';
}

@immutable
final class ModelOptions {
  const ModelOptions({
    this.overdrive = OverdriveEvent.none,
    this.totalWeaponDamageIsSeparateMultiplier = true,
  });

  /// Builds 11 and 12 saved a Redline on/off switch, `redlineOverdrive`, instead of `overdrive`.
  /// Options with neither key are rejected.
  factory ModelOptions.fromJson(Map<String, dynamic> json) {
    final container = JsonObject(json);
    final totalWeaponDamageIsSeparateMultiplier = container.decode(
      'totalWeaponDamageIsSeparateMultiplier',
      decodeBool,
    );
    final overdrive =
        container.decodeIfPresent('overdrive', OverdriveEvent.fromJson) ??
        (container.decode('redlineOverdrive', decodeBool)
            ? OverdriveEvent.redline
            : OverdriveEvent.none);
    return ModelOptions(
      overdrive: overdrive,
      totalWeaponDamageIsSeparateMultiplier:
          totalWeaponDamageIsSeparateMultiplier,
    );
  }

  static const double standardCritChanceCap = 60;

  final OverdriveEvent overdrive;

  /// Most community sources multiply total weapon damage separately; some fold it into the
  /// weapon damage pool. Kept switchable until the game settles it.
  final bool totalWeaponDamageIsSeparateMultiplier;

  double get critChanceCap => overdrive.critChanceCap ?? standardCritChanceCap;

  ModelOptions copyWith({
    OverdriveEvent? overdrive,
    bool? totalWeaponDamageIsSeparateMultiplier,
  }) => ModelOptions(
    overdrive: overdrive ?? this.overdrive,
    totalWeaponDamageIsSeparateMultiplier:
        totalWeaponDamageIsSeparateMultiplier ??
        this.totalWeaponDamageIsSeparateMultiplier,
  );

  /// Always the current format: the legacy `redlineOverdrive` key is never written.
  Map<String, dynamic> toJson() => {
    'overdrive': overdrive.toJson(),
    'totalWeaponDamageIsSeparateMultiplier':
        totalWeaponDamageIsSeparateMultiplier,
  };

  @override
  bool operator ==(Object other) =>
      other is ModelOptions &&
      other.overdrive == overdrive &&
      other.totalWeaponDamageIsSeparateMultiplier ==
          totalWeaponDamageIsSeparateMultiplier;

  @override
  int get hashCode =>
      Object.hash(overdrive, totalWeaponDamageIsSeparateMultiplier);

  @override
  String toString() => 'ModelOptions(${toJson()})';
}

/// A global overdrive event. Like djtickle's calculator, the event's bonuses are applied on top
/// of the entered stats, so stats are entered without them.
enum OverdriveEvent {
  none('none'),
  redline('redline'),
  deadeye('deadeye'),
  vanguard('vanguard');

  const OverdriveEvent(this.rawValue);

  static OverdriveEvent fromRaw(String rawValue) => enumFromRaw(
    values,
    rawValue,
    (value) => value.rawValue,
    'OverdriveEvent',
  );

  static OverdriveEvent fromJson(Object? json) => decodeEnum(json, fromRaw);

  final String rawValue;

  String get id => rawValue;

  /// Unconditional bonuses in percent points. Weapon damage joins the additive weapon damage
  /// pool like a conditional weapon damage talent.
  Map<Bucket, double> get bonuses => switch (this) {
    OverdriveEvent.none => const {},
    OverdriveEvent.redline => const {
      Bucket.critChance: 25,
      Bucket.critDamage: 50,
      Bucket.magazineSize: 25,
      Bucket.reloadSpeed: 25,
    },
    OverdriveEvent.deadeye => const {
      Bucket.headshotDamage: 60,
      Bucket.weaponDamage: 30,
    },
    OverdriveEvent.vanguard => const {Bucket.reloadSpeed: 50},
  };

  /// The raised crit chance cap during the event, `null` where the standard cap applies.
  double? get critChanceCap => switch (this) {
    OverdriveEvent.redline => 85,
    OverdriveEvent.none ||
    OverdriveEvent.deadeye ||
    OverdriveEvent.vanguard => null,
  };

  String toJson() => rawValue;
}
