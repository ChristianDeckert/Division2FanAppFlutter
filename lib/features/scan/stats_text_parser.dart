import 'dart:math' as math;
import 'dart:ui' show Rect;

import 'package:damage_engine/damage_engine.dart';

import 'scanned_number.dart';
import 'stat_label.dart';
import 'stats_scan.dart';

/// Turns the recognized text of a Weapon Stats screenshot or camera photo into proposed values.
/// A value is only proposed when its label and number clearly belong together: on the same line,
/// or the number directly right of or below the label. Anything less clear comes with an issue.
abstract final class StatsTextParser {
  /// The fields the Weapon Stats page shows, in input order.
  static const fields = [
    InputField.weaponDamage,
    InputField.rpm,
    InputField.magazineSize,
    InputField.reloadSeconds,
    InputField.critChance,
    InputField.critDamage,
    InputField.headshotDamage,
    InputField.damageToArmor,
    InputField.damageToHealth,
    InputField.damageToTargetOutOfCover,
  ];

  static StatsScan parse(List<RecognizedLine> lines) {
    final readLines = lines.map(ReadLine.new).toList();
    final observations = [for (final line in readLines) ...line.inlineObservations];
    final layout = LineLayout(readLines);
    observations.addAll(layout.pairedObservations);
    if (!observations.any((observation) => observation.field == InputField.weaponDamage)) {
      final largest = layout.largestNumber;
      if (largest != null) observations.add(largest);
    }
    return StatsScan.merging(observations);
  }

  /// What `numbers`, found next to `label`, say about the stat it names.
  static List<StatsObservation> observations({required String label, required List<ScannedNumber> numbers}) {
    final labelSaysMilliseconds = StatLabel.mentionsMilliseconds(label);
    List<double> values(InputField field) {
      final values = <double>[];
      for (final value in numbers.expand(
        (number) => number.values(field, labelSaysMilliseconds: labelSaysMilliseconds),
      )) {
        if (!values.contains(value)) values.add(value);
      }
      return values;
    }

    switch (StatLabel(label)) {
      case StatLabelField(:final field, :final isExact):
        final found = values(field);
        if (found.isEmpty) return const [];
        final issue = found.length > 1
            ? StatsScanIssue.severalValues
            : (isExact ? null : StatsScanIssue.partlyReadableLabel);
        return [StatsObservation(field: field, values: found, issue: issue)];
      case StatLabelUnclear(:final fields):
        return [
          for (final field in fields)
            if (values(field) case final found when found.isNotEmpty)
              StatsObservation(field: field, values: found, issue: StatsScanIssue.unclearLabel),
        ];
      case StatLabelOther():
        return const [];
    }
  }
}

/// A recognized line cut into labels and numbers.
class ReadLine {
  ReadLine(RecognizedLine line) : box = line.box, segments = LineSegment.segments(line.text);

  final Rect? box;
  final List<LineSegment> segments;

  List<String> get labels => [
    for (final segment in segments)
      if (segment case LabelSegment(:final text)) text,
  ];

  List<ScannedNumber> get numbers => [
    for (final segment in segments)
      if (segment case NumberSegment(:final number)) number,
  ];

  /// A line of label text only, whose value may sit right of or below it.
  bool get isLabelOnly => labels.isNotEmpty && numbers.isEmpty;

  /// The number of a line that holds one number and nothing else.
  ScannedNumber? get loneNumber => labels.isEmpty && numbers.length == 1 ? numbers.first : null;

  /// Labels paired with the number next to them. A line that starts with a number reads value
  /// first ("+6.0% Critical Hit Chance"), any other label first. When a value-first line has a
  /// spare number, a label between two numbers can't be told apart and gets both.
  List<StatsObservation> get inlineObservations {
    final isValueFirst = segments.firstOrNull is NumberSegment;
    final hasSpareNumber = numbers.length > labels.length;
    final observations = <StatsObservation>[];
    for (final (index, segment) in segments.indexed) {
      if (segment is! LabelSegment) continue;
      final before = _number(index - 1);
      final after = _number(index + 1);
      final candidates = isValueFirst && hasSpareNumber && before != null && after != null
          ? [before, after]
          : [isValueFirst ? before : after];
      final numbers = candidates.nonNulls.toList();
      if (numbers.isNotEmpty) {
        observations.addAll(StatsTextParser.observations(label: segment.text, numbers: numbers));
      }
    }
    // "650 RPM" names its field through the unit.
    for (final number in numbers.where((number) => number.unit == ScannedNumberUnit.rpm)) {
      final values = number.values(InputField.rpm);
      if (values.isNotEmpty) {
        observations.add(
          StatsObservation(
            field: InputField.rpm,
            values: values,
            issue: values.length > 1 ? StatsScanIssue.severalValues : null,
          ),
        );
      }
    }
    return observations;
  }

  ScannedNumber? _number(int index) {
    if (index < 0 || index >= segments.length) return null;
    return switch (segments[index]) {
      NumberSegment(:final number) => number,
      LabelSegment() => null,
    };
  }
}

class _Placed<Content> {
  const _Placed(this.box, this.content);

  final Rect box;
  final Content content;
}

typedef _Pair = ({int label, int value});

