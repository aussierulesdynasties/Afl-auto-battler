extends RefCounted
## Believable seasons for the stats, finals, awards and almanac pictures. There is no match engine, so
## each result is made up here (sides picked by the game, figures by role and rating) and handed to the
## game's own week steps: the ladder, tallies, votes, awards nights, honour roll and almanac are all its own.
##
##   prep:<how>.<until>[.<until>...]
## how:   good (a finals side) | mid | bad | spoon | flag (wins every final) | final (loses the Grand Final)
##        | semi (out in a semi final) | wild (out in the wildcard round)
## until: a number (that many rounds played) | ha (every round played, finals not begun) | f2..f5 (that finals
##        week next) | end (the season over and its books closed) | next (the next season, before round 1)
##        | held (AFL Awards night held) | brown (Brownlow count held)


## The season with made-up matches in place of the engine's.
class Made extends Season:
	## What my club's season is like (the "how" above), and my club.
	var how := "good"
	var mine := ""
	var rng := RandomNumberGenerator.new()

	func _init(from: Season) -> void:
		super(from.clubs, from.lists, from.seed, from.year)
		for k in ["clubs", "lists", "fixture", "results", "ladder", "round_index", "seed", "finals", "selections",
				"plans", "fitness_plans", "year", "rules"]:
			set(k, from.get(k))
		rng.seed = from.seed * 31 + from.year

	func start_week() -> Dictionary:
		return {}

	func play_round() -> Array:
		var played := []
		var gather := round_index == gather_round()
		for m in fixture[round_index]:
			var res := made(m["home"], m["away"], "")
			res["round"] = round_index + 1
			res["label"] = round_label(round_index)
			if gather:
				res["venue"] = round_venue(round_index, str(res["home"]), str(res["away"]))
			record_regular(res)
			played.append(res)
		results.append(played)
		round_index += 1
		recalc_ladder()
		return played

	func play_finals_week() -> Array:
		if finals.is_empty() or bool(finals["done"]):
			return []
		var played := []
		for pair in _finals_ready():
			var res := made(pair[1]["home"], pair[1]["away"], str(pair[1]["tag"]))
			record_final(pair[1], res)
			played.append(res)
		complete_finals_week(played)
		return played

	## How far my club's margin is moved: by the season's kind, and in a final to the ending asked for.
	func push(code: String, tag: String) -> float:
		if code != mine:
			return 0.0
		var stage := {"WC": 1, "QF": 2, "EF": 2, "SF": 3, "PF": 4, "GF": 5}
		var week := int(stage.get(tag.left(2), 0))
		if week > 0:
			var out: int = {"flag": 99, "final": 5, "semi": 3, "wild": 1}.get(how, 3)
			return -60.0 if week >= out else 60.0
		return {"good": 17.0, "flag": 24.0, "final": 20.0, "semi": 13.0, "wild": 2.0, "mid": 0.0,
				"bad": -16.0, "spoon": -48.0}.get(how, 0.0)

	func made(home: String, away: String, tag: String) -> Dictionary:
		var db := GameDB_ref()
		var sq := [Squad.new(db.club_name(home), lists[home], true, home, selections.get(home, {})),
				Squad.new(db.club_name(away), lists[away], false, away, selections.get(away, {}))]
		var gap: float = (sq[0].strength() - sq[1].strength()) * 2.4 + 5.0 + push(home, tag) - push(away, tag)
		gap += rng.randfn(0.0, 27.0) if absf(push(home, tag) - push(away, tag)) < 50.0 else rng.randfn(0.0, 9.0)
		var total := rng.randfn(166.0, 20.0)
		var goals := []; var behinds := []
		for side in 2:
			var pts := clampf(total * 0.5 + (gap * 0.5 if side == 0 else -gap * 0.5), 26.0, 170.0)
			var g := maxi(3, roundi(pts / 6.0 * rng.randf_range(0.82, 0.92)))
			goals.append(g)
			behinds.append(maxi(2, roundi(pts - g * 6.0)))
		if goals[0] * 6 + behinds[0] == goals[1] * 6 + behinds[1] and (tag != "" or rng.randf() < 0.7):
			behinds[0] += 1
		var score := [goals[0] * 6 + behinds[0], goals[1] * 6 + behinds[1]]
		var roster := []; var stats := {}; var team := []
		for side in 2:
			var men: Array = sq[side].ground + sq[side].bench
			var r := []
			for p in men:
				r.append({"id": str(p["id"]), "num": int(p["num"]), "name": db.player_display_name(p),
						"role": str(p["role"]), "list_role": str(p.get("own_role", p["role"])),
						"club": [home, away][side], "overall": int(Rating.ovr(p)), "line": str(p.get("line", ""))})
				stats[str(p["id"])] = line_of(p, clampf((score[side] - score[1 - side]) / 200.0, -0.3, 0.3))
			roster.append(r)
			_share(men, stats, "goals", goals[side])
			_share(men, stats, "behinds", behinds[side])
			team.append(_team(men, stats, goals[side], behinds[side]))
		var quarters := []; var qg := []; var qb := []; var left := [goals.duplicate(), behinds.duplicate()]
		for q in 4:
			var a := []; var b := []
			for side in 2:
				var g: int = left[0][side] if q == 3 else mini(left[0][side], roundi(goals[side] / 4.0 + rng.randf_range(-1.6, 1.6)))
				var h: int = left[1][side] if q == 3 else mini(left[1][side], roundi(behinds[side] / 4.0 + rng.randf_range(-1.2, 1.2)))
				g = maxi(0, g); h = maxi(0, h)
				left[0][side] -= g; left[1][side] -= h
				a.append(g); b.append(h)
			qg.append(a); qb.append(b)
			quarters.append([a[0] * 6 + b[0], a[1] * 6 + b[1]])
		return {"roster": roster, "bench": [[], []], "score": score, "goals": goals, "behinds": behinds,
				"quarters": quarters, "scoring": [], "q_goals": qg, "q_behinds": qb, "team": team, "players": stats,
				"exertion": {}, "events": [], "winner": 0 if score[0] > score[1] else (1 if score[1] > score[0] else -1),
				"margin": absi(score[0] - score[1]), "home": home, "away": away, "tactics_history": [],
				"talks": [], "weather": "perfect", "weather_start": "", "weather_turned_after": 0, "breeze_side": 0,
				"timeline": [], "quarter_teams": [], "extra_time": false, "impact": [{}, {}], "impact_by": [{}, {}], "moments": [],
				"interchanges": [0, 0], "duels": {}, "roam_pairs": {}, "duel_changes": [], "matchups": [{}, {}],
				"interceptor": ["", ""], "interceptor_changes": [], "injuries": [], "reports": [], "tag_drops": []}

	## A man's day by his position and rating: the middle of each figure, then his own luck.
	const MEANS := {
		"MID": {"kicks": 12.5, "handballs": 10.5, "contested_possessions": 9.0, "ground_ball_gets": 6.0, "marks": 4.0,
			"contested_marks": 0.2, "intercept_marks": 0.4, "tackles": 4.4, "clearances": 4.0, "cba": 14.0, "inside50": 4.0,
			"rebounds": 1.4, "metres_gained": 390.0, "running_bounces": 0.6, "goal_assists": 0.6, "score_involvements": 5.4,
			"intercepts": 2.4, "one_percenters": 0.9, "spoils": 0.4, "smothers": 0.3, "pressure_acts": 19.0,
			"frees_for": 1.0, "frees_against": 0.9, "clangers": 3.1, "distance_run": 13600.0},
		"DEF": {"kicks": 10.4, "handballs": 5.6, "contested_possessions": 5.0, "ground_ball_gets": 3.2, "marks": 5.4,
			"contested_marks": 0.5, "intercept_marks": 1.5, "tackles": 1.9, "clearances": 0.4, "cba": 0.2, "inside50": 1.6,
			"rebounds": 4.0, "metres_gained": 320.0, "running_bounces": 0.5, "goal_assists": 0.1, "score_involvements": 2.6,
			"intercepts": 5.2, "one_percenters": 4.4, "spoils": 3.2, "smothers": 0.2, "pressure_acts": 9.0,
			"frees_for": 0.8, "frees_against": 0.8, "clangers": 2.3, "distance_run": 12400.0},
		"FWD": {"kicks": 8.0, "handballs": 4.4, "contested_possessions": 5.0, "ground_ball_gets": 2.6, "marks": 4.2,
			"contested_marks": 0.9, "intercept_marks": 0.1, "tackles": 2.4, "clearances": 0.6, "cba": 1.0, "inside50": 2.2,
			"rebounds": 0.3, "metres_gained": 190.0, "running_bounces": 0.2, "goal_assists": 0.8, "score_involvements": 5.2,
			"intercepts": 1.0, "one_percenters": 1.4, "spoils": 0.3, "smothers": 0.2, "pressure_acts": 12.0,
			"frees_for": 1.0, "frees_against": 1.0, "clangers": 2.4, "distance_run": 12100.0},
		"RUCK": {"kicks": 6.4, "handballs": 6.4, "contested_possessions": 7.0, "ground_ball_gets": 3.0, "marks": 3.3,
			"contested_marks": 0.9, "intercept_marks": 0.5, "tackles": 2.6, "clearances": 3.0, "cba": 20.0, "inside50": 1.8,
			"rebounds": 0.7, "metres_gained": 140.0, "running_bounces": 0.0, "goal_assists": 0.4, "score_involvements": 3.4,
			"hitouts": 26.0, "hitouts_adv": 7.6, "ruck_contests": 58.0, "intercepts": 1.6, "one_percenters": 2.6,
			"spoils": 1.2, "smothers": 0.2, "pressure_acts": 11.0, "frees_for": 1.4, "frees_against": 1.5,
			"clangers": 2.6, "distance_run": 11900.0},
	}

	func line_of(p: Dictionary, day: float) -> Dictionary:
		var m: Dictionary = MEANS.get(str(p["role"]), MEANS["MID"])
		var k := clampf(1.0 + (float(Rating.ovr(p)) - 78.0) * 0.022 + day * 0.4, 0.45, 1.7)
		var mood := clampf(rng.randfn(1.0, 0.17), 0.55, 1.5)
		var st := {}
		for key in m:
			var mean: float = m[key]
			if key == "distance_run":
				st[key] = mean * rng.randf_range(0.9, 1.08)
			elif mean >= 100.0:
				st[key] = float(maxi(20, roundi(mean * k * mood * rng.randf_range(0.8, 1.2))))
			else:
				st[key] = float(maxi(0, roundi(mean * k * mood + rng.randfn(0.0, sqrt(mean) * 0.75))))
		st["disposals"] = st["kicks"] + st["handballs"]
		st["contested_possessions"] = minf(st["contested_possessions"], st["disposals"])
		st["uncontested_possessions"] = maxf(0.0, st["disposals"] - st["contested_possessions"] + rng.randi_range(-1, 2))
		st["effective_disposals"] = float(roundi(st["disposals"] * clampf(rng.randfn(0.73, 0.07), 0.45, 0.95)))
		return st

	## A side's goals (or behinds) among its men: forwards most, and the better ones more often.
	func _share(men: Array, stats: Dictionary, key: String, n: int) -> void:
		var w := []; var sum := 0.0
		for p in men:
			var v: float = {"FWD": 1.0, "MID": 0.3, "RUCK": 0.22, "DEF": 0.05}.get(str(p["role"]), 0.2)
			v *= pow(1.055, float(Rating.ovr(p)) - 75.0)
			w.append(v); sum += v
		for i in n:
			var at := rng.randf() * sum
			for j in men.size():
				at -= w[j]
				if at <= 0.0:
					var st: Dictionary = stats[str(men[j]["id"])]
					st[key] = float(st.get(key, 0.0)) + 1.0
					st["shots"] = float(st.get("shots", 0.0)) + 1.0
					if rng.randf() < 0.55:
						st["set_shots"] = float(st.get("set_shots", 0.0)) + 1.0
						st["set_" + key] = float(st.get("set_" + key, 0.0)) + 1.0
					break

	func _team(men: Array, stats: Dictionary, g: int, b: int) -> Dictionary:
		var t := {"chains": 200.0, "pressure_wins": 40.0, "centre_bounces": float(g + 20), "kick_ins": float(b)}
		for p in men:
			for k in stats[str(p["id"])]:
				t[k] = float(t.get(k, 0.0)) + float(stats[str(p["id"])][k])
		var pts := float(g * 6 + b)
		t["score_from_turnover"] = roundf(pts * 0.56)
		t["score_from_stoppage"] = roundf(pts * 0.3)
		t["score_from_centre"] = pts - t["score_from_turnover"] - t["score_from_stoppage"]
		return t


