import 'package:damage_engine/damage_engine.dart';
import 'package:flutter/foundation.dart' show immutable;

import 'build_import.dart';
import 'djtickle_build_reader.dart';
import 'djtickle_link.dart';

/// Turns a djtickle payload into importable builds, noting everything that does not map.
@immutable
final class DjtickleImport {
  const DjtickleImport({required this.catalog, required this.weapons, required this.locale});

  final ModifierCatalog catalog;
  final WeaponCatalog weapons;

  /// Formats numbers listed as not imported.
  final String locale;

  /// djtickle's page mode and tab: screen state, not part of a build.
  static const _pageStateKeys = {'m', 't'};
  static const _knownKeys = {'b', 'hs', 'ac'};

  /// Throws a `BuildImportError`.
  List<ImportCandidate> candidates(Map<String, JsonValue> payload) {
    final buildsValue = payload['b'];
    if (buildsValue == null || buildsValue.isBlank) throw BuildImportError.noBuilds;
    if (buildsValue is! JsonObjectValue) throw BuildImportError.unreadableData;
    final builds = buildsValue.fields;
    if (builds.isEmpty) throw BuildImportError.noBuilds;

    final sharedNotes = <ImportNote>[];
    final scenario = DjtickleScenario(
      headshotRate: percent(payload['hs'], DjtickleField.headshotRate, sharedNotes, locale),
      accuracy: percent(payload['ac'], DjtickleField.accuracy, sharedNotes, locale),
    );
    final unknownKeys = payload.keys
        .where((key) => !_knownKeys.contains(key) && !_pageStateKeys.contains(key))
        .toList()
      ..sort();
    for (final key in unknownKeys) {
      final value = payload[key];
      if (value != null && !value.isBlank) {
        sharedNotes.add(NotImportedNote(UnknownKeyImportField(key), value: value.displayText(locale)));
      }
    }

    return [
      for (final key in builds.keys.toList()..sort(_localizedStandardCompare))
        _candidate(key, builds[key], scenario, sharedNotes),
    ];
  }

  ImportCandidate _candidate(String key, JsonValue? value, DjtickleScenario scenario, List<ImportNote> sharedNotes) {
    if (value is! JsonObjectValue) throw BuildImportError.unreadableData;
    final reader = DjtickleBuildReader(fields: value.fields, catalog: catalog, weapons: weapons, locale: locale);
    final build = reader.build(scenario: scenario);
    return ImportCandidate(id: key, build: build, notes: List.unmodifiable([...reader.notes, ...sharedNotes]));
  }

  /// A percentage between 0 and 100; anything else is noted as not imported.
  static double? percent(JsonValue? value, DjtickleField field, List<ImportNote> notes, String locale) {
    if (value == null || value.isBlank) return null;
    final number = value.number;
    if (number != null && number >= 0 && number <= 100) return number;
    notes.add(NotImportedNote(DjtickleImportField(field), value: value.displayText(locale)));
    return null;
  }

  /// Foundation's `localizedStandardCompare` as far as build keys need it: case doesn't matter and
  /// digit runs compare by value, so "A2" comes before "A10".
  static int _localizedStandardCompare(String a, String b) {
    final aParts = _naturalParts.allMatches(a.toLowerCase()).map((match) => match[0]!).toList();
    final bParts = _naturalParts.allMatches(b.toLowerCase()).map((match) => match[0]!).toList();
    for (var index = 0; index < aParts.length && index < bParts.length; index++) {
      final aNumber = int.tryParse(aParts[index]);
      final bNumber = int.tryParse(bParts[index]);
      final order = aNumber != null && bNumber != null
          ? aNumber.compareTo(bNumber)
          : aParts[index].compareTo(bParts[index]);
      if (order != 0) return order;
    }
    final byLength = aParts.length.compareTo(bParts.length);
    return byLength != 0 ? byLength : a.compareTo(b);
  }

  static final _naturalParts = RegExp(r'\d+|\D+');
}

/// Headshot rate and accuracy saved for the whole page; a build's own values take precedence.
@immutable
final class DjtickleScenario {
  const DjtickleScenario({this.headshotRate, this.accuracy});

  final double? headshotRate;
  final double? accuracy;
}

/// Compares names the way djtickle and the catalogs may spell them differently: case, accents,
/// apostrophes, "&" for "and" and spacing don't matter.
@immutable
final class NameKey {
  NameKey(String name) : value = _key(name);

  final String value;

  static String _key(String name) {
    final folded = StringBuffer();
    for (final rune in name.toLowerCase().runes) {
      if (rune >= 0x0300 && rune <= 0x036F) continue;
      if (rune >= 0xFF01 && rune <= 0xFF5E) {
        folded.writeCharCode(rune - 0xFF01 + 0x21);
        continue;
      }
      final character = String.fromCharCode(rune);
      folded.write(_folded[character] ?? character);
    }
    return folded.toString().replaceAll('&', 'and').replaceAll(_notLetterOrNumber, '');
  }

  static final _notLetterOrNumber = RegExp(r'[^\p{L}\p{N}]', unicode: true);

  // What Foundation's `folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)`
  // makes of the Latin letters names use: case folding turns ß into ss, and the diacritic folding
  // only strips marks that a letter decomposes into. Letters with a stroke, bar or middle dot
  // (ø, đ, ł, ħ, ŀ, ŧ) and the dotless ı don't decompose, so they stay as they are, like on iOS.
  static const _folded = {
    'ß': 'ss',
    'à': 'a', 'á': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a', 'å': 'a', 'ā': 'a', 'ă': 'a', 'ą': 'a',
    'ç': 'c', 'ć': 'c', 'ĉ': 'c', 'ċ': 'c', 'č': 'c', 'ď': 'd',
    'è': 'e', 'é': 'e', 'ê': 'e', 'ë': 'e', 'ē': 'e', 'ĕ': 'e', 'ė': 'e', 'ę': 'e', 'ě': 'e',
    'ĝ': 'g', 'ğ': 'g', 'ġ': 'g', 'ģ': 'g', 'ĥ': 'h',
    'ì': 'i', 'í': 'i', 'î': 'i', 'ï': 'i', 'ĩ': 'i', 'ī': 'i', 'ĭ': 'i', 'į': 'i',
    'ĵ': 'j', 'ķ': 'k', 'ĺ': 'l', 'ļ': 'l', 'ľ': 'l',
    'ñ': 'n', 'ń': 'n', 'ņ': 'n', 'ň': 'n',
    'ò': 'o', 'ó': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o', 'ō': 'o', 'ŏ': 'o', 'ő': 'o',
    'ŕ': 'r', 'ŗ': 'r', 'ř': 'r', 'ś': 's', 'ŝ': 's', 'ş': 's', 'š': 's', 'ţ': 't', 'ť': 't',
    'ù': 'u', 'ú': 'u', 'û': 'u', 'ü': 'u', 'ũ': 'u', 'ū': 'u', 'ŭ': 'u', 'ů': 'u', 'ű': 'u', 'ų': 'u',
    'ŵ': 'w', 'ý': 'y', 'ÿ': 'y', 'ŷ': 'y', 'ź': 'z', 'ż': 'z', 'ž': 'z',
  };

  @override
  bool operator ==(Object other) => other is NameKey && other.value == value;

  @override
  int get hashCode => value.hashCode;
}
