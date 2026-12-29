<img src="docs/icon.png" width="96" alt="">

# Vocabmaxxing

The right word makes a better prompt. "Make the sheet *interruptible*" gets you further than "make it feel nicer", but only if you know the word.

Vocabmaxxing is a tiny Mac app that teaches you those words while you work. It shows a word and its meaning in your menu bar. Every 20 minutes a new word pops out of the notch, stays for 5 seconds, then slides back.

![A word popping out of the top of the screen](docs/popup.gif)

It comes with 230 words for saying exactly what you want, to AI tools and to people. They cover working with AI, design, code, clear thinking, money and everyday language. Each one has an example you can copy into a prompt. You can add your own topics and words for anything else.

- **Small.** The download is about 300 KB and the app is under 1 MB, with no dependencies.
- **Quiet.** It uses almost no CPU while it waits.
- **Private.** It never uses the network. Your words are plain files on your Mac.

## Install

You need macOS 13 or newer, on an Apple or Intel Mac.

1. [Download Vocabmaxxing.dmg](https://github.com/yagyesh-bobde/vocabmaxxing/releases/latest/download/Vocabmaxxing.dmg) and open it.
2. Drag Vocabmaxxing onto the Applications folder next to it.
3. Open it, then look for a word in your menu bar.

Prefer a zip? [Download Vocabmaxxing.zip](https://github.com/yagyesh-bobde/vocabmaxxing/releases/latest/download/Vocabmaxxing.zip) instead.

The app is signed and checked by Apple. To update, download it again and replace the old one. Your words and settings stay.

### Build it yourself

You need Apple's command line tools. If you don't have them, run `xcode-select --install` first.

```sh
git clone https://github.com/yagyesh-bobde/vocabmaxxing.git
cd vocabmaxxing
./scripts/install.sh
```

This builds the app, copies it to `~/Applications` and starts it.

**Update:** run `git pull`, then `./scripts/install.sh` again. Your words and settings stay.

**Remove:** run `./scripts/uninstall.sh`. Add `--all` to delete your words and settings too. If you switched on Launch at Login, switch it off first.

## Use it

Click the word in the menu bar to open the menu.

<img src="docs/menu.png" width="308" alt="The menu, with the full word at the top and settings below">

| Menu item | What it does |
|---|---|
| Next Word, Previous Word, Pause | Move through the words or stop the timer |
| Topics | Choose which topics are shown |
| Edit Words… | Add, change and delete topics and words |
| Change Every | 5, 15, 20, 30 or 60 minutes |
| Popup Stays For | 3, 5 or 10 seconds, or Off |
| Pop Sound | Sound on or off |
| Word Only in Menu Bar | Hide the meaning to save space |
| Launch at Login | Start with your Mac (off by default) |

In the popup, the round button copies the example. Keep your mouse on the popup to hold it open, or click it to close it.

## Add your own words

Choose **Edit Words…** in the menu.

![The Edit Words window](docs/editor.png)

- **New Topic** makes a list for anything: cooking, law, Spanish, your company's jargon.
- **Add Word** adds a row. Only the word is required.
- **Menu bar text** is a short meaning of about 25 letters. Leave it empty to use the full meaning.
- **Repeat** shows a word more often, which helps you remember it.
- The checkbox next to a topic switches it on or off.

Changes save by themselves. <kbd>⌘Z</kbd> undoes changes to words.

### Edit the files instead

Each topic is one CSV file, so you can also use Numbers, Excel, Google Sheets or a text editor. **Show Files** opens the folder:

```
~/Library/Application Support/Vocabmaxxing/Topics/
```

```csv
word,meaning,short,example,important
al dente,cooked but still firm when you bite it,cooked but firm,cook the pasta al dente,yes
```

Save as CSV, with the file name as the topic name. The app picks up changes the next time the word changes or you open the menu. To share a topic, send someone the file.

## Topics included

| On at first | Off at first |
|---|---|
| Backend and data | Clear thinking |
| Code and bugs | Everyday vocabulary |
| Performance | Money and business |
| React Native | |
| Testing and shipping | |
| UI and motion | |
| Working with AI | |

## How words are picked

Every word is shown before the list is shuffled again. Words marked **Repeat** come in groups of eight, and each group is shown three times before the next one starts. You never get the same word twice in a row unless it is the only one.

## Work on the code

```sh
swift test            # run the tests (needs Xcode)
./scripts/build.sh    # build "build/Vocabmaxxing.app" without installing it
```

```
Sources/VocabmaxxingCore/   words, CSV files and shuffling, with no UI
Sources/Vocabmaxxing/       the app
  Island/               the popup
  Menu/                 the menu bar text and menu
  Editor/               the Edit Words window
  Design.swift          colors, fonts and shapes
Resources/Topics/       the words that come with the app
Tests/                  tests for VocabmaxxingCore and the included words
scripts/                build, install, uninstall and release
```

New words and topics are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md).

## Credits

The popup idea comes from [Boring Notch](https://github.com/TheBoredTeam/boring.notch) and [DynamicNotchKit](https://github.com/MrKai77/DynamicNotchKit). The look is inspired by Codex and [HeyClicky](https://www.heyclicky.com). No code or artwork from them is used, and this project is not connected to them.

## License

[MIT](LICENSE)
