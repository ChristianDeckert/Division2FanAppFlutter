set shell := ["bash", "-euo", "pipefail", "-c"]

package := "com.christiandeckertapps.dpscalculator"
# The Kotlin namespace differs from the application id, so the short form `/.MainActivity` would
# point at a class that does not exist.
activity := package + "/com.christiandeckertapps.dps_calculator.MainActivity"
apk_dir := "build/app/outputs/flutter-apk"

# ── Hard-wired targets ───────────────────────────────────────────────────────
#   pixel4xl  Pixel 4 XL, Android 13, real phone (USB or Wi-Fi debugging)
#   phone     DPSCalc_Phone_API_36, Pixel 8 profile, 1080 × 2400
#   pixel6    Pixel_6_API_36, 1080 × 2400
#   fold      Pixel_Fold_API_36, Pixel 9 Pro Fold, 2076 × 2152 unfolded
#   tablet    Pixel_Tablet_API_36, 2560 × 1600
targets := "pixel4xl phone pixel6 fold tablet"
# Matched against ro.serialno, so the phone is found over Wi-Fi debugging too, where adb lists it
# by IP address.
pixel4xl_serial := "9A161FFBA001EC"
avd_phone := "DPSCalc_Phone_API_36"
avd_pixel6 := "Pixel_6_API_36"
avd_fold := "Pixel_Fold_API_36"
avd_tablet := "Pixel_Tablet_API_36"

# Target when a recipe gets none, e.g. `DEVICE=pixel4xl just debug`
device := env("DEVICE", "phone")

# Without android/key.properties, release builds are signed with this Mac's debug key: fine for
# installing on the test devices, rejected by Play.
has_upload_key := path_exists(justfile_directory() / "android/key.properties")
debug_signing := if has_upload_key == "true" { "" } else { "--android-project-arg=debugSignedRelease=true" }

[private]
default:
    @just --list --unsorted

# ── Setup ────────────────────────────────────────────────────────────────────

# Fetch the dependencies of the app and of packages/damage_engine
[group('setup')]
get:
    flutter pub get
    cd packages/damage_engine && dart pub get

# Show dependencies with newer versions
[group('setup')]
outdated:
    flutter pub outdated

# Upgrade dependencies within the pubspec constraints
[group('setup')]
upgrade:
    flutter pub upgrade
    cd packages/damage_engine && dart pub upgrade

# Regenerate the ARB files from the iOS string catalog and the Dart localizations
[group('setup')]
l10n repo="":
    python3 -I tool/xcstrings_to_arb.py {{ if repo == "" { "" } else { quote(repo) } }}
    flutter gen-l10n

# Copy game data, fonts, sounds, images and videos from the iOS repo (needs ffmpeg)
[group('setup')]
sync-data repo="":
    tool/sync_data.sh {{ if repo == "" { "" } else { quote(repo) } }}

# Check the Flutter, Android SDK and device setup
[group('setup')]
doctor:
    flutter doctor -v

# Remove all build output
[group('setup')]
clean:
    flutter clean

# ── Quality ──────────────────────────────────────────────────────────────────

# Static analysis (app and damage_engine)
[group('quality')]
analyze:
    flutter analyze

# Unit tests of damage_engine, and of the app once test/ exists
[group('quality')]
test:
    cd packages/damage_engine && dart test
    if [[ -d test ]]; then flutter test; else echo "No app tests: test/ does not exist"; fi

# Analyze and test
[group('quality')]
check: analyze test

# Apply the analyzer's automatic fixes
[group('quality')]
fix:
    dart fix --apply

# ── Build ────────────────────────────────────────────────────────────────────

# Build an APK for all ABIs into build/app/outputs/flutter-apk/ (mode: debug|profile|release)
[group('build')]
apk mode="release": (_signing-note mode)
    flutter build apk --{{ mode }} {{ if mode == "release" { debug_signing } else { "" } }}
    ls -lh {{ apk_dir }}/app-{{ mode }}.apk

# Play takes each version code only once: raise it in pubspec.yaml or pass it here.
# Build the Play App Bundle (needs android/key.properties); build_number overrides pubspec's, e.g. `just bundle 2`
[group('build')]
bundle build_number="":
    flutter build appbundle --release {{ if build_number == "" { "" } else { "--build-number " + build_number } }}
    @echo "Bundle: build/app/outputs/bundle/release/app-release.aab"
    @echo "R8 map: build/app/outputs/mapping/release/mapping.txt (upload with the bundle for readable crashes)"

# Break down the arm64 release APK's size and open it in DevTools
[group('build')]
size: (_signing-note "release")
    flutter build apk --release --target-platform android-arm64 --analyze-size {{ debug_signing }}

# ── Run and deploy (target: pixel4xl | phone | pixel6 | fold | tablet) ───────

