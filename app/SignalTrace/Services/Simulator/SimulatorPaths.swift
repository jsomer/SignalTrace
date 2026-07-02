import Foundation

struct SimulatorPaths {
    static let defaultRoot = "/Users/johnsomerville/Hardware Projects/SignalTrace"

    static var signalTraceRoot: String {
        if let env = ProcessInfo.processInfo.environment["SIGNALTRACE_ROOT"], !env.isEmpty {
            return env
        }
        return defaultRoot
    }

    static var circuitsDirectory: URL {
        URL(fileURLWithPath: signalTraceRoot).appendingPathComponent("simulator/circuits")
    }

    static var faultsDirectory: URL {
        URL(fileURLWithPath: signalTraceRoot).appendingPathComponent("simulator/faults")
    }

    static func circuitURL(id: String) -> URL {
        circuitsDirectory.appendingPathComponent("\(id).circuit.json")
    }

    static func faultURLs() -> [URL] {
        guard let files = try? FileManager.default.contentsOfDirectory(
            at: faultsDirectory,
            includingPropertiesForKeys: nil
        ) else { return [] }
        return files.filter { $0.pathExtension == "json" }.sorted { $0.lastPathComponent < $1.lastPathComponent }
    }
}
