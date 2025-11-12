import Foundation
import Combine

@MainActor
final class TodoListViewModel: ObservableObject {
    enum Filter: String, CaseIterable, Identifiable {
        case all = "All"
        case active = "Active"
        case completed = "Completed"

        var id: String { rawValue }
    }

    @Published private(set) var todos: [Todo] = []
    @Published var filter: Filter = .all
    @Published var searchText: String = ""
    @Published private(set) var isSyncing: Bool = false
    @Published private(set) var lastError: String?
    @Published private(set) var pendingOperations: Int = 0
    @Published private(set) var isPaginating = false

    private let repository: TodoRepository
    private let appState: AppState
    private let logger: DebugLogging
    private var cancellables = Set<AnyCancellable>()
    private var hasLoaded = false
    private let pageSize = 20
    private var currentOffset = 0
    private var hasMorePages = true
    private var isLoadingPage = false

    init(environment: AppEnvironment) {
        self.repository = environment.todoRepository
        self.appState = environment.appState
        self.logger = environment.debugLogger
        bindState()
    }

    var filteredTodos: [Todo] {
        todos.filter { todo in
            switch filter {
            case .all:
                return matchesSearch(todo)
            case .active:
                return !todo.completed && matchesSearch(todo)
            case .completed:
                return todo.completed && matchesSearch(todo)
            }
        }
    }

    func load() {
        guard hasLoaded == false else { return }
        hasLoaded = true
        Task {
            _ = await repository.loadCachedTodos()
            await loadPage(reset: true)
        }
    }

    func refresh() async {
        await loadPage(reset: true)
    }

    func addTodo(title: String) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.isEmpty == false else { return }
        Task {
            _ = await repository.createTodo(title: trimmed)
        }
    }

    func toggleCompletion(for todo: Todo) {
        Task {
            _ = await repository.toggleCompletion(for: todo)
        }
    }

    func delete(at offsets: IndexSet) {
        let items = offsets.map { filteredTodos[$0] }
        Task {
            for todo in items {
                await repository.deleteTodo(todo)
            }
        }
    }

    private func matchesSearch(_ todo: Todo) -> Bool {
        guard searchText.isEmpty == false else { return true }
        return todo.title.localizedCaseInsensitiveContains(searchText)
    }

    func loadMoreIfNeeded(current todo: Todo) {
        guard searchText.isEmpty else { return }
        guard hasMorePages else { return }
        guard isLoadingPage == false else { return }
        guard let index = todos.firstIndex(where: { $0.id == todo.id }) else { return }
        let threshold = max(todos.count - 5, 0)
        if index >= threshold {
            Task { await loadPage(reset: false) }
        }
    }

    private func loadPage(reset: Bool) async {
        if reset {
            hasMorePages = true
            currentOffset = 0
        }
        guard hasMorePages else { return }
        guard isLoadingPage == false else { return }
        isLoadingPage = true
        if reset == false {
            self.isPaginating = true
        }
        defer {
            isLoadingPage = false
            if reset == false {
                self.isPaginating = false
            }
        }
        let result: TodoPageResult
        if reset {
            result = await repository.refreshTodos(limit: pageSize)
        } else {
            result = await repository.loadMoreTodos(offset: currentOffset, limit: pageSize)
        }
        currentOffset = result.todos.filter { $0.metadata.remoteId != nil }.count
        hasMorePages = result.fetchedCount == pageSize && result.fetchedCount > 0
        if result.fetchedCount == 0 && reset == false {
            hasMorePages = false
        }
    }

    private func bindState() {
        appState.$todos
            .receive(on: DispatchQueue.main)
            .sink { [weak self] todos in
                self?.todos = todos
            }
            .store(in: &cancellables)

        appState.$isSyncing
            .receive(on: DispatchQueue.main)
            .sink { [weak self] value in
                self?.isSyncing = value
            }
            .store(in: &cancellables)

        appState.$lastErrorMessage
            .receive(on: DispatchQueue.main)
            .sink { [weak self] value in
                self?.lastError = value
            }
            .store(in: &cancellables)

        appState.$pendingOperations
            .receive(on: DispatchQueue.main)
            .sink { [weak self] value in
                self?.pendingOperations = value
            }
            .store(in: &cancellables)
    }
}
