# Course Specification — Course 03: Against Gravity

**Course ID:** course_03
**Version:** 1
**Name:** Against Gravity
**Mountain:** Absolute Zero
**Difficulty:** Insane
**Scene:** `scenes/maps/course_03_against_gravity.tscn`
**Definition:** `resources/courses/course_03_against_gravity.tres`
**Environment:** `cosmic_aurora.tscn`

## 1. Design intent

High-skill surf course with narrow ramps, large aerial gaps, and precise landings. Requires advanced air-strafing and momentum preservation across multiple linked technical sections. No margin for error.

## 2. Course parameters

| Parameter | Value |
|-----------|-------|
| par_bronze | 120.0s |
| par_silver | 90.0s |
| par_gold | 60.0s |
| par_platinum | 40.0s |
| target_completion_min | 60.0s |
| target_completion_max | 120.0s |
| out_of_bounds_y | -40.0 |
| requires_interrupted_run | true |
| practice_checkpoints | none |

## 3. Geometry layout

| Element | Position | Rotation | Description |
|---------|----------|----------|-------------|
| Start pad | (0, 12, -15) | flat | Narrow spawn at high elevation |
| Ramp 1 (surf) | (-1, 8, -7) | -45° X | Narrow steep surf ramp, width 3m |
| Ramp 2 (surf) | (1, 0, 5) | -45° X | Narrow steep surf ramp, width 3m |
| Ramp 3 (surf) | (-1, 4, 13) | -45° X | Narrow steep surf ramp, width 3m |
| Finish platform | (-1, 0, 20) | flat | Narrow precision landing, 2m wide |
| Finish gate | (-1, 2, 21) | — | Visual arch + FinishTrigger |

## 4. Critical path

1. Spawn on narrow start pad at (0, 12, -15)
2. Drop onto Ramp 1 (-45°, narrow, width 3m)
3. Surf down Ramp 1, preserving momentum
4. Launch across large aerial gap to Ramp 2
5. Air-strafe precisely to land on narrow Ramp 2 (width 3m)
6. Surf down Ramp 2, launch to Ramp 3
7. Land precisely on Ramp 3, surf to finish
8. Land on 2m-wide finish platform
9. Pass through FinishTrigger

## 5. Physics compatibility

- All ramps at -45°: SURF surfaces, normal.dot(UP) ≈ 0.707 < 0.85
- Narrow width (3m): requires precise alignment, minimal lateral error tolerance
- Large aerial gaps: require advanced air-strafing (alternating left/right input) to build and direct air speed
- max_air_speed 2200 and air_accel_limit 60/sec: air speed must be built gradually across multiple strafes
- Finish platform 2m wide: pixel-perfect landing required

## 6. Validation requirements

- [ ] Course loads without errors
- [ ] All three ramp-to-ramp transfers achievable with expert air-strafing
- [ ] Finish platform landing achievable (2m target)
- [ ] No collision bugs causing uncontrolled speed generation
- [ ] No artificial speed boosts from animation or collision
- [ ] Course completable within 60-120s by expert player
- [ ] OutOfBounds trigger fails run when penguin falls below y=-40

## 7. Known limitations

- Visual polish is placeholder geometry
- No visual landing aids on finish platform
- High difficulty may require physics tuning validation before final balancing
