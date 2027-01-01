extends SceneTree
## godot --headless --path . --script tests/run_presidents_tests.gd
## The club presidents (scripts/state/Presidents.gd): tests/test_presidents.gd.
## Seeded by design: the career uses replay_seed 4403.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var state: Node = root.get_node("GameState")
	state.autosave_enabled = false
	state.save_path = "user://test_presidents.save"
	state.settings_path = "user://test_settings.cfg"
	var suite: RefCounted = load("res://tests/test_presidents.gd").new()
	await suite.run(self)
	for f in suite.failures:
		print("FAIL: ", f)
	quit(0 if suite.failures.is_empty() else 1)
