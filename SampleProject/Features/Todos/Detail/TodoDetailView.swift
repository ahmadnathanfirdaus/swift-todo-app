import SwiftUI

struct TodoDetailView: View {
    let todo: Todo
    @Environment(\.appEnvironment) private var environment
    @EnvironmentObject private var appState: AppState
    @State private var isPresentingEditor = false

    private var liveTodo: Todo {
        appState.todos.first(where: { $0.id == todo.id }) ?? todo
    }

    var body: some View {
        Form {
            Section("Summary") {
                Text(liveTodo.title)
                Toggle("Completed", isOn: .constant(liveTodo.completed))
                    .disabled(true)
            }

            Section("Metadata") {
                LabeledContent("Remote ID", value: liveTodo.metadata.remoteId.map(String.init) ?? "Pending")
                LabeledContent("Updated", value: liveTodo.updatedAt.formatted(date: .abbreviated, time: .shortened))
                if let lastSync = liveTodo.metadata.lastSyncedAt {
                    LabeledContent("Last synced", value: lastSync.formatted(date: .abbreviated, time: .shortened))
                }
            }
        }
        .navigationTitle("Todo Detail")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Edit") { isPresentingEditor = true }
            }
        }
        .sheet(isPresented: $isPresentingEditor) {
            TodoEditorView(mode: .edit(liveTodo), environment: environment)
        }
    }
}

#Preview {
    NavigationStack {
        TodoDetailView(todo: .placeholder)
            .environmentObject(AppEnvironment.preview.appState)
            .environment(\.appEnvironment, .preview)
    }
}
