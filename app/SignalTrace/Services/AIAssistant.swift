import Foundation

struct AIInterpretation: Codable {
    let interpretation: String
    let suggestedNextStep: String
    let confidence: String
    let tags: [String]
}

struct AIAssistant {
    func interpret(
        failureCase: STFailureCase,
        probeLocation: String,
        measurementType: MeasurementType,
        value: String,
        units: String,
        technicianNote: String
    ) async -> AIInterpretation {
        if let apiKey = ProcessInfo.processInfo.environment["OPENAI_API_KEY"], !apiKey.isEmpty {
            return await interpretWithAPI(
                apiKey: apiKey,
                failureCase: failureCase,
                probeLocation: probeLocation,
                measurementType: measurementType,
                value: value,
                units: units,
                technicianNote: technicianNote
            )
        }
        return interpretLocally(
            measurementType: measurementType,
            value: value,
            units: units,
            probeLocation: probeLocation,
            technicianNote: technicianNote
        )
    }

    private func interpretLocally(
        measurementType: MeasurementType,
        value: String,
        units: String,
        probeLocation: String,
        technicianNote: String
    ) -> AIInterpretation {
        let numericValue = Double(value.filter { "0123456789.-".contains($0) })
        var tags: [String] = []
        var interpretation = "Recorded \(measurementType.label) at \(probeLocation): \(value)\(units.isEmpty ? "" : " \(units)")."
        var suggestedNextStep = "Compare against expected values for this circuit block and probe adjacent nodes."
        var confidence = "low"

        if measurementType == .dcVoltage || measurementType == .acVoltage {
            if let v = numericValue {
                if v < 0.5 {
                    tags.append("missing_rail")
                    interpretation = "Voltage at \(probeLocation) is essentially zero (\(value) \(units)). Likely missing supply rail, shorted output, or failed regulator."
                    suggestedNextStep = "Trace upstream power path. Check regulator input/output and bulk capacitors on this rail."
                    confidence = "medium"
                } else if v > 20 {
                    tags.append("overvoltage")
                    interpretation = "Voltage at \(probeLocation) is unusually high (\(value) \(units)). Possible short on a higher rail or measurement on wrong node."
                    suggestedNextStep = "Verify probe placement and check for shorts to higher-voltage domains."
                    confidence = "medium"
                }
            }
        }

        if measurementType == .resistance {
            if value.uppercased() == "OL" || value.uppercased() == "OPEN" {
                tags.append("open_circuit")
                interpretation = "Open circuit detected at \(probeLocation). Trace net continuity and inspect solder joints and connectors."
                suggestedNextStep = "Follow the net toward source and load; check for open fuse, resistor, or connector pin."
                confidence = "medium"
            } else if numericValue == 0 || value == "0" {
                tags.append("short_circuit")
                interpretation = "Near-zero resistance at \(probeLocation) suggests a short circuit."
                suggestedNextStep = "Identify components on this net that could be shorted; inspect capacitors and semiconductors."
                confidence = "medium"
            }
        }

        if measurementType == .continuity {
            if value.lowercased().contains("open") || value == "0" {
                tags.append("open_circuit")
                interpretation = "No continuity at \(probeLocation). Open path detected."
                suggestedNextStep = "Inspect trace, connector, and series components along this path."
                confidence = "medium"
            }
        }

        if measurementType == .heat {
            let heat = value.lowercased()
            if heat.contains("hot") || heat.contains("warm") {
                tags.append("elevated_temperature")
                interpretation = "Elevated temperature at \(probeLocation) (\(value)\(units.isEmpty ? "" : " \(units)")). Component may be dissipating excessive power, often from a downstream short or heavy load."
                suggestedNextStep = "Check output rail voltage and resistance to ground with power off. Inspect decoupling capacitors and loads on the affected rail."
                confidence = "medium"
            } else if heat.contains("cool") || heat.contains("ambient") || heat.contains("normal") {
                tags.append("normal_temperature")
                interpretation = "Normal temperature at \(probeLocation) (\(value)\(units.isEmpty ? "" : " \(units)")). Unlikely fighting a heavy short; consider regulator or upstream drive failure."
                suggestedNextStep = "Verify input and output voltages on the regulator. Check enable signals and feedback network."
                confidence = "low"
            } else if let celsius = numericValue, celsius > 60 {
                tags.append("elevated_temperature")
                interpretation = "Temperature at \(probeLocation) is elevated (\(value) \(units)). May indicate excessive dissipation from a shorted load."
                suggestedNextStep = "Measure rail voltage and resistance to ground on the regulator output net."
                confidence = "medium"
            }
        }

        if measurementType == .curveTrace {
            let signature = value.lowercased()
            if signature.contains("short") || signature.contains("vertical") {
                tags.append("shorted_component")
                interpretation = "Curve trace at \(probeLocation) shows a hard short signature (\(value)). Typical of a shorted capacitor, transistor, or rail short."
                suggestedNextStep = "Measure resistance from the rail to ground with power off. Isolate the regulator output and inspect nearby decoupling capacitors."
                confidence = "medium"
            } else if signature.contains("open") {
                tags.append("open_circuit")
                interpretation = "Curve trace at \(probeLocation) shows an open signature (\(value))."
                suggestedNextStep = "Verify continuity and inspect for open traces, connectors, or failed series components."
                confidence = "medium"
            } else if signature.contains("breakdown") {
                tags.append("semiconductor_breakdown")
                interpretation = "Curve trace at \(probeLocation) shows reverse breakdown conduction (\(value)). Device conducts in reverse above knee voltage."
                suggestedNextStep = "Compare against a known-good junction reference. Check for zener or avalanche behavior vs damage."
                confidence = "medium"
            } else if signature.contains("failed") || signature.contains("degrad") || signature.contains("roll") {
                tags.append("failed_semiconductor")
                interpretation = "Curve trace at \(probeLocation) shows a degraded junction (\(value)) — soft roll-off on the horizontal off-state line."
                suggestedNextStep = "Compare against a good junction reference. Consider replacing the device if roll-off is pronounced."
                confidence = "medium"
            } else if signature.contains("semiconductor") || signature.contains("diode") || signature.contains("junction") {
                tags.append("semiconductor_junction")
                interpretation = "Curve trace at \(probeLocation) shows a junction signature (\(value))."
                suggestedNextStep = "Compare polarity and shape against a known-good reference on the same board."
                confidence = "low"
            }
        }

        if !technicianNote.isEmpty {
            interpretation += " Note: \(technicianNote)"
        }

        return AIInterpretation(
            interpretation: interpretation,
            suggestedNextStep: suggestedNextStep,
            confidence: confidence,
            tags: tags
        )
    }

