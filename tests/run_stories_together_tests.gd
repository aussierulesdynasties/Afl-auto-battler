extends SceneTree
## godot --headless --path . --script tests/run_stories_together_tests.gd
## What the story features do to each other over a long career: tests/test_stories_together.gd.
## Seeded by design: the career uses replay_seed 3030.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var state: Node = root.get_node("GameState")
	state.autosave_enabled = false
	state.save_path = "user://test_stories_together.save"
	state.settings_path = "user://test_settings.cfg"
	var suite: RefCounted = load("res://tests/test_stories_together.gd").new()
	suite.run()
	for f in suite.failures:
		print("FAIL: ", f)
	quit(0 if suite.failures.is_empty() else 1)