## Where a season played once on the build PC is kept, so the next walk opens it in a second. The folder is
## not there on the capture machines: they play it.
const KEPT := "D:/Temp/claude/s/306454430378/scratchpad/capbranch/prep/cache_f/"


static func run(walk: SceneTree, state: String) -> void:
	var gs = walk.gs
	var bits := state.split(".")
	if bits[0] == "look":
		_measure(walk, bits.slice(1))
		return
	if bits[0] == "least":
		# What makes a node as wide as it is: `least.<node>`.
		for n in walk.root.find_children(str(bits[1]), "Control", true, false):
			if (n as Control).is_visible_in_tree():
				_least(n, (n as Control).get_combined_minimum_size().x - 30.0, 0)
		return
	if bits[0] == "high":
		# What makes a node as tall as it is: `high.<node>`.
		for n in walk.root.find_children(str(bits[1]), "Control", true, false):
			if (n as Control).is_visible_in_tree():
				_high(n, 0)
		return
	if bits[0] == "gap":
		_gaps(walk, bits.slice(1))
		return
	if bits[0] == "type":
		_type(walk, bits.slice(1))
		return
	if bits[0] == "dump":
		for k in bits.slice(1):
			print("DUMP %s: %s" % [k, var_to_str(gs.get(k))])
		return
	if bits[0] == "val":
		# What a node on show holds: `val.<node>.<property>...`.
		for n in walk.root.find_children(str(bits[1]), "", true, false):
			for k in bits.slice(2):
				print("VAL %s %s: %s" % [n.name, k, str(n.get(k))])
		return
	if bits[0] == "mymatch":
		# On the fixture: opens our own match of the round on show.
		for n in walk.root.find_children("Match_*", "Button", true, false):
			for l in (n as Node).find_children("*", "Label", true, false):
				if (n as Control).is_visible_in_tree() and (l as Label).text in [walk.db.club_short(gs.my_club), walk.db.club_name(gs.my_club), gs.my_club]:
					(n as Button).pressed.emit()
					return
		print("MISSING mymatch")
		return
	if bits[0] == "day":
		# A match-day state of group e's prep: `day.ft/GWS/win`.
		for at in ["res://tools/visual/prep_e.gd", "D:/Temp/claude/s/306454430378/scratchpad/capbranch/prep/e.gd"]:
			if FileAccess.file_exists(at):
				await load(at).run(walk, state.trim_prefix("day."))
				return
		return
	if bits[0] == "at":
		# Brownlow night left part way: `at.<rounds read>.<games read of the next>`.
		gs.awards_nights["brownlow_at"] = {"round": int(bits[1]), "match": int(bits[2]) if bits.size() > 2 else 0}
		return
	if bits[0] == "clubat":
		gs.awards_nights["club_at"] = {"round": int(bits[1]), "match": 0}
		return
	if bits[0] == "years":
		# `years.<n>`: a career of n more seasons behind this one; `years.<n>.old` from an older save.
		_years(gs, int(bits[1]), bits.has("old"))
		return
	if bits[0] == "old":
		# A save from before the season had awards nights: every award over the review;
		# `old.bare` without its votes round by round, winner by winner.
		gs.awards_nights = {}
		gs.season_awards.erase("presentation_seen")
		gs.season_awards.erase("count_at")
		if bits.size() > 1:
			gs.award_counts = {}
		return
	var t := Time.get_ticks_msec()
	if gs.honour_roll.is_empty() and gs.season.round_index == 0:
		gs.set_meta("prep_key", gs.my_club)
	for until in bits.slice(1):
		var key := "%s.%s_%s" % [gs.get_meta("prep_key", gs.my_club), bits[0], until]
		if FileAccess.file_exists(KEPT + key + ".save"):
			_kept(gs, key, false)
		else:
			await _play(walk, gs, bits[0], until)
			if DirAccess.dir_exists_absolute(KEPT):
				_kept(gs, key, true)
		gs.set_meta("prep_key", key)
	print("PREP %s: %d, round %d, %s, %s, %.1f s" % [state, gs.season_year, gs.season.round_index, gs.my_record(),
			gs.ordinal(gs.my_position()), (Time.get_ticks_msec() - t) / 1000.0])


