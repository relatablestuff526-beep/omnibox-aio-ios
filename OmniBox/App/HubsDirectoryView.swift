import SwiftUI

struct HubsDirectoryView: View {
    @EnvironmentObject private var settings: AppSettings

    private let columns = [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)]

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(ToolHub.allCases) { hub in
                        NavigationLink {
                            HubDetailView(hub: hub)
                        } label: {
                            VStack(alignment: .leading, spacing: 12) {
                                HStack {
                                    IconBadge(systemName: hub.systemName, colors: [.white.opacity(0.35), .white.opacity(0.15)], size: 44)
                                    Spacer()
                                    Text("\(ToolID.tools(in: hub).count)")
                                        .font(.caption.weight(.bold).monospacedDigit())
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(.white.opacity(0.22), in: Capsule())
                                }
                                Spacer(minLength: 8)
                                Text(hub.rawValue)
                                    .font(.headline)
                                    .foregroundStyle(.white)
                                Text(hub.subtitle)
                                    .font(.caption)
                                    .foregroundStyle(.white.opacity(0.88))
                                    .lineLimit(2)
                                    .multilineTextAlignment(.leading)
                            }
                            .padding(16)
                            .frame(maxWidth: .infinity, minHeight: 148, alignment: .leading)
                            .background(
                                RoundedRectangle(cornerRadius: 20, style: .continuous)
                                    .fill(LinearGradient(colors: hub.colors, startPoint: .topLeading, endPoint: .bottomTrailing))
                            )
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("hub_card_\(hub.rawValue)")
                    }
                }
                .padding()
            }
            .omniBackground(oled: settings.isOLED)
            .navigationTitle("All Hubs")
        }
    }
}

struct HubDetailView: View {
    @EnvironmentObject private var settings: AppSettings
    let hub: ToolHub

    var body: some View {
        List {
            ForEach(ToolID.tools(in: hub)) { tool in
                NavigationLink {
                    ToolRouterView(tool: tool)
                } label: {
                    HStack(spacing: 12) {
                        IconBadge(systemName: tool.systemName, colors: hub.colors, size: 38)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(tool.title).font(.headline)
                            Text(tool.subtitle).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        if settings.isPinned(tool) {
                            Image(systemName: "pin.fill")
                                .font(.caption)
                                .foregroundStyle(settings.accent.color)
                        }
                    }
                    .padding(.vertical, 3)
                }
                .accessibilityIdentifier("tool_\(tool.rawValue)")
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(hub.rawValue)
    }
}
