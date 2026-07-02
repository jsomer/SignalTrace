# ADR-0001: Project Structure and Phased Delivery

**Date:** June 30, 2026  
**Status:** Accepted

## Context

Signal Trace is a macOS-first platform for capturing electronic troubleshooting knowledge. The system spans application software, data schemas, circuit simulation, and (eventually) custom bench hardware. We need a repository layout that separates concerns while supporting phased delivery from manual measurement entry through integrated instrumentation.

## Decision

Organize the repository into four implementation layers plus documentation:

```text
SignalTrace/
├── app/                    # macOS Xcode project (SwiftUI + SwiftData)
├── data/                   # Schemas, seed data, exported knowledge packs
├── simulator/              # Virtual circuits, fault injection, test harness
├── hardware/               # Signal Trace Instrument (Phase 3+)
└── docs/                   # Vision, specs, ADRs, research
```

### Layer responsibilities

| Layer | Role | Active phase |
|-------|------|--------------|
| `app/` | macOS client: projects, failure cases, board editor, measurement capture, diagnostics UI, AI assist | Phase 1+ |
| `data/` | Schema definitions mirrored from SwiftData models; seed fault libraries | Phase 1+ |
| `simulator/` | Circuit definitions, fault injection profiles, test scenarios | Phase 2–3 |
| `hardware/` | Instrument firmware, protocol spec, schematics/BOM | Phase 3+ |
| `docs/` | Product vision, design spec, capture UX, reference board plan | Ongoing |

### Phased delivery model

1. **Phase 1 — Manual entry:** App shell, project/failure-case management, manual measurements, one-button capture, local persistence.
2. **Phase 2 — Board representation:** Component/net/connectors, KiCad import, connectivity visualization.
3. **Phase 3 — Simulation:** Virtual circuits, fault injection, expected-vs-actual comparison.
4. **Phase 4 — Guided diagnostics:** Probe recommendations, signal tracing, failure suggestions.
5. **Phase 5 — Integrated hardware:** Signal Trace Instrument protocol, automated capture.

### Technology choices (Milestone 1)

- **Platform:** macOS 14+ (SwiftUI)
- **Persistence:** SwiftData (local-first)
- **AI:** API-based LLM via environment configuration (`.env`)
- **Reference board:** Espresso Controller KiCad project linked externally until import pipeline is stable

## Consequences

**Positive:**
- Clear boundaries between app, simulation, and hardware development.
- Milestone 1 can ship without simulator or hardware dependencies.
- Schema files in `data/` provide a stable contract for cross-tool use.

**Negative:**
- KiCad import logic may temporarily live in `app/` before extraction to a shared module.
- Espresso Controller project lives outside this repo initially, requiring documented path configuration.

## Related documents

- [[Vision Statement]]
- [[Design Specification]]
- [[Product Concept]]
- [[One Button Knowledge Capture]]
- [[Espresso Controller Reference Board]]
- [[Signal Trace Instrument]]
