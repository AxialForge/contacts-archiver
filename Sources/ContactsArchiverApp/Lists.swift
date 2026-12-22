import ContactsCore
import SwiftUI

struct PeopleList: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        let wantsDeleted = model.section == .deleted
        // A search looks everywhere, so an old number also finds someone who was deleted.
        let people = model.library.people.filter { ($0.state == .deleted) == wantsDeleted }
        let rows = model.hits ?? (wantsDeleted ? people.sorted { $0.since > $1.since } : people).map { Archive.Hit(person: $0, oldValue: nil) }
        List(selection: $model.selection) {
            ForEach(rows) { PersonRow(hit: $0, showsState: model.hits != nil || !wantsDeleted).tag($0.id) }
        }
        .safeAreaInset(edge: .top, spacing: 0) { if !model.missing.isEmpty { MissingBanner(count: model.missing.count) } }
        .overlay {
            if model.hits?.isEmpty == true { ContentUnavailableView.search(text: model.query) } else if rows.isEmpty {
                if wantsDeleted { ContentUnavailableView("Nothing deleted", systemImage: "person.crop.circle.badge.checkmark", description: Text("Contacts deleted after the first check stay here, with the date it was noticed.")) } else if model.isChecking { ProgressView() } else {
                    ContentUnavailableView("No contacts yet", systemImage: "person.crop.circle", description: Text("They appear after the first check."))
                }
            }
        }
    }
}

private struct PersonRow: View {
    let hit: Archive.Hit, showsState: Bool

    var body: some View {
        let p = hit.person
        HStack(spacing: 10) {
            Avatar(name: p.name, isCompany: p.isCompany, photo: p.photo, size: 32)
            VStack(alignment: .leading, spacing: 1) {
                Text(p.name).lineLimit(1)
                Group {
                    if let old = hit.oldValue { Text("Used to have \(old)") }
                    else if p.state == .deleted { Text("Deletion noticed \(Format.date(p.since))") }
                    else { Text(p.subtitle) }
                }
                .font(.callout).foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer(minLength: 4)
            if showsState { StateBadge(state: p.state) }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }
}

struct StateBadge: View {
    let state: Archive.State
    var body: some View {
        switch state {
        case .present: EmptyView()
        case .deleted: Badge("Deleted", .plain)
        case .missing: Badge("Missing", .warning)
        case .away: Badge("Account off", .plain).help("The account this contact is in is not on this Mac right now.")
        }
    }
}

private struct MissingBanner: View {
    let count: Int
    @Environment(AppModel.self) private var model
    @State private var isAsking = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("\(count) \(count == 1 ? "contact is" : "contacts are") missing").fontWeight(.semibold)
            Text("So many at once is often a sync problem. They are not marked as deleted. If they come back, nothing happens.").foregroundStyle(.secondary)
            Button("They were deleted…") { isAsking = true }
        }
        .font(.callout).padding(12).frame(maxWidth: .infinity, alignment: .leading).background(Palette.warning, in: .rect(cornerRadius: 8)).padding(8).background(.background)
        .confirmationDialog("Mark \(count) contacts as deleted?", isPresented: $isAsking) {
            Button("Mark as deleted") { Task { await model.confirmMissing() } }
            Button("Keep waiting", role: .cancel) {}
        } message: { Text("Look in Contacts first. Their cards and history stay in the archive either way.") }
    }
}

struct RecentList: View {
    @Environment(AppModel.self) private var model
    @State private var chosen: Int64?

    var body: some View {
        List(selection: $chosen) {
            ForEach(model.library.recent) { r in
                VStack(alignment: .leading, spacing: 2) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(r.name).fontWeight(.semibold).lineLimit(1)
                        Spacer()
                        Text(Format.date(r.at)).font(.callout).foregroundStyle(.secondary)
                    }
                    ForEach(r.lines, id: \.self) { Text($0).font(.callout).foregroundStyle(.secondary).lineLimit(3) }
                }
                .padding(.vertical, 3).tag(r.id)
            }
        }
        .onChange(of: chosen) { if let r = model.library.recent.first(where: { $0.id == chosen }) { (model.selection, model.chosenEntry) = (r.person, r.id) } }
        .overlay {
            if model.library.recent.isEmpty { ContentUnavailableView("No changes yet", systemImage: "clock", description: Text("History starts at the first check. Changes appear here from then on.")) }
        }
    }
}
