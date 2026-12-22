import AppKit
import Contacts
import ContactsCore
import Observation
import UniformTypeIdentifiers

@MainActor @Observable
final class AppModel {
    enum Phase: Equatable { case starting, setup, recovery(String), needsKey, failed(String), ready }
    enum Section: String, CaseIterable, Identifiable {
        case contacts = "Contacts", deleted = "Deleted", recent = "Recent changes"
        var id: Self { self }
        var symbol: String {
            switch self {
            case .contacts: "person.crop.circle"
            case .deleted: "person.crop.circle.badge.xmark"
            case .recent: "clock.arrow.circlepath"
            }
        }
    }

    private(set) var phase = Phase.starting
    var section = Section.contacts
    private(set) var library = Library()
    private(set) var status: Archive.Status?
    private(set) var isChecking = false
    private(set) var problem: String?
    var actionProblem: String?
    var query = ""
    private(set) var hits: [Archive.Hit]?
    var selection: Int64? { didSet { if selection != oldValue { chosenEntry = nil; Task { await loadDetail() } } } }
    private(set) var detail: Archive.Detail?
    /// The point in the timeline to show. Nil: the newest.
    var chosenEntry: Int64?
    let lock = ArchiveLock(options: LaunchOptions.current)

    @ObservationIgnored private let options = LaunchOptions.current
    @ObservationIgnored private(set) var reader: ArchiveReader?
    @ObservationIgnored private var lastAttempt: CheckSchedule.Attempt?
    @ObservationIgnored private var changeWait: Task<Void, Never>?
    @ObservationIgnored private let schedule = CheckSchedule(interval: 15 * 60)
    var folder: URL { options.archiveFolder }
    var isDemo: Bool { options.demo != nil }

    init() {
        lock.onLock = { [weak self] in self?.forgetContent() }
        guard !isDemo else { return }
        NotificationCenter.default.addObserver(forName: .CNContactStoreDidChange, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.contactsChanged() }
        }
    }

    var deletedCount: Int { library.people.count { $0.state == .deleted } }
    var missing: [Archive.Person] { library.people.filter { $0.state == .missing } }

    // MARK: Opening and setting up

    func start() async {
        guard phase == .starting else { return }
        if Archive.exists(at: folder) { await open() } else { phase = .setup }
        await checkIfDue()
    }

    private func open() async {
        let folder = folder, options = options
        do {
            reader = ArchiveReader(try await Task.detached { try Archive.open(at: folder, keyStore: options.keyStore) }.value)
            phase = .ready
            await refresh()
        } catch ArchiveError.keyMissing { phase = .needsKey } catch { phase = .failed("\(error)") }
    }

    func createArchive() async {
        if options.demo == nil, !AppleContacts.isAllowed { return }
        do { phase = .recovery(try Archive.create(at: folder, keyStore: options.keyStore).key.recoveryKey) } catch { phase = .failed("\(error)") }
    }

    func recoveryKeySaved() async {
        lock.openWithoutAsking() // a new, empty archive, and its maker is here
        await open()
        await check(trigger: "first")
    }

    func open(with recoveryKey: String) async -> String? {
        do {
            let key = try MasterKey(recoveryKey: recoveryKey)
            try options.keyStore(Archive.open(at: folder, key: key).id).save(key)
        } catch { return "\(error)" }
        lock.openWithoutAsking() // the recovery key is stronger proof than a fingerprint
        await open()
        return nil
    }

    func unlock(passwordOnly: Bool = false) async {
        if await lock.unlock(passwordOnly: passwordOnly) { await refresh() }
    }

    /// Nil if the owner did not confirm.
    func recoveryKey() async -> String? {
        guard let id = reader?.archiveID, await lock.confirm("show the recovery key") else { return nil }
        return try? options.keyStore(id).load()?.recoveryKey
    }

    /// Locking drops what was read, so nothing private is left behind the lock screen.
    private func forgetContent() {
        (library, hits, query, detail, selection, actionProblem) = (Library(), nil, "", nil, nil, nil)
        if let reader { Task { await reader.forgetPhotos() } }
    }

    // MARK: Reading

    func refresh() async {
        guard let reader else { return }
        if !lock.isLocked {
            do {
                let fresh = try await reader.library()
                // It may have locked while reading.
                if !lock.isLocked { library = fresh }
            } catch { problem = "\(error)" }
            if hits != nil { await search() }
            await loadDetail()
        }
        status = try? await reader.status().0
    }

    private func loadDetail() async {
        guard !lock.isLocked, let reader, let id = selection else { return detail = nil }
        let fresh = try? await reader.detail(of: id)
        if !lock.isLocked, selection == id { detail = fresh }
    }

    func search() async {
        let text = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let reader, !text.isEmpty else { return hits = nil }
        guard (try? await Task.sleep(for: .milliseconds(150))) != nil else { return }
        let found = (try? await reader.search(text)) ?? []
        if !Task.isCancelled, !lock.isLocked { hits = found }
    }

    func photo(_ sha: String) async -> CGImage? { lock.isLocked ? nil : await reader?.photo(sha) }

    // MARK: Checking

    /// macOS sends this in bursts while contacts sync.
    private func contactsChanged() {
        changeWait?.cancel()
        changeWait = Task {
            guard (try? await Task.sleep(for: .seconds(5))) != nil else { return }
            await check(trigger: "change")
        }
    }

    /// At launch, on wake and by the timer.
    func checkIfDue() async {
        if schedule.isDue(after: lastAttempt, now: Date()) { await check(trigger: "timer") }
    }

    func check(trigger: String = "manual") async {
        guard !isChecking, phase == .ready else { return }
        isChecking = true
        defer { isChecking = false }
        let folder = folder, options = options, startedAt = Date()
        do {
            _ = try await Task.detached(priority: .utility) {
                try Checker(archive: try Archive.open(at: folder, keyStore: options.keyStore), source: try options.source()).run(trigger: trigger)
            }.value
            (problem, lastAttempt) = (nil, .init(startedAt: startedAt, succeeded: true))
        } catch {
            lastAttempt = .init(startedAt: startedAt, succeeded: false)
            if error as? ArchiveError != .alreadyRunning { problem = "\(error)" }
        }
        await refresh()
    }

    func confirmMissing() async {
        guard !lock.isLocked, let reader else { return }
        do { try await reader.confirmMissing() } catch { actionProblem = "\(error)" }
        await refresh()
    }

    // MARK: Taking something out

    func copy(_ text: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }

    func saveVCard(_ card: CardContent, at time: Int64) async {
        var photo: Data?
        if let sha = card.photo {
            do { photo = try await reader?.photoData(sha) } catch { return actionProblem = "\(error)" }
        }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.vCard]
        panel.nameFieldStringValue = VCard.fileName(card, date: Date(ms: time).formatted(.iso8601.year().month().day()))
        panel.message = "The file is not encrypted. Opening it lets you add the card to Contacts again."
        guard await panel.begin() == .OK, let url = panel.url else { return }
        do { try VCard.file(card, photo: photo).write(to: url, options: .atomic) } catch { actionProblem = error.localizedDescription }
    }
}
