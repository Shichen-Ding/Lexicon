# Lexicon

> **Upgrading from v0.1.x?** Version 0.2.0 introduced a new local storage format. Close older windows, keep a private copy of your profile and pin your cloud history before upgrading. Versions before 0.2.0 cannot open an upgraded profile. Read the [release notes and rollback guide](docs/storage-v2.md) first.

Lexicon is an open-source English dictionary and personal wordbook for macOS, Windows and Arch Linux, including Omarchy. Look up a word, pick the meaning you encountered, and save the sentence you found it in.

When a plane **takes off** and a career **takes off**, the same phrase means two different things. Lexicon keeps those examples under separate definitions so you can revisit each meaning in context.

[Download for desktop](#get-lexicon) · [Build from source](#build) · [Report an issue](https://github.com/Shichen-Ding/lexicon/issues)

![Wordbook showing “take off” with three examples under the first meaning and two under the second](screenshot.png)

*Wordbook with sample sentences.*

## Get Lexicon

| Platform | Download | Install |
| --- | --- | --- |
| Windows x64 | [Desktop ZIP](https://github.com/Shichen-Ding/lexicon/releases/latest/download/Lexicon-Windows-x64.zip) | Extract the entire archive and run `lexicon.exe`. |
| macOS 14+ · Apple silicon and Intel | [v0.2.3 universal DMG](https://github.com/Shichen-Ding/lexicon/releases/download/v0.2.3/Lexicon-macOS-universal.dmg) | Drag Lexicon to Applications. This experimental build is ad hoc signed and has no Apple notarization. Gatekeeper may block first launch. |
| Arch Linux / Omarchy x86-64 | [v0.2.3 package](https://github.com/Shichen-Ding/lexicon/releases/download/v0.2.3/lexicon-0.2.3-1-x86_64.pkg.tar.zst) | Run `sudo pacman -U ./lexicon-0.2.3-1-x86_64.pkg.tar.zst` in the download directory. |
| Android | [Experimental APK from v0.1.10](https://github.com/Shichen-Ding/lexicon/releases/download/v0.1.10/Lexicon-Android-universal.apk) | Download the APK on your device and open it to install. |

Windows and Arch Linux receive patch releases. macOS follows minor and major releases. Use the Mac link above if an older build offers an update without a DMG.

[Desktop v0.2.3 release notes](https://github.com/Shichen-Ding/lexicon/releases/tag/v0.2.3) · Check your installed version under **Settings → Updates**.

## What you can do on desktop

- **Compare definitions.** Switch between Wiktionary, Free Dictionary, WordNet and Cambridge without retyping your search. Use the pencil to reorder, hide or restore dictionary tabs. Click a pronunciation to switch formats for the current word.
- **Browse meanings.** Dictionary shows meanings with saved sentences first for each part of speech. Select **Show more** to see the rest.
- **Clarify a definition.** Hover over a dictionary definition and select the wand. Choose Precise, Accessible or Simple under **Settings → Dictionaries**. Use Undo to restore the original definition.
- **Build your Wordbook.** Save sentences by meaning, follow links to words you already know and search your notes by word, definition, sentence or tag. The headword and actions stay in view as you scroll.
- **Find words you keep meeting.** Sort by rarity or sentence count. A word turns Gold after five saved sentences. Click **Gold** to see just those words. In compact view, click the counter to toggle Gold and use Left or Right to browse.
- **Try Meaning Match.** Pick the word that fits a definition. Reveal a saved sentence for a hint, then review all three meanings.
- **Look up a whole sentence.** Use the sparkle beside the search field to ask your configured AI model to identify expressions and explain what they mean in context. Open a term to compare dictionary entries.
- **Make it yours.** Adjust font size, animations, accent color and keyboard shortcuts in Settings. On Omarchy, Lexicon can follow the system accent and Hyprland window rounding.

Dictionary lookups and suggestions use online services. Your Wordbook is stored locally. GitHub sync and AI are optional. To use AI features, configure DeepSeek or a custom provider under **Settings → AI Model**. Text you submit for analysis or writing feedback goes to that provider.

### Practice and sidebar customization

Open **Practice** for **Essay Writing** and to see your next goal. Record five distinct words for **Sentence Writing** and 15 more for **Meaning Match**. Your previous exercises and drafts are available there. **My usage** is in Sentence Writing. The experimental **Notepad** and **Wordmap** pages are hidden by default. Enable them in **Settings → Appearance**.

Drag a sidebar icon up or down to reorder it. Drop it on the red trash can to hide the shortcut while keeping your data. Press Escape to cancel, or select **Undo** after hiding. Restore shortcuts or reset the sidebar under **Settings → Appearance → Sidebar**.

### Pronunciation on desktop

Choose **Settings → Dictionaries → Pronunciation** for IPA (default), Simplified or Both. Capital letters mark primary stress in simplified spellings, which approximate English sounds. Existing cards use cached dictionary IPA first. If a sound cannot be converted reliably, the original IPA remains visible.

Offline US pronunciations use [CMUdict](https://github.com/cmusphinx/cmudict/tree/74790861f652b15e4ac49015a90074ad62a27690) ([license](src/cmudict/LICENSE)). “US · by word” combines individual dictionary readings, so connected speech or a different sense may sound different. Missing readings can use enabled dictionary services. If those fail, **Estimate pronunciation with AI** sends the headword to your configured provider only when clicked. Estimates are labeled and cached separately.

### Sentence practice and saved examples

Open **Practice → Sentence Writing** to practise a Wordbook word from memory. Switch between Hint, Meaning and Examples without moving the editor or losing your draft. Check your sentence with your configured AI provider, see an outlined green check or orange exclamation mark, try concrete revisions and revisit attempts in History. Practice history stays on this device and does not count toward Gold.

Each definition now has its own collapsible **My sentences** section. The first opens by default. Use **+** beside a heading to add another example. Word cards show rarity in a thin strip above the word, and Appearance offers seven softer accent presets plus System.

## Still in development

The dictionary and Wordbook are the best places to start. Three areas are less mature and may change substantially.

- **Wordmap** lets you group saved words into families. Creating and managing those groups is still a work in progress.
- **Essay guidance** is experimental. A model proposes a topic, adapts questions to your draft and offers edits you can accept or undo. You can compare original and revised drafts. Guidance quality varies by model, and any IELTS band estimate is only a practice aid.
- **Android** is an early companion app with Dictionary, Wordbook and Calendar views. It trails the desktop release and lacks the full desktop feature set, including Wordmap and Notepad.

## Notebook sync

Install GitHub CLI (`github-cli` on Arch), then open **Settings → Data & Sync → Connect GitHub** and choose **Sign in with GitHub**.
Lexicon uses the active GitHub CLI account or prompts you to open GitHub for browser sign-in.
It creates a private `lexicon-notebook` repository in that account if needed. Connect
on each device with the same account to download the notebook automatically.

Lexicon syncs your Wordbook and recent lookups at startup, after local notebook edits, and once a minute while open.
**Sync now** checks immediately. If the same word was edited or deleted on both
devices, choose which version to keep. Offline changes stay local until sync can
reach GitHub. **Disconnect** stops sync on that device and preserves the notebook and GitHub CLI session.
With Git installed and on your PATH, Lexicon fetches a shallow copy of the private repository on first sync.
Later syncs reuse the local Git cache and can transfer compressed differences for Wordbook edits.
An unchanged Wordbook needs no upload. GitHub CLI handles sign-in. If Git is unavailable or the fetch fails,
Lexicon falls back to the full-file API. Recent lookups still sync separately through the API.
The notebook format is unchanged, so devices can use either method.

GitHub retains previous snapshots in the repository's commit history. Version 0.1.14 and later use compact JSON and support notebooks up to 100 MiB. Update all devices before syncing notebooks over 1 MiB.

You can also move notebook data manually under **Settings → Data & Sync** using **Export wordbook** and **Import wordbook**.

### Local Wordbook backups

Lexicon keeps up to 30 daily snapshots and 10 safety copies on this device.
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

On Arch Linux or Omarchy, use `qmake6`, `make`, a C++ compiler, Brotli (`brotli`), MessagePack C (`msgpack-c`), Zstandard (`zstd`) and Qt 6 with Qt Quick Controls. From the repository root, run the following commands.

```sh
bin/build     # build/lexicon
bin/test      # build and run the offscreen tests
bin/install   # makepkg -fsi, then it is in the launcher
```

## How it is put together

`src/backend.{h,cpp}` asks a source for a word and holds the answer;
`src/dictionary.{h,cpp}` turns each source's JSON into one shape (entries,
senses, examples, synonyms); `src/Main.qml` and its components only draw and
take keys. `src/theme.{h,cpp}` and `src/translator.{h,cpp}` follow the desktop,
and their watching code follows Omacut (MIT, David Heinemeier Hansson).

## Dictionary sources

Word data comes from [Wiktionary](https://en.wiktionary.org/) through
[freedictionaryapi.com](https://freedictionaryapi.com/), from
[dictionaryapi.dev](https://dictionaryapi.dev/), and from
[WordNet](https://wordnet.princeton.edu/) through the
[Datamuse API](https://www.datamuse.com/api/). Cambridge definitions are fetched
through the [unofficial Cambridge Dictionary API](https://github.com/chenelias/cambridge-dictionary-api),
whose phrase coverage can differ from Cambridge’s website. Each source keeps its own
licence; the footer link in the window opens the source's page.

## Licence

MIT. See `LICENSE`.
