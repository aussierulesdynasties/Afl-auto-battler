class_name StateLists
extends RefCounted
## The career's own state league men (TODO row 128, part two): every state
## club's rated men, copied from GameDB the first time a career changes them,
## so the 2026 data is never written to. Every reader of a state club's men
## (StateLeagues.side_pool, a state coach's side and match) goes through men().
##
## What changes them, by the game's existing rules and the same for every club:
##   grant_week  after each state match: the men who played earn a VFL game's
##               XP (Growth.VFL_SHARE) and their week's training, the rest
##               their training; a state coach's men spend it on his training
##               plans (GameState.apply_plan_to), every other club's as an AFL
##               rival's are spent (GameState.ai_spend_xp).
##   age_rounds  a little each home-and-away round (Growth.age_round), as
##               every AFL list ages.
## Those two run week by week only in the league a state coach coaches in.
## Every other league develops once at its season's end (director 2026-12-06,
## "Your league weekly"): note_week counts each man's matches, the matches he
## was named for and his share of the season's ageing, and develop_season
## pays the lot at once by the same rules (the season's XP, spent as an AFL
## rival's is, then the season's ageing).
##   turnover    at each rollover (GameState._start_next_season): age, the
##               summer and retirements (Prospects.age_league), then each list
##               topped up to its 2026 number of rated men with the game's
##               generated state-league youngsters (Prospects.
##               generate_expansion_list, as the redraft's depth pool), taking
##               first the men the list needs to field the match-day shape
##               (Draft.match_day_targets: one ruck and the ground positions).
##
## Saved as each man's changes against his 2026 self, and the generated men
## whole (to_save / restore). `gs` is GameState: gs.state_lists (code -> men).


## The men of state club `code` this career (its copy, made on first use; with
## no career, GameDB's 2026 men).
static func men(gs, code: String) -> Array:
	if gs == null:
		return GameDB.state_rated(code)
	ensure(gs)
	if (gs.state_lists as Dictionary).has(code):
		return gs.state_lists[code]
	return GameDB.state_rated(code)


## Every loaded state club's code, sorted (the order every pass walks them in).
static func codes() -> Array:
	var out := []
	for id in GameDB.state_leagues:
		for c in GameDB.league_clubs(str(id)):
			out.append(str(c))
	out.sort()
	return out


## Makes the career's copies of every state club's men, once.
static func ensure(gs) -> void:
	if not (gs.state_lists as Dictionary).is_empty():
		return
	for code in codes():
		var arr := []
		for p in GameDB.state_rated(code):
			var c: Dictionary = (p as Dictionary).duplicate(true)
			Potential.assign(c)
			arr.append(c)
		gs.state_lists[code] = arr


## Pays the men of every state club in `results` for their match (see the
## class doc). `picked`: club -> the ids of the side it named for the week
## (StateLeagues.strengths). `his`: a state coach's club, whose men spend on
## his plans.
static func grant_week(gs, results: Array, picked: Dictionary, his := "") -> void:
	if results.is_empty():
		return
	ensure(gs)
	for res in results:
		for side in ["home", "away"]:
			var code := str(res.get(side, ""))
			if not (gs.state_lists as Dictionary).has(code):
				continue
			var named: Dictionary = {}
			for id in picked.get(code, []):
				named[str(id)] = true
			for p in gs.state_lists[code]:
				var game := Growth.VFL_SHARE if named.has(str(p["id"])) else 0.0
				var per_point := Growth.xp_per_point(p)
				p["xp_match"] = float(p.get("xp_match", 0.0)) + Growth.match_xp(p, game, per_point)
				p["xp"] = float(p.get("xp", 0.0)) + Growth.train_xp(p, per_point)
				p["xp_games"] = int(p.get("xp_games", 0)) + 1
				if code == his:
					gs.apply_plan_to(p)
				else:
					gs.ai_spend_xp(p)


## Ages every club of league `id` by `n` of the `rounds` home-and-away rounds
## of its season (Growth.age_round).
static func age_rounds(gs, id: String, n: int, rounds: int) -> void:
	if n <= 0:
		return
	ensure(gs)
	var lists := {}
	for code in GameDB.league_clubs(id):
		if (gs.state_lists as Dictionary).has(str(code)):
			lists[str(code)] = gs.state_lists[str(code)]
	for i in range(n):
		Growth.age_round(lists, rounds)


