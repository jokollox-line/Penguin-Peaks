# Rookie Ridge — procedural course foundation (V1)

Open Penguin Peaks normally (F5). Select **07 · Rookie Ridge — Easy** for the fixed local timed challenge. Enter any integer seed (1–2147483646) and choose **Practice this seed** for a replayable layout, or use Random seed to choose a new one. R or pause/restart repeats the identical layout. Returning to the hub restores the official challenge identity. The prototype course slot 07 is separate from the older proposed catalogue numbering.

## Phase 2 — module library

30 typed, reusable parametric profiles in `systems/maps/procedural/module_catalog.gd` (5 families × 6 variants): Glide, Sweep, Pipe, Descent and Slalom. Tiers 1–3 filter the module pool. Each module controls length, extra descent, bank height, width, lateral curvature, bank bias and optional S-curve. A common 12 m cross-section and tangent at the endpoints permit seamless composition. The mesh and collision are generated from the same samples; no independently shaped collision proxy.

## Phase 3 — Rookie Ridge

A continuous 288 m official trail descends 46.88 m over 10 modules. Carved banks meet a connected snow mesh with a layered alpine range, rocky patches, pines, cabins, bright orange boundary markers and labeled start/finish gates. Existing penguin, camera, environment, decoration assets and CourseRunner are reused. The visual range spans over 300 m across. Only the ice trail is rideable; departure from its corridor restarts a run. Snow mountain flanks are not an explorable open world.

## Phase 4 — deterministic generator

- Canonical ID `course_07`, version 1, seed 2412, tier 1.
- Stable integer Park–Miller PRNG; ordered catalogue; no dependence on Godot random state.
- Always 10 modules; glide entry/exit, no consecutive identical module, tier filtering.
- Layout identity is V1 + seed + tier + ordered module IDs. Freeze the V1 catalogue and sampler or bump version and preserve the old implementation.
- Practice uses its own seed-specific ID and an explicit practice results label. The current prototype timer is local; online ranking and ghost persistence are not implemented here.
- All three tiers are generated and validated structurally; the player-facing Ridge practice selector intentionally uses the rookie tier. Higher tiers need human playtesting before being exposed competitively.
- V1 profiles are continuous banked geometry, not mandatory jump gaps, loop-the-loops, or split paths. Those require a later connector/clearance contract and actual physics reachability verification.

## Validation

`python tests/validate_project.py godot` includes the procedural test. It checks all 30 seams, 300 seeded layouts, fixed canonical signature, physics rays and surf-angle normals, real-input canonical completion, seed selection and restart, and hub reset to the fixed challenge. Par times are provisional until human playtesting. Godot 4.8 headless checks do not replace a graphical playtest or target-hardware performance measurement.
