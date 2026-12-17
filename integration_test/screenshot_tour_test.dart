// Puts the app into each Google Play screenshot state and holds it while tool/play_screenshots.sh,
// which follows logcat, captures the device screen. Run it through that script.
//
// --dart-define=SCREENSHOT_LOCALE=en|de picks the language. A window wide enough for results beside
// inputs (a tablet) gets the tablet set, any other the phone set.
import 'dart:async';
import 'dart:math' as math;

import 'package:dps_calculator/app/game_data.dart';
import 'package:dps_calculator/core/l10n/l10n.dart';
import 'package:dps_calculator/core/theme/hud_theme.dart';
import 'package:dps_calculator/features/calculator/display_names.dart';
import 'package:dps_calculator/features/calculator/widgets/result_panels.dart';
import 'package:dps_calculator/features/intel/intel_screen.dart';
import 'package:dps_calculator/features/timeline/dps_timeline_view.dart';
import 'package:dps_calculator/features/timeline/timeline_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/app_driver.dart';

const _locale = String.fromEnvironment('SCREENSHOT_LOCALE', defaultValue: 'en');

/// How long each state stays on screen after its marker: enough for `adb exec-out screencap`.
const _hold = Duration(seconds: 5);

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  // The live test binding paints the test's name into the top left corner of the screen; an empty
  // name keeps it out of the screenshots.
  testWidgets('', (tester) async {
    final errors = FlutterErrorWatch.start(tester);
    final l10n = await launchApp(tester, locale: const Locale(_locale));
    final shots = _Screenshots(AppDriver(tester, l10n), errors);
    if (shots.app.hasTwoColumns) {
      await shots.tablet();
    } else {
      await shots.phone();
    }
  });
}

class _Screenshots {
  _Screenshots(this.app, this.errors);

  final AppDriver app;
  final FlutterErrorWatch errors;

  WidgetTester get tester => app.tester;
  AppLocalizations get l10n => app.l10n;

  Finder get _inputsColumn => find.byKey(const ValueKey('inputsColumn'));

  /// Waits for a still screen without errors, announces [name] in logcat and holds the screen.
  Future<void> _capture(String name, {bool showsCalculator = true}) async {
    await settle(tester);
    // The test binding draws a crosshair where it tapped; it fades out over the next frames.
    await pumpFor(tester, const Duration(milliseconds: 600));
    errors.check(name);
    if (showsCalculator) app.expectPanelsRevealed();
    // The root zone's print reaches logcat; the test's zone would only hand it to the test runner.
    Zone.root.print('SCREENSHOT:$name');
    await pumpFor(tester, _hold);
  }

  Future<void> _switchOnGlassCannonAndVigilance() async {
    await app.openModifiers();
    await app.switchOnModifier('glass', 'glass-cannon');
    await app.switchOnModifier('vigil', 'vigilance');
    await app.endModifierSearch();
    await _liftActiveModifiers();
  }

  /// Scrolls the Modifiers list up just far enough to show both active modifiers whole, but no
  /// further than the Active header reaching the search field. The list builds its rows lazily, so
  /// it scrolls that far first and then gives back what is left below Vigilance.
  Future<void> _liftActiveModifiers() async {
    final list = find.descendant(of: app.modifiersSheet, matching: find.byType(Scrollable)).first;
    final searchField = find.descendant(of: app.modifiersSheet, matching: find.byType(TextField));
    final position = tester.state<ScrollableState>(list).position;
    final start = position.pixels;
    final room = tester.getRect(find.text(l10n.active)).top - tester.getRect(searchField).bottom - Spacing.m;
    position.jumpTo(math.min(start + math.max(room, 0), position.maxScrollExtent));
    await settle(tester);
    final spare = tester.getRect(list).bottom - Spacing.xl - tester.getRect(app.modifierRow('vigilance')).bottom;
    if (spare > 0) position.jumpTo(math.max(position.pixels - spare, start));
    await settle(tester);
  }

  /// Striker's Battlegear builds its stacks hit by hit, so the chart shows the ramp up to
  /// sustained DPS as well as the reloads.
  Future<void> _showDpsOverTimeWithStriker() async {
    await app.openModifiers();
    await app.switchOnModifier('striker', 'strikers-gamble');
    await app.endModifierSearch();
    await app.closeModifiers();
    await app.expand(l10n.dpsOverTime);
    expect(find.byType(TimelineChart), findsOneWidget);
    await app.scrollToTop(find.byType(DpsTimelineView), margin: Spacing.xs);
    await _endBelowStackingCaption();
  }