## A league that develops once a season: notes, for develop_season, each
## man's matches in `results` ("dev_games"), the ones his club named him for
## ("dev_named", `picked` as in grant_week) and his share of the season's
## ageing ("dev_age": `n` of the `rounds` home-and-away rounds).
static func note_week(gs, id: String, results: Array, picked: Dictionary, n: int, rounds: int) -> void:
	ensure(gs)
	if n > 0:
		var share := float(n) / float(maxi(1, rounds))
		for code in GameDB.league_clubs(id):
			for p in (gs.state_lists as Dictionary).get(str(code), []):
				p["dev_age"] = float(p.get("dev_age", 0.0)) + share
	for res in results:
		for side in ["home", "away"]:
			var code := str(res.get(side, ""))
			if not (gs.state_lists as Dictionary).has(code):
				continue
			var named: Dictionary = {}
			for pid in picked.get(code, []):
				named[str(pid)] = true
			for p in gs.state_lists[code]:
				p["dev_games"] = int(p.get("dev_games", 0)) + 1
				if named.has(str(p["id"])):
					p["dev_named"] = int(p.get("dev_named", 0)) + 1


## Pays every man of league `id` ("" for every league) what note_week noted,
## at once: a VFL game's match XP for each match he was named for and a week's
## training for each match his club played (grant_week's amounts, priced at
## his rating now, which has not moved since), spent as an AFL rival's is
## (GameState.ai_spend_xp), then the season's ageing in one step
## (Growth.age_step). Clears the notes, so a second call does nothing.
## Example: named for 15 of Glenelg's 19 matches, he banks 15 games' match XP
## and 19 weeks' training, spends it, then ages a whole season.
static func develop_season(gs, id := "") -> void:
	ensure(gs)
	var clubs: Array = codes() if id == "" else GameDB.league_clubs(id)
	for code in clubs:
		for p in (gs.state_lists as Dictionary).get(str(code), []):
			var games := int(p.get("dev_games", 0))
			if games > 0:
				var per_point := Growth.xp_per_point(p)
				p["xp_match"] = float(p.get("xp_match", 0.0)) \
						+ int(p.get("dev_named", 0)) * Growth.match_xp(p, Growth.VFL_SHARE, per_point)
				p["xp"] = float(p.get("xp", 0.0)) + games * Growth.train_xp(p, per_point)
				p["xp_games"] = int(p.get("xp_games", 0)) + games
				gs.ai_spend_xp(p)
			var age := float(p.get("dev_age", 0.0))
			if age > 0.0:
				Growth.age_step(p, age)
			p.erase("dev_games")
			p.erase("dev_named")
			p.erase("dev_age")


## Generated men made at a rollover beyond each list's need, to choose the
## match-day shape from.
const SPARE := 18


## The year's turnover of every state list (see the class doc), for the season
## `year` about to start. Returns {"retired": n, "added": n}.
static func turnover(gs, year: int) -> Dictionary:
	ensure(gs)
	if (gs.state_lists as Dictionary).is_empty():
		return {"retired": 0, "added": 0}
	# A season that never reached its end still pays what it noted, once.
	develop_season(gs)
	var lists := {}
	for code in codes():
		if (gs.state_lists as Dictionary).has(code):
			lists[code] = gs.state_lists[code]
	var aged := Prospects.age_league(lists, year, 0)
	var added := 0
	for code in codes():
		if not lists.has(code):
			continue
		var arr: Array = lists[code]
		var fresh := top_up(gs, code, arr, year)
		arr.append_array(fresh)
		added += fresh.size()
		for p in arr:
			p["season_start_ov"] = int(Rating.ovr(p))
			p.erase("season_gains")
			p.erase("games_missed_injured")
		gs.state_lists[code] = arr
	return {"retired": (aged.get("retired", []) as Array).size(), "added": added}


