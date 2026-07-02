import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct ImportNetlistSheet: View {
    @Bindable var project: STProject
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var importError: String?
    @State private var isImporting = false
    @State private var importedBoard: STBoard?

    var onImported: (STBoard) -> Void

    private let importService = BoardImportService()

    var body: some View {
        NavigationStack {
            Form {
                Section("Import KiCad Netlist") {
                    Text("Select a KiCad `.net` file to build the board connectivity graph.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }

                Section("Quick Import") {
                    if ReferenceBoardPaths.defaultNetlistExists {
                        LabeledContent("Espresso Controller") {
                            Text(ReferenceBoardPaths.netlistFileName)
                                .foregroundStyle(.secondary)
                        }
                        Button {
                            importDefaultNetlist()
                        } label: {
                            Label("Import open-control-board.net", systemImage: "bolt.horizontal.circle")
                        }
                        .disabled(isImporting)
                    } else {
                        Text("Default netlist not found at:\n\(ReferenceBoardPaths.defaultNetlistURL.path)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Section("Custom File") {
                    Button {
                        pickNetlistFile()
                    } label: {
                        Label("Choose Netlist File…", systemImage: "doc.badge.plus")
                    }
                    .disabled(isImporting)
                }

                if let importError {
                    Section {
                        Text(importError)
                            .foregroundStyle(.red)
                            .font(.callout)
                    }
                }

                if let importedBoard {
                    Section("Import Complete") {
                        LabeledContent("Board", value: importedBoard.name)
                        LabeledContent("Components", value: "\(importedBoard.components.count)")
                        LabeledContent("Nets", value: "\(importedBoard.nets.count)")
                        LabeledContent("Power nets", value: "\(importedBoard.powerNets.count)")
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Import Board")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
        .frame(minWidth: 480, minHeight: 400)
    }

    private func importDefaultNetlist() {
        importNetlist(from: ReferenceBoardPaths.defaultNetlistURL)
    }

    private func pickNetlistFile() {
        let panel = NSOpenPanel()
        panel.title = "Select KiCad Netlist"
        panel.allowedContentTypes = [UTType(filenameExtension: "net") ?? .data]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false

        if panel.runModal() == .OK, let url = panel.url {
            importNetlist(from: url)
        }
    }

    private func importNetlist(from url: URL) {
        isImporting = true
        importError = nil
        do {
            let board = try importService.importNetlist(from: url, into: project, context: modelContext)
            importedBoard = board
            onImported(board)
        } catch {
            importError = error.localizedDescription
        }
        isImporting = false
    }
}
