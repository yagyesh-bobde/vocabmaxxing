# Contributing

## Add or fix words

The words that come with the app are in `Resources/Topics`, one CSV file per topic. You can edit them on GitHub without building anything.

- **meaning:** plain words, one short sentence. Write it for someone who has never heard the term.
- **short:** 28 letters or fewer. This is the text in the menu bar.
- **example:** how someone would really use it.
- **important:** `yes` for the few words that are worth seeing often. Otherwise leave it empty.

Also add the word to `Resources/Everyday words.csv`, with two or three ways someone would describe it without knowing it, separated by `;`, and the family it belongs to. Search uses these. The families are in `Resources/Families.csv`, with other names people use for them.

A word can appear only once in a topic. The tests check these rules.

New topics are welcome, technical or not. Add the topic to `Resources/Topic groups.csv`, with its group in the menu. Write `yes` under `on` only if most people who make software or games want it from the start.

People who already have the app get new words and topics with the next update. Words they have already are never changed, so a better meaning only reaches new users. Don't edit `Resources/First words.txt`: it lists the words of version 1.2, so the app knows which ones are new to its users.

## Add a picture

A picture helps when a word is about how something looks. Both pictures have to show the same scene, and only what the word means may change.

The makers are in `scripts/pictures`: `screen` (app screens), `render` (3D scenes), `photo` (photo, color and text effects) and `ai` (art styles and camera angles). The top of each script says how to run it. Then:

```sh
python3 scripts/pictures/pack.py    # makes the small files and Resources/Pictures.csv
```

Use only pictures you made yourself, with no brands and no real people. Look at each one: a wrong picture teaches the wrong thing.

## Change the code

1. Put logic in `VocabmaxxingCore` with a test, and UI in `Vocabmaxxing`.
2. Take colors, fonts and shapes from `Design.swift`. [docs/DESIGN.md](docs/DESIGN.md) explains them.
3. Keep the app small: no dependencies, no network and no polling.
4. If you change how search works, look at the scores that `swift test` prints for 255 real questions.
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
