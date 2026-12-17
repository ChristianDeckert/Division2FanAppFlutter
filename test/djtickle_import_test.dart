import 'dart:convert';
import 'dart:io' show ZLibEncoder;

import 'package:collection/collection.dart';
import 'package:damage_engine/damage_engine.dart';
import 'package:dps_calculator/features/builds/build_link.dart';
import 'package:dps_calculator/features/builds/import/build_import.dart';
import 'package:dps_calculator/features/builds/import/djtickle_link.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/store_support.dart';

final importer = BuildImporter(catalog: catalog, weapons: weapons, locale: 'en');

String base64Link(String json) => 'https://djtickle.com/calculator#b=${base64.encode(utf8.encode(json))}';

String deflatedLink(String json) =>
    'https://djtickle.com/calculator#z=${Base64URL.encode(deflate(utf8.encode(json)))}';

/// Raw DEFLATE with the same zlib the app inflates with.
List<int> deflate(List<int> data) {
  final deflated = ZLibEncoder(raw: true).convert(data);
  expect(deflated, isNotEmpty);
  return deflated;
}

ImportCandidate only(String link) {
  final parsed = importer.parse(link);
  expect(parsed.source, ImportSource.djtickle);
  expect(parsed.candidates, hasLength(1));
  return parsed.candidates[0];
}

/// `ImportCandidate` has no `==`; Swift compares candidates by all their values.
Matcher equalsCandidates(List<ImportCandidate> expected) => pairwiseCompare<ImportCandidate, ImportCandidate>(
  expected,
  (actual, expected) =>
      actual.id == expected.id &&
      actual.build == expected.build &&
      const ListEquality<ImportNote>().equals(actual.notes, expected.notes),
  'the same id, build and notes',
);

/// Every packed key, values as strings the way djtickle's form fields hold them.
const fullBuild = '''
{"m":"single","t":"calc","hs":25,"ac":90,"b":{"A":{
"a":"ar","d":"ACR","b":"","c":"","B":"Striker AR",
"e":"80000","f":"30","g":"80","h":"110","D":"6","H":"21","i":"1.91","j":"30","k":"650",
"o":"0","l":true,"n":"10","Z":"5","C":false,
"p":"Striker's Battlegear (4 pieces)","P":true,"Q":false,
"q":"Glass Cannon","r":false,"s":"Vigilance","u":true,
"v":"Optimist","w":"true","V":"Killer","W":false,
"x":"Coyote's Mask","y":"15-25","E":true,"F":"3","K":"redline","L":"40","B3":"85",
"O":"15","R":"10","S":"5","T":"10","U":"20","X":"4","A1":"0","A2":"","A3":0,"zz":"mystery"}}}''';

/// Made with Python's zlib (wbits −15), so the fixture does not depend on Apple's encoder.
/// Payload: two builds, A a Lady Death SMG, B a Classic M1A, with hs 10 and ac 80.
const pythonDeflatedLink =
    'https://djtickle.com/calculator#z='
    'XY7LDoIwEEV_hcyakBYFoTuUhQv9iMobIRLKxpD-u3dISdQuOmemNz2z0kiKitc46bkinxZ05WRArSElhU-6IJWgPkitlPF1Ruam'
    'y7eXV3ppEdUYmLGhLfT7VGEQCxxwDT5GgAZw4kkLiBhyjqFeUbnvUGWQhsAeeGB4AlJ8ZH3eYN2sc1cPvHYJvgzamK7w7jJzYhl9'
    'mUPhzOluTnaz-DOHQezEUjixRNha-wE';

String base64Fragment(String json) => 'https://djtickle.com/calculator#b=${base64.encode(utf8.encode(json))}';

final brokenLinks = [
  ('https://djtickle.com/calculator#b=!!!', BuildImportError.unreadableData),
  ('https://djtickle.com/calculator#z=bm90IGRlZmxhdGVk', BuildImportError.unreadableData),
  (base64Fragment('not json'), BuildImportError.unreadableData),
  (base64Fragment('[1,2]'), BuildImportError.unreadableData),
  (base64Fragment('{"b":[1]}'), BuildImportError.unreadableData),
  (base64Fragment('{"b":{"A":1}}'), BuildImportError.unreadableData),
  (base64Fragment('{"hs":10}'), BuildImportError.noBuilds),
  (base64Fragment('{"b":{}}'), BuildImportError.noBuilds),
  ('https://djtickle.com/calculator#x=abc', BuildImportError.notALink),
];

