import SwiftUI

@main
struct SampleProjectApp: App {
    @StateObject private var container = AppContainer()

    var body: some Scene {
        WindowGroup {
            RootView(environment: container.environment)
                .environmentObject(container.appState)
                .environmentObject(container.preferencesStore)
                .environmentObject(container.debugLogger)
                .environment(\.appEnvironment, container.environment)
        }
    }
}
