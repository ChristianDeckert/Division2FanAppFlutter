import 'package:damage_engine/damage_engine.dart';

import '../../core/l10n/l10n.dart';
import '../../core/util/list_format.dart';
import '../../core/util/number_format.dart';
import 'state/calculator_state.dart';

extension InputFieldDisplay on InputField {
  String title(AppLocalizations l10n) => switch (this) {
        InputField.weaponDamage => l10n.weaponDamage,
        InputField.rpm => l10n.rateOfFire,
        InputField.magazineSize => l10n.magazineSize,
        InputField.reloadSeconds => l10n.reloadTime,
        InputField.critChance => l10n.criticalHitChance,
        InputField.critDamage => l10n.criticalHitDamage,
        InputField.headshotDamage => l10n.headshotDamage,
        InputField.damageToArmor => l10n.damageToArmor,
        InputField.damageToHealth => l10n.damageToHealth,
        InputField.damageToTargetOutOfCover => l10n.damageToTargetOutOfCover,
        InputField.weaponDamageBonusOnCard => l10n.weaponDamageBonusOnCard,
        InputField.totalWeaponDamage => l10n.extraTotalWeaponDamage,
        InputField.amplifiedDamage => l10n.extraAmplifiedDamage,
        InputField.accuracy => l10n.accuracy,
        InputField.headshotRate => l10n.headshotRate,
        InputField.armorShare => l10n.hitsOnArmor,
        InputField.outOfCoverShare => l10n.targetOutOfCover,
      };

  /// Not translated, as on iOS.
  String get unit => switch (this) {
        InputField.weaponDamage || InputField.magazineSize => '',
        InputField.rpm => 'RPM',
        InputField.reloadSeconds => 's',
        _ => '%',
      };

  /// A value with its unit, as summaries show it: "30 %", "2.17 s", "650 RPM".
  String valueText(double value, AppLocalizations l10n) {
    final number = formatDecimal(value, l10n.localeName);
    return unit.isEmpty ? number : '$number\u00A0$unit';
  }

  String? hint(AppLocalizations l10n) => switch (this) {
        InputField.weaponDamage => l10n.theLargeDamageNumberOnTheWeapon,
        InputField.critDamage => l10n.asShownInGameIncludingThe25,
        InputField.headshotDamage => l10n.asShownInGameIncludingTheWeapon,
        InputField.reloadSeconds => l10n.reloadFromEmpty,
        InputField.weaponDamageBonusOnCard => l10n.yourWeaponDamagePoolOnlyNeededFor,
        InputField.totalWeaponDamage || InputField.amplifiedDamage => l10n.anythingNotInTheModifierList,
        InputField.accuracy => l10n.shareOfShotsThatHit,
        InputField.headshotRate => l10n.shareOfHitsThatAreHeadshots,
        InputField.armorShare || InputField.outOfCoverShare => l10n.usedByMixedFight,
        _ => null,
      };

  /// Percentages with a slider under the text field.
  ClosedRange? get sliderRange => switch (this) {
        InputField.critChance ||
        InputField.accuracy ||
        InputField.headshotRate ||
        InputField.armorShare ||
        InputField.outOfCoverShare =>
          const ClosedRange(0, 100),
        _ => null,
      };

  /// Rate of fire and magazine size take whole numbers (number keypad).
  bool get allowsDecimals => switch (this) {
        InputField.rpm || InputField.magazineSize => false,
        _ => true,
      };
}

/// The input sections of the calculator, in screen order.
enum InputGroup {
  weapon([InputField.weaponDamage, InputField.rpm, InputField.magazineSize, InputField.reloadSeconds]),
  crit([InputField.critChance, InputField.critDamage, InputField.headshotDamage]),
  bonus([
    InputField.damageToArmor,
    InputField.damageToHealth,
    InputField.damageToTargetOutOfCover,
    InputField.totalWeaponDamage,
    InputField.amplifiedDamage,
    InputField.weaponDamageBonusOnCard,
  ]),
  scenario([InputField.accuracy, InputField.headshotRate, InputField.armorShare, InputField.outOfCoverShare]);

  const InputGroup(this.fields);

  final List<InputField> fields;

  /// Every field in screen order, for moving the focus to the previous or next field.
  static final List<InputField> displayOrder = [for (final group in values) ...group.fields];

  String title(AppLocalizations l10n) => switch (this) {
        InputGroup.weapon => l10n.weapon,
        InputGroup.crit => l10n.critsAndHeadshots,
        InputGroup.bonus => l10n.bonuses,
        InputGroup.scenario => l10n.fightScenario,
      };
}

