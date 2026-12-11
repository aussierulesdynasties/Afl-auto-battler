extends SceneTree
## godot --headless --path . --script tests/run_club_tests.gd
## Runs part one of the club suite: tests/test_club.gd PARTS[0].
## run_club_2_tests.gd and run_club_3_tests.gd run the other parts.
## Run a headless editor import first on a fresh clone to register global classes.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	_isolate_saves()
	# A suite that fails to compile must fail the run, not hang it.
	var script = load("res://tests/test_club.gd")
	if script == null or not script.can_instantiate():
		push_error("Could not load res://tests/test_club.gd")
		quit(1)
		return
	var suite = script.new()
	suite.run(_part())
	quit(0 if suite.failures.is_empty() else 1)


## Which part of tests/test_club.gd this runner runs (its PARTS, from 1).
func _part() -> int:
	return 1


## Never touch a real career save or settings file from a test run. Each later
## part has its own files, so two parts run side by side never share a save.
func _isolate_saves() -> void:
	var gs = root.get_node("GameState")
	var tag := "" if _part() == 1 else "_club_%d" % _part()
	gs.autosave_enabled = false
	gs.save_path = "user://test%s_career.save" % tag
	gs.settings_path = "user://test%s_settings.cfg" % tag
