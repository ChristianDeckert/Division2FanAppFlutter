import 'package:damage_engine/damage_engine.dart';

import '../../core/util/numeric_parsing.dart';
import 'scan_characters.dart';

enum ScannedNumberUnit {
  percent,
  seconds,
  milliseconds,
  rpm,

  /// Metres or anything else no scanned field is measured in.
  other,
}

/// A number in recognized text, with the unit written right after it.
class ScannedNumber {
  const ScannedNumber(this.digits, {this.isNegative = false, this.unit});

  /// Digits and separators as read, e.g. "97,950" or "30,0".
  final String digits;
  final bool isNegative;
  final ScannedNumberUnit? unit;

  static const _english = 'en';
  static const _german = 'de';

  /// What this number can mean as `field`. Empty when it can't be that field's value (a
  /// percentage for the rate of fire is a bonus, not the rate); more than one when the
  /// grouping and decimal conventions both give a plausible value.
  List<double> values(InputField field, {bool labelSaysMilliseconds = false}) {
    if (isNegative || !_units(field).contains(unit)) return const [];
    final readings = field.isWholeNumber ? _wholeNumberReadings : _decimalReadings;
    final values = <double>[];
    for (final reading in readings) {
      final value = field == InputField.reloadSeconds
          ? _seconds(reading, labelSaysMilliseconds: labelSaysMilliseconds)
          : reading;
      if (field.isPlausibleScanValue(value) && !values.contains(value)) values.add(value);
    }
    return values;
  }

  static List<ScannedNumberUnit?> _units(InputField field) => switch (field) {
    InputField.weaponDamage || InputField.magazineSize => const [null],
    InputField.rpm => const [null, ScannedNumberUnit.rpm],
    InputField.reloadSeconds => const [null, ScannedNumberUnit.seconds, ScannedNumberUnit.milliseconds],
    _ => const [null, ScannedNumberUnit.percent],
  };

  List<double> get _decimalReadings {
    final readings = <double>[];
    for (final locale in const [_english, _german]) {
      final value = NumericParsing.parse(digits, locale);
      if (value != null && !readings.contains(value)) readings.add(value);
    }
    return readings;
  }

  /// The game shows whole numbers without decimals, so a separator before three digits groups
  /// thousands: "1.000" is 1000, not 1.
  List<double> get _wholeNumberReadings {
    final groups = digits.split(RegExp('[.,]'));
    if (groups.length > 1 &&
        groups.first.isNotEmpty &&
        groups.first.length <= 3 &&
        groups.skip(1).every((group) => group.length == 3)) {
      final value = double.tryParse(groups.join());
      if (value != null) return [value];
    }
    return _decimalReadings.where((value) => value == value.roundToDouble()).toList();
  }

  /// Reload is shown in seconds or milliseconds; without a unit, more than 100 can only be milliseconds.
  double _seconds(double reading, {required bool labelSaysMilliseconds}) => switch (unit) {
    ScannedNumberUnit.milliseconds => reading / 1000,
    ScannedNumberUnit.seconds => reading,
    _ => labelSaysMilliseconds || reading >= 100 ? reading / 1000 : reading,
  };

  @override
  bool operator ==(Object other) =>
      other is ScannedNumber && other.digits == digits && other.isNegative == isNegative && other.unit == unit;

  @override
  int get hashCode => Object.hash(digits, isNegative, unit);

  @override
  String toString() => 'ScannedNumber(${isNegative ? '-' : ''}$digits, $unit)';
}

extension InputFieldScanning on InputField {
  bool get isWholeNumber => switch (this) {
    InputField.weaponDamage || InputField.rpm || InputField.magazineSize => true,
    _ => false,
  };

  /// Whether a Weapon Stats page can show `value`; anything else is a misread or a different number.
  bool isPlausibleScanValue(double value) => switch (this) {
    InputField.weaponDamage => value >= 100 && value <= 100000000,
    InputField.rpm => value >= 10 && value <= 2000,
    InputField.magazineSize => value >= 1 && value <= 2000,
    // Some guns reload instantly; anything else between 0 and 0.1 s is "2,170 ms" read as 2.17.
    InputField.reloadSeconds => value == 0 || (value >= 0.1 && value <= 30),
    InputField.critChance => value >= 0 && value <= 100,
    InputField.critDamage || InputField.headshotDamage => value >= 0 && value <= 1000,
    _ => value >= 0 && value <= 500,
  };
}

/// A recognized line cut into label text and numbers, in reading order.
sealed class LineSegment {
  const LineSegment();

  static List<LineSegment> segments(String text) {
    final characters = _repairingDigits(ScanCharacters.of(text));
    final segments = <LineSegment>[];
    final label = StringBuffer();
    var index = 0;

    void endLabel() {
      final trimmed = ScanCharacters.trimmingWhitespaceAndPunctuation(label.toString());
      if (ScanCharacters.of(trimmed).where(ScanCharacters.isLetter).length >= 2) {
        segments.add(LabelSegment(trimmed));
      }
      label.clear();
    }

    while (index < characters.length) {
      if (_number(index, characters) case (final number, final end)) {
        endLabel();
        segments.add(NumberSegment(number));
        index = end;
      } else {
        label.write(characters[index]);
        index += 1;
      }
    }
    endLabel();
    return segments;
  }

