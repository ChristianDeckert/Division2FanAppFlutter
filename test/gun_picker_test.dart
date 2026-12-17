import 'package:damage_engine/damage_engine.dart';
import 'package:dps_calculator/features/builds/model/build.dart';
import 'package:dps_calculator/features/calculator/state/calculator_store.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/store_support.dart';

void main() {
  group('Gun picker', () {
    test('pickingAGunFillsOnlyClassFireRateMagazineAndReload', () async {
      final store = makeStore(await makePreferences());
      final darkness = gun('The Darkness', WeaponClass.marksmanRifle);
      store.notifier.applyWeapon(darkness);
      expect(store.state.input.weaponClass, WeaponClass.marksmanRifle);
      expect(store.state.input.weaponName, 'The Darkness');
      expect(store.state.input.rpm, 275);
      expect(store.state.input.magazineSize, 20);
      expect(store.state.input.reloadSeconds, 4.99);
      final expected = DamageInput.example.copyWith(
        weaponClass: WeaponClass.marksmanRifle,
        weaponName: () => 'The Darkness',
        rpm: 275,
        magazineSize: 20,
        reloadSeconds: 4.99,
      );
      expect(store.state.input, expected, reason: 'weapon damage and every other stat stay as entered');
      expect(store.state.selectedWeapon, darkness);
      expect(store.state.editedWeaponFields, isEmpty);
    });

    test('editingBaseStatsKeepsTheGunAndSaysWhatChanged', () async {
      final store = makeStore(await makePreferences());
      final eagleBearer = gun('Eagle Bearer', WeaponClass.assaultRifle);
      store.notifier.applyWeapon(eagleBearer);
      store.setInput(InputField.weaponDamage, 80000);
      expect(store.state.editedWeaponFields, isEmpty);
      store.setInput(InputField.rpm, 900);
      store.setInput(InputField.reloadSeconds, 2);
      expect(store.state.input.weaponName, 'Eagle Bearer');
      expect(store.state.editedWeaponFields, [InputField.rpm, InputField.reloadSeconds]);
      store.notifier.applyWeapon(eagleBearer);
      expect(store.state.editedWeaponFields, isEmpty);
      expect(store.state.input.weaponDamage, 80000);
    });

    test('classPresetAndResetDropTheGun', () async {
      final store = makeStore(await makePreferences());
      store.notifier.applyWeapon(gun('Eagle Bearer', WeaponClass.assaultRifle));
      store.notifier.applyPreset(WeaponClass.assaultRifle);
      expect(store.state.input.weaponName, isNull);
      expect(store.state.input.rpm, WeaponClass.assaultRifle.profile.rpm);
      expect(store.state.selectedWeapon, isNull);

      store.notifier.applyWeapon(gun('Eagle Bearer', WeaponClass.assaultRifle));
      store.notifier.reset();
      expect(store.state.input, DamageInput.example);
    });

    test('clearingTheGunKeepsItsValues', () async {
      final store = makeStore(await makePreferences());
      store.notifier.applyWeapon(gun('Bullet King', WeaponClass.lightMachineGun));
      store.notifier.clearWeapon();
      expect(store.state.input.weaponName, isNull);
      expect(store.state.input.weaponClass, WeaponClass.lightMachineGun);
      expect(store.state.input.magazineSize, 1000);
      expect(store.state.input.reloadSeconds, 0);
      expect(store.state.editedWeaponFields, isEmpty);
    });

    test('savesAndRestoresTheGun', () async {
      final preferences = await makePreferences();

      final first = makeStore(preferences);
      first.notifier.applyWeapon(gun('Lady Death', WeaponClass.submachineGun));
      first.setInput(InputField.magazineSize, 40);
      first.notifier.saveNow();

      final second = await relaunch(preferences);
      expect(second.state.restoreNotice, isNull);
      expect(second.state.selectedWeapon?.name, 'Lady Death');
      expect(second.state.editedWeaponFields, [InputField.magazineSize]);
    });

    test('unknownSavedGunIsDroppedAndReported', () async {
      final build = Build.example.copyWith(
        input: Build.example.input.copyWith(weaponName: () => 'Prototype Gun', rpm: 777),
      );
      final preferences = await preferencesWithBuildA(build);
      final store = makeStore(preferences);
      expect(store.state.input.weaponName, isNull);
      expect(store.state.input.rpm, 777);
      expect(store.state.restoreNotice, const RestoreNotice(unknownWeaponNames: ['Prototype Gun']));
      await persisted(preferences);
      expect(
        require(savedDocument(preferences)?.builds[BuildSlot.a]).input.weaponName,
        isNull,
        reason: 'the cleaned state is saved right away',
      );
    });

    test('gunSavedUnderAnotherClassIsReported', () async {
      final build = Build.example.copyWith(
        input: Build.example.input.copyWith(weaponClass: WeaponClass.rifle, weaponName: () => 'Eagle Bearer'),
      );
      final store = makeStore(await preferencesWithBuildA(build));
      expect(store.state.input.weaponName, isNull);
      expect(store.state.restoreNotice?.unknownWeaponNames, ['Eagle Bearer']);
    });
  });
}
