# Contacts Archiver

<img src="docs/images/icon.png" width="96" align="right" alt="Contacts Archiver icon">

Contacts Archiver keeps a **permanent, encrypted history of your Mac's contacts**. When a number changes or a contact disappears, the old card is still there, with the date the change was noticed. Everything stays on your Mac.

**[Download the latest version](https://github.com/AxialForge/contacts-archiver/releases/latest/download/ContactsArchiver.dmg)** · [Website](https://axialforge.github.io/contacts-archiver/) · [Guide](docs/Guide.md) · [Privacy](docs/Privacy.md) · [Releases](https://github.com/AxialForge/contacts-archiver/releases)

![A contact with its timeline](docs/images/contact.jpg)

> **This is a beta.** It has been used on one person's real contacts so far, and only for a short time. Keep a backup.

## What it does
- **Shows how each card changed** in plain words, such as "Mobile number changed from … to …", with the full card as it was at each point.
- **Keeps deleted contacts**, with the date the deletion was noticed.
- **Finds people by old values.** Search for a number someone no longer has, and you still find them.
- **Gets things back:** copy an old value, or save an old card as a vCard file.
- **Exports** all contacts, deleted ones too, as vCard files that any address book can read.
- **Checks by itself** from the menu bar: soon after Contacts changes, every 15 minutes, after sleep and at login.
- **Is careful with deletions.** If many contacts vanish at once, that is often a sync problem. They are marked as missing until they return or you confirm.
- **Backs up**, encrypted, to a drive, a network share or iCloud Drive, and restores with only your recovery key.
- **Reminds you** if no check has run for days, or a backup is late.
- **Locks** behind Touch ID or your Mac password, while checks keep running.

## What it cannot do
- Know anything from before the first check. History starts there.
- See a change that was undone between two checks, or while the app was not running.
- Archive the notes on cards. Apple allows that only with a special permission. Contact groups are not archived either.
- Change Contacts. To bring a card back, save it as a vCard file and open that.

## Requirements
- macOS 14.4 or later, on Apple silicon or Intel. So far it has been used on macOS 27 with Apple silicon.
- Permission to read Contacts. macOS asks for it once.

## Install
1. [Download ContactsArchiver.dmg](https://github.com/AxialForge/contacts-archiver/releases/latest/download/ContactsArchiver.dmg), open it, and drag **Contacts Archiver** to **Applications**.
2. Open it from Applications and follow the setup.
3. **Save the recovery key somewhere other than this Mac.** Nobody can recover it for you.

The app is signed with a Developer ID and checked by Apple's notary service, so it opens normally. That is a check for malware, not an App Store review.

## Privacy
No account, no analytics and no ads. The app makes no network connections of its own, unless you turn on the daily look for new versions. The archive is encrypted on disk. [What it reads and stores](docs/Privacy.md).

## Build it yourself
```bash
swift test          # made-up data only, never your own contacts
./build-app.sh      # makes build/Contacts Archiver.app
```
Needs Xcode 16 or later. [How it works inside](docs/Architecture.md), and how to try it with made-up contacts.

## License
[MIT](LICENSE) © 2026 AxialForge. Includes [SQLCipher](Sources/CSQLCipher/LICENSE.md).

See also [Message Archiver](https://github.com/AxialForge/message-archiver), which does the same for Messages.

Contacts Archiver is not made by, or connected to, Apple. iCloud and Touch ID are trademarks of Apple Inc.
