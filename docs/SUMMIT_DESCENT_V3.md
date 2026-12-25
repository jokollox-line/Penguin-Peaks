# Summit Descent — Alpine World V3

The canonical Penguin Peaks range now covers 10,000 × 10,000 metres (100 km²).
A new **Start at Summit** entry spawns the player at the 1,780 m summit,
facing the natural fall line down to a meandering frozen river at valley level.
The descent is free roam, not a timed or leaderboard-ranked course. The player
can coast along the river after arrival, reset to the summit, or choose another
spawn from the public mountain map. Existing courses and their saved anchors
remain in the same part of the range.

## Terrain and compatibility

- Deterministic height and surface functions serve the editor, rendering, and collision.
- The previous detailed region is retained at its original coordinates and blended
  gradually into the surrounding peaks, ridges and valleys.
- A protected summit corridor prevents new generated course cuts from obstructing
  the primary descent. New course footprints receive detailed terrain.
- Macro terrain uses 800 m chunks with a nominal 40 m sample grid; detailed course
  terrain uses finer samples, with stitched boundaries and cached macro meshes.
  Adding a distant footprint can retessellate macro grid axes. This is not yet a
  streamed or dynamically LOD-managed world, nor uniformly metre-resolution terrain.

## Headless prototype evidence

Godot 4.8, real player controller, forward input only, from rest at the summit:

- Travel along the fall line: approximately 5.69 km.
- Elevation difference: approximately 1,758 m.
- Arrival: grounded at river elevation, no resets.
- Travel time at fixed 60 Hz: 192.82 simulated seconds.
- Peak speed: 81.58 m/s (294 km/h, intentionally arcade-style rather than realistic skiing).
- Initial range mesh: 179 chunks, 459,342 triangles; cold headless build around 5 seconds.

Run `godot --headless --fixed-fps 60 --script tests/summit_descent.gd`
and `python tests/validate_project.py godot`. The tests cover world extent and
collision, summit spawn, actual physics descent, river arrival and reset; the
navigation suite also exercises the summit menu. Interactive visual quality,
target-PC frame rate, and fine-grained terrain detail outside built lines remain
follow-up work. Existing exit-time object/audio warnings are not addressed here.
