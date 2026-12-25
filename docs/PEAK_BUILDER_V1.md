# Peak Builder — native internal world editor (V3 geographical registry)

## Open it
- Press F5 and choose **Peak Builder** from the course hub, or use Godot's **Project > Tools > Peak Builder** with the included editor plugin enabled.
- The plugin launches the native in-engine editor scene rather than duplicating the game engine or physics.
- Type a course seed (1–2147483646), then choose **New from seed** to register a route at its deterministic world location. Random fills the seed field without editing terrain. If the seed location is occupied, pick another seed.
- Alternatively click the mountain to choose a location, then choose **New at pin**. The location snaps to the 2m (X) and 1m (Z) terrain lattice. A course always runs downhill toward +Z; near the valley the generator can shorten the route to fit, but never clips modules.
- **Regenerate route** intentionally replaces only the selected test course while preserving its course ID and geographic anchor. All edits are validated against the other registered footprints. No course is moved or replaced as a side effect of creating another.
- Choose any registered route and select a module. Add/replace/remove/reorder using the template list. Adjust parameters and Apply; the selected module is highlighted gold in the live 3D terrain. Undo/redo stores up to 32 document edits.
- Right-drag to orbit, middle-drag to pan and scroll to zoom. Left-click the 3D terrain to place an exploration pin on its real collision surface. Choose **Explore pin** to spawn there with timing inactive. R returns to that pin; keys 1–9 select the corresponding registered course start (all routes can be selected in the editor). Editing the terrain clears the pin so it cannot use stale geometry.
- Validate checks document version, seed, route count, known templates, lengths and finite parameter bounds. Tests separately verify collision and traversability.
- Save/Load uses `user://peak_builder_world_v3.tres` (one local editable save slot; Save is explicit). Reopening the editor or playtest loads that saved document when no in-memory edits exist. If there is no V3 save, the V2 or V1 file is imported without overwriting it. The original three route profiles and anchors are retained; imported V1 courses may have an unknown independent seed.
- Playtest opens the exact current world with the original player and camera. Cross any registered start gate to time that route; leave its lane to return to free roam. WASD/mouse/space as usual, 1–9 practice course return, R restart, Esc editor. Free exploration is possible on the snow between lanes, at the common summit or in the valley.
- Hub returns to the original course selection. Returning from playtest preserves the edited world; undo history is session-local and resets when reopening the editor.

## Shared generation contract
`PeakWorldDefinition` is the authoritative V3 Resource: fixed mountain identity Penguin Peaks, historical bootstrap seed, registered `PeakRoute` resources with stable course IDs, independent course seeds, integer map anchors, and each route's explicit editable `ParametricCourseModule` instances. Every course seed uses the same canonical analytical base heightfield (terrain seed 2412). Explicit edits are persisted rather than silently regenerated. A versioned SHA-256 fingerprint includes the mountain identity and course parameters/seeds. The original default three profiles remain the same; V1 saves from other world seeds move onto the canonical base heightfield. The source of all ten templates is the existing 30-module catalogue:
- gentle_glide, wide_meadow
- left_sweep, right_sweep
- baby_halfpipe, deep_halfpipe
- little_dip, blue_chute
- easy_slalom_left, crossbank_right

The canonical base mountain and tree placement no longer depend on course seeds. The course cross sections carve into that shared base; regeneration affects only the selected profile, with snow blending into its edges. The three original 64m-spaced routes remain the starting registry. New courses use the same common module seams and dedicated start/finish markers. The mesh is partitioned into fixed base terrain and non-overlapping course footprints: a 40m wide protected strip, a 24m approach and 36m exit blend. Each strip shares its boundary vertices with the unchanged mountain grid. A single mesh still supplies visuals and collision, and trees are omitted from carved footprints. The 264m × 348m finite region is the exploration foundation; courses can be edited to 1–7 modules. Two routes may occupy the same X coordinate if their complete footprints are disjoint along Z. No new dependencies, original penguin physics or Rookie Ridge V1 modifications.

## Scope / limitations
V3 is finite, with a registry cap of 24 courses (actual geometric capacity is lower). Overlap is deliberately rejected conservatively until shared start/segment graph support is implemented. No arbitrary heading, branching/converging courses, sculpting or course ownership yet. A dedicated free-roam world-map menu, true unbounded chunk streaming, route discovery progression, lifts, competitive publishing and leaderboard persistence are later requirements. Regeneration is a deliberate single-creator test-route edit, not a way to publish or overwrite protected courses. Current route times are local playtest feedback, not verified competitive records. Collision and controls are headlessly tested; the 3D visual quality and frame rate on Windows hardware need a human playtest.

## Test
`python tests/validate_project.py godot` runs the existing regression suite plus Peak Builder's seed, save/load, editing, playtest, collision and free-roam checks.

### Validation at integration base `fdf6a85`
The Peak Builder suite passes all 25 observable assertions, including the hub entry, viewport layout, 100 seeds, exact save/load, editing and undo/redo, collision across three courses, real penguin movement and valley traversal. Import, resource instantiation, movement, progression and startup also pass. Four legacy suites report five assertions that fail identically on the untouched base revision: physics-lab restart creates fresh lab, First Flight forward-only finish, Course 4 start gate timing, Rookie Ridge forward-only finish and Mountain Pass forward-only finish. They remain visible; no existing assertions, movement settings, or course geometry were changed to hide them. Feature branch only; resolve the inherited movement/course regressions before merging.
