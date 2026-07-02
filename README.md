# SignalTrace

AI-assisted electronic troubleshooting and repair knowledge capture platform.

**Signal Trace: Capturing the path to the repair.**

## Overview

Signal Trace is a macOS application that helps technicians diagnose and repair electronic control boards by recording the full diagnostic journey—measurements, anomalies, reasoning, and outcomes—rather than just the final fix.

## Repository layout

| Path | Purpose |
|------|---------|
| [`app/`](app/) | macOS SwiftUI application |
| [`data/`](data/) | Schemas and seed data |
| [`simulator/`](simulator/) | Virtual circuits and fault injection |
| [`hardware/`](hardware/) | Pointer to standalone instrument repo (see below) |
| [`docs/`](docs/) | Vision, design spec, ADRs |

See [ADR-0001](docs/decisions/ADR-0001-project-structure.md) for architecture decisions.

### Signal Trace Instrument (separate repo)

Hardware, firmware, and the canonical wire protocol live in [`../signaltrace-instrument/`](../signaltrace-instrument/). This app repo consumes `protocol/v1` and the requirements docs — no shared source code.

## Documentation

- [Vision Statement](docs/Vision%20Statement.md)
- [Product Concept](docs/Product%20Concept.md)
- [Design Specification](docs/Design%20Specification.md)
- [One-Button Knowledge Capture](docs/One%20Button%20Knowledge%20Capture.md)
- [Espresso Controller Reference Board](docs/Espresso%20Controller%20Reference%20Board.md)
- [Signal Trace Instrument](docs/Signal%20Trace%20Instrument.md)

## Getting started

### Requirements

- macOS 14 (Sonoma) or later
- Xcode 15+

### Build

```bash
open app/SignalTrace.xcodeproj
```

Build and run the **SignalTrace** scheme.

### AI assist (optional)

Create `.env.local` in the project root (gitignored):

```text
OPENAI_API_KEY=your-key-here
```

When no API key is configured, the app uses a local rule-based assistant for capture interpretation.

### Simulator (Milestone 3)

Fault profiles live in `simulator/faults/`. The circuit graph is exported to `simulator/circuits/open-control-board.circuit.json` on netlist import.

Re-export manually:

```bash
swiftc -o /tmp/export-circuit \
  app/SignalTrace/Models/NetDomain.swift \
  app/SignalTrace/Services/Import/KiCadNetlistParser.swift \
  app/SignalTrace/Services/Import/PowerDomainClassifier.swift \
  app/SignalTrace/Services/Simulator/CircuitModels.swift \
  app/SignalTrace/Services/Simulator/SimulatorPaths.swift \
  app/SignalTrace/Services/Simulator/CircuitExporter.swift \
  tools/ExportCircuitMain.swift && /tmp/export-circuit
```

Set `SIGNALTRACE_ROOT` if the repo is not at the default path.

## Milestones

1. **Application shell** — Projects, failure cases, manual measurements, capture timeline
2. **Board representation** — Components, nets, KiCad import
3. **Simulation engine** — Fault injection, expected measurements
4. **Guided diagnostics** — Probe recommendations, signal tracing
5. **Integrated hardware** — Signal Trace Instrument connectivity
