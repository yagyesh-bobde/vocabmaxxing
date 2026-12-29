# Contributing

## Add or fix words

The words that come with the app are in `Resources/Topics`, one CSV file per topic. You can edit them on GitHub without building anything.

- **meaning:** plain words, one short sentence. Write it for someone who has never heard the term.
- **short:** 28 letters or fewer. This is the text in the menu bar.
- **example:** how someone would really use it.
- **important:** `yes` for the few words that are worth seeing often. Otherwise leave it empty.

Also add the word to `Resources/Everyday words.csv`, with two or three ways someone would describe it without knowing it, separated by `;`. Search uses these.

A word can appear only once in a topic. The tests check these rules.

New topics are welcome, technical or not. If a topic is not about building software or working with AI, add its name to `startsHidden` in `Sources/Vocabmaxxing/WordLibrary.swift` so it starts switched off.

If you already have the app, your own files are never overwritten, so changes to a topic you already have will not show up. To see them, move your copy out of the Topics folder, then run:

```sh
defaults delete local.vocabmaxxing givenStarters
./scripts/install.sh
```

This brings back every included topic you deleted.

## Change the code

1. Put logic in `VocabmaxxingCore` with a test, and UI in `Vocabmaxxing`.
2. Take colors, fonts and shapes from `Design.swift`. [docs/DESIGN.md](docs/DESIGN.md) explains them.
3. Keep the app small: no dependencies, no network and no polling.
4. If you change how search works, look at the score that `swift test` prints for 100 real questions.
5. Run `swift test` and `./scripts/install.sh`, and try your change.

## Make a release

GitHub makes the release when a new version is merged. In your pull request:

1. Raise both version numbers in `Resources/Info.plist`.
2. Add that version to the top of `CHANGELOG.md`, with short bullet points. They become the release notes.

`.github/workflows/release.yml` then builds the app, signs it, has Apple check it, and publishes both downloads. Merging without a new version makes no release.

It needs these repository secrets. Without them it stops before it publishes anything.

| Secret | What it is |
|---|---|
| `SIGNING_CERTIFICATE` | The "Developer ID Application" certificate and its key, exported as .p12, in base64 |
| `SIGNING_PASSWORD` | The password of that .p12 |
| `APPLE_ID` | The email of the Apple developer account |
| `APPLE_PASSWORD` | An app-specific password from [account.apple.com](https://account.apple.com) |
| `APPLE_TEAM` | The 10 letter team ID |

To make the downloads on your own Mac instead, run `./scripts/release.sh`.
