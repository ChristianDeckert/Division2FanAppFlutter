import 'dart:developer' as developer;

import 'package:collection/collection.dart';
import 'package:damage_engine/damage_engine.dart';
import 'package:flutter/foundation.dart' show immutable;

import '../../builds/model/build.dart';

/// Swift's `CalculatorStore.Outcome`: the report, or why the inputs can't be evaluated.
@immutable
sealed class CalculatorOutcome {
  const CalculatorOutcome();
}

final class ReportOutcome extends CalculatorOutcome {
  const ReportOutcome(this.report);

  final DamageReport report;
}

final class InvalidOutcome extends CalculatorOutcome {
  const InvalidOutcome(this.issues);

  final List<InputIssue> issues;
}

/// What restoring the saved builds changed, shown once above the results.
@immutable
final class RestoreNotice {
  const RestoreNotice({
    this.stateWasReset = false,
    this.droppedModifierCount = 0,
    this.switchedOffModifiers = const [],
    this.unknownWeaponNames = const [],
  });

  final bool stateWasReset;
  final int droppedModifierCount;

  /// Saved modifiers that shared a gear slot with an earlier one.
  final List<String> switchedOffModifiers;

  /// Saved guns that are no longer in the gun list. Their values stay in the inputs.
  final List<String> unknownWeaponNames;

  /// Whether saved builds were cleaned up and need saving again.
  bool get changedSavedBuilds =>
      droppedModifierCount > 0 || switchedOffModifiers.isNotEmpty || unknownWeaponNames.isNotEmpty;

  @override
  bool operator ==(Object other) =>
      other is RestoreNotice &&
      other.stateWasReset == stateWasReset &&
      other.droppedModifierCount == droppedModifierCount &&
      const ListEquality<String>().equals(other.switchedOffModifiers, switchedOffModifiers) &&
      const ListEquality<String>().equals(other.unknownWeaponNames, unknownWeaponNames);

  @override
  int get hashCode => Object.hash(
        stateWasReset,
        droppedModifierCount,
        const ListEquality<String>().hash(switchedOffModifiers),
        const ListEquality<String>().hash(unknownWeaponNames),
      );
}

/// A modifier switched off because the one just chosen needs its gear slot.
@immutable
final class SlotReplacement {
  const SlotReplacement({required this.modifierName, required this.slot});

  final String modifierName;
  final GearSlot slot;

  @override
  bool operator ==(Object other) =>
      other is SlotReplacement && other.modifierName == modifierName && other.slot == slot;

  @override
  int get hashCode => Object.hash(modifierName, slot);
}

/// One build of the Compare sheet.
@immutable
final class BuildSummary {
  const BuildSummary({required this.slot, required this.name, required this.outcome});

  final BuildSlot slot;
  final String? name;
  final CalculatorOutcome outcome;

  BuildSlot get id => slot;

  DamageReport? get report => switch (outcome) {
        ReportOutcome(:final report) => report,
        InvalidOutcome() => null,
      };
}

/// Swift's `Result<DamageTimeline, TimelineError>`.
@immutable
sealed class TimelineOutcome {
  const TimelineOutcome();
}

final class TimelineSuccess extends TimelineOutcome {
  const TimelineSuccess(this.timeline);

  final DamageTimeline timeline;
}

final class TimelineFailure extends TimelineOutcome {
  const TimelineFailure(this.error);

  final TimelineError error;
}

/// Everything the calculator screens show. Changed only through `CalculatorStore`; the queries
/// here are Swift's read-only `CalculatorStore` members.
@immutable
final class CalculatorState {
  const CalculatorState({
    required this.catalog,
    required this.weapons,
    required this.input,
    required this.selections,
    required this.options,
    required this.selectedTarget,
    required this.builds,
    required this.selectedSlot,
    required this.outcome,
    required this.activeModifiers,
    required this.restoreNotice,
    required this.slotReplacements,
  });

  final ModifierCatalog catalog;
  final WeaponCatalog weapons;

  final DamageInput input;
  final List<ModifierSelection> selections;
  final ModelOptions options;
  final Target selectedTarget;

  /// Slots that hold a build. The selected slot may be empty: it then shows the example build
  /// and is only filled once something is changed.
  final Map<BuildSlot, Build> builds;
  final BuildSlot selectedSlot;

  final CalculatorOutcome outcome;

  /// The selections that apply to the current weapon class, resolved against the catalog.
  final List<ActiveModifier> activeModifiers;
  final RestoreNotice? restoreNotice;

  /// What the last modifier switch or variant change switched off, shown in the Modifiers sheet.
  final List<SlotReplacement> slotReplacements;

  DamageReport? get report => switch (outcome) {
        ReportOutcome(:final report) => report,
        InvalidOutcome() => null,
      };

  List<InputIssue> get issues => switch (outcome) {
        ReportOutcome() => const [],
        InvalidOutcome(:final issues) => issues,
      };

  /// Swift's `selection(for:)`.
  ModifierSelection? selectionFor(ModifierDefinition modifier) =>
      selections.firstWhereOrNull((selection) => selection.modifierID == modifier.id);

  bool isActive(ModifierDefinition modifier) => selectionFor(modifier) != null;

  bool isApplicable(ModifierDefinition modifier) => modifier.applies(to: input.weaponClass);

  /// Modifiers that switching `byActivating` on would switch off, because they share a gear slot.
  List<ModifierDefinition> modifiersReplaced({required ModifierDefinition byActivating}) => [
        for (final conflict in catalog.slotConflicts(
          of: byActivating,
          variant: byActivating.defaultVariant,
          selections: selections,
        ))
          conflict.definition,
      ];

