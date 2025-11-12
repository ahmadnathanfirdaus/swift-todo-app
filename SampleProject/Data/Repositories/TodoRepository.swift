import Foundation

struct TodoPageResult {
    let todos: [Todo]
    let fetchedCount: Int
}

protocol TodoRepository {
    func loadCachedTodos() async -> [Todo]
    func refreshTodos(limit: Int) async -> TodoPageResult
    func loadMoreTodos(offset: Int, limit: Int) async -> TodoPageResult
    func createTodo(title: String) async -> Todo
    func updateTodo(_ todo: Todo) async -> Todo
    func toggleCompletion(for todo: Todo) async -> Todo
    func deleteTodo(_ todo: Todo) async
}

final class DefaultTodoRepository: TodoRepository {
    private let remote: TodoRemoteDataSource
    private let database: TodoDatabase
    private let appState: AppState
    private let logger: DebugLogging

    init(remote: TodoRemoteDataSource,
         database: TodoDatabase,
         appState: AppState,
         logger: DebugLogging) {
        self.remote = remote
        self.database = database
        self.appState = appState
        self.logger = logger
    }

    func loadCachedTodos() async -> [Todo] {
        let cached = await database.loadTodos()
        await MainActor.run {
            self.appState.todos = cached
        }
        return cached
    }

    func refreshTodos(limit: Int = 20) async -> TodoPageResult {
        await MainActor.run {
            self.appState.isSyncing = true
            self.appState.lastErrorMessage = nil
        }
        let cached = await database.loadTodos()
        do {
            let remoteTodos = try await remote.fetchTodos(start: 0, limit: limit)
            let merged = merge(remote: remoteTodos, cached: cached)
            await persist(merged)
            await MainActor.run {
                self.appState.isSyncing = false
                self.appState.lastSyncDate = Date()
            }
            return TodoPageResult(todos: merged, fetchedCount: remoteTodos.count)
        } catch {
            logger.log("Failed to refresh todos: \(error.localizedDescription)", category: .error)
            await MainActor.run {
                self.appState.isSyncing = false
                self.appState.lastErrorMessage = error.localizedDescription
            }
            await persist(cached)
            return TodoPageResult(todos: cached, fetchedCount: 0)
        }
    }

    func createTodo(title: String) async -> Todo {
        var draft = Todo(title: title, completed: false, updatedAt: Date())
        draft.metadata.isDirty = true
        await upsert(draft)
        do {
            await incrementPending()
            defer { Task { await self.decrementPending() } }
            let synced = try await remote.create(todo: draft)
            let merged = synced.applyingMetadata(from: draft)
            await upsert(merged)
            return merged
        } catch {
            logger.log("Create todo failed: \(error.localizedDescription)", category: .error)
            return draft
        }
    }

    func updateTodo(_ todo: Todo) async -> Todo {
        var pending = todo
        pending.metadata.isDirty = true
        pending.updatedAt = Date()
        await upsert(pending)
        do {
            await incrementPending()
            defer { Task { await self.decrementPending() } }
            let synced = try await remote.update(todo: pending)
            let merged = synced.applyingMetadata(from: pending)
            await upsert(merged)
            return merged
        } catch {
            logger.log("Update todo failed: \(error.localizedDescription)", category: .error)
            return pending
        }
    }

    func toggleCompletion(for todo: Todo) async -> Todo {
        var toggled = todo
        toggled.completed.toggle()
        toggled.metadata.isDirty = true
        toggled.updatedAt = Date()
        await upsert(toggled)
        return await updateTodo(toggled)
    }

    func deleteTodo(_ todo: Todo) async {
        await remove(todo)
        do {
            await incrementPending()
            defer { Task { await self.decrementPending() } }
            try await remote.delete(todo: todo)
        } catch {
            logger.log("Delete todo failed: \(error.localizedDescription)", category: .error)
        }
    }

