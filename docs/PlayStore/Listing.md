# Google Play listing — DPS Calculator 2.0.0 (1)

Package `com.christiandeckertapps.dpscalculator` · Android 8.0+ (API 26) · phones, tablets and
foldables · English (en-US) and German (de-DE). Texts adapted from the iOS app's
`Docs/AppStore/Metadata.md`; iOS-only lines (iPhone Duo, VoiceOver, Liquid Glass) are replaced.

| Field | Value |
|---|---|
| App or game | App |
| Category | Tools (alternative: Books & Reference) |
| Price | Free, no ads, no in-app purchases |
| Contact website | https://christiandeckert.github.io/AppStore/DPSCalculator/SUPPORT |
| Privacy policy | https://christiandeckert.github.io/AppStore/DPSCalculator/PRIVACY |
| Source | https://github.com/ChristianDeckert/Division2FanAppFlutter |

## App content (Play Console → Policy and programs → App content)

Recommended answers. You submit them; re-check each against the form, which Google changes.

| Declaration | Answer |
|---|---|
| Privacy policy | https://christiandeckert.github.io/AppStore/DPSCalculator/PRIVACY (covers Android, incl. ML Kit) |
| Ads | No, the app contains no ads |
| App access | All functionality is available without special access (no login) |
| Advertising ID | No (the release manifest has no `AD_ID` permission) |
| Government app / financial features / health / news | No / none / none / no |
| Target audience | 16–17 and 18+ (players of a game rated M / 17+); not designed to appeal to children |
| Content rating | see below |
| Data safety | see below |

### Data safety

