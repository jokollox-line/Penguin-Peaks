# World & Surf 2.0 — initial physics gate (#19–21)

## Run the lab

From the mountain-first hub select **Developer Tools → Surf Lab 2.0**. Hold W for the introductory line, use A/D with mouse aim to steer, Space to jump, R to retry, Esc to pause. The original physics lab is still available for diagnostic stations. This is a separate laboratory, not a second mountain or a published/timed line. The canonical world, seed registry and existing saves are untouched.

## Geometry and controller

The 79 m demonstration from spawn to finish uses two original continuous, cross-banked ribbon meshes with matching trimesh collision. There is a genuine 8 m empty gap between launch and catch, an upturned launch lip, opposite-bank catch and flat runout. Decorative silhouettes are not collision. The actual penguin capsule, camera, inputs and physics configuration are reused. The introductory line is intentionally forgiving; technical curves, air transfers and alternate route choices remain future work.

Audit of main `c09120b9bee0179c0a8fb105befb3013c8a984a8` in Godot 4.8 (Linux, headless) found two obsolete selector tests that failed parsing and a Mountain Pass forward-only finish failure. In the new lab with the unmodified controller, movement entered SURF but velocity collapsed to ~0.245 m/s downhill; it never reached the gap during 1,000 ticks. Godot grounded movement flattens vertical velocity, so subsequent projection to the slope repeatedly attenuates the tangent. The fix carries the pre-move tangent through clean grounded contact (including floor snap), but does not restore it through conflicting collision normals. Air/landing behavior is otherwise unchanged. The fix does not add a velocity boost. Legacy race ghost/personal-best records are keyed by physics version; bump that key rather than mixing times from different movement rules. Existing record files are not deleted.

## Reproduction

```sh
godot --headless --editor --import
godot --headless --fixed-fps 60 --script tests/surf_lab_v2.gd
python tests/validate_project.py godot
```

The new regression drives from a stationary spawn using input actions. It checks an empty gap with a physics ray, actual SURF state before and after the gap, airborne crossing, landing velocity, finish without reset, retry, and a second uninterrupted run with an air-strafe input. No injected velocity or position during either run. Observed at 60 physics ticks/s: initial bank 71 ticks; 31 ticks airborne within gap; takeoff 14.51 m/s; first catch 18.58 m/s; peak 22.16 m/s (~79.8 km/h); air-strafe lateral -2.12 m/s. Landing speed is not an energy-efficiency metric because gravity and air input act during flight.

Legacy course navigation tests now launch the retired standalone course fixtures directly while verifying actual clicks through the current mountain-first menu, race, lab and character preview. Legacy seed regression continues to exercise the exact practice seed, restart and canonical identity via the old generator's API, rather than a removed UI. Mountain Pass still requires a genuine finish; its slide-to-waddle test now brakes after the finish instead of requiring unintended speed loss in the middle of the course.

## Remaining gates

This is not a full mountain rebuild. Validate interactive game feel and Windows CI, test both directional banks and wall/corner impacts more extensively, author mountain-scale curves and modular transfers, and integrate proven geometry into Peak Builder and geography-aware seeds. Existing registry and timing contract remain unchanged.

Validation on the refreshed main sources: all 12 validator suites passed in headless Godot 4.8; after the record-key bump, the Mountain Pass test also passed with an explicit old-key separation assertion. The engine reported four leaked audio stream/playback objects at shutdown on both the unmodified controller baseline and the new lab; track cleanup under #31. Windows and interactive graphics/feel are not yet verified by this run.
