import 'package:damage_engine/damage_engine.dart';
import 'package:test/test.dart';

import 'support/test_support.dart';

/// Body hit vs armor, body hit vs health, burst DPS, sustained DPS as djtickle shows them. A
/// `null` value asserts nothing.
typedef Reference = ({
  double? hitVsArmor,
  double? hitVsHealth,
  double? burstDPS,
  double? sustainedDPS,
});

/// The cross-check scenarios from Docs/Validation.md with the values djtickle's calculator v473
/// (Red Horizon) reported for the same builds on 2026-12-16 (S1–S10) and 2026-12-17 (overdrive
/// events).
final class ValidationScenario {
  const ValidationScenario({
    required this.id,
    required this.input,
    required this.modifiers,
    required this.options,
    required this.target,
    required this.djtickle,
  });

  final String id;
  final DamageInput input;
  final List<ModifierSelection> modifiers;
  final ModelOptions options;
  final Target target;
  final Reference djtickle;

  static const baseAR = DamageInput(
    weaponClass: WeaponClass.assaultRifle,
    weaponDamage: 80000,
    rpm: 650,
    magazineSize: 30,
    reloadSeconds: 1.91,
    critChance: 30,
    critDamage: 80,
    headshotDamage: 110,
    damageToArmor: 6,
    damageToHealth: 21,
    damageToTargetOutOfCover: 10,
    headshotRate: 0,
  );

  static const shotgun = DamageInput(
    weaponClass: WeaponClass.shotgun,
    weaponDamage: 150000,
    rpm: 160,
    magazineSize: 7,
    reloadSeconds: 3.34,
    critChance: 15,
    critDamage: 50,
    headshotDamage: 45,
    damageToArmor: 18,
    headshotRate: 0,
  );

  /// djtickle takes the weapon damage pool from the entered damage and the picked gun's base
  /// damage (ACR 58,897, AK-M 67,175), so Deadeye's weapon damage needs the same card bonus here.
  static const acrCardBonus = (80000.0 / 58897 - 1) * 100;
  static const akmCardBonus = (80000.0 / 67175 - 1) * 100;

  static Reference ref(
    double armor,
    double health,
    double burst,
    double sustained,
  ) => (
    hitVsArmor: armor,
    hitVsHealth: health,
    burstDPS: burst,
    sustainedDPS: sustained,
  );

