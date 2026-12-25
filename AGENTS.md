# Lexicon releases

- A general request to publish Lexicon covers the Windows x64 ZIP and the Arch Linux x86-64 package.
- Bump the Android package version and publish an Android APK only when the user explicitly requests an Android release. The most recent Android APK remains available on its original GitHub release.

## What’s New

- Review `docs/next-release.md` before each desktop commit. Update it in the same commit for user-visible changes. Revise existing bullets as features evolve and omit internal work. Keep the Markdown concise and leave the heading to the app. Each bullet becomes a tour page. Keep the bold feature titles in sync with `src/ReleaseDemo.qml`. Preserve the mystery of hidden features, especially the calendar and its unlock conditions.
- When preparing a desktop release, use the draft to write the final notes and save the published text above the Downloads section in `docs/current-release.md` alongside the version bump. After publication, clear the draft for the following release.
