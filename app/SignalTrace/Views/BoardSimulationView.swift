import SwiftUI
import SwiftData

struct BoardSimulationView: View {
    let board: STBoard?
    let failureCase: STFailureCase?

    @Environment(\.modelContext) private var modelContext
    @State private var faults: [FaultDefinition] = []
    @State private var selectedFaultID: String = ""
    @State private var currentRange: CurveCurrentRange = .medium
    @State private var curveShapes: [String: CurveShapeParameters] = [:]
    @State private var simulation: SimulationResult?
    @State private var comparisons: [MeasurementComparison] = []
    @State private var loadError: String?
    @State private var captureMessage: String?

    private let faultLoader = FaultLoader()
    private let circuitLoader = CircuitLoader()
    private let engine = SimulatorEngine()
    private let captureService = CaptureService()
    private let curveGenerator = CurveTraceGenerator()

    private var circuitID: String {
        guard let board else { return "open-control-board" }
        if board.name.lowercased().contains("open-control-board") {
            return "open-control-board"
        }
        return board.name.lowercased().replacingOccurrences(of: " ", with: "-")
    }

    private var referenceCurve: CurveTraceEffect? {
        displayCurves.first { $0.signature == .capacitor }
    }

    private var displayCurves: [CurveTraceEffect] {
        guard let simulation else { return [] }
        return simulation.curveTraces.map { curve in
            let shape = curveShapes[curve.id] ?? curve.shape
            if shape == curve.shape, curve.conditions.currentRange == currentRange {
                return curve
            }
            return curveGenerator.regenerate(curve, shape: shape, currentRange: currentRange)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if board == nil {
                ContentUnavailableView(
                    "No Board Imported",
                    systemImage: "square.and.arrow.down",
                    description: Text("Import a KiCad netlist to enable fault simulation.")
                )
            } else {
                simulationHeader
                Divider()
                if let loadError {
                    ContentUnavailableView(
                        "Simulation Unavailable",
                        systemImage: "exclamationmark.triangle",
                        description: Text(loadError)
                    )
                } else {
                    simulationContent
                }
            }
        }
        .onAppear { loadSimulationData() }
        .onChange(of: selectedFaultID) { _, _ in
            curveShapes = [:]
            runSimulation()
        }
        .onChange(of: currentRange) { _, _ in runSimulation() }
    }

    private var simulationHeader: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Fault Simulation")
                .font(.headline)

            if faults.isEmpty {
                Text("No fault profiles found in simulator/faults/")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                Picker("Fault scenario", selection: $selectedFaultID) {
                    ForEach(faults) { fault in
                        Text(fault.name).tag(fault.id)
                    }
                }
            }

            Picker("Curve tracer range", selection: $currentRange) {
                ForEach(CurveCurrentRange.allCases) { range in
                    Text(range.label).tag(range)
                }
            }

            Text("Higher current range tilts traces toward vertical (short); lower range toward horizontal (open).")
                .font(.caption2)
                .foregroundStyle(.tertiary)

            if let simulation {
                Text(simulation.fault.diagnosticHints.first ?? "")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if failureCase == nil {
                Text("Open a failure case to capture simulated curve traces to the timeline.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if let captureMessage {
                Text(captureMessage)
                    .font(.caption)
                    .foregroundStyle(.green)
            }
        }
        .padding()
        .background(Color(nsColor: .controlBackgroundColor))
    }

