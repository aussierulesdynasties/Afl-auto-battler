extends SceneTree
## godot --headless --path . --script tests/run_standoffs_tests.gd
## A star who won't train until he is paid (Standoffs.gd, director 2027-01-01): who does it
## and why, the card and each of its answers, what a rival club does, the walk back in, the
## season's end, trades closing on a promise, and the save. No match is played: rounds and
## the season's results are set by hand (tests/made_season.gd). Seeded by design: the career
## uses replay_seed 4242.

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var failed: Array = load("res://tests/test_standoffs.gd").new().run(self)
	for f in failed:
		print("FAIL: ", f)
	quit(0 if failed.is_empty() else 1)
