// Walks through every screen of the real app on a device and fails on any error Flutter reports,
// layout overflows included.
//
//   flutter test integration_test/screen_tour_test.dart -d <serial> --dart-define=SKIP_LAUNCH_REVEAL=true
//
// Optional: --dart-define=TOUR_LOCALE=de (default en), --dart-define=TOUR_TEXT_SCALE=2.0 (default 1).
import 'package:damage_engine/damage_engine.dart';
import 'package:dps_calculator/app/game_data.dart';
import 'package:dps_calculator/core/l10n/l10n.dart';
import 'package:dps_calculator/core/util/text_scale.dart';
import 'package:dps_calculator/core/widgets/hud.dart';
import 'package:dps_calculator/features/calculator/display_names.dart';
import 'package:dps_calculator/features/calculator/state/calculator_store.dart';
import 'package:dps_calculator/features/calculator/widgets/gun_picker.dart';
import 'package:dps_calculator/features/calculator/widgets/hero_readout.dart';
import 'package:dps_calculator/features/calculator/widgets/keyboard_accessory.dart';
import 'package:dps_calculator/features/calculator/widgets/result_panels.dart';
import 'package:dps_calculator/features/calculator/widgets/stat_input_row.dart';
import 'package:dps_calculator/features/calculator/widgets/weapon_class_picker.dart';
import 'package:dps_calculator/features/intel/intel_screen.dart';
import 'package:dps_calculator/features/map/map_screen.dart';
import 'package:dps_calculator/features/timeline/timeline_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'support/app_driver.dart';

const _locale = String.fromEnvironment('TOUR_LOCALE', defaultValue: 'en');
const _textScale = String.fromEnvironment('TOUR_TEXT_SCALE', defaultValue: '1');

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Screen tour ($_locale, text scale $_textScale)', (tester) async {
    final errors = FlutterErrorWatch.start(tester);
    final l10n = await launchApp(tester, locale: const Locale(_locale), textScale: double.parse(_textScale));
    final tour = _Tour(AppDriver(tester, l10n), errors);
    await tour.calculator();
    await tour.modifiers();
    await tour.buildBar();
    await tour.scanSheet();
    await tour.gunPicker();
    await tour.mapTab();
    await tour.intelTab();
  });
}

class _Tour {
  _Tour(this.app, this.errors);

  final AppDriver app;
  final FlutterErrorWatch errors;

  WidgetTester get tester => app.tester;
  AppLocalizations get l10n => app.l10n;

  /// Runs [body], lets the screen settle and fails on any error reported meanwhile. Screens with an
  /// endless animation pass `settles: false`.
  Future<void> _step(String name, Future<void> Function() body, {bool settles = true}) async {
    debugPrint('Screen tour: $name');
    await body();
    if (settles) await settle(tester);
    errors.check(name);
  }

  Finder _targetChip(Target target) => find.byWidgetPredicate(
        (widget) =>
            widget is HudChip &&
            widget.title == target.chipTitle(l10n) &&
            widget.subtitle == target.chipSubtitle(l10n),
      );

  Finder _timelineChip(int seconds) =>
      find.byWidgetPredicate((widget) => widget is HudChip && widget.title == l10n.valueS(seconds));

  Finder _inputRow(InputField field) =>
      find.byWidgetPredicate((widget) => widget is StatInputRow && widget.field == field);

  Finder _inside(Type parent, Finder finder) => find.descendant(of: find.byType(parent), matching: finder);

