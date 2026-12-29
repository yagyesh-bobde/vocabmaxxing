#!/bin/zsh
# Builds "build/Vocabmaxxing.app".
set -e
cd "${0:A:h}/.."
app="build/Vocabmaxxing.app"

swift build -c release --product Vocabmaxxing
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$(swift build -c release --show-bin-path)/Vocabmaxxing" "$app/Contents/MacOS/Vocabmaxxing"
cp Resources/Info.plist "$app/Contents/"
cp -R Resources/Pop.wav Resources/Topics "$app/Contents/Resources/"
strip "$app/Contents/MacOS/Vocabmaxxing" 2>/dev/null
codesign --force --sign - "$app" 2>/dev/null
echo "Built $app ($(du -sk "$app" | cut -f1) KB)"
