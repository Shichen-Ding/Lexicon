# Lexicat architecture

Lexicat is a Qt 6 application. C++17 owns persistent state, dictionary requests and integration with the operating system. QML owns navigation, the controls and their transient state. For a first change, follow one action from a QML handler to a backend method, then follow the signals back to the view.

## Entry points and build

| Concern | Starting point | Responsibility |
| --- | --- | --- |
| Desktop | [lexicon.pro](../lexicon.pro), [bin/build](../bin/build) | qmake builds the desktop executable. [storage.pri](../storage.pri) supplies the storage dependencies. |
| Android | [CMakeLists.txt](../CMakeLists.txt), [Mobile.qml](../src/Mobile.qml) | CMake builds a separate mobile interface with the shared backend. |
| Startup | [main.cpp](../src/main.cpp) | Registers fonts, theme, translator and backend with the QML engine, then loads the platform root. |
| Client API | [backend.h](../src/backend.h) | Properties expose state, invokable methods handle commands and signals notify views. Check the notification path before adding another binding. |
| Resources | [resources.qrc](../src/resources.qrc) | Bundles QML, scripts, icons and release text. Add new runtime resources here. |

[Main.qml](../src/Main.qml) owns the desktop window and its shared scrolling area. [NavigationModel.qml](../src/NavigationModel.qml) supplies navigation choices. Optional pages use loaders. Check both first activation and a return visit when changing those pages. Keeping an editor draft or an exercise alive can matter more than the memory saved by unloading it.

## Dictionary mascot and desktop icon

[Main.qml](../src/Main.qml) shows [DictionaryMascot.qml](../src/DictionaryMascot.qml) only when `win.recentPage` is true (idle Dictionary outside sentence mode). The mascot sits outside the scroll view, with 14 logical pixels below the book. It shrinks to fit below recent searches and reserves space for the version footer. The Developer slider moves the scene across the remaining space. The backend saves the percentage in appearance settings (default 100%, beside the version footer).

The QML Canvas uses a shared 155 × 115 coordinate system. The lamp, book and sleep marks use the live accent. A one-shot timer follows local midnight, 07:00 (reading), noon (greeting), 19:00 (lamp on) and 22:00 (sleep). Showing the scene or reactivating the app refreshes the clock. The Developer test clock pauses the timer for the Dictionary mascot and its settings preview until disabled or restarted. Fixed-colour holiday decorations appear December 24–31. A tap while reading or sleeping triggers two ear wiggles over 850 ms when animations are enabled. Three separate text items drift upward during sleep without repainting the Canvas. Hiding the mascot or disabling motion restores the resting pose. See [idleDictionaryMascot](../tests/lexicon_tests.cpp).

The [official SVG](../pkgbuild/lexicon.svg) keeps its teal book and original `viewBox="0 0 100 100"`. The [README](../README.md) displays it directly, and the [Arch package](../pkgbuild/PKGBUILD) installs it as `lexicon.svg`. The launcher still uses the stable [desktop entry](../pkgbuild/lexicon.desktop) identifier `Icon=lexicon`.

**Local Omarchy override.** On the development desktop, `~/.local/share/icons/hicolor/scalable/apps/lexicon.svg` uses `viewBox="10 13.25 80 80"`. Cropping transparent padding makes the cat 25% larger at the same launcher size. This change exists only in the user’s icon copy. Preserve the tighter viewBox when refreshing that copy from the official artwork. If the launcher caches the old image, run `gtk-update-icon-cache -ft ~/.local/share/icons/hicolor` and then `omarchy restart shell`.

## Follow a sentence from lookup to disk

1. **Look up a word.** [SearchBar.qml](../src/SearchBar.qml) collects input. [backend.cpp](../src/backend.cpp) coordinates requests. [dictionary.cpp](../src/dictionary.cpp) parses provider responses into entries with parts of speech and senses.
2. **Choose a meaning.** [ResultView.qml](../src/ResultView.qml) groups results and [DictionarySenseOrder.qml](../src/DictionarySenseOrder.qml) matches saved senses. Preserve the displayed order during a save. A later lookup can prioritise saved meanings again.
3. **Open the editor.** [SentenceNotes.qml](../src/SentenceNotes.qml) is shared with [WordCard.qml](../src/WordCard.qml). The Dictionary measures the input after layout. If it fits, focus stays in place. Otherwise Main scrolls, fades the form in and focuses the input on completion. Manual input cancels the transition. Respect the app animation setting and the platform motion preference.
4. **Write the record.** `saveSentence` and `reviseSentence` call `writeSentence`. A source is a user label on a sentence. A dictionary provider is a separate field. Identical sentences share source changes across words. A label change alone preserves encounter order and activity timestamps.
5. **Commit locally.** `updateNotebook` acquires a writer lock, reads the current compressed frame and validates the data. An edit callback works on a temporary list. When required, a safety snapshot must succeed before replacement. [NotebookStore](../src/notebookstore.cpp) writes the new frame atomically. A failure returns to the caller so the editor can keep its draft.
6. **Notify the UI.** `setSavedRecords` produces compact [NotebookRow](../src/notebookrow.h) objects. All saved records include dictionary-only data. The Wordbook projection includes senses with recorded sentences. [NotebookView.qml](../src/NotebookView.qml) uses word names and positions for the list and requests detailed entries on demand. An empty changed-index list signals a full refresh when membership or order changes.

