import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:dps_calculator/features/calculator/calculator_columns.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Lays the calculator out in a window of `physicalSize` pixels, the way `CalculatorScreen` does,
/// and returns what it resolved. `displayFeatures` are in logical pixels, as Android reports them.
Future<({PaneGeometry geometry, CalculatorColumns? columns})> layOut(
  WidgetTester tester, {
  required Size physicalSize,
  required double devicePixelRatio,
  List<DisplayFeature> displayFeatures = const [],
  TextDirection textDirection = TextDirection.ltr,
  double? paneWidth,
}) async {
  tester.view
    ..physicalSize = physicalSize
    ..devicePixelRatio = devicePixelRatio
    ..displayFeatures = displayFeatures;
  addTearDown(tester.view.reset);

  PaneGeometry? geometry;
  CalculatorColumns? columns;
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData.fromView(tester.view),
      child: Directionality(
        textDirection: textDirection,
        child: Align(
          alignment: AlignmentDirectional.topStart,
          child: SizedBox(
            width: paneWidth,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final pane = PaneGeometry.of(context, constraints);
                geometry = pane;
                columns = CalculatorColumns.resolve(window: MediaQuery.sizeOf(context), geometry: pane);
                return const SizedBox.expand();
              },
            ),
          ),
        ),
      ),
    ),
  );
  return (geometry: geometry!, columns: columns);
}

DisplayFeature fold(Rect bounds, {DisplayFeatureState state = DisplayFeatureState.postureFlat}) =>
    DisplayFeature(bounds: bounds, type: DisplayFeatureType.fold, state: state);

DisplayFeature hinge(Rect bounds) =>
    DisplayFeature(bounds: bounds, type: DisplayFeatureType.hinge, state: DisplayFeatureState.postureHalfOpened);

void main() {
  group('Calculator columns', () {
    testWidgets('phonePortraitIsOneColumn', (tester) async {
      final layout = await layOut(tester, physicalSize: const Size(1080, 2400), devicePixelRatio: 2.625);
      expect(layout.columns, isNull);
    });

    testWidgets('tabletLandscapeIsTwoColumns', (tester) async {
      final layout = await layOut(tester, physicalSize: const Size(2560, 1600), devicePixelRatio: 2);
      final columns = layout.columns;
      expect(columns, isNotNull);
      expect(columns?.resultsWidth, 640);
      expect(columns?.gap, 0);
    });

    testWidgets('columnsNarrowerThanTheMinimumAreOneColumn', (tester) async {
      final narrow = await layOut(tester, physicalSize: const Size(1320, 1800), devicePixelRatio: 2);
      expect(narrow.columns, isNull, reason: 'two columns of 330 dp');

      final justWideEnough = await layOut(tester, physicalSize: const Size(1360, 1800), devicePixelRatio: 2);
      expect(justWideEnough.columns?.resultsWidth, CalculatorColumns.minimumWidth);
    });

    testWidgets('shortWindowIsOneColumn', (tester) async {
      // A phone in landscape: wide enough for two columns of 457 dp, but only 411 dp high.
      final layout = await layOut(tester, physicalSize: const Size(2400, 1080), devicePixelRatio: 2.625);
      expect(layout.columns, isNull);
    });

    testWidgets('verticalFoldSplitsExactlyAtTheFold', (tester) async {
      // An unfolded foldable, 884 × 1104 dp, folding top to bottom through the middle.
      final layout = await layOut(
        tester,
        physicalSize: const Size(1768, 2208),
        devicePixelRatio: 2,
        displayFeatures: [fold(const Rect.fromLTRB(442, 0, 442, 1104))],
      );
      expect(layout.geometry.verticalFold, (start: 442.0, end: 442.0));
      final columns = layout.columns;
      expect(columns, isNotNull);
      expect(columns?.resultsWidth, 442);
      expect(columns?.gap, 0);
    });

    testWidgets('hingeOffTheMiddleSplitsAtTheHinge', (tester) async {
      final layout = await layOut(
        tester,
        physicalSize: const Size(1768, 2208),
        devicePixelRatio: 2,
        displayFeatures: [hinge(const Rect.fromLTRB(500, 0, 528, 1104))],
      );
      final columns = layout.columns;
      expect(columns, isNotNull);
      expect(columns?.resultsWidth, 500, reason: 'not the even split at 442');
      expect(columns?.gap, 28);
    });

    testWidgets('rightToLeftMeasuresTheFoldFromTheRight', (tester) async {
      final layout = await layOut(
        tester,
        physicalSize: const Size(1768, 2208),
        devicePixelRatio: 2,
        displayFeatures: [hinge(const Rect.fromLTRB(500, 0, 528, 1104))],
        textDirection: TextDirection.rtl,
      );
      expect(layout.geometry.verticalFold, (start: 356.0, end: 384.0));
      expect(layout.columns?.resultsWidth, 356);
      expect(layout.columns?.gap, 28);
    });

    testWidgets('horizontalFoldIsNotASplit', (tester) async {
      // The same foldable turned on its side and half opened (tabletop): 1104 × 884 dp, folding
      // left to right at 442 dp from the top.
      final layout = await layOut(
        tester,
        physicalSize: const Size(2208, 1768),
        devicePixelRatio: 2,
        displayFeatures: [
          fold(const Rect.fromLTRB(0, 442, 1104, 442), state: DisplayFeatureState.postureHalfOpened),
        ],
      );
      expect(layout.geometry.verticalFold, isNull);
      final columns = layout.columns;
      expect(columns, isNotNull);
      expect(columns?.resultsWidth, 552, reason: 'the even split');
      expect(columns?.gap, 0);
    });

    testWidgets('paneNarrowerThanTheWindowIgnoresTheFold', (tester) async {
      final layout = await layOut(
        tester,
        physicalSize: const Size(1768, 2208),
        devicePixelRatio: 2,
        displayFeatures: [hinge(const Rect.fromLTRB(500, 0, 528, 1104))],
        paneWidth: 700,
      );
      expect(layout.geometry.verticalFold, isNull);
      expect(layout.columns?.resultsWidth, 350);
      expect(layout.columns?.gap, 0);
    });
  });
}
