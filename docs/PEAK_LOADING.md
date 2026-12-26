# Mountain loading and chunk reuse

The public mountain map and playtest draw an original lightweight illustration before starting terrain work. Grayscale and shimmer are replaced by colour as real generation stages advance. The player and descent timer cannot advance until terrain collision is registered and the overlay has finished fading.

## Scheduling

- Existing synchronous editor/test callers retain the same build contract. Interactive scene entry uses the cooperative build, targeting 8 ms of CPU work between yields.
- Coarse cells, detail strips, mesh attachments, horizon rings and scenery groups yield at work boundaries. Godot mesh indexing, normal generation, physics shape creation and render uploads are still indivisible native operations; the budget is a target, not a hard maximum frame time.
- Near-spawn coarse attachments and detailed regions are prioritized. All terrain collision is present before control is returned, including courses a rider can teleport to. This is safe staged loading, not radius-based in-game collider eviction.
- The existing 40 m macro grid and fine 2 × 1 m course lattice are preserved. Adjacent strip rows and redundant terrain samples are reused without changing their positions or collision.
- Coarse chunks, one active detail-region snapshot and the visual horizon are cached in memory. Geometry/profile and partition keys guard reuse. Same-footprint edits invalidate only the relevant detailed region; partition changes invalidate dependent caches. Cache entries are published only after their generation succeeds.
- No disk cache or worker-thread scene mutation is introduced; cold starts still generate the world. Persistent cache, background CPU sampling and velocity-aware runtime streaming are separate future improvements, requiring memory and collision safety profiling.

## Regression

`tests/peak_loading.gd` runs the responsive scene even in headless Godot, observes progress across frames, checks grounded spawning, counts terrain chunks/triangles, measures warm reuse, and verifies region-level invalidation. The existing project validation also checks whole-world collision seams, the full summit descent, race timing, course navigation and editor functions.

The loading illustration is original game-inspired key art, not a screenshot of the current level.
