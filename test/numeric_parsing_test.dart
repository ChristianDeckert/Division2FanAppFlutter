import 'package:dps_calculator/core/util/numeric_parsing.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Number entry', () {
    // The app passes `context.l10n.localeName`.
    const german = 'de';
    const english = 'en';

    for (final (text, expected) in const [
      ('12,5', 12.5),
      ('12.5', 12.5),
      ('150.000', 150000.0),
      ('1.234,5', 1234.5),
      ('2,17', 2.17),
      ('650', 650.0),
      (',5', 0.5),
      ('5,', 5.0),
      (' 1 234 ', 1234.0),
    ]) {
      test('german("$text", $expected)', () {
        expect(NumericParsing.parse(text, german), expected);
      });
    }

    for (final (text, expected) in const [
      ('12.5', 12.5),
      ('12,5', 12.5),
      ('150,000', 150000.0),
      ('1,234.5', 1234.5),
      ('2.17', 2.17),
    ]) {
      test('english("$text", $expected)', () {
        expect(NumericParsing.parse(text, english), expected);
      });
    }

    for (final text in const ['', 'abc', '1,2,3', '1.2.3,4,5', '-5', '12a']) {
      test('rejectsInvalidText("$text")', () {
        expect(NumericParsing.parse(text, german), isNull);
        expect(NumericParsing.parse(text, english), isNull);
      });
    }

    test('editingTextUsesTheLocaleDecimalSeparatorWithoutGrouping', () {
      expect(NumericParsing.editingText(2.17, german), '2,17');
      expect(NumericParsing.editingText(150000, german), '150000');
      expect(NumericParsing.editingText(2.17, english), '2.17');
    });
  });
}
