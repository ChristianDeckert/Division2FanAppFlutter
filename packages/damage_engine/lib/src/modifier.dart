import 'dart:math' as math;

import 'package:collection/collection.dart';
import 'package:meta/meta.dart';

import 'gear_slot.dart';
import 'json_coding.dart';
import 'weapon_class.dart';

enum Bucket {
  weaponDamage('weaponDamage'),
  totalWeaponDamage('totalWeaponDamage'),
  amplified('amplified'),
  critChance('critChance'),
  critDamage('critDamage'),
  headshotDamage('headshotDamage'),
  damageToArmor('damageToArmor'),
  damageToHealth('damageToHealth'),
  damageToTargetOutOfCover('damageToTargetOutOfCover'),
  rateOfFire('rateOfFire'),
  magazineSize('magazineSize'),
  reloadSpeed('reloadSpeed'),

  /// Chance in percent that a fired bullet puts two rounds back into the magazine (Paradox).
  magazineRefillChance('magazineRefillChance');

  const Bucket(this.rawValue);

  static Bucket fromRaw(String rawValue) =>
      enumFromRaw(values, rawValue, (value) => value.rawValue, 'Bucket');

  static Bucket fromJson(Object? json) => decodeEnum(json, fromRaw);

  final String rawValue;

  /// Buckets that change how often or how long you fire, not what a single hit deals.
  /// A per-hit condition cannot apply to them.
  bool get isPerHit => switch (this) {
    Bucket.critChance ||
    Bucket.rateOfFire ||
    Bucket.magazineSize ||
    Bucket.reloadSpeed ||
    Bucket.magazineRefillChance => false,
    _ => true,
  };
}

enum HitCondition {
  always('always'),
  headshotOnly('headshotOnly'),
  vsArmor('vsArmor'),
  vsHealth('vsHealth'),
  outOfCoverOnly('outOfCoverOnly');

  const HitCondition(this.rawValue);

  static HitCondition fromRaw(String rawValue) =>
      enumFromRaw(values, rawValue, (value) => value.rawValue, 'HitCondition');

  static HitCondition fromJson(Object? json) => decodeEnum(json, fromRaw);

  final String rawValue;
}

@immutable
final class Effect {
  const Effect({
    required this.bucket,
    required this.value,
    this.condition = HitCondition.always,
    this.scalesWithStacks = true,
  });

  /// `condition` and `scalesWithStacks` may be missing; they default to `always` and `true`.
  factory Effect.fromJson(Map<String, dynamic> json) {
    final container = JsonObject(json);
    return Effect(
      bucket: container.decode('bucket', Bucket.fromJson),
      value: container.decode('value', decodeDouble),
      condition:
          container.decodeIfPresent('condition', HitCondition.fromJson) ??
          HitCondition.always,
      scalesWithStacks:
          container.decodeIfPresent('scalesWithStacks', decodeBool) ?? true,
    );
  }

  final Bucket bucket;
  final double value;
  final HitCondition condition;
  final bool scalesWithStacks;

  @override
  bool operator ==(Object other) =>
      other is Effect &&
      other.bucket == bucket &&
      other.value == value &&
      other.condition == condition &&
      other.scalesWithStacks == scalesWithStacks;

  @override
  int get hashCode => Object.hash(bucket, value, condition, scalesWithStacks);

  @override
  String toString() => 'Effect(${bucket.rawValue}, $value, ${condition.rawValue})';
}

/// One way to run a modifier: "Normal"/"Perfect" for talents, "4-piece"/"+ chest"/... for gear
/// sets. Each variant carries its own values because upgrades change both value and stack cap.
@immutable
final class ModifierVariant {
  const ModifierVariant({
    required this.id,
    required this.label,
    required this.effects,
    this.maxStacks = 1,
    required this.occupies,
  });

  /// Every key is required, `maxStacks` and `occupies` included.
  factory ModifierVariant.fromJson(Map<String, dynamic> json) {
    final container = JsonObject(json);
    return ModifierVariant(
      id: container.decode('id', decodeString),
      label: container.decode('label', decodeString),
      effects: container.decode(
        'effects',
        (value) => decodeList(value, _decodeEffect),
      ),
      maxStacks: container.decode('maxStacks', decodeInt),
      occupies: container.decode(
        'occupies',
        (value) => decodeList(value, GearSlot.fromJson),
      ),
    );
  }

  final String id;
  final String label;
  final List<Effect> effects;
  final int maxStacks;

  /// The loadout slots this variant takes. Variants of one modifier can differ: a gear set's
  /// "+ chest" also takes the chest talent slot.
  final List<GearSlot> occupies;

  bool get isStacking => maxStacks > 1;

  @override
  bool operator ==(Object other) =>
      other is ModifierVariant &&
      other.id == id &&
      other.label == label &&
      const ListEquality<Effect>().equals(other.effects, effects) &&
      other.maxStacks == maxStacks &&
      const ListEquality<GearSlot>().equals(other.occupies, occupies);

  @override
  int get hashCode => Object.hash(
    id,
    label,
    const ListEquality<Effect>().hash(effects),
    maxStacks,
    const ListEquality<GearSlot>().hash(occupies),
  );
}

