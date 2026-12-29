#!/bin/zsh
# Builds Dev Words, copies it to ~/Applications and starts it. Run it again to update.
set -e
cd "${0:A:h}/.."
dest="$HOME/Applications/Dev Words.app"

if [[ -e "$dest" && "$(defaults read "$dest/Contents/Info" CFBundleIdentifier 2>/dev/null)" != local.devwords ]]; then
  echo "A different app is already at $dest. Nothing was changed."
  exit 1
fi

./scripts/build.sh
if pkill -x DevWords; then sleep 1; fi
mkdir -p "$HOME/Applications"
rm -rf "$dest"
mv "build/Dev Words.app" "$dest"
open "$dest"
echo "Installed to $dest. Look for a word in your menu bar."
