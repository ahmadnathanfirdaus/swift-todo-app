import Foundation
import Combine

final class AppContainer: ObservableObject {
    let appState: AppState
    let preferencesStore: PreferencesStore
    let debugLogger: DebugLogger
    let environment: AppEnvironment

    init() {
        let appState = AppState()
        let logger = DebugLogger()
        let preferences = PreferencesStore(logger: logger)
        let database = FileTodoDatabase(logger: logger)
        let remote = TodoAPI(logger: logger)
        let repository = DefaultTodoRepository(remote: remote,
                                               database: database,
                                               appState: appState,
                                               logger: logger)
        self.appState = appState
        self.preferencesStore = preferences
        self.debugLogger = logger
        self.environment = AppEnvironment(todoRepository: repository,
                                          preferencesStore: preferences,
                                          debugLogger: logger,
                                          appState: appState,
                                          remoteDataSource: remote,
                                          database: database)
    }
}
