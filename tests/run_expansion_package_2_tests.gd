extends "res://tests/run_expansion_package_tests.gd"
## godot --headless --path . --script tests/run_expansion_package_2_tests.gd
## Part 2 of the expansion package suite (tests/test_expansion_package.gd
## PARTS[1]): a build saved and loaded mid-way: the list, approaches and Canberra choice
## survive a reload.
## Seeded by design: test_expansion_package.gd sets SUITE_SEED before every part.


func _part() -> int:
	return 2
