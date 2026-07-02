import Foundation

/// Physical curve-tracer stimulus (Huntron-style 60 Hz AC across DUT).
enum CurveTracerProbe {
    static let voltageRMS = 6.2
    static let voltagePeak = voltageRMS * sqrt(2.0)
    static let frequencyHz = 60.0
    static let omega = 2.0 * Double.pi * frequencyHz
    static let thermalVoltage = 0.026

    /// Current limit in milliamps for each range setting.
    static func currentLimitMilliAmps(for range: CurveCurrentRange) -> Double {
        switch range {
        case .low: return 1.0
        case .medium: return 10.0
        case .high: return 100.0
        }
    }

    static func clipCurrent(_ milliamps: Double, limit: Double) -> Double {
        max(-limit, min(limit, milliamps))
    }
}
