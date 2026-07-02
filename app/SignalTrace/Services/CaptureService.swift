import Foundation
import SwiftData

@MainActor
struct CaptureService {
    let assistant = AIAssistant()

    struct CaptureResult {
        let measurement: STMeasurement
        let unusualEvent: STUnusualEvent?
    }

    func captureSimulatedCurveTrace(
        failureCase: STFailureCase,
        curve: CurveTraceEffect,
        isUnusual: Bool,
        context: ModelContext
    ) async -> CaptureResult {
        let document = CurveTraceDocument(from: curve, simulated: true)
        let path = (try? CurveTraceStore.save(document)) ?? ""
        let note = "Simulated 60 Hz curve — \(curve.conditions.currentRange.label), \(curve.conditions.powerState)"

        return await capture(
            failureCase: failureCase,
            probeLocation: curve.probeLocation,
            measurementType: .curveTrace,
            value: curve.signature.label,
            units: "",
            technicianNote: CurveTraceRefStorage.embed(path: path, in: note),
            isUnusual: isUnusual,
            context: context
        )
    }

    func capture(
        failureCase: STFailureCase,
        probeLocation: String,
        measurementType: MeasurementType,
        value: String,
        units: String,
        technicianNote: String,
        isUnusual: Bool,
        context: ModelContext
    ) async -> CaptureResult {
        let measurement = STMeasurement(
            type: measurementType,
            value: value,
            units: units,
            probeLocation: probeLocation,
            notes: technicianNote,
            isUnusual: isUnusual
        )
        measurement.failureCase = failureCase
        failureCase.measurements.append(measurement)
        context.insert(measurement)

        var unusualEvent: STUnusualEvent?
        if isUnusual {
            let interpretation = await assistant.interpret(
                failureCase: failureCase,
                probeLocation: probeLocation,
                measurementType: measurementType,
                value: value,
                units: units,
                technicianNote: technicianNote
            )

            let event = STUnusualEvent(
                probeLocation: probeLocation,
                measurementType: measurementType,
                value: value,
                units: units,
                technicianNote: technicianNote,
                aiInterpretation: interpretation.interpretation,
                suggestedNextStep: interpretation.suggestedNextStep,
                linkedMeasurement: measurement
            )
            event.failureCase = failureCase
            failureCase.unusualEvents.append(event)
            context.insert(event)
            unusualEvent = event
        }

        failureCase.updatedAt = Date()
        if let project = failureCase.project {
            project.updatedAt = Date()
        }

        return CaptureResult(measurement: measurement, unusualEvent: unusualEvent)
    }

    func addMeasurement(
        failureCase: STFailureCase,
        probeLocation: String,
        measurementType: MeasurementType,
        value: String,
        units: String,
        conditions: String,
        notes: String,
        isUnusual: Bool,
        context: ModelContext
    ) {
        let measurement = STMeasurement(
            type: measurementType,
            value: value,
            units: units,
            probeLocation: probeLocation,
            conditions: conditions,
            notes: notes,
            isUnusual: isUnusual
        )
        measurement.failureCase = failureCase
        failureCase.measurements.append(measurement)
        failureCase.updatedAt = Date()
        if let project = failureCase.project {
            project.updatedAt = Date()
        }
        context.insert(measurement)
    }
}
