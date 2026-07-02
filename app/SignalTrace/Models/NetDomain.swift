import Foundation

enum NetDomain: String, Codable, CaseIterable {
    case power
    case ground
    case signal
    case unknown

    var label: String {
        switch self {
        case .power: return "Power"
        case .ground: return "Ground"
        case .signal: return "Signal"
        case .unknown: return "Unknown"
        }
    }
}
