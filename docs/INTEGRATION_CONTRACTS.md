# Integration Contracts — Penguin Peaks

**Purpose:** Define the interfaces each development department must honor when integrating work into the single authoritative Godot project.  
**Principle:** Native Godot nodes, scenes, resources, signals. No custom engine, no DI framework, no alternative project.

## 1. Shared integration rules

- One project only: `project.godot` is authoritative; `main_scene = res://scenes/hub/main.tscn`.
- Typed GDScript only; descriptive identifiers.
- No hardcoded machine-specific paths; use `res://` and `user://`.
- No external dependencies without documented justification (see DECISION_REGISTER D10).
- All configurable gameplay parameters live in typed Godot `Resource` files.
- Communication via Godot signals and `@onready` node references (`$Node`).
- Physics, presentation, input, persistence, UI remain separated.
- Cosmetic code never modifies collision geometry or movement.
- Offline-first; no network calls in prototype.

## 2. Department contracts

### Gameplay / Movement — `systems/movement/`
**Provides:** Movement physics components for the penguin (surf physics, air acceleration, ground friction).
**Consumes:** Player input actions (`move_forward/backward/left/right`, `jump`, `flap`) from project Input Map; physics parameters from `resources/physics/`.
**Contract:**
- Movement applied through Godot physics nodes (`CharacterBody3D`/`RigidBody3D`), never by bypassing the physics server.
- All tunable values exposed as `Resource` properties (not magic numbers).
- Deterministic under fixed 60 Hz physics timestep.
- No pay-to-win stats; all penguins identical movement.

### Camera — `systems/camera/`
**Provides:** Follow / Surf / Replay camera modes.
**Consumes:** Player transform from movement system.
**Contract:**
- Camera modes as `Node3D` spring-arms or `Camera3D` children.
- Never clips through terrain (engine collision shapes or raycast guard).
- Driven purely by transform; no influence on physics or movement.

### Timing — `systems/timing/`
**Provides:** Run timer (start→finish), par time, checkpoint timing.
**Consumes:** Start gate / finish line area signals from map scenes.
**Contract:**
- Emits `run_started()`, `run_finished(time: float)`, `checkpoint_reached(time: float)`.
- Times stored as `float` seconds; compared against `GameManager.get_best_time()`.
- Deterministic; no random time manipulation.

### Replay / Ghost — `systems/replay/`
**Provides:** Ghost recording and deterministic playback.
**Consumes:** Player input/state each physics tick.
**Contract:**
- Records input + state at fixed timestep.
- Playback reads recorded state; does not write to live game state.
- Requires deterministic physics (60 Hz fixed timestep).
- Ghost collisions disabled (mask bit 4).

### Progression — `systems/progression/`
**Provides:** Medal thresholds, Fish awards, unlock logic.
**Consumes:** Finish time from timing system; course/difficulty identity.
**Contract:**
- Calls `GameManager.award_fish(amount)` and `GameManager.record_best_time(course, difficulty, time)`.
- Medals: Bronze/Silver/Gold by par time.
- No paid mechanics; Fish earned only.

### Inventory — `systems/inventory/`
**Provides:** Cosmetic equip/unequip state.
**Consumes:** Cosmetic Resources from `resources/cosmetics/`.
**Contract:**
- Cosmetics: skins, goggles, scarves, trails, flap effects.
- Zero impact on collision geometry or movement.
- Unlock state persisted via `GameManager` save (fish + unlock flags).
- Direct purchase (prototype); Ice Crates deferred.

### Persistence — `systems/persistence/`
**Provides:** `GameManager` (application state + versioned save), `SceneTransition`.
**Consumes:** State change requests from all departments.
**Contract:**
- Single source of runtime state: `current_state`, `current_course`, `current_difficulty`, `fish`, `local_best_times`.
- Save file: `user://penguin_peaks_save.json`, versioned (`SAVE_VERSION = 1`).
- `SceneTransition.change_scene(path)` / `reload_current_scene()` is the only scene-navigation entry point.
- Instant restart via `reload_current_scene()`.

### UI — `scenes/ui/`
**Provides:** HUD, menus, results screens.
**Consumes:** `GameManager` signals (`state_changed`, `fish_changed`, `best_time_updated`).
**Contract:**
- Reads state only; never writes game logic state directly.
- Requests scene changes via `SceneTransition`.
- High-contrast, colour-blind friendly (proposed; validated in prototype).

### Art — `assets/*`
**Provides:** Models, textures, audio, animations.
**Consumes:** Scene/resource references from scenes/hub, scenes/maps, scenes/player.
**Contract:**
- Imported via Godot `.import/`; referenced by `res://` path.
- Animation rigs shared across penguin variants (competitive parity).
- Cosmetic animations visual-only.

### QA / Testing — `tests/`
**Provides:** Headless validation scripts.
**Consumes:** Built project via `Godot.exe --path . --headless`.
**Contract:**
- Native GDScript assertions; no disabled/fake tests.
- Claims of "tested" only after actual execution (rule 14).

## 3. Integration workflow for a new department

1. Inspect `docs/TECHNICAL_ARCHITECTURE.md` and this file.
2. Place code under the assigned `systems/*` or `scenes/*` directory.
3. Expose tunables as `Resource` files under `resources/*`.
4. Wire to `GameManager`/`SceneTransition` via signals; never bypass them.
5. Add scene/resource references using `res://` paths only.
6. Validate: project imports, main scene launches, no script parse errors.
7. Document any new interface in this file before merging.

## 4. What must NOT be introduced

- Custom engine or duplicate Godot project.
- Networking backend (offline-first prototype).
- Dependency injection / service-locator framework beyond Godot autoload/singletons.
- Unnecessary abstraction layers.
- Paid mechanics, pay-to-win, paid randomised loot boxes.
- Empty exception handling or disabled tests.

## 5. Acceptance gate for integration

- Project imports in Godot 4.8 stable without errors.
- Main scene launches.
- No GDScript parse errors.
- Single authoritative entry point intact.
- New department's work reachable through existing contracts without creating alternative projects.
