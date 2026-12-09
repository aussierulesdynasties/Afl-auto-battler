extends RefCounted
## Brownlow and Coaches award by position. Plays home-and-away seasons through
## Season.play_round -> MatchSim, tallies them with the shipped Awards code,
## and reports who wins, by position, and where their influence comes from.
## Measurement only: changes no rule or constant.
## godot --headless --path . --script tools/audit/run_audit.gd -- awards_position_impl

const REAL_SEEDS := [11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22]
const DRAFTS := [41, 42, 43, 44, 45, 46]
const MIN_GAMES := 10
const PARTS := {"disposals": 1.0, "goals": 5.0, "marks": 0.8, "inside50": 2.0, "tackles": 0.5,
		"pressure_acts": 0.3, "hitouts": 0.7, "clearances": 1.2, "one_percenters": 0.6, "clangers": -2.0,
		"intercepts": 0.0, "kick_ins": 0.0, "rebounds": 0.0, "spoils": 0.0, "kicks": 0.0, "handballs": 0.0}

var seasons := []        # {league, brownlow: [rows], coaches: [rows]}
var per_type := {}       # type -> {n, inf, parts{}}
var win_count := {"brownlow": {}, "coaches": {}}


func _name(p: Dictionary) -> String:
	return "%s %s" % [str(p.get("first", "")), str(p.get("last", ""))]


func _type(p: Dictionary) -> String:
	var t := PlayerProfile.player_type(p)
	return t


func _season(label: String, lists: Dictionary, season_seed: int) -> void:
	var codes: Array = lists.keys()
	var season := Season.new(codes, lists, season_seed)
	var by_id := {}
	for c in codes:
		for p in lists[c]:
			by_id[str(p["id"])] = p
	var tally := {}
	var sums := {}   # id -> {parts}
	while not season.is_regular_done():
		for res in season.play_round():
			Awards.tally_match(tally, res, true)
			var stats: Dictionary = res.get("players", {})
			for id in stats:
				var s: Dictionary = sums.get(id, {})
				for k in PARTS:
					s[k] = float(s.get(k, 0.0)) + float((stats[id] as Dictionary).get(k, 0.0))
				sums[id] = s
	var aw := Awards.season_awards(tally, by_id, 2026)
	var row := {"league": label, "brownlow": [], "coaches": []}
	for key in ["brownlow", "coaches"]:
		var src: Array = aw["brownlow" if key == "brownlow" else "coaches_award"]
		for r in src.slice(0, 10):
			var p: Dictionary = by_id.get(str(r["id"]), {})
			var g := maxi(1, int(r["games"]))
			var s: Dictionary = sums.get(str(r["id"]), {})
			(row[key] as Array).append({"name": _name(p), "club": r["club"], "type": _type(p),
					"votes": int(r["votes"]), "coaches": int(r["coaches"]), "games": g,
					"gpg": float(s.get("goals", 0.0)) / g, "dpg": float(s.get("disposals", 0.0)) / g,
					"mpg": float(s.get("marks", 0.0)) / g, "i50": float(s.get("inside50", 0.0)) / g,
					"opg": float(s.get("one_percenters", 0.0)) / g, "avg": float(r["avg"])})
		var w: Dictionary = row[key][0]
		var nm := "%s (%s)" % [w["name"], w["type"]]
		win_count[key][nm] = int(win_count[key].get(nm, 0)) + 1
	seasons.append(row)
	# One CSV line per player: his per-game sim line, to set beside his real 2026 line.
	for id in tally:
		var tg := int((tally[id] as Dictionary)["games"])
		if tg < MIN_GAMES or not by_id.has(id):
			continue
		var pp: Dictionary = by_id[id]
		var ss: Dictionary = sums.get(id, {})
		var line := "PLAYER,%s,%s,%s,%s,%s,%d" % [label, str(pp.get("first", "")), str(pp.get("last", "")),
				str(tally[id]["club"]), _type(pp), tg]
		for k in PARTS:
			line += ",%.2f" % (float(ss.get(k, 0.0)) / tg)
		print(line)
	# Average influence per game by player type (10+ games), split by stat.
	for id in tally:
		var t: Dictionary = tally[id]
		if int(t["games"]) < MIN_GAMES or not by_id.has(id):
			continue
		var ty := _type(by_id[id])
		var e: Dictionary = per_type.get(ty, {"n": 0, "inf": 0.0, "parts": {}})
		e["n"] = int(e["n"]) + 1
		e["inf"] = float(e["inf"]) + float(t["influence"]) / float(t["games"])
		var s: Dictionary = sums.get(id, {})
		for k in PARTS:
			e["parts"][k] = float(e["parts"].get(k, 0.0)) + float(s.get(k, 0.0)) * float(PARTS[k]) / float(t["games"])
		per_type[ty] = e


func run() -> void:
	var lb = load("res://tools/balance/league_balance.gd").new()
	var real: Dictionary = lb.real_lists()
	var t0 := Time.get_ticks_msec()
	var reals: Array = REAL_SEEDS
	var drafts: Array = DRAFTS
	if OS.get_environment("AUDIT_SEEDS") != "":
		reals = []
		for x in OS.get_environment("AUDIT_SEEDS").split(","):
			reals.append(int(x))
		drafts = []
	for s in reals:
		_season("real s%d" % s, real, s)
		print("real %d done (%d s)" % [s, (Time.get_ticks_msec() - t0) / 1000])
	for d in drafts:
		_season("draft %d" % d, lb.drafted_lists(d)["lists"], d * 7 + 1)
		print("draft %d done (%d s)" % [d, (Time.get_ticks_msec() - t0) / 1000])
	for key in ["brownlow", "coaches"]:
		print("")
		print("## %s winners and top 10 by type" % key)
		print("| league | winner | type | %s | goals/g | disp/g | marks/g | i50/g | 1%%/g | 2nd | 3rd |" % ("votes" if key == "brownlow" else "pts"))
		print("|---|---|---|---|---|---|---|---|---|---|---|")
		var top10_types := {}
		var win_types := {}
		for row in seasons:
			var top: Array = row[key]
			var w: Dictionary = top[0]
			win_types[w["type"]] = int(win_types.get(w["type"], 0)) + 1
			for r in top:
				top10_types[r["type"]] = int(top10_types.get(r["type"], 0)) + 1
			print("| %s | %s %s | %s | %d | %.1f | %.1f | %.1f | %.1f | %.1f | %s (%s) | %s (%s) |" % [row["league"],
					w["name"], w["club"], w["type"], w["votes"] if key == "brownlow" else w["coaches"],
					w["gpg"], w["dpg"], w["mpg"], w["i50"], w["opg"],
					top[1]["name"], top[1]["type"], top[2]["name"], top[2]["type"]])
		print("winners by type: %s" % str(win_types))
		print("top-10 places by type (of %d): %s" % [seasons.size() * 10, str(top10_types)])
		print("repeat winners: %s" % str(win_count[key]))
	print("")
	print("## Average influence per game by type (%d+ games), and where it comes from" % MIN_GAMES)
	var hdr := "| type | n | influence/g |"
	for k in PARTS:
		hdr += " %s |" % k
	print(hdr)
	for ty in per_type:
		var e: Dictionary = per_type[ty]
		var n := float(e["n"])
		var line := "| %s | %d | %.1f |" % [ty, int(e["n"]), float(e["inf"]) / n]
		for k in PARTS:
			line += " %.1f |" % (float(e["parts"].get(k, 0.0)) / n)
		print(line)
