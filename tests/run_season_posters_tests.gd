extends SceneTree
## godot --headless --path . --script tests/run_season_posters_tests.gd
## The season posters (scripts/sim/SeasonPosters.gd, scripts/ui/SeasonPoster.gd, SeasonPosterFrame.gd,
## SeasonPosterWall.gd): tests/test_season_posters.gd. Seeded by design: the career uses replay_seed 3107.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var state: Node = root.get_node("GameState")
	state.autosave_enabled = false
	state.save_path = "user://test_season_posters.save"
	state.settings_path = "user://test_settings.cfg"
	var suite: RefCounted = load("res://tests/test_season_posters.gd").new()
	await suite.run(self)
	for f in suite.failures:
		print("FAIL: ", f)
	quit(0 if suite.failures.is_empty() else 1)
