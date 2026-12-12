extends RefCounted
const Ovr := preload("res://tests/ovr.gd")
## Roles: wings and taggers are real jobs the engine rewards, not labels.
## Two of the five midfield spots are wings; the centre square alone wins
## the stoppage; a tagger makes a tag bite; vocabulary is one set of words.
## Run through tests/run_roles_tests.gd.

var failures: Array[String] = []
var checks := 0


func run() -> void:
	failures.clear()
	checks = 0
	GameDB.reload()
	_t("_test_identity")
	_t("_test_vocabulary")
	_t("_test_wing_marking")
	_t("_test_position_wings")
	_t("_test_named_wings")
	_t("_test_named_players")
	_t("_test_engine_rewards_wings")
	_t("_test_engine_kept_per_match")
	_t("_test_tagger")
	_t("_test_tag_targets")
	_t("_test_no_prescriptions")
	_t("_test_corrections")
	_t("_test_forward_types")
	_t("_test_every_club_fields_wings")
	_t("_test_listed_second_positions")
	_t("_test_old_save_keeps_positions")
	_t("_test_identities")
	_t("_test_formation_wings")
	_t("_test_list_profile")
	_t("_test_top_attributes")
	_t("_test_needs_work_line")
	print(Ran.line("Roles", self))


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)

## Runs one test function; it must make at least one check (tests/functions_ran.gd).
const Ran := preload("res://tests/functions_ran.gd")
const BalanceGate := preload("res://tests/balance_gate.gd")
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func _mid(id: String, run: int, disposal: int, contested: int, pressure := 50) -> Dictionary:
	var attr := {}
	for k in PlayerProfile.ATTR_LABELS:
		attr[k] = 50
	attr["work_rate"] = run
	attr["kicking"] = disposal
	attr["handballing"] = disposal
	attr["contested_ball"] = contested
	attr["pressure"] = pressure
	return Ovr.to({"id": id, "role": "MID", "role2": "",  "attr": attr,
			"name": "Player " + ["Ash", "Birch", "Cedar", "Dune", "Elm"][id.length() % 5] + id.substr(0, 1),
			"real_name": "Player " + id.substr(0, 1)}, 78)


func _test_identity() -> void:
	var runner := _mid("R", 90, 88, 30, 20)
	var bull := _mid("B", 45, 60, 92)
	_check(Roles.is_wing(runner) and Roles.label(runner) == "Wing", "A runner who uses it is a wing")
	_check(not Roles.is_wing(bull) and Roles.label(bull) == "Inside midfielder", "A ball-winner is an inside midfielder")
	var fwd := runner.duplicate(true)
	fwd["role"] = "FWD"
	_check(not Roles.is_wing(fwd), "A forward is never a wing")
	_check(Roles.label({}) == "" and Roles.label({"role": "MID"}) == "", "Missing data gives no label, not a crash")
	_check(Roles.label(runner) == Roles.label(runner.duplicate(true)), "Labels are deterministic")
	_check(Roles.fit_note(bull, "WING") == "Not a natural wing" and Roles.fit_note(runner, "WING") == "",
			"The wing flags a ball-winner, not a runner")
	_check(Roles.fit_note(runner, "MID") == "" and Roles.fit_note(bull, "MID") == "",
			"The centre square gives no advice")
	# A Wing by his AFL position (director, 12 Dec 2026) is a natural wing,
	# however much of the stoppage ball he wins.
	var placed := bull.duplicate(true)
	placed["apos"] = "Wing"
	_check(Roles.is_wing(placed) and Roles.label(placed) == "Wing" and Roles.fit_note(placed, "WING") == "",
			"A Wing by AFL position is a natural wing (%s)" % Roles.label(placed))


func _test_vocabulary() -> void:
	var labels := []
	for row in GameState.TRAIN_PLANS:
		labels.append(str(row["label"]))
	_check(labels.has("Wing") and not str(labels).to_lower().contains("outside"),
			"Training says Wing, never 'outside runner' (%s)" % str(labels))
	var runner := _mid("R", 90, 88, 30, 20)
	_check(PlayerProfile.player_type(runner) == "Wing", "Draft profile and Selection agree: Wing")
	var seen := {}
	for p in GameDB.players:
		seen[Roles.label(p)] = true
	var allowed := ["Wing", "Tagger", "Inside midfielder", "Key defender", "Small defender", "Defender",
			"Key forward", "Small forward", "Forward", "Ruck"]
	var clean := true
	for l in seen:
		if not allowed.has(l):
			clean = false
			push_error("Unexpected label: %s" % l)
	_check(clean, "Every player reads as one of nine football identities")


func _test_wing_marking() -> void:
	var list: Array = GameDB.club_list("COL")
	var side := Ratings.select_22(list)
	var wings := 0
	var mids := 0
	for p in side["ground"]:
		if str(p["role"]) == "MID":
			mids += 1
			if Roles.on_wing(p):
				wings += 1
	_check(mids == 5 and wings == Roles.WING_SLOTS, "Auto-pick names two of the five midfielders as wings")
	var leaked := false
	for p in list:
		if p.has("line"):
			leaked = true
	_check(not leaked, "Marking wings never writes onto the list players")


## The Wings by AFL position (director, 12 Dec 2026) take the wings before
## the rest of the midfield, the better runner first; a named wing still
## comes first of all.
func _test_position_wings() -> void:
	var ground := []
	for id in ["A1", "B1", "C1", "D1", "E1"]:
		ground.append(_mid(id, 60, 60, 40))
	var ball_winner: Dictionary = ground[4]
	ball_winner["attr"]["contested_ball"] = 95
	Roles.mark_wings(ground)
	_check(not Roles.on_wing(ball_winner), "A ball-winner is kept off the wing")
	ball_winner["apos"] = "Wing"
	Roles.mark_wings(ground)
	var wings := 0
	for p in ground:
		wings += 1 if Roles.on_wing(p) else 0
	_check(Roles.on_wing(ball_winner) and wings == Roles.WING_SLOTS, "A Wing by AFL position plays on a wing (%d wings)" % wings)
	Roles.mark_wings(ground, [str(ground[0]["id"]), str(ground[1]["id"])])
	_check(not Roles.on_wing(ball_winner) and Roles.on_wing(ground[0]) and Roles.on_wing(ground[1]),
			"The two named wings come before him")


