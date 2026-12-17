import 'dart:developer' as developer;
import 'dart:math' as math;

import 'package:damage_engine/damage_engine.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/l10n.dart';
import '../../core/theme/hud_theme.dart';
import '../../core/util/list_format.dart';
import '../../core/util/number_format.dart';
import '../../core/util/text_scale.dart';
import '../../core/widgets/disclosure_header.dart';
import '../../core/widgets/hud.dart';
import '../calculator/display_names.dart';
import '../calculator/state/calculator_store.dart';
import 'timeline_chart.dart';
import 'timeline_panel_state.dart';

/// Collapsible "DPS over time" panel: expected damage of nonstop fire, with reloads and stacking
/// bonuses building up.
class DpsTimelineView extends ConsumerWidget {
  const DpsTimelineView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final panel = ref.watch(timelinePanelProvider);
    final controller = ref.read(timelinePanelProvider.notifier);
    return HudPanel(
      child: AnimatedSize(
        duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 250),
        curve: Curves.easeOut,
        alignment: Alignment.topCenter,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DisclosureHeader(title: l10n.dpsOverTime, isExpanded: panel.isExpanded, onChanged: controller.setExpanded),
            if (panel.isExpanded) ...[
              const SizedBox(height: Spacing.s),
              Text(l10n.expectedDamageOfNonstopFireAtThe, style: HudText.caption.copyWith(color: Hud.textSecondary)),
              const SizedBox(height: Spacing.s),
              Row(
                children: [
                  for (final (index, duration) in TimelinePanel.durations.indexed) ...[
                    if (index > 0) const SizedBox(width: Spacing.xs),
                    Expanded(
                      child: HudChip(
                        title: l10n.valueS(duration),
                        isSelected: duration == panel.seconds,
                        onPressed: () => controller.setSeconds(duration),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: Spacing.s),
              _TimelineOutcomeView(seconds: panel.seconds),
            ],
          ],
        ),
      ),
    );
  }
}

/// Watches the build only while the panel is open, so a closed panel runs no simulation.
class _TimelineOutcomeView extends ConsumerWidget {
  const _TimelineOutcomeView({required this.seconds});

  final int seconds;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final outcome = ref.watch(calculatorStoreProvider).timeline(seconds: seconds);
    switch (outcome) {
      case TimelineSuccess(:final timeline) when TimelineChart.canPlot(timeline):
        return _TimelineContent(timeline: timeline);
      case TimelineSuccess(:final timeline):
        developer.log(
          'The timeline is not finite: sustained ${timeline.sustainedDPS}, peak ${timeline.peakDPS}',
          name: 'timeline',
          level: 1000,
        );
        return _TimelineMessage(l10n.damageTooLargeToChart);
      case TimelineFailure(:final error):
        return _TimelineMessage(error.message(l10n));
    }
  }
}

class _TimelineMessage extends StatelessWidget {
  const _TimelineMessage(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(Icons.warning_rounded, color: Hud.warning, size: 20),
      const SizedBox(width: Spacing.xs),
      Expanded(
        child: Text(message, style: HudText.label.copyWith(color: Hud.textPrimary)),
      ),
    ],
  );
}

class _TimelineContent extends StatelessWidget {
  const _TimelineContent({required this.timeline});

  final DamageTimeline timeline;

