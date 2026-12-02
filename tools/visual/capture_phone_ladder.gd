extends SceneTree
## The ladder on a phone (390x844): the hub and the season review, each scrolled
## so its ladder is in view. Run on GitHub (needs a real renderer):
##   gh workflow run capture.yml --ref <branch> -f tool=capture_phone_ladder
## Writes <out>_hub.png and <out>_season_review.png. A fresh seeded Melbourne
## career, as the rowgap suite opens them; never touches a real save.

var _w := 390
var _h := 844
const SEED := 2027
const CLUB := "MEL"
var _state
var _db
var _router


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := "phone_ladder"
	var a := OS.get_cmdline_user_args()
	for i in range(a.size() - 1):
		match str(a[i]):
			"--out":
				out = str(a[i + 1])
			"--size":
				var wh := str(a[i + 1]).split("x")
				_w = int(wh[0])
				_h = int(wh[1])
	await process_frame
	_state = root.get_node("GameState")
	_db = root.get_node("GameDB")
	_router = root.get_node("Router")
	_state.autosave_enabled = false
	_state.save_path = "user://capture_phone_ladder.save"
	_state.settings_path = "user://capture_phone_ladder.cfg"
	for key in load("res://scripts/ui/FirstVisitIntro.gd").TEXT:
		_state.set_setting("seen_%s_intro" % key, true)
	root.size = Vector2i(_w, _h)
	DisplayServer.window_set_size(Vector2i(_w, _h))
	for key in ["hub", "season_review"]:
		await _open(key)
		await _ladder_in_view()
		_save(out + "_" + key + ".png")
	quit()


func _open(key: String) -> void:
	_state.reset()
	_state.replay_seed = SEED
	_state.start_season(CLUB, _db.club_list(CLUB))
	_state.tutorials = false
	_router.stack = []
	_router.go("main")
	await _frames(8)
	_router.go("hub")
	await _frames(8)
	if key != "hub":
		_router.go(key)
	for i in range(90):
		var sc := current_scene as CanvasItem
		if sc == null or sc.modulate.a >= 0.99:
			break
		await process_frame
	await _frames(12)


## Scrolls the page until the ladder's "W-L" heading is on screen, near the top.
func _ladder_in_view() -> void:
	var head: Control = null
	for l in current_scene.find_children("*", "Label", true, false):
		if (l as Label).text == "W-L" and (l as Control).is_visible_in_tree():
			head = l
			break
	if head == null:
		print("CAPTURE: no W-L heading on %s" % current_scene.name)
		return
	var p := head.get_parent()
	while p != null and not (p is ScrollContainer):
		p = p.get_parent()
	if p is ScrollContainer:
		var sc := p as ScrollContainer
		sc.scroll_vertical = int(head.global_position.y - sc.global_position.y + sc.scroll_vertical - 80.0)
	await _frames(10)
	print("CAPTURE: %s W-L heading at %s" % [current_scene.name, str(head.global_position)])


func _frames(n: int) -> void:
	for i in range(n):
		await process_frame


func _save(path: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(path)
	print("CAPTURE: saved " + path)
