extends SceneTree
## godot --headless --path . --fixed-fps 60 --script tests/run_ruck_contest_clips_tests.gd
## Run a headless editor import first on a fresh clone to register global classes.
## Seeded by design: it reads two clips; nothing random runs.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var gs = root.get_node("GameState")      # never touch a real career save or settings file
	gs.autosave_enabled = false
	gs.save_path = "user://test_career.save"
	gs.settings_path = "user://test_settings.cfg"
	# A suite that fails to compile must fail the run, not hang it.
	var script = load("res://tests/test_ruck_contest_clips.gd")
	if script == null or not script.can_instantiate():
		push_error("Could not load res://tests/test_ruck_contest_clips.gd")
		quit(1)
		return
	var suite = script.new()
	await suite.run()
	quit(0 if suite.failures.is_empty() else 1)
