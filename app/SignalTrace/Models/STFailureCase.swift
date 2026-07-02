import Foundation
import SwiftData

@Model
final class STFailureCase {
    var id: UUID
    var symptom: String
    var suspectedMode: String
    var operatingCondition: String
    var history: String
    var statusRaw: String
    var resolutionComponent: String
    var resolutionAction: String
    var resolutionNotes: String
    var createdAt: Date
    var updatedAt: Date

    var project: STProject?

    @Relationship(deleteRule: .cascade, inverse: \STMeasurement.failureCase)
    var measurements: [STMeasurement]

    @Relationship(deleteRule: .cascade, inverse: \STUnusualEvent.failureCase)
    var unusualEvents: [STUnusualEvent]

    init(
        symptom: String = "",
        suspectedMode: String = "",
        operatingCondition: String = "",
        history: String = ""
    ) {
        self.id = UUID()
        self.symptom = symptom
        self.suspectedMode = suspectedMode
        self.operatingCondition = operatingCondition
        self.history = history
        self.statusRaw = FailureCaseStatus.open.rawValue
        self.resolutionComponent = ""
        self.resolutionAction = ""
        self.resolutionNotes = ""
        self.createdAt = Date()
        self.updatedAt = Date()
        self.measurements = []
        self.unusualEvents = []
    }

    var status: FailureCaseStatus {
        get { FailureCaseStatus(rawValue: statusRaw) ?? .open }
        set { statusRaw = newValue.rawValue }
    }

    var timelineEvents: [TimelineEvent] {
        let linkedMeasurementIDs = Set(unusualEvents.compactMap { $0.linkedMeasurement?.id })
        let measurementEvents = measurements
            .filter { !linkedMeasurementIDs.contains($0.id) }
            .map { TimelineEvent.measurement($0) }
        let unusual = unusualEvents.map { TimelineEvent.unusual($0) }
        return (measurementEvents + unusual).sorted { $0.timestamp > $1.timestamp }
    }

    var hasResolution: Bool {
        status == .resolved && !resolutionComponent.isEmpty
    }

    var resolutionSummary: String {
        guard hasResolution else { return "" }
        var parts = ["\(resolutionComponent) \(resolutionAction.lowercased())"]
        if !resolutionNotes.isEmpty {
            parts.append(resolutionNotes)
        }
        return parts.joined(separator: ". ") + "."
    }

    /// Measurements and unusual events that mention the resolved component or its nets.
    func evidence(for componentRef: String) -> [TimelineEvent] {
        let needle = componentRef.lowercased()
        return timelineEvents.filter { event in
            switch event {
            case .measurement(let m):
                return m.probeLocation.lowercased().contains(needle)
                    || m.notes.lowercased().contains(needle)
            case .unusual(let e):
                return e.probeLocation.lowercased().contains(needle)
            }
        }
    }
}

enum TimelineEvent: Identifiable {
    case measurement(STMeasurement)
    case unusual(STUnusualEvent)

    var id: UUID {
        switch self {
        case .measurement(let m): return m.id
        case .unusual(let e): return e.id
        }
    }

    var timestamp: Date {
        switch self {
        case .measurement(let m): return m.timestamp
        case .unusual(let e): return e.timestamp
        }
    }
}
