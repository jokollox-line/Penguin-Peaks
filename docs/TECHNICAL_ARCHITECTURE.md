# Technical Architecture — Penguin Peaks

**Title:** Penguin Peaks
**Engine:** Godot 4.8.stable (official)
**Language:** Typed GDScript
**Platform:** Windows desktop (initial), Steam (future)
**Project file:** project.godot (single authoritative project)
**Entry point:** res://scenes/hub/main.tscn

## 1. Engine version selection

- Installed runtime: Godot 4.8.stable.official (6b1d9928d) at `C:\Users\daniw\OneDrive\Desktop\Godot_v4.8-stable_win64.exe`.
- Selected stable engine version: **Godot 4.8 stable**.
- No engine features assumed beyond Godot 4.8 stable core (Typed GDScript, native nodes/scenes/resources/signals, Forward+ renderer, built-in physics, FileAccess/JSON persistence).
- No custom engine, no alternative engine, no duplicate project.

## 2. Project structure and directory responsibilities

| Directory | Responsibility |
|-----------|----------------|
| `assets/characters/` | Penguin character models, rigs, animation libraries |
| `assets/environments/` | Mountain themes, skyboxes, environment art |
| `assets/cosmetics/` | Skins, goggles, scarves, trails, flap effects |
| `assets/audio/` | Music, SFX, environmental audio (imported) |
| `assets/textures/` | Textures, atlas textures, icon |
| `scenes/player/` | Player character scenes and camera rigs |
| `scenes/maps/` | Course scenes (ramps, checkpoints, finish lines) |
| `scenes/hub/` | Main entry scene, menu, shell |
| `scenes/ui/` | HUD, menus, results screens |
| `systems/movement/` | Movement physics components (surf physics, air acceleration) |
| `systems/camera/` | Follow/surf/replay camera modes |
| `systems/timing/` | Run timer, par time, checkpoint timing |
| `systems/replay/` | Ghost recording and deterministic playback |
| `systems/progression/` | Medals, Fish, unlock logic |
| `systems/inventory/` | Cosmetic inventory and equip state |
| `systems/persistence/` | GameManager (application state), SceneTransition, save/load |
| `resources/physics/` | Physics material and surf-physics config Resources |
| `resources/courses/` | Course configs, par times, difficulty tiers (Resources) |
| `resources/cosmetics/` | Cosmetic item Resources (unlockable data) |
| `tests/` | Headless validation scripts and unit tests |
| `docs/` | Design and technical documentation |

Exactly one authoritative Godot project exists (project.godot). No alternative or competing project is created.

## 3. Main game entry scene

- `res://scenes/hub/main.tscn` is the project `main_scene` in project.godot.
- Root node `Main` with script `scenes/hub/main.gd` (class `Main`).
- Holds `GameManager` (application state + versioned save) and `SceneTransition` (scene changes/reloads).
- Minimal bootable UI label confirms the project opens and runs.

## 4. Scene transition management

- `SceneTransition` (class_name) in `systems/persistence/scene_transition.gd`.
- `change_scene(path: String)` → `get_tree().change_scene_to_file(path)`.
- `reload_current_scene()` → reloads `get_tree().current_scene.scene_file_path` (instant restart).
- Single point for all scene navigation; departments call this rather than changing scenes directly.

## 5. Input Map configuration

Configured in project.godot `[input]`:
- `move_forward` (W), `move_backward` (S), `move_left` (A), `move_right` (D)
- `jump` (Space), `flap` (F), `restart` (R), `pause` (Esc)
- Default UI actions (`ui_accept`, `ui_cancel`, `ui_up`, `ui_down`, `ui_left`, `ui_right`) retained from engine defaults.
- No machine-specific paths; all logical actions.

## 6. Minimal application state management

- `GameManager` (class_name) in `systems/persistence/game_manager.gd`, autoloaded via main scene.
- `GameState` enum: MENU, IN_GAME, PAUSED, RESULTS.
- Tracks: current_state, current_course, current_difficulty, fish, local_best_times.
- Signals: `state_changed`, `fish_changed`, `best_time_updated`.
- Persists to `user://penguin_peaks_save.json`.

## 7. Typed resource conventions

- All gameplay configuration stored as typed Godot `Resource` subclasses (`.tres`).
- Physics materials: `resources/physics/`
- Course configs: `resources/courses/` (par time, difficulty tier, map path)
- Cosmetic items: `resources/cosmetics/` (id, display_name, unlock_cost, slot)
- Resources loaded via `preload`/`load`; no hardcoded absolute paths.

## 8. Collision layers and masks

Layer convention (3D physics):
- Layer 1: Player (penguin collider)
- Layer 2: World (ramps, terrain, checkpoints, finish)
- Layer 3: Cosmetic-only / visual triggers (never affects movement)
- Layer 4: Ghost replay (read-only collisions for playback)

