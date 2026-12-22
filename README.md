# Contacts Archiver
A Mac app that keeps an encrypted history of your contacts: every version of every card, and contacts you deleted.

- A timeline for each contact in plain words, with the full card as it was at each point
- Deleted contacts stay, with the date the deletion was noticed
- Search finds people by old numbers, emails and names too
- Copy an old value, or save an old card as a vCard file
- Export contacts, deleted ones too, as vCard files that any address book can read (these are not encrypted)
- Encrypted backups to a drive, a network share or iCloud Drive, and restore on this Mac or another
- Runs from the menu bar and starts at login, so changes are noticed soon after they happen
- It never changes Contacts, and never goes online itself. If you choose iCloud Drive for backups, macOS uploads the encrypted files.

**Good to know**
- History starts at the first check. Earlier changes cannot be found.
- The app has to be running to notice changes. If something changes twice between two checks, only the last state is seen.
- Notes on cards and contact groups are not archived. Apple allows reading notes only with a special permission.

Not released yet. macOS 14.4 or later. MIT license. How it works: [docs/Architecture.md](docs/Architecture.md).