void main() {
  group('djtickle links', () {
    test('mapsEveryFieldTheModelSupports', () {
      final candidate = only(base64Link(fullBuild));
      final build = candidate.build;
      expect(candidate.id, 'A');
      expect(build.name, 'Striker AR');

      const expected = DamageInput(
        weaponClass: WeaponClass.assaultRifle,
        weaponName: 'ACR',
        weaponDamage: 80000,
        rpm: 650,
        magazineSize: 30,
        reloadSeconds: 1.91,
        critChance: 35, // stat + extra: 30 + 5, 80 + 10, 110 + 20
        critDamage: 90,
        headshotDamage: 130,
        damageToArmor: 10, // 6 + 4 extra
        damageToHealth: 21,
        damageToTargetOutOfCover: 15, // gun attribute 10 + extra 5
        totalWeaponDamage: 15,
        accuracy: 85, // the build's own values win over hs/ac
        headshotRate: 40,
      );
      expect(build.input, expected);
      expect(build.options, const ModelOptions(overdrive: OverdriveEvent.redline));

      expect(build.selections, const [
        ModifierSelection(modifierID: 'optimist', variantID: 'perfect', stacks: 5),
        ModifierSelection(modifierID: 'strikers-gamble', variantID: 'chest', stacks: 200),
        ModifierSelection(modifierID: 'coyotes-mask-mid', variantID: 'normal', stacks: 1),
        ModifierSelection(modifierID: 'vigilance', variantID: 'normal', stacks: 1),
        ModifierSelection(modifierID: 'echo', variantID: 'normal', stacks: 30),
        ModifierSelection(modifierID: 'paradox', variantID: 'normal', stacks: 6), // 3 % in 0.5 % steps
      ]);
      expect(candidate.notes, const [
        VariantUnavailableNote(modifierName: 'Vigilance', variant: ImportVariant.perfect),
        NotImportedNote(DjtickleImportField(DjtickleField.extraRateOfFire), value: '10'),
        TargetOutOfCoverNote(false),
        NotImportedNote(UnknownKeyImportField('zz'), value: 'mystery'),
        SwitchedOffNote(modifierName: 'Killer', slot: GearSlot.weaponTalent),
        SwitchedOffNote(modifierName: 'Glass Cannon', slot: GearSlot.chest),
      ]);
    });

    test('deflatedLinkReadsTheSameAsTheBase64One', () {
      final plain = importer.parse(base64Link(fullBuild)).candidates;
      final deflated = importer.parse(deflatedLink(fullBuild)).candidates;
      expect(deflated, equalsCandidates(plain));
    });

    test('readsAKnownGoodDeflatedLinkWithSeveralBuilds', () {
      final parsed = importer.parse(pythonDeflatedLink);
      expect(parsed.candidates.map((candidate) => candidate.id), ['A', 'B']);

      final ladyDeath = parsed.candidates[0].build;
      expect(ladyDeath.name, 'Lady Death');
      expect(ladyDeath.input.weaponClass, WeaponClass.submachineGun);
      expect(ladyDeath.input.weaponName, 'Lady Death');
      expect(ladyDeath.input.critChance, 45);
      expect(ladyDeath.input.headshotRate, 10);
      expect(ladyDeath.input.accuracy, 80);
      expect(
        ladyDeath.selections.map((selection) => selection.modifierID),
        ['lady-death'],
        reason: 'the exotic gun brings its talent',
      );
      expect(parsed.candidates[0].notes, isEmpty);

      final rifle = parsed.candidates[1].build;
      expect(rifle.name, isNull);
      expect(rifle.input.weaponClass, WeaponClass.rifle);
      expect(rifle.input.weaponName, 'Classic M1A');
      expect(rifle.input.weaponDamage, 150000);
      expect(rifle.selections, isEmpty);
    });

    /// Validation scenario S1 (Docs/Validation.md), entered with JSON numbers. Health in cover:
    /// hit = 80,000 × 1.21 = 96,800; average = 96,800 × (1 + 0.3 × 0.8) = 120,032;
    /// sustained = 30 × 120,032 / (30 × 60 / 650 + 1.91) = 769,562.4; djtickle shows 769,562.
    test('importedScenarioS1MatchesDjtickle', () {
      final link = base64Link('''
{"hs":0,"ac":100,"b":{"A":{"a":"ar","d":"ACR","e":80000,"f":30,"g":80,"h":110,"D":6,"H":21,
"i":1.91,"j":30,"k":650,"Z":10,"K":"none","C":false}}}''');
      final build = only(link).build;
      final modifiers = catalog.resolve(build.selections).active;
      final result = DamageEngine.evaluate(build.input, modifiers: modifiers, options: build.options)[
          Target.healthInCover];
      expect((result.body - 96800).abs(), lessThan(1e-6));
      expect((result.averageHit - 120032).abs(), lessThan(1e-6));
      expect((result.sustainedDPS - 769562.4).abs(), lessThan(0.1));
    });

    test('missingStatsAreListedWithTheValueUsed', () {
      final candidate = only(base64Link('{"b":{"A":{"a":"lmg","e":"70000","f":"","h":null}}}'));
      final input = candidate.build.input;
      expect(input.rpm, WeaponClass.lightMachineGun.profile.rpm);
      expect(input.critDamage, 25);
      expect(candidate.notes, const [
        MissingStatNote(InputField.rpm, value: 700),
        MissingStatNote(InputField.magazineSize, value: 100),
        MissingStatNote(InputField.reloadSeconds, value: 3.85),
        MissingStatNote(InputField.critChance, value: 0),
        MissingStatNote(InputField.critDamage, value: 25),
        MissingStatNote(InputField.headshotDamage, value: 0),
        MissingStatNote(InputField.damageToArmor, value: 0),
        MissingStatNote(InputField.damageToHealth, value: 0),
        MissingStatNote(InputField.headshotRate, value: 0),
        MissingStatNote(InputField.accuracy, value: 100),
      ]);
    });

    test('unknownNamesAndValuesAreListed', () {
      final link = base64Link('''
{"hs":"lots","ac":100,"b":{"A":{"a":"crossbow","d":"Not A Gun","e":"5000x","f":30,"g":80,"h":0,"D":0,"H":0,
"i":2,"j":30,"k":600,"q":"Unknown Talent","x":"Ninjabike Messenger Bag","p":"Striker's Battlegear (2 pieces)",
"K":"tech","y":"15-25","E":"7","L":50}}}''');
      final candidate = only(link);
      expect(candidate.build.input.weaponClass, WeaponClass.assaultRifle);
      expect(candidate.build.input.weaponDamage, 0);
      expect(candidate.build.selections, isEmpty);
      expect(candidate.build.options.overdrive, OverdriveEvent.none);
      expect(candidate.notes, const [
        NotImportedNote(DjtickleImportField(DjtickleField.weaponClass), value: 'crossbow'),
        MissingWeaponClassNote(),
        NotImportedNote(DjtickleImportField(DjtickleField.standardGun), value: 'Not A Gun'),
        NotImportedNote(DjtickleImportField(DjtickleField.weaponDamage), value: '5000x'),
        NotImportedNote(DjtickleImportField(DjtickleField.overdrive), value: 'tech'),
        NotImportedNote(DjtickleImportField(DjtickleField.gearSet), value: "Striker's Battlegear (2 pieces)"),
        NotImportedNote(DjtickleImportField(DjtickleField.exoticGear), value: 'Ninjabike Messenger Bag'),
        NotImportedNote(DjtickleImportField(DjtickleField.chestTalent), value: 'Unknown Talent'),
        NotImportedNote(DjtickleImportField(DjtickleField.echo), value: '7'),
        NotImportedNote(DjtickleImportField(DjtickleField.headshotRate), value: 'lots'),
      ]);
    });

    test('namesMatchDespiteSpellingAndPerfectPrefix', () {
      final link = base64Link('''
{"hs":0,"ac":100,"b":{"A":{"a":"shotgun","e":1,"f":0,"g":25,"h":0,"D":0,"H":0,"i":3,"j":7,"k":160,
"v":"Perfect close and personal","p":"STRIKERS BATTLEGEAR","Q":"1","P":"1","x":"Memento"}}}''');
      final candidate = only(link);
      expect(candidate.build.selections, const [
        ModifierSelection(modifierID: 'close-and-personal', variantID: 'perfect', stacks: 1),
        ModifierSelection(modifierID: 'strikers-gamble', variantID: 'both', stacks: 200),
      ]);
      expect(candidate.notes, const [
        SwitchedOffNote(modifierName: 'Memento (trophies)', slot: GearSlot.backpack),
        SwitchedOffNote(modifierName: 'Memento (short-term)', slot: GearSlot.backpack),
      ]);
    });

    test('setPiecesTheCatalogLacksAreListed', () {
      final link = base64Link('''
{"hs":0,"ac":100,"b":{"A":{"a":"ar","e":1,"f":0,"g":25,"h":0,"D":0,"H":0,"i":2,"j":30,"k":600,
"p":"Hunter's Fury (4 pieces)","P":true,"Q":true,"x":"Coyote's Mask","y":"somewhere"}}}''');
      final candidate = only(link);
      expect(candidate.build.selections, const [
        ModifierSelection(modifierID: 'hunters-fury', variantID: 'four', stacks: 5),
      ]);
      expect(candidate.notes, const [
        VariantUnavailableNote(modifierName: "Hunter's Fury", variant: ImportVariant.gearSetChest),
        VariantUnavailableNote(modifierName: "Hunter's Fury", variant: ImportVariant.gearSetBackpack),
        NotImportedNote(DjtickleImportField(DjtickleField.coyoteRange), value: 'somewhere'),
        NotImportedNote(DjtickleImportField(DjtickleField.exoticGear), value: "Coyote's Mask"),
      ]);
    });

    test('exoticGunTalentWinsTheWeaponTalentSlot', () {
      final link = base64Link('''
{"hs":0,"ac":100,"b":{"A":{"a":"ar","b":"Strega","d":"ACR","e":1,"f":0,"g":25,"h":0,"D":0,"H":0,
"i":2,"j":30,"k":600,"v":"Optimist","y":"25 m+","x":"coyotes mask"}}}''');
      final candidate = only(link);
      expect(candidate.build.input.weaponName, 'Strega');
      expect(candidate.build.selections.map((selection) => selection.modifierID), ['strega', 'coyotes-mask-far']);
      expect(candidate.notes, const [
        NotImportedNote(DjtickleImportField(DjtickleField.standardGun), value: 'ACR'),
        SwitchedOffNote(modifierName: 'Optimist', slot: GearSlot.weaponTalent),
      ]);
    });

    test('exoticGunWithoutCatalogTalentIsImportedAndListed', () {
      final link = base64Link('''
{"hs":0,"ac":100,"b":{"A":{"a":"ar","b":"Eagle Bearer","e":1,"f":0,"g":25,"h":0,"D":0,"H":0,
"i":2.34,"j":30,"k":850}}}''');
      final candidate = only(link);
      expect(candidate.build.input.weaponName, 'Eagle Bearer');
      expect(candidate.build.selections, isEmpty);
      expect(candidate.notes, const [ExoticTalentUnavailableNote(gunName: 'Eagle Bearer')]);
      expect(candidate.notes.every((note) => note.isNotImported), isTrue, reason: 'listed under Not imported');
    });

    test('pageWideUnknownKeysAreListedForEveryBuild', () {
      final link = base64Link('{"hs":0,"ac":100,"v":2,"b":{"A":{"a":"ar","e":1},"B":{"a":"ar","e":2}}}');
      final candidates = importer.parse(link).candidates;
      expect(
        candidates.every(
          (candidate) => candidate.notes.contains(const NotImportedNote(UnknownKeyImportField('v'), value: '2')),
        ),
        isTrue,
      );
    });

    for (final (link, error) in brokenLinks) {
      test('brokenLinksAreReported($link)', () {
        expect(() => importer.parse(link), throwsA(error));
      });
    }
  });
}