  /// Where the panel is taller than the screen, ends the view at a line break near the stacking
  /// caption, as the iOS set does, instead of cutting through a line of text: just below the caption
  /// when it fits, or just above it when the screen edge would cut it.
  Future<void> _endBelowStackingCaption() async {
    final panel = find.byType(DpsTimelineView);
    final list = find.ancestor(of: panel, matching: find.byType(Scrollable)).first;
    final visibleBottom = tester.getRect(list).bottom;
    if (tester.getRect(panel).bottom <= visibleBottom) return;
    final striker = app.container.read(gameDataProvider).modifiers.definition(id: 'strikers-gamble');
    if (striker == null) fail("Striker's Battlegear is missing from the game data");
    final caption = tester.getRect(
      find.descendant(of: panel, matching: find.text(l10n.buildsUpFrom0StacksValue(striker.name))),
    );
    final shift = caption.bottom + Spacing.m <= visibleBottom
        ? visibleBottom - Spacing.m - caption.bottom
        : visibleBottom - caption.top;
    if (shift <= 0) return;
    final position = tester.state<ScrollableState>(list).position;
    position.jumpTo(math.max(position.pixels - shift, position.minScrollExtent));
    await settle(tester);
  }

  Future<void> _showBreakdown() async {
    await app.expand(l10n.whyThisNumber);
    await app.expand(l10n.allTargets);
    await app.scrollToTop(find.byType(DamageBreakdownPanel));
  }

  Future<void> _showSources() async {
    await app.openTab(l10n.intel);
    await _waitForAboutPanel();
    await app.scrollToTop(find.descendant(
      of: find.byType(IntelScreen),
      matching: find.text(l10n.formulaAndDataSources.toUpperCase()),
    ));
  }

  /// The About panel at the top of Intel grows once its logo is decoded and the app version is read,
  /// both after the screen has settled; scrolling before that leaves the sources header too low.
  Future<void> _waitForAboutPanel() async {
    final intel = find.byType(IntelScreen);
    final versionPrefix = l10n.versionValue('');
    await pumpUntilFound(
      tester,
      find.descendant(
        of: intel,
        matching: find.byWidgetPredicate((widget) => widget is Text && (widget.data ?? '').startsWith(versionPrefix)),
      ),
    );
    final logo = find.descendant(of: intel, matching: find.byType(Image)).first;
    final end = DateTime.now().add(const Duration(seconds: 10));
    while (tester.getSize(logo).height == 0) {
      if (DateTime.now().isAfter(end)) fail('The Intel logo was not shown within 10 s');
      await tester.pump(const Duration(milliseconds: 100));
    }
    await settle(tester);
  }

  /// The App Store set of the iOS app, in its file names.
  Future<void> phone() async {
    await _switchOnGlassCannonAndVigilance();
    await _capture('04-modifiers');

    await app.closeModifiers();
    await _capture('01-calculator');

    await _showBreakdown();
    await _capture('02-breakdown');

    await app.scrollToTop(find.text(InputGroup.weapon.title(l10n).toUpperCase()));
    await _capture('03-inputs');

    await app.scrollToTop(find.text(InputGroup.scenario.title(l10n).toUpperCase()), margin: Spacing.xs);
    await _capture('05-scenario');

    await _showSources();
    await _capture('06-sources', showsCalculator: false);

    await app.openTab(l10n.calculator);
    await _showDpsOverTimeWithStriker();
    await _capture('07-dps-over-time');
  }

  /// Results beside inputs, like the iOS set for the open iPhone Duo.
  Future<void> tablet() async {
    expect(_inputsColumn, findsOneWidget);
    await _switchOnGlassCannonAndVigilance();
    await _capture('02-modifiers');

    await app.closeModifiers();
    await _capture('01-calculator');

    await _showBreakdown();
    await _capture('03-breakdown');

    await _showDpsOverTimeWithStriker();
    await _capture('04-dps-over-time');

    await _showSources();
    await _capture('05-sources', showsCalculator: false);
  }
}
