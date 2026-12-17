import 'package:dps_calculator/app/launch_reveal.dart';
import 'package:dps_calculator/core/l10n/l10n.dart';
import 'package:dps_calculator/core/theme/hud_theme.dart';
import 'package:dps_calculator/core/widgets/disclosure_header.dart';
import 'package:dps_calculator/features/calculator/calculator_columns.dart';
import 'package:dps_calculator/main.dart' as app;
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _skipsLaunchReveal = bool.fromEnvironment('SKIP_LAUNCH_REVEAL');

/// Starts the real app through `main()` in [locale] at [textScale]. The preferences start empty, so
/// every run begins with the example build and the builds saved on the device stay untouched.
Future<AppLocalizations> launchApp(WidgetTester tester, {required Locale locale, double textScale = 1}) async {
  expect(_skipsLaunchReveal, isTrue, reason: 'Run with --dart-define=SKIP_LAUNCH_REVEAL=true');
  SharedPreferences.setMockInitialValues({});
  final dispatcher = tester.platformDispatcher
    ..localesTestValue = [locale]
    ..localeTestValue = locale
    ..textScaleFactorTestValue = textScale;
  addTearDown(dispatcher.clearAllTestValues);
  // Integration tests talk to the real keyboard by default; the mock keeps it off the screen.
  tester.binding.testTextInput.register();
  addTearDown(tester.binding.testTextInput.unregister);
  await app.main();
  await pumpUntilFound(tester, find.byKey(const ValueKey('resultsColumn')));
  await settle(tester);
  return lookupAppLocalizations(locale);
}

/// Pumps until nothing animates. Fails after [timeout] instead of hanging on an endless animation.
Future<void> settle(WidgetTester tester, {Duration timeout = const Duration(seconds: 30)}) =>
    tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, timeout);