    func loadMoreTodos(offset: Int, limit: Int) async -> TodoPageResult {
        let current = await MainActor.run { self.appState.todos }
        do {
            let remotePage = try await remote.fetchTodos(start: offset, limit: limit)
            let merged = append(remotePage: remotePage, to: current)
            await persist(merged)
            await MainActor.run {
                self.appState.lastSyncDate = Date()
            }
            return TodoPageResult(todos: merged, fetchedCount: remotePage.count)
        } catch {
            logger.log("Load more failed: \(error.localizedDescription)", category: .error)
            await MainActor.run {
                self.appState.lastErrorMessage = error.localizedDescription
            }
            return TodoPageResult(todos: current, fetchedCount: 0)
        }
    }

    // MARK: - Helpers

    private func merge(remote: [Todo], cached: [Todo]) -> [Todo] {
        let cachedByRemoteId = buildCacheIndex(from: cached)
        var seenRemoteIds = Set<Int>()

        var mergedRemote: [Todo] = remote.compactMap { todo in
            guard let remoteId = todo.metadata.remoteId else {
                return todo
            }
            guard seenRemoteIds.insert(remoteId).inserted else {
                // Skip duplicate remote payloads
                return nil
            }
            if let cachedItem = cachedByRemoteId[remoteId] {
                return todo.applyingMetadata(from: cachedItem).updating(updatedAt: Date())
            }
            return todo
        }

        let pending = cached.filter { $0.metadata.isDirty || $0.metadata.remoteId == nil }
        pending.forEach { todo in
            if let remoteId = todo.metadata.remoteId {
                guard seenRemoteIds.insert(remoteId).inserted else { return }
            }
            mergedRemote.append(todo)
        }

        mergedRemote.sort(by: { $0.updatedAt > $1.updatedAt })
        return mergedRemote
    }

    private func append(remotePage: [Todo], to existing: [Todo]) -> [Todo] {
        guard remotePage.isEmpty == false else { return existing }
        var result = existing
        var remoteIndex = Dictionary(uniqueKeysWithValues: result.enumerated().compactMap { offset, todo in
            todo.metadata.remoteId.map { ($0, offset) }
        })
        for remoteTodo in remotePage {
            guard let remoteId = remoteTodo.metadata.remoteId else {
                result.append(remoteTodo)
                continue
            }
            if let index = remoteIndex[remoteId] {
                let merged = remoteTodo.applyingMetadata(from: result[index]).updating(updatedAt: Date())
                result[index] = merged
            } else {
                remoteIndex[remoteId] = result.count
                result.append(remoteTodo)
            }
        }
        result.sort(by: { $0.updatedAt > $1.updatedAt })
        return result
    }

    private func buildCacheIndex(from todos: [Todo]) -> [Int: Todo] {
        var cache: [Int: Todo] = [:]
        for todo in todos {
            guard let remoteId = todo.metadata.remoteId else { continue }
            if let existing = cache[remoteId] {
                cache[remoteId] = existing.updatedAt >= todo.updatedAt ? existing : todo
            } else {
                cache[remoteId] = todo
            }
        }
        return cache
    }

    private func persist(_ todos: [Todo]) async {
        await MainActor.run {
            self.appState.todos = todos
        }
        await database.saveTodos(todos)
    }

    private func upsert(_ todo: Todo) async {
        let updated: [Todo] = await MainActor.run {
            var todos = self.appState.todos
            if let index = todos.firstIndex(where: { $0.id == todo.id }) {
                todos[index] = todo
            } else {
                todos.insert(todo, at: 0)
            }
            self.appState.todos = todos
            return todos
        }
        await database.saveTodos(updated)
    }

    private func remove(_ todo: Todo) async {
        let updated: [Todo] = await MainActor.run {
            var todos = self.appState.todos
            todos.removeAll { $0.id == todo.id }
            self.appState.todos = todos
            return todos
        }
        await database.saveTodos(updated)
    }

    private func incrementPending() async {
        await MainActor.run {
            self.appState.pendingOperations += 1
        }
    }

    private func decrementPending() async {
        await MainActor.run {
            self.appState.pendingOperations = max(0, self.appState.pendingOperations - 1)
        }
    }
}
