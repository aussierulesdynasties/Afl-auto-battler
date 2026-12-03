extends SceneTree
## godot --headless --path . --script tests/run_legacy_2000_long_2_tests.gd
## Part 2 of the 2000 career: loads the 2014 save part 1 (legacy_2000_long) wrote,
## so run that suite first (tests/test_legacy_2000_long.gd).
## Seeded by design: it plays on the career part 1 began with SUITE_SEED 2000.
## Run a headless editor import first on a fresh clone to register global classes.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	_isolate_saves()
	# A suite that fails to compile must fail the run, not hang it.
	var script = load("res://tests/test_legacy_2000_long.gd")
	if script == null or not script.can_instantiate():
		push_error("Could not load res://tests/test_legacy_2000_long.gd")
		quit(1)
		return
	var suite = script.new()
	suite.part = 2
	await suite.run()
	quit(0 if suite.failures.is_empty() else 1)


## Never touch a real career save or settings file from a test run.
func _isolate_saves() -> void:
	var gs = root.get_node("GameState")
	gs.autosave_enabled = false
	gs.save_path = "user://test_career.save"
	gs.settings_path = "user://test_settings.cfg"
