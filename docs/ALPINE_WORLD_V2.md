# World & Surf 2.0 — Alpine World V2

Refs #22, #23, #24, #25, #26, #27, #29. This is the first integrated mountain feature, not the finished World & Surf sprint.

## Play

- **Explore Mountain** now opens a read-only 3D mountain map. Click a terrain point and select Explore pin; the penguin spawns on exactly the preview collision. Orbit, pan and zoom use the existing controls.
- **Race → Glacier Transfer** is present on a fresh world. For an existing saved registry, open **Peak Builder → Add showcase** to append it at Crown Peak. If the area is occupied, the editor rejects the addition; it never replaces your prior line.
- Choose another unused pin and **Glacier transfer at pin** to register the same fixed transfer feature there. The course is saved like any other route; undo/redo and normal save/load work. The fixed profile can also be connected using exact Gentle Glide modules, with up to two transfers; arbitrary approaches remain gated. Twin Glacier is the installed example. Hold W for the introductory route; A/D/mouse let you steer independently. An 8 m ravine is recessed into the terrain, not a painted gap or a hidden platform. Falling into the gully invalidates the timed attempt.

## Geography and compatibility

One canonical map now spans 512 x 640 metres (327,680 m², ~3.57x the original 264 x 348 m footprint). Crown Peak, Emperor Summit, Western Bowl, Eastern Ridge and Glacial Basin surround the unchanged original core. The original terrain function is preserved exactly inside x ±132, z [-28,320], and the exterior blends into it across 42 m. Existing stored anchors and module parameters are retained. The terrain fingerprint includes revision 2 because the mountain has expanded. New geographic seed-to-anchor resolution uses the larger domain; recorded course anchors are authoritative for old seeds and regeneration retains them.

The mesh is split into ten 64 m collision strips with identical shared edge rows. Base vertices are cached for adjacent rows to avoid repeated terrain evaluation. The standalone measured fresh showcase world had approximately 331k triangles, ~2.0–2.3 seconds headless build time in the development environment. This is a staged scale increase, not kilometre-scale streaming/LOD; the editor still rebuilds all chunks after edits. FPS, VRAM and graphical quality require target-PC validation. The public map and builder use the same mesh and collider, no duplicate terrain or independent course maps.

The new fixed 82 m module uses a banked descent, upward lip, recessed 8 m ravine, opposite bank and runout; the 106 m timed profile includes existing start/finish pads. Original ten seeded module templates are unchanged. Transfer is offered explicitly in the builder rather than randomly concatenating unverified jumps. Shared geometry graph implementation, persistent terrain sculpting, four more showcase routes and leaderboard/revision integration are still pending.

## Physical test evidence

`godot --headless --fixed-fps 60 --script tests/alpine_world.gd` actually starts the production penguin at rest and drives down the registered Glacier Transfer on the real terrain. Verified sustained surf, 32 physics ticks airborne above the ravine, second bank contact, finish without reset, 26.47 m/s (~95.3 km/h) peak speed, 10.08 s timed descent. It also checks collision across seam samples, persistence, rejection of occupied/invalid pins, deterministic seed placement outside the former world, and invalidation below the airborne checkpoint. `tests/course_navigation.gd` uses actual menu pointer clicks and a map-projected outer-basin pin; checks free-roam spawning, map-only controls and developer navigation. `tests/peak_builder.gd` retains existing registry/undo/collision fixtures.

Run `python tests/validate_project.py godot`. As before, pre-existing looping audio objects may produce warnings on engine shutdown; tracked in #31. No interactive graphics testing or Windows CI is implied by Linux headless results.
