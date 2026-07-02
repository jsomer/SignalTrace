import Foundation

enum MeasurementType: String, Codable, CaseIterable, Identifiable {
    case dcVoltage
    case acVoltage
    case resistance
    case continuity
    case frequency
    case logic
    case waveform
    case curveTrace
    case heat

    var id: String { rawValue }

    var label: String {
        switch self {
        case .dcVoltage: return "DC Voltage"
        case .acVoltage: return "AC Voltage"
        case .resistance: return "Resistance"
        case .continuity: return "Continuity"
        case .frequency: return "Frequency"
        case .logic: return "Logic State"
        case .waveform: return "Waveform"
        case .curveTrace: return "Curve Trace"
        case .heat: return "Heat"
        }
    }

    var defaultUnits: String {
        switch self {
        case .dcVoltage, .acVoltage: return "V"
        case .resistance: return "Ω"
        case .continuity: return ""
        case .frequency: return "Hz"
        case .logic: return ""
        case .waveform, .curveTrace, .heat: return ""
        }
    }
}
