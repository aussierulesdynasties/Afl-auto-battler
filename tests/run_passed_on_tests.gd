extends SceneTree
## godot --headless --path . --script tests/run_passed_on_tests.gd
## The kid you passed on (tests/test_passed_on.gd).


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var script = load("res://tests/test_passed_on.gd")
	if script == null or not script.can_instantiate():
		push_error("Could not load res://tests/test_passed_on.gd")
		quit(1)
		return
	var suite = script.new()
	await suite.run(self)
	quit(0 if suite.failures.is_empty() else 1)
