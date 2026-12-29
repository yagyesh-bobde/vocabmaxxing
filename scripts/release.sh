#!/bin/zsh
# Makes "build/Vocabmaxxing.zip" and "build/Vocabmaxxing.dmg": they work on Apple and Intel Macs, signed, and checked by Apple.
# GitHub runs this for every new version, see .github/workflows/release.yml.
# Needs a "Developer ID Application" certificate and a saved notarytool login:
#   xcrun notarytool store-credentials vocabmaxxing
set -e
cd "${0:A:h}/.."
app="build/Vocabmaxxing.app"
zip="build/Vocabmaxxing.zip"
export ARCHS="arm64 x86_64"
export SIGN_ID="${SIGN_ID:-Developer ID Application}"

./scripts/build.sh
rm -f "$zip"
ditto -c -k --norsrc --keepParent "$app" "$zip"
./scripts/notarize.sh "$zip"
# Attach Apple's approval to the app, so it also opens without internet.
xcrun stapler staple "$app"
rm "$zip"
ditto -c -k --norsrc --keepParent "$app" "$zip"
spctl --assess --type execute --verbose "$app"
echo "Made $zip ($(($(stat -f %z "$zip") / 1024)) KB)"
./scripts/dmg.sh
