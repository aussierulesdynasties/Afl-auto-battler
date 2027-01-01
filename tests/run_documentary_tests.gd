extends SceneTree
## godot --headless --path . --script tests/run_documentary_tests.gd
## The documentary crew (Documentary.gd, director 2027-01-01): whose turn it is, what
## you let her film, each private scene and its answers, the one cut, what the show does
## when it goes on TV, a rival's year, and the save. No match is played: rounds, fights
## and groups are set by hand (tests/made_season.gd). Seeded: replay_seed 4242.

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var failed: Array = await load("res://tests/test_documentary.gd").new().run(self)
	for f in failed:
		print("FAIL: ", f)
	quit(0 if failed.is_empty() else 1)