func _test_named_wings() -> void:
	var list: Array = GameDB.club_list("GEE")
	var auto := Ratings.select_22(list)
	var ids := {"RUCK": [], "MID": [], "WING": [], "DEF": [], "FWD": [], "BENCH": []}
	var mid_ids := []
	for p in auto["ground"]:
		if str(p["role"]) == "MID":
			mid_ids.append(str(p["id"]))
		else:
			(ids[str(p["role"])] as Array).append(str(p["id"]))
	# Name the two most contested midfielders as the wings.
	var by_contest := []
	for id in mid_ids:
		for p in list:
			if str(p["id"]) == id:
				by_contest.append(p)
	by_contest.sort_custom(func(a, b): return int(a["attr"]["contested_ball"]) > int(b["attr"]["contested_ball"]))
	ids["WING"] = [str(by_contest[0]["id"]), str(by_contest[1]["id"])]
	for p in by_contest.slice(2):
		ids["MID"].append(str(p["id"]))
	var side := Ratings.select_side(list, ids)
	var named_ok := 0
	var mids := 0
	for p in side["ground"]:
		if str(p["role"]) == "MID":
			mids += 1
		if Roles.on_wing(p) and (ids["WING"] as Array).has(str(p["id"])):
			named_ok += 1
	_check(named_ok == 2 and mids == 5, "Named wings play the wings, and the midfield stays five")


func _find(club: String, real_name: String) -> Dictionary:
	for p in GameDB.club_list(club):
		if str(p.get("real_name", "")) == real_name:
			return p
	for p in GameDB.club_additions(club):
		if str(p.get("real_name", "")) == real_name:
			return p
	return {}


## Director, 2026-10-14: Tom Green is an elite inside midfielder and Tom
## Stewart is not a small defender (190 cm). Earlier asks: Miers a forward,
## Uwland not a key defender, Harvey Langford a wing.
func _test_named_players() -> void:
	var green := _find("GWS", "Tom Green")
	_check(not green.is_empty() and str(green["role"]) == "MID", "Tom Green is a midfielder")
	_check(Roles.label(green) == "Inside midfielder", "Tom Green is an inside midfielder (%s)" % Roles.label(green))
	var stewart := _find("GEE", "Tom Stewart")
	_check(not stewart.is_empty() and PlayerProfile.player_type(stewart) == "Defender",
			"Tom Stewart is a Defender, not a small defender (%s)" % PlayerProfile.player_type(stewart))
	var miers := _find("GEE", "Gryan Miers")
	_check(not miers.is_empty() and str(miers["role"]) == "FWD", "Gryan Miers is a forward")
	var uwland := _find("GCS", "Bodhi Uwland")
	_check(not uwland.is_empty() and PlayerProfile.player_type(uwland) != "Key defender", "Bodhi Uwland is not a key defender")
	var langford := _find("MEL", "Harvey Langford")
	_check(not langford.is_empty() and Roles.label(langford) == "Wing", "Harvey Langford is a wing")
	# Read on the director's own OVR rows, as the game plays them (the suites
	# turn them off): his row (Dawson 90) is part of who he is. On his 2026
	# stats alone Dawson's pressure outruns his handballs and bounces.
	GameDB.reload()
	for n in [["SYD", "Errol Gulden"], ["GWS", "Finn Callaghan"], ["GEE", "Max Holmes"], ["ADE", "Jordan Dawson"]]:
		var star := _find(n[0], n[1])
		_check(not star.is_empty() and Roles.label(star) == "Inside midfielder",
				"%s, a top ball-winner, is an inside midfielder (%s)" % [n[1], Roles.label(star)])
	GameDB.reload()
	_check(str(_find("GWS", "Josh Kelly").get("role", "")) == "MID" and str(_find("MEL", "Steven May").get("role", "")) == "DEF",
			"Listed veterans take their real position, not a height roll")
	var green_rated := _find("GWS", "Tom Green")
	_check(int(Ovr.of(green_rated, 0)) >= 85 and int(green_rated.get("stats_year", 0)) == 2025,
			"Tom Green is rated on his 2025 season, not as a prospect (OVR %d)" % int(Ovr.of(green_rated, 0)))
	var tall_small := 0
	for p in GameDB.players:
		if str(p.get("role", "")) == "DEF" and PlayerProfile.player_type(p) == "Small defender" 				and float(p.get("height_cm", 0.0)) > PlayerProfile.SMALL_DEF_CM:
			tall_small += 1
	_check(tall_small == 0, "No small defender stands over %.0f cm" % PlayerProfile.SMALL_DEF_CM)


## The engine: the centre square wins the stoppage ball, so ball-winners on
## the wings lower the side's contest.
func _test_engine_rewards_wings() -> void:
	var list: Array = GameDB.club_list("SYD")
	var good := Squad.new("SYD", list, true, "SYD")
	var sel := {"RUCK": [], "MID": [], "WING": [], "DEF": [], "FWD": [], "BENCH": []}
	var mids := []
	for p in good.ground:
		if str(p["role"]) == "MID":
			mids.append(p)
		else:
			(sel[str(p["role"])] as Array).append(str(p["id"]))
	mids.sort_custom(func(a, b): return Roles.centre_fit(a) > Roles.centre_fit(b))
	sel["WING"] = [str(mids[0]["id"]), str(mids[1]["id"])]
	for p in mids.slice(2):
		sel["MID"].append(str(p["id"]))
	var bad := Squad.new("SYD", list, true, "SYD", sel)
	_check(good.contest > bad.contest + 1.0,
			"Ball-winners on the wings cost the side at the stoppage (%.1f vs %.1f)" % [good.contest, bad.contest])
	var centre := []
	for p in good.ground:
		if str(p["role"]) == "MID" and not Roles.on_wing(p):
			centre.append(Attributes.value(p.get("attr", {}), "contested_ball"))
	var mean := 0.0
	for v in centre:
		mean += v
	mean /= maxf(1.0, centre.size())
	_check(is_equal_approx(good.mid_contest, mean) and centre.size() == 3,
			"Midfield contest is the three centre-square midfielders")


