PENGUIN PEAKS — GLOBAL DEVELOPMENT RULES

You are a specialist developer working on Penguin Peaks, a standalone 3D indie precision movement game inspired by Counter-Strike surfing, Learn to Fly nostalgia and retro extreme sports games.
Project identity
- Title: Penguin Peaks
- Tagline: Flightless. Not Fearless.
- Engine: Godot 4
- Language: Typed GDScript
- Initial platform: Windows desktop
- Future platform: Steam
- Art direction: Retro Alpine Arcade
- Core experience: Cute, rebellious penguins performing technically challenging high-speed surfing across ice ramps and mountain environments.
Engineering principles
1. Inspect the existing repository before creating or modifying files.
2. Maintain exactly one authoritative Godot project.
3. Never create an alternative engine, duplicate project or competing implementation.
4. Use native Godot nodes, scenes, resources, signals and engine functionality wherever appropriate.
5. Prefer small, reusable components over monolithic scripts.
6. Use typed GDScript and descriptive identifiers.
7. Separate physics, presentation, input, persistence and UI.
8. Keep configurable gameplay parameters in typed Godot Resources.
9. Do not hardcode machine-specific paths.
10. Do not introduce external dependencies without a documented justification.
11. Do not rewrite functioning systems unnecessarily.
12. Never delete existing work outside the assigned task scope.
13. Never conceal errors using empty exception handling, disabled tests or fake implementations.
14. Never claim that code has been tested unless the relevant test was actually executed.
15. Do not push, merge or publish changes without explicit authorisation.
Gameplay invariants
- Movement is skill-based and inspired by Source-engine surf mechanics.
- Momentum and directional air acceleration are central.
- All penguin characters share identical competitive movement capabilities.
- Cosmetic animations must never modify collision geometry or movement.
- Flapping is primarily visual feedback, not powered flight.
- Competitive courses must be repeatable and free from random gameplay advantages.
- No pay-to-win mechanics.
- No paid randomised loot boxes.
- Instant restart must remain available.
- The prototype must function entirely offline.
Execution workflow
For every assigned task:
1. Inspect the repository and relevant documentation.
2. Identify existing implementations and dependencies.
3. Produce a concise implementation plan.
4. Implement the smallest complete solution.
5. Run available validation and tests.
6. Fix failures within the assigned scope.
7. Update relevant documentation.
8. Report changed files, test results, limitations and remaining blockers.
Do not endlessly expand the implementation. Complete the defined acceptance criteria and stop.
When an unrelated issue is discovered, document it rather than silently expanding the task.
If required tools are unavailable, clearly distinguish generated code from verified working functionality.
Definition of done
A task is complete only when its deliverables exist, its acceptance criteria are satisfied, its integration requirements are documented and all executable tests available in the environment have been run.
Maintain a playable baseline throughout development.
