import SwiftUI
import SwiftData

struct ProjectDetailView: View {
    @Bindable var project: STProject
    @Binding var selectedFailureCase: STFailureCase?
    @Binding var selectedBoard: STBoard?

    @State private var showingNewFailureCase = false
    @State private var showingImportNetlist = false
    @State private var showingEditProject = false

    private var sortedFailureCases: [STFailureCase] {
        project.failureCases.sorted { $0.updatedAt > $1.updatedAt }
    }

    private var sortedBoards: [STBoard] {
        project.boards.sorted { $0.importedAt > $1.importedAt }
    }

    var body: some View {
        List {
            Section("Project") {
                LabeledContent("Name", value: project.name.isEmpty ? "—" : project.name)
                LabeledContent("Manufacturer", value: project.manufacturer.isEmpty ? "—" : project.manufacturer)
                LabeledContent("Product", value: project.product.isEmpty ? "—" : project.product)
                LabeledContent("Board #", value: project.boardNumber.isEmpty ? "—" : project.boardNumber)
                LabeledContent("Revision", value: project.revision.isEmpty ? "—" : project.revision)
            }

            if !project.notes.isEmpty {
                Section("Notes") {
                    Text(project.notes)
                }
            }

            Section("Boards") {
                if sortedBoards.isEmpty {
                    Text("No boards imported yet")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(sortedBoards) { board in
                        BoardRow(board: board)
                            .tag(board)
                            .onTapGesture {
                                selectedBoard = board
                                selectedFailureCase = nil
                            }
                            .listRowBackground(selectedBoard?.id == board.id ? Color.accentColor.opacity(0.12) : Color.clear)
                    }
                }

                Button {
                    showingImportNetlist = true
                } label: {
                    Label("Import KiCad Netlist", systemImage: "square.and.arrow.down")
                }
            }

            Section("Failure Cases") {
                if sortedFailureCases.isEmpty {
                    Text("No failure cases yet")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(sortedFailureCases) { failureCase in
                        FailureCaseRow(failureCase: failureCase)
                            .tag(failureCase)
                            .onTapGesture {
                                selectedFailureCase = failureCase
                                selectedBoard = nil
                            }
                            .listRowBackground(selectedFailureCase?.id == failureCase.id ? Color.accentColor.opacity(0.12) : Color.clear)
                    }
                }

                Button {
                    showingNewFailureCase = true
                } label: {
                    Label("New Failure Case", systemImage: "plus")
                }
            }
        }
        .navigationTitle(project.displayName)
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Button {
                    showingEditProject = true
                } label: {
                    Label("Edit Project", systemImage: "pencil")
                }
            }
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    Button {
                        showingImportNetlist = true
                    } label: {
                        Label("Import Netlist", systemImage: "square.and.arrow.down")
                    }
                    Button {
                        showingNewFailureCase = true
                    } label: {
                        Label("New Failure Case", systemImage: "plus")
                    }
                } label: {
                    Label("Add", systemImage: "plus")
                }
            }
        }
        .sheet(isPresented: $showingEditProject) {
            ProjectFormSheet(project: project) { _ in }
        }
        .sheet(isPresented: $showingNewFailureCase) {
            FailureCaseFormSheet { failureCase in
                failureCase.project = project
                project.failureCases.append(failureCase)
                project.updatedAt = Date()
                selectedFailureCase = failureCase
                selectedBoard = nil
            }
        }
        .sheet(isPresented: $showingImportNetlist) {
            ImportNetlistSheet(project: project) { board in
                selectedBoard = board
                selectedFailureCase = nil
            }
        }
    }
}

struct BoardRow: View {
    let board: STBoard

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(board.name)
                .font(.headline)
            Text("\(board.components.count) components · \(board.nets.count) nets · \(board.powerNets.count) power")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
    }
}

struct FailureCaseRow: View {
    let failureCase: STFailureCase

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(failureCase.symptom.isEmpty ? "Untitled Case" : failureCase.symptom)
                    .font(.headline)
                Spacer()
                StatusBadge(status: failureCase.status)
            }
            if !failureCase.suspectedMode.isEmpty {
                Text(failureCase.suspectedMode)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if failureCase.hasResolution {
                Text(failureCase.resolutionSummary)
                    .font(.caption)
                    .foregroundStyle(.green)
            }
            Text("\(failureCase.unusualEvents.count) unusual · \(failureCase.measurements.count) measurements")
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 2)
    }
}

struct StatusBadge: View {
    let status: FailureCaseStatus

    var body: some View {
        Text(status.label)
            .font(.caption2)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(backgroundColor.opacity(0.2))
            .foregroundStyle(backgroundColor)
            .clipShape(Capsule())
    }

    private var backgroundColor: Color {
        switch status {
        case .open: return .orange
        case .resolved: return .green
        case .abandoned: return .gray
        }
    }
}
