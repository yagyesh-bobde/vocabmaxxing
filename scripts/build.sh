#!/bin/zsh
# Builds "build/Dev Words.app".
set -e
cd "${0:A:h}/.."
app="build/Dev Words.app"

swift build -c release --product DevWords
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$(swift build -c release --show-bin-path)/DevWords" "$app/Contents/MacOS/DevWords"
cp Resources/Info.plist "$app/Contents/"
cp -R Resources/Pop.wav Resources/Topics "$app/Contents/Resources/"
strip "$app/Contents/MacOS/DevWords" 2>/dev/null
codesign --force --sign - "$app" 2>/dev/null
echo "Built $app ($(du -sk "$app" | cut -f1) KB)"
