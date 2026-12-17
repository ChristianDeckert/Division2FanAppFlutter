#!/usr/bin/env bash
#
# Creates the upload key for Google Play and android/key.properties, which the release build reads.
# Run it yourself in a terminal: it asks for the key's password, and the password is only written
# to android/key.properties (git-ignored, readable only by you).
#
# Usage: tool/create_upload_key.sh [keystore path]
#        (default: ~/.android-keys/dpscalculator-upload.jks, outside the repository)

set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
keystore="${1:-$HOME/.android-keys/dpscalculator-upload.jks}"
properties="$root/android/key.properties"

for existing in "$keystore" "$properties"; do
    if [ -e "$existing" ]; then
        echo "error: $existing already exists; not overwriting it." >&2
        exit 1
    fi
done
command -v keytool >/dev/null || { echo "error: keytool not found (install a JDK)" >&2; exit 1; }
[ -t 0 ] || { echo "error: run this in a terminal; it asks for a password" >&2; exit 1; }

read -r -s -p "Password for the upload key (at least 8 characters): " password; echo
read -r -s -p "Repeat the password: " repeated; echo
if [ "$password" != "$repeated" ]; then echo "error: the passwords differ" >&2; exit 1; fi
if [ ${#password} -lt 8 ]; then echo "error: the password is too short" >&2; exit 1; fi
read -r -p "Name on the upload certificate (e.g. your name or company): " owner
[ -n "$owner" ] || { echo "error: a name is needed" >&2; exit 1; }
# keytool's distinguished name treats these characters as syntax.
owner_escaped="$(printf '%s' "$owner" | sed 's/[\\,+="<>;#]/\\&/g')"

mkdir -p "$(dirname "$keystore")"
chmod 700 "$(dirname "$keystore")"
export DPS_UPLOAD_KEY_PASSWORD="$password"
keytool -genkeypair -keystore "$keystore" -storetype PKCS12 -alias upload \
    -keyalg RSA -keysize 4096 -validity 10000 -dname "CN=$owner_escaped" \
    -storepass:env DPS_UPLOAD_KEY_PASSWORD -keypass:env DPS_UPLOAD_KEY_PASSWORD
chmod 600 "$keystore"

umask 077
cat > "$properties" <<PROPERTIES
storeFile=$keystore
storePassword=$password
keyAlias=upload
keyPassword=$password
PROPERTIES
chmod 600 "$properties"

echo
echo "Created the upload key $keystore and $properties."
keytool -list -v -keystore "$keystore" -alias upload -storepass:env DPS_UPLOAD_KEY_PASSWORD \
    | grep -E 'Owner|Valid|SHA256:'
unset DPS_UPLOAD_KEY_PASSWORD password repeated
echo
echo "Now save the keystore file and its password in your password manager or another backup."
echo "Without them you can't publish updates until Google resets the upload key."
