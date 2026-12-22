import AppKit
import ContactsCore
import ServiceManagement
import SwiftUI

struct SettingsView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var settings = model.settings
        Form {
            Section("Appearance") {
                Picker("Theme", selection: $settings.theme) { ForEach(Theme.allCases) { Text($0.name).tag($0) } }
            }
            SecuritySection()
            Section("Archiving") {
                Picker(selection: $settings.interval) { ForEach(AppSettings.Interval.allCases) { Text($0.name).tag($0) } } label: {
                    Text("Check for changes")
                    Text("Also soon after Contacts changes. Overdue checks run at login and after sleep.")
                }
                StartAtLoginRow()
            }
            Section("Archive") {
                LabeledContent("Location") { Text(model.folder.path).textSelection(.enabled) }
                LabeledContent {
                    Button("Export…", action: model.startExport).disabled(!model.canExport)
                } label: {
                    Text("Export contacts")
                    Text("vCard files that any address book can read. Not encrypted.")
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Settings").navigationSubtitle("")
        .onChange(of: settings.interval) { Task { await model.checkIfDue() } }
    }
}

private struct SecuritySection: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var lock = model.lock
        Section {
            Toggle(isOn: $lock.isRequired) {
                Text(lock.hasTouchID ? "Require Touch ID to open" : "Require your password to open")
                Text(lock.isAvailable ? "Your Mac password always works too." : "This Mac account has no password, so the archive cannot be locked.")
            }
            .disabled(!lock.isAvailable)
            if lock.rule != .never {
                Picker(selection: $lock.chosenRule) {
                    Text("1 minute").tag(LockRule.oneMinute)
                    Text("5 minutes").tag(LockRule.fiveMinutes)
                    Text("Only when the window closes").tag(LockRule.closingWindow)
                } label: {
                    Text("Lock when not used for")
                    Text("It also locks when the Mac sleeps or its screen locks.")
                }
                LabeledContent("Lock it right now") { Button("Lock") { lock.lockNow() } }
            }
            RecoveryKeyRow()
        } header: { Text("Security") } footer: {
            Label("Checks keep running while locked. Only seeing the contacts needs you.", systemImage: "arrow.triangle.2.circlepath").formFooter()
        }
    }
}

/// Something loaded for a sheet. Passing it as the `item` hands the content its value. With `isPresented` it can come up blank.
private struct Shown: Identifiable { let id = UUID(), key: String }

private struct RecoveryKeyRow: View {
    @Environment(AppModel.self) private var model
    @State private var shown: Shown?

    var body: some View {
        LabeledContent {
            Button("Show…") { Task { shown = await model.recoveryKey().map { Shown(key: $0) } } }.disabled(model.phase != .ready)
        } label: {
            Text("Recovery key")
            Text("Opens a copy of the archive if this Mac or its Keychain is lost.")
        }
        .sheet(item: $shown) { shown in
            VStack(alignment: .leading, spacing: 14) {
                Text("Recovery key").font(.headline)
                Text(shown.key).font(.system(size: 15, design: .monospaced)).textSelection(.enabled)
                Text("Anyone who has it can open a copy of your archive.").foregroundStyle(.secondary)
                HStack { Spacer(); Button("Done") { self.shown = nil }.keyboardShortcut(.defaultAction) }
            }
            .padding(20).frame(width: 460)
        }
        .onChange(of: model.lock.isLocked) { if model.lock.isLocked { shown = nil } }
    }
}

private struct StartAtLoginRow: View {
    @State private var isOn = false
    @State private var problem: String?

    var body: some View {
        // macOS keeps this setting. It can also be changed in System Settings, so read it, never assume it.
        Toggle(isOn: $isOn) {
            Text("Start at login")
            Text(problem ?? "Keeps the menu bar item running.")
        }
        .disabled(LaunchOptions.current.demo != nil)
        .onAppear { isOn = LoginItem.isOn }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in isOn = LoginItem.isOn }
        .onChange(of: isOn) { _, on in
            guard on != LoginItem.isOn else { return }
            problem = LoginItem.set(on)
            isOn = LoginItem.isOn
        }
    }
}

@MainActor enum LoginItem {
    /// The demo never starts at login.
    private static var isReal: Bool { LaunchOptions.current.demo == nil }
    static var isOn: Bool { isReal && SMAppService.mainApp.status == .enabled }

    /// Returns what went wrong, if anything.
    @discardableResult static func set(_ on: Bool) -> String? {
        guard isReal else { return nil }
        do { on ? try SMAppService.mainApp.register() : try SMAppService.mainApp.unregister() } catch { return error.localizedDescription }
        return SMAppService.mainApp.status == .requiresApproval ? "Allow Contacts Archiver in System Settings > General > Login Items." : nil
    }
}
