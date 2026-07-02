import Foundation

struct CurveTraceGenerator {
    private let sampleCount = 120

    func generateCurves(
        for fault: FaultDefinition,
        circuit: CircuitDefinition,
        currentRange: CurveCurrentRange = .medium
    ) -> [CurveTraceEffect] {
        var curves: [CurveTraceEffect] = []

        for spec in fault.curveEffects ?? [] {
            if let curve = curve(from: spec, circuit: circuit, currentRange: currentRange) {
                curves.append(curve)
            }
        }

        for modification in fault.modifications {
            guard !curves.contains(where: { $0.componentRef == modification.componentRef }) else { continue }
            if let curve = curve(from: modification, circuit: circuit, currentRange: currentRange) {
                curves.append(curve)
            }
        }

        return curves
    }

    func regenerate(
        _ curve: CurveTraceEffect,
        shape: CurveShapeParameters,
        currentRange: CurveCurrentRange
    ) -> CurveTraceEffect {
        let points = points(for: curve.signature, currentRange: currentRange, shape: shape)
        let description = updatedDescription(for: curve, shape: shape)
        return CurveTraceEffect(
            id: curve.id,
            probeLocation: curve.probeLocation,
            componentRef: curve.componentRef,
            net: curve.net,
            signature: curve.signature,
            conditions: curve.conditions,
            shape: shape,
            points: points,
            description: description
        )
    }

    func curve(
        from spec: CurveTraceEffectSpec,
        circuit: CircuitDefinition,
        currentRange: CurveCurrentRange = .medium
    ) -> CurveTraceEffect? {
        guard let signature = CurveSignature(rawValue: spec.signature) else { return nil }
        let range = CurveCurrentRange(rawValue: spec.currentRange ?? "") ?? currentRange
        let component = spec.componentRef.flatMap { ref in
            circuit.components.first(where: { $0.ref == ref })
        }
        let shape = shapeParameters(from: spec, component: component, signature: signature)
        let conditions = testConditions(for: range)
        let points = points(for: signature, currentRange: range, shape: shape)
        let description = spec.description ?? defaultDescription(
            for: signature,
            componentRef: spec.componentRef,
            shape: shape
        )

        return CurveTraceEffect(
            id: "\(spec.componentRef ?? spec.probeLocation)-\(signature.rawValue)",
            probeLocation: spec.probeLocation,
            componentRef: spec.componentRef,
            net: spec.net,
            signature: signature,
            conditions: conditions,
            shape: shape,
            points: points,
            description: description
        )
    }

    func curve(
        from modification: FaultModification,
        circuit: CircuitDefinition,
        currentRange: CurveCurrentRange
    ) -> CurveTraceEffect? {
        let component = circuit.components.first(where: { $0.ref == modification.componentRef })
        let signature = signature(for: modification, component: component)
        let net = modification.effect?.net
        let probeLocation = probeLocation(for: modification, component: component, net: net)
        let shape = shapeParameters(from: component, signature: signature)
        let conditions = testConditions(for: currentRange)
        let points = points(for: signature, currentRange: currentRange, shape: shape)

        return CurveTraceEffect(
            id: "\(modification.componentRef)-\(signature.rawValue)",
            probeLocation: probeLocation,
            componentRef: modification.componentRef,
            net: net,
            signature: signature,
            conditions: conditions,
            shape: shape,
            points: points,
            description: defaultDescription(
                for: signature,
                componentRef: modification.componentRef,
                shape: shape
            )
        )
    }

    func points(
        for signature: CurveSignature,
        currentRange: CurveCurrentRange,
        shape: CurveShapeParameters = .default
    ) -> [CurveTracePoint] {
        return (0..<sampleCount).map { index in
            let t = (Double(index) / Double(sampleCount)) * 2 * .pi
            let (voltage, current) = physicalVI(
                for: signature,
                t: t,
                currentRange: currentRange,
                shape: shape
            )
            return CurveTracePoint(voltage: voltage, current: current)
        }
    }

    // MARK: - Physical V-I model (@ 6.2 Vrms, 60 Hz)
    //
    // Coordinate convention matches Elliott Sound Products Project 119 / Huntron-style displays:
    //   V horizontal (+ right), I vertical (+ up on screen = positive current in data)
    //   Diode forward conduction plots DOWN  → negative current at Vf
    //   Reverse breakdown plots UP           → positive current at −Vbr

    private func testConditions(for range: CurveCurrentRange) -> CurveTestConditions {
        CurveTestConditions(
            frequencyHz: CurveTracerProbe.frequencyHz,
            currentRange: range,
            powerState: "power off",
            probeVoltageRMS: CurveTracerProbe.voltageRMS
        )
    }

