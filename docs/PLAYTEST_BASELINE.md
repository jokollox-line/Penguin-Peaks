# Playtest baseline audit — 2026-12-24

## Source
Main at 25c0c413, incorporating Course 1 mountain/tree-route changes from recovery branch 04f9988d. Fixed text-scene hash comments that silently removed node parents (the resource load check previously missed these warnings).

## Results (Godot 4.8, headless)
- All six course buttons tested with viewport mouse input; correct scene, grounded spawn, forward input, timed start, pause and timer freeze, resume, restart and return to selector.
- Physics lab and character animation preview accessible from the selector and return correctly.
- First Flight and Mountain Pass: uninterrupted forward-input start-to-finish completion. First Flight's easy route uses the new mountain/tree scenery but needed its start ramp/finish alignment repaired.
- Cold Rush, Against Gravity, Flipper Forest, Glacier Valley: all start correctly; forward-only audit fell out or restarted rather than finishing. This is not proof they are impossible; their intended routes require human jump/steering playtests. Route geometry, gates, surf transitions and difficulty should be reviewed before competitive release.
- Existing movement and progression tests and Mountain Pass animation/finish tests pass. No physics parameters or collision dimensions for the penguin were changed.
- Timer now accumulates simulation time only during an active, unpaused run.
- Course 1–3 and 5–6 face +Z at spawn, while Mountain Pass faces -Z. Start positions and gates were corrected to match the first platform; data definitions updated to match actual spawn.
- The prototype selector intentionally unlocks all six for testing. Existing progression, settings, cosmetics, leaderboards, results and audio systems are not connected to this minimal playtest flow. Final art, desktop rendering/feel and balance are not verified.

## Next pass
1. Desktop playtest and route QA for each course, particularly 2, 3, 5 and 6.
2. Dedicated penguin model redesign, editable rig/animation pass and camera framing; preserve capsule and physics.
3. Production UI, settings, results, progression and personal-best persistence after gameplay is stable.
