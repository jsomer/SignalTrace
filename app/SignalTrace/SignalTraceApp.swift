import SwiftUI
import SwiftData

@main
struct SignalTraceApp: App {
    var sharedModelContainer: ModelContainer = ModelContainerProvider.makeContainer()

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(sharedModelContainer)
        .commands {
            CommandGroup(after: .newItem) {
                Button("Capture Unusual Event") {
                    NotificationCenter.default.post(name: .captureRequested, object: nil)
                }
                .keyboardShortcut("c", modifiers: [.command, .shift])
            }
        }
    }
}
