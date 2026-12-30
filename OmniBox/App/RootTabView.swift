import SwiftUI

struct RootTabView: View {
    @State private var selectedTab: Int = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            DashboardView(switchToHubs: { selectedTab = 1 })
                .tabItem {
                    Label("Home", systemImage: "square.grid.2x2.fill")
                }
                .tag(0)
                .accessibilityIdentifier("tab_home")

            HubsDirectoryView()
                .tabItem {
                    Label("Hubs", systemImage: "folder.fill")
                }
                .tag(1)
                .accessibilityIdentifier("tab_hubs")

            GlobalSearchView()
                .tabItem {
                    Label("Search", systemImage: "magnifyingglass")
                }
                .tag(2)
                .accessibilityIdentifier("tab_search")

            NavigationStack {
                PomodoroView()
                    .navigationTitle("Focus")
            }
            .tabItem {
                Label("Focus", systemImage: "timer")
            }
            .tag(3)
            .accessibilityIdentifier("tab_focus")

            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gearshape.fill")
                }
                .tag(4)
                .accessibilityIdentifier("tab_settings")
        }
    }
}
