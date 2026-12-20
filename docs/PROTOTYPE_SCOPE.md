# Prototype Scope — Penguin Peaks

**Title:** Penguin Peaks
**Engine:** Godot 4 (Typed GDScript)
**Phase:** First playable prototype
**Goal:** A playable vertical slice validating core surf movement, course flow, timing, restart, and basic cosmetic progression.

## 1. Prototype contents (confirmed)

| Element | Specification |
|---------|---------------|
| Penguin | One protagonist (default skin, goggles, scarf) |
| Courses | Three courses, different difficulties (Easy / Medium / Hard) |
| Environment theme | One theme: Rookie Ridge (gentle alpine slopes, day) |
| Timing | Local run timer, start-to-finish |
| Restart | Instant restart always available |
| Records | Local best time per course/difficulty |
| Ghost | Personal-best ghost replay (local) |
| Cosmetics | Default + one unlockable cosmetic (Fish-purchased, direct) |
| Currency | Fish earned per run |
| Medals | Bronze/Silver/Gold per course/difficulty |
| Platform | Windows desktop |
| Online | None (offline-only) |

## 2. Out of scope for prototype (deferred to commercial release)

- All other five mountains (Flipper Forest, Glacier Valley, Avalanche Alley, Cloudbreaker, Absolute Zero).
- Additional courses beyond the three.
- Ice Crates (crate system deferred; Fish direct purchase only in prototype).
- Full cosmetic shop (one unlockable only).
- Online leaderboards, Steam integration, friend ghosts.
- Easy–Insane difficulty spectrum (prototype: Easy/Medium/Hard only).
- Pay-to-win or paid loot boxes (never planned).
- Remappable controls, accessibility options (deferred but noted).
- Achievements beyond local medals (deferred).

## 3. Prototype acceptance criteria

- [ ] One penguin controllable with belly-slide and air movement.
- [ ] Three playable courses (Easy/Medium/Hard) on Rookie Ridge theme.
- [ ] Run timer starts at launch, stops at finish line.
- [ ] Instant restart resets run immediately with no penalty beyond time.
- [ ] Local best time stored per course/difficulty.
- [ ] Ghost replay of personal best available.
- [ ] One unlockable cosmetic purchasable with Fish.
- [ ] Medals awarded by par time (Bronze/Silver/Gold).
- [ ] Game runs at 60 FPS stable on target hardware.
- [ ] Fully offline; no network calls.

## 4. Prototype non-goals (explicitly not building)

- No alternative engine or duplicate project.
- No external dependencies without documented justification.
- No machine-specific hardcoded paths.
- No paid mechanics, loot boxes, or microtransactions.
- No narrative cutscenes or dialogue.

## 5. Transition criteria to vertical slice

- Prototype acceptance criteria met.
- Movement model validated as fun and repeatable (playtest sign-off).
- Core loop (run → time → restart → improve) verified engaging.
