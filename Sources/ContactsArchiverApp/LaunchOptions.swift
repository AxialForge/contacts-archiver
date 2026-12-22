import ContactsCore
import Foundation

/// `--demo <folder>` runs the app on made-up contacts from `make-demo`. It then never touches the real
/// Contacts, the Keychain, or the settings of the real app.
struct LaunchOptions: Sendable {
    let demo: URL?
    /// Starts with only the menu bar item, as at login.
    let startsInBackground: Bool
    /// Where the demo exports to, without asking.
    let exportFolder: URL?
    /// A file the demo reads instead of asking GitHub.
    let releaseInfo: String?
    static let current = LaunchOptions(arguments: CommandLine.arguments)

    init(arguments: [String]) {
        startsInBackground = arguments.contains("--background")
        let i = arguments.firstIndex(of: "--demo")
        demo = i.flatMap { $0 + 1 < arguments.count ? URL(fileURLWithPath: arguments[$0 + 1]) : nil }
        let e = arguments.firstIndex(of: "--export-to")
        exportFolder = demo == nil ? nil : e.flatMap { $0 + 1 < arguments.count ? URL(fileURLWithPath: arguments[$0 + 1]) : nil }
        let r = arguments.firstIndex(of: "--release-info")
        releaseInfo = demo == nil ? nil : r.flatMap { $0 + 1 < arguments.count ? arguments[$0 + 1] : nil }
        // A mistyped demo must not quietly open the real archive.
        if i != nil, demo == nil { fatalError("--demo needs a folder") }
    }

    var defaults: UserDefaults { demo == nil ? .standard : UserDefaults(suiteName: "io.github.axialforge.contacts-archiver.demo") ?? .standard }

    /// Each demo folder has settings of its own.
    func key(_ name: String) -> String { demo.map { "\(name) \($0.path)" } ?? name }

    /// Set once a restored archive is in use. Otherwise it is in the usual place.
    var hasRememberedFolder: Bool { defaults.string(forKey: key("archiveFolder")) != nil }
    func remember(folder: URL) { defaults.set(folder.path, forKey: key("archiveFolder")) }

    var archiveFolder: URL {
        if let path = defaults.string(forKey: key("archiveFolder")) { return URL(fileURLWithPath: path) }
        return demo?.appendingPathComponent("archive") ?? URL.applicationSupportDirectory.appendingPathComponent("Contacts Archiver/Contacts Archive")
    }

    func keyStore(_ id: String) -> KeyStore {
        if let demo { return FileKeyStore(demo.appendingPathComponent("demo.key")) }
        return KeychainKeyStore(archiveID: id)
    }

    func source() throws -> ContactsSource {
        if let demo { return try DemoContacts(file: demo.appendingPathComponent("contacts.json")) }
        return AppleContacts()
    }

    var isAllowed: Bool { demo != nil || AppleContacts.isAllowed }
}
