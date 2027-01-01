extends SceneTree
## godot --headless --path . --script tests/run_old_assistants_tests.gd
## The coaches who worked under you and moved on (scripts/state/OldAssistants.gd): tests/test_old_assistants.gd.
## Seeded by design: the career uses replay_seed 4403.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var state: Node = root.get_node("GameState")
	state.autosave_enabled = false
	state.save_path = "user://test_old_assistants.save"
	state.settings_path = "user://test_settings.cfg"
	var suite: RefCounted = load("res://tests/test_old_assistants.gd").new()
	await suite.run(self)
	for f in suite.failures:
		print("FAIL: ", f)
	quit(0 if suite.failures.is_empty() else 1)
