extends SceneTree
## A rivalry the career makes (ClubRivals.gd) on a phone: the news the day Brisbane and Geelong become
## rivals, the week they play, the trade page before a star goes to a rival, the news when he does, and
## the rival's club page. The final and the seasons between are staged; the moves are the game's own.
## Needs a real renderer:
##   godot --path . --script tools/visual/capture_club_rivals.gd -- --out /tmp/rivals
## Writes <out>_<n>_<what>.png, one phone screen each.

const W := 390
const H := 844

var out := "/tmp/rivals"
var gs: Node
var db: Node


func _initialize() -> void:
	_run.call_deferred()


func _wait(n := 8) -> void:
	for i in range(n):
		await process_frame


func _shot(what: String) -> void:
	await _wait(20)
	var img := root.get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	img.save_png("%s_%s.png" % [out, what])
	print("wrote ", what)


func _scene(path: String) -> Node:
	var old := root.get_tree().current_scene
	if old != null:
		old.queue_free()
	var scene: Node = load(path).instantiate()
	root.add_child(scene)
	root.get_tree().current_scene = scene
	await _wait(60)
	return scene


func _news(what: String) -> void:
	var hub := await _scene("res://scenes/HubScene.tscn")
	hub.call("_show_news")
	await _shot(what)


func _man(club: String, name: String) -> Dictionary:
	for p in gs.season.lists[club]:
		if db.player_display_name(p) == name:
			return p
	print("NOT FOUND ", name)
	return {}


func _season(year: int, week: int) -> void:
	gs.season_year = year
	gs.season.round_index = week
	gs.preseason["year"] = year
	gs.preseason["done"] = true
	gs.week_events = []


## The first week the two clubs meet.
func _week_against(club: String) -> int:
	for i in range(gs.season.fixture.size()):
		for m in gs.season.fixture[i]:
			if [str(m["home"]), str(m["away"])].has(str(gs.my_club)) and [str(m["home"]), str(m["away"])].has(club):
				return i
	return 0


## Scrolls the nearest scroll above the node called `find` until it stands `up` from the top.
func _to(find: String, up := 330) -> void:
	var n := root.find_child(find, true, false) as Control
	print("found ", find, " ", n != null)
	if n == null:
		return
	var par := n.get_parent()
	while par != null and not par is ScrollContainer:
		par = par.get_parent()
	if par != null:
		(par as ScrollContainer).scroll_vertical += int(n.global_position.y - (par as Control).global_position.y) - up


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	for i in range(a.size() - 1):
		if str(a[i]) == "--out":
			out = str(a[i + 1])
	await process_frame
	gs = root.get_node("GameState")
	db = root.get_node("GameDB")
	gs.autosave_enabled = false
	gs.save_path = "user://capture_club_rivals.save"
	gs.settings_path = "user://capture_club_rivals.cfg"
	gs.reset()
	for key in load("res://scripts/ui/FirstVisitIntro.gd").TEXT:
		gs.set_setting("seen_%s_intro" % key, true)
	DisplayServer.window_set_size(Vector2i(W, H) * 2)
	root.content_scale_factor = 2.0
	root.size = Vector2i(W, H) * 2   # twice the size, for sharp words
	await _wait(3)
	gs.replay_seed = 4417
	gs.career_seed = 4417
	gs.start_season("BRL", db.club_list("BRL"))
	gs.tutorials = false
	gs.season_year = 2028
	gs._record_rivalries([{"home": "GEE", "away": "BRL", "score": [84, 80], "label": "Preliminary Final 1", "tag": "PF1"}])
	_season(2029, 23)
	gs.last_label = "Round 23"
	gs.news = []
	var will := _man("BRL", "Will Ashcroft")
	gs.note_left("BRL", will, "free_agent")
	(gs.season.lists["BRL"] as Array).erase(will)
	gs._join("GEE", will)
	(gs.season.lists["GEE"] as Array).append(will) if not (gs.season.lists["GEE"] as Array).has(will) else null
	print(gs.news[0]["text"])
	await _news("1_now_rivals")
	_season(2030, _week_against("GEE"))
	gs.news = []
	await _scene("res://scenes/HubScene.tscn")
	_to("RivalryContext")
	await _shot("2_the_week_they_play")
	var host := await _scene("res://scenes/HubScene.tscn")
	load("res://scripts/ui/ClubPage.gd").open(host, "GEE")
	await _shot("3_geelongs_page")
	gs.season.round_index = gs.season.fixture.size()
	gs.open_offseason()
	# The youngest of our stars, for a man of theirs they would say yes to.
	var rivals: GDScript = load("res://scripts/state/ClubRivals.gd")
	var stars: Array = rivals.sold_to(gs, "GEE", gs.my_list.map(func(p): return str(p["id"])))
	stars.sort_custom(func(x, y): return float(x["age"]) < float(y["age"]))
	var star: Dictionary = stars[0]
	var rating: GDScript = load("res://scripts/sim/Rating.gd")
	var back := {}
	for p in gs.season.lists["GEE"]:
		if (back.is_empty() or rating.ovr(p, 0) > rating.ovr(back, 0)) and bool(gs.evaluate_trade("GEE", [str(star["id"])], [str(p["id"])])["ok"]):
			back = p
	print(db.player_display_name(star), " for ", db.player_display_name(back) if not back.is_empty() else "nobody")
	var off := await _scene("res://scenes/OffseasonScene.tscn")
	off.set("_tab", "trade")
	off.set("_trade_club", "GEE")
	off.set("_mine", [str(star["id"])])
	off.set("_theirs", [str(back["id"])])
	off.call("_build")
	await _wait(20)
	_to("RivalWarning", 560)
	await _shot("4_before_the_trade")
	gs._execute_trade("BRL", "GEE", [star], [back])
	print(rivals.sold(gs, "GEE", [star]))
	print(gs.news[0]["text"])
	await _news("5_star_to_a_rival")
	quit(0)
