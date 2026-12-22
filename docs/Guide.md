# Guide

![Home](images/home.jpg)

*The pictures show made-up people.*

## Setting up
1. **Allow access to Contacts.** macOS asks you once.
2. **Start the archive** and save the recovery key in a password manager or on paper. It is the only way to open your archive or a backup if this Mac or its Keychain is lost. The app can show it again under Settings, as long as this Mac works.

The first check runs right away. History starts there: what changed earlier cannot be found.

## The timeline
Choose a contact to see every change that was noticed, newest first. Click one to see the full card as it was then. You can copy any value, or click **Save a Copy…** to save that card as a vCard file. Opening the file offers to add it to Contacts.

Dates are when the app **noticed** a change. If the app was not running, that can be later than the change itself.

Someone who is in two accounts, such as iCloud and Google, is one person here, with a card for each account.

## Deleted and missing contacts
- **Deleted** contacts stay in the archive for good.
- **Missing** means that many contacts, or a whole account, vanished at once. That is often a sync problem. If they come back, nothing happens. If you did delete them, click **They Were Deleted…**.
- **Account off** means the account they are in is not on this Mac right now. If you add it again, their history goes on.

## Checks
The app checks soon after Contacts changes, every 15 minutes, after sleep and at login. You can change this in Settings, or pause it from the menu bar. Closing the window does not stop it. **Quit** does.

If no check has run for 3 days, or a backup is 3 days late, you get a notification. macOS asks once whether the app may send them.

## New versions
The app does not look for new versions unless you turn that on in Settings. Then it asks GitHub once a day and tells you on Home. It never downloads or installs anything by itself.

## Exporting
**File > Export Contacts…** writes all contacts, the deleted ones, or everyone, as one vCard file or a folder with a file for each. The files are not encrypted. Opening one on a Mac that already has these contacts can create duplicates.

## Backups
Add a drive, network share or iCloud Drive under **Backup**. Backups run by themselves while the app is open and the place can be reached.

- Everything in a backup is encrypted. Your recovery key opens it.
- It keeps 7 daily, 4 weekly and 12 monthly restore points.
- **Verify** reads the whole backup to prove it can be restored. Do this once for each new place, and now and then after that.
- A backup on the same disk as the archive does not help if that disk fails.

## Restoring, or moving to a new Mac
Click **Restore…** under Backup, or **Restore from a backup instead…** on the setup screen of a new Mac, and pick the backup and a restore point. On a new Mac, type the recovery key. Restoring makes a new copy and never changes Contacts or an existing archive.

## If something goes wrong
| What you see | What to do |
| --- | --- |
| "may not read your contacts" | Turn on Contacts Archiver in System Settings > Privacy & Security > Contacts. |
| "returned no contacts at all" | Open Contacts and see if it is still syncing. Nothing was changed in the archive. |
| "This archive's key was not found" | Enter your recovery key. |
| A backup "cannot write" or "cannot read" | See if the drive is connected, and look in System Settings > Privacy & Security > Files & Folders. |

**When you [report a problem](https://github.com/AxialForge/contacts-archiver/issues), never attach your archive, a recovery key, or screenshots of real contacts.**

## Removing the app
Turn off **Start at login** in Settings, quit from the menu bar, and move the app to the Trash. Your archive and backups stay until you delete them. The key is in Keychain Access, as "Contacts Archiver key". **Without that key or your recovery key, nothing can open the archive again.**
