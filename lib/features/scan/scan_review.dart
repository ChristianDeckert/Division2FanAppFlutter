import 'package:damage_engine/damage_engine.dart';

import 'stats_scan.dart';

class ScanReviewRow {
  ScanReviewRow._(this.detection, {required this.chosenValue, required this.isChecked});

  factory ScanReviewRow._initial(StatsScanDetection detection) {
    final chosenValue = detection.values.length == 1 ? detection.values.first : null;
    return ScanReviewRow._(
      detection,
      chosenValue: chosenValue,
      isChecked: detection.isConfident && chosenValue != null,
    );
  }

  final StatsScanDetection detection;
  final double? chosenValue;
  final bool isChecked;

  InputField get field => detection.field;

  ScanReviewRow _checking(bool isChecked) =>
      ScanReviewRow._(detection, chosenValue: chosenValue, isChecked: isChecked && chosenValue != null);

  ScanReviewRow _choosing(double value) {
    if (!detection.values.contains(value)) return this;
    return ScanReviewRow._(detection, chosenValue: value, isChecked: true);
  }
}

/// What the player picks from a scan before anything is applied. Only confident values start
/// checked; a field with several values needs one picked first.
class ScanReview {
  ScanReview(StatsScan scan)
    : rows = scan.detections.map(ScanReviewRow._initial).toList(),
      undetectedFields = scan.undetectedFields;

  ScanReview._(this.rows, this.undetectedFields);

  final List<ScanReviewRow> rows;
  final List<InputField> undetectedFields;

  /// Checks or unchecks `field`; a field without a picked value can't be checked.
  ScanReview withChecked(bool isChecked, {required InputField field}) =>
      _updating(field, (row) => row._checking(isChecked));

  /// Picks one of the values found for `field` and checks it.
  ScanReview choosing(double value, {required InputField field}) => _updating(field, (row) => row._choosing(value));

  Map<InputField, double> get valuesToApply => {
    for (final row in rows)
      if (row.isChecked) row.field: ?row.chosenValue,
  };

  ScanReview _updating(InputField field, ScanReviewRow Function(ScanReviewRow row) update) =>
      ScanReview._([for (final row in rows) row.field == field ? update(row) : row], undetectedFields);
}
