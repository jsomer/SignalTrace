import Foundation

struct CircuitSource: Codable {
    let type: String
    let path: String
}

struct CircuitComponent: Codable {
    let ref: String
    let type: String
    let value: String
    let partType: String
    let pins: [String: String]
}

struct CircuitNet: Codable {
    let name: String
    let domain: String
    let netClass: String
    let nominalVoltage: Double?
    let nodes: [CircuitNetNode]
}

struct CircuitNetNode: Codable {
    let componentRef: String
    let pin: String
    let pinFunction: String
}

struct CircuitMeasurementPoint: Codable {
    let id: String
    let net: String
    let label: String
}

struct CircuitDefinition: Codable {
    let id: String
    let name: String
    let source: CircuitSource
    let components: [CircuitComponent]
    let nets: [CircuitNet]
    let measurementPoints: [CircuitMeasurementPoint]
}

struct ExpectedMeasurement: Codable {
    let type: String
    let value: Double
    let units: String
}

struct FaultModification: Codable {
    let componentRef: String
    let fault: String
    let effect: FaultEffect?
}

struct FaultEffect: Codable {
    let net: String?
    let expectedVoltage: Double?
    let signalNet: String?
}

struct ObservableEffect: Codable {
    let measurementPoint: String
    let net: String?
    let probeLocation: String?
    let expected: ExpectedMeasurement
}

struct FaultDefinition: Codable, Identifiable {
    let id: String
    let name: String
    let circuitRef: String
    let modifications: [FaultModification]
    let observableEffects: [ObservableEffect]
    let curveEffects: [CurveTraceEffectSpec]?
    let diagnosticHints: [String]
}
