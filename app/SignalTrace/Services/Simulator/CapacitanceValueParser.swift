import Foundation

enum CapacitanceValueParser {
    static let presets: [(label: String, microFarads: Double)] = [
        ("100 nF", 0.1),
        ("1 µF", 1),
        ("10 µF", 10),
        ("22 µF", 22),
        ("100 µF", 100),
        ("220 µF", 220),
        ("470 µF", 470),
    ]

    static func parse(_ value: String) -> Double? {
        let normalized = value
            .lowercased()
            .replacingOccurrences(of: "µ", with: "u")
            .replacingOccurrences(of: "μ", with: "u")
            .replacingOccurrences(of: ",", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        let pattern = #"([0-9]*\.?[0-9]+)\s*(pf|nf|uf|mf|f)?"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(
                in: normalized,
                range: NSRange(normalized.startIndex..., in: normalized)
              ),
              let numberRange = Range(match.range(at: 1), in: normalized),
              let number = Double(normalized[numberRange]) else {
            return nil
        }

        let unit: String
        if match.range(at: 2).location != NSNotFound,
           let unitRange = Range(match.range(at: 2), in: normalized) {
            unit = String(normalized[unitRange])
        } else {
            unit = "f"
        }

        switch unit {
        case "pf": return number / 1_000_000
        case "nf": return number / 1_000
        case "uf": return number
        case "mf": return number * 1_000
        case "f": return number * 1_000_000
        default: return nil
        }
    }

    static func format(microFarads: Double) -> String {
        if microFarads < 1 {
            return String(format: "%.0f nF", microFarads * 1_000)
        }
        if microFarads >= 1_000 {
            return String(format: "%.2f mF", microFarads / 1_000)
        }
        if microFarads >= 10 {
            return String(format: "%.0f µF", microFarads)
        }
        return String(format: "%.1f µF", microFarads)
    }
}