  static const _lookalikes = {'O': '0', 'o': '0', 'I': '1', 'l': '1', '|': '1'};
  static const _letterLookalikes = {'0': 'o', '1': 'i'};

  /// OCR reads "30.0" as "3O.0" and "Headshot" as "Headsh0t" now and then. A 0 or 1 between
  /// two letters becomes a letter. A lookalike next to a digit, or right after a digit's
  /// decimal separator, becomes that digit unless it sits inside a word.
  static List<String> _repairingDigits(List<String> characters) {
    final result = [...characters];
    for (var index = 0; index < characters.length; index++) {
      // `before` is already repaired, `after` not yet, as on iOS.
      final before = _at(result, index - 1);
      final after = _at(characters, index + 1);
      final letter = _letterLookalikes[characters[index]];
      if (letter != null) {
        if (ScanCharacters.isLetter(before) && ScanCharacters.isLetter(after)) result[index] = letter;
        continue;
      }
      final digit = _lookalikes[characters[index]];
      if (digit == null) continue;
      final isDecimalPlace = (before == '.' || before == ',') && ScanCharacters.isAsciiDigit(_at(result, index - 2));
      final nextToDigit = ScanCharacters.isAsciiDigit(before) || ScanCharacters.isAsciiDigit(after) || isDecimalPlace;
      final insideWord = [before, after].any(
        (neighbour) => neighbour != null && ScanCharacters.isLetter(neighbour) && !_lookalikes.containsKey(neighbour),
      );
      if (nextToDigit && !insideWord) result[index] = digit;
    }
    return result;
  }

  static (ScannedNumber, int)? _number(int start, List<String> characters) {
    var index = start;
    var isNegative = false;
    if (const ['+', '-', '−', '–'].contains(characters[index])) {
      if (!ScanCharacters.isAsciiDigit(_at(characters, index + 1))) return null;
      isNegative = characters[index] != '+';
      index += 1;
    }
    if (!ScanCharacters.isAsciiDigit(characters[index])) return null;

    final digits = StringBuffer();
    while (index < characters.length) {
      final character = characters[index];
      final separatorLength = character == '.' || character == ',' ? _separatorLength(index, characters) : null;
      if (ScanCharacters.isAsciiDigit(character)) {
        digits.write(character);
        index += 1;
      } else if (separatorLength != null) {
        digits.write(character);
        index += separatorLength;
      } else if ((character == '\u00A0' || character == '\u202F') &&
          ScanCharacters.isAsciiDigit(_at(characters, index + 1))) {
        index += 1;
      } else {
        break;
      }
    }
    final (unit, end) = _unit(index, characters);
    return (ScannedNumber(digits.toString(), isNegative: isNegative, unit: unit), end);
  }

  /// 1 for a separator followed by a digit, 2 for "97, 950" where OCR put a space into the
  /// grouping, `null` when the separator ends the number.
  static int? _separatorLength(int index, List<String> characters) {
    if (ScanCharacters.isAsciiDigit(_at(characters, index + 1))) return 1;
    final isGroupAfterSpace =
        _at(characters, index + 1) == ' ' &&
        [index + 2, index + 3, index + 4].every((position) => ScanCharacters.isAsciiDigit(_at(characters, position))) &&
        !ScanCharacters.isAsciiDigit(_at(characters, index + 5));
    return isGroupAfterSpace ? 2 : null;
  }

  static (ScannedNumberUnit?, int) _unit(int start, List<String> characters) {
    var index = start;
    while (_at(characters, index) == ' ') {
      index += 1;
    }
    if (_at(characters, index) == '%') return (ScannedNumberUnit.percent, index + 1);
    final word = <String>[];
    while (ScanCharacters.isLetter(_at(characters, index + word.length))) {
      word.add(characters[index + word.length]);
    }
    final unit = switch (word.join().toLowerCase()) {
      'ms' => ScannedNumberUnit.milliseconds,
      's' || 'sec' || 'sek' => ScannedNumberUnit.seconds,
      'rpm' || 'spm' => ScannedNumberUnit.rpm,
      'm' => ScannedNumberUnit.other,
      _ => null,
    };
    return unit == null ? (null, start) : (unit, index + word.length);
  }

  static String? _at(List<String> characters, int index) =>
      index >= 0 && index < characters.length ? characters[index] : null;
}

final class LabelSegment extends LineSegment {
  const LabelSegment(this.text);

  final String text;

  @override
  bool operator ==(Object other) => other is LabelSegment && other.text == text;

  @override
  int get hashCode => text.hashCode;
}

final class NumberSegment extends LineSegment {
  const NumberSegment(this.number);

  final ScannedNumber number;

  @override
  bool operator ==(Object other) => other is NumberSegment && other.number == number;

  @override
  int get hashCode => number.hashCode;
}
