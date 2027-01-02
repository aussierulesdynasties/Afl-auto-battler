extends SceneTree
## godot --headless --path . --script tests/run_coach_turns_tests.gd
## A rival coach who changes with what happens to him: tests/test_coach_turns.gd.
## Seeded by design: the career uses replay_seed 4040.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var state: Node = root.get_node("GameState")
	state.autosave_enabled = false
	state.save_path = "user://test_coach_turns.save"
	state.settings_path = "user://test_settings.cfg"
	var suite: RefCounted = load("res://tests/test_coach_turns.gd").new()
	suite.run()
	for f in suite.failures:
		print("FAIL: ", f)
	quit(0 if suite.failures.is_empty() else 1)
