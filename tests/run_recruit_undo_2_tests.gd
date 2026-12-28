extends "res://tests/engine_off/run_recruit_undo_tests.gd"
## godot --headless --path . --script tests/run_recruit_undo_2_tests.gd
## Part 2 of the recruit_undo suite (run_recruit_undo_tests.gd PARTS[1]): newest first, the draft, a reload and a finger on Undo.
## Seeded by design: run_recruit_undo_tests.gd sets SUITE_SEED on every career it opens.


func _part() -> int:
	return 2
