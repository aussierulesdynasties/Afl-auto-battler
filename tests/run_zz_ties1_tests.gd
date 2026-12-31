extends SceneTree
func _initialize() -> void:
	seed(2026)
	_go.call_deferred()
func _go() -> void:
	await process_frame
	await process_frame
	load("res://tests/zz_ties_body.gd").new().run([1, 2, 3])
	quit(0)