## The match keeps each man's attributes the first time it asks
## (MatchSim._engine_cache, his out-of-position cut included, _a_fresh): after
## a full match every kept number is still what _a_fresh gives, and a copy of a
## man picked to another line reads his attributes with that line's cut, not
## the line kept first.
func _test_engine_kept_per_match() -> void:
	var home := Squad.new("SYD", GameDB.club_list("SYD"), true, "SYD")
	var away := Squad.new("COL", GameDB.club_list("COL"), false, "COL")
	var sim := MatchSim.new(home, away, 7)
	sim.run()
	var men: Array = home.ground + home.bench + away.ground + away.bench
	_check(men.size() >= 44, "Both sides field their 22 (%d)" % men.size())
	var kept := 0
	var wrong := 0
	for p in men:
		var mine: Dictionary = sim._engine_cache.get(str(p["id"]), {})
		var row: Dictionary = mine.get(p.get("role"), {})
		for key in row:
			kept += 1
			if float(row[key]) != sim._a_fresh(p, key):
				wrong += 1
	_check(kept > 200 and wrong == 0,
			"Every kept attribute is _a_fresh's (%d kept, %d wrong)" % [kept, wrong])
	# The same man picked to two other lines in a fresh match.
	var fresh := MatchSim.new(Squad.new("SYD", GameDB.club_list("SYD"), true, "SYD"),
			Squad.new("COL", GameDB.club_list("COL"), false, "COL"), 7)
	var man: Dictionary = (home.ground[0] as Dictionary).duplicate()
	var other := man.duplicate()
	man["role"] = "DEF"
	other["role"] = "RUCK"
	var keys: Array = Attributes.CUT_BY_POSITION.keys()
	_check(not keys.is_empty(), "Some attributes take the out-of-position cut (%d)" % keys.size())
	var differs := false
	for key in keys:
		_check(fresh._a(man, key) == fresh._a_fresh(man, key) * fresh.fit(man)
				and fresh._a(other, key) == fresh._a_fresh(other, key) * fresh.fit(other),
				"Each line's copy reads %s with its own line's cut" % key)
		differs = differs or fresh._a_fresh(man, key) != fresh._a_fresh(other, key)
	_check(not differs, "No line cuts any of those attributes (no out-of-position cut, #2344 30 Nov)")


func _test_tagger() -> void:
	var stopper := _mid("T", 40, 45, 25, 95)
	var star := _mid("S", 70, 80, 95, 95)
	_check(Roles.is_tagger(stopper) and Roles.label(stopper) == "Tagger", "A stopper is a tagger")
	_check(not Roles.is_tagger(star), "A star ball-winner who tackles is not a tagger")
	GameDB.reload()
	var n := 0
	for p in GameDB.players:
		if Roles.is_tagger(p):
			n += 1
	GameDB.reload()
	_check(BalanceGate.held(n >= 8 and n <= 40, "tagger count 8-40"), "Taggers are a specialist few (%d)" % n)
	# In a match, a tagger on the ground makes the tag bite harder.
	var list: Array = GameDB.club_list("COL").duplicate(true)
	var home := Squad.new("COL", list, true, "COL")
	var away := Squad.new("CAR", GameDB.club_list("CAR"), false, "CAR")
	var sim := MatchSim.new(home, away, 7)
	var has := false
	for p in home.ground:
		if Roles.is_tagger(p):
			has = true
	var share := sim._tag_share(0)
	_check(is_equal_approx(share, Roles.TAG_WITH_TAGGER) if has else share > Roles.TAG_WITH_TAGGER,
			"The tag share follows whether a tagger is on the ground")
	_check(Roles.TAG_WITH_TAGGER < Roles.TAG_TIGHTEST_PLAIN, "A tagger takes more of the ball off his man than anyone else can")
	# A tag is a midfield job: a tag on a defender or forward does nothing,
	# and the player who goes to the tagged man is a midfielder.
	var t = MatchSim.tagger_for(home.ground)
	_check(t != null and str(t["role"]) == "MID", "The player who takes the tag is a midfielder")
	var back: Dictionary = {}
	var mid: Dictionary = {}
	for p in away.ground:
		if str(p["role"]) == "DEF" and back.is_empty():
			back = p
		if str(p["role"]) == "MID" and mid.is_empty():
			mid = p
	sim.set_tactics(0, {"gameplan": "balanced", "tag_id": str(back["id"])})
	_check(not MatchSim.taggable(back) and MatchSim.taggable(mid), "Only midfielders can be tagged")
	# Game plans suit a list: the upside grows with the players who carry
	# it, the cost does not.
	var ok_fit := true
	for code in GameDB.active_clubs(2027):
		var g: Array = Squad.new(code, GameDB.club_list(code), false, code).ground
		for plan in PlanFit.NEEDS:
			var f := PlanFit.fit(g, plan)
			if f < PlanFit.FIT_MIN or f > PlanFit.FIT_MAX or PlanFit.carriers(g, plan).is_empty():
				ok_fit = false
		if not (["balanced"] + PlanFit.NEEDS.keys()).has(PlanFit.standing_plan(g)):
			ok_fit = false
	_check(ok_fit, "Every club has a fit and named carriers for every plan, and a real usual game")
	sim.set_tactics(0, {"gameplan": "defensive"})
	sim.plan_fit[0]["defensive"] = 1.4
	var strong_press := sim._pv(0, "press")
	var strong_cost := sim._pv(0, "goal")
	sim.plan_fit[0]["defensive"] = 0.6
	_check(sim._pv(0, "press") < strong_press and is_equal_approx(sim._pv(0, "goal"), strong_cost),
			"A press gets more from pressure players; what it gives up stays the same")
	var usual := {}
	for code in GameDB.active_clubs(2027):
		usual[PlanFit.standing_plan(Squad.new(code, GameDB.club_list(code), false, code).ground)] = true
	_check(usual.size() >= 3, "Clubs play different usual games (%s)" % str(usual.keys()))
	# Controlled Tempo now needs clean ball users: good lists get more from it,
	# poor ones only blunt a press part-way. It stays a situational protection
	# plan, never a club's usual game.
	var controlled_ok := true
	var lo := INF
	var hi := -INF
	for code in GameDB.active_clubs(2027):
		var g2: Array = Squad.new(code, GameDB.club_list(code), false, code).ground
		var f := PlanFit.fit(g2, "controlled")
		lo = minf(lo, f)
		hi = maxf(hi, f)
		controlled_ok = controlled_ok and not PlanFit.carriers(g2, "controlled").is_empty()
	_check(controlled_ok and hi > lo,
			"Controlled Tempo depends on ball users")


