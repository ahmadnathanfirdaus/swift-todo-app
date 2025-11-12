import Foundation

struct Todo: Identifiable, Codable, Equatable {
    struct Metadata: Codable, Equatable {
        var localId: UUID = UUID()
        var remoteId: Int?
        var lastSyncedAt: Date?
        var isDirty: Bool = false
    }

    var metadata: Metadata = .init()
    var userId: Int = 1
    var title: String
    var completed: Bool
    var updatedAt: Date = Date()

    var id: String {
        if let remoteId = metadata.remoteId {
            return "remote-\(remoteId)"
        }
        return metadata.localId.uuidString
    }

    var isSynced: Bool { metadata.isDirty == false && metadata.remoteId != nil }

    func updating(title: String? = nil,
                  completed: Bool? = nil,
                  userId: Int? = nil,
                  updatedAt: Date? = nil,
                  markDirty: Bool = false,
                  remoteId: Int?? = nil) -> Todo {
        var copy = self
        if let title { copy.title = title }
        if let completed { copy.completed = completed }
        if let userId { copy.userId = userId }
        if let updatedAt { copy.updatedAt = updatedAt }
        var metadata = copy.metadata
        if markDirty { metadata.isDirty = true }
        if let remoteId {
            metadata.remoteId = remoteId
        }
        if !markDirty {
            metadata.lastSyncedAt = Date()
        }
        copy.metadata = metadata
        return copy
    }

    func applyingMetadata(from other: Todo) -> Todo {
        var copy = self
        copy.metadata.localId = other.metadata.localId
        copy.metadata.lastSyncedAt = other.metadata.lastSyncedAt
        copy.metadata.isDirty = other.metadata.isDirty
        copy.metadata.remoteId = other.metadata.remoteId ?? copy.metadata.remoteId
        return copy
    }
}

extension Todo {
    static let placeholder = Todo(metadata: .init(remoteId: 1, isDirty: false),
                                  userId: 1,
                                  title: "Review architecture",
                                  completed: false)
}
