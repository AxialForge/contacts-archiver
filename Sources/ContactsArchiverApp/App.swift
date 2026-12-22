import AppKit
import ContactsCore
import SwiftUI

@main
struct ContactsArchiverApp: App {
    @NSApplicationDelegateAdaptor private var delegate: AppDelegate

    var body: some Scene {
        Window("Contacts Archiver", id: "main") {
            RootView().environment(delegate.model).frame(minWidth: 980, minHeight: 560).background(WindowSetup())
        }
        .defaultSize(width: 1180, height: 760)
        .commands {
            CommandGroup(replacing: .newItem) {
                CheckNowCommand(model: delegate.model)
                LockCommand(model: delegate.model)
            }
        }
        Settings { SettingsView().environment(delegate.model) }
    }
}

private struct CheckNowCommand: View {
    let model: AppModel
    var body: some View {
        Button("Check Now") { Task { await model.check() } }.keyboardShortcut("r").disabled(model.isChecking || model.phase != .ready)
    }
}

private struct LockCommand: View {
    let model: AppModel
    var body: some View {
        Button("Lock Archive") { model.lock.lockNow() }.keyboardShortcut("l").disabled(model.lock.isLocked || model.phase != .ready)
    }
}

/// macOS would otherwise save a picture of the contacts for the next launch.
private struct WindowSetup: NSViewRepresentable {
    final class Finder: NSView {
        override func viewDidMoveToWindow() {
            window?.isRestorable = false
            window?.acceptsMouseMovedEvents = true // moving over the window counts as using it
        }
    }
    func makeNSView(context: Context) -> Finder { Finder() }
    func updateNSView(_ view: Finder, context: Context) {}
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let model = AppModel()
    private var timer: Timer?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let workspace = NSWorkspace.shared.notificationCenter, leaving = #selector(didLeaveMac)
        workspace.addObserver(self, selector: #selector(didWake), name: NSWorkspace.didWakeNotification, object: nil)
        for name in [NSWorkspace.willSleepNotification, NSWorkspace.sessionDidResignActiveNotification] { workspace.addObserver(self, selector: leaving, name: name, object: nil) }
        DistributedNotificationCenter.default().addObserver(self, selector: leaving, name: Notification.Name("com.apple.screenIsLocked"), object: nil)
        NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .leftMouseDown, .rightMouseDown, .scrollWheel, .mouseMoved]) { [model] event in
            model.lock.noteUse()
            return event
        }
        let timer = Timer(timeInterval: 30, repeats: true) { [model] _ in Task { @MainActor in await model.checkIfDue() } }
        timer.tolerance = 10
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
        Task { await model.start() }
    }

    @objc private func didLeaveMac() { model.lock.handle(.leftMac) }
    @objc private func didWake() { Task { await model.checkIfDue() } }

    /// Lets a backup or restore stop cleanly first.
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        let backup = model.backup, restore = model.latestRestore
        guard backup.isRunning || restore?.isRunning == true else { return .terminateNow }
        backup.cancel()
        restore?.cancel()
        Task {
            while backup.isRunning || restore?.isRunning == true { try? await Task.sleep(for: .milliseconds(50)) }
            sender.reply(toApplicationShouldTerminate: true)
        }
        return .terminateLater
    }

    /// Checks go on while the window is closed.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
}

struct RootView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ZStack {
            switch model.phase {
            case .starting: ProgressView()
            case .setup: SetupView()
            case .recovery(let key): RecoveryKeyView(key: key)
            case .needsKey: EnterKeyView()
            case .failed(let text): ContentUnavailableView("The archive could not be opened", systemImage: "exclamationmark.triangle", description: Text(text))
            // The content is taken away, not covered.
            case .ready: if model.lock.isLocked { LockView() } else { MainView() }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onDisappear { model.lock.handle(.windowClosed) }
        // Also reachable from setup, on a new Mac.
        .sheet(item: Bindable(model).restore) { RestoreView(restore: $0) }
    }
}

struct MainView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if model.section == .backup {
            NavigationSplitView { SidebarView().navigationSplitViewColumnWidth(min: 190, ideal: 210, max: 260) } detail: { BackupView() }
        } else { ContactsView() }
    }
}

private struct ContactsView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        NavigationSplitView {
            SidebarView().navigationSplitViewColumnWidth(min: 190, ideal: 210, max: 260)
        } content: {
            Group { if model.section == .recent { RecentList() } else { PeopleList() } }
                .navigationSplitViewColumnWidth(min: 250, ideal: 290, max: 420)
        } detail: {
            if let detail = model.detail { PersonView(detail: detail).id(detail.person.id) } else {
                ContentUnavailableView("No contact selected", systemImage: "person.crop.circle", description: Text("Choose a contact to see how its card changed."))
            }
        }
        .searchable(text: $model.query, prompt: "Names, numbers, old values")
        .task(id: model.query) {
            if !model.query.isEmpty, model.section == .recent { model.section = .contacts }
            await model.search()
        }
        .navigationTitle(model.section.rawValue)
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button { Task { await model.check() } } label: {
                    if model.isChecking { ProgressView().controlSize(.small) } else { Label("Check Now", systemImage: "arrow.clockwise") }
                }
                .disabled(model.isChecking).help("Look for changes in Contacts now")
                Button("Lock", systemImage: "lock") { model.lock.lockNow() }.help("Lock the archive")
            }
        }
        .alert("That did not work", isPresented: $model.actionProblem.isPresent) {} message: { Text(model.actionProblem ?? "") }
    }
}

extension Optional {
    var isPresent: Bool {
        get { self != nil }
        set { if !newValue { self = nil } }
    }
}

struct SidebarView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        List(selection: Binding { model.section } set: { if let s = $0 { model.section = s } }) {
            ForEach(AppModel.Section.allCases) { s in
                Label(s.rawValue, systemImage: s.symbol).badge(s == .deleted ? model.deletedCount : 0).tag(s)
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { CheckStatusView() }
    }
}

private struct CheckStatusView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Divider().padding(.bottom, 6)
            if model.isDemo { Text("Made-up contacts").fontWeight(.semibold).foregroundStyle(Palette.warningText) }
            Text("Last good check").fontWeight(.semibold)
            Text(model.status?.lastGoodCheck.map(Format.moment) ?? "None yet")
            if let start = model.status?.historyStart { Text("History starts \(Format.date(start))").foregroundStyle(.secondary) }
            if let advice = model.backup.advice { Text(advice).foregroundStyle(Palette.warningText).lineLimit(3) }
            if let text = model.problem ?? model.status?.lastNote { Text(text).foregroundStyle(Palette.warningText).lineLimit(8).help(text).padding(.top, 4) }
        }
        .font(.callout).padding(.horizontal, 16).padding(.bottom, 14).frame(maxWidth: .infinity, alignment: .leading)
    }
}
