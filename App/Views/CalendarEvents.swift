import EventKit
import EventKitUI
import SortedNotesCore
import SwiftUI

// Feature F7: erkannte Termine in den Kalender eintragen.
//
// Eingetragen wird über Apples Dialog „Neues Ereignis“ (EKEventEditViewController).
// Er läuft seit iOS 17 außerhalb der App und braucht keine Kalender-Berechtigung:
// sortedNotes sieht den Kalender nie. Man prüft den Vorschlag und tippt „Hinzufügen“.

/// Ein Termin, der gerade zum Eintragen angeboten wird.
struct CalendarDraft: Identifiable {
    let id = UUID()
    let note: Note
    let appointment: AppointmentSuggestion
}

extension AppointmentSuggestion {
    /// Kurz für Listen und Hinweise, z. B. „Di., 10. Nov., 14:00“.
    var dateText: String {
        if isAllDay {
            return start.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
        }
        return start.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).hour().minute())
    }
}

/// Apples Dialog „Neues Ereignis“, vorausgefüllt mit dem erkannten Termin.
struct EventEditView: UIViewControllerRepresentable {
    let draft: CalendarDraft
    /// `true`, wenn der Termin gesichert wurde.
    let onFinish: (Bool) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onFinish: onFinish)
    }

    func makeUIViewController(context: Context) -> EKEventEditViewController {
        let store = EKEventStore()
        let event = EKEvent(eventStore: store)
        event.title = draft.appointment.title
        event.startDate = draft.appointment.start
        event.endDate = draft.appointment.end
        event.isAllDay = draft.appointment.isAllDay
        event.notes = draft.note.originalText ?? draft.note.text

        let controller = EKEventEditViewController()
        controller.eventStore = store
        controller.event = event
        controller.editViewDelegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ controller: EKEventEditViewController, context: Context) {}

    @MainActor
    final class Coordinator: NSObject, EKEventEditViewDelegate {
        let onFinish: (Bool) -> Void

        init(onFinish: @escaping (Bool) -> Void) {
            self.onFinish = onFinish
        }

        func eventEditViewController(_ controller: EKEventEditViewController, didCompleteWith action: EKEventEditViewAction) {
            onFinish(action == .saved)
        }
    }
}

extension View {
    /// Zeigt den Kalender-Dialog, solange `draft` gesetzt ist.
    func calendarEventSheet(_ draft: Binding<CalendarDraft?>) -> some View {
        sheet(item: draft) { current in
            EventEditView(draft: current) { saved in
                if saved {
                    current.note.calendarEventAddedAt = .now
                }
                draft.wrappedValue = nil
            }
            .ignoresSafeArea()
        }
    }
}

/// Menüeintrag „In Kalender eintragen“, nur wenn ein Termin erkannt wurde.
struct CalendarMenuButton: View {
    let note: Note
    let onSelect: (CalendarDraft) -> Void
    @AppStorage(AppFeature.calendarEvents.settingsKey)
    private var allowsCalendar = AppFeature.calendarEvents.isEnabledByDefault

    var body: some View {
        if allowsCalendar, let appointment = note.appointment() {
            Button(
                note.calendarEventAddedAt == nil ? "In Kalender eintragen" : "Nochmals in Kalender eintragen",
                systemImage: "calendar.badge.plus"
            ) {
                onSelect(CalendarDraft(note: note, appointment: appointment))
            }
        }
    }
}

/// Vorschlag unter einer Notiz: „Termin eintragen: Zahnarzt, Di., 10. Nov., 14:00“.
struct CalendarSuggestionBar: View {
    let note: Note
    let onSelect: (CalendarDraft) -> Void
    @AppStorage(AppFeature.calendarEvents.settingsKey)
    private var allowsCalendar = AppFeature.calendarEvents.isEnabledByDefault

    var body: some View {
        if allowsCalendar, let appointment = note.appointment() {
            if note.calendarEventAddedAt == nil {
                Button {
                    onSelect(CalendarDraft(note: note, appointment: appointment))
                } label: {
                    Label("Termin eintragen: \(appointment.title), \(appointment.dateText)", systemImage: "calendar.badge.plus")
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .foregroundStyle(.tint)
                }
                .buttonStyle(.bordered)
                .tint(.accentColor)
            } else {
                Label("Im Kalender: \(appointment.dateText)", systemImage: "calendar.badge.checkmark")
            }
        }
    }
}
