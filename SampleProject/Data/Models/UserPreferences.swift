import Foundation

struct UserPreferences: Codable, Equatable {
    enum ThemePreference: String, CaseIterable, Identifiable, Codable {
        case system
        case light
        case dark

        var id: String { rawValue }
        var displayName: String { rawValue.capitalized }
    }

    var preferredTheme: ThemePreference = .system
    var notificationsEnabled: Bool = true
    var showsDebugOverlay: Bool = false
    var enableHaptics: Bool = true

    static let `default` = UserPreferences()
}
