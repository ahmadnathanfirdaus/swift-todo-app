import SwiftUI

struct AppEnvironment {
    let todoRepository: TodoRepository
    let preferencesStore: PreferencesStore
    let debugLogger: DebugLogger
    let appState: AppState
    let remoteDataSource: TodoRemoteDataSource
    let database: TodoDatabase
}

extension AppEnvironment {
    static let preview: AppEnvironment = {
        let logger = DebugLogger()
        let appState = AppState()
        let preferences = PreferencesStore(logger: logger)
        let database = FileTodoDatabase(logger: logger)
        let remote = TodoAPI(logger: logger)
        let repository = DefaultTodoRepository(remote: remote,
                                               database: database,
                                               appState: appState,
                                               logger: logger)
        let seed: [Todo] = [
            Todo(title: "Plan architecture", completed: false),
            Todo(title: "Wire networking layer", completed: true),
            Todo(title: "Add persistence", completed: false)
        ]
        Task { await database.saveTodos(seed) }
        DispatchQueue.main.async {
            appState.todos = seed
            appState.lastSyncDate = Date()
        }
        return AppEnvironment(todoRepository: repository,
                              preferencesStore: preferences,
                              debugLogger: logger,
                              appState: appState,
                              remoteDataSource: remote,
                              database: database)
    }()
}

private struct AppEnvironmentKey: EnvironmentKey {
    static var defaultValue: AppEnvironment = .preview
}

extension EnvironmentValues {
    var appEnvironment: AppEnvironment {
        get { self[AppEnvironmentKey.self] }
        set { self[AppEnvironmentKey.self] = newValue }
    }
}
