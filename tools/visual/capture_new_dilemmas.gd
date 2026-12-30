extends SceneTree
## The first new dilemmas (TODO row 214) as cards on the hub: a dropped man's mate,
## a blue on the bench, a veteran told about the twos, and the five of the culture
## crisis. Each is dealt from the state the way the week deals it. Needs a real renderer:
##   godot --path . --script tools/visual/capture_new_dilemmas.gd -- --out /tmp/cards [--club FRE]
## Writes <out>_<card>.png, one phone screen each.

const W := 390
const H := 844


func _initialize() -> void:
	_run.call_deferred()


func _wait(n := 8) -> void:
	for i in range(n):
		await process_frame


func _shot(path: String) -> void:
	await _wait()
	var img := root.get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	img.save_png(path)
	print("wrote ", path)


func _hub() -> void:
	var old := root.get_tree().current_scene
	if old != null:
		old.queue_free()
	var scene: Node = load("res://scenes/HubScene.tscn").instantiate()
	root.add_child(scene)
	root.get_tree().current_scene = scene
	for i in range(300):
		await process_frame
		var seen := root.find_children("Event_0", "", true, false).any(func(c): return c is Control and c.is_visible_in_tree())
		if seen and i > 20:
			return
	print("no card on the hub")


func _run() -> void:
	var out := "/tmp/cards"
	var club := "FRE"
	var a := OS.get_cmdline_user_args()
	for i in range(a.size() - 1):
		if str(a[i]) == "--out":
			out = str(a[i + 1])
		elif str(a[i]) == "--club":
			club = str(a[i + 1])
	await process_frame
	var gs = root.get_node("GameState")
	var db = root.get_node("GameDB")
	gs.autosave_enabled = false
	gs.save_path = "user://capture_dilemmas.save"
	gs.settings_path = "user://capture_dilemmas.cfg"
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
	gs.week_events = []
	gs.advance()
	gs.media_conference = {}
	var stories = load("res://scripts/state/ClubStories.gd")
	var engine = load("res://scripts/sim/StoryEngine.gd")
	var deck = load("res://scripts/sim/StoryDeck.gd")
	var calls = load("res://scripts/state/PlayerCalls.gd")
	var bonds = load("res://scripts/sim/Bonds.gd")
	var ratings = load("res://scripts/sim/Ratings.gd")
	var side: Dictionary = gs.current_side()
	var ins := []
	for k in side:
		for id in side[k]:
			ins.append(str(id))
	gs.last_side = ins
	gs.losing_streak = 1
	# The best man out of the side, and a mate of his in it.
	var outs: Array = gs.my_list.filter(func(p): return not ins.has(str(p["id"])) and ratings.available(p))
	outs.sort_custom(func(x, y): return load("res://scripts/sim/Rating.gd").ovr(x, 0) > load("res://scripts/sim/Rating.gd").ovr(y, 0))
	gs.bonds = bonds.ensure(gs.bonds)
	var mates: Array = gs.my_list.filter(func(p): return ins.has(str(p["id"])) and str(gs.bond_actor(str(p["id"]), "mate")) == "")
	bonds.form(gs.bonds, str(outs[0]["id"]), str(mates[0]["id"]), "mate", 2, gs.season_year)
	print("mates ", calls.close_mate_in_side(gs, str(outs[0]["id"])))
	gs.season.round_index = 4
	load("res://scripts/sim/Promises.gd").standing(gs, true)["dropped"] = [str(outs[0]["id"])]
	calls.week(gs)
	for row in [["selection_mate_wants_him_back", 4, "1_mate"], ["leadership_bench_clash", 6, "2_bench"], ["selection_veteran_twos", 16, "3_veteran"]]:
		gs.season.round_index = row[1]
		gs.week_events = []
		for s in range(40):
			var ctx: Dictionary = stories.context(gs)
			ctx["seed"] = 40 + s
			gs.story["last"] = {}
			gs.week_events = engine.pick_week([deck.by_id(deck.all(), row[0])], ctx, gs.story)
			if not gs.week_events.is_empty():
				break
		if gs.week_events.is_empty():
			print("not dealt: ", row[0])
			continue
		await _hub()
		await _shot("%s_%s.png" % [out, row[2]])
	# The crisis, from the week culture bottoms out.
	gs.season.round_index = 5
	var culture = load("res://scripts/sim/Culture.gd")
	for i in range(15):
		culture.change(gs.relations, club, "together", -6, "Test", gs.season_year, "Round 1")
	# One man who has had enough of you.
	var opinion = load("res://scripts/sim/Opinion.gd")
	var sore: Dictionary = gs.my_list.filter(func(p): return int(p.get("contract_years", 0)) >= 3 and ins.has(str(p["id"])) and float(p["age"]) > 24.0)[0]
	opinion.change(gs.relations, opinion.player_key(str(sore["id"])), -20, "Test", gs.season_year, "Round 1")
	for w in range(12):
		gs.week_events = []
		gs.media_conference = {}
		load("res://scripts/state/ClubArcs.gd").week(gs)
		var mine: Array = gs.week_events.filter(func(c): return str(c.get("coach_arc", "")) == "culture_crisis")
		if not mine.is_empty():
			gs.week_events = mine
			await _hub()
			await _shot("%s_crisis_%s.png" % [out, str(mine[0]["tid"]).trim_prefix("arc_crisis_")])
			gs.resolve_card(0, 1 if str(mine[0]["tid"]) == "arc_crisis_support" else 0)
		gs.season.round_index += 1
	quit(0)
