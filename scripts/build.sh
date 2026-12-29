#!/bin/zsh
# Builds "build/Vocabmaxxing.app", as small as possible.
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
swift build $flags
rm -rf "$app" "$raw"
mkdir -p "$raw/Contents/MacOS" "$raw/Contents/Resources"
cp "$(swift build $flags --show-bin-path)/Vocabmaxxing" "$raw/Contents/MacOS/Vocabmaxxing"
cp Resources/Info.plist "$raw/Contents/"

# One file for all topics: many small files take more space on disk.
topics="$raw/Contents/Resources/Topics.plist"
plutil -create xml1 "$topics"
for file in Resources/Topics/*.csv; do
  plutil -insert "${file:t:r}" -string "$(<"$file")"$'\n' "$topics"
done

strip "$raw/Contents/MacOS/Vocabmaxxing" 2>/dev/null
codesign --force --sign - "$raw" 2>/dev/null
# macOS unpacks compressed files by itself. This has to come last: changing a file undoes it.
ditto --hfsCompression "$raw" "$app"
rm -rf build/raw
echo "Built $app ($(du -sk "$app" | cut -f1) KB)"
