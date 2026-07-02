import Foundation
import SwiftData

@Model
final class STMeasurement {
    var id: UUID
    var timestamp: Date
    var userName: String
    var typeRaw: String
    var value: String
    var units: String
    var conditions: String
    var probeLocation: String
    var isUnusual: Bool
    var notes: String

    var failureCase: STFailureCase?

    init(
        type: MeasurementType,
        value: String,
        units: String = "",
        probeLocation: String = "",
        conditions: String = "",
        notes: String = "",
        isUnusual: Bool = false,
        userName: String = NSFullUserName()
    ) {
        self.id = UUID()
        self.timestamp = Date()
        self.userName = userName
        self.typeRaw = type.rawValue
        self.value = value
        self.units = units.isEmpty ? type.defaultUnits : units
        self.conditions = conditions
        self.probeLocation = probeLocation
        self.isUnusual = isUnusual
        self.notes = notes
    }

    var type: MeasurementType {
        get { MeasurementType(rawValue: typeRaw) ?? .dcVoltage }
        set { typeRaw = newValue.rawValue }
    }

    var displayValue: String {
        if units.isEmpty { return value }
        return "\(value) \(units)"
    }
}
