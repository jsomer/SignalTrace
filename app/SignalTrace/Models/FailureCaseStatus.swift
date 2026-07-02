import Foundation

enum FailureCaseStatus: String, Codable, CaseIterable, Identifiable {
    case open
    case resolved
    case abandoned

    var id: String { rawValue }

    var label: String {
        switch self {
        case .open: return "Open"
        case .resolved: return "Resolved"
        case .abandoned: return "Abandoned"
        }
    }
}
