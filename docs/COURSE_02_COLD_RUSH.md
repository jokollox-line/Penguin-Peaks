# Course Specification — Course 02: Cold Rush

**Course ID:** course_02
**Version:** 1
**Name:** Cold Rush
**Mountain:** Glacier Valley
**Difficulty:** Hard
**Scene:** `scenes/maps/course_02_cold_rush.tscn`
**Definition:** `resources/courses/course_02_cold_rush.tres`
**Environment:** `blue_crystal_cavern.tscn`

## 1. Design intent

Technical surf course featuring opposing ramps, momentum management, curved trajectories, and technical transfers. Includes an optional faster route for skilled players. Teaches air-strafing between opposing ramp faces.

## 2. Course parameters

| Parameter | Value |
|-----------|-------|
| par_bronze | 90.0s |
| par_silver | 70.0s |
| par_gold | 50.0s |
| par_platinum | 35.0s |
| target_completion_min | 45.0s |
| target_completion_max | 90.0s |
| out_of_bounds_y | -25.0 |
| requires_interrupted_run | true |
| practice_checkpoints | none |

## 3. Geometry layout

| Element | Position | Rotation | Description |
|---------|----------|----------|-------------|
| Start pad | (0, 8, -12) | flat | Wide spawn area at elevation |
| Approach ramp | (0, 6.5, -7) | -15° X | Gentle ground approach |
| Ramp Left (surf) | (-3, 2.5, -1) | -35° X | Left opposing ramp, surf surface |
| Ramp Right (surf) | (3, 2.5, 9) | -35° X, 180° Y | Right opposing ramp, mirrored |
| Landing platform | (3, 0.2, 17) | flat | Post-transfer landing |
| Shortcut ramp | (-1, 5, 1) | -45° X | Optional faster route (steeper, narrower) |
| Finish gate | (3, 2, 20) | — | Visual arch + FinishTrigger |

## 4. Critical path

1. Spawn on start pad at (0, 8, -12)
2. Accelerate down approach ramp to Ramp Left
3. Surf down Ramp Left (-35°, x=-3), building momentum
4. Launch across opposing gap to Ramp Right (x=+3)
5. Air-strafe to align with Ramp Right face
6. Land on Ramp Right, surf down to landing platform
7. Ride to finish gate at z≈20

## 5. Optional faster route

From Ramp Left, instead of transferring to Ramp Right, launch from Shortcut Ramp (-45°, x=-1) directly toward the finish platform. Higher risk (steeper, narrower), but saves time by skipping Ramp Right.

## 6. Physics compatibility

- Both opposing ramps at -35°: SURF surfaces, momentum-critical transfers
- Air gap between ramps: requires directional air acceleration to cross x=-3 to x=+3
- Shortcut at -45°: steep SURF surface, high speed but narrow target
- Landing platform is flat GROUND for safe finish approach

## 7. Validation requirements

- [ ] Course loads without errors
- [ ] Opposing ramp transfer achievable at moderate speed
- [ ] Shortcut route is faster but riskier (optional, not required)
- [ ] No uncontrolled speed generation from collision bugs
- [ ] Course completable in 45-90s by competent player
- [ ] OutOfBounds trigger fails run when penguin falls below y=-25

## 8. Known limitations

- Visual polish is placeholder geometry
- No visual indicator distinguishing shortcut vs main route
