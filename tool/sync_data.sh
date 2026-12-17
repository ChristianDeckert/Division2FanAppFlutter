#!/usr/bin/env bash
#
# Copies the game data, fonts, sounds, images and videos from the iOS repo, which stays the
# single source of truth for them. Run it after the data changes there.
#
# Usage: tool/sync_data.sh [path to the DPSCalc repo]   (default: $DPSCALC_REPO or
#        /Volumes/Workspace/Workspace/DPSCalc)
# Needs ffmpeg for the videos.

set -euo pipefail

ios="${1:-${DPSCALC_REPO:-/Volumes/Workspace/Workspace/DPSCalc}}"
root="$(cd "$(dirname "$0")/.." && pwd)"
resources="$ios/DPSCalculator/Resources"
engine="$ios/Packages/DamageEngine/Sources/DamageEngine/Resources"

if [ ! -d "$resources" ] || [ ! -d "$engine" ]; then
    echo "error: $ios doesn't look like the DPSCalc repo" >&2
    exit 1
fi
command -v ffmpeg >/dev/null || { echo "error: ffmpeg is needed for the videos" >&2; exit 1; }

mkdir -p "$root/assets/data" "$root/assets/fonts" "$root/assets/media" "$root/assets/images" "$root/design"

cp "$engine/modifiers.json" "$engine/weapons.json" "$root/assets/data/"
cp "$resources/Fonts/Borda-Bold.ttf" "$resources/Fonts/Borda-ExtraBold.ttf" "$root/assets/fonts/"
cp "$resources/Media/"*.mp3 "$root/assets/media/"
cp "$resources/Assets.xcassets/image-division-logo.imageset/image-division-logo.png" "$root/assets/images/"
cp "$resources/Assets.xcassets/LaunchLogo.imageset/LaunchLogo@3x.png" "$root/design/launch-logo.png"
cp "$resources/Assets.xcassets/AppIcon.appiconset/AppIcon_1024.png" "$root/design/app-icon.png"

# The iOS videos are HEVC in QuickTime files. Android plays HEVC from MP4, so the streams are
# copied into an MP4 container without re-encoding.
for video in "$resources/Media/"*.mov; do
    name="$(basename "$video" .mov)"
    ffmpeg -loglevel error -y -i "$video" -map 0:v:0 -c copy -tag:v hvc1 -movflags +faststart \
        "$root/assets/media/$name.mp4"
done

echo "Synced from $ios:"
find "$root/assets" -type f | sed "s#$root/##" | sort
