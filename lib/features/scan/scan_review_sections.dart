import 'package:damage_engine/damage_engine.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/l10n.dart';
import '../../core/theme/hud_theme.dart';
import '../../core/util/text_scale.dart';
import '../../core/widgets/hud.dart';
import '../../core/widgets/sheet.dart';
import '../calculator/display_names.dart';
import 'scan_display_names.dart';
import 'scan_review.dart';

/// The found and the missing fields of a scan, each found one with a checkbox.
class ScanReviewSections extends StatelessWidget {
  const ScanReviewSections({
    required this.review,
    required this.currentInput,
    required this.onCheck,
    required this.onChoose,
    super.key,
  });

  final ScanReview review;
  final DamageInput currentInput;
  final void Function(InputField field, bool isChecked) onCheck;
  final void Function(InputField field, double value) onChoose;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetSection(
          header: l10n.found,
          footer: l10n.applyCopiesTheCheckedValuesIntoThe,
          children: [
            for (final row in review.rows)
              _ScanReviewRow(
                key: ValueKey(row.field),
                row: row,
                currentValue: currentInput[row.field],
                onCheck: (isChecked) => onCheck(row.field, isChecked),
                onChoose: (value) => onChoose(row.field, value),
              ),
          ],
        ),
        if (review.undetectedFields.isNotEmpty)
          SheetSection(
            header: l10n.notFound,
            footer: l10n.theseStayAsTheyAreEnterThem,
            children: [
              for (final field in review.undetectedFields)
                SheetRow(
                  child: Text(field.title(l10n), style: HudText.label.copyWith(color: Hud.textSecondary)),
                ),
            ],
          ),
      ],
    );
  }
}

class _ScanReviewRow extends StatelessWidget {
  const _ScanReviewRow({
    required this.row,
    required this.currentValue,
    required this.onCheck,
    required this.onChoose,
    super.key,
  });

  final ScanReviewRow row;
  final double currentValue;
  final ValueChanged<bool> onCheck;
  final ValueChanged<double> onChoose;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isLargeText = context.usesAccessibilityTextSize;
    final chosenValue = row.chosenValue;
    final issue = row.detection.issue;
    final canCheck = chosenValue != null;
    final values = [
      if (chosenValue != null) _valueText(context, l10n.scanned, chosenValue, Hud.textPrimary, isLargeText),
      _valueText(context, l10n.now, currentValue, Hud.textSecondary, isLargeText),
    ];
    return SheetRow(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MergeSemantics(
            child: Semantics(
              identifier: 'scanRow-${row.field.rawValue}',
              child: Semantics(
                checked: row.isChecked,
                enabled: canCheck,
                child: InkWell(
                  borderRadius: BorderRadius.circular(Hud.chipRadius),
                  onTap: canCheck ? () => onCheck(!row.isChecked) : null,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(row.field.title(l10n), style: HudText.label.copyWith(color: Hud.textPrimary)),
                              const SizedBox(height: Spacing.xxs),
                              if (isLargeText)
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  spacing: Spacing.xxs,
                                  children: values,
                                )
                              else
                                Wrap(
                                  spacing: Spacing.m,
                                  runSpacing: Spacing.xxs,
                                  crossAxisAlignment: WrapCrossAlignment.end,
                                  children: values,
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: Spacing.s),
                        ExcludeSemantics(
                          child: Opacity(
                            opacity: canCheck ? 1 : 0.4,
                            child: Icon(
                              row.isChecked ? Icons.check_box : Icons.check_box_outline_blank,
                              size: 28,
                              color: row.isChecked ? Hud.orange : Hud.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (row.detection.values.length > 1)
            Padding(
              padding: const EdgeInsets.only(top: Spacing.xs),
              child: Wrap(
                spacing: Spacing.xs,
                runSpacing: Spacing.xs,
                children: [
                  for (final (index, value) in row.detection.values.indexed)
                    _ValueChoice(
                      identifier: 'scanChoice-${row.field.rawValue}-$index',
                      text: row.field.valueText(value, l10n),
                      isSelected: value == chosenValue,
                      onPressed: () => onChoose(value),
                    ),
                ],
              ),
            ),
          if (issue != null)
            Padding(
              padding: const EdgeInsets.only(top: Spacing.xs),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.warning_rounded, size: 18, color: Hud.warning),
                  const SizedBox(width: Spacing.xxs),
                  Expanded(
                    child: Text(issue.message(l10n), style: HudText.caption.copyWith(color: Hud.warning)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// At the largest text sizes the caption goes above the number, so neither breaks mid-word.
  Widget _valueText(BuildContext context, String title, double value, Color color, bool isLargeText) {
    final caption = Text(title, style: HudText.caption.copyWith(color: Hud.textSecondary));
    final number = Text(
      row.field.valueText(value, context.l10n),
      maxLines: 1,
      style: HudText.smallValue.copyWith(color: color),
    );
    if (isLargeText) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          caption,
          FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: number),
        ],
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        caption,
        const SizedBox(width: Spacing.xxs),
        number,
      ],
    );
  }
}

/// One of several values found for a field: orange with black text when picked.
class _ValueChoice extends StatelessWidget {
  const _ValueChoice({required this.identifier, required this.text, required this.isSelected, required this.onPressed});

  final String identifier;
  final String text;
  final bool isSelected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final content = ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 64, minHeight: 48),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Spacing.s),
        child: Center(
          widthFactor: 1,
          child: Text(
            text,
            maxLines: 1,
            style: HudText.smallValue.copyWith(color: isSelected ? Colors.black : Hud.textPrimary),
          ),
        ),
      ),
    );
    return MergeSemantics(
      child: Semantics(
        identifier: identifier,
        child: Semantics(
          button: true,
          selected: isSelected,
          label: context.l10n.useValue(text),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: BorderRadius.circular(Hud.chipRadius),
              onTap: onPressed,
              child: ExcludeSemantics(
                child: isSelected
                    ? DecoratedBox(
                        decoration: BoxDecoration(
                          color: Hud.orange,
                          borderRadius: BorderRadius.circular(Hud.chipRadius),
                        ),
                        child: content,
                      )
                    : HudGlass(child: content),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
