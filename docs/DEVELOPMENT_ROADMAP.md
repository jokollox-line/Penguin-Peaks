# Development Roadmap — Penguin Peaks

**Title:** Penguin Peaks
**Engine:** Godot 4 (Typed GDScript)
**Scope:** Phase plan, technical constraints, dependencies, acceptance criteria.

## 1. Technical constraints

- Godot 4, Typed GDScript only.
- Native Godot nodes, scenes, resources, signals.
- No external dependencies without documented justification (see DECISION_REGISTER D10).
- No machine-specific hardcoded paths.
- Offline-first architecture.
- Deterministic physics required for replays/ghosts.
- Exactly one authoritative Godot project; no duplicate or competing implementation.

## 2. Development dependencies

| Dependency | Source | Justification | Status |
|------------|--------|---------------|--------|
| Godot 4 engine | godotengine.org | Core engine | To be installed |
| Typed GDScript | Built-in | Language mandate | Built-in |
| Fonts (display/UI) | TBD | Typography | Proposed — needs licensing |
| Audio (music/SFX) | TBD | Sound design | Proposed — to be created |
| 3D models (penguin, ramps, environment) | TBD | Art assets | Proposed — to be created |

## 3. Phases

### Phase 0 — Design & Planning (current)
**Deliverables:**
- docs/GAME_DESIGN_BIBLE.md
- docs/ART_DIRECTION.md
- docs/GAMEPLAY_SPECIFICATION.md
- docs/PROTOTYPE_SCOPE.md
- docs/DECISION_REGISTER.md
- docs/DEVELOPMENT_ROADMAP.md

**Acceptance criteria:**
- All six docs exist.
- Confirmed vs proposed decisions distinguished (DECISION_REGISTER.md).
- No gameplay code implemented.
- Creative Director sign-off on design bible.

### Phase 1 — Prototype (first playable)
**Scope (see docs/PROTOTYPE_SCOPE.md):**
- One penguin, three courses (Easy/Medium/Hard), one theme (Rookie Ridge).
- Local timing, instant restart, local best, ghost PB, medals, one unlockable cosmetic, Fish economy.

**Acceptance criteria:**
- [ ] Prototype acceptance criteria from docs/PROTOTYPE_SCOPE.md all met.
- [ ] Movement model playtested and validated as fun/repeatable.
- [ ] Game runs 60 FPS stable on target hardware.
- [ ] Fully offline.
- [ ] No external dependencies added without documentation.

### Phase 2 — Vertical slice
**Scope:**
- One full mountain (all difficulties), medal system, ghost PB, cosmetic shop with Fish direct purchases, UI/menus.

**Acceptance criteria:**
- [ ] Full mountain playable end-to-end across all difficulties.
- [ ] Medal + ghost PB system functional.
- [ ] Cosmetic shop with at least 3 unlockables purchasable via Fish.
- [ ] Main menu, course select, pause, results screens.
- [ ] Playtest sign-off on core loop and progression feel.

### Phase 3 — Commercial release (Steam)
**Scope:**
- All six mountains, multiple courses each.
- Full cosmetic shop, Ice Crates, Fish economy.
- Online leaderboards, friend ghosts, Steam integration.
- Achievements, cloud saves.

**Acceptance criteria:**
- [ ] All six mountains shipped.
- [ ] Steam integration verified (leaderboards, achievements, cloud).
- [ ] Ice Crates + Fish economy live, no paid loot boxes.
- [ ] Performance targets met (60 FPS stable, 144 FPS target).
- [ ] Accessibility: remappable controls, colour-blind UI.
- [ ] Store page and build pipeline ready.

## 4. Definition of done (per phase)

A phase is complete only when:
- Its deliverables exist.
- Its acceptance criteria are satisfied.
- Integration requirements are documented.
- All executable tests available in the environment have been run.
- A playable baseline is maintained.

## 5. Open blockers

- Godot 4 not yet confirmed installed in this environment.
- No art/audio assets created yet (all proposed).
- No playtest conducted yet (movement model unvalidated).

## 6. Handover notes for technical architect

- Build the prototype in one Godot 4 project.
- Use Typed GDScript throughout.
- Implement movement as small, reusable components (physics separate from presentation/input/UI).
- Keep gameplay parameters in typed Godot Resources.
- Ensure deterministic physics for ghost replays.
- Do not add external dependencies without documented justification.
- Maintain offline-first architecture; no network in prototype.
- Acceptance criteria above must be met before handing off to the next phase.
