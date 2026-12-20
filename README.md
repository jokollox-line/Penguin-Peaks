# Penguin Peaks
Flightless. Not Fearless.

## Phase 0.5 — physics playground
Open the existing project.godot in Godot 4.8 and press F5. The main entry is temporarily the physics laboratory (scenes/maps/physics_lab.tscn) rather than the prototype hub. The hub, courses, cosmetics and other systems remain in the project.

- W/A/S/D — move relative to camera
- Mouse — look
- Space — jump
- F — visual flap
- P — cycle camera modes
- R — restart
- Esc — release mouse; left-click to recapture

The laboratory starts above a downhill ice ramp with banked test surfaces, a transfer, a landing and a debug overlay. Its dimensions and movement parameters use metres, seconds and m/s. This is a test playground, not a final level. The original course progression, online features, ghost replay, production audio, visuals and competitive balance are not claimed complete.

## Validation
Run `python tests/validate_project.py /path/to/godot` (Windows: use the Godot console executable). This performs a headless import, loads and instantiates the recorded resources, runs movement and progression tests, launches the default scene, and tests landing, input, jumping, banked surf state and restart. The progression suite uses a separate test save file. A human desktop playtest is still needed for visuals, feel and performance.

## Course 04 — Mountain Pass
Press **4** in the F5 physics lab, or open `scenes/maps/course_04_mountain_pass.tscn` and press F6. Press **1** to return to the lab.
The shared character has editable animation clips; run `scenes/player/character_showcase.tscn` with F6 for a character-only preview. See [Mountain Pass notes](docs/COURSE_04_MOUNTAIN_PASS.md).
