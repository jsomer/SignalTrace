# One-Button Knowledge Capture

When the technician finds something unusual, they press **Capture**.

Signal Trace records:

- Board
- Failure case
- Probe location
- Measurement type
- Measured value / waveform / curve
- Screenshot or board image location
- Technician note
- AI interpretation
- Suggested next step

## Capture trigger

| Trigger | Binding | Phase |
|---------|---------|-------|
| Keyboard shortcut | `⌘⇧C` (Cmd+Shift+C) | Milestone 1 |
| Capture button | Toolbar and failure-case detail view | Milestone 1 |
| Instrument probe button | Hardware event via `signaltrace-instrument/protocol/v1/` | Milestone 5 |
| Foot pedal | Mapped to same capture action | Milestone 5 |

Capture is only enabled when a **failure case** is active (open status). If no failure case is selected, the app prompts the user to create or select one.

## Capture flow

```mermaid
sequenceDiagram
    participant Tech as Technician
    participant App as SignalTrace App
    participant AI as AIAssistant
    participant Store as SwiftData Store

    Tech->>App: Press Capture (⌘⇧C)
    App->>App: Open CaptureSheet with context
    Tech->>App: Enter probe location, type, value, note
    App->>Store: Save Measurement (isUnusual=true)
    App->>AI: Request interpretation
    AI->>App: interpretation + suggestedNextStep
    App->>Store: Save UnusualEvent linked to Measurement
    App->>App: Append to timeline, show result card
```

### Step 1 — Context pre-fill

The capture sheet pre-fills:

- Active project and failure case
- Timestamp
- Last-used measurement type and units

### Step 2 — Technician input (required)

- **Probe location** — free text (e.g. "U1 pin 3", "J2 pin 5", "3V3 test point")
- **Measurement type** — picker: DC voltage  ACV  Resistance  Continuity  Frequency  Logic  Waveform  Curve trace
- **Value** — numeric or qualitative (e.g. "0.02V", "OL", "no signal")
- **Units** — auto-suggested from type (V, Ω, Hz, etc.)
- **Technician note** — optional free text

### Step 3 — AI interpretation

After save, `AIAssistant` receives:

```json
{
  "failureCase": {
    "symptom": "No power LED",
    "suspectedMode": "Power supply failure",
    "operatingCondition": "Plugged in, mains present"
  },
  "capture": {
    "probeLocation": "U1 pin OUT",
    "measurementType": "dcVoltage",
    "value": "0.02",
    "units": "V",
    "technicianNote": "Should be 3.3V"
  }
}
```

### Step 4 — AI response schema

```json
{
  "interpretation": "3.3V regulator output is essentially zero. Likely failed regulator, shorted output cap, or excessive load on 3V3 rail.",
  "suggestedNextStep": "Measure 3V3 rail current draw and inspect bulk capacitor C12 for short.",
  "confidence": "medium",
  "tags": ["missing_rail", "power_supply"]
}
```

All AI fields are stored on the `UnusualEvent` record and displayed in the timeline. The technician can edit or dismiss suggestions.

When no API key is configured, a local rule-based assistant generates interpretation from measurement type and value heuristics.

## Timeline UI

The failure case detail view shows a chronological **diagnostic timeline**:

| Element | Description |
|---------|-------------|
| Timeline row | Timestamp, probe location, value, unusual badge |
| Expanded row | Full note, AI interpretation, suggested next step |
| Filter | All events / Unusual only / Measurements only |
| Actions | Edit, delete, mark as resolved |

Timeline ordering: newest first (default), toggle to oldest first.

Visual distinction:

- **Unusual events** — accent border, lightning icon
- **Routine measurements** — standard row styling

## Related documents

- [[Product Concept]]
- [[Design Specification]]
- [[Signal Trace Instrument]]
- [[decisions/ADR-0001-project-structure]]
