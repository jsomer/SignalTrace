import SwiftUI
import SwiftData

struct ResolveFailureCaseSheet: View {
    @Bindable var failureCase: STFailureCase
    var board: STBoard?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var selectedComponent = ""
    @State private var customComponent = ""
    @State private var selectedAction: ResolutionAction = .replaced
    @State private var notes = ""

    private let resolutionService = ResolutionService()

    private var componentOptions: [String] {
        guard let board else { return [] }
        return board.components
            .filter { !$0.isConnector }
            .map(\.referenceDesignator)
            .sorted()
    }

    private var effectiveComponent: String {
        selectedComponent == "__custom__" ? customComponent : selectedComponent
    }

    private var canResolve: Bool {
        !effectiveComponent.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var evidenceSummary: [String] {
        var lines: [String] = []
        for event in failureCase.unusualEvents.prefix(5) {
            let value = event.displayValue
            lines.append("\(event.probeLocation): \(event.measurementType.label) \(value)")
        }
        if lines.isEmpty {
            for measurement in failureCase.measurements.prefix(5) {
                lines.append("\(measurement.probeLocation): \(measurement.displayValue)")
            }
        }
        return lines
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text("Record what fixed this failure. This becomes the reusable repair knowledge for future cases on this board.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }

                Section("Resolution") {
                    if componentOptions.isEmpty {
                        TextField("Component (e.g. U3)", text: $customComponent)
                    } else {
                        Picker("Component", selection: $selectedComponent) {
                            Text("Select…").tag("")
                            ForEach(componentOptions, id: \.self) { ref in
                                Text(ref).tag(ref)
                            }
                            Text("Custom…").tag("__custom__")
                        }
                        if selectedComponent == "__custom__" {
                            TextField("Component reference", text: $customComponent)
                        }
                    }

                    Picker("Action", selection: $selectedAction) {
                        ForEach(ResolutionAction.allCases) { action in
                            Text(action.label).tag(action)
                        }
                    }

                    TextField("Notes", text: $notes, prompt: Text("e.g. +3V3 restored to 3.28 V after swap"), axis: .vertical)
                        .lineLimit(2...6)
                }

                if !evidenceSummary.isEmpty {
                    Section("Diagnostic evidence captured") {
                        ForEach(evidenceSummary, id: \.self) { line in
                            Text(line)
                                .font(.callout)
                        }
                    }
                }

                Section("Summary") {
                    Text(previewSummary)
                        .font(.callout)
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Resolve Failure Case")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Mark Resolved") {
                        resolve()
                    }
                    .disabled(!canResolve)
                }
            }
            .onAppear {
                seedDefaults()
            }
        }
        .frame(minWidth: 480, minHeight: 460)
    }

    private var previewSummary: String {
        let component = effectiveComponent.isEmpty ? "…" : effectiveComponent
        let action = selectedAction.label.lowercased()
        var summary = "\(component) \(action)."
        if !notes.isEmpty {
            summary += " \(notes)"
        }
        return summary
    }

    private func seedDefaults() {
        if componentOptions.contains("U3") {
            selectedComponent = "U3"
        } else if let first = componentOptions.first {
            selectedComponent = first
        } else {
            selectedComponent = "__custom__"
            customComponent = "U3"
        }
    }

    private func resolve() {
        resolutionService.resolve(
            failureCase: failureCase,
            component: effectiveComponent,
            action: selectedAction,
            notes: notes,
            context: modelContext
        )
        dismiss()
    }
}
