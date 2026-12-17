import 'dart:convert';

import 'package:damage_engine/damage_engine.dart';
import 'package:damage_engine/json_decoding.dart';
import 'package:test/test.dart';

// TestFlight builds 11 and 12 saved `DamageInput` and `ModelOptions` with these keys.
void main() {
  group('Data saved by builds 11 and 12', () {
    test('inputWithoutAccuracyHitsEveryShot', () {
      const json = '''
{"weaponClass":"assaultRifle","weaponDamage":5000,"rpm":650,"magazineSize":30,"reloadSeconds":2.17,
"critChance":30,"critDamage":80,"headshotDamage":110,"damageToArmor":8,"damageToHealth":5,
"damageToTargetOutOfCover":10,"weaponDamageBonusOnCard":0,"totalWeaponDamage":0,"amplifiedDamage":0,
"headshotRate":0,"armorShare":60,"outOfCoverShare":70}''';
      final input = DamageInput.fromJson(decodeJsonText(json));
      expect(input.accuracy, 100);
      expect(input.weaponName, isNull);
      expect(input, DamageInput.example);
    });

    test('redlineSwitchBecomesAnOverdriveEvent', () {
      const switchedOn =
          '{"redlineOverdrive":true,"totalWeaponDamageIsSeparateMultiplier":false}';
      const switchedOff =
          '{"redlineOverdrive":false,"totalWeaponDamageIsSeparateMultiplier":true}';
      expect(
        ModelOptions.fromJson(decodeJsonText(switchedOn)),
        const ModelOptions(
          overdrive: OverdriveEvent.redline,
          totalWeaponDamageIsSeparateMultiplier: false,
        ),
      );
      expect(
        ModelOptions.fromJson(decodeJsonText(switchedOff)),
        const ModelOptions(
          overdrive: OverdriveEvent.none,
          totalWeaponDamageIsSeparateMultiplier: true,
        ),
      );
    });

    test('optionsWithoutAnyEventKeyAreRejected', () {
      const json = '{"totalWeaponDamageIsSeparateMultiplier":true}';
      expect(
        () => ModelOptions.fromJson(decodeJsonText(json)),
        throwsA(isA<DecodingError>()),
      );
    });

    for (final event in OverdriveEvent.values) {
      test('currentFormatRoundTrips(${event.rawValue})', () {
        final options = ModelOptions(
          overdrive: event,
          totalWeaponDamageIsSeparateMultiplier: false,
        );
        final decodedOptions = ModelOptions.fromJson(
          decodeJsonText(jsonEncode(options.toJson())),
        );
        expect(decodedOptions, options);

        final input = DamageInput.example.copyWith(
          accuracy: 65,
          weaponName: () => 'Eagle Bearer',
        );
        final decodedInput = DamageInput.fromJson(
          decodeJsonText(jsonEncode(input.toJson())),
        );
        expect(decodedInput, input);
      });
    }
  });
}