Masks:
- Player collides with World (mask bit 2).
- Ghost collides with nothing (read-only visual playback).
- Cosmetic triggers on dedicated layer, filtered in code.

## 9. Physics tick configuration

- `physics/common/physics_fps = 60` (deterministic fixed timestep).
- `physics/common/max_physics_steps_per_frame = 8` (spiral-of-death protection).
- 3D gravity default `Vector3(0, -980, 0)`; tuned per-course via physics Resources.
- Deterministic physics required for ghost/replay consistency.

## 10. Rendering and performance defaults

- Rendering method: `forward_plus` (Godot 4.8 default, modern desktop).
- Window: 1280x720, resizable, vsync enabled, title "Penguin Peaks".
- Target: 60 FPS stable, 144 FPS target on mid-range hardware.
- Audio mix rate 48000 Hz, block size 512.
- No LOD/occlusion culling configured yet (deferred to vertical slice; mountain geometry simple in prototype).

## 11. Versioned local save architecture

- Save file: `user://penguin_peaks_save.json`.
- Format: JSON with `version` field (current `SAVE_VERSION = 1`).
- On load, version mismatch → save ignored (migration hook point).
- Stores: fish, local_best_times keyed by `course|difficulty`.
- `GameManager.save_game()` / `_load_save()`.
- Offline-only; no network save.
- Migration: future versions bump SAVE_VERSION and add upgrade logic in `_load_save`.

## 12. Debugging and developer tools

- `settings/stdout/verbose_output=true` in project.godot.
- `GameManager` prints state transitions to stdout.
- Instant restart bound to `restart` (R) in main scene `_input`.
- No disabled tests, no empty exception handling, no fake implementations.
- Debug draw toggle deferred (prototype).

## 13. Headless validation and test execution

- Godot can run headless: `Godot.exe --path . --headless --quit-after-import`.
- `tests/` directory reserved for headless validation scripts.
- CI (`.github/workflows/validation.yml`) runs `--import` and headless load on Windows.
- No test framework assumed; native GDScript assertions used where tests are added.

## 14. Windows export configuration

- `export_presets.cfg`: Windows Desktop preset, binary `Penguin Peaks.exe`.
- Export via Godot editor Project → Export → Windows Desktop.
- No machine-specific paths; export templates managed by Godot.
- Steam deployment deferred to commercial release phase.

## 15. Git ignore and asset management rules

- `.gitignore` excludes `.import/`, builds (`*.exe`, `build/`, `export/`), OS files, `user_data/`, `saves/`, logs.
- Source-controlled: `project.godot`, `export_presets.cfg`, scenes, scripts, resources, docs.
- Binary assets (models, textures, audio) stored in `assets/`; LFS recommended but not required for prototype.
- No committed build artifacts or editor metadata.

## 16. GitHub Actions validation configuration

- `.github/workflows/validation.yml`: on push/PR to main.
- Installs Godot 4.8 stable on windows-latest.
- Runs `--import` and headless load check.
- Fails on import errors (gate for subsequent departments).

## 17. Interfaces between development departments

| Department | Integration point | Contract |
|------------|-------------------|----------|
| Gameplay / Movement | `systems/movement/` | Expose typed physics parameters as Resources; apply forces via Godot physics nodes only |
| Camera | `systems/camera/` | Camera modes as Node3D spring-arms; driven by player transform |
| Timing | `systems/timing/` | Run start/stop signals; `GameManager.record_best_time()` |
| Replay | `systems/replay/` | Deterministic input/state recording; playback via `SceneTransition` |
| Progression | `systems/progression/` | Medal/Fish logic calls `GameManager.award_fish()` / `record_best_time()` |
| Inventory | `systems/inventory/` | Cosmetic equip state; zero effect on collision/movement |
| Persistence | `systems/persistence/` | `GameManager` + `SceneTransition` singletons; versioned JSON save |
| UI | `scenes/ui/` | Reads `GameManager` signals; never writes game state directly |
| Art | `assets/*` | Imported via `.import/`; referenced by scene/resource paths |

No dependency injection framework; communication via Godot signals and direct node references (`@onready`, `$Node`).

## 18. Validation acceptance criteria

- Godot imports `project.godot` successfully (no import errors).
- Main scene `res://scenes/hub/main.tscn` launches.
- No GDScript parsing errors.
- One authoritative entry point (project.godot main_scene).
- Directory responsibilities documented (this file).
- Departments can integrate without creating alternative projects.

## 19. Known limitations / blockers

- Godot 4.8 stable must be installed to run/validate; verified present locally.
- No art/audio assets created yet (placeholders only).
- No movement/camera/timing implementation yet (design phase complete; prototype next).
- No test framework integrated yet (native assertions placeholder).
