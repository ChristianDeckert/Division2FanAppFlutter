import 'package:damage_engine/damage_engine.dart';
import 'package:dps_calculator/features/scan/stats_scan.dart';

extension StatsScanQueries on StatsScan {
  StatsScanDetection? detection(InputField field) =>
      detections.where((detection) => detection.field == field).firstOrNull;

  /// The values of confident detections.
  Map<InputField, double> get confidentValues => {
    for (final detection in detections)
      if (detection.isConfident) detection.field: detection.values.first,
  };
}
