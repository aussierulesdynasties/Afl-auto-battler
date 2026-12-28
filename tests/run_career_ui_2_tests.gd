extends "res://tests/engine_off/run_career_ui_tests.gd"
## godot --headless --path . --script tests/run_career_ui_2_tests.gd
## Part 2 of the career UI suite: LATER_PARTS row 2 of tests/run_career_ui_tests.gd
## (season awards, Back, finals cards, event cards, then new careers to the
## interview), after the same setup.
## Seeded by design: it inherits SUITE_SEED, and the part's start seed, from that runner.


func _part() -> int:
	return 2