  Future<void> calculator() async {
    await _step('calculator: launch', () async {
      app.expectPanelsRevealed();
      expect(app.resultsColumn, findsOneWidget);
      expect(find.byKey(const ValueKey('inputsColumn')), app.hasTwoColumns ? findsOneWidget : findsNothing);
      final textScale = double.parse(_textScale);
      expect(tester.element(app.resultsColumn).usesAccessibilityTextSize, textScale >= 1.5);
    });

    await _step('calculator: hero', () async {
      for (final title in [l10n.sustainedDps, l10n.burstDps, l10n.averageHit]) {
        expect(_inside(HeroReadout, find.text(title.toUpperCase())), findsOneWidget);
      }
      expect(_inside(HeroReadout, find.text(Target.mixed.title(l10n))), findsOneWidget);
    });

    await _step('calculator: targets', () async {
      for (final target in [...Target.values.where((target) => target != Target.mixed), Target.mixed]) {
        await app.tapOn(_targetChip(target));
        expect(tester.widget<HudChip>(_targetChip(target)).isSelected, isTrue);
        expect(_inside(HeroReadout, find.text(target.title(l10n))), findsOneWidget);
      }
    });

    await _step('calculator: damage per hit', () async {
      await app.scrollIntoView(find.text(l10n.damagePerHit.toUpperCase()));
      for (final title in [l10n.body, l10n.critBody, l10n.head, l10n.critHead, l10n.timeToEmpty]) {
        expect(_inside(ShotBreakdownPanel, find.text(title)), findsOneWidget);
      }
    });

    await _step('calculator: why this number', () async {
      await app.expand(l10n.whyThisNumber);
      expect(_inside(DamageBreakdownPanel, find.text(BreakdownStepKind.weaponDamage.title(l10n))), findsOneWidget);
      expect(_inside(DamageBreakdownPanel, find.text(l10n.averageHit)), findsOneWidget);
    });

    await _step('calculator: DPS over time', () async {
      await app.expand(l10n.dpsOverTime);
      for (final seconds in [60, 15, 30]) {
        await app.tapOn(_timelineChip(seconds));
        expect(tester.widget<HudChip>(_timelineChip(seconds)).isSelected, isTrue);
        expect(find.text(l10n.damageInValueS(seconds)), findsOneWidget);
      }
      expect(find.byType(TimelineChart), findsOneWidget);
    });

    await _step('calculator: all targets', () async {
      await app.expand(l10n.allTargets);
      for (final target in Target.values) {
        expect(_inside(TargetMatrixPanel, find.text(target.title(l10n))), findsOneWidget);
      }
      await app.tapOn(_inside(TargetMatrixPanel, find.text(Target.healthOutOfCover.title(l10n))));
      expect(tester.widget<HudChip>(_targetChip(Target.healthOutOfCover)).isSelected, isTrue);
      await app.tapOn(_inside(TargetMatrixPanel, find.text(Target.mixed.title(l10n))));
      expect(tester.widget<HudChip>(_targetChip(Target.mixed)).isSelected, isTrue);
    });

    await _step('calculator: input groups', () async {
      for (final group in InputGroup.values) {
        await app.scrollIntoView(find.text(group.title(l10n).toUpperCase()));
        for (final field in group.fields) {
          await app.scrollIntoView(_inputRow(field));
          expect(find.descendant(of: _inputRow(field), matching: find.text(field.title(l10n))), findsOneWidget);
        }
      }
    });

    await _step('calculator: weapon class menu', () async {
      final current = app.container.read(calculatorStoreProvider).input.weaponClass;
      await app.tapOn(_inside(WeaponClassPicker, find.byType(InkWell)));
      expect(find.byType(MenuItemButton), findsNWidgets(WeaponClass.values.length));
      await app.tapOn(find.widgetWithText(MenuItemButton, current.title(l10n)));
      expect(find.byType(MenuItemButton), findsNothing);
      expect(app.container.read(calculatorStoreProvider).input.weaponClass, current);
    });

    await _step('calculator: an invalid input and back', () async {
      final field = find.descendant(of: _inputRow(InputField.weaponDamage), matching: find.byType(TextField));
      await app.scrollIntoView(field);
      final original = tester.widget<TextField>(field).controller?.text;
      if (original == null) fail('The weapon damage field has no controller');
      await tester.enterText(field, '0');
      await settle(tester);
      expect(find.byType(KeyboardAccessoryBar), findsOneWidget);
      expect(find.text(InputIssueProblem.mustBePositive.message(l10n)), findsOneWidget);
      expect(_inside(HeroReadout, find.text(l10n.checkYourInputs)), findsOneWidget);
      await tester.enterText(field, original);
      await app.tapOn(_inside(KeyboardAccessoryBar, find.text(l10n.done)));
      expect(find.byType(KeyboardAccessoryBar), findsNothing);
      expect(_inside(HeroReadout, find.text(l10n.checkYourInputs)), findsNothing);
    });
  }