## The seasons made up before the career's own, oldest first: where the club came, won, lost, drew, its last
## final's tag, who won the flag ("" = we did) and who lost it.
const BEFORE := [[12, 9, 14, 0, "", "GEE", "BRL"], [8, 13, 10, 0, "EF1", "BRL", "SYD"], [1, 19, 4, 0, "GF", "SYD", ""],
		[2, 17, 6, 0, "GF", "", "GEE"], [4, 15, 7, 1, "PF2", "ADE", "WBD"], [3, 16, 7, 0, "GF", "", "SYD"]]


## Moves the career on `n` years and fills in the seasons before its first, so a trophy room, an honour board
## and an almanac have a career in them. `old` leaves out of the first two what an older save did not keep.
static func _years(gs, n: int, old: bool) -> void:
	var db: Node = gs.get_tree().root.get_node("GameDB")
	var first: int = int(gs.season_year)
	for e in gs.honour_roll:
		first = mini(first, int(e["year"]))
	for k in ["honour_roll", "almanac", "honour_board", "achievements", "club_records", "records", "board",
			"season_awards", "awards_nights", "coach_of_year"]:
		if not k in gs:
			continue
		var words := var_to_str(gs.get(k))
		for y in range(int(gs.season_year), first - 1, -1):
			words = words.replace(str(y), str(y + n))
		gs.set(k, str_to_var(words))
	gs.season_year += n
	if gs.season != null:
		gs.season.year += n
	var my: String = gs.my_club
	var men: Array = gs.my_list.duplicate()
	men.sort_custom(func(a, b): return Rating.ovr(a) > Rating.ovr(b))
	var fwd: Dictionary = men[0]
	var back: Dictionary = men[1]
	for p in men:
		if str(p["role"]) == "FWD" and str(fwd["role"]) != "FWD":
			fwd = p
		if str(p["role"]) == "DEF" and str(back["role"]) != "DEF":
			back = p
	var kid: Dictionary = men[0]
	for p in men:
		if float(p.get("age", 30)) < float(kid.get("age", 30)):
			kid = p
	gs.departed_names["made_1"] = {"first": "Jack", "last": "Hartley", "real_name": "Jack Hartley", "generic_name": "Jack Hartley", "age": 34.0}
	var row := func(p: Dictionary, club: String, more: Dictionary) -> Dictionary:
		var r := {"id": str(p.get("id", "made_1")), "club": club, "age": float(p.get("age", 34)), "avg": 58.0, "bf": 71,
				"brownlow_eligible": true, "coaches": 88, "games": 23, "goals": 18, "role": "MID", "votes": 22,
				"name": db.player_display_name(p) if p.has("id") else "Jack Hartley"}
		r.merge(more, true)
		return r
	var star := func(club: String, i: int) -> Dictionary:
		var l: Array = gs.season.lists[club].duplicate()
		l.sort_custom(func(a, b): return Rating.ovr(a) > Rating.ovr(b))
		return l[i]
	var roll := []
	var book := []
	for i in n:
		var b: Array = BEFORE[i % BEFORE.size()]
		var y := first + i
		# A year that isn't ours isn't ours for any club this is run with.
		var other := func(c: String) -> String: return c if c != my else ("CAR" if my != "CAR" else "HAW")
		var prem: String = other.call(b[5]) if b[5] != "" else my
		var lost: String = other.call(b[6]) if b[6] != "" else my
		var wld := "%d-%d-%d" % [b[1], b[2], b[3]]
		var bf: Array = [row.call(men[i % 3], my, {"bf": 96 - i * 3})]
		if i == 4:
			bf = [row.call({}, my, {"bf": 78})]
		var brown: Array = [row.call(star.call("GCS" if i % 2 == 0 else "WBD", 0), "GCS" if i % 2 == 0 else "WBD", {"votes": 29 + i})]
		var cole: Array = [row.call(star.call("GWS", 2), "GWS", {"goals": 61 + i})]
		if i == 2:
			brown = [row.call(men[0], my, {"votes": 31})]
		if i == 3:
			cole = [row.call(fwd, my, {"goals": 71})]
		var e := {"year": y, "my_club": my, "my_position": b[0], "my_record": wld, "my_finals": b[4], "my_aa": [],
				"my_drafted": {}, "my_bf": bf, "brownlow": brown, "coleman": cole,
				"coaches_award": [row.call(men[0], my, {"coaches": 102})] if i == 2 else [row.call(star.call("SYD", 1), "SYD", {"coaches": 97})],
				"rising_star": [row.call(kid, my, {})] if i == 3 else [row.call(star.call("RIC", 4), "RIC", {})],
				"norm_smith": [{"id": str(men[1]["id"]), "club": my, "influence": 9.0, "line": "31 disposals, 2 goals"}] if i == 3 else [],
				"golden_fist": [{"id": str(back["id"]), "club": my, "games": 23, "path": "intercept", "score": 1.2,
						"counts": {"intercepts": 171, "intercept_marks": 58, "spoils": 80, "rebounds": 101, "tackles": 60, "smothers": 9}}] if i == 4 else [],
				"coach_of_year": {}, "season_hero": [{"id": str(men[0]["id"]), "name": db.player_display_name(men[0]), "count": 5 + i}],
				"premier": prem, "runner_up": lost, "premier_side": gs.honour_roll[0].get("premier_side", []) if prem == my and not gs.honour_roll.is_empty() else [],
				"finalists": [], "ladder_order": []}
		if i == 1:
			e["my_aa"] = [str(men[0]["id"])]
		if i == 2:
			e["my_aa"] = [str(men[0]["id"]), str(men[1]["id"]), str(men[2]["id"])]
		if i == 3:
			e["my_aa"] = [str(men[0]["id"]), str(men[1]["id"])]
		if old and i < 2:
			for k in ["my_record", "my_aa", "my_finals"]:
				e.erase(k)
		roll.append(e)
		if old and i < 2:
			continue                       # before the almanac was kept: the honour roll's record only
		var a := {"year": y, "club": my, "ladder": b[0], "of": gs.season.ladder.size(), "w": b[1], "l": b[2], "d": b[3],
				"finals_tag": b[4], "finals_text": Almanac.finals_text(b[4], prem == my, lost == my),
				"finals_w": 3 if prem == my else (2 if lost == my else (1 if b[4].begins_with("PF") else 0)),
				"finals_l": 0 if prem == my or b[4] == "" else 1, "premier": prem, "runner_up": lost, "flag": prem == my,
				"bf": bf, "brownlow": brown, "coleman": cole, "golden_fist": e["golden_fist"],
				"goalkicker": {"id": str(fwd["id"]), "name": db.player_display_name(fwd), "goals": 41 + i * 6},
				"season_hero": e["season_hero"], "records": [], "legends": [], "club_records_broken": [],
				"arc": {}}
		for g in a["golden_fist"]:
			g["name"] = db.player_display_name(back)
		if i == 2:
			a["club_records_broken"] = ["Longest winning run: 11 (Round 19 v Essendon, %d)" % y]
			a["records"] = ["Brownlow votes: %s \u2014 31 (%d)" % [db.player_display_name(men[0]), y]]
		if i == 4:
			a["legends"] = [{"id": "made_1", "name": "Jack Hartley", "games": 248, "goals": 178, "why": ["248 games", "2 best and fairests"]}]
		var parts: Dictionary = Almanac.story_parts(a, {})
		parts["legends"] = Almanac.legends_sentence(a["legends"]) if not a["legends"].is_empty() else ""
		a["story_parts"] = parts
		a["story_of_the_season"] = Almanac.compose(parts)
		book.append(a)
	gs.honour_roll = roll + gs.honour_roll
	gs.almanac = book + gs.almanac
	var card := func(a: String, z: String) -> Dictionary:
		return {"first": a, "last": z, "real_name": a + " " + z, "generic_name": a + " " + z, "age": 33.0}
	gs.honour_board["made_1"] = {"id": "made_1", "card": card.call("Jack", "Hartley"), "from": first - 11, "to": first + 3, "left": first + 3,
			"games": 248, "goals": 178, "bf": [first - 2, first + 1], "flags": [first + 3], "brownlow": [], "aa": [first - 2, first - 1, first + 1],
			"how": "retired", "to_club": "", "facts": ["Debuted in %d, for us." % (first - 11), "Captain from %d to %d." % [first - 1, first + 3], "Premiership, %d." % (first + 3)]}
	gs.honour_board["made_2"] = {"id": "made_2", "card": card.call("Nathaniel", "Fitzgerald"), "from": first - 7, "to": first + 1, "left": first + 1,
			"games": 162, "goals": 94, "bf": [], "flags": [], "brownlow": [], "aa": [first - 3], "how": "moved", "to_club": "MEL",
			"facts": ["Debuted in %d, for us." % (first - 7)]}
	gs.honour_board["made_3"] = {"id": "made_3", "card": card.call("Tom", "Reid"), "from": 0, "to": 0, "left": first,
			"games": -1, "goals": -1, "bf": [], "flags": [], "brownlow": [first - 1], "aa": [], "how": "", "to_club": "", "facts": []}
	# A board as a long career leaves it: most stood down after long service, two went elsewhere.
	var more := [["Darcy", "O'Halloran", 221, 63, 2, ""], ["Kane", "Whitlock", 187, 240, 1, ""], ["Bailey", "Montgomery-Hughes", 176, 12, 0, "GEE"],
			["Lachlan", "Pryor", 203, 88, 3, ""], ["Ed", "Ryan", 158, 31, 0, ""], ["Mitchell", "Caruso", 169, 145, 2, "WCE"],
			["Zac", "Thornbury", 151, 7, 1, ""], ["Liam", "Buchanan", 234, 301, 2, ""], ["Hugh", "Delaney", 192, 54, 0, ""]]
	for i in more.size():
		var m: Array = more[i]
		var out := first + (i % n)
		var won: Array = []
		for y in [first + 2, first + 5]:
			if y <= out and won.size() < int(m[4]):
				won.append(y)
		gs.honour_board["made_%d" % (i + 4)] = {"id": "made_%d" % (i + 4), "card": card.call(m[0], m[1]), "from": out - 12, "to": out, "left": out,
				"games": m[2], "goals": m[3], "bf": range(out - int(m[4]), out), "flags": won, "brownlow": [], "aa": [out - 3] if i % 3 == 0 else [],
				"how": "moved" if m[5] != "" else "retired", "to_club": m[5], "facts": ["Debuted in %d, for us." % (out - 12)]}
	print("PREP years: %d to %d, %d on the roll, %d in the almanac" % [first, gs.season_year, gs.honour_roll.size(), gs.almanac.size()])


