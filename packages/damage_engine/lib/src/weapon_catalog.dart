import 'package:collection/collection.dart';
import 'package:meta/meta.dart';

import 'damage_input.dart';
import 'json_coding.dart';
import 'weapon_class.dart';

/// A gun with the base stats the calculator fills in. Generated from div2hub/game-data by the
/// iOS repo's `Scripts/import_weapons.py`; names are unique within a class.
@immutable
final class Weapon {
  const Weapon({
    required this.name,
    required this.weaponClass,
    required this.rarity,
    required this.rpm,
    required this.magazineSize,
    required this.reloadSeconds,
  });

  factory Weapon.fromJson(Map<String, dynamic> json) {
    final container = JsonObject(json);
    return Weapon(
      name: container.decode('name', decodeString),
      weaponClass: container.decode('weaponClass', WeaponClass.fromJson),
      rarity: container.decode('rarity', WeaponRarity.fromJson),
      rpm: container.decode('rpm', decodeDouble),
      magazineSize: container.decode('magazineSize', decodeDouble),
      reloadSeconds: container.decode('reloadSeconds', decodeDouble),
    );
  }

  final String name;
  final WeaponClass weaponClass;
  final WeaponRarity rarity;
  final double rpm;
  final double magazineSize;

  /// Zero for guns that never reload (Bullet King).
  final double reloadSeconds;

  String get id => '${weaponClass.rawValue}/$name';

  /// The base stats `input` no longer holds: rate of fire, magazine size or reload time.
  ///
  /// Swift's `editedFields(in:)`.
  List<InputField> editedFields(DamageInput input) => [
    if (input[InputField.rpm] != rpm) InputField.rpm,
    if (input[InputField.magazineSize] != magazineSize) InputField.magazineSize,
    if (input[InputField.reloadSeconds] != reloadSeconds)
      InputField.reloadSeconds,
  ];

  @override
  bool operator ==(Object other) =>
      other is Weapon &&
      other.name == name &&
      other.weaponClass == weaponClass &&
      other.rarity == rarity &&
      other.rpm == rpm &&
      other.magazineSize == magazineSize &&
      other.reloadSeconds == reloadSeconds;

  @override
  int get hashCode =>
      Object.hash(name, weaponClass, rarity, rpm, magazineSize, reloadSeconds);

  @override
  String toString() => 'Weapon($id)';
}

/// Swift's `Weapon.Rarity`.
enum WeaponRarity {
  regular('regular'),
  named('named'),
  exotic('exotic');

  const WeaponRarity(this.rawValue);

  static WeaponRarity fromRaw(String rawValue) =>
      enumFromRaw(values, rawValue, (value) => value.rawValue, 'Weapon.Rarity');

  static WeaponRarity fromJson(Object? json) => decodeEnum(json, fromRaw);

  final String rawValue;
}

/// The guns of `weapons.json`.
@immutable
final class WeaponCatalog {
  const WeaponCatalog({
    required this.dataDate,
    required this.source,
    required this.weapons,
  });

  factory WeaponCatalog.fromJson(Map<String, dynamic> json) {
    final container = JsonObject(json);
    return WeaponCatalog(
      dataDate: container.decode('dataDate', decodeString),
      source: container.decode(
        'source',
        (value) => WeaponCatalogSource.fromJson(decodeObject(value)),
      ),
      weapons: container.decode(
        'weapons',
        (value) => decodeList(
          value,
          (element) => Weapon.fromJson(decodeObject(element)),
        ),
      ),
    );
  }

  /// Decodes the text of `weapons.json`, which the app loads as a Flutter asset. Replaces
  /// Swift's `bundled()`: the package reads no files.
  factory WeaponCatalog.fromJsonString(String json) =>
      WeaponCatalog.fromJson(decodeJsonText(json));

  final String dataDate;
  final WeaponCatalogSource source;
  final List<Weapon> weapons;

  /// Swift's `weapons(of:)`, renamed because Dart can't overload the `weapons` field.
  List<Weapon> weaponsOf(WeaponClass weaponClass) =>
      weapons.where((weapon) => weapon.weaponClass == weaponClass).toList();

  /// Exact, case-sensitive name match.
  Weapon? weapon({required String named, required WeaponClass of}) =>
      weapons.firstWhereOrNull(
        (weapon) => weapon.weaponClass == of && weapon.name == named,
      );
}

/// Swift's `WeaponCatalog.Source`.
@immutable
final class WeaponCatalogSource {
  const WeaponCatalogSource({required this.title, required this.url});

  factory WeaponCatalogSource.fromJson(Map<String, dynamic> json) {
    final container = JsonObject(json);
    return WeaponCatalogSource(
      title: container.decode('title', decodeString),
      url: container.decode('url', decodeUrl),
    );
  }

  final String title;
  final Uri url;

  @override
  bool operator ==(Object other) =>
      other is WeaponCatalogSource && other.title == title && other.url == url;

  @override
  int get hashCode => Object.hash(title, url);
}