  Future<void> modifiers() async {
    await _step('modifiers: open', () async {
      await app.scrollIntoView(find.bySemanticsIdentifier('buildChip-A'));
      await app.openModifiers();
      expect(find.text(l10n.model), findsOneWidget);
    });

    await _step('modifiers: search "glass"', () async {
      await app.searchModifiers('glass');
      expect(app.modifierRow('glass-cannon'), findsOneWidget);
      expect(find.text(l10n.model), findsNothing);
    });

    await _step('modifiers: Glass Cannon', () => app.switchOnModifier('glass', 'glass-cannon'));

    await _step('modifiers: Vigilance', () => app.switchOnModifier('vigil', 'vigilance'));

    await _step('modifiers: active list', () async {
      await app.endModifierSearch();
      expect(find.text(l10n.model), findsOneWidget);
      for (final finder in [find.text(l10n.active), app.modifierRow('glass-cannon'), app.modifierRow('vigilance')]) {
        await app.scrollSheetTo(finder);
        expect(finder, findsOneWidget);
      }
    });

    await _step('modifiers: close', () async {
      await app.closeModifiers();
      expect(find.descendant(of: app.modifiersButton, matching: find.text('2')), findsOneWidget);
    });
  }

  Future<void> buildBar() async {
    await _step('build bar: switch builds', () async {
      await app.tapOn(find.bySemanticsIdentifier('buildChip-B'));
      expect(find.text(l10n.exampleValuesChangeAnyOfThemTo('B')), findsOneWidget);
      await app.tapOn(find.bySemanticsIdentifier('buildChip-A'));
      expect(find.descendant(of: app.modifiersButton, matching: find.text('2')), findsOneWidget);
    });

    await _step('build bar: menu', () async {
      await app.tapOn(find.bySemanticsIdentifier('buildActions'));
      for (final item in [l10n.rename, l10n.duplicateTo, l10n.shareBuild, l10n.resetBuild]) {
        expect(find.text(item), findsOneWidget);
      }
      expect(find.bySemanticsIdentifier('importBuild'), findsOneWidget);
      await app.tapOn(find.bySemanticsIdentifier('buildActions'));
      expect(find.text(l10n.rename), findsNothing);
    });

    await _step('build bar: compare sheet', () async {
      await app.tapOn(find.bySemanticsIdentifier('compareBuilds'));
      expect(find.bySemanticsIdentifier('compareRow-A'), findsOneWidget);
      await app.scrollSheetTo(find.text(l10n.tapABuildToSwitchToIt));
      await app.tapOn(app.sheetButton(l10n.done));
      expect(find.bySemanticsIdentifier('compareRow-A'), findsNothing);
    });

    await _step('build bar: import an invalid link', () async {
      await app.tapOn(find.bySemanticsIdentifier('buildActions'));
      await app.tapOn(find.bySemanticsIdentifier('importBuild'));
      final link = find.bySemanticsIdentifier('importLink');
      expect(link, findsOneWidget);
      await tester.enterText(link, 'https://example.com/not-a-build');
      await settle(tester);
      expect(find.bySemanticsIdentifier('importError'), findsOneWidget);
      final confirm = find.descendant(of: find.bySemanticsIdentifier('confirmImport'), matching: find.byType(TextButton));
      expect(tester.widget<TextButton>(confirm).onPressed, isNull, reason: 'nothing to import');
      await app.tapOn(find.bySemanticsIdentifier('cancelImport'));
      expect(link, findsNothing);
    });
  }