### Why the save path matters

The button calls C++ synchronously. Compression and atomic replacement finish before the editor closes. Network sync is scheduled separately.

- On larger Wordbooks, opening a new sentence editor starts a worker that validates a snapshot and packs its records individually. The worker takes no file lock. Closing the editor releases its preparation. A fast click, a different disk frame or unfinished preparation uses the ordinary save path.
- The writer checks the frame under the lock. Only maps that still share the original storage can reuse packed bytes. Repack every changed row, including other words that share the sentence. Both paths produce the same checksummed MessagePack and Zstandard file.
- During Dictionary additions, the hidden Wordbook list can refresh after the first frame. Opening it sooner flushes pending changes immediately. NEW badges are visible in memory right away. Their settings writes are batched for 100 ms and flushed on normal shutdown.

- The decoded edit cache expires after three seconds. Reuse requires a matching disk frame under the lock and a valid cached representation. Keep sentence arrays compatible with the list type produced by decoding.
- Inserting or promoting a word at the front shifts other rows. Check equality against the previous position as well as the current one. Never reuse a row from an unrelated disk snapshot.
- Sentence counts and owners can use the decoded records while available. Their indices must still align with the filtered Wordbook. Test dictionary-only records, duplicate sentences and changes from a second window.

## Other data flows

| Feature | Code and boundary |
| --- | --- |
| Source management | [SourceDropdown.qml](../src/SourceDropdown.qml) presents active and archived names. Preserve historical labels, including archived ones, when opening a picker. |
| Timeline | [sentencetimeline.cpp](../src/sentencetimeline.cpp) reads historical clues on a worker. [SentenceTimeline.qml](../src/SentenceTimeline.qml) filters local dates and previews changes. Word creation, word update and sentence save times differ. Older sentence dates may be estimates. Bulk edits check the revision and matching labels, then use one backed-up transaction. |
| Practice | [Practice.qml](../src/Practice.qml) selects exercises. [MeaningMatch.js](../src/MeaningMatch.js) builds questions from saved meanings. Preserve unlocks, progress and unfinished sessions. |
| Appearance | [theme.cpp](../src/theme.cpp), [translator.cpp](../src/translator.cpp) and [Typography.js](../src/Typography.js) provide dynamic appearance, translations and scaling. Use shared controls and theme tokens in previews as well as production views. Lab stores an optional interface language in appearance.ini. An empty code follows the desktop. Keep dictionary IDs and saved data independent of translated labels. |
| Updates and sync | [githubsync.cpp](../src/githubsync.cpp) handles public release checks separately from private user sync. GitHub CLI provides authentication. Git transfers incremental Wordbook changes when available, with an API fallback. Recent lookups have their own sync path. |

## Storage and compatibility

The public project is [Shichen-Ding/Lexicat](https://github.com/Shichen-Ding/Lexicat). **Lexicon was the previous display name.** Existing installations depend on several stable identifiers.

- Keep the Qt application name `lexicon`, Linux profile path `~/.local/state/lexicon`, platform IDs, keyring identifiers and private `lexicon-notebook` repository stable. Changing one requires an explicit migration and rollback plan.
- Existing updaters recognise versioned package names and asset names such as `Lexicon-Windows-x64.zip`. Check both installed and incoming updater versions before changing those names.
- The v2 profile uses `notebook.json` as a format descriptor and `notebook.msgpack.zst` for the actual records. [NotebookBackup](../src/notebookbackup.cpp) creates verified Brotli JSON snapshots. Backups, the remote history and local sync cache serve different purposes. See [storage and recovery](storage-v2.md) before changing any of them.
- Settings, practice data, provider credentials and recent lookups have separate lifecycles. A Wordbook export alone cannot recreate a complete profile.

## Verification

Run the following from the checkout root on Linux. The subshell keeps the test profile separate from the running application.

```sh
(
    set -eu
    profile=$(mktemp -d)
    trap 'rm -rf -- "$profile"' EXIT
    export HOME="$profile" XDG_CONFIG_HOME="$profile/config" XDG_DATA_HOME="$profile/data"
    export XDG_CACHE_HOME="$profile/cache" XDG_STATE_HOME="$profile/state"
    export QT_QUICK_CONTROLS_STYLE=Material
    bin/build
    bin/test
)
```

[The tests](../tests/lexicon_tests.cpp) cover backend behaviour and offscreen UI interactions. For performance work, record the word and sentence counts, window size, sort mode and prior page visits. Compare cold and repeated edits separately. Measure from the button click to the first rendered frame as well as the C++ call duration. Check longer pauses during later sync and backup activity independently. Never publish a user profile or its credentials with benchmark results.
