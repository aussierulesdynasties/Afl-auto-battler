extends SceneTree
## godot --headless --path . --script tests/run_phone_social_tests.gd
## Social on the coach's phone (scripts/state/PhoneSocial.gd, scripts/ui/phone): tests/test_phone_social.gd.
## Seeded by design: the career uses replay_seed 2028.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var state: Node = root.get_node("GameState")
	state.autosave_enabled = false
	state.save_path = "user://test_phone_social.save"
	state.settings_path = "user://test_settings.cfg"
	var suite: RefCounted = load("res://tests/test_phone_social.gd").new()
	await suite.run(self)
	for f in suite.failures:
		print("FAIL: ", f)
	quit(0 if suite.failures.is_empty() else 1)
