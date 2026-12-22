import AppKit
import ContactsCore
import SwiftUI

struct SettingsView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var lock = model.lock
        Form {
            Section("Security") {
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
                }
                RecoveryKeyRow()
            }
            Section("Archive") {
                LabeledContent {
                    Button("Show in Finder") { NSWorkspace.shared.activateFileViewerSelecting([model.folder]) }
                } label: {
                    Text("Location")
                    Text("Encrypted. Backups are made in the main window, under Backup.")
                }
            }
        }
        .formStyle(.grouped).frame(width: 520).fixedSize(horizontal: false, vertical: true)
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