# List the hard-wired targets and whether they are connected or running
[group('run')]
devices:
    #!/usr/bin/env bash
    set -euo pipefail
    for target in {{ targets }}; do
        if serial="$({{ just_executable() }} _serial "$target" false 2>/dev/null)"; then
            printf '%-9s %s\n' "$target" "online ($serial)"
        else
            printf '%-9s %s\n' "$target" "offline"
        fi
    done

# Run with hot reload and DevTools; boots the emulator if needed
[group('run')]
debug target=device:
    flutter run --debug -d "$({{ just_executable() }} _serial {{ target }})"

# Run in profile mode for performance work (real phones only: Flutter refuses it on emulators)
[group('run')]
profile target="pixel4xl":
    #!/usr/bin/env bash
    set -euo pipefail
    if [[ "{{ target }}" != pixel4xl ]]; then
        echo "Profile mode needs a real phone; Flutter refuses it on emulators: just profile pixel4xl" >&2
        exit 1
    fi
    flutter run --profile -d "$({{ just_executable() }} _serial {{ target }})"

# Build, update in place and launch without a debugger; keeps the app's data (mode: debug|profile|release)
[group('run')]
deploy target=device mode="release": (_signing-note mode)
    #!/usr/bin/env bash
    set -euo pipefail
    serial="$({{ just_executable() }} _serial {{ target }})"
    {{ just_executable() }} _build-arm64 {{ mode }}
    {{ just_executable() }} _install {{ mode }} "$serial"

