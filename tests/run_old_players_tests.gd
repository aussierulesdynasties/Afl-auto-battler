extends SceneTree
## godot --headless --path . --script tests/run_old_players_tests.gd
## Old players who remember you once they coach (scripts/state/OldPlayers.gd): tests/test_old_players.gd.
## Seeded by design: the career uses replay_seed 7219.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var state: Node = root.get_node("GameState")
	state.autosave_enabled = false
	state.save_path = "user://test_old_players.save"
	state.settings_path = "user://test_settings.cfg"
	var suite: RefCounted = load("res://tests/test_old_players.gd").new()
	await suite.run(self)
	for f in suite.failures:
		print("FAIL: ", f)
	quit(0 if suite.failures.is_empty() else 1)
