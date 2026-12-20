# Course Catalogue — Penguin Peaks

**Title:** Penguin Peaks
**Total courses:** 30 (6 mountains × 5 difficulties)
**Implemented:** 3 (Course 01, 02, 03)
**Documented only:** 27 (Course 04–30)
**Mountain progression:** Rookie Ridge → Flipper Forest → Glacier Valley → Avalanche Alley → Cloudbreaker → Absolute Zero

## Course ID scheme

`course_NN` where NN = 01–30. Course 01–03 are implemented as playable scenes. Course 04–30 are design concepts awaiting production.

## 1. Rookie Ridge — Easy (Courses 01–05)

Theme: Gentle alpine slopes, sunny daytime, wide forgiving geometry.

| ID | Name | Difficulty | Description | Est. time | Status |
|----|------|------------|-------------|-----------|--------|
| course_01 | First Flight | Easy | Introductory course. Wide surf ramps, forgiving landings, basic left/right surfing, single aerial transfer, tutorial signage. | 30–60s | **Implemented** |
| course_02 | Bunny Slope | Easy | Wide ground ramps with gentle surf transitions. Teaches ground acceleration and basic ramp entry/exit. | 25–50s | Documented |
| course_03 | Snowplow Run | Easy | Flat approach leading to one wide -35° surf ramp, broad landing, finish. Minimal air time. | 20–45s | Documented |
| course_04 | Ice Glide | Easy | Long straight surf section with wide walls, teaching momentum preservation without turns. | 35–65s | Documented |
| course_05 | Penguin Launch | Easy | Jump-focused introduction. Small ramps, low gaps, teaches jump timing and air awareness. | 25–55s | Documented |

## 2. Flipper Forest — Normal (Courses 06–10)

Theme: Pine-lined runs, wood-and-ice structures, dusk lighting. Moderate technical demand.

| ID | Name | Difficulty | Description | Est. time | Status |
|----|------|------------|-------------|-----------|--------|
| course_06 | Timber Slide | Normal | Mixed ground/surf ramps weaving between pine trees. Introduces tree-lined corridor surfing. | 35–70s | Documented |
| course_07 | Flipper Gap | Normal | First opposing ramp pair. Moderate transfer gap requiring basic air-strafing. | 40–75s | Documented |
| course_08 | Wooden Wallride | Normal | Surf ramps adjacent to wooden cabin structures. Teaches wall proximity awareness. | 35–65s | Documented |
| course_09 | Forest Transfer | Normal | Multiple sequential transfers between narrow ramps. Introduces route consistency. | 45–80s | Documented |
| course_10 | Dusk Descent | Normal | Longer course with varied ramp angles and one optional faster route. | 45–85s | Documented |

## 3. Glacier Valley — Hard (Courses 11–15)

Theme: Deep ice caves, blue aurora lighting, night. Technical momentum management.

| ID | Name | Difficulty | Description | Est. time | Status |
|----|------|------------|-------------|-----------|--------|
| course_11 | Cold Rush | Hard | Opposing ramps, momentum management, curved trajectories, technical transfers, optional faster route. | 45–90s | **Implemented** |
| course_12 | Crystal Traverse | Hard | Ice-crystal-lined ramps requiring precise line choice through narrow gaps. | 50–95s | Documented |
| course_13 | Aurora Air | Hard | Large aerial transfers between high ramps under aurora sky. Advanced air control. | 55–100s | Documented |
| course_14 | Ice Cave Loop | Hard | Curved surf ramps forming a near-loop. Continuous momentum management. | 50–90s | Documented |
| course_15 | Blue Abyss | Hard | Multi-section course with varying ramp angles and one critical precision landing. | 50–100s | Documented |

## 4. Avalanche Alley — Expert (Courses 16–20)

Theme: Crumbling snow, falling debris, dawn storms. Precision and speed.

| ID | Name | Difficulty | Description | Est. time | Status |
|----|------|------------|-------------|-----------|--------|
| course_16 | Storm Run | Expert | Narrow ramps with wind visuals. Requires consistent line holding through gusts. | 55–105s | Documented |
| course_17 | Avalanche Drop | Expert | Vertical drop entry into high-speed surf section. Large speed management challenge. | 60–110s | Documented |
| course_18 | Ice Cliff Transfer | Expert | Transfer from vertical ice cliff to surf ramp. Commitment jump with no bail option. | 50–95s | Documented |
| course_19 | Dawn Chaser | Expert | Time-sensitive route with optional shortcut requiring advanced air-strafing. | 55–105s | Documented |
| course_20 | Crumbling Ridge | Expert | Sequential narrow landings with decaying platform widths. Precision under pressure. | 60–115s | Documented |

## 5. Cloudbreaker — Extreme (Courses 21–25)

Theme: High-altitude peaks, cloud sea, sunrise. Aerial-focused surfing.

| ID | Name | Difficulty | Description | Est. time | Status |
|----|------|------------|-------------|-----------|--------|
| course_21 | Cloud Surf | Extreme | Mostly airborne course with small ramp targets. Extensive air-strafing required. | 65–120s | Documented |
| course_22 | Sunrise Gap | Extreme | Large aerial gaps between floating ramps. No ground safety net. | 70–130s | Documented |
| course_23 | Sky Transfer | Extreme | Multiple linked air transfers with momentum carry between each. | 60–115s | Documented |
| course_24 | Thin Air | Extreme | Narrow ramps at altitude. Small error margin on every section. | 65–125s | Documented |
| course_25 | Cloudbreaker Crown | Extreme | Full mountain summit course. All extreme techniques combined. | 75–140s | Documented |

## 6. Absolute Zero — Insane (Courses 26–30)

Theme: Frozen void, neon ice, midnight aurora. Maximum skill ceiling.

| ID | Name | Difficulty | Description | Est. time | Status |
|----|------|------------|-------------|-----------|--------|
| course_26 | Against Gravity | Insane | Narrow ramps, large aerial gaps, precise landings, multiple linked technical sections, advanced air-strafing. | 60–120s | **Implemented** |
| course_27 | Zero Point | Insane | Minimal ground contact. Nearly continuous air with micro-ramp targets. | 70–130s | Documented |
| course_28 | Neon Abyss | Insane | Dark course with neon-lit ramp edges. Visual readability under low light. | 75–140s | Documented |
| course_29 | Absolute Edge | Insane | Single-error course. One missed landing ends the run. World-record pacing. | 80–150s | Documented |
| course_30 | Final Descent | Insane | Summit-to-base run combining every technique. The definitive Penguin Peaks challenge. | 90–160s | Documented |

## Implementation notes

- Courses 01–03 have playable scenes under `scenes/maps/` and CourseDefinition resources under `resources/courses/`.
- Courses 04–30 require: course .tres resource, course .tscn scene, geometry build, playtesting, and tuning before implementation.
- Do not implement courses 04–30 until movement physics tuning is finalized (see docs/PHYSICS_TUNING.md).
