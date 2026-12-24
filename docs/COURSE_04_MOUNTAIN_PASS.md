# Course 04 — Mountain Pass

- Mountain: Crown Peak; difficulty: Medium (provisional until manual playtest).
- Direct test: open `scenes/maps/course_04_mountain_pass.tscn`, press F6. Or run F5 and select Mountain Pass. Esc opens the pause menu; select Course Selection to return.
- Route: flat start deck at 24 m, 130 m of continuous blue-ice downhill terrain, twin 38-degree banked surf rails on the middle sections, a runout and a timed finish gate.
- Visual direction: bright alpine daylight, fogged mountain silhouettes, snow-capped pine tiers, blue ice, rock/ice clusters, a wooden rescue hut and orange trail markers.
- Native scene assets under `assets/environments/mountain_pass/` are reusable independent PackedScenes; the track has separate physics bodies with matching mesh/collision dimensions.
- The decorative valley floor and remote scenery are intentionally non-colliding; abandoning the ice route triggers reset. No shortcuts are promised to be competitively balanced.
- R restarts; falling below the route auto-restarts. The direct course HUD shows speed, time and the finish medal. Medal thresholds remain provisional. Persistent results and full menu integration are not part of this course-local test.

## Rookie character
`assets/characters/rookie/rookie_visuals.tscn` is a native mesh character with a dark navy body, creamy face and belly, sparkling eyes, orange webbed feet and beak, teal goggles, and a red-orange scarf. All animation tracks are editable in the Godot Animation panel. Front is -Z.

The existing shared `scenes/player/penguin.tscn` instantiates the asset, retains its original collision capsule, and drives the animations from measured movement and input:
- Idle: breathing.
- Waddle: alternating feet and side-to-side body motion.
- Waddle backward: reversed foot cycle.
- Static jump: squash and stretch with raised flippers.
- Running jump: forward pitch to belly.
- Belly slide: lowered body and extended flippers, banked variants for surf steering.
- Falling: flipper movement and kicking feet.
- Recovery: rise back to upright walking.

Run `scenes/player/character_showcase.tscn` with F6; keys 1–0 preview these animations. The character is a stylized modular prototype, not a final skinned/rigged GLB; all source geometry and clips are editable in Godot. Cosmetics are currently integrated into the default model; a later wardrobe integration should replace the fixed meshes with interchangeable assets.

## QA
`python tests/validate_project.py godot` runs the import, resource instantiation, movement, progression, F5 boot, lab smoke, course navigation and Mountain Pass integration. The Mountain Pass integration drives the player from spawn across the timed start and finish with real input and no teleport during the timed run; also checks animation availability, input-driven jump/waddle states and restart.
