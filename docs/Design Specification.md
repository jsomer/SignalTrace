# Signal Trace
## Design Specification v0.1

**Date:** June 30, 2026  
**Status:** Concept Definition / Prototype Planning

## Related documents

- [[Vision Statement]]
- [[Product Concept]]
- [[One Button Knowledge Capture]]
- [[Espresso Controller Reference Board]]
- [[Signal Trace Instrument]]
- [[decisions/ADR-0001-project-structure]]

---

# 1. Project Overview

Signal Trace is a macOS application designed to assist technicians and engineers in troubleshooting and repairing electronic control boards.

The system's primary goals are:

- Interactive circuit visualization
- Guided signal tracing
- Measurement recording
- Failure detection and anomaly identification
- AI-assisted diagnostic suggestions
- Simulation of electronic faults for development and testing

The long-term vision is to create a platform that allows users to diagnose complex control boards without requiring original manufacturer documentation.

---

# 2. Problem Statement

Modern appliances frequently fail due to relatively inexpensive component failures on expensive control boards.

## Challenges

- Schematics are often unavailable.
- Board replacements can cost hundreds of dollars.
- Boards are commonly discarded rather than repaired.
- Troubleshooting relies heavily on technician experience.
- Existing guided probe systems have historically been difficult to use and often fail to meet expectations.

## Objective

Signal Trace aims to dramatically simplify the repair process and lower the barrier to board-level diagnostics.

---

# 3. Target Industries

## Appliance Repair

Examples:

- Refrigerators
- Dishwashers
- Washers and dryers
- Ovens and ranges
- Ice makers

## HVAC Controls

Examples:

- Air handlers
- Heat pumps
- Furnace control boards
- Thermostat controllers

## General Electronics Repair

Examples:

- Industrial controls
- Embedded systems
- Consumer electronics
- Small appliances

---

# 4. Core Design Principles

## Documentation Independence

The system should function even when:

- Schematics do not exist
- Schematics cannot be obtained
- Documentation is incomplete
- Boards are partially reverse engineered

---

## Human-Guided Workflow

The technician remains in control.

The system should:

- Ask for measurements
- Guide probe placement
- Record observations
- Highlight inconsistencies
- Build knowledge incrementally

---

## Progressive Complexity

### Phase 1
Manual measurements

### Phase 2
Guided measurements

### Phase 3
Integrated measurement hardware

### Phase 4
Semi-automated diagnostics

---

# 5. Initial User Workflow

## Step 1 – Create Project

Capture:

- Manufacturer
- Device model
- Board identifier
- Notes
- Photos

---

## Step 2 – Capture Board Information

Record:

- Board photographs
- Component locations
- Connector pinouts
- Labels
- Board markings

---

## Step 3 – Build Board Representation

Create:

- Components
- Nets
- Connectors
- Relationships
- Measurement points

---

## Step 4 – Record Measurements

Measurements may include:

- DC voltage
- AC voltage
- Resistance
- Continuity
- Frequency
- Waveform screenshots
- Logic states

---

## Step 5 – Analyze

System compares:

- Expected behavior
- Historical measurements
- Similar boards
- Simulated failures

---

## Step 6 – Generate Diagnostic Suggestions

Examples:

- Missing supply rail
- Shorted regulator
- Open fuse
- Failed relay driver
- Faulty sensor input
- Failed semiconductor device

---

# 6. Project Architecture

## Platform

Primary Platform:

- macOS

Development Environment:

- Xcode
- Swift
- SwiftUI

Potential Future Targets:

- iPadOS
- Windows

---

# 7. Data Model

## 7.1 Project

```text
Project
├── id (UUID)
├── manufacturer
├── product
├── boardNumber
├── revision
├── notes
├── photos[]
├── boards[] Board
├── failureCases[] FailureCase
├── createdAt
└── updatedAt
```

## 7.2 FailureCase

Every repair session begins with a failure case.

```text
FailureCase
├── id (UUID)
├── projectRef
├── boardRef (optional)
├── symptom
├── suspectedMode
├── operatingCondition
├── history
├── status (open | resolved | abandoned)
├── resolutionComponent
├── resolutionAction
├── resolutionNotes
├── unusualEvents[] UnusualEvent
├── measurements[] Measurement
├── createdAt
└── updatedAt
```

## 7.3 UnusualEvent

The primary knowledge artifact. Created via one-button Capture when the technician finds something unexpected.

```text
UnusualEvent
├── id (UUID)
├── failureCaseRef
├── timestamp
├── probeLocation
├── measurementType
├── value (string — supports numeric, text, or qualitative)
├── units
├── waveformRef (optional file path)
├── curveTraceRef (optional file path)
├── boardImageAnchorX (optional, 0–1 normalized)
├── boardImageAnchorY (optional, 0–1 normalized)
├── technicianNote
├── aiInterpretation
├── suggestedNextStep
├── linkedMeasurementRef (optional)
└── createdAt
```

## 7.4 Board

```text
Board
├── id (UUID)
├── projectRef
├── name
├── components[] Component
├── nets[] Net
├── connectors[] Connector
├── measurementPoints[] MeasurementPoint
├── photos[]
└── notes
```

## 7.5 Component

```text
Component
├── id (UUID)
├── referenceDesignator
├── type
├── description
├── pins[]
├── positionX (optional)
├── positionY (optional)
└── notes
```

Examples: U1, R13, Q5, K1, D8

## 7.6 Net

```text
Net
├── id (UUID)
├── name
├── connectedPins[]
├── measurements[]
└── notes
```

## 7.7 MeasurementPoint

```text
MeasurementPoint
├── id (UUID)
├── identifier
├── location
├── type
├── measurements[]
└── images[]
```

