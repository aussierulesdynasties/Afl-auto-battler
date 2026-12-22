extends SceneTree
func _initialize() -> void:
	_go.call_deferred()
func _go() -> void:
	await process_frame
	root.get_node("GameState").autosave_enabled = false
	var s = load("res://tests/_scratch_bscan.gd").new()
	s.scan()
	print("SCANNED")
	quit(0)
