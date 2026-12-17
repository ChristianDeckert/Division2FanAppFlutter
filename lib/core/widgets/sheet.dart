import 'package:material_ui/material_ui.dart';

import '../theme/hud_theme.dart';
import 'hud.dart';

/// A button in the top bar of a sheet.
class SheetBarAction {
  const SheetBarAction({required this.label, required this.onPressed, this.isProminent = false, this.identifier});

  final String label;

  /// `null` disables the button.
  final VoidCallback? onPressed;
  final bool isProminent;

  /// The semantics identifier UI tests find the button by, like iOS's `accessibilityIdentifier`.
  final String? identifier;
}

/// The top bar of a sheet, like the iOS sheets' navigation bar: an optional cancelling action on
/// the left, the confirming action on the right and the title between them, shrinking to fit
/// instead of being cut off.
class SheetBar extends StatelessWidget {
  const SheetBar({required this.title, required this.confirm, this.cancel, super.key});

  final String title;
  final SheetBarAction? cancel;
  final SheetBarAction confirm;

  /// iOS's xxxLarge: the bar keeps its height, so like the system bar its text stops growing here.
  static const _maxTextScale = 1.35;

  @override
  Widget build(BuildContext context) {
    final textStyle = Theme.of(context).textTheme.titleMedium ?? const TextStyle();
    final cancel = this.cancel;
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: _maxTextScale,
      child: ColoredBox(
        color: Hud.panel,
        child: SizedBox(
          height: kToolbarHeight,
          child: NavigationToolbar(
            middleSpacing: Spacing.xs,
            leading: cancel == null ? null : _button(cancel, textStyle),
            middle: Semantics(
              header: true,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  title,
                  maxLines: 1,
                  style: textStyle.copyWith(fontSize: 17, fontWeight: FontWeight.w600, color: Hud.textPrimary),
                ),
              ),
            ),
            trailing: _button(confirm, textStyle),
          ),
        ),
      ),
    );
  }

  Widget _button(SheetBarAction action, TextStyle textStyle) {
    final button = TextButton(
      onPressed: action.onPressed,
      style: TextButton.styleFrom(
        foregroundColor: Hud.orange,
        textStyle: textStyle.copyWith(
          fontSize: 17,
          fontWeight: action.isProminent ? FontWeight.w700 : FontWeight.w400,
        ),
        minimumSize: const Size(48, 48),
      ),
      child: Text(action.label),
    );
    final identifier = action.identifier;
    if (identifier == null) return button;
    return MergeSemantics(child: Semantics(identifier: identifier, child: button));
  }
}

/// A section of a sheet's list, like an inset grouped iOS list section: an optional header, the
/// rows on a light card with separators, and an optional footer.
class SheetSection extends StatelessWidget {
  const SheetSection({required this.children, this.header, this.footer, this.hasCard = true, super.key});

  final String? header;

  /// Usually [SheetRow]s.
  final List<Widget> children;
  final String? footer;

  /// `false` puts the rows straight on the sheet, like iOS's clear row background.
  final bool hasCard;

  @override
  Widget build(BuildContext context) {
    final header = this.header;
    final footer = this.footer;
    final rows = [
      for (final (index, child) in children.indexed) ...[
        if (index > 0 && hasCard) const Divider(height: 1, thickness: 1, indent: Spacing.m, color: Color(0x1FFFFFFF)),
        child,
      ],
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(Spacing.m, Spacing.m, Spacing.m, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (header != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(Spacing.m, 0, Spacing.m, Spacing.xs),
              child: SheetSectionHeader(header),
            ),
          if (hasCard)
            Material(
              color: Colors.white.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(10),
              clipBehavior: Clip.antiAlias,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows),
            )
          else
            ...rows,
          if (footer != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(Spacing.m, Spacing.xs, Spacing.m, 0),
              child: Text(footer, style: sheetFootnote),
            ),
        ],
      ),
    );
  }
}

/// One row of a [SheetSection], at least a touch target high; tappable when `onTap` is set.
class SheetRow extends StatelessWidget {
  const SheetRow({required this.child, this.onTap, super.key});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final content = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Spacing.m, vertical: 11),
        child: Align(alignment: AlignmentDirectional.centerStart, child: child),
      ),
    );
    final onTap = this.onTap;
    return onTap == null ? content : InkWell(onTap: onTap, child: content);
  }
}

/// iOS's `.footnote.weight(.semibold)` in the secondary text colour.
final sheetFootnote = TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Hud.textSecondary);

/// A warning line: a filled triangle and the text in the warning colour.
class SheetWarning extends StatelessWidget {
  const SheetWarning(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(Icons.warning_rounded, size: 20, color: Hud.warning),
      const SizedBox(width: Spacing.xs),
      Expanded(child: Text(text, style: HudText.label.copyWith(color: Hud.warning))),
    ],
  );
}
