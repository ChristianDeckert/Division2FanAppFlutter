import 'package:intl/intl.dart';
import 'package:intl/number_symbols.dart';

/// Number texts as the iOS app formats them with Foundation's `FormatStyle`, in the app's locale:
/// German `84.800`, English `84,800`. `locale` is an intl locale name such as
/// `context.l10n.localeName`.
extension NumberText on double {
  /// Whole damage numbers: `84,800`.
  String damageText(String locale) => formatDecimal(this, locale, maxFractionDigits: 0);

  /// `× 1.25`.
  String multiplierText(String locale) =>
      '× ${formatDecimal(this, locale, minFractionDigits: 2, maxFractionDigits: 2)}';

  /// A ratio as a signed percentage with one decimal: `0.123` is `+12.3%`, in German `+12,3 %`.
  String percentChangeText(String locale) {
    final format = NumberFormat.decimalPattern(locale);
    final symbols = format.symbols;
    final percent = _roundHalfEven(this, fractionDigits: 1, scale: 2);
    final number = formatDecimal(percent.abs(), locale, minFractionDigits: 1, maxFractionDigits: 1);
    // Like ICU's "sign always": a negative value that rounds to zero keeps its minus.
    final sign = percent.isNegative ? symbols.MINUS_SIGN : symbols.PLUS_SIGN;
    return symbols.PERCENT_PATTERN.replaceFirst(RegExp('[#0,.]+'), '$sign$number');
  }

  /// Effective magazines can be fractional (e.g. 37.5 rounds with Redline).
  String roundsText(String locale) => formatDecimal(this, locale, maxFractionDigits: 1);

  /// `2.4 s`, always one decimal.
  String secondsText(String locale) =>
      '${formatDecimal(this, locale, minFractionDigits: 1, maxFractionDigits: 1)}\u00A0s';

  /// Gun reload times have up to two decimals (1.91 s).
  String reloadText(String locale) => '${formatDecimal(this, locale, maxFractionDigits: 2)}\u00A0s';

  /// Short chart labels with up to three significant digits, like Foundation's compact name
  /// notation: `85K` and `1.2M` in English; German shortens only millions and up (`84.800`,
  /// `1,2 Mio.`).
  String compactDamageText(String locale) {
    // intl's compact format throws for ∞ and NaN; Foundation prints them like any other number.
    if (!isFinite) return formatDecimal(this, locale);
    final rounded = _roundHalfEven(this, significantDigits: 3);
    final compact = NumberFormat.compact(locale: locale).format(rounded);
    // intl leaves numbers without a compact form ungrouped; ICU groups them from five digits on.
    if (!_letter.hasMatch(compact) && rounded.abs() >= 10000) {
      return formatDecimal(rounded, locale, maxFractionDigits: 0);
    }
    // The same for the number in front of the largest unit: 123,000T, German 123.000 Bio.
    final separator = NumberFormat.decimalPattern(locale).symbols.GROUP_SEP;
    return compact.replaceFirstMapped(_fiveOrMoreDigits, (match) => _group(match[0]!, separator));
  }
}

final _letter = RegExp(r'\p{L}', unicode: true);
final _fiveOrMoreDigits = RegExp(r'\d{5,}');

String _group(String digits, String separator) {
  final buffer = StringBuffer();
  for (var index = 0; index < digits.length; index++) {
    if (index > 0 && (digits.length - index) % 3 == 0) buffer.write(separator);
    buffer.write(digits[index]);
  }
  return buffer.toString();
}

/// `value` with `minFractionDigits` to `maxFractionDigits` decimals in `locale`, grouped unless
/// `grouping` is off. Rounds half to even like Foundation's `FormatStyle`.
String formatDecimal(
  double value,
  String locale, {
  int minFractionDigits = 0,
  int maxFractionDigits = 2,
  bool grouping = true,
}) {
  final format = NumberFormat.decimalPattern(locale)
    ..minimumFractionDigits = minFractionDigits
    ..maximumFractionDigits = maxFractionDigits;
  if (!grouping) format.turnOffGrouping();
  final rounded = _roundHalfEven(value, fractionDigits: maxFractionDigits);
  // intl formats through a 64-bit integer and prints wrong digits from 2^63 on (1e19 comes out as
  // 9,223,372,036,854,775,807); ICU prints the shortest decimal. Doubles this large are whole.
  if (rounded.isFinite && rounded.abs() >= _twoToThe63) {
    return _formatHugeInteger(rounded, format.symbols, minFractionDigits: minFractionDigits, grouping: grouping);
  }
  return format.format(rounded);
}

