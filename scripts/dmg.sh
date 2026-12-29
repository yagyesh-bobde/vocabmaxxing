#!/bin/zsh
# Puts the approved "build/Vocabmaxxing.app" in "build/Vocabmaxxing.dmg", then signs it and gets it approved too.
# release.sh runs this. It arranges the window with Finder, so macOS may ask for permission the first time.
set -e
cd "${0:A:h}/.."
app="build/Vocabmaxxing.app"
dmg="build/Vocabmaxxing.dmg"
draft="build/draft.dmg"
folder="build/dmg"
mount="/Volumes/Vocabmaxxing"

if [[ -e "$mount" ]]; then
  echo "Eject \"Vocabmaxxing\" in Finder first."
  exit 1
fi
rm -rf "$dmg" "$draft" "$folder"
mkdir "$folder"
ditto "$app" "$folder/Vocabmaxxing.app"
ln -s /Applications "$folder/Applications"

hdiutil create -quiet -volname Vocabmaxxing -srcfolder "$folder" -fs HFS+ -format UDRW -size 8m "$draft"
hdiutil attach -quiet -noautoopen "$draft"
trap 'hdiutil detach -quiet "$mount" 2>/dev/null || true' EXIT
osascript <<'S'
tell application "Finder"
  tell disk "Vocabmaxxing"
    open
    set win to container window
    set current view of win to icon view
    set toolbar visible of win to false
    set statusbar visible of win to false
    set bounds of win to {300, 200, 840, 540}
    set options to icon view options of win
    set arrangement of options to not arranged
    set icon size of options to 128
    set text size of options to 13
    set position of item "Vocabmaxxing.app" of win to {150, 145}
    set position of item "Applications" of win to {390, 145}
    update without registering applications
    delay 1
    close
  end tell
end tell
S
for try in {1..20}; do [[ -s "$mount/.DS_Store" ]] && break; sleep 0.5; done
# After Finder is done, because it removes the disk's icon while arranging the window.
cp Resources/AppIcon.icns "$mount/.VolumeIcon.icns"
xattr -wx com.apple.FinderInfo "0000000000000000040000000000000000000000000000000000000000000000" "$mount"
rm -rf "$mount/.fseventsd" "$mount/.Trashes"
sync
hdiutil detach -quiet "$mount"
trap - EXIT

hdiutil convert -quiet "$draft" -format ULMO -o "$dmg"
rm -rf "$draft" "$folder"
codesign --timestamp --sign "${SIGN_ID:-Developer ID Application}" "$dmg"
xcrun notarytool submit "$dmg" --keychain-profile "${NOTARY_PROFILE:-vocabmaxxing}" --wait
xcrun stapler staple "$dmg"
spctl --assess --type open --context context:primary-signature --verbose "$dmg"
echo "Made $dmg ($(($(stat -f %z "$dmg") / 1024)) KB)"
