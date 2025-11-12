import SwiftUI

struct RootView: View {
    private let environment: AppEnvironment
    @EnvironmentObject private var preferencesStore: PreferencesStore

    @State private var selection: Tab = .todos

    init(environment: AppEnvironment) {
        self.environment = environment
    }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            TabView(selection: $selection) {
                TodoListView(environment: environment)
                    .tabItem { Label("Todos", systemImage: "checklist") }
                    .tag(Tab.todos)
                NavigationStack {
                    TodoStatsView(environment: environment)
                }
                .tabItem { Label("Analytics", systemImage: "chart.bar") }
                .tag(Tab.analytics)
                SettingsView(environment: environment)
                    .tabItem { Label("Settings", systemImage: "gear") }
                    .tag(Tab.settings)
            }
            if preferencesStore.preferences.showsDebugOverlay {
                DebugOverlayView()
                    .padding()
                    .transition(.move(edge: .top))
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: preferencesStore.preferences.showsDebugOverlay)
    }

    private enum Tab: Hashable {
        case todos
        case analytics
        case settings
    }
}

#Preview {
    let environment = AppEnvironment.preview
    RootView(environment: environment)
        .environmentObject(environment.appState)
        .environmentObject(environment.preferencesStore)
        .environmentObject(environment.debugLogger)
        .environment(\.appEnvironment, environment)
}
