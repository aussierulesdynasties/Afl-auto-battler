extends SceneTree
## godot --headless --path . --script tests/run_nemesis_tests.gd
## Your nemesis, the coach who missed out on your job (scripts/state/Nemesis.gd): tests/test_nemesis.gd.
## Seeded by design: the career uses replay_seed 4403.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var state: Node = root.get_node("GameState")
	state.autosave_enabled = false
	state.save_path = "user://test_nemesis.save"
	state.settings_path = "user://test_settings.cfg"
	var suite: RefCounted = load("res://tests/test_nemesis.gd").new()
	await suite.run(self)
	for f in suite.failures:
		print("FAIL: ", f)
	quit(0 if suite.failures.is_empty() else 1)
