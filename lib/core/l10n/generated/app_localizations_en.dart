// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String valueDps(String p0) {
    return '$p0 DPS';
  }

  @override
  String valueGoesBackToTheExampleValues(String p0) {
    return '$p0 goes back to the example values and loses its name.';
  }

  @override
  String valueHasNoBackpackBonusHereThe(String p0) {
    return '$p0 has no backpack bonus here; the set was imported without it.';
  }

  @override
  String valueHasNoChestBonusHereThe(String p0) {
    return '$p0 has no chest bonus here; the set was imported without it.';
  }

  @override
  String valueHasNoPerfectVersionHereThe(String p0) {
    return '$p0 has no perfect version here; the normal one was imported.';
  }

  @override
  String valueIsNotInTheLinkValue(String p0, String p1) {
    return '$p0 is not in the link; $p1 was used.';
  }

  @override
  String valueIsReplacedByACopyOf(String p0, String p1) {
    return '$p0 is replaced by a copy of $p1.';
  }

  @override
  String valueWasSwitchedOffValue(String p0, String p1) {
    return '$p0 was switched off: $p1';
  }

  @override
  String valueSExoticTalentIsNotIn(String p0) {
    return '$p0\'s exotic talent is not in the modifier list, so it was not switched on.';
  }

  @override
  String valueValue(String p0, String p1) {
    return '$p0: $p1';
  }

  @override
  String valueRpmValueRoundsReloadValue(int p0, int p1, String p2) {
    final intl.NumberFormat p0NumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String p0String = p0NumberFormat.format(p0);
    final intl.NumberFormat p1NumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String p1String = p1NumberFormat.format(p1);

    return '$p0String RPM · $p1String rounds · reload $p2';
  }

  @override
  String valueSavedModifiersNoLongerExistAnd(int p0) {
    final intl.NumberFormat p0NumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String p0String = p0NumberFormat.format(p0);

    return '$p0String saved modifiers no longer exist and were removed.';
  }

  @override
  String valueValuesNeedFixingBelow(int p0) {
    final intl.NumberFormat p0NumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String p0String = p0NumberFormat.format(p0);

    return '$p0String values need fixing below.';
  }

  @override
  String valueS(int p0) {
    final intl.NumberFormat p0NumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String p0String = p0NumberFormat.format(p0);

    return '$p0String s';
  }

  @override
  String get acceptsDpsCalculatorShareLinksAndDjtickle =>
      'Accepts DPS Calculator share links and djtickle calculator links. Nothing is downloaded.';

  @override
  String get accuracy => 'Accuracy';

  @override
  String get active => 'Active';

  @override
  String get addsTheEventBonus50PercentReload =>
      'Adds the event bonus: +50 % reload speed. Enter your stats without it.';

  @override
  String get addsTheEventBonuses25PercentCrit =>
      'Adds the event bonuses: +25 % crit chance, +50 % crit damage, +25 % magazine size and reload speed, crit chance cap 85 %. Enter your stats without them.';

  @override
  String get addsTheEventBonuses60PercentHeadshot =>
      'Adds the event bonuses: +60 % headshot damage, +30 % weapon damage. Enter your stats without them.';

  @override
  String afterValueS(int p0) {
    final intl.NumberFormat p0NumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String p0String = p0NumberFormat.format(p0);

    return 'After $p0String s';
  }

  @override
  String get allTargets => 'All targets';

  @override
  String get amplifiedDamage => 'Amplified damage';

  @override
  String get anythingNotInTheModifierList =>
      'Anything not in the modifier list.';

  @override
  String get apply => 'Apply';

  @override
  String get applyCopiesTheCheckedValuesIntoThe =>
      'Apply copies the checked values into the selected build.';

  @override
  String get armor => 'Armor';

  @override
  String get armorInCover => 'Armor · in cover';

  @override
  String get armorOutOfCover => 'Armor · out of cover';

  @override
  String get asShownInGameIncludingThe25 =>
      'As shown in game, including the 25 % base.';

  @override
  String get asShownInGameIncludingTheWeapon =>
      'As shown in game, including the weapon\'s built-in bonus.';

  @override
  String get assaultRifle => 'Assault rifle';

  @override
  String get augments => 'Augments';

  @override
  String get averageHit => 'Average hit';

  @override
  String get backgroundVideo => 'Background video';

  @override
  String get backpackTalent => 'Backpack talent';

  @override
  String get body => 'Body';

  @override
  String get bonuses => 'Bonuses';

  @override
  String get bordaFontAtMyfonts => 'Borda font at MyFonts';

  @override
  String buildValue(String p0) {
    return 'Build $p0';
  }

  @override
  String get buildActions => 'Build actions';

  @override
  String get buildName => 'Build name';

  @override
  String get buildsInThisLink => 'Builds in this link';

  @override
  String buildsUpFrom0StacksValue(String p0) {
    return 'Builds up from 0 stacks: $p0';
  }

  @override
  String get burstDps => 'Burst DPS';

  @override
  String get calculator => 'Calculator';

  @override
  String get cameraAccessIsOffAllowItIn =>
      'Camera access is off. Allow it in Settings to scan with the camera.';

  @override
  String get cancel => 'Cancel';

  @override
  String get chanceToRefill2Rounds => 'Chance to refill 2 rounds';

  @override
  String get changedOnImport => 'Changed on import';

  @override
  String changedSincePickingTheGunValue(String p0) {
    return 'Changed since picking the gun: $p0';
  }

  @override
  String get checkYourInputs => 'Check your inputs';

  @override
  String get chestTalent => 'Chest talent';

  @override
  String get choose => 'Choose';

  @override
  String get chooseAScreenshot => 'Choose a screenshot';

  @override
  String choosingAClassFillsRateOfFire(int p0) {
    final intl.NumberFormat p0NumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String p0String = p0NumberFormat.format(p0);

    return 'Choosing a class fills rate of fire, magazine and reload. Built-in bonuses, already part of your stats: Headshot damage $p0String %';
  }

  @override
  String choosingAClassFillsRateOfFire2(int p0, String p1, int p2) {
    final intl.NumberFormat p0NumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String p0String = p0NumberFormat.format(p0);
    final intl.NumberFormat p2NumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String p2String = p2NumberFormat.format(p2);

    return 'Choosing a class fills rate of fire, magazine and reload. Built-in bonuses, already part of your stats: Headshot damage $p0String % · $p1 $p2String %';
  }

  @override
  String get clear => 'Clear';

  @override
  String get clearAll => 'Clear all';

  @override
  String get collapsed => 'Collapsed';

  @override
  String get compareBuilds => 'Compare builds';

  @override
  String get conditionalWeaponDamage => 'Conditional weapon damage';

  @override
  String get coyoteSMaskRange => 'Coyote\'s Mask range';

  @override
  String get critBody => 'Crit body';

  @override
  String critChanceCappedAtValuePercentPercent(int p0, int p1) {
    final intl.NumberFormat p0NumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String p0String = p0NumberFormat.format(p0);
    final intl.NumberFormat p1NumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String p1String = p1NumberFormat.format(p1);

    return 'Crit chance capped at $p0String % (you have $p1String %)';
  }

  @override
  String get critHead => 'Crit head';

  @override
  String get criticalHitChance => 'Critical hit chance';

  @override
  String get criticalHitDamage => 'Critical hit damage';

  @override
  String get critsAndHeadshots => 'Crits & headshots';

  @override
  String get critsHeadshotsAndConditionalEffects =>
      'Crits, headshots & conditional effects';

  @override
  String get current => 'Current';

  @override
  String get dps => 'DPS';

  @override
  String get dpsCalculator => 'DPS Calculator';

  @override
  String get dpsOverTime => 'DPS over time';

  @override
  String get dpsOverTimeChart => 'DPS over time chart';

  @override
  String damageInValueS(int p0) {
    final intl.NumberFormat p0NumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String p0String = p0NumberFormat.format(p0);

    return 'Damage in $p0String s';
  }

  @override
  String get damageInEachSecond => 'Damage in each second';

  @override
  String get damagePerHit => 'Damage per hit';

  @override
  String get damageToArmor => 'Damage to armor';

  @override
  String get damageToArmorHealth => 'Damage to armor / health';

  @override
  String get damageToHealth => 'Damage to health';

  @override
  String get damageToTargetOutOfCover => 'Damage to target out of cover';

  @override
  String dataValueValue(String p0, String p1) {
    return 'Data: $p0 · $p1';
  }

  @override
  String get deadeye => 'Deadeye';

  @override
  String get disclaimer => 'Disclaimer';

  @override
  String get dismiss => 'Dismiss';

  @override
  String get disputed => 'Disputed';

  @override
  String get done => 'Done';

  @override
  String get duplicateTo => 'Duplicate to';

  @override
  String get echoAugment => 'Echo augment';

  @override
  String get effectsThatOnlyApplyInCombatTalents =>
      'Effects that only apply in combat — talents, gear set bonuses, exotics — are switched on under Modifiers.';

  @override
  String get empty => 'Empty';

  @override
  String get enterANumber => 'Enter a number.';

  @override
  String exampleValuesChangeAnyOfThemTo(String p0) {
    return 'Example values. Change any of them to keep this build in slot $p0.';
  }

  @override
  String get exotic => 'Exotic';

  @override
  String get exoticGear => 'Exotic gear';

  @override
  String get exoticWeapons => 'Exotic weapons';

  @override
  String get expanded => 'Expanded';

  @override
  String get expectedDamageOfNonstopFireAtThe =>
      'Expected damage of nonstop fire at the selected target. The line averages one magazine and its reload.';

  @override
  String get extraAmplifiedDamage => 'Extra amplified damage';

  @override
  String get extraCriticalHitChance => 'Extra critical hit chance';

  @override
  String get extraCriticalHitDamage => 'Extra critical hit damage';

  @override
  String get extraDamageToArmor => 'Extra damage to armor';

  @override
  String get extraHeadshotDamage => 'Extra headshot damage';

  @override
  String get extraMagazineSize => 'Extra magazine size';

  @override
  String get extraOutOfCoverDamage => 'Extra out-of-cover damage';

  @override
  String get extraRateOfFire => 'Extra rate of fire';

  @override
  String get extraReloadSpeed => 'Extra reload speed';

  @override
  String get extraTotalWeaponDamage => 'Extra total weapon damage';

  @override
  String get fightScenario => 'Fight scenario';

  @override
  String get fixTheInputsAboveToSeeDps =>
      'Fix the inputs above to see DPS over time.';

  @override
  String get formulaAndDataSources => 'Formula & data sources';

  @override
  String get found => 'Found';

  @override
  String get foundMoreThanOneValuePickThe =>
      'Found more than one value. Pick the right one.';

  @override
  String get fromAScreenshot => 'From a screenshot';

  @override
  String get fromAScreenshotOrTheCamera => 'From a screenshot or the camera';

  @override
  String fullMagazineValueRounds(String p0) {
    return 'Full magazine ($p0 rounds)';
  }

  @override
  String get fullStacksAfter => 'Full stacks after';

  @override
  String get gameDataCouldNotBeLoaded => 'Game data could not be loaded';

  @override
  String get gameDataDiv2hubGameDataLicensedCc =>
      'Game data: div2hub/game-data, licensed CC BY 4.0. Inspired by MarcoStyle\'s DPS sheet.';

  @override
  String get gearSet => 'Gear set';

  @override
  String get gearSetBackpack => 'Gear set backpack';

  @override
  String get gearSetChest => 'Gear set chest';

  @override
  String get gearSets => 'Gear sets';

  @override
  String get gearTalents => 'Gear talents';

  @override
  String get gun => 'Gun';

  @override
  String get gunName => 'Gun name';

  @override
  String get gunNotInTheGunList => 'Gun not in the gun list';

  @override
  String get gunOutOfCoverAttribute => 'Gun out-of-cover attribute';

  @override
  String get head => 'Head';

  @override
  String get headshotDamage => 'Headshot damage';

  @override
  String get headshotRate => 'Headshot rate';

  @override
  String get health => 'Health';

  @override
  String get healthInCover => 'Health · in cover';

  @override
  String get healthOutOfCover => 'Health · out of cover';

  @override
  String get hitsOnArmor => 'Hits on armor';

  @override
  String get howToEnterValues => 'How to enter values';

  @override
  String get import => 'Import';

  @override
  String get importBuild => 'Import build';

  @override
  String get importInto => 'Import into';

  @override
  String importingReplacesValue(String p0) {
    return 'Importing replaces $p0.';
  }

  @override
  String get inCover => 'In cover';

  @override
  String get intel => 'Intel';

  @override
  String get lmg => 'LMG';

  @override
  String leaveTheNameEmptyToCallIt(String p0) {
    return 'Leave the name empty to call it $p0.';
  }

  @override
  String get link => 'Link';

  @override
  String get links => 'Links';

  @override
  String get loadingMap => 'Loading map';

  @override
  String get magazineSize => 'Magazine size';

  @override
  String get map => 'Map';

  @override
  String get mapOfWashingtonDc => 'Map of Washington DC';

  @override
  String get mapUnavailable => 'Map unavailable';

  @override
  String get marcostyleOnYoutube => 'MarcoStyle on YouTube';

  @override
  String get marcostyleSDpsSheet => 'MarcoStyle\'s DPS sheet';

  @override
  String get marksmanRifle => 'Marksman rifle';

  @override
  String get mixedFight => 'Mixed fight';

  @override
  String get model => 'Model';

  @override
  String get modifier => 'Modifier';

  @override
  String get modifiers => 'Modifiers';

  @override
  String get mostCommunitySourcesSayYesSomeCalculators =>
      'Most community sources say yes; some calculators add it to the weapon damage pool.';

  @override
  String mustBeAtLeastValue(int p0) {
    final intl.NumberFormat p0NumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String p0String = p0NumberFormat.format(p0);

    return 'Must be at least $p0String.';
  }

  @override
  String mustBeBetweenValueAndValue(int p0, int p1) {
    final intl.NumberFormat p0NumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String p0String = p0NumberFormat.format(p0);
    final intl.NumberFormat p1NumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String p1String = p1NumberFormat.format(p1);

    return 'Must be between $p0String and $p1String.';
  }

  @override
  String get mustBeGreaterThan0 => 'Must be greater than 0.';

  @override
  String get name => 'Name';

  @override
  String get named => 'Named';

  @override
  String get nextField => 'Next field';

  @override
  String get noWeaponStatsValuesFoundMakeSure =>
      'No Weapon Stats values found. Make sure the labels and their numbers are in the picture.';

  @override
  String get noEvent => 'No event';

  @override
  String get noKnownWeaponClassInTheLink =>
      'No known weapon class in the link; assault rifle was used.';

  @override
  String get noLabelNextToItThisIs =>
      'No label next to it: this is the largest number in the picture.';

  @override
  String get noStacksToBuildUpFullDamage =>
      'No stacks to build up: full damage from the first shot.';

  @override
  String get noTextFoundUseASharpScreenshot =>
      'No text found. Use a sharp screenshot of the Weapon Stats page.';

  @override
  String notActiveForValue(String p0) {
    return 'Not active for $p0';
  }

  @override
  String get notFound => 'Not found';

  @override
  String get notImported => 'Not imported';

  @override
  String notWithinValueS(int p0) {
    final intl.NumberFormat p0NumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String p0String = p0NumberFormat.format(p0);

    return 'Not within $p0String s';
  }

  @override
  String get now => 'Now';

  @override
  String get onlyEffectsThatAreNotAlreadyPart =>
      'Only effects that are not already part of the Weapon Stats page are listed. Talents for other weapon classes are hidden.';

  @override
  String onlyOneModifierFitsEachGearSlot(String p0) {
    return 'Only one modifier fits each gear slot, so these saved ones were switched off: $p0';
  }

  @override
  String get openSettings => 'Open Settings';

  @override
  String get openInSafari => 'Open in Safari';

  @override
  String get openTheWeaponStatsPageInGame =>
      'Open the Weapon Stats page in game, outside of combat, and copy the values for the weapon you use. Crit damage already includes the 25 % base, headshot damage the weapon\'s built-in bonus.';

  @override
  String get openTheWeaponStatsPageInGame2 =>
      'Open the Weapon Stats page in game, outside of combat. You check every value before it is applied.';

  @override
  String get openThisLinkOnAnIphoneWith =>
      'Open this link on an iPhone with DPS Calculator to import the build.';

  @override
  String get otherDamageBonus => 'Other damage bonus';

  @override
  String get outOfCover => 'Out of cover';

  @override
  String get outOfCoverOption => 'Out-of-cover option';

  @override
  String get overdriveEvent => 'Overdrive event';

  @override
  String get paradoxAugment => 'Paradox augment';

  @override
  String get pasteALink => 'Paste a link';

  @override
  String get pickTheOverdriveEventThatIsRunning =>
      'Pick the overdrive event that is running to add its bonuses.';

  @override
  String get pickingAGunFillsItsRateOf =>
      'Picking a gun fills its rate of fire, magazine and reload. Weapon damage and all other stats stay as you entered them.';

  @override
  String get pistol => 'Pistol';

  @override
  String get pointTheCameraAtTheWeaponStats =>
      'Point the camera at the Weapon Stats page.';

  @override
  String get previousField => 'Previous field';

  @override
  String get rateOfFire => 'Rate of fire';

  @override
  String reaches95PercentPercentOfSustainedDps(int p0) {
    final intl.NumberFormat p0NumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String p0String = p0NumberFormat.format(p0);

    return 'Reaches 95 % of sustained DPS after $p0String s.';
  }

  @override
  String get readingTheText => 'Reading the text…';

  @override
  String get redline => 'Redline';

  @override
  String get reload => 'Reload';

  @override
  String get reloadFromEmpty => 'Reload from empty.';

  @override
  String get reloadSpeed => 'Reload speed';

  @override
  String get reloadTime => 'Reload time';

  @override
  String get rename => 'Rename';

  @override
  String get renameBuild => 'Rename build';

  @override
  String replaceValue(String p0) {
    return 'Replace $p0';
  }

  @override
  String get replaceThisBuild => 'Replace this build?';

  @override
  String replacesValue(String p0) {
    return 'Replaces $p0';
  }

  @override
  String get reset => 'Reset';

  @override
  String resetValue(String p0) {
    return 'Reset $p0';
  }

  @override
  String get resetAllInputsAndModifiers => 'Reset all inputs and modifiers?';

  @override
  String get resetBuild => 'Reset build';

  @override
  String get resetThisBuild => 'Reset this build?';

  @override
  String get review => 'Review';

  @override
  String get rifle => 'Rifle';

  @override
  String get rollingDps => 'Rolling DPS';

  @override
  String get smg => 'SMG';

  @override
  String get save => 'Save';

  @override
  String get scanStats => 'Scan stats';

  @override
  String get scanWithTheCamera => 'Scan with the camera';

  @override
  String get scanned => 'Scanned';

  @override
  String get secondWeaponTalent => 'Second weapon talent';

  @override
  String get seconds => 'Seconds';

  @override
  String get settings => 'Settings';

  @override
  String get shareBuild => 'Share build';

  @override
  String get shareOfHitsThatAreHeadshots => 'Share of hits that are headshots.';

  @override
  String get shareOfShotsThatHit => 'Share of shots that hit.';

  @override
  String get sharedBuild => 'Shared build';

  @override
  String get shotgun => 'Shotgun';

  @override
  String get soundtrack => 'Soundtrack';

  @override
  String get sourceCodeOnGithub => 'Source code on GitHub';

  @override
  String staysBelow95PercentPercentOfSustained(int p0) {
    final intl.NumberFormat p0NumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String p0String = p0NumberFormat.format(p0);

    return 'Stays below 95 % of sustained DPS for all $p0String s.';
  }

  @override
  String get sustainedDps => 'Sustained DPS';

  @override
  String get talentsGearSetsExotics => 'Talents, gear sets, exotics';

  @override
  String get tapABuildToSwitchToIt =>
      'Tap a build to switch to it. Empty slots are left out.';

  @override
  String get target => 'Target';

  @override
  String get targetIsOutOfCover => 'Target is out of cover';

  @override
  String get targetOutOfCover => 'Target out of cover';

  @override
  String get textRecognitionFailedTryAgain =>
      'Text recognition failed. Try again.';

  @override
  String get theDivision2AtUbisoft => 'The Division 2 at Ubisoft';

  @override
  String get theAuthorOnX => 'The author on X';

  @override
  String get theBuildDataInThisLinkCan =>
      'The build data in this link can\'t be read. Copy the whole link and try again.';

  @override
  String get theCameraCanTScanRightNow =>
      'The camera can\'t scan right now. Try again or choose a screenshot.';

  @override
  String get theCameraIsRestrictedOnThisDevice =>
      'The camera is restricted on this device.';

  @override
  String get theDjtickleTargetWasInCoverPick =>
      'The djtickle target was in cover. Pick the target in the calculator.';

  @override
  String get theDjtickleTargetWasOutOfCover =>
      'The djtickle target was out of cover. Pick the target in the calculator.';

  @override
  String get theLabelCouldBelongToAnotherStat =>
      'The label could belong to another stat too.';

  @override
  String get theLabelWasOnlyPartlyReadable =>
      'The label was only partly readable.';

  @override
  String get theLargeDamageNumberOnTheWeapon =>
      'The large damage number on the Weapon Stats page.';

  @override
  String theSavedGunValueIsNoLonger(String p0) {
    return 'The saved gun $p0 is no longer in the gun list. Its values were kept.';
  }

  @override
  String get theSourceCodeIsOpenSourceOn =>
      'The source code is open source on GitHub. Ideas and feedback are welcome there.';

  @override
  String get theseStayAsTheyAreEnterThem =>
      'These stay as they are. Enter them by hand or scan again.';

  @override
  String get thisBuildCanTBeShared => 'This build can\'t be shared';

  @override
  String get thisDjtickleLinkHoldsNoBuilds =>
      'This djtickle link holds no builds.';

  @override
  String get thisImageCouldnTBeOpenedTry =>
      'This image couldn\'t be opened. Try another screenshot.';

  @override
  String get thisIsAFanProjectForTom =>
      'This is a fan project for Tom Clancy\'s The Division 2 and is not affiliated with Ubisoft, Massive Entertainment or Red Storm. All trademarks belong to their respective owners and are used for informational purposes only.';

  @override
  String get thisIsNotADpsCalculatorOr =>
      'This is not a DPS Calculator or djtickle build link.';

  @override
  String get thisLinkComesFromANewerVersion =>
      'This link comes from a newer version of DPS Calculator. Update the app to import it.';

  @override
  String get thisSecond => 'This second';

  @override
  String get timeToEmpty => 'Time to empty';

  @override
  String tooManyShotsToChartMoreThan(int p0) {
    final intl.NumberFormat p0NumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String p0String = p0NumberFormat.format(p0);

    return 'Too many shots to chart: more than $p0String shots and reloads.';
  }

  @override
  String get totalWeaponDamage => 'Total weapon damage';

  @override
  String get totalWeaponDamageAsItsOwnMultiplier =>
      'Total weapon damage as its own multiplier';

  @override
  String get tryAgain => 'Try again';

  @override
  String get ubisoftDoesNotPublishTheDamageFormula =>
      'Ubisoft does not publish the damage formula. This app uses the community model: additive weapon damage, total weapon damage and amplified damage as separate multipliers, crit and headshot damage adding together, and damage to armor or health per hit.';

  @override
  String unknownFieldValue(String p0) {
    return 'Unknown field $p0';
  }

  @override
  String get unknownModifier => 'Unknown modifier';

  @override
  String get unnamed => 'Unnamed';

  @override
  String useValue(String p0) {
    return 'Use $p0';
  }

  @override
  String get usedByMixedFight => 'Used by Mixed fight.';

  @override
  String valuesFoundValueOfValue(int p0, int p1) {
    final intl.NumberFormat p0NumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String p0String = p0NumberFormat.format(p0);
    final intl.NumberFormat p1NumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String p1String = p1NumberFormat.format(p1);

    return 'Values found: $p0String of $p1String';
  }

  @override
  String get vanguard => 'Vanguard';

  @override
  String get variant => 'Variant';

  @override
  String versionValue(String p0) {
    return 'Version $p0';
  }

  @override
  String get weapon => 'Weapon';

  @override
  String get weaponStatsPage => 'Weapon Stats page';

  @override
  String get weaponClass => 'Weapon class';

  @override
  String get weaponDamage => 'Weapon damage';

  @override
  String get weaponDamageBonusOnCard => 'Weapon damage bonus on card';

  @override
  String get weaponTalent => 'Weapon talent';

  @override
  String get weaponTalents => 'Weapon talents';

  @override
  String get whyThisNumber => 'Why this number';

  @override
  String get yourSavedInputsCouldnTBeRestored =>
      'Your saved inputs couldn\'t be restored and were reset to the defaults.';

  @override
  String get yourWeaponDamagePoolOnlyNeededFor =>
      'Your weapon damage pool. Only needed for conditional weapon damage talents.';

  @override
  String djtickleBuildValue(String p0) {
    return 'djtickle build $p0';
  }

  @override
  String get one4PieceGearSet => 'one 4-piece gear set';

  @override
  String get oneBackpackTalent => 'one backpack talent';

  @override
  String get oneChestTalent => 'one chest talent';

  @override
  String get oneExoticArmorPiece => 'one exotic armor piece';

  @override
  String get oneTalentPerWeapon => 'one talent per weapon';

  @override
  String get buildCouldNotBeShared => 'The build couldn\'t be shared.';

  @override
  String get shareBuildMessage =>
      'Open this link with DPS Calculator to import the build.';

  @override
  String noResultsForValue(String p0) {
    return 'No Results for “$p0”';
  }

  @override
  String get checkTheSpellingOrTryANewSearch =>
      'Check the spelling or try a new search.';

  @override
  String get damageTooLargeToChart =>
      'The damage is too large to chart. Check the inputs above.';

  @override
  String andListPair(String p0, String p1) {
    return '$p0 and $p1';
  }

  @override
  String andListMiddle(String p0, String p1) {
    return '$p0, $p1';
  }

  @override
  String andListEnd(String p0, String p1) {
    return '$p0, and $p1';
  }

  @override
  String get openInBrowser => 'Open in browser';

  @override
  String get linkCouldNotBeOpened => 'The link could not be opened.';

  @override
  String mapServerReturnedError(int p0) {
    final intl.NumberFormat p0NumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String p0String = p0NumberFormat.format(p0);

    return 'The map server returned error $p0String.';
  }

  @override
  String get mapServerNotFound =>
      'The map server could not be found. Check your internet connection.';

  @override
  String get mapServerConnectionFailed =>
      'Could not connect to the map server.';

  @override
  String get mapServerTimedOut => 'The map server took too long to respond.';

  @override
  String get mapSecureConnectionFailed =>
      'A secure connection to the map server could not be made.';

  @override
  String get mapCouldNotBeLoaded => 'The map could not be loaded.';

  @override
  String get scanTakePhoto => 'Take a photo';

  @override
  String get scanPhotoIsReadOnThisDevice =>
      'The photo is read on this device and deleted right away.';

  @override
  String get scanSettingsCouldNotBeOpened =>
      'Settings couldn\'t be opened. Allow camera access for DPS Calculator in the system settings.';
}
