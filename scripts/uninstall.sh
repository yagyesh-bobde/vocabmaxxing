#!/bin/zsh
# Removes Vocabmaxxing. Your words are kept unless you pass --all.
dest="$HOME/Applications/Vocabmaxxing.app"
data="$HOME/Library/Application Support/Vocabmaxxing"

pkill -x Vocabmaxxing && sleep 1
if [[ "$(defaults read "$dest/Contents/Info" CFBundleIdentifier 2>/dev/null)" == local.vocabmaxxing ]]; then
  rm -rf "$dest"
  echo "Removed the app."
fi
if [[ "$1" == --all ]]; then
  rm -rf "$data"
  defaults delete local.vocabmaxxing 2>/dev/null
  echo "Removed your words and settings."
else
  echo "Kept your words in $data. Use --all to remove them too."
fi
