import Foundation
import SwiftData

@MainActor
struct BoardImportService {
    private let parser = KiCadNetlistParser()
    private let classifier = PowerDomainClassifier()
    private let circuitExporter = CircuitExporter()

    func importNetlist(from url: URL, into project: STProject, context: ModelContext) throws -> STBoard {
        let parsed = try parser.parse(url: url)
        let board = STBoard(name: parsed.name, sourcePath: parsed.sourcePath)
        board.project = project
        project.boards.append(board)
        project.updatedAt = Date()

        var componentMap: [String: STComponent] = [:]
        for parsedComponent in parsed.components {
            let component = STComponent(
                referenceDesignator: parsedComponent.referenceDesignator,
                value: parsedComponent.value,
                partType: parsedComponent.partType,
                footprint: parsedComponent.footprint,
                libName: parsedComponent.libName
            )
            component.board = board
            board.components.append(component)
            componentMap[parsedComponent.referenceDesignator] = component
            context.insert(component)
        }

        for parsedNet in parsed.nets {
            let domain = classifier.classify(net: parsedNet, components: parsed.components)
            let net = STNet(name: parsedNet.name, netClass: parsedNet.netClass, domain: domain)
            net.board = board
            board.nets.append(net)

            for parsedNode in parsedNet.nodes {
                let node = STNetNode(
                    componentRef: parsedNode.componentRef,
                    pin: parsedNode.pin,
                    pinFunction: parsedNode.pinFunction,
                    pinType: parsedNode.pinType
                )
                node.net = net
                net.nodes.append(node)
                context.insert(node)
            }

            context.insert(net)
        }

        addMeasurementPoints(to: board, from: parsed, componentMap: componentMap)
        context.insert(board)

        let circuitID = circuitID(for: parsed)
        try? circuitExporter.writeCircuitFile(from: parsed, id: circuitID)

        return board
    }

    private func circuitID(for parsed: ParsedBoard) -> String {
        if parsed.name.lowercased().contains("open-control-board") {
            return "open-control-board"
        }
        return parsed.name.lowercased().replacingOccurrences(of: " ", with: "-")
    }

    private func addMeasurementPoints(
        to board: STBoard,
        from parsed: ParsedBoard,
        componentMap: [String: STComponent]
    ) {
        // Explicit test points (TP* refs)
        for component in parsed.components where component.referenceDesignator.hasPrefix("TP") {
            let point = STMeasurementPoint(
                identifier: component.referenceDesignator,
                label: component.value,
                location: component.referenceDesignator
            )
            point.board = board
            board.measurementPoints.append(point)
        }

        // Power rail test points at connector power pins
        let powerNets = parsed.nets.filter { classifier.classify(net: $0, components: parsed.components) == .power }
        for net in powerNets.prefix(10) {
            let point = STMeasurementPoint(
                identifier: "TP_\(net.name.replacingOccurrences(of: "+", with: ""))",
                label: "\(net.name) rail",
                netName: net.name,
                location: "Power domain"
            )
            point.board = board
            board.measurementPoints.append(point)
        }

        // Connector pins on power nets
        for net in powerNets {
            for node in net.nodes where node.componentRef.hasPrefix("J") || node.componentRef.hasPrefix("CN") {
                let id = "\(node.componentRef)-\(node.pin)"
                guard !board.measurementPoints.contains(where: { $0.identifier == id }) else { continue }
                let point = STMeasurementPoint(
                    identifier: id,
                    label: "\(net.name) @ \(node.componentRef) pin \(node.pin)",
                    netName: net.name,
                    location: node.componentRef
                )
                point.board = board
                board.measurementPoints.append(point)
            }
        }

        _ = componentMap
    }
}
