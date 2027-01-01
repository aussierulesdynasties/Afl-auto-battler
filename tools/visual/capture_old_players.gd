extends SceneTree
## Old players who coach (OldPlayers.gd) on a phone: the news and the card when one you cut gets a job,
## one who wants a job of yours and your shortlist, the week you play one, and a profile. The years
## between are staged and the men are made up. Needs a real renderer:
##   godot --path . --script tools/visual/capture_old_players.gd -- --out /tmp/old_players [--club CAR]
## Writes <out>_<n>_<what>.png, one phone screen each.

const W := 390
const H := 844

var out := "/tmp/old_players"
var gs: Node
var old: GDScript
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


func _scene(path: String, find := "") -> Node:
	var was := root.get_tree().current_scene
	if was != null:
		was.queue_free()
	var scene: Node = load(path).instantiate()
	root.add_child(scene)
	root.get_tree().current_scene = scene
	for i in range(300):
		await process_frame
		if i > 30 and (find == "" or root.find_children(find, "", true, false).any(func(c): return c is Control and c.is_visible_in_tree())):
			break
	return scene


func _news(what: String) -> void:
	gs.week_events = []
	var hub := await _scene("res://scenes/HubScene.tscn")
	hub.call("_show_news")
	await _shot(what)


func _card(what: String) -> void:
	gs.week_events = []
	gs.media_conference = {}
	arcs.week(gs)
	gs.week_events = gs.week_events.filter(func(c): return str(c.get("coach_arc", "")).begins_with("old_player"))
	if gs.week_events.is_empty():
		print("not dealt: ", what)
		return
	await _scene("res://scenes/HubScene.tscn", "Event_0")
	await _shot(what)


## A made-up man who played for you until `year`. He is out of work as a coach.
func _man(id: String, name: String, how: String, year: int, age: int, games: int, view: Dictionary) -> Dictionary:
	view["you"] = true
	load("res://scripts/sim/Departures.gd").add(gs.career_facts, id, year, "", str(gs.my_club), how, "", {"coach": "you", "view": view})
	var p := {"id": id, "generated": true, "generic_name": name, "name": name, "age": age, "role": "FWD",
			"career": {"games": games, "goals": games / 3, "stints": [[str(gs.my_club), year - games / 20, year, games, games / 3]], "unknown": []}}
	var path: GDScript = load("res://scripts/sim/CoachPathway.gd")
	var c: Dictionary = path.make_coach(p, path.snapshot(p, year, []), year, int(gs.career_seed))
	c["status"] = "free"
	c["note"] = ""
	gs.coaches[c["cid"]] = c
	market.ensure_fields(c, int(gs.season_year))
	old.remember(gs, str(c["cid"]))
	old.sync(gs)
	return c


func _put(c: Dictionary, club: String, job: String) -> void:
	var before: Dictionary = old.jobs(gs)
	for o in gs.coaches.values():
		if str(o.get("club", "")) == club and str(o.get("job", "")) == job:
			market._leave_job(o, int(gs.season_year))
	market._appoint(c, club, job, int(gs.season_year), int(gs.career_seed))
	old.after_market(gs, before)


func _season(year: int, week: int) -> void:
	gs.season_year = year
	gs.season.round_index = week
	gs.preseason["year"] = year
	gs.preseason["done"] = true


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
	old = load("res://scripts/state/OldPlayers.gd")
	market = load("res://scripts/sim/CoachMarket.gd")
	arcs = load("res://scripts/state/ClubArcs.gd")
	gs.autosave_enabled = false
	gs.save_path = "user://capture_old_players.save"
	gs.settings_path = "user://capture_old_players.cfg"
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
	# One new story a week: the others wait.
	for d in load("res://scripts/sim/CoachArcs.gd").all():
		if not str(d["id"]).begins_with("old_player"):
			arcs._st(gs)["done"][str(d["id"])] = {"ending": "faded", "year": first + 50, "times": 1}
	gs.coach_arcs["coach"]["clubs"] = [{"code": club, "name": db.club_name(club), "from": first, "to": 0, "why": "first job"}]
	_season(first + 8, 0)
	gs.news = []
	var kid := _man("zz_kid", "Brodie Lanyon", "delisted", first + 4, 20, 11, {"o": 48})
	_put(kid, "FRE", "FWD")
	await _news("1_first_job")
	_season(first + 9, 2)
	await _card("2_first_job_card")
	gs.resolve_card(0, 1)
	_season(first + 11, 0)
	gs.news = []
	var cap := _man("zz_cap", "Corey Haldane", "retired", first + 8, 33, 240, {"o": 72, "flags": [first + 7]})
	gs.coaches[cap["cid"]]["skills"] = {"teach": 66, "tactics": 64, "manage": 70}
	for o in gs.coaches.values():
		if str(o.get("club", "")) == club and str(o.get("job", "")) == "MID":
			market._leave_job(o, int(gs.season_year))
	cap["spec"] = "MID"
	gs.staff_vacancies = [{"job": "MID", "reason": "Our midfield coach has retired."}]
	old.after_market(gs, old.jobs(gs))
	await _news("3_wants_the_job")
	gs.season.round_index = gs.season.fixture.size()
	await _scene("res://scenes/StaffScene.tscn", "Vacancy_MID")
	await _shot("4_shortlist")
	gs.staff_vacancies = []
	gs.news = []
	_season(first + 13, 0)
	_put(kid, "FRE", "SC")
	await _news("5_senior_coach")
	_season(first + 14, _week_against("FRE"))
	await _card("6_you_play_him")
	var host: Node = await _scene("res://scenes/HubScene.tscn")
	load("res://scripts/ui/CoachSheet.gd").open(host, kid)
	await _shot("7_his_profile")
	quit(0)
