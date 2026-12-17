import 'package:intl/intl.dart';

import 'number_format.dart';

/// Parses numbers the way players type them, in either convention: a German player may type
/// "12,5" or "12.5" and "150.000" for 150000; an English player "12.5" or "150,000".
/// `locale` is an intl locale name such as `context.l10n.localeName`.
abstract final class NumericParsing {
  static double? parse(String text, String locale) {
    final cleaned = text.replaceAll(_whitespace, '');
    if (cleaned.isEmpty) return null;

    final decimal = NumberFormat.decimalPattern(locale).symbols.DECIMAL_SEP;
    final other = decimal == ',' ? '.' : ',';

    if (cleaned.contains(decimal)) {
      final parts = cleaned.split(decimal);
      if (parts.length != 2) return null;
      final integer = parts[0].replaceAll(other, '');
      if (!_isGroupedInteger(parts[0], other) && parts[0].contains(other)) return null;
      return _number(integer, parts[1]);
    }

    if (cleaned.contains(other)) {
      if (_isGroupedInteger(cleaned, other)) {
        return _number(cleaned.replaceAll(other, ''), '');
      }
      final parts = cleaned.split(other);
      if (parts.length != 2) return null;
      return _number(parts[0], parts[1]);
    }

    return _number(cleaned, '');
  }

  /// The text an input field shows for `value`: up to two decimals, no grouping.
  static String editingText(double value, String locale) => formatDecimal(value, locale, grouping: false);

  // Swift's `Character.isWhitespace` covers U+0085, the regular expression `\s` doesn't. Both
  // cover the no-break spaces that formatted numbers contain.
  static final _whitespace = RegExp(r'[\s\u0085]');

  /// "1.234.567" style: every group after a separator has exactly three digits.
  static bool _isGroupedInteger(String text, String separator) {
    final groups = text.split(separator);
    if (groups.length < 2 || groups.first.isEmpty || groups.first.length > 3) return false;
    return groups.every(_isDigits) && groups.skip(1).every((group) => group.length == 3);
  }

  static double? _number(String integer, String fraction) {
    final whole = integer.isEmpty ? '0' : integer;
    if (!_isDigits(whole) || !_isDigits(fraction)) return null;
    return double.parse(fraction.isEmpty ? whole : '$whole.$fraction');
  }

  static final _digits = RegExp(r'^[0-9]*$');

  static bool _isDigits(String text) => _digits.hasMatch(text);
}
