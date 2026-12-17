import 'dart:math' as math;

import 'package:damage_engine/damage_engine.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/l10n.dart';
import '../../core/theme/hud_theme.dart';
import '../../core/util/number_format.dart';
import '../calculator/display_names.dart';

abstract final class TimelineStyle {
  // Hue and lightness keep the bars, the reload bands and the orange line apart, also with
  // color-vision deficiencies. The bands are darker so the damage stays in front.
  static final perSecond = RgbColor.hex(0x7C73C9).color;
  static final reload = RgbColor.hex(0x134F3C).color;
  static final grid = Colors.white.withValues(alpha: 0.14);
  static const gridStroke = 0.5;
  static const sustainedDash = [4, 3];
}

/// Per-second damage, reload windows, rolling and sustained DPS of `timeline`; touching the plot
/// shows the values of the second under the finger, like iOS's `chartXSelection`.
class TimelineChart extends StatelessWidget {
  const TimelineChart({required this.timeline, super.key});

  final DamageTimeline timeline;

  static const _axisLabelStyle = TextStyle(fontSize: 11, fontFeatures: [FontFeature.tabularFigures()]);
  static const _yLabelSpace = 4.0;
  static const _xLabelSpace = 4.0;
  static const _xLabelTop = 2.0;

  /// Whether every value the chart draws, and the axis scaled to them, is a finite number.
  /// Absurd but valid inputs overflow to infinity, and an infinite axis can't be divided into
  /// ticks; the caller shows a message instead of the chart.
  static bool canPlot(DamageTimeline timeline) =>
      _yMaximum(timeline).isFinite &&
      timeline.points.every((point) => point.damage.isFinite && point.rollingDPS.isFinite) &&
      timeline.reloads.every((reload) => reload.start.isFinite && reload.end.isFinite);

  static double _yMaximum(DamageTimeline timeline) =>
      [timeline.peakDPS, timeline.sustainedDPS, 1.0].reduce(math.max) * 1.15;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = l10n.localeName;
    final textScaler = MediaQuery.textScalerOf(context);
    final axisLabelStyle = _axisLabelStyle.copyWith(color: Hud.textSecondary);
    final axisTitleStyle = HudText.caption.copyWith(color: Hud.textSecondary);

    assert(canPlot(timeline), 'TimelineChart needs finite values; check canPlot first.');
    final seconds = timeline.seconds.toDouble();
    final yMaximum = _yMaximum(timeline);
    final yInterval = _niceInterval(yMaximum, desiredCount: 4);
    final xStride = timeline.seconds > 30 ? 10.0 : 5.0;

    final yLabels = [
      for (var index = 0; index * yInterval < yMaximum; index++) (index * yInterval).compactDamageText(locale),
    ];
    final yLabelWidth = yLabels.map((label) => _size(label, axisLabelStyle, textScaler).width).reduce(math.max);
    final leftReserved = (yLabelWidth + _yLabelSpace + 2).ceilToDouble();
    String xLabel(double value) => formatDecimal(value, locale, maxFractionDigits: 0);
    final xLabelWidth = [
      for (var value = 0.0; value < seconds; value += xStride) _size(xLabel(value), axisLabelStyle, textScaler).width,
    ].reduce(math.max).ceilToDouble();
    final bottomTitlesReserved = (_xLabelTop + _size('0', axisLabelStyle, textScaler).height).ceilToDouble();
    final axisTitleHeight = _size(l10n.dps, axisTitleStyle, textScaler).height.ceilToDouble();
    final bottomNameSize = axisTitleHeight + Spacing.xxs;
    final chartTop = axisTitleHeight + Spacing.xxs;

    final gridSide = BorderSide(color: TimelineStyle.grid, width: TimelineStyle.gridStroke);
    // The border draws the grid lines at 0 s, at the end and at 0 DPS, which fl_chart's grid
    // leaves out.
    final plotInsets = EdgeInsets.fromLTRB(
      leftReserved + gridSide.width,
      chartTop,
      gridSide.width,
      bottomTitlesReserved + bottomNameSize + gridSide.width,
    );

    FlLine gridLine(double value) => FlLine(color: TimelineStyle.grid, strokeWidth: TimelineStyle.gridStroke);

