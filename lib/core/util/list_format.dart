import '../l10n/l10n.dart';

extension AndList on List<String> {
  /// Swift's `formatted(.list(type: .and))`: "A and B", "A, B, and C", in German "A, B und C".
  String andList(AppLocalizations l10n) {
    switch (length) {
      case 0:
        return '';
      case 1:
        return first;
      case 2:
        return l10n.andListPair(first, last);
    }
    var text = first;
    for (final item in sublist(1, length - 1)) {
      text = l10n.andListMiddle(text, item);
    }
    return l10n.andListEnd(text, last);
  }
}
