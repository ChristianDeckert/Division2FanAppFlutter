import 'dart:convert';

import 'package:damage_engine/damage_engine.dart';
import 'package:dps_calculator/features/builds/build_link.dart';
import 'package:dps_calculator/features/builds/import/build_import.dart';
import 'package:dps_calculator/features/builds/model/build.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/store_support.dart';

final importer = BuildImporter(catalog: catalog, weapons: weapons, locale: 'en');

final sampleBuild = Build.example.copyWith(
  name: () => 'Striker AR \u26A1\uFE0E',
  input: Build.example.input.copyWith(weaponName: () => 'Eagle Bearer', accuracy: 85),
  selections: const [
    ModifierSelection(modifierID: 'strikers-gamble', variantID: 'chest', stacks: 150),
    ModifierSelection(modifierID: 'vigilance', variantID: 'normal', stacks: 1),
  ],
  options: const ModelOptions(overdrive: OverdriveEvent.redline, totalWeaponDamageIsSeparateMultiplier: false),
);

/// `sampleBuild`'s link as the iOS app writes it: the output of `BuildLink.url(for:)` from the iOS
/// sources (`Build.swift`, `BuildLink.swift`, the DamageEngine package) with Apple's `JSONEncoder`.
const iosSampleLink =
    'dpscalculator://build?d='
    'eyJidWlsZCI6eyJpbnB1dCI6eyJhY2N1cmFjeSI6ODUsImFtcGxpZmllZERhbWFnZSI6MCwiYXJtb3JTaGFyZSI6NjAsImNyaXRDaGFuY2Ui'
    'OjMwLCJjcml0RGFtYWdlIjo4MCwiZGFtYWdlVG9Bcm1vciI6OCwiZGFtYWdlVG9IZWFsdGgiOjUsImRhbWFnZVRvVGFyZ2V0T3V0T2ZDb3Zl'
    'ciI6MTAsImhlYWRzaG90RGFtYWdlIjoxMTAsImhlYWRzaG90UmF0ZSI6MCwibWFnYXppbmVTaXplIjozMCwib3V0T2ZDb3ZlclNoYXJlIjo3'
    'MCwicmVsb2FkU2Vjb25kcyI6Mi4xNywicnBtIjo2NTAsInRvdGFsV2VhcG9uRGFtYWdlIjowLCJ3ZWFwb25DbGFzcyI6ImFzc2F1bHRSaWZs'
    'ZSIsIndlYXBvbkRhbWFnZSI6NTAwMCwid2VhcG9uRGFtYWdlQm9udXNPbkNhcmQiOjAsIndlYXBvbk5hbWUiOiJFYWdsZSBCZWFyZXIifSwi'
    'bmFtZSI6IlN0cmlrZXIgQVIg4pqh77iOIiwib3B0aW9ucyI6eyJvdmVyZHJpdmUiOiJyZWRsaW5lIiwidG90YWxXZWFwb25EYW1hZ2VJc1Nl'
    'cGFyYXRlTXVsdGlwbGllciI6ZmFsc2V9LCJzZWxlY3Rpb25zIjpbeyJtb2RpZmllcklEIjoic3RyaWtlcnMtZ2FtYmxlIiwic3RhY2tzIjox'
    'NTAsInZhcmlhbnRJRCI6ImNoZXN0In0seyJtb2RpZmllcklEIjoidmlnaWxhbmNlIiwic3RhY2tzIjoxLCJ2YXJpYW50SUQiOiJub3JtYWwi'
    'fV19LCJ2ZXJzaW9uIjoxfQ';

/// Foundation's `URLComponents.queryItems.first.value`.
String? firstQueryValue(String url) {
  final query = Uri.parse(url).query;
  if (query.isEmpty) return null;
  final item = query.split('&').first;
  final equals = item.indexOf('=');
  return equals < 0 ? null : removingPercentEncoding(item.substring(equals + 1));
}

