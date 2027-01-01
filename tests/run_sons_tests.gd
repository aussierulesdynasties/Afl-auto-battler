extends SceneTree
## godot --headless --path . --script tests/run_sons_tests.gd
## Sons who remember how you treated their dads (tests/test_sons.gd). Run a headless editor
## import first on a fresh clone to register global classes.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var script = load("res://tests/test_sons.gd")
	if script == null or not script.can_instantiate():
		push_error("Could not load res://tests/test_sons.gd")
		quit(1)
		return
	var suite = script.new()
	await suite.run(self)
	quit(0 if suite.failures.is_empty() else 1)
