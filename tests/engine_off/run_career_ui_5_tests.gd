extends "res://tests/engine_off/run_career_ui_tests.gd"
## godot --headless --path . --script tests/run_career_ui_5_tests.gd
## Part 5 of the career UI suite: LATER_PARTS row 5 of tests/run_career_ui_tests.gd
## (the rival board's letter, the ask before a sim, holding skip, skipping a
## season), after the same setup.
## Seeded by design: it inherits SUITE_SEED, and the part's start seed, from that runner.


func _part() -> int:
	return 5
