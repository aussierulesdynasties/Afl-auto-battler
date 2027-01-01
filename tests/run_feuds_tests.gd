extends SceneTree
## godot --headless --path . --script tests/run_feuds_tests.gd
## Teammates who can't stand each other (Feuds.gd, director 2026-12-31): how a feud
## starts, grows and ends, the "him or me" card and each of its answers, what a
## rival club does with one, trades closing on a promise, and the save. No match is
## played: a round's sides and the season's results are set by hand
## (tests/made_season.gd). Seeded by design: the career uses replay_seed 4242.

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var failed: Array = load("res://tests/test_feuds.gd").new().run(self)
	for f in failed:
		print("FAIL: ", f)
	quit(0 if failed.is_empty() else 1)
