extends SceneTree
## godot --headless --path . --script tests/run_heirs_tests.gd
## Playing on as your coach's heir (scripts/state/Heirs.gd): tests/test_heirs.gd.
## Seeded by design: the career uses replay_seed 4403.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var state: Node = root.get_node("GameState")
	state.autosave_enabled = false
	state.save_path = "user://test_heirs.save"
	state.settings_path = "user://test_settings.cfg"
	var suite: RefCounted = load("res://tests/test_heirs.gd").new()
	await suite.run(self)
	for f in suite.failures:
		print("FAIL: ", f)
	quit(0 if suite.failures.is_empty() else 1)
