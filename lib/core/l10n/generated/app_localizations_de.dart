// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String valueDps(String p0) {
    return '$p0 DPS';
  }

  @override
  String valueGoesBackToTheExampleValues(String p0) {
    return '$p0 kehrt zu den Beispielwerten zurück und verliert seinen Namen.';
  }

  @override
  String valueHasNoBackpackBonusHereThe(String p0) {
    return '$p0 hat hier keinen Rucksackbonus; das Set wurde ohne ihn importiert.';
  }

  @override
  String valueHasNoChestBonusHereThe(String p0) {
    return '$p0 hat hier keinen Westenbonus; das Set wurde ohne ihn importiert.';
  }

  @override
  String valueHasNoPerfectVersionHereThe(String p0) {
    return '$p0 gibt es hier nicht als perfekte Version; die normale wurde importiert.';
  }

  @override
  String valueIsNotInTheLinkValue(String p0, String p1) {
    return '$p0 fehlt im Link; $p1 wurde verwendet.';
  }

  @override
  String valueIsReplacedByACopyOf(String p0, String p1) {
    return '$p0 wird durch eine Kopie von $p1 ersetzt.';
  }

  @override
  String valueWasSwitchedOffValue(String p0, String p1) {
    return '$p0 wurde ausgeschaltet: $p1';
  }

  @override
  String valueSExoticTalentIsNotIn(String p0) {
    return 'Das exotische Talent von $p0 ist nicht in der Modifikatorliste und wurde daher nicht eingeschaltet.';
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

    return '$p0String RPM · $p1String Schuss · Nachladen $p2';
  }

  @override
  String valueSavedModifiersNoLongerExistAnd(int p0) {
    final intl.NumberFormat p0NumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String p0String = p0NumberFormat.format(p0);

    return '$p0String gespeicherte Modifikatoren gibt es nicht mehr und wurden entfernt.';
  }

  @override
  String valueValuesNeedFixingBelow(int p0) {
    final intl.NumberFormat p0NumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String p0String = p0NumberFormat.format(p0);

    return '$p0String Werte unten müssen korrigiert werden.';
  }

  @override
  String valueS(int p0) {
    final intl.NumberFormat p0NumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String p0String = p0NumberFormat.format(p0);

    return '$p0String s';
  }

  @override
  String get acceptsDpsCalculatorShareLinksAndDjtickle =>
      'Akzeptiert geteilte Links von DPS Calculator und Rechner-Links von djtickle. Es wird nichts heruntergeladen.';

  @override
  String get accuracy => 'Trefferquote';

  @override
  String get active => 'Aktiv';

  @override
  String get addsTheEventBonus50PercentReload =>
      'Fügt den Event-Bonus hinzu: +50 % Nachladegeschwindigkeit. Gib deine Werte ohne diesen Bonus ein.';

  @override
  String get addsTheEventBonuses25PercentCrit =>
      'Fügt die Event-Boni hinzu: +25 % krit. Trefferchance, +50 % krit. Trefferschaden, +25 % Magazingröße und Nachladegeschwindigkeit, Obergrenze der krit. Trefferchance 85 %. Gib deine Werte ohne diese Boni ein.';

  @override
  String get addsTheEventBonuses60PercentHeadshot =>
      'Fügt die Event-Boni hinzu: +60 % Kopfschussschaden, +30 % Waffenschaden. Gib deine Werte ohne diese Boni ein.';

  @override
  String afterValueS(int p0) {
    final intl.NumberFormat p0NumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String p0String = p0NumberFormat.format(p0);

    return 'Nach $p0String s';
  }

  @override
  String get allTargets => 'Alle Ziele';

  @override
  String get amplifiedDamage => 'Verstärkter Schaden';

  @override
  String get anythingNotInTheModifierList =>
      'Alles, was nicht in der Modifikatorliste steht.';

  @override
  String get apply => 'Übernehmen';

  @override
  String get applyCopiesTheCheckedValuesIntoThe =>
      '„Übernehmen“ kopiert die markierten Werte in den ausgewählten Build.';

  @override
  String get armor => 'Rüstung';

  @override
  String get armorInCover => 'Rüstung · in Deckung';

  @override
  String get armorOutOfCover => 'Rüstung · außerhalb der Deckung';

  @override
  String get asShownInGameIncludingThe25 =>
      'Wie im Spiel angezeigt, inklusive der 25 % Basis.';

  @override
  String get asShownInGameIncludingTheWeapon =>
      'Wie im Spiel angezeigt, inklusive des eingebauten Waffenbonus.';

  @override
  String get assaultRifle => 'Sturmgewehr';

  @override
  String get augments => 'Augments';

  @override
  String get averageHit => 'Durchschnittstreffer';

  @override
  String get backgroundVideo => 'Hintergrundvideo';

  @override
  String get backpackTalent => 'Rucksacktalent';

  @override
  String get body => 'Körper';

  @override
  String get bonuses => 'Boni';

  @override
  String get bordaFontAtMyfonts => 'Schriftart Borda bei MyFonts';

  @override
  String buildValue(String p0) {
    return 'Build $p0';
  }

  @override
  String get buildActions => 'Build-Aktionen';

  @override
  String get buildName => 'Build-Name';

  @override
  String get buildsInThisLink => 'Builds in diesem Link';

  @override
  String buildsUpFrom0StacksValue(String p0) {
    return 'Baut sich ab 0 Stapeln auf: $p0';
  }

  @override
  String get burstDps => 'Burst-DPS';

  @override
  String get calculator => 'Rechner';

  @override
  String get cameraAccessIsOffAllowItIn =>
      'Der Kamerazugriff ist aus. Erlaube ihn in den Einstellungen, um mit der Kamera zu scannen.';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get chanceToRefill2Rounds => 'Chance, 2 Schuss nachzufüllen';

  @override
  String get changedOnImport => 'Beim Import geändert';

  @override
  String changedSincePickingTheGunValue(String p0) {
    return 'Seit der Waffenwahl geändert: $p0';
  }

  @override
  String get checkYourInputs => 'Eingaben prüfen';

  @override
  String get chestTalent => 'Westentalent';

  @override
  String get choose => 'Auswählen';

  @override
  String get chooseAScreenshot => 'Screenshot auswählen';

  @override
  String choosingAClassFillsRateOfFire(int p0) {
    final intl.NumberFormat p0NumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String p0String = p0NumberFormat.format(p0);

    return 'Die Klasse füllt Feuerrate, Magazin und Nachladezeit aus. Eingebaute Boni, bereits in deinen Werten enthalten: Kopfschussschaden $p0String %';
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

    return 'Die Klasse füllt Feuerrate, Magazin und Nachladezeit aus. Eingebaute Boni, bereits in deinen Werten enthalten: Kopfschussschaden $p0String % · $p1 $p2String %';
  }

  @override
  String get clear => 'Entfernen';

  @override
  String get clearAll => 'Alle entfernen';

  @override
  String get collapsed => 'Eingeklappt';

  @override
  String get compareBuilds => 'Builds vergleichen';

  @override
  String get conditionalWeaponDamage => 'Bedingter Waffenschaden';

  @override
  String get coyoteSMaskRange => 'Entfernung Coyote\'s Mask';

  @override
  String get critBody => 'Krit. Körper';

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

    return 'Krit. Trefferchance auf $p0String % begrenzt (du hast $p1String %)';
  }

  @override
  String get critHead => 'Krit. Kopf';

  @override
  String get criticalHitChance => 'Krit. Trefferchance';

  @override
  String get criticalHitDamage => 'Krit. Trefferschaden';

  @override
  String get critsAndHeadshots => 'Krits & Kopfschüsse';

  @override
  String get critsHeadshotsAndConditionalEffects =>
      'Krits, Kopfschüsse & bedingte Effekte';

  @override
  String get current => 'Aktuell';

  @override
  String get dps => 'DPS';

  @override
  String get dpsCalculator => 'DPS-Rechner';

  @override
  String get dpsOverTime => 'DPS im Zeitverlauf';

  @override
  String get dpsOverTimeChart => 'Diagramm: DPS im Zeitverlauf';

  @override
  String damageInValueS(int p0) {
    final intl.NumberFormat p0NumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String p0String = p0NumberFormat.format(p0);

    return 'Schaden in $p0String s';
  }

  @override
  String get damageInEachSecond => 'Schaden pro Sekunde';

  @override
  String get damagePerHit => 'Schaden pro Treffer';

  @override
  String get damageToArmor => 'Schaden an Rüstung';

  @override
  String get damageToArmorHealth => 'Schaden an Rüstung / Gesundheit';

  @override
  String get damageToHealth => 'Schaden an Gesundheit';

  @override
  String get damageToTargetOutOfCover =>
      'Schaden an Zielen außerhalb der Deckung';

  @override
  String dataValueValue(String p0, String p1) {
    return 'Daten: $p0 · $p1';
  }

  @override
  String get deadeye => 'Deadeye';

  @override
  String get disclaimer => 'Hinweis';

  @override
  String get dismiss => 'Schließen';

  @override
  String get disputed => 'Umstritten';

  @override
  String get done => 'Fertig';

  @override
  String get duplicateTo => 'Duplizieren nach';

  @override
  String get echoAugment => 'Echo-Augment';

  @override
  String get effectsThatOnlyApplyInCombatTalents =>
      'Effekte, die nur im Kampf wirken – Talente, Ausrüstungssets, Exotics –, schaltest du unter Modifikatoren ein.';

  @override
  String get empty => 'Leer';

  @override
  String get enterANumber => 'Gib eine Zahl ein.';

  @override
  String exampleValuesChangeAnyOfThemTo(String p0) {
    return 'Beispielwerte. Ändere einen davon, um diesen Build in Platz $p0 zu behalten.';
  }

  @override
  String get exotic => 'Exotisch';

  @override
  String get exoticGear => 'Exotische Ausrüstung';

  @override
  String get exoticWeapons => 'Exotische Waffen';

  @override
  String get expanded => 'Ausgeklappt';

  @override
  String get expectedDamageOfNonstopFireAtThe =>
      'Erwarteter Schaden bei Dauerfeuer auf das gewählte Ziel. Die Linie mittelt über ein Magazin und sein Nachladen.';

  @override
  String get extraAmplifiedDamage => 'Zusätzlicher verstärkter Schaden';

  @override
  String get extraCriticalHitChance => 'Zusätzliche krit. Trefferchance';

  @override
  String get extraCriticalHitDamage => 'Zusätzlicher krit. Trefferschaden';

  @override
  String get extraDamageToArmor => 'Zusätzlicher Schaden an Rüstung';

  @override
  String get extraHeadshotDamage => 'Zusätzlicher Kopfschussschaden';

  @override
  String get extraMagazineSize => 'Zusätzliche Magazingröße';

  @override
  String get extraOutOfCoverDamage =>
      'Zusätzlicher Schaden außerhalb der Deckung';

  @override
  String get extraRateOfFire => 'Zusätzliche Feuerrate';

  @override
  String get extraReloadSpeed => 'Zusätzliche Nachladegeschwindigkeit';

  @override
  String get extraTotalWeaponDamage => 'Zusätzlicher Gesamtwaffenschaden';

  @override
  String get fightScenario => 'Kampfszenario';

  @override
  String get fixTheInputsAboveToSeeDps =>
      'Korrigiere die Eingaben oben, um DPS im Zeitverlauf zu sehen.';

  @override
  String get formulaAndDataSources => 'Formel & Datenquellen';

  @override
  String get found => 'Gefunden';

  @override
  String get foundMoreThanOneValuePickThe =>
      'Mehr als ein Wert gefunden. Wähle den richtigen.';

  @override
  String get fromAScreenshot => 'Aus einem Screenshot';

  @override
  String get fromAScreenshotOrTheCamera =>
      'Aus einem Screenshot oder mit der Kamera';

  @override
  String fullMagazineValueRounds(String p0) {
    return 'Volles Magazin ($p0 Schuss)';
  }

  @override
  String get fullStacksAfter => 'Volle Stapel nach';

  @override
  String get gameDataCouldNotBeLoaded =>
      'Spieldaten konnten nicht geladen werden';

  @override
  String get gameDataDiv2hubGameDataLicensedCc =>
      'Spieldaten: div2hub/game-data, Lizenz CC BY 4.0. Inspiriert von MarcoStyles DPS-Tabelle.';

  @override
  String get gearSet => 'Ausrüstungsset';

  @override
  String get gearSetBackpack => 'Ausrüstungsset-Rucksack';

  @override
  String get gearSetChest => 'Ausrüstungsset-Weste';

  @override
  String get gearSets => 'Ausrüstungssets';

  @override
  String get gearTalents => 'Ausrüstungstalente';

  @override
  String get gun => 'Waffenmodell';

  @override
  String get gunName => 'Waffenname';

  @override
  String get gunNotInTheGunList => 'Waffenmodell nicht in der Waffenliste';

  @override
  String get gunOutOfCoverAttribute => 'Waffenattribut außerhalb der Deckung';

  @override
  String get head => 'Kopf';

  @override
  String get headshotDamage => 'Kopfschussschaden';

  @override
  String get headshotRate => 'Kopfschussquote';

  @override
  String get health => 'Gesundheit';

  @override
  String get healthInCover => 'Gesundheit · in Deckung';

  @override
  String get healthOutOfCover => 'Gesundheit · außerhalb der Deckung';

  @override
  String get hitsOnArmor => 'Treffer auf Rüstung';

  @override
  String get howToEnterValues => 'So gibst du Werte ein';

  @override
  String get import => 'Importieren';

  @override
  String get importBuild => 'Build importieren';

  @override
  String get importInto => 'Importieren nach';

  @override
  String importingReplacesValue(String p0) {
    return 'Der Import ersetzt $p0.';
  }

  @override
  String get inCover => 'In Deckung';

  @override
  String get intel => 'Intel';

  @override
  String get lmg => 'LMG';

  @override
  String leaveTheNameEmptyToCallIt(String p0) {
    return 'Lass den Namen leer, um ihn $p0 zu nennen.';
  }

  @override
  String get link => 'Link';

  @override
  String get links => 'Links';

  @override
  String get loadingMap => 'Karte wird geladen';

  @override
  String get magazineSize => 'Magazingröße';

  @override
  String get map => 'Karte';

  @override
  String get mapOfWashingtonDc => 'Karte von Washington DC';

  @override
  String get mapUnavailable => 'Karte nicht verfügbar';

  @override
  String get marcostyleOnYoutube => 'MarcoStyle auf YouTube';

  @override
  String get marcostyleSDpsSheet => 'MarcoStyles DPS-Tabelle';

  @override
  String get marksmanRifle => 'Präzisionsgewehr';

  @override
  String get mixedFight => 'Gemischter Kampf';

  @override
  String get model => 'Modell';

  @override
  String get modifier => 'Modifikator';

  @override
  String get modifiers => 'Modifikatoren';

  @override
  String get mostCommunitySourcesSayYesSomeCalculators =>
      'Die meisten Community-Quellen sagen ja; manche Rechner zählen ihn zum Waffenschaden-Pool.';

  @override
  String mustBeAtLeastValue(int p0) {
    final intl.NumberFormat p0NumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String p0String = p0NumberFormat.format(p0);

    return 'Muss mindestens $p0String sein.';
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

    return 'Muss zwischen $p0String und $p1String liegen.';
  }

  @override
  String get mustBeGreaterThan0 => 'Muss größer als 0 sein.';

  @override
  String get name => 'Name';

  @override
  String get named => 'Benannt';

  @override
  String get nextField => 'Nächstes Feld';

  @override
  String get noWeaponStatsValuesFoundMakeSure =>
      'Keine Waffenwerte gefunden. Achte darauf, dass die Bezeichnungen und ihre Zahlen im Bild sind.';

  @override
  String get noEvent => 'Kein Event';

  @override
  String get noKnownWeaponClassInTheLink =>
      'Keine bekannte Waffenklasse im Link; Sturmgewehr wurde verwendet.';

  @override
  String get noLabelNextToItThisIs =>
      'Keine Bezeichnung daneben: Das ist die größte Zahl im Bild.';

  @override
  String get noStacksToBuildUpFullDamage =>
      'Keine Stapel aufzubauen: voller Schaden ab dem ersten Schuss.';

  @override
  String get noTextFoundUseASharpScreenshot =>
      'Kein Text gefunden. Verwende einen scharfen Screenshot der Waffenwerte-Seite.';

  @override
  String notActiveForValue(String p0) {
    return 'Nicht aktiv für $p0';
  }

  @override
  String get notFound => 'Nicht gefunden';

  @override
  String get notImported => 'Nicht importiert';

  @override
  String notWithinValueS(int p0) {
    final intl.NumberFormat p0NumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String p0String = p0NumberFormat.format(p0);

    return 'Nicht innerhalb von $p0String s';
  }

  @override
  String get now => 'Aktuell';

  @override
  String get onlyEffectsThatAreNotAlreadyPart =>
      'Aufgeführt sind nur Effekte, die nicht schon auf der Waffenwerte-Seite stehen. Talente anderer Waffenklassen sind ausgeblendet.';

  @override
  String onlyOneModifierFitsEachGearSlot(String p0) {
    return 'Pro Ausrüstungsplatz passt nur ein Modifikator, daher wurden diese gespeicherten ausgeschaltet: $p0';
  }

  @override
  String get openSettings => 'Einstellungen öffnen';

  @override
  String get openInSafari => 'In Safari öffnen';

  @override
  String get openTheWeaponStatsPageInGame =>
      'Öffne im Spiel außerhalb des Kampfes die Waffenwerte und übernimm die Werte deiner Waffe. Der krit. Trefferschaden enthält bereits die 25 % Basis, der Kopfschussschaden den eingebauten Waffenbonus.';

  @override
  String get openTheWeaponStatsPageInGame2 =>
      'Öffne im Spiel außerhalb des Kampfes die Waffenwerte-Seite. Du prüfst jeden Wert, bevor er übernommen wird.';

  @override
  String get openThisLinkOnAnIphoneWith =>
      'Öffne diesen Link auf einem iPhone mit DPS Calculator, um den Build zu importieren.';

  @override
  String get otherDamageBonus => 'Sonstiger Schadensbonus';

  @override
  String get outOfCover => 'Außerhalb der Deckung';

  @override
  String get outOfCoverOption => 'Option außerhalb der Deckung';

  @override
  String get overdriveEvent => 'Overdrive-Event';

  @override
  String get paradoxAugment => 'Paradox-Augment';

  @override
  String get pasteALink => 'Link einfügen';

  @override
  String get pickTheOverdriveEventThatIsRunning =>
      'Wähle das laufende Overdrive-Event, um seine Boni hinzuzufügen.';

  @override
  String get pickingAGunFillsItsRateOf =>
      'Die Waffenwahl füllt Feuerrate, Magazin und Nachladezeit der Waffe aus. Waffenschaden und alle anderen Werte bleiben, wie du sie eingegeben hast.';

  @override
  String get pistol => 'Pistole';

  @override
  String get pointTheCameraAtTheWeaponStats =>
      'Richte die Kamera auf die Waffenwerte-Seite.';

  @override
  String get previousField => 'Vorheriges Feld';

  @override
  String get rateOfFire => 'Feuerrate';

  @override
  String reaches95PercentPercentOfSustainedDps(int p0) {
    final intl.NumberFormat p0NumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String p0String = p0NumberFormat.format(p0);

    return 'Erreicht nach $p0String s 95 % der Dauer-DPS.';
  }

  @override
  String get readingTheText => 'Text wird gelesen …';

  @override
  String get redline => 'Redline';

  @override
  String get reload => 'Nachladen';

  @override
  String get reloadFromEmpty => 'Nachladen bei leerem Magazin.';

  @override
  String get reloadSpeed => 'Nachladegeschwindigkeit';

  @override
  String get reloadTime => 'Nachladezeit';

  @override
  String get rename => 'Umbenennen';

  @override
  String get renameBuild => 'Build umbenennen';

  @override
  String replaceValue(String p0) {
    return '$p0 ersetzen';
  }

  @override
  String get replaceThisBuild => 'Diesen Build ersetzen?';

  @override
  String replacesValue(String p0) {
    return 'Ersetzt $p0';
  }

  @override
  String get reset => 'Zurücksetzen';

  @override
  String resetValue(String p0) {
    return '$p0 zurücksetzen';
  }

  @override
  String get resetAllInputsAndModifiers =>
      'Alle Eingaben und Modifikatoren zurücksetzen?';

  @override
  String get resetBuild => 'Build zurücksetzen';

  @override
  String get resetThisBuild => 'Diesen Build zurücksetzen?';

  @override
  String get review => 'Prüfen';

  @override
  String get rifle => 'Gewehr';

  @override
  String get rollingDps => 'Gleitende DPS';

  @override
  String get smg => 'MP';

  @override
  String get save => 'Speichern';

  @override
  String get scanStats => 'Werte scannen';

  @override
  String get scanWithTheCamera => 'Mit der Kamera scannen';

  @override
  String get scanned => 'Erkannt';

  @override
  String get secondWeaponTalent => 'Zweites Waffentalent';

  @override
  String get seconds => 'Sekunden';

  @override
  String get settings => 'Einstellungen';

  @override
  String get shareBuild => 'Build teilen';

  @override
  String get shareOfHitsThatAreHeadshots =>
      'Anteil der Treffer, die Kopfschüsse sind.';

  @override
  String get shareOfShotsThatHit => 'Anteil der Schüsse, die treffen.';

  @override
  String get sharedBuild => 'Geteilter Build';

  @override
  String get shotgun => 'Schrotflinte';

  @override
  String get soundtrack => 'Soundtrack';

  @override
  String get sourceCodeOnGithub => 'Quellcode auf GitHub';

  @override
  String staysBelow95PercentPercentOfSustained(int p0) {
    final intl.NumberFormat p0NumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String p0String = p0NumberFormat.format(p0);

    return 'Bleibt alle $p0String s unter 95 % der Dauer-DPS.';
  }

  @override
  String get sustainedDps => 'Dauer-DPS';

  @override
  String get talentsGearSetsExotics => 'Talente, Ausrüstungssets, Exotics';

  @override
  String get tapABuildToSwitchToIt =>
      'Tippe auf einen Build, um zu ihm zu wechseln. Leere Plätze werden nicht angezeigt.';

  @override
  String get target => 'Ziel';

  @override
  String get targetIsOutOfCover => 'Ziel ist außerhalb der Deckung';

  @override
  String get targetOutOfCover => 'Ziel außerhalb der Deckung';

  @override
  String get textRecognitionFailedTryAgain =>
      'Die Texterkennung ist fehlgeschlagen. Versuche es erneut.';

  @override
  String get theDivision2AtUbisoft => 'The Division 2 bei Ubisoft';

  @override
  String get theAuthorOnX => 'Der Autor auf X';

  @override
  String get theBuildDataInThisLinkCan =>
      'Die Build-Daten in diesem Link sind nicht lesbar. Kopiere den ganzen Link und versuche es erneut.';

  @override
  String get theCameraCanTScanRightNow =>
      'Die Kamera kann gerade nicht scannen. Versuche es erneut oder wähle einen Screenshot.';

  @override
  String get theCameraIsRestrictedOnThisDevice =>
      'Die Kamera ist auf diesem Gerät eingeschränkt.';

  @override
  String get theDjtickleTargetWasInCoverPick =>
      'Das djtickle-Ziel war in Deckung. Wähle das Ziel im Rechner.';

  @override
  String get theDjtickleTargetWasOutOfCover =>
      'Das djtickle-Ziel war außerhalb der Deckung. Wähle das Ziel im Rechner.';

  @override
  String get theLabelCouldBelongToAnotherStat =>
      'Die Bezeichnung könnte auch zu einem anderen Wert gehören.';

  @override
  String get theLabelWasOnlyPartlyReadable =>
      'Die Bezeichnung war nur teilweise lesbar.';

  @override
  String get theLargeDamageNumberOnTheWeapon =>
      'Die große Schadenszahl auf der Waffenwerte-Seite.';

  @override
  String theSavedGunValueIsNoLonger(String p0) {
    return 'Die gespeicherte Waffe $p0 ist nicht mehr in der Waffenliste. Ihre Werte wurden beibehalten.';
  }

  @override
  String get theSourceCodeIsOpenSourceOn =>
      'Der Quellcode ist Open Source auf GitHub. Ideen und Feedback sind dort willkommen.';

  @override
  String get theseStayAsTheyAreEnterThem =>
      'Diese bleiben unverändert. Gib sie von Hand ein oder scanne erneut.';

  @override
  String get thisBuildCanTBeShared => 'Dieser Build kann nicht geteilt werden';

  @override
  String get thisDjtickleLinkHoldsNoBuilds =>
      'Dieser djtickle-Link enthält keine Builds.';

  @override
  String get thisImageCouldnTBeOpenedTry =>
      'Dieses Bild konnte nicht geöffnet werden. Versuche einen anderen Screenshot.';

  @override
  String get thisIsAFanProjectForTom =>
      'Dies ist ein Fanprojekt zu Tom Clancy\'s The Division 2 und steht in keiner Verbindung zu Ubisoft, Massive Entertainment oder Red Storm. Alle Marken gehören ihren jeweiligen Inhabern und werden nur zu Informationszwecken verwendet.';

  @override
  String get thisIsNotADpsCalculatorOr =>
      'Das ist kein Build-Link von DPS Calculator oder djtickle.';

  @override
  String get thisLinkComesFromANewerVersion =>
      'Dieser Link stammt aus einer neueren Version von DPS Calculator. Aktualisiere die App, um ihn zu importieren.';

  @override
  String get thisSecond => 'Diese Sekunde';

  @override
  String get timeToEmpty => 'Zeit zum Leerschießen';

  @override
  String tooManyShotsToChartMoreThan(int p0) {
    final intl.NumberFormat p0NumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String p0String = p0NumberFormat.format(p0);

    return 'Zu viele Schüsse für das Diagramm: mehr als $p0String Schüsse und Nachladevorgänge.';
  }

  @override
  String get totalWeaponDamage => 'Gesamtwaffenschaden';

  @override
  String get totalWeaponDamageAsItsOwnMultiplier =>
      'Gesamtwaffenschaden als eigener Multiplikator';

  @override
  String get tryAgain => 'Erneut versuchen';

  @override
  String get ubisoftDoesNotPublishTheDamageFormula =>
      'Ubisoft veröffentlicht die Schadensformel nicht. Diese App nutzt das Community-Modell: additiver Waffenschaden, Gesamtwaffenschaden und verstärkter Schaden als eigene Multiplikatoren, krit. und Kopfschussschaden addieren sich, und pro Treffer zählt Schaden an Rüstung oder an Gesundheit.';

  @override
  String unknownFieldValue(String p0) {
    return 'Unbekanntes Feld $p0';
  }

  @override
  String get unknownModifier => 'Unbekannter Modifikator';

  @override
  String get unnamed => 'Ohne Namen';

  @override
  String useValue(String p0) {
    return '$p0 übernehmen';
  }

  @override
  String get usedByMixedFight => 'Wird für „Gemischter Kampf“ verwendet.';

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

    return 'Gefundene Werte: $p0String von $p1String';
  }

  @override
  String get vanguard => 'Vanguard';

  @override
  String get variant => 'Variante';

  @override
  String versionValue(String p0) {
    return 'Version $p0';
  }

  @override
  String get weapon => 'Waffe';

  @override
  String get weaponStatsPage => 'Waffenwerte-Seite';

  @override
  String get weaponClass => 'Waffenklasse';

  @override
  String get weaponDamage => 'Waffenschaden';

  @override
  String get weaponDamageBonusOnCard => 'Waffenschadensbonus auf der Karte';

  @override
  String get weaponTalent => 'Waffentalent';

  @override
  String get weaponTalents => 'Waffentalente';

  @override
  String get whyThisNumber => 'Wie die Zahl entsteht';

  @override
  String get yourSavedInputsCouldnTBeRestored =>
      'Deine gespeicherten Eingaben konnten nicht wiederhergestellt werden und wurden auf die Standardwerte zurückgesetzt.';

  @override
  String get yourWeaponDamagePoolOnlyNeededFor =>
      'Dein Waffenschaden-Pool. Nur für bedingte Waffenschaden-Talente nötig.';

  @override
  String djtickleBuildValue(String p0) {
    return 'djtickle-Build $p0';
  }

  @override
  String get one4PieceGearSet => 'nur ein 4-teiliges Ausrüstungsset';

  @override
  String get oneBackpackTalent => 'nur ein Rucksacktalent';

  @override
  String get oneChestTalent => 'nur ein Westentalent';

  @override
  String get oneExoticArmorPiece => 'nur ein exotisches Rüstungsteil';

  @override
  String get oneTalentPerWeapon => 'nur ein Talent pro Waffe';

  @override
  String get buildCouldNotBeShared => 'Der Build konnte nicht geteilt werden.';

  @override
  String get shareBuildMessage =>
      'Öffne diesen Link mit DPS Calculator, um den Build zu importieren.';

  @override
  String noResultsForValue(String p0) {
    return 'Keine Ergebnisse für „$p0“';
  }

  @override
  String get checkTheSpellingOrTryANewSearch =>
      'Überprüfe die Schreibweise oder versuche es mit einer neuen Suche.';

  @override
  String get damageTooLargeToChart =>
      'Der Schaden ist zu groß für das Diagramm. Prüfe die Eingaben oben.';

  @override
  String andListPair(String p0, String p1) {
    return '$p0 und $p1';
  }

  @override
  String andListMiddle(String p0, String p1) {
    return '$p0, $p1';
  }

  @override
  String andListEnd(String p0, String p1) {
    return '$p0 und $p1';
  }

  @override
  String get openInBrowser => 'Im Browser öffnen';

  @override
  String get linkCouldNotBeOpened => 'Der Link konnte nicht geöffnet werden.';

  @override
  String mapServerReturnedError(int p0) {
    final intl.NumberFormat p0NumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String p0String = p0NumberFormat.format(p0);

    return 'Der Kartenserver meldete Fehler $p0String.';
  }

  @override
  String get mapServerNotFound =>
      'Der Kartenserver wurde nicht gefunden. Prüfe deine Internetverbindung.';

  @override
  String get mapServerConnectionFailed =>
      'Keine Verbindung zum Kartenserver möglich.';

  @override
  String get mapServerTimedOut =>
      'Der Kartenserver hat zu lange nicht geantwortet.';

  @override
  String get mapSecureConnectionFailed =>
      'Es konnte keine sichere Verbindung zum Kartenserver hergestellt werden.';

  @override
  String get mapCouldNotBeLoaded => 'Die Karte konnte nicht geladen werden.';

  @override
  String get scanTakePhoto => 'Foto aufnehmen';

  @override
  String get scanPhotoIsReadOnThisDevice =>
      'Das Foto wird auf diesem Gerät gelesen und gleich danach gelöscht.';

  @override
  String get scanSettingsCouldNotBeOpened =>
      'Die Einstellungen konnten nicht geöffnet werden. Erlaube DPS Calculator den Kamerazugriff in den Systemeinstellungen.';
}
