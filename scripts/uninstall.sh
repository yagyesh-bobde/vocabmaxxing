#!/bin/zsh
# Removes Dev Words. Your words are kept unless you pass --all.
dest="$HOME/Applications/Dev Words.app"
data="$HOME/Library/Application Support/Dev Words"

pkill -x DevWords && sleep 1
if [[ "$(defaults read "$dest/Contents/Info" CFBundleIdentifier 2>/dev/null)" == local.devwords ]]; then
  rm -rf "$dest"
  echo "Removed the app."
fi
if [[ "$1" == --all ]]; then
  rm -rf "$data"
  defaults delete local.devwords 2>/dev/null
  echo "Removed your words and settings."
else
  echo "Kept your words in $data. Use --all to remove them too."
fi
