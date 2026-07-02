import Foundation

enum CurveSignature: String, Codable, CaseIterable, Identifiable {
    case hardShort
    case open
    case resistor
    case capacitor
    case diode
    case semiconductorBreakdown
    case semiconductorFailed
    case leakyCapacitor
    case inCircuitRailShort

    var id: String { rawValue }

    var label: String {
        switch self {
        case .hardShort: return "Hard short"
        case .open: return "Open"
        case .resistor: return "Resistor"
        case .capacitor: return "Capacitor"
        case .diode:
            return "Semiconductor (diode)"
        case .semiconductorBreakdown: return "Semiconductor (Zener / BE)"
        case .semiconductorFailed: return "Semiconductor (degraded)"
        case .leakyCapacitor: return "Leaky capacitor"
        case .inCircuitRailShort: return "In-circuit rail short"
        }
    }

    var isSemiconductor: Bool {
        switch self {
        case .diode, .semiconductorBreakdown, .semiconductorFailed:
            return true
        default:
            return false
        }
    }
}

enum CurveCurrentRange: String, Codable, CaseIterable, Identifiable {
    case low
    case medium
    case high

    var id: String { rawValue }

    var label: String {
        switch self {
        case .low: return "Low current"
        case .medium: return "Medium current"
        case .high: return "High current"
        }
    }

    var scale: Double {
        switch self {
        case .low: return 0.45
        case .medium: return 0.75
        case .high: return 1.0
        }
    }
}

struct CurveShapeParameters: Codable, Hashable {
    var capacitanceMicroFarads: Double
    var voltageScale: Double
    var currentScale: Double
    /// Reverse breakdown voltage in volts (e.g. 5.1 V zener).
    var breakdownVoltage: Double
    /// Forward knee voltage in volts (Si junction ≈ 0.65 V).
    var forwardVoltage: Double
    /// Resistance in ohms for resistor signature.
    var resistanceOhms: Double
    /// 0 = sharp L-corner; 1 = soft Shockley roll-off on horizontal off-state.
    var rollOff: Double

    static let `default` = CurveShapeParameters(
        capacitanceMicroFarads: 1.0,
        voltageScale: 1.0,
        currentScale: 1.0,
        breakdownVoltage: 0,
        forwardVoltage: 0.65,
        resistanceOhms: 1_000,
        rollOff: 0
    )

    enum CodingKeys: String, CodingKey {
        case capacitanceMicroFarads, voltageScale, currentScale
        case breakdownVoltage, forwardVoltage, resistanceOhms, rollOff
    }

    init(
        capacitanceMicroFarads: Double,
        voltageScale: Double,
        currentScale: Double,
        breakdownVoltage: Double,
        forwardVoltage: Double,
        resistanceOhms: Double,
        rollOff: Double
    ) {
        self.capacitanceMicroFarads = capacitanceMicroFarads
        self.voltageScale = voltageScale
        self.currentScale = currentScale
        self.breakdownVoltage = breakdownVoltage
        self.forwardVoltage = forwardVoltage
        self.resistanceOhms = resistanceOhms
        self.rollOff = rollOff
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        capacitanceMicroFarads = try container.decodeIfPresent(Double.self, forKey: .capacitanceMicroFarads) ?? 1.0
        voltageScale = try container.decodeIfPresent(Double.self, forKey: .voltageScale) ?? 1.0
        currentScale = try container.decodeIfPresent(Double.self, forKey: .currentScale) ?? 1.0
        breakdownVoltage = try container.decodeIfPresent(Double.self, forKey: .breakdownVoltage) ?? 0
        forwardVoltage = try container.decodeIfPresent(Double.self, forKey: .forwardVoltage) ?? 0.65
        resistanceOhms = try container.decodeIfPresent(Double.self, forKey: .resistanceOhms) ?? 1_000
        rollOff = try container.decodeIfPresent(Double.self, forKey: .rollOff) ?? 0
    }

    var formattedCapacitance: String {
        CapacitanceValueParser.format(microFarads: capacitanceMicroFarads)
    }
}

struct CurveTracePoint: Codable, Hashable {
    let voltage: Double
    let current: Double
}

struct CurveTestConditions: Codable, Hashable {
    let frequencyHz: Double
    let currentRange: CurveCurrentRange
    let powerState: String
    let probeVoltageRMS: Double

    static let `default` = CurveTestConditions(
        frequencyHz: 60,
        currentRange: .medium,
        powerState: "power off",
        probeVoltageRMS: CurveTracerProbe.voltageRMS
    )

    init(
        frequencyHz: Double,
        currentRange: CurveCurrentRange,
        powerState: String,
        probeVoltageRMS: Double
    ) {
        self.frequencyHz = frequencyHz
        self.currentRange = currentRange
        self.powerState = powerState
        self.probeVoltageRMS = probeVoltageRMS
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        frequencyHz = try container.decode(Double.self, forKey: .frequencyHz)
        currentRange = try container.decode(CurveCurrentRange.self, forKey: .currentRange)
        powerState = try container.decode(String.self, forKey: .powerState)
        probeVoltageRMS = try container.decodeIfPresent(Double.self, forKey: .probeVoltageRMS)
            ?? CurveTracerProbe.voltageRMS
    }

    enum CodingKeys: String, CodingKey {
        case frequencyHz, currentRange, powerState, probeVoltageRMS
    }
}

struct CurveTraceEffect: Codable, Identifiable {
    let id: String
    let probeLocation: String
    let componentRef: String?
    let net: String?
    let signature: CurveSignature
    let conditions: CurveTestConditions
    let shape: CurveShapeParameters
    let points: [CurveTracePoint]
    let description: String

    var signatureLabel: String { signature.label }
}

struct CurveTraceDocument: Codable, Identifiable {
    let id: UUID
    let signature: CurveSignature
    let probeLocation: String
    let componentRef: String?
    let net: String?
    let conditions: CurveTestConditions
    let shape: CurveShapeParameters
    let points: [CurveTracePoint]
    let description: String
    let simulated: Bool
    let capturedAt: Date

    init(from effect: CurveTraceEffect, simulated: Bool = true, capturedAt: Date = Date()) {
        self.id = UUID()
        self.signature = effect.signature
        self.probeLocation = effect.probeLocation
        self.componentRef = effect.componentRef
        self.net = effect.net
        self.conditions = effect.conditions
        self.shape = effect.shape
        self.points = effect.points
        self.description = effect.description
        self.simulated = simulated
        self.capturedAt = capturedAt
    }
}

struct CurveTraceEffectSpec: Codable {
    let probeLocation: String
    let componentRef: String?
    let net: String?
    let signature: String
    let currentRange: String?
    let capacitanceUF: Double?
    let voltageScale: Double?
    let currentScale: Double?
    let breakdownVoltage: Double?
    let rollOff: Double?
    let description: String?
}

struct SimulatedNetState: Identifiable {
    let netName: String
    let nominalVoltage: Double?
    let simulatedVoltage: Double
    let domain: NetDomain

    var id: String { netName }
}

struct SimulationResult {
    let fault: FaultDefinition
    let netStates: [SimulatedNetState]
    let expectedMeasurements: [ObservableEffect]
    let curveTraces: [CurveTraceEffect]
}
