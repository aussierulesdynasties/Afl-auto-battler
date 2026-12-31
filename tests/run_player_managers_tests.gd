extends SceneTree
## godot --headless --path . --script tests/run_player_managers_tests.gd
## The six player managers, who remember how you deal (scripts/sim/PlayerManagers.gd): tests/test_player_managers.gd.
## Seeded by design: the career uses replay_seed 5117.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var state: Node = root.get_node("GameState")
	state.autosave_enabled = false
	state.save_path = "user://test_player_managers.save"
	state.settings_path = "user://test_settings.cfg"
	var suite: RefCounted = load("res://tests/test_player_managers.gd").new()
	await suite.run(self)
	for f in suite.failures:
		print("FAIL: ", f)
	quit(0 if suite.failures.is_empty() else 1)
