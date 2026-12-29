#!/bin/zsh
# Prints the version of the app, or with "notes" what CHANGELOG.md says about it.
# Fails when the changelog has nothing about this version, or something other than short bullet points.
set -e
cd "${0:A:h}/.."
version="$(plutil -extract CFBundleShortVersionString raw Resources/Info.plist)"
notes="$(awk -v title="## $version" '$0 == title { on = 1; next } /^## / { on = 0 } on && NF' CHANGELOG.md)"
if [[ -z "$notes" ]]; then
  echo "CHANGELOG.md has nothing under \"## $version\"." >&2
  exit 1
fi
if grep -qvE '^- .{1,100}$' <<< "$notes"; then
  echo "Use only bullet points of 100 letters or fewer under \"## $version\" in CHANGELOG.md." >&2
  exit 1
fi
if [[ "$1" == notes ]]; then echo "$notes"; else echo "$version"; fi
