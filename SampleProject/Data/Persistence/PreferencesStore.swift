import Foundation
import Combine

final class PreferencesStore: ObservableObject {
    @Published private(set) var preferences: UserPreferences

    private let defaults: UserDefaults
    private let storageKey = "user.preferences.v1"
    private let logger: DebugLogging?

    init(defaults: UserDefaults = .standard, logger: DebugLogging? = nil) {
        self.defaults = defaults
        self.logger = logger
        if let data = defaults.data(forKey: storageKey),
           let decoded = try? JSONDecoder().decode(UserPreferences.self, from: data) {
            self.preferences = decoded
        } else {
            self.preferences = .default
        }
    }

    func update(_ block: (inout UserPreferences) -> Void) {
        block(&preferences)
        persist()
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(preferences) {
            defaults.set(data, forKey: storageKey)
            logger?.log("Saved preferences", category: .preferences)
        } else {
            logger?.log("Failed to persist preferences", category: .preferences)
        }
    }
}