    final data = LineChartData(
      minX: 0,
      maxX: seconds,
      minY: 0,
      maxY: yMaximum,
      clipData: const FlClipData.all(),
      borderData: FlBorderData(
        show: true,
        border: Border(left: gridSide, right: gridSide, bottom: gridSide),
      ),
      gridData: FlGridData(
        horizontalInterval: yInterval,
        verticalInterval: xStride,
        getDrawingHorizontalLine: gridLine,
        getDrawingVerticalLine: gridLine,
      ),
      rangeAnnotations: RangeAnnotations(
        verticalRangeAnnotations: [
          for (final reload in timeline.reloads)
            VerticalRangeAnnotation(x1: reload.start, x2: reload.end, color: TimelineStyle.reload),
        ],
      ),
      lineBarsData: [
        // Second `n` covers `n − 1` to `n`: a step from (0, 0) that takes each point's value at its
        // start, like Swift Charts' `.stepStart`.
        LineChartBarData(
          spots: [
            const FlSpot(0, 0),
            for (final point in timeline.points) FlSpot(point.second.toDouble(), point.damage),
          ],
          isStepLineChart: true,
          lineChartStepData: const LineChartStepData(stepDirection: LineChartStepData.stepDirectionBackward),
          color: Colors.transparent,
          barWidth: 0,
          dotData: const FlDotData(show: false),
          belowBarData: BarAreaData(show: true, color: TimelineStyle.perSecond),
        ),
        LineChartBarData(
          spots: [for (final point in timeline.points) FlSpot(point.second.toDouble(), point.rollingDPS)],
          color: Hud.orange,
          barWidth: 2,
          isStrokeCapRound: true,
          isStrokeJoinRound: true,
          dotData: const FlDotData(show: false),
        ),
      ],
      extraLinesData: ExtraLinesData(
        horizontalLines: [
          HorizontalLine(
            y: timeline.sustainedDPS,
            color: Hud.textSecondary,
            strokeWidth: 1,
            dashArray: TimelineStyle.sustainedDash,
          ),
        ],
      ),
      lineTouchData: const LineTouchData(enabled: false),
      titlesData: FlTitlesData(
        topTitles: const AxisTitles(),
        rightTitles: const AxisTitles(),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: leftReserved,
            interval: yInterval,
            maxIncluded: false,
            getTitlesWidget: (value, meta) => SideTitleWidget(
              meta: meta,
              space: _yLabelSpace,
              child: Text(value.compactDamageText(locale), style: axisLabelStyle, maxLines: 1),
            ),
          ),
        ),
        bottomTitles: AxisTitles(
          axisNameSize: bottomNameSize,
          axisNameWidget: Text(l10n.seconds, style: axisTitleStyle, maxLines: 1),
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: bottomTitlesReserved,
            interval: xStride,
            // As on iOS: a tick through the label row with the label right of it. The tick sits in
            // the middle of the title, which fl_chart centres on the value. The last label would
            // stick out of the chart, so only its tick is drawn.
            getTitlesWidget: (value, meta) => SideTitleWidget(
              meta: meta,
              space: 0,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: xLabelWidth + _xLabelSpace),
                  Container(width: TimelineStyle.gridStroke, height: bottomTitlesReserved, color: TimelineStyle.grid),
                  const SizedBox(width: _xLabelSpace),
                  SizedBox(
                    width: xLabelWidth,
                    child: Padding(
                      padding: const EdgeInsets.only(top: _xLabelTop),
                      child: Text(value < seconds ? xLabel(value) : '', style: axisLabelStyle, maxLines: 1),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    return Semantics(
      container: true,
      label: l10n.dpsOverTimeChart,
      value: timeline.summary(l10n),
      child: ExcludeSemantics(
        child: Stack(
          children: [
            Positioned.fill(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    height: axisTitleHeight,
                    child: Text(l10n.dps, style: axisTitleStyle, maxLines: 1),
                  ),
                  const SizedBox(height: Spacing.xxs),
                  Expanded(
                    child: LineChart(
                      data,
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 300),
                      curve: Curves.easeInOut,
                    ),
                  ),
                ],
              ),
            ),
            Positioned.fill(
              child: _SelectionLayer(timeline: timeline, plotInsets: plotInsets),
            ),
          ],
        ),
      ),
    );
  }

  static Size _size(String text, TextStyle style, TextScaler textScaler) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textScaler: textScaler,
      maxLines: 1,
    )..layout();
    final size = painter.size;
    painter.dispose();
    return size;
  }

  /// A step of 1, 2, 2.5 or 5 times a power of ten that splits `maximum` into about
  /// `desiredCount` parts, like Swift Charts' `.automatic(desiredCount:)`.
  static double _niceInterval(double maximum, {required int desiredCount}) {
    final raw = maximum / desiredCount;
    final magnitude = math.pow(10, (math.log(raw) / math.ln10).floor()).toDouble();
    for (final factor in const [1.0, 2.0, 2.5, 5.0]) {
      if (raw <= factor * magnitude) return factor * magnitude;
    }
    return 10 * magnitude;
  }
}

