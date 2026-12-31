#!/bin/zsh
# Builds "build/Vocabmaxxing.app", as small as possible, for this Mac.
# release.sh sets ARCHS="arm64 x86_64" and SIGN_ID to build the public download.
set -e
cd "${0:A:h}/.."
app="build/Vocabmaxxing.app"
raw="build/raw/Vocabmaxxing.app"

# Optimize for size, across the whole program, and leave out what is only useful for debugging.
flags=(
  -c release --product Vocabmaxxing
  -Xswiftc -Osize --experimental-lto-mode full
  -Xswiftc -Xfrontend -Xswiftc -disable-reflection-metadata
  -Xlinker -dead_strip -Xlinker -x -Xlinker -no_exported_symbols
  -Xlinker -no_function_starts -Xlinker -no_data_in_code_info
)
programs=()
for arch in ${=ARCHS:-$(uname -m)}; do
  target=($flags --triple $arch-apple-macosx13.0)
  swift build $target
  programs+=("$(swift build $target --show-bin-path)/Vocabmaxxing")
done
rm -rf "$app" "$raw"
mkdir -p "$raw/Contents/MacOS" "$raw/Contents/Resources"
lipo -create $programs -output "$raw/Contents/MacOS/Vocabmaxxing"
cp Resources/Info.plist "$raw/Contents/"
cp Resources/AppIcon.icns "$raw/Contents/Resources/"

cp "Resources/Everyday words.csv" "$raw/Contents/Resources/EverydayWords.csv"
cp Resources/Families.csv Resources/Pictures.csv "$raw/Contents/Resources/"
cp "Resources/Topic groups.csv" "$raw/Contents/Resources/TopicGroups.csv"
cp "Resources/First words.txt" "$raw/Contents/Resources/FirstWords.txt"
cp -R Resources/Pictures "$raw/Contents/Resources/"

# One file for all topics: many small files take more space on disk.
topics="$raw/Contents/Resources/Topics.plist"
# Written by hand, as "plutil -insert" of macOS 15 crashes on a name that starts with a number.
escape() { sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g'; }
{
  echo '<?xml version="1.0" encoding="UTF-8"?>\n<plist version="1.0"><dict>'
  for file in Resources/Topics/*.csv; do
    print -r -- "<key>$(print -r -- "${file:t:r}" | escape)</key><string>$(escape < "$file")"
    echo "</string>"
  done
  echo '</dict></plist>'
} > "$topics"
plutil -lint -s "$topics"

strip "$raw/Contents/MacOS/Vocabmaxxing" 2>/dev/null
if [[ -n "$SIGN_ID" ]]; then
  codesign --force --options runtime --timestamp --sign "$SIGN_ID" "$raw"
else
  codesign --force --sign - "$raw" 2>/dev/null
fi
# macOS unpacks compressed files by itself. This has to come last: changing a file undoes it.
ditto --hfsCompression "$raw" "$app"
rm -rf build/raw
echo "Built $app ($(du -sk "$app" | cut -f1) KB)"