  Build get currentBuild =>
      Build(name: builds[selectedSlot]?.name, input: input, selections: selections, options: options);

  /// Swift's `build(in:)`: the live inputs for the selected slot, the example build for an empty one.
  Build buildIn(BuildSlot slot) => slot == selectedSlot ? currentBuild : builds[slot] ?? Build.example;

  bool isEmpty(BuildSlot slot) => !builds.containsKey(slot);

  BuildSlot? get firstEmptySlot => BuildSlot.values.firstWhereOrNull(isEmpty);

  /// The selected build and every other slot that holds a build, in slot order.
  List<BuildSummary> buildSummaries() => [
        for (final slot in BuildSlot.values)
          if (slot == selectedSlot || !isEmpty(slot))
            if (buildIn(slot) case final build) BuildSummary(slot: slot, name: build.name, outcome: evaluate(build)),
      ];

  BuildsDocument get document =>
      BuildsDocument(builds: builds, selectedSlot: selectedSlot, selectedTarget: selectedTarget);

  /// Selections for another weapon class stay selected (switching back restores them) but are
  /// left out of the calculation.
  List<ActiveModifier> applicableModifiers({required Build of}) => List.unmodifiable(
        catalog.resolve(of.selections).active.where((modifier) => modifier.definition.applies(to: of.input.weaponClass)),
      );

  CalculatorOutcome evaluate(Build build) => _evaluate(build, applicableModifiers(of: build));

  static CalculatorOutcome _evaluate(Build build, List<ActiveModifier> modifiers) {
    try {
      return ReportOutcome(DamageEngine.evaluate(build.input, modifiers: modifiers, options: build.options));
    } on InvalidInputError catch (error) {
      return InvalidOutcome(error.issues);
    }
  }

  /// Relative change of the selected target's sustained DPS if `of` were switched on, including
  /// switching off what shares its gear slot (or, when already on, how much it currently
  /// contributes). `null` when the inputs are invalid or the modifier doesn't apply.
  double? dpsGain({required ModifierDefinition of}) {
    final modifier = of;
    final current = report;
    if (current == null || !isApplicable(modifier)) return null;
    final others = activeModifiers.where((active) => active.definition.id != modifier.id).toList();
    try {
      final DamageReport without;
      final DamageReport withIt;
      if (isActive(modifier)) {
        without = DamageEngine.evaluate(input, modifiers: others, options: options);
        withIt = current;
      } else {
        final variant = modifier.defaultVariant;
        final added = ActiveModifier(definition: modifier, variant: variant, stacks: modifier.initialStacks(variant));
        final replacedIDs = {for (final replaced in modifiersReplaced(byActivating: modifier)) replaced.id};
        final kept = others.where((active) => !replacedIDs.contains(active.definition.id));
        without = current;
        withIt = DamageEngine.evaluate(input, modifiers: [...kept, added], options: options);
      }
      final before = without[selectedTarget].sustainedDPS;
      if (!(before > 0)) return null;
      return withIt[selectedTarget].sustainedDPS / before - 1;
    } on InvalidInputError catch (error) {
      developer.log('DPS gain for ${modifier.id} failed: ${error.issues.length} input issues', name: 'calculator', level: 1000);
      return null;
    }
  }

  /// DPS over time for the current build on the selected target.
  TimelineOutcome timeline({required int seconds}) {
    try {
      return TimelineSuccess(
        DamageEngine.timeline(input, modifiers: activeModifiers, options: options, target: selectedTarget, seconds: seconds),
      );
    } on TimelineError catch (error) {
      developer.log('DPS over time failed: $error', name: 'calculator', level: 1000);
      return TimelineFailure(error);
    }
  }

  Weapon? get selectedWeapon {
    final name = input.weaponName;
    return name == null ? null : weapons.weapon(named: name, of: input.weaponClass);
  }

  /// Base stats of the picked gun that were changed by hand afterwards.
  List<InputField> get editedWeaponFields {
    final weapon = selectedWeapon;
    return weapon == null ? const [] : weapon.editedFields(input);
  }

  CalculatorState copyWith({
    DamageInput? input,
    List<ModifierSelection>? selections,
    ModelOptions? options,
    Target? selectedTarget,
    Map<BuildSlot, Build>? builds,
    BuildSlot? selectedSlot,
    CalculatorOutcome? outcome,
    List<ActiveModifier>? activeModifiers,
    RestoreNotice? Function()? restoreNotice,
    List<SlotReplacement>? slotReplacements,
  }) =>
      CalculatorState(
        catalog: catalog,
        weapons: weapons,
        input: input ?? this.input,
        selections: selections ?? this.selections,
        options: options ?? this.options,
        selectedTarget: selectedTarget ?? this.selectedTarget,
        builds: builds ?? this.builds,
        selectedSlot: selectedSlot ?? this.selectedSlot,
        outcome: outcome ?? this.outcome,
        activeModifiers: activeModifiers ?? this.activeModifiers,
        restoreNotice: restoreNotice == null ? this.restoreNotice : restoreNotice(),
        slotReplacements: slotReplacements ?? this.slotReplacements,
      );

  /// This state with `activeModifiers` and `outcome` worked out again for the current build.
  CalculatorState recomputed() {
    final build = currentBuild;
    final active = applicableModifiers(of: build);
    return copyWith(activeModifiers: active, outcome: _evaluate(build, active));
  }
}
