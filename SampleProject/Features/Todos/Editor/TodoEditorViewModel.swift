import Foundation
import Combine

@MainActor
final class TodoEditorViewModel: ObservableObject {
    enum Mode {
        case create
        case edit(Todo)

        var title: String {
            switch self {
            case .create: return "New Todo"
            case .edit: return "Edit Todo"
            }
        }
    }

    @Published var titleText: String
    @Published var isCompleted: Bool
    @Published private(set) var isSaving = false

    let mode: Mode

    private let repository: TodoRepository
    private let logger: DebugLogging

    init(mode: Mode, environment: AppEnvironment) {
        self.mode = mode
        self.repository = environment.todoRepository
        self.logger = environment.debugLogger
        switch mode {
        case .create:
            self.titleText = ""
            self.isCompleted = false
        case .edit(let todo):
            self.titleText = todo.title
            self.isCompleted = todo.completed
        }
    }

    func save() async -> Todo? {
        let trimmed = titleText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.isEmpty == false else { return nil }
        isSaving = true
        defer { isSaving = false }
        switch mode {
        case .create:
            return await repository.createTodo(title: trimmed)
        case .edit(let todo):
            let updated = todo.updating(title: trimmed,
                                        completed: isCompleted,
                                        updatedAt: Date(),
                                        markDirty: true)
            return await repository.updateTodo(updated)
        }
    }
}
