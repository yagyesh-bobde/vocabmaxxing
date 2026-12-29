#!/bin/zsh
# Puts the approved "build/Vocabmaxxing.app" in "build/Vocabmaxxing.dmg", then signs it and gets it approved too.
# release.sh runs this. Resources/dmg-layout is the saved look of the window, made by Finder.
set -e
cd "${0:A:h}/.."
app="build/Vocabmaxxing.app"
dmg="build/Vocabmaxxing.dmg"
draft="build/draft.dmg"
folder="build/dmg"
mount="$PWD/build/mount"

rm -rf "$dmg" "$draft" "$folder"
mkdir -p "$folder" "$mount"
ditto "$app" "$folder/Vocabmaxxing.app"
ln -s /Applications "$folder/Applications"
cp Resources/dmg-layout "$folder/.DS_Store"
cp Resources/AppIcon.icns "$folder/.VolumeIcon.icns"

hdiutil create -quiet -volname Vocabmaxxing -srcfolder "$folder" -fs HFS+ -format UDRW -size 8m "$draft"
hdiutil attach -quiet -nobrowse -noautoopen -mountpoint "$mount" "$draft"
trap 'hdiutil detach -quiet "$mount" 2>/dev/null || true' EXIT
# Tells Finder to use the icon.
xattr -wx com.apple.FinderInfo "0000000000000000040000000000000000000000000000000000000000000000" "$mount"
rm -rf "$mount/.fseventsd" "$mount/.Trashes"
sync
hdiutil detach -quiet "$mount"
trap - EXIT

hdiutil convert -quiet "$draft" -format ULMO -o "$dmg"
rm -rf "$draft" "$folder" "$mount"
[[ "$1" == draft ]] && exit # to look at it without Apple's check
codesign --timestamp --sign "${SIGN_ID:-Developer ID Application}" "$dmg"
./scripts/notarize.sh "$dmg"
xcrun stapler staple "$dmg"
spctl --assess --type open --context context:primary-signature --verbose "$dmg"
echo "Made $dmg ($(($(stat -f %z "$dmg") / 1024)) KB)"
