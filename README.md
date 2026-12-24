# Penguin Peaks
Flightless. Not Fearless.

## Playtest baseline
Open the existing project.godot in Godot 4.8 and press **F5**. The course selector opens all six courses, the physics laboratory and the Rookie animation preview. All courses are intentionally available for development testing; this does not change the stored progression data. The older progression-driven menus remain prototypes.

- W/A/S/D — move relative to camera
- Mouse — look
- Space — jump
- F — visual flap
- R — instant restart
- Esc — pause, resume, restart or return to course selection
- P — cycle camera modes in the physics lab

Each course displays speed, timer and finish status. The lab remains a physics test playground. Course 1 includes the latest mountain and tree-route contribution. The character is still the editable prototype, not final production art. Course geometry and difficulty need a manual playtest before competitive times or unlocks are enabled.

## Validation
Run `python tests/validate_project.py /path/to/godot` (Windows: use the Godot console executable). This performs a headless import, loads and instantiates the recorded resources, runs movement and progression tests, launches the default scene, and tests landing, input, jumping, banked surf state and restart. The course-navigation suite checks all six scene transitions, grounded spawns, forward movement, start triggers, pause/timer, restart and return. The progression suite uses a separate test save file. A human desktop playtest is still needed for visuals, feel and performance.

## Course 04 — Mountain Pass
Select **Mountain Pass** in the F5 course selector, or open `scenes/maps/course_04_mountain_pass.tscn` and press F6. Press **Esc** and select Course Selection to return.
The shared character has editable animation clips; run `scenes/player/character_showcase.tscn` with F6 for a character-only preview. See [Mountain Pass notes](docs/COURSE_04_MOUNTAIN_PASS.md).
