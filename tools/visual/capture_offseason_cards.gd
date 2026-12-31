extends SceneTree
## The four trade and draft cards (OffseasonCards.gd) over the pages they open on. The players
## are staged: no season is played without a match engine. Needs a real renderer:
##   godot --path . --rendering-method gl_compatibility --script tools/visual/capture_offseason_cards.gd -- --out <folder> [--pc | --side] [--club GEE]
## Writes star, star_after, star_row, shopped, shopped_after, first_pick, first_pick_row, replacement and
## replacement_after, and prints every card's words.

var _out := "."
var _me := "GEE"
var _gs: Node
var _cards: GDScript


func _initialize() -> void:
	_run.call_deferred()


func _wait(n := 14) -> void:
	for i in range(n):
		await process_frame


func _shot(name: String) -> void:
	await _wait()
	var img := root.get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	img.save_png(_out.path_join(name + ".png"))
	print("wrote ", name)


func _say(card: Dictionary) -> void:
	print("CARD %s | %s" % [card["title"], card["text"]])
	for o in card["options"]:
		print("  [%s]" % o["label"])
		for e in o["effects"]:
			print("    %s: %s | %s | %s" % [e["side"], e["words"], e["line"], e["when"]])


func _career() -> void:
	_gs.reset()
	for key in load("res://scripts/ui/FirstVisitIntro.gd").TEXT:
		_gs.set_setting("seen_%s_intro" % key, true)
	_gs.tutorials = false
	_gs.career_seed = 2031
	_gs.replay_seed = 2031
	_gs.start_season(_me, root.get_node("GameDB").club_list(_me))
	_gs.ensure_contracts()
	_gs.season.round_index = _gs.season.fixture.size()


## A star of another club's has fallen out with his coach.
func _unhappy() -> void:
	var price: GDScript = load("res://scripts/sim/TradePrice.gd")
	var opinion: GDScript = load("res://scripts/sim/Opinion.gd")
	var best := {}
	for club in _gs.season.lists:
		if str(club) == _me:
			continue
		var stars: Dictionary = _gs.franchise_players(club)
		for p in _gs.season.lists[club]:
			if stars.has(str(p["id"])) and str(stars[str(p["id"])]) != "captain" and load("res://scripts/sim/PlayerManagers.gd").of(p) != "" \
					and not load("res://scripts/sim/TradeRequests.gd").first_contract(p, _gs.season_year) and (best.is_empty() or price.rated(p) > price.rated(best)):
				best = p
	best["contract_years"] = 3
	for i in 2:
		opinion.add_raw(_gs.relations, opinion.player_key(str(best["id"])), "test%d" % i, -15.0, 0.0, "selection", "Left out", _gs.season_year, "Round 1", str(best["club"]))


func _page(scene: String, tab := "") -> Node:
	for c in root.get_children():
		if c is Control:
			c.queue_free()
	var bg := ColorRect.new()
	bg.color = load("res://scripts/ui/UiKit.gd").BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var page: Node = load("res://scenes/%s.tscn" % scene).instantiate()
	root.add_child(page)
	if tab != "":
		page.set("_tab", tab)
		page.call("_build")
	return page


func _press(page: Node, name: String) -> void:
	await _wait()
	var b: Button = page.find_child(name, true, false)
	if b == null:
		print("no button ", name)
		return
	b.pressed.emit()
	await _wait()


func _run() -> void:
	var size := Vector2i(390, 844)
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		if str(a[i]) == "--out" and i + 1 < a.size():
			_out = str(a[i + 1])
			DirAccess.make_dir_recursive_absolute(_out)
		elif str(a[i]) == "--club" and i + 1 < a.size():
			_me = str(a[i + 1])
		elif str(a[i]) == "--pc":
			size = Vector2i(1280, 720)
		elif str(a[i]) == "--side":
			size = Vector2i(844, 390)
	await process_frame
	_gs = root.get_node("GameState")
	_cards = load("res://scripts/state/OffseasonCards.gd")
	_gs.autosave_enabled = false
	_gs.save_path = "user://capture_offseason_cards.save"
	_gs.settings_path = "user://capture_offseason_cards.cfg"
	var sharp := 1.0 if size.x > 1000 else 2.0
	DisplayServer.window_set_size(Vector2i(size * sharp))
	root.content_scale_factor = sharp
	root.size = Vector2i(size * sharp)
	_career()
	_unhappy()
	_gs.open_offseason()
	_say(_cards.waiting(_gs, "star"))
	var page := _page("OffseasonScene", "trade")
	await _shot("star")
	await _press(page, "OffseasonCardLater")
	await _shot("star_row")
	await _press(page, "TradeStar")
	await _press(page, "Event_0")
	await _shot("star_after")
	# A player we offered around and still have.
	var p: Dictionary = _gs.my_list.filter(func(q): return not _gs.retiring_now(q) and not _gs.trade_requests.has(str(q["id"])))[3]
	p["contract_years"] = 3
	_gs.trade_table.append(str(p["id"]))
	_gs.begin_intake_draft()
	_gs.draft_meeting_year = _gs.season_year
	if not _gs.draft.is_user_turn():
		_gs.draft.auto_until_user_turn()
	_say(_cards.waiting(_gs, "shopped"))
	# Our midfield is short, so its coach argues for a midfielder.
	for job in ["MID", "DEF", "FWD"]:
		var was := {}
		for q in _gs.my_list:
			was[str(q["id"])] = q["role"]
			if str(q["role"]) == job:
				q["role"] = "DEF" if job != "DEF" else "MID"
		_cards.first_pick_due(_gs)
		for q in _gs.my_list:
			q["role"] = was[str(q["id"])]
		if not _cards.waiting(_gs, "first_pick").is_empty():
			break
		(_cards.record(_gs)["cards"] as Dictionary).erase("first_pick")
	page = _page("DraftScene")
	await _shot("shopped")
	await _press(page, "Event_1")
	await _shot("shopped_after")
	await _press(page, "OffseasonCardDone")
	if not _cards.waiting(_gs, "first_pick").is_empty():
		_say(_cards.waiting(_gs, "first_pick"))
	await _shot("first_pick")
	await _press(page, "OffseasonCardLater")
	await _shot("first_pick_row")
	await _press(page, "StaffDisagree")
	await _press(page, "Event_0")
	# The veteran who plays where the kid does.
	var night: GDScript = load("res://scripts/ui/DraftNight.gd")
	var kid := {}
	for e in _gs.draft.pick_history:
		if str(e["club"]) == _me and str(e.get("player_id", "")) != "":
			kid = _gs.draft._pool_player(str(e["player_id"]))
			break
	for q in load("res://scripts/sim/Ratings.gd").select_22(_gs.my_list)["ground"]:
		var old: Dictionary = _gs._find_player(str(q["id"]))
		if night.position_words(old) == night.position_words(kid):
			old["age"] = maxf(float(old["age"]), 30.4)
			break
	while not _gs.draft.is_finished():
		if not _gs.draft.is_user_turn():
			_gs.draft.auto_until_user_turn()
		elif not _gs.draft.pick_for_me() and not _gs.draft.user_pass():
			break
	page = _page("DraftScene")
	await _press(page, "StartSeason")
	if not _cards.waiting(_gs, "replacement").is_empty():
		_say(_cards.waiting(_gs, "replacement"))
	await _shot("replacement")
	await _press(page, "Event_0")
	await _shot("replacement_after")
	quit()
