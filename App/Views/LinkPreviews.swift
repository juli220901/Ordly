import LinkPresentation
import SortedNotesCore
import SwiftUI
import UIKit

// Feature I10: Links in Notizen mit Titel und Vorschaubild der Webseite.
// Geladen wird erst, wenn eine Notiz mit Link geöffnet wird.

struct LinkInfo {
    var title: String?
    var image: UIImage?
}

@MainActor
final class LinkMetadataCache {
    static let shared = LinkMetadataCache()
    private var infos: [URL: LinkInfo] = [:]
    private var tasks: [URL: Task<LinkInfo, Never>] = [:]

    func cachedInfo(for url: URL) -> LinkInfo? {
        infos[url]
    }

    func info(for url: URL) async -> LinkInfo {
        if let info = infos[url] {
            return info
        }
        if let task = tasks[url] {
            return await task.value
        }
        let task = Task { await Self.fetch(url) }
        tasks[url] = task
        let info = await task.value
        infos[url] = info
        tasks[url] = nil
        return info
    }

    private static func fetch(_ url: URL) async -> LinkInfo {
        let provider = LPMetadataProvider()
        provider.timeout = 10
        guard let metadata = try? await provider.startFetchingMetadata(for: url) else {
            return LinkInfo()
        }
        let image = await loadImage(from: metadata.imageProvider ?? metadata.iconProvider)
        return LinkInfo(title: metadata.title, image: image)
    }

    private static func loadImage(from provider: NSItemProvider?) async -> UIImage? {
        guard let provider, provider.canLoadObject(ofClass: UIImage.self) else { return nil }
        return await withCheckedContinuation { continuation in
            provider.loadObject(ofClass: UIImage.self) { object, _ in
                let image = (object as? UIImage)?.preparingThumbnail(of: CGSize(width: 160, height: 160))
                continuation.resume(returning: image)
            }
        }
    }
}

/// Vorschauen für die Links einer Notiz, wenn die Funktion an ist.
struct LinkPreviews: View {
    let text: String
    @AppStorage(AppFeature.linkPreviews.settingsKey)
    private var showsPreviews = AppFeature.linkPreviews.isEnabledByDefault

    var body: some View {
        if showsPreviews {
            ForEach(LinkDetection.links(in: text).prefix(3), id: \.self) { url in
                LinkPreviewCard(url: url)
            }
        }
    }
}

private struct LinkPreviewCard: View {
    let url: URL
    @State private var info: LinkInfo?

    var body: some View {
        Link(destination: url) {
            HStack(spacing: 12) {
                Group {
                    if let image = info?.image {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                    } else {
                        Image(systemName: "link")
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .background(.quaternary)
                    }
                }
                .frame(width: 44, height: 44)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    if let title = info?.title, !title.isEmpty {
                        Text(title)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.primary)
                            .lineLimit(2)
                    } else if info == nil {
                        Text("Lädt …")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    Text(LinkDetection.displayHost(of: url))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
            }
            .padding(8)
            .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
        .task(id: url) {
            info = LinkMetadataCache.shared.cachedInfo(for: url)
            // Im Demo-Modus (Screenshots in der CI) nichts aus dem Internet laden.
            if DemoScene.current != nil {
                info = LinkInfo()
            } else if info == nil {
                info = await LinkMetadataCache.shared.info(for: url)
            }
        }
    }
}
