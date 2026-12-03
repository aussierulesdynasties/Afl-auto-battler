extends SceneTree
## godot --headless --path . --script tests/run_owasp_tests.gd
## The OWASP Top 10 (2025) pass over the game's own surfaces (intake:testing-owasp):
## export settings, text markup, Forge specs, backups, the settings file and
## ground packs. No career is played; tests/run_owasp_logic_tests.gd plays one
## for the recruiting rules. Each test is listed under its category in run().


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	_isolate_saves()
	# A suite that fails to compile must fail the run, not hang it.
	var script = load("res://tests/test_owasp.gd")
	if script == null or not script.can_instantiate():
		push_error("Could not load res://tests/test_owasp.gd")
		quit(1)
		return
	var suite = script.new()
	suite.run()
	quit(0 if suite.failures.is_empty() else 1)


## Never touch a real career save or settings file from a test run.
func _isolate_saves() -> void:
	var gs = root.get_node("GameState")
	gs.autosave_enabled = false
	gs.save_path = "user://test_career.save"
	gs.settings_path = "user://test_settings.cfg"
