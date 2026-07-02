import Foundation

struct PowerDomainClassifier {
    func classify(net: ParsedNet, components: [ParsedComponent]) -> NetDomain {
        let upperName = net.name.uppercased()

        if upperName.contains("GND") || upperName == "AGND" || upperName == "DGND" {
            return .ground
        }

        if net.netClass == "LV_PWR_DIST" {
            return .power
        }

        if net.name.hasPrefix("+") {
            return .power
        }

        let powerKeywords = ["VCC", "VDD", "VBUS", "VIN", "3V3", "5V", "12V", "24V"]
        if powerKeywords.contains(where: { upperName.contains($0) }) {
            return .power
        }

        let regulatorParts: Set<String> = ["REG", "LDO", "BUCK", "BOOST", "AMS1117", "AP2112", "TPS", "LM"]
        let connectedParts = Set(net.nodes.map(\.componentRef))
        let componentByRef = Dictionary(uniqueKeysWithValues: components.map { ($0.referenceDesignator, $0) })

        for ref in connectedParts {
            guard let component = componentByRef[ref] else { continue }
            let haystack = "\(component.partType) \(component.value) \(component.libName)".uppercased()
            if regulatorParts.contains(where: { haystack.contains($0) }) {
                if net.nodes.contains(where: { $0.componentRef == ref && ($0.pinType == "power_out" || $0.pinFunction.uppercased().contains("OUT")) }) {
                    return .power
                }
            }
        }

        return .signal
    }
}
