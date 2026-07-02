# Signal Trace - Espresso Controller Reference Board

## Why Chosen

- Complete KiCad project
- PCB available
- Firmware available
- Extensive documentation
- Multiple power domains
- Sensors and outputs
- Real appliance architecture

## Signal Trace Goals

- Parse schematic automatically
- Build connectivity graph
- Identify power domains
- Identify test points
- Define failure library
- Create guided diagnostics

## First Fault Scenarios

1. Shorted capacitor on 3V3
2. Open regulator feedback resistor
3. Failed sensor pull-up
4. Shorted output transistor
5. Intermittent connector

## Long-Term Goal

Create a board-agnostic troubleshooting engine that reasons from measurements rather than proprietary schematics.

---

## KiCad Import Approach

### Repository location

The netlist file is `open-control-board.net` (exported from `open-control-board.kicad_sch`).

```text
ESPRESSO_CONTROLLER_PATH=/Users/johnsomerville/Hardware Projects/all-purpose-espresso-controller
```

Future option: git submodule at `external/espresso-controller/`.

### Import pipeline (Milestone 2)

```mermaid
flowchart LR
    KiCad[KiCad Project] --> Netlist[.net netlist export]
    Netlist --> Parser[KiCadNetlistParser]
    Parser --> Graph[Connectivity Graph]
    Graph --> Domains[Power Domain Classifier]
    Graph --> Circuit[circuit.json]
    Circuit --> Sim[simulator/circuits/]
    Circuit --> App[Board Model in App]
```

### Step 1 — Netlist export

From KiCad, export schematic netlist (`.net` format). The parser reads:

- Component reference designators and values
- Net names and pin connections
- Footprint metadata (optional)

KiCad 8+ IPC-2581 export is a future enhancement; netlist is sufficient for Milestone 2.

### Step 2 — Parse and build graph

`KiCadNetlistParser` (in `app/SignalTrace/Services/Import/`) produces:

```text
ParsedBoard
├── components[]  (ref, value, footprint, pins[])
├── nets[]        (name, connectedPins[])
└── metadata      (source path, import date)
```

### Step 3 — Power domain classification

Rule-based analysis:

- Nets connected to regulator outputs (AMS1117, LM7805, etc.) → power domains
- Nets named `VCC`, `3V3`, `5V`, `12V`, `GND` → classified by convention
- Input vs output rails identified by regulator pin mapping

Output: annotated nets with `domain: power | signal | ground`.

### Step 4 — Test point identification

- Explicit TP* reference designators from schematic
- Regulator input/output pins as implicit measurement points
- Connector pins on power and signal nets

### Step 5 — Failure library seed

Each of the five first fault scenarios becomes a `simulator/faults/*.fault.json` profile referencing `simulator/circuits/espresso-controller.circuit.json`. See [Design Specification Section 8](Design%20Specification.md#8-simulation-requirements).

### Validation checklist

- [ ] Netlist parses without errors
- [ ] All power domains identified
- [ ] Test points mapped to nets
- [ ] Five fault scenarios produce expected observable effects
- [ ] Guided diagnostic flow completes against injected faults

## Related documents

- [[Design Specification]]
- [[Product Concept]]
- [[decisions/ADR-0001-project-structure]]
