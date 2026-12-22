extends SceneTree
## Scratch: run named test functions of one suite. Not committed.

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	await process_frame
	var gs = root.get_node("GameState")
	gs.autosave_enabled = false
	gs.save_path = "user://test_career.save"
	gs.settings_path = "user://test_settings.cfg"
	var script = load("res://tests/%s.gd" % OS.get_environment("SUITE"))
	if script == null or not script.can_instantiate():
		print("FAILS -1 (does not read)")
		quit(1)
		return
	var suite = script.new()
	if OS.get_environment("BEND") != "":
		suite._data = load("res://scripts/sim/brain/BrainData.gd").load_shipped()
		suite._data.rules["body"]["bend_push_mps2"]["value"] = float(OS.get_environment("BEND"))
		print("BEND ", suite._data.number("bend_push_mps2"))
	for fn in OS.get_environment("ONLY").split(","):
		var t0 := Time.get_ticks_msec()
		await suite._t(fn)
		print("TIME %s %.2f" % [fn, (Time.get_ticks_msec() - t0) / 1000.0])
	print("FAILS %d" % suite.failures.size())
	for f in suite.failures:
		print("F: ", f.substr(0, 300))
	quit(0)
