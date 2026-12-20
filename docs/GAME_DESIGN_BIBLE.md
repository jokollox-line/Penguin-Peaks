# Game Design Bible — Penguin Peaks

**Title:** Penguin Peaks
**Tagline:** Flightless. Not Fearless.
**Engine:** Godot 4 (Typed GDScript)
**Platform:** Windows desktop (initial), Steam (future)
**Genre:** 3D indie precision movement / surfing
**Core fantasy:** Cute, rebellious penguins performing technically challenging high-speed surfing across ice ramps and mountain environments.

## 1. Game identity, brand personality and creative pillars

### Brand personality
- Confident, slightly rebellious, playful, earnest.
- Penguin protagonist wears aviator goggles and a scarf; slides on belly, flaps flippers in air.
- Tone: nostalgic extreme sports with retro alpine arcade charm. Not grimdark, not cutesy-inoffensive — attitude with heart.

### Creative pillars
1. **Skill-based movement** — Momentum and directional air acceleration are central; mastery is player-driven.
2. **Approachable surface, high ceiling** — Easy to start a run; exceptionally hard to perfect one.
3. **Cosmetic-first identity** — All penguins share identical competitive movement; cosmetics never affect physics.
4. **Offline-first** — Prototype functions entirely offline; no pay-to-win, no paid randomised loot boxes.
5. **Repeatable competition** — Courses are deterministic; instant restart is always available.

## 2. Core gameplay loop and secondary gameplay loops

### Core loop
1. Select a course and difficulty.
2. Launch from the start gate; slide on belly, surf ramps, maintain momentum through the air.
3. Reach the finish line; time is recorded.
4. Compare against local best, medal thresholds, and ghost replay.
5. Restart instantly to improve time; earn Ice Crates and Fish for performance.

### Secondary loops
- **Progression:** Unlock new mountains and courses via medals/Fish.
- **Cosmetics:** Spend Fish on skins, goggles, scarves, trails; open Ice Crates for random cosmetic pulls (free, earnable only).
- **Mastery:** Chase gold medals, local records, and ghost-beating runs on harder difficulties.

## 3. Movement philosophy (proposed, requires playtesting)

- Source-engine surf-inspired: velocity is preserved across surfaces; ground friction is low; air acceleration is directional and momentum-dependent.
- Belly-sliding on ground; flapping is visual feedback only (no powered flight, no lift).
- All penguin characters share identical competitive movement capabilities — no pay-to-win stats.
- Instant restart preserves the playable baseline; no respawn penalty beyond time loss.

**Status:** Proposed. Must be validated with a whitebox prototype before production.

## 4. Player controls and camera modes

### Controls (proposed)
| Action | Input | Notes |
|--------|-------|-------|
| Accelerate / steer on ground | W, A, S, D or left stick | Belly-slide physics |
| Air strafe / directional accel | A, D or left stick | Momentum-dependent |
| Jump / launch | Space or A button | From ramps / start gate |
| Flap (visual) | F or X button | Cosmetic only, no lift |
| Instant restart | R or Y button | Resets run immediately |
| Pause / menu | Esc or Start | |

### Camera modes
- **Follow (default):** Third-person behind penguin, smooth spring-arm; never clips through terrain.
- **Surf cam:** Lower, tighter behind-player angle for high-speed runs.
- **Replay cam:** Fixed cinematic angles for ghost/record playback.

**Status:** Control mapping proposed; camera tuning requires playtesting.

## 5. Course design principles

- Deterministic layout; no random gameplay advantages.
- Ramps, ice surfaces, air gaps, boost pads, checkpoints.
- Clear start gate and finish line; time stops at finish.
- Repeatable lines; skill expression through line choice and momentum management.
- Three difficulty tiers per course (Easy / Medium / Hard) in prototype; Easy–Insane at release.

## 6. Difficulty progression (Easy to Insane)

| Difficulty | Proposed characteristics |
|------------|--------------------------|
| Easy | Wide ramps, generous air time, forgiving landings, long time par |
| Medium | Narrower ramps, tighter turns, reduced air time |
| Hard | Precision gaps, momentum-critical sections, strict par |
| Expert | One-error runs, frame-tight links, minimal par margin |
| Insane | World-record pacing, no forgiveness, leaderboard material |

**Status:** Proposed. Ramp geometry and par times require playtesting per course.

## 7. Mountain themes and environmental storytelling