  Future<void> scanSheet() async {
    await _step('scan sheet: open and cancel', () async {
      await app.tapOn(find.bySemanticsIdentifier('scanStats'));
      expect(find.text(l10n.weaponStatsPage), findsOneWidget);
      expect(find.bySemanticsIdentifier('scanChoosePhoto'), findsOneWidget);
      await app.tapOn(find.bySemanticsIdentifier('cancelScan'));
      expect(find.bySemanticsIdentifier('scanChoosePhoto'), findsNothing);
    });
  }

  Future<void> gunPicker() async {
    final gunRow = find.byType(GunPickerRow);
    final sheet = find.byType(GunPickerSheet);

    await _step('gun picker: search', () async {
      await app.tapOn(find.descendant(of: gunRow, matching: find.byType(InkWell)));
      expect(sheet, findsOneWidget);
      await tester.enterText(find.descendant(of: sheet, matching: find.byType(TextField)), 'Eagle');
      await settle(tester);
      expect(find.descendant(of: sheet, matching: find.text('Eagle Bearer')), findsOneWidget);
    });

    await _step('gun picker: pick a gun', () async {
      await app.tapOn(find.descendant(of: sheet, matching: find.text('Eagle Bearer')));
      expect(sheet, findsNothing);
      expect(find.descendant(of: gunRow, matching: find.text('Eagle Bearer')), findsOneWidget);
    });

    await _step('gun picker: clear', () async {
      await app.tapOn(find.descendant(of: gunRow, matching: find.byType(InkWell)));
      await app.tapOn(app.sheetButton(l10n.clear));
      await app.tapOn(app.sheetButton(l10n.done));
      expect(sheet, findsNothing);
      expect(find.descendant(of: gunRow, matching: find.text(l10n.choose)), findsOneWidget);
    });
  }

  /// The map is a web page: loading, shown or failed are all fine, as long as nothing throws.
  Future<void> mapTab() async {
    await _step('map tab', settles: false, () async {
      await tester.tap(app.tab(l10n.map));
      await pumpFor(tester, const Duration(seconds: 8));
      expect(find.text(l10n.mapOfWashingtonDc.toUpperCase()), findsOneWidget);
      final map = find.ancestor(of: find.byType(WebViewWidget), matching: find.byType(Opacity));
      final isShown = tester.widget<Opacity>(map.first).opacity == 1;
      final isLoading = _inside(MapScreen, find.text(l10n.loadingMap)).evaluate().isNotEmpty;
      final hasFailed = _inside(MapScreen, find.text(l10n.mapUnavailable)).evaluate().isNotEmpty;
      debugPrint('Screen tour: map shown $isShown, loading $isLoading, failed $hasFailed');
      expect([isShown, isLoading, hasFailed].where((state) => state), hasLength(1));
    });
  }

  Future<void> intelTab() async {
    await _step('intel: sources', () async {
      await app.openTab(l10n.intel);
      expect(find.text(l10n.intel.toUpperCase()), findsOneWidget);
      final container = app.container;
      for (final source in container.read(gameDataProvider).modifiers.sources) {
        final title = _inside(IntelScreen, find.text(source.title));
        await app.scrollIntoView(title);
        expect(title, findsOneWidget);
      }
      await app.scrollIntoView(find.text(l10n.links.toUpperCase()));
    });

    await _step('intel: switches', () async {
      for (final title in [l10n.soundtrack, l10n.backgroundVideo]) {
        final tile = find.widgetWithText(SwitchListTile, title);
        await app.scrollIntoView(tile);
        for (final expected in [false, true]) {
          await app.tapOn(tile);
          expect(tester.widget<SwitchListTile>(tile).value, expected, reason: title);
        }
      }
    });

    await _step('back to the calculator', () async {
      await app.openTab(l10n.calculator);
      app.expectPanelsRevealed();
      expect(find.descendant(of: app.modifiersButton, matching: find.text('2')), findsOneWidget);
    });
  }
}
