import PhotosUI
import SwiftUI
import UIKit

// Feature F8: Fotos in Notizen. Bilderleiste unter dem Text statt Bildern im
// Text, damit der Editor schlicht bleibt.

enum ImageSource: Identifiable {
    case library
    case camera

    var id: Self { self }
}

/// Einträge für ein Menü „Foto hinzufügen“.
struct AddImageMenuItems: View {
    let onSelect: (ImageSource) -> Void
    let onPaste: () -> Void

    var body: some View {
        Button("Aus Mediathek", systemImage: "photo.on.rectangle") {
            onSelect(.library)
        }
        if UIImagePickerController.isSourceTypeAvailable(.camera) {
            Button("Foto aufnehmen", systemImage: "camera") {
                onSelect(.camera)
            }
        }
        if UIPasteboard.general.hasImages {
            Button("Foto einsetzen", systemImage: "doc.on.clipboard") {
                onPaste()
            }
        }
    }
}

enum PastedImages {
    /// Fotos aus der Zwischenablage, schon verkleinert.
    static func data() -> [Data] {
        (UIPasteboard.general.images ?? []).compactMap(ImageAnalyzer.jpegData(from:))
    }
}

extension View {
    /// Zeigt Mediathek oder Kamera, solange `source` gesetzt ist, und liefert die
    /// ausgewählten Fotos als verkleinertes JPEG.
    func imageInput(_ source: Binding<ImageSource?>, onAdd: @escaping ([Data]) -> Void) -> some View {
        modifier(ImageInputModifier(source: source, onAdd: onAdd))
    }
}

private struct ImageInputModifier: ViewModifier {
    @Binding var source: ImageSource?
    let onAdd: ([Data]) -> Void
    @State private var selection: [PhotosPickerItem] = []

    func body(content: Content) -> some View {
        content
            .photosPicker(
                isPresented: Binding(get: { source == .library }, set: { if !$0 { source = nil } }),
                selection: $selection,
                maxSelectionCount: 10,
                matching: .images
            )
            .fullScreenCover(isPresented: Binding(get: { source == .camera }, set: { if !$0 { source = nil } })) {
                CameraPicker { image in
                    source = nil
                    if let image, let data = ImageAnalyzer.jpegData(from: image) {
                        onAdd([data])
                    }
                }
                .ignoresSafeArea()
            }
            .onChange(of: selection) { _, items in
                guard !items.isEmpty else { return }
                selection = []
                Task {
                    var result: [Data] = []
                    for item in items {
                        if let data = try? await item.loadTransferable(type: Data.self),
                           let jpeg = ImageAnalyzer.jpegData(from: data) {
                            result.append(jpeg)
                        }
                    }
                    if !result.isEmpty {
                        onAdd(result)
                    }
                }
            }
    }
}

/// Kamera über `UIImagePickerController`. `onFinish(nil)` bei Abbruch.
private struct CameraPicker: UIViewControllerRepresentable {
    let onFinish: (UIImage?) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onFinish: onFinish)
    }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ controller: UIImagePickerController, context: Context) {}

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let onFinish: (UIImage?) -> Void

        init(onFinish: @escaping (UIImage?) -> Void) {
            self.onFinish = onFinish
        }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            onFinish(info[.originalImage] as? UIImage)
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            onFinish(nil)
        }
    }
}

/// Kleine Vorschaubilder, damit Listen nicht jedes Mal das ganze Foto dekodieren.
@MainActor
final class ThumbnailCache {
    static let shared = ThumbnailCache()
    private let cache = NSCache<NSString, UIImage>()

    func thumbnail(for key: String, side: CGFloat = 160, load: () -> Data?) -> UIImage? {
        let cacheKey = "\(key)-\(Int(side))" as NSString
        if let cached = cache.object(forKey: cacheKey) {
            return cached
        }
        guard let data = load(), let image = UIImage(data: data),
              let thumbnail = image.preparingThumbnail(of: thumbnailSize(for: image.size, side: side)) else { return nil }
        cache.setObject(thumbnail, forKey: cacheKey)
        return thumbnail
    }

    private func thumbnailSize(for size: CGSize, side: CGFloat) -> CGSize {
        let scale = side / max(min(size.width, size.height), 1)
        return CGSize(width: size.width * scale, height: size.height * scale)
    }
}

/// Ein Foto in der Bilderleiste.
struct ImageStripItem: Identifiable {
    let id: String
    let load: () -> Data?
}

/// Bilderleiste: Vorschaubilder, Antippen öffnet das Foto groß.
struct ImageStrip: View {
    let items: [ImageStripItem]
    /// Ohne diese Angabe lassen sich Fotos nicht entfernen.
    var onRemove: ((String) -> Void)?
    var side: CGFloat = 64
    @State private var shown: ImageStripItem?

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(items) { item in
                    Button {
                        shown = item
                    } label: {
                        Thumbnail(key: item.id, side: side, load: item.load)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Foto")
                    .overlay(alignment: .topTrailing) {
                        if let onRemove {
                            Button {
                                withAnimation { onRemove(item.id) }
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .symbolRenderingMode(.palette)
                                    .foregroundStyle(.white, .black.opacity(0.6))
                                    .font(.title3)
                            }
                            .buttonStyle(.plain)
                            .offset(x: 6, y: -6)
                            .accessibilityLabel("Foto entfernen")
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 8)
        }
        .fullScreenCover(item: $shown) { item in
            ImageViewer(item: item, onRemove: onRemove.map { remove in
                { remove(item.id) }
            })
        }
    }
}

struct Thumbnail: View {
    let key: String
    let side: CGFloat
    let load: () -> Data?

    var body: some View {
        Group {
            if let image = ThumbnailCache.shared.thumbnail(for: key, side: side * 2, load: load) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                Image(systemName: "photo")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(.quaternary)
            }
        }
        .frame(width: side, height: side)
        .clipShape(RoundedRectangle(cornerRadius: side / 6, style: .continuous))
    }
}

/// Ein Foto im Vollbild, zum Teilen oder Entfernen.
private struct ImageViewer: View {
    let item: ImageStripItem
    let onRemove: (() -> Void)?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Group {
                if let data = item.load(), let image = UIImage(data: data) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .toolbar {
                            ToolbarItem(placement: .bottomBar) {
                                let preview = Image(uiImage: image)
                                ShareLink(item: preview, preview: SharePreview("Foto", image: preview))
                            }
                        }
                } else {
                    ContentUnavailableView("Foto nicht verfügbar", systemImage: "photo")
                }
            }
            .background(Color.black)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Fertig") { dismiss() }
                }
                if let onRemove {
                    ToolbarItem(placement: .destructiveAction) {
                        Button("Entfernen", systemImage: "trash", role: .destructive) {
                            dismiss()
                            onRemove()
                        }
                    }
                }
            }
            .toolbarBackground(.visible, for: .navigationBar, .bottomBar)
        }
    }
}
