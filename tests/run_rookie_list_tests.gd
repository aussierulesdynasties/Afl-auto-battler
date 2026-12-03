extends SceneTree
## godot --headless --path . --script tests/run_rookie_list_tests.gd
## Run a headless editor import first on a fresh clone to register global classes.
## Runs part one of tests/test_rookie_list.gd (its PARTS); run_rookie_list_2_tests.gd runs
## part two.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	_isolate_saves()
	# A suite that fails to compile must fail the run, not hang it.
	var script = load("res://tests/test_rookie_list.gd")
	if script == null or not script.can_instantiate():
		push_error("Could not load res://tests/test_rookie_list.gd")
		quit(1)
		return
	var suite = script.new()
	await suite.run(self, _part())
	quit(0 if suite.failures.is_empty() else 1)


## Which part of tests/test_rookie_list.gd this runner runs (its PARTS, from 1).
func _part() -> int:
	return 1


## Never touch a real career save or settings file from a test run. Each part
## has its own files, so two parts run side by side never share a save.
func _isolate_saves() -> void:
	var gs = root.get_node("GameState")
	var tag := "" if _part() == 1 else "_%d" % _part()
	gs.autosave_enabled = false
	gs.save_path = "user://test_rookie_list%s.save" % tag
	gs.settings_path = "user://test_settings%s.cfg" % ("" if _part() == 1 else "_rookie_list" + tag)
