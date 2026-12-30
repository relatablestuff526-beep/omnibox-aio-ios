import SwiftUI
import UniformTypeIdentifiers

struct NotesView: View {
    @EnvironmentObject private var store: ProductivityStore
    @State private var search = ""
    @State private var selectedFolder = "All"
    @State private var showArchived = false
    @State private var editingNote: NoteItem?

    private var folders: [String] {
        let base = Set(store.notes.map(\.folder))
        return ["All"] + base.sorted()
    }

    private var filtered: [NoteItem] {
        store.notes
            .filter { $0.isArchived == showArchived }
            .filter { selectedFolder == "All" || $0.folder == selectedFolder }
            .filter {
                search.isEmpty ||
                $0.title.localizedCaseInsensitiveContains(search) ||
                $0.body.localizedCaseInsensitiveContains(search) ||
                $0.tags.contains(where: { $0.localizedCaseInsensitiveContains(search) })
            }
            .sorted {
                if $0.isPinned != $1.isPinned { return $0.isPinned && !$1.isPinned }
                return $0.updatedAt > $1.updatedAt
            }
    }

    var body: some View {
        List {
            Section {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack {
                        ForEach(folders, id: \.self) { folder in
                            Button {
                                selectedFolder = folder
                            } label: {
                                Text(folder)
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 12).padding(.vertical, 6)
                                    .background(selectedFolder == folder ? Color.accentColor : Color(uiColor: .secondarySystemBackground), in: Capsule())
                                    .foregroundStyle(selectedFolder == folder ? Color.white : Color.primary)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                Toggle("Show Archived", isOn: $showArchived).font(.subheadline)
            }

            if filtered.isEmpty {
                EmptyStateCard(systemName: "note.text", title: "No Notes", message: "Tap + to create a Markdown note.")
            } else {
                ForEach(filtered) { note in
                    Button {
                        editingNote = note
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                if note.isPinned { Image(systemName: "pin.fill").font(.caption2).foregroundStyle(.orange) }
                                Text(note.title.isEmpty ? "Untitled" : note.title).font(.headline).foregroundStyle(.primary)
                                Spacer()
                                Text(note.folder).font(.caption2).foregroundStyle(.secondary)
                            }
                            Text(note.body).font(.caption).foregroundStyle(.secondary).lineLimit(2)
                            if !note.tags.isEmpty {
                                Text(note.tags.map { "#\($0)" }.joined(separator: " "))
                                    .font(.caption2).foregroundStyle(Color.accentColor)
                            }
                        }
                    }
                    .swipeActions {
                        Button(role: .destructive) {
                            store.notes.removeAll { $0.id == note.id }
                        } label: { Label("Delete", systemImage: "trash") }
                        Button {
                            if let idx = store.notes.firstIndex(where: { $0.id == note.id }) {
                                store.notes[idx].isArchived.toggle()
                            }
                        } label: { Label(note.isArchived ? "Unarchive" : "Archive", systemImage: "archivebox") }
                        .tint(.indigo)
                    }
                    .swipeActions(edge: .leading) {
                        Button {
                            if let idx = store.notes.firstIndex(where: { $0.id == note.id }) {
                                store.notes[idx].isPinned.toggle()
                            }
                        } label: { Label(note.isPinned ? "Unpin" : "Pin", systemImage: "pin") }
                        .tint(.orange)
                    }
                }
            }
        }
        .searchable(text: $search, prompt: "Filter notes & tags…")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    let fresh = NoteItem(title: "", body: "", folder: selectedFolder == "All" ? "General" : selectedFolder)
                    store.notes.insert(fresh, at: 0)
                    editingNote = fresh
                } label: { Image(systemName: "plus") }
            }
        }
        .sheet(item: $editingNote) { note in
            NoteEditorSheet(note: note) { updated in
                if let idx = store.notes.firstIndex(where: { $0.id == updated.id }) {
                    store.notes[idx] = updated
                } else {
                    store.notes.insert(updated, at: 0)
                }
            }
        }
    }
}

private struct NoteEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State var note: NoteItem
    @State private var tagsText: String
    @State private var preview = false
    @State private var showExporter = false
    let onSave: (NoteItem) -> Void

    init(note: NoteItem, onSave: @escaping (NoteItem) -> Void) {
        self._note = State(initialValue: note)
        self._tagsText = State(initialValue: note.tags.joined(separator: ", "))
        self.onSave = onSave
    }

    private var wordCount: Int {
        note.body.split(whereSeparator: { $0.isWhitespace || $0.isNewline }).count
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("Mode", selection: $preview) {
                    Text("Edit").tag(false)
                    Text("Markdown Preview").tag(true)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal).padding(.vertical, 8)

                if preview {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 10) {
                            Text(note.title.isEmpty ? "Untitled" : note.title).font(.title2.weight(.bold))
                            if let attr = try? AttributedString(markdown: note.body) {
                                Text(attr).frame(maxWidth: .infinity, alignment: .leading)
                            } else {
                                Text(note.body).frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                        .padding()
                    }
                } else {
                    Form {
                        TextField("Title", text: $note.title).font(.headline)
                        TextField("Folder", text: $note.folder)
                        TextField("Tags (comma separated)", text: $tagsText)
                        Section("Body (Markdown supported)") {
                            TextEditor(text: $note.body).frame(minHeight: 240).font(.body.monospaced())
                        }
                        Section {
                            Text("\(wordCount) words • \(note.body.count) characters")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .navigationTitle("Edit Note")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showExporter = true } label: { Image(systemName: "square.and.arrow.up") }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        note.tags = tagsText.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
                        note.updatedAt = Date()
                        onSave(note)
                        dismiss()
                    }
                }
            }
            .fileExporter(
                isPresented: $showExporter,
                document: ExportableFileDocument(text: "# \(note.title)\n\n\(note.body)"),
                contentType: .plainText,
                defaultFilename: "\(note.title.isEmpty ? "note" : note.title).md"
            ) { _ in }
        }
    }
}