extension InputIssueProblemDisplay on InputIssueProblem {
  String message(AppLocalizations l10n) => switch (this) {
        MustBePositiveProblem() => l10n.mustBeGreaterThan0,
        OutOfRangeProblem(:final range) when range.upperBound >= 9223372036854775807.0 =>
          l10n.mustBeAtLeastValue(range.lowerBound.toInt()),
        OutOfRangeProblem(:final range) =>
          l10n.mustBeBetweenValueAndValue(range.lowerBound.toInt(), range.upperBound.toInt()),
        NotANumberProblem() => l10n.enterANumber,
      };
}

extension TargetDisplay on Target {
  String title(AppLocalizations l10n) => switch (this) {
        Target.armorInCover => l10n.armorInCover,
        Target.armorOutOfCover => l10n.armorOutOfCover,
        Target.healthInCover => l10n.healthInCover,
        Target.healthOutOfCover => l10n.healthOutOfCover,
        Target.mixed => l10n.mixedFight,
      };

  String chipTitle(AppLocalizations l10n) => layer?.title(l10n) ?? l10n.mixedFight;

  String? chipSubtitle(AppLocalizations l10n) => switch (isOutOfCover) {
        true => l10n.outOfCover,
        false => l10n.inCover,
        null => null,
      };
}

extension LayerDisplay on Layer {
  String title(AppLocalizations l10n) => switch (this) {
        Layer.armor => l10n.armor,
        Layer.health => l10n.health,
      };
}

extension WeaponClassDisplay on WeaponClass {
  String title(AppLocalizations l10n) => switch (this) {
        WeaponClass.assaultRifle => l10n.assaultRifle,
        WeaponClass.submachineGun => l10n.smg,
        WeaponClass.lightMachineGun => l10n.lmg,
        WeaponClass.rifle => l10n.rifle,
        WeaponClass.marksmanRifle => l10n.marksmanRifle,
        WeaponClass.shotgun => l10n.shotgun,
        WeaponClass.pistol => l10n.pistol,
      };

  /// The caption under the weapon class picker: what choosing a class fills in and the bonuses
  /// the class brings, which the in-game stats already contain.
  String builtInHint(AppLocalizations l10n) {
    final headshot = profile.builtInHeadshotDamage.toInt();
    final core = profile.secondCore;
    if (core == null) return l10n.choosingAClassFillsRateOfFire(headshot);
    return l10n.choosingAClassFillsRateOfFire2(headshot, core.bucket.title(l10n), core.value.toInt());
  }
}

extension BucketDisplay on Bucket {
  /// In-game abbreviations; not translated.
  String get badge => switch (this) {
        Bucket.weaponDamage => 'WD',
        Bucket.totalWeaponDamage => 'TWD',
        Bucket.amplified => 'AMP',
        Bucket.critChance => 'CHC',
        Bucket.critDamage => 'CHD',
        Bucket.headshotDamage => 'HSD',
        Bucket.damageToArmor => 'DtA',
        Bucket.damageToHealth => 'DtH',
        Bucket.damageToTargetOutOfCover => 'DtTOC',
        Bucket.rateOfFire => 'RoF',
        Bucket.magazineSize => 'MAG',
        Bucket.reloadSpeed => 'RLD',
        Bucket.magazineRefillChance => 'REFILL',
      };

  String title(AppLocalizations l10n) => switch (this) {
        Bucket.weaponDamage => l10n.weaponDamage,
        Bucket.totalWeaponDamage => l10n.totalWeaponDamage,
        Bucket.amplified => l10n.amplifiedDamage,
        Bucket.critChance => l10n.criticalHitChance,
        Bucket.critDamage => l10n.criticalHitDamage,
        Bucket.headshotDamage => l10n.headshotDamage,
        Bucket.damageToArmor => l10n.damageToArmor,
        Bucket.damageToHealth => l10n.damageToHealth,
        Bucket.damageToTargetOutOfCover => l10n.damageToTargetOutOfCover,
        Bucket.rateOfFire => l10n.rateOfFire,
        Bucket.magazineSize => l10n.magazineSize,
        Bucket.reloadSpeed => l10n.reloadSpeed,
        Bucket.magazineRefillChance => l10n.chanceToRefill2Rounds,
      };
}

extension OverdriveEventDisplay on OverdriveEvent {
  String title(AppLocalizations l10n) => switch (this) {
        OverdriveEvent.none => l10n.noEvent,
        OverdriveEvent.redline => l10n.redline,
        OverdriveEvent.deadeye => l10n.deadeye,
        OverdriveEvent.vanguard => l10n.vanguard,
      };

