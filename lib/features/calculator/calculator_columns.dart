import 'dart:ui' show DisplayFeatureType;

import 'package:material_ui/material_ui.dart';

/// The calculator's width and, on a foldable display, the fold where it runs top to bottom.
@immutable
class PaneGeometry {
  const PaneGeometry({required this.width, this.verticalFold});

  /// The pane laid out with [constraints]. Call it while laying out, never with a stored size.
  factory PaneGeometry.of(BuildContext context, BoxConstraints constraints) {
    final width = constraints.maxWidth;
    return PaneGeometry(width: width, verticalFold: _verticalFold(context, width));
  }

  final double width;

  /// Leading and trailing edge of the fold, margins included, in the pane's coordinates.
  final ({double start, double end})? verticalFold;

  static ({double start, double end})? _verticalFold(BuildContext context, double width) {
    // Display features come in window coordinates, and a layout can't learn its own position in
    // the window. The calculator spans the window from edge to edge, so the two match; a pane that
    // doesn't can't tell where the fold is.
    if ((MediaQuery.sizeOf(context).width - width).abs() > 0.5) return null;
    final isRightToLeft = Directionality.of(context) == TextDirection.rtl;
    // Flat and half-opened folds count alike, so the columns sit at the fold whether the device is
    // flat or folded, and folding it moves nothing.
    for (final feature in MediaQuery.displayFeaturesOf(context)) {
      if (feature.type != DisplayFeatureType.fold && feature.type != DisplayFeatureType.hinge) continue;
      final bounds = feature.bounds;
      if (bounds.height <= bounds.width) continue;
      return isRightToLeft
          ? (start: width - bounds.right, end: width - bounds.left)
          : (start: bounds.left, end: bounds.right);
    }
    return null;
  }
}

/// Results beside inputs, on a window that is wide in both directions: a tablet, or a foldable's
/// inner display. The results take the leading side of the fold, the inputs the trailing.
@immutable
class CalculatorColumns {
  const CalculatorColumns._({required this.resultsWidth, required this.gap});

  /// An input row needs its label, the 120 dp field, the unit and the panel margins.
  static const minimumWidth = 340.0;

  /// Narrower windows are compact (iOS's compact horizontal size class).
  static const minimumWindowWidth = 600.0;

  /// Lower windows are compact (iOS's compact vertical size class): a phone in landscape.
  static const minimumWindowHeight = 480.0;

  final double resultsWidth;
  final double gap;

  /// `null` when the calculator is one column: in a compact window, or when either column would be
  /// narrower than [minimumWidth].
  static CalculatorColumns? resolve({required Size window, required PaneGeometry geometry}) {
    if (window.width < minimumWindowWidth || window.height < minimumWindowHeight) return null;
    final fold = geometry.verticalFold;
    final double resultsWidth;
    final double gap;
    if (fold != null) {
      resultsWidth = fold.start;
      gap = fold.end - fold.start;
    } else {
      resultsWidth = (geometry.width / 2).floorToDouble();
      gap = 0;
    }
    if (resultsWidth < minimumWidth || geometry.width - resultsWidth - gap < minimumWidth) return null;
    return CalculatorColumns._(resultsWidth: resultsWidth, gap: gap);
  }
}
