# How it works
| Part | What it is |
| --- | --- |
| `Sources/ContactsCore` | The engine: comparing, matching, encryption, queries, vCard |
| `Sources/ContactsArchiverApp` | The SwiftUI app |
| `Sources/make-demo` | Makes a made-up address book and an archive with history |
| `Sources/CSQLCipher` | SQLCipher, as one C file |

Contacts come in through the `ContactsSource` protocol. `AppleContacts` is the real one, and only the app uses it. Tests use made-up cards.

## Rules, each with a test
1. **Compared by content.** Order, spacing, invisible characters, number formatting, repeated entries and a photo saved again in another format make no new version (`CardComparison.swift`, `PhotoComparison.swift`).
2. **No permission or an empty answer changes nothing.**
3. **Many contacts gone at once are "missing", not deleted**, until they return or the user confirms. "Many" is a whole account, at least 10 cards and a fifth of the account, or at least 3 cards and more than half of it.
4. **An account that is not on this Mac makes its cards "away"**, not deleted.
5. **Identifiers can change.** A card is recognized by its current identifier, then an earlier one, then equal content, then the same name with a shared number or email. If two cards could fit in the last step, neither is chosen.
6. **One person, several cards.** Each account's own card has its own history. Cards that Contacts shows as one are one person here. Linking and unlinking makes no versions.
7. **A photo is stored once**, by checksum, encrypted. A photo that is still loading is not a change.
8. **A crash loses nothing.** Each check is one transaction, and photos are on disk before it.
9. **History cannot be deleted or changed.** Database triggers refuse it.

## Backups
A backup folder holds dated copies of the encrypted database (`snapshots/`) and the archive's encrypted photos as they are (`media/`). `BackupSet.swift` documents the layout. Each rule has a test:
- A restore point counts only when it is complete: its description is written last.
- Every copied file is read back and compared before it gets its name.
- Restoring needs only the backup and the recovery key. It makes a new folder and never touches an existing archive.
- One damaged photo costs only that photo. A damaged restore point is refused, and older ones still work.
- Verify reads everything. A damaged photo is set aside, so the next backup copies it again.
- 7 daily, 4 weekly and 12 monthly restore points are kept. Photos are never removed.

## Export
`VCardExporter` writes the latest card of each person, one per person: cards from several accounts are combined. It never replaces a file, and stopping leaves nothing behind. Names never lead out of the folder.

The words in the timeline are made by comparing versions, not stored.

`CNContactStoreDidChange` only makes a check happen sooner. `CNChangeHistoryFetchRequest` is not used: Apple does not offer it to Swift, and comparing the full set is needed anyway.

## Trying it without your own contacts
```
swift run make-demo demo
DEV=1 ./build-app.sh
open -n "build/Contacts Archiver Dev.app" --args --demo "$PWD/demo"
```
Add `--export-to <folder>` to export without the folder chooser, and `--background` to start without a window, as at login. With `--demo` the app never touches the real Contacts, the Keychain or the real app's settings, and unlocking asks for nothing. `make-demo demo-big big` makes 5,000 contacts and times everything. `make-demo demo edit` (or `missing`, `empty`, `noaccount`, `back`) changes the made-up address book.

## For contributors
- The look follows Message Archiver and Voicemail Archiver: Home with tiles and "Worth a look", a sectioned sidebar, a list beside a detail pane, settings in the window.
- The menu bar panel is not locked, so it never shows a name or number.
- Keep the text at the bottom of the sidebar short. Long text there pushes the window's content out of view.
- Never commit real contacts, an archive, a key or a screenshot of them.
- Tests must never open `CNContactStore`: macOS would ask for permission.
- Once a version is released, never edit `schema1`. Add a step and raise `schemaVersion`.

## Releasing
`./release.sh` builds for Apple silicon and Intel, signs, has Apple notarize the disk image, and writes checksums. It publishes nothing.
