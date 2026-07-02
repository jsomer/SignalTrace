import SwiftUI
import SwiftData

struct BoardDetailView: View {
    @Bindable var board: STBoard
    @State private var selectedTab: BoardTab = .overview
    @State private var searchText = ""
    @State private var exportMessage: String?

    private let circuitExporter = CircuitExporter()
    private let parser = KiCadNetlistParser()

    enum BoardTab: String, CaseIterable, Identifiable {
        case overview
        case simulation
        case components
        case nets
        case measurementPoints

        var id: String { rawValue }

        var label: String {
            switch self {
            case .overview: return "Overview"
            case .simulation: return "Simulation"
            case .components: return "Components"
            case .nets: return "Nets"
            case .measurementPoints: return "Test Points"
            }
        }
    }

    private var filteredComponents: [STComponent] {
        let sorted = board.components.sorted { $0.referenceDesignator < $1.referenceDesignator }
        guard !searchText.isEmpty else { return sorted }
        return sorted.filter {
            $0.referenceDesignator.localizedCaseInsensitiveContains(searchText)
                || $0.value.localizedCaseInsensitiveContains(searchText)
                || $0.partType.localizedCaseInsensitiveContains(searchText)
        }
    }

    private var filteredNets: [STNet] {
        let sorted = board.nets.sorted { $0.name < $1.name }
        guard !searchText.isEmpty else { return sorted }
        return sorted.filter {
            $0.name.localizedCaseInsensitiveContains(searchText)
                || $0.nodeSummary.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            Picker("View", selection: $selectedTab) {
                ForEach(BoardTab.allCases) { tab in
                    Text(tab.label).tag(tab)
                }
            }
            .pickerStyle(.segmented)
            .padding()

            if selectedTab != .overview && selectedTab != .simulation {
                TextField("Search", text: $searchText)
                    .textFieldStyle(.roundedBorder)
                    .padding(.horizontal)
            }

            switch selectedTab {
            case .overview:
                overviewContent
            case .simulation:
                BoardSimulationView(board: board, failureCase: nil)
            case .components:
                componentsList
            case .nets:
                netsList
            case .measurementPoints:
                measurementPointsList
            }
        }
        .navigationTitle(board.name)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    exportCircuitFile()
                } label: {
                    Label("Export Circuit", systemImage: "square.and.arrow.up")
                }
            }
        }
        .onAppear {
            ensureCircuitFileExists()
        }
    }

    private func ensureCircuitFileExists() {
        let circuitID = board.name.lowercased().contains("open-control-board") ? "open-control-board" : board.name
        let url = SimulatorPaths.circuitURL(id: circuitID)
        guard !FileManager.default.fileExists(atPath: url.path) else { return }
        exportCircuitFile()
    }

    private func exportCircuitFile() {
        guard !board.sourcePath.isEmpty else { return }
        let url = URL(fileURLWithPath: board.sourcePath)
        do {
            let parsed = try parser.parse(url: url)
            let circuitID = board.name.lowercased().contains("open-control-board") ? "open-control-board" : nil
            let written = try circuitExporter.writeCircuitFile(from: parsed, id: circuitID)
            exportMessage = "Exported to \(written.lastPathComponent)"
        } catch {
            exportMessage = error.localizedDescription
        }
    }

    private var overviewContent: some View {
        List {
            Section("Import") {
                LabeledContent("Source", value: board.sourcePath.isEmpty ? "—" : (board.sourcePath as NSString).lastPathComponent)
                LabeledContent("Imported", value: board.importedAt.formatted())
                if let exportMessage {
                    Text(exportMessage)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Section("Summary") {
                LabeledContent("Components", value: "\(board.components.count)")
                LabeledContent("Nets", value: "\(board.nets.count)")
                LabeledContent("Test points", value: "\(board.measurementPoints.count)")
                LabeledContent("Power nets", value: "\(board.powerNets.count)")
                LabeledContent("Ground nets", value: "\(board.groundNets.count)")
            }

            Section("Power Domains") {
                if board.powerNets.isEmpty {
                    Text("No power nets identified")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(board.powerNets) { net in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(net.name).font(.headline)
                            Text("\(net.nodes.count) connections · \(net.netClass)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
    }

    private var componentsList: some View {
        List(filteredComponents) { component in
            VStack(alignment: .leading, spacing: 2) {
                Text(component.referenceDesignator)
                    .font(.headline)
                Text(component.value.isEmpty ? component.partType : component.value)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                if !component.footprint.isEmpty {
                    Text(component.footprint)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
            }
        }
    }

    private var netsList: some View {
        List(filteredNets) { net in
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(net.name).font(.headline)
                    Spacer()
                    Text(net.domain.label)
                        .font(.caption2)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(domainColor(net.domain).opacity(0.15))
                        .foregroundStyle(domainColor(net.domain))
                        .clipShape(Capsule())
                }
                Text(net.nodeSummary)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(3)
            }
        }
    }

    private var measurementPointsList: some View {
        List(board.measurementPoints.sorted { $0.identifier < $1.identifier }) { point in
            VStack(alignment: .leading, spacing: 2) {
                Text(point.identifier).font(.headline)
                if !point.label.isEmpty {
                    Text(point.label).font(.subheadline).foregroundStyle(.secondary)
                }
                if !point.netName.isEmpty {
                    Text("Net: \(point.netName)").font(.caption).foregroundStyle(.tertiary)
                }
            }
        }
    }

    private func domainColor(_ domain: NetDomain) -> Color {
        switch domain {
        case .power: return .orange
        case .ground: return .gray
        case .signal: return .blue
        case .unknown: return .secondary
        }
    }
}