    private func physicalVI(
        for signature: CurveSignature,
        t: Double,
        currentRange: CurveCurrentRange,
        shape: CurveShapeParameters
    ) -> (Double, Double) {
        let vPeak = CurveTracerProbe.voltagePeak * shape.voltageScale
        let iLimit = CurveTracerProbe.currentLimitMilliAmps(for: currentRange) * shape.currentScale
        let s = sin(t)
        let vCmd = vPeak * s

        switch signature {
        case .open:
            return (vCmd, 0.008)

        case .hardShort:
            return (0.015 * sin(2 * t), iLimit * s)

        case .inCircuitRailShort:
            return (
                0.04 * vPeak * s + 0.015 * vPeak * sin(3 * t),
                iLimit * s
            )

        case .resistor:
            let resistance = max(shape.resistanceOhms, 1.0)
            let current = CurveTracerProbe.clipCurrent((vCmd / resistance) * 1000, limit: iLimit)
            return (vCmd, current)

        case .capacitor:
            let capacitance = max(shape.capacitanceMicroFarads, 0.000_001) * 1e-6
            let current = CurveTracerProbe.clipCurrent(
                CurveTracerProbe.omega * capacitance * vPeak * cos(t) * 1000,
                limit: iLimit
            )
            return (vCmd, current)

        case .leakyCapacitor:
            let capacitance = max(shape.capacitanceMicroFarads, 0.000_001) * 1e-6
            let capacitive = CurveTracerProbe.omega * capacitance * vPeak * cos(t) * 1000
            let leakage = iLimit * 0.12
            let current = CurveTracerProbe.clipCurrent(capacitive + leakage, limit: iLimit)
            return (vCmd, current)

        case .diode:
            return goodSemiconductor(vCmd: vCmd, s: s, iLimit: iLimit, shape: shape)

        case .semiconductorBreakdown:
            return breakdownSemiconductor(vCmd: vCmd, s: s, iLimit: iLimit, shape: shape)

        case .semiconductorFailed:
            return degradedSemiconductor(vCmd: vCmd, s: s, iLimit: iLimit, shape: shape)
        }
    }

    /// Diode — sharp L: horizontal off-state, vertical down at Vf (ESP Project 119).
    private func goodSemiconductor(
        vCmd: Double,
        s: Double,
        iLimit: Double,
        shape: CurveShapeParameters
    ) -> (Double, Double) {
        let vf = shape.forwardVoltage
        let leakage = 0.008

        if vCmd < 0 {
            return (vCmd, leakage)
        }
        if vCmd >= vf {
            return (vf, -iLimit * abs(s))
        }
        return (vCmd, leakage)
    }

    /// Zener / base-emitter — Z pattern: reverse vertical up at −Vbr, forward vertical down at +Vf.
    private func breakdownSemiconductor(
        vCmd: Double,
        s: Double,
        iLimit: Double,
        shape: CurveShapeParameters
    ) -> (Double, Double) {
        let vf = shape.forwardVoltage
        let vbr = max(shape.breakdownVoltage, 0.5)
        let leakage = 0.008

        if vCmd <= -vbr {
            return (-vbr, iLimit * abs(s))
        }
        if vCmd < 0 {
            return (vCmd, leakage)
        }
        if vCmd >= vf {
            return (vf, -iLimit * abs(s))
        }
        return (vCmd, leakage)
    }

    /// Degraded base-emitter — rounded Z: Shockley soft knees on both horizontal legs.
    private func degradedSemiconductor(
        vCmd: Double,
        s: Double,
        iLimit: Double,
        shape: CurveShapeParameters
    ) -> (Double, Double) {
        let vf = shape.forwardVoltage
        let vbr = shape.breakdownVoltage > 0 ? shape.breakdownVoltage : 6.5
        let n = 1.0 + effectiveRollOff(shape: shape) * 3.5
        let vt = CurveTracerProbe.thermalVoltage
        let iSat = iLimit * 0.000_35
        let leakage = 0.008

        if vCmd >= 0 {
            let forward = iSat * (exp(vCmd / (n * vt)) - 1) * 1000
            if forward >= iLimit * 0.90 {
                return (vf, -iLimit * abs(s))
            }
            return (vCmd, -max(leakage, forward))
        }

        let reverseMag = -vCmd
        let reverse = iSat * (exp(reverseMag / (n * vt)) - 1) * 1000
        if reverseMag >= vbr && reverse >= iLimit * 0.90 {
            return (-vbr, iLimit * abs(s))
        }
        return (vCmd, max(leakage, reverse))
    }

