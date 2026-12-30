import SwiftUI

struct GlobalSearchView: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var productivity: ProductivityStore
    @EnvironmentObject private var finance: FinanceStore
    @EnvironmentObject private var security: VaultAndSecurityStore

    @State private var query = ""

    private var matchingTools: [ToolID] {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        if q.isEmpty { return ToolID.allCases }
        return ToolID.allCases.filter { $0.keywords.contains(q) }
    }

    private var matchingNotes: [NoteItem] {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        guard !q.isEmpty else { return [] }
        return productivity.notes.filter {
            $0.title.lowercased().contains(q) || $0.body.lowercased().contains(q)
        }
    }

    private var matchingTasks: [TaskItem] {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        guard !q.isEmpty else { return [] }
        return productivity.tasks.filter { $0.title.lowercased().contains(q) }
    }

    private var matchingVaultTitles: [EncryptedVaultItem] {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        guard !q.isEmpty else { return [] }
        return security.vaultItems.filter { $0.title.lowercased().contains(q) }
    }

    var body: some View {
        NavigationStack {
            List {
                if !matchingTools.isEmpty {
                    Section("Tools (\(matchingTools.count))") {
                        ForEach(matchingTools) { tool in
                            NavigationLink {
                                ToolRouterView(tool: tool)
                            } label: {
                                HStack(spacing: 12) {
                                    IconBadge(systemName: tool.systemName, colors: tool.hub.colors, size: 34)
                                    VStack(alignment: .leading) {
                                        Text(tool.title).font(.headline)
                                        Text("\(tool.hub.rawValue) • \(tool.subtitle)")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                            }
                        }
                    }
                }

                if !matchingNotes.isEmpty {
                    Section("Notes") {
                        ForEach(matchingNotes) { note in
                            NavigationLink {
                                ToolRouterView(tool: .notes)
                            } label: {
                                VStack(alignment: .leading) {
                                    Text(note.title).font(.headline)
                                    Text(note.folder).font(.caption).foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }

                if !matchingTasks.isEmpty {
                    Section("Tasks") {
                        ForEach(matchingTasks) { task in
                            NavigationLink {
                                ToolRouterView(tool: .tasks)
                            } label: {
                                Label(task.title, systemImage: task.isCompleted ? "checkmark.circle.fill" : "circle")
                            }
                        }
                    }
                }

                if !matchingVaultTitles.isEmpty {
                    Section("Encrypted Vault (locked)") {
                        ForEach(matchingVaultTitles) { item in
                            NavigationLink {
                                ToolRouterView(tool: .encryptedVault)
                            } label: {
                                Label(item.title, systemImage: "lock.fill")
                            }
                        }
                    }
                }

                if matchingTools.isEmpty && matchingNotes.isEmpty && matchingTasks.isEmpty && matchingVaultTitles.isEmpty {
                    ContentUnavailableView.search(text: query)
                }
            }
            .searchable(text: $query, prompt: "Search tools, notes, tasks, vault…")
            .navigationTitle("Search")
        }
    }
}
