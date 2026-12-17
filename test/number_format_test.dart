import 'dart:ui' show Locale;

import 'package:dps_calculator/core/l10n/l10n.dart';
import 'package:dps_calculator/core/util/number_format.dart';
import 'package:dps_calculator/core/util/numeric_parsing.dart';
import 'package:flutter_test/flutter_test.dart';

/// Every expected text is what Foundation's `FormatStyle` prints on iOS for the `en` and `de` locales.
void main() {
  const english = 'en';
  const german = 'de';

  group('Half-even rounding', () {
    test('damageTextRoundsHalfToEven', () {
      expect(84800.5.damageText(english), '84,800');
      expect(84800.5.damageText(german), '84.800');
      expect(84801.5.damageText(english), '84,802');
      expect(84801.5.damageText(german), '84.802');
      expect(0.5.damageText(english), '0');
      expect(2.5.damageText(english), '2');
      expect(3.5.damageText(english), '4');
    });

    test('roundsTheShortestDecimalNotTheBinaryValue', () {
      // 2.675 is stored as 2.67499999…; Foundation rounds the decimal 2.675.
      expect(formatDecimal(2.675, english, minFractionDigits: 2, maxFractionDigits: 2), '2.68');
      expect(formatDecimal(2.675, german, minFractionDigits: 2, maxFractionDigits: 2), '2,68');
      expect(2.675.multiplierText(english), '× 2.68');
      expect(2.675.multiplierText(german), '× 2,68');
      expect(NumericParsing.editingText(2.675, english), '2.68');
      expect(0.35.secondsText(english), '0.4\u00A0s');
      expect(0.35.secondsText(german), '0,4\u00A0s');
    });

    test('dropsAnExactHalfTowardsTheEvenDigit', () {
      expect(0.25.secondsText(english), '0.2\u00A0s');
      expect(1.45.secondsText(english), '1.4\u00A0s');
      expect(1.905.reloadText(english), '1.9\u00A0s');
      expect(1.905.reloadText(german), '1,9\u00A0s');
      expect(37.25.roundsText(english), '37.2');
      expect(37.25.roundsText(german), '37,2');
    });
  });

  group('Percent change', () {
    for (final (value, englishText, germanText) in const [
      (0.123, '+12.3%', '+12,3\u00A0%'),
      (-0.05, '-5.0%', '-5,0\u00A0%'),
      (0.0, '+0.0%', '+0,0\u00A0%'),
      (1.0, '+100.0%', '+100,0\u00A0%'),
      (12.345, '+1,234.5%', '+1.234,5\u00A0%'),
      (0.0005, '+0.0%', '+0,0\u00A0%'),
      (0.0015, '+0.2%', '+0,2\u00A0%'),
      (-0.0001, '-0.0%', '-0,0\u00A0%'),
    ]) {
      test('percentChangeText($value)', () {
        expect(value.percentChangeText(english), englishText);
        expect(value.percentChangeText(german), germanText);
      });
    }
  });

  group('Compact damage', () {
    for (final (value, englishText, germanText) in const [
      (85000.0, '85K', '85.000'),
      (84800.0, '84.8K', '84.800'),
      (84850.0, '84.8K', '84.800'),
      (1200000.0, '1.2M', '1,2\u00A0Mio.'),
      (1234567.0, '1.23M', '1,23\u00A0Mio.'),
      (-1200000.0, '-1.2M', '-1,2\u00A0Mio.'),
      (9999.0, '10K', '10.000'),
      (12345.0, '12.3K', '12.300'),
      (999.0, '999', '999'),
      (0.0, '0', '0'),
      (1500000000.0, '1.5B', '1,5\u00A0Mrd.'),
      // Foundation groups the number in front of the largest unit from five digits on.
      (1.23e17, '123,000T', '123.000\u00A0Bio.'),
      (1e15, '1000T', '1000\u00A0Bio.'),
    ]) {
      test('compactDamageText($value)', () {
        expect(value.compactDamageText(english), englishText);
        expect(value.compactDamageText(german), germanText);
      });
    }

    test('compactDamageTextOfInfinityAndNaN', () {
      for (final locale in [english, german]) {
        expect(double.infinity.compactDamageText(locale), '∞');
        expect(double.negativeInfinity.compactDamageText(locale), '-∞');
        expect(double.nan.compactDamageText(locale), 'NaN');
      }
    });
  });

  group('Huge values', () {
    test('damageTextFrom2To63On', () {
      expect(1e19.damageText(english), '10,000,000,000,000,000,000');
      expect(1e19.damageText(german), '10.000.000.000.000.000.000');
      expect(1e21.damageText(english), '1,000,000,000,000,000,000,000');
      expect(1e19.secondsText(english), '10,000,000,000,000,000,000.0\u00A0s');
      expect(1e19.secondsText(german), '10.000.000.000.000.000.000,0\u00A0s');
    });

    test('editingTextOfAHugeValueReadsBack', () {
      for (final locale in [english, german]) {
        final text = NumericParsing.editingText(1e21, locale);
        expect(text, '1000000000000000000000');
        expect(NumericParsing.parse(text, locale), 1e21);
      }
    });

    test('infinityAndNaNPrintLikeFoundation', () {
      expect(double.infinity.damageText(english), '∞');
      expect(double.negativeInfinity.damageText(german), '-∞');
      expect(double.nan.damageText(english), 'NaN');
      expect(double.infinity.secondsText(english), '∞\u00A0s');
    });
  });

  group('Localized int placeholders', () {
    test('groupLikeStringLocalized', () {
      expect(
        lookupAppLocalizations(const Locale('en')).tooManyShotsToChartMoreThan(20000),
        'Too many shots to chart: more than 20,000 shots and reloads.',
      );
      expect(
        lookupAppLocalizations(const Locale('de')).tooManyShotsToChartMoreThan(20000),
        'Zu viele Schüsse für das Diagramm: mehr als 20.000 Schüsse und Nachladevorgänge.',
      );
    });
  });
}
