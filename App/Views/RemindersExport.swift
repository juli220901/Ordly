import EventKit
import SortedNotesCore
import SwiftUI
import UIKit

// Feature I3: To-dos und Einkaufslisten an Apples Erinnerungen-App übergeben.
// Anders als beim Kalender (F7) gibt es dafür keinen Dialog von Apple, deshalb
// fragt die App einmal nach Zugriff auf die Erinnerungen. Man wählt vorher
// Liste und Einträge selbst aus.

/// Was übergeben werden soll.
struct RemindersExport: Identifiable {
    let id = UUID()
    let drafts: [ReminderDraft]
    /// Notizen, die danach als „in Erinnerungen“ markiert werden.
    let notes: [Note]
    /// Feature F1: Einträge einer Ankreuzliste, je Entwurf (gleicher Index).
    var items: [[ListItem]] = []

    static func note(_ note: Note) -> RemindersExport {
        RemindersExport(
            drafts: [ReminderDrafts.draft(forNote: note.originalText ?? note.text, createdAt: note.createdAt, calendar: .current)],
            notes: [note]
        )
    }

    /// Offene Einträge einer Ankreuzliste, gleiche nur einmal.
    static func items(_ items: [ListItem]) -> RemindersExport {
        let reference = items.compactMap { $0.note?.createdAt }.max() ?? .now
        var drafts: [ReminderDraft] = []
        var grouped: [[ListItem]] = []
        for group in ChecklistGrouping.groups(of: items.map(\.text)) {
            let members = group.map { items[$0] }
            guard var draft = ReminderDrafts.drafts(forItems: [members[0].text], createdAt: reference, calendar: .current).first else {
                continue
            }
            draft.id = drafts.count
            drafts.append(draft)
            grouped.append(members)
        }
        let notes = Array(Set(items.compactMap(\.note)))
        return RemindersExport(drafts: drafts, notes: notes, items: grouped)
    }
}

extension View {
    func remindersExportSheet(_ export: Binding<RemindersExport?>) -> some View {
        sheet(item: export) { current in
            RemindersExportView(export: current)
        }
    }
}

/// Menüeintrag „An Erinnerungen übergeben“ für eine Notiz.
struct RemindersMenuButton: View {
    let note: Note
    let onSelect: (RemindersExport) -> Void
    @AppStorage(AppFeature.remindersApp.settingsKey)
    private var allowsReminders = AppFeature.remindersApp.isEnabledByDefault

    var body: some View {
        if allowsReminders, !note.text.isEmpty {
            Button(
                note.remindersAddedAt == nil ? "An Erinnerungen übergeben" : "Nochmals an Erinnerungen übergeben",
                systemImage: "list.bullet.rectangle"
            ) {
                onSelect(.note(note))
            }
        }
    }
}

private struct RemindersExportView: View {
    let export: RemindersExport
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(SortingCoordinator.self) private var coordinator

    private enum Access {
        case unknown
        case granted
        case denied
    }

    @State private var store = EKEventStore()
    @State private var access = Access.unknown
    @State private var lists: [EKCalendar] = []
    @State private var listID: String?
    @State private var selected: Set<Int> = []
    @State private var checksOff = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("An Erinnerungen")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Abbrechen") { dismiss() }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Übergeben") { save() }
                            .disabled(access != .granted || selected.isEmpty || listID == nil)
                    }
                }
        }
        .task {
            selected = Set(export.drafts.map(\.id))
            await requestAccess()
        }
        .alert("Nicht gespeichert", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
    }

    @ViewBuilder
    private var content: some View {
        switch access {
        case .unknown:
            ProgressView()
        case .denied:
            ContentUnavailableView {
                Label("Kein Zugriff auf Erinnerungen", systemImage: "list.bullet.rectangle")
            } description: {
                Text("Erlaube Ordly den Zugriff auf deine Erinnerungen in den iOS-Einstellungen.")
            } actions: {
                Button("Einstellungen öffnen") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        openURL(url)
                    }
                }
                .buttonStyle(.borderedProminent)
            }
        case .granted:
            Form {
                Section {
                    Picker("Liste", selection: $listID) {
                        ForEach(lists, id: \.calendarIdentifier) { list in
                            Text(list.title).tag(Optional(list.calendarIdentifier))
                        }
                    }
                }
                Section {
                    ForEach(export.drafts) { draft in
                        Toggle(isOn: binding(for: draft.id)) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(draft.title)
                                if let due = draft.due {
                                    Label(
                                        draft.hasTime
                                            ? due.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).hour().minute())
                                            : due.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated)),
                                        systemImage: "clock"
                                    )
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                } footer: {
                    Text("Erkannte Fristen werden als Fälligkeit übernommen, Uhrzeiten auch als Hinweis.")
                }
                if !export.items.isEmpty {
                    Section {
                        Toggle("Danach in Ordly abhaken", isOn: $checksOff)
                    }
                }
            }
        }
    }

    private func binding(for id: Int) -> Binding<Bool> {
        Binding {
            selected.contains(id)
        } set: { isOn in
            if isOn { selected.insert(id) } else { selected.remove(id) }
        }
    }

    private func requestAccess() async {
        let granted = (try? await store.requestFullAccessToReminders()) ?? false
        guard granted else {
            access = .denied
            return
        }
        lists = store.calendars(for: .reminder)
            .filter(\.allowsContentModifications)
            .sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
        listID = store.defaultCalendarForNewReminders()?.calendarIdentifier ?? lists.first?.calendarIdentifier
        access = .granted
    }

    private func save() {
        guard let listID, let list = store.calendar(withIdentifier: listID) else { return }
        let calendar = Calendar.current
        do {
            for draft in export.drafts where selected.contains(draft.id) {
                let reminder = EKReminder(eventStore: store)
                reminder.calendar = list
                reminder.title = draft.title
                reminder.notes = draft.notes
                if let due = draft.due {
                    let components: Set<Calendar.Component> = draft.hasTime
                        ? [.year, .month, .day, .hour, .minute]
                        : [.year, .month, .day]
                    reminder.dueDateComponents = calendar.dateComponents(components, from: due)
                    if draft.hasTime {
                        reminder.addAlarm(EKAlarm(absoluteDate: due))
                    }
                }
                try store.save(reminder, commit: false)
            }
            try store.commit()
        } catch {
            store.reset()
            errorMessage = "Die Erinnerungen konnten nicht gespeichert werden."
            return
        }

        let items = checksOff
            ? export.drafts.indices.filter { selected.contains(export.drafts[$0].id) && export.items.indices.contains($0) }
                .flatMap { export.items[$0] }
            : []
        coordinator.markAddedToReminders(export.notes, checkingOff: items)
        dismiss()
    }
}
