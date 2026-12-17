import 'dart:ui' show Rect;

import 'package:collection/collection.dart';
import 'package:damage_engine/damage_engine.dart';

import 'stats_text_parser.dart';

/// One line of recognized text.
class RecognizedLine {
  const RecognizedLine(this.text, {this.box});

  final String text;

  /// Where the line is: top-left origin, y growing downwards, the same unit on both axes for
  /// every line of one scan. `null` when the source gives no position.
  final Rect? box;

  @override
  bool operator ==(Object other) => other is RecognizedLine && other.text == text && other.box == box;

  @override
  int get hashCode => Object.hash(text, box);

  @override
  String toString() => 'RecognizedLine($text, box: $box)';
}

/// Why a detected value is not taken over without a look.
enum StatsScanIssue {
  /// The label was only partly readable.
  partlyReadableLabel,

  /// The label could belong to another stat too, e.g. two labels that ran together.
  unclearLabel,

  /// No label next to it: the largest number on the page, where weapon damage usually is.
  largestNumber,

  /// More than one value was found for the field.
  severalValues,
}

class StatsScanDetection {
  const StatsScanDetection({required this.field, required this.values, required this.issue});

  final InputField field;

  /// The distinct values found, in reading order.
  final List<double> values;
  final StatsScanIssue? issue;

  bool get isConfident => issue == null;

  @override
  bool operator ==(Object other) =>
      other is StatsScanDetection &&
      other.field == field &&
      const ListEquality<double>().equals(other.values, values) &&
      other.issue == issue;

  @override
  int get hashCode => Object.hash(field, Object.hashAll(values), issue);

  @override
  String toString() => 'StatsScanDetection(${field.rawValue}, $values, $issue)';
}

/// What a scan of the Weapon Stats page found, per field.
class StatsScan {
  const StatsScan(this.detections);

  StatsScan.merging(List<StatsObservation> observations)
    : detections = [for (final field in StatsTextParser.fields) ?_merge(field, observations)];

  /// In [StatsTextParser.fields] order.
  final List<StatsScanDetection> detections;

  List<InputField> get undetectedFields =>
      StatsTextParser.fields.where((field) => !detections.any((detection) => detection.field == field)).toList();

  static StatsScanDetection? _merge(InputField field, List<StatsObservation> observations) {
    final found = observations.where((observation) => observation.field == field).toList();
    if (found.isEmpty) return null;
    final values = <double>[];
    for (final value in found.expand((observation) => observation.values)) {
      if (!values.contains(value)) values.add(value);
    }
    final StatsScanIssue? issue;
    if (values.length > 1) {
      issue = StatsScanIssue.severalValues;
    } else if (found.any((observation) => observation.issue == null)) {
      issue = null;
    } else {
      issue = found.map((observation) => observation.issue).nonNulls.firstOrNull;
    }
    return StatsScanDetection(field: field, values: values, issue: issue);
  }
}

/// A value read next to a label, before the readings of all lines are merged per field.
class StatsObservation {
  const StatsObservation({required this.field, required this.values, required this.issue});

  final InputField field;
  final List<double> values;
  final StatsScanIssue? issue;
}
