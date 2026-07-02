import SwiftUI
import SwiftData

enum FailureCaseTab: String, CaseIterable, Identifiable {
    case timeline
    case simulation

    var id: String { rawValue }

    var label: String {
        switch self {
        case .timeline: return "Timeline"
        case .simulation: return "Simulation"
        }
    }
}

enum TimelineFilter: String, CaseIterable, Identifiable {
    case all
    case unusual
    case measurements

    var id: String { rawValue }

    var label: String {
        switch self {
        case .all: return "All"
        case .unusual: return "Unusual"
        case .measurements: return "Measurements"
        }
    }
}

struct FailureCaseDetailView: View {
    @Bindable var failureCase: STFailureCase
    var onCapture: () -> Void

    @Environment(\.modelContext) private var modelContext
    @State private var selectedTab: FailureCaseTab = .timeline
    @State private var timelineFilter: TimelineFilter = .all
    @State private var sortOldestFirst = false
    @State private var showingMeasurementEntry = false
    @State private var showingResolveSheet = false
    @State private var expandedEventID: UUID?

    private let resolutionService = ResolutionService()

    private var board: STBoard? {
        failureCase.project?.boards.first
    }

    private var filteredEvents: [TimelineEvent] {
        let events = failureCase.timelineEvents
        let filtered: [TimelineEvent]
        switch timelineFilter {
        case .all:
            filtered = events
        case .unusual:
            filtered = events.filter {
                if case .unusual = $0 { return true }
                return false
            }
        case .measurements:
            filtered = events.filter {
                if case .measurement = $0 { return true }
                return false
            }
        }
        return sortOldestFirst ? filtered.reversed() : filtered
    }

    var body: some View {
        VStack(spacing: 0) {
            failureCaseHeader

            Divider()

            switch selectedTab {
            case .timeline:
                VStack(spacing: 0) {
                    if failureCase.hasResolution {
                        ResolutionSummaryCard(failureCase: failureCase)
                            .padding()
                        Divider()
                    }
                    TimelineView(
                        events: filteredEvents,
                        expandedEventID: $expandedEventID
                    )
                }
            case .simulation:
                BoardSimulationView(
                    board: board,
                    failureCase: failureCase
                )
            }
        }
        .navigationTitle(failureCase.symptom.isEmpty ? "Failure Case" : failureCase.symptom)
        .toolbar {
            ToolbarItemGroup {
                if failureCase.status == .open {
                    Button {
                        showingResolveSheet = true
                    } label: {
                        Label("Resolve", systemImage: "checkmark.seal")
                    }

                    Button {
                        showingMeasurementEntry = true
                    } label: {
                        Label("Add Measurement", systemImage: "plus.circle")
                    }

                    Button {
                        onCapture()
                    } label: {
                        Label("Capture", systemImage: "bolt.fill")
                    }
                    .keyboardShortcut("c", modifiers: [.command, .shift])
                } else if failureCase.status == .resolved {
                    Menu {
                        Button("Reopen Case") {
                            resolutionService.reopen(failureCase: failureCase, context: modelContext)
                        }
                    } label: {
                        Label("Resolved", systemImage: "checkmark.seal.fill")
                    }
                }
            }
        }
        .sheet(isPresented: $showingMeasurementEntry) {
            MeasurementEntrySheet(failureCase: failureCase)
        }
        .sheet(isPresented: $showingResolveSheet) {
            ResolveFailureCaseSheet(
                failureCase: failureCase,
                board: board
            )
        }
    }

    private var failureCaseHeader: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                StatusBadge(status: failureCase.status)
                Spacer()
                Picker("View", selection: $selectedTab) {
                    ForEach(FailureCaseTab.allCases) { tab in
                        Text(tab.label).tag(tab)
                    }
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 220)
            }

            if selectedTab == .timeline {
                HStack {
                    Picker("Filter", selection: $timelineFilter) {
                        ForEach(TimelineFilter.allCases) { filter in
                            Text(filter.label).tag(filter)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(maxWidth: 280)

                    Toggle("Oldest first", isOn: $sortOldestFirst)
                        .toggleStyle(.checkbox)
                }
            }

            if !failureCase.operatingCondition.isEmpty {
                LabeledContent("Operating condition", value: failureCase.operatingCondition)
            }
            if !failureCase.history.isEmpty {
                LabeledContent("History", value: failureCase.history)
            }
        }
        .padding()
        .background(Color(nsColor: .controlBackgroundColor))
    }
}
