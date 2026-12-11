extends "res://tests/engine_off/run_career_ui_tests.gd"
## godot --headless --path . --script tests/run_career_ui_7_tests.gd
## Part 7 of the career UI suite: LATER_PARTS row 7 of tests/run_career_ui_tests.gd
## (skip orders, the list tabs, remembered players, the list problem and asking
## around), after the same setup.
## Seeded by design: it inherits SUITE_SEED, and the part's start seed, from that runner.


func _part() -> int:
	return 7