  static final all = <ValidationScenario>[
    ValidationScenario(
      id: 'S1 plain AR',
      input: baseAR,
      modifiers: const [],
      options: const ModelOptions(),
      target: Target.healthInCover,
      djtickle: ref(84800, 96800, 1300000, 769562),
    ),
    ValidationScenario(
      id: 'S2 crit chance 70 % capped',
      input: baseAR.copyWith(critChance: 70),
      modifiers: const [],
      options: const ModelOptions(),
      target: Target.healthInCover,
      djtickle: ref(84800, 96800, 1550000, 918510),
    ),
    ValidationScenario(
      id: 'S3 Redline overdrive',
      input: baseAR.copyWith(critChance: 70),
      modifiers: const [],
      options: const ModelOptions(overdrive: OverdriveEvent.redline),
      target: Target.healthInCover,
      djtickle: ref(84800, 96800, 2210000, 1530000),
    ),
    ValidationScenario(
      id: 'S4 MMR 100 % headshots',
      input: const DamageInput(
        weaponClass: WeaponClass.marksmanRifle,
        weaponDamage: 400000,
        rpm: 60,
        magazineSize: 7,
        reloadSeconds: 3.98,
        critChance: 20,
        critDamage: 60,
        headshotDamage: 171,
        damageToArmor: 6,
        damageToHealth: 0,
        headshotRate: 100,
      ),
      modifiers: const [],
      options: const ModelOptions(),
      target: Target.armorInCover,
      djtickle: ref(424000, 400000, 1200000, 764976),
    ),
    ValidationScenario(
      id: 'S5 shotgun vs armor',
      input: shotgun,
      modifiers: const [],
      options: const ModelOptions(),
      target: Target.armorInCover,
      djtickle: ref(177000, 150000, 507400, 223290),
    ),
    ValidationScenario(
      id: 'S6 LMG out of cover',
      input: const DamageInput(
        weaponClass: WeaponClass.lightMachineGun,
        weaponDamage: 70000,
        rpm: 700,
        magazineSize: 100,
        reloadSeconds: 3.85,
        critChance: 25,
        critDamage: 60,
        headshotDamage: 65,
        damageToArmor: 6,
        damageToTargetOutOfCover: 22,
        headshotRate: 0,
      ),
      modifiers: const [],
      options: const ModelOptions(),
      target: Target.healthOutOfCover,
      djtickle: ref(90524, 85400, 1150000, 790650),
    ),
    ValidationScenario(
      id: 'S7 Vigilance + Composure',
      input: baseAR,
      modifiers: const [
        ModifierSelection(
          modifierID: 'vigilance',
          variantID: 'normal',
          stacks: 1,
        ),
        ModifierSelection(
          modifierID: 'composure',
          variantID: 'normal',
          stacks: 1,
        ),
      ],
      options: const ModelOptions(),
      target: Target.healthInCover,
      djtickle: ref(118720, 135520, 1820000, 1080000),
    ),
    ValidationScenario(
      id: 'S8 Glass Cannon + Spotter',
      input: baseAR,
      modifiers: const [
        ModifierSelection(
          modifierID: 'glass-cannon',
          variantID: 'normal',
          stacks: 1,
        ),
        ModifierSelection(
          modifierID: 'spotter',
          variantID: 'normal',
          stacks: 1,
        ),
      ],
      options: const ModelOptions(),
      target: Target.healthInCover,
      djtickle: ref(121900, 139150, 1870000, 1110000),
    ),
    ValidationScenario(
      id: 'S9 Striker 100 stacks',
      input: baseAR,
      modifiers: const [
        ModifierSelection(
          modifierID: 'strikers-gamble',
          variantID: 'four',
          stacks: 100,
        ),
      ],
      options: const ModelOptions(),
      target: Target.healthInCover,
      djtickle: ref(139920, 159720, 2150000, 1270000),
    ),
    ValidationScenario(
      id: 'S10a mag 30 / reload 1.91',
      input: baseAR,
      modifiers: const [],
      options: const ModelOptions(),
      target: Target.healthInCover,
      djtickle: ref(84800, 96800, 1300000, 769562),
    ),
    ValidationScenario(
      id: 'S10b mag 45 / reload 2.5',
      input: baseAR.copyWith(magazineSize: 45, reloadSeconds: 2.5),
      modifiers: const [],
      options: const ModelOptions(),
      target: Target.healthInCover,
      djtickle: ref(84800, 96800, 1300000, 811777),
    ),
    ValidationScenario(
      id: 'S10c mag 60 / reload 3.5',
      input: baseAR.copyWith(magazineSize: 60, reloadSeconds: 3.5),
      modifiers: const [],
      options: const ModelOptions(),
      target: Target.healthInCover,
      djtickle: ref(84800, 96800, 1300000, 796808),
    ),
    ValidationScenario(
      id: 'D1 Deadeye, ACR',
      input: baseAR.copyWith(weaponDamageBonusOnCard: acrCardBonus),
      modifiers: const [],
      options: const ModelOptions(overdrive: OverdriveEvent.deadeye),
      target: Target.healthInCover,
      djtickle: ref(103529, 118179, 1590000, 939529),
    ),
    ValidationScenario(
      id: 'D1b Deadeye, AK-M card bonus',
      input: baseAR.copyWith(weaponDamageBonusOnCard: akmCardBonus),
      modifiers: const [],
      options: const ModelOptions(overdrive: OverdriveEvent.deadeye),
      target: Target.healthInCover,
      djtickle: (
        hitVsArmor: 106162,
        hitVsHealth: 121185,
        burstDPS: null,
        sustainedDPS: 963420,
      ),
    ),
    ValidationScenario(
      id: 'D2 Deadeye, 50 % headshots',
      input: baseAR.copyWith(
        weaponDamageBonusOnCard: acrCardBonus,
        headshotRate: 50,
      ),
      modifiers: const [],
      options: const ModelOptions(overdrive: OverdriveEvent.deadeye),
      target: Target.healthInCover,
      djtickle: ref(103529, 118179, 2680000, 1580000),
    ),
    ValidationScenario(
      id: 'D4 Deadeye + 15 % weapon damage',
      input: baseAR.copyWith(weaponDamageBonusOnCard: acrCardBonus),
      modifiers: const [
        ModifierSelection(
          modifierID: 'in-sync',
          variantID: 'normal',
          stacks: 1,
        ),
      ],
      options: const ModelOptions(overdrive: OverdriveEvent.deadeye),
      target: Target.healthInCover,
      djtickle: ref(112894, 128869, 1730000, 1020000),
    ),
    ValidationScenario(
      id: 'D4b Deadeye + 15 % total weapon damage',
      input: baseAR.copyWith(
        weaponDamageBonusOnCard: acrCardBonus,
        totalWeaponDamage: 15,
      ),
      modifiers: const [],
      options: const ModelOptions(overdrive: OverdriveEvent.deadeye),
      target: Target.healthInCover,
      djtickle: ref(119058, 135906, 1830000, 1080000),
    ),
    ValidationScenario(
      id: 'V1 Vanguard',
      input: baseAR,
      modifiers: const [],
      options: const ModelOptions(overdrive: OverdriveEvent.vanguard),
      target: Target.healthInCover,
      djtickle: ref(84800, 96800, 1300000, 890761),
    ),
    ValidationScenario(
      id: 'V2 Vanguard, shotgun vs armor',
      input: shotgun,
      modifiers: const [],
      options: const ModelOptions(overdrive: OverdriveEvent.vanguard),
      target: Target.armorInCover,
      djtickle: ref(177000, 150000, 507400, 274529),
    ),
  ];
}

