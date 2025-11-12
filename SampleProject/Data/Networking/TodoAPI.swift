import Foundation

protocol TodoRemoteDataSource {
    func fetchTodos(start: Int, limit: Int) async throws -> [Todo]
    func create(todo: Todo) async throws -> Todo
    func update(todo: Todo) async throws -> Todo
    func delete(todo: Todo) async throws
}

struct TodoAPI: TodoRemoteDataSource {
    private let baseURL = URL(string: "https://jsonplaceholder.typicode.com")!
    private let session: URLSession
    private let decoder: JSONDecoder
    private let encoder: JSONEncoder
    private let logger: DebugLogging?

    init(session: URLSession = .shared,
         decoder: JSONDecoder = JSONDecoder(),
         encoder: JSONEncoder = JSONEncoder(),
         logger: DebugLogging? = nil) {
        self.session = session
        self.decoder = decoder
        self.encoder = encoder
        self.logger = logger
    }

    func fetchTodos(start: Int, limit: Int) async throws -> [Todo] {
        var components = URLComponents(url: baseURL.appendingPathComponent("todos"), resolvingAgainstBaseURL: false)!
        components.queryItems = [
            URLQueryItem(name: "_start", value: String(start)),
            URLQueryItem(name: "_limit", value: String(limit))
        ]
        let (data, response) = try await session.data(from: components.url!)
        try validate(response: response)
        let dtos = try decoder.decode([TodoDTO].self, from: data)
        let todos = dtos.map { $0.toDomain() }
        logger?.log("Fetched \(todos.count) todos", category: .network)
        return todos
    }

    func create(todo: Todo) async throws -> Todo {
        let dto = TodoDTO(todo: todo)
        let request = try makeRequest(path: "todos", method: "POST", body: dto)
        let (data, response) = try await session.data(for: request)
        try validate(response: response)
        let newDTO = try decoder.decode(TodoDTO.self, from: data)
        logger?.log("Created remote todo #\(newDTO.id ?? -1)", category: .network)
        return newDTO.toDomain(copying: todo)
    }

    func update(todo: Todo) async throws -> Todo {
        guard let remoteId = todo.metadata.remoteId else {
            return try await create(todo: todo)
        }
        let dto = TodoDTO(todo: todo)
        let request = try makeRequest(path: "todos/\(remoteId)", method: "PUT", body: dto)
        let (data, response) = try await session.data(for: request)
        try validate(response: response)
        let updatedDTO = try decoder.decode(TodoDTO.self, from: data)
        logger?.log("Updated remote todo #\(remoteId)", category: .network)
        return updatedDTO.toDomain(copying: todo)
    }

    func delete(todo: Todo) async throws {
        guard let remoteId = todo.metadata.remoteId else { return }
        var request = URLRequest(url: baseURL.appendingPathComponent("todos/\(remoteId)"))
        request.httpMethod = "DELETE"
        let (_, response) = try await session.data(for: request)
        try validate(response: response)
        logger?.log("Deleted remote todo #\(remoteId)", category: .network)
    }

    // MARK: - Helpers

    private func makeRequest<T: Encodable>(path: String, method: String, body: T) throws -> URLRequest {
        var request = URLRequest(url: baseURL.appendingPathComponent(path))
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try encoder.encode(body)
        return request
    }

    private func validate(response: URLResponse) throws {
        guard let http = response as? HTTPURLResponse else {
            throw NetworkError.decodingFailed
        }
        guard (200..<300).contains(http.statusCode) else {
            if http.statusCode == 503 || http.statusCode == 500 {
                throw NetworkError.server(status: http.statusCode)
            }
            throw NetworkError.server(status: http.statusCode)
        }
    }
}

private struct TodoDTO: Codable {
    var userId: Int
    var id: Int?
    var title: String
    var completed: Bool

    init(todo: Todo) {
        self.userId = todo.userId
        self.id = todo.metadata.remoteId
        self.title = todo.title
        self.completed = todo.completed
    }

    func toDomain(copying existing: Todo? = nil) -> Todo {
        var metadata = existing?.metadata ?? Todo.Metadata()
        metadata.remoteId = id
        metadata.isDirty = false
        metadata.lastSyncedAt = Date()
        return Todo(metadata: metadata,
                    userId: userId,
                    title: title,
                    completed: completed,
                    updatedAt: Date())
    }
}
