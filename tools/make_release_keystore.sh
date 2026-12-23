#!/usr/bin/env bash
# Creates the Android release keystore once and stores it as GitHub secrets for build.yml.
# Every APK must be signed with this same key, or Android refuses updates: back it up.
# Usage: tools/make_release_keystore.sh [keystore path]   (needs keytool and an authenticated gh)
set -euo pipefail
cd "$(dirname "$0")/.."
ks=${1:-$HOME/.android/roulibrr-release.keystore}
alias=roulibrr

command -v keytool > /dev/null || { echo "keytool not found (nix-shell -p jdk17)"; exit 1; }
command -v gh > /dev/null || { echo "gh not found (nix-shell -p gh, then gh auth login)"; exit 1; }
[ -e "$ks" ] && { echo "$ks already exists: refusing to overwrite the release key"; exit 1; }

read -rsp "Keystore password (6+ chars): " pw; echo
read -rsp "Again: " pw2; echo
[ "$pw" = "$pw2" ] || { echo "passwords differ"; exit 1; }
[ ${#pw} -ge 6 ] || { echo "password too short"; exit 1; }

mkdir -p "$(dirname "$ks")"
# PKCS12 keystores use one password for the store and the key.
keytool -genkeypair -keystore "$ks" -alias "$alias" -keyalg RSA -keysize 2048 -validity 10000 \
  -storepass "$pw" -keypass "$pw" -dname "CN=Roulibrr"
chmod 600 "$ks"

base64 -w0 "$ks" | gh secret set ANDROID_KEYSTORE_BASE64
gh secret set ANDROID_KEYSTORE_USER --body "$alias"
printf %s "$pw" | gh secret set ANDROID_KEYSTORE_PASSWORD

cat <<EOF

Done. Keystore: $ks, secrets set on $(gh repo view --json nameWithOwner -q .nameWithOwner).
Back up the keystore and its password now: losing either means no more updates for installed apps.
For release-signed local exports (just export Android), set:
  export GODOT_ANDROID_KEYSTORE_RELEASE_PATH=$ks
  export GODOT_ANDROID_KEYSTORE_RELEASE_USER=$alias
  export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=...
EOF
