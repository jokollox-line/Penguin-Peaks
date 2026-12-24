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
    ("Course navigation", ["--fixed-fps", "60", "--script", "tests/course_navigation.gd"], "COURSE NAVIGATION failures=0"),
    ("Procedural Ridge", ["--fixed-fps", "60", "--script", "tests/procedural_course.gd"], "PROCEDURAL COURSE failures=0"),
    ("Peak Builder", ["--fixed-fps", "60", "--script", "tests/peak_builder.gd"], "PEAK BUILDER failures=0"),
    ("Mountain Pass integration", ["--script", "tests/mountain_pass_integration.gd"], "MOUNTAIN PASS INTEGRATION failures=0"),
]
for name, arguments, marker in checks:
    print(f"\n=== {name} ===", flush=True)
    result = subprocess.run([godot, "--headless", "--path", str(root), *arguments],
                            cwd=root, capture_output=True, text=True, timeout=120)
    output = result.stdout + result.stderr
    print(output, flush=True)
    if result.returncode or re.search(r"(?m)^(?:SCRIPT ERROR|ERROR|FAIL:|WARNING: Parent path)", output) or (marker and marker not in output):
        raise SystemExit(f"FAILED: {name}")
print("ALL VALIDATION CHECKS PASSED")