## `prep:look[.<node>...]`: how much of the page on show is out of sight, and where the named nodes stand.
static func _measure(walk: SceneTree, names: Array) -> void:
	for sc in walk.root.find_children("*", "ScrollContainer", true, false):
		if not (sc as Control).is_visible_in_tree():
			continue
		var bar := (sc as ScrollContainer).get_v_scroll_bar()
		if bar.max_value > bar.page + 0.5:
			print("LOOKED scroll %s: %d out of sight (shows %d of %d)" % [sc.name, bar.max_value - bar.page, bar.page, bar.max_value])
		else:
			var h := 0.0
			for c in sc.get_children():
				h = maxf(h, (c as Control).get_combined_minimum_size().y)
			print("LOOKED scroll %s: fits, %d of %d used" % [sc.name, h, (sc as Control).size.y])
	for n in names:
		for c in walk.root.find_children(str(n), "Control", true, false):
			if (c as Control).is_visible_in_tree():
				var r := (c as Control).get_global_rect()
				var least := (c as Control).get_combined_minimum_size()
				print("LOOKED at %s: x %d to %d, y %d to %d (%d x %d, least %d x %d)" % [c.name, r.position.x, r.end.x, r.position.y, r.end.y, r.size.x, r.size.y, least.x, least.y])
	_cut(walk)
	_lone(walk)
	_far(walk)
	_apart(walk)


