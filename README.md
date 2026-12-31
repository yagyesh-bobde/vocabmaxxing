<img src="docs/icon.png" width="96" alt="">

# Vocabmaxxing

The right word makes a better prompt. "Make the sheet *interruptible*" gets you further than "make it feel nicer", but only if you know the word.

Vocabmaxxing is a tiny Mac app that teaches you those words while you work. It shows a word and its meaning in your menu bar. Every 20 minutes a new word pops out of the notch, stays for 5 seconds, then slides back.

![A word popping out of the top of the screen](docs/popup.gif)

Know what you mean but not the word? Press <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>W</kbd> and describe it.

<img src="docs/search.png" width="700" alt="Searching for “game styles” shows a list of visual styles with pictures">

Where a picture says more than a sentence, you see it: the same scene before and after, so only the thing the word means changes. Move your mouse over it to compare.

<img src="docs/picture.png" width="440" alt="The word “stippling” with a photo of a fox on the left and the same photo in stippled dots on the right">

It comes with more than 27,000 words for saying exactly what you want, to AI tools and to people. More than 1,500 of them have a picture. They cover games, art styles, light and camera, design, apps, code, AI, business, writing and more. Each one has an example you can copy into a prompt. You can add your own topics and words for anything else.

- **Light.** The app is about 21 MB, nearly all of it words and pictures, with no dependencies.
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
| Mark as Seen | Never show this word by itself again |
| Search Words… | Find a word by describing it |
| Topics | Choose which topics are shown, one by one or a whole group |
| Edit Words… | Add, change and delete topics and words |
| Show Seen Words Again… | Remove every seen mark. Only there when you marked a word |
| Change Every | 5, 15, 20, 30 or 60 minutes |
| Popup Stays For | 3, 5 or 10 seconds, or Off |
| Search Shortcut… | Choose the keys that open the search |
| Pop Sound | Sound on or off |
| Word Only in Menu Bar | Hide the meaning to save space |
| Launch at Login | Start with your Mac (off by default) |

In the popup, the round button copies the example, and **Mark as seen** keeps the word from coming back. Keep your mouse on the popup to hold it open, or click it to close it.

## Search by meaning

Press <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>W</kbd> in any app, or choose **Search Words…** in the menu. Then type what you mean in everyday language. "Charged twice" finds *idempotent*, and "phone buzzes" finds *haptic feedback*.

You can also ask for a whole kind of thing. "Game styles" shows the visual styles, and "modals and sheets" shows everything that opens on top of a screen. Rest your mouse on a word to see it.

| Key | What it does |
|---|---|
| <kbd>↑</kbd> <kbd>↓</kbd> | Look at the other words |
| <kbd>↩</kbd> | Copy the word |
| <kbd>⌘</kbd> <kbd>↩</kbd> | Mark the word as seen, or take that back |
| <kbd>esc</kbd> | Close, and go back to your app |

It looks in all your topics, also the ones that are switched off. It runs on your Mac with language data that is part of macOS, so nothing you type leaves it. It understands English best.

To use other keys, choose **Search Shortcut…** in the menu and press them.

<img src="docs/shortcut.png" width="550" alt="Choosing a new shortcut. The keys pressed are already used by the Mac.">

The app knows which keys macOS uses. It can't see what other apps use, so if nothing happens, try different keys.

## Add your own words

Choose **Edit Words…** in the menu.

![The Edit Words window](docs/editor.png)

- **New Topic** makes a list for anything: cooking, law, Spanish, your company's jargon.
- **Add Word** adds a row. Only the word is required.
- **Meaning** is also what search looks at, so clear everyday words help you find it later.
- **Menu bar text** is a short meaning of about 25 letters. Leave it empty to use the full meaning.
- **Repeat** shows a word more often, which helps you remember it.
- **Seen** stops showing a word. Search still finds it.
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

| Group | On at first | Off at first |
|---|---|---|
| AI and data | Working with AI | Machine learning, Statistics and data |
| App design | App screens and parts, Mobile apps, UI and motion, User experience, Web and CSS |  |
| Art and looks | Animation and effects, Color, Design styles, Film and camera, Layout and print, Photography and light, Type and lettering, Visual styles | Architecture and interiors |
| Business |  | Brand and marketing, Law and contracts, Money and business, Product and startups |
| Code | Backend and data, Code and bugs, Databases, Languages and types, Performance, React Native, Testing and shipping | Algorithms and math, Cloud and servers, Networks and web, Security and privacy |
| Games | 3D modeling and materials, Computer graphics, Game design, Game engines and netcode, Game feel and levels | Nature and landscapes, World building |
| Sound and objects |  | Clothes and fabric, Music and sound, Objects and making |
| Thinking and words |  | Clear thinking, Everyday vocabulary, Psychology, Writing and story |

If you update from an older version, the new topics and words are added to yours. Words you changed or deleted stay that way.

## How words are picked

Every word is shown before the list starts again. Words marked **Repeat** are shown twice as often as the others, spread far apart. A word that was just shown rests while many others take their turn. About one in three has a picture. Words marked **Seen** are left out.

## Work on the code

```sh
swift test            # run the tests (needs Xcode)
./scripts/build.sh    # build "build/Vocabmaxxing.app" without installing it
```

```
Sources/VocabmaxxingCore/   words, CSV files, shuffling and search, with no UI
Sources/Vocabmaxxing/       the app
  Island/               the popup
  Menu/                 the menu bar text and menu
  Search/               the search and its shortcut
  Editor/               the Edit Words window
  Design.swift          colors, fonts and shapes
Resources/Topics/       the words that come with the app
Resources/Everyday words.csv   more ways to describe those words, and the family each one is in
Resources/Families.csv         the families, and other names for them, for search
Resources/Topic groups.csv     the group of each topic, and whether it is on at first
Resources/Pictures.csv         which word has which pictures
Tests/                  tests for VocabmaxxingCore and the included words
scripts/                build, install, uninstall and release
scripts/pictures/       how the pictures were made
```

New words and topics are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md).

## Credits

The popup idea comes from [Boring Notch](https://github.com/TheBoredTeam/boring.notch) and [DynamicNotchKit](https://github.com/MrKai77/DynamicNotchKit). The look is inspired by Codex and [HeyClicky](https://www.heyclicky.com). No code or artwork from them is used, and this project is not connected to them.

The words were written with the help of AI and checked by a second AI, so a mistake can still be in there. Please report it. The pictures are made for this app: the app screens, 3D scenes and photo effects by code in `scripts/pictures`, and the art styles and camera angles by an image AI. The people in them don't exist.

## License

[MIT](LICENSE)
