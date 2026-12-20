# Character Design — Penguin Peaks

**Title:** Penguin Peaks
**Character:** The Rookie (protagonist)
**Engine:** Godot 4.8 stable (Typed GDScript)
**Workflow:** Native Godot primitives (Blender not available — see limitations)

## 1. Character concept

**The Rookie** — confident, slightly mischievous penguin protagonist.

| Attribute | Description |
|-----------|-------------|
| Build | Slightly chubby, rounded silhouette |
| Coloration | Black back/flippers, white belly/face, orange feet and beak |
| Accessories | Aviator goggles (forehead), red scarf (neck) |
| Personality | Confident, mischievous, expressive without dialogue |
| Motion | Cute when stationary, graceful at high speed |

## 2. Model architecture

### Collider (authoritative)
- `scenes/player/penguin.tscn` root: `CharacterBody3D` with `SurfMovementController` script
- Collision: `CapsuleShape3D` (radius 0.3, height 0.9), layer 1 / mask 1
- The collider is the sole authority for movement and physics

### Visuals (purely cosmetic)
- `assets/characters/rookie/rookie_visuals.tscn` — mesh hierarchy built from Godot primitives
- Instanced as `Visuals` child of the penguin root
- Visual transforms are driven by `PenguinAnimationController` only — never write to physics

### Separation guarantee
The visual mesh is a child of the collider but is animated independently. The `SurfMovementController` never reads visual transform for physics calculations, and the animation controller never modifies `velocity`, `movement_state`, or any physics property.

## 3. Mesh hierarchy (rookie_visuals.tscn)

| Node | Mesh | Material | Role |
|------|------|----------|------|
| BodyRoot | — | — | Visual root (independent transform) |
| Body | Sphere | Penguin Black | Chubby body (scale 1.0, 0.75, 1.15) |
| Belly | Sphere | Penguin White | White belly patch |
| Head | Sphere | Penguin White | Head |
| HeadCap | Sphere | Penguin Black | Black head cap |
| Beak | Cone | Penguin Orange | Beak |
| EyeL / EyeR | Sphere | Penguin Eye | Eyes |
| EyeLWhite / EyeRWhite | Sphere | Penguin White | Eye whites |
| FlipperL / FlipperR | Sphere | Penguin Black | Flippers (rigged) |
| FootL / FootR | Box | Penguin Orange | Feet (rigged) |
| GoggleAttach | Node3D | — | Goggles attachment point |
| ScarfAttach | Node3D | — | Scarf attachment point |
| AnimationPlayer | — | — | Animation playback |

Scale: 1 Godot unit = 1 meter. Penguin height ~0.9m (capsule height).

## 4. Cosmetic attachment system

| Cosmetic | Scene file | Attachment point | Type |
|----------|------------|-----------------|------|
| Goggles | `assets/characters/cosmetics/goggles.tscn` | `BodyRoot/GoggleAttach` | Head accessory |
| Scarf | `assets/characters/cosmetics/scarf.tscn` | `BodyRoot/ScarfAttach` | Neck accessory |

Attachments are instantiated at `_ready()` and parented to their attachment nodes. They follow the attachment point transform automatically. New cosmetics follow the same pattern: create a `.tscn` with root `Node3D`, instance it, parent to the appropriate attach node.

## 5. Animations

All animations are code-driven in `systems/movement/penguin_animation_controller.gd` (no external animation files, no Blender required).

| Animation | Trigger | Description |
|-----------|---------|-------------|
| Idle | Default state | Gentle bobbing, subtle flipper drift |
| Blink | Periodic (~2-5s) | Eyes close briefly |
| Waddle | Ground, slow speed | Side-to-side body sway with flipper movement |
| Run | Ground, fast speed | Faster waddle cycle |
| Jump | Jump input | One-shot squash-and-stretch |
| Belly Slide | Surf state | Body horizontal (-90° X), flippers out |
| Surf Lean Left | Surf, turn left | Body leans -12° Z, left flipper out |
| Surf Lean Right | Surf, turn right | Body leans +12° Z, right flipper out |
| Airborne Flap | Air, flap input | Rapid flipper flapping (charming, visual only) |
| Air Strafe Lean | Air, moving fast | Body leans with air input direction |
| Falling | Air, falling fast | Tucked pose, slight rotation |
| Landing | Land trigger | One-shot impact compression |
| Perfect Landing | Perfect land trigger | Clean, minimal compression pose |
| Crash Tumble | Crash trigger | Continuous forward roll |
| Celebration | Finish trigger | Flipper raise + body bounce |
| Goggles Adjust | Manual trigger | Flipper touches goggles |

Animation controller reads `SurfMovementController.movement_state`, `velocity`, and `grounded` each frame. Blending between animations uses `blend_weight` interpolation.

## 6. Scarf motion

The scarf uses a lightweight sine-wave rotation effect on the scarf attachment node when horizontal speed exceeds 300 units/s. No cloth simulation — purely visual, zero performance cost.

## 7. Future character variants

| Variant | Species | Theme |
|---------|---------|-------|
| The Rebel | Rockhopper | Spiky head feathers |
| The Emperor | Emperor | Larger, regal |
| The Little Blue | Little Blue | Smaller, blue-tinted |
| The Punk | Macaroni | Yellow crest, attitude |
| The Cosmonaut | Generic | Astronaut helmet, suit |

All variants share:
- The same rig structure (identical node names)
- Identical competitive movement capabilities (no stat differences)
- The same cosmetic attachment system

## 8. Showcase scene

`scenes/player/character_showcase.tscn` — displays the Rookie on a display stand with keyboard-driven animation preview:

| Key | Animation |
|-----|-----------|
| 1 | Idle |
| 2 | Waddle |
| 3 | Run |
| 4 | Jump |
| 5 | Belly Slide |
| 6 | Surf Lean Left |
| 7 | Surf Lean Right |
| 8 | Airborne Flap |
| 9 | Air Strafe Lean |
| 0 | Falling |
| - | Landing |
| + | Perfect Landing |
| C | Crash Tumble |
| X | Celebration |
| G | Goggles Adjust |
| Space | Jump |
| R | Reset to Idle |

## 9. Materials

| File | Albedo | Use |
|------|--------|-----|
| penguin_black.tres | #1E1E29 | Body, flippers, head cap |
| penguin_white.tres | #EBF4FF | Belly, head, eye whites |
| penguin_orange.tres | #FF8C0C | Beak, feet |
| penguin_scarf.tres | #E61010 | Scarf |
| penguin_goggle.tres | #262633 | Goggles |
| penguin_eye.tres | #0A0A14 | Eye pupils |

## 10. Limitations

- **No Blender available** — character mesh is built from Godot primitives (spheres, boxes, cones, cylinders). This is a valid native Godot placeholder, not a production rigged model.
- **No AnimationPlayer resources** — animations are code-driven via direct transform manipulation. A full AnimationPlayer-based system can be migrated later when art assets are available.
- **No facial blend shapes** — blinking uses eye scale; expressions are limited to what primitives can convey.
- Visual appearance should be validated in the Godot 4.8 editor by opening `scenes/player/character_showcase.tscn`.

## 11. Integration contracts

- Animation controller reads movement state only — never modifies physics
- Cosmetic nodes use layer 3 / mask 0 (never block movement)
- All file references use `res://` relative paths
- No external dependencies
