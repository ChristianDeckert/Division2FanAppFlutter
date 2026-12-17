import 'package:damage_engine/damage_engine.dart';
import 'package:test/test.dart';

import 'support/test_support.dart';

double median(List<double> values) {
  final sorted = [...values]..sort();
  final middle = sorted.length ~/ 2;
  return sorted.length.isEven
      ? (sorted[middle - 1] + sorted[middle]) / 2
      : sorted[middle];
}

void main() {
  final catalog = loadWeaponCatalog();

  group('Bundled gun list', () {
    test('recordsTheDatasetItCameFrom', () {
      expect(catalog.dataDate, '2026-11-27');
      expect(
        catalog.source.url.toString(),
        'https://github.com/div2hub/game-data',
      );
      expect(catalog.weapons.length, 292);
    });

    for (final weaponClass in WeaponClass.values) {
      test(
        'everyClassHasRegularNamedAndExoticGuns(${weaponClass.rawValue})',
        () {
          final rarities = catalog
              .weaponsOf(weaponClass)
              .map((weapon) => weapon.rarity)
              .toSet();
          expect(rarities, {
            WeaponRarity.regular,
            WeaponRarity.named,
            WeaponRarity.exotic,
          });
        },
      );
    }

    for (final weaponClass in WeaponClass.values) {
      test('namesAreUniqueWithinAClass(${weaponClass.rawValue})', () {
        final names = catalog
            .weaponsOf(weaponClass)
            .map((weapon) => weapon.name)
            .toList();
        expect(names.toSet().length, names.length);
        expect(names.every((name) => name.trim().isNotEmpty), isTrue);
      });
    }

    test('baseStatsArePositive', () {
      for (final weapon in catalog.weapons) {
        expect(weapon.rpm, greaterThan(0), reason: weapon.id);
        expect(weapon.magazineSize, greaterThan(0), reason: weapon.id);
        // Bullet King never reloads; its reload time is 0 in the dataset.
        if (weapon.name == 'Bullet King') {
          expect(weapon.reloadSeconds, 0);
        } else {
          expect(weapon.reloadSeconds, greaterThan(0), reason: weapon.id);
        }
      }
    });

    // Values from div2hub/game-data assault_rifles.csv and mmrs.csv.
    test('looksUpGunsByClassAndName', () {
      final eagleBearer = require(
        catalog.weapon(named: 'Eagle Bearer', of: WeaponClass.assaultRifle),
      );
      expect(eagleBearer.rarity, WeaponRarity.exotic);
      expect(eagleBearer.rpm, 850);
      expect(eagleBearer.magazineSize, 30);
      expect(eagleBearer.reloadSeconds, 2.34);
      expect(
        require(
          catalog.weapon(named: 'The Darkness', of: WeaponClass.marksmanRifle),
        ).rarity,
        WeaponRarity.named,
      );
      expect(
        catalog.weapon(named: 'Eagle Bearer', of: WeaponClass.rifle),
        isNull,
      );
      expect(
        catalog.weapon(named: 'eagle bearer', of: WeaponClass.assaultRifle),
        isNull,
      );
    });

    // `WeaponClass.profile` documents its RPM, magazine and reload as the medians of the
    // regular guns of that class in the same dataset.
    for (final weaponClass in WeaponClass.values) {
      test('classPresetsAreTheMediansOfTheRegularGuns(${weaponClass.rawValue})', () {
        final regular = catalog
            .weaponsOf(weaponClass)
            .where((weapon) => weapon.rarity == WeaponRarity.regular)
            .toList();
        final profile = weaponClass.profile;
        expect(median([for (final weapon in regular) weapon.rpm]), profile.rpm);
        expect(
          median([for (final weapon in regular) weapon.magazineSize]),
          profile.magazineSize,
        );
        // The profile rounds the reload median to two decimals (2.165 → 2.17).
        expect(
          (median([for (final weapon in regular) weapon.reloadSeconds]) -
                  profile.reloadSeconds)
              .abs(),
          lessThanOrEqualTo(0.005 + 1e-9),
        );
      });
    }

    test('reportsWhichBaseStatsWereEdited', () {
      final gun = require(
        catalog.weapon(named: 'Eagle Bearer', of: WeaponClass.assaultRifle),
      );
      var input = DamageInput.example.copyWith(
        rpm: gun.rpm,
        magazineSize: gun.magazineSize,
        reloadSeconds: gun.reloadSeconds,
      );
      expect(gun.editedFields(input), isEmpty);

      input = input.copyWith(weaponDamage: 1, critChance: 60);
      expect(
        gun.editedFields(input),
        isEmpty,
        reason: 'only rate of fire, magazine and reload count',
      );

      input = input.copyWith(rpm: 900);
      expect(gun.editedFields(input), [InputField.rpm]);
      input = input.copyWith(magazineSize: 40, reloadSeconds: 2.5);
      expect(gun.editedFields(input), [
        InputField.rpm,
        InputField.magazineSize,
        InputField.reloadSeconds,
      ]);
    });
  });
}
