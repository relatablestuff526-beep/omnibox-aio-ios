import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

struct ExportableFileDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.data, .json, .plainText, .commaSeparatedText, .pdf, .png] }
    var data: Data

    init(data: Data) {
        self.data = data
    }

    init(text: String) {
        self.data = text.data(using: .utf8) ?? Data()
    }

    init(configuration: ReadConfiguration) throws {
        self.data = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

struct CopyButton: View {
    let text: String
    var label: String = "Copy"
    @State private var copied = false

    var body: some View {
        Button {
            UIPasteboard.general.string = text
            Haptics.success()
            withAnimation { copied = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
                withAnimation { copied = false }
            }
        } label: {
            Label(copied ? "Copied" : label, systemImage: copied ? "checkmark" : "doc.on.doc")
        }
    }
}

enum ClipboardHelper {
    static func copy(_ text: String, autoClearAfter seconds: TimeInterval? = nil) {
        UIPasteboard.general.string = text
        Haptics.success()
        if let seconds {
            DispatchQueue.main.asyncAfter(deadline: .now() + seconds) {
                if UIPasteboard.general.string == text {
                    UIPasteboard.general.string = ""
                }
            }
        }
    }

    static var currentString: String? {
        UIPasteboard.general.string
    }
}

extension View {
    func hideKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}