/// Pairs label-only lines with lone-number lines by position: first on the same row, then a
/// number directly below its label. A pair needs both sides to be each other's nearest match.
class LineLayout {
  factory LineLayout(List<ReadLine> lines) {
    final labels = [
      for (final line in lines)
        if (line.box case final box? when line.isLabelOnly) _Placed(box, line.labels.join(' ')),
    ];
    final values = [
      for (final line in lines)
        if ((line.box, line.loneNumber) case (final box?, final number?)) _Placed(box, number),
    ];
    final heights = lines.map((line) => line.box?.height).nonNulls.toList()..sort();
    final medianLineHeight = heights.isEmpty ? null : heights[heights.length ~/ 2];

    final labelBoxes = [for (final (index, label) in labels.indexed) (index: index, box: label.box)];
    final valueBoxes = [for (final (index, value) in values.indexed) (index: index, box: value.box)];
    final rowPairs = _mutualNearest(
      labels: labelBoxes,
      values: valueBoxes,
      isCandidate: _isOnSameRow,
      distance: (label, value) => value.left - label.right,
    );
    final columnPairs = _mutualNearest(
      labels: labelBoxes.where((label) => !rowPairs.any((pair) => pair.label == label.index)).toList(),
      values: valueBoxes.where((value) => !rowPairs.any((pair) => pair.value == value.index)).toList(),
      isCandidate: _isBelow,
      distance: (label, value) => value.top - label.bottom,
    );
    return LineLayout._(labels, values, [...rowPairs, ...columnPairs], medianLineHeight);
  }

  LineLayout._(this._labels, this._values, this._pairs, this._medianLineHeight);

  final List<_Placed<String>> _labels;
  final List<_Placed<ScannedNumber>> _values;
  final List<_Pair> _pairs;
  final double? _medianLineHeight;

  List<StatsObservation> get pairedObservations => [
    for (final pair in _pairs)
      ...StatsTextParser.observations(label: _labels[pair.label].content, numbers: [_values[pair.value].content]),
  ];

  /// The weapon damage number when no label names it: a lone number much taller than the
  /// other lines. Never confident; several equally large numbers are all offered.
  StatsObservation? get largestNumber {
    final medianLineHeight = _medianLineHeight;
    if (medianLineHeight == null) return null;
    final claimed = {
      for (final pair in _pairs)
        if (StatLabel(_labels[pair.label].content) is! StatLabelOther) pair.value,
    };
    final candidates = [
      for (final (index, value) in _values.indexed)
        if (!claimed.contains(index) &&
            value.content.unit == null &&
            value.content.values(InputField.weaponDamage).length == 1)
          value,
    ];
    if (candidates.isEmpty) return null;
    final tallest = candidates.map((candidate) => candidate.box.height).reduce(math.max);
    if (tallest < 1.5 * medianLineHeight) return null;
    final found = <double>[];
    for (final candidate in candidates.where((candidate) => candidate.box.height >= 0.85 * tallest)) {
      for (final value in candidate.content.values(InputField.weaponDamage)) {
        if (!found.contains(value)) found.add(value);
      }
    }
    return StatsObservation(
      field: InputField.weaponDamage,
      values: found,
      issue: found.length > 1 ? StatsScanIssue.severalValues : StatsScanIssue.largestNumber,
    );
  }

  /// Mostly the same height band, and the value starts right of the label.
  static bool _isOnSameRow(Rect label, Rect value) {
    final overlap = math.min(label.bottom, value.bottom) - math.max(label.top, value.top);
    return overlap >= 0.5 * math.min(label.height, value.height) && value.left >= label.right - 0.5 * label.height;
  }

  /// Starts just under the label and shares part of its width.
  static bool _isBelow(Rect label, Rect value) {
    final gap = value.top - label.bottom;
    final sharedWidth = math.min(label.right, value.right) - math.max(label.left, value.left);
    return gap >= -0.25 * label.height &&
        gap <= 1.5 * math.max(label.height, value.height) &&
        sharedWidth >= 0.3 * math.min(label.width, value.width);
  }

  static List<_Pair> _mutualNearest({
    required List<({int index, Rect box})> labels,
    required List<({int index, Rect box})> values,
    required bool Function(Rect label, Rect value) isCandidate,
    required double Function(Rect label, Rect value) distance,
  }) {
    final pairs = <_Pair>[];
    for (final label in labels) {
      final value = _nearest(
        values.where((value) => isCandidate(label.box, value.box)),
        (value) => distance(label.box, value.box),
      );
      if (value == null) continue;
      final nearestLabel = _nearest(
        labels.where((other) => isCandidate(other.box, value.box)),
        (other) => distance(other.box, value.box),
      );
      if (nearestLabel?.index != label.index) continue;
      pairs.add((label: label.index, value: value.index));
    }
    return pairs;
  }

  /// The first of equally near elements wins, as Swift's `min(by:)` keeps it.
  static T? _nearest<T>(Iterable<T> elements, double Function(T element) distance) {
    T? nearest;
    double? nearestDistance;
    for (final element in elements) {
      final elementDistance = distance(element);
      if (nearestDistance == null || elementDistance < nearestDistance) {
        nearest = element;
        nearestDistance = elementDistance;
      }
    }
    return nearest;
  }
}
