import Foundation

struct FaultLoader {
    func loadAllFaults() -> [FaultDefinition] {
        SimulatorPaths.faultURLs().compactMap { loadFault(at: $0) }
    }

    func loadFault(at url: URL) -> FaultDefinition? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(FaultDefinition.self, from: data)
    }

    func loadFault(id: String) -> FaultDefinition? {
        let url = SimulatorPaths.faultsDirectory.appendingPathComponent("\(id).fault.json")
        return loadFault(at: url)
    }
}

struct CircuitLoader {
    func loadCircuit(id: String) -> CircuitDefinition? {
        let url = SimulatorPaths.circuitURL(id: id)
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(CircuitDefinition.self, from: data)
    }
}
