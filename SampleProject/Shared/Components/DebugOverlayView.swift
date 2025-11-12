import SwiftUI

struct DebugOverlayView: View {
    @EnvironmentObject private var debugLogger: DebugLogger
    @EnvironmentObject private var appState: AppState

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Debug Console")
                    .font(.headline)
                Spacer()
                Button("Clear") {
                    debugLogger.clear()
                }
                .font(.caption)
            }
            Divider()
            Text("Todos: \(appState.todos.count)")
                .font(.caption)
            Group {
                if let lastSync = appState.lastSyncDate {
                    Text("Last sync \(lastSync.formatted(date: .abbreviated, time: .shortened))")
                }
                if appState.pendingOperations > 0 {
                    Text("Pending ops \(appState.pendingOperations)")
                }
            }
            .font(.caption2)
            .foregroundStyle(.secondary)
            ScrollView {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(Array(debugLogger.entries.suffix(6).enumerated()), id: \.offset) { pair in
                        logRow(pair.element)
                    }
                }
            }
            .frame(maxHeight: 140)
        }
        .padding(12)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .shadow(radius: 8)
    }

    @ViewBuilder
    private func logRow(_ entry: DebugLogEntry) -> some View {
        HStack(alignment: .top, spacing: 6) {
            Text(entry.formattedDate)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(entry.category.rawValue.uppercased())
                .font(.caption2)
                .foregroundColor(color(for: entry.category))
            Text(entry.message)
                .font(.caption2)
                .foregroundStyle(.primary)
        }
    }

    private func color(for category: DebugLogEntry.Category) -> Color {
        switch category {
        case .network: return .blue
        case .persistence: return .orange
        case .state: return .green
        case .preferences: return .purple
        case .error: return .red
        case .debug: return .gray
        }
    }
}
