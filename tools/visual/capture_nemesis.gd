extends SceneTree
## Your nemesis (Nemesis.gd) on a phone: the news on day one, the card when he gets a senior job, the
## week you play him, the night he rings, the news when he has your old job, his profile and your
## coaching story. The seasons between are staged. Needs a real renderer:
##   godot --path . --script tools/visual/capture_nemesis.gd -- --out /tmp/nemesis [--club CAR]
## Writes <out>_<n>_<what>.png, one phone screen each.

const W := 390
const H := 844

var out := "/tmp/nemesis"
var gs: Node
var nemesis: GDScript
var market: GDScript
var arcs: GDScript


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


func _hub(find := "Event_0") -> Node:
	var old := root.get_tree().current_scene
	if old != null:
		old.queue_free()
	var scene: Node = load("res://scenes/HubScene.tscn").instantiate()
	root.add_child(scene)
	root.get_tree().current_scene = scene
	for i in range(300):
		await process_frame
		if i > 30 and (find == "" or root.find_children(find, "", true, false).any(func(c): return c is Control and c.is_visible_in_tree())):
			break
	return scene


func _news(what: String) -> void:
	var hub := await _hub("")
	hub.call("_show_news")
	await _shot(what)


## The card that waits before the player meetings.
func _opener(what: String) -> void:
	gs.week_events = []
	gs.open_preseason(false)
	if gs.preseason_stop() != "story":
		print("not dealt: ", what)
		return
	await _hub("PreSeasonCards")
	await _shot(what)


## The week's card about him, put on the hub.
func _card(what: String) -> void:
	gs.week_events = []
	gs.media_conference = {}
	arcs.week(gs)
	gs.week_events = gs.week_events.filter(func(c): return str(c.get("coach_arc", "")).begins_with("nemesis"))
	if gs.week_events.is_empty():
		print("not dealt: ", what)
		return
	await _hub()
	await _shot(what)


func _answer(i: int) -> void:
	gs.resolve_card(0, i)


## `club` makes him its senior coach at the end of this season.
func _senior(club: String) -> void:
	var now: Dictionary = load("res://scripts/state/ClubMoves.gd")._senior_coach(gs, club)
	if not now.is_empty():
		market._leave_job(now, gs.season_year)
	market._appoint(nemesis.him(gs), club, "SC", gs.season_year, gs.career_seed)
	nemesis.sync(gs, gs.season_year)


func _season(year: int, week: int) -> void:
	gs.season_year = year
	gs.season.round_index = week
	gs.preseason["year"] = year
	gs.preseason["done"] = true


## The first week from round 2 on that you play `club`.
func _week_against(club: String) -> int:
	for i in range(1, gs.season.fixture.size()):
		for m in gs.season.fixture[i]:
			if [str(m["home"]), str(m["away"])].has(str(gs.my_club)) and [str(m["home"]), str(m["away"])].has(club):
				return i
	return 1


func _run() -> void:
	var club := "CAR"
	var a := OS.get_cmdline_user_args()
	for i in range(a.size() - 1):
		if str(a[i]) == "--out":
			out = str(a[i + 1])
		elif str(a[i]) == "--club":
			club = str(a[i + 1])
	await process_frame
	gs = root.get_node("GameState")
	var db = root.get_node("GameDB")
	nemesis = load("res://scripts/state/Nemesis.gd")
	market = load("res://scripts/sim/CoachMarket.gd")
	arcs = load("res://scripts/state/ClubArcs.gd")
	gs.autosave_enabled = false
	gs.save_path = "user://capture_nemesis.save"
	gs.settings_path = "user://capture_nemesis.cfg"
	gs.reset()
	for key in load("res://scripts/ui/FirstVisitIntro.gd").TEXT:
		gs.set_setting("seen_%s_intro" % key, true)
	DisplayServer.window_set_size(Vector2i(W, H) * 2)
	root.content_scale_factor = 2.0
	root.size = Vector2i(W, H) * 2   # twice the size, for sharp words
	await _wait(3)
	gs.replay_seed = 5512
	gs.career_seed = 5512
	gs.start_season(club, db.club_list(club))
	gs.tutorials = false
	var first := int(gs.season_year)
	var n: Dictionary = nemesis.rec(gs)
	print(n["name"], " ", gs.news.map(func(x): return x["text"]).slice(0, 3))
	await _news("1_day_one")
	gs.news = []
	_season(first + 3, 0)
	_senior("ESS")
	await _news("2_his_chance")
	_season(first + 4, 0)
	gs.preseason = {"year": first + 3, "done": true}
	await _opener("3_his_chance_card")
	_answer(0)
	_season(first + 8, _week_against("ESS"))
	n["w"] = 3
	n["l"] = 5
	n["met"] = first + 5
	await _card("4_you_play_him")
	_answer(0)
	var sheet_host: Node = await _hub("")
	load("res://scripts/ui/CoachSheet.gd").open(sheet_host, nemesis.him(gs))
	await _shot("5_his_page")
	var him: Dictionary = nemesis.him(gs)
	him["sacked_by"]["ESS"] = int(gs.season_year)
	market._leave_job(him, gs.season_year)
	nemesis.sync(gs, gs.season_year)
	_season(first + 9, 0)
	gs.preseason = {"year": first + 8, "done": true}
	await _opener("6_he_rings")
	_answer(1)
	gs.news = []
	gs.season_year = first + 11
	arcs._st(gs)["move"] = {"to": "GEE", "why": "sacked"}
	him["skills"] = {"teach": 84, "tactics": 90, "manage": 90}
	him["rep"] = 90
	load("res://scripts/state/ClubMoves.gd").apply_move(gs)
	await _news("7_your_old_job")
	quit(0)
