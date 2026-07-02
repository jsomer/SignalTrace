import SwiftUI

struct FailureCaseFormSheet: View {
    @Environment(\.dismiss) private var dismiss

    @State private var symptom = ""
    @State private var suspectedMode = ""
    @State private var operatingCondition = ""
    @State private var history = ""

    var onSave: (STFailureCase) -> Void

    var body: some View {
        NavigationStack {
            Form {
                Section("Failure Case") {
                    TextField("Reported symptom", text: $symptom)
                    TextField("Suspected failure mode", text: $suspectedMode)
                    TextField("Operating condition", text: $operatingCondition, prompt: Text("e.g. plugged in, under load"))
                    TextField("Known history", text: $history, axis: .vertical)
                        .lineLimit(2...5)
                }
            }
            .formStyle(.grouped)
            .navigationTitle("New Failure Case")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        let failureCase = STFailureCase(
                            symptom: symptom,
                            suspectedMode: suspectedMode,
                            operatingCondition: operatingCondition,
                            history: history
                        )
                        onSave(failureCase)
                        dismiss()
                    }
                    .disabled(symptom.isEmpty)
                }
            }
        }
        .frame(minWidth: 420, minHeight: 320)
    }
}