/// Pumps frames for [duration], for screens that never settle (a spinner) or must stay on screen.
Future<void> pumpFor(WidgetTester tester, Duration duration) async {
  final end = DateTime.now().add(duration);
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> pumpUntilFound(WidgetTester tester, Finder finder, {Duration timeout = const Duration(seconds: 30)}) async {
  final end = DateTime.now().add(timeout);
  while (finder.evaluate().isEmpty) {
    if (DateTime.now().isAfter(end)) fail('Timed out after ${timeout.inSeconds} s waiting for $finder');
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Collects every error the framework reports, layout overflows included, so a step can fail with
/// all of them instead of only the first one `takeException` holds.
class FlutterErrorWatch {
  FlutterErrorWatch._(this._tester, this._previous);

  factory FlutterErrorWatch.start(WidgetTester tester) {
    final watch = FlutterErrorWatch._(tester, FlutterError.onError);
    FlutterError.onError = watch._record;
    addTearDown(watch._stop);
    return watch;
  }

  final WidgetTester _tester;
  final FlutterExceptionHandler? _previous;
  final _errors = <FlutterErrorDetails>[];

  void _record(FlutterErrorDetails details) {
    _errors.add(details);
    _previous?.call(details);
  }

  void _stop() {
    if (FlutterError.onError == _record) FlutterError.onError = _previous;
  }

  /// Fails [step] when Flutter reported an error since the last check.
  void check(String step) {
    final pending = _tester.takeException();
    if (_errors.isEmpty && pending == null) return;
    final report = _errors.isEmpty ? '$pending' : [for (final error in _errors) error.toString()].join('\n\n');
    final count = _errors.isEmpty ? 1 : _errors.length;
    _errors.clear();
    // The test binding expects its own handler back before a failure is thrown.
    _stop();
    fail('$step: Flutter reported $count error(s):\n$report');
  }
}

/// Finders and actions on the app's screens, shared by the screen tour and the screenshot run.
class AppDriver {
  AppDriver(this.tester, this.l10n);

  final WidgetTester tester;
  final AppLocalizations l10n;

  /// The app's providers, reachable from every tab.
  ProviderContainer get container => ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));

  /// Results beside inputs, as the calculator lays itself out on this window.
  bool get hasTwoColumns {
    final view = tester.view;
    final window = view.physicalSize / view.devicePixelRatio;
    return CalculatorColumns.resolve(window: window, geometry: PaneGeometry(width: window.width)) != null;
  }

  Finder get resultsColumn => find.byKey(const ValueKey('resultsColumn'));

  Finder get modifiersButton => find.byKey(const ValueKey('openModifiers'));

  Finder get modifiersSheet => find.byType(DraggableScrollableSheet);

  Finder get bottomSheet => find.byType(BottomSheet);

  Finder disclosureHeader(String title) =>
      find.byWidgetPredicate((widget) => widget is DisclosureHeader && widget.title == title);

  Finder modifierRow(String id) => find.byKey(ValueKey(id));

  Finder sheetButton(String label) =>
      find.descendant(of: bottomSheet, matching: find.widgetWithText(TextButton, label));

  Finder tab(String label) =>
      find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

  Future<void> scrollIntoView(Finder finder) async {
    await tester.ensureVisible(finder);
    await settle(tester);
  }

  /// Taps a tab without settling first: the Map tab can still show its endless loading spinner,
  /// whose ticker stops only once another tab is active.
  Future<void> openTab(String label) async {
    await tester.tap(tab(label));
    await settle(tester);
  }

  Future<void> tapOn(Finder finder) async {
    await scrollIntoView(finder);
    await tester.tap(finder);
    await settle(tester);
  }

  /// Scrolls the nearest scroll view so the top of [finder] sits [margin] below its top edge, or as
  /// close as the content allows.
  Future<void> scrollToTop(Finder finder, {double margin = Spacing.m}) async {
    final element = tester.element(finder);
    final renderObject = element.renderObject;
    if (renderObject == null) fail('$finder has no render object to scroll to');
    final position = Scrollable.of(element).position;
    final offset = RenderAbstractViewport.of(renderObject).getOffsetToReveal(renderObject, 0).offset - margin;
    position.jumpTo(offset.clamp(position.minScrollExtent, position.maxScrollExtent));
    await settle(tester);
  }

  /// Every calculator panel that fades in at launch is fully shown.
  void expectPanelsRevealed() {
    final panels = find.byType(RevealOnLaunch).evaluate().toList();
    expect(panels, isNotEmpty);
    for (final panel in panels) {
      final fade = find.descendant(
        of: find.byElementPredicate((element) => identical(element, panel)),
        matching: find.byType(FadeTransition),
      );
      expect(tester.widget<FadeTransition>(fade.first).opacity.value, 1, reason: 'a panel is still fading in');
    }
  }

  Future<void> expand(String title) async {
    final header = disclosureHeader(title);
    if (!tester.widget<DisclosureHeader>(header).isExpanded) await tapOn(header);
    expect(tester.widget<DisclosureHeader>(header).isExpanded, isTrue, reason: '"$title" should be open');
  }

  Future<void> openModifiers() async {
    await tapOn(modifiersButton);
    expect(modifiersSheet, findsOneWidget);
  }

  Future<void> searchModifiers(String query) async {
    await tester.enterText(find.descendant(of: modifiersSheet, matching: find.byType(TextField)), query);
    await settle(tester);
  }

  /// Searches for [query] and switches the modifier [id] on.
  Future<void> switchOnModifier(String query, String id) async {
    await searchModifiers(query);
    final toggle = find.descendant(of: modifierRow(id), matching: find.byType(Switch));
    expect(toggle, findsOneWidget, reason: 'searching "$query" should show $id');
    if (!tester.widget<Switch>(toggle).value) await tapOn(toggle);
    expect(tester.widget<Switch>(toggle).value, isTrue, reason: '$id should be on');
  }

  /// Scrolls the open sheet's list, which builds its rows lazily, until [finder] is built.
  Future<void> scrollSheetTo(Finder finder) async {
    final list = find.descendant(of: bottomSheet, matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(finder, 120, scrollable: list);
    await settle(tester);
  }

  /// Empties the search and lets go of the field, as tapping outside it would.
  Future<void> endModifierSearch() async {
    await searchModifiers('');
    FocusManager.instance.primaryFocus?.unfocus();
    await settle(tester);
  }

  Future<void> closeModifiers() async {
    await tapOn(sheetButton(l10n.done));
    expect(modifiersSheet, findsNothing);
  }
}
