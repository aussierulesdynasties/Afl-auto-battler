extends "res://tests/engine_off/run_career_ui_tests.gd"
## godot --headless --path . --script tests/run_career_ui_3_tests.gd
## Part 3 of the career UI suite: LATER_PARTS row 3 of tests/run_career_ui_tests.gd
## (the year step, PC and phone layouts, contracts, restoring a save, topping up the
## list), after the same setup.
## Seeded by design: it inherits SUITE_SEED, and the part's start seed, from that runner.


func _part() -> int:
	return 3