## 7.8 Measurement

```text
Measurement
├── id (UUID)
├── failureCaseRef
├── timestamp
├── user
├── type (dcVoltage | acVoltage | resistance | continuity | frequency | logic | waveform | curveTrace)
├── value
├── units
├── conditions
├── measurementPointRef (optional)
├── netRef (optional)
├── componentRef (optional)
├── isUnusual (bool)
├── notes
└── attachments[]
```

## 7.9 Storage

- **Runtime:** SwiftData (macOS 14+), local-first SQLite backing store
- **Documentation mirror:** JSON Schema files in `data/schemas/`
- **Export:** JSON knowledge packs for portability and backup

---

# 8. Simulation Requirements

A key requirement is the ability to create known failures for development and testing.

## 8.1 Circuit Definition Format

**Decision:** Use a custom JSON graph format (`simulator/circuits/*.circuit.json`) derived from KiCad netlists, with component value overlays.

Rationale: Full SPICE simulation is out of scope for Milestone 3. A graph-based format supports fault injection, expected voltage/state generation, and test harness automation without external simulator dependencies.

### Circuit file schema (`circuit.json`)

```json
{
  "id": "espresso-controller",
  "name": "Espresso Controller",
  "source": { "type": "kicad-netlist", "path": "../external/espresso-controller.net" },
  "components": [
    { "ref": "U1", "type": "regulator", "value": "AMS1117-3.3", "pins": { "IN": "VIN", "OUT": "3V3", "GND": "GND" } }
  ],
  "nets": [
    { "name": "3V3", "voltage": 3.3, "domain": "power" }
  ],
  "measurementPoints": [
    { "id": "TP_3V3", "net": "3V3", "label": "3.3V rail test point" }
  ]
}
```

### Import pipeline

1. Parse KiCad netlist → extract components, nets, pin connections
2. Apply value overlay from BOM or manual annotation
3. Classify power domains via rule engine (regulators, naming conventions)
4. Emit `circuit.json` to `simulator/circuits/`

## 8.2 Fault Definition Format

Fault profiles live in `simulator/faults/*.fault.json`:

```json
{
  "id": "short-cap-3v3",
  "name": "Shorted capacitor on 3V3",
  "circuitRef": "espresso-controller",
  "modifications": [
    { "componentRef": "C12", "fault": "short", "effect": { "net": "3V3", "expectedVoltage": 0.1 } }
  ],
  "observableEffects": [
    { "measurementPoint": "TP_3V3", "expected": { "type": "dcVoltage", "value": 0.1, "units": "V" } }
  ],
  "diagnosticHints": [
    "Check 3.3V rail — expect near-zero voltage",
    "Inspect bulk and decoupling caps on 3V3 domain"
  ]
}
```

Supported fault types: `open`, `short`, `drift` (value multiplier), `missing_supply`, `intermittent` (probability).

## 8.3 Fault Injection

Examples:

- Open resistor
- Shorted capacitor
- Failed diode
- Failed transistor
- Missing supply
- Drifted component values
- Connector failures

## 8.4 Observable Effects

Generate:

- Voltages
- Logic states
- Waveforms
- Current paths
- Anomalies

## 8.5 Test Harness

Test scenarios in `simulator/harness/*.scenario.json` define:

- Circuit + fault combination
- Expected probe sequence
- Pass/fail criteria for diagnostic accuracy

Capture:

- Measurements taken
- Probe sequence
- User decisions
- Diagnostic accuracy

---

# 9. Measurement Acquisition Strategy

## Phase 1 – Manual Entry

User enters:

- DMM readings
- Oscilloscope readings
- Continuity tests

Advantages:

- Simple
- Fast to develop
- No hardware dependencies

---

## Phase 2 – Assisted Measurements

Application displays:

- Probe locations
- Expected values
- Next recommended measurements

---

## Phase 3 – Integrated Hardware

### Digital Multimeter

Capabilities:

- Voltage
- Resistance
- Continuity
- Diode test

### Oscilloscope

Capabilities:

- Multiple analog channels
- Waveform capture
- Frequency analysis
- Trigger support

### Analog Acquisition

Potential:

- 2–4 analog channels
- ADC-based sampling
- Logic inputs
- Guided probing

---

# 10. Artificial Intelligence Goals

AI should assist, not replace, the technician.

## Knowledge Extraction

- Learn board topologies
- Identify common circuit blocks
- Build repair knowledge

## Diagnostic Assistance

Suggest:

- Missing rails
- Suspicious measurements
- Likely failure points
- Next measurements

## Pattern Recognition

Recognize:

- Power supplies
- Relay drivers
- Sensor inputs
- Microcontroller support circuits
- Communication interfaces

## Failure Prediction

Estimate probability of:

- Component failure
- Short circuits
- Open circuits
- Cascading failures

---

# 11. Major Milestones

## Milestone 1 – Application Shell

Deliverables:

- Project management
- Board photos
- Manual measurement entry

---

## Milestone 2 – Board Representation Engine

Deliverables:

- Components
- Nets
- Connectors
- Measurement points

---

## Milestone 3 – Simulation Engine

Deliverables:

- Virtual circuits
- Fault injection
- Measurement generation

---

## Milestone 4 – Guided Diagnostics

Deliverables:

- Probe recommendations
- Signal tracing
- Failure suggestions

---

## Milestone 5 – Integrated Measurement Hardware

Deliverables:

- DMM interface
- Oscilloscope interface
- Automated data capture

---

# 12. Vision Statement

> **Signal Trace aims to become the equivalent of a GPS for electronic troubleshooting—guiding technicians through unknown circuits, capturing knowledge as they work, and making board-level repair practical even when schematics do not exist.**