import Foundation
import Combine

@MainActor
final class TodoStatsViewModel: ObservableObject {
    struct Snapshot {
        var total: Int = 0
        var completed: Int = 0
        var active: Int = 0
        var pendingSync: Int = 0
    }

    @Published private(set) var snapshot = Snapshot()
    private let appState: AppState
    private var cancellables = Set<AnyCancellable>()

    init(environment: AppEnvironment) {
        self.appState = environment.appState
        bind()
    }

    private func bind() {
        appState.$todos
            .receive(on: DispatchQueue.main)
            .sink { [weak self] todos in
                guard let self else { return }
                var snap = Snapshot()
                snap.total = todos.count
                snap.completed = todos.filter { $0.completed }.count
                snap.active = snap.total - snap.completed
                snap.pendingSync = todos.filter { $0.metadata.isDirty || $0.metadata.remoteId == nil }.count
                self.snapshot = snap
            }
            .store(in: &cancellables)
    }
}
