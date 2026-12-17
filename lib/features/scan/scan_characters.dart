/// Swift `Character` checks on the single code points the scan works with.
abstract final class ScanCharacters {
  /// The code points of `text`, one string each, standing in for Swift's `Array(text)`.
  static List<String> of(String text) => text.runes.map(String.fromCharCode).toList();

  /// Swift's `Character.isLetter`, which tests the Unicode Alphabetic property.
  static bool isLetter(String? character) {
    if (character == null || character.isEmpty) return false;
    final code = character.codeUnitAt(0);
    if (code < 0x80) return (code >= 0x41 && code <= 0x5A) || (code >= 0x61 && code <= 0x7A);
    return _alphabetic.hasMatch(character);
  }

  static bool isAsciiDigit(String? character) {
    if (character == null || character.length != 1) return false;
    final code = character.codeUnitAt(0);
    return code >= 0x30 && code <= 0x39;
  }

  /// `text` without leading and trailing whitespace, newlines and punctuation, as Swift's
  /// `trimmingCharacters(in: .whitespacesAndNewlines.union(.punctuationCharacters))`.
  static String trimmingWhitespaceAndPunctuation(String text) {
    final characters = of(text);
    var start = 0;
    var end = characters.length;
    while (start < end && _trimmable.hasMatch(characters[start])) {
      start++;
    }
    while (end > start && _trimmable.hasMatch(characters[end - 1])) {
      end--;
    }
    return characters.sublist(start, end).join();
  }

  static final _alphabetic = RegExp(r'^\p{Alphabetic}$', unicode: true);

  // `\s` lacks U+0085, which Swift's newlines include.
  static final _trimmable = RegExp(r'^[\s\u0085\p{P}]$', unicode: true);
}