const tolerance = 0.005;

void main() {
  group('djtickle cross-check scenarios', () {
    for (final scenario in ValidationScenario.all) {
      test('scenario(${scenario.id})', () {
        final catalog = loadModifierCatalog();
        final resolution = catalog.resolve(scenario.modifiers);
        expect(resolution.unknown, isEmpty);
        final report = DamageEngine.evaluate(
          scenario.input,
          modifiers: resolution.active,
          options: scenario.options,
        );

        final outOfCover = scenario.target.isOutOfCover ?? false;
        final armor =
            report[Target(layer: Layer.armor, outOfCover: outOfCover)];
        final health =
            report[Target(layer: Layer.health, outOfCover: outOfCover)];
        final result = report[scenario.target];
        print(
          'VALIDATION | ${scenario.id} | hit vs armor ${armor.body.round()} | hit vs health '
          '${health.body.round()} | avg hit ${result.averageHit.round()} | burst '
          '${result.burstDPS.round()} | sustained ${result.sustainedDPS.round()}',
        );

        final reference = scenario.djtickle;
        void check(double ours, double? theirs, String label) {
          if (theirs == null) return;
          // djtickle shows values of 1M and more rounded to 0.01M ("1.30M").
          final displayRounding = theirs >= 1000000 ? 5000 / theirs : 0.0;
          expect(
            (ours / theirs - 1).abs(),
            lessThanOrEqualTo(tolerance + displayRounding),
            reason: '${scenario.id} $label: ours $ours, djtickle $theirs',
          );
        }

        check(armor.body, reference.hitVsArmor, 'hit vs armor');
        check(health.body, reference.hitVsHealth, 'hit vs health');
        check(result.burstDPS, reference.burstDPS, 'burst DPS');
        check(result.sustainedDPS, reference.sustainedDPS, 'sustained DPS');
      });
    }
  });
}
