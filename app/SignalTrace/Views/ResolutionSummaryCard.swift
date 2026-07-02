import SwiftUI

struct ResolutionSummaryCard: View {
    let failureCase: STFailureCase

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: "checkmark.seal.fill")
                    .foregroundStyle(.green)
                Text("Resolution")
                    .font(.headline)
                Spacer()
                StatusBadge(status: .resolved)
            }

            LabeledContent("Fix") {
                Text("\(failureCase.resolutionComponent) — \(failureCase.resolutionAction)")
                    .fontWeight(.semibold)
            }

            if !failureCase.resolutionNotes.isEmpty {
                Text(failureCase.resolutionNotes)
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            let linked = failureCase.evidence(for: failureCase.resolutionComponent)
            if !linked.isEmpty {
                Divider()
                Text("Linked diagnostic evidence")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                ForEach(linked.prefix(4)) { event in
                    HStack(spacing: 6) {
                        Image(systemName: eventIcon(event))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(eventLine(event))
                            .font(.caption)
                    }
                }
            }
        }
        .padding()
        .background(Color.green.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(Color.green.opacity(0.25), lineWidth: 1)
        )
    }

    private func eventIcon(_ event: TimelineEvent) -> String {
        switch event {
        case .unusual: return "bolt.fill"
        case .measurement: return "ruler"
        }
    }

    private func eventLine(_ event: TimelineEvent) -> String {
        switch event {
        case .measurement(let m):
            return "\(m.probeLocation): \(m.displayValue)"
        case .unusual(let e):
            return "\(e.probeLocation): \(e.displayValue)"
        }
    }
}
