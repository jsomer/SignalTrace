import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \STProject.updatedAt, order: .reverse) private var projects: [STProject]

    @State private var selectedProject: STProject?
    @State private var selectedFailureCase: STFailureCase?
    @State private var selectedBoard: STBoard?
    @State private var showingNewProject = false
    @State private var captureFailureCase: STFailureCase?

    var body: some View {
        NavigationSplitView {
            ProjectListView(
                projects: projects,
                selectedProject: $selectedProject,
                showingNewProject: $showingNewProject
            )
        } content: {
            if let project = selectedProject {
                ProjectDetailView(
                    project: project,
                    selectedFailureCase: $selectedFailureCase,
                    selectedBoard: $selectedBoard
                )
            } else {
                ContentUnavailableView(
                    "No Project Selected",
                    systemImage: "cpu",
                    description: Text("Create or select a project to begin troubleshooting.")
                )
            }
        } detail: {
            if let board = selectedBoard {
                BoardDetailView(board: board)
            } else if let failureCase = selectedFailureCase {
                FailureCaseDetailView(
                    failureCase: failureCase,
                    onCapture: { captureFailureCase = failureCase }
                )
            } else if selectedProject != nil {
                ContentUnavailableView(
                    "No Failure Case",
                    systemImage: "waveform.path.ecg",
                    description: Text("Select or create a failure case to record measurements.")
                )
            } else {
                ContentUnavailableView(
                    "Signal Trace",
                    systemImage: "bolt.horizontal.circle",
                    description: Text("Capturing the path to the repair.")
                )
            }
        }
        .sheet(isPresented: $showingNewProject) {
            ProjectFormSheet { project in
                modelContext.insert(project)
                selectedProject = project
            }
        }
        .sheet(item: $captureFailureCase) { failureCase in
            CaptureSheet(failureCase: failureCase)
        }
        .onReceive(NotificationCenter.default.publisher(for: .captureRequested)) { _ in
            if let failureCase = selectedFailureCase, failureCase.status == .open {
                captureFailureCase = failureCase
            }
        }
    }
}