Six proposed mountains:
1. **Rookie Ridge** — Gentle alpine slopes, starter area, sunny daytime.
2. **Flipper Forest** — Pine-lined runs, wood-and-ice structures, dusk.
3. **Glacier Valley** — Deep ice caves, blue aurora lighting, night.
4. **Avalanche Alley** — Crumbling snow, falling debris, dawn storms.
5. **Cloudbreaker** — High-altitude peaks, cloud sea, sunrise.
6. **Absolute Zero** — Frozen void, neon ice, aurora borealis, midnight.

Environmental storytelling is minimal: signage, penguin graffiti, abandoned surf gear, weather state. No dialogue-heavy narrative.

## 8. Character personality and animation requirements

### Protagonist
- Confident, slightly rebellious penguin.
- Aviator goggles, scarf.
- Animations: belly-slide idle/run, air flap (visual), launch, land, finish pose, crash ragdoll-lite.

### Animation requirements
- Cosmetic animations never modify collision geometry or movement.
- Flap is visual feedback, not powered flight.
- Shared animation rig across all penguin variants (competitive parity).

## 9. Cosmetic customisation and character unlocks

- Cosmetics: skins, goggles, scarves, air trails, flap effects.
- All cosmetic; zero impact on movement or collision.
- Unlock via Fish (earned in-run) and Ice Crates (earnable, free).
- No pay-to-win; no paid randomised loot boxes.

## 10. Earnable Ice Crates and Fish currency

- **Fish:** Earned per run based on time/medal; spent in shop on direct cosmetic purchases.
- **Ice Crates:** Earned through milestones (medals, course completions); opened for random cosmetic pull; free, earnable only — never sold for real money.
- Duplicate protection and currency fallback for duplicates (proposed).

## 11. Medals, achievements and competitive progression

- Medals per course/difficulty: Bronze / Silver / Gold / Platinum (par-time based).
- Achievements: first run, first gold, all mountains, ghost-beat, 100 restarts, etc.
- Competitive progression: local leaderboards per course/difficulty; ghost replays of personal best.

## 12. Local records, ghosts and future online rankings

- Local: best time per course/difficulty; ghost replay file saved per PB.
- Future online: Steam leaderboards, friend ghosts, global rankings (post-prototype).
- Ghosts are deterministic playback of input/state; no randomness.

## 13. Visual direction, typography, colour palettes and materials

See docs/ART_DIRECTION.md.

## 14. Music, environmental audio and sound effects

- Music: retro extreme-sports synth, alpine chill, dynamic intensity by speed.
- SFX: slide hiss, flap whoosh, ramp launch, ice crack, finish chime, UI clicks.
- Environmental: wind, distant avalanche, forest ambience.
- Spatialised 3D audio; volume sliders for music/SFX/master.

## 15. Accessibility and performance requirements

### Accessibility
- Remappable controls (proposed).
- Colour-blind friendly UI and medal colours (proposed).
- Subtitle-free (minimal text); high-contrast UI.
- Instant restart always available.

### Performance (Windows desktop target)
- 60 FPS stable, 144 FPS target on mid-range hardware.
- Deterministic physics for replay/ghost consistency.
- LOD and occlusion culling for mountain geometry.

## 16. Prototype scope vs commercial release scope

### Prototype (first playable)
- One penguin (default protagonist).
- Three courses of different difficulties (Easy/Medium/Hard).
- One environment theme (Rookie Ridge).
- Local timing, instant restart, basic cosmetic progression (default + 1 unlockable).
- Local records + ghost PB.
- No online, no Steam, no microtransactions.

### Commercial release (Steam)
- All six mountains, multiple courses each.
- Full cosmetic shop, Ice Crates, Fish economy.
- Online leaderboards, friend ghosts, Steam integration.
- Achievements, trading cards, cloud saves.
- Easy–Insane difficulty spectrum.

## 17. Technical constraints and development dependencies

- Godot 4, Typed GDScript only.
- Native Godot nodes, scenes, resources, signals.
- No external dependencies without documented justification.
- No machine-specific hardcoded paths.
- Offline-first architecture.
- Deterministic physics required for ghosts/replays.

## 18. Acceptance criteria for every subsequent development phase

- **Prototype:** One penguin, three courses, one theme, local timing, instant restart, basic cosmetics — playable end-to-end.
- **Vertical slice:** One full mountain (all difficulties), medal system, ghost PB, cosmetic shop with Fish.
- **Commercial release:** All six mountains, online leaderboards, Steam integration, full cosmetic economy.

Confirmed vs proposed: see docs/DECISION_REGISTER.md.
