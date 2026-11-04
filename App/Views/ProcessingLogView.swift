import SortedNotesCore
import SwiftUI

/// Feature I18: Was Apple Intelligence mit den letzten Notizen gemacht hat.
struct ProcessingLogView: View {
    @Environment(ProcessingLogStore.self) private var store
    @State private var confirmsClearing = false

    var body: some View {
        List {
            Section {
                ForEach(store.log.entries) { entry in
                    NavigationLink {
                        ProcessingLogDetailView(entry: entry)
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(entry.kind.title)
                                    .font(.subheadline.weight(.semibold))
                                Spacer()
                                Text(entry.date, format: .relative(presentation: .named))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Text(entry.input)
                                .lineLimit(2)
                            Text("→ \(entry.result)")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .lineLimit(3)
                        }
                    }
                }
            } footer: {
                Text("Die letzten \(ProcessingLog.maxEntries) Vorgänge, nur auf diesem iPhone gespeichert. Mit „Teilen“ kannst du alles als Text weitergeben, z. B. um Beispiele für bessere Anweisungen zu schicken.")
            }
        }
        .overlay {
            if store.log.entries.isEmpty {
                ContentUnavailableView(
                    "Noch nichts protokolliert",
                    systemImage: "list.bullet.clipboard",
                    description: Text("Schreibe eine Notiz und lass sie einsortieren.")
                )
            }
        }
        .navigationTitle("Protokoll")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                ShareLink(item: store.log.exportText) {
                    Label("Teilen", systemImage: "square.and.arrow.up")
                }
                .disabled(store.log.entries.isEmpty)
                Button("Leeren", systemImage: "trash") {
                    confirmsClearing = true
                }
                .disabled(store.log.entries.isEmpty)
            }
        }
        .confirmationDialog("Protokoll leeren?", isPresented: $confirmsClearing, titleVisibility: .visible) {
            Button("Leeren", role: .destructive) {
                store.clear()
            }
        }
    }
}

private struct ProcessingLogDetailView: View {
    let entry: ProcessingLogEntry

    var body: some View {
        Form {
            Section("Eingabe") {
                Text(entry.input)
                    .textSelection(.enabled)
            }
            Section("Ergebnis") {
                Text(entry.result)
                    .textSelection(.enabled)
            }
            if !entry.detail.isEmpty {
                Section("Details") {
                    Text(entry.detail)
                        .textSelection(.enabled)
                }
            }
            Section {
                LabeledContent("Dauer", value: "\(entry.durationMilliseconds) ms")
                LabeledContent("Zeitpunkt", value: entry.date.formatted(date: .abbreviated, time: .standard))
            }
        }
        .navigationTitle(entry.kind.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}
