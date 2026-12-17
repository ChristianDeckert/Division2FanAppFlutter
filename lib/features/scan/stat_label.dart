import 'dart:math' as math;

import 'package:collection/collection.dart';
import 'package:damage_engine/damage_engine.dart';

import 'scan_characters.dart';

/// What a piece of label text on the Weapon Stats page names, in English or German, tolerating
/// OCR noise: casing, missing spaces, umlauts and a misread letter in longer words.
sealed class StatLabel {
  const StatLabel._();

  factory StatLabel(String text) {
    final letters = normalized(text);
    final specific = _patterns.map((pattern) => pattern.match(letters)).nonNulls.toList();
    final matches = specific.isEmpty
        ? _genericWeaponDamage.map((pattern) => pattern.match(letters)).nonNulls.toList()
        : specific;
    if (matches.isEmpty) return const StatLabelOther();
    // The first of equally good matches wins, as Swift's `max(by:)` keeps it.
    final best = matches.reduce((best, match) => match.score > best.score ? match : best);
    // A weaker match only conflicts when it names a different stat with words the best match
    // doesn't cover ("Total weapon damage" covers "weapon damage").
    final conflicts = matches
        .where((match) => match.pattern.field != best.pattern.field && !best.pattern.covers(match.pattern))
        .toList();
    if (conflicts.isEmpty) {
      final field = best.pattern.field;
      return field == null ? const StatLabelOther() : StatLabelField(field, isExact: best.edits == 0);
    }
    final fields = <InputField>[];
    for (final field in [best, ...conflicts].map((match) => match.pattern.field).nonNulls) {
      if (!fields.contains(field)) fields.add(field);
    }
    return fields.isEmpty ? const StatLabelOther() : StatLabelUnclear(fields);
  }

  /// Lowercase ASCII letters only: "Schaden an Rüstung" becomes "schadenanrustung".
  static List<int> normalized(String text) {
    final folded = StringBuffer();
    for (final character in ScanCharacters.of(text.toLowerCase().replaceAll('ß', 'ss'))) {
      folded.write(_diacriticFolds[character] ?? character);
    }
    return folded.toString().codeUnits.where((code) => code >= 0x61 && code <= 0x7A).toList();
  }

  /// Whether the label says its value is in milliseconds, as in "Reload speed (ms)".
  static bool mentionsMilliseconds(String text) {
    final words = <String>[];
    final word = StringBuffer();
    for (final character in ScanCharacters.of(text.toLowerCase())) {
      if (ScanCharacters.isLetter(character)) {
        word.write(character);
      } else if (word.isNotEmpty) {
        words.add(word.toString());
        word.clear();
      }
    }
    if (word.isNotEmpty) words.add(word.toString());
    return words.contains('ms');
  }

  /// Short words must be exact; "crit" one letter off is too many other words.
  static int _allowedEdits(List<int> word) => switch (word.length) {
    < 7 => 0,
    < 12 => 1,
    _ => 2,
  };

  /// The fewest single-letter edits that turn `word` into some part of `text` (Sellers).
  static int edits(List<int> word, List<int> text) {
    if (word.isEmpty) return 0;
    var previous = List<int>.filled(text.length + 1, 0);
    var current = List<int>.filled(text.length + 1, 0);
    for (var row = 0; row < word.length; row++) {
      current[0] = row + 1;
      for (var column = 0; column < text.length; column++) {
        final substitution = previous[column] + (word[row] == text[column] ? 0 : 1);
        current[column + 1] = math.min(substitution, math.min(previous[column + 1] + 1, current[column] + 1));
      }
      final swap = previous;
      previous = current;
      current = swap;
    }
    return previous.min;
  }

  /// Foundation's diacritic-insensitive folding for the lowercase Latin letters that have a base letter.
  static final Map<String, String> _diacriticFolds = {
    for (final MapEntry(key: base, value: letters) in const {
      'a': 'àáâãäåāăąǎ',
      'c': 'çćĉċč',
      'd': 'ď',
      'e': 'èéêëēĕėęě',
      'g': 'ĝğġģ',
      'h': 'ĥ',
      'i': 'ìíîïĩīĭįǐ',
      'j': 'ĵ',
      'k': 'ķ',
      'l': 'ĺļľ',
      'n': 'ñńņň',
      'o': 'òóôõöōŏőǒ',
      'r': 'ŕŗř',
      's': 'śŝşšș',
      't': 'ţťț',
      'u': 'ùúûüũūŭůűųǔ',
      'w': 'ŵ',
      'y': 'ýÿŷ',
      'z': 'źżž',
    }.entries)
      for (final letter in ScanCharacters.of(letters)) letter: base,
  };

