import Foundation

@main
enum ExportCircuitMain {
    static func main() {
        do {
            let repoRoot = URL(fileURLWithPath: #filePath)
                .deletingLastPathComponent()
                .deletingLastPathComponent()

            let netlistURL = repoRoot
                .deletingLastPathComponent()
                .appendingPathComponent("all-purpose-espresso-controller/open-control-board.net")

            let parsed = try KiCadNetlistParser().parse(url: netlistURL)
            let output = try CircuitExporter().writeCircuitFile(from: parsed, id: "open-control-board")
            print("Exported \(output.path)")
        } catch {
            fputs("Export failed: \(error)\n", stderr)
            exit(1)
        }
    }
}
