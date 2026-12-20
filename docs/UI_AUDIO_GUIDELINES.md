# UI & Audio Guidelines — Penguin Peaks

**Title:** Penguin Peaks
**Art direction:** Retro Alpine Arcade
**Engine:** Godot 4.8 stable (Typed GDScript)
**Tagline:** Flightless. Not Fearless.

## 1. Branding

### Wordmark
- **Text:** "PENGUIN PEAKS" (all caps)
- **Style:** Bold, rounded, playful sans-serif display font
- **Color:** Primary teal #00ACC1
- **Usage:** Main menu title, window title, export name

### Tagline
- **Text:** "Flightless. Not Fearless."
- **Style:** Accent orange #FFB74D
- **Size:** ~18pt, subtitle weight
- **Usage:** Beneath wordmark on main menu

### Logo Concept
- Mountain-inspired circular badge with stylized penguin silhouette
- Peak forms the penguin's back/flipper curve
- Retro sports sticker aesthetic with thick stroke and bold fill

### Color System

| Role | Hex | Usage |
|------|-----|-------|
| Background | #263238 | Panel backgrounds, backdrop |
| Panel | #141A1C (95% alpha) | Elevated surfaces, cards |
| Primary | #00ACC1 | Branding, primary buttons, active states |
| Accent | #FFB74D | Secondary actions, highlights, warnings |
| Success | #66BB6A | Positive states, gold/platinum medals |
| Warning | #FF7043 | Errors, destructive actions, bronze medals |
| Text | #ECEFF1 | Primary body text |
| Text Dim | #90A4AE | Secondary text, captions, disabled |
| Medal Bronze | #CD7F32 | Bronze medal |
| Medal Silver | #C0C0C0 | Silver medal |
| Medal Gold | #FFD700 | Gold medal |
| Medal Platinum | #E5E4E2 | Platinum medal |

### Typography

| Role | Font | Size | Usage |
|------|------|------|-------|
| Display/Title | Bold rounded sans | 36-48pt | Mountain names, mode titles, medal banners |
| UI/Body | Clean sans | 16-20pt | Menus, buttons, HUD labels |
| Numeric/Timer | Monospaced/tabular | 24-48pt | Run timer, speed, fish counter |
| Caption | Clean sans | 12-14pt | Footer, hints, disclaimers |

> **Note:** Built-in Godot default font is used as placeholder. Production must license a retro arcade display font for commercial Steam release.

### Iconography
- Retro sports sticker style: thick outlines, bold fill, limited palette
- Snowflake ❄️, fish 🐟, crown 👑, flame ⚡, penguin 🐧
- Used sparingly as accents, never as sole information carrier

## 2. UI Screens

| Screen | Scene File | Controller | Purpose |
|--------|-----------|------------|---------|
| Main Menu | `scenes/ui/main_menu.tscn` | MainMenuController | Entry point, navigation hub |
| Mountain Selection | `scenes/ui/mountain_selection.tscn` | MountainSelectionController | Choose mountain, shows unlock state |
| Course Selection | `scenes/ui/course_selection.tscn` | CourseSelectionController | Choose course/difficulty, launch run |
| In-Game HUD | `scenes/ui/in_game_hud.tscn` | HUDController | Timer, speed, PB, course info, fish |
| Pause Menu | `scenes/ui/pause_menu.tscn` | PauseMenuController | Resume, restart, main menu, settings |
| Course Results | `scenes/ui/course_results.tscn` | CourseResultsController | Time, medal, PB comparison, fish earned |
| Local Leaderboards | `scenes/ui/leaderboards.tscn` | LeaderboardsController | Per-course best times |
| Wardrobe | `scenes/ui/wardrobe.tscn` | WardrobeController | Equip cosmetics by slot |
| Ice Crate Opening | `scenes/ui/ice_crate_opening.tscn` | IceCrateOpeningController | Open crates, reveal rewards |
| Settings | `scenes/ui/settings.tscn` | SettingsController | Audio volumes, reduced motion |

### Navigation Flow
```
Main Menu → Mountain Selection → Course Selection → In-Game HUD
                              ↳ Course Results → Main Menu / Mountain Select
Main Menu → Wardrobe → Main Menu
Main Menu → Ice Crate Opening → Main Menu
Main Menu → Leaderboards → Main Menu
Main Menu → Settings → Main Menu
In-Game HUD →(Esc)→ Pause Menu → In-Game HUD
```

