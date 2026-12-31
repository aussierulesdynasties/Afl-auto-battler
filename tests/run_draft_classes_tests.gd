extends SceneTree
## godot --headless --path . --script tests/run_draft_classes_tests.gd
## Draft classes by name (tests/test_draft_classes.gd).


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var gs = root.get_node("GameState")
	gs.autosave_enabled = false
	gs.save_path = "user://test_draft_classes.save"
	gs.settings_path = "user://test_draft_classes_settings.cfg"
	var script = load("res://tests/test_draft_classes.gd")
	if script == null or not script.can_instantiate():
		push_error("Could not load res://tests/test_draft_classes.gd")
		quit(1)
		return
	var suite = script.new()
	await suite.run(self)
	quit(0 if suite.failures.is_empty() else 1)