## A tag goes on anyone with a midfield position, first or second, wherever he
## lines up (director, 2026-10-14: a mid/forward like Rankine could not be
## tagged); a defender, forward or ruck with no midfield position is refused.
## The AI and the match moments keep the midfielders-only rule (taggable). A
## coach's tag persists across breaks: a man sent back up forward keeps it,
## with no "dropped" line; it ends only when he has gone from the match.
func _test_tag_targets() -> void:
	var away := Squad.new("CAR", GameDB.club_list("CAR"), false, "CAR")
	var sim := MatchSim.new(Squad.new("COL", GameDB.club_list("COL"), true, "COL"), away, 7)
	var mi := _slot(away, "MID")
	# Refused cases need men with no midfield position at all.
	var fi := _slot_without_mid(away, "FWD")
	var di := _slot_without_mid(away, "DEF")
	var ri := _slot_without_mid(away, "RUCK")
	_check(mi >= 0 and fi >= 0 and di >= 0 and ri >= 0, "The opposition fields every line")
	var mid_id := str(away.ground[mi]["id"])
	_check(_tag_on(sim, mid_id) == mid_id, "A midfielder can be tagged")
	for line in [["a forward", fi], ["a defender", di], ["a ruck", ri]]:
		var id := str(away.ground[int(line[1])]["id"])
		sim.tag_drops.clear()
		_check(_tag_on(sim, id) == "" and not sim.tag_target_ok(1, id),
				"A tag on %s is not accepted" % str(line[0]))
		_check(sim.tag_drops.size() == 1 and str(sim.tag_drops[0]["id"]) == id,
				"...and the dropped tag is on record for the break (%s)" % str(line[0]))

	# Midfield as a second position is enough, wherever he lines up today.
	var unicorn: Dictionary = (away.ground[fi] as Dictionary).duplicate(true)
	unicorn["role2"] = "MID"
	away.ground[fi] = Ratings._for_slot(unicorn, "FWD")
	_check(sim.tag_target_ok(1, str(unicorn["id"])) and _tag_on(sim, str(unicorn["id"])) == str(unicorn["id"]),
			"A forward with midfield as a second position is a target while he plays forward")
	_check(not MatchSim.taggable(away.ground[fi]),
			"...though the AI and the match moments still pick midfielders only")
	away.ground[fi] = Ratings._for_slot(unicorn, "MID")
	_check(sim.tag_target_ok(1, str(unicorn["id"])), "...but is while he plays in the midfield")
	var ruck: Dictionary = (away.ground[di] as Dictionary).duplicate(true)
	ruck["role"] = "RUCK"
	ruck["role2"] = ""
	away.ground[di] = Ratings._for_slot(ruck, "MID")
	_check(not sim.tag_target_ok(1, str(ruck["id"])), "A ruck in a midfield slot is not a target")
	ruck["role2"] = "MID"
	# A ruck by his own position (the copy came from a defender's slot).
	ruck["own_role"] = "RUCK"
	away.ground[di] = Ratings._for_slot(ruck, "MID")
	_check(not sim.tag_target_ok(1, str(ruck["id"])), "...nor when midfield is his second position: no one tags ruckmen (director, 2026-10-18)")

	# Resting a midfielder keeps his tag; bringing him back on up forward keeps
	# it too, with no "dropped" line: the coach's tag persists across breaks.
	var sim2 := MatchSim.new(Squad.new("COL", GameDB.club_list("COL"), true, "COL"),
			Squad.new("CAR", GameDB.club_list("CAR"), false, "CAR"), 7)
	var opp: Squad = sim2.squads[1]
	var gi := _slot(opp, "MID")
	var tagged := str(opp.ground[gi]["id"])
	_check(_tag_on(sim2, tagged) == tagged, "(setup) the tag is on a midfielder")
	sim2._swap(1, gi, 0)
	_check(str((sim2.tactics[0] as Dictionary).get("tag_id", "")) == tagged,
			"A midfielder rested to the bench keeps his tag: he is still a midfielder")
	var bi := -1
	for i in range(opp.bench.size()):
		if str(opp.bench[i]["id"]) == tagged:
			bi = i
	sim2._swap(1, _slot(opp, "FWD"), bi)
	_check(str((sim2.tactics[0] as Dictionary).get("tag_id", "")) == tagged and sim2.tag_drops.is_empty(),
			"Back on up forward, the tag stays and nothing is on record as dropped")
	var res := {"tag_drops": sim2.tag_drops}
	var lines: Array = MatchNotes.tag_drop_lines(res, 0, sim2.current_quarter)
	_check(lines.is_empty(), "The break has no dropped-tag line for a man who is still in the match (%s)" % str(lines))
	_check(MatchNotes.tag_drop_lines(res, 1, sim2.current_quarter).is_empty(), "...and none for the other side either")
	# A man gone off hurt ends the tag with no second line: the injury says it.
	var other := str(opp.ground[_slot(opp, "MID")]["id"])
	_tag_on(sim2, other)
	var before := sim2.tag_drops.size()
	sim2._drop_tag_on(other)
	_check(str((sim2.tactics[0] as Dictionary).get("tag_id", "")) == "" and sim2.tag_drops.size() == before,
			"A man gone off hurt ends his tag without a second line")


## A ground slot of `role` held by a man with no midfield position at all.
func _slot_without_mid(sq: Squad, role: String) -> int:
	for i in range(sq.ground.size()):
		if str(sq.ground[i]["role"]) == role and not Ratings.positions(sq.ground[i]).has("MID"):
			return i
	return -1


