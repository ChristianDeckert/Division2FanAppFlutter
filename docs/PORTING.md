# Porting the iOS app

This Flutter app is the Android port of the SwiftUI app in the DPSCalc repo
(`/Volumes/Workspace/Workspace/DPSCalc`, GitHub `ChristianDeckert/Division2FanApp`). Behaviour, texts and
look follow the iOS app; the iOS code is the reference.

## Where things are

| Here | iOS reference |
|---|---|
| `packages/damage_engine` (pure Dart, same API and JSON as Swift) | `Packages/DamageEngine` |
| `lib/app` (bootstrap, app, shell, launch reveal, game data) | `DPSCalculator/App` |
| `lib/core/theme/hud_theme.dart` (`Hud` colours, `Spacing`, `HudText`) | `DesignSystem/Theme.swift`, `Typography.swift` |
| `lib/core/widgets/hud.dart` (`HudPanel`, `HudGlass`, `HudChip`, `HudBrackets`, `HudSectionHeader`, `SheetSectionHeader`, `ChamferedBorder`), `hud_app_bar.dart` | `DesignSystem/HUDSurface.swift`, `NavigationTitle.swift` |
| `lib/core/settings/settings.dart` (SharedPreferences, soundtrack/video switches) | `Persistence/AppSettings.swift` |
| `lib/features/<feature>/` | `Features/<Feature>/` |
| `lib/features/media/` (background video, audio) | `Media/` |
| `assets/data`, `assets/media`, `assets/fonts`, `assets/images` (copied by `tool/sync_data.sh`) | `Resources/` |

## Conventions

- Material comes from `package:material_ui/material_ui.dart` (Flutter 3.50), not `package:flutter/material.dart`.
- State: Riverpod 3 (`Notifier`/`NotifierProvider`, `Provider`); widgets are `ConsumerWidget`/`ConsumerStatefulWidget`.
  The game data is `gameDataProvider` (`GameData.modifiers`, `GameData.weapons`).
- Text on screen: `context.l10n.<id>` (`lib/core/l10n/l10n.dart`). The ids come from the iOS strings;
  `tool/l10n_ids.json` maps each English iOS text to its id. New Android-only strings go into
  `tool/l10n_android/<feature>.json` as `{"id": {"en": "…", "de": "…", "description": "…"}}`, then run
  `python3 -I tool/xcstrings_to_arb.py && flutter gen-l10n`. Every string needs German.
- Look: text and numbers always sit on a `HudPanel` (never directly on the video); orange is for accents,
  the hero number and selected chips (black text on orange); body text is white, secondary text white 78 %.
  Numbers use `HudText.value`/`smallValue` (tabular figures); long single words shrink to fit
  (`FittedBox(fit: BoxFit.scaleDown)`) rather than break. Large text sizes must stay usable.
- Sheets: `showModalBottomSheet(isScrollControlled: true, useSafeArea: true)` with a `SheetSectionHeader`
  list, the panel colour as background, and Cancel/Done-style actions in a top bar like the iOS sheets.
- Haptics like iOS's `.sensoryFeedback`: `HapticFeedback.selectionClick()` / `lightImpact()`.
- Accessibility: `Semantics` labels where the iOS code has accessibility labels; `MediaQuery.disableAnimationsOf`
  stands in for Reduce Motion, `MediaQuery.highContrastOf` for Increase Contrast.

## Rules (from the project owner)

- **No silent fallbacks.** Don't let `?? []`, an empty `catch`, or a default value turn a failure into a partial
  success. Log the failure (`dart:developer` `log(..., name: '<feature>', level: 1000)`) and either fail the
  operation or show it to the user.
