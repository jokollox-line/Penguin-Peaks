# Asset Manifest — Penguin Peaks Environment Art

**Title:** Penguin Peaks
**Art direction:** Retro Alpine Arcade
**Engine:** Godot 4.8 stable
**Workflow:** Native Godot primitives + StandardMaterial3D (no external DCC required; Blender not installed)
**Root:** `assets/environments/`

## Scale & orientation convention

- 1 Godot unit = 1 meter.
- All ramps/platforms/gates align to a 1-meter grid where practical.
- Ramp "up" direction is +X rotation (pitch) so the penguin rides up the sloped +Z face.
- Penguin reference: `scenes/player/penguin.tscn` (CapsuleShape3D radius 0.3, height 0.9).
- Collision convention: `StaticBody3D` root, `collision_layer = 2` (World), `collision_mask = 1` (Player). Decorative-only assets use layer 3 / mask 0.

## Material library — `assets/environments/materials/`

| File | Type | Albedo | Key traits | Used by |
|------|------|--------|------------|---------|
| `env_snow.tres` | StandardMaterial3D | #EBF8FF | matte, rough 0.85 | snow terrain, snow caps |
| `env_ice.tres` | StandardMaterial3D | #C7EBFF (alpha 0.85) | smooth, rough 0.25, alpha blend | ramps, ice cliff, waterfall |
| `env_ice_deep.tres` | StandardMaterial3D | #42A6F5 (alpha 0.9) | deeper ice, rough 0.3 | triangular ramp, halfpipe |
| `env_rock.tres` | StandardMaterial3D | #CFDC E0 | rough rock, rough 0.9 | mountain formation |
| `env_wood.tres` | StandardMaterial3D | #8D6E63 | matte wood, rough 0.95 | cabin, tree trunk |
| `env_pine.tres` | StandardMaterial3D | #14995A | matte pine, rough 0.95 | tree foliage |
| `env_crystal.tres` | StandardMaterial3D | #00ABC2 (alpha 0.7) | emissive 0.6, alpha blend | ice crystals |
| `env_metal.tres` | StandardMaterial3D | #8FA1B0 | metallic 0.8, rough 0.35 | gates, flag pole |
| `env_sign.tres` | StandardMaterial3D | #FFB880 | emissive 0.4 | signs, banners |
| `env_glow.tres` | StandardMaterial3D | #00ABC2 | emissive 1.5 | waterfall glow, finish line |

## Mesh assets — `assets/environments/meshes/`

### Ramps (`meshes/ramps/`)

| File | Root node | Approx size (m) | Material | Collision | Usage |
|------|-----------|-----------------|----------|-----------|-------|
| `straight_ramp.tscn` | StaticBody3D | 6w × 12d × 0.4t, -22° slope | env_ice | BoxShape matching visual | Main straight surf ramp |
| `triangular_ramp.tscn` | StaticBody3D | 5w × 10d × 0.4t, -38° slope | env_ice_deep | BoxShape matching visual | Steeper wedge ramp |
| `curved_ramp.tscn` | StaticBody3D | 6w × 12d (3 segments), -10→-34° | env_ice | BoxShape (single) | Gentle arc / transition |
| `halfpipes.tscn` | StaticBody3D | two 6w×10d ramps, ±30°, 2m gap | env_ice_deep | two BoxShapes | Halfpipe / transfer pair |
| `transfer_ramp.tscn` | StaticBody3D | 4w × 6d × 0.3t, -15° slope | env_ice | BoxShape matching visual | Small gap jump ramp |

### Terrain (`meshes/terrain/`)

| File | Root node | Approx size (m) | Material | Collision | Usage |
|------|-----------|-----------------|----------|-----------|-------|
| `snow_terrain.tscn` | StaticBody3D | 120×120 plane | env_snow | BoxShape 120×1×120 | Base ground plane |
| `narrow_platform.tscn` | StaticBody3D | 1.4×1.4×0.4 | env_ice | BoxShape matching visual | Precision landing pad |
| `mountain_formation.tscn` | StaticBody3D | cone 16r × 24h + snow cap | env_rock + env_snow | ConeShape 16r × 24h | Background mountain mass |
| `ice_cliff.tscn` | StaticBody3D | 20w × 30h × 4d | env_ice_deep | BoxShape matching visual | Vertical ice wall |
| `frozen_waterfall.tscn` | StaticBody3D | 3w × 20h × 2d (+glow) | env_ice + env_glow | BoxShape 3×20×2 | Decorative frozen cascade |