    private func interpretWithAPI(
        apiKey: String,
        failureCase: STFailureCase,
        probeLocation: String,
        measurementType: MeasurementType,
        value: String,
        units: String,
        technicianNote: String
    ) async -> AIInterpretation {
        // Fallback to local rules if API call fails
        let fallback = interpretLocally(
            measurementType: measurementType,
            value: value,
            units: units,
            probeLocation: probeLocation,
            technicianNote: technicianNote
        )

        let prompt = """
        You are an electronics troubleshooting assistant. Analyze this capture and respond with JSON only:
        {"interpretation":"...","suggestedNextStep":"...","confidence":"low|medium|high","tags":["..."]}

        Failure case:
        - Symptom: \(failureCase.symptom)
        - Suspected mode: \(failureCase.suspectedMode)
        - Operating condition: \(failureCase.operatingCondition)

        Capture:
        - Probe location: \(probeLocation)
        - Type: \(measurementType.label)
        - Value: \(value) \(units)
        - Note: \(technicianNote)
        """

        guard let url = URL(string: "https://api.openai.com/v1/chat/completions") else {
            return fallback
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body: [String: Any] = [
            "model": "gpt-4o-mini",
            "messages": [
                ["role": "user", "content": prompt]
            ],
            "response_format": ["type": "json_object"]
        ]

        guard let httpBody = try? JSONSerialization.data(withJSONObject: body) else {
            return fallback
        }
        request.httpBody = httpBody

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
                return fallback
            }
            if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
               let choices = json["choices"] as? [[String: Any]],
               let message = choices.first?["message"] as? [String: Any],
               let content = message["content"] as? String,
               let contentData = content.data(using: .utf8),
               let result = try? JSONDecoder().decode(AIInterpretation.self, from: contentData) {
                return result
            }
        } catch {
            return fallback
        }

        return fallback
    }
}
