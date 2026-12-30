import SwiftUI

struct DashboardView: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var productivity: ProductivityStore
    @EnvironmentObject private var finance: FinanceStore
    @EnvironmentObject private var lifestyle: LifestyleStore

    let switchToHubs: () -> Void

    private var pinnedToolIDs: [ToolID] {
        settings.pinnedTools.compactMap(ToolID.init(rawValue:))
    }

    private var recentToolIDs: [ToolID] {
        settings.recentTools.compactMap(ToolID.init(rawValue:))
    }

    private var gridColumns: [GridItem] {
        let count = settings.compactMode ? 3 : 2
        return Array(repeating: GridItem(.flexible(), spacing: 12), count: count)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    heroHeader
                    quickStatsRow
                    if !pinnedToolIDs.isEmpty {
                        SectionLabel(title: "Pinned Tools", trailing: "\(pinnedToolIDs.count) pinned")
                        LazyVGrid(columns: gridColumns, spacing: 12) {
                            ForEach(pinnedToolIDs) { tool in
                                NavigationLink {
                                    ToolRouterView(tool: tool)
                                } label: {
                                    toolTile(tool)
                                }
                                .buttonStyle(.plain)
                                .accessibilityIdentifier("pinned_\(tool.rawValue)")
                            }
                        }
                    }

                    if !recentToolIDs.isEmpty {
                        SectionLabel(title: "Recently Used")
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                ForEach(recentToolIDs) { tool in
                                    NavigationLink {
                                        ToolRouterView(tool: tool)
                                    } label: {
                                        HStack(spacing: 8) {
                                            IconBadge(systemName: tool.systemName, colors: tool.hub.colors, size: 30)
                                            Text(tool.title)
                                                .font(.subheadline.weight(.medium))
                                                .foregroundStyle(.primary)
                                        }
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 8)
                                        .omniCard(oled: settings.isOLED, padding: 0)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }

                    SectionLabel(title: "Explore All 7 Hubs", trailing: "\(ToolID.allCases.count) tools")
                    LazyVStack(spacing: 10) {
                        ForEach(ToolHub.allCases) { hub in
                            NavigationLink {
                                HubDetailView(hub: hub)
                            } label: {
                                HStack(spacing: 14) {
                                    IconBadge(systemName: hub.systemName, colors: hub.colors, size: 42)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(hub.rawValue)
                                            .font(.headline)
                                            .foregroundStyle(.primary)
                                        Text(hub.subtitle)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Text("\(ToolID.tools(in: hub).count)")
                                        .font(.caption.weight(.bold).monospacedDigit())
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(hub.colors.first?.opacity(0.15) ?? Color.accentColor.opacity(0.15), in: Capsule())
                                        .foregroundStyle(hub.colors.first ?? .accentColor)
                                    Image(systemName: "chevron.right")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(.tertiary)
                                }
                                .omniCard(oled: settings.isOLED, padding: 12)
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("hub_row_\(hub.rawValue)")
                        }
                    }
                }
                .padding()
            }
            .omniBackground(oled: settings.isOLED)
            .navigationTitle("OmniBox")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        switchToHubs()
                    } label: {
                        Image(systemName: "square.grid.3x3.fill")
                    }
                    .accessibilityLabel("Browse all hubs")
                }
            }
        }
    }

    private var heroHeader: some View {
        ZStack(alignment: .leading) {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(settings.accent.gradient)
            HStack {
                VStack(alignment: .leading, spacing: 6) {
                    Text(greetingText)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.85))
                    Text("Everything in One App")
                        .font(.title2.weight(.bold))
                        .foregroundStyle(.white)
                    Text("\(ToolID.allCases.count) offline-first tools • 7 games • 100% private")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.85))
                }
                Spacer()
                Image(systemName: "cube.transparent.fill")
                    .font(.system(size: 46))
                    .foregroundStyle(.white.opacity(0.28))
            }
            .padding(20)
        }
    }

    private var quickStatsRow: some View {
        let openTasks = productivity.tasks.filter { !$0.isCompleted }.count
        let monthSpend = finance.totalForMonth(.expense)
        let waterPct = lifestyle.waterGoalMl > 0 ? min(100, Int(Double(lifestyle.todayWaterMl) / Double(lifestyle.waterGoalMl) * 100)) : 0
        return HStack(spacing: 10) {
            MetricTile(title: "Open Tasks", value: "\(openTasks)", subtitle: "\(productivity.notes.count) notes", color: settings.accent.color, oled: settings.isOLED)
            MetricTile(title: "Month Spend", value: String(format: "$%.0f", monthSpend), subtitle: "\(finance.subscriptions.count) subs", color: .green, oled: settings.isOLED)
            MetricTile(title: "Hydration", value: "\(waterPct)%", subtitle: "\(lifestyle.todayWaterMl) mL", color: .cyan, oled: settings.isOLED)
        }
    }

    private func toolTile(_ tool: ToolID) -> some View {
        VStack(alignment: .leading, spacing: settings.compactMode ? 8 : 10) {
            IconBadge(systemName: tool.systemName, colors: tool.hub.colors, size: settings.compactMode ? 36 : 42)
            Text(tool.title)
                .font(settings.compactMode ? .subheadline.weight(.semibold) : .headline)
                .foregroundStyle(.primary)
                .lineLimit(1)
            if !settings.compactMode {
                Text(tool.subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .omniCard(oled: settings.isOLED, padding: settings.compactMode ? 12 : 14)
    }

    private var greetingText: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12: return "GOOD MORNING"
        case 12..<17: return "GOOD AFTERNOON"
        case 17..<22: return "GOOD EVENING"
        default: return "NIGHT MODE"
        }
    }
}
