import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io' show ZLibCodec;
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show immutable;

import '../../../core/util/number_format.dart';
import '../../../core/util/numeric_parsing.dart';
import '../build_link.dart';
import 'build_import.dart';

/// Reads the payload of a djtickle calculator link without fetching anything from djtickle.
/// Its client script writes the page state into the URL fragment, either as
/// `#b=<base64 of the UTF-8 JSON>` or as `#z=<base64url of the raw-DEFLATE-compressed JSON>`.
/// The JSON is `{ m: mode, t: tab, b: { A: {…}, B: {…} }, hs: headshot rate, ac: accuracy }`.
abstract final class DjtickleLink {
  static bool containsPayload(String text) => _fragmentEntry(text) != null;

  /// Throws a `BuildImportError`.
  static Map<String, JsonValue> payload(String link) {
    final entry = _fragmentEntry(link);
    if (entry == null) throw BuildImportError.notALink;
    final encoded = Base64URL.decode(entry.value);
    if (encoded == null) throw BuildImportError.unreadableData;
    final List<int> json;
    if (entry.key == 'z') {
      final inflated = RawDeflate.inflate(encoded);
      if (inflated == null) throw BuildImportError.unreadableData;
      json = inflated;
    } else {
      json = encoded;
    }
    try {
      final value = JsonValue.from(jsonDecode(utf8.decode(json)));
      if (value is! JsonObjectValue) {
        developer.log('djtickle payload is not an object', name: 'import', level: 1000);
        throw BuildImportError.unreadableData;
      }
      return value.fields;
    } on FormatException catch (error) {
      developer.log('djtickle payload is unreadable: $error', name: 'import', level: 1000);
      throw BuildImportError.unreadableData;
    }
  }

  /// The `b=` or `z=` entry of the fragment.
  static ({String key, String value})? _fragmentEntry(String link) {
    final hash = link.indexOf('#');
    if (hash < 0) return null;
    for (final part in link.substring(hash + 1).split('&')) {
      final equals = part.indexOf('=');
      if (equals < 0) continue;
      final key = part.substring(0, equals);
      if (key == 'b' || key == 'z') return (key: key, value: part.substring(equals + 1));
    }
    return null;
  }
}

/// Raw DEFLATE (RFC 1951), the format of the browser's `CompressionStream("deflate-raw")`.
abstract final class RawDeflate {
  /// A build is a few kilobytes at most; anything larger is not a build link.
  static const maximumSize = 1 << 20;

  static const _inputChunk = 4096;

  /// `null` for data that isn't raw DEFLATE, inflates to nothing or to more than `maximumSize`.
  static List<int>? inflate(List<int> data) {
    if (data.isEmpty) return null;
    final output = _LimitedSink(maximumSize);
    try {
      final input = ZLibCodec(raw: true).decoder.startChunkedConversion(output);
      // Fed in slices so a small link that inflates to gigabytes stops at the limit.
      for (var start = 0; start < data.length; start += _inputChunk) {
        input.add(data.sublist(start, math.min(start + _inputChunk, data.length)));
      }
      input.close();
    } on FormatException catch (error) {
      developer.log('djtickle data is not raw DEFLATE: $error', name: 'import', level: 1000);
      return null;
    } on _OutputTooLarge {
      developer.log('djtickle data inflates to more than $maximumSize bytes', name: 'import', level: 1000);
      return null;
    }
    final bytes = output.bytes;
    return bytes.isEmpty ? null : bytes;
  }
}

final class _OutputTooLarge implements Exception {}

final class _LimitedSink implements Sink<List<int>> {
  _LimitedSink(this.limit);

  final int limit;
  final _builder = BytesBuilder(copy: false);

  Uint8List get bytes => _builder.toBytes();

  @override
  void add(List<int> chunk) {
    if (_builder.length + chunk.length > limit) throw _OutputTooLarge();
    _builder.add(chunk);
  }

  @override
  void close() {}
}

/// Any JSON value. djtickle writes numbers and flags as JSON numbers, booleans or strings.
@immutable
sealed class JsonValue {
  const JsonValue();

  /// Wraps what `jsonDecode` returns.
  factory JsonValue.from(Object? decoded) => switch (decoded) {
        null => const JsonNullValue(),
        bool() => JsonBoolValue(decoded),
        num() => JsonNumberValue(decoded.toDouble()),
        String() => JsonStringValue(decoded),
        List<Object?>() => JsonArrayValue([for (final element in decoded) JsonValue.from(element)]),
        Map<String, Object?>() => JsonObjectValue({
            for (final MapEntry(:key, :value) in decoded.entries) key: JsonValue.from(value),
          }),
        _ => throw FormatException('Not a JSON value: ${decoded.runtimeType}'),
      };

