import Foundation

struct MeasurementComparison: Identifiable {
    let measurement: STMeasurement
    let expected: ObservableEffect?
    let simulatedVoltage: Double?
    let simulatedCurve: CurveTraceEffect?
    let matches: Bool?
    let note: String

    var id: UUID { measurement.id }
}

struct SimulatorEngine {
    private let curveGenerator = CurveTraceGenerator()

    func simulate(
        circuit: CircuitDefinition,
        fault: FaultDefinition,
        currentRange: CurveCurrentRange = .medium
    ) -> SimulationResult {
        var netVoltages = initialNetVoltages(for: circuit)

        for modification in fault.modifications {
            apply(modification, to: &netVoltages, circuit: circuit)
        }

        let netStates = circuit.nets.map { net in
            let domain = NetDomain(rawValue: net.domain) ?? .unknown
            let simulated = netVoltages[net.name] ?? net.nominalVoltage ?? 0
            return SimulatedNetState(
                netName: net.name,
                nominalVoltage: net.nominalVoltage,
                simulatedVoltage: simulated,
                domain: domain
            )
        }.sorted { $0.netName < $1.netName }

        return SimulationResult(
            fault: fault,
            netStates: netStates,
            expectedMeasurements: fault.observableEffects,
            curveTraces: curveGenerator.generateCurves(for: fault, circuit: circuit, currentRange: currentRange)
        )
    }

    func compareMeasurements(
        _ measurements: [STMeasurement],
        simulation: SimulationResult,
        circuit: CircuitDefinition
    ) -> [MeasurementComparison] {
        measurements.map { measurement in
            compare(measurement, simulation: simulation, circuit: circuit)
        }
    }

    private func compare(
        _ measurement: STMeasurement,
        simulation: SimulationResult,
        circuit: CircuitDefinition
    ) -> MeasurementComparison {
        if measurement.type == .curveTrace {
            return compareCurveTrace(measurement, simulation: simulation)
        }

        let expected = findExpectedEffect(
            for: measurement,
            simulation: simulation,
            circuit: circuit
        )

        guard let expected else {
            return MeasurementComparison(
                measurement: measurement,
                expected: nil,
                simulatedVoltage: nil,
                simulatedCurve: nil,
                matches: nil,
                note: "No simulated expectation for this probe location"
            )
        }

        let measuredValue = parseNumeric(measurement.value)
        let expectedValue = expected.expected.value
        let tolerance = max(0.15, expectedValue * 0.1)
        let matches: Bool?
        if let measuredValue {
            matches = abs(measuredValue - expectedValue) <= tolerance
        } else {
            matches = nil
        }

        let note: String
        if let matches, matches {
            note = "Measurement consistent with simulated fault"
        } else if let matches {
            note = "Measurement differs from simulated expectation"
        } else {
            note = "Could not parse measured value for comparison"
        }

        return MeasurementComparison(
            measurement: measurement,
            expected: expected,
            simulatedVoltage: expectedValue,
            simulatedCurve: nil,
            matches: matches,
            note: note
        )
    }

    private func compareCurveTrace(
        _ measurement: STMeasurement,
        simulation: SimulationResult
    ) -> MeasurementComparison {
        let probe = measurement.probeLocation.lowercased()
        let simulated = simulation.curveTraces.first {
            probe.contains($0.probeLocation.lowercased())
                || ($0.componentRef.map { probe.contains($0.lowercased()) } ?? false)
        } ?? simulation.curveTraces.first {
            $0.signature.rawValue == measurement.value.lowercased().replacingOccurrences(of: " ", with: "")
                || measurement.value.lowercased().contains($0.signature.label.lowercased())
        }

        guard let simulated else {
            return MeasurementComparison(
                measurement: measurement,
                expected: nil,
                simulatedVoltage: nil,
                simulatedCurve: nil,
                matches: nil,
                note: "No simulated curve trace for this probe location"
            )
        }

        let captured = CurveTraceStore.load(path: measurement.curveTraceRef)
        let matches: Bool?
        let note: String
        if let captured {
            matches = captured.signature == simulated.signature
            note = matches == true
                ? "Curve signature matches simulated fault pattern"
                : "Curve signature differs from simulated expectation (\(simulated.signature.label))"
        } else {
            matches = measurement.value.lowercased().contains(simulated.signature.label.lowercased())
            note = matches == true
                ? "Curve label matches simulated signature"
                : "Captured curve trace — compare shape to simulated pattern"
        }

        return MeasurementComparison(
            measurement: measurement,
            expected: nil,
            simulatedVoltage: nil,
            simulatedCurve: simulated,
            matches: matches,
            note: note
        )
    }

