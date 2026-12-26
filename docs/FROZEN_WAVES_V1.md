# Frozen Waves — signature line V1

## Intent

The 10 × 10 km Alpine Surf Adventure range does not get bigger. Frozen Waves
adds a long, authored, technical line to the separate shoulder of the original
summit descent, culminating on the same frozen river. It is not a separate
scene, duplicated terrain or independently loaded level.

- Fixed geographic start: (-1800, -896), approximately 675 m elevation.
- 3,300 m downhill length, finish at world Z 2,400 m (river ice, ~22 m).
- Two physical recessed ravines, each 10 m long and 14 m deep; flattened
  launch/catch sections blend into the continuous curved ice banks.
- 68 m riding span, broad sculpted alternating crossbanks, curved centerline,
  native terrain shoulder and recovery outside the timed route. Fixed authored
  geometry rather than a random seed-generated module.
- Race HUD tracks two alternating bank gates and both mandatory airborne
  transfers. Missing a bank gate or landing in the lower ravine invalidates
  the timed run without removing the surrounding free-roam terrain.
  Reload/reset returns to the start.
- [Race] > Frozen Waves, or explore/pick it on the mountain map. Existing courses,
  summit descent and their coordinates remain intact. On a fresh world and
  when opening an old saved world, installation checks footprint and route
  capacity; if occupied it leaves the existing registry untouched. The authored
  line cannot be regenerated or modified as an ordinary test module.

## Geometry and implementation

`FrozenWavesProfile` supplies the exact shared height profile to runtime,
Peak Builder preview and course bounds. It follows the existing mountain
elevation with a smoothly varying channel/alternating tilted banks. The
heightfield has actual lowered gap floors, not invisible painted collision.
No overhanging meshes are claimed. 256 m collision chunks keep the long
course within the existing terrain budget; longitudinal sampling is still 1 m.
The aligned coarse-grid boundaries keep the original summit fall line outside
this terrain patch. The Alpine Surf Adventure art palette carries across it.

Also fixes a previous V2 explicitly-versioned multi-route resource migration
without replacing named anchors, and rejects new seed placements with a finish
below the world reset boundary. This is a targeted guard, not a complete
terrain-aware seed/trajectory solver. Existing saved lines are not silently
removed.

## Real-input headless evidence (Godot 4.8, 60 Hz simulation)

From rest, W plus A/D steering based on current position/velocity (no
position or velocity injection during the completed run):

| Metric | Bank-gated run |
| --- | ---: |
| Simulated timed run | 165.10 s (2:45) |
| Mandatory bank gates | 2/2 |
| Mandatory natural transfers | 2/2 |
| Resets | 0 |
| Actual SURF state | 32.68 s |
| Airborne | 18.07 s |
| Peak speed | 30.43 m/s (109.6 km/h) |
| Lateral centerline tracking max error | 21.73 m (deliberate bank excursion) |
| Complete terrain | 193 chunks, 613,490 triangles |
| Cold headless terrain build | 8,711 ms |

The test exercises actual collider rays, save/load, old-world migration,
course protection, an invalid low river seed, input-driven physical
completion, negative gap acceptance, a forward-only run that fails the
first bank gate, and retry. The old summit test also
runs with the signature geometry installed.

Automated physics is not a human skill or GPU graphics benchmark. The line
has no persistent leaderboard/replay yet; it is an authored prototype for
playtest and tuning. The art concept's overhanging ice waves, true arches,
multiple competitive branches, finer materials, broader terrain-aware seed
validation, streaming and human PC performance remain follow-up work.
