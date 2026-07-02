import SwiftUI
import SwiftData

struct MeasurementEntrySheet: View {
    @Bindable var failureCase: STFailureCase
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var probeLocation = ""
    @State private var measurementType: MeasurementType = .dcVoltage
    @State private var value = ""
    @State private var units = MeasurementType.dcVoltage.defaultUnits
    @State private var conditions = ""
    @State private var notes = ""
    @State private var isUnusual = false

    private let captureService = CaptureService()

    var body: some View {
        NavigationStack {
            Form {
                Section("Measurement") {
                    TextField("Probe location", text: $probeLocation)
                    Picker("Type", selection: $measurementType) {
                        ForEach(MeasurementType.allCases) { type in
                            Text(type.label).tag(type)
                        }
                    }
                    .onChange(of: measurementType) { _, newType in
                        units = newType.defaultUnits
                    }
                    TextField("Value", text: $value)
                    TextField("Units", text: $units)
                    TextField("Conditions", text: $conditions, prompt: Text("e.g. powered, load connected"))
                    TextField("Notes", text: $notes, axis: .vertical)
                        .lineLimit(2...5)
                    Toggle("Mark as unusual", isOn: $isUnusual)
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Add Measurement")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        save()
                    }
                    .disabled(probeLocation.isEmpty || value.isEmpty)
                }
            }
        }
        .frame(minWidth: 440, minHeight: 380)
    }

    private func save() {
        captureService.addMeasurement(
            failureCase: failureCase,
            probeLocation: probeLocation,
            measurementType: measurementType,
            value: value,
            units: units,
            conditions: conditions,
            notes: notes,
            isUnusual: isUnusual,
            context: modelContext
        )
        dismiss()
    }
}
