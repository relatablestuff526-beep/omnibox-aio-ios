import PDFKit
import PhotosUI
import SwiftUI
import UniformTypeIdentifiers

struct PDFToolkitView: View {
    @State private var pickerItems: [PhotosPickerItem] = []
    @State private var generatedPDFData: Data?
    @State private var showImporter = false
    @State private var showExporter = false
    @State private var statusText = ""

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Images to PDF").font(.headline)
                    PhotosPicker(selection: $pickerItems, maxSelectionCount: 20, matching: .images) {
                        Label("Select Photos to Build PDF", systemImage: "photo.stack")
                            .frame(maxWidth: .infinity).padding(.vertical, 8)
                    }
                    .buttonStyle(.borderedProminent)
                    .onChange(of: pickerItems) { _, items in
                        Task { await buildPDFFromPhotos(items) }
                    }
                }
                .omniCard()

                VStack(alignment: .leading, spacing: 10) {
                    Text("Open & Merge PDFs").font(.headline)
                    Button {
                        showImporter = true
                    } label: {
                        Label("Import / Merge PDF Files", systemImage: "doc.badge.plus")
                            .frame(maxWidth: .infinity).padding(.vertical, 8)
                    }
                    .buttonStyle(.bordered)
                    if !statusText.isEmpty {
                        Text(statusText).font(.caption).foregroundStyle(.secondary)
                    }
                }
                .omniCard()

                if let data = generatedPDFData, let doc = PDFDocument(data: data) {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("Preview (\(doc.pageCount) pages)").font(.headline)
                            Spacer()
                            Button("Export PDF") { showExporter = true }.buttonStyle(.borderedProminent).controlSize(.small)
                        }
                        PDFKitPreview(document: doc)
                            .frame(height: 360)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .omniCard()
                }
            }
            .padding()
        }
        .omniBackground()
        .fileImporter(isPresented: $showImporter, allowedContentTypes: [.pdf], allowsMultipleSelection: true) { result in
            switch result {
            case .success(let urls):
                mergePDFs(urls: urls)
            case .failure(let err):
                statusText = err.localizedDescription
            }
        }
        .fileExporter(
            isPresented: $showExporter,
            document: ExportableFileDocument(data: generatedPDFData ?? Data()),
            contentType: .pdf,
            defaultFilename: "OmniBox-Document.pdf"
        ) { _ in }
    }

    private func buildPDFFromPhotos(_ items: [PhotosPickerItem]) async {
        guard !items.isEmpty else { return }
        var images: [UIImage] = []
        for item in items {
            if let data = try? await item.loadTransferable(type: Data.self), let img = UIImage(data: data) {
                images.append(img)
            }
        }
        guard !images.isEmpty else { return }
        let pageRect = CGRect(x: 0, y: 0, width: 612, height: 792) // US Letter
        let renderer = UIGraphicsPDFRenderer(bounds: pageRect)
        let pdf = renderer.pdfData { ctx in
            for img in images {
                ctx.beginPage()
                let scale = min((pageRect.width - 36) / img.size.width, (pageRect.height - 36) / img.size.height)
                let w = img.size.width * scale
                let h = img.size.height * scale
                img.draw(in: CGRect(x: (pageRect.width - w) / 2, y: (pageRect.height - h) / 2, width: w, height: h))
            }
        }
        generatedPDFData = pdf
        statusText = "Created \(images.count)-page PDF (\(pdf.count / 1024) KB)."
        Haptics.success()
    }

    private func mergePDFs(urls: [URL]) {
        let merged = PDFDocument()
        var idx = 0
        for url in urls {
            let access = url.startAccessingSecurityScopedResource()
            defer { if access { url.stopAccessingSecurityScopedResource() } }
            if let doc = PDFDocument(url: url) {
                for p in 0..<doc.pageCount {
                    if let page = doc.page(at: p) {
                        merged.insert(page, at: idx)
                        idx += 1
                    }
                }
            }
        }
        if let data = merged.dataRepresentation(), merged.pageCount > 0 {
            generatedPDFData = data
            statusText = "Merged \(urls.count) file(s) → \(merged.pageCount) pages."
            Haptics.success()
        } else {
            statusText = "Could not merge selected PDFs."
        }
    }
}

private struct PDFKitPreview: UIViewRepresentable {
    let document: PDFDocument

    func makeUIView(context: Context) -> PDFView {
        let v = PDFView()
        v.autoScales = true
        v.document = document
        return v
    }

    func updateUIView(_ uiView: PDFView, context: Context) {
        uiView.document = document
    }
}
