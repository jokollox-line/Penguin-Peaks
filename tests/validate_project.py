"""Run real Godot validation; fail if the engine logs errors or a test fails."""
import pathlib
import subprocess
import sys
import re

root = pathlib.Path(__file__).resolve().parents[1]
godot = sys.argv[1] if len(sys.argv) > 1 else "godot"
checks = [
    ("Import", ["--editor", "--import"], None),
    ("Resource and scene instantiation", ["--script", "tests/resource_load_check.gd"], "LOAD CHECK failures=0"),
    ("Movement", ["res://tests/runner.tscn"], "MOVEMENT VALIDATION: ALL TESTS PASSED"),
    ("Progression", ["res://tests/progression/runner.tscn"], "PROGRESSION TESTS: ALL TESTS PASSED"),
    ("F5 startup", ["--quit-after", "120"], None),
    ("Playground integration", ["--script", "tests/playground_smoke.gd"], "PLAYGROUND SMOKE failures=0"),
    ("Restart lifecycle", ["--fixed-fps", "60", "--script", "tests/restart_lifecycle.gd"], "RESTART LIFECYCLE failures=0"),
    ("Window-close feedback", ["--fixed-fps", "60", "--script", "tests/window_close_feedback.gd"], "MOVEMENT AUDIO SHUTDOWN drained"),
    ("Directional bank physics", ["--fixed-fps", "60", "--script", "tests/directional_bank_physics.gd"], "DIRECTIONAL BANK PHYSICS failures=0"),
    ("Surf Lab 2.0", ["--fixed-fps", "60", "--script", "tests/surf_lab_v2.gd"], "SURF LAB V2 failures=0"),
    ("Course navigation", ["--fixed-fps", "60", "--script", "tests/course_navigation.gd"], "COURSE NAVIGATION failures=0"),
    ("Procedural Ridge", ["--fixed-fps", "60", "--script", "tests/procedural_course.gd"], "PROCEDURAL COURSE failures=0"),
    ("Terrain module traversal", ["--fixed-fps", "60", "--script", "tests/terrain_module_traversal.gd"], "TERRAIN MODULE TRAVERSAL failures=0"),
    ("Extra terrain modules", ["--fixed-fps", "60", "--script", "tests/extra_module_traversal.gd"], "EXTRA MODULE TRAVERSAL failures=0"),
    ("Advanced terrain modules", ["--fixed-fps", "60", "--script", "tests/extra_module_traversal.gd", "--", "advanced"], "EXTRA MODULE TRAVERSAL failures=0"),
    ("Default terrain showcases", ["--fixed-fps", "60", "--script", "tests/default_terrain_showcases.gd"], "DEFAULT TERRAIN SHOWCASES failures=0"),
    ("Composite Glacier Transfer", ["--fixed-fps", "60", "--script", "tests/composite_glacier_transfer.gd"], "COMPOSITE TRANSFER failures=0"),
    ("Physical Fork Junction", ["--fixed-fps", "60", "--script", "tests/physical_junction.gd"], "PHYSICAL JUNCTION failures=0"),
    ("Physical Fork Sculpt", ["--fixed-fps", "60", "--script", "tests/physical_junction.gd", "--", "sculpt"], "PHYSICAL JUNCTION failures=0"),
    ("Physical Fork Reverse Sculpt", ["--fixed-fps", "60", "--script", "tests/physical_junction.gd", "--", "sculpt_reverse"], "PHYSICAL JUNCTION failures=0"),
    ("Mountain Race Records", ["--script", "tests/mountain_race_records.gd"], "MOUNTAIN RACE RECORDS failures=0"),
    ("Peak Route Graph", ["--script", "tests/peak_route_graph.gd"], "PEAK ROUTE GRAPH failures=0"),
    ("Peak Loading", ["--fixed-fps", "60", "--script", "tests/peak_loading.gd"], "PEAK LOADING failures=0"),
    ("Summit Descent", ["--fixed-fps", "60", "--script", "tests/summit_descent.gd"], "SUMMIT DESCENT failures=0"),
    ("Frozen Waves", ["--fixed-fps", "60", "--script", "tests/frozen_waves.gd"], "FROZEN WAVES failures=0"),
    ("Alpine Mountain", ["--fixed-fps", "60", "--script", "tests/alpine_world.gd"], "ALPINE WORLD failures=0"),
    ("Peak Builder", ["--fixed-fps", "60", "--script", "tests/peak_builder.gd"], "PEAK BUILDER failures=0"),
    ("Mountain Pass integration", ["--script", "tests/mountain_pass_integration.gd"], "MOUNTAIN PASS INTEGRATION failures=0"),
]
failures = []
for name, arguments, marker in checks:
    print(f"\n=== {name} ===", flush=True)
    try:
        result = subprocess.run([godot, "--headless", "--path", str(root), *arguments],
                                cwd=root, capture_output=True, text=True, timeout=120)
    except subprocess.TimeoutExpired:
        print(f"FAILED: {name} (timeout)", flush=True)
        failures.append(name)
        continue
    output = result.stdout + result.stderr
    print(output, flush=True)
    if "ObjectDB instances were leaked" in output:
        print(f"FAILED: {name} (leaked instances)", flush=True)
        failures.append(name)
    elif result.returncode or re.search(r"(?m)^(?:SCRIPT ERROR|ERROR|FAIL:|WARNING: Parent path)", output) or (marker and marker not in output):
        print(f"FAILED: {name}", flush=True)
        failures.append(name)
if failures:
    raise SystemExit("FAILED SUITES: " + ", ".join(failures))
print("ALL VALIDATION CHECKS PASSED")
