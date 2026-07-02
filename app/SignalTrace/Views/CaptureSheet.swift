import SwiftUI
import SwiftData

struct CaptureSheet: View {
    @Bindable var failureCase: STFailureCase
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var probeLocation = ""
    @State private var measurementType: MeasurementType = .dcVoltage
    @State private var value = ""
    @State private var units = MeasurementType.dcVoltage.defaultUnits
    @State private var technicianNote = ""
    @State private var isUnusual = false
    @State private var isSaving = false
    @State private var lastUnusualEvent: STUnusualEvent?

    private let captureService = CaptureService()

    var body: some View {
        NavigationStack {
            Form {
                Section("Probe") {
                    TextField("Probe location", text: $probeLocation, prompt: Text("e.g. U1 pin OUT, J2 pin 5"))
                    Picker("Measurement type", selection: $measurementType) {
                        ForEach(MeasurementType.allCases) { type in
                            Text(type.label).tag(type)
                        }
                    }
                    .onChange(of: measurementType) { _, newType in
                        units = newType.defaultUnits
                    }
                    TextField("Value", text: $value, prompt: Text("e.g. 0.02, OL, no signal"))
                    TextField("Units", text: $units)
                    TextField("Technician note", text: $technicianNote, axis: .vertical)
                        .lineLimit(3...6)
                    Toggle("Mark as unusual", isOn: $isUnusual)
                }

                if let result = lastUnusualEvent {
                    Section("AI Assist") {
                        GroupBox("Interpretation") {
                            Text(result.aiInterpretation)
                        }
                        GroupBox("Suggested Next Step") {
                            Text(result.suggestedNextStep)
                        }
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Capture Measurement")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Capture") {
                        Task { await performCapture() }
                    }
                    .disabled(probeLocation.isEmpty || value.isEmpty || isSaving)
                }
            }
        }
        .frame(minWidth: 480, minHeight: 420)
    }

    private func performCapture() async {
        isSaving = true
        defer { isSaving = false }

        let result = await captureService.capture(
            failureCase: failureCase,
            probeLocation: probeLocation,
            measurementType: measurementType,
            value: value,
            units: units,
            technicianNote: technicianNote,
            isUnusual: isUnusual,
            context: modelContext
        )
        lastUnusualEvent = result.unusualEvent
        probeLocation = ""
        value = ""
        technicianNote = ""
        isUnusual = false
    }
}