    @ViewBuilder
    private var simulationContent: some View {
        if let simulation {
            List {
                if !displayCurves.isEmpty {
                    Section("Simulated Curve Traces (60 Hz)") {
                        ForEach(displayCurves) { curve in
                            SimulatedCurveTraceRow(
                                curve: curve,
                                referenceCurve: referenceCurve,
                                canCapture: failureCase != nil,
                                onShapeChange: { newShape in
                                    curveShapes[curve.id] = newShape
                                },
                                onCapture: { isUnusual in
                                    Task { await captureCurve(curve, isUnusual: isUnusual) }
                                }
                            )
                        }
                    }
                }

                Section("Expected Net States") {
                    ForEach(changedNetStates(simulation)) { state in
                        HStack {
                            Text(state.netName)
                            Spacer()
                            if let nominal = state.nominalVoltage {
                                Text(String(format: "%.1f", nominal))
                                    .foregroundStyle(.secondary)
                                Image(systemName: "arrow.right")
                                    .foregroundStyle(.tertiary)
                            }
                            Text(String(format: "%.2f V", state.simulatedVoltage))
                                .fontWeight(.semibold)
                                .foregroundStyle(.orange)
                        }
                        .font(.callout)
                    }
                }

                Section("Expected Measurements") {
                    ForEach(simulation.expectedMeasurements, id: \.measurementPoint) { effect in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(effect.probeLocation ?? effect.measurementPoint)
                                .font(.headline)
                            if let net = effect.net {
                                Text("Net: \(net)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Text("Expected: \(String(format: "%.2f", effect.expected.value)) \(effect.expected.units)")
                                .font(.callout)
                        }
                        .padding(.vertical, 2)
                    }
                }

                if let failureCase {
                    Section("Measurement Comparison") {
                        if comparisons.isEmpty {
                            Text("Add measurements to this failure case to compare against the simulated fault.")
                                .foregroundStyle(.secondary)
                        } else {
                            ForEach(comparisons) { comparison in
                                MeasurementComparisonRow(comparison: comparison)
                            }
                        }
                    }
                }

                if !simulation.fault.diagnosticHints.isEmpty {
                    Section("Diagnostic Hints") {
                        ForEach(simulation.fault.diagnosticHints, id: \.self) { hint in
                            Text(hint)
                                .font(.callout)
                        }
                    }
                }
            }
        } else {
            ContentUnavailableView(
                "Select a Fault",
                systemImage: "waveform.path.ecg.rectangle",
                description: Text("Choose a fault scenario to generate expected measurements and curve traces.")
            )
        }
    }

    private func changedNetStates(_ simulation: SimulationResult) -> [SimulatedNetState] {
        simulation.netStates.filter { state in
            guard let nominal = state.nominalVoltage else { return state.domain == .power }
            return abs(state.simulatedVoltage - nominal) > 0.01
        }
    }

    private func loadSimulationData() {
        faults = faultLoader.loadAllFaults().filter { $0.circuitRef == circuitID }
        if selectedFaultID.isEmpty {
            selectedFaultID = faults.first?.id ?? ""
        }
        runSimulation()
    }

    private func runSimulation() {
        guard !selectedFaultID.isEmpty else { return }
        guard let circuit = circuitLoader.loadCircuit(id: circuitID) else {
            loadError = "Circuit file not found: simulator/circuits/\(circuitID).circuit.json\nUse Export Circuit or re-import the netlist."
            return
        }
        guard let fault = faults.first(where: { $0.id == selectedFaultID }) else { return }

        loadError = nil
        let result = engine.simulate(circuit: circuit, fault: fault, currentRange: currentRange)
        simulation = result
        seedCurveShapes(from: result.curveTraces)
        if let failureCase {
            comparisons = engine.compareMeasurements(failureCase.measurements, simulation: result, circuit: circuit)
        } else {
            comparisons = []
        }
    }

    private func seedCurveShapes(from curves: [CurveTraceEffect]) {
        for curve in curves {
            if curveShapes[curve.id] == nil {
                curveShapes[curve.id] = curve.shape
            }
        }
    }

    private func captureCurve(_ curve: CurveTraceEffect, isUnusual: Bool) async {
        guard let failureCase else { return }
        let shape = curveShapes[curve.id] ?? curve.shape
        let captureCurve = curveGenerator.regenerate(curve, shape: shape, currentRange: currentRange)
        _ = await captureService.captureSimulatedCurveTrace(
            failureCase: failureCase,
            curve: captureCurve,
            isUnusual: isUnusual,
            context: modelContext
        )
        captureMessage = "Captured \(curve.probeLocation) to timeline"
        runSimulation()
    }
}

struct SimulatedCurveTraceRow: View {
    let curve: CurveTraceEffect
    let referenceCurve: CurveTraceEffect?
    let canCapture: Bool
    let onShapeChange: (CurveShapeParameters) -> Void
    let onCapture: (Bool) -> Void

    @State private var selectedPresetIndex: Int = -1
    @State private var customCapacitanceText = ""

    private var isCapacitive: Bool {
        curve.signature == .capacitor || curve.signature == .leakyCapacitor
    }

    private var isSemiconductor: Bool {
        curve.signature.isSemiconductor
    }

    private var showReferenceOverlay: Bool {
        curve.signature != .capacitor && referenceCurve != nil
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(curve.probeLocation)
                        .font(.headline)
                    Text(curve.description)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text(curve.signatureLabel)
                    .font(.caption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.orange.opacity(0.15))
                    .clipShape(Capsule())
            }

            if isCapacitive {
                capacitanceControls
            }

            if isSemiconductor {
                semiconductorControls
            }

            CurveTracePlotView(
                points: curve.points,
                referencePoints: showReferenceOverlay ? referenceCurve?.points : nil,
                currentRange: curve.conditions.currentRange,
                lineColor: curve.signature == .capacitor ? .cyan : .green,
                referenceColor: .cyan.opacity(0.45)
            )
            .frame(height: 180)

