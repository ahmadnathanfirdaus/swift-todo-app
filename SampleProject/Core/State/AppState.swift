import Foundation
import Combine

final class AppState: ObservableObject {
    @Published var todos: [Todo] = []
    @Published var lastSyncDate: Date?
    @Published var isSyncing: Bool = false
    @Published var lastErrorMessage: String?
    @Published var pendingOperations: Int = 0
}
