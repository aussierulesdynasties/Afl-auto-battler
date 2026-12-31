extends SceneTree
func _initialize() -> void:
	seed(2026)
	_go.call_deferred()
func _go() -> void:
	await process_frame
	await process_frame
	load("res://tests/zz_ties_body.gd").new().run([7, 8, 9])
	quit(0)
