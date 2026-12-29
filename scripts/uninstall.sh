#!/bin/zsh
# Removes Right Word. Your words are kept unless you pass --all.
dest="$HOME/Applications/Right Word.app"
data="$HOME/Library/Application Support/Right Word"

pkill -x RightWord && sleep 1
if [[ "$(defaults read "$dest/Contents/Info" CFBundleIdentifier 2>/dev/null)" == local.rightword ]]; then
  rm -rf "$dest"
  echo "Removed the app."
fi
if [[ "$1" == --all ]]; then
  rm -rf "$data"
  defaults delete local.rightword 2>/dev/null
  echo "Removed your words and settings."
else
  echo "Kept your words in $data. Use --all to remove them too."
fi