# Build once and install on every hard-wired target that is online; boots none
[group('run')]
deploy-all mode="release": (_signing-note mode)
    #!/usr/bin/env bash
    set -euo pipefail
    serials=()
    for target in {{ targets }}; do
        if serial="$({{ just_executable() }} _serial "$target" false 2>/dev/null)"; then
            serials+=("$serial")
        fi
    done
    if (( ${#serials[@]} == 0 )); then
        echo "No hard-wired target is online (just devices)" >&2
        exit 1
    fi
    {{ just_executable() }} _build-arm64 {{ mode }}
    for serial in "${serials[@]}"; do
        {{ just_executable() }} _install {{ mode }} "$serial"
    done

# Attach hot reload and DevTools to the debug build already running, e.g. after `just deploy fold debug`
[group('run')]
attach target=device:
    flutter attach -d "$({{ just_executable() }} _serial {{ target }} false)"

# ── Emulators ────────────────────────────────────────────────────────────────

# Start the target's emulator unless it runs, and wait until it has booted
[group('emulator')]
emu-boot target=device:
    @{{ just_executable() }} _serial {{ target }} >/dev/null

# Shut down the target's emulator
[group('emulator')]
emu-stop target=device:
    adb -s "$({{ just_executable() }} _serial {{ target }} false)" emu kill

# Shut down every running emulator
[group('emulator')]
emu-stop-all:
    #!/usr/bin/env bash
    set -euo pipefail
    serials="$(adb devices | awk '$1 ~ /^emulator-/ { print $1 }')"
    if [[ -z "$serials" ]]; then
        echo "No emulator is running"
        exit 0
    fi
    for serial in $serials; do
        adb -s "$serial" emu kill
    done

# ── App on a target ──────────────────────────────────────────────────────────

# Follow the running app's logcat output (Flutter prints and native logs)
[group('app')]
logs target=device:
    #!/usr/bin/env bash
    set -euo pipefail
    serial="$({{ just_executable() }} _serial {{ target }} false)"
    pid="$(adb -s "$serial" shell pidof -s {{ package }} | tr -d '\r' || true)"
    if [[ -z "$pid" ]]; then
        echo "The app is not running on {{ target }} ($serial)" >&2
        exit 1
    fi
    adb -s "$serial" logcat --pid="$pid"

# Save a screenshot into build/screenshots/
[group('app')]
screenshot target=device:
    #!/usr/bin/env bash
    set -euo pipefail
    serial="$({{ just_executable() }} _serial {{ target }} false)"
    mkdir -p build/screenshots
    file="build/screenshots/{{ target }}-$(date +%Y%m%d-%H%M%S).png"
    adb -s "$serial" exec-out screencap -p > "$file"
    echo "$file"

# Launch the installed app
[group('app')]
launch target=device:
    adb -s "$({{ just_executable() }} _serial {{ target }})" shell am start -n {{ activity }}

# Force-stop the app
[group('app')]
stop target=device:
    adb -s "$({{ just_executable() }} _serial {{ target }} false)" shell am force-stop {{ package }}

# Delete the app's data and settings (saved builds included), as after a fresh install
[group('app')]
clear-data target=device:
    adb -s "$({{ just_executable() }} _serial {{ target }} false)" shell pm clear {{ package }}

# Uninstall the app
[group('app')]
uninstall target=device:
    adb -s "$({{ just_executable() }} _serial {{ target }} false)" uninstall {{ package }}

# ── Shortcuts per target ─────────────────────────────────────────────────────

# Pixel 4 XL: run with hot reload
[group('pixel4xl')]
debug-pixel4xl: (debug "pixel4xl")

# Pixel 4 XL: build, install and launch (mode: debug|profile|release)
[group('pixel4xl')]
deploy-pixel4xl mode="release": (deploy "pixel4xl" mode)

# Pixel 4 XL: run in profile mode
[group('pixel4xl')]
profile-pixel4xl: (profile "pixel4xl")

# DPSCalc phone emulator: run with hot reload
[group('phone')]
debug-phone: (debug "phone")

# DPSCalc phone emulator: build, install and launch (mode: debug|profile|release)
[group('phone')]
deploy-phone mode="release": (deploy "phone" mode)

# Pixel 6 emulator: run with hot reload
[group('pixel6')]
debug-pixel6: (debug "pixel6")

# Pixel 6 emulator: build, install and launch (mode: debug|profile|release)
[group('pixel6')]
deploy-pixel6 mode="release": (deploy "pixel6" mode)

# Pixel Fold emulator: run with hot reload
[group('fold')]
debug-fold: (debug "fold")

# Pixel Fold emulator: build, install and launch (mode: debug|profile|release)
[group('fold')]
deploy-fold mode="release": (deploy "fold" mode)

# Pixel Tablet emulator: run with hot reload
[group('tablet')]
debug-tablet: (debug "tablet")

# Pixel Tablet emulator: build, install and launch (mode: debug|profile|release)
[group('tablet')]
deploy-tablet mode="release": (deploy "tablet" mode)

# ── Helpers ──────────────────────────────────────────────────────────────────

# Prints the adb serial of a hard-wired target. An emulator that is not running is booted when
# boot is true; otherwise the recipe fails, like it does for a phone that is not connected.
[private]
_serial target boot="true":
    #!/usr/bin/env bash
    set -euo pipefail
    avd="" phone=""
    case "{{ target }}" in
        pixel4xl) phone="{{ pixel4xl_serial }}" ;;
        phone) avd="{{ avd_phone }}" ;;
        pixel6) avd="{{ avd_pixel6 }}" ;;
        fold) avd="{{ avd_fold }}" ;;
        tablet) avd="{{ avd_tablet }}" ;;
        *) echo "Unknown target '{{ target }}'; one of: {{ targets }}" >&2; exit 1 ;;
    esac
    lookup() {
        local serial
        for serial in $(adb devices | awk 'NR > 1 && $2 == "device" { print $1 }'); do
            if [[ -n "$avd" ]]; then
                [[ "$serial" == emulator-* ]] || continue
                if [[ "$(adb -s "$serial" emu avd name 2>/dev/null | head -1 | tr -d '\r')" == "$avd" ]]; then
                    echo "$serial"
                    return
                fi
            elif [[ "$(adb -s "$serial" shell getprop ro.serialno 2>/dev/null | tr -d '\r')" == "$phone" ]]; then
                echo "$serial"
                return
            fi
        done
    }
    serial="$(lookup)"
    if [[ -n "$serial" ]]; then
        echo "$serial"
        exit 0
    fi
    if [[ -n "$phone" ]]; then
        echo "{{ target }} ($phone) is not connected: plug it in and allow USB debugging" >&2
        exit 1
    fi
    if [[ "{{ boot }}" != true ]]; then
        echo "The $avd emulator is not running: just emu-boot {{ target }}" >&2
        exit 1
    fi
    echo "Booting $avd …" >&2
    flutter emulators --launch "$avd" >&2
    for _ in $(seq 1 120); do
        serial="$(lookup)"
        if [[ -n "$serial" && "$(adb -s "$serial" shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" == 1 ]]; then
            echo "$avd booted as $serial" >&2
            echo "$serial"
            exit 0
        fi
        sleep 2
    done
    echo "The $avd emulator did not finish booting within 240 s" >&2
    exit 1

# Every hard-wired target is arm64, so device builds skip the other ABIs.
[private]
_build-arm64 mode:
    flutter build apk --{{ mode }} --target-platform android-arm64 {{ if mode == "release" { debug_signing } else { "" } }}

# `adb install -r` keeps the app's data; `flutter install` uninstalls first and would wipe it.
[private]
_install mode serial:
    adb -s "{{ serial }}" install -r {{ apk_dir }}/app-{{ mode }}.apk
    adb -s "{{ serial }}" shell am start -n {{ activity }}

[private]
_signing-note mode:
    #!/usr/bin/env bash
    if [[ "{{ mode }}" == release && "{{ has_upload_key }}" != true ]]; then
        echo "Note: no android/key.properties, so this release build is signed with the debug key (Play rejects it)." >&2
    fi
