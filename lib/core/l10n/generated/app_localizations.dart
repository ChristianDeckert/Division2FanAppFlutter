import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
  ];

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'{p0} DPS'**
  String valueDps(String p0);

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'{p0} goes back to the example values and loses its name.'**
  String valueGoesBackToTheExampleValues(String p0);

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'{p0} has no backpack bonus here; the set was imported without it.'**
  String valueHasNoBackpackBonusHereThe(String p0);

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'{p0} has no chest bonus here; the set was imported without it.'**
  String valueHasNoChestBonusHereThe(String p0);

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'{p0} has no perfect version here; the normal one was imported.'**
  String valueHasNoPerfectVersionHereThe(String p0);

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'{p0} is not in the link; {p1} was used.'**
  String valueIsNotInTheLinkValue(String p0, String p1);

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'{p0} is replaced by a copy of {p1}.'**
  String valueIsReplacedByACopyOf(String p0, String p1);

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'{p0} was switched off: {p1}'**
  String valueWasSwitchedOffValue(String p0, String p1);

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'{p0}\'\'s exotic talent is not in the modifier list, so it was not switched on.'**
  String valueSExoticTalentIsNotIn(String p0);

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'{p0}: {p1}'**
  String valueValue(String p0, String p1);

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'{p0} RPM · {p1} rounds · reload {p2}'**
  String valueRpmValueRoundsReloadValue(int p0, int p1, String p2);

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'{p0} saved modifiers no longer exist and were removed.'**
  String valueSavedModifiersNoLongerExistAnd(int p0);

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'{p0} values need fixing below.'**
  String valueValuesNeedFixingBelow(int p0);

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'{p0} s'**
  String valueS(int p0);

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Accepts DPS Calculator share links and djtickle calculator links. Nothing is downloaded.'**
  String get acceptsDpsCalculatorShareLinksAndDjtickle;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Accuracy'**
  String get accuracy;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get active;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Adds the event bonus: +50 % reload speed. Enter your stats without it.'**
  String get addsTheEventBonus50PercentReload;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Adds the event bonuses: +25 % crit chance, +50 % crit damage, +25 % magazine size and reload speed, crit chance cap 85 %. Enter your stats without them.'**
  String get addsTheEventBonuses25PercentCrit;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Adds the event bonuses: +60 % headshot damage, +30 % weapon damage. Enter your stats without them.'**
  String get addsTheEventBonuses60PercentHeadshot;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'After {p0} s'**
  String afterValueS(int p0);

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'All targets'**
  String get allTargets;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Amplified damage'**
  String get amplifiedDamage;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Anything not in the modifier list.'**
  String get anythingNotInTheModifierList;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get apply;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Apply copies the checked values into the selected build.'**
  String get applyCopiesTheCheckedValuesIntoThe;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Armor'**
  String get armor;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Armor · in cover'**
  String get armorInCover;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Armor · out of cover'**
  String get armorOutOfCover;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'As shown in game, including the 25 % base.'**
  String get asShownInGameIncludingThe25;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'As shown in game, including the weapon\'\'s built-in bonus.'**
  String get asShownInGameIncludingTheWeapon;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Assault rifle'**
  String get assaultRifle;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Augments'**
  String get augments;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Average hit'**
  String get averageHit;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Background video'**
  String get backgroundVideo;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Backpack talent'**
  String get backpackTalent;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Body'**
  String get body;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Bonuses'**
  String get bonuses;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Borda font at MyFonts'**
  String get bordaFontAtMyfonts;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Build {p0}'**
  String buildValue(String p0);

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Build actions'**
  String get buildActions;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Build name'**
  String get buildName;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Builds in this link'**
  String get buildsInThisLink;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Builds up from 0 stacks: {p0}'**
  String buildsUpFrom0StacksValue(String p0);

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Burst DPS'**
  String get burstDps;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Calculator'**
  String get calculator;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Camera access is off. Allow it in Settings to scan with the camera.'**
  String get cameraAccessIsOffAllowItIn;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Chance to refill 2 rounds'**
  String get chanceToRefill2Rounds;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Changed on import'**
  String get changedOnImport;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Changed since picking the gun: {p0}'**
  String changedSincePickingTheGunValue(String p0);

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Check your inputs'**
  String get checkYourInputs;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Chest talent'**
  String get chestTalent;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Choose'**
  String get choose;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Choose a screenshot'**
  String get chooseAScreenshot;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Choosing a class fills rate of fire, magazine and reload. Built-in bonuses, already part of your stats: Headshot damage {p0} %'**
  String choosingAClassFillsRateOfFire(int p0);

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Choosing a class fills rate of fire, magazine and reload. Built-in bonuses, already part of your stats: Headshot damage {p0} % · {p1} {p2} %'**
  String choosingAClassFillsRateOfFire2(int p0, String p1, int p2);

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Clear all'**
  String get clearAll;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Collapsed'**
  String get collapsed;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Compare builds'**
  String get compareBuilds;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Conditional weapon damage'**
  String get conditionalWeaponDamage;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Coyote\'\'s Mask range'**
  String get coyoteSMaskRange;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Crit body'**
  String get critBody;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Crit chance capped at {p0} % (you have {p1} %)'**
  String critChanceCappedAtValuePercentPercent(int p0, int p1);

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Crit head'**
  String get critHead;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Critical hit chance'**
  String get criticalHitChance;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Critical hit damage'**
  String get criticalHitDamage;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Crits & headshots'**
  String get critsAndHeadshots;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Crits, headshots & conditional effects'**
  String get critsHeadshotsAndConditionalEffects;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Current'**
  String get current;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'DPS'**
  String get dps;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'DPS Calculator'**
  String get dpsCalculator;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'DPS over time'**
  String get dpsOverTime;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'DPS over time chart'**
  String get dpsOverTimeChart;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Damage in {p0} s'**
  String damageInValueS(int p0);

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Damage in each second'**
  String get damageInEachSecond;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Damage per hit'**
  String get damagePerHit;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Damage to armor'**
  String get damageToArmor;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Damage to armor / health'**
  String get damageToArmorHealth;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Damage to health'**
  String get damageToHealth;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Damage to target out of cover'**
  String get damageToTargetOutOfCover;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Data: {p0} · {p1}'**
  String dataValueValue(String p0, String p1);

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Deadeye'**
  String get deadeye;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Disclaimer'**
  String get disclaimer;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get dismiss;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Disputed'**
  String get disputed;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Duplicate to'**
  String get duplicateTo;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Echo augment'**
  String get echoAugment;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Effects that only apply in combat — talents, gear set bonuses, exotics — are switched on under Modifiers.'**
  String get effectsThatOnlyApplyInCombatTalents;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Empty'**
  String get empty;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Enter a number.'**
  String get enterANumber;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Example values. Change any of them to keep this build in slot {p0}.'**
  String exampleValuesChangeAnyOfThemTo(String p0);

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Exotic'**
  String get exotic;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Exotic gear'**
  String get exoticGear;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Exotic weapons'**
  String get exoticWeapons;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Expanded'**
  String get expanded;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Expected damage of nonstop fire at the selected target. The line averages one magazine and its reload.'**
  String get expectedDamageOfNonstopFireAtThe;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Extra amplified damage'**
  String get extraAmplifiedDamage;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Extra critical hit chance'**
  String get extraCriticalHitChance;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Extra critical hit damage'**
  String get extraCriticalHitDamage;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Extra damage to armor'**
  String get extraDamageToArmor;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Extra headshot damage'**
  String get extraHeadshotDamage;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Extra magazine size'**
  String get extraMagazineSize;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Extra out-of-cover damage'**
  String get extraOutOfCoverDamage;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Extra rate of fire'**
  String get extraRateOfFire;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Extra reload speed'**
  String get extraReloadSpeed;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Extra total weapon damage'**
  String get extraTotalWeaponDamage;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Fight scenario'**
  String get fightScenario;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Fix the inputs above to see DPS over time.'**
  String get fixTheInputsAboveToSeeDps;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Formula & data sources'**
  String get formulaAndDataSources;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Found'**
  String get found;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Found more than one value. Pick the right one.'**
  String get foundMoreThanOneValuePickThe;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'From a screenshot'**
  String get fromAScreenshot;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'From a screenshot or the camera'**
  String get fromAScreenshotOrTheCamera;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Full magazine ({p0} rounds)'**
  String fullMagazineValueRounds(String p0);

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Full stacks after'**
  String get fullStacksAfter;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Game data could not be loaded'**
  String get gameDataCouldNotBeLoaded;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Game data: div2hub/game-data, licensed CC BY 4.0. Inspired by MarcoStyle\'\'s DPS sheet.'**
  String get gameDataDiv2hubGameDataLicensedCc;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Gear set'**
  String get gearSet;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Gear set backpack'**
  String get gearSetBackpack;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Gear set chest'**
  String get gearSetChest;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Gear sets'**
  String get gearSets;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Gear talents'**
  String get gearTalents;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Gun'**
  String get gun;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Gun name'**
  String get gunName;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Gun not in the gun list'**
  String get gunNotInTheGunList;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Gun out-of-cover attribute'**
  String get gunOutOfCoverAttribute;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Head'**
  String get head;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Headshot damage'**
  String get headshotDamage;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Headshot rate'**
  String get headshotRate;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get health;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Health · in cover'**
  String get healthInCover;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Health · out of cover'**
  String get healthOutOfCover;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Hits on armor'**
  String get hitsOnArmor;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'How to enter values'**
  String get howToEnterValues;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get import;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Import build'**
  String get importBuild;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Import into'**
  String get importInto;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Importing replaces {p0}.'**
  String importingReplacesValue(String p0);

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'In cover'**
  String get inCover;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Intel'**
  String get intel;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'LMG'**
  String get lmg;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Leave the name empty to call it {p0}.'**
  String leaveTheNameEmptyToCallIt(String p0);

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Link'**
  String get link;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Links'**
  String get links;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Loading map'**
  String get loadingMap;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Magazine size'**
  String get magazineSize;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Map'**
  String get map;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Map of Washington DC'**
  String get mapOfWashingtonDc;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Map unavailable'**
  String get mapUnavailable;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'MarcoStyle on YouTube'**
  String get marcostyleOnYoutube;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'MarcoStyle\'\'s DPS sheet'**
  String get marcostyleSDpsSheet;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Marksman rifle'**
  String get marksmanRifle;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Mixed fight'**
  String get mixedFight;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get model;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Modifier'**
  String get modifier;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Modifiers'**
  String get modifiers;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Most community sources say yes; some calculators add it to the weapon damage pool.'**
  String get mostCommunitySourcesSayYesSomeCalculators;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Must be at least {p0}.'**
  String mustBeAtLeastValue(int p0);

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Must be between {p0} and {p1}.'**
  String mustBeBetweenValueAndValue(int p0, int p1);

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Must be greater than 0.'**
  String get mustBeGreaterThan0;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get name;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Named'**
  String get named;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Next field'**
  String get nextField;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'No Weapon Stats values found. Make sure the labels and their numbers are in the picture.'**
  String get noWeaponStatsValuesFoundMakeSure;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'No event'**
  String get noEvent;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'No known weapon class in the link; assault rifle was used.'**
  String get noKnownWeaponClassInTheLink;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'No label next to it: this is the largest number in the picture.'**
  String get noLabelNextToItThisIs;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'No stacks to build up: full damage from the first shot.'**
  String get noStacksToBuildUpFullDamage;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'No text found. Use a sharp screenshot of the Weapon Stats page.'**
  String get noTextFoundUseASharpScreenshot;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Not active for {p0}'**
  String notActiveForValue(String p0);

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Not found'**
  String get notFound;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Not imported'**
  String get notImported;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Not within {p0} s'**
  String notWithinValueS(int p0);

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get now;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Only effects that are not already part of the Weapon Stats page are listed. Talents for other weapon classes are hidden.'**
  String get onlyEffectsThatAreNotAlreadyPart;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Only one modifier fits each gear slot, so these saved ones were switched off: {p0}'**
  String onlyOneModifierFitsEachGearSlot(String p0);

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get openSettings;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Open in Safari'**
  String get openInSafari;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Open the Weapon Stats page in game, outside of combat, and copy the values for the weapon you use. Crit damage already includes the 25 % base, headshot damage the weapon\'\'s built-in bonus.'**
  String get openTheWeaponStatsPageInGame;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Open the Weapon Stats page in game, outside of combat. You check every value before it is applied.'**
  String get openTheWeaponStatsPageInGame2;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Open this link on an iPhone with DPS Calculator to import the build.'**
  String get openThisLinkOnAnIphoneWith;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Other damage bonus'**
  String get otherDamageBonus;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Out of cover'**
  String get outOfCover;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Out-of-cover option'**
  String get outOfCoverOption;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Overdrive event'**
  String get overdriveEvent;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Paradox augment'**
  String get paradoxAugment;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Paste a link'**
  String get pasteALink;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Pick the overdrive event that is running to add its bonuses.'**
  String get pickTheOverdriveEventThatIsRunning;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Picking a gun fills its rate of fire, magazine and reload. Weapon damage and all other stats stay as you entered them.'**
  String get pickingAGunFillsItsRateOf;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Pistol'**
  String get pistol;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Point the camera at the Weapon Stats page.'**
  String get pointTheCameraAtTheWeaponStats;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Previous field'**
  String get previousField;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Rate of fire'**
  String get rateOfFire;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Reaches 95 % of sustained DPS after {p0} s.'**
  String reaches95PercentPercentOfSustainedDps(int p0);

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Reading the text…'**
  String get readingTheText;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Redline'**
  String get redline;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Reload'**
  String get reload;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Reload from empty.'**
  String get reloadFromEmpty;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Reload speed'**
  String get reloadSpeed;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Reload time'**
  String get reloadTime;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get rename;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Rename build'**
  String get renameBuild;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Replace {p0}'**
  String replaceValue(String p0);

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Replace this build?'**
  String get replaceThisBuild;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Replaces {p0}'**
  String replacesValue(String p0);

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get reset;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Reset {p0}'**
  String resetValue(String p0);

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Reset all inputs and modifiers?'**
  String get resetAllInputsAndModifiers;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Reset build'**
  String get resetBuild;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Reset this build?'**
  String get resetThisBuild;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get review;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Rifle'**
  String get rifle;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Rolling DPS'**
  String get rollingDps;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'SMG'**
  String get smg;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Scan stats'**
  String get scanStats;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Scan with the camera'**
  String get scanWithTheCamera;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Scanned'**
  String get scanned;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Second weapon talent'**
  String get secondWeaponTalent;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Seconds'**
  String get seconds;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Share build'**
  String get shareBuild;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Share of hits that are headshots.'**
  String get shareOfHitsThatAreHeadshots;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Share of shots that hit.'**
  String get shareOfShotsThatHit;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Shared build'**
  String get sharedBuild;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Shotgun'**
  String get shotgun;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Soundtrack'**
  String get soundtrack;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Source code on GitHub'**
  String get sourceCodeOnGithub;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Stays below 95 % of sustained DPS for all {p0} s.'**
  String staysBelow95PercentPercentOfSustained(int p0);

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Sustained DPS'**
  String get sustainedDps;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Talents, gear sets, exotics'**
  String get talentsGearSetsExotics;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Tap a build to switch to it. Empty slots are left out.'**
  String get tapABuildToSwitchToIt;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Target'**
  String get target;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Target is out of cover'**
  String get targetIsOutOfCover;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Target out of cover'**
  String get targetOutOfCover;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Text recognition failed. Try again.'**
  String get textRecognitionFailedTryAgain;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'The Division 2 at Ubisoft'**
  String get theDivision2AtUbisoft;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'The author on X'**
  String get theAuthorOnX;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'The build data in this link can\'\'t be read. Copy the whole link and try again.'**
  String get theBuildDataInThisLinkCan;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'The camera can\'\'t scan right now. Try again or choose a screenshot.'**
  String get theCameraCanTScanRightNow;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'The camera is restricted on this device.'**
  String get theCameraIsRestrictedOnThisDevice;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'The djtickle target was in cover. Pick the target in the calculator.'**
  String get theDjtickleTargetWasInCoverPick;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'The djtickle target was out of cover. Pick the target in the calculator.'**
  String get theDjtickleTargetWasOutOfCover;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'The label could belong to another stat too.'**
  String get theLabelCouldBelongToAnotherStat;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'The label was only partly readable.'**
  String get theLabelWasOnlyPartlyReadable;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'The large damage number on the Weapon Stats page.'**
  String get theLargeDamageNumberOnTheWeapon;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'The saved gun {p0} is no longer in the gun list. Its values were kept.'**
  String theSavedGunValueIsNoLonger(String p0);

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'The source code is open source on GitHub. Ideas and feedback are welcome there.'**
  String get theSourceCodeIsOpenSourceOn;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'These stay as they are. Enter them by hand or scan again.'**
  String get theseStayAsTheyAreEnterThem;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'This build can\'\'t be shared'**
  String get thisBuildCanTBeShared;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'This djtickle link holds no builds.'**
  String get thisDjtickleLinkHoldsNoBuilds;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'This image couldn\'\'t be opened. Try another screenshot.'**
  String get thisImageCouldnTBeOpenedTry;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'This is a fan project for Tom Clancy\'\'s The Division 2 and is not affiliated with Ubisoft, Massive Entertainment or Red Storm. All trademarks belong to their respective owners and are used for informational purposes only.'**
  String get thisIsAFanProjectForTom;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'This is not a DPS Calculator or djtickle build link.'**
  String get thisIsNotADpsCalculatorOr;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'This link comes from a newer version of DPS Calculator. Update the app to import it.'**
  String get thisLinkComesFromANewerVersion;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'This second'**
  String get thisSecond;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Time to empty'**
  String get timeToEmpty;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Too many shots to chart: more than {p0} shots and reloads.'**
  String tooManyShotsToChartMoreThan(int p0);

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Total weapon damage'**
  String get totalWeaponDamage;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Total weapon damage as its own multiplier'**
  String get totalWeaponDamageAsItsOwnMultiplier;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Ubisoft does not publish the damage formula. This app uses the community model: additive weapon damage, total weapon damage and amplified damage as separate multipliers, crit and headshot damage adding together, and damage to armor or health per hit.'**
  String get ubisoftDoesNotPublishTheDamageFormula;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Unknown field {p0}'**
  String unknownFieldValue(String p0);

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Unknown modifier'**
  String get unknownModifier;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Unnamed'**
  String get unnamed;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Use {p0}'**
  String useValue(String p0);

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Used by Mixed fight.'**
  String get usedByMixedFight;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Values found: {p0} of {p1}'**
  String valuesFoundValueOfValue(int p0, int p1);

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Vanguard'**
  String get vanguard;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Variant'**
  String get variant;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Version {p0}'**
  String versionValue(String p0);

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Weapon'**
  String get weapon;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Weapon Stats page'**
  String get weaponStatsPage;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Weapon class'**
  String get weaponClass;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Weapon damage'**
  String get weaponDamage;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Weapon damage bonus on card'**
  String get weaponDamageBonusOnCard;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Weapon talent'**
  String get weaponTalent;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Weapon talents'**
  String get weaponTalents;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Why this number'**
  String get whyThisNumber;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Your saved inputs couldn\'\'t be restored and were reset to the defaults.'**
  String get yourSavedInputsCouldnTBeRestored;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'Your weapon damage pool. Only needed for conditional weapon damage talents.'**
  String get yourWeaponDamagePoolOnlyNeededFor;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'djtickle build {p0}'**
  String djtickleBuildValue(String p0);

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'one 4-piece gear set'**
  String get one4PieceGearSet;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'one backpack talent'**
  String get oneBackpackTalent;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'one chest talent'**
  String get oneChestTalent;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'one exotic armor piece'**
  String get oneExoticArmorPiece;

  /// From the iOS app's string catalog.
  ///
  /// In en, this message translates to:
  /// **'one talent per weapon'**
  String get oneTalentPerWeapon;

  /// Snack bar when Android's share sheet fails to open for Share build. iOS's share sheet can't fail this way.
  ///
  /// In en, this message translates to:
  /// **'The build couldn\'\'t be shared.'**
  String get buildCouldNotBeShared;

  /// Text shared with a build's link. iOS says "on an iPhone"; the Android app opens the same links, so the platform is left out.
  ///
  /// In en, this message translates to:
  /// **'Open this link with DPS Calculator to import the build.'**
  String get shareBuildMessage;

  /// Gun picker: title when the search finds no gun; the placeholder is the search text. iOS shows the system's ContentUnavailableView.search title, which Android does not have.
  ///
  /// In en, this message translates to:
  /// **'No Results for “{p0}”'**
  String noResultsForValue(String p0);

  /// Gun picker: shown below the no-results title. iOS shows the system's ContentUnavailableView.search description, which Android does not have.
  ///
  /// In en, this message translates to:
  /// **'Check the spelling or try a new search.'**
  String get checkTheSpellingOrTryANewSearch;

  /// DPS over time panel: shown instead of the chart when the inputs are so large that the damage overflows to infinity. iOS has no such message.
  ///
  /// In en, this message translates to:
  /// **'The damage is too large to chart. Check the inputs above.'**
  String get damageTooLargeToChart;

  /// A list of two names, as iOS formats lists (ListFormatStyle .and).
  ///
  /// In en, this message translates to:
  /// **'{p0} and {p1}'**
  String andListPair(String p0, String p1);

  /// Appends a middle item to a list of three or more names.
  ///
  /// In en, this message translates to:
  /// **'{p0}, {p1}'**
  String andListMiddle(String p0, String p1);

  /// Appends the last item to a list of three or more names.
  ///
  /// In en, this message translates to:
  /// **'{p0}, and {p1}'**
  String andListEnd(String p0, String p1);

  /// Map tab: opens division2map.com in the browser. Android's counterpart of the iOS "Open in Safari".
  ///
  /// In en, this message translates to:
  /// **'Open in browser'**
  String get openInBrowser;

  /// Snack bar when no app on the device opens a link from the Map or Intel tab.
  ///
  /// In en, this message translates to:
  /// **'The link could not be opened.'**
  String get linkCouldNotBeOpened;

  /// Map tab error message; the placeholder is the HTTP status code, e.g. 503. iOS shows the system's text for the status code, which Android does not have.
  ///
  /// In en, this message translates to:
  /// **'The map server returned error {p0}.'**
  String mapServerReturnedError(int p0);

  /// Map tab error message when the server's name can't be looked up, which is also what Android reports when the device is offline. iOS shows the system's text for the network error, which Android does not have.
  ///
  /// In en, this message translates to:
  /// **'The map server could not be found. Check your internet connection.'**
  String get mapServerNotFound;

  /// Map tab error message when the connection to the map server fails or is refused. iOS shows the system's text for the network error, which Android does not have.
  ///
  /// In en, this message translates to:
  /// **'Could not connect to the map server.'**
  String get mapServerConnectionFailed;

  /// Map tab error message when loading the map times out. iOS shows the system's text for the network error, which Android does not have.
  ///
  /// In en, this message translates to:
  /// **'The map server took too long to respond.'**
  String get mapServerTimedOut;

  /// Map tab error message when the TLS handshake with the map server fails. iOS shows the system's text for the network error, which Android does not have.
  ///
  /// In en, this message translates to:
  /// **'A secure connection to the map server could not be made.'**
  String get mapSecureConnectionFailed;

  /// Map tab error message for any other failure of the web view. iOS shows the system's text for the error, which Android does not have.
  ///
  /// In en, this message translates to:
  /// **'The map could not be loaded.'**
  String get mapCouldNotBeLoaded;

  /// Shutter button of the stats camera. Android takes one photo and reads it; iOS reads the camera live and has a Review button instead.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get scanTakePhoto;

  /// Caption under the instruction in the stats camera (Android only).
  ///
  /// In en, this message translates to:
  /// **'The photo is read on this device and deleted right away.'**
  String get scanPhotoIsReadOnThisDevice;

  /// Snack bar when Open Settings (after camera access was denied) can't open the app's system settings page. iOS's settings link can't fail this way.
  ///
  /// In en, this message translates to:
  /// **'Settings couldn\'\'t be opened. Allow camera access for DPS Calculator in the system settings.'**
  String get scanSettingsCouldNotBeOpened;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['de', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
