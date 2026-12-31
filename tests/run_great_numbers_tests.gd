extends SceneTree
## godot --headless --path . --script tests/run_great_numbers_tests.gd
## A club great's old number on a kid (tests/test_great_numbers.gd). Run a headless editor import first on a
## fresh clone to register global classes.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var script = load("res://tests/test_great_numbers.gd")
	if script == null or not script.can_instantiate():
		push_error("Could not load res://tests/test_great_numbers.gd")
		quit(1)
		return
	var suite = script.new()
	await suite.run(self)
	quit(0 if suite.failures.is_empty() else 1)
