import 'dart:convert';

import 'package:meta/meta.dart';

/// The cases of Swift's `DecodingError`.
enum DecodingErrorKind {
  typeMismatch,
  valueNotFound,
  keyNotFound,

  /// The value has the expected JSON type but cannot be used: an unknown enum raw value, a
  /// number that is no integer, an invalid URL, or text that is not JSON at all.
  dataCorrupted,
}

/// JSON that does not decode into the expected type. Mirrors Swift's `DecodingError`, so data
/// the iOS app rejects is rejected here as well.
@immutable
final class DecodingError implements Exception {
  DecodingError(
    this.kind,
    this.debugDescription, {
    List<Object> codingPath = const [],
  }) : codingPath = List.unmodifiable(codingPath);

  final DecodingErrorKind kind;

  /// Keys (`String`) and list indices (`int`) from the decoded root to the failing value.
  final List<Object> codingPath;

  final String debugDescription;

  /// `codingPath` written as `modifiers[3].variants[0].id`.
  String get path {
    final buffer = StringBuffer();
    for (final component in codingPath) {
      if (component is int) {
        buffer.write('[$component]');
      } else {
        if (buffer.isNotEmpty) buffer.write('.');
        buffer.write(component);
      }
    }
    return buffer.toString();
  }

  @override
  String toString() {
    final location = codingPath.isEmpty ? 'the top level' : path;
    return 'DecodingError.${kind.name} at $location: $debugDescription';
  }
}

/// Writes the doubles JSON numbers cannot hold (infinity, NaN) as strings and reads them back,
/// like Swift's `JSONEncoder.NonConformingFloatEncodingStrategy.convertToString` and
/// `JSONDecoder.NonConformingFloatDecodingStrategy.convertFromString`. The iOS share links use
/// `inf`, `-inf` and `nan`, so a value typed beyond the double range survives the link and shows
/// up as an invalid input after the import.
@immutable
final class NonConformingFloatStrategy {
  const NonConformingFloatStrategy({
    required this.positiveInfinity,
    required this.negativeInfinity,
    required this.nan,
  });

  final String positiveInfinity;
  final String negativeInfinity;
  final String nan;

  /// `value` itself when it is finite, otherwise its string.
  Object encode(double value) {
    if (value == double.infinity) return positiveInfinity;
    if (value == double.negativeInfinity) return negativeInfinity;
    if (value.isNaN) return nan;
    return value;
  }

  /// The non-finite double `text` stands for, `null` when it is none of the three strings.
  double? decode(String text) {
    if (text == positiveInfinity) return double.infinity;
    if (text == negativeInfinity) return double.negativeInfinity;
    if (text == nan) return double.nan;
    return null;
  }

  @override
  bool operator ==(Object other) =>
      other is NonConformingFloatStrategy &&
      other.positiveInfinity == positiveInfinity &&
      other.negativeInfinity == negativeInfinity &&
      other.nan == nan;

  @override
  int get hashCode => Object.hash(positiveInfinity, negativeInfinity, nan);
}

/// A JSON object read like a Swift `KeyedDecodingContainer`: a missing key and a `null` value
/// fail `decode` and give `null` from `decodeIfPresent`.
final class JsonObject {
  const JsonObject(this.json);

  final Map<String, dynamic> json;

  T decode<T>(String key, T Function(Object value) decodeValue) {
    if (!json.containsKey(key)) {
      throw DecodingError(
        DecodingErrorKind.keyNotFound,
        'No value associated with key "$key".',
        codingPath: [key],
      );
    }
    final Object? value = json[key];
    if (value == null) {
      throw DecodingError(
        DecodingErrorKind.valueNotFound,
        'Expected a value for key "$key" but found null instead.',
        codingPath: [key],
      );
    }
    return decodingNested(key, () => decodeValue(value));
  }

  T? decodeIfPresent<T>(String key, T Function(Object value) decodeValue) {
    final Object? value = json[key];
    if (value == null) return null;
    return decodingNested(key, () => decodeValue(value));
  }
}

/// Runs `decode` and prefixes the coding path of any `DecodingError` with `keyOrIndex`.
T decodingNested<T>(Object keyOrIndex, T Function() decode) {
  try {
    return decode();
  } on DecodingError catch (error) {
    throw DecodingError(
      error.kind,
      error.debugDescription,
      codingPath: [keyOrIndex, ...error.codingPath],
    );
  }
}

