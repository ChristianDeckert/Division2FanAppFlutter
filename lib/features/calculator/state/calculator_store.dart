import 'dart:async';
import 'dart:developer' as developer;
import 'dart:math' as math;

import 'package:damage_engine/damage_engine.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/game_data.dart';
import '../../builds/model/build.dart';
import 'calculator_state.dart';
import 'calculator_state_store.dart';

export 'calculator_state.dart';

final calculatorStoreProvider = NotifierProvider<CalculatorStore, CalculatorState>(CalculatorStore.new);

/// The calculator's builds and inputs. Every change is evaluated at once and saved 500 ms after
/// the last one; `saveNow()` saves at once, e.g. when the app goes to the background.
class CalculatorStore extends Notifier<CalculatorState> {
  static const _saveDelay = Duration(milliseconds: 500);

  late CalculatorStateStore _stateStore;
  Timer? _saveTimer;

  @override
  CalculatorState build() {
    final gameData = ref.watch(gameDataProvider);
    _stateStore = ref.watch(calculatorStateStoreProvider);
    ref.onDispose(() => _saveTimer?.cancel());

    final restored = _restore(_stateStore, catalog: gameData.modifiers, weapons: gameData.weapons);
    final document = restored.document;
    final current = document.builds[document.selectedSlot] ?? Build.example;
    final initial = CalculatorState(
      catalog: gameData.modifiers,
      weapons: gameData.weapons,
      input: current.input,
      selections: current.selections,
      options: current.options,
      selectedTarget: document.selectedTarget,
      builds: document.builds,
      selectedSlot: document.selectedSlot,
      outcome: const InvalidOutcome([]),
      activeModifiers: const [],
      restoreNotice: restored.notice,
      slotReplacements: const [],
    ).recomputed();
    // Save what was cleaned up so the notice does not come back on every launch.
    if (restored.notice?.changedSavedBuilds == true) {
      unawaited(_save(initial.document));
    }
    return initial;
  }

  void setActive(bool isActive, ModifierDefinition modifier) {
    if (isActive) {
      if (state.selectionFor(modifier) != null) return;
      final variant = modifier.defaultVariant;
      _select(
        ModifierSelection(modifierID: modifier.id, variantID: variant.id, stacks: modifier.initialStacks(variant)),
        of: modifier,
        variant: variant,
      );
    } else {
      _buildChanged(
        state.copyWith(selections: [
          for (final selection in state.selections)
            if (selection.modifierID != modifier.id) selection,
        ]),
      );
    }
  }

  void setVariant(String variantID, ModifierDefinition modifier) {
    final selection = state.selectionFor(modifier);
    final variant = modifier.variant(id: variantID);
    if (selection == null || variant == null) return;
    final previousMaximum = modifier.variant(id: selection.variantID)?.maxStacks ?? variant.maxStacks;
    // A maxed-out 4-piece should become a maxed-out "+ chest", or the upgrade adds nothing.
    final wasAtMaximum = selection.stacks >= previousMaximum;
    _select(
      selection.copyWith(
        variantID: variantID,
        stacks: wasAtMaximum ? variant.maxStacks : math.min(selection.stacks, variant.maxStacks),
      ),
      of: modifier,
      variant: variant,
    );
  }

  void dismissSlotReplacements() {
    state = state.copyWith(slotReplacements: const []);
  }

  /// Adds or updates `selection` and switches off every modifier that shares a slot with it.
  void _select(ModifierSelection selection, {required ModifierDefinition of, required ModifierVariant variant}) {
    final modifier = of;
    final conflicts = state.catalog.slotConflicts(of: modifier, variant: variant, selections: state.selections);
    final replacedIDs = {for (final conflict in conflicts) conflict.selection.modifierID};
    final updated = [
      for (final existing in state.selections)
        if (!replacedIDs.contains(existing.modifierID)) existing,
    ];
    final index = updated.indexWhere((existing) => existing.modifierID == modifier.id);
    if (index >= 0) {
      updated[index] = selection;
    } else {
      updated.add(selection);
    }
    _buildChanged(
      state.copyWith(
        selections: List.unmodifiable(updated),
        slotReplacements: [
          for (final conflict in conflicts) SlotReplacement(modifierName: conflict.definition.name, slot: conflict.slot),
        ],
      ),
    );
  }

