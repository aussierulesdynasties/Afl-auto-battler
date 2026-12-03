extends SceneTree
## godot --headless --path . --script tests/run_expansion_package_tests.gd
## Runs part one of the expansion package suite (how a new club builds its
## list) headless: tests/test_expansion_package.gd PARTS[0].
## run_expansion_package_2_tests.gd and _3 run the other parts.
## Run through tools/run_tests.sh like the other suites.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	_isolate_saves()
	var script = load("res://tests/test_expansion_package.gd")
	if script == null or not script.can_instantiate():
		push_error("Could not load res://tests/test_expansion_package.gd")
		quit(1)
		return
	var suite = script.new()
	suite.run(_part())
	quit(0 if suite.failures.is_empty() else 1)


## Which part of tests/test_expansion_package.gd this runner runs (its PARTS, from 1).
func _part() -> int:
	return 1


## Never touch a real career save or settings file from a test run. Each part
## has its own files, so two parts run side by side never share a save.
func _isolate_saves() -> void:
	var gs = root.get_node("GameState")
	var tag := "" if _part() == 1 else "_%d" % _part()
	gs.autosave_enabled = false
	gs.save_path = "user://test_expansion_package%s_career.save" % tag
	gs.settings_path = "user://test_expansion_package%s_settings.cfg" % tag
	gs.delete_saved_career()
