import Foundation

struct CircuitExporter {
    private let classifier = PowerDomainClassifier()

    func makeCircuitDefinition(from parsed: ParsedBoard, id: String? = nil) -> CircuitDefinition {
        let circuitID = id ?? slugify(parsed.name)
        let pinMap = buildPinMap(from: parsed.nets)

        let components = parsed.components.map { component in
            CircuitComponent(
                ref: component.referenceDesignator,
                type: inferComponentType(component),
                value: component.value,
                partType: component.partType,
                pins: pinMap[component.referenceDesignator] ?? [:]
            )
        }

        let nets = parsed.nets.map { net in
            let domain = classifier.classify(net: net, components: parsed.components)
            return CircuitNet(
                name: net.name,
                domain: domain.rawValue,
                netClass: net.netClass,
                nominalVoltage: nominalVoltage(for: net.name, domain: domain),
                nodes: net.nodes.map {
                    CircuitNetNode(
                        componentRef: $0.componentRef,
                        pin: $0.pin,
                        pinFunction: $0.pinFunction
                    )
                }
            )
        }

        let measurementPoints = buildMeasurementPoints(from: parsed, nets: nets)

        return CircuitDefinition(
            id: circuitID,
            name: parsed.name,
            source: CircuitSource(type: "kicad-netlist", path: parsed.sourcePath),
            components: components,
            nets: nets,
            measurementPoints: measurementPoints
        )
    }

    func writeCircuitFile(from parsed: ParsedBoard, id: String? = nil) throws -> URL {
        let definition = makeCircuitDefinition(from: parsed, id: id)
        let url = SimulatorPaths.circuitURL(id: definition.id)
        try FileManager.default.createDirectory(at: SimulatorPaths.circuitsDirectory, withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(definition)
        try data.write(to: url)
        return url
    }

    private func buildPinMap(from nets: [ParsedNet]) -> [String: [String: String]] {
        var map: [String: [String: String]] = [:]
        for net in nets {
            for node in net.nodes {
                map[node.componentRef, default: [:]][node.pin] = net.name
            }
        }
        return map
    }

    private func buildMeasurementPoints(from parsed: ParsedBoard, nets: [CircuitNet]) -> [CircuitMeasurementPoint] {
        var points: [CircuitMeasurementPoint] = []

        for component in parsed.components where component.referenceDesignator.hasPrefix("TP") {
            points.append(CircuitMeasurementPoint(
                id: component.referenceDesignator,
                net: "",
                label: component.value
            ))
        }

        for net in nets where net.domain == NetDomain.power.rawValue {
            let id = "TP_\(net.name.replacingOccurrences(of: "+", with: "").replacingOccurrences(of: "/", with: "_"))"
            points.append(CircuitMeasurementPoint(
                id: id,
                net: net.name,
                label: "\(net.name) rail"
            ))
        }

        for net in nets where net.name == "QWIIC_SCL" || net.name == "QWIIC_SDA" {
            points.append(CircuitMeasurementPoint(
                id: "TP_\(net.name)",
                net: net.name,
                label: "\(net.name) bus line"
            ))
        }

        return points
    }

    private func inferComponentType(_ component: ParsedComponent) -> String {
        let ref = component.referenceDesignator
        let part = component.partType.uppercased()
        let value = component.value.uppercased()
        let lib = component.libName.uppercased()

        if ref.hasPrefix("C") || part.contains("CAP") { return "capacitor" }
        if ref.hasPrefix("R") || part.contains("R_SMALL") || part.contains("RESISTOR") { return "resistor" }
        if ref.hasPrefix("L") { return "inductor" }
        if ref.hasPrefix("D") { return "diode" }
        if ref.hasPrefix("Q") || lib.contains("TRANSISTOR") || lib.contains("FET") { return "transistor" }
        if ref.hasPrefix("U") && (lib.contains("REGULATOR") || part.contains("TPS") || part.contains("LDO")) {
            return "regulator"
        }
        if ref.hasPrefix("U") { return "ic" }
        if ref.hasPrefix("J") || ref.hasPrefix("CN") { return "connector" }
        return "component"
    }

    private func nominalVoltage(for netName: String, domain: NetDomain) -> Double? {
        guard domain == .power else { return domain == .ground ? 0 : nil }
        let name = netName.uppercased()
        if name.contains("GND") { return 0 }
        if name.contains("3V3") || name.contains("3.3") { return 3.3 }
        if name.contains("5V") { return 5.0 }
        if name.contains("12V") { return 12.0 }
        if name.contains("24V") { return 24.0 }
        if name.hasPrefix("+") {
            let digits = name.dropFirst().filter { $0.isNumber || $0 == "." }
            if let value = Double(digits) { return value }
        }
        return nil
    }

    private func slugify(_ name: String) -> String {
        name.lowercased().replacingOccurrences(of: " ", with: "-")
    }
}
