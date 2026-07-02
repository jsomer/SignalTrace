import Foundation

struct ReferenceBoardPaths {
    static let defaultEspressoPath = "/Users/johnsomerville/Hardware Projects/all-purpose-espresso-controller"
    static let netlistFileName = "open-control-board.net"

    static var espressoControllerPath: String {
        if let env = ProcessInfo.processInfo.environment["ESPRESSO_CONTROLLER_PATH"], !env.isEmpty {
            return env
        }
        return defaultEspressoPath
    }

    static var defaultNetlistURL: URL {
        URL(fileURLWithPath: espressoControllerPath).appendingPathComponent(netlistFileName)
    }

    static var defaultNetlistExists: Bool {
        FileManager.default.fileExists(atPath: defaultNetlistURL.path)
    }
}
