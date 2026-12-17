# DPS Calculator for Android

Weapon damage calculator for Tom Clancy's The Division 2, Year 8: sustained and burst DPS, every
hit type against armor and health, 70 talents, gear sets and exotics, a stats scan, four build
slots and DPS over time. This is the Android port, in Flutter, of the iOS app
([Division2FanApp](https://github.com/ChristianDeckert/Division2FanApp)). Builds, saved data and
share links are interchangeable between the two.

A free fan project, not affiliated with Ubisoft, Massive Entertainment or Red Storm.

## Requirements

- Flutter 3.50 (stable), Dart 3.14
- Android SDK with platform 36; the app runs on Android 8.0 (API 26) and later

## Layout

| Path | What |
|---|---|
| `packages/damage_engine` | The damage model, pure Dart, ported 1:1 from the iOS `DamageEngine` package |
| `lib/app` | Bootstrap, app, shell with the three tabs, launch reveal |
| `lib/core` | Theme, shared widgets, l10n, router, settings, utilities |
| `lib/features` | calculator, modifiers, timeline, builds, scan, map, intel, media |
| `assets/` | Catalog JSON, fonts, videos and sounds, copied from the iOS repo |
| `design/` | Sources for the launcher icon, splash and store graphics (not bundled) |
| `tool/` | `sync_data.sh` (assets from the iOS repo), `xcstrings_to_arb.py` (strings) |
| `docs/PORTING.md` | Conventions and rules for working on the port |
| `docs/PlayStore/` | Play listing texts (EN/DE), graphics and screenshots |

## Run and test

```sh
flutter run                                  # debug on a device or emulator
flutter analyze
flutter test                                 # app tests
(cd packages/damage_engine && dart test)     # engine tests, incl. the djtickle validation scenarios
flutter test integration_test/screen_tour_test.dart -d <device> --dart-define=SKIP_LAUNCH_REVEAL=true
tool/play_screenshots.sh phone|tablet [en] [de]   # Google Play screenshots on the emulator
```

The screen tour walks every screen and fails on any Flutter error or overflow. Add
`--dart-define=TOUR_LOCALE=de` for German and `--dart-define=TOUR_TEXT_SCALE=2.0` for the largest
text size. Like every `flutter test` on a device, it uninstalls the app at the end.

Debug options: `--dart-define=SKIP_LAUNCH_REVEAL=true` skips the 3-second video showcase,
`--dart-define=SCAN_STATS_SAMPLE=true` lets the stats scan use a built-in sample.

## Data and strings from the iOS repo

The iOS repo stays the single source for the catalogs, fonts, media and strings:

```sh
tool/sync_data.sh /path/to/DPSCalc                      # assets
python3 -I tool/xcstrings_to_arb.py && flutter gen-l10n # strings; fails on a missing German string
```

Android-only strings live in `tool/l10n_android/*.json`.

## Release

1. Once: run `tool/create_upload_key.sh` in a terminal. It asks for a password and a certificate
   name, creates the upload keystore at `~/.android-keys/dpscalculator-upload.jks` (outside the
   repository) and writes `android/key.properties` (git-ignored, mode 600). Back up the keystore
   and the password. Without `key.properties` a release build stops with an error.
2. Raise `version` in `pubspec.yaml` (`2.0.0+1` → name `2.0.0`, version code 1).
3. `flutter build appbundle --release` → `build/app/outputs/bundle/release/app-release.aab`,
   which goes to Play. Store texts, App content answers and graphics: `docs/PlayStore/Listing.md`.

For a local release test without the upload key:
`flutter build apk --release --android-project-arg=debugSignedRelease=true` (Play rejects it).
