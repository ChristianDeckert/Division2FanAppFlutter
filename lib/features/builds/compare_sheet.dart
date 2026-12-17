import 'package:collection/collection.dart';
import 'package:damage_engine/damage_engine.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/l10n.dart';
import '../../core/theme/hud_theme.dart';
import '../../core/util/number_format.dart';
import '../../core/util/text_scale.dart';
import '../../core/widgets/sheet.dart';
import '../calculator/display_names.dart';
import '../calculator/state/calculator_store.dart';
import 'build_display_names.dart';
import 'model/build.dart';

/// Every build that holds something, against the selected target, relative to the current one.
/// Tapping a build switches to it.
Future<void> showCompareSheet(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: Hud.panel,
      builder: (context) => const _CompareSheet(),
    );

class _CompareSheet extends ConsumerWidget {
  const _CompareSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final state = ref.watch(calculatorStoreProvider);
    final summaries = state.buildSummaries();
    final target = state.selectedTarget;
    final current = summaries.firstWhereOrNull((summary) => summary.slot == state.selectedSlot)?.report?[target];
    // Opens at half height like iOS's medium detent and drags up to full height.
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.5,
      minChildSize: 0.25,
      snap: true,
      snapSizes: const [0.5],
      builder: (context, scrollController) => Column(
        children: [
          SheetBar(
            title: l10n.compareBuilds,
            confirm: SheetBarAction(
              label: l10n.done,
              isProminent: true,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          Expanded(
            child: ListView(
              controller: scrollController,
              padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom + Spacing.m),
              children: [
                SheetSection(
                  header: target.title(l10n),
                  children: [
                    for (final summary in summaries)
                      _CompareRow(
                        key: ValueKey(summary.slot),
                        summary: summary,
                        target: target,
                        current: current,
                        isCurrent: summary.slot == state.selectedSlot,
                        onTap: () {
                          ref.read(calculatorStoreProvider.notifier).selectBuild(summary.slot);
                          Navigator.of(context).pop();
                        },
                      ),
                  ],
                ),
                SheetSection(
                  hasCard: false,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: Spacing.m),
                      child: Text(l10n.tapABuildToSwitchToIt, style: sheetFootnote),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CompareRow extends StatelessWidget {
  const _CompareRow({
    required this.summary,
    required this.target,
    required this.current,
    required this.isCurrent,
    required this.onTap,
    super.key,
  });

  final BuildSummary summary;
  final Target target;
  final TargetResult? current;
  final bool isCurrent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final result = summary.report?[target];
    final reference = isCurrent ? null : current;
    final metrics = result == null
        ? null
        : [
            _CompareMetric(title: l10n.sustainedDps, value: result.sustainedDPS, reference: reference?.sustainedDPS),
            _CompareMetric(title: l10n.burstDps, value: result.burstDPS, reference: reference?.burstDPS),
            _CompareMetric(title: l10n.averageHit, value: result.averageHit, reference: reference?.averageHit),
          ];
    return MergeSemantics(
      child: Semantics(
        identifier: 'compareRow-${summary.slot.rawValue}',
        button: true,
        selected: isCurrent,
        child: SheetRow(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: Spacing.s,
            children: [
              Row(
                spacing: Spacing.xs,
                children: [
                  SlotBadge(slot: summary.slot),
                  Expanded(
                    child: Text(
                      summary.slot.titleFor(summary.name, l10n),
                      style: HudText.body.copyWith(color: Hud.textPrimary),
                    ),
                  ),
                  if (isCurrent)
                    Text(l10n.current.toUpperCase(), style: HudText.caption.copyWith(color: Hud.orange)),
                ],
              ),
              if (metrics == null)
                SheetWarning(l10n.checkYourInputs)
              else if (context.usesAccessibilityTextSize)
                Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: Spacing.s, children: metrics)
              else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: Spacing.m,
                  children: [for (final metric in metrics) Expanded(child: metric)],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompareMetric extends StatelessWidget {
  const _CompareMetric({required this.title, required this.value, required this.reference});

  final String title;
  final double value;

  /// The current build's value; `null` for the current build itself.
  final double? reference;

  @override
  Widget build(BuildContext context) {
    final locale = context.l10n.localeName;
    final reference = this.reference;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 2,
      children: [
        _ScaledDown(
          Text(title.toUpperCase(), maxLines: 1, style: HudText.caption.copyWith(color: Hud.textSecondary)),
        ),
        _ScaledDown(Text(value.damageText(locale), maxLines: 1, style: HudText.smallValue.copyWith(color: Hud.textPrimary))),
        if (reference != null && reference > 0)
          Text(
            (value / reference - 1).percentChangeText(locale),
            style: HudText.smallValue.copyWith(color: Hud.textSecondary),
          ),
      ],
    );
  }
}

/// Long single words and numbers shrink to fit instead of breaking.
class _ScaledDown extends StatelessWidget {
  const _ScaledDown(this.child);

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: child);
}

/// The slot letter in an orange outline.
class SlotBadge extends StatelessWidget {
  const SlotBadge({required this.slot, super.key});

  final BuildSlot slot;

  @override
  Widget build(BuildContext context) => Semantics(
        label: slot.title(context.l10n),
        excludeSemantics: true,
        child: Container(
          constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border.all(color: Hud.orange, width: 1.5),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(slot.rawValue, style: HudText.headline.copyWith(color: Hud.textPrimary)),
        ),
      );
}
