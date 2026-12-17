#!/usr/bin/env bash
# Takes the Google Play screenshots on an emulator: runs integration_test/screenshot_tour_test.dart,
# follows logcat and captures the whole screen (status bar and background video included) with
# `adb exec-out screencap` each time the test announces a state with SCREENSHOT:<name>.
#
#   tool/play_screenshots.sh phone [en] [de]    DPSCalc_Phone_API_36, 1080 × 1920
#   tool/play_screenshots.sh tablet [en] [de]   Pixel_Tablet_API_36, 2560 × 1600 landscape
#
# Without languages it takes both. The emulator must be running; boot it with
#   ~/Library/Android/sdk/emulator/emulator -avd <avd> -no-snapshot-save -no-boot-anim &
# Output: docs/PlayStore/Screenshots/<phone|tablet>/<lang>/NN-name.png, 24-bit PNG without alpha as
# Play asks (needs ffmpeg). While it runs, the status bar is in SystemUI demo mode (9:41, full
# battery, Wi-Fi) and the phone's screen is 1080 × 1920, since Play rejects screenshots longer than
# 2:1; both are put back when the script ends, failed or not. A language's previous screenshots are
# replaced only once its whole new set is there. Like every `flutter test` on a device, the run
# uninstalls the app from the emulator at the end.
set -euo pipefail

cd "$(dirname "$0")/.."

adb="${ANDROID_HOME:-$HOME/Library/Android/sdk}/platform-tools/adb"

usage() {
  awk 'NR > 1 && /^#/ { sub(/^# ?/, ""); print; next } NR > 1 { exit }' "$0" >&2
  exit 2
}

device="${1:-}"
[[ $# -gt 0 ]] && shift
languages=("$@")
[[ ${#languages[@]} -eq 0 ]] && languages=(en de)

case "$device" in
  phone)
    avd=DPSCalc_Phone_API_36
    screen_size=1080x1920
    expected_size="1080 x 1920"
    names=(01-calculator 02-breakdown 03-inputs 04-modifiers 05-scenario 06-sources 07-dps-over-time)
    ;;
  tablet)
    avd=Pixel_Tablet_API_36
    screen_size=""
    expected_size="2560 x 1600"
    names=(01-calculator 02-modifiers 03-breakdown 04-dps-over-time 05-sources)
    ;;
  *) usage ;;
esac
for language in "${languages[@]}"; do
  [[ "$language" == en || "$language" == de ]] || usage
done
command -v ffmpeg > /dev/null || { echo "ffmpeg is needed to store the screenshots without alpha" >&2; exit 1; }

# Only an emulator running this AVD: never a phone on USB or another project's emulator.
serial=""
for candidate in $("$adb" devices | awk 'NR > 1 && $2 == "device" && $1 ~ /^emulator-/ { print $1 }'); do
  if [[ "$("$adb" -s "$candidate" emu avd name 2>/dev/null | head -1 | tr -d '\r')" == "$avd" ]]; then
    serial="$candidate"
    break
  fi
done
if [[ -z "$serial" ]]; then
  echo "The $avd emulator is not running. Boot it with:" >&2
  echo "  ~/Library/Android/sdk/emulator/emulator -avd $avd -no-snapshot-save -no-boot-anim &" >&2
  exit 1
fi
echo "Using $avd as $serial"

device_shell() { "$adb" -s "$serial" shell "$@"; }
demo() { device_shell am broadcast -a com.android.systemui.demo -e command "$@" > /dev/null; }

work="$(mktemp -d)"
reader_pid=""
stop_reader() {
  if [[ -n "$reader_pid" ]]; then
    pkill -P "$reader_pid" 2> /dev/null || true
    kill "$reader_pid" 2> /dev/null || true
    wait "$reader_pid" 2> /dev/null || true
    reader_pid=""
  fi
}

demo_allowed_before="$(device_shell settings get global sysui_demo_allowed | tr -d '\r')"
restore_device() {
  stop_reader
  rm -rf "$work"
  demo exit || echo "Leaving demo mode failed" >&2
  if [[ "$demo_allowed_before" == null ]]; then
    device_shell settings delete global sysui_demo_allowed > /dev/null || echo "Resetting sysui_demo_allowed failed" >&2
  else
    device_shell settings put global sysui_demo_allowed "$demo_allowed_before" || echo "Resetting sysui_demo_allowed failed" >&2
  fi
  if [[ -n "$screen_size" ]]; then
    device_shell wm size reset || echo "wm size reset failed: run it by hand on $serial" >&2
  fi
}
trap restore_device EXIT
trap 'exit 130' INT TERM

if [[ -n "$screen_size" ]]; then
  device_shell wm size "$screen_size"
fi
device_shell settings put global sysui_demo_allowed 1
demo enter
demo clock -e hhmm 0941
demo battery -e level 100 -e plugged false -e powersave false
demo network -e wifi show -e level 4 -e fully true
demo network -e mobile hide
demo network -e airplane hide
demo notifications -e visible false
demo status -e bluetooth hide -e location hide -e alarm hide -e volume hide -e mute hide -e speakerphone hide -e tty hide -e eri hide -e sync hide -e zen hide

failed=0
for language in "${languages[@]}"; do
  out="docs/PlayStore/Screenshots/$device/$language"
  shots="$work/$language"
  mkdir -p "$shots"
  echo "── $device $language → $out"

  "$adb" -s "$serial" logcat -c
  (
    "$adb" -s "$serial" logcat -v raw -s flutter:I | while IFS= read -r line; do
      line="${line%$'\r'}"
      [[ "$line" == SCREENSHOT:* ]] || continue
      name="${line#SCREENSHOT:}"
      if "$adb" -s "$serial" exec-out screencap -p > "$shots/$name.png"; then
        echo "Captured $name"
      else
        echo "Capturing $name failed" >&2
        rm -f "$shots/$name.png"
      fi
    done
  ) &
  reader_pid=$!

  language_failed=0
  if ! flutter test integration_test/screenshot_tour_test.dart -d "$serial" \
    --dart-define=SKIP_LAUNCH_REVEAL=true --dart-define=SCREENSHOT_LOCALE="$language"; then
    echo "The screenshot test failed for $language" >&2
    language_failed=1
  fi
  # The last capture may still be writing.
  sleep 2
  stop_reader

  for name in "${names[@]}"; do
    file="$shots/$name.png"
    if [[ ! -s "$file" ]]; then
      echo "Missing: $name" >&2
      language_failed=1
      continue
    fi
    # screencap writes RGBA; Play takes JPEG or 24-bit PNG.
    ffmpeg -loglevel error -y -i "$file" -pix_fmt rgb24 "$shots/$name.rgb.png"
    mv "$shots/$name.rgb.png" "$file"
    if ! file "$file" | grep -q "$expected_size, 8-bit/color RGB,"; then
      echo "Expected a $expected_size RGB PNG: $(file "$file")" >&2
      language_failed=1
    fi
  done

  if [[ $language_failed -eq 0 ]]; then
    mkdir -p "$out"
    rm -f "$out"/*.png
    for name in "${names[@]}"; do
      mv "$shots/$name.png" "$out/$name.png"
    done
    echo "Saved ${#names[@]} screenshots in $out"
  else
    echo "Kept the previous screenshots in $out" >&2
    failed=1
  fi
done

exit "$failed"