## `prep:gap.<node>...`: how near the nearest two of a node's own parts stand (below 0 they
## overlap), and how far any of them runs past it.
static func _gaps(walk: SceneTree, names: Array) -> void:
	for n in names:
		for at in walk.root.find_children(str(n), "Control", true, false):
			if not (at as Control).is_visible_in_tree():
				continue
			var parts: Array = at.get_children().filter(func(c): return c is Control and (c as Control).visible and (c as Control).size.y > 0.0)
			var near := INF
			var who := ""
			var out := 0.0
			for i in parts.size():
				var a: Rect2 = (parts[i] as Control).get_rect()
				out = maxf(out, maxf(maxf(-a.position.x, -a.position.y), maxf(a.end.x - (at as Control).size.x, a.end.y - (at as Control).size.y)))
				for j in range(i + 1, parts.size()):
					var b: Rect2 = (parts[j] as Control).get_rect()
					var dx := maxf(a.position.x - b.end.x, b.position.x - a.end.x)
					var dy := maxf(a.position.y - b.end.y, b.position.y - a.end.y)
					if maxf(dx, dy) < near:
						near = maxf(dx, dy)
						who = "%s / %s" % [parts[i].name, parts[j].name]
			print("LOOKED gap %s: %d parts, nearest %.1f (%s), past the edge %.1f" % [(at as Control).name, parts.size(), near, who, out])


