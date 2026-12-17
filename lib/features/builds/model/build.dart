import 'package:collection/collection.dart';
import 'package:damage_engine/damage_engine.dart';
import 'package:flutter/foundation.dart' show immutable;

import 'package:damage_engine/json_decoding.dart';

/// One of the four build slots of the calculator. The raw values are the JSON keys and values.
enum BuildSlot {
  a('A'),
  b('B'),
  c('C'),
  d('D');

  const BuildSlot(this.rawValue);

  /// Throws a `DecodingError` for anything but A–D, as Swift's `Codable` raw value enum does.
  static BuildSlot fromRaw(String rawValue) =>
      values.firstWhereOrNull((slot) => slot.rawValue == rawValue) ??
      (throw DecodingError(
        DecodingErrorKind.dataCorrupted,
        'Cannot initialize BuildSlot from invalid String value $rawValue',
      ));

  final String rawValue;

  String get id => rawValue;

  String toJson() => rawValue;
}

/// A full calculator setup with an optional name given by the player. The target is not part of
/// a build: it stays the same when switching builds.
///
/// The JSON is Swift's synthesized `Codable` form, also the payload of share links exchanged with
/// the iOS app: `{"name"?, "input", "selections", "options"}`, `name` left out when there is none.
@immutable
final class Build {
  const Build({this.name, required this.input, required this.selections, required this.options});

  /// `nonConformingFloats` reads infinity and NaN written as strings, as the share links do.
  factory Build.fromJson(Map<String, dynamic> json, {NonConformingFloatStrategy? nonConformingFloats}) {
    final fields = JsonObject(json);
    return Build(
      name: fields.decodeIfPresent('name', decodeString),
      input: fields.decode(
        'input',
        (value) => DamageInput.fromJson(decodeObject(value), nonConformingFloats: nonConformingFloats),
      ),
      selections: fields.decode(
        'selections',
        (value) => decodeList(value, (element) => ModifierSelection.fromJson(decodeObject(element))),
      ),
      options: fields.decode('options', (value) => ModelOptions.fromJson(decodeObject(value))),
    );
  }

  static const example = Build(input: DamageInput.example, selections: [], options: ModelOptions());

  final String? name;
  final DamageInput input;
  final List<ModifierSelection> selections;
  final ModelOptions options;