Effect _decodeEffect(Object value) => Effect.fromJson(decodeObject(value));

@immutable
final class ModifierDefinition {
  const ModifierDefinition({
    required this.id,
    required this.name,
    required this.kind,
    required this.summary,
    this.stackLabel,
    this.defaultStacks,
    required this.variants,
    this.weaponClasses,
    required this.patch,
    required this.sourceIDs,
    required this.confidence,
    this.note,
    this.combinesWith,
    this.ramp,
  });

  factory ModifierDefinition.fromJson(Map<String, dynamic> json) {
    final container = JsonObject(json);
    return ModifierDefinition(
      id: container.decode('id', decodeString),
      name: container.decode('name', decodeString),
      kind: container.decode('kind', ModifierDefinitionKind.fromJson),
      summary: container.decode('summary', decodeString),
      stackLabel: container.decodeIfPresent('stackLabel', decodeString),
      defaultStacks: container.decodeIfPresent('defaultStacks', decodeInt),
      variants: container.decode(
        'variants',
        (value) => decodeList(
          value,
          (element) => ModifierVariant.fromJson(decodeObject(element)),
        ),
      ),
      weaponClasses: container.decodeIfPresent(
        'weaponClasses',
        (value) => decodeList(value, WeaponClass.fromJson),
      ),
      patch: container.decode('patch', decodeString),
      sourceIDs: container.decode(
        'sourceIDs',
        (value) => decodeList(value, decodeString),
      ),
      confidence: container.decode(
        'confidence',
        ModifierDefinitionConfidence.fromJson,
      ),
      note: container.decodeIfPresent('note', decodeString),
      combinesWith: container.decodeIfPresent(
        'combinesWith',
        (value) => decodeList(value, decodeString),
      ),
      ramp: container.decodeIfPresent(
        'ramp',
        (value) => StackRamp.fromJson(decodeObject(value)),
      ),
    );
  }

  final String id;
  final String name;
  final ModifierDefinitionKind kind;
  final String summary;
  final String? stackLabel;

  /// Typical stack count when switched on; maximum when absent. Set where the maximum is
  /// rarely held for long (e.g. Optimist scales over the magazine).
  final int? defaultStacks;
  final List<ModifierVariant> variants;

  /// `null` when the modifier fits every weapon class.
  final List<WeaponClass>? weaponClasses;
  final String patch;
  final List<String> sourceIDs;
  final ModifierDefinitionConfidence confidence;
  final String? note;

  /// Entries for other parts of the same item that are active at the same time (Memento's
  /// trophies and its short-term buff). They share slots without replacing each other.
  final List<String>? combinesWith;

  /// How the stacks build up during continuous fire, for `DamageTimeline`. Without one, the
  /// selected stacks apply from the first shot.
  final StackRamp? ramp;

  ModifierVariant get defaultVariant => variants[0];

  ModifierVariant? variant({required String id}) =>
      variants.firstWhereOrNull((variant) => variant.id == id);

  /// Swift's `initialStacks(for:)`.
  int initialStacks(ModifierVariant variant) =>
      math.min(defaultStacks ?? variant.maxStacks, variant.maxStacks);

  Bucket get primaryBucket => defaultVariant.effects[0].bucket;

  bool applies({required WeaponClass to}) =>
      weaponClasses?.contains(to) ?? true;

  /// Swift's `combines(with:)`.
  bool combines(ModifierDefinition other) =>
      combinesWith?.contains(other.id) == true;

  @override
  bool operator ==(Object other) =>
      other is ModifierDefinition &&
      other.id == id &&
      other.name == name &&
      other.kind == kind &&
      other.summary == summary &&
      other.stackLabel == stackLabel &&
      other.defaultStacks == defaultStacks &&
      const ListEquality<ModifierVariant>().equals(other.variants, variants) &&
      const ListEquality<WeaponClass>().equals(
        other.weaponClasses,
        weaponClasses,
      ) &&
      other.patch == patch &&
      const ListEquality<String>().equals(other.sourceIDs, sourceIDs) &&
      other.confidence == confidence &&
      other.note == note &&
      const ListEquality<String>().equals(other.combinesWith, combinesWith) &&
      other.ramp == ramp;

  @override
  int get hashCode => Object.hash(
    id,
    name,
    kind,
    summary,
    stackLabel,
    defaultStacks,
    const ListEquality<ModifierVariant>().hash(variants),
    const ListEquality<WeaponClass>().hash(weaponClasses),
    patch,
    const ListEquality<String>().hash(sourceIDs),
    confidence,
    note,
    const ListEquality<String>().hash(combinesWith),
    ramp,
  );

  @override
  String toString() => 'ModifierDefinition($id)';
}

/// Swift's `ModifierDefinition.Kind`.
enum ModifierDefinitionKind {
  weaponTalent('weaponTalent'),
  gearTalent('gearTalent'),
  gearSet('gearSet'),
  exoticWeapon('exoticWeapon'),
  exoticGear('exoticGear'),
  augment('augment');

  const ModifierDefinitionKind(this.rawValue);

