# Art Direction — Penguin Peaks

**Title:** Penguin Peaks
**Art direction:** Retro Alpine Arcade
**Engine:** Godot 4

## 1. Visual direction

A stylised 3D alpine world rendered with a retro arcade sensibility: clean geometry, bold silhouettes, saturated but cold-weather palette, soft cel-shaded lighting, and particle-driven snow/wind. Think 90s extreme-sports games rendered with modern lighting — crisp, readable at high speed, never cluttered.

Readability is paramount: at surf speeds the player must always read ramp edges, air gaps, and finish lines without visual noise.

## 2. Color palettes

### Mountain base palettes (proposed)
| Mountain | Primary | Accent | Sky | Time of day |
|----------|---------|--------|-----|-------------|
| Rookie Ridge | #E3F2FD | #42A5F5 | #BBDEFB | Day |
| Flipper Forest | #E8F5E9 | #66BB6A | #C8E6C9 | Dusk |
| Glacier Valley | #E1F5FE | #03A9F4 | #B3E5FC | Night / aurora |
| Avalanche Alley | #FFF3E0 | #FFB74D | #FFE0B2 | Dawn storm |
| Cloudbreaker | #F3E5F5 | #CE93D8 | #E1BEE7 | Sunrise |
| Absolute Zero | #ECEFF1 | #00ACC1 | #CFD8DC | Midnight / neon |

### UI palette (proposed)
- Background: #263238
- Primary: #00ACC1
- Accent: #FFB74D
- Success: #66BB6A
- Warning: #FF7043
- Text: #ECEFF1

### Medal colors (proposed, accessibility-tested)
- Bronze: #CD7F32
- Silver: #C0C0C0
- Gold: #FFD700
- Platinum: #E5E4E2

**Status:** Palettes proposed; require in-engine contrast and readability validation.

## 3. Typography

- **Display/title:** Bold, rounded, playful sans-serif (e.g. a retro arcade display font). Used for mountain names, mode titles, medal banners.
- **UI/body:** Clean legible sans-serif for timers, menus, HUD.
- **Numeric/timer:** Monospaced or tabular numerals so timers don't jitter.

**Status:** Font selection proposed; must license for commercial Steam release.

## 4. Materials and shaders

- Ice: smooth, slightly transparent, specular highlight, refraction faint.
- Snow: soft, matte, particle dust on impact.
- Rock/alpine: rough, cel-shaded outlines optional.
- Penguin: smooth plastic/feather hybrid, scarf and goggles as separate material layers.
- Trails: additive, fade-out ribbon.

Shader approach: Godot StandardMaterial3D with custom shaders only where justified (ice refraction, trail shader). No external shader dependencies.

## 5. Character design

### Protagonist
- Confident, slightly rebellious penguin.
- Aviator goggles (forehead or eyes), scarf (flows in air).
- Belly-slide locomotion; flap flippers airborne (visual only).
- Shared rig across all variants for competitive parity.

### Cosmetic layers (proposed)
- Skins: recolour + pattern (no geometry change).
- Goggles: cosmetic accessory.
- Scarves: cosmetic accessory, physics-light (visual only).
- Trails: air ribbon behind penguin.
- Flap effects: visual particles on flap.

## 6. Environment art

- Modular ramp, rail, and tile kit per mountain.
- Background mountains (skybox/matte) for depth.
- Weather particles: snow, wind streaks, aurora ribbons (night maps).
- Minimal environmental storytelling: signage, penguin graffiti, abandoned surf gear.

## 7. Lighting

- Directional sun/moon per time-of-day.
- Soft shadows; cascaded shadow maps where performance allows.
- Emissive ice and aurora for night maps.
- No dynamic lights on player (performance).

## 8. UI / HUD visual style

- Retro arcade HUD: thin borders, bold timers, medal badges.
- Minimal in-run HUD: timer, speedometer (optional), checkpoint indicator.
- Menus: full-screen alpine background, rounded panels, accent colour buttons.

**Status:** All art direction above is proposed pending prototype validation. No assets created in this phase.
