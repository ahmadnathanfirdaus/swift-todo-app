import SwiftUI

struct TodoStatsView: View {
    @StateObject private var viewModel: TodoStatsViewModel

    init(environment: AppEnvironment) {
        _viewModel = StateObject(wrappedValue: TodoStatsViewModel(environment: environment))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Overview")
                    .font(.title2)
                    .fontWeight(.semibold)
                Grid(horizontalSpacing: 12, verticalSpacing: 12) {
                    GridRow {
                        StatCard(title: "Total", value: viewModel.snapshot.total.description, tint: .accentColor)
                        StatCard(title: "Completed", value: viewModel.snapshot.completed.description, tint: .green)
                    }
                    GridRow {
                        StatCard(title: "Active", value: viewModel.snapshot.active.description, tint: .orange)
                        StatCard(title: "Pending Sync", value: viewModel.snapshot.pendingSync.description, tint: .purple)
                    }
                }
                if viewModel.snapshot.total > 0 {
                    ProgressView("Completion", value: Double(viewModel.snapshot.completed), total: Double(viewModel.snapshot.total))
                        .tint(.green)
                }
            }
            .padding()
        }
        .navigationTitle("Analytics")
    }
}

private struct StatCard: View {
    let title: String
    let value: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.title)
                .fontWeight(.bold)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(tint.opacity(0.15), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

#Preview {
    NavigationStack {
        TodoStatsView(environment: .preview)
    }
}
