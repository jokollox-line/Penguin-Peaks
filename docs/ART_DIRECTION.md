# Art Direction — Penguin Peaks

**Direction:** Alpine Surf Adventure (original world, inspired by the playful,
sunlit energy of animated surf adventures).
**Engine:** Godot 4.8, GL Compatibility.

## Creative North Star

An ocean of frozen waves: generous, organic alpine shapes, welcoming wooden
surf-club huts, snow-dusted goggles, sun-faded flags, ice-blue gullies and a
frozen turquoise river. The world is permanently one 10 × 10 km range; its
depth comes from distinct areas, memorable landmarks, alternate fall lines,
expressive movement and an evolving local surf community, not a larger map.

Use general traits of animated surf culture (warmth, humour, tactile objects,
expressive shapes, documentary energy). No borrowed characters, layouts,
logos, movie stills, music or film assets. Penguin Peaks has its own character
silhouette, lore and identity.

## Palette / lighting

| Role | Direction |
| --- | --- |
| Snow in sun | Ivory and pale blue: #F5F7EB, #C4E0ED |
| Ice/glacier | Deep turquoise #1F9CB3, airy frosted cyan #91DBEB |
| Rock shadows | Blue slate #597A94 |
| Sunlit craft | Weathered wood #7A4729, coral #ED4F2E |
| Gear and signs | Ocean teal #128C8F, cream #FCF2D1 |
| Sheltered groves | Deep pine #1F5952 |

Warm directional sun with blue ambient fill, a blue-to-hazy horizon gradient,
atmospheric depth, readable forms. Snow has soft matte response; ice should be
cooler and glossier over time. Prefer simple native materials and mesh batches;
add custom shaders only if measured visual benefit justifies the cost.

## Geography and environmental storytelling

- **Summit Surf Club:** modest alpine hut, surf-culture gear racks and coral/teal
  flags on an off-line deck. A home base, not another disconnected level.
- **Glacier Lookout:** an open shelter overlooking the fall line, readable at a
  distance; an invitation to discover alternate routes.
- **River Base Camp:** warm timber meeting point near the frozen river; eventual
  gathering point for events and course discovery.
- Sparse sheltered groves along the river banks. High open slopes stay uncluttered.
- The same scenery is visible in the public map and Peak Builder preview.
- Future geography should use smooth convex/concave frozen-wave banks, ridges,
  bowls, ravines and icy arches at intentional gameplay locations. Overhangs and
  true gaps need separate authored mesh/collision; a heightfield cannot represent
  them faithfully. No gameplay-changing geometry in the initial art pass.
- Visual props avoid existing course footprints. Current first-pass scenery is
  decorative (not collidable); add deliberate access/collision only after layout
  and playability tests.

## Character

Keep Rookie, the expressive original penguin with teal goggles, orange/coral
scarf, dark feather silhouette, warm creamy belly and flipper animations.
Aim for rounded, charming and athletic rather than a copy of any existing
character. Future work: feather material, designed face/emotes, speed-sensitive
scarf, snow spray and impact dust; cosmetics remain visual only for race parity.

## Readability and UI

Focus on the descent, clean readable silhouettes, clear launch/catch surfaces,
unambiguous course gates and unobtrusive timing/navigation UI. Wood-and-teal
signs indicate locations, not arbitrary decorative text. Use bold rounded display
type plus a legible sans for navigation and tabular digits for times once font
licensing is agreed.

## Roadmap

1. **Visual foundation implemented:** shared gradient sky and warm sunlight,
   terrain colour palette, three off-course visual landmarks, batched trees and
   unchanged physics/terrain.
2. **Surf geometry vertical slice:** an original linked bank/halfpipe/jump line
   in one locale; fix geographic seed safety and older explicit-version saves
   before accepting newly generated courses; validate momentum, traversal and
   jump landings using real input.
3. **World depth:** landmark-directed exploration, route intersections, detail
   zones and terrain LOD/streaming.
4. **Peak Builder:** terrain-aware geometry + shared course sections, user edits
   reflected in the whole range; protect already-published courses.
5. **Race and community:** discovery, timing/replay, official line evolution,
   Flightless Freeride event atmosphere; cosmetics and sound after gameplay.

The visual foundation must be reviewed interactively at target resolutions on
the actual PC. Headless checks establish resource load, shared scene structure,
compatibility and collision invariants, not photorealism, finished art or GPU FPS.