## The generated youngsters club `code` takes on for `year`: as many as bring
## `arr` back to its 2026 number, more if the match-day shape needs them, the
## men the shape is short of first. Named from the state labels.
static func top_up(gs, code: String, arr: Array, year: int) -> Array:
	var need := maxi(0, GameDB.state_rated(code).size() - arr.size())
	var pairs := _pairs(gs, code, arr)
	var short := Draft.slot_shortfall(pairs, Draft.match_day_targets())
	var gap := 0
	for role in short:
		gap += maxi(0, int(short[role]))
	if need == 0 and gap == 0:
		return []
	var pool := Prospects.generate_expansion_list(code, year, need + gap + SPARE,
			"|st%d" % int(gs.career_seed), 1, false)
	var taken := {}
	var out := []
	# The shape first: a man of a position it is short of, in the order made.
	for i in range(pool.size()):
		if gap <= 0:
			break
		var p: Dictionary = pool[i]
		if int(short.get(str(p["role"]), 0)) <= 0 and int(short.get(str(p.get("role2", "")), 0)) <= 0:
			continue
		taken[i] = true
		out.append(p)
		pairs.append([str(p["role"]), str(p.get("role2", ""))])
		short = Draft.slot_shortfall(pairs, Draft.match_day_targets())
		gap = 0
		for role in short:
			gap += maxi(0, int(short[role]))
	for i in range(pool.size()):
		if out.size() >= need:
			break
		if not taken.has(i):
			out.append(pool[i])
	var league := str(GameDB.state_clubs.get(code, {}).get("league", ""))
	for n in range(out.size()):
		var p: Dictionary = out[n]
		p["id"] = "st%d_%s_%d" % [year, code, n + 1]
		p["club"] = code
		p["league"] = league
		p["list"] = "state"
		p["note"] = "State league, %d" % year
		Potential.assign(p)
	GameDB.state_aliases(out)
	return out


## [position, second position] of every man state club `code` can field: its
## own and, for a reserves or aligned side, its AFL club's list.
static func _pairs(gs, code: String, arr: Array) -> Array:
	var men := arr.duplicate()
	var afl := str(GameDB.state_clubs.get(code, {}).get("afl_club", ""))
	if afl != "" and (gs.league_lists as Dictionary).has(afl):
		men.append_array(gs.league_lists[afl])
	var out := []
	for p in men:
		out.append([str(p.get("role", "")), str(p.get("role2", ""))])
	return out


## The state lists for the save: per club, each 2026 man as his changes
## ({"id", "d": changed keys, "x": keys gone}) and each generated man whole
## ({"g": man}). {} while no career copy exists.
static func to_save(gs) -> Dictionary:
	if (gs.state_lists as Dictionary).is_empty():
		return {}
	var clubs := {}
	for code in gs.state_lists:
		var base := {}
		for p in GameDB.state_rated(str(code)):
			base[str(p["id"])] = p
		var rows := []
		for p in gs.state_lists[code]:
			var id := str(p["id"])
			if not base.has(id):
				rows.append({"g": p})
				continue
			var orig: Dictionary = base[id]
			var d := {}
			for k in p:
				if not orig.has(k) or typeof(orig[k]) != typeof(p[k]) or orig[k] != p[k]:
					d[k] = p[k]
			var x := []
			for k in orig:
				if not p.has(k):
					x.append(k)
			rows.append({"id": id, "d": d, "x": x})
		clubs[code] = rows
	return {"v": 1, "clubs": clubs, "labels": GameDB.state_given()}


## The state lists from a save ({} or none: GameDB's 2026 men until changed).
static func restore(gs, sv) -> void:
	gs.state_lists = {}
	if not (sv is Dictionary) or (sv as Dictionary).is_empty():
		GameDB.set_state_given([])
		return
	var clubs: Dictionary = sv.get("clubs", {})
	GameDB.set_state_given(sv.get("labels", []))
	for code in clubs:
		var base := {}
		for p in GameDB.state_rated(str(code)):
			base[str(p["id"])] = p
		var arr := []
		for row in clubs[code]:
			if (row as Dictionary).has("g"):
				arr.append(row["g"])
				continue
			var orig: Dictionary = base.get(str(row.get("id", "")), {})
			if orig.is_empty():
				continue   # a man the data no longer has
			var p: Dictionary = orig.duplicate(true)
			var d: Dictionary = row.get("d", {})
			for k in d:
				p[k] = d[k]
			for k in row.get("x", []):
				p.erase(k)
			arr.append(p)
		gs.state_lists[str(code)] = arr
