import Foundation

public enum ArchiveError: Error, CustomStringConvertible, Equatable {
    case noPermission
    case contactsBusy
    case notFound(String)
    case wrongKey
    case keyMissing
    case badRecoveryKey
    case keychain(Int32)
    case alreadyRunning
    case archiveExists(String)
    case newerArchive(Int64)
    case cannotWrite(String)
    case damagedMedia(String)

    public var description: String {
        switch self {
        case .noPermission: "Contacts Archiver may not read your contacts. Turn it on in System Settings > Privacy & Security > Contacts. Nothing in the archive was changed."
        case .contactsBusy: "Contacts changed while it was being read. The next check tries again."
        case .notFound(let p): "Not found: \(p)."
        case .wrongKey: "The key does not open this archive."
        case .keyMissing: "This archive's key was not found. Enter the recovery key."
        case .badRecoveryKey: "That recovery key is not valid. Check it for typing mistakes."
        case .keychain(let s): "Keychain error \(s)."
        case .alreadyRunning: "Another check is already writing to this archive."
        case .archiveExists(let p): "There is already an archive in \(p)."
        case .newerArchive(let v): "This archive was made by a newer version of the app (format \(v))."
        case .cannotWrite(let p): "Cannot write to \(p). The disk may be full or read-only."
        case .damagedMedia(let n): "Stored photo \(n) is damaged or missing."
        }
    }
}
