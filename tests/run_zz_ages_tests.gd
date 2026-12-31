extends SceneTree
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	await process_frame
	var gs = root.get_node("GameState")
	gs.autosave_enabled = false
	gs.save_path = "user://zz.save"
	gs.settings_path = "user://zz.cfg"
	var s = load("res://tests/zz_body.gd").new()
	s.run()
	print("ZZ tests: 1 of 1 functions, 1 checks, 1 failures")
	quit(1)
