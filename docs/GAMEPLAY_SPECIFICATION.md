# Gameplay Specification — Penguin Peaks

**Title:** Penguin Peaks
**Engine:** Godot 4 (Typed GDScript)
**Scope:** Design specification only — no implementation in this phase.

## 1. Movement philosophy (proposed, requires playtesting)

Penguin Peaks uses Source-engine surf-inspired movement:
- Velocity is preserved across surfaces; low ground friction on ice.
- Air acceleration is directional and momentum-dependent: the player steers into/against velocity to gain or shed speed.
- Belly-sliding on ground; airborne the penguin flaps flippers — visual feedback only, no lift, no powered flight.
- All penguin characters share identical competitive movement capabilities.
- Cosmetic animations never modify collision geometry or movement.
- Instant restart always available; no respawn penalty other than time loss.

**Status:** Proposed. Must be validated with a whitebox movement prototype before course production.

## 2. Player controls (proposed)

| Action | Keyboard | Gamepad | Notes |
|--------|----------|---------|-------|
| Move / steer | W A S D | Left stick | Ground belly-slide and air strafe |
| Jump / launch | Space | A / Cross | Ramps and start gate |
| Flap (visual) | F | X / Square | Cosmetic only |
| Instant restart | R | Y / Triangle | Resets run immediately |
| Pause | Esc | Start / Options | Menu |

Remappable controls proposed for accessibility.

## 3. Camera modes

- **Follow (default):** Third-person spring-arm behind penguin; smooth lag; terrain-aware to avoid clipping.
- **Surf cam:** Lower, tighter angle for high-speed runs.
- **Replay cam:** Fixed cinematic angles for ghost/record playback.

## 4. Physics and timing

- Godot built-in physics (RigidBody/CharacterBody as appropriate — to be decided in prototype).
- Fixed timestep for deterministic replays and ghosts.
- Run timer: start at launch, stop at finish line trigger.
- Local best time stored per course/difficulty.
- Ghost: deterministic playback of player input/state for PB.

## 5. Course design principles

- Deterministic layout; no random gameplay advantages.
- Elements: start gate, ramps, ice surfaces, air gaps, boost pads, checkpoints, finish line.
- Clear readability of ramp edges and landing zones at speed.
- Three difficulty variants per course in prototype; Easy–Insane at release.
- Repeatable lines; skill expression via line choice and momentum management.

## 6. Difficulty tiers

| Tier | Proposed characteristics |
|------|--------------------------|
| Easy | Wide ramps, generous air time, forgiving landings, lenient par |
| Medium | Narrower ramps, tighter turns, reduced air time |
| Hard | Precision gaps, momentum-critical links, strict par |
| Expert | One-error runs, frame-tight links, minimal par margin |
| Insane | World-record pacing, no forgiveness |

**Status:** Ramp geometry and par times require per-course playtesting.

## 7. Progression and economy

- **Fish:** Earned per run based on medal/time; spent on direct cosmetic purchases.
- **Ice Crates:** Earned via milestones (medals, completions); opened for random cosmetic pull; free, earnable only, never sold.
- **Medals:** Bronze / Silver / Gold / Platinum per course/difficulty by par time.
- **Cosmetics:** Skins, goggles, scarves, trails, flap effects — cosmetic only, zero movement impact.
- No pay-to-win; no paid randomised loot boxes.

## 8. Records and ghosts

- Local best time per course/difficulty.
- Ghost replay of personal best saved locally.
- Future: online leaderboards, friend ghosts, Steam integration (post-prototype).

## 9. Accessibility

- Remappable controls (proposed).
- Colour-blind friendly UI and medal colours (proposed).
- High-contrast UI; instant restart always available.

## 10. Performance targets (Windows desktop)

- 60 FPS stable; 144 FPS target on mid-range hardware.
- Deterministic physics for replay consistency.
- LOD and occlusion culling on mountain geometry.

## 11. Acceptance criteria (this phase)

No gameplay code is implemented in this phase. Acceptance criteria for subsequent phases live in docs/DEVELOPMENT_ROADMAP.md.

## 12. Open questions requiring playtesting

1. Exact air-acceleration formula and friction values.
2. Ramp angles and gap distances per difficulty.
3. Par times and medal thresholds per course.
4. Fish earning rate and Ice Crate drop rate.
5. Camera lag and spring-arm tuning for speed readability.
