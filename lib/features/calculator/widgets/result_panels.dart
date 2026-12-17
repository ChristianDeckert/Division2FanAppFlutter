import 'dart:math' as math;

import 'package:damage_engine/damage_engine.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/hud_theme.dart';
import '../../../core/util/number_format.dart';
import '../../../core/util/text_scale.dart';
import '../../../core/widgets/disclosure_header.dart';
import '../../../core/widgets/hud.dart';
import '../calculator_panels.dart';
import '../calculator_style.dart';
import '../display_names.dart';
import '../state/calculator_store.dart';

/// Damage per hit for body, crit body, head and crit head, then the full magazine.
class ShotBreakdownPanel extends StatelessWidget {
  const ShotBreakdownPanel({
    required this.result,
    required this.magazineSize,
    required this.timeToEmptySeconds,
    super.key,
  });

  final TargetResult result;
  final double magazineSize;
  final double timeToEmptySeconds;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = l10n.localeName;
    final cells = [
      (title: l10n.body, value: result.body),
      (title: l10n.critBody, value: result.critBody),
      (title: l10n.head, value: result.head),
      (title: l10n.critHead, value: result.critHead),
    ];
    final maximum = math.max(cells.map((cell) => cell.value).reduce(math.max), 1.0);
    final singleColumn = context.usesAccessibilityTextSize;
    return HudPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: Spacing.s,
        children: [
          Text(
            l10n.damagePerHit.toUpperCase(),
            style: HudText.caption.copyWith(color: Hud.textSecondary, letterSpacing: 2),
          ),
          _CellGrid(
            singleColumn: singleColumn,
            children: [
              for (final cell in cells)
                _HitCell(title: cell.title, value: cell.value, fraction: cell.value / maximum),
            ],
          ),
          Divider(height: 1, color: Hud.hairline),
          _CellGrid(
            singleColumn: singleColumn,
            children: [
              _MagazineCell(
                title: l10n.fullMagazineValueRounds(magazineSize.roundsText(locale)),
                value: result.magazineDamage.damageText(locale),
              ),
              _MagazineCell(title: l10n.timeToEmpty, value: timeToEmptySeconds.secondsText(locale)),
            ],
          ),
        ],
      ),
    );
  }
}

/// Two columns, or one at accessibility text sizes.
class _CellGrid extends StatelessWidget {
  const _CellGrid({required this.singleColumn, required this.children});

  final bool singleColumn;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    if (singleColumn) {
      return Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: Spacing.m, children: children);
    }
    return Column(
      spacing: Spacing.m,
      children: [
        for (var index = 0; index < children.length; index += 2)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: Spacing.m,
            children: [
              Expanded(child: children[index]),
              Expanded(child: index + 1 < children.length ? children[index + 1] : const SizedBox.shrink()),
            ],
          ),
      ],
    );
  }
}

class _HitCell extends StatelessWidget {
  const _HitCell({required this.title, required this.value, required this.fraction});

  final String title;
  final double value;
  final double fraction;

  @override
  Widget build(BuildContext context) => MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: Spacing.xxs,
          children: [
            Text(title, style: HudText.label.copyWith(color: Hud.textSecondary)),
            _ScaledValue(value.damageText(context.l10n.localeName), style: HudText.value),
            ExcludeSemantics(
              child: SizedBox(
                height: 4,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    DecoratedBox(
                      decoration: ShapeDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        shape: const StadiumBorder(),
                      ),
                    ),
                    FractionallySizedBox(
                      alignment: AlignmentDirectional.centerStart,
                      widthFactor: fraction.clamp(0.0, 1.0),
                      child: DecoratedBox(decoration: ShapeDecoration(color: Hud.orange, shape: const StadiumBorder())),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
}

class _MagazineCell extends StatelessWidget {
  const _MagazineCell({required this.title, required this.value});

  final String title;
  final String value;

  @override
  Widget build(BuildContext context) => MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: Spacing.xxs,
          children: [
            Text(title, style: HudText.label.copyWith(color: Hud.textSecondary)),
            _ScaledValue(value, style: HudText.value),
          ],
        ),
      );
}

/// One line that shrinks to fit rather than wrap or cut off.
class _ScaledValue extends StatelessWidget {
  const _ScaledValue(this.text, {required this.style});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: Text(text, maxLines: 1, style: style.copyWith(color: Hud.textPrimary)),
      );
}

/// "Why this number": the factors that multiply to the average hit. Factors of 1 are left out.
class DamageBreakdownPanel extends ConsumerWidget {
  const DamageBreakdownPanel({required this.steps, required this.averageHit, super.key});

  final List<BreakdownStep> steps;
  final double averageHit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final locale = l10n.localeName;
    final isExpanded = ref.watch(calculatorPanelsProvider.select((open) => open.contains(CalculatorPanel.whyThisNumber)));
    final shown = steps.where((step) => step.kind == BreakdownStepKind.weaponDamage || (step.value - 1).abs() > 0.0005);
    return _CollapsiblePanel(
      title: l10n.whyThisNumber,
      panel: CalculatorPanel.whyThisNumber,
      isExpanded: isExpanded,
      children: [
        for (final step in shown)
          _BreakdownRow(
            title: step.kind.title(l10n),
            value: step.kind == BreakdownStepKind.weaponDamage
                ? step.value.damageText(locale)
                : step.value.multiplierText(locale),
            valueColor: step.kind == BreakdownStepKind.weaponDamage ? Hud.textPrimary : Hud.orange,
          ),
        Divider(height: 1, color: Hud.hairline),
        _BreakdownRow(title: l10n.averageHit, value: averageHit.damageText(locale), valueColor: Hud.textPrimary),
      ],
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  const _BreakdownRow({required this.title, required this.value, required this.valueColor});

  final String title;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) => MergeSemantics(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          spacing: Spacing.s,
          children: [
            Expanded(child: Text(title, style: HudText.label.copyWith(color: Hud.textPrimary))),
            Text(value, style: HudText.smallValue.copyWith(color: valueColor)),
          ],
        ),
      );
}

/// "All targets": sustained DPS of every target; tapping one selects it.
class TargetMatrixPanel extends ConsumerWidget {
  const TargetMatrixPanel({required this.report, super.key});

  final DamageReport report;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final locale = l10n.localeName;
    final isExpanded = ref.watch(calculatorPanelsProvider.select((open) => open.contains(CalculatorPanel.allTargets)));
    final selected = ref.watch(calculatorStoreProvider.select((state) => state.selectedTarget));
    return _CollapsiblePanel(
      title: l10n.allTargets,
      panel: CalculatorPanel.allTargets,
      isExpanded: isExpanded,
      children: [
        for (final target in Target.values)
          MergeSemantics(
            child: Semantics(
              button: true,
              selected: target == selected,
              child: InkWell(
                onTap: () => ref.read(calculatorStoreProvider.notifier).setSelectedTarget(target),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Row(
                    spacing: Spacing.s,
                    children: [
                      SizedBox(width: 24, child: Icon(target.icon, color: target.accent, size: 20)),
                      Expanded(child: Text(target.title(l10n), style: HudText.label.copyWith(color: Hud.textPrimary))),
                      Text(
                        report[target].sustainedDPS.damageText(locale),
                        style: HudText.smallValue.copyWith(color: target == selected ? Hud.orange : Hud.textPrimary),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// A panel with a `DisclosureHeader` whose content opens below it.
class _CollapsiblePanel extends ConsumerWidget {
  const _CollapsiblePanel({
    required this.title,
    required this.panel,
    required this.isExpanded,
    required this.children,
  });

  final String title;
  final CalculatorPanel panel;
  final bool isExpanded;
  final List<Widget> children;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final duration = MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 250);
    return HudPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DisclosureHeader(
            title: title,
            isExpanded: isExpanded,
            onChanged: (expanded) =>
                ref.read(calculatorPanelsProvider.notifier).setExpanded(panel, isExpanded: expanded),
          ),
          AnimatedSize(
            duration: duration,
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: isExpanded
                ? Padding(
                    padding: const EdgeInsets.only(top: Spacing.s),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: Spacing.s,
                      children: children,
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}
