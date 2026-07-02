import Foundation

enum CurveTraceStore {
    private static var curvesDirectory: URL {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let directory = appSupport.appendingPathComponent("SignalTrace/curves", isDirectory: true)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }

    static func save(_ document: CurveTraceDocument) throws -> String {
        let fileURL = curvesDirectory.appendingPathComponent("\(document.id.uuidString).json")
        let data = try JSONEncoder().encode(document)
        try data.write(to: fileURL, options: .atomic)
        return fileURL.path
    }

    static func load(path: String) -> CurveTraceDocument? {
        let url = URL(fileURLWithPath: path)
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(CurveTraceDocument.self, from: data)
    }
}
