import Foundation

enum CurveTraceRefStorage {
    private static let prefix = "curveTraceRef:"

    static func embed(path: String, in notes: String) -> String {
        guard !path.isEmpty else { return notes }
        let body = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        if body.isEmpty { return "\(prefix)\(path)" }
        return "\(prefix)\(path)\n\(body)"
    }

    static func path(from notes: String) -> String {
        for line in notes.split(separator: "\n", omittingEmptySubsequences: false) {
            let text = String(line)
            if text.hasPrefix(prefix) {
                return String(text.dropFirst(prefix.count))
            }
        }
        return ""
    }

    static func noteBody(from notes: String) -> String {
        notes
            .split(separator: "\n", omittingEmptySubsequences: false)
            .map(String.init)
            .filter { !$0.hasPrefix(prefix) }
            .joined(separator: "\n")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

extension STMeasurement {
    var curveTraceRef: String {
        get { CurveTraceRefStorage.path(from: notes) }
        set {
            let body = CurveTraceRefStorage.noteBody(from: notes)
            notes = CurveTraceRefStorage.embed(path: newValue, in: body)
        }
    }
}
