**English** · [简体中文](docs/i18n/README.zh-CN.md) · [繁體中文](docs/i18n/README.zh-TW.md) · [日本語](docs/i18n/README.ja.md) · [한국어](docs/i18n/README.ko.md) · [Français](docs/i18n/README.fr.md) · [Deutsch](docs/i18n/README.de.md) · [Español](docs/i18n/README.es.md) · [Русский](docs/i18n/README.ru.md)

# <img src="pkgbuild/lexicon.svg" width="48" height="48" align="absmiddle" alt=""> Lexicat

Lexicat is an **open-source desktop English dictionary and vocabulary builder** for Windows, macOS and Arch Linux (including Omarchy). Save sentences from your reading under the exact meaning of a word, then practise with your own examples.

A plane **takes off** from a runway. A career **takes off** after a big break. Lexicat keeps these sentences under separate meanings of *take off*, so each hint in Meaning Match fits the definition you’re learning.

[Try 3 examples in your browser](https://shichen-ding.github.io/lexicat/#demo) · [Download](#get-lexicat) · [Get started](#save-your-first-sentence) · [Practice](#practice) · [Sync and backups](#sync-and-backups) · [Build](#build) · [Report an issue](https://github.com/Shichen-Ding/lexicat/issues/new/choose)

![Lexicon 0.1.12 — Wordbook showing “take off” with three examples under the first meaning and two under the second](screenshot.png)

## Get Lexicat

Existing downloads still use the **Lexicon** name. Your Wordbook, settings and private sync repository stay in place.

> **Upgrading from v0.1.x?** Version 0.2.0 introduced a new local storage format. Close older windows, keep a private copy of your profile and pin your cloud history before upgrading. Versions before 0.2.0 cannot open an upgraded profile. Read the [release notes and rollback guide](docs/storage-v2.md) first.

| Platform | Download | Install |
| --- | --- | --- |
| Windows x64 | [Desktop ZIP](https://github.com/Shichen-Ding/lexicat/releases/latest/download/Lexicon-Windows-x64.zip) | Extract the entire archive and run `lexicon.exe`. |
| macOS 14+ · Apple silicon and Intel | [v0.2.3 universal DMG](https://github.com/Shichen-Ding/lexicat/releases/download/v0.2.3/Lexicon-macOS-universal.dmg) | Drag Lexicon to Applications. This experimental build is ad hoc signed and has no Apple notarization. Gatekeeper may block first launch. |
| Arch Linux / Omarchy x86-64 | [v0.2.4 package](https://github.com/Shichen-Ding/lexicat/releases/download/v0.2.4/lexicon-0.2.4-1-x86_64.pkg.tar.zst) | Run `sudo pacman -U ./lexicon-0.2.4-1-x86_64.pkg.tar.zst` in the download directory. |
| Android | [Experimental APK from v0.1.10](https://github.com/Shichen-Ding/lexicat/releases/download/v0.1.10/Lexicon-Android-universal.apk) | Download the APK on your device and open it to install. |

> **Arch Linux** — If the unrelated [AUR `lexicon`](https://aur.archlinux.org/packages/lexicon) is installed, do not install this package over it. Both use `/usr/bin/lexicon`.

Windows and Arch Linux receive patch releases. macOS follows minor and major releases. Use the Mac link above if an older build offers an update without a DMG.

[Desktop v0.2.4 release notes](https://github.com/Shichen-Ding/lexicat/releases/tag/v0.2.4) · Check your installed version under **Settings → Updates**.

## Save your first sentence

1. Open **Dictionary**, search for *take off* and choose the meaning that describes a plane leaving the ground.
2. Select **+** by that definition, enter “The plane took off at dawn.” and choose **Save sentence**.
3. Open **Wordbook** and select *take off*. Expand **My sentences** to revisit the example. Use **+** to add another.

Dictionary lookups and suggestions use online services. Your Wordbook stays on your device unless you choose to sync or export it. You can save sentences and play Meaning Match without an AI account.

## Practice

Open **Practice** to see your next goal. Each distinct word or phrase counts once, even when you save several sentences for it.

| Exercise | Available after | How it works |
| --- | --- | --- |
| Essay Writing | Immediately | Save drafts, work through guided questions and compare revisions. |
| Sentence Writing | 5 distinct words | Choose a word or draw one at random. Write from memory, then check **Hint**, **Meaning** or **Examples**. |
| Meaning Match | 20 distinct words | Match a definition to one of three words from your Wordbook. |

After Sentence Writing opens, the counter starts at **0/15** for the next 15 words. A **NEW** badge marks an exercise until you open it.

### Play Meaning Match

Select a word, then click it again or press **Enter** to submit. You can change your selection first. Each lightbulb reveals one sentence for that choice. After you answer, review the meanings and choose **Next** when you’re ready.

If you’ve reached the goal but there’s no question yet, save sentences for at least three words with the same part of speech and distinct meanings. For example, try three nouns such as *apple*, *chair* and *river*.

### Writing feedback

Configure DeepSeek or a custom provider in **Settings → AI Model** for sentence checks, essay guidance and other AI tools. The provider receives the text you submit for analysis. In Sentence Writing, review suggestions, apply or undo edits, and revisit attempts in **History** or **My usage**. Practice history stays on this device and does not count toward Gold. Essay guidance is experimental. Treat IELTS band estimates as practice feedback.

## Dictionary and Wordbook

- **Compare sources.** Switch between Wiktionary, Free Dictionary, WordNet and Cambridge. Use the pencil to reorder, hide or restore tabs. Meanings with saved sentences appear first within each part of speech.
- **Explore a sentence.** The sparkle beside the search field asks your configured AI model to identify expressions in context. The wand beside a definition can rephrase it. Choose Precise, Accessible or Simple under **Settings → Dictionaries**.
- **Find saved words.** Search by word, definition, sentence or tag. Sort by date, alphabetical order, rarity or sentence count. A **NEW** badge marks newly recorded words until you open them.
- **Review Gold words.** Save five sentences for one word to turn it Gold. Select **Gold** to filter the list. In compact view, click the counter to toggle the filter and use **←** or **→** to browse.

### Customize the sidebar

Drag an icon to reorder it or drop it on the red trash can to hide the shortcut while keeping your data. Press **Esc** to cancel or **Undo** to restore a hidden shortcut. Open **Settings → Appearance → Sidebar** to restore standard shortcuts.

Open **Settings → Lab** to enable **Wordmap** and **Notepad**, both hidden by default. Lab also opens the **Sentence timeline** for reviewing saved examples by date and **Essay guidance** in Practice.

Appearance also controls font size, accent color and animations. With animations off, a dot on Practice signals a new exercise. On Omarchy, Lexicat can follow the system accent and Hyprland window rounding.

To replay the interactive release tour, open **Settings → Developer → Notices** and select **What’s New** for your version. Developer previews can reveal surprises. Skip this section if you’d like to discover them as you go.

### Pronunciation on desktop

Choose **Settings → Dictionaries → Pronunciation** for IPA (default), Simplified or Both. Capital letters mark primary stress in simplified spellings, which approximate English sounds. Existing cards use cached dictionary IPA first. If a sound cannot be converted reliably, the original IPA remains visible.

Offline US pronunciations use [CMUdict](https://github.com/cmusphinx/cmudict/tree/74790861f652b15e4ac49015a90074ad62a27690) ([license](src/cmudict/LICENSE)). “US · by word” combines individual dictionary readings, so connected speech or a different sense may sound different. Missing readings can use enabled dictionary services. If those fail, **Estimate pronunciation with AI** sends the headword to your configured provider only when clicked. Estimates are labeled and cached separately.

## Sync and backups

Open **Settings → Data & Sync**. **Cloud sync** connects your devices through GitHub. **Local data** lets you import, export or restore a Wordbook offline.

### Connect GitHub

1. The Windows ZIP includes GitHub CLI. On Arch Linux, install `github-cli`. On macOS, install GitHub CLI (`gh`).
2. Select **Connect GitHub** and then **Sign in with GitHub**. Lexicat uses the active GitHub CLI account or opens browser sign-in.
3. Connect your other devices using the same account. Lexicat creates a private `lexicon-notebook` repository if needed.

Lexicat syncs your Wordbook and recent lookups at startup, after notebook edits and once a minute while open. Choose **Sync now** to check immediately. Offline changes wait until GitHub is reachable. **Disconnect** stops sync on this device and keeps your Wordbook and GitHub CLI session.

If devices disagree about a word, choose which version to keep. When a sync would remove many words or sentences, **Review removals** shows what would change on each side. Cancel to leave the changes pending.

With Git on your PATH, Lexicat keeps a shallow local cache and transfers changes incrementally. If Git is unavailable or a fetch fails, Lexicat uses the full-file GitHub API. Recent lookups sync separately. The private repository keeps previous versions in its commit history. The sync format is compact JSON and supports notebooks up to 100 MiB. Update all devices before syncing notebooks over 1 MiB.

### Move a Wordbook manually

Choose **Export wordbook** on the source device and **Import wordbook** on the destination to merge entries. The experimental Android v0.1.10 companion supports Dictionary, Wordbook and Calendar. Use **Import Wordbook** in the mobile Wordbook view to bring in an export.

### Local Wordbook backups

Lexicat keeps up to 30 daily snapshots and 10 safety copies on this device.
It checks the Wordbook at startup and refreshes the daily snapshot after 15 seconds
without edits, after five minutes of continuous editing or on a normal exit with pending changes. It skips unchanged data.
It also saves a safety copy before replacing an existing Wordbook, importing changes,
deleting words, revising or deleting sentences, and applying changes from GitHub.

Open **Settings → Data & Sync → Restore backup** to choose a snapshot or an older
JSON export. On mobile, use the history icon in Wordbook. Recovery works offline.
Restoring replaces the entire Wordbook, preserves the previous file and pauses
GitHub sync. Reconnect to merge with the cloud and review conflicting words.
Use **Import wordbook** instead to combine entries with your current Wordbook.

Snapshots contain all fields in the local notebook, including dictionary-only
records. They do not include Notepad, Practice, credentials or settings. On Linux,
the folder is `~/.local/state/lexicon/backups/`. The `.json.br` files contain
Brotli-compressed JSON with a format version and a SHA-256 checksum. They are
unencrypted. Keep a copy on another device to protect against disk failure.

## Shortcuts

Open **Settings → Shortcuts** to change a binding or restore the defaults below.
In the Wordbook, `↑` and `↓` step to the previous or next word on the list, and
the definition card follows.

| Key | Action |
| --- | --- |
| `Enter` | Search, or open the highlighted suggestion |
| `Ctrl+L` or `/` | Focus the search bar |
| `Ctrl+1`, `Ctrl+2`, `Ctrl+3`, `Ctrl+4` | Switch dictionary source |
| `↑` `↓` | Move between suggestions, or between Wordbook words |
| `Esc` | Close the suggestions, clear the search, or leave the field |
| `R` | Retry a failed lookup |
| `?` | Show all shortcuts |
| `Q` or `Ctrl+Q` | Quit |

## Build

On Arch Linux or Omarchy, use `qmake6`, `make`, a C++17 compiler, Brotli (`brotli`), MessagePack C (`msgpack-c`), Zstandard (`zstd`) and Qt 6 with Qt Quick Controls. Packaging also requires CMake and the Arch packaging tools. From the repository root, run the following commands.

```sh
bin/build     # build/lexicon
bin/test      # build and run the offscreen tests
bin/install   # makepkg -fsi, then it is in the launcher
```

## Source guide

Read the [architecture guide](docs/architecture.md) for the data flow, storage boundaries and performance checks.

| Area | Files |
| --- | --- |
| Desktop and Android interfaces | [Main.qml](src/Main.qml), [Mobile.qml](src/Mobile.qml) |
| Lookups and dictionary sources | [backend.cpp](src/backend.cpp), [dictionary.cpp](src/dictionary.cpp) |
| Wordbook and saved examples | [NotebookView.qml](src/NotebookView.qml), [SentenceNotes.qml](src/SentenceNotes.qml) |
| Practice and question generation | [Practice.qml](src/Practice.qml), [MeaningMatch.js](src/MeaningMatch.js) |
| Local storage, backups and sync | [notebookstore.cpp](src/notebookstore.cpp), [notebookbackup.cpp](src/notebookbackup.cpp), [githubsync.cpp](src/githubsync.cpp) |

The local Wordbook uses MessagePack compressed with Zstandard. See the [storage and recovery guide](docs/storage-v2.md) for the file layout, migration and offline recovery commands.

The desktop theme and translation watchers in [theme.cpp](src/theme.cpp) and [translator.cpp](src/translator.cpp) follow Omacut (MIT, David Heinemeier Hansson).

## Dictionary sources

Word data comes from [Wiktionary](https://en.wiktionary.org/) through
[freedictionaryapi.com](https://freedictionaryapi.com/), from
[dictionaryapi.dev](https://dictionaryapi.dev/), and from
[WordNet](https://wordnet.princeton.edu/) through the
[Datamuse API](https://www.datamuse.com/api/). Cambridge definitions are fetched
through the [unofficial Cambridge Dictionary API](https://github.com/chenelias/cambridge-dictionary-api),
whose phrase coverage can differ from Cambridge’s website. Each source keeps its own
licence. The footer link in the window opens the source's page.

## Licence

[MIT](LICENSE).
