# Physics Tuning — Penguin Peaks

**Title:** Penguin Peaks
**System:** Surf movement controller (`systems/movement/surf_movement_controller.gd`)
**Config:** `resources/physics/surf_physics_config.tres` (`SurfPhysicsConfig`)
**Camera:** `systems/camera/game_camera.gd` (`GameCamera`)
**Laboratory:** `scenes/maps/physics_lab.tscn` + `systems/maps/physics_lab.gd`

## 1. Movement model (Source-style surf)

The controller is a `CharacterBody3D` that applies movement through Godot's built-in `move_and_slide()` (swept collision, no custom physics server). Velocity is the authoritative `CharacterBody3D.velocity` property.

### Ground movement
- Input direction is projected onto the floor plane (`_project_onto_plane`).
- Directional acceleration: current speed along the wish direction is measured, then acceleration is added only up to `max_ground_speed` along that direction. Velocity is not interpolated toward an arbitrary target speed.
- Ground friction (`ground_friction`) reduces speed each frame.

### Surf movement
- On surfaces steeper than `surf_angle_threshold` (cosine from vertical), the surface is treated as a surf surface.
- Surface gravity pulls the penguin down the ramp (gravity vector projected onto the surface plane).
- Velocity component into the surface is removed (`_keep_on_surface`) so the penguin stays in contact without bouncing.
- Surf friction (`surf_friction`) is kept very low by default (`apply_friction_on_surf = false`) so momentum is preserved on ramps.

### Air movement (core surf mechanic)
- Directional air acceleration: `velocity.dot(wishdir)` gives current speed along the input direction; acceleration is added up to `max_air_speed` along that direction, limited by `air_accel_limit`.
- Because the wish direction is view-relative and can be alternated (strafe left/right while turning), the penguin gains speed through momentum-dependent strafing — the essence of CS-style surf.
- Full vertical gravity applies in the air for natural aerial trajectories.

### Jumping
- `jump` (Space) applies `jump_velocity` upward when on floor.
- Jump cannot be repeated until the penguin is on floor again.

### Collision handling
- `move_and_slide()` provides wall sliding and ramp entry/exit.
- Wall collisions with normals near-horizontal emit `wall_hit`.
- High-speed safety: `move_and_slide()` uses continuous collision detection; `max_substeps` is available (default 1) for sub-stepping if tunnelling is observed at extreme speeds.

## 2. Fixed timestep evaluation (60 Hz vs 120 Hz)

**Evaluated:** 120 Hz physics timestep.
**Selected:** 60 Hz (`physics/common/physics_fps = 60` in `project.godot`).

**Reasoning:**
- `move_and_slide()` performs swept (continuous) collision detection, so tunnelling at high speed is already mitigated at 60 Hz for the speeds in the prototype (max ~2200 units/s).
- 60 Hz matches the target render framerate and keeps the physics deterministic and simple for ghost/replay consistency.
- 120 Hz doubles physics cost with marginal benefit given swept collision; it remains available by changing `physics/common/physics_fps` if high-speed tunnelling is observed in production.

**Documented decision:** 60 Hz is appropriate for the prototype. Re-evaluate at 120 Hz if speed exceeds ~3000 units/s or tunnelling appears.

`max_physics_steps_per_frame = 8` protects against spiral-of-death.

## 3. SurfPhysicsConfig parameters

All values live in `resources/physics/surf_physics_config.tres`. No magic numbers are scattered across movement scripts.

| Parameter | Default | Role | Tuning guidance |
|-----------|---------|------|-----------------|
| gravity | 980.0 | Vertical acceleration | Higher = faster falls, tighter jumps |
| ground_acceleration | 10.0 | Ground accel rate (× max_ground_speed × delta) | Higher = quicker response on ground |
| ground_friction | 0.45 | Ground speed decay coefficient | Higher = quicker stops on flat ice |
| max_ground_speed | 1300.0 | Ground speed cap along wishdir | Cap for input-driven ground speed |
| surf_friction | 0.02 | Friction on valid surf surfaces | Keep very low to preserve momentum |
| surf_angle_threshold | 0.85 | Cosine from vertical; below = surf surface | Lower = steeper ramps count as surf |
| air_acceleration | 11.0 | Air accel rate (× max_air_speed × delta) | Higher = stronger air strafing |
| max_air_speed | 2200.0 | Air speed cap along wishdir | Upper bound for air accel gain |
| air_accel_limit | 60.0 | Max speed gained per second in wishdir | Clamps burst acceleration |
| jump_velocity | 400.0 | Upward impulse on jump | Higher = higher jumps |
| stop_speed | 4.0 | Speed below which friction stops | Prevents jitter at rest |
| max_substeps | 1 | Sub-steps for high-speed moves | Raise if tunnelling observed |
| collision_safety_margin | 0.04 | Camera collision margin | Not used by movement directly |
| apply_friction_on_surf | false | Whether friction applies on surf | Keep false for momentum feel |

## 4. Camera

`GameCamera` (`systems/camera/game_camera.gd`) provides:
- Third-person chase (default), first-person, and surf cam modes (`P` toggles in the lab).
- Spring-arm smoothing (`lag_speed`) — camera effects never alter movement.
- Raycast-based collision avoidance so the camera never clips through terrain.
- Speed-based FOV (`fov_speed_scale`) for a sense of speed.
- `mouse_sensitivity` for look speed.
- `reduced_motion` flag to disable interpolation.

Camera reads the target's `velocity` only for FOV; it never writes movement state.

## 5. Physics laboratory

`scenes/maps/physics_lab.tscn` contains:
1. Flat ground
2. Straight angled surf ramp
3. Opposing surf ramps
4. Ramp-to-ramp transfers
5. Curved ramps
6. Narrow landing platforms
7. Vertical drop area
8. High-speed collision wall
9. Adjacent ramp seams
10. Miniature surf course

A debug overlay shows velocity, speed (total + horizontal), movement state (GROUND/SURF/AIR), surface normal, collision count, physics tick rate, and FPS.

Controls:
- WASD = move, Space = jump, R = restart (reloads scene), P = toggle camera mode, Mouse = look.

## 6. Tests

`tests/movement_validation.gd` — headless validation covering:
- Air acceleration moves in the wish direction.
- Air speed respects the max_air_speed cap.
- Ground friction reduces speed.
- Surf friction < ground friction.
- Projection onto plane removes normal component and preserves tangential component.
- Surface gravity is zero on flat ground and pulls down slopes.
- `keep_on_surface` removes into-surface velocity.
- Surf movement preserves momentum (low friction).
- `reset_movement()` zeroes velocity.

Run headless:
```
Godot_v4.8-stable_win64.exe --headless -s res://tests/movement_validation.gd --path "C:\Users\daniw\Documents\Penguin Peaks"
```

## 7. Tuning workflow

1. Open `scenes/maps/physics_lab.tscn` in the Godot editor.
2. Play the scene; use the debug overlay to read speed and state.
3. Adjust `resources/physics/surf_physics_config.tres` values (the Resource is editable in the Inspector).
4. Surf feel target: momentum carries the penguin up ramps; air strafing builds speed; no speed gain from animation or collision bugs.
5. Do not change values without recording the before/after in this document.

## 8. Known limitations

- Cross-platform bitwise determinism is not promised without evidence; the fixed 60 Hz timestep makes same-platform replay deterministic.
- `max_substeps` sub-stepping is implemented but not yet validated at extreme speeds.
- No art assets; geometry is placeholder boxes.
