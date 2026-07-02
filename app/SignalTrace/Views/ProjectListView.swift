import SwiftUI

struct ProjectListView: View {
    let projects: [STProject]
    @Binding var selectedProject: STProject?
    @Binding var showingNewProject: Bool

    var body: some View {
        List(selection: $selectedProject) {
            Section("Projects") {
                ForEach(projects) { project in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(project.displayName)
                            .font(.headline)
                        if !project.subtitle.isEmpty {
                            Text(project.subtitle)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .tag(project)
                }
            }
        }
        .navigationTitle("Signal Trace")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    showingNewProject = true
                } label: {
                    Label("New Project", systemImage: "plus")
                }
            }
        }
    }
}
