import SwiftUI

struct TodoListView: View {
    @StateObject private var viewModel: TodoListViewModel
    private let environment: AppEnvironment

    @State private var isPresentingEditor = false
    @State private var editorMode: TodoEditorViewModel.Mode = .create

    init(environment: AppEnvironment) {
        self.environment = environment
        _viewModel = StateObject(wrappedValue: TodoListViewModel(environment: environment))
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Picker("Filter", selection: $viewModel.filter) {
                        ForEach(TodoListViewModel.Filter.allCases) { filter in
                            Text(filter.rawValue).tag(filter)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section("Todos") {
                    if viewModel.filteredTodos.isEmpty {
                        ContentUnavailableView("Nothing here",
                                               systemImage: "checkmark.circle",
                                               description: Text("Pull to refresh or add a task."))
                    } else {
                        ForEach(viewModel.filteredTodos) { todo in
                            NavigationLink {
                                TodoDetailView(todo: todo)
                            } label: {
                                TodoRowView(todo: todo) {
                                    viewModel.toggleCompletion(for: todo)
                                }
                                .onAppear {
                                    viewModel.loadMoreIfNeeded(current: todo)
                                }
                                .contextMenu {
                                    Button("Edit") {
                                        presentEditor(.edit(todo))
                                    }
                                    Button(role: .destructive) {
                                        delete(todo: todo)
                                    } label: {
                                        Label("Delete", systemImage: "trash")
                                    }
                                }
                                .swipeActions(edge: .trailing) {
                                    Button(role: .destructive) {
                                        delete(todo: todo)
                                    } label: {
                                        Label("Delete", systemImage: "trash")
                                    }
                                }
                            }
                        }
                        .onDelete(perform: viewModel.delete)
                    }
                }
                if viewModel.isPaginating {
                    Section {
                        HStack {
                            Spacer()
                            ProgressView()
                                .progressViewStyle(.circular)
                            Spacer()
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("My Todos")
            .searchable(text: $viewModel.searchText, prompt: "Search todos")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        presentEditor(.create)
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Add new todo")
                }
                ToolbarItem(placement: .topBarLeading) {
                    if viewModel.isSyncing || viewModel.pendingOperations > 0 {
                        ProgressView()
                    } else {
                        Button {
                            Task { await viewModel.refresh() }
                        } label: {
                            Image(systemName: "arrow.clockwise")
                        }
                    }
                }
            }
            .refreshable {
                await viewModel.refresh()
            }
            .task {
                viewModel.load()
            }
            .sheet(isPresented: $isPresentingEditor) {
                TodoEditorView(mode: editorMode, environment: environment)
            }
            .overlay(alignment: .bottom) {
                if let error = viewModel.lastError {
                    Label(error, systemImage: "exclamationmark.triangle")
                        .padding(10)
                        .background(.ultraThinMaterial, in: Capsule())
                        .padding(.bottom)
                }
            }
        }
    }

    private func presentEditor(_ mode: TodoEditorViewModel.Mode) {
        editorMode = mode
        isPresentingEditor = true
    }

    private func delete(todo: Todo) {
        guard let index = index(of: todo) else { return }
        viewModel.delete(at: IndexSet(integer: index))
    }

    private func index(of todo: Todo) -> Int? {
        viewModel.filteredTodos.firstIndex(where: { $0.id == todo.id })
    }
}

private struct TodoRowView: View {
    let todo: Todo
    var onToggle: () -> Void

    var body: some View {
        HStack {
            Button(action: onToggle) {
                Image(systemName: todo.completed ? "checkmark.circle.fill" : "circle")
                    .foregroundColor(todo.completed ? .green : .secondary)
                    .imageScale(.large)
            }
            .buttonStyle(.borderless)

            VStack(alignment: .leading, spacing: 4) {
                Text(todo.title)
                    .strikethrough(todo.completed)
                Text(todo.metadata.remoteId != nil ? "Synced" : "Pending sync")
                    .font(.caption)
                    .foregroundColor(todo.metadata.remoteId != nil ? .secondary : .orange)
            }
            Spacer()
            if todo.metadata.isDirty {
                Image(systemName: "bolt.badge.exclamationmark")
                    .foregroundColor(.orange)
            }
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    TodoListView(environment: .preview)
        .environmentObject(AppEnvironment.preview.appState)
}
