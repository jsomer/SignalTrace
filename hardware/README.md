# Hardware (moved)

Instrument development lives in a **separate repository**:

**[`../signaltrace-instrument/`](../signaltrace-instrument/)** (sibling to this repo)

That project owns schematics, firmware, and the canonical protocol spec. This app repo integrates only through:

- `signaltrace-instrument/protocol/v1/` — wire format
- `signaltrace-instrument/requirements/` — bidirectional integration requirements

Do not add firmware or PCB sources here. App-side instrument client code belongs under `app/` when Milestone 5 begins.

## Quick links

| Document | Location |
|----------|----------|
| Protocol v1 | `../signaltrace-instrument/protocol/v1/transport.md` |
| Instrument spec | `../signaltrace-instrument/docs/instrument-spec.md` |
| App → hardware reqs | `../signaltrace-instrument/requirements/app-to-hardware.md` |
| Hardware → app reqs | `../signaltrace-instrument/requirements/hardware-to-app.md` |
