import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/hud_theme.dart';
import '../../../core/util/number_format.dart';
import '../../../core/util/text_scale.dart';
import '../../../core/widgets/hud.dart';
import '../calculator_style.dart';
import '../display_names.dart';
import '../state/calculator_store.dart';
import 'rolling_number_text.dart';

/// Sustained DPS of the selected target as the hero number, with burst DPS and the average hit.
class HeroReadout extends ConsumerWidget {
  const HeroReadout({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final state = ref.watch(calculatorStoreProvider);
    final report = state.report;
    final target = state.selectedTarget;
    final locale = l10n.localeName;
    final List<Widget> content;
    if (report != null) {
      final result = report[target];
      final metrics = [
        _HeroMetric(title: l10n.burstDps, value: result.burstDPS),
        _HeroMetric(title: l10n.averageHit, value: result.averageHit),
      ];
      content = [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: RollingNumberText(
            result.sustainedDPS.damageText(locale),
            value: result.sustainedDPS,
            style: HudText.heroNumber.copyWith(color: Hud.orange),
          ),
        ),
        if (context.usesAccessibilityTextSize)
          Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: Spacing.s, children: metrics)
        else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: Spacing.l,
            children: [for (final metric in metrics) Flexible(child: metric)],
          ),
        Row(
          spacing: Spacing.xs,
          children: [
            Icon(target.icon, color: target.accent, size: 18),
            Flexible(child: Text(target.title(l10n), style: HudText.label.copyWith(color: Hud.textPrimary))),
          ],
        ),
        if (report.critChanceIsCapped)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: Spacing.xs,
            children: [
              Icon(Icons.warning_rounded, color: Hud.warning, size: 16),
              Flexible(
                child: Text(
                  l10n.critChanceCappedAtValuePercentPercent(
                    report.critChanceCap.toInt(),
                    report.uncappedCritChance.toInt(),
                  ),
                  style: HudText.caption.copyWith(color: Hud.warning),
                ),
              ),
            ],
          ),
      ];
    } else {
      content = [
        Text(l10n.checkYourInputs, style: HudText.title.copyWith(color: Hud.warning)),
        Text(
          l10n.valueValuesNeedFixingBelow(state.issues.length),
          style: HudText.label.copyWith(color: Hud.textPrimary),
        ),
      ];
    }
    return MergeSemantics(
      child: Stack(
        children: [
          HudPanel(
            padding: Spacing.l,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: Spacing.s,
              children: [
                Text(
                  l10n.sustainedDps.toUpperCase(),
                  style: HudText.caption.copyWith(color: Hud.textSecondary, letterSpacing: 2),
                ),
                ...content,
              ],
            ),
          ),
          const Positioned.fill(
            child: Padding(padding: EdgeInsets.all(Spacing.xxs), child: HudBrackets()),
          ),
        ],
      ),
    );
  }
}

class _HeroMetric extends StatelessWidget {
  const _HeroMetric({required this.title, required this.value});

  final String title;
  final double value;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 2,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              title.toUpperCase(),
              maxLines: 1,
              style: HudText.caption.copyWith(color: Hud.textSecondary),
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              value.damageText(context.l10n.localeName),
              maxLines: 1,
              style: HudText.value.copyWith(color: Hud.textPrimary),
            ),
          ),
        ],
      );
}