  /// Trimmed; an empty name means no name.
  static String? normalizedName(String? name) {
    final trimmed = name?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  /// `name` is a function so the name can also be dropped: `copyWith(name: () => null)`.
  Build copyWith({
    String? Function()? name,
    DamageInput? input,
    List<ModifierSelection>? selections,
    ModelOptions? options,
  }) => Build(
    name: name == null ? this.name : name(),
    input: input ?? this.input,
    selections: selections ?? this.selections,
    options: options ?? this.options,
  );

  /// Drops modifiers missing from the catalog, modifiers that share a gear slot with an earlier
  /// one, and a gun missing from the gun list.
  ({Build build, BuildCleanup cleanup}) cleaned({required ModifierCatalog catalog, required WeaponCatalog weapons}) {
    final resolution = catalog.resolve(selections);
    final known = selections.where((selection) => !resolution.unknown.contains(selection)).toList();

    final slotCheck = catalog.removingSlotConflicts(from: known);

    var cleanedInput = input;
    String? unknownWeaponName;
    final weaponName = input.weaponName;
    if (weaponName != null && weapons.weapon(named: weaponName, of: input.weaponClass) == null) {
      unknownWeaponName = weaponName;
      cleanedInput = input.copyWith(weaponName: () => null);
    }
    return (
      build: copyWith(input: cleanedInput, selections: List.unmodifiable(slotCheck.kept)),
      cleanup: BuildCleanup(
        unknownSelections: resolution.unknown,
        switchedOff: List.unmodifiable(slotCheck.dropped),
        unknownWeaponName: unknownWeaponName,
      ),
    );
  }

  /// Without `nonConformingFloats`, an infinite or NaN input stays a double, which `jsonEncode`
  /// rejects like Swift's default `JSONEncoder` does.
  Map<String, dynamic> toJson({NonConformingFloatStrategy? nonConformingFloats}) => {
    'name': ?name,
    'input': input.toJson(nonConformingFloats: nonConformingFloats),
    'selections': [for (final selection in selections) selection.toJson()],
    'options': options.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      other is Build &&
      other.name == name &&
      other.input == input &&
      const ListEquality<ModifierSelection>().equals(other.selections, selections) &&
      other.options == options;

  @override
  int get hashCode => Object.hash(name, input, const ListEquality<ModifierSelection>().hash(selections), options);

  @override
  String toString() => 'Build(${toJson()})';
}

/// What a saved or imported build lost because the catalogs changed or its modifiers share a
/// gear slot.
@immutable
final class BuildCleanup {
  const BuildCleanup({this.unknownSelections = const [], this.switchedOff = const [], this.unknownWeaponName});

  final List<ModifierSelection> unknownSelections;
  final List<SlotConflict> switchedOff;

  /// A gun that is not in the gun list. Its values stay in the inputs.
  final String? unknownWeaponName;

  bool get isEmpty => unknownSelections.isEmpty && switchedOff.isEmpty && unknownWeaponName == null;

  @override
  bool operator ==(Object other) =>
      other is BuildCleanup &&
      const ListEquality<ModifierSelection>().equals(other.unknownSelections, unknownSelections) &&
      const ListEquality<SlotConflict>().equals(other.switchedOff, switchedOff) &&
      other.unknownWeaponName == unknownWeaponName;

  @override
  int get hashCode => Object.hash(
    const ListEquality<ModifierSelection>().hash(unknownSelections),
    const ListEquality<SlotConflict>().hash(switchedOff),
    unknownWeaponName,
  );
}

/// What the app saves under `calculatorBuilds.v2`: `{"version", "builds", "selectedSlot",
/// "selectedTarget"}`, with `builds` an object keyed by slot ("A"…"D").
@immutable
final class BuildsDocument {
  const BuildsDocument({
    this.version = currentVersion,
    required this.builds,
    required this.selectedSlot,
    required this.selectedTarget,
  });

  /// Every key is required. An unknown slot key fails, as it does in Swift.
  factory BuildsDocument.fromJson(Map<String, dynamic> json) {
    final fields = JsonObject(json);
    return BuildsDocument(
      version: fields.decode('version', decodeInt),
      builds: fields.decode('builds', _decodeBuilds),
      selectedSlot: fields.decode('selectedSlot', (value) => BuildSlot.fromRaw(decodeString(value))),
      selectedTarget: fields.decode('selectedTarget', Target.fromJson),
    );
  }

  static const currentVersion = 2;

  static const initial = BuildsDocument(builds: {}, selectedSlot: BuildSlot.a, selectedTarget: Target.mixed);

  final int version;

  /// Slots that hold a build. A missing slot is empty and shows the example build until edited.
  final Map<BuildSlot, Build> builds;
  final BuildSlot selectedSlot;
  final Target selectedTarget;

  static Map<BuildSlot, Build> _decodeBuilds(Object value) {
    final fields = JsonObject(decodeObject(value));
    return Map.unmodifiable({
      for (final key in fields.json.keys)
        decodingNested(key, () => BuildSlot.fromRaw(key)): fields.decode(
          key,
          (build) => Build.fromJson(decodeObject(build)),
        ),
    });
  }

  Map<String, dynamic> toJson() => {
    'version': version,
    'builds': {
      for (final slot in BuildSlot.values)
        if (builds[slot] case final build?) slot.rawValue: build.toJson(),
    },
    'selectedSlot': selectedSlot.toJson(),
    'selectedTarget': selectedTarget.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      other is BuildsDocument &&
      other.version == version &&
      const MapEquality<BuildSlot, Build>().equals(other.builds, builds) &&
      other.selectedSlot == selectedSlot &&
      other.selectedTarget == selectedTarget;

  @override
  int get hashCode =>
      Object.hash(version, const MapEquality<BuildSlot, Build>().hash(builds), selectedSlot, selectedTarget);
}
