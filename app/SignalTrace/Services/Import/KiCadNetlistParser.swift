import Foundation

struct ParsedComponent {
    let referenceDesignator: String
    let value: String
    let partType: String
    let footprint: String
    let libName: String
}

struct ParsedNetNode {
    let componentRef: String
    let pin: String
    let pinFunction: String
    let pinType: String
}

struct ParsedNet {
    let name: String
    let netClass: String
    let nodes: [ParsedNetNode]
}

struct ParsedBoard {
    let name: String
    let sourcePath: String
    let components: [ParsedComponent]
    let nets: [ParsedNet]
}

enum KiCadNetlistParserError: LocalizedError {
    case fileNotFound(String)
    case invalidFormat(String)

    var errorDescription: String? {
        switch self {
        case .fileNotFound(let path):
            return "Netlist file not found: \(path)"
        case .invalidFormat(let detail):
            return "Invalid KiCad netlist: \(detail)"
        }
    }
}

struct KiCadNetlistParser {
    func parse(url: URL) throws -> ParsedBoard {
        guard FileManager.default.fileExists(atPath: url.path) else {
            throw KiCadNetlistParserError.fileNotFound(url.path)
        }

        let text = try String(contentsOf: url, encoding: .utf8)
        let tokens = SExprTokenizer(text: text).tokenize()
        var reader = SExprReader(tokens: tokens)
        guard let root = reader.readExpression() else {
            throw KiCadNetlistParserError.invalidFormat("Empty netlist")
        }

        guard root.head == "export" else {
            throw KiCadNetlistParserError.invalidFormat("Expected (export ...) root")
        }

        let components = parseComponents(from: root)
        let nets = parseNets(from: root)
        let boardName = url.deletingPathExtension().lastPathComponent

        return ParsedBoard(
            name: boardName,
            sourcePath: url.path,
            components: components,
            nets: nets
        )
    }

    private func parseComponents(from root: SExpr) -> [ParsedComponent] {
        guard let componentsExpr = root.findChild(named: "components") else { return [] }

        return componentsExpr.children.compactMap { comp in
            guard comp.head == "comp" else { return nil }
            let ref = comp.findChild(named: "ref")?.firstAtom ?? ""
            guard !ref.isEmpty else { return nil }

            let value = comp.findChild(named: "value")?.firstAtom ?? ""
            let footprint = comp.findChild(named: "footprint")?.firstAtom ?? ""
            let libsource = comp.findChild(named: "libsource")
            let partType = libsource?.findChild(named: "part")?.firstAtom ?? ""
            let libName = libsource?.findChild(named: "lib")?.firstAtom ?? ""

            return ParsedComponent(
                referenceDesignator: ref,
                value: value,
                partType: partType,
                footprint: footprint,
                libName: libName
            )
        }
    }

    private func parseNets(from root: SExpr) -> [ParsedNet] {
        guard let netsExpr = root.findChild(named: "nets") else { return [] }

        return netsExpr.children.compactMap { net in
            guard net.head == "net" else { return nil }
            let name = net.findChild(named: "name")?.firstAtom ?? ""
            guard !name.isEmpty else { return nil }

            let netClass = net.findChild(named: "class")?.firstAtom ?? ""
            let nodes = net.children.compactMap { node -> ParsedNetNode? in
                guard node.head == "node" else { return nil }
                let ref = node.findChild(named: "ref")?.firstAtom ?? ""
                let pin = node.findChild(named: "pin")?.firstAtom ?? ""
                guard !ref.isEmpty, !pin.isEmpty else { return nil }
                return ParsedNetNode(
                    componentRef: ref,
                    pin: pin,
                    pinFunction: node.findChild(named: "pinfunction")?.firstAtom ?? "",
                    pinType: node.findChild(named: "pintype")?.firstAtom ?? ""
                )
            }

            return ParsedNet(name: name, netClass: netClass, nodes: nodes)
        }
    }
}

// MARK: - S-expression tokenizer / reader

private enum SExprToken {
    case lparen
    case rparen
    case atom(String)
}

private struct SExprTokenizer {
    let text: String

    func tokenize() -> [SExprToken] {
        var tokens: [SExprToken] = []
        var index = text.startIndex

        while index < text.endIndex {
            let char = text[index]
            if char.isWhitespace {
                index = text.index(after: index)
                continue
            }
            switch char {
            case "(":
                tokens.append(.lparen)
                index = text.index(after: index)
            case ")":
                tokens.append(.rparen)
                index = text.index(after: index)
            case "\"":
                index = text.index(after: index)
                var value = ""
                while index < text.endIndex, text[index] != "\"" {
                    value.append(text[index])
                    index = text.index(after: index)
                }
                if index < text.endIndex { index = text.index(after: index) }
                tokens.append(.atom(value))
            default:
                var value = ""
                while index < text.endIndex {
                    let c = text[index]
                    if c.isWhitespace || c == "(" || c == ")" { break }
                    value.append(c)
                    index = text.index(after: index)
                }
                if !value.isEmpty { tokens.append(.atom(value)) }
            }
        }
        return tokens
    }
}

private struct SExprReader {
    let tokens: [SExprToken]
    var position = 0

    mutating func readExpression() -> SExpr? {
        guard position < tokens.count else { return nil }
        switch tokens[position] {
        case .lparen:
            position += 1
            guard position < tokens.count, case .atom(let head) = tokens[position] else { return nil }
            position += 1
            var children: [SExpr] = []
            while position < tokens.count {
                if case .rparen = tokens[position] {
                    position += 1
                    return SExpr(head: head, children: children)
                }
                if let child = readExpression() {
                    children.append(child)
                } else {
                    return nil
                }
            }
            return nil
        case .atom(let value):
            position += 1
            return SExpr(head: value, children: [])
        case .rparen:
            return nil
        }
    }
}

private struct SExpr {
    let head: String
    let children: [SExpr]

    var firstAtom: String? {
        children.first?.head
    }

    func findChild(named name: String) -> SExpr? {
        children.first { $0.head == name }
    }
}