## The controls in `n` that need at least `w` px across, one under the other.
static func _least(n: Control, w: float, deep: int) -> void:
	var need := n.get_combined_minimum_size()
	if not n.visible or need.x < w or deep > 9:
		return
	print("LOOKED least %s%s %s: %d (own %d)%s" % ["  ".repeat(deep), n.get_class(), n.name, need.x, n.custom_minimum_size.x,
			" '%s'" % (n as Label).text.left(50) if n is Label else (" down" if n is BoxContainer and (n as BoxContainer).vertical else "")])
	# A row's width is the sum of its parts: each is shown.
	var row := n is BoxContainer and not (n as BoxContainer).vertical
	for c in n.get_children():
		if c is Control:
			_least(c, 1.0 if row else w, deep + 1)


## The tree under `n` with each part's least height, its own, and how tall it stands.
static func _high(n: Control, deep: int) -> void:
	if not n.visible or deep > 7:
		return
	print("LOOKED high %s%s %s: least %d (own %d) stands %d at %d%s" % ["  ".repeat(deep), n.get_class(), n.name, n.get_combined_minimum_size().y,
			n.custom_minimum_size.y, n.size.y, n.position.y, " '%s'" % (n as Label).text.left(40) if n is Label else ""])
	for c in n.get_children():
		if c is Control:
			_high(c, deep + 1)


