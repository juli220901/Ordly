import SwiftUI

/// Feature I31: Anleitung für den Kurzbefehl, der Apple Notizen nach Ordly holt.
struct ImportGuideView: View {
    @Environment(\.openURL) private var openURL

    private let steps: [(title: String, detail: String)] = [
        ("Neuen Kurzbefehl anlegen", "Öffne die Kurzbefehle-App und tippe auf „+“."),
        ("„Notizen suchen“ hinzufügen", "Suche die Aktion der Notizen-App. Ohne Filter findet sie alle Notizen. Schalte „Limit“ aus."),
        ("„Wiederholen mit jedem Objekt“ hinzufügen", "Die Aktion geht die gefundenen Notizen der Reihe nach durch."),
        ("„Notiz in Ordly importieren“ hineinziehen", "Setze bei „Text“ das „Wiederholungsobjekt“ ein. Tippe auf den Pfeil der Aktion und setze bei „Erstellt am“ und „Ordner“ ebenfalls das Wiederholungsobjekt ein und wähle dessen Erstellungsdatum bzw. Ordner."),
        ("Kurzbefehl ausführen", "Beim ersten Mal fragt iOS, ob der Kurzbefehl auf deine Notizen zugreifen darf."),
    ]

    var body: some View {
        List {
            Section {
                ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        Text("\(index + 1)")
                            .font(.headline)
                            .foregroundStyle(.tint)
                            .monospacedDigit()
                        VStack(alignment: .leading, spacing: 4) {
                            Text(step.title)
                                .font(.headline)
                            Text(step.detail)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 2)
                }
            } footer: {
                Text("Heißt ein Ordner wie eine deiner Kategorien, landen seine Notizen direkt dort. Alle anderen sortiert Ordly ein, sobald du die App öffnest. Gesperrte Notizen gibt Apple nicht heraus.")
            }

            Section {
                Button("Kurzbefehle öffnen", systemImage: "square.2.layers.3d") {
                    if let url = URL(string: "shortcuts://create-shortcut") {
                        openURL(url)
                    }
                }
            } footer: {
                Text("Du kannst den Kurzbefehl gefahrlos mehrmals ausführen: Bereits importierte Notizen überspringt Ordly. Deine Apple Notizen bleiben unverändert.")
            }
        }
        .navigationTitle("Aus Apple Notizen")
    }
}
