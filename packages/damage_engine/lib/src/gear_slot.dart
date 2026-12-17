import 'package:collection/collection.dart';
import 'package:meta/meta.dart';

import 'json_coding.dart';
import 'modifier.dart';
import 'modifier_catalog.dart';

/// A part of the loadout that holds one modifier at a time: one talent per weapon, one chest and
/// one backpack talent, one 4-piece gear set and one exotic armor piece.
enum GearSlot {
  // Declared from the most to the least telling reason: a conflict over several slots names
  // the first one shared in this order (two exotic backpacks clash as exotic armor).
  exoticArmor('exoticArmor'),
  gearSet('gearSet'),
  weaponTalent('weaponTalent'),
  chest('chest'),
  backpack('backpack');

  const GearSlot(this.rawValue);

  static GearSlot fromRaw(String rawValue) =>
      enumFromRaw(values, rawValue, (value) => value.rawValue, 'GearSlot');

  static GearSlot fromJson(Object? json) => decodeEnum(json, fromRaw);

  final String rawValue;
}

/// A selection that has to make way because it shares `slot` with another modifier.
@immutable
final class SlotConflict {
  const SlotConflict({
    required this.selection,
    required this.definition,
    required this.slot,
  });

  final ModifierSelection selection;
  final ModifierDefinition definition;
  final GearSlot slot;

  @override
  bool operator ==(Object other) =>
      other is SlotConflict &&
      other.selection == selection &&
      other.definition == definition &&
      other.slot == slot;

  @override
  int get hashCode => Object.hash(selection, definition, slot);

  @override
  String toString() => 'SlotConflict(${definition.id}, ${slot.rawValue})';
}

extension ModifierCatalogSlotConflicts on ModifierCatalog {
  /// The selections that cannot be worn together with `variant` of the modifier `of`. A
  /// selection of that modifier itself and entries it combines with never conflict. Selections
  /// missing from the catalog are left to `resolve`, which reports them.
  ///
  /// Swift's `slotConflicts(of:variant:with:)`.
  List<SlotConflict> slotConflicts({
    required ModifierDefinition of,
    required ModifierVariant variant,
    required List<ModifierSelection> selections,
  }) {
    final modifier = of;
    final conflicts = <SlotConflict>[];
    for (final selection in selections) {
      if (selection.modifierID == modifier.id) continue;
      final other = definition(id: selection.modifierID);
      final otherVariant = other?.variant(id: selection.variantID);
      if (other == null || otherVariant == null) continue;
      if (modifier.combines(other) || other.combines(modifier)) continue;
      final slot = GearSlot.values.firstWhereOrNull(
        (slot) =>
            variant.occupies.contains(slot) &&
            otherVariant.occupies.contains(slot),
      );
      if (slot == null) continue;
      conflicts.add(
        SlotConflict(selection: selection, definition: other, slot: slot),
      );
    }
    return conflicts;
  }

  /// Keeps the selections in order and drops each one that shares a slot with an earlier one.
  /// Selections missing from the catalog are kept for `resolve` to report.
  ({List<ModifierSelection> kept, List<SlotConflict> dropped})
  removingSlotConflicts({required List<ModifierSelection> from}) {
    final kept = <ModifierSelection>[];
    final dropped = <SlotConflict>[];
    for (final selection in from) {
      final definition = this.definition(id: selection.modifierID);
      final variant = definition?.variant(id: selection.variantID);
      final conflict = definition == null || variant == null
          ? null
          : slotConflicts(
              of: definition,
              variant: variant,
              selections: kept,
            ).firstOrNull;
      if (definition != null && conflict != null) {
        dropped.add(
          SlotConflict(
            selection: selection,
            definition: definition,
            slot: conflict.slot,
          ),
        );
      } else {
        kept.add(selection);
      }
    }
    return (kept: kept, dropped: dropped);
  }
}
