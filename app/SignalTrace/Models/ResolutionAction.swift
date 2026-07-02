import Foundation

enum ResolutionAction: String, Codable, CaseIterable, Identifiable {
    case replaced
    case reflowed
    case cleaned
    case adjusted
    case rewired
    case bypassed
    case other

    var id: String { rawValue }

    var label: String {
        switch self {
        case .replaced: return "Replaced"
        case .reflowed: return "Reflowed"
        case .cleaned: return "Cleaned"
        case .adjusted: return "Adjusted"
        case .rewired: return "Rewired"
        case .bypassed: return "Bypassed"
        case .other: return "Other"
        }
    }
}
