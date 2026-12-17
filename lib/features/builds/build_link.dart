import 'dart:convert';
import 'dart:developer' as developer;

import 'package:damage_engine/damage_engine.dart';
import 'package:damage_engine/json_decoding.dart';

import 'import/build_import.dart';
import 'model/build.dart';
import 'swift_json.dart';

/// Share links of the form `dpscalculator://build?d=<base64url of the build's JSON>`, the same
/// bytes the iOS app writes and reads.
abstract final class BuildLink {
  static const scheme = 'dpscalculator';
  static const host = 'build';
  static const dataParameter = 'd';
  static const currentVersion = 1;

  // A value typed beyond Double's range is infinite, which JSON numbers can't hold. It is shared
  // as a string and shows up as an invalid input after the import.
  static const _nonConformingFloats =
      NonConformingFloatStrategy(positiveInfinity: 'inf', negativeInfinity: '-inf', nan: 'nan');

  /// Throws a `SwiftJsonEncodingError` when the build has no JSON form.
  static String url(Build build) {
    final json = swiftSortedKeysJson({
      'version': currentVersion,
      'build': build.toJson(nonConformingFloats: _nonConformingFloats),
    });
    return '$scheme://$host?$dataParameter=${Base64URL.encode(utf8.encode(json))}';
  }

  static bool isBuildLink(Uri uri) => uri.scheme.toLowerCase() == scheme && uri.host.toLowerCase() == host;

  /// Throws a `BuildImportError`.
  static Build build(Uri uri) {
    if (!isBuildLink(uri)) throw BuildImportError.notALink;
    final encoded = _queryValue(uri, dataParameter);
    final data = encoded == null ? null : Base64URL.decode(encoded);
    if (data == null) throw BuildImportError.unreadableData;

    try {
      final payload = decodeJsonText(utf8.decode(data));
      final version = JsonObject(payload).decode('version', decodeInt);
      if (version > currentVersion) throw BuildImportError.newerVersion;
      return JsonObject(payload).decode(
        'build',
        (value) => Build.fromJson(decodeObject(value), nonConformingFloats: _nonConformingFloats),
      );
    } on DecodingError catch (error) {
      developer.log('Share link data is unreadable: $error', name: 'import', level: 1000);
      throw BuildImportError.unreadableData;
    } on FormatException catch (error) {
      developer.log('Share link data is unreadable: $error', name: 'import', level: 1000);
      throw BuildImportError.unreadableData;
    }
  }

  /// Like Foundation's `URLComponents.queryItems`: percent escapes are decoded, `+` stays a plus
  /// (`Uri.queryParameters` would turn it into a space and break standard base64).
  static String? _queryValue(Uri uri, String name) {
    for (final item in uri.query.split('&')) {
      final equals = item.indexOf('=');
      final key = equals < 0 ? item : item.substring(0, equals);
      if (removingPercentEncoding(key) != name) continue;
      return equals < 0 ? null : removingPercentEncoding(item.substring(equals + 1));
    }
    return null;
  }
}

/// Base64 in the URL-safe alphabet without padding (RFC 4648 §5).
abstract final class Base64URL {
  static String encode(List<int> data) => base64Url.encode(data).replaceAll('=', '');

  /// Accepts both the URL-safe and the standard alphabet, with or without padding, and
  /// percent-escaped text as pasted from a browser. `null` when the text is not base64.
  static List<int>? decode(String text) {
    final unescaped = removingPercentEncoding(text);
    if (unescaped == null) return null;
    var base64Text = unescaped.replaceAll('-', '+').replaceAll('_', '/').replaceAll('=', '');
    if (base64Text.isEmpty || base64Text.length % 4 == 1) return null;
    base64Text += '=' * ((4 - base64Text.length % 4) % 4);
    try {
      return base64.decode(base64Text);
    } on FormatException {
      return null;
    }
  }
}

/// Foundation's `removingPercentEncoding`: `null` for a broken escape or bytes that aren't UTF-8.
String? removingPercentEncoding(String text) {
  if (!text.contains('%')) return text;
  final bytes = <int>[];
  final units = utf8.encode(text);
  for (var index = 0; index < units.length; index++) {
    final unit = units[index];
    if (unit != 0x25) {
      bytes.add(unit);
      continue;
    }
    if (index + 2 >= units.length) return null;
    final high = _hexValue(units[index + 1]);
    final low = _hexValue(units[index + 2]);
    if (high == null || low == null) return null;
    bytes.add(high * 16 + low);
    index += 2;
  }
  try {
    return utf8.decode(bytes);
  } on FormatException {
    return null;
  }
}

int? _hexValue(int unit) => switch (unit) {
      >= 0x30 && <= 0x39 => unit - 0x30,
      >= 0x41 && <= 0x46 => unit - 0x41 + 10,
      >= 0x61 && <= 0x66 => unit - 0x61 + 10,
      _ => null,
    };
