import PhotosUI
import SwiftUI
import Vision

struct OCRScannerView: View {
    @EnvironmentObject private var productivity: ProductivityStore
    @State private var selectedItem: PhotosPickerItem?
    @State private var previewImage: UIImage?
    @State private var extractedText = ""
    @State private var isProcessing = false
    @State private var savedBanner = false

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                PhotosPicker(selection: $selectedItem, matching: .images) {
                    Label("Pick Photo to Extract Text", systemImage: "photo.badge.plus")
                        .frame(maxWidth: .infinity).padding(.vertical, 12)
                }
                .buttonStyle(.borderedProminent)
                .onChange(of: selectedItem) { _, item in
                    guard let item else { return }
                    Task { await runOCR(item: item) }
                }

                if let img = previewImage {
                    Image(uiImage: img)
                        .resizable().scaledToFit()
                        .frame(maxHeight: 240)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }

                if isProcessing {
                    ProgressView("Running on-device Vision OCR…")
                }

                if !extractedText.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Extracted Text").font(.headline)
                        TextEditor(text: $extractedText)
                            .frame(minHeight: 160)
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.secondary.opacity(0.25)))
                        HStack {
                            CopyButton(text: extractedText, label: "Copy").buttonStyle(.bordered)
                            Button {
                                productivity.addNote(title: "OCR Scan \(Date().formatted(date: .abbreviated, time: .shortened))", body: extractedText, folder: "Scans")
                                savedBanner = true
                                Haptics.success()
                            } label: {
                                Label(savedBanner ? "Saved to Notes" : "Save to Notes", systemImage: "note.text.badge.plus")
                            }
                            .buttonStyle(.borderedProminent)
                        }
                    }
                    .omniCard()
                } else if !isProcessing && previewImage == nil {
                    EmptyStateCard(systemName: "text.viewfinder", title: "On-Device OCR", message: "Choose any screenshot, receipt, or document photo to extract text privately via Apple Vision.")
                }
            }
            .padding()
        }
        .omniBackground()
    }

    private func runOCR(item: PhotosPickerItem) async {
        isProcessing = true
        savedBanner = false
        defer { isProcessing = false }
        guard let data = try? await item.loadTransferable(type: Data.self),
              let uiImage = UIImage(data: data),
              let cg = uiImage.cgImage else {
            extractedText = "Could not load selected image."
            return
        }
        previewImage = uiImage
        let req = VNRecognizeTextRequest()
        req.recognitionLevel = .accurate
        req.usesLanguageCorrection = true
        let handler = VNImageRequestHandler(cgImage: cg, options: [:])
        do {
            try handler.perform([req])
            let lines = (req.results ?? []).compactMap { $0.topCandidates(1).first?.string }
            extractedText = lines.isEmpty ? "No readable text found." : lines.joined(separator: "\n")
        } catch {
            extractedText = "OCR failed: \(error.localizedDescription)"
        }
    }
}