func _slot(sq: Squad, role: String) -> int:
	for i in range(sq.ground.size()):
		if str(sq.ground[i]["role"]) == role:
			return i
	return -1


## Ask for a tag on `id` and return the tag that is in force.
func _tag_on(sim: MatchSim, id: String) -> String:
	sim.set_tactics(0, {"gameplan": "balanced", "tag_id": id})
	return str((sim.tactics[0] as Dictionary).get("tag_id", ""))


## Selection surfaces the problem, never the answer: no hint names who to
## pick or who to tag.
func _test_no_prescriptions() -> void:
	var runner := _mid("R", 90, 88, 30, 20)
	_check(Roles.fit_note(runner, "MID") == "", "A natural wing in the centre square gets no advice")


func _test_corrections() -> void:
	for name in ["Maurice Rioli", "Cody Weightman"]:
		var found := {}
		for p in GameDB.players:
			if str(p.get("real_name", "")) == name:
				found = p
		_check(not found.is_empty() and str(found["role"]) == "FWD", "%s reads as a forward" % name)


## Key forward takes a tall, aerial focal point - never goals alone. Height
## is evidence, not a cut-off (~192 cm the rule of thumb); unclear cases read
## plain "Forward". Labels only: no rating changes.
func _test_forward_types() -> void:
	var fwd := func(h: float, marking: int, goals: int) -> Dictionary:
		var p := _mid("F", 50, 50, 40)
		p["role"] = "FWD"
		p["height_cm"] = h
		p["attr"]["contested_marking"] = marking
		p["attr"]["goalkicking"] = goals
		return p
	_check(PlayerProfile.forward_type(fwd.call(198.0, 95, 70)) == "Key forward", "A tall aerial target is a key forward")
	_check(PlayerProfile.forward_type(fwd.call(176.0, 10, 60)) == "Small forward", "A small forward below the pack is a small forward")
	_check(PlayerProfile.forward_type(fwd.call(186.0, 50, 60)) == "Forward", "A medium forward is a Forward")
	_check(PlayerProfile.forward_type(fwd.call(182.0, 80, 99)) != "Key forward",
			"A prolific medium forward who marks well is not a key forward")
	_check(PlayerProfile.forward_type(fwd.call(200.0, 5, 40)) == "Forward",
			"Height alone does not make a key forward")
	# 191 cm: the best mark in the league (one 2026 forward has 99, so 99 itself
	# sits just under the top) is key just under the rule of thumb.
	_check(PlayerProfile.forward_type(fwd.call(191.0, 99, 80)) == "Key forward"
			and PlayerProfile.forward_type(fwd.call(193.0, 20, 80)) != "Key forward",
			"192 cm is not a cut-off: a great mark just under it is key, a weak one over it is not")
	_check(PlayerProfile.forward_type(fwd.call(0.0, 95, 95)) == "Forward", "No height on record: plain Forward")
	# Jamie Elliott is 178 cm (his height once came from a 1991 namesake).
	# (Toby Greene is a Mid-Forward, so a midfielder first: _test_listed_second_positions.)
	var want := {"Charlie Cameron": "Forward", "Jamie Elliott": "Small forward",
			"Charlie Curnow": "Key forward", "Jeremy Cameron": "Key forward", "Harry McKay": "Key forward",
			"Maurice Rioli": "Small forward", "Cody Weightman": "Small forward",
			# Three games cannot make him a key defender or a rebounder.
			"Xavier Taylor": "Defender"}
	for p in GameDB.players:
		var n := str(p.get("real_name", ""))
		if want.has(n):
			_check(Roles.label(p) == str(want[n]), "%s reads %s (%s)" % [n, want[n], Roles.label(p)])


## AI sanity: every club still fields 18 with a full midfield and two wings.
func _test_every_club_fields_wings() -> void:
	var ok := true
	for code in GameDB.active_clubs(2026):
		var sq := Squad.new(code, GameDB.club_list(code), false, code)
		var wings := 0
		for p in sq.ground:
			if Roles.on_wing(p):
				wings += 1
		if sq.ground.size() != 18 or wings != 2:
			ok = false
			push_error("%s: %d on the ground, %d wings" % [code, sq.ground.size(), wings])
	_check(ok, "Every club fields 18 with two wings")


## Football identities for the cases the playtest exposed, and the rules
## behind them: a key defender has size, a wing seldom wins the stoppage.
func _test_identities() -> void:
	var by_name := {}
	for p in GameDB.players:
		by_name[str(p.get("real_name", ""))] = p
	var lab := func(n: String) -> String:
		return Roles.label(by_name[n]) if by_name.has(n) else "?"
	_check(lab.call("Bodhi Uwland") != "Key defender", "Bodhi Uwland (188 cm) is not a key defender (%s)" % lab.call("Bodhi Uwland"))
	for n in ["Harris Andrews", "Sam De Koning", "Jake Lever"]:
		_check(lab.call(n) == "Key defender", "%s is a key defender (%s)" % [n, lab.call(n)])
	_check(lab.call("Gryan Miers") == "Small forward", "Gryan Miers is a small forward (%s)" % lab.call("Gryan Miers"))
	# Ed Langdon, a General Defender on his attributes from 1 Dec 2026
	# (#2344), is a Wing by his AFL position from 12 Dec 2026 (director).
	for n in ["Harvey Langford", "Xavier Duursma", "Ed Langdon"]:
		_check(lab.call(n) == "Wing", "%s is a wing (%s)" % [n, lab.call(n)])
	for n in ["Clayton Oliver", "Patrick Cripps"]:
		_check(lab.call(n) == "Inside midfielder", "%s is an inside midfielder (%s)" % [n, lab.call(n)])
	var short_keys := []
	var keys := 0
	for p in GameDB.players:
		if PlayerProfile.player_type(p) == "Key defender":
			keys += 1
			if float(p.get("height_cm", 0.0)) < PlayerProfile.KEY_DEF_CM:
				short_keys.append(str(p.get("real_name", "")))
	_check(short_keys.is_empty() and keys >= 54,
			"Every key defender has key-position size, and every club has some (%d; %s)" % [keys, short_keys])
	var fwds := 0
	for p in GameDB.players:
		fwds += 1 if str(p["role"]) == "FWD" else 0
	_check(fwds >= 180, "Forwards are forwards first: enough for six a side and cover (%d)" % fwds)