## Every label on show whose words are cut with "...": a word wider than its column, more
## lines than it may show, or a one-liner with no room. The walk does not see these.
static func _cut(walk: SceneTree) -> void:
	for c in walk.root.find_children("*", "Label", true, false):
		var l := c as Label
		if not l.is_visible_in_tree() or l.text.strip_edges() == "" or l.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING:
			continue
		var fs := l.get_theme_font_size("font_size")
		var font := l.get_theme_font("font")
		var need := 0.0
		if l.autowrap_mode == TextServer.AUTOWRAP_OFF:
			need = font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		else:
			for word in l.text.replace("\n", " ").split(" ", false):
				need = maxf(need, font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
		if need > l.size.x + 1.0:
			print("LOOKED cut: '%s' at %d px needs %d has %d (%s)" % [l.text.left(60), fs, need, l.size.x, l.get_parent().get_parent().name])
		elif l.max_lines_visible > 0 and l.get_line_count() > l.max_lines_visible:
			print("LOOKED cut: '%s' at %d px takes %d lines of %d (%s)" % [l.text.left(60), fs, l.get_line_count(), l.max_lines_visible, l.get_parent().get_parent().name])


## A row whose figure stands further than FAR from the words it belongs to (the parked row gap
## suite's own measure, run_rowgap_tests.gd _audit, on whatever page is open).
const FAR := 160.0
static func _far(walk: SceneTree) -> void:
	for h in walk.root.find_children("*", "HBoxContainer", true, false):
		if not (h as Control).is_visible_in_tree():
			continue
		var kids: Array = h.get_children().filter(func(c): return c is Control and (c as Control).visible)
		for i in range(kids.size() - 1):
			var a = kids[i]
			if not (a is Label) or (a as Label).text.strip_edges() == "" or (kids[i + 1] is Label and (kids[i + 1] as Label).text.ends_with("›")):
				continue
			var b: Label = null
			for j in range(i + 1, kids.size()):
				if kids[j] is Label and (kids[j] as Label).text.strip_edges() != "":
					b = kids[j]
					break
				if (kids[j] as Control).size.x > 1.0 or kids[j] is Label:
					break
			if b == null:
				continue
			var gap := _edge(b, false) - _edge(a, true)
			if gap > FAR:
				print("LOOKED far: %d px between '%s' and '%s' (%s in %s)" % [gap, (a as Label).text.left(24), b.text.left(16), h.name, h.get_parent().name])


## The same rule measured on the screen, whatever boxes the two stand in: for every figure on show, the
## nearest words to its left on its own line, inside the tallest thing around it that is still one row
## (ROW_TALL). The parked suite sees two labels side by side in one box only.
const ROW_TALL := 190.0
static func _apart(walk: SceneTree) -> void:
	var by := {}
	for c in walk.root.find_children("*", "Label", true, false):
		var l := c as Label
		var said := l.text.strip_edges()
		if not l.is_visible_in_tree() or said == "" or said.length() > 12 or not said.lstrip("+-\u2212\u2013=$").left(1).is_valid_int():
			continue
		var row: Control = l
		while row.get_parent() is Control and (row.get_parent() as Control).size.y <= ROW_TALL:
			row = row.get_parent()
		if not by.has(row):
			by[row] = []
		(by[row] as Array).append(l)
	var told := {}
	for row in by:
		var words := []
		for w in ([row] if row is Label else []) + row.find_children("*", "Label", true, false) + row.find_children("*", "RichTextLabel", true, false):
			if (w as Control).is_visible_in_tree() and (w as Control).size.x > 1.0:
				var said: String = (w as Label).text if w is Label else (w as RichTextLabel).get_parsed_text()
				if said.strip_edges() != "":
					words.append([w, said.strip_edges(), _start(w), _end(w)])
		for fig in by[row]:
			var at := _start(fig)
			var y: float = (fig as Label).global_position.y
			var end: float = y + (fig as Label).size.y
			var near := -INF
			var who := ""
			for w in words:
				var c: Control = w[0]
				if c == fig or minf(end, c.global_position.y + c.size.y) - maxf(y, c.global_position.y) < 4.0:
					continue
				if float(w[3]) <= at + 1.0 and float(w[3]) > near:
					near = float(w[3])
					who = str(w[1])
			if at - near > FAR and near > -INF:
				var line := "%s in %s" % [(fig as Label).name, row.name]
				told[line] = told.get(line, []) + ["%d '%s'..'%s'" % [at - near, who.right(22), (fig as Label).text]]
	for line in told:
		print("LOOKED apart: %s: %s" % [line, " | ".join((told[line] as Array).slice(0, 4))])


## Where a control's words start and end across the screen.
static func _start(c: Control) -> float:
	return _edge(c, false) if c is Label else c.global_position.x


static func _end(c: Control) -> float:
	return _edge(c, true) if c is Label else c.global_position.x + minf(c.size.x, float((c as RichTextLabel).get_content_width()))


## Where a label's words end (`last`) or start, across the screen.
static func _edge(l: Label, last: bool) -> float:
	var w := minf(l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x, l.size.x)
	var x := l.global_position.x
	if l.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT:
		x += l.size.x - w
	elif l.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER:
		x += (l.size.x - w) * 0.5
	return x + w if last else x


## Wrapped words whose last row is one word alone.
static func _lone(walk: SceneTree) -> void:
	for c in walk.root.find_children("*", "Label", true, false):
		var l := c as Label
		if not l.is_visible_in_tree() or l.autowrap_mode == TextServer.AUTOWRAP_OFF or l.get_line_count() < 2:
			continue
		var para := TextParagraph.new()
		para.width = l.size.x
		para.add_string(l.text, l.get_theme_font("font"), l.get_theme_font_size("font_size"))
		var last := para.get_line_range(para.get_line_count() - 1)
		var words := l.text.substr(last.x, last.y - last.x).strip_edges()
		if para.get_line_count() > 1 and not words.contains(" ") and l.text.split(" ", false).size() > 3:
			print("LOOKED lone: '%s' alone under '%s' (%s)" % [words, l.text.left(50), l.name])


## `prep:type.<node>...`: the size, in design px, of every line of words in the named nodes, and its rows.
static func _type(walk: SceneTree, names: Array) -> void:
	var by := {}
	for n in names:
		for at in walk.root.find_children(str(n), "Control", true, false):
			if not (at as Control).is_visible_in_tree():
				continue
			for c in ([at] if at is Label else []) + at.find_children("*", "Label", true, false):
				var l := c as Label
				if l.is_visible_in_tree() and l.text.strip_edges() != "":
					var key := "%d px, %d row" % [l.get_theme_font_size("font_size"), l.get_line_count()]
					if not by.has(key):
						by[key] = []
					(by[key] as Array).append(l.text.left(40))
	for key in by:
		print("LOOKED type %s: %d, %s" % [key, (by[key] as Array).size(), " | ".join((by[key] as Array).slice(0, 5))])


## Writes the career to the kept folder, or opens it from there.
static func _kept(gs, key: String, write: bool) -> void:
	var was: String = gs.save_path
	gs.save_path = KEPT + key + ".save"
	if write:
		gs.save_career()
	elif not gs.load_career():
		print("PREP could not open ", key)
	gs.save_path = was
	gs.tutorials = false
	gs.autosave_enabled = false
	_quiet(gs)


## Plays on until the season has got as far as asked.
static func _play(walk: SceneTree, gs, how: String, until: String) -> void:
	if until == "next":
		_quiet(gs)
		if not gs.start_next_season():
			print("PREP the next season would not start")
		gs.season_wrap["seen"] = true
		_quiet(gs)
		return
	if until == "held" or until == "brown":
		gs.awards_nights["afl"] = "done"
		gs.awards_nights["afl_beat"] = 0
		if until == "brown":
			gs.awards_nights["brownlow"] = "done"
			gs.awards_nights.erase("brownlow_at")
		return
	if not (gs.season is Made):
		gs.season = Made.new(gs.season)
		for id in gs.season_tally.keys():
			if not gs.season_tally[id].has("club"):
				gs.season_tally.erase(id)      # the walk's own stand-in rows
	gs.season.how = how
	gs.season.mine = gs.my_club
	var guard := 0
	while not _there(gs, until) and guard < 40:
		guard += 1
		gs._advance_prep()
		gs._advance_reset()
		for step in gs._play_steps():
			if step.call() != "":
				break
		_quiet(gs)
		if guard % 6 == 0:
			await walk.process_frame


## Whether the season has got as far as asked.
static func _there(gs, until: String) -> bool:
	var s = gs.season
	if until == "ha":
		return s.is_regular_done()
	if until == "end":
		return s.is_season_over()
	if until.begins_with("f"):
		return s.is_season_over() or (not s.finals.is_empty() and int(s.finals["week"]) >= int(until.substr(1)))
	return s.round_index >= int(until) or s.is_regular_done()


## Nothing waiting on an answer: the pictures are of the pages, not of a card over them.
static func _quiet(gs) -> void:
	gs.week_events = []
	gs.media_conference = {}
	gs.backing_talk = {}
