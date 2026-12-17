import 'package:material_ui/material_ui.dart';

extension AccessibilityTextSize on BuildContext {
  /// iOS's accessibility text sizes, where side-by-side content stacks into one column. Android 14
  /// scales text non-linearly: its 180 % and 200 % font sizes make the 17 sp body about 1.6 and 1.7
  /// times as large, like iOS's smallest accessibility size (28 pt for the 17 pt body).
  bool get usesAccessibilityTextSize {
    const body = 17.0;
    return MediaQuery.textScalerOf(this).scale(body) >= body * 1.5;
  }
}
