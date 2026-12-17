import 'dart:ui' show Rect;

import 'package:damage_engine/damage_engine.dart';
import 'package:dps_calculator/features/scan/stat_label.dart';
import 'package:dps_calculator/features/scan/stats_scan.dart';
import 'package:dps_calculator/features/scan/stats_scan_sample.dart';
import 'package:dps_calculator/features/scan/stats_text_parser.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/scan_support.dart';

/// Line sets shaped like the recognizer's output for a Weapon Stats screenshot: labels on the left,
/// values right-aligned on the same row, boxes in pixels with the origin at the top left.
abstract final class _Page {
  static RecognizedLine line(
    String text, {
    required double left,
    required double top,
    required double width,
    double height = 40,
  }) => RecognizedLine(text, box: Rect.fromLTWH(left, top, width, height));

  static List<RecognizedLine> row(String label, String value, {required double top}) => [
    line(label, left: 60, top: top, width: 520),
    line(value, left: 900, top: top, width: 200),
  ];

  static final english = [
    line('ACR', left: 60, top: 120, width: 140, height: 50),
    line('WEAPON DAMAGE', left: 60, top: 300, width: 360),
    line('97,950', left: 60, top: 350, width: 420, height: 100),
    ...row('Critical Hit Chance', '30.0%', top: 520),
    ...row('Critical Hit Damage', '80.0%', top: 580),
    ...row('Headshot Damage', '110.0%', top: 640),
    ...row('Damage to Armor', '8.0%', top: 700),
    ...row('Damage to Health', '5.0%', top: 760),
    ...row('Damage to Target out of Cover', '10.0%', top: 820),
    ...row('RPM', '650', top: 880),
    ...row('Magazine Size', '30', top: 940),
    ...row('Reload Speed', '2.17 s', top: 1000),
    ...row('Optimal Range', '32 m', top: 1060),
    ...row('Accuracy', '56', top: 1120),
    ...row('Stability', '44', top: 1180),
  ];

  static final german = [
    line('ACR', left: 60, top: 120, width: 140, height: 50),
    line('WAFFENSCHADEN', left: 60, top: 300, width: 360),
    line('97.950', left: 60, top: 350, width: 420, height: 100),
    ...row('Krit. Trefferchance', '30,0 %', top: 520),
    ...row('Krit. Trefferschaden', '80,0 %', top: 580),
    ...row('Kopfschussschaden', '110,0 %', top: 640),
    ...row('Schaden an Rüstung', '8,0 %', top: 700),
    ...row('Schaden an Gesundheit', '5,0 %', top: 760),
    ...row('Schaden an Zielen außerhalb der Deckung', '10,0 %', top: 820),
    ...row('Feuerrate', '650 SPM', top: 880),
    ...row('Magazingröße', '30', top: 940),
    ...row('Nachladezeit', '2,17 s', top: 1000),
    ...row('Optimale Reichweite', '32 m', top: 1060),
  ];

  /// The values both pages show.
  static const expected = {
    InputField.weaponDamage: 97950.0,
    InputField.critChance: 30.0,
    InputField.critDamage: 80.0,
    InputField.headshotDamage: 110.0,
    InputField.damageToArmor: 8.0,
    InputField.damageToHealth: 5.0,
    InputField.damageToTargetOutOfCover: 10.0,
    InputField.rpm: 650.0,
    InputField.magazineSize: 30.0,
    InputField.reloadSeconds: 2.17,
  };
}

List<RecognizedLine> _unplaced(List<String> texts) => [for (final text in texts) RecognizedLine(text)];

