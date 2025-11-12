import Foundation
import Combine

@MainActor
final class SettingsViewModel: ObservableObject {
    @Published var preferences: UserPreferences

    private let store: PreferencesStore
    private let logger: DebugLogging
    private var cancellables = Set<AnyCancellable>()

    init(environment: AppEnvironment) {
        self.store = environment.preferencesStore
        self.logger = environment.debugLogger
        self.preferences = store.preferences
        bind()
    }

    func toggleNotifications(_ isOn: Bool) {
        store.update { $0.notificationsEnabled = isOn }
        logger.log("Notifications toggled: \(isOn)", category: .preferences)
    }

    func toggleDebugOverlay(_ isOn: Bool) {
        store.update { $0.showsDebugOverlay = isOn }
        logger.log("Debug overlay toggled: \(isOn)", category: .preferences)
    }

    func toggleHaptics(_ isOn: Bool) {
        store.update { $0.enableHaptics = isOn }
    }

    func updateTheme(_ theme: UserPreferences.ThemePreference) {
        store.update { $0.preferredTheme = theme }
    }

    func emitDiagnostics() {
        logger.log("Manual diagnostics triggered", category: .debug)
    }

    private func bind() {
        store.$preferences
            .receive(on: DispatchQueue.main)
            .sink { [weak self] preferences in
                self?.preferences = preferences
            }
            .store(in: &cancellables)
    }
}
