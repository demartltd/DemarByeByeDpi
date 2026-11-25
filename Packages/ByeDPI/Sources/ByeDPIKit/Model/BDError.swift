import Foundation

public enum BDError: Error {
    case alreadyRunning
    case startError(errCode: Int)
}

extension BDError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .alreadyRunning:
            "ByeDPI proxy already running"
        case .startError(let code):
            "ByeDPI proxy start error - \(code)"
        }
    }
}