### Decoration (`meshes/decoration/`)

| File | Root node | Approx size (m) | Material | Collision | Usage |
|------|-----------|-----------------|----------|-----------|-------|
| `ice_crystals.tscn` | Node3D | cluster ~1.2w × 1.6h | env_crystal | none (visual only) | Environmental decoration |
| `pine_tree.tscn` | Node3D | ~0.44w × 4.4h | env_wood + env_pine | none (visual only) | Forest decoration |
| `wooden_cabin.tscn` | StaticBody3D | 4w × 4.5h × 4d | env_wood + env_ice | BoxShape 4×3×4 | Alpine cabin (collidable) |
| `flags_and_signs.tscn` | Node3D | pole 4h, flag 1.4×0.9 | env_metal + env_sign | none (visual only) | Course signage |
| `starting_gate.tscn` | StaticBody3D | 4w × 4h arch | env_metal + env_sign | none (layer 3, mask 0) | Run start gate |
| `finish_gate.tscn` | StaticBody3D | 4w × 4h arch + glow line | env_metal + env_sign + env_glow | none (layer 3, mask 0) | Run finish line |

## Lighting / environment presets — `assets/environments/lighting/`

| Scene file | Environment .tres | Sky color | Sun energy | Sun color | Intended mountain |
|------------|-------------------|-----------|------------|-----------|-------------------|
| `sunny_alpine.tscn` | `env_sunny_alpine.tres` | #B7E0FB | 1.1 | warm white #FFF8E6 | Rookie Ridge |
| `frozen_pine_forest.tscn` | `env_frozen_forest.tres` | #C6F2E8 | 0.7 | cool white #CDE4FF | Flipper Forest |
| `blue_crystal_cavern.tscn` | `env_blue_crystal_cavern.tres` | #B3E5FC | 0.3 | pale blue #9CC8FF | Glacier Valley |
| `stormy_mountain_pass.tscn` | `env_stormy_pass.tres` | #FFE0B2 | 0.5 | warm orange #FFCC99 | Avalanche Alley |
| `floating_glaciers.tscn` | `env_cloudbreaker.tres` | #E0CAF0 | 0.9 | pink-white #FFD8FF | Cloudbreaker |
| `cosmic_aurora.tscn` | `env_cosmic_aurora.tres` | #CFD8DC | 0.15 | dim blue #8099CC | Absolute Zero |

Each preset scene instances a `WorldEnvironment` + `DirectionalLight3D`. Only one lighting preset should be active per map.

## Showcase scene

`scenes/maps/asset_showcase.tscn` — displays every asset above instanced in one view, lit by `sunny_alpine.tscn`. Intended for artist/QA visual inspection of scale, materials, and collision placement.

## Integration notes

- All assets referenced by `res://` relative paths only; no machine-specific paths.
- No modification to `systems/movement/surf_movement_controller.gd`.
- Assets are `PackedScene`-instancable; drop into any `scenes/maps/*.tscn` course scene.
- Decorative-only assets (crystals, pine, flags/signs, gates) carry no player-relevant collision; gates use layer 3/mask 0 so they never block movement.
- To add an asset to a course: instance its `.tscn`, position/rotate as needed, optionally add an `Area3D` trigger for start/finish detection.

## Limitations / unverified

- Visual inspection via Godot editor render was not performed in this headless environment; asset appearance (material values, proportions) should be confirmed by opening `scenes/maps/asset_showcase.tscn` in the Godot 4.8 editor.
- Curved ramp uses a single-box collision approximation over a 3-segment visual arc; adequate for prototype, revisit for production courses.
- No LOD/occlusion; geometry is low-complexity by design (well within 60 FPS target).
