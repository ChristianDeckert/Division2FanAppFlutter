import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/hud_theme.dart';
import '../../../core/util/number_format.dart';
import '../state/calculator_store.dart';

/// The bar above the keyboard while an input is focused: iOS's keyboard toolbar with previous
/// field, next field and Done, which Android's keyboards don't have.
class KeyboardAccessoryBar extends StatelessWidget {
  const KeyboardAccessoryBar({
    required this.onPrevious,
    required this.onNext,
    required this.onDone,
    super.key,
  });

  /// `null` on the first field.
  final VoidCallback? onPrevious;

  /// `null` on the last field.
  final VoidCallback? onNext;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final insets = MediaQuery.paddingOf(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Hud.panel,
        border: Border(top: BorderSide(color: Hud.hairline)),
      ),
      child: Padding(
        padding: EdgeInsets.only(left: insets.left + Spacing.xxs, right: insets.right + Spacing.xxs),
        child: Row(
          children: [
            IconButton(
              onPressed: onPrevious,
              tooltip: l10n.previousField,
              color: Hud.orange,
              icon: const Icon(Icons.keyboard_arrow_up),
            ),
            IconButton(
              onPressed: onNext,
              tooltip: l10n.nextField,
              color: Hud.orange,
              icon: const Icon(Icons.keyboard_arrow_down),
            ),
            const Spacer(),
            TextButton(
              onPressed: onDone,
              child: Text(l10n.done, style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Sustained DPS of the selected target, below the inputs while one is being edited.
class LiveDpsPill extends ConsumerWidget {
  const LiveDpsPill({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final report = ref.watch(calculatorStoreProvider.select((state) => state.report));
    final target = ref.watch(calculatorStoreProvider.select((state) => state.selectedTarget));
    if (report == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: Spacing.xs),
      child: MergeSemantics(
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: Hud.panel,
            shape: StadiumBorder(side: BorderSide(color: Hud.hairline)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Spacing.m, vertical: Spacing.xs),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              spacing: Spacing.s,
              children: [
                Flexible(
                  child: Text(
                    l10n.sustainedDps.toUpperCase(),
                    style: HudText.caption.copyWith(color: Hud.textSecondary),
                  ),
                ),
                Text(
                  report[target].sustainedDPS.damageText(l10n.localeName),
                  style: HudText.value.copyWith(color: Hud.orange),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
