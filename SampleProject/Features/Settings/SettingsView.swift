import SwiftUI

struct SettingsView: View {
    @StateObject private var viewModel: SettingsViewModel
    @EnvironmentObject private var appState: AppState

    init(environment: AppEnvironment = .preview) {
        _viewModel = StateObject(wrappedValue: SettingsViewModel(environment: environment))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Preferences") {
                    Toggle("Enable notifications", isOn: Binding(
                        get: { viewModel.preferences.notificationsEnabled },
                        set: { viewModel.toggleNotifications($0) }
                    ))
                    Toggle("Enable haptics", isOn: Binding(
                        get: { viewModel.preferences.enableHaptics },
                        set: { viewModel.toggleHaptics($0) }
                    ))
                }

                Section("Debugging") {
                    Toggle("Show debug overlay", isOn: Binding(
                        get: { viewModel.preferences.showsDebugOverlay },
                        set: { viewModel.toggleDebugOverlay($0) }
                    ))
                    Button("Emit diagnostics") {
                        viewModel.emitDiagnostics()
                    }
                }

                Section("Appearance") {
                    Picker("Theme", selection: Binding(
                        get: { viewModel.preferences.preferredTheme },
                        set: { viewModel.updateTheme($0) }
                    )) {
                        ForEach(UserPreferences.ThemePreference.allCases) { theme in
                            Text(theme.displayName).tag(theme)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section("App State") {
                    LabeledContent("Todos", value: "\(appState.todos.count)")
                    if let lastSync = appState.lastSyncDate {
                        LabeledContent("Last sync", value: lastSync.formatted(date: .abbreviated, time: .shortened))
                    }
                    if let pending = pendingSummary {
                        LabeledContent("Pending ops", value: pending)
                    }
                    if let lastError = appState.lastErrorMessage {
                        LabeledContent("Last error", value: lastError)
                    }
                }
            }
            .navigationTitle("Settings")
        }
    }

    private var pendingSummary: String? {
        guard appState.pendingOperations > 0 else { return nil }
        return "\(appState.pendingOperations)"
    }
}

#Preview("Settings") {
    SettingsView()
        .environmentObject(AppEnvironment.preview.appState)
}
