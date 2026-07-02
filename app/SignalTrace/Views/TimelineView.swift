import SwiftUI

struct TimelineView: View {
    let events: [TimelineEvent]
    @Binding var expandedEventID: UUID?

    var body: some View {
        if events.isEmpty {
            ContentUnavailableView(
                "No Events Yet",
                systemImage: "timeline.selection",
                description: Text("Capture a measurement to begin the diagnostic timeline.")
            )
        } else {
            List(events) { event in
                TimelineRow(
                    event: event,
                    isExpanded: expandedEventID == event.id
                )
                .contentShape(Rectangle())
                .onTapGesture {
                    withAnimation {
                        expandedEventID = expandedEventID == event.id ? nil : event.id
                    }
                }
            }
        }
    }
}

struct TimelineRow: View {
    let event: TimelineEvent
    let isExpanded: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                Image(systemName: iconName)
                    .foregroundStyle(iconColor)
                    .frame(width: 20)

                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(title)
                            .font(.headline)
                        Spacer()
                        Text(event.timestamp, style: .time)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }

            if isExpanded {
                expandedContent
                    .padding(.leading, 28)
            }
        }
        .padding(.vertical, 4)
        .listRowBackground(isUnusual ? Color.orange.opacity(0.08) : Color.clear)
    }

    @ViewBuilder
    private var expandedContent: some View {
        switch event {
        case .measurement(let measurement):
            if !measurement.notes.isEmpty {
                let body = CurveTraceRefStorage.noteBody(from: measurement.notes)
                if !body.isEmpty {
                    Text(body)
                        .font(.callout)
                }
            }
            if !measurement.conditions.isEmpty {
                LabeledContent("Conditions", value: measurement.conditions)
                    .font(.callout)
            }
            if measurement.type == .curveTrace,
               let document = CurveTraceStore.load(path: measurement.curveTraceRef) {
                CurveTracePlotView(
                    points: document.points,
                    currentRange: document.conditions.currentRange
                )
                    .frame(height: 160)
                Text(document.description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        case .unusual(let unusualEvent):
            if !unusualEvent.technicianNote.isEmpty {
                Text(unusualEvent.technicianNote)
                    .font(.callout)
            }
            if !unusualEvent.aiInterpretation.isEmpty {
                GroupBox("AI Interpretation") {
                    Text(unusualEvent.aiInterpretation)
                        .font(.callout)
                }
            }
            if !unusualEvent.suggestedNextStep.isEmpty {
                GroupBox("Suggested Next Step") {
                    Text(unusualEvent.suggestedNextStep)
                        .font(.callout)
                }
            }
        }
    }

    private var isUnusual: Bool {
        switch event {
        case .unusual: return true
        case .measurement(let m): return m.isUnusual
        }
    }

    private var iconName: String {
        switch event {
        case .unusual: return "bolt.fill"
        case .measurement(let m): return m.isUnusual ? "exclamationmark.triangle.fill" : "ruler"
        }
    }

    private var iconColor: Color {
        isUnusual ? .orange : .secondary
    }

    private var title: String {
        switch event {
        case .measurement(let m):
            return m.probeLocation.isEmpty ? m.type.label : m.probeLocation
        case .unusual(let e):
            return e.probeLocation.isEmpty ? "Unusual Event" : e.probeLocation
        }
    }

    private var subtitle: String {
        switch event {
        case .measurement(let m):
            return "\(m.type.label): \(m.displayValue)"
        case .unusual(let e):
            return "\(e.measurementType.label): \(e.displayValue)"
        }
    }
}
