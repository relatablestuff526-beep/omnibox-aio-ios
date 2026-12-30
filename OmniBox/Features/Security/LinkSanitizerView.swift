import SwiftUI

struct LinkSanitizerView: View {
    @State private var inputURL = "https://example.com/article?id=42&utm_source=newsletter&utm_medium=email&fbclid=IwAR123&gclid=abc"

    private var sanitized: (clean: String, removed: [String]) {
        DevToolsEngine.sanitizeURL(inputURL)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Paste Tracking URL").font(.headline)
                    TextEditor(text: $inputURL)
                        .frame(minHeight: 90)
                        .font(.subheadline.monospaced())
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.secondary.opacity(0.25)))
                    Button("Paste from Clipboard") {
                        if let clip = ClipboardHelper.currentString { inputURL = clip }
                    }.buttonStyle(.bordered)
                }
                .omniCard()

                VStack(alignment: .leading, spacing: 10) {
                    Text("Clean URL").font(.headline)
                    Text(sanitized.clean)
                        .font(.subheadline.monospaced())
                        .foregroundStyle(.green)
                        .textSelection(.enabled)
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.green.opacity(0.1), in: RoundedRectangle(cornerRadius: 10))
                    if sanitized.removed.isEmpty {
                        Text("No tracking parameters detected.").font(.caption).foregroundStyle(.secondary)
                    } else {
                        Text("Removed: \(sanitized.removed.joined(separator: ", "))")
                            .font(.caption.bold()).foregroundStyle(.orange)
                    }
                    HStack {
                        CopyButton(text: sanitized.clean, label: "Copy Clean URL").buttonStyle(.borderedProminent)
                        ShareLink(item: sanitized.clean) { Label("Share", systemImage: "square.and.arrow.up") }
                            .buttonStyle(.bordered)
                    }
                }
                .omniCard()
            }
            .padding()
        }
        .omniBackground()
    }
}