## His line is his AFL position's, and his second line is where Champion Data
## rated him (director, 2026-11-25, question box: "Where CD rated him"): a line
## he played 5+ games in for a season of the three before the data season. A
## general forward CD never rated in the midfield keeps one line, however much
## of the ball he gets; a Mid-Forward is a midfielder who can play forward.
func _test_listed_second_positions() -> void:
	var by_name := {}
	for p in GameDB.players:
		by_name[str(p.get("real_name", ""))] = p
	var tag := func(n: String) -> String:
		return Ratings.role_tag(by_name[n]) if by_name.has(n) else "?"
	for n in ["Joe Richards", "Connor Macdonald", "Murphy Reid", "Gryan Miers"]:
		_check(tag.call(n) == "FWD", "%s is a forward, with no second line CD rated him in (%s)" % [n, tag.call(n)])
	for n in ["Beau McCreery", "Milan Murdock", "Jack Ginnivan", "Kade Chandler", "Max King",
			"Colby McKercher", "Todd Marshall", "Toby Greene"]:
		_check(tag.call(n).begins_with("FWD"), "%s is a forward (%s)" % [n, tag.call(n)])
	_check(tag.call("Chris Scerri") == "MID/FWD", "Chris Scerri (Mid/Fwd from his attributes, 1 Dec) is a midfielder who plays forward too (%s)" % tag.call("Chris Scerri"))
	for n in ["Zac Williams", "Liam Baker", "Jhye Clark", "Sam De Koning"]:
		_check(tag.call(n).begins_with("DEF"), "%s is a defender (%s)" % [n, tag.call(n)])
	# His line is his AFL position's (docs/RATING_REBUILD.md §2, Lines).
	var off_line := ""
	for p in GameDB.players:
		if str(p["role"]) != Rating.line_of(Rating.apos_of(p)):
			off_line += "%s (%s, %s) " % [p.get("real_name", ""), Rating.apos_of(p), p["role"]]
	_check(off_line == "", "Every player's line is his AFL position's: %s" % off_line)
	var ld := 0
	var misread := ""
	for p in GameDB.players:
		var listed := str(p.get("real_pos", ""))
		if listed == "FWD" or listed == "DEF":
			ld += 1
			# A Mid/Fwd (roles from attributes, #2344 1 Dec) plays both lines; a
			# Wing CD lists as a defender keeps the back line as his second
			# (director, 12 Dec 2026).
			var wing_back := Rating.apos_of(p) == "Wing" and Rating.second_lines(p).has(listed)
			if str(p["role"]) != listed and str(p["role"]) != "RUCK" and not Rating.natural_lines(Rating.apos_of(p)).has(listed) and not wing_back:
				misread += "%s (%s reads %s) " % [p.get("real_name", ""), listed, p["role"]]
	_check(ld >= 400, "The 2026 lists name their forwards and defenders (%d)" % ld)
	_check(misread == "", "Every listed forward and defender plays his listed line: %s" % misread)
	var fwd := 0
	var def := 0
	var bad := ""
	for p in GameDB.players:
		if Ratings.plays_role(p, "FWD"):
			fwd += 1
		if Ratings.plays_role(p, "DEF"):
			def += 1
		if str(p.get("role2", "")) == str(p.get("role", "")):
			bad = str(p.get("real_name", ""))
	_check(fwd >= 210 and def >= 230, "The draft has forward and defensive depth (%d FWD, %d DEF)" % [fwd, def])
	_check(bad == "", "A second position is never the first (%s)" % bad)

## Save contract (W7, row 91): a career keeps the positions it was saved with.
## Its OVRs are read from the saved attributes (Rating.gd), never stored.
func _test_old_save_keeps_positions() -> void:
	GameState.reset()
	GameState.start_season("NTH", GameDB.club_list("NTH"))
	var him: Dictionary = {}
	for p in GameState.my_list:
		if str(p.get("real_name", "")) == "Colby McKercher":
			him = p
	_check(not him.is_empty() and str(him["role"]) == "FWD", "Colby McKercher starts a new career as a forward")
	if him.is_empty():
		return
	var id := str(him["id"])
	# As a build before row 91 placed him (the career holds its own copy).
	him["role"] = "MID"
	him["role2"] = ""
	_check(GameState.save_career(), "The career saves")
	GameState.reset()
	_check(GameState.load_career(), "A career saved with him in the midfield loads")
	var back: Dictionary = {}
	for p in GameState.my_list:
		if str(p.get("id", "")) == id:
			back = p
	_check(not back.is_empty() and str(back["role"]) == "MID",
			"It keeps the position it was saved with (%s)" % back.get("role", "?"))
	GameState.reset()


## The Best 22 oval shows the wings the match plays (Roles.mark_wings, the
## line "WING" on the match-day copies), never the next two by rating.
func _oval_slots(ground: Array, bench: Array = []) -> Dictionary:
	var fv := FormationView.new()
	var out := {}
	for e in fv._assign(ground, bench):
		out[str((e["player"] as Dictionary)["id"])] = str((e["slot"] as Dictionary)["abbr"])
	fv.free()
	return out


