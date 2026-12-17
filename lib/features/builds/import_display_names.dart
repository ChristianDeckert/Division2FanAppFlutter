import 'package:damage_engine/damage_engine.dart';

import '../../core/l10n/l10n.dart';
import '../../core/util/number_format.dart';
import '../calculator/display_names.dart';
import 'import/build_import.dart';
import 'import/djtickle_link.dart';

extension BuildImportErrorDisplay on BuildImportError {
  String message(AppLocalizations l10n) => switch (this) {
        BuildImportError.notALink => l10n.thisIsNotADpsCalculatorOr,
        BuildImportError.unreadableData => l10n.theBuildDataInThisLinkCan,
        BuildImportError.newerVersion => l10n.thisLinkComesFromANewerVersion,
        BuildImportError.noBuilds => l10n.thisDjtickleLinkHoldsNoBuilds,
      };
}

extension ImportNoteDisplay on ImportNote {
  String message(AppLocalizations l10n) => switch (this) {
        NotImportedNote(:final field, :final value) => l10n.valueValue(field.title(l10n), value),
        ExoticTalentUnavailableNote(:final gunName) => l10n.valueSExoticTalentIsNotIn(gunName),
        MissingStatNote(:final field, :final value) =>
          l10n.valueIsNotInTheLinkValue(field.title(l10n), formatDecimal(value, l10n.localeName)),
        MissingWeaponClassNote() => l10n.noKnownWeaponClassInTheLink,
        VariantUnavailableNote(:final modifierName, :final variant) => switch (variant) {
            ImportVariant.perfect => l10n.valueHasNoPerfectVersionHereThe(modifierName),
            ImportVariant.gearSetChest => l10n.valueHasNoChestBonusHereThe(modifierName),
            ImportVariant.gearSetBackpack => l10n.valueHasNoBackpackBonusHereThe(modifierName),
          },
        SwitchedOffNote(:final modifierName, :final slot) => l10n.valueWasSwitchedOffValue(modifierName, slot.limit(l10n)),
        TargetOutOfCoverNote(isOutOfCover: true) => l10n.theDjtickleTargetWasOutOfCover,
        TargetOutOfCoverNote(isOutOfCover: false) => l10n.theDjtickleTargetWasInCoverPick,
      };
}

extension ImportFieldDisplay on ImportField {
  String title(AppLocalizations l10n) => switch (this) {
        DjtickleImportField(:final field) => field.title(l10n),
        UnknownKeyImportField(:final key) => l10n.unknownFieldValue(key),
        ModifierImportField() => l10n.unknownModifier,
        GunImportField() => l10n.gunNotInTheGunList,
      };
}

extension DjtickleFieldDisplay on DjtickleField {
  String title(AppLocalizations l10n) => switch (this) {
        DjtickleField.weaponClass => l10n.weaponClass,
        DjtickleField.standardGun || DjtickleField.namedGun || DjtickleField.exoticGun => l10n.gun,
        DjtickleField.buildName => l10n.buildName,
        DjtickleField.weaponDamage => InputField.weaponDamage.title(l10n),
        DjtickleField.critChance => InputField.critChance.title(l10n),
        DjtickleField.critDamage => InputField.critDamage.title(l10n),
        DjtickleField.headshotDamage => InputField.headshotDamage.title(l10n),
        DjtickleField.damageToArmor => InputField.damageToArmor.title(l10n),
        DjtickleField.damageToHealth => InputField.damageToHealth.title(l10n),
        DjtickleField.reloadTime => InputField.reloadSeconds.title(l10n),
        DjtickleField.magazineSize => InputField.magazineSize.title(l10n),
        DjtickleField.rpm => InputField.rpm.title(l10n),
        DjtickleField.outOfCoverOption => l10n.outOfCoverOption,
        DjtickleField.gunOutOfCover || DjtickleField.gunOutOfCoverValue => l10n.gunOutOfCoverAttribute,
        DjtickleField.extraOutOfCover => l10n.extraOutOfCoverDamage,
        DjtickleField.targetOutOfCover => l10n.targetIsOutOfCover,
        DjtickleField.gearSet => l10n.gearSet,
        DjtickleField.gearSetChest => l10n.gearSetChest,
        DjtickleField.gearSetBackpack => l10n.gearSetBackpack,
        DjtickleField.chestTalent || DjtickleField.chestTalentPerfect => l10n.chestTalent,
        DjtickleField.backpackTalent || DjtickleField.backpackTalentPerfect => l10n.backpackTalent,
        DjtickleField.weaponTalent || DjtickleField.weaponTalentPerfect => l10n.weaponTalent,
        DjtickleField.secondWeaponTalent || DjtickleField.secondWeaponTalentPerfect => l10n.secondWeaponTalent,
        DjtickleField.exoticGear => l10n.exoticGear,
        DjtickleField.coyoteRange => l10n.coyoteSMaskRange,
        DjtickleField.echo => l10n.echoAugment,
        DjtickleField.paradox => l10n.paradoxAugment,
        DjtickleField.overdrive => l10n.overdriveEvent,
        DjtickleField.headshotRate => InputField.headshotRate.title(l10n),
        DjtickleField.accuracy => InputField.accuracy.title(l10n),
        DjtickleField.extraTotalWeaponDamage => InputField.totalWeaponDamage.title(l10n),
        DjtickleField.extraRateOfFire => l10n.extraRateOfFire,
        DjtickleField.extraCritChance => l10n.extraCriticalHitChance,
        DjtickleField.extraCritDamage => l10n.extraCriticalHitDamage,
        DjtickleField.extraHeadshotDamage => l10n.extraHeadshotDamage,
        DjtickleField.extraDamageToArmor => l10n.extraDamageToArmor,
        DjtickleField.extraMagazineSize => l10n.extraMagazineSize,
        DjtickleField.extraReloadSpeed => l10n.extraReloadSpeed,
        DjtickleField.otherDamage => l10n.otherDamageBonus,
      };
}

extension ImportCandidateDisplay on ImportCandidate {
  String title(ImportSource source, AppLocalizations l10n) =>
      build.name ??
      switch (source) {
        ImportSource.shareLink => l10n.sharedBuild,
        ImportSource.djtickle => l10n.djtickleBuildValue(id),
      };
}
