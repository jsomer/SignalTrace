import Foundation
import SwiftData

@Model
final class STUnusualEvent {
    var id: UUID
    var timestamp: Date
    var probeLocation: String
    var measurementTypeRaw: String
    var value: String
    var units: String
    var technicianNote: String
    var aiInterpretation: String
    var suggestedNextStep: String
    var createdAt: Date

    var failureCase: STFailureCase?
    var linkedMeasurement: STMeasurement?

    init(
        probeLocation: String,
        measurementType: MeasurementType,
        value: String,
        units: String = "",
        technicianNote: String = "",
        aiInterpretation: String = "",
        suggestedNextStep: String = "",
        linkedMeasurement: STMeasurement? = nil
    ) {
        self.id = UUID()
        self.timestamp = Date()
        self.probeLocation = probeLocation
        self.measurementTypeRaw = measurementType.rawValue
        self.value = value
        self.units = units.isEmpty ? measurementType.defaultUnits : units
        self.technicianNote = technicianNote
        self.aiInterpretation = aiInterpretation
        self.suggestedNextStep = suggestedNextStep
        self.createdAt = Date()
        self.linkedMeasurement = linkedMeasurement
    }

    var measurementType: MeasurementType {
        get { MeasurementType(rawValue: measurementTypeRaw) ?? .dcVoltage }
        set { measurementTypeRaw = newValue.rawValue }
    }

    var displayValue: String {
        if units.isEmpty { return value }
        return "\(value) \(units)"
    }
}