DecodingError _typeMismatch(String expected, Object value) {
  final found = switch (value) {
    String() => 'a string',
    num() => 'a number',
    bool() => 'a bool',
    List<Object?>() => 'an array',
    Map<Object?, Object?>() => 'a dictionary',
    _ => 'a ${value.runtimeType}',
  };
  return DecodingError(
    DecodingErrorKind.typeMismatch,
    'Expected to decode $expected but found $found instead.',
  );
}

/// Accepts JSON integers and decimals, and the strings of `nonConformingFloats` where given.
@internal
double decodeDouble(
  Object value, [
  NonConformingFloatStrategy? nonConformingFloats,
]) {
  if (value is num) return value.toDouble();
  if (value is String && nonConformingFloats != null) {
    final decoded = nonConformingFloats.decode(value);
    if (decoded != null) return decoded;
  }
  throw _typeMismatch('Double', value);
}

/// Accepts a decimal only when it is a whole number, like Swift's `JSONDecoder`.
int decodeInt(Object value) {
  if (value is int) return value;
  if (value is double) {
    if (value.isFinite &&
        value == value.truncateToDouble() &&
        value >= -9223372036854775808.0 &&
        value < 9223372036854775808.0) {
      return value.toInt();
    }
    throw DecodingError(
      DecodingErrorKind.dataCorrupted,
      'Parsed JSON number <$value> does not fit in Int.',
    );
  }
  throw _typeMismatch('Int', value);
}

@internal
bool decodeBool(Object value) =>
    value is bool ? value : throw _typeMismatch('Bool', value);

String decodeString(Object value) =>
    value is String ? value : throw _typeMismatch('String', value);

@internal
Uri decodeUrl(Object value) {
  final text = decodeString(value);
  final Uri? url = text.isEmpty ? null : Uri.tryParse(text);
  if (url == null) {
    throw DecodingError(
      DecodingErrorKind.dataCorrupted,
      'Invalid URL string: "$text".',
    );
  }
  return url;
}

Map<String, dynamic> decodeObject(Object value) {
  if (value is Map<String, dynamic>) return value;
  throw _typeMismatch('Dictionary', value);
}

/// Decodes every element; a `null` element fails like in Swift, it is never skipped.
List<T> decodeList<T>(Object value, T Function(Object element) decodeElement) {
  if (value is! List<Object?>) throw _typeMismatch('Array', value);
  return List.unmodifiable([
    for (var index = 0; index < value.length; index++)
      decodingNested(index, () {
        final element = value[index];
        if (element == null) {
          throw DecodingError(
            DecodingErrorKind.valueNotFound,
            'Expected a value but found null instead.',
          );
        }
        return decodeElement(element);
      }),
  ]);
}

/// Parses `text` and checks that it holds a JSON object.
Map<String, dynamic> decodeJsonText(String text) {
  final Object? decoded;
  try {
    decoded = jsonDecode(text);
  } on FormatException catch (error) {
    throw DecodingError(
      DecodingErrorKind.dataCorrupted,
      'The given data was not valid JSON: ${error.message}',
    );
  }
  if (decoded == null) {
    throw DecodingError(
      DecodingErrorKind.valueNotFound,
      'Expected a dictionary but found null.',
    );
  }
  return decodeObject(decoded);
}

/// The enum case whose raw value is `rawValue`; an unknown raw value throws like Swift's
/// `Decodable` conformance of a `RawRepresentable` enum.
@internal
T enumFromRaw<T extends Enum>(
  List<T> values,
  String rawValue,
  String Function(T value) rawValueOf,
  String typeName,
) {
  for (final value in values) {
    if (rawValueOf(value) == rawValue) return value;
  }
  throw DecodingError(
    DecodingErrorKind.dataCorrupted,
    'Cannot initialize $typeName from invalid String value $rawValue',
  );
}

/// Decodes the raw value string of an enum.
@internal
T decodeEnum<T>(Object? json, T Function(String rawValue) fromRaw) {
  if (json == null) {
    throw DecodingError(
      DecodingErrorKind.valueNotFound,
      'Expected String value but found null instead.',
    );
  }
  return fromRaw(decodeString(json));
}