Why it isn't "no data collected" like on iOS: the text recognition uses Google ML Kit, which per
Google's terms sends Google technical metrics (device model and OS, package name and version, a
per-installation identifier, latency, configuration, error codes), encrypted, not passed to third
parties, and with no opt-out (https://developers.google.com/ml-kit/android-data-disclosure).
Play counts data sent by SDKs in the app as collected. Pictures and recognised text never leave
the device; on-device processing is not declared. The Map tab's WebView shows division2map.com,
where users browse the open web; Play says such WebView data is not declared.

| Question | Answer |
|---|---|
| Does your app collect or share any of the required user data types? | Yes |
| Is all of the user data collected by your app encrypted in transit? | Yes |
| Account creation | My app does not allow users to create an account |
| Do you provide a way for users to request that their data is deleted? | No (we hold no data; ML Kit's metrics go to Google) |
| **Device or other IDs** | Collected; not shared; not processed ephemerally; required (users can't turn it off); purposes: Analytics, Fraud prevention, security, and compliance |
| **App info and performance → Diagnostics** | Collected; not shared; not processed ephemerally; required; purposes: Analytics, Fraud prevention, security, and compliance |
| Everything else (location, personal info, photos and videos, files, app activity, …) | Not collected |

The purposes follow Google's description: metrics "to measure performance, debug, maintain and
improve the APIs, and detect misuse or abuse".

### Content rating (IARC questionnaire)

| Question | Answer |
|---|---|
| Category | Reference, News, or Educational |
| Violence, blood, sexuality, language, drugs, alcohol, tobacco, crude humour | No. The app names guns and talents as text; the background videos show the game's streets without combat |
| Gambling, simulated gambling | No |
| Users interact or exchange content | No (sharing a build uses the system share sheet; no in-app communication) |
| Shares the user's location | No |
| Digital purchases | No |
| Unrestricted internet access | Yes: the Map tab shows division2map.com, and links there can lead anywhere (same as iOS, which doesn't restrict them either) |

## Before submitting

- **Publish the privacy and support pages** (branch `feature/dps-calculator-android` in the
  AppStore website repo) before the listing goes to review: the Play listing links to them.
- **Developer contact email** (required, shown on the listing): fill in your own.
- **Intellectual property:** "Division" appears only in the description, next to the fan-project
  disclaimer, not in the app name or short description (Play's impersonation and IP policy). The
  feature graphic and the launcher splash show the SHD logo, a Ubisoft trademark; if review
  objects, replace the logo in the feature graphic with the text alone.
- **Upload key:** `tool/create_upload_key.sh` (run it yourself in a terminal; see the README), then
  `flutter build appbundle --release`. Enrol in Play App Signing when you create the app; Google
  then holds the app signing key and the upload key can be reset if lost.
- **Personal developer accounts created after November 2023** must run a closed test (at least
  12 testers for 14 days) before they get production access; then plan the first release for the
  closed testing track.

---

## English (en-US)

**App name** (30): `DPS Calculator`

**Short description** (80):

```
Weapon damage and build math: DPS, talents, gear sets, exotics, every hit type.
```

**Full description** (4000):

```
How much damage does your build really do? DPS Calculator turns the values from your Weapon Stats page into sustained DPS, burst DPS and every hit type — against armor and health, in and out of cover.

UP TO DATE WITH THE CURRENT GAME
The calculator uses the community damage model for Tom Clancy's The Division 2, Year 8 (Red Horizon): an additive weapon damage pool, total weapon damage and every amplified bonus as their own multipliers, critical and headshot damage adding together, and damage to armor or to health per hit. The crit chance cap of 60 % — 85 % during the Redline overdrive — is applied automatically.

TALENTS, GEAR SETS AND EXOTICS
Switch on 70 combat effects — Glass Cannon, Vigilance, Striker's Battlegear, Heartbreaker, Hunter's Fury, Aces & Eights, Coyote's Mask, Lady Death and many more. Set stacks, pick Perfect variants or chest and backpack upgrades, and see right away how much each one adds to your DPS. Like in the game, each gear slot holds one talent.

SEE WHERE THE NUMBER COMES FROM
"Why this number" lists every multiplier, from weapon damage to crits and headshots. Compare all targets at a glance, or use the Mixed fight view with your own headshot rate, armor share and time out of cover.

MADE FOR PLAYERS
• Scan your Weapon Stats page with the camera or from a screenshot, and check every value before it is applied
• Enter values exactly as the game shows them — in English or German number format
• Pick your gun from 292 weapons to fill rate of fire, magazine and reload
• Four build slots to compare side by side, share as a link, or import from a djtickle calculator link
• DPS over time: watch stacking talents build up and reloads dip
• Accuracy, full-magazine damage, and the Redline, Deadeye and Vanguard overdrive events
• Tablets and foldables: results and inputs side by side, split at the fold
• Map of Washington DC
• Every formula source linked in the app
• Bold, high-contrast design over atmospheric gameplay videos, with support for large font sizes, TalkBack and Remove animations

DPS Calculator is a free fan project and open source. It is not affiliated with Ubisoft, Massive Entertainment or Red Storm. All trademarks belong to their respective owners and are used for informational purposes only.
```

**Release notes for 2.0.0 (1)** (500):

```
First Android release of DPS Calculator 2.0: the current Year 8 damage model, 70 talents, gear sets and exotics, the stats scan, four build slots with links that also open on iPhone, DPS over time, and a layout for tablets and foldables.
```

---

## Deutsch (de-DE)

**App-Name** (30): `DPS Calculator`

**Kurzbeschreibung** (80):

```
Waffenschaden & Build-Rechner: DPS, Talente, Sets, Exotics und jede Trefferart.
```

**Vollständige Beschreibung** (4000):

```
Wie viel Schaden macht dein Build wirklich? DPS Calculator macht aus den Werten deiner Waffenwerte-Seite Dauer-DPS, Burst-DPS und jede Trefferart – gegen Rüstung und Gesundheit, in und außerhalb der Deckung.

AUF DEM STAND DES AKTUELLEN SPIELS
Der Rechner nutzt das Community-Schadensmodell für Tom Clancy's The Division 2, Jahr 8 (Red Horizon): ein additiver Waffenschaden-Pool, Gesamtwaffenschaden und jeder verstärkte Bonus als eigener Multiplikator, kritischer und Kopfschussschaden addieren sich, und pro Treffer zählt Schaden an Rüstung oder an Gesundheit. Die Obergrenze der krit. Trefferchance von 60 % – 85 % während des Redline-Overdrives – wird automatisch berücksichtigt.

TALENTE, AUSRÜSTUNGSSETS UND EXOTICS
Schalte 70 Kampfeffekte ein – Glass Cannon, Vigilance, Striker's Battlegear, Heartbreaker, Hunter's Fury, Aces & Eights, Coyote's Mask, Lady Death und viele mehr. Stelle Stapel ein, wähle Perfect-Varianten oder Brust- und Rucksack-Upgrades und sieh sofort, wie viel jeder Effekt zu deinem DPS beiträgt. Wie im Spiel trägt jeder Ausrüstungsplatz ein Talent.

SIEH, WIE DIE ZAHL ENTSTEHT
„Wie die Zahl entsteht“ zeigt jeden Multiplikator, vom Waffenschaden bis zu Krits und Kopfschüssen. Vergleiche alle Ziele auf einen Blick oder nutze den gemischten Kampf mit deiner Kopfschussquote, deinem Rüstungsanteil und der Zeit außerhalb der Deckung.

FÜR SPIELERINNEN UND SPIELER GEMACHT
• Waffenwerte-Seite mit der Kamera oder aus einem Screenshot scannen und jeden Wert vor dem Übernehmen prüfen
• Werte genau so eingeben, wie das Spiel sie zeigt – im deutschen oder englischen Zahlenformat
• Waffe aus 292 Modellen wählen, um Feuerrate, Magazin und Nachladezeit auszufüllen
• Vier Build-Plätze zum direkten Vergleich, als Link teilen oder aus einem djtickle-Rechner-Link importieren
• DPS im Zeitverlauf: sieh, wie sich Stapel-Talente aufbauen und wo das Nachladen einbricht
• Trefferquote, Schaden pro volles Magazin und die Overdrive-Events Redline, Deadeye und Vanguard
• Tablets und Foldables: Ergebnisse und Eingaben nebeneinander, geteilt am Falz
• Karte von Washington DC
• Alle Quellen der Formel direkt in der App verlinkt
• Kräftiges Design mit hohem Kontrast über stimmungsvollen Gameplay-Videos, mit Unterstützung für große Schrift, TalkBack und „Animationen entfernen“

DPS Calculator ist ein kostenloses Fanprojekt und Open Source. Es steht in keiner Verbindung zu Ubisoft, Massive Entertainment oder Red Storm. Alle Marken gehören ihren jeweiligen Inhabern und werden nur zu Informationszwecken verwendet.
```

**Versionshinweise für 2.0.0 (1)** (500):

```
Erste Android-Version von DPS Calculator 2.0: aktuelles Schadensmodell aus Jahr 8, 70 Talente, Sets und Exotics, Werte-Scan, vier Build-Plätze mit Links, die auch auf dem iPhone öffnen, DPS im Zeitverlauf und ein Layout für Tablets und Foldables.
```

---

## Graphics

| Asset | Size | Source |
|---|---|---|
| App icon | 512 × 512 PNG, 32-bit | `Graphics/icon-512.png`, from `design/app-icon.png` |
| Feature graphic | 1024 × 500, 24-bit PNG, required | `Graphics/feature-graphic.png`: streets video frame, orange SHD logo, app name |
| Phone screenshots | 2–8, 9:16, 1080 × 1920 or larger | `Screenshots/phone/<lang>/`, 7 shots (below) |
| 7" and 10" tablet screenshots | optional, 16:9 landscape | `Screenshots/tablet/<lang>/`, 2560 × 1600, 5 shots (below) |

### Screenshots

The iOS App Store set, taken from the real app over its background video. `<lang>` is `en` (en-US)
or `de` (de-DE). Regenerate with `tool/play_screenshots.sh phone` and `tool/play_screenshots.sh
tablet` (the header of the script names the emulators).

| Phone, 1080 × 1920 | Tablet, 2560 × 1600 | Shows |
|---|---|---|
| `01-calculator` | `01-calculator` | Hero DPS and targets; on the tablet beside the weapon inputs |
| `02-breakdown` | `03-breakdown` | "Why this number" breakdown and all targets |
| `03-inputs` | — | Weapon inputs: scan, gun, class and base stats |
| `04-modifiers` | `02-modifiers` | Modifiers sheet with Glass Cannon and Vigilance active |
| `05-scenario` | — | Fight scenario sliders |
| `06-sources` | `05-sources` | Intel page with the formula sources |
| `07-dps-over-time` | `04-dps-over-time` | DPS over time: Striker's Battlegear stacks building up, reloads |
