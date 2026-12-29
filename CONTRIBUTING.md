# Contributing

## Add or fix words

The words that come with the app are in `Resources/Topics`, one CSV file per topic. You can edit them on GitHub without building anything.

- **meaning:** plain words, one short sentence. Write it for someone who has never heard the term.
- **short:** 28 letters or fewer. This is the text in the menu bar.
- **example:** how someone would really use it.
- **important:** `yes` for the few words that are worth seeing often. Otherwise leave it empty.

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
4. Run `swift test` and `./scripts/install.sh`, and try your change.
