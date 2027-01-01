extends SceneTree
## Going after a club's players when they give up on their coach (Raids.gd), on the
## off-season Trade tab. The group is staged: no season is played without a match engine.
## Needs a real renderer:
##   godot --path . --rendering-method gl_compatibility --script tools/visual/capture_raids.gd -- --out <folder> [--pc]
## With --rivals it writes first (players at four clubs, all still there for us to ring) and
## news (the league's news once trades have closed and the rivals have rung) instead.
## Writes trade (the tile), sheet (the list manager's words), pick (a man picked), front (his ask, with the
## offer to beat), quiet (the page after a quiet call) and theirs (a rival's raid on us).

const MEN := ["Heeney", "Papley", "Blakey", "Lloyd", "Mills", "Grundy"]
var _out := "."
var _rivals := false


func _initialize() -> void:
	_run.call_deferred()


func _wait(n := 12) -> void:
	for i in range(n):
		await process_frame


func _shot(name: String) -> void:
	await _wait()
	var img := root.get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	img.save_png(_out.path_join(name + ".png"))
	print("wrote ", name)


func _career(me: String, club: String, names: Array, past := {}) -> Object:
	var gs = root.get_node("GameState")
	var db = root.get_node("GameDB")
	gs.reset()
	for key in load("res://scripts/ui/FirstVisitIntro.gd").TEXT:
		gs.set_setting("seen_%s_intro" % key, true)
	gs.tutorials = false
	gs.career_seed = 2031
	gs.replay_seed = 2031
	gs.start_season(me, db.club_list(me))
	gs.ensure_contracts()
	if not past.is_empty():
		gs.raids["past"] = [past]
	var ids := []
	for n in names:
		for p in gs.season.lists[club]:
			if str(db.player_display_name(p)).ends_with(" " + str(n)):
				p["contract_years"] = 3
				ids.append(str(p["id"]))
	var f := {"k": "senior", "members": ids, "leader": ids[0], "pressure": 80, "since": 1, "state": "ultimatum", "ult": 5, "refused": true}
	gs.factions[club] = [f]
	gs.faction_answer(club, f, "split")
	# With --rivals, the best sides of three more clubs turn on their coach as well.
	for c in (["CAR", "RIC", "ESS"] if _rivals else []):
		var side: Array = load("res://scripts/sim/Ratings.gd").select_22(gs.season.lists[c])["ground"].slice(0, 7).map(func(q): return str(q["id"]))
		var g := {"k": "senior", "members": side, "leader": side[0], "pressure": 80, "since": 1, "state": "ultimatum", "ult": 5, "refused": true}
		gs.factions[c] = [g]
		gs.faction_answer(c, g, "split")
	gs.season.round_index = gs.season.fixture.size()
	gs.open_offseason()
	return gs


func _page() -> Node:
	for c in root.get_children():
		if c is Control:
			c.queue_free()
	var bg := ColorRect.new()
	bg.color = load("res://scripts/ui/UiKit.gd").BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var off: Node = load("res://scenes/OffseasonScene.tscn").instantiate()
	root.add_child(off)
	off.set("_tab", "trade")
	off.call("_build")
	return off


func _run() -> void:
	var size := Vector2i(390, 844)
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		if str(a[i]) == "--out" and i + 1 < a.size():
			_out = str(a[i + 1])
			DirAccess.make_dir_recursive_absolute(_out)
		elif str(a[i]) == "--pc":
			size = Vector2i(1280, 720)
		elif str(a[i]) == "--rivals":
			_rivals = true
	await process_frame
	var gs = root.get_node("GameState")
	gs.autosave_enabled = false
	gs.save_path = "user://capture_raids.save"
	gs.settings_path = "user://capture_raids.cfg"
	DisplayServer.window_set_size(size * 2)
	root.content_scale_factor = 2.0
	root.size = size * 2
	var raids: GDScript = load("res://scripts/state/Raids.gd")
	if _rivals:
		_career("FRE", "SYD", MEN, {"y": 2026, "by": "SYD", "club": "MEL", "id": "x", "name": "Bayley Fritsch", "got": true, "rival": true})
		var page := _page()
		await _wait(30)
		page.call("_show_waiting", "raids")
		await _shot("first")
		gs._close_free_agency()
		for e in raids.between(gs):
			print(raids.between_line(gs, e))
		for c in root.get_children():
			if c is Control:
				c.queue_free()
		var hub: Node = load("res://scenes/HubScene.tscn").instantiate()
		root.add_child(hub)
		await _wait(40)
		hub.call("_show_news")
		await _wait(20)
		await _shot("news")
		gs.delete_saved_career()
		quit()
		return
	for how in ["front", "quiet"]:
		_career("FRE", "SYD", MEN)
		var off := _page()
		await _wait(30)
		if how == "front":
			await _shot("trade")
		if off.find_child("TradeRaids", true, false) == null and off.find_child("Waiting_raids", true, false) == null:
			print("no raid on the page")
		off.call("_show_waiting", "raids")
		if how == "front":
			await _shot("sheet")
		# One his coach can't talk round this time, so there is a deal to be done.
		var man: Dictionary = {}
		for q in raids.gettable(gs, "SYD"):
			if gs.trade_requests.is_empty() or not load("res://scripts/sim/StoryEngine.gd").risk_hit(gs.career_seed, gs.season_year, 0, "talk_round|" + str(q["id"]), raids.stay_chance(gs, q)):
				man = q
				if how == "quiet" or str(q["name"]).contains("Papley") or str(q.get("real_name", "")).contains("Papley"):
					break
		off.set("_raid_id", str(man["id"]))
		off.call("_build")
		await _wait(20)
		var ways: Control = off.find_child("RaidWays_" + str(man["id"]), true, false)
		var up: Node = ways
		while up != null and not up is ScrollContainer:
			up = up.get_parent()
		if up != null:
			(up as ScrollContainer).scroll_vertical = 9999
		if how == "front":
			await _shot("pick")
		(off.find_child("Raid_%s_%s" % [how, str(man["id"])], true, false) as Button).pressed.emit()
		await _wait(10)
		print(how, ": ", off.get("_notice"))
		if how == "quiet":
			off.set("_trade_club", "SYD")
			off.call("_build")
			await _shot("quiet")
		else:
			off.call("_show_waiting", "requests")
			await _shot("front")
	_career("SYD", "SYD", MEN, {"y": 2026, "by": "SYD", "club": "CAR", "id": "x", "name": "Charlie Curnow", "got": true})
	var last := _page()
	await _wait(20)
	last.call("_show_waiting", "requests")
	await _shot("theirs")
	quit()
