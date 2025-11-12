import Foundation
import Combine

protocol DebugLogging {
    func log(_ message: String, category: DebugLogEntry.Category, file: String, line: Int)
}

extension DebugLogging {
    func log(_ message: String, category: DebugLogEntry.Category) {
        log(message, category: category, file: #fileID, line: #line)
    }
}

struct DebugLogEntry: Identifiable, Equatable {
    enum Category: String, CaseIterable {
        case network
        case persistence
        case state
        case preferences
        case error
        case debug
    }

    let id = UUID()
    let message: String
    let category: Category
    let date: Date
    let file: String
    let line: Int

    var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        return formatter.string(from: date)
    }
}

final class DebugLogger: ObservableObject, DebugLogging {
    @Published private(set) var entries: [DebugLogEntry] = []

    func log(_ message: String, category: DebugLogEntry.Category, file: String = #fileID, line: Int = #line) {
        let entry = DebugLogEntry(message: message, category: category, date: Date(), file: file, line: line)
        DispatchQueue.main.async {
            self.entries.append(entry)
            if self.entries.count > 50 {
                self.entries.removeFirst(self.entries.count - 50)
            }
        }
    }

    func clear() {
        DispatchQueue.main.async {
            self.entries.removeAll()
        }
    }
}
