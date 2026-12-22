# Privacy

Contacts Archiver has no account, no analytics and no ads. The authors never see your data.

**Network:** the app makes no connections of its own, with one exception that is off until you turn it on. **Look for new versions** asks GitHub once a day for the latest version number. GitHub sees your internet address and that the request comes from this app, as with any website. Nothing about you, your Mac or your archive is sent. If you choose iCloud Drive or a network share for backups, macOS sends the encrypted files there.

## What it reads
Contacts, if you allow it: names, companies, numbers, emails, addresses, dates, related names, links and photos, from every account on this Mac. It never changes them. Notes and contact groups are not read.

## What it stores
- **The archive**, in `~/Library/Application Support/Contacts Archiver`. The database is encrypted with SQLCipher (AES-256), each photo with AES-256-GCM.
- **The key**, in your login Keychain. The recovery key is the same key in readable form.
- **Settings**, such as the schedule and backup locations, in the app's preferences. They hold no contacts.
- **Backups**, where you put them. Encrypted with the same key. File sizes, dates, and the number of contacts and photos can be seen without it.

## What is not encrypted
- **Exports and saved copies.** Anyone who can open a vCard file can read it.
- **Values you copy.** They are on the clipboard, where other apps can read them.
- **Contacts itself.** The app does not change how Apple stores your contacts. Turn on FileVault to protect them.

## What the lock does
Touch ID or your Mac password guards the window, and locking clears what was loaded. Checks go on while it is locked. The menu bar panel never shows a name or number. The lock does not protect against software that runs as you with full access to this Mac.

## Other people
Your archive keeps details that people may have changed or asked you to delete. Think of them before you share an export, and follow the law where you live.