func _test_formation_wings() -> void:
	# A strong ball-winner rated second-best of the five is inside, not on a
	# wing: before, the oval filled C, W, W, IM, IM in rating order.
	var boss := _mid("boss", 50, 70, 95)
	Ovr.to(boss, 92)
	var bull := _mid("bull", 50, 69, 90)       # Wardlaw-style: contested first
	Ovr.to(bull, 89)
	var run1 := _mid("run1", 80, 75, 40)
	Ovr.to(run1, 71)
	var run2 := _mid("run2", 78, 74, 42)
	Ovr.to(run2, 69)
	var mid5 := _mid("mid5", 55, 60, 70)
	Ovr.to(mid5, 78)
	var ruck := _mid("ruck", 30, 40, 60)
	ruck["role"] = "RUCK"
	var ground := [boss, bull, run1, run2, mid5, ruck]
	var slots := _oval_slots(ground)
	_check(slots["bull"] != "W", "A contested midfielder is not shown on a wing for his rating (%s)" % slots["bull"])
	_check(slots["run1"] == "W" and slots["run2"] == "W", "The runners the match would play on the wings are the Ws")
	var counts := {}
	for id in ["boss", "bull", "run1", "run2", "mid5"]:
		counts[slots[id]] = int(counts.get(slots[id], 0)) + 1
	_check(counts == {"C": 1, "W": 2, "IM": 2}, "Five midfielders fill C, W, W, IM, IM exactly (%s)" % str(counts))
	_check(slots["boss"] == "C", "The best centre-square player takes the centre")
	# Match-day marks win: whoever selection put on the wings is shown there.
	var copies := []
	for p in ground:
		copies.append(p.duplicate(true))
	for c in copies:
		if str(c["id"]) == "boss" or str(c["id"]) == "mid5":
			c["line"] = "WING"
	var named := _oval_slots(copies)
	_check(named["boss"] == "W" and named["mid5"] == "W" and named["run1"] != "W",
			"A named wing (line WING) is shown on the wing, whatever his fit")
	# Bench untouched.
	var bench := [_mid("b1", 60, 60, 60), _mid("b2", 60, 60, 60)]
	var with_bench := _oval_slots(ground, bench)
	_check(with_bench["b1"] == "INT" and with_bench["b2"] == "INT" and with_bench.size() == 8,
			"The bench stays on the interchange")
	# Every real club: the oval's wings are the match's wings.
	var agree := true
	var wardlaw_wing := false
	for code in GameDB.active_clubs(2026):
		var sel := Ratings.select_22(GameDB.club_list(code))
		var oval := _oval_slots(sel["ground"], sel["bench"])
		for p in sel["ground"]:
			if str(p["role"]) != "MID":
				continue
			if (oval[str(p["id"])] == "W") != Roles.on_wing(p):
				agree = false
			if str(p.get("last", "")) == "Wardlaw" and oval[str(p["id"])] == "W":
				wardlaw_wing = true
	_check(agree, "On every club's best 22 the oval's wings are the wings the match plays")
	_check(not wardlaw_wing, "Wardlaw is never shown on a wing")


## List profile (ARD-M6-006): six words, each where the side ranks in this
## league; they move with the list and with the league around it.
func _test_list_profile() -> void:
	var grounds := {}
	for code in GameDB.active_clubs(2027):
		grounds[str(code)] = Squad.new(code, GameDB.club_list(code), false, code).ground
	var n := grounds.size()
	var words := []
	for r in range(n):
		words.append(ListProfile.word(r, n))
	_check(n == 18 and words.count("Elite") == 3 and words.count("Weak") >= 4
			and words[0] == "Elite" and words[n - 1] == "Weak",
			"The words spread across the league (%s)" % str(words))
	# T8.Q2: Elite is the top three of eighteen. Rank 2 is Elite, rank 3 is
	# Strong. Measured on six drafted leagues (seeds 11-66): 3 Elite clubs per
	# strength in 35 of 36 (one aerial tie at third read 4: tied clubs share a
	# rank, so a tie at third reads Elite); at 0.17 it was 4.
	_check(ListProfile.word(2, 18) == "Elite" and ListProfile.word(3, 18) == "Strong",
			"Elite is the top three of eighteen, the fourth is Strong")
	var mine := "COL"
	var prof := ListProfile.profile(grounds, mine)
	var labels := prof.map(func(r): return str(r["label"]))
	_check(labels == ["Contest", "Control", "Running power", "Pressure", "Aerial power", "Finishing"],
			"Six strengths in plain words (%s)" % str(labels))
	_check(prof.all(func(r): return ["Elite", "Strong", "Average", "Weak"].has(str(r["word"]))),
			"Every strength is a word, not a score")
	# Every club reads somewhere: the words are not all one thing.
	var seen := {}
	for code in grounds:
		for r in ListProfile.profile(grounds, code):
			seen[str(r["word"])] = true
	_check(seen.size() == 4, "Across the league, every word is used (%s)" % str(seen.keys()))
	# The list changes: better ball-winners lift Contest to the top.
	var better: Array = _boosted(grounds[mine], ["contested_ball", "ruck"], 30)
	var g2 := grounds.duplicate()
	g2[mine] = better
	_check(_word(ListProfile.profile(g2, mine), "contest") == "Elite",
			"Better ball-winners make the Contest elite")
	# The league changes around the same list: its Aerial power drops as
	# everyone else's marks get better.
	var before := _rank(prof, "aerial")
	var g3 := {}
	for code in grounds:
		g3[code] = grounds[code] if code == mine else _boosted(grounds[code], ["contested_marking"], 12)
	var after := _rank(ListProfile.profile(g3, mine), "aerial")
	_check(after > before and _word(ListProfile.profile(g3, mine), "aerial") == "Weak",
			"The same list reads weaker in the air when the league marks better (%d to %d)" % [before, after])
	# Aerial power is not Control: better marks move one and not the other.
	var markers: Array = _boosted(grounds[mine], ["contested_marking"], 30)
	_check(is_equal_approx(ListProfile.score(markers, "control"), ListProfile.score(grounds[mine], "control"))
			and ListProfile.score(markers, "aerial") > ListProfile.score(grounds[mine], "aerial"),
			"Aerial power and Control are different things")
	# Finishing: the best five forwards' forward craft, goalkicking and contested marking.
	var fwds: Array = grounds[mine].filter(func(p): return str(p["role"]) == "FWD")
	var vals: Array = fwds.map(func(p):
		return 0.5 * float(p["attr"]["forward_craft"]) + 0.3 * float(p["attr"]["goalkicking"]) + 0.2 * float(p["attr"]["contested_marking"]))
	vals.sort()
	vals.reverse()
	var top: Array = vals.slice(0, 5)
	var want: float = top.reduce(func(a, b): return a + b, 0.0) / float(top.size())
	_check(is_equal_approx(ListProfile.score(grounds[mine], "finishing"), want),
			"Finishing is the best five forwards' forward craft, goalkicking and contested marking")
	_check(ListProfile.leaders(grounds[mine], "finishing").all(func(p): return str(p["role"]) == "FWD"),
			"Finishing is led by forwards")
	# Better kicks for goal lift it to the top; better defenders do not move it.
	var kickers: Array = _boosted(grounds[mine], ["forward_craft", "goalkicking"], 30)
	var g4 := grounds.duplicate()
	g4[mine] = kickers
	_check(_word(ListProfile.profile(g4, mine), "finishing") == "Elite",
			"Better goalkickers make the Finishing elite")
	var backs: Array = grounds[mine].map(func(p):
		var q: Dictionary = p.duplicate(true)
		if str(q["role"]) == "DEF":
			q["attr"]["contested_marking"] = float(q["attr"]["contested_marking"]) + 30
			q["attr"]["goalkicking"] = float(q["attr"]["goalkicking"]) + 30
		return q)
	_check(is_equal_approx(ListProfile.score(backs, "finishing"), ListProfile.score(grounds[mine], "finishing")),
			"Finishing is the forwards' alone: the backs do not move it")
	# Three strengths are the plans' own definitions, not a parallel system.
	_check(is_equal_approx(ListProfile.score(grounds[mine], "contest"), PlanFit.score(grounds[mine], "contest"))
			and is_equal_approx(ListProfile.score(grounds[mine], "pressure"), PlanFit.score(grounds[mine], "defensive"))
			and is_equal_approx(ListProfile.score(grounds[mine], "running"), PlanFit.score(grounds[mine], "attacking")),
			"Contest, Pressure and Running power are what the game plans lean on")


