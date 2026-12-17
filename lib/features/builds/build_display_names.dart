import '../../core/l10n/l10n.dart';
import 'model/build.dart';

extension BuildSlotDisplay on BuildSlot {
  /// "Build A".
  String title(AppLocalizations l10n) => l10n.buildValue(rawValue);

  /// The player's name for the build in this slot, or "Build A" when it has none.
  String titleFor(String? name, AppLocalizations l10n) => name ?? title(l10n);
}
