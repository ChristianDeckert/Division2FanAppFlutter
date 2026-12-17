import 'package:meta/meta.dart';

import 'json_coding.dart';
import 'modifier.dart';

enum WeaponClass {
  assaultRifle('assaultRifle'),
  submachineGun('submachineGun'),
  lightMachineGun('lightMachineGun'),
  rifle('rifle'),
  marksmanRifle('marksmanRifle'),
  shotgun('shotgun'),
  pistol('pistol');

  const WeaponClass(this.rawValue);

  static WeaponClass fromRaw(String rawValue) =>
      enumFromRaw(values, rawValue, (value) => value.rawValue, 'WeaponClass');

  static WeaponClass fromJson(Object? json) => decodeEnum(json, fromRaw);

  final String rawValue;

  String get id => rawValue;

  WeaponClassProfile get profile => switch (this) {
    WeaponClass.assaultRifle => const WeaponClassProfile(
      rpm: 700,
      magazineSize: 30,
      reloadSeconds: 2.17,
      builtInHeadshotDamage: 55,
      secondCore: StatBonus(bucket: Bucket.damageToHealth, value: 21),
    ),
    WeaponClass.submachineGun => const WeaponClassProfile(
      rpm: 800,
      magazineSize: 30,
      reloadSeconds: 1.79,
      builtInHeadshotDamage: 50,
      secondCore: StatBonus(bucket: Bucket.critChance, value: 21),
    ),
    WeaponClass.lightMachineGun => const WeaponClassProfile(
      rpm: 700,
      magazineSize: 100,
      reloadSeconds: 3.85,
      builtInHeadshotDamage: 65,
      secondCore: StatBonus(bucket: Bucket.damageToTargetOutOfCover, value: 12),
    ),
    WeaponClass.rifle => const WeaponClassProfile(
      rpm: 320,
      magazineSize: 20,
      reloadSeconds: 2.45,
      builtInHeadshotDamage: 80,
      secondCore: StatBonus(bucket: Bucket.critDamage, value: 34),
    ),
    WeaponClass.marksmanRifle => const WeaponClassProfile(
      rpm: 60,
      magazineSize: 7,
      reloadSeconds: 3.98,
      builtInHeadshotDamage: 0,
      secondCore: StatBonus(bucket: Bucket.headshotDamage, value: 111),
    ),
    WeaponClass.shotgun => const WeaponClassProfile(
      rpm: 160,
      magazineSize: 7,
      reloadSeconds: 3.34,
      builtInHeadshotDamage: 45,
      secondCore: StatBonus(bucket: Bucket.damageToArmor, value: 12),
    ),
    WeaponClass.pistol => const WeaponClassProfile(
      rpm: 330,
      magazineSize: 10,
      reloadSeconds: 1.99,
      builtInHeadshotDamage: 100,
      secondCore: null,
    ),
  };

  String toJson() => rawValue;
}

/// Typical values for a weapon class. RPM, magazine and reload are medians over the regular
/// (non-named, non-exotic) weapons in div2hub/game-data as of 2026-11-27; cores and built-in
/// headshot damage are as of Y8S3.2. They only pre-fill inputs and hints: the engine never adds
/// `builtInHeadshotDamage` or `secondCore` to the entered stats, because the in-game Stats page
/// totals already contain them.
@immutable
final class WeaponClassProfile {
  const WeaponClassProfile({
    required this.rpm,
    required this.magazineSize,
    required this.reloadSeconds,
    required this.builtInHeadshotDamage,
    required this.secondCore,
  });

  final double rpm;
  final double magazineSize;
  final double reloadSeconds;
  final double builtInHeadshotDamage;

  /// `null` where the class has none (pistols).
  final StatBonus? secondCore;
  final double firstCoreWeaponTypeDamage = 15;

  @override
  bool operator ==(Object other) =>
      other is WeaponClassProfile &&
      other.rpm == rpm &&
      other.magazineSize == magazineSize &&
      other.reloadSeconds == reloadSeconds &&
      other.builtInHeadshotDamage == builtInHeadshotDamage &&
      other.secondCore == secondCore &&
      other.firstCoreWeaponTypeDamage == firstCoreWeaponTypeDamage;

  @override
  int get hashCode => Object.hash(
    rpm,
    magazineSize,
    reloadSeconds,
    builtInHeadshotDamage,
    secondCore,
    firstCoreWeaponTypeDamage,
  );
}

@immutable
final class StatBonus {
  const StatBonus({required this.bucket, required this.value});

  final Bucket bucket;
  final double value;

  @override
  bool operator ==(Object other) =>
      other is StatBonus && other.bucket == bucket && other.value == value;

  @override
  int get hashCode => Object.hash(bucket, value);
}