  void setStacks(int stacks, ModifierDefinition modifier) {
    final index = state.selections.indexWhere((selection) => selection.modifierID == modifier.id);
    if (index < 0) return;
    final updated = [...state.selections];
    updated[index] = updated[index].copyWith(stacks: stacks);
    _buildChanged(state.copyWith(selections: List.unmodifiable(updated)));
  }

  void clearModifiers() {
    _buildChanged(state.copyWith(selections: const [], slotReplacements: const []));
  }

  /// Swift's `input[field] = value`.
  void setInputField(InputField field, double value) {
    _buildChanged(state.copyWith(input: state.input.copyWithField(field, value)));
  }

  void setOptions(ModelOptions options) {
    _buildChanged(state.copyWith(options: options));
  }

  void setSelectedTarget(Target target) {
    state = state.copyWith(selectedTarget: target);
    _scheduleSave();
  }

  void dismissRestoreNotice() {
    state = state.copyWith(restoreNotice: () => null);
  }

  void applyPreset(WeaponClass weaponClass) {
    final profile = weaponClass.profile;
    _buildChanged(
      state.copyWith(
        input: state.input.copyWith(
          weaponClass: weaponClass,
          weaponName: () => null,
          rpm: profile.rpm,
          magazineSize: profile.magazineSize,
          reloadSeconds: profile.reloadSeconds,
        ),
      ),
    );
  }

  /// Fills class, rate of fire, magazine and reload from `weapon`; other stats stay as entered.
  void applyWeapon(Weapon weapon) {
    _buildChanged(
      state.copyWith(
        input: state.input.copyWith(
          weaponClass: weapon.weaponClass,
          weaponName: () => weapon.name,
          rpm: weapon.rpm,
          magazineSize: weapon.magazineSize,
          reloadSeconds: weapon.reloadSeconds,
        ),
      ),
    );
  }

  void clearWeapon() {
    _buildChanged(state.copyWith(input: state.input.copyWith(weaponName: () => null)));
  }

  /// Writes scanned values into the current build as one change; every other input stays.
  /// `values` holds only the fields to change, in the units of `DamageInput` (percent points,
  /// seconds, rounds per minute).
  void applyScannedValues(Map<InputField, double> values) {
    if (values.isEmpty) return;
    var updated = state.input;
    for (final MapEntry(key: field, :value) in values.entries) {
      updated = updated.copyWithField(field, value);
    }
    _buildChanged(state.copyWith(input: updated));
  }

  /// Empties the selected build and puts the target back to its default.
  void reset() {
    resetBuild(state.selectedSlot);
    setSelectedTarget(BuildsDocument.initial.selectedTarget);
  }

  void selectBuild(BuildSlot slot) {
    if (slot == state.selectedSlot) return;
    _activate(slot, builds: state.builds);
  }

  void rename(BuildSlot slot, {required String to}) {
    final build = state.buildIn(slot).copyWith(name: () => Build.normalizedName(to));
    state = state.copyWith(builds: Map.unmodifiable({...state.builds, slot: build}));
    _scheduleSave();
  }

  /// Copies `source` into `into`, replacing what it held, and switches to the copy.
  void duplicate(BuildSlot source, {required BuildSlot into}) {
    if (source == into) return;
    _activate(into, builds: {...state.builds, into: state.buildIn(source)});
  }

  /// Empties `slot`; when it is selected, the example build is shown again.
  void resetBuild(BuildSlot slot) {
    final builds = Map<BuildSlot, Build>.unmodifiable({...state.builds}..remove(slot));
    state = slot == state.selectedSlot
        ? _loading(Build.example, state.copyWith(builds: builds))
        : state.copyWith(builds: builds);
    _scheduleSave();
  }

