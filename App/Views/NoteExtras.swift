import SortedNotesCore
import SwiftData
import SwiftUI

// Kleine Bausteine für Fristen (I23), Wiedervorlage (I22) und gesperrte Kategorien (I25).

/// Feature I23: Frist mit Farbe nach Dringlichkeit.
struct DeadlineBadge: View {
    let deadline: Date

    var body: some View {
        let status = DeadlineStatus(deadline: deadline, now: .now, calendar: .current)
        CompactLabel(text(for: status), systemImage: status == .overdue ? "exclamationmark.circle" : "clock")
            .foregroundStyle(color(for: status))
    }

    private func text(for status: DeadlineStatus) -> String {
        switch status {
        case .overdue: "überfällig (\(deadline.formatted(.dateTime.day().month(.abbreviated))))"
        case .today: "heute"
        case .tomorrow: "morgen"
        case .upcoming: deadline.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
        }
    }

    private func color(for status: DeadlineStatus) -> Color {
        switch status {
        case .overdue: .red
        case .today, .tomorrow: .orange
        case .upcoming: .secondary
        }
    }
}

/// Feature I22: Menü zum Erinnern an eine Notiz.
struct ReminderMenu: View {
    let note: Note
    /// Ohne diese Angabe gibt es kein „Datum wählen …“.
    var onPickDate: (() -> Void)?
    var onFailure: (() -> Void)?
    @Environment(SortingCoordinator.self) private var coordinator
    @AppStorage(AppFeature.reminders.settingsKey) private var allowsReminders = AppFeature.reminders.isEnabledByDefault

    var body: some View {
        if allowsReminders {
            Menu("Erinnern", systemImage: "bell") {
                ForEach(ReminderPreset.allCases.filter { $0.isAvailable(at: .now, calendar: .current) }) { preset in
                    Button(preset.title, systemImage: preset.symbol) {
                        schedule(at: preset.date(after: .now, calendar: .current))
                    }
                }
                if let onPickDate {
                    Button("Datum wählen …", systemImage: "calendar.badge.plus", action: onPickDate)
                }
                if note.remindAt != nil {
                    Button("Erinnerung entfernen", systemImage: "bell.slash", role: .destructive) {
                        coordinator.removeReminder(for: note)
                    }
                }
            }
        }
    }

    private func schedule(at date: Date) {
        Task {
            let scheduled = await coordinator.setReminder(for: note, at: date)
            if !scheduled {
                onFailure?()
            }
        }
    }
}

/// Feature I22: Notiz, die über eine Mitteilung geöffnet wurde.
struct ReminderNoteView: View {
    @Query private var notes: [Note]

    init(reminderID: String) {
        let id: String? = reminderID
        _notes = Query(filter: #Predicate<Note> { $0.reminderID == id && $0.deletedAt == nil })
    }

    var body: some View {
        if let note = notes.first {
            NoteDetailView(note: note)
                .onAppear {
                    if let remindAt = note.remindAt, remindAt <= .now {
                        note.remindAt = nil
                    }
                }
        } else {
            ContentUnavailableView("Notiz nicht gefunden", systemImage: "bell.slash")
        }
    }
}

/// Feature I25: Platzhalter für eine gesperrte Kategorie.
struct LockedCategoryView: View {
    let categoryID: String
    @Environment(SortingCoordinator.self) private var coordinator

    var body: some View {
        ContentUnavailableView {
            Label("Gesperrt", systemImage: "lock")
        } description: {
            Text("Diese Kategorie ist mit Face ID geschützt.")
        } actions: {
            Button("Entsperren") {
                Task { await coordinator.unlock(categoryID) }
            }
            .buttonStyle(.borderedProminent)
        }
        .task {
            if DemoScene.current == nil {
                await coordinator.unlock(categoryID)
            }
        }
    }
}

/// Symbol und Text mit wenig Abstand, für kleine Angaben in Listenzeilen.
struct CompactLabel: View {
    let text: String
    let systemImage: String

    init(_ text: String, systemImage: String) {
        self.text = text
        self.systemImage = systemImage
    }

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: systemImage)
            Text(text)
        }
    }
}
