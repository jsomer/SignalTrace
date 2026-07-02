import SwiftUI

struct ProjectFormSheet: View {
    @Environment(\.dismiss) private var dismiss

    private let existingProject: STProject?

    @State private var name: String
    @State private var manufacturer: String
    @State private var product: String
    @State private var boardNumber: String
    @State private var revision: String
    @State private var notes: String

    var onSave: (STProject) -> Void

    init(project: STProject? = nil, onSave: @escaping (STProject) -> Void) {
        self.existingProject = project
        self.onSave = onSave
        _name = State(initialValue: project?.name ?? "")
        _manufacturer = State(initialValue: project?.manufacturer ?? "")
        _product = State(initialValue: project?.product ?? "")
        _boardNumber = State(initialValue: project?.boardNumber ?? "")
        _revision = State(initialValue: project?.revision ?? "")
        _notes = State(initialValue: project?.notes ?? "")
    }

    private var isEditing: Bool { existingProject != nil }

    var body: some View {
        NavigationStack {
            Form {
                Section("Project") {
                    TextField("Project name", text: $name, prompt: Text("e.g. Espresso Controller"))
                }
                Section("Board Identity") {
                    TextField("Manufacturer", text: $manufacturer)
                    TextField("Product / device model", text: $product)
                    TextField("Board number", text: $boardNumber)
                    TextField("Revision", text: $revision)
                }
                Section("Notes") {
                    TextField("Notes", text: $notes, axis: .vertical)
                        .lineLimit(3...8)
                }
            }
            .formStyle(.grouped)
            .navigationTitle(isEditing ? "Edit Project" : "New Project")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isEditing ? "Save" : "Create") {
                        save()
                    }
                }
            }
        }
        .frame(minWidth: 420, minHeight: 400)
    }

    private func save() {
        if let existingProject {
            existingProject.name = name
            existingProject.manufacturer = manufacturer
            existingProject.product = product
            existingProject.boardNumber = boardNumber
            existingProject.revision = revision
            existingProject.notes = notes
            existingProject.updatedAt = Date()
            onSave(existingProject)
        } else {
            let project = STProject(
                name: name,
                manufacturer: manufacturer,
                product: product,
                boardNumber: boardNumber,
                revision: revision,
                notes: notes
            )
            onSave(project)
        }
        dismiss()
    }
}
