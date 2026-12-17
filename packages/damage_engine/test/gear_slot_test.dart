import 'package:damage_engine/damage_engine.dart';
import 'package:test/test.dart';

import 'support/test_support.dart';

void main() {
  final catalog = loadModifierCatalog();

  ModifierSelection select(String modifierID, [String variantID = 'normal']) =>
      ModifierSelection(
        modifierID: modifierID,
        variantID: variantID,
        stacks: 1,
      );

  Map<String, GearSlot> conflicts(
    String modifierID, {
    String variantID = 'normal',
    required List<ModifierSelection> withSelections,
  }) {
    final modifier = require(catalog.definition(id: modifierID));
    final variant = require(modifier.variant(id: variantID));
    final conflicts = catalog.slotConflicts(
      of: modifier,
      variant: variant,
      selections: withSelections,
    );
    return uniqueKeysWithValues([
      for (final conflict in conflicts) (conflict.definition.id, conflict.slot),
    ]);
  }

  group('One modifier per gear slot', () {
    test('twoBackpackTalentsClash', () {
      expect(conflicts('composure', withSelections: [select('vigilance')]), {
        'vigilance': GearSlot.backpack,
      });
      expect(conflicts('spotter', withSelections: [select('glass-cannon')]), {
        'glass-cannon': GearSlot.chest,
      });
      expect(
        conflicts('glass-cannon', withSelections: [select('vigilance')]),
        isEmpty,
      );
    });

    test('exoticWeaponTakesTheWeaponTalent', () {
      expect(
        conflicts(
          'strega',
          withSelections: [select('optimist'), select('glass-cannon')],
        ),
        {'optimist': GearSlot.weaponTalent},
      );
    });

    test('gearSetUpgradesAlsoTakeChestAndBackpack', () {
      final worn = [
        select('glass-cannon'),
        select('vigilance'),
        select('heartbreaker', 'four'),
      ];
      expect(
        conflicts('strikers-gamble', variantID: 'four', withSelections: worn),
        {'heartbreaker': GearSlot.gearSet},
      );
      expect(
        conflicts('strikers-gamble', variantID: 'chest', withSelections: worn),
        {'glass-cannon': GearSlot.chest, 'heartbreaker': GearSlot.gearSet},
      );
      expect(
        conflicts('strikers-gamble', variantID: 'both', withSelections: worn),
        {
          'glass-cannon': GearSlot.chest,
          'vigilance': GearSlot.backpack,
          'heartbreaker': GearSlot.gearSet,
        },
      );
    });

    test('aSharedGearSetIsNamedBeforeASharedChest', () {
      expect(
        conflicts(
          'tipping-scales',
          variantID: 'chest',
          withSelections: [select('strikers-gamble', 'both')],
        ),
        {'strikers-gamble': GearSlot.gearSet},
      );
    });

    test('eclipseBackpackOnlyTakesTheBackpack', () {
      expect(
        conflicts(
          'eclipse-protocol-backpack',
          variantID: 'backpack',
          withSelections: [
            select('strikers-gamble', 'chest'),
            select('composure'),
          ],
        ),
        {'composure': GearSlot.backpack},
      );
      expect(
        conflicts(
          'eclipse-protocol-backpack',
          variantID: 'backpack',
          withSelections: [select('strikers-gamble', 'backpack')],
        ),
        {'strikers-gamble': GearSlot.backpack},
      );
    });

    test('exoticArmorIsLimitedToOnePiece', () {
      expect(conflicts('sarru', withSelections: [select('memento-trophies')]), {
        'memento-trophies': GearSlot.exoticArmor,
      });
      expect(
        conflicts('catalyst', withSelections: [select('coyotes-mask-far')]),
        {'coyotes-mask-far': GearSlot.exoticArmor},
      );
      expect(
        conflicts(
          'coyotes-mask-close',
          withSelections: [select('coyotes-mask-mid')],
        ),
        {'coyotes-mask-mid': GearSlot.exoticArmor},
      );
      expect(
        conflicts('memento-trophies', withSelections: [select('vigilance')]),
        {'vigilance': GearSlot.backpack},
      );
      expect(
        conflicts(
          'catalyst',
          withSelections: [select('vigilance'), select('glass-cannon')],
        ),
        isEmpty,
      );
    });

    test('bothPartsOfMementoStayTogether', () {
      expect(
        conflicts(
          'memento-short-term',
          withSelections: [select('memento-trophies')],
        ),
        isEmpty,
      );
      expect(
        conflicts(
          'memento-trophies',
          withSelections: [select('memento-short-term')],
        ),
        isEmpty,
      );
    });

    test('augmentsTakeNoSlot', () {
      final everything = [
        for (final modifier in catalog.modifiers)
          select(modifier.id, modifier.defaultVariant.id),
      ];
      expect(conflicts('echo', withSelections: everything), isEmpty);
      expect(conflicts('paradox', withSelections: everything), isEmpty);
    });

    test('perfectCompanionMovesToTheChest', () {
      final worn = [select('glass-cannon'), select('vigilance')];
      expect(
        conflicts('companion', variantID: 'normal', withSelections: worn),
        {'vigilance': GearSlot.backpack},
      );
      expect(
        conflicts('companion', variantID: 'perfect', withSelections: worn),
        {'glass-cannon': GearSlot.chest},
      );
    });

    test('aModifierNeverClashesWithItself', () {
      expect(
        conflicts(
          'strikers-gamble',
          variantID: 'both',
          withSelections: [select('strikers-gamble', 'four')],
        ),
        isEmpty,
      );
    });

    test('unknownSelectionsAreLeftToResolve', () {
      expect(
        conflicts(
          'vigilance',
          withSelections: [
            select('removed-talent'),
            select('composure', 'no-such-variant'),
          ],
        ),
        isEmpty,
      );
    });

    test('removingConflictsKeepsTheFirstInEachSlot', () {
      final saved = [
        select('vigilance'),
        select('composure'),
        select('removed-talent'),
        select('glass-cannon'),
        select('memento-trophies'),
        select('memento-short-term'),
        select('spotter', 'perfect'),
        select('echo'),
      ];
      final result = catalog.removingSlotConflicts(from: saved);
      expect(result.kept.map((selection) => selection.modifierID).toList(), [
        'vigilance',
        'removed-talent',
        'glass-cannon',
        'echo',
      ]);
      expect(
        result.dropped.map((conflict) => conflict.definition.id).toList(),
        ['composure', 'memento-trophies', 'memento-short-term', 'spotter'],
      );
      expect(result.dropped.map((conflict) => conflict.slot).toList(), [
        GearSlot.backpack,
        GearSlot.backpack,
        GearSlot.backpack,
        GearSlot.chest,
      ]);
      expect(result.dropped.map((conflict) => conflict.selection).toList(), [
        saved[1],
        saved[4],
        saved[5],
        saved[6],
      ]);
    });
  });
}