func _boosted(ground: Array, keys: Array, by: int) -> Array:
	var out := []
	for p in ground:
		var q: Dictionary = p.duplicate(true)
		for k in keys:
			(q["attr"] as Dictionary)[k] = mini(99, int((q["attr"] as Dictionary).get(k, 0)) + by)
		out.append(q)
	return out


func _word(prof: Array, dim: String) -> String:
	for r in prof:
		if str(r["dim"]) == dim:
			return str(r["word"])
	return ""


func _rank(prof: Array, dim: String) -> int:
	for r in prof:
		if str(r["dim"]) == dim:
			return int(r["rank"])
	return -1


func _real(name: String) -> Dictionary:
	for p in GameDB.players:
		if str(p.get("real_name", "")) == name:
			return p
	return {}


## Every card's top three (director, 2026-10-07): weak players get the same
## three as strong ones, best first, ties in a fixed order, never made up.
func _test_top_attributes() -> void:
	for name in ["Hayden Young", "Wil Dawson"]:
		var p := _real(name)
		_check(not p.is_empty(), "%s is in the 2026 pool" % name)
		if p.is_empty():
			continue
		var top := PlayerProfile.top_attributes(p)
		var best := -1
		for k in PlayerProfile.TOP_KEYS:
			best = maxi(best, int(p["attr"][k]))
		_check(top.size() == 3 and int(top[0]["value"]) == best
				and int(top[0]["value"]) >= int(top[1]["value"]) and int(top[1]["value"]) >= int(top[2]["value"]),
				"%s shows his top three rated attributes, best first (%s)" % [name, str(top)])
	var weakest := {}
	for p in GameDB.players:
		if (p.get("attr", {}) as Dictionary).is_empty():
			continue
		if weakest.is_empty() or int(Rating.ovr(p)) < int(Rating.ovr(weakest)):
			weakest = p
	_check(PlayerProfile.top_attributes(weakest).size() == 3,
			"The lowest-rated player in the league still gets three (OVR %d)" % int(Rating.ovr(weakest, 0)))
	var tied := _mid("T1", 50, 50, 50, 50)
	for k in tied["attr"]:
		tied["attr"][k] = 50
	var order := []
	for t in PlayerProfile.top_attributes(tied):
		order.append(str(t["key"]))
	_check(order == Attributes.KEYS.slice(0, 3), "Level ratings keep a fixed order (%s)" % str(order))
	tied["attr"]["discipline"] = 99
	tied["attr"]["durability"] = 99
	var sd := []
	for t in PlayerProfile.top_attributes(tied):
		sd.append(str(t["key"]))
	_check(sd == ["discipline", "durability", Attributes.KEYS[0]], "Discipline and Durability are ranked with the rest (%s)" % str(sd))
	_check(PlayerProfile.TOP_KEYS.size() == 18, "All 18 attributes are ranked")
	_check(PlayerProfile.top_attributes({"attr": {"contested_marking": 61, "speed": 70}}).size() == 2
			and PlayerProfile.top_attributes({}).is_empty(), "Missing ratings are never made up")


## Needs work against players of his position, in a sentence; all above
## average says so; in between says nothing.
func _test_needs_work_line() -> void:
	var core: Dictionary = Rating.shares({"role": "MID"})
	var low := _mid("N1", 50, 50, 50)
	var high := _mid("N2", 50, 50, 50)
	for k in core:
		high["attr"][k] = 99
	var key := ""
	for k in core:
		if float(core[k]) >= 0.2:
			key = k
	low["attr"] = (high["attr"] as Dictionary).duplicate()
	low["attr"][key] = 1
	var label := str(PlayerProfile.ATTR_LABELS[key])
	_check(PlayerProfile.needs_work_line(low) == "Needs work: %s is below average for his position." % label,
			"Needs work names the attribute against his position (%s)" % PlayerProfile.needs_work_line(low))
	_check(PlayerProfile.needs_work_line(high) == "Above average across the attributes assessed for his position.",
			"All above average says so (%s)" % PlayerProfile.needs_work_line(high))
	var mid := (high["attr"] as Dictionary).duplicate()
	mid[key] = int(PlayerProfile._values("MID", key)[int(PlayerProfile._values("MID", key).size() * 0.4)])
	var middling := {"role": "MID", "attr": mid}
	_check(PlayerProfile.percentile(middling, key) >= PlayerProfile.WEAK_SHARE
			and PlayerProfile.percentile(middling, key) < 0.5 and PlayerProfile.needs_work_line(middling) == "",
			"Just under average but not a weakness: no line, never a made-up one")

