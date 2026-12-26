# Frozen Waves — Ice Cathedral and Crest Freeride

Phase: deepen the existing 10 × 10 km mountain without increasing its size.

## New terrain

- **Ice Cathedral:** 136 m long, geographically integrated, thick glacier
  shell over the original Frozen Waves floor (local Z 1080–1216 m).
  Its open ends, actual underside, external roof, and buried feet use one
  closed render/collision mesh. The existing timed floor stays unchanged.
- **Crest Freeride:** a 480 m sculpted U-shaped shoulder shelf (local Z
  2300–2780 m), outside the timed core. Its upper spawn is at Z 2370 m;
  its entry and exit blend into the same mountain. The outer shoulder is
  flattened beyond the curl root so the curved solid face is not buried.
- **Crest Curl:** 220 m of actual solid, curved ice (local Z 2440–2660 m)
  along the shelf's outside bank. Its interior face rolls from the bank
  through a 203-degree cross-section, with a curling lip above the
  shoulder. Both visible and collision geometry are the same mesh.
- Both shells and the sculpted shelf lie inside the existing authored
  route's reserved footprint. They are only present when Frozen Waves
  exists in the world. No new seed, registry entry, or world extent.
- Existing bank checkpoints, two gap transfers, route start/finish and
  timed core remain. Riding outside the timed lane is untimed freeride.
- Public hub > Explore Mountain > **Crest freeride** is a direct spawn
  into the shoulder. The public map and Peak Builder preview share the
  runtime collision geometry. Normal pin spawn also remains available.

## Real Godot 4.8 headless checks (60 Hz)

| Check | Observed |
| --- | --- |
| Standard Frozen Waves steering | 162.55 s, both banks, both gaps, 0 resets |
| Standard run surf / air time | 30.77 s / 21.40 s |
| Standard run peak speed | 30.43 m/s |
| Crest steering traversal | 354.74 m, 12.95 s surf, peak 27.70 m/s |
| Crest continuation | Returned to frozen river grounded, no reset or race timer |
| Direct curl-face diagnostic | 184 surf contacts with CrestCurl collider, 16.57 m downcourse with normal W input |
| Entire world | 195 mesh chunks / 622,582 triangles |
| Cold headless terrain build | 8,512 ms |

The actual steering run keeps the same timed gates and starts but its
numerical result differs slightly from the original 165.10 s run after
the shoulder/collision change. Future persistent leaderboards should
version course geometry rather than compare records across revisions.

Ray tests distinguish cathedral floor, underside and roof and check the
curl overhang, exposed lower riding face and real recessed gaps. The
separate curl-face diagnostic starts on a sampled collider point; no
teleport/velocity injection during its movement. The long freeride run
does not require or claim contact with the solid curl itself. Direct
public map entry and its grounded spawn are integration tested.

No full loop/upside-down traversal is promised; the existing controller
surfs upward-facing slopes and the curl lip is above the rideable lower
face. No visual or GPU performance benchmark was possible in the
headless execution environment. Human playtesting and artist-authored
material/lighting polish are still needed.
