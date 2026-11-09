import EventKit
import EventKitUI
import SortedNotesCore
import SwiftUI

// Feature F7: erkannte Termine in den Kalender eintragen.
//
// Eingetragen wird über Apples Dialog „Neues Ereignis“ (EKEventEditViewController).
// Er läuft seit iOS 17 außerhalb der App und braucht keine Kalender-Berechtigung:
// Ordly sieht den Kalender nie. Man prüft den Vorschlag und tippt „Hinzufügen“.

extension CalendarEntryMode {
    /// Aktuelle Einstellung, außerhalb von Views ohne `@AppStorage`.
    static var current: CalendarEntryMode {
        UserDefaults.standard.string(forKey: settingsKey).flatMap(CalendarEntryMode.init(rawValue:)) ?? defaultMode
    }
}

/// Einstellung „Automatisch eintragen“: Termine ohne Dialog speichern. Dafür
/// genügt die Erlaubnis, Termine hinzuzufügen (seit iOS 17). Lesen kann Ordly
/// den Kalender damit nicht, auch nicht die selbst eingetragenen Termine.
enum CalendarWriter {
    private static let store = EKEventStore()

    static var canWrite: Bool {
        let status = EKEventStore.authorizationStatus(for: .event)
        return status == .writeOnly || status == .fullAccess
    }

    /// Fragt einmal nach der Erlaubnis. `false`, wenn sie verweigert wurde.
    static func requestAccess() async -> Bool {
        if canWrite { return true }
        return (try? await store.requestWriteOnlyAccessToEvents()) ?? false
    }

    /// Speichert den Termin im Standardkalender. `false` ohne Erlaubnis oder bei Fehlern.
    static func add(_ appointment: AppointmentSuggestion, notes: String) -> Bool {
        guard canWrite, let calendar = store.defaultCalendarForNewEvents else { return false }
        let event = EKEvent(eventStore: store)
        event.calendar = calendar
        event.title = appointment.title
        event.startDate = appointment.start
        event.endDate = appointment.end
        event.isAllDay = appointment.isAllDay
        event.notes = notes
        do {
            try store.save(event, span: .thisEvent)
            return true
        } catch {
            return false
        }
    }

    /// Öffnet die Kalender-App am Tag des Termins.
    static func showURL(for appointment: AppointmentSuggestion) -> URL? {
        URL(string: "calshow:\(appointment.start.timeIntervalSinceReferenceDate)")
    }
}

/// Auswahl unter dem Schalter „Termine in den Kalender“ in den Einstellungen.
struct CalendarModePicker: View {
    @AppStorage(AppFeature.calendarEvents.settingsKey)
    private var allowsCalendar = AppFeature.calendarEvents.isEnabledByDefault
    @AppStorage(CalendarEntryMode.settingsKey) private var mode = CalendarEntryMode.defaultMode
    @State private var accessDenied = false

    var body: some View {
        if allowsCalendar {
            Picker(selection: $mode) {
                ForEach(CalendarEntryMode.allCases) { mode in
                    Text(mode.title).tag(mode)
                }
            } label: {
                Label {
                    Text("Termine eintragen")
                    Text(mode.summary)
                } icon: {
                    Image(systemName: "calendar")
                }
            }
            .pickerStyle(.navigationLink)
            .onChange(of: mode) { _, newMode in
                guard newMode == .automatic else { return }
                Task {
                    if await !CalendarWriter.requestAccess() {
                        mode = .openDialog
                        accessDenied = true
                    }
                }
            }
            .alert("Kein Zugriff auf den Kalender", isPresented: $accessDenied) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Erlaube Ordly in den iOS-Einstellungen unter Datenschutz → Kalender, Termine hinzuzufügen. Bis dahin öffnet sich der Dialog direkt.")
            }
        }
    }
}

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
