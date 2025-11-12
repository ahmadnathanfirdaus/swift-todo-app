import Foundation

protocol TodoDatabase {
    func loadTodos() async -> [Todo]
    func saveTodos(_ todos: [Todo]) async
}

actor FileTodoDatabase: TodoDatabase {
    private let url: URL
    nonisolated let logger: DebugLogging?

    init(fileName: String = "todos.json",
         fileManager: FileManager = .default,
         logger: DebugLogging? = nil) {
        let directory = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first ?? fileManager.temporaryDirectory
        self.url = directory.appendingPathComponent(fileName)
        self.logger = logger
    }

    func loadTodos() async -> [Todo] {
        guard let data = try? Data(contentsOf: url) else {
            logger?.log("No cached todos found", category: .persistence)
            return []
        }
        do {
            let todos = try JSONDecoder().decode([Todo].self, from: data)
            logger?.log("Loaded \(todos.count) todos from disk", category: .persistence)
            return todos
        } catch {
            logger?.log("Failed to decode todos", category: .persistence)
            return []
        }
    }

    func saveTodos(_ todos: [Todo]) async {
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted]
            let data = try encoder.encode(todos)
            try data.write(to: url, options: .atomic)
            logger?.log("Persisted \(todos.count) todos", category: .persistence)
        } catch {
            logger?.log("Failed to persist todos", category: .persistence)
        }
    }
}