  /// Puts `build` into `into`, replacing what it held, and switches to it.
  void importBuild(Build build, {required BuildSlot into}) {
    _activate(into, builds: {...state.builds, into: build});
  }

  void _activate(BuildSlot slot, {required Map<BuildSlot, Build> builds}) {
    final activated = state.copyWith(builds: Map.unmodifiable(builds), selectedSlot: slot);
    state = _loading(builds[slot] ?? Build.example, activated);
    _scheduleSave();
  }

  /// `build` copied into the inputs of `base`, without saving it into its slot.
  static CalculatorState _loading(Build build, CalculatorState base) => base
      .copyWith(input: build.input, selections: build.selections, options: build.options, slotReplacements: const [])
      .recomputed();

  /// Keeps the selected slot in step with the inputs, re-evaluates and schedules a save.
  void _buildChanged(CalculatorState changed) {
    final builds = Map<BuildSlot, Build>.unmodifiable({...changed.builds, changed.selectedSlot: changed.currentBuild});
    state = changed.copyWith(builds: builds).recomputed();
    _scheduleSave();
  }

  void _scheduleSave() {
    _saveTimer?.cancel();
    _saveTimer = Timer(_saveDelay, saveNow);
  }

  void saveNow() {
    _saveTimer?.cancel();
    unawaited(_save(state.document));
  }

  Future<void> _save(BuildsDocument document) async {
    try {
      await _stateStore.save(document);
    } on Object catch (error, stackTrace) {
      developer.log('Saving the builds failed', name: 'calculator', error: error, stackTrace: stackTrace, level: 1000);
    }
  }

  /// Loads the saved builds and cleans each one up against the current catalogs.
  static ({BuildsDocument document, RestoreNotice? notice}) _restore(
    CalculatorStateStore stateStore, {
    required ModifierCatalog catalog,
    required WeaponCatalog weapons,
  }) {
    var document = BuildsDocument.initial;
    var stateWasReset = false;
    try {
      final saved = stateStore.load();
      if (saved != null) document = saved;
    } on Object catch (error, stackTrace) {
      developer.log(
        'Saved builds could not be restored',
        name: 'calculator',
        error: error,
        stackTrace: stackTrace,
        level: 1000,
      );
      stateWasReset = true;
    }

    final builds = {...document.builds};
    var droppedModifierCount = 0;
    final switchedOffModifiers = <String>[];
    final unknownWeaponNames = <String>[];
    for (final slot in BuildSlot.values) {
      final saved = builds[slot];
      if (saved == null) continue;
      final (:build, :cleanup) = saved.cleaned(catalog: catalog, weapons: weapons);
      if (cleanup.isEmpty) continue;
      final ids = [
        for (final selection in cleanup.unknownSelections) '${selection.modifierID}/${selection.variantID}',
        for (final conflict in cleanup.switchedOff) '${conflict.definition.id} (${conflict.slot.rawValue})',
      ];
      developer.log(
        'Cleaned up saved build ${slot.rawValue}: modifiers ${ids.join(', ')}, gun ${cleanup.unknownWeaponName ?? '-'}',
        name: 'calculator',
        level: 1000,
      );
      droppedModifierCount += cleanup.unknownSelections.length;
      switchedOffModifiers.addAll(cleanup.switchedOff.map((conflict) => conflict.definition.name));
      final unknownWeaponName = cleanup.unknownWeaponName;
      if (unknownWeaponName != null && !unknownWeaponNames.contains(unknownWeaponName)) {
        unknownWeaponNames.add(unknownWeaponName);
      }
      builds[slot] = build;
    }

    final notice = RestoreNotice(
      stateWasReset: stateWasReset,
      droppedModifierCount: droppedModifierCount,
      switchedOffModifiers: List.unmodifiable(switchedOffModifiers),
      unknownWeaponNames: List.unmodifiable(unknownWeaponNames),
    );
    return (
      document: BuildsDocument(
        builds: Map.unmodifiable(builds),
        selectedSlot: document.selectedSlot,
        selectedTarget: document.selectedTarget,
      ),
      notice: notice == const RestoreNotice() ? null : notice,
    );
  }
}