void main() {
  group('Share links', () {
    test('roundTripsABuild', () {
      final url = BuildLink.url(sampleBuild);
      final uri = Uri.parse(url);
      expect(uri.scheme, 'dpscalculator');
      expect(uri.host, 'build');
      final data = require(firstQueryValue(url));
      expect(data, matches(RegExp(r'^[A-Za-z0-9_-]+$')), reason: 'base64url without padding');

      final parsed = importer.parse(url);
      expect(parsed.source, ImportSource.shareLink);
      expect(parsed.candidates, hasLength(1));
      expect(parsed.candidates[0].build, sampleBuild);
      expect(parsed.candidates[0].notes, isEmpty);
    });

    test('linkMatchesTheIOSLinkByteForByte', () {
      final url = BuildLink.url(sampleBuild);
      expect(url, iosSampleLink);
      expect(importer.parse(url).candidates.single.build, sampleBuild);
      expect(importer.parse(iosSampleLink).candidates.single.build, sampleBuild);
    });

    test('findsTheLinkInsideASharedMessage', () {
      final url = BuildLink.url(sampleBuild);
      final message = 'Try my build!\n$url\nOpen this link on an iPhone with DPS Calculator.';
      expect(importer.parse(message).candidates.firstOrNull?.build, sampleBuild);
    });

    test('oddValuesSurviveTheLink', () {
      final build = Build.example.copyWith(input: Build.example.input.copyWith(weaponDamage: double.infinity));
      final parsed = importer.parse(BuildLink.url(build));
      expect(parsed.candidates[0].build.input.weaponDamage, double.infinity);
    });

    test('modifiersAndGunsMissingHereAreListed', () {
      final build = Build.example.copyWith(
        input: Build.example.input.copyWith(weaponName: () => 'Prototype Gun'),
        selections: const [
          ModifierSelection(modifierID: 'future-talent', variantID: 'normal', stacks: 1),
          ModifierSelection(modifierID: 'glass-cannon', variantID: 'normal', stacks: 1),
          ModifierSelection(modifierID: 'spotter', variantID: 'normal', stacks: 1),
        ],
      );
      final candidate = importer.parse(BuildLink.url(build)).candidates[0];
      expect(candidate.build.selections.map((selection) => selection.modifierID), ['glass-cannon']);
      expect(candidate.build.input.weaponName, isNull);
      expect(candidate.notes, const [
        NotImportedNote(ModifierImportField(), value: 'future-talent'),
        SwitchedOffNote(modifierName: 'Spotter', slot: GearSlot.chest),
        NotImportedNote(GunImportField(), value: 'Prototype Gun'),
      ]);
    });

    test('linksFromANewerAppVersionAreRefused', () {
      final payload = Base64URL.encode(utf8.encode('{"version":2,"build":{"future":true}}'));
      expect(() => importer.parse('dpscalculator://build?d=$payload'), throwsA(BuildImportError.newerVersion));
    });

    for (final (link, error) in const [
      ('dpscalculator://build?d=%%%', BuildImportError.unreadableData),
      ('dpscalculator://build?d=bm90IGpzb24', BuildImportError.unreadableData),
      ('dpscalculator://build', BuildImportError.unreadableData),
      ('dpscalculator://settings?d=e30', BuildImportError.notALink),
      ('https://example.com/build', BuildImportError.notALink),
      ('just some text', BuildImportError.notALink),
    ]) {
      test('unreadableLinksAreReported($link)', () {
        expect(() => importer.parse(link), throwsA(error));
      });
    }

    test('base64URLAcceptsBothAlphabetsWithAndWithoutPadding', () {
      const data = [0xFB, 0xFF, 0xBF, 0x01];
      expect(Base64URL.encode(data), '-_-_AQ');
      expect(Base64URL.decode('-_-_AQ'), data);
      expect(Base64URL.decode('+/+/AQ=='), data);
      expect(Base64URL.decode('%2B%2F%2B%2FAQ%3D%3D'), data);
      expect(Base64URL.decode('A'), isNull);
    });
  });
}
