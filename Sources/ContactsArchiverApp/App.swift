import AppKit
import ContactsCore
import SwiftUI
import UserNotifications

@main
struct ContactsArchiverApp: App {
    @NSApplicationDelegateAdaptor private var delegate: AppDelegate

    var body: some Scene {
        MenuBarExtra {
            MenuPanel(openArchive: delegate.openWindow).environment(delegate.model)
        } label: {
            MenuBarLabel(model: delegate.model)
        }
        .menuBarExtraStyle(.window)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("Open Archive", action: delegate.openWindow).keyboardShortcut("0")
                CheckNowCommand(model: delegate.model)
                ExportCommand(model: delegate.model)
                LockCommand(model: delegate.model)
            }
            CommandGroup(replacing: .appSettings) { Button("Settings…") { delegate.show(.settings) }.keyboardShortcut(",") }
            CommandGroup(replacing: .help) {
                Link("Contacts Archiver Guide", destination: URL(string: "https://github.com/AxialForge/contacts-archiver/blob/main/docs/Guide.md")!)
                Link("Look for a New Version", destination: URL(string: "https://github.com/AxialForge/contacts-archiver/releases/latest")!)
                Button("Licenses") { if let file = Bundle.main.url(forResource: "Licenses", withExtension: "txt") { NSWorkspace.shared.open(file) } }
            }
            CommandGroup(before: .sidebar) {
                ForEach(Array(AppModel.Section.allCases.dropLast().enumerated()), id: \.element) { n, section in
                    Button(section.rawValue) { delegate.show(section) }.keyboardShortcut(KeyEquivalent(Character("\(n + 1)")))
                }
                Divider()
            }
        }
    }
}

private struct MenuBarLabel: View {
    let model: AppModel
    var body: some View {
        Image(systemName: model.needsAttention ? "exclamationmark.triangle" : model.settings.isPaused ? "pause.circle" : "person.crop.rectangle.stack")
            .accessibilityLabel(model.needsAttention ? "Contacts Archiver, needs attention" : model.settings.isPaused ? "Contacts Archiver, paused" : "Contacts Archiver")
    }
}

private struct CheckNowCommand: View {
    let model: AppModel
    var body: some View {
        Button("Check Now") { Task { await model.check() } }.keyboardShortcut("r").disabled(model.isChecking || model.phase != .ready)
    }
}

private struct ExportCommand: View {
    let model: AppModel
    var body: some View { Button("Export Contacts…", action: model.startExport).keyboardShortcut("e").disabled(!model.canExport) }
}

private struct LockCommand: View {
    let model: AppModel
    var body: some View {
        Button("Lock Archive") { model.lock.lockNow() }.keyboardShortcut("l").disabled(model.lock.isLocked || model.phase != .ready)
    }
}

/// Keeps the app running in the menu bar. The window is made here, not by SwiftUI, so that starting at login does not open it.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate, @preconcurrency UNUserNotificationCenterDelegate {
    let model = AppModel()
    private var window: NSWindow?
    private var timer: Timer?

    func applicationDidFinishLaunching(_ notification: Notification) {
        model.settings.theme.apply()
        UNUserNotificationCenter.current().delegate = self
        Reminder.register()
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

        let event = NSAppleEventManager.shared().currentAppleEvent
        let atLogin = event?.paramDescriptor(forKeyword: keyAEPropData)?.enumCodeValue == keyAELaunchedAsLogInItem
        let isQuiet = atLogin || LaunchOptions.current.startsInBackground
        if !isQuiet { openWindow() }
        Task {
            await model.start()
            // Without an archive there is nothing to do in the background.
            if isQuiet, model.phase == .setup { openWindow() }
            await model.checkIfDue()
        }
    }

    // MARK: Notifications

    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async -> UNNotificationPresentationOptions { [.banner, .list, .sound] }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        await model.start()
        switch response.actionIdentifier {
        case Reminder.run: await model.check(trigger: "reminder")
        case Reminder.snooze: await model.remindTomorrow()
        case UNNotificationDefaultActionIdentifier: openWindow()
        default: break
        }
    }

    func show(_ section: AppModel.Section) {
        if !model.lock.isLocked { model.section = section }
        openWindow()
    }

    // MARK: The window

    func openWindow() {
        let window = window ?? makeWindow()
        self.window = window
        NSApp.setActivationPolicy(.regular)
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        Task { await model.start(); await model.windowOpened() }
    }

    private func makeWindow() -> NSWindow {
        let host = NSHostingController(rootView: RootView().environment(model).frame(minWidth: 1020, minHeight: 560))
        host.sceneBridgingOptions = [.toolbars, .title]
        host.sizingOptions = [.minSize]
        let window = NSWindow(contentViewController: host)
        window.title = "Contacts Archiver"
        window.styleMask = [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]
        window.toolbarStyle = .unified
        window.isReleasedWhenClosed = false
        window.isRestorable = false // macOS would save a picture of the contacts
        window.acceptsMouseMovedEvents = true // moving over the window counts as using it
        window.delegate = self
        window.setContentSize(NSSize(width: 1200, height: 820))
        window.center()
        window.setFrameAutosaveName("main")
        return window
    }

    /// Closing the window leaves only the menu bar item. Checks go on.
    func windowWillClose(_ notification: Notification) {
        model.windowClosed()
        NSApp.setActivationPolicy(.accessory)
    }

    /// By default an open sheet refuses to let the app quit, which also blocks a restart.
    func windowWillBeginSheet(_ notification: Notification) {
        Task { window?.attachedSheet?.preventsApplicationTerminationWhenModal = false }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        openWindow()
        return false
    }

    @objc private func didLeaveMac() { model.lock.handle(.leftMac) }
    @objc private func didWake() { Task { await model.checkIfDue() } }

    /// Lets a backup, restore or export stop cleanly first.
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        let backup = model.backup, restore = model.latestRestore, export = model.latestExport
        guard backup.isRunning || restore?.isRunning == true || export?.isRunning == true else { return .terminateNow }
        backup.cancel()
        restore?.cancel()
        export?.cancel()
        Task {
            while backup.isRunning || restore?.isRunning == true || export?.isRunning == true { try? await Task.sleep(for: .milliseconds(50)) }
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
        // Also reachable from setup, on a new Mac.
        .sheet(item: Bindable(model).restore) { RestoreView(restore: $0) }
    }
}