            if canCapture {
                HStack {
                    Button("Capture") {
                        onCapture(false)
                    }
                    Button("Capture as Unusual") {
                        onCapture(true)
                    }
                }
            }
        }
        .padding(.vertical, 6)
        .onAppear {
            syncPresetSelection()
        }
        .onChange(of: curve.shape.capacitanceMicroFarads) { _, _ in
            syncPresetSelection()
        }
    }

    private var capacitanceControls: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Capacitor shape")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Picker("Capacitance preset", selection: $selectedPresetIndex) {
                Text("Custom").tag(-1)
                ForEach(Array(CapacitanceValueParser.presets.enumerated()), id: \.offset) { index, preset in
                    Text(preset.label).tag(index)
                }
            }
            .onChange(of: selectedPresetIndex) { _, newIndex in
                guard newIndex >= 0 else { return }
                let preset = CapacitanceValueParser.presets[newIndex]
                applyCapacitance(preset.microFarads)
                customCapacitanceText = String(format: "%.3g", preset.microFarads)
            }

            HStack {
                TextField("Capacitance (µF)", text: $customCapacitanceText)
                    .frame(width: 120)
                    .onSubmit { applyCustomCapacitance() }
                Button("Apply") {
                    applyCustomCapacitance()
                }
            }

            HStack {
                LabeledContent("V scale") {
                    Slider(
                        value: binding(\.voltageScale),
                        in: 0.2...2.0
                    )
                    .frame(maxWidth: 180)
                }
                LabeledContent("I scale") {
                    Slider(
                        value: binding(\.currentScale),
                        in: 0.2...2.0
                    )
                    .frame(maxWidth: 180)
                }
            }
            .font(.caption)
        }
    }

    private var semiconductorControls: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Semiconductor shape")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            if curve.signature == .semiconductorBreakdown {
                LabeledContent("Breakdown (V)") {
                    Slider(
                        value: binding(\.breakdownVoltage),
                        in: 0.1...1.0
                    )
                    .frame(maxWidth: 180)
                }
                .font(.caption)
            }

            if curve.signature == .semiconductorFailed {
                LabeledContent("Roll-off") {
                    Slider(
                        value: binding(\.rollOff),
                        in: 0.2...1.0
                    )
                    .frame(maxWidth: 180)
                }
                .font(.caption)
            }

            HStack {
                LabeledContent("V scale") {
                    Slider(
                        value: binding(\.voltageScale),
                        in: 0.2...2.0
                    )
                    .frame(maxWidth: 180)
                }
                LabeledContent("I scale") {
                    Slider(
                        value: binding(\.currentScale),
                        in: 0.2...2.0
                    )
                    .frame(maxWidth: 180)
                }
            }
            .font(.caption)
        }
    }

    private func binding(_ keyPath: WritableKeyPath<CurveShapeParameters, Double>) -> Binding<Double> {
        Binding(
            get: { curve.shape[keyPath: keyPath] },
            set: { newValue in
                var shape = curve.shape
                shape[keyPath: keyPath] = newValue
                onShapeChange(shape)
            }
        )
    }

    private func applyCustomCapacitance() {
        guard let value = Double(customCapacitanceText), value > 0 else { return }
        applyCapacitance(value)
        selectedPresetIndex = -1
    }

    private func applyCapacitance(_ microFarads: Double) {
        var shape = curve.shape
        shape.capacitanceMicroFarads = microFarads
        onShapeChange(shape)
    }

    private func syncPresetSelection() {
        customCapacitanceText = String(format: "%.3g", curve.shape.capacitanceMicroFarads)
        selectedPresetIndex = CapacitanceValueParser.presets.firstIndex {
            abs($0.microFarads - curve.shape.capacitanceMicroFarads) < 0.001
        } ?? -1
    }
}

struct MeasurementComparisonRow: View {
    let comparison: MeasurementComparison

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(comparison.measurement.probeLocation.isEmpty
                     ? comparison.measurement.type.label
                     : comparison.measurement.probeLocation)
                    .font(.headline)
                Spacer()
                if let matches = comparison.matches {
                    Image(systemName: matches ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .foregroundStyle(matches ? .green : .orange)
                }
            }

            HStack {
                Text("Measured: \(comparison.measurement.displayValue)")
                if let expected = comparison.simulatedVoltage {
                    Text("Expected: \(String(format: "%.2f", expected)) \(comparison.expected?.expected.units ?? "V")")
                        .foregroundStyle(.secondary)
                }
            }
            .font(.callout)

            if let curve = comparison.simulatedCurve,
               let captured = CurveTraceStore.load(path: comparison.measurement.curveTraceRef) {
                CurveTracePlotView(
                    points: captured.points,
                    referencePoints: curve.points,
                    currentRange: captured.conditions.currentRange,
                    referenceColor: .cyan.opacity(0.5)
                )
                    .frame(height: 120)
            }

            Text(comparison.note)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }
}