void main() {
  group('Stats scan parser', () {
    test('readsEveryFieldOfAnEnglishStatsPage', () {
      final scan = StatsTextParser.parse(_Page.english);
      expect(scan.confidentValues, _Page.expected);
      expect(scan.detections.every((detection) => detection.isConfident && detection.values.length == 1), isTrue);
      expect(scan.undetectedFields, isEmpty);
      expect(scan.detections.map((detection) => detection.field).toList(), StatsTextParser.fields);
    });

    test('readsADigitInsideAWordAsALetter', () {
      final lines = [
        _Page.line('Headsh0t Damage', left: 60, top: 100, width: 400),
        _Page.line('110.0%', left: 900, top: 100, width: 200),
      ];
      expect(StatsTextParser.parse(lines).confidentValues, {InputField.headshotDamage: 110.0});
    });

    test('readsEveryFieldOfAGermanStatsPage', () {
      final scan = StatsTextParser.parse(_Page.german);
      expect(scan.confidentValues, _Page.expected);
      expect(scan.undetectedFields, isEmpty);
    });

    test('pairsLabelAndValueOnOneLineWithoutPositions', () {
      final lines = _unplaced([
        'Weapon Damage 97,950',
        'CRITICAL HIT CHANCE 30.0%',
        'Critical Hit Damage80,0 %',
        'headshot damage: 110.0 %',
        'Damage to armor 8.0%',
        'DAMAGE TO HEALTH 5%',
        'Damage to Target Out Of Cover 10.0%',
        'Rate of Fire 650 RPM',
        'Mag Size 30',
        'Reload Time 2.17s',
      ]);
      expect(StatsTextParser.parse(lines).confidentValues, _Page.expected);
    });

    test('toleratesOCRNoise', () {
      final lines = _unplaced([
        'Crltical Hit Chance 30.0%',
        'Kr1t. Trefferschaden 80,0 %',
        'Kopfschußschaden 110,0 %',
        'Damage to Armor 8.O%',
        'Schaden an Rustung 8,0 %',
        'Magazin 3O',
        'Headsh0t',
        '§§ ##',
        'MK17',
        'P416',
        'SR-1',
        'Police M4 Classic',
        '',
      ]);
      final scan = StatsTextParser.parse(lines);
      expect(
        scan.detection(InputField.critChance),
        const StatsScanDetection(field: InputField.critChance, values: [30], issue: StatsScanIssue.partlyReadableLabel),
      );
      expect(scan.confidentValues, {
        InputField.critDamage: 80.0,
        InputField.headshotDamage: 110.0,
        InputField.damageToArmor: 8.0,
        InputField.magazineSize: 30.0,
      });
      expect(scan.detections, hasLength(5), reason: 'garbage and gun names propose nothing');
    });

    test('pairsAValueBelowItsLabel', () {
      final lines = [
        _Page.line('KRIT. TREFFERCHANCE', left: 40, top: 100, width: 360, height: 30),
        _Page.line('KRIT. TREFFERSCHADEN', left: 600, top: 100, width: 400, height: 30),
        _Page.line('30,0 %', left: 40, top: 140, width: 120),
        _Page.line('80,0 %', left: 600, top: 140, width: 120),
      ];
      expect(StatsTextParser.parse(lines).confidentValues, {InputField.critChance: 30.0, InputField.critDamage: 80.0});
    });

    test('aValueBelongsToTheNearestLabelOnItsRow', () {
      final lines = [
        _Page.line('Critical Hit Chance', left: 40, top: 100, width: 300, height: 30),
        _Page.line('Damage to Armor', left: 600, top: 100, width: 250, height: 30),
        _Page.line('8.0%', left: 900, top: 100, width: 80, height: 30),
      ];
      final scan = StatsTextParser.parse(lines);
      expect(scan.confidentValues, {InputField.damageToArmor: 8.0});
      expect(scan.undetectedFields, contains(InputField.critChance));
    });

    test('doesNotPairAValueFarFromItsLabel', () {
      final lines = [
        _Page.line('Critical Hit Chance', left: 40, top: 100, width: 300, height: 30),
        _Page.line('30.0%', left: 40, top: 400, width: 100, height: 30),
      ];
      expect(StatsTextParser.parse(lines).detections, isEmpty);
    });

    test('reportsSeveralValuesForOneField', () {
      final lines = _unplaced(['Critical Hit Chance 30.0%', 'Critical Hit Chance 25.0%']);
      final detection = StatsTextParser.parse(lines).detection(InputField.critChance);
      expect(
        detection,
        const StatsScanDetection(field: InputField.critChance, values: [30, 25], issue: StatsScanIssue.severalValues),
      );
      expect(detection?.isConfident, isFalse);
    });

    test('reportsLabelsThatRanTogether', () {
      final scan = StatsTextParser.parse(const [RecognizedLine('Damage to Armor Damage to Health 8.0%')]);
      expect(scan.detections, const [
        StatsScanDetection(field: InputField.damageToArmor, values: [8], issue: StatsScanIssue.unclearLabel),
        StatsScanDetection(field: InputField.damageToHealth, values: [8], issue: StatsScanIssue.unclearLabel),
      ]);
    });

    test('readsValueFirstLinesAndReportsALabelBetweenTwoNumbers', () {
      expect(StatsTextParser.parse(const [RecognizedLine('+6.0% Critical Hit Chance')]).confidentValues, {
        InputField.critChance: 6.0,
      });
      final scan = StatsTextParser.parse(const [RecognizedLine('1 Critical Hit Chance 30.0%')]);
      expect(
        scan.detection(InputField.critChance),
        const StatsScanDetection(field: InputField.critChance, values: [1, 30], issue: StatsScanIssue.severalValues),
      );
    });

    for (final (text, field, expected) in const [
      ('Weapon Damage 97,950', InputField.weaponDamage, 97950.0),
      ('Waffenschaden 97.950', InputField.weaponDamage, 97950.0),
      ('Damage 1,234,567', InputField.weaponDamage, 1234567.0),
      ('Magazine Size 1.000', InputField.magazineSize, 1000.0),
      ('Magazin 1,000', InputField.magazineSize, 1000.0),
      ('RPM 650.0', InputField.rpm, 650.0),
      ('Critical Hit Damage 125,5 %', InputField.critDamage, 125.5),
      ('Reload 2170 ms', InputField.reloadSeconds, 2.17),
      ('Reload Speed (ms) 2,170', InputField.reloadSeconds, 2.17),
      ('Reload Speed 2170', InputField.reloadSeconds, 2.17),
      ('Reload Speed 2,170', InputField.reloadSeconds, 2.17),
      ('Nachladezeit 2,17 Sek.', InputField.reloadSeconds, 2.17),
      ('Reload Speed 0', InputField.reloadSeconds, 0.0),
    ]) {
      test('readsNumbersInEitherConvention("$text", ${field.rawValue}, $expected)', () {
        expect(StatsTextParser.parse([RecognizedLine(text)]).confidentValues, {field: expected});
      });
    }

    for (final text in const [
      'Reload Speed +15%',
      'Rate of Fire +10%',
      'Weapon Damage +15.0%',
      'Magazine Size +20%',
      'Assault Rifle Damage 15.0%',
      'Total Weapon Damage 97,950',
      'Gesamtwaffenschaden 12,0 %',
      'Critical Hit Chance 2.17 s',
      'Weapon Damage 12',
      'Critical Hit Chance 130%',
      'Optimal Range 32 m',
    ]) {
      test('ignoresBonusesAndOtherStats("$text")', () {
        expect(StatsTextParser.parse([RecognizedLine(text)]).detections, isEmpty);
      });
    }

    test('aUnitCanNameTheField', () {
      expect(StatsTextParser.parse(const [RecognizedLine('650 RPM')]).confidentValues, {InputField.rpm: 650.0});
    });

    test('offersTheLargestNumberAsWeaponDamageWithoutCheckingIt', () {
      final lines = [
        _Page.line('Police M4', left: 60, top: 100, width: 240, height: 50),
        _Page.line('97,950', left: 60, top: 200, width: 420, height: 120),
        ..._Page.row('Critical Hit Chance', '30.0%', top: 400),
        ..._Page.row('RPM', '650', top: 460),
      ];
      final scan = StatsTextParser.parse(lines);
      expect(
        scan.detection(InputField.weaponDamage),
        const StatsScanDetection(field: InputField.weaponDamage, values: [97950], issue: StatsScanIssue.largestNumber),
      );
      expect(scan.confidentValues, {InputField.critChance: 30.0, InputField.rpm: 650.0});
    });

    test('offersEquallyLargeNumbersAsSeveralValues', () {
      final lines = [
        _Page.line('97,950', left: 60, top: 200, width: 420, height: 120),
        _Page.line('88,000', left: 600, top: 200, width: 420, height: 120),
        ..._Page.row('Critical Hit Chance', '30.0%', top: 400),
        ..._Page.row('RPM', '650', top: 460),
      ];
      expect(
        StatsTextParser.parse(lines).detection(InputField.weaponDamage),
        const StatsScanDetection(
          field: InputField.weaponDamage,
          values: [97950, 88000],
          issue: StatsScanIssue.severalValues,
        ),
      );
    });

    test('aLabeledWeaponDamageWinsOverTheLargestNumber', () {
      final lines = [
        _Page.line('Weapon Damage 90,000', left: 60, top: 100, width: 400),
        _Page.line('97,950', left: 60, top: 200, width: 420, height: 120),
        _Page.line('Critical Hit Chance 30.0%', left: 60, top: 400, width: 400),
      ];
      expect(
        StatsTextParser.parse(lines).detection(InputField.weaponDamage),
        const StatsScanDetection(field: InputField.weaponDamage, values: [90000], issue: null),
      );
    });

    test('theScreenTourSampleShowsEveryKindOfRow', () {
      final scan = StatsTextParser.parse(StatsScanSample.lines);
      expect(scan.confidentValues, {
        InputField.weaponDamage: 97950.0,
        InputField.critChance: 30.0,
        InputField.critDamage: 80.0,
        InputField.damageToArmor: 8.0,
        InputField.damageToHealth: 5.0,
        InputField.magazineSize: 30.0,
        InputField.reloadSeconds: 2.17,
      });
      expect(scan.detection(InputField.headshotDamage)?.issue, StatsScanIssue.partlyReadableLabel);
      expect(
        scan.detection(InputField.rpm),
        const StatsScanDetection(field: InputField.rpm, values: [650, 700], issue: StatsScanIssue.severalValues),
      );
      expect(scan.undetectedFields, [InputField.damageToTargetOutOfCover]);
    });
  });

  group('Stat labels', () {
    for (final (text, field) in const [
      ('Critical Hit Chance', InputField.critChance),
      ('Kritische Trefferchance', InputField.critChance),
      ('Chance auf kritische Treffer', InputField.critChance),
      ('Critical Hit Damage', InputField.critDamage),
      ('Kritischer Trefferschaden', InputField.critDamage),
      ('Headshot Damage', InputField.headshotDamage),
      ('Kopfschuss-Schaden', InputField.headshotDamage),
      ('Damage to Armor', InputField.damageToArmor),
      ('Rüstungsschaden', InputField.damageToArmor),
      ('Damage to Health', InputField.damageToHealth),
      ('Gesundheitsschaden', InputField.damageToHealth),
      ('Damage to Target out of Cover', InputField.damageToTargetOutOfCover),
      ('Schaden an Zielen außer Deckung', InputField.damageToTargetOutOfCover),
      ('Rate of Fire', InputField.rpm),
      ('Schuss pro Minute', InputField.rpm),
      ('Magazine', InputField.magazineSize),
      ('Reload Time', InputField.reloadSeconds),
      ('Nachladen', InputField.reloadSeconds),
      ('Weapon Damage', InputField.weaponDamage),
      ('Damage', InputField.weaponDamage),
    ]) {
      test('namesTheField("$text", ${field.rawValue})', () {
        expect(StatLabel(text), StatLabelField(field, isExact: true));
      });
    }

    for (final text in const [
      'Total Weapon Damage',
      'Gesamtwaffenschaden',
      'Skill Damage',
      'Accuracy',
      'Stabilität',
      'ACR',
      '',
    ]) {
      test('leavesOtherStatsAlone("$text")', () {
        expect(StatLabel(text), const StatLabelOther());
      });
    }

    test('aMisreadLetterInALongWordIsNotExact', () {
      expect(StatLabel('Kopfschuszschaden'), const StatLabelField(InputField.headshotDamage, isExact: false));
      expect(StatLabel('Crit Hit Chanse'), const StatLabelOther(), reason: 'short words must be exact');
    });

    test('findsTheFewestEditsToAnyPartOfTheText', () {
      int edits(String word, String text) => StatLabel.edits(word.codeUnits, text.codeUnits);
      expect(edits('armor', 'damagetoarmor'), 0);
      expect(edits('critical', 'crlticalhitchance'), 1);
      expect(edits('deckung', ''), 7);
    });
  });
}
