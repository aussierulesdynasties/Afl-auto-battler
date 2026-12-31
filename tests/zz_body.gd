extends RefCounted
var out_lines := []
func say(a = "", b = "", c = "", d = "", e = "", f = "") -> void:
	out_lines.append("%s%s%s%s%s%s" % [a, b, c, d, e, f])
func listed() -> Dictionary:
	var out := {}
	for code in GameState.season.lists:
		for p in GameState.season.lists[code]:
			out[str(p["id"])] = [p, code]
	return out
func roll() -> void:
	GameState.tutorials = false
	GameState.season.round_index = GameState.season.fixture.size()
	GameState.open_offseason()
	say("DRAFTOPEN|", GameState.begin_intake_draft())
	var g := 0
	while not GameState.draft.is_finished() and g < 500:
		g += 1
		GameState.draft.auto_until_user_turn()
		if GameState.draft.is_user_turn():
			GameState.draft.pick_for_me()
	say("ROLL|", GameState.finish_intake_draft(), "|", GameState.season_year)
func arms() -> void:
	for arm in ["old", "new"]:
		for games in [6, 18]:
			var by := {}
			var pots := 0.0
			var n := 0
			for y in range(2027, 2033):
				for p in Prospects.generate_class(y, 500 + y).slice(0, 40):
					var base := float(Prospects.days_between(str(p["dob"]), "%d-11-20" % y)) / 365.25
					p["age"] = base + (2.0 if arm == "old" else 0.277)
					n += 1
					pots += float(p["potential"])
					for s in range(1, 17):
						Growth.play_games(p, games)
						for r in range(24):
							Growth.age_step(p, 1.0 / 24.0)
						p["age"] = float(p["age"]) + 1.0
						by[s] = float(by.get(s, 0.0)) + float(Rating.ovr(p))
			var row := []
			for s in by:
				row.append("%d:%.1f" % [s, by[s] / n])
			say("GROW|%s|%d games|pot %.1f|%s" % [arm, games, pots / n, " ".join(PackedStringArray(row))])
	for arm in ["old", "new"]:
		var row := []
		for pick in [1, 5, 10, 18, 30, 50]:
			var t := 0.0
			for c in range(8):
				var cls := Prospects.generate_class(2027 + c, 700 + c)
				if arm == "old":
					for p in cls:
						p["age"] = float(p["age"]) + 1.0
				t += TradeValue.pick_value([[pick, 1.0]], TradeValue.rank_prospects(cls), "rebuilding")
			row.append("%d:%.3f" % [pick, t / 8.0])
		say("PICK|%s|%s" % [arm, " ".join(PackedStringArray(row))])
func run() -> void:
	arms()
	GameState.replay_seed = 2027
	GameState.reset()
	GameState.career_seed = 2027
	GameState.replay_seed = 2027
	GameState.real_after_draft = not GameDB.national_draft.is_empty()
	GameState.begin_real_lists()
	GameState.choose_real_club("FRE")
	GameState.draft.auto_until_user_turn()
	GameState.finish_intake_draft()
	for id in listed():
		var p: Dictionary = listed()[id][0] if id.begins_with("D2026_") else {}
		if not p.is_empty() and int(p.get("drafted_pick", 0)) in range(1, 7):
			say("REAL2026|%s|%s|2027 shows %d (%.2f)" % [GameDB.player_display_name(p), p["dob"], int(p["age"]), float(p["age"])])
	var pool: Array = GameState.draftee_pool.duplicate()
	var by := {}
	for p in pool:
		by[int(p["age"])] = int(by.get(int(p["age"]), 0)) + 1
	say("POOL2027|%d|%s" % [pool.size(), by])
	pool.sort_custom(func(a, b): return int(a["draft_rank"]) < int(b["draft_rank"]))
	var track := []
	for p in pool.slice(0, 14):
		track.append([str(p["id"]), GameDB.player_display_name(p), str(p["dob"]), float(p["age"]), str(p["draft_team"])])
	for year in [2028, 2029, 2030]:
		roll()
		var l := listed()
		var made := 0
		var ovr := 0.0
		for id in l:
			if bool(l[id][0].get("generated", false)):
				made += 1
				ovr += float(Rating.ovr(l[id][0]))
		var by2 := {}
		for p in GameState.draftee_pool:
			by2[int(p["age"])] = int(by2.get(int(p["age"]), 0)) + 1
		say("YEAR|%d|listed %d made-up %d ovr %.1f|pool %d %s" % [year, l.size(), made, ovr / maxf(1, made), GameState.draftee_pool.size(), by2])
		for t in track:
			if l.has(t[0]):
				t.append("%d %s %.2f" % [year, l[t[0]][1], float(l[t[0]][0]["age"])])
	for t in track:
		say("KID|", t)
	GameState.reset("1990")
	GameState.career_seed = 2027
	GameState.begin_real_lists()
	GameState.choose_real_club("GEE")
	say("LEG|", GameState.season_year, "|draft ", GameState.draft != null, "|season ", GameState.season != null)
	if GameState.draft != null:
		GameState.draft.auto_until_user_turn()
		GameState.finish_intake_draft()
	for k in range(2):
		var pre := {}
		for p in GameState.draftee_pool:
			pre[str(p["id"])] = float(p["age"])
		var y := GameState.season_year
		roll()
		var n := 0
		for id in listed():
			var p: Dictionary = listed()[id][0]
			if pre.has(id) and n < 6:
				n += 1
				say("LEGKID|%s|born %s|in %d pool %.2f|%d shows %.2f" % [p["real_name"], p["dob"], y, pre[id], GameState.season_year, float(p["age"])])
	for i in range(0, out_lines.size(), 8):
		push_error("MEAS;;" + ";;".join(PackedStringArray(out_lines.slice(i, i + 8).map(func(l): return str(l).replace("\n", " ")))))
