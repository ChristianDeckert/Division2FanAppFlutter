/// JSON text exactly as Swift's `JSONEncoder` writes it with `outputFormatting = .sortedKeys`, so
/// share links made here are byte for byte the links the iOS app makes for the same build.
///
/// It differs from `jsonEncode` in three ways: keys are sorted at every level, doubles are written
/// as Swift's `description` without a trailing `.0` (`5000`, `1e+16`, `1e-05`), and `/` is
/// escaped as `\/`.
String swiftSortedKeysJson(Object? value) {
  final buffer = StringBuffer();
  _write(value, buffer);
  return buffer.toString();
}

/// A value `swiftSortedKeysJson` has no JSON form for.
final class SwiftJsonEncodingError implements Exception {
  const SwiftJsonEncodingError(this.message);

  final String message;

  @override
  String toString() => 'SwiftJsonEncodingError: $message';
}

void _write(Object? value, StringBuffer buffer) {
  switch (value) {
    case null:
      buffer.write('null');
    case bool():
      buffer.write(value ? 'true' : 'false');
    case int():
      buffer.write(value);
    case double():
      buffer.write(swiftJsonNumber(value));
    case String():
      _writeString(value, buffer);
    case List<Object?>():
      buffer.write('[');
      for (var index = 0; index < value.length; index++) {
        if (index > 0) buffer.write(',');
        _write(value[index], buffer);
      }
      buffer.write(']');
    case Map<String, Object?>():
      final keys = value.keys.toList()..sort(_compareKeys);
      buffer.write('{');
      for (var index = 0; index < keys.length; index++) {
        if (index > 0) buffer.write(',');
        _writeString(keys[index], buffer);
        buffer.write(':');
        _write(value[keys[index]], buffer);
      }
      buffer.write('}');
    default:
      throw SwiftJsonEncodingError('${value.runtimeType} has no JSON form');
  }
}

/// Foundation's `.sortedKeys` order ignores case first; case only decides between keys that are
/// otherwise equal. (Its digit-aware ordering is left out: no build key contains a digit.)
int _compareKeys(String a, String b) {
  final ignoringCase = a.toLowerCase().compareTo(b.toLowerCase());
  return ignoringCase != 0 ? ignoringCase : a.compareTo(b);
}

void _writeString(String text, StringBuffer buffer) {
  buffer.write('"');
  for (final rune in text.runes) {
    switch (rune) {
      case 0x22:
        buffer.write(r'\"');
      case 0x5C:
        buffer.write(r'\\');
      case 0x2F:
        buffer.write(r'\/');
      case 0x08:
        buffer.write(r'\b');
      case 0x0C:
        buffer.write(r'\f');
      case 0x0A:
        buffer.write(r'\n');
      case 0x0D:
        buffer.write(r'\r');
      case 0x09:
        buffer.write(r'\t');
      case < 0x20:
        buffer.write('\\u${rune.toRadixString(16).padLeft(4, '0')}');
      default:
        buffer.writeCharCode(rune);
    }
  }
  buffer.write('"');
}

/// A finite double as Swift's `JSONEncoder` writes it: the shortest digits that read back as the
/// same value, in exponent form above 2^53 and below 0.0001, and without a trailing `.0`.
String swiftJsonNumber(double value) {
  if (!value.isFinite) throw SwiftJsonEncodingError('$value is not a JSON number');
  if (value == 0) return value.isNegative ? '-0' : '0';

  // Dart's shortest round-trip digits, e.g. "1.2345e+4" or "5e-324".
  final exponential = value.abs().toStringAsExponential();
  final e = exponential.indexOf('e');
  final digits = exponential.substring(0, e).replaceFirst('.', '');
  // Swift's decimal exponent: the value is 0.<digits> × 10^decimalExponent.
  final decimalExponent = int.parse(exponential.substring(e + 1)) + 1;
  final sign = value.isNegative ? '-' : '';

  if (decimalExponent < -3 || value.abs() > 9007199254740992) {
    final exponent = decimalExponent - 1;
    final mantissa = digits.length == 1 ? digits : '${digits[0]}.${digits.substring(1)}';
    final exponentDigits = exponent.abs().toString().padLeft(2, '0');
    return '$sign${mantissa}e${exponent < 0 ? '-' : '+'}$exponentDigits';
  }
  if (decimalExponent <= 0) return '${sign}0.${'0' * -decimalExponent}$digits';
  if (decimalExponent >= digits.length) return '$sign$digits${'0' * (decimalExponent - digits.length)}';
  return '$sign${digits.substring(0, decimalExponent)}.${digits.substring(decimalExponent)}';
}