  /// `null` or an empty string: djtickle's way of saying a field is not set.
  bool get isBlank => switch (this) {
        JsonNullValue() => true,
        JsonStringValue(:final text) => _trimmingWhitespaces(text).isEmpty,
        _ => false,
      };

  static const _offWords = {'', '0', 'false', 'no', 'off', 'none'};

  /// Off, zero or "none": a setting that changes nothing.
  bool get isOff => switch (this) {
        JsonNullValue() || JsonBoolValue(value: false) => true,
        JsonNumberValue(:final value) => value == 0,
        JsonStringValue(:final text) => _offWords.contains(_trimmingWhitespaces(text).toLowerCase()),
        _ => false,
      };

  double? get number => switch (this) {
        JsonNumberValue(:final value) => value.isFinite ? value : null,
        JsonStringValue(:final text) => NumericParsing.parse(text.replaceAll('%', ''), 'en'),
        _ => null,
      };

  bool? get flag {
    switch (this) {
      case JsonBoolValue(:final value):
        return value;
      case JsonNumberValue(:final value) when value == 0 || value == 1:
        return value == 1;
      case JsonStringValue(:final text):
        final word = _trimmingWhitespaces(text).toLowerCase();
        if (const ['true', '1', 'yes', 'on'].contains(word)) return true;
        if (const ['false', '0', 'no', 'off'].contains(word)) return false;
        return null;
      default:
        return null;
    }
  }

  /// The value as shown in the list of what was not imported.
  String displayText(String locale) => switch (this) {
        JsonNullValue() => 'null',
        JsonBoolValue(:final value) => '$value',
        JsonNumberValue(:final value) => formatDecimal(value, locale, maxFractionDigits: 4, grouping: false),
        JsonStringValue(:final text) => text,
        JsonArrayValue() => '[…]',
        JsonObjectValue() => '{…}',
      };
}

final class JsonNullValue extends JsonValue {
  const JsonNullValue();
}

final class JsonBoolValue extends JsonValue {
  const JsonBoolValue(this.value);

  final bool value;
}

final class JsonNumberValue extends JsonValue {
  const JsonNumberValue(this.value);

  final double value;
}

final class JsonStringValue extends JsonValue {
  const JsonStringValue(this.text);

  final String text;
}

final class JsonArrayValue extends JsonValue {
  const JsonArrayValue(this.elements);

  final List<JsonValue> elements;
}

final class JsonObjectValue extends JsonValue {
  const JsonObjectValue(this.fields);

  final Map<String, JsonValue> fields;
}

/// Foundation's `trimmingCharacters(in: .whitespaces)`: spaces and tabs, not line breaks.
String _trimmingWhitespaces(String text) => text.replaceAll(_edgeWhitespaces, '');

final _edgeWhitespaces = RegExp(r'^[\t\p{Zs}]+|[\t\p{Zs}]+$', unicode: true);

/// The packed keys of a djtickle build object.
enum DjtickleField {
  weaponClass('a'),
  standardGun('d'),
  exoticGun('b'),
  namedGun('c'),
  buildName('B'),
  weaponDamage('e'),
  critChance('f'),
  critDamage('g'),
  headshotDamage('h'),
  damageToArmor('D'),
  damageToHealth('H'),
  reloadTime('i'),
  magazineSize('j'),
  rpm('k'),
  outOfCoverOption('o'),
  gunOutOfCover('l'),
  gunOutOfCoverValue('n'),
  extraOutOfCover('Z'),
  targetOutOfCover('C'),
  gearSet('p'),
  gearSetChest('P'),
  gearSetBackpack('Q'),
  chestTalent('q'),
  chestTalentPerfect('r'),
  backpackTalent('s'),
  backpackTalentPerfect('u'),
  weaponTalent('v'),
  weaponTalentPerfect('w'),
  secondWeaponTalent('V'),
  secondWeaponTalentPerfect('W'),
  exoticGear('x'),
  coyoteRange('y'),
  echo('E'),
  paradox('F'),
  overdrive('K'),
  headshotRate('L'),
  accuracy('B3'),
  extraTotalWeaponDamage('O'),
  extraRateOfFire('R'),
  extraCritChance('S'),
  extraCritDamage('T'),
  extraHeadshotDamage('U'),
  extraDamageToArmor('X'),
  extraMagazineSize('A1'),
  extraReloadSpeed('A2'),
  otherDamage('A3');

  const DjtickleField(this.rawValue);

  final String rawValue;
}