- **Change every parallel path** when behaviour changes on one entry point.
- **Delete what you orphan.**
- **Comments** only for non-obvious edge cases, hidden constraints or workarounds; never restate the code.
- `flutter analyze` must be clean (the project's `analysis_options.yaml` is strict).
- Tests are written after the port and a code review, not during the port.
- Commits only when the project owner asks.

## Engine API (Dart names)

```dart
DamageEngine.evaluate(input, modifiers: activeModifiers, options: options) → DamageReport   // throws InvalidInputError(issues)
DamageEngine.timeline(input, modifiers:, options:, target:, seconds:) → DamageTimeline       // throws TimelineError
report[target] → TargetResult · report.breakdown(target) · effectiveMagazineSize · timeToEmptySeconds · critChanceIsCapped
ModifierCatalog: definition(id:) · source(id:) · resolve(selections) → (active, unknown) · slotConflicts(of:, variant:, selections:) · removingSlotConflicts(from:)
WeaponCatalog: weaponsOf(weaponClass) · weapon(named:, of:) · Weapon.editedFields(input)
DamageInput: input[InputField.rpm] · copyWithField(field, value) · copyWith(..., weaponName: () => null) · issues
InputField.allowedRange · mustBePositive · InputIssue(field, problem) with sealed problems (MustBePositiveProblem, OutOfRangeProblem(range), NotANumberProblem)
ModifierDefinition: variant(id:) · initialStacks(variant) · applies(to:) · combines(other) · defaultVariant · primaryBucket
WeaponClass.profile (rpm, magazineSize, reloadSeconds, builtInHeadshotDamage, secondCore)
OverdriveEvent.bonuses / critChanceCap · ModelOptions(overdrive:, totalWeaponDamageIsSeparateMultiplier:)
```
Nested Swift types are flattened (`DamageTimeline.Point` → `DamageTimelinePoint`, `ModifierDefinition.Kind` →
`ModifierDefinitionKind`, …). Every saved/linked type has `fromJson`/`toJson` with the Swift keys.

## App logic API (`lib/features/calculator/state/calculator_store.dart`)

`calculatorStoreProvider` (`NotifierProvider<CalculatorStore, CalculatorState>`): read with
`ref.watch(calculatorStoreProvider)`, change via `ref.read(calculatorStoreProvider.notifier)`.

- State: `catalog`, `weapons`, `input`, `selections`, `options`, `selectedTarget`, `builds`, `selectedSlot`,
  `outcome` (sealed `ReportOutcome(report)` / `InvalidOutcome(issues)`), `activeModifiers`, `restoreNotice?`,
  `slotReplacements`; queries `report?`, `issues`, `currentBuild`, `document`, `firstEmptySlot`,
  `selectionFor(m)`, `isActive(m)`, `isApplicable(m)`, `modifiersReplaced(byActivating: m)`, `buildIn(slot)`,
  `isEmpty(slot)`, `buildSummaries()`, `applicableModifiers(of: build)`, `evaluate(build)`, `dpsGain(of: m)`,
  `timeline(seconds: n)` → `TimelineSuccess(timeline)` / `TimelineFailure(error)`, `selectedWeapon?`,
  `editedWeaponFields`.
- Notifier: `setActive(bool, m)`, `setVariant(variantID, m)`, `setStacks(int, m)`, `clearModifiers()`,
  `dismissSlotReplacements()`, `setInputField(field, value)` (skip the call when the value is unchanged — every
  setter counts as a change and fills an empty slot, like iOS), `setOptions(options)`, `setSelectedTarget(t)`,
  `applyPreset(weaponClass)`, `applyWeapon(weapon)`, `clearWeapon()`, `applyScannedValues(Map<InputField, double>)`,
  `reset()`, `selectBuild(slot)`, `rename(slot, to: name)`, `duplicate(source, into: slot)`, `resetBuild(slot)`,
  `importBuild(build, into: slot)`, `dismissRestoreNotice()`, `saveNow()`.
- Model (`lib/features/builds/model/build.dart`): `BuildSlot` (a–d, raw 'A'–'D'), `Build` (name, input, selections,
  options, `example`, `normalizedName`, `cleaned`, `fromJson`/`toJson(nonConformingFloats:)`), `BuildsDocument`.
- Formatting (`lib/core/util/number_format.dart`, pass `context.l10n.localeName`): `double.damageText(locale)`,
  `multiplierText`, `percentChangeText`, `roundsText`, `secondsText`, `reloadText`, `compactDamageText`,
  `formatDecimal(...)`. Parsing: `NumericParsing.parse(text, locale)`, `NumericParsing.editingText(value, locale)`.
  Lists: `[...].andList(l10n)` (`lib/core/util/list_format.dart`). JSON helpers with Swift `Decodable` semantics:
  `package:damage_engine/json_decoding.dart` (`JsonObject`, `decodeInt/String/Object/List`, `decodeJsonText`).
- Shared helpers in `lib/core/util`: `context.usesAccessibilityTextSize` (`text_scale.dart`, the one threshold for
  stacking side-by-side content), `successHaptic()` (`haptics.dart`, iOS `.success`: reset, import, scan apply),
  `openAppSettings()` and `deviceHasCamera()` (`platform_channel.dart`, the app's own Android channel in
  `MainActivity.kt`). Sheets: `lib/core/widgets/sheet.dart`
  (`SheetBar` with `SheetBarAction`, `SheetSection`, `SheetRow`, `sheetFootnote`, `SheetWarning`) — every sheet uses
  this one top bar. Ink: `HudPanel` carries a transparent
  `Material`, so `InkWell`s inside a panel need no wrapper of their own.
- Display names (`lib/features/calculator/display_names.dart`, `lib/features/builds/build_display_names.dart`), each
  taking `l10n`: `InputField.title/hint/unit/valueText/sliderRange/allowsDecimals`, `InputGroup` (weapon, crit, bonus,
  scenario; `.fields`, `.title`, `displayOrder`), `InputIssueProblem.message`, `Target.title/chipTitle/chipSubtitle`,
  `Layer.title`, `WeaponClass.title/builtInHint`, `Bucket.badge/title`, `OverdriveEvent.title/summary`,
  `ModifierDefinitionKind.title`, `GearSlot.limit`, `SlotReplacement.message`, `WeaponRarity.badgeTitle`,
  `BreakdownStepKind.title`, `RestoreNotice.messages`, `TimelineError.message`, `DamageTimeline.summary/stacksFullText`,
  `BuildSlot.title/titleFor(name, l10n)`.

## Cross-feature entry points (each owned by one feature)

| Entry point | File | Owner |
|---|---|---|
| `showModifiersSheet(context)` | `lib/features/modifiers/modifiers_sheet.dart` | modifiers |
| `DpsTimelineView()` (the whole collapsible "DPS over time" panel) | `lib/features/timeline/dps_timeline_view.dart` | modifiers + timeline |
| `BuildBar()` (slot chips A–D, compare, build menu) | `lib/features/builds/build_bar.dart` | builds |
| `showBuildImportSheet(context, {link})` | `lib/features/builds/import/build_import_sheet.dart` | builds |
| `ScanStatsButton()` (the chip in the Weapon group) | `lib/features/scan/scan_stats_button.dart` | scan |
| `DisclosureHeader(title:, isExpanded:, onChanged:)` | `lib/core/widgets/disclosure_header.dart` | shared |