### Interaction Standards
- **Keyboard:** WASD/arrows for navigation, Space/Enter to activate, Esc for pause/back
- **Mouse:** Click buttons, hover for visual feedback
- **Controller:** D-pad/left stick for navigation, A/Cross to activate, B/Circle to back
- **Focus:** Button focus cycles visually (border highlight)
- **Transitions:** Fade in/out between screens, 200ms duration
- **Instant restart:** R key always available during runs
- **Reduced motion:** Disables screen shake, animation easing, cursor trails

## 3. In-Game HUD

The HUD is a `CanvasLayer` overlay that remains visible during runs.

### Elements
| Element | Position | Description |
|---------|----------|-------------|
| Course Name | Top-left | Current course name (teal) |
| Difficulty | Top-left, below course | Difficulty tier (orange) |
| Timer | Top-center | Run time `M:SS.cc` (large monospace) |
| Speed | Top-right | Current speed in km/h |
| Personal Best | Center-left | "PB: M:SS.cc" when available |
| Medal Indicator | Center-right | Medal earned this run |
| Restart Hint | Bottom-left | "R — Instant Restart   Esc — Pause" |
| Fish Counter | Bottom-right | 🐟 + current amount |

### Readability Rules
- Timer uses monospaced font to prevent jitter
- All text has drop shadow for contrast against 3D background
- HUD never covers ramp edges or landing zones
- Option to hide nonessential elements (speed, fish) in Settings

## 4. Audio

### Audio Buses

| Bus | Volume DB | Purpose |
|-----|-----------|---------|
| Master | 0.0 | Overall output |
| Music | -6.0 | Background music tracks |
| SFX | -3.0 | Sound effects (jumps, landings, wind) |
| Ambience | -9.0 | Environmental audio (wind, snow) |
| UI | -12.0 | Menu clicks, notifications |

### Volume Controls (Settings)
- Separate sliders for Music, SFX, Ambience, UI (0.0–1.0 linear)
- Persisted in save file
- Applied immediately via `AudioServer.set_bus_volume_db()`

### Audio Direction

| Category | Style | Examples |
|----------|-------|----------|
| Music | Liquid drum & bass, atmospheric jungle, nostalgic breakbeats | Main menu, surf run, results |
| Ambience | Alpine soundscapes, wind intensity scaled to speed | Mountain wind, course atmosphere |
| SFX | Snow/ice sliding, landing impacts, flipper flaps | Jump, slide, crash, flap |
| UI | Retro game beeps, crisp clicks | Menu navigate, select, back, crate open |

### Penguin Vocalisations
- Humorous, non-speech sounds (honk, squeak, excited chirp)
- Used for: jump, crash, celebration, goggles adjust
- Never replaces visual feedback

### Placeholder Audio
All audio is currently procedurally generated (AudioStreamGenerator tones) since no licensed/original audio assets exist yet. Production must replace placeholders with:
- Licensed/original music tracks
- Original SFX recordings
- Ambient alpine recordings

### Signals
- `music_volume_changed(volume)`, `sfx_volume_changed(volume)`, etc.
- Volume changes apply immediately to all active players

## 5. Theme Resources

| File | Purpose |
|------|---------|
| `resources/ui/theme_penguin_peaks.tres` | Main Theme resource with color/font overrides |
| `resources/ui/ui_theme_config.tres` | Configurable theme values (colors, font paths) |
| `resources/ui/stylebox_panel_*.tres` | Button/panel styles (normal, hover, pressed, focused, disabled) |
| `resources/ui/stylebox_progress_*.tres` | Progress bar backgrounds and fills |

## 6. Autoloads

| Name | Scene/Script | Purpose |
|------|-------------|---------|
| GameManager | `scenes/ui/game_manager_autoload.tscn` | Application state, save/load, progression |
| SceneTransition | `scenes/ui/scene_transition_autoload.tscn` | Scene navigation, instant restart |
| AudioManager | `scenes/ui/audio_manager.tscn` | Audio bus management, playback |
| UIManager | `scenes/ui/ui_manager_autoload.tscn` | UI screen navigation |
| CrateOpener | `scenes/ui/crate_opener.tscn` | Ice crate opening with rarity rolls |

## 7. Implementation Notes

- All UI built with native Godot `Control` nodes (no custom engine)
- No external UI frameworks or dependencies
- Theme applied via `Theme` resource override on root `Control`
- Audio uses `AudioStreamPlayer2D` nodes on separate buses
- All file paths use `res://` relative paths (no machine-specific paths)
- Placeholder procedural audio used where assets unavailable — documented, not claimed as final