const _twoToThe63 = 9223372036854775808.0;

String _formatHugeInteger(
  double value,
  NumberSymbols symbols, {
  required int minFractionDigits,
  required bool grouping,
}) {
  final text = value.abs().toString();
  final exponentStart = text.indexOf('e');
  final mantissa = exponentStart < 0 ? text : text.substring(0, exponentStart);
  final exponent = exponentStart < 0 ? 0 : int.parse(text.substring(exponentStart + 1));
  final pointStart = mantissa.indexOf('.');
  final integerLength = (pointStart < 0 ? mantissa.length : pointStart) + exponent;
  final digits = mantissa.replaceFirst('.', '').padRight(integerLength, '0').substring(0, integerLength);
  final buffer = StringBuffer(value.isNegative ? symbols.MINUS_SIGN : '');
  buffer.write(grouping ? _group(digits, symbols.GROUP_SEP) : digits);
  if (minFractionDigits > 0) buffer.write('${symbols.DECIMAL_SEP}${'0' * minFractionDigits}');
  return buffer.toString();
}

/// Rounds the shortest decimal form of `value` half to even, as ICU and so Foundation's
/// `FormatStyle` do. intl rounds the binary value half away from zero, which differs for values
/// like 84800.5 (iOS shows 84,800) or 2.675 (iOS shows 2.68). `scale` moves the decimal point
/// first: 2 for percentages. Pass either `fractionDigits` or `significantDigits`.
double _roundHalfEven(double value, {int? fractionDigits, int? significantDigits, int scale = 0}) {
  if (!value.isFinite || value == 0) return value * _powerOfTen(scale);

  // Dart prints the shortest decimal that reads back as `value`: "2.675", "1e+21", "1.5e-7".
  final text = value.abs().toString();
  final exponentStart = text.indexOf('e');
  final mantissa = exponentStart < 0 ? text : text.substring(0, exponentStart);
  final exponent = exponentStart < 0 ? 0 : int.parse(text.substring(exponentStart + 1));
  final pointStart = mantissa.indexOf('.');
  final digits = pointStart < 0 ? mantissa : mantissa.replaceFirst('.', '');
  final integerDigits = (pointStart < 0 ? mantissa.length : pointStart) + exponent + scale;

  final int keep;
  if (fractionDigits != null) {
    keep = integerDigits + fractionDigits;
  } else {
    keep = digits.indexOf(RegExp('[1-9]')) + significantDigits!;
  }
  if (keep >= digits.length) {
    final exact = double.parse('${digits}e${integerDigits - digits.length}');
    return value.isNegative ? -exact : exact;
  }

  final kept = keep <= 0 ? '' : digits.substring(0, keep);
  final bool roundsUp;
  if (keep < 0) {
    roundsUp = false;
  } else {
    final dropped = digits.substring(keep);
    final first = dropped.codeUnitAt(0) - 0x30;
    if (first != 5) {
      roundsUp = first > 5;
    } else if (dropped.substring(1).contains(RegExp('[1-9]'))) {
      roundsUp = true;
    } else {
      roundsUp = kept.isNotEmpty && (kept.codeUnitAt(kept.length - 1) - 0x30).isOdd;
    }
  }
  var integer = BigInt.parse(kept.isEmpty ? '0' : kept);
  if (roundsUp) integer += BigInt.one;
  final rounded = double.parse('${integer}e${integerDigits - keep}');
  return value.isNegative ? -rounded : rounded;
}

double _powerOfTen(int exponent) => double.parse('1e$exponent');
