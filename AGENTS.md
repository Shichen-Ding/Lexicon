# Lexicat releases

- A general request to publish Lexicat covers the Windows x64 ZIP and the Arch Linux x86-64 package.
- Ship macOS on new minor or major versions only, starting with v0.3.0, unless explicitly requested. For patch releases, skip the Mac build, retain the versioned Mac download in README and link the existing DMG in the release notes. Never point Mac downloads at `releases/latest`.
- For a Mac release, update the README link, manually dispatch `macos.yml` on the release commit, verify its SHA, universal slices, signature, migration and startup, and extract and verify the DMG before publishing.
- Bump the Android package version and publish an Android APK only when the user explicitly requests an Android release. The most recent Android APK remains available on its original GitHub release.

## What’s New

- Reuse the app’s existing components and interaction patterns in release previews. Supply isolated sample data so trying a preview cannot change the user’s records or preferences.

- Review `docs/next-release.md` before each desktop commit. Update it in the same commit for user-visible changes. Revise existing bullets as features evolve and omit internal work. Keep the Markdown concise and leave the heading to the app. Each bullet becomes a tour page. Keep the bold feature titles in sync with `src/ReleaseDemo.qml`. Preserve the mystery of hidden features, especially the calendar and its unlock conditions.
- For Bugs Squashed, compare against the last published desktop tag and list fixes for issues present in that release. Reuse the existing tour page.
- When preparing a desktop release, use the draft to write the final notes and save the published text above the Downloads section in `docs/current-release.md` alongside the version bump. After publication, clear the draft for the following release.

## Multilingual READMEs

- Treat the root `README.md` as the canonical English edition. Whenever it changes, synchronise **all eight** translations in `docs/i18n/README.{zh-CN,zh-TW,ja,ko,fr,de,es,ru}.md` in the same commit. This includes release downloads, version numbers, warnings, screenshots, badges, examples and instructions.
- Keep the same nine-language selector at the top of each README. Bold the current language and link the other eight. Check relative paths, translated section anchors, images and download links from every edition.
- Use **Lexicat（词咪）** in Simplified Chinese and **Lexicat（詞咪）** in Traditional Chinese. Use **Lexicat** elsewhere. Preserve legacy filenames, commands, profile paths and the private sync repository name.
