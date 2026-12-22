import ContactsCore
import SwiftUI

/// What the menu bar item opens. It never shows a name or number, because it is not locked.
struct MenuPanel: View {
    let openArchive: () -> Void
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if model.phase == .ready {
                MenuSummary()
                Divider()
                MenuFacts()
                Divider()
                MenuButtons()
            } else { Text(notReady).fixedSize(horizontal: false, vertical: true) }
            HStack {
                Button("Open archive") {
                    dismiss()
                    openArchive()
                }
                Spacer()
                Button("Quit") { NSApp.terminate(nil) }.help("Stops automatic checks until you open the app again")
            }
            .buttonStyle(.link).padding(.top, 4)
        }
        .font(.system(size: 13)).padding(18).frame(width: 320)
    }

    private var notReady: String {
        switch model.phase {
        case .starting: "Opening the archive…"
        case .setup, .recovery: "Set up your archive to start checking."
        case .needsKey: "The archive needs its recovery key."
        case .failed(let text): text
        case .ready: ""
        }
    }
}

private struct MenuSummary: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(model.isDemo ? "Archived through (made-up contacts)" : "Archived through").foregroundStyle(.secondary)
            Text(model.status?.lastGoodCheck.map(Format.moment) ?? "Not yet").font(.system(size: 22, weight: .bold))
            if let text = model.problem ?? model.status?.lastNote { Text(text).foregroundStyle(Palette.warningText) }
            if let advice = model.backup.advice { Text(advice).foregroundStyle(Palette.warningText) }
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

private struct MenuFacts: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(spacing: 10) {
            HStack {
                Text("Last check").foregroundStyle(.secondary)
                Spacer()
                Text(model.lastCheckText).fontWeight(.semibold)
            }
            HStack {
                Text("Next check").foregroundStyle(.secondary)
                Spacer()
                NextCheckText(prefix: "").fontWeight(.semibold)
            }
        }
    }
}

private struct MenuButtons: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        HStack(spacing: 8) {
            Button(model.isChecking ? "Checking…" : "Run now") { Task { await model.check() } }
                .buttonStyle(.borderedProminent).controlSize(.large).disabled(model.isChecking)
            Button(model.settings.isPaused ? "Resume" : "Pause") {
                model.settings.isPaused.toggle()
                Task { await model.checkIfDue() }
            }
            .controlSize(.large).help("Pausing stops automatic checks. Backups go on.")
        }
    }
}