/// The touch selection: a rule at the selected second and a callout with its values. Kept apart
/// from the chart so moving the finger doesn't rebuild (and re-animate) the plot.
class _SelectionLayer extends StatefulWidget {
  const _SelectionLayer({required this.timeline, required this.plotInsets});

  final DamageTimeline timeline;

  /// The plot area inside this layer: everything but the axis labels.
  final EdgeInsets plotInsets;

  @override
  State<_SelectionLayer> createState() => _SelectionLayerState();
}

class _SelectionLayerState extends State<_SelectionLayer> {
  double? _selectedTime;

  DamageTimelinePoint? get _selectedPoint {
    final selectedTime = _selectedTime;
    if (selectedTime == null) return null;
    final timeline = widget.timeline;
    final second = selectedTime.ceil().clamp(1, timeline.seconds);
    return timeline.points[second - 1];
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final plot = widget.plotInsets.deflateRect(Offset.zero & constraints.biggest);
      final seconds = widget.timeline.seconds;

      void select(Offset position) {
        if (plot.width <= 0) return;
        setState(() => _selectedTime = (position.dx / plot.width * seconds).clamp(0, seconds).toDouble());
      }

      void clear() {
        if (_selectedTime != null) setState(() => _selectedTime = null);
      }

      final point = _selectedPoint;
      final ruleX = point == null ? null : plot.left + point.second / seconds * plot.width;
      return Stack(
        children: [
          Positioned.fromRect(
            rect: plot,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (details) => select(details.localPosition),
              onTapUp: (_) => clear(),
              onTapCancel: clear,
              onHorizontalDragStart: (details) => select(details.localPosition),
              onHorizontalDragUpdate: (details) => select(details.localPosition),
              onHorizontalDragEnd: (_) => clear(),
              onHorizontalDragCancel: clear,
              onLongPressStart: (details) => select(details.localPosition),
              onLongPressMoveUpdate: (details) => select(details.localPosition),
              onLongPressEnd: (_) => clear(),
              onLongPressCancel: clear,
            ),
          ),
          if (point != null && ruleX != null) ...[
            Positioned(
              left: ruleX - 0.5,
              top: plot.top,
              width: 1,
              height: plot.height,
              child: IgnorePointer(child: ColoredBox(color: Hud.textPrimary.withValues(alpha: 0.6))),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: CustomSingleChildLayout(
                  delegate: _CalloutLayout(anchorX: ruleX, plotTop: plot.top),
                  child: _SelectionCallout(point: point),
                ),
              ),
            ),
          ],
        ],
      );
    },
  );
}

/// Centres the callout above the rule and keeps it inside the chart, like an annotation at
/// `.top` with `overflowResolution` fitting it to the chart.
class _CalloutLayout extends SingleChildLayoutDelegate {
  const _CalloutLayout({required this.anchorX, required this.plotTop});

  final double anchorX;
  final double plotTop;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) => constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size childSize) => Offset(
    (anchorX - childSize.width / 2).clamp(0, math.max(0, size.width - childSize.width)).toDouble(),
    math.max(0, plotTop - childSize.height),
  );

  @override
  bool shouldRelayout(_CalloutLayout oldDelegate) => oldDelegate.anchorX != anchorX || oldDelegate.plotTop != plotTop;
}

class _SelectionCallout extends StatelessWidget {
  const _SelectionCallout({required this.point});

  final DamageTimelinePoint point;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = l10n.localeName;
    final titleStyle = HudText.caption.copyWith(color: Hud.textSecondary);

    TableRow row(String title, double value, {required bool isLast}) => TableRow(
      children: [
        Padding(
          padding: EdgeInsets.only(right: Spacing.s, bottom: isLast ? 0 : Spacing.xxs),
          child: Text(title, style: titleStyle),
        ),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: Text(value.damageText(locale), style: HudText.smallValue.copyWith(color: Hud.textPrimary)),
        ),
      ],
    );

    return Container(
      padding: const EdgeInsets.all(Spacing.xs),
      decoration: BoxDecoration(
        color: Hud.panel,
        borderRadius: BorderRadius.circular(Hud.chipRadius),
        border: Border.all(color: Hud.hairline),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.afterValueS(point.second), style: titleStyle),
          const SizedBox(height: Spacing.xxs),
          Table(
            columnWidths: const {0: IntrinsicColumnWidth(), 1: IntrinsicColumnWidth()},
            defaultColumnWidth: const IntrinsicColumnWidth(),
            defaultVerticalAlignment: TableCellVerticalAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              row(l10n.rollingDps, point.rollingDPS, isLast: false),
              row(l10n.thisSecond, point.damage, isLast: true),
            ],
          ),
        ],
      ),
    );
  }
}