  String summary(AppLocalizations l10n) => switch (this) {
        OverdriveEvent.none => l10n.pickTheOverdriveEventThatIsRunning,
        OverdriveEvent.redline => l10n.addsTheEventBonuses25PercentCrit,
        OverdriveEvent.deadeye => l10n.addsTheEventBonuses60PercentHeadshot,
        OverdriveEvent.vanguard => l10n.addsTheEventBonus50PercentReload,
      };
}

extension ModifierDefinitionKindDisplay on ModifierDefinitionKind {
  String title(AppLocalizations l10n) => switch (this) {
        ModifierDefinitionKind.weaponTalent => l10n.weaponTalents,
        ModifierDefinitionKind.gearTalent => l10n.gearTalents,
        ModifierDefinitionKind.gearSet => l10n.gearSets,
        ModifierDefinitionKind.exoticWeapon => l10n.exoticWeapons,
        ModifierDefinitionKind.exoticGear => l10n.exoticGear,
        ModifierDefinitionKind.augment => l10n.augments,
      };
}

extension GearSlotDisplay on GearSlot {
  /// Why a modifier had to make way, as in "Vigilance was switched off: one backpack talent".
  String limit(AppLocalizations l10n) => switch (this) {
        GearSlot.exoticArmor => l10n.oneExoticArmorPiece,
        GearSlot.gearSet => l10n.one4PieceGearSet,
        GearSlot.weaponTalent => l10n.oneTalentPerWeapon,
        GearSlot.chest => l10n.oneChestTalent,
        GearSlot.backpack => l10n.oneBackpackTalent,
      };
}

extension SlotReplacementDisplay on SlotReplacement {
  String message(AppLocalizations l10n) => l10n.valueWasSwitchedOffValue(modifierName, slot.limit(l10n));
}

extension WeaponRarityDisplay on WeaponRarity {
  /// `null` for regular guns, which get no badge.
  String? badgeTitle(AppLocalizations l10n) => switch (this) {
        WeaponRarity.regular => null,
        WeaponRarity.named => l10n.named,
        WeaponRarity.exotic => l10n.exotic,
      };
}

extension BreakdownStepKindDisplay on BreakdownStepKind {
  String title(AppLocalizations l10n) => switch (this) {
        BreakdownStepKind.weaponDamage => l10n.weaponDamage,
        BreakdownStepKind.conditionalWeaponDamage => l10n.conditionalWeaponDamage,
        BreakdownStepKind.totalWeaponDamage => l10n.totalWeaponDamage,
        BreakdownStepKind.amplified => l10n.amplifiedDamage,
        BreakdownStepKind.armorOrHealth => l10n.damageToArmorHealth,
        BreakdownStepKind.outOfCover => l10n.targetOutOfCover,
        BreakdownStepKind.critsHeadshotsAndConditional => l10n.critsHeadshotsAndConditionalEffects,
      };
}

extension RestoreNoticeDisplay on RestoreNotice {
  /// The lines of the restore banner, in the order iOS shows them.
  List<String> messages(AppLocalizations l10n) => [
        if (stateWasReset) l10n.yourSavedInputsCouldnTBeRestored,
        if (droppedModifierCount > 0) l10n.valueSavedModifiersNoLongerExistAnd(droppedModifierCount),
        if (switchedOffModifiers.isNotEmpty) l10n.onlyOneModifierFitsEachGearSlot(switchedOffModifiers.andList(l10n)),
        for (final name in unknownWeaponNames) l10n.theSavedGunValueIsNoLonger(name),
      ];
}

extension TimelineErrorDisplay on TimelineError {
  String message(AppLocalizations l10n) => switch (this) {
        InvalidInputTimelineError() => l10n.fixTheInputsAboveToSeeDps,
        TooManyStepsTimelineError(:final limit) => l10n.tooManyShotsToChartMoreThan(limit),
      };
}

extension DamageTimelineDisplay on DamageTimeline {
  /// The share of sustained DPS the summary counts as "ramped up".
  static const summaryFraction = 0.95;

  String summary(AppLocalizations l10n) {
    if (rampingModifiers.isEmpty) return l10n.noStacksToBuildUpFullDamage;
    final second = firstSecondHolding(summaryFraction);
    if (second != null) return l10n.reaches95PercentPercentOfSustainedDps(second);
    return l10n.staysBelow95PercentPercentOfSustained(seconds);
  }

  /// When every ramping modifier is at its selected stacks.
  String stacksFullText(AppLocalizations l10n) {
    final full = stacksFullSeconds;
    if (full == null) return l10n.notWithinValueS(seconds);
    return full.secondsText(l10n.localeName);
  }
}