  static const _bodySize = 17.0;
  static const _chartHeight = 220.0;
  static const _maximumChartHeight = 360.0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final bodyScale = MediaQuery.textScalerOf(context).scale(_bodySize) / _bodySize;
    final isAccessibilitySize = context.usesAccessibilityTextSize;
    final damage = _TimelineStat(
      title: l10n.damageInValueS(timeline.seconds),
      value: timeline.totalDamage.damageText(l10n.localeName),
    );
    final stacksFull = timeline.rampingModifiers.isEmpty
        ? null
        : _TimelineStat(title: l10n.fullStacksAfter, value: timeline.stacksFullText(l10n));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(timeline.summary(l10n), style: HudText.label.copyWith(color: Hud.textPrimary)),
        const SizedBox(height: Spacing.s),
        SizedBox(
          height: math.min(_chartHeight * bodyScale, _maximumChartHeight),
          child: TimelineChart(timeline: timeline),
        ),
        const SizedBox(height: Spacing.s),
        _TimelineLegend(isSingleColumn: isAccessibilitySize),
        if (timeline.rampingModifiers.isNotEmpty) ...[
          const SizedBox(height: Spacing.s),
          Text(
            l10n.buildsUpFrom0StacksValue(
              [for (final modifier in timeline.rampingModifiers) modifier.name].andList(l10n),
            ),
            style: HudText.caption.copyWith(color: Hud.textSecondary),
          ),
        ],
        const SizedBox(height: Spacing.s),
        Divider(height: 1, thickness: 0.5, color: Hud.hairline),
        const SizedBox(height: Spacing.s),
        if (isAccessibilitySize) ...[
          damage,
          if (stacksFull != null) ...[const SizedBox(height: Spacing.m), stacksFull],
        ] else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: damage),
              const SizedBox(width: Spacing.m),
              Expanded(child: stacksFull ?? const SizedBox.shrink()),
            ],
          ),
      ],
    );
  }
}

class _TimelineLegend extends StatelessWidget {
  const _TimelineLegend({required this.isSingleColumn});

  final bool isSingleColumn;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final items = [
      _LegendItem(
        title: l10n.rollingDps,
        swatch: Container(
          width: 16,
          height: 3,
          decoration: ShapeDecoration(color: Hud.orange, shape: const StadiumBorder()),
        ),
      ),
      _LegendItem(title: l10n.damageInEachSecond, swatch: _boxSwatch(TimelineStyle.perSecond)),
      _LegendItem(
        title: l10n.sustainedDps,
        swatch: CustomPaint(size: const Size(16, 2), painter: _DashPainter(Hud.textSecondary)),
      ),
      _LegendItem(title: l10n.reload, swatch: _boxSwatch(TimelineStyle.reload)),
    ];
    const spacing = SizedBox(height: Spacing.xs);
    return MergeSemantics(
      child: isSingleColumn
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (index, item) in items.indexed) ...[if (index > 0) spacing, item],
              ],
            )
          : Column(
              children: [
                for (var index = 0; index < items.length; index += 2) ...[
                  if (index > 0) spacing,
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: items[index]),
                      const SizedBox(width: Spacing.xs),
                      Expanded(child: items[index + 1]),
                    ],
                  ),
                ],
              ],
            ),
    );
  }

  static Widget _boxSwatch(Color color) => Container(
    width: 16,
    height: 10,
    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
  );
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.title, required this.swatch});

  final String title;
  final Widget swatch;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      ExcludeSemantics(
        child: SizedBox(width: 16, child: Center(child: swatch)),
      ),
      const SizedBox(width: Spacing.xs),
      Expanded(
        child: Text(title, style: HudText.caption.copyWith(color: Hud.textSecondary)),
      ),
    ],
  );
}

class _DashPainter extends CustomPainter {
  const _DashPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    final y = size.height / 2;
    var x = 0.0;
    for (var index = 0; x < size.width; index++) {
      final length = TimelineStyle.sustainedDash[index % 2].toDouble();
      if (index.isEven) canvas.drawLine(Offset(x, y), Offset(math.min(x + length, size.width), y), paint);
      x += length;
    }
  }

  @override
  bool shouldRepaint(_DashPainter oldDelegate) => oldDelegate.color != color;
}

class _TimelineStat extends StatelessWidget {
  const _TimelineStat({required this.title, required this.value});

  final String title;
  final String value;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: HudText.label.copyWith(color: Hud.textSecondary)),
        const SizedBox(height: Spacing.xxs),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(value, maxLines: 1, style: HudText.value.copyWith(color: Hud.textPrimary)),
        ),
      ],
    ),
  );
}
