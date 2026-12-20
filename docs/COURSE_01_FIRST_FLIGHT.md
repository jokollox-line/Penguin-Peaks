# Course Specification — Course 01: First Flight

**Course ID:** course_01
**Version:** 1
**Name:** First Flight
**Mountain:** Rookie Ridge
**Difficulty:** Easy
**Scene:** `scenes/maps/course_01_first_flight.tscn`
**Definition:** `resources/courses/course_01_first_flight.tres`
**Environment:** `sunny_alpine.tscn`

## 1. Design intent

Introductory surf course teaching the fundamentals of belly-slide and air movement. Wide ramps, forgiving landings, basic left/right surfing, and a single simple aerial transfer. Clear tutorial signage at the start gate.

## 2. Course parameters

| Parameter | Value |
|-----------|-------|
| par_bronze | 60.0s |
| par_silver | 45.0s |
| par_gold | 30.0s |
| par_platinum | 20.0s |
| target_completion_min | 30.0s |
| target_completion_max | 60.0s |
| out_of_bounds_y | -20.0 |
| requires_interrupted_run | true |
| practice_checkpoints | none |

## 3. Geometry layout

| Element | Position | Rotation | Description |
|---------|----------|----------|-------------|
| Start pad | (0, 0.5, -12) | flat | Wide flat spawn area |
| Ramp 1 (surf) | (0, 2.5, -4) | -35° X | Wide surf ramp, drop ~5.7m over 10m length |
| Ramp 2 (ground) | (0, -0.5, 6) | -25° X | Wide landing ramp, forgiving angle |
| Finish pad | (0, 0.2, 14) | flat | Finish approach platform |
| Start gate | (0, 2, -11) | — | Visual arch + StartTrigger |
| Finish gate | (0, 2, 15) | — | Visual arch + FinishTrigger |

## 4. Critical path

1. Spawn on start pad at (0, 6, -10)
2. Accelerate forward onto Ramp 1 (-35° surf surface)
3. Surf down Ramp 1, maintaining momentum
4. Launch from ramp end at z≈2, small air transfer to Ramp 2
5. Land on Ramp 2 (-25° ground surface), friction gently scrubs speed
6. Ride to finish pad at z≈14
7. Pass through FinishTrigger at (0, 2, 15)

## 5. Physics compatibility

- Ramp 1 at -35°: normal.dot(UP) ≈ 0.819 < 0.85 → SURF surface. Surface gravity pulls penguin down ramp; low friction preserves momentum.
- Ramp 2 at -25°: normal.dot(UP) ≈ 0.906 > 0.85 → GROUND surface. Ground friction scrubs speed gently for forgiving landings.
- Start pad is flat GROUND for initial acceleration.
- Jump from Ramp 1 to Ramp 2 is within achievable air distance at moderate speed (~800-1000 units).

## 6. Validation requirements

- [ ] Course loads without errors
- [ ] Penguin spawns at start position
- [ ] StartTrigger begins run when penguin enters
- [ ] FinishTrigger ends run and awards medal
- [ ] OutOfBounds trigger fails run when penguin falls below y=-20
- [ ] Course completable in 30-60s by competent player
- [ ] No collision bugs causing uncontrolled speed generation
- [ ] Ramp-to-ramp transfer achievable without excessive air-strafing

## 7. Known limitations

- No tutorial signage text implemented (visual gate only)
- Visual polish is placeholder geometry; final art pending asset production
