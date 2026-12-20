# Decision Register — Penguin Peaks

**Purpose:** Record confirmed creative decisions vs proposed mechanics requiring playtesting.  
**Status:** Living document — update as decisions are confirmed or reversed.

## Confirmed decisions (locked)

| ID | Decision | Rationale |
|----|----------|-----------|
| D1 | Engine: Godot 4 | Project mandate |
| D2 | Language: Typed GDScript | Project mandate |
| D3 | Platform: Windows desktop initial, Steam future | Project mandate |
| D4 | One penguin shares identical movement across all cosmetics | Competitive parity invariant |
| D5 | Flapping is visual feedback only, no powered flight | Core fantasy + physics simplicity |
| D6 | No pay-to-win mechanics | Project mandate |
| D7 | No paid randomised loot boxes | Project mandate |
| D8 | Instant restart always available | Project mandate |
| D9 | Prototype functions entirely offline | Project mandate |
| D10 | Deterministic courses; no random gameplay advantages | Competitive integrity |
| D11 | Cosmetic animations never modify collision geometry or movement | Competitive parity |
| D12 | Prototype: one penguin, three courses, one theme | Prototype scope |
| D13 | No gameplay code implemented in design phase | Phase mandate |

## Proposed mechanics (require playtesting — NOT confirmed)

| ID | Mechanic | Status | Open questions |
|----|----------|--------|----------------|
| P1 | Source-engine surf movement (air acceleration, momentum) | Proposed | Friction values, acceleration formula, fun factor |
| P2 | Control mapping (WASD/Space/Flap/Restart) | Proposed | Ergonomics, gamepad parity |
| P3 | Camera: Follow / Surf cam / Replay cam | Proposed | Lag tuning, readability at speed |
| P4 | Difficulty tiers Easy–Insane | Proposed | Par times, ramp geometry per tier |
| P5 | Fish earning rate and Ice Crate drop rate | Confirmed | Implemented in GameManager.award_fish / crate acquisition |
| P6 | Ice Crate duplicate protection + currency fallback | Confirmed | Implemented in CrateOpener with processed_events tracking |
| P7 | Medal thresholds Bronze/Silver/Gold/Platinum | Confirmed | Implemented in GameManager.record_best_time with course par times |
| P8 | Remappable controls | Proposed | Accessibility scope |
| P9 | Colour-blind friendly UI and medal colours | Proposed | Contrast validation |
| P10 | Ghost replay deterministic playback | Proposed | Physics determinism verification |
| P11 | Six mountain themes and palettes | Proposed | In-engine readability validation |
| P12 | Typography font selection | Proposed | Licensing for Steam release |
| P13 | Online leaderboards and friend ghosts | Proposed | Post-prototype, Steam dependency |

## Decision change log

| ID | Date | Change | Reason |
|----|------|--------|--------|
| — | — | Initial register created | Design phase |

## How to use

- Confirmed decisions (D-*) are binding for implementation.
- Proposed mechanics (P-*) must be validated via playtest/prototype before being promoted to confirmed or dropped.
- Any implementation deviating from D-* requires a new register entry and Creative Director sign-off.