  static ModifierDefinitionKind fromRaw(String rawValue) => enumFromRaw(
    values,
    rawValue,
    (value) => value.rawValue,
    'ModifierDefinition.Kind',
  );

  static ModifierDefinitionKind fromJson(Object? json) =>
      decodeEnum(json, fromRaw);

  final String rawValue;
}

/// Swift's `ModifierDefinition.Confidence`.
enum ModifierDefinitionConfidence {
  official('official'),
  community('community'),
  disputed('disputed');

  const ModifierDefinitionConfidence(this.rawValue);

  static ModifierDefinitionConfidence fromRaw(String rawValue) => enumFromRaw(
    values,
    rawValue,
    (value) => value.rawValue,
    'ModifierDefinition.Confidence',
  );

  static ModifierDefinitionConfidence fromJson(Object? json) =>
      decodeEnum(json, fromRaw);

  final String rawValue;
}

/// What the app persists: a modifier id, the chosen variant and its stack count.
@immutable
final class ModifierSelection {
  const ModifierSelection({
    required this.modifierID,
    required this.variantID,
    required this.stacks,
  });

  factory ModifierSelection.fromJson(Map<String, dynamic> json) {
    final container = JsonObject(json);
    return ModifierSelection(
      modifierID: container.decode('modifierID', decodeString),
      variantID: container.decode('variantID', decodeString),
      stacks: container.decode('stacks', decodeInt),
    );
  }

  final String modifierID;
  final String variantID;
  final int stacks;

  String get id => modifierID;

  /// The modifier id is fixed, as in Swift; only the variant and the stacks change.
  ModifierSelection copyWith({String? variantID, int? stacks}) =>
      ModifierSelection(
        modifierID: modifierID,
        variantID: variantID ?? this.variantID,
        stacks: stacks ?? this.stacks,
      );

  Map<String, dynamic> toJson() => {
    'modifierID': modifierID,
    'variantID': variantID,
    'stacks': stacks,
  };

  @override
  bool operator ==(Object other) =>
      other is ModifierSelection &&
      other.modifierID == modifierID &&
      other.variantID == variantID &&
      other.stacks == stacks;

  @override
  int get hashCode => Object.hash(modifierID, variantID, stacks);

  @override
  String toString() => 'ModifierSelection($modifierID/$variantID × $stacks)';
}

/// A selection resolved against the catalog, ready for the engine.
@immutable
final class ActiveModifier {
  /// Clamps `stacks` to the variant's range; a variant without stacks always counts once.
  ActiveModifier({
    required this.definition,
    required this.variant,
    required int stacks,
  }) : stacks = variant.isStacking
           ? math.min(math.max(stacks, 0), variant.maxStacks)
           : 1;

  final ModifierDefinition definition;
  final ModifierVariant variant;
  final int stacks;

  /// `stacks` can be fractional: the timeline uses the expected stack count while it builds up.
  double value({required Effect of, required double stacks}) =>
      of.scalesWithStacks ? of.value * stacks : of.value;

  @override
  bool operator ==(Object other) =>
      other is ActiveModifier &&
      other.definition == definition &&
      other.variant == variant &&
      other.stacks == stacks;

  @override
  int get hashCode => Object.hash(definition, variant, stacks);

  @override
  String toString() =>
      'ActiveModifier(${definition.id}/${variant.id} × $stacks)';
}

/// How a stacking modifier gains stacks while firing. The timeline caps the stacks at the ones
/// the user selected and keeps them through reloads (decay is not modeled).
@immutable
final class StackRamp {
  const StackRamp({required this.per, required this.amount});

  factory StackRamp.fromJson(Map<String, dynamic> json) {
    final container = JsonObject(json);
    return StackRamp(
      per: container.decode('per', StackRampTrigger.fromJson),
      amount: container.decode('amount', decodeDouble),
    );
  }

  final StackRampTrigger per;

  /// Stacks gained per trigger. Below 1 when several triggers make one stack.
  final double amount;

  @override
  bool operator ==(Object other) =>
      other is StackRamp && other.per == per && other.amount == amount;

  @override
  int get hashCode => Object.hash(per, amount);

  @override
  String toString() => 'StackRamp(${per.rawValue}: $amount)';
}

/// Swift's `StackRamp.Trigger`.
enum StackRampTrigger {
  /// Every shot fired, hit or miss.
  shot('shot'),
  hit('hit'),
  crit('crit'),
  headshot('headshot'),

  /// Every completed reload.
  reload('reload'),

  /// Every hit before the last completed reload: stacks gathered while firing that only pay
  /// out on reload (Breaking Point).
  reloadedHit('reloadedHit'),

  /// Every second since the first shot, reloads included.
  second('second'),

  /// Every second spent firing; reloads pause it.
  firingSecond('firingSecond');

  const StackRampTrigger(this.rawValue);

  static StackRampTrigger fromRaw(String rawValue) => enumFromRaw(
    values,
    rawValue,
    (value) => value.rawValue,
    'StackRamp.Trigger',
  );

  static StackRampTrigger fromJson(Object? json) => decodeEnum(json, fromRaw);

  final String rawValue;
}
