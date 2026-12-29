#!/bin/zsh
# Builds "build/Right Word.app".
set -e
cd "${0:A:h}/.."
app="build/Right Word.app"

swift build -c release --product RightWord
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$(swift build -c release --show-bin-path)/RightWord" "$app/Contents/MacOS/RightWord"
cp Resources/Info.plist "$app/Contents/"
cp -R Resources/Pop.wav Resources/Topics "$app/Contents/Resources/"
strip "$app/Contents/MacOS/RightWord" 2>/dev/null
codesign --force --sign - "$app" 2>/dev/null
echo "Built $app ($(du -sk "$app" | cut -f1) KB)"
