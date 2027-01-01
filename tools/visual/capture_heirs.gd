extends SceneTree
## Playing on as your coach's heir (Heirs.gd) on a phone: the news that there is a son, the card when he
## wants a job, the Coaching page he retires from, the career's end, who to carry on as, which club, the
## heir's first day and the coach before him on the Coach page. The seasons between are staged. Needs a
## real renderer:
##   godot --path . --script tools/visual/capture_heirs.gd -- --out /tmp/heirs [--club CAR] [--pc]
## Writes <out>_<n>_<what>.png, one phone screen each (a 1280x720 window with --pc).

const W := 390
const H := 844

var out := "/tmp/heirs"
var gs: Node
var heirs: GDScript


func _initialize() -> void:
	_run.call_deferred()


func _wait(n := 8) -> void:
	for i in range(n):
		await process_frame


func _shot(what: String) -> void:
	await _wait(40)
	var img := root.get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	img.save_png("%s_%s.png" % [out, what])
	print("wrote ", what)


func _open(path: String, find := "") -> Node:
	var old := root.get_tree().current_scene
	if old != null:
		old.queue_free()
	var scene: Node = load(path).instantiate()
	root.add_child(scene)
	root.get_tree().current_scene = scene
	for i in range(300):
		await process_frame
		if i > 40 and (find == "" or _find(find) != null):
			break
	return scene


func _find(what: String) -> Control:
	for c in root.find_children(what, "", true, false):
		if c is Control and c.is_visible_in_tree():
			return c
	return null


func _show(what: String) -> void:
	var c := _find(what)
	if c == null:
		print("not found: ", what)
		return
	var up := c.get_parent()
	while up != null and not (up is ScrollContainer):
		up = up.get_parent()
	if up != null:
		(up as ScrollContainer).ensure_control_visible(c)


func _press(what: String) -> void:
	var b := _find(what)
	if b == null:
		print("not found: ", what)
		return
	b.emit_signal("pressed")
	await _wait(10)


func _aged(years: int) -> void:
	var l: Dictionary = heirs.line(gs)
	l["born"] = int(gs.season_year) - years
	l["son"]["born"] = int(l["born"]) + 25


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
	heirs = load("res://scripts/state/Heirs.gd")
	var opinion: GDScript = load("res://scripts/sim/Opinion.gd")
	gs.autosave_enabled = false
	gs.save_path = "user://capture_heirs.save"
	gs.settings_path = "user://capture_heirs.cfg"
	gs.reset()
	for key in load("res://scripts/ui/FirstVisitIntro.gd").TEXT:
		gs.set_setting("seen_%s_intro" % key, true)
	var pc := a.has("--pc")
	var big := Vector2i(1280, 720) if pc else Vector2i(W, H) * 2
	DisplayServer.window_set_size(big)
	root.content_scale_factor = 1.0 if pc else 2.0
	root.size = big   # on a phone twice the size, for sharp words
	await _wait(3)
	gs.replay_seed = 5512
	gs.career_seed = 5512
	gs.coach_name = "Sam Doyle"
	gs.start_season(club, db.club_list(club))
	gs.tutorials = false
	gs.preseason = {"year": int(gs.season_year), "done": true}
	gs.week_events = []
	var hub := await _open("res://scenes/HubScene.tscn")
	hub.call("_show_news")
	await _shot("1_there_is_a_son")
	_aged(51)
	gs.week_events = [heirs.son_card(gs)]
	await _open("res://scenes/HubScene.tscn", "Event_0")
	await _shot("2_he_wants_a_job")
	print(gs.resolve_card(0, 0))
	gs.week_events = []
	_aged(55)
	await _open("res://scenes/CoachingScene.tscn", "YourFuture" if pc else "Retiring")
	if pc:
		await _press("YourFuture")
	else:
		_show("RetireToggle")
	await _shot("3_your_future")
	heirs.set_plan(gs, true)
	var list: Array = gs.my_list
	for p in [[list[4], -20, "You promised him a game and left him out"], [list[4], -20, "You promised him a game and left him out"],
			[list[1], 20, "You backed him"], [list[1], 20, "You backed him"]]:
		opinion.change(gs.relations, opinion.player_key(str(p[0]["id"])), int(p[1]), str(p[2]), int(gs.season_year), "Round 5")
	var order: Array = gs.season.clubs.map(func(c): return str(c))
	order.erase(club)
	order.insert(3, club)
	load("res://tests/made_season.gd").finish(gs, order)
	gs._close_season_awards()
	await _open("res://scenes/HubScene.tscn", "CarryOn")
	await _shot("4_he_retires")
	await _press("CarryOn")
	await _shot("5_who_carries_on")
	await _press("HeirPick_son")
	await _shot("6_which_club")
	heirs.take(gs, "son", club)
	gs.interview_due = false
	await _open("res://scenes/HubScene.tscn")
	await _shot("7_the_off_season")
	gs.season_year += 1
	gs.preseason = {"year": int(gs.season_year), "done": true}
	gs.season.round_index = 0
	gs.season.finals = {}
	gs.offseason_year = 0
	gs.news = []
	gs.week_events = [heirs.first_day_card(gs)]
	await _open("res://scenes/HubScene.tscn", "Event_0")
	await _shot("8_first_day")
	var host := await _open("res://scenes/HubScene.tscn")
	load("res://scripts/ui/CoachStory.gd")._open_past(host, heirs.past(gs)[0])
	await _shot("9_the_coach_before")
	# The old coach's nemesis comes after the heir (Nemesis.carry_on): the news, his first senior job and the week they meet.
	var nemesis: GDScript = load("res://scripts/state/Nemesis.gd")
	var market: GDScript = load("res://scripts/sim/CoachMarket.gd")
	gs.news = []
	nemesis.season_start(gs)
	print(gs.news.map(func(n): return n["text"]))
	hub = await _open("res://scenes/HubScene.tscn")
	hub.call("_show_news")
	await _shot("10_the_same_nemesis")
	gs.news = []
	var theirs: Dictionary = load("res://scripts/state/ClubMoves.gd")._senior_coach(gs, "ESS")
	if not theirs.is_empty():
		market._leave_job(theirs, gs.season_year)
	market._appoint(nemesis.him(gs), "ESS", "SC", gs.season_year, gs.career_seed)
	nemesis.sync(gs, gs.season_year)
	print(gs.news.map(func(n): return n["text"]))
	hub = await _open("res://scenes/HubScene.tscn")
	hub.call("_show_news")
	await _shot("11_he_gets_a_job")
	nemesis.rec(gs)["next"] = {}
	for i in range(1, gs.season.fixture.size()):
		if gs.season.fixture[i].any(func(m): return [str(m["home"]), str(m["away"])].has(club) and [str(m["home"]), str(m["away"])].has("ESS")):
			gs.season.round_index = i
			break
	gs.week_events = []
	load("res://scripts/state/ClubArcs.gd").week(gs)
	gs.week_events = gs.week_events.filter(func(c): return str(c.get("coach_arc", "")).begins_with("nemesis"))
	print(gs.week_events.map(func(c): return c["text"]))
	await _open("res://scenes/HubScene.tscn", "Event_0")
	await _shot("12_you_play_him")
	host = await _open("res://scenes/HubScene.tscn")
	load("res://scripts/ui/CoachSheet.gd").open(host, nemesis.him(gs))
	await _shot("13_his_page")
	quit(0)
