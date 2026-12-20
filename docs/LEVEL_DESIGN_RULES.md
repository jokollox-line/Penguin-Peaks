# Level Design Rules — Penguin Peaks

**Title:** Penguin Peaks
**System:** Surf movement controller (`systems/movement/surf_movement_controller.gd`)
**Physics config:** `resources/physics/surf_physics_config.tres`
**Course system:** `resources/courses/course_definition.gd`, `systems/timing/course_runner.gd`, `systems/timing/course_trigger.gd`

## 1. Physics constants (immutable for level design)

Do not change physics parameters to compensate for poorly designed maps. Design maps that work within these constants:

| Parameter | Value | Design implication |
|-----------|-------|-------------------|
| gravity | 980 | Fall speed; jump height ~80 units at jump_velocity 400 |
| ground_acceleration | 10.0 | Ground speed build rate |
| ground_friction | 0.45 | Flat ground slows quickly; use for landings |
| max_ground_speed | 1300 | Ground speed cap |
| surf_friction | 0.02 | Surf ramps preserve momentum |
| surf_angle_threshold | 0.85 | Surfaces with normal.dot(UP) < 0.85 (~32°+ slope) are surf surfaces |
| air_acceleration | 11.0 | Air strafe strength |
| max_air_speed | 2200 | Air speed cap |
| air_accel_limit | 60.0 | Max speed gain per second in air |
| jump_velocity | 400 | Vertical impulse |
| ground_snap_distance | 10.0 | Snap-to-surface distance |

## 2. Surface classification

- **GROUND:** normal.dot(UP) >= 0.85 (slopes < ~32° from horizontal). Ground friction applies. Use for landings, start pads, flat approaches.
- **SURF:** normal.dot(UP) < 0.85 (slopes > ~32°). Surface gravity pulls down the ramp; low friction preserves momentum. Use for ramps, halfpipes, surf sections.

A -35° ramp qualifies as SURF; a -25° ramp is GROUND. Use this deliberately: easy courses use more GROUND (forgiving), hard courses use more SURF (momentum-critical).

## 3. Course architecture requirements

Every course scene must contain:

| Element | Requirement |
|---------|-------------|
| CourseDefinition .tres | course_id, version, difficulty, par times, start_position, out_of_bounds_y |
| CourseRunner node | course_definition_path set to the .tres |
| Penguin instance | Spawned at CourseDefinition.start_position |
| GameCamera | Targets the penguin |
| StartTrigger | Area3D at start gate, trigger_type = START |
| FinishTrigger | Area3D at finish line, trigger_type = FINISH |
| OutOfBounds | Area3D below course, trigger_type = OUT_OF_BOUNDS |
| SnowTerrain | Collidable ground plane (layer 2, mask 1) |
| Course geometry | Ramps/platforms on layer 2, mask 1 |

## 4. Competitive vs practice rules

- **Competitive run:** Requires uninterrupted valid run from StartTrigger to FinishTrigger. No checkpoint use. Medal awarded by finish time vs par times.
- **Practice checkpoints:** Optional mid-course triggers (trigger_type = CHECKPOINT). Using a checkpoint invalidates the competitive run (run_valid = false). No competitive records or medals from checkpoint runs.
- CourseDefinition.requires_interrupted_run = true enforces competitive-only mode.

## 5. Geometry readability

- Ramps must have clear, unobstructed riding surfaces.
- Decorative elements must not collide with the intended movement path (use layer 3 / mask 0 for pure decoration).
- No invisible walls blocking intended routes.
- No arbitrary speed requirements that cannot be met with the movement controller.
- No random obstacles; all geometry is deterministic and repeatable.
- Finish line must be clearly visible from the approach.

## 6. Out-of-bounds

- Place an OutOfBounds Area3D below the lowest point of the course.
- out_of_bounds_y in CourseDefinition should be slightly above the kill volume.
- Falling out of bounds fails the run immediately (no medal, no time).

## 7. Course flow

- Start gate → player spawns → accelerates → ramp(s) → air transfers → finish gate.
- Each course must have a single critical path; optional routes may exist for advanced players.
- Landing platforms must be wide enough for the difficulty (Easy: wide, Insane: narrow).
- Ramp-to-ramp transfers require aligned normals and achievable air distance.

## 8. Naming conventions

- Course scenes: `scenes/maps/course_NN_name.tscn`
- Course resources: `resources/courses/course_NN_name.tres`
- Course IDs: `course_NN` (zero-padded)
- Triggers: `StartTrigger`, `FinishTrigger`, `OutOfBounds`, plus `Checkpoint_N` for practice checkpoints
