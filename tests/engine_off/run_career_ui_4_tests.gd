extends "res://tests/engine_off/run_career_ui_tests.gd"
## godot --headless --path . --script tests/run_career_ui_4_tests.gd
## Part 4 of the career UI suite: LATER_PARTS row 4 of tests/run_career_ui_tests.gd
## (every event card fits, the sacked coach's offers, the season review), after the
## same setup.
## Seeded by design: it inherits SUITE_SEED, and the part's start seed, from that runner.


func _part() -> int:
	return 4