    private func findExpectedEffect(
        for measurement: STMeasurement,
        simulation: SimulationResult,
        circuit: CircuitDefinition
    ) -> ObservableEffect? {
        let probe = measurement.probeLocation.uppercased()

        if let direct = simulation.expectedMeasurements.first(where: {
            probe.contains($0.measurementPoint.uppercased())
                || ($0.probeLocation.map { probe.contains($0.uppercased()) } ?? false)
        }) {
            return direct
        }

        if let net = inferNet(from: measurement.probeLocation, circuit: circuit),
           let byNet = simulation.expectedMeasurements.first(where: { $0.net == net }) {
            return byNet
        }

        for effect in simulation.expectedMeasurements {
            if let net = effect.net,
               let state = simulation.netStates.first(where: { $0.netName == net }),
               probe.contains(net.replacingOccurrences(of: "+", with: "").uppercased()) {
                return ObservableEffect(
                    measurementPoint: effect.measurementPoint,
                    net: net,
                    probeLocation: effect.probeLocation,
                    expected: ExpectedMeasurement(
                        type: effect.expected.type,
                        value: state.simulatedVoltage,
                        units: effect.expected.units
                    )
                )
            }
        }

        return nil
    }

    private func inferNet(from probeLocation: String, circuit: CircuitDefinition) -> String? {
        let probe = probeLocation.uppercased()
        for net in circuit.nets {
            if probe.contains(net.name.uppercased()) { return net.name }
            let simplified = net.name.replacingOccurrences(of: "+", with: "")
            if probe.contains(simplified.uppercased()) { return net.name }
        }
        if probe.contains("3V3") || probe.contains("3.3") { return "+3V3" }
        if probe.contains("5V") { return "+5V" }
        if probe.contains("GND") { return "GND" }
        return nil
    }

    private func initialNetVoltages(for circuit: CircuitDefinition) -> [String: Double] {
        var voltages: [String: Double] = [:]
        for net in circuit.nets {
            if let nominal = net.nominalVoltage {
                voltages[net.name] = nominal
            } else if net.domain == NetDomain.ground.rawValue {
                voltages[net.name] = 0
            }
        }
        return voltages
    }

    private func apply(
        _ modification: FaultModification,
        to netVoltages: inout [String: Double],
        circuit: CircuitDefinition
    ) {
        guard let component = circuit.components.first(where: { $0.ref == modification.componentRef }) else {
            if let net = modification.effect?.net, let voltage = modification.effect?.expectedVoltage {
                netVoltages[net] = voltage
            }
            return
        }

        switch modification.fault {
        case "short":
            applyShort(modification, component: component, to: &netVoltages, circuit: circuit)
        case "open":
            applyOpen(modification, component: component, to: &netVoltages, circuit: circuit)
        case "missing_supply":
            if let net = modification.effect?.net {
                netVoltages[net] = modification.effect?.expectedVoltage ?? 0
            }
        case "intermittent":
            applyIntermittent(modification, component: component, to: &netVoltages)
        default:
            if let net = modification.effect?.net, let voltage = modification.effect?.expectedVoltage {
                netVoltages[net] = voltage
            }
        }
    }

    private func applyShort(
        _ modification: FaultModification,
        component: CircuitComponent,
        to netVoltages: inout [String: Double],
        circuit: CircuitDefinition
    ) {
        let connectedNets = Array(Set(component.pins.values))
        let targetNet = modification.effect?.net
            ?? connectedNets.first(where: { netVoltages[$0, default: 0] > 0.5 })
        let collapseVoltage = modification.effect?.expectedVoltage ?? 0.1

        if component.type == "capacitor", connectedNets.count >= 2 {
            for net in connectedNets where netVoltages[net, default: 0] > 0.5 {
                netVoltages[net] = collapseVoltage
            }
            return
        }

        if component.type == "transistor" {
            if let drainNet = component.pins.first(where: { $0.value != "GND" && netVoltages[$0.value, default: 0] >= 0 })?.value {
                netVoltages[drainNet] = 0
            }
            return
        }

        if let targetNet {
            netVoltages[targetNet] = collapseVoltage
        }
    }

    private func applyOpen(
        _ modification: FaultModification,
        component: CircuitComponent,
        to netVoltages: inout [String: Double],
        circuit: CircuitDefinition
    ) {
        if component.type == "resistor" {
            let connectedNets = Array(Set(component.pins.values))
            if connectedNets.contains(where: { $0.contains("FB") }) {
                let outputNet = circuit.nets.first {
                    $0.domain == NetDomain.power.rawValue
                        && $0.nodes.contains(where: { $0.componentRef == component.ref })
                }?.name
                if let outputNet {
                    netVoltages[outputNet] = modification.effect?.expectedVoltage ?? 0
                }
            }

            if let signalNet = modification.effect?.signalNet ?? connectedNets.first(where: { $0.contains("QWIIC") || $0.contains("SCL") || $0.contains("SDA") }) {
                netVoltages[signalNet] = modification.effect?.expectedVoltage ?? 0
            }
        }
    }

    private func applyIntermittent(
        _ modification: FaultModification,
        component: CircuitComponent,
        to netVoltages: inout [String: Double]
    ) {
        if let signalNet = modification.effect?.signalNet {
            netVoltages[signalNet] = modification.effect?.expectedVoltage ?? 0
        }
    }

    private func parseNumeric(_ value: String) -> Double? {
        let filtered = value.filter { "0123456789.-".contains($0) }
        return Double(filtered)
    }
}
