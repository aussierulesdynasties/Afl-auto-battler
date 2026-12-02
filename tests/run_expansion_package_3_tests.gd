extends "res://tests/run_expansion_package_tests.gd"
## godot --headless --path . --script tests/run_expansion_package_3_tests.gd
## Part 3 of the expansion package suite (tests/test_expansion_package.gd
## PARTS[2]): saves made before the package existed: one before 2028 gets the
## package, one past 2028 keeps its Tasmania, and both keep Canberra.
## Seeded by design: test_expansion_package.gd sets SUITE_SEED before every part.


func _part() -> int:
	return 3
