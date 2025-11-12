import Foundation

enum NetworkError: LocalizedError {
    case offline
    case decodingFailed
    case server(status: Int)

    var errorDescription: String? {
        switch self {
        case .offline:
            return "You appear to be offline."
        case .decodingFailed:
            return "We couldn't decode the server response."
        case .server(let status):
            return "Server responded with status code \(status)."
        }
    }
}