    private func effectiveRollOff(shape: CurveShapeParameters) -> Double {
        max(shape.rollOff, 0.55)
    }

    private func shapeParameters(
        from spec: CurveTraceEffectSpec,
        component: CircuitComponent?,
        signature: CurveSignature
    ) -> CurveShapeParameters {
        var shape = shapeParameters(from: component, signature: signature)
        if let capacitanceUF = spec.capacitanceUF {
            shape.capacitanceMicroFarads = capacitanceUF
        }
        if let voltageScale = spec.voltageScale {
            shape.voltageScale = voltageScale
        }
        if let currentScale = spec.currentScale {
            shape.currentScale = currentScale
        }
        if let breakdownVoltage = spec.breakdownVoltage {
            shape.breakdownVoltage = breakdownVoltage
        }
        if let rollOff = spec.rollOff {
            shape.rollOff = rollOff
        }
        return shape
    }

    private func shapeParameters(
        from component: CircuitComponent?,
        signature: CurveSignature
    ) -> CurveShapeParameters {
        var shape = CurveShapeParameters.default

        if let component,
           let parsed = CapacitanceValueParser.parse(component.value) {
            shape.capacitanceMicroFarads = parsed
        }

        switch signature {
        case .semiconductorBreakdown:
            if shape.breakdownVoltage <= 0 {
                shape.breakdownVoltage = 5.1
            }
        case .semiconductorFailed:
            if shape.breakdownVoltage <= 0 {
                shape.breakdownVoltage = 6.5
            }
            if shape.rollOff <= 0 {
                shape.rollOff = 0.72
            }
        case .resistor:
            if shape.resistanceOhms <= 0 {
                shape.resistanceOhms = 1_000
            }
        default:
            break
        }

        return shape
    }

    private func signature(
        for modification: FaultModification,
        component: CircuitComponent?
    ) -> CurveSignature {
        switch modification.fault {
        case "short":
            if component?.type == "capacitor" {
                return modification.effect?.net != nil ? .inCircuitRailShort : .hardShort
            }
            return .hardShort
        case "open":
            return .open
        default:
            if component?.type == "capacitor" { return .capacitor }
            if component?.type == "resistor" { return .resistor }
            if component?.type == "diode" { return .diode }
            return .resistor
        }
    }

    private func probeLocation(
        for modification: FaultModification,
        component: CircuitComponent?,
        net: String?
    ) -> String {
        if let net, !net.isEmpty {
            return "\(modification.componentRef) (\(net))"
        }
        return modification.componentRef
    }

    private func updatedDescription(for curve: CurveTraceEffect, shape: CurveShapeParameters) -> String {
        switch curve.signature {
        case .capacitor, .leakyCapacitor, .diode, .semiconductorBreakdown, .semiconductorFailed:
            return defaultDescription(
                for: curve.signature,
                componentRef: curve.componentRef,
                shape: shape
            )
        default:
            return curve.description
        }
    }

    private func defaultDescription(
        for signature: CurveSignature,
        componentRef: String?,
        shape: CurveShapeParameters
    ) -> String {
        let ref = componentRef ?? "component"
        let probe = String(format: "%.1f Vrms", CurveTracerProbe.voltageRMS)
        switch signature {
        case .hardShort:
            return "Hard short at \(ref) — vertical trace (\(probe), 60 Hz)"
        case .inCircuitRailShort:
            return "In-circuit rail short at \(ref) — vertical with slight voltage spread"
        case .open:
            return "Open at \(ref) — horizontal near zero current (\(probe))"
        case .capacitor:
            return "Capacitor \(shape.formattedCapacitance) at \(ref) — ellipse @ 60 Hz (\(probe))"
        case .resistor:
            return "Resistor \(Int(shape.resistanceOhms)) Ω at \(ref) — diagonal (\(probe))"
        case .diode:
            return "Diode at \(ref) — sharp L, forward knee Vf≈\(String(format: "%.2f", shape.forwardVoltage)) V"
        case .semiconductorBreakdown:
            return "Zener/BE at \(ref) — Z pattern, Vbr≈\(String(format: "%.1f", shape.breakdownVoltage)) V"
        case .semiconductorFailed:
            return "Degraded BE at \(ref) — rounded Z, soft knees both sides"
        case .leakyCapacitor:
            return "Leaky cap \(shape.formattedCapacitance) at \(ref) — distorted ellipse + leakage"
        }
    }
}
