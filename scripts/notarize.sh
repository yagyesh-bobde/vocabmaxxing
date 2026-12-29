#!/bin/zsh
# Sends a file to Apple to be checked, and waits for the answer.
# Uses APPLE_ID, APPLE_PASSWORD and APPLE_TEAM when they are set (on GitHub), or else the login saved on this Mac.
set -e
if [[ -n "$APPLE_ID" ]]; then
  login=(--apple-id "$APPLE_ID" --password "$APPLE_PASSWORD" --team-id "$APPLE_TEAM")
else
  login=(--keychain-profile "${NOTARY_PROFILE:-vocabmaxxing}")
fi
xcrun notarytool submit "$1" $login --wait