  static final _patterns = [
    _Pattern(['weapon', 'damage'], InputField.weaponDamage),
    _Pattern(['waffenschaden'], InputField.weaponDamage),
    _Pattern(['critical', 'chance'], InputField.critChance),
    _Pattern(['crit', 'chance'], InputField.critChance),
    _Pattern(['kritisch', 'chance'], InputField.critChance),
    _Pattern(['krit', 'chance'], InputField.critChance),
    _Pattern(['trefferchance'], InputField.critChance),
    _Pattern(['critical', 'damage'], InputField.critDamage),
    _Pattern(['crit', 'damage'], InputField.critDamage),
    _Pattern(['kritisch', 'schaden'], InputField.critDamage),
    _Pattern(['krit', 'schaden'], InputField.critDamage),
    _Pattern(['trefferschaden'], InputField.critDamage),
    _Pattern(['headshot', 'damage'], InputField.headshotDamage),
    _Pattern(['headshot'], InputField.headshotDamage),
    _Pattern(['kopfschuss', 'schaden'], InputField.headshotDamage),
    _Pattern(['kopfschuss'], InputField.headshotDamage),
    _Pattern(['damage', 'armor'], InputField.damageToArmor),
    _Pattern(['damage', 'armour'], InputField.damageToArmor),
    _Pattern(['schaden', 'rustung'], InputField.damageToArmor),
    _Pattern(['damage', 'health'], InputField.damageToHealth),
    _Pattern(['schaden', 'gesundheit'], InputField.damageToHealth),
    _Pattern(['damage', 'cover'], InputField.damageToTargetOutOfCover),
    _Pattern(['outofcover'], InputField.damageToTargetOutOfCover),
    _Pattern(['schaden', 'deckung'], InputField.damageToTargetOutOfCover),
    _Pattern(['deckung'], InputField.damageToTargetOutOfCover),
    _Pattern(['rpm'], InputField.rpm),
    _Pattern(['rateoffire'], InputField.rpm),
    _Pattern(['firerate'], InputField.rpm),
    _Pattern(['feuerrate'], InputField.rpm),
    _Pattern(['schuss', 'minute'], InputField.rpm),
    _Pattern(['magazin'], InputField.magazineSize),
    _Pattern(['magsize'], InputField.magazineSize),
    _Pattern(['reload'], InputField.reloadSeconds),
    _Pattern(['nachlade'], InputField.reloadSeconds),
    // Stats the scan leaves alone, listed so their labels don't read as weapon damage.
    _Pattern(['total', 'weapon', 'damage'], null),
    _Pattern(['total', 'damage'], null),
    _Pattern(['gesamtwaffenschaden'], null),
    _Pattern(['gesamt', 'schaden'], null),
    _Pattern(['skill', 'damage'], null),
    _Pattern(['fertigkeit'], null),
    _Pattern(['damage', 'second'], null),
    _Pattern(['schaden', 'sekunde'], null),
  ];

  /// Only when nothing more specific matched: the large weapon damage number may just say "Damage".
  static final _genericWeaponDamage = [
    _Pattern(['damage'], InputField.weaponDamage),
    _Pattern(['schaden'], InputField.weaponDamage),
  ];
}

/// One of the scanned fields. `isExact` is false when a word was only partly readable.
final class StatLabelField extends StatLabel {
  const StatLabelField(this.field, {required this.isExact}) : super._();

  final InputField field;
  final bool isExact;

  @override
  bool operator ==(Object other) => other is StatLabelField && other.field == field && other.isExact == isExact;

  @override
  int get hashCode => Object.hash(field, isExact);

  @override
  String toString() => 'StatLabelField(${field.rawValue}, isExact: $isExact)';
}

/// Fits several stats, e.g. two labels that ran together.
final class StatLabelUnclear extends StatLabel {
  const StatLabelUnclear(this.fields) : super._();

  final List<InputField> fields;

  @override
  bool operator ==(Object other) =>
      other is StatLabelUnclear && const ListEquality<InputField>().equals(other.fields, fields);

  @override
  int get hashCode => Object.hashAll(fields);

  @override
  String toString() => 'StatLabelUnclear(${fields.map((field) => field.rawValue)})';
}

/// Anything else: a stat the scan leaves alone, a heading, a gun name.
final class StatLabelOther extends StatLabel {
  const StatLabelOther() : super._();

  @override
  bool operator ==(Object other) => other is StatLabelOther;

  @override
  int get hashCode => 0;

  @override
  String toString() => 'StatLabelOther()';
}

class _Pattern {
  _Pattern(List<String> words, this.field) : words = words.map((word) => word.codeUnits).toList();

  final List<List<int>> words;

  /// `null` for a stat the scan leaves alone.
  final InputField? field;

  /// Every word of `other` is part of one of these words.
  bool covers(_Pattern other) => other.words.every((word) => words.any((own) => StatLabel.edits(word, own) == 0));

  _Match? match(List<int> letters) {
    var edits = 0;
    for (final word in words) {
      final found = StatLabel.edits(word, letters);
      if (found > StatLabel._allowedEdits(word)) return null;
      edits += found;
    }
    return _Match(this, edits);
  }
}

class _Match {
  const _Match(this.pattern, this.edits);

  final _Pattern pattern;
  final int edits;

  int get score => pattern.words.fold(0, (sum, word) => sum + word.length) - 2 * edits;
}
