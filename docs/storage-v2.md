# Storage v2 · upgrade and recovery

> **Breaking local format change.** Close every older Lexicat window on this device before starting the new build. Do not run an older binary against the upgraded profile. Preserve the whole profile and an independent private copy of your synchronized data first.

## Release notes for v0.2.0

- Wordbook now uses a checksummed Zstandard frame containing a standard MessagePack array. All text and metadata travel with each record. Dictionary files and network access are unnecessary for decoding.
- GitHub still stores compact JSON. The incremental Git transfer, full-file fallback, per-word merge and conflict choices are unchanged. Upgrade every device to get protection against large deletions. Older clients can still change the cloud data.
- Automatic Wordbook backups remain versioned Brotli JSON. A five-minute timer supplements the 15-second idle timer while Lexicat is running. A locked disk, suspended app or failed write can delay a snapshot.
- Sync pauses before removing all entries, all examples, at least 50 words or examples, or at least five amounting to 10% of either collection. Counts include losses per headword, so a rename can count as removal. **Settings → Data & Sync → Review removals** shows both directions. Cancel to keep the change pending. Approval is checked against fresh data. A changed proposal needs new approval. A prior daily backup is pinned outside rotation when the next daily backup shows a sharp drop.
- The migration includes a legacy recovery copy. Regular Wordbook snapshots and GitHub sync still exclude Notepad, Practice and settings. Keep independent encrypted backups of these files. Local recovery copies are private data, not encrypted archives.

## Before the first launch

1. Stop editing on every device. Close all older instances normally so writing drafts are flushed. Keep unsynchronized profiles separate. Do not force a sync to resolve discrepancies.
2. Copy the entire Lexicat state directory to private storage outside the profile. On Linux use `~/.local/state/lexicon`, on macOS use `~/Library/Application Support/lexicon`, on Windows use `%LOCALAPPDATA%\lexicon`. On Android the profile is app-private. Keep an independent copy before uninstalling or clearing data. A desktop Wordbook export alone omits dictionary-only records and writing.
3. For GitHub users, verify the account and private repository. Pin the current default-branch commit with a unique recovery tag in **your private notebook repository**. Download that exact commit's files including `notebook.json` and `recent-lookups.json`. Check the files against the commit and keep a separate copy. Ordinary sync only updates the branch. Tags can be deleted by someone with sufficient access. The app never creates cloud tags automatically.
4. Keep the previous executable or package. Start v2 on one device first. For an offline migration on desktop use `lexicon --migrate-storage` with other instances closed. It exits successfully only after checking the store. This command does not start sync. For cloud protection while offline, pin the cloud snapshot from a connected device first.

## Activation and failure behavior

The app takes the sync lock and the existing notebook lock in that order. For an existing JSON notebook it verifies a non-rotating `legacy-v1-<hash>/` copy of the original notebook, sync settings and other top-level JSON and INI files except downloadable links and frequency caches. Verify it with `sha256sum -c SHA256SUMS` inside the recovery folder. Previously saved backups remain in place.

Lexicat stages `notebook.msgpack.zst`, reads it back and compares the complete compact JSON before atomically replacing `notebook.json` with a version descriptor. Keep both files together. Earlier releases expect an array and reject the descriptor. They may display an empty Wordbook, and may still edit settings or writing. Never save an export over either file.

If activation fails, keep the original directory intact. A staged binary matching the original JSON can be retried. If the two copies differ, activation stops. Copy both to separate storage, compare with the last verified backup and recover into a fresh profile. Do not guess which is newer. A damaged active file can be restored with **Settings → Data & Sync → Restore backup**. A damaged descriptor requires manual profile recovery.

## Recovery and rollback

- **Merge missing entries** using **Import wordbook** with a verified JSON or JSON.br file. This retains the other entries.
- **Replace the Wordbook** using **Restore backup**. The previous file is preserved and sync pauses. Reconnect only after checking the data. Divergent words require a choice.
- **Export all current records before downgrading** with `lexicon --export-legacy-wordbook /path/to/new-file.json` using the v2 executable. The destination must be new. This runs offline, includes dictionary-only records and verifies the export. To decode independently with Zstandard and a MessagePack reader, decompress the single frame and unpack the resulting array as UTF-8 maps. Preserve exact 64-bit integers.
- **Run an older version** only after closing all windows. Move the entire current profile aside intact. In a fresh profile, copy the contents of the verified legacy folder or the pre-upgrade archive. Use the full export above as `notebook.json` to retain newer vocabulary. Preserve newer writing and settings separately. Move `github-sync.json` outside the working profile before launching offline. Do not reconnect an older installation until all cloud and device differences have been reviewed. An older release lacks the bulk-removal checks.
- **Recover from device loss** using the independently saved profile or the tagged private commit. On a new profile, place the recovered JSON array at `notebook.json` before starting Lexicat. Keep sync off until verified. The cloud copy cannot recover unsynchronized edits or private writing. Preserve recent lookups separately. Never force-push a historical commit over newer edits.

Keep recovery copies outside the device. Do not upload profiles, backups, logs or credentials to the public source repository.
