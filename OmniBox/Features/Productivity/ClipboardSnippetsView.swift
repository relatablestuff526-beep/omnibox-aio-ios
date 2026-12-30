import SwiftUI

struct ClipboardSnippetsView: View {
    @EnvironmentObject private var store: ProductivityStore
    @State private var showAdd = false
    @State private var title = ""
    @State private var content = ""
    @State private var category = "Snippet"

    var body: some View {
        List {
            Section("Quick Capture") {
                Button {
                    if let clip = ClipboardHelper.currentString, !clip.isEmpty {
                        store.snippets.insert(SnippetItem(title: "Clipboard \(Date().formatted(date: .omitted, time: .shortened))", content: clip, category: "Clipboard"), at: 0)
                        Haptics.success()
                    }
                } label: {
                    Label("Save Current Clipboard", systemImage: "doc.on.clipboard")
                }
            }

            Section("Saved Snippets (\(store.snippets.count))") {
                if store.snippets.isEmpty {
                    Text("No snippets saved yet.").foregroundStyle(.secondary)
                }
                ForEach(store.snippets) { item in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(item.title).font(.headline)
                            Spacer()
                            Text(item.category).font(.caption2).foregroundStyle(.secondary)
                        }
                        Text(item.content).font(.caption.monospaced()).foregroundStyle(.secondary).lineLimit(3)
                        HStack {
                            CopyButton(text: item.content, label: "Copy").buttonStyle(.bordered).controlSize(.small)
                            Spacer()
                        }
                    }
                    .swipeActions {
                        Button(role: .destructive) {
                            store.snippets.removeAll { $0.id == item.id }
                        } label: { Label("Delete", systemImage: "trash") }
                    }
                }
            }
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button { showAdd = true } label: { Image(systemName: "plus") }
            }
        }
        .sheet(isPresented: $showAdd) {
            NavigationStack {
                Form {
                    TextField("Title", text: $title)
                    Picker("Category", selection: $category) {
                        Text("Snippet").tag("Snippet")
                        Text("Template").tag("Template")
                        Text("Clipboard").tag("Clipboard")
                    }
                    Section("Content") { TextEditor(text: $content).frame(minHeight: 140) }
                }
                .navigationTitle("New Snippet")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Cancel") { showAdd = false } }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Save") {
                            store.snippets.insert(SnippetItem(title: title, content: content, category: category), at: 0)
                            title = ""; content = ""; showAdd = false
                        }
                        .disabled(title.isEmpty || content.isEmpty)
                    }
                }
            }
        }
    }
}
