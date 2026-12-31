extends RefCounted
## SCRATCH, never merged: off-seasons with made-up results, printing every rival trade; then what one club asks under each view of you.
var gs
var made
var ties
var pts := {}
func _fin(draft) -> void:
	var guard := 0
	draft.auto_until_user_turn()
	while not draft.is_finished() and guard < 8000:
		guard += 1
		var cand = draft._best_ai_pick(draft.current_club())
		if cand.is_empty() or not draft._draft_pick(draft.current_club(), cand):
			draft._skip_current_pick()
		draft.auto_until_user_turn()
func _a(id) -> Dictionary:
	id = str(id)
	if id.begins_with("pick"):
		return {"pick": id, "pts": pts.get(id, 0)}
	var p: Dictionary = gs._player_now(id)
	if p.is_empty(): return {"name": id}
	return {"id": id, "name": GameDB.player_display_name(p), "age": int(p["age"]), "ovr": int(Rating.ovr(p, 0)), "pot": int(p["potential"]), "pts": int(TradePrice.points(p))}
func career(sd: int, club: String, seasons: int) -> void:
	gs.reset(); gs.autosave_enabled = false; gs.career_seed = sd; gs.replay_seed = sd
	gs.set_canberra(false)
	gs.real_after_draft = not GameDB.national_draft.is_empty()
	gs.begin_real_lists()
	gs.choose_real_club(club)
	_fin(gs.draft)
	gs.finish_intake_draft()
	for y in seasons:
		var t0 := Time.get_ticks_msec()
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([sd, y, "made"])
		var form := {}
		for c in gs.season.lists:
			form[c] = gs.club_strength(str(c)) + rng.randfn(0.0, 3.0)
			var side := TradeValue.side_of(gs.season.lists[c])
			var inn := {}
			for q in (side["ground"] as Array) + (side["bench"] as Array): inn[str(q["id"])] = true
			for p in gs.season.lists[c]:
				gs.season_tally[str(p["id"])] = {"games": rng.randi_range(15, 23) if inn.has(str(p["id"])) else rng.randi_range(0, 10)}
		var order: Array = form.keys()
		order.sort_custom(func(a, b): return form[a] > form[b])
		made.finish(gs, order)
		for c in gs.season.lists:
			for p in gs.season.lists[c]: p.erase(Ambitions.KEY)
		pts = {}
		for c in gs.season.lists:
			for pk in gs.club_picks(str(c)): pts[str(pk["id"])] = int(TradePrice.asset_points(pk))
		gs.open_offseason()
		var t1 := Time.get_ticks_msec()
		var log := []
		for e in gs.offseason_log:
			if str(e.get("kind", "")) == "ai_trade":
				log.append({"b": e["club"], "s": e["with"], "why": e.get("request", ""), "in": (e["in"] as Array).map(_a), "out": (e["out"] as Array).map(_a), "text": e["text"]})
		var kept := {}
		if ties != null:
			var of: Dictionary = gs.club_ties.get("of", {})
			for c in of:
				for w in of[c]:
					var b := str(ties.band(gs, c, w))
					kept[b] = int(kept.get(b, 0)) + 1
					for m in of[c][w]:
						if m.has("back"): kept["returned"] = int(kept.get("returned", 0)) + 1
						if int(m["y"]) == int(gs.season_year): kept["new " + str(m["k"])] = int(kept.get("new " + str(m["k"]), 0)) + 1
		print("OUT ", JSON.stringify({"seed": sd, "year": gs.season_year, "me": club, "trades": log, "ties": kept, "open_ms": t1 - t0, "offers": gs.trade_offers.size()}))
		if y == 0 and ties != null:
			ask(club)
		if y == seasons - 1: break
		if gs.begin_intake_draft():
			_fin(gs.draft)
			gs.finish_intake_draft()
		else:
			gs.start_next_season()
func ask(me: String) -> void:
	var was: Dictionary = gs.club_ties.duplicate(true)
	var seed_was: int = gs.career_seed
	var y := int(gs.season_year)
	var them: String = gs._club_order("probe")[0]
	var men: Array = (gs.season.lists[them] as Array).filter(func(p): return str(gs._trade_assets([str(p["id"])], them)["error"]) == "" and not gs.trade_requests.has(str(p["id"])))
	men.sort_custom(func(a, b): return int(Rating.ovr(a)) > int(Rating.ovr(b)))
	var ours := []
	for pk in gs.club_picks(me): ours.append(str(pk["id"]))
	for p in gs.my_list: ours.append(str(p["id"]))
	var views := {"none": [], "likes": [{"k": "fair", "y": y - 1, "v": 25.0}], "close": [{"k": "gift", "y": y - 1, "v": 60.0, "extra": 5000.0}],
			"sour": [{"k": "left", "y": y - 1, "v": -25.0, "to": me}], "hates": [{"k": "left", "y": y, "v": -60.0, "to": me}]}
	var codes := {}
	for v in views:
		gs.club_ties = {"of": {them: {"you": (views[v] as Array).duplicate(true)}}}
		if v == "close":
			for k in 50:
				if not ties.favour(gs, them, "you").is_empty(): break
				gs.career_seed += 1
		var tally := {}
		for i in [0, 2, 5, 9, 14, 20, 26]:
			var p: Dictionary = men[i]
			for id in ours:
				var r: Dictionary = gs.evaluate_trade(them, [id], [str(p["id"])])
				tally[str(r["code"])] = int(tally.get(str(r["code"]), 0)) + 1
			var pr: Dictionary = gs.ask_price(them, str(p["id"]))
			var cost := 0.0
			for a in gs._trade_assets(pr["mine"], me)["assets"]: cost += TradePrice.asset_points(a)
			print("ASK ", JSON.stringify([v, them, int(Rating.ovr(p)), pr["line"], int(cost), int(TradePrice.points(p))]))
		print("TALLY ", v, " ", JSON.stringify(tally))
		gs.career_seed = seed_was
	gs.club_ties = was
func run(seeds: Array) -> void:
	gs = GameDB.get_tree().root.get_node("GameState")
	made = load("res://tests/made_season.gd")
	ties = load("res://scripts/state/ClubTies.gd") if ResourceLoader.exists("res://scripts/state/ClubTies.gd") else null
	var clubs := ["RIC", "CAR", "GEE", "FRE", "SYD", "PAD", "ESS", "GCS", "HAW", "STK", "MEL", "ADE"]
	for s in seeds:
		career(int(s), clubs[int(s) % 12], 6)
	print("DONE")
