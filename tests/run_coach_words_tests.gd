extends SceneTree
## godot --headless --path . --script tests/run_coach_words_tests.gd
## A coach the game calls "she" is "she" in every line about a coach (tests/test_coach_words.gd). Run a headless editor
## import first on a fresh clone to register global classes.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var script = load("res://tests/test_coach_words.gd")
	if script == null or not script.can_instantiate():
		push_error("Could not load res://tests/test_coach_words.gd")
		quit(1)
		return
	var suite = script.new()
	await suite.run(self)
	quit(0 if suite.failures.is_empty() else 1)
