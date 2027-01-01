extends RefCounted
const Ovr := preload("res://tests/ovr.gd")
## Intake-draft model regression suite: the shipped 2026 draft class, the
## projection maths, the reversed-ladder intake flow, and the season rollover
## (development, retirement, next year's class). Uses the shipped GDScript.
## Run through tests/run_intake_tests.gd.

var failures: Array[String] = []
var checks := 0

## Every season and draft here is seeded (C15): a clock seed makes a different
## league each run.
const SUITE_SEED := 2027
const BalanceGate := preload("res://tests/balance_gate.gd")


## The suite runs as 4 suites on CI, not one of 472 s (CI audit, 2 Dec 2026). Each part runs its
## functions in this order from the same seeded start (each part's first function starts its own career
## or sets its own seed). _test_tied_rookies_every_club stays last: generated classes draw names from a
## shared counter, and running it earlier moved _test_class_tiers' comparison.
const PARTS := [
	# 1: the draft class, the projection model, draft night and the spots sheet
	[
		"_test_draft_class_data", "_test_projection_model", "_test_intake_draft_flow", "_test_list_cap_skip",
		"_test_full_list_picks_said", "_test_room_for_every_pick", "_test_career_spots_match_draft",
		"_test_spots_sheet_before_offseason_opens", "_test_draft_room_gate", "_test_draft_room_counts_ties",
		"_test_draft_checks_the_cap",
		"_test_draft_rules",
	],
	# 2: a career rolled through its off-season
	[
		"_test_career_rollover",
	],
	# 3: class tiers, retirement talks, custom prospects and the panel's fit lines
	[
		"_test_class_tiers", "_test_retirement_talk", "_test_custom_prospect", "_test_panel_fit",
	],
	# 4: the real 2026 lists, the real opening picks and generated traits
	[
		"_test_real_lists_start", "_test_real_lists_after_draft", "_test_real_opening_picks",
		"_test_rebuild_walkouts_sign", "_test_gen_traits_rates", "_test_draftee_types",
		"_test_tied_rookies_every_club",
	],
]


func run(part := 1) -> void:
	failures.clear()
	checks = 0
	GameState.replay_seed = SUITE_SEED
	for test in PARTS[part - 1]:
		_t(test)
	GameState.replay_seed = 0
	var elsewhere := []
	for i in PARTS.size():
		if i != part - 1:
			elsewhere.append_array(PARTS[i])
	print(Ran.line("Intake" if part == 1 else "Intake part %d" % part, self, [], elsewhere))


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)

## Runs one test function; it must make at least one check (tests/functions_ran.gd).
const Ran := preload("res://tests/functions_ran.gd")
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


## Opening the off-season (retirements, delistings, trades and free agency for
## every club) is most of what a draft test costs. The tests that only need it
## open share one: the first opens it and saves the career to its own file,
## the rest load that save and set up what they test before the draft opens
## (ties, list sizes and the draft itself are all decided after the opening).
const OPEN_SAVE := "user://test_intake_open.save"
var _open_saved := false


## A new career at the first club (GameDB.CLUB_ORDER[0]), its first
## home-and-away done and the off-season open.
func _offseason_open() -> void:
	var keep: String = GameState.save_path
	GameState.save_path = OPEN_SAVE
	var loaded: bool = _open_saved and GameState.load_career()
	if not loaded:
		GameState.reset()
		var me := str(GameDB.CLUB_ORDER[0])
		GameState.start_season(me, GameDB.club_list(me))
		GameState.season.round_index = GameState.season.fixture.size()
		GameState.open_offseason()
		_open_saved = GameState.save_career()
	GameState.save_path = keep
	_check(GameState.season_year == 2027 and GameState.offseason_year == GameState.season_year
			and GameState.season.round_index == GameState.season.fixture.size(),
			"(setup) 2027's off-season is open at the end of the home-and-away (%s)" % ("loaded" if loaded else "opened"))


func _test_draft_class_data() -> void:
	var pool: Array = GameDB.draftees
	_check(pool.size() >= 50, "The shipped draft class carries at least 50 prospects")
	var ids := {}
	var aliases := {}
	for p in GameDB.players:
		aliases[str(p.get("generic_name", ""))] = true
	var ranks := {}
	var rucks := 0
	var ties_ok := true
	for p in pool:
		var id := str(p["id"])
		_check(not ids.has(id), "Prospect ids are unique (%s)" % id)
		ids[id] = true
		_check(not aliases.has(str(p["generic_name"])),
				"Prospect aliases do not collide with the season pool")
		aliases[str(p["generic_name"])] = true
		# A man the rankings missed is rated from his real pick
		# (GameDB._load_draftees), which may equal a ranked man's rank.
		var rank := int(p["draft_rank"])
		if not bool(p.get("unranked", false)):
			_check(not ranks.has(rank), "Draft ranks are unique (%d)" % rank)
			ranks[rank] = true
		_check(str(p["role"]) in ["RUCK", "MID", "DEF", "FWD"], "Role is one of the four")
		_check(bool(p.get("projected", false)), "Prospects are flagged as projections")
		# His attributes are his type's baseline moved to his pick's level, each
		# ± SPREAD of its range (RATING_REBUILD §4).
		var t := Prospects.type_named(str(p.get("type", "")))
		_check(not t.is_empty() and str(t["line"]) == str(p["role"]),
				"%s is one of his line's types (%s, %s)" % [id, str(p.get("type", "")), str(p["role"])])
		if not t.is_empty() and not p.has("attr_bias"):
			_check(_in_type_envelope(p, t), "%s's attributes sit around the %s baseline at his pick" % [id, str(t["name"])])
		_check(Ratings.value_of(p) >= Contracts.SENIOR_MIN_2027 and Ratings.value_of(p) <= Ratings.salary_value(99), "Salary value stays on the AFL scale")
		var a: Dictionary = p["attr"]
		var attrs_ok := a.size() == Prospects.ATTR_KEYS.size()
		for key in Prospects.ATTR_KEYS:
			var v := int(a.get(key, 0))
			if v < 1 or v > 99:
				attrs_ok = false
		_check(attrs_ok, "All %d attributes are present and in range for %s" % [Prospects.ATTR_KEYS.size(), id])
		if str(p["role"]) == "RUCK":
			rucks += 1
		var tie := str(p.get("tied_club", ""))
		if tie != "" and not GameDB.CLUB_ORDER.has(tie):
			ties_ok = false
	_check(rucks >= 3, "The class carries enough rucks for a league-wide intake")
	_check(ties_ok, "Every father-son/NGA tag names a real club code")
	var first: Dictionary = pool[0]
	for p in pool:
		if int(p["draft_rank"]) == 1:
			first = p
	var last: Dictionary = pool[0]
	for p in pool:
		if not bool(p.get("unranked", false)) and int(p["draft_rank"]) == ranks.size():
			last = p
	_check(int(Ovr.of(first)) >= int(Ovr.of(last)),
			"The consensus number one out-rates the last-ranked prospect")


## Prospects.attrs_for then project's class shift: his type's baseline moved
## to his pick's level (every attribute but Discipline), plus his class's
## shift, each attribute ± SPREAD of its range, rounded and within 1-99. Every
## attribute of `p` inside that envelope.
func _in_type_envelope(p: Dictionary, t: Dictionary) -> bool:
	var apos := Rating.apos_of(p)
	var base := Prospects.baseline(t)
	var w: Dictionary = Rating.WEIGHTS.get(apos, Rating.WEIGHTS["Midfielder"])
	var moved := 1.0 - float(w.get("discipline", 0)) / 100.0
	var lift := (Rating.unstretch(Prospects.pick_level(int(p.get("draft_rank", 0))), apos) - Rating.raw_of(base, apos)) / moved
	var shift := float(p.get("class_shift", 0.0))
	var a: Dictionary = p["attr"]
	for key in Prospects.ATTR_KEYS:
		var r: Array = (t["ranges"] as Dictionary).get(key, [50.0, 50.0])
		var half := Prospects.SPREAD * (float(r[1]) - float(r[0]))
		# Generation clamps the draw to 1-99 before the class shift lands.
		var mid := float(base[key]) + (lift if key != "discipline" else 0.0)
		var moved_by := shift if key != "discipline" else 0.0
		var v := float(a.get(key, -1))
		var lo := clampf(clampf(mid - half, 1.0, 99.0) + moved_by, 1.0, 99.0) - 0.5
		var hi := clampf(clampf(mid + half, 1.0, 99.0) + moved_by, 1.0, 99.0) + 0.5
		if v < lo or v > hi:
			return false
	return true


func _test_projection_model() -> void:
	# The 12 types (RATING_REBUILD §4), each with every attribute's p10-p90 range.
	var ts: Array = Prospects.types()
	var lines := {}
	var ranges_ok := ts.size() == 12
	for t in ts:
		lines[str(t["line"])] = int(lines.get(str(t["line"]), 0)) + 1
		var rs: Dictionary = t["ranges"]
		if rs.size() != Prospects.ATTR_KEYS.size() or int(t["n"]) <= 0:
			ranges_ok = false
		for k in rs:
			if float(rs[k][0]) > float(rs[k][1]):
				ranges_ok = false
	_check(ranges_ok and lines.size() == 4 and int(lines.get("RUCK", 0)) == 2,
			"Twelve types, each with all %d ranges, across the four lines (%s)" % [Prospects.ATTR_KEYS.size(), str(lines)])
	# His pick's level (director 2026-11-26): pick 1 at 61, the first round
	# 57 down to 53, later picks 51 down to 45, never rising with the pick;
	# on the 12 Dec scale 71.52, 68.64 down to 65.76, 64.32 down to 60.
	_check(is_equal_approx(Prospects.pick_level(1), 71.52) and is_equal_approx(Prospects.pick_level(10), 67.2)
			and is_equal_approx(Prospects.pick_level(19), 64.32) and is_equal_approx(Prospects.pick_level(60), 60.0),
			"Pick levels: 1 = 71.52, 10 = 67.2, 19 = 64.32, 60 = 60 (%.2f, %.2f, %.2f, %.2f)" % [
				Prospects.pick_level(1), Prospects.pick_level(10), Prospects.pick_level(19), Prospects.pick_level(60)])
	var falling := true
	for r in range(2, 90):
		if Prospects.pick_level(r) > Prospects.pick_level(r - 1):
			falling = false
	_check(falling and is_equal_approx(Prospects.pick_level(0), 60.0) and is_equal_approx(Prospects.pick_level(90), 60.0),
			"A later pick never sits higher; no rank and a rank past 60 read as a late pick")
	# A Wing at pick 10: every attribute around his baseline at that level,
	# each drawn on its own, and his OVR read from them lands near 67.2.
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var wing := Prospects.type_named("Wing")
	var probe := {"role": "MID", "role2": "", "draft_rank": 10}
	var inside := not wing.is_empty()
	var raws := 0.0
	var kick_up := 0
	var kick_up_hand_down := 0
	# The middle of each attribute's draw at pick 10: the mean of many draws.
	var mids := {"kicking": 0.0, "handballing": 0.0}
	var draws := []
	for i in 200:
		var a := Prospects.attrs_for(wing, 10, "Midfielder", rng)
		draws.append(a)
		mids["kicking"] += float(a["kicking"]) / 200.0
		mids["handballing"] += float(a["handballing"]) / 200.0
	for a in draws:
		probe["attr"] = a
		if not _in_type_envelope(probe, wing):
			inside = false
		raws += Rating.stretch(Rating.raw_of(a, "Midfielder"))
		if float(a["kicking"]) > float(mids["kicking"]):
			kick_up += 1
			if float(a["handballing"]) < float(mids["handballing"]):
				kick_up_hand_down += 1
	_check(inside, "200 Wings at pick 10 sit around their baseline at that level")
	_check(kick_up_hand_down > 20 and kick_up_hand_down < kick_up,
			"Each attribute is drawn on its own: a Wing's Kicking above its middle leaves his Handball either side (%d of %d)" % [kick_up_hand_down, kick_up])
	_check(absf(raws / 200.0 - 67.2) <= 0.72, "A Wing at pick 10 reads %.1f on average, his pick's 67.2" % (raws / 200.0))
	_check(Prospects.days_between("2000-01-01", "2001-01-01") == 366,
			"Date maths honours the leap year")
	_check(Prospects.days_between("2008-02-28", "2008-03-01") == 2,
			"Date maths handles Feb 29")
	# Projection is deterministic per id and never outruns its band.
	var row := pool_sample()
	var before := int(Ovr.of(row))
	var kept := str(row.get("type", ""))
	Prospects.project(row)
	_check(int(Ovr.of(row)) == before and str(row["type"]) == kept, "Re-projecting the same prospect is idempotent")
	# A type is kept while it is his line's (the Forge's style, a later season's type), redrawn when not.
	var fwd := pool_sample()
	fwd["role"] = "FWD"
	fwd["type"] = "Key forward"
	Prospects.project(fwd)
	var moved := pool_sample()
	moved["role"] = "DEF"
	moved["type"] = "Key forward"
	Prospects.project(moved)
	_check(str(fwd["type"]) == "Key forward" and str(Prospects.type_named(str(moved["type"])).get("line", "")) == "DEF",
			"A forward keeps his Key forward type; moved to defence he takes a defender's (%s)" % str(moved["type"]))


func pool_sample() -> Dictionary:
	# A standalone synthetic prospect so this test does not depend on the CSV.
	var p := {
		"id": "TEST_1", "first": "T", "last": "Est",
		"real_name": "T Est", "generic_name": "T Est", "name": "T Est",
		"club": "Test Eagles", "num": 1, "src": "U18",
		"role": "MID", "role2": "FWD", "height_cm": 183.0, "weight_kg": 0.0,
		"dob": "2008-04-01", "age": 18.6, "draft_year": 2026, "draft_rank": 3,
		"u18_gm": 12.0, "u18_di": 24.0, "u18_gl": 1.5, "u18_mk": 0.0,
		"u18_tk": 6.0, "u18_if50": 0.0, "u18_ho": 0.0,
	}
	for key in Ratings.STATS_ZERO_KEYS:
		p[key] = 0.0
	Prospects.project(p)
	return p


func _test_intake_draft_flow() -> void:
	var players := _tiny_pool(6)
	var draft := Draft.build_intake(players, ["A", "B", "C", "D"],
			["A", "B", "C", "D"], 777, {"A": 0, "B": 0, "C": 0, "D": 0}, {})
	_check(draft.intake_mode, "build_intake flags intake mode")
	_check(draft.target_size == 2, "Rounds are inferred from pool size (6 over 4 clubs)")
	_check(draft.pick_sequence.size() == 6, "Pick sequence truncates to the pool")
	_check(str(draft.draft_order[0]) == "A", "The reversed-ladder order is respected")
	var expected := ["A", "B", "C", "D", "A", "B"]
	for i in range(6):
		_check(str(draft.pick_sequence[i]) == expected[i],
				"Round two runs in the same order as round one, worst club first")
	_check(not draft.is_valid(), "An unfinished intake draft is not valid yet")
	_check(draft.budget > 100000, "The intake cap is a formality")
	draft.start_for_user("A")
	_check(draft.is_user_turn(), "Club A is on the clock first")
	var best = draft.board("", "", "", "overall", true)[0]
	_check(draft.pick(best), "The user signs the top prospect on their turn")
	_check(draft.has(str(best["id"])), "The user's selection is on their list")
	# AI fills B..D, then round two starts again with A.
	_check(draft.is_user_turn() and draft.current_club() == "A", "Round two starts with the same club again")
	_check(draft.pick(draft.board("", "", "", "overall", true)[0]), "The user signs again in round two")
	_check(draft.is_finished(), "The draft concludes when the pool runs dry")
	_check(draft.remaining_pool() == 0, "No prospect is left undrafted")
	_check(draft.pick_history.size() == 6, "Every pick is logged")
	for i in range(draft.pick_history.size()):
		_check(int(draft.pick_history[i]["pick"]) == i + 1, "Logged pick numbers are contiguous")
	var owner_ids := {}
	for p in draft.pool:
		if draft.has(str(p["id"])):
			owner_ids[str(p["id"])] = true
	_check(owner_ids.size() == 6, "Ownership is complete and unique")
	_check(draft.count_for("A") == 2 and draft.count_for("B") == 2 and draft.count_for("D") == 1,
			"The truncated last round goes to the clubs that pick first")


func _test_list_cap_skip() -> void:
	var players := _tiny_pool(4)
	var draft := Draft.build_intake(players, ["A", "B", "C", "D"],
			["A", "B", "C", "D"], 5, {"A": Ratings.LIST_SIZE, "B": 0, "C": 0, "D": 0}, {})
	draft.start_for_user("B")
	_check(draft.current_club() == "B", "A full club's turn is skipped, not stalled")
	var best = draft.board("", "", "", "overall", true)[0]
	_check(draft.pick(best), "The next non-capped club gets its turn")
	# The extra round comes back to B; the coach takes his second player.
	_check(draft.is_user_turn(), "The draft runs on to another round while prospects remain")
	_check(draft.pick(draft.board("", "", "", "overall", true)[0]), "B signs again")
	_check(draft.is_finished(), "The intake finishes even with a full club in the order")
	_check(draft.count_for("A") == 0, "The capped club signs nobody")
	_check(draft.count_for("B") + draft.count_for("C") + draft.count_for("D") == 4,
			"Every prospect is signed by a club with room")
	_check(draft.remaining_pool() == 0,
			"The prospect the full club passed on goes to a club with room: nobody is wasted")


## Director report, 2026-11-07: "I had 4 picks in the draft but it only let
## me use two. Maybe my list was full, but I had no idea". With two spots and
## three picks, the draft says before it starts which pick will pass, and
## records the pass when it happens.
func _test_full_list_picks_said() -> void:
	var full := Ratings.LIST_SIZE
	var d := _blank(["A", "B"], {"A": full - 2, "B": 0}, 6)
	_check(d.upcoming_picks("A", 0) == [1, 3, 5], "A holds picks 1, 3 and 5 (%s)" % str(d.upcoming_picks("A", 0)))
	_check(d.open_spots("A") == 2, "Two list spots are open before the draft (%d)" % d.open_spots("A"))
	var plan := d.spots_plan("A")
	_check(plan["usable"] == [1, 3] and plan["passing"] == [5],
			"Picks 1 and 3 have a spot; pick 5 will pass (%s)" % str(plan))
	d.start_for_user("A")
	for i in range(20):
		if d.is_finished():
			break
		_check(d.pick_for_me(), "The coach takes the pick on the clock")
	_check(d.is_finished(), "The draft finishes")
	_check(d.count_for("A") == 2, "A full list signs only two (%d)" % d.count_for("A"))
	_check(not d.user_passed.is_empty() and int(d.user_passed[0]["pick"]) == 5,
			"The pass is recorded at pick 5 (%s)" % str(d.user_passed))
	_check(d.user_passed_line().begins_with("Pick 5 passed: our list is full (%d)" % full)
			or d.user_passed_line().begins_with("Picks 5"),
			"The pass is said in words (%s)" % d.user_passed_line())
	_check(d.open_spots("A") == 0 and d.spots_plan("A")["usable"].is_empty(), "No spot is left after the draft")


## A list with room uses every pick and records no pass.
func _test_room_for_every_pick() -> void:
	var d := _blank(["A", "B"], {"A": 30, "B": 0}, 6)
	var plan := d.spots_plan("A")
	_check(plan["usable"] == [1, 3, 5] and (plan["passing"] as Array).is_empty(),
			"Every pick has a spot (%s)" % str(plan))
	d.start_for_user("A")
	for i in range(20):
		if d.is_finished():
			break
		_check(d.pick_for_me(), "The coach takes the pick on the clock")
	_check(d.count_for("A") == 3, "All three picks are used (%d)" % d.count_for("A"))
	_check(d.user_passed.is_empty() and d.user_passed_line() == "", "No pass is recorded")


## An older save can reach the draft button before its off-season opened
## (begin_intake_draft opens it, and this year's picks only count once it is
## open): the sheet still says which picks pass.
func _test_spots_sheet_before_offseason_opens() -> void:
	GameState.reset()
	var me := str(GameDB.CLUB_ORDER[0])
	GameState.start_season(me, GameDB.club_list(me))
	var season: Season = GameState.season
	season.round_index = season.fixture.size()
	var n := 0
	while RookieList.senior_count(GameState.my_list) < RookieList.SENIOR_SPOTS and n < 60:
		var copy: Dictionary = (GameState.my_list[n % GameState.my_list.size()] as Dictionary).duplicate(true)
		copy["id"] = "pad_old_%d" % n
		copy["rookie_list"] = ""
		copy["contract_years"] = 3
		GameState.my_list.append(copy)
		n += 1
	for p in GameState.my_list:
		p["contract_years"] = 3   # nobody out of contract: the list is settled
		p["age"] = minf(float(p["age"]), 26.0)   # and nobody old enough to retire
	_check(not GameState.offseason_open(), "The off-season has not opened (an older save)")
	_check(DraftSpotsSheet.needed(), "The sheet shows for a full list before the off-season opens")
	_check(not (GameState.draft_list_spots()["passing"] as Array).is_empty(),
			"Every pick of a full list is named as passing (%s)" % str(GameState.draft_list_spots()))


## Must make room (director, 2026-11-12): a club takes at least three players,
## or every pick it holds when fewer. Short of that, the gate says how many to
## delist (one/two/three, singular or plural as it reads), and delisting one
## or trading a pick away brings the count down until the gate is gone.
func _test_draft_room_gate() -> void:
	_offseason_open()
	var me: String = GameState.my_club
	# No tied (father-son, academy) draftees: they would hold spots of their own.
	for p in GameState.draftee_pool:
		if str(p.get("tied_club", "")) == me:
			p["tied_club"] = ""
	for p in GameState.my_list:
		p["contract_years"] = 3
	var n := 0
	while int(GameState.draft_list_spots()["held"]) < RookieList.SENIOR_SPOTS and n < 60:
		var copy: Dictionary = (GameState.my_list[n % GameState.my_list.size()] as Dictionary).duplicate(true)
		copy["id"] = "pad_gate_%d" % n
		copy["rookie_list"] = ""
		GameState.my_list.append(copy)
		n += 1
	var s := GameState.draft_list_spots()
	var held: int = (s["picks"] as Array).size()
	_check(held >= 3 and int(s["held"]) == int(s["cap"]), "A full list with three picks or more (%s)" % str(s))
	var words := ["no", "one", "two", "three"]
	var want := mini(3, held)
	for k in range(want, 0, -1):
		_check(GameState.draft_room_short() == k, "Short by %d (%d)" % [k, GameState.draft_room_short()])
		_check(GameState.draft_room_line() == "Clubs must take at least three players. Delist %s to make room, or trade the picks." % words[k],
				"The gate's line: %s" % GameState.draft_room_line())
		_check(DraftSpotsSheet.needed(), "The draft button opens the gate while short (%d)" % k)
		# A real list can be full already (no pads), so any senior player will do.
		var why := "nobody to delist"
		for p in GameState.my_list.duplicate():
			if not RookieList.is_rookie(p) and not GameState.retiring_now(p):
				var r := GameState.release_player(str(p["id"]))
				why = "" if bool(r["ok"]) else str(r["reason"])
				break
		_check(why == "", "A padded player is delisted (%s; open %s)" % [why, str(GameState.offseason_open())])
	_check(GameState.draft_room_short() == 0 and GameState.draft_room_line() == "", "The rule is met")
	# Trading picks away: a club holding fewer than three needs a spot for each.
	var mine: Array = GameState.club_picks(me).filter(func(pk): return int(pk["year"]) == GameState.season_year)
	var other := str(GameDB.CLUB_ORDER[1]) if str(GameDB.CLUB_ORDER[1]) != me else str(GameDB.CLUB_ORDER[0])
	for pk in mine.slice(1):
		GameState.pick_owner["%d:%d:%s" % [int(pk["year"]), int(pk["round"]), str(pk.get("origin", me))]] = other
	# A fourth-round pick can't be traded, so a class deep enough to run one leaves it.
	var deep: Array = GameState.draft_list_spots()["picks"]
	_check(deep.size() == 2, "The fourth-round pick can't be traded away and still counts (%s)" % str(deep))
	_three_round_class()
	var left: Array = GameState.draft_list_spots()["picks"]
	_check(left.size() == 1, "Trading away all but one pick leaves one (%s)" % str(left))
	_check(GameState.draft_room_short() == 0, "One pick and three open spots: the rule is met")


## Cuts this year's class to 50, so its draft runs three rounds: every pick can be traded.
func _three_round_class() -> void:
	var kept := 0
	var pool := []
	for p in GameState.draftee_pool:
		if int(p.get("draft_year", 0)) == GameState.season_year:
			kept += 1
			if kept > 50:
				continue
		pool.append(p)
	GameState.draftee_pool = pool


## Row 221 (director's playtest 2026-12-04, Forge club "the Sharks"): a list
## with no rookies, two tied (academy or father-son) prospects joining it before
## the draft and two picks. The gate counts the ties as holding spots, so it asks
## for one delisting; the delisting must be allowed, because the list it leaves
## (ties and picks in) is still at the minimum. Then the draft may start.
func _test_draft_room_counts_ties() -> void:
	_offseason_open()
	var me: String = GameState.my_club
	var cap := RookieList.senior_spots()
	var ties := 0
	for p in GameState.draftee_pool:
		if str(p.get("tied_club", "")) == me:
			p["tied_club"] = ""
	for p in GameState.draftee_pool:
		if ties < 2 and str(p.get("tied_club", "")) == "" and int(p.get("draft_year", 0)) == GameState.season_year \
				and not GameState.drafted_draftees.has(str(p["id"])):
			p["tied_club"] = me
			ties += 1
	_three_round_class()
	# The Sharks' list had no rookies. One list: the season holds the same array.
	GameState.my_list = GameState.my_list.filter(func(q): return not RookieList.is_rookie(q) and not GameState.retiring_now(q))
	GameState.season.lists[me] = GameState.my_list
	for p in GameState.my_list:
		p["contract_years"] = 3
	var n := 0
	while RookieList.senior_count(GameState.my_list) < cap - 3 and n < 60:
		var copy: Dictionary = (GameState.my_list[n % GameState.my_list.size()] as Dictionary).duplicate(true)
		copy["id"] = "pad_tie_%d" % n
		GameState.my_list.append(copy)
		n += 1
	while RookieList.senior_count(GameState.my_list) > cap - 3:
		GameState.my_list.pop_back()
	var other := str(GameDB.CLUB_ORDER[1]) if str(GameDB.CLUB_ORDER[1]) != me else str(GameDB.CLUB_ORDER[0])
	var mine: Array = GameState.club_picks(me).filter(func(pk): return int(pk["year"]) == GameState.season_year)
	for pk in mine.slice(2):
		GameState.pick_owner["%d:%d:%s" % [int(pk["year"]), int(pk["round"]), str(pk.get("origin", me))]] = other
	var s := GameState.draft_list_spots()
	_check(ties == 2 and int(s["ties"]) == 2 and (s["picks"] as Array).size() == 2 and int(s["held"]) == cap - 1,
			"(setup) two ties, two picks, the list one short of full when the draft opens (%s)" % str(s))
	_check(GameState.draft_room_short() == 1, "The gate asks for one delisting (%d)" % GameState.draft_room_short())
	_check(GameState.draft_room_line().contains("two picks"), "The line names the two picks held: %s" % GameState.draft_room_line())
	var why := "nobody to delist"
	for p in GameState.my_list.duplicate():
		var r := GameState.release_player(str(p["id"]))
		why = "" if bool(r["ok"]) else str(r["reason"])
		break
	_check(why == "", "The delisting the gate asks for is allowed (%s)" % why)
	_check(GameState.draft_room_short() == 0 and GameState.draft_room_line() == "",
			"The gate is met and the draft may start (%s)" % str(GameState.draft_list_spots()))


## In a career, the count the brief and the pre-draft sheet show matches the
## picks the coach actually gets to use, and a pass reaches the news.
func _test_career_spots_match_draft() -> void:
	_offseason_open()
	var me: String = GameState.my_club
	# Fill the senior list to two short of the cap with re-signed players.
	var cap := RookieList.SENIOR_SPOTS
	var n := 0
	while RookieList.senior_count(GameState.my_list) < cap - 2 and n < 40:
		var src: Dictionary = GameState.my_list[n % GameState.my_list.size()]
		var copy := src.duplicate(true)
		copy["id"] = "pad_%d" % n
		copy["rookie_list"] = ""
		GameState.my_list.append(copy)
		n += 1
	for p in GameState.my_list:
		p["contract_years"] = 3
		p.erase("retiring")   # retirements were announced as the off-season opened
	# He has worked his list, so the club makes no trades of its own before the draft.
	GameState.my_list[0]["resigned"] = true
	_check(not GameState.coach_left_list_alone(), "The list is the coach's own work")
	var s := GameState.draft_list_spots()
	var picks: Array = s["picks"]
	_check(picks.size() >= 3, "The coach holds at least three picks (%s)" % str(picks))
	# Retirees hold no place next season, as the draft counts them.
	var going := GameState.my_list.filter(func(q): return GameState.retiring_now(q))
	_check(int(s["open"]) == cap - RookieList.senior_count(GameState.my_list) + RookieList.draft_size(going),
			"Open spots are the senior cap less the senior list that stays (%s)" % str(s))
	var line := GameState.draft_spots_line()
	_check(line.contains("will pass"), "The brief names the picks that will pass (%s)" % line)
	_check(DraftSpotsSheet.needed(), "The pre-draft sheet is shown when picks will pass")
	var usable: int = (s["usable"] as Array).size()
	_check(GameState.begin_intake_draft(), "The draft opens")
	var draft: Draft = GameState.draft
	for i in range(400):
		if draft.is_finished():
			break
		if draft.is_user_turn():
			draft.pick_for_me()
		else:
			draft.auto_until_user_turn()
	_check(draft.count_for(me) == usable,
			"The coach signs as many as the count said (%d of %d)" % [draft.count_for(me), usable])
	# The brief counts a round from the size of the class; the night plans its
	# rounds from the room the lists are left with, so it can run one fewer. A
	# held pick in a round that never runs has nothing to pass.
	var on_the_night := 0
	for code in draft.pick_sequence:
		on_the_night += 1 if str(code) == me else 0
	_check(draft.user_passed.size() == on_the_night - usable,
			"Every pick without a spot is recorded as passed (%d on the night, %s)" % [on_the_night, str(draft.user_passed)])
	var said := draft.user_passed_line()
	_check(said != "", "The pass is said in words")
	GameState.finish_intake_draft()
	var found := false
	for item in GameState.news:
		found = found or str(item.get("text", item.get("body", ""))).contains(said) or str(item).contains(said)
	_check(found, "The pass reaches the news (%s)" % said)


func _blank(code_list: Array, sizes: Dictionary, n: int, counts: Dictionary = {}) -> Draft:
	return Draft.build_intake(_tiny_pool(n), code_list, code_list, 5, sizes, counts)


func _test_draft_rules() -> void:
	# Same order every round, worst club first.
	var d := _blank(["A", "B", "C", "D"], {"A": 0, "B": 0, "C": 0, "D": 0}, 8)
	var seq := ""
	for c in d.pick_sequence:
		seq += str(c)
	_check(seq == "ABCDABCD", "National Draft order repeats every round (%s)" % seq)
	_check(d.upcoming_picks("A", 0) == [1, 5], "Upcoming picks follow the same order every round")
	# The draft runs until lists are full: full clubs pass, the rest keep picking.
	var full := Ratings.LIST_SIZE
	var e := _blank(["A", "B", "C", "D"], {"A": full, "B": full, "C": 0, "D": 0}, 10)
	e.start_for_user("")
	_check(e.is_finished() and e.remaining_pool() == 0, "Clubs with room take every prospect the full clubs pass on")
	_check(e.count_for("A") == 0 and e.count_for("B") == 0 and e.count_for("C") + e.count_for("D") == 10,
			"Full clubs sign nobody; the others sign all ten (C %d, D %d)" % [e.count_for("C"), e.count_for("D")])
	var last_no := 0
	var rising := true
	for entry in e.pick_history:
		rising = rising and int(entry["pick"]) > last_no
		last_no = int(entry["pick"])
	_check(e.pick_history.size() == 10 and rising and last_no <= e.pick_sequence.size(), "Extra rounds keep the pick numbers in order")
	# A list stops at the limit even when the class is larger.
	var f := _blank(["A", "B"], {"A": full - 2, "B": full - 1}, 12)
	f.start_for_user("")
	_check(f.count_for("A") == 2 and f.count_for("B") == 1 and f.remaining_pool() == 9,
			"No list goes over %d (A %d, B %d, left %d)" % [full, f.count_for("A"), f.count_for("B"), f.remaining_pool()])
	# Passing.
	var g := _blank(["A", "B", "C"], {"A": 40, "B": 36, "C": 36}, 9)
	g.start_for_user("A")
	_check(g.pass_block_reason() == "", "A coach with a full-sized list may pass")
	_check(g.user_pass(), "The coach passes")
	_check(g.is_finished() and g.count_for("A") == 0 and g.remaining_pool() == 0,
			"A passed coach is skipped for the rest of the draft; the others take the class")
	var low := _blank(["A", "B"], {"A": Contracts.min_list() - 2, "B": 40}, 4)
	low.start_for_user("A")
	_check(low.pass_block_reason().contains("needs at least %d" % Contracts.min_list()), "Passing under the minimum list says why: %s" % low.pass_block_reason())
	_check(not low.user_pass() and low.is_user_turn(), "Passing is refused under the minimum list")
	# Pick for me: one pick, the assistant's choice.
	var h := _blank(["A", "B", "C"], {"A": 40, "B": 40, "C": 40}, 9)
	h.start_for_user("A")
	var expect := str(h._best_ai_pick("A")["id"])
	_check(h.pick_for_me(), "Pick for me signs a player")
	_check(h.count_for("A") == 1 and str(h.list()[0]["id"]) == expect, "Pick for me takes the assistant's best available, once")
	_check(h.is_user_turn(), "After one pick it is your turn again in round two")
	# Rucks: AI stops at two, a third late or as a project, never a fourth.
	var r := _blank(["A", "B"], {"A": 40, "B": 40}, 6, {"A": {"RUCK": 2, "MID": 10, "DEF": 14, "FWD": 14}, "B": {"RUCK": 3, "MID": 10, "DEF": 14, "FWD": 13}})
	var raw := Ovr.to({"potential": 78}, 71)
	_check(is_equal_approx(r._intake_ruck_need("A", raw), Draft.INTAKE_RUCK_THIRD), "A third ruck early is marked down")
	_check(is_equal_approx(r._intake_ruck_need("A", Ovr.to({"potential": 89}, 71)), Draft.INTAKE_COVERED), "A third ruck who is a clear project is not")
	_check(r._intake_ruck_need("B", raw) == 0.0, "A fourth ruck is never wanted")
	# One ruck on every list, at the National Draft too (director, 2026-11-26):
	# a club with no ruck and one place left must take a ruck, yours included,
	# and is told why.
	var no_ruck := {"RUCK": 0, "MID": 15, "DEF": 14, "FWD": 14}
	var one_ruck := {"RUCK": 1, "MID": 14, "DEF": 14, "FWD": 14}
	var k := _blank(["A", "B"], {"A": full - 1, "B": full - 1}, 6, {"A": no_ruck, "B": one_ruck})
	k.start_for_user("A")
	var by_id := {}
	for p in k.pool:
		by_id[str(p["id"])] = p
	_check(by_id.size() == 6 and str(by_id["tiny_0"]["role"]) == "MID" and str(by_id["tiny_2"]["role"]) == "RUCK", "The test class has its midfielder and ruck")
	_check(k._forced_role("A") == "RUCK" and k._forced_role("B") == "", "No ruck and one place left forces a ruck; one ruck forces nothing")
	_check(not k.can_pick_player(by_id["tiny_0"])
			and k.pick_block_reason(by_id["tiny_0"]) == "Our last place must go to a ruck: every list needs one.",
			"Your midfielder pick is refused with the reason (%s)" % k.pick_block_reason(by_id["tiny_0"]))
	_check(k.can_pick_player(by_id["tiny_2"]), "Your ruck pick is allowed")
	var m := _blank(["B", "A"], {"B": full - 1, "A": full}, 6, {"B": no_ruck, "A": one_ruck})
	m.start_for_user("")
	var b_list: Array = m.club_lists.get("B", [])
	_check(m.is_finished() and b_list.size() == 1 and str(b_list[0]["role"]) == "RUCK",
			"A rival with no ruck and one place left passes the best player for a ruck (%s)" % [b_list])
	var two := _blank(["A", "B"], {"A": full - 2, "B": full}, 6, {"A": {"RUCK": 0, "MID": 14, "DEF": 14, "FWD": 14}, "B": one_ruck})
	_check(two._forced_role("A") == "", "No ruck with two places left forces nothing yet")
	var q := _blank(["A", "B"], {"A": full - 1, "B": full}, 2, {"A": no_ruck, "B": one_ruck})
	_check(q._forced_role("A") == "", "A class with no ruck left in it forces nothing")
	# Save and load in the middle; an old save without the new fields.
	var s1 := _blank(["A", "B", "C", "D"], {"A": 38, "B": full, "C": 36, "D": 40}, 14)
	s1.start_for_user("A")
	s1.pick(s1.board("", "", "", "overall", true)[0])
	var saved := CareerSave.object_vars(s1)
	var live_sig := _finish_sig(s1)
	var s2 := Draft.new([], [], 0)
	CareerSave.apply_vars(s2, saved)
	_check(_finish_sig(s2) == live_sig, "A draft saved mid-way finishes identically after loading")
	var old_vars := saved.duplicate()
	old_vars.erase("passed_clubs")
	var s4 := Draft.new([], [], 0)
	CareerSave.apply_vars(s4, old_vars)
	_check(_finish_sig(s4) == live_sig, "A save from before the draft rules loads and finishes the same way")
	# Win-now clubs value an older star for the seasons he plays.
	var gawn: Dictionary = GameDB.player_by_id("MEL_11")
	var heeney: Dictionary = GameDB.player_by_id("SYD_5")
	if not gawn.is_empty():
		var dd := Draft.new([gawn, heeney], ["A", "B"], 1)
		_check(dd.horizon_worth(gawn, "now") > float(Ovr.of(gawn)) - 2.88,
				"A win-now club values a 35-year-old star near his rating (%.1f, OVR %d)" % [dd.horizon_worth(gawn, "now"), int(Ovr.of(gawn))])
		# Gawn carries Fine Wine (the director's list), so the discount is
		# measured on the same rating without it; the trait must lift it.
		var plain := gawn.duplicate(true)
		plain.erase("fine_wine")
		plain["real_name"] = "Not On The List"
		var dp := Draft.new([plain, heeney], ["A", "B"], 1)
		_check(dp.horizon_worth(plain, "build") < float(Ovr.of(plain)) - 3.6,
				"A building club still discounts a 35-year-old star without Fine Wine (%.1f, OVR %d)" % [dp.horizon_worth(plain, "build"), int(Ovr.of(plain))])
		if Traits.fine_wine(gawn):
			_check(dd.horizon_worth(gawn, "build") > dp.horizon_worth(plain, "build"), "Fine Wine lifts what a building club sees in him (%.1f against %.1f)" % [dd.horizon_worth(gawn, "build"), dp.horizon_worth(plain, "build")])
		# A win-now club counts only the seasons he plays: his outlook's seasons,
		# each weighted by the chance he plays it, nothing after.
		var seasons := Potential.outlook(heeney, Draft.HORIZON_YEARS)
		var weights: Array = Draft.HORIZON_WEIGHTS["now"]
		var played := 0.0
		var above := 0.0
		for t in range(Draft.HORIZON_YEARS):
			played += float(weights[t]) * float(seasons[t][1])
			above += float(weights[t]) * float(seasons[t][1]) * (float(seasons[t][0]) - Draft.HORIZON_REPLACEMENT)
		var want := Draft.HORIZON_REPLACEMENT + above / maxf(0.001, played)
		_check(absf(dd.horizon_worth(heeney, "now") - want) < 0.01,
				"A 30-year-old's win-now worth counts only the seasons he plays (%.1f, his outlook %.1f)" % [dd.horizon_worth(heeney, "now"), want])


func _finish_sig(d: Draft) -> String:
	var guard := 0
	while not d.is_finished() and guard < 200:
		guard += 1
		if d.is_user_turn():
			d.pick_for_me()
		else:
			d.auto_until_user_turn()
	var parts := []
	for e in d.pick_history:
		parts.append("%d:%s:%s" % [int(e["pick"]), str(e["club"]), str(e["player_id"])])
	return ",".join(parts)


func _tiny_pool(n: int) -> Array:
	var out := []
	for i in range(n):
		out.append(Ovr.to({
			"id": "tiny_%d" % i,
			"name": "Tiny %d" % i, "generic_name": "Tiny %d" % i,
			"real_name": "Tiny %d" % i,
			"club": "ORIGINAL", "num": i,
			"role": ["MID", "DEF", "RUCK", "FWD", "MID", "DEF"][i % 6],
			"role2": "",
			"value": 2,
			"gl": i, "di": 100 - i, "gm": 0.0,
		}, 78 - i))
	return out


## Row 86's rule holds for every club and through a save: a father-son or NGA
## rookie, taken at the draft by his club or by a rival whose bid was not
## matched (row 214 part C), gets what one at yours gets; a reload with the
## draft still open neither loses him nor ticks him twice; a Tasmania academy
## rookie (Tasmania's first call, no bid), on a list the rollover does not
## tick, starts his first season with two too; and points owed from matching a
## bid survive the reload.
func _test_tied_rookies_every_club() -> void:
	_offseason_open()
	var me: String = GameState.my_club
	var active := [me]
	for code in GameDB.CLUB_ORDER:
		if GameDB.enter_year(code) <= GameState.season_year and str(code) != me:
			active.append(code)
	var pool: Array = GameState.draftee_pool
	var planted := [
		{"id": str(pool[0]["id"]), "club": me, "kind": "FS"},
		{"id": str(pool[1]["id"]), "club": str(active[1]), "kind": "FS"},
		{"id": str(pool[2]["id"]), "club": str(active[2]), "kind": "NGA"},
	]
	for i in planted.size():
		pool[i]["tied_club"] = planted[i]["club"]
		pool[i]["tied_type"] = planted[i]["kind"]
	# A Tasmanian in the year before the club's debut goes to its academy.
	pool[3]["state"] = "TAS"
	pool[3].erase("tied_club")
	planted.append({"id": str(pool[3]["id"]), "club": "TAS", "kind": "NGA", "first_call": true})
	_check(GameDB.enter_year("TAS") == GameState.season_year + 1,
			"The Tasmanian's draft is the year before the club's debut")
	_check(GameState.begin_intake_draft(), "The draft opens with ties at your club, at rivals and at Tasmania")
	# Real Tasmania pre-selects its home-state kids before its first four
	# drafts (2027-2030): no club bids on him.
	var tas_kid := str(pool[3]["id"])
	_check(not GameState.draft.picked.has(tas_kid) and not GameState.draft.bid_ties.has(tas_kid)
			and GameState.drafted_draftees.has(tas_kid) and GameState.bid_tie(pool[1]),
			"Tasmania's academy kid is its own before the draft; a rival's father-son is open to bids")
	# Save and reload with the draft open: the ties are in the open draft, some bid on.
	_check(GameState.save_career() and GameState.load_career() and GameState.draft != null,
			"A career saved with the draft open reloads with it still open")
	var draft: Draft = GameState.draft
	while not draft.is_finished():
		var candidate := draft._best_ai_pick(draft.current_club())
		if candidate.is_empty() or not draft._draft_pick(draft.current_club(), candidate):
			draft._skip_current_pick()
	_check(GameState.finish_intake_draft(), "The rollover commits after the reload")
	_check(GameState.season_year == 2028, "The career advances a year")
	# Points a club fell short matching a bid come off its first pick next
	# year: they are kept in the save until that draft.
	GameState.bid_owed = {str(active[1]): 65}
	for reloaded in [false, true]:
		if reloaded:
			_check(GameState.save_career() and GameState.load_career(), "The new season saves and reloads")
			_check(GameState.bid_owed == {str(active[1]): 65}, "The points owed from a bid survive the reload (%s)" % str(GameState.bid_owed))
		for want in planted:
			var found := []
			for code in GameState.league_lists:
				for q in GameState.league_lists[code]:
					if str(q["id"]) == str(want["id"]):
						found.append([str(code), int(q.get("contract_years", 0)), str(q.get("drafted_type", ""))])
			# In the open draft (row 214 part C): his club's, or the bidder's
			# when his club did not match.
			var at := [str(want["club"])]
			var kind := str(want["kind"]) if bool(want.get("first_call", false)) else "national"
			for b in draft.bids:
				if str(b["id"]) == str(want["id"]) and str(b["why"]) != "matched":
					at.append(str(b["bidder"]))
			_check(found.size() == 1 and at.has(str(found[0][0])) and int(found[0][1]) == Contracts.ROOKIE_YEARS
					and str(found[0][2]) == kind,
					"%s rookie tied to %s is on one list (%s) and starts 2028 with two seasons (%s, reloaded: %s)" % [
						want["kind"], want["club"], ", ".join(at), str(found), str(reloaded)])


func _test_career_rollover() -> void:
	GameState.reset()
	_check(GameState.season_year == 2027, "A new career starts in 2027")
	# The coach's club needs room on its senior list (RookieList.SENIOR_SPOTS)
	# to take a national draftee: the club with the most room is his.
	var me := ""
	for code in GameDB.CLUB_ORDER:
		if GameDB.enter_year(code) > GameState.season_year:
			continue
		if me == "" or RookieList.draft_size(GameDB.club_list(code)) < RookieList.draft_size(GameDB.club_list(me)):
			me = code
	GameState.start_season(me, GameDB.club_list(me))
	_check(RookieList.senior_spot_free(GameState.my_list), "%s has room on its senior list" % me)
	# An established player in his prime and still under contract next year,
	# so neither the off-season market nor retirement can move him.
	var vet_id := ""
	var vet_start := 0.0
	var vet_ovr := -1
	for p in GameState.my_list:
		var age := float(p.get("age", 0.0))
		if int(p.get("contract_years", 1)) >= 2 and age >= 26.0 and age <= 30.0 \
				and int(Ovr.of(p)) > vet_ovr:
			vet_id = str(p["id"])
			vet_start = age
			vet_ovr = int(Ovr.of(p))
	var season: Season = GameState.season
	season.round_index = season.fixture.size()  # Fast-forward: the H&A is done.
	# Plant a father-son and an academy (NGA) tie to us. From 2015 both go into
	# the open draft, where any club may bid and we may match with draft points
	# (row 214 part C, Bible rule 34).
	# Two of the class's lowest-ranked, so no rival calls them before our pick.
	var low: Array = GameState.draftee_pool.filter(func(q): return int(q.get("draft_year", 0)) == 2027 and str(q.get("tied_club", "")) == "")
	low.sort_custom(func(a, b): return int(a.get("draft_rank", 0)) > int(b.get("draft_rank", 0)))
	var tied: Dictionary = low[0]
	tied["tied_club"] = me
	tied["tied_type"] = "FS"
	# The academy tie, so both kinds are checked at the rollover below (row 86).
	var academy: Dictionary = low[1]
	academy["tied_club"] = me
	academy["tied_type"] = "NGA"
	_check(int(tied.get("draft_year", 0)) == 2027 and int(academy.get("draft_year", 0)) == 2027,
			"The planted father-son and NGA prospects belong to this year's draft")
	# The yearly order: the ladder reversed, the premiers last and the
	# runners-up second last (director, bug bash 2026-11-05).
	var ladder_rev := []
	for row in season.ladder_sorted():
		ladder_rev.push_front(str(row["code"]))
	_check(GameState.intake_order() == ladder_rev, "No finals played: the order is the ladder reversed")
	var saved_finals: Dictionary = season.finals
	var prem := str(ladder_rev[5])
	var runner := str(ladder_rev[9])
	season.finals = {"premier": prem, "runner_up": runner}
	var fo := GameState.intake_order()
	season.finals = saved_finals
	_check(fo.size() == ladder_rev.size() and str(fo[-1]) == prem and str(fo[-2]) == runner
			and str(fo[0]) == str(ladder_rev[0]),
			"The premiers pick last and the runners-up second last (%s)" % str(fo))
	# Lists start at the minimum (37), so make room on yours for national
	# picks beside the two ties: drop its weakest men to five under the minimum.
	# A club left alone bids for free agents as a rival does (row 163), so it
	# signs some of those places away before draft night.
	var mine_low: Array = GameState.my_list.duplicate()
	mine_low.sort_custom(func(x, y): return int(Ovr.of(x)) < int(Ovr.of(y)))
	while GameState.my_list.size() > Contracts.min_list() - 5 and not mine_low.is_empty():
		var gone: Dictionary = mine_low.pop_front()
		GameState.my_list.erase(gone)
		if GameState.season.lists.get(me) != GameState.my_list and GameState.season.lists.has(me):
			(GameState.season.lists[me] as Array).erase(gone)
	_check(GameState.begin_intake_draft(), "The intake draft opens after the home-and-away")
	# A club scores the whole class at once on the night: the same as one by one.
	var differ := 0
	for code in ["BRL", "COL", "WCE"]:
		var at_once: Dictionary = GameState.draft.class_scores(code)
		differ += absi(at_once.size() - GameState.draft.pool.size())
		for p in GameState.draft.pool:
			if at_once.get(str(p["id"]), INF) != float(GameState.draft._ai_score(code, p)):
				differ += 1
	_check(GameState.draft.pool.size() > 40 and differ == 0, "A class scored at once reads as it does one by one (%d differ)" % differ)
	var draft: Draft = GameState.draft
	_check(draft != null and draft.intake_mode, "GameState built an intake draft")
	# Every pick before my turn is logged, or belonged to a club whose senior
	# list (RookieList.SENIOR_SPOTS) is full: it passes, like a club with no
	# space under the CBA at the real draft.
	var logged_at := {}
	for h in draft.pick_history:
		logged_at[int(h["pick"])] = true
	var all_logged := draft.pick_index > 0
	for i in range(draft.pick_index):
		if not logged_at.has(i + 1) and not draft._list_full(str(draft.pick_sequence[i])):
			all_logged = false
	_check(all_logged, "Rival picks before my turn are all logged (%d of %d)" % [draft.pick_history.size(), draft.pick_index])
	_check(draft.bid_ties.get(str(tied["id"]), {}).get("club", "") == me
			and draft.bid_ties.get(str(academy["id"]), {}).get("club", "") == me
			and draft._pool_player(str(tied["id"])) == tied and GameState.intake_assignments.filter(func(a): return str(a["player_id"]) in [str(tied["id"]), str(academy["id"])]).is_empty(),
			"Father-son and academy prospects go into the open draft, tied to us")
	# A club that comes to the draft with a full senior list takes no national draftee.
	var full_before := PackedStringArray()
	# Retirees' places are next season's (Draft.leaving_senior): a club full
	# only with them drafts their replacements.
	for code in draft.existing_sizes:
		if int(draft.existing_sizes[code]) - int(draft.leaving_senior.get(code, 0)) >= draft.senior_cap:
			full_before.append(str(code))
	while not draft.is_finished():
		var candidate := draft._best_ai_pick(draft.current_club())
		# Our own ties first, so at least one of them is ours unless a rival's
		# bid took him.
		for t in [tied, academy]:
			if draft.current_club() == me and not draft.picked.has(str(t["id"])):
				candidate = draft._pool_player(str(t["id"]))
				break
		if candidate.is_empty() or not draft._draft_pick(draft.current_club(), candidate):
			draft._skip_current_pick()
	_check(draft.is_finished(), "Filling every scheduled pick completes the intake")
	var full_picked := 0
	for h in draft.pick_history:
		if full_before.has(str(h["club"])):
			full_picked += 1
	_check(draft.senior_cap == RookieList.SENIOR_SPOTS and full_picked == 0,
			"A club with a full senior list passes the National Draft (%d full: %s)" % [full_before.size(), ", ".join(full_before)])
	_check(GameState.finish_intake_draft(), "The rollover commits")

	_check(GameState.season_year == 2028, "The career advances a year")
	_check(GameState.class_tiers.has("2028")
			and str(GameState.class_tiers["2028"]) == Prospects.class_tier(GameState.career_seed, 2028),
			"The rollover records the new class's tier")
	var rookie_years := []
	for p in GameState.my_list:
		if str(p.get("drafted_type", "")) == "national" and int(p.get("drafted_year", 0)) == 2027:
			rookie_years.append(int(p.get("contract_years", 0)))
	_check(not rookie_years.is_empty() and rookie_years.all(func(y): return y == Contracts.ROOKIE_YEARS),
			"National-draft rookies start 2028 with two full seasons left (%s)" % str(rookie_years))
	# Row 86: a father-son or NGA rookie starts next season with two years, like
	# any national pick. Each tie is ours unless a rival's bid we did not match
	# took him.
	var tie_years := []
	var tie_where := []
	for t in [tied, academy]:
		var id := str(t["id"])
		var by := draft.drafted_by(id)
		var lost := draft.bids.filter(func(b): return str(b["id"]) == id and str(b["why"]) != "matched")
		tie_where.append("%s:%s" % [id, by])
		if by != me and lost.is_empty():
			tie_where.append("not ours, no bid lost")
		for p in GameState.my_list:
			if str(p["id"]) == id:
				tie_years.append("%s:%d" % [str(p.get("drafted_type", "")), int(p.get("contract_years", 0))])
	_check(not tie_where.has("not ours, no bid lost"),
			"Each father-son or academy prospect is ours, or a rival's whose bid we did not match (%s)" % str(tie_where))
	_check(not tie_years.is_empty() and tie_years.all(func(y): return y == "national:%d" % Contracts.ROOKIE_YEARS),
			"Father-son and NGA rookies start 2028 with two full seasons left, like a national pick (%s)" % str(tie_years))
	# The off-season wrap (ARD-M6-007): built once at the rollover, saved,
	# and shown before Round 1 until you begin the season.
	var wrap: Dictionary = GameState.season_wrap
	_check(GameState.needs_season_wrap(), "Finishing the draft leads to the off-season wrap, not straight to Round 1")
	var picks := (wrap.get("ins", []) as Array).filter(func(r): return str(r["how"]).begins_with("pick "))
	var mine_drafted := 0
	var on_list := {}
	for p in GameState.my_list:
		on_list[str(p["id"])] = "%s %s %s" % [str(p.get("drafted_type", "")), str(p.get("drafted_year", "")), str(p.get("draft_pick", ""))]
		if int(p.get("draft_pick", 0)) > 0 and str(p.get("drafted_type", "")) == "national" \
				and int(p.get("drafted_year", 0)) == 2027:
			mine_drafted += 1
	var where := []
	for r in picks:
		where.append("%s %s: %s" % [str(r["id"]), str(r["how"]), str(on_list.get(str(r["id"]), "not on the list"))])
	_check(picks.size() == mine_drafted, "Every draft pick is in the wrap with its number (%d of %d: %s)" % [picks.size(), mine_drafted, "; ".join(where)])
	var retired_here := (GameState.intake_summary.get("retired", []) as Array).filter(func(r): return str(r["club"]) == me).size()
	var retired_wrap := (wrap.get("outs", []) as Array).filter(func(r): return str(r["how"]) == "retired").size()
	_check(retired_here == retired_wrap, "Every retirement from the list is in the wrap (%d)" % retired_here)
	_check(GameState.my_list.has(tied) and (wrap.get("ins", []) as Array).any(func(r): return str(r["id"]) == str(tied["id"])),
			"Our father-son pick is in the wrap too")
	_check(str(wrap.get("goal", "")) != "" and str(wrap.get("reason", "")) != "",
			"The wrap shows the board's goal and why (%s / %s)" % [wrap.get("goal", ""), wrap.get("reason", "")])
	var ins_before := (wrap.get("ins", []) as Array).size()
	_check(GameState.save_career() and GameState.load_career() and GameState.needs_season_wrap()
			and (GameState.season_wrap.get("ins", []) as Array).size() == ins_before,
			"A reload keeps the wrap, unseen and with nothing doubled")
	GameState.begin_season_from_wrap()
	_check(not GameState.needs_season_wrap(), "Once begun, the wrap is gone")
	_check(GameState.save_career() and GameState.load_career() and not GameState.needs_season_wrap(),
			"...and stays gone after a reload")
	_check(GameState.season != null and GameState.season.round_index == 0,
			"A fresh 24-round fixture is built")
	_check(GameState.draft == null, "The intake draft releases the shared draft slot")
	# Lists are lodged after the Rookie Draft: pass any pick of yours so it ends
	# and short lists fill (GameState._fill_short_lists).
	RookieList.settle(GameState)
	var total_signed := 0
	var seen_ids := {}
	for code in GameDB.CLUB_ORDER:
		var arr: Array = GameState.league_lists.get(code, [])
		if GameDB.enter_year(code) >= GameState.season_year:
			# Not active yet, or an expansion club whose debut list just
			# arrived (Tasmania in 2028): nothing was signed through the draft.
			continue
		# Retirements leave at the same rollover, so count the draftees themselves.
		total_signed += arr.filter(func(q): return int(q.get("drafted_year", 0)) == 2027).size()
		_check(arr.size() >= Contracts.min_list(), "No club drops below the minimum list (%s %d of %d)" % [code, arr.size(), Contracts.min_list()])
		_check(arr.size() <= Ratings.LIST_SIZE, "No club exceeds the 44-man list cap")
		for p in arr:
			var pid := str(p["id"])
			_check(not seen_ids.has(pid), "A player cannot belong to two clubs (%s)" % pid)
			seen_ids[pid] = true
			_check(not bool(p.get("retired", false)), "Retired players leave every list")
	_check(total_signed > 18, "Rookies actually arrived (signed: %d)" % total_signed)

	# A contracted veteran aged by exactly one year, with a recomputed rating.
	var vet = null
	for p in GameState.my_list:
		if str(p["id"]) == vet_id:
			vet = p
			break
	if vet != null:
		_check(absf(float(vet["age"]) - (vet_start + 1.0)) < 0.01,
				"A veteran aged exactly one year (%.2f -> %.2f)" % [vet_start, float(vet["age"])])
		_check(float(vet.get("sample", 0.0)) >= 18.0,
				"A completed season lifts the small-sample shrink")
	else:
		_check(false, "A contracted veteran (%s) vanished from the Adelaide list" % vet_id)

	# Prospects that landed keep a real jumper number and their club.
	var rookies := 0
	for p in GameState.my_list:
		if bool(p.get("projected", false)):
			rookies += 1
			_check(str(p["club"]) == GameState.my_club, "A signed rookie belongs to my club")
			_check(int(p["num"]) > 0, "Signed rookies get a jumper number")
	_check(rookies >= 1, "My club signed at least one rookie")

	# And the loop continues: the generated 2028 class drafts into 2029.
	var next_class := Prospects.generate_class(2028)
	_check(next_class.size() >= 40, "The generated 2028 class is a full intake")
	var again_ids := {}
	for p in next_class:
		var pid := str(p["id"])
		_check(not again_ids.has(pid), "Generated ids are unique")
		again_ids[pid] = true
		_check(str(p["generic_name"]) != "", "Generated prospects get aliases")
		_check(not str(p["generic_name"]).to_lower().begins_with("squadmate") \
				and not str(p["generic_name"]).to_lower().begins_with("player "),
				"Generated prospects never get placeholder names (%s)" % str(p["generic_name"]))
		# His type's baseline at his pick's level, plus his class's shift (RATING_REBUILD
		# §4); a country's lean reshapes him on purpose.
		var pt := Prospects.type_named(str(p.get("type", "")))
		_check(not pt.is_empty() and (p.has("attr_bias") or _in_type_envelope(p, pt)),
				"Generated prospects sit around their type's baseline at their pick (%s, %s)" % [pid, str(p.get("type", ""))])
	var repeats := Prospects.generate_class(2028)
	_check(repeats.size() == next_class.size(), "Class generation is deterministic in size")
	for i in range(mini(10, repeats.size())):
		_check(int(Ovr.of(repeats[i])) == int(Ovr.of(next_class[i])),
				"Class generation is deterministic in ratings")
	# Forward lines need all three sizes (MatchSim.fwd_size): over five
	# generated classes there are small, general and key forwards.
	var fwd_sizes := {}
	for y in range(2028, 2033):
		for p in Prospects.generate_class(y):
			if str(p["role"]) == "FWD":
				var sz := MatchSim.fwd_size(p)
				fwd_sizes[sz] = int(fwd_sizes.get(sz, 0)) + 1
	_check(int(fwd_sizes.get("small", 0)) >= 5 and int(fwd_sizes.get("general", 0)) >= 5
			and int(fwd_sizes.get("key", 0)) >= 5,
			"Generated classes bring small, general and key forwards (%s)" % str(fwd_sizes))
	GameState.draftee_pool = next_class
	GameState.season.round_index = GameState.season.fixture.size()
	_check(GameState.begin_intake_draft(), "The loop reaches a second intake draft")
	GameState.draft.start_for_user(GameState.my_club)
	var guard := 0
	while not GameState.draft.is_finished() and guard < 100:
		guard += 1
		var candidate := GameState.draft._best_ai_pick(GameState.draft.current_club())
		if candidate.is_empty() or not GameState.draft._draft_pick(GameState.draft.current_club(), candidate):
			GameState.draft._skip_current_pick()
	_check(GameState.draft.is_finished(), "The second intake draft can complete")
	_check(GameState.finish_intake_draft(), "The second rollover commits")
	_check(GameState.season_year == 2029, "The career keeps looping (2029)")
	GameState.reset()
	_check(GameState.season_year == 2027, "Reset returns to the 2027 start")
	var restored = null
	for p in GameDB.players:
		if str(p["id"]) == vet_id:
			restored = p
			break
	_check(restored != null and absf(float(restored.get("age", 0.0)) - vet_start) < 0.01,
			"GameDB.reload() restores pristine start-of-2027 ages for a new career")


## Draft classes have a quality tier per career and year: deterministic, at
## the planned frequencies, lifting a strong class's top end and ceilings
## without changing who is in it, and never touching the real 2026 class.
func _test_class_tiers() -> void:
	_check(Prospects.class_tier(123, 2031) == Prospects.class_tier(123, 2031),
			"The same career and year always roll the same tier")
	var differs := false
	for seed in range(1, 40):
		if Prospects.class_tier(seed, 2031) != Prospects.class_tier(seed + 1000, 2031):
			differs = true
	_check(differs, "Different careers do not share every class tier")
	var counts := {}
	var n := 4000
	for i in range(n):
		var t := Prospects.class_tier(7, 2027 + i)
		counts[t] = int(counts.get(t, 0)) + 1
	var freq_ok := true
	for t in Prospects.CLASS_TIERS:
		var share := float(counts.get(str(t[0]), 0)) / float(n)
		if absf(share - float(t[1])) > 0.02:
			freq_ok = false
	_check(freq_ok, "Tiers come up at their planned rates (%s)" % str(counts))
	_check(str(Prospects.class_shifts("normal", 1)) == str([0.0, 0.0]), "A normal class is unchanged")
	var s1: Array = Prospects.class_shifts("super", 1)
	var s40: Array = Prospects.class_shifts("super", 40)
	var s41: Array = Prospects.class_shifts("super", 41)
	_check(float(s1[0]) > float(s40[0]) and float(s40[0]) > float(s41[0]) and float(s41[0]) > 0.0
			and float(s40[1]) > 0.0 and float(s41[1]) == 0.0, "A super draft lifts the top most, then its second round")
	# Every career gets one every 8 to 10 years (director 2026-12-13).
	var gaps := {}
	for seed in range(1, 60):
		var last := 0
		for y in range(2027, 2127):
			if Prospects.class_tier(seed, y) == "super":
				if last > 0:
					gaps[y - last] = int(gaps.get(y - last, 0)) + 1
				else:
					_check(y <= 2036, "Career %d has its first super draft by 2036 (%d)" % [seed, y])
				last = y
	_check(Prospects.REAL_TIERS.keys().filter(func(y): return Prospects.REAL_TIERS[y] == "super") == [2001, 2021],
			"The real super drafts are 2001 and 2021")
	_check(gaps.keys().all(func(g): return int(g) >= 8 and int(g) <= 10) and gaps.size() == 3,
			"Super drafts come 8, 9 or 10 years apart (%s)" % str(gaps))
	_check(float(Prospects.class_shifts("weak", 1)[0]) < 0.0, "A weak class sits lower")
	# Same year, a super roll against a normal one: the same prospects,
	# a better top end and more high ceilings.
	var super_seed := -1
	var normal_seed := -1
	for seed in range(1, 5000):
		var t := Prospects.class_tier(seed, 2033)
		if t == "super" and super_seed < 0:
			super_seed = seed
		if t == "normal" and normal_seed < 0:
			normal_seed = seed
		if super_seed > 0 and normal_seed > 0:
			break
	var sup := Prospects.generate_class(2033, super_seed)
	var nor := Prospects.generate_class(2033, normal_seed)
	var same := sup.size() == nor.size()
	for i in range(mini(sup.size(), nor.size())):
		if str(sup[i]["id"]) != str(nor[i]["id"]) or str(sup[i]["role"]) != str(nor[i]["role"]):
			same = false
	_check(same, "A class's tier never changes who is in it or their positions")
	var top := func(cls: Array, key: String) -> float:
		var t := 0.0
		for p in cls.slice(0, 20):
			t += float(Ovr.of(p)) if key == "overall" else float(p[key])
		return t / 20.0
	_check(float(top.call(sup, "overall")) > float(top.call(nor, "overall")) + 0.72
			and float(top.call(sup, "potential")) > float(top.call(nor, "potential")) + 1.44,
			"A superdraft's top 20 rate higher now and higher later")
	var tail_rookies := true
	for p in sup.slice(sup.size() - 5):
		if int(Ovr.of(p)) > 74:
			tail_rookies = false
	_check(tail_rookies, "A superdraft still has ordinary late picks")
	_check(int(sup[0]["potential"]) >= 95, "Its first prospect is a generational talent (POT %d)" % int(sup[0]["potential"]))
	var mean_pot := func(cls: Array, from: int, to: int) -> float:
		var t := 0.0
		for p in cls.slice(from, to):
			t += float(p["potential"])
		return t / float(to - from)
	_check(float(mean_pot.call(sup, 18, 36)) >= float(mean_pot.call(nor, 5, 18)) - 1.0,
			"Its second round is as deep as a normal first (%.1f, %.1f; a normal second %.1f)" % [
			mean_pot.call(sup, 18, 36), mean_pot.call(nor, 5, 18), mean_pot.call(nor, 18, 36)])
	var untouched := true
	for p in GameDB.draftees:
		if (p as Dictionary).has("class_shift"):
			untouched = false
	_check(untouched, "The real 2026 class is never tiered")
	# A career keeps its seed and its record of tiers through a save.
	GameState.reset()
	GameState.start_season("ADE", GameDB.club_list("ADE"))
	var seed_before: int = GameState.career_seed
	_check(seed_before > 0, "A new career rolls its seed")
	# Its first class (2027) is tiered when the career starts; the rollover's
	# record of the next class is checked in _test_career_rollover, which rolls
	# a career over anyway.
	_check(GameState.class_tiers.has("2027")
			and str(GameState.class_tiers["2027"]) == Prospects.class_tier(seed_before, 2027),
			"A new career records its first class's tier")
	_check(GameState.save_career() and GameState.load_career(), "The career saves and loads")
	_check(GameState.career_seed == seed_before and GameState.class_tiers.has("2027"),
			"The seed and the tier record survive a reload, so nothing re-rolls")
	GameState.delete_saved_career()


func _tally(id: String, games: int) -> void:
	GameState.season_tally[id] = {"club": GameState.my_club, "games": games, "goals": 0, "goals_ha": 0,
			"disposals": 0, "distance_run": 0.0, "influence": 0.0, "votes": 0, "bf": 0, "polled": 0, "coaches": 0}


## Talking a healthy veteran round (director, 2026-10-06): retirements are
## decided when the off-season opens, a healthy one can be asked once, his
## answer follows his record, rivals ask by the same rules, and the rollover
## does exactly what was shown.
func _test_retirement_talk() -> void:
	GameState.reset()
	GameState.start_season("ADE", GameDB.club_list("ADE"))
	var best := GameState.my_list.duplicate()
	best.sort_custom(func(a, b): return int(Ovr.of(a)) > int(Ovr.of(b)))
	var keen: Dictionary = best[0]     # fit, happy, played: he stays
	var sore: Dictionary = best[1]     # injured: he goes
	var fringe: Dictionary = best[best.size() - 1]  # not in the best 22: not asked
	for p in [keen, sore, fringe]:
		p["age"] = 37.0
		p["morale"] = 70
		p["injury_weeks"] = 0
		_tally(str(p["id"]), 18)
	sore["injury_weeks"] = 4
	sore["injury_kind"] = "hamstring"
	Ovr.to(fringe, 56)
	sore["contract_years"] = 1
	# He is under contract next year, so the rollover's free agency cannot take
	# him: this test is about his talk, and the club's best player (who he is
	# moves with the ratings) may otherwise be out of contract and test the market.
	keen["contract_years"] = 3
	keen.erase("real_end")
	# A rival veteran out of contract and retiring: not for free agency. He is his
	# club's best fit non-ruck (so in its best 23 and over his position's bar:
	# healthy), 37 with no real last season and no Fine Wine (so the ageing rule
	# retires him at 38), and he has played no games this season.
	var rival_vet := {}
	for code in GameState.season.lists:
		if str(code) != GameState.my_club:
			for p in GameState.season.lists[code]:
				if str(p.get("role", "")) == "RUCK" or Traits.fine_wine(p):
					continue
				if rival_vet.is_empty() or int(Rating.ovr(p, 0)) > int(Rating.ovr(rival_vet, 0)):
					rival_vet = p
			break
	rival_vet["age"] = 37.0
	rival_vet["contract_years"] = 1
	rival_vet["injury_weeks"] = 0
	rival_vet.erase("real_last")
	rival_vet.erase("rehab")
	var season: Season = GameState.season
	season.round_index = season.fixture.size()
	GameState.open_offseason()
	var year := GameState.season_year + 1
	_check(int(keen.get("retiring", 0)) == year and int(fringe.get("retiring", 0)) == year,
			"Retirements are decided when the off-season opens")
	var rows: Array = GameState.retiring_players()
	var askable := {}
	for r in rows:
		askable[str(r["p"]["id"])] = bool(r["can_ask"])
	_check(askable.get(str(keen["id"]), false) and not askable.get(str(fringe["id"]), true),
			"A healthy veteran can be asked; one outside the best 23 cannot")
	# Asking is a roll (ListStings.yes_chance): pick a career seed where his comes up yes.
	var base_seed := GameState.career_seed
	for k in range(64):
		var trial := RandomNumberGenerator.new()
		trial.seed = hash("%d|ask_again|%s|%d" % [base_seed + k, str(keen["id"]), year])
		if trial.randf() < ListStings.yes_chance(keen):
			GameState.career_seed = base_seed + k
			break
	var yes := GameState.talk_round(str(keen["id"]))
	_check(bool(yes.get("stays", false)) and int(keen.get("play_on", 0)) == year,
			"Fit, happy and in the side: he goes around again (%s)" % str(yes.get("reason", "")))
	_check(GameState.talk_round(str(keen["id"])).is_empty(), "He is asked once")
	var no := GameState.talk_round(str(sore["id"]))
	_check(not bool(no.get("stays", true)) and str(no.get("reason", "")).contains("hamstring"),
			"Still injured: he sticks with it, and says why (%s)" % str(no.get("reason", "")))
	# Same record, same answer: no dice.
	var facts := GameState.career_facts
	var again := Retirement.answer(sore, GameState.season_year, 18, facts)
	_check(str(again["reason"]) == str(no["reason"]), "His answer follows his record, not a roll")
	sore["injury_weeks"] = 0
	var sid := str(sore["id"])
	var kept: Array = (facts.get(sid, []) as Array).duplicate()
	facts[sid] = []
	for y in [GameState.season_year, GameState.season_year, GameState.season_year - 1]:
		CareerFacts.add(facts, sid, CareerFacts.row(y, "Round 3", "injury", str(sore["club"]), "", "hamstring"))
	_check(not bool(Retirement.answer(sore, GameState.season_year, 18, facts)["stays"]),
			"Three injuries in two seasons: he won't do another rehab")
	facts[sid] = []
	sore["morale"] = 30
	_check(not bool(Retirement.answer(sore, GameState.season_year, 18, facts)["stays"]), "An unhappy veteran goes")
	sore["morale"] = 70
	_check(not bool(Retirement.answer(sore, GameState.season_year, 3, facts)["stays"]), "Barely played: he sees no role")
	facts[sid] = kept
	# Rival clubs ask by the same rules.
	var rival_asked := 0
	for code in GameState.season.lists:
		if str(code) == GameState.my_club:
			continue
		for p in GameState.season.lists[code]:
			if int((p.get("retire_talk", {}) as Dictionary).get("year", 0)) == year:
				rival_asked += 1
	# The rival veteran above is healthy and retiring, so his club asks him; with no
	# games this season he says no (Retirement.MIN_GAMES) and still retires.
	var vet_talk: Dictionary = rival_vet.get("retire_talk", {})
	_check(rival_asked >= 1 and int(vet_talk.get("year", 0)) == year and not bool(vet_talk.get("stays", true)),
			"Rival clubs' healthy veterans are asked too (%d; his answer %s)" % [rival_asked, str(vet_talk)])
	_check(not GameState.free_agents.has(rival_vet), "A retiring veteran is not put on the free-agent market")
	var expiring_shown := Contracts.expiring(GameState.my_list).filter(func(q): return not GameState.retiring_now(q))
	_check(not expiring_shown.has(sore), "A retiring player is not up for a contract")
	# Save mid-off-season: the decisions hold.
	GameState.save_career()
	GameState.load_career()
	var k := GameState.list_player(str(keen["id"]))
	_check(int(k.get("play_on", 0)) == year and k.has("talked_round"), "A yes survives a save")
	# The rollover does what was shown.
	_check(GameState.begin_intake_draft(), "(setup) the intake opens")
	var draft: Draft = GameState.draft
	while not draft.is_finished():
		var c := draft._best_ai_pick(draft.current_club())
		if c.is_empty() or not draft._draft_pick(draft.current_club(), c):
			draft._skip_current_pick()
	GameState.finish_intake_draft()
	var gone := {}
	for r in GameState.intake_summary.get("retired", []):
		gone[str(r["id"])] = true
	_check(not gone.has(str(keen["id"])) and not GameState.list_player(str(keen["id"])).is_empty(),
			"The veteran you talked round plays on")
	_check(gone.has(str(sore["id"])) and gone.has(str(fringe["id"])), "The others retire as shown")
	_check(not bool(sore.get("resigned", false)), "Nobody re-signed a player who was retiring")
	# Once a career: next year he goes.
	var k2 := GameState.list_player(str(keen["id"]))
	_check(not Retirement.can_ask(k2, GameState.my_list, GameState.season_year + 1),
			"Talked round once already: he cannot be asked again")

## Club Forge Football DNA (director, 21 Dec 2026: "He picks up to 4, dormant"; "He must pick one"; Tagger
## pickable; "you know thats impossible, 22 games is required", so none starts above dormant). `spec` is a
## forward who also plays midfield, 186 cm, holding Goalsneak and Playmaker.
func _check_forge_dna(spec: Dictionary) -> void:
	_check(PlayerDNA.forge_choices("MID", "", 184.0) == ["Tagger", "Contested Bull", "Playmaker", "Engine", "Two Way Runner"],
			"A midfielder picks from the five mid DNA, Tagger among them")
	_check(PlayerDNA.forge_choices("FWD", "MID", 186.0) == ["Sharpshooter", "Mosquito", "Goalsneak", "Tagger",
			"Contested Bull", "Playmaker", "Engine", "Two Way Runner"], "A forward who plays mid: his line's first, then the mids'")
	_check(PlayerDNA.forge_choices("FWD", "", 195.0) == ["Sharpshooter", "Gorilla", "Ruckcraft", "Aerial Threat"]
			and PlayerDNA.forge_choices("DEF", "", 195.0) == ["Interceptor", "Backline General", "Brick Wall"],
			"191 cm and up: a key forward's or a key defender's DNA (no Lockdown, no Goalsneak)")
	_check(not PlayerDNA.forge_choices("MID", "DEF", 184.0).has("Two Way Runner")
			and not PlayerDNA.forge_choices("DEF", "MID", 184.0).has("Two Way Runner"),
			"No Two Way Runner for a man who also plays in defence")
	_check(PlayerDNA.forge_choices("RUCK", "", 200.0) == ["Tap Ruck", "Mobile Ruck"], "A ruck picks Tap Ruck or Mobile Ruck")
	var n := 0
	for line in PlayerDNA.LINE_DNA:
		for d in PlayerDNA.LINE_DNA[line]:
			n += 1
			_check(GameDB.DNA_NAMES.has(d) and PlayerDNA.BOOSTS.has(d) and PlayerDNA.WORDS.has(d),
					"%s is one of his 19, with its boost and his words" % d)
	_check(n == 20 and PlayerDNA.BOOSTS.size() == 19, "Every one of the 19 is some line's (Sharpshooter in two)")
	_check(Prospects.forge_problem(spec) == "", "One to four DNA of his lines: the Forge accepts him")
	var none := spec.duplicate(true)
	none["dna"] = []
	_check(Prospects.forge_problem(none) != "" and Prospects.custom_problem(none) == "",
			"No DNA: the Forge asks for one, but a player saved before DNA still enters a career")
	for bad in [["Goalsneak", "Playmaker", "Engine", "Tagger", "Mosquito"], ["Brick Wall"], ["Goalsneak", "Goalsneak"], "Goalsneak"]:
		var b := spec.duplicate(true)
		b["dna"] = bad
		_check(Prospects.custom_problem(b) != "", "Turned away: DNA %s" % str(bad))
	var four := spec.duplicate(true)
	four["dna"] = ["Goalsneak", "Playmaker", "Engine", "Tagger"]
	_check(Prospects.forge_problem(four) == "", "Four DNA is the most, and allowed")
	var p := Prospects.make_custom(spec, 2027, 777)
	var dormant := true
	for d in p.get("dna", []):
		dormant = dormant and bool(d["locked"]) and str(d["tier"]) == "Bronze"
	_check((p.get("dna", []) as Array).size() == 2 and dormant
			and PlayerDNA.of(p).map(func(d): return PlayerDNA.label(d)) == ["Goalsneak", "Playmaker"],
			"He enters with the DNA picked, each dormant (%s)" % str(p.get("dna", [])))
	var old := spec.duplicate(true)
	old.erase("dna")
	_check(Prospects.make_custom(old, 2027, 777).get("dna", null) == [], "A player saved before DNA enters with none")
	GameDB.mark_player_dna([p])
	_check((p["dna"] as Array).size() == 2, "The real-player DNA stamp leaves a made-up kid's DNA alone")


## Club Forge "Create a player" (ARD-M7-008): one custom prospect a career,
## made by the ordinary projection, into the first National Draft class. The
## coach shapes the footballer, never his club, pick, OVR or POT.
func _test_custom_prospect() -> void:
	var spec := {"first": "Gabe", "last": "Tester", "nickname": "Tess", "role": "FWD", "role2": "MID",
			"height_cm": 186, "style": "leading_forward", "strengths": ["marking"], "weaknesses": ["pressure"],
			"dna": ["Goalsneak", "Playmaker"],
			"foot": "L", "number_pref": 23, "fav_club": "MEL", "look": {"hair_style": "mullet"}}
	_check(Prospects.custom_problem(spec) == "", "A complete custom prospect is valid")
	_check_forge_dna(spec)
	for bad in [{"height_cm": 150}, {"role2": "FWD"}, {"strengths": ["pressure"], "weaknesses": ["pressure"]},
			{"last": " "}, {"style": "tap_ruck"}, {"strengths": ["a", "b", "c"]}]:
		var b := spec.duplicate(true)
		b.merge(bad, true)
		_check(Prospects.custom_problem(b) != "", "An invalid custom prospect is turned away (%s)" % str(bad))
	# T8.Q12: the Forge needs exactly one weakness, allows a second, never a third.
	_check(Prospects.forge_problem(spec) == "", "One weakness: the Forge accepts him")
	var two := spec.duplicate(true)
	two["weaknesses"] = ["pressure", "kicking"]
	_check(Prospects.forge_problem(two) == "", "A second weakness is optional")
	var none := spec.duplicate(true)
	none["weaknesses"] = []
	_check(Prospects.forge_problem(none) != "", "No weakness: the Forge turns him away")
	var three := spec.duplicate(true)
	three["weaknesses"] = ["pressure", "kicking", "running"]
	_check(Prospects.forge_problem(three) != "", "Three weaknesses: the Forge turns him away")
	# No extra power from the choices: one or two weaknesses, same overall.
	var p1 := Prospects.make_custom(spec, 2026, 777)
	var p2 := Prospects.make_custom(two, 2026, 777)
	_check(absi(int(Ovr.of(p1)) - int(Ovr.of(p2))) <= 1 and int(p1["potential"]) == int(p2["potential"]),
			"A second weakness changes his shape, not his overall (%d vs %d)" % [Ovr.of(p1), Ovr.of(p2)])

	GameState.reset()
	# A fixed career (C15): never the clock's.
	GameState.career_seed = 424242
	var seed: int = GameState.career_seed
	_check(GameState.add_custom_prospect(spec) == "", "He is created at career setup")
	_check(GameState.add_custom_prospect(spec) != "", "Only one per career")
	var p: Dictionary = {}
	for d in GameState.draftee_pool:
		if str(d["id"]) == GameState.custom_prospect_id:
			p = d
	_check(not p.is_empty() and int(p["draft_year"]) == GameState.season_year and bool(p.get("user_created", false)),
			"He joins the first National Draft class, marked as yours")
	_check(GameDB.player_display_name(p) == "Gabe Tester", "He is shown under the name you gave him")
	_check(str(p["role"]) == "FWD" and str(p["role2"]) == "MID" and int(p["height_cm"]) == 186
			and str(p["foot"]) == "L" and int(p["number_pref"]) == 23
			and GameDB.player_appearance(p)["hair_style"] == "mullet",
			"Position, height, foot, number and look are as chosen")
	_check(FictionalIdentity.favourite_club(p) == "MEL", "The favourite club he grew up following is as chosen")

	# The roll: once per career - the same seed gives the same player - and a
	# believable spread across careers, never chosen.
	var again := Prospects.make_custom(spec, GameState.season_year, seed)
	var first := Prospects.make_custom(spec, GameState.season_year, seed)
	_check(int(Ovr.of(again)) == int(Ovr.of(first)) and int(again["potential"]) == int(first["potential"]),
			"His ceiling is rolled once: the same career gives the same player")
	var ovr := []
	var stars := 0
	var gen := 0
	for s in range(1, 401):
		var c := Prospects.make_custom(spec, GameState.season_year, s * 7919)
		ovr.append(int(Ovr.of(c)))
		stars += 1 if int(c["potential"]) >= 89 else 0
		gen += 1 if int(c["potential"]) >= 94 else 0
	ovr.sort()
	# Against the generated classes' own band across several careers (a class's
	# tier moves its top and bottom a little).
	var cls_ovr := []
	for cs in [11, 22, 33, 44, 55]:
		cls_ovr.append_array(Prospects.generate_class(GameState.season_year, cs).map(func(x): return int(Ovr.of(x))))
	_check(int(ovr[0]) >= int(cls_ovr.min()) - 1 and int(ovr[-1]) <= int(cls_ovr.max()) + 1,
			"Custom prospects stay inside a class's power band (%d-%d vs %d-%d)" % [ovr[0], ovr[-1], cls_ovr.min(), cls_ovr.max()])
	# His attributes are his type's ranges at his talent (RATING_REBUILD §4).
	_check(BalanceGate.held(int(ovr[40]) >= 54, "custom prospect 10th percentile OVR"), "Even a modest one is a usable role-player prospect (10th percentile OVR %d)" % ovr[40])
	_check(BalanceGate.held(stars > 8 and stars < 140 and gen < 20, "custom prospect star and generational rates"),
			"A star is uncommon and a generational ceiling rare (%d of 400 at POT 89+, %d at 94+)" % [stars, gen])

	# Strengths reshape him, at the same overall.
	var m := spec.duplicate(true)
	m["strengths"] = ["marking"]
	m["weaknesses"] = []
	var g := spec.duplicate(true)
	g["strengths"] = ["goalkicking"]
	g["weaknesses"] = []
	var pm := Prospects.make_custom(m, GameState.season_year, seed)
	var pg := Prospects.make_custom(g, GameState.season_year, seed)
	_check(int(pm["attr"]["contested_marking"]) > int(pg["attr"]["contested_marking"]) and int(pg["attr"]["goalkicking"]) > int(pm["attr"]["goalkicking"])
			and absi(int(Ovr.of(pm)) - int(Ovr.of(pg))) <= 1,
			"Strengths reshape the footballer without lifting his overall")

	# He survives a reload with the same roll.
	var before := [GameState.custom_prospect_id, int(Ovr.of(p)), int(p["potential"])]
	GameState.start_season("ADE", GameDB.club_list("ADE"))
	GameState.save_career()
	GameState.load_career()
	var back: Dictionary = {}
	for d in GameState.draftee_pool:
		if str(d["id"]) == GameState.custom_prospect_id:
			back = d
	_check(GameState.custom_prospect_id == before[0] and not back.is_empty()
			and int(Ovr.of(back)) == before[1] and int(back["potential"]) == before[2],
			"He and his roll survive a reload")
	_check(not back.is_empty() and back.get("dna", []) == PlayerDNA.forge_dna(["Goalsneak", "Playmaker"]),
			"His Forge DNA survive a reload, still dormant (%s)" % str(back.get("dna", [])))
	_check(GameState.add_custom_prospect(spec) != "", "No second prospect once the career has started")
	GameState.reset()


## RPG-007 (director, 2026-10-09: "Yes, as facts"): each name the recruiting
## panel puts up gets at most one line on how he fits the list, and only a
## true one; "the panel is split" only from a real gap between the scouts'
## read and his Combine. Never an order.
func _test_panel_fit() -> void:
	var none := {"RUCK": {"short": 0, "light": 0}, "MID": {"short": 0, "light": 0},
			"DEF": {"short": 0, "light": 0}, "FWD": {"short": 0, "light": 0}}
	var base: Dictionary = GameDB.all_draftees_sorted()[0].duplicate(true)
	base["role2"] = ""
	# A hole, each way.
	var kb: Dictionary = base.duplicate(true)
	kb["role"] = "DEF"
	kb["height_cm"] = 194
	var hole: Dictionary = none.duplicate(true)
	hole["DEF"] = {"short": 1, "light": 0}
	_check(RecruitMeeting.fit_line(kb, hole, "balanced") == "A key back: we can't field a full back line.",
			"A key back for a list that can't field a back line says so (%s)" % RecruitMeeting.fit_line(kb, hole, "balanced"))
	_check(RecruitMeeting.fit_line(kb, none, "balanced") == "", "No hole, no hole line")
	var tall_fwd: Dictionary = base.duplicate(true)
	tall_fwd["role"] = "FWD"
	tall_fwd["role2"] = "DEF"
	tall_fwd["height_cm"] = 196
	_check(RecruitMeeting.fit_line(tall_fwd, hole, "balanced") == "Also a key back: we can't field a full back line.",
			"Through his second position he is 'also' a back, never called one outright")
	var rk: Dictionary = base.duplicate(true)
	rk["role"] = "RUCK"
	var one_ruck: Dictionary = none.duplicate(true)
	one_ruck["RUCK"] = {"short": 1, "light": 0}
	_check(RecruitMeeting.fit_line(rk, one_ruck, "contest") == "A ruck: we only have one we'd trust.",
			"A ruck for a list one ruck deep says so")
	_check(RecruitMeeting.fit_line(rk, none, "contest") == "", "A ruck gets no line when the ruck is covered (and no style line)")
	# The game you play, each way: only when his football is up to it.
	var mid: Dictionary = base.duplicate(true)
	mid["role"] = "MID"
	# Real pressure: ten points above the average AFL carrier (PlanFit.LEAGUE).
	var real_pressure := int((PlanFit.LEAGUE["defensive"] as Array)[0]) + 10
	mid["attr"]["pressure"] = real_pressure
	_check(RecruitMeeting.fit_line(mid, none, "defensive") == "Suits our pressure game.",
			"A midfielder with real pressure suits a pressure game")
	mid["attr"]["pressure"] = 40
	_check(RecruitMeeting.fit_line(mid, none, "defensive") == "", "Without the pressure, no style line")
	mid["attr"]["pressure"] = real_pressure
	_check(RecruitMeeting.fit_line(mid, none, "balanced") == "", "A balanced plan leans on no kind of player: no style line")
	var back: Dictionary = base.duplicate(true)
	back["role"] = "DEF"
	back["height_cm"] = 185
	back["attr"]["pressure"] = 90
	_check(RecruitMeeting.fit_line(back, none, "defensive") == "",
			"A back does not carry a press (PlanFit's lines), so no pressure line")
	# Depth only where "Our list" says it: the first light position.
	var two_light: Dictionary = none.duplicate(true)
	two_light["MID"] = {"short": 0, "light": 3}
	two_light["FWD"] = {"short": 0, "light": 2}
	var fwd: Dictionary = base.duplicate(true)
	fwd["role"] = "FWD"
	fwd["height_cm"] = 186
	_check(RecruitMeeting.depth_role(two_light) == "MID"
			and RecruitMeeting.list_lines(two_light, [], []).has("We're light for depth in the midfield."),
			"The list section names one light position")
	_check(RecruitMeeting.fit_line(fwd, two_light, "balanced") == "",
			"A forward gets no depth line when the list names the midfield, not the forwards")
	var mid_d: Dictionary = base.duplicate(true)
	mid_d["role"] = "MID"
	mid_d["attr"]["pressure"] = 40
	_check(RecruitMeeting.fit_line(mid_d, two_light, "balanced") == "A midfielder, where we're light for depth.",
			"A midfielder gets the depth line the list section names")
	var both: Dictionary = hole.duplicate(true)
	both["MID"] = {"short": 1, "light": 0}
	_check(RecruitMeeting.fit_line(mid, both, "defensive") == "A midfielder: we can't field a full midfield.",
			"One fit line at most: the hole before the style")
	# Real meetings, two seeded drafts: every fit line matches the list it was
	# said about, and nothing reads as an order.
	# Both from the shared opened off-season: the draft night (its reads and
	# splits) is seeded by replay_seed when it opens.
	for seed in [SUITE_SEED, 4242]:
		_offseason_open()
		GameState.replay_seed = seed
		_check(GameState.begin_intake_draft(), "(setup) the intake opens, seed %d" % seed)
		var draft: Draft = GameState.draft
		var status := draft.position_status()
		var notes := RecruitMeeting.notes(draft, GameState.my_list, GameState.list_profile(), "defensive")
		var true_lines := true
		var orders := false
		for row in notes["names"]:
			var line := str(row["line"])
			var p := {}
			for q in draft.pool:
				if str(q["id"]) == str(row["id"]):
					p = q
			var want := RecruitMeeting.fit_line(p, status, "defensive")
			if (want == "" and (line.contains("can't field") or line.contains("light for depth") or line.contains("Suits our"))) 					or (want != "" and not line.contains(want)):
				true_lines = false
			var named := RecruitMeeting.depth_role(status)
			if line.contains("light for depth") and (named == "" or not (str(p.get("role", "")) == named or str(p.get("role2", "")) == named)):
				true_lines = false
			if line.contains("split") != RecruitMeeting.split(p, draft.user_club, draft.seed, draft.scouting_mult_for(draft.user_club)):
				true_lines = false
			for w in ["best", "should", "take him", "must", "recommend"]:
				if line.to_lower().contains(w):
					orders = true
		_check(true_lines, "Seed %d: every fit and split line is what the list and the reads say" % seed)
		_check(not orders, "Seed %d: no name line reads as an order" % seed)
	# The split is a minority view, not a habit (SPLIT_GAP set from the data).
	var pool: Array = GameDB.all_draftees_sorted()
	var split := 0
	var tested := 0
	for p in pool:
		if Combine.tested(p, SUITE_SEED):
			tested += 1
			if RecruitMeeting.split(p, "COL", SUITE_SEED):
				split += 1
	_check(split > 0 and split * 4 < tested, "The panel is split on some prospects, not most (%d of %d)" % [split, tested])


## A real-lists career (ARD-M5-016): every club keeps its real end-of-2026
## list, the real 2026 class goes through the 2026 National Draft before any
## season, and 2027 starts on those lists with nothing aged.
func _test_real_lists_start() -> void:
	GameState.reset()
	GameState.replay_seed = 4242
	GameState.begin_real_lists()
	var active := GameDB.active_clubs(GameDB.START_YEAR)
	var real_size := 0
	for code in active:
		real_size += GameDB.club_list(code).size() + GameDB.club_additions(code).size()
	# 807 on DraftGuru's 2026 lists (Kobe McDonald, St Kilda's Category B rookie, included 17 Dec 2026)
	# and Patrick Carr, whom Richmond signed on 28 May 2026; Finnbarr Roarty (Collingwood) signed in October.
	_check(real_size == 811, "The real lists are complete: 811 registered players, the 808 of 2026 and three signed before the draft (%d)" % real_size)
	var untried: Array = GameDB.club_additions("GEE")
	var all_ok := untried.size() == 12
	for q in untried:
		# Listed players who have played AFL before are rated on that record
		# (stats_year); the rest have no game and are prospects.
		if (int(q.get("gm", 0)) != 0) != q.has("stats_year") or not q.has("potential") or not ["RUCK", "MID", "DEF", "FWD"].has(str(q["role"])):
			all_ok = false
	_check(all_ok,
			"A club's listed players without a 2026 game are there, rated as prospects or on their last record, each with a position")
	var kept := 0
	for code in active:
		kept += (GameState.league_lists[code] as Array).size()
	_check(GameState.opening_draft and GameState.season == null and GameState.season_year == GameDB.DATA_SEASON
			and GameState.draft != null and GameState.draft.intake_mode,
			"Real lists open on the 2026 National Draft, in 2026, with no season played")
	var gone := 0
	var delisted := 0
	for code in active:
		for q in GameDB.club_list(code) + GameDB.club_additions(code):
			var kind := GameDB.departure_kind(q)
			if kind != "":
				gone += 1
				if kind != "retired":
					delisted += 1
	var freed := 0
	for q in GameState.free_agents:
		if GameDB.departure_kind(q) != "" and GameDB.departure_kind(q) != "retired":
			freed += 1
	_check(kept - (real_size - gone) == GameState.intake_assignments.size() and freed == delisted,
			"Each club keeps its list less the 2026 retirements and delistings; the delisted are free agents (%d gone)" % gone)
	# The 2026 trade period and free agency (data/club_moves_2026.csv): each
	# player who changed club is on his new club's list, once, and nowhere else.
	var moved_ok := 0
	var wrong := []
	for code in active:
		for q in GameState.league_lists[code] as Array:
			var mv: Dictionary = GameDB.club_move(q)
			if mv.is_empty():
				continue
			if str(q["club"]) == str(mv["to"]) and code == str(mv["to"]) and str(q.get("data_club", "")) == str(mv["from"]):
				moved_ok += 1
			else:
				wrong.append(str(q.get("real_name", "?")))
	_check(wrong.is_empty() and moved_ok == GameDB.club_moves.size() and moved_ok >= 30,
			"Everyone who changed club in the 2026 trade period is on his new list, once, and played 2026 for his old club (%d, wrong: %s)" % [moved_ok, str(wrong)])
	var pendlebury_at := ""
	for code in active:
		for q in GameState.league_lists[code] as Array:
			if str(q.get("real_name", "")) == "Scott Pendlebury":
				pendlebury_at = code
	_check(pendlebury_at == "GCS", "Pendlebury, traded to Gold Coast, opens on the Gold Coast list (%s)" % pendlebury_at)
	var order: Array = GameState.opening_order(active)
	var same := order.duplicate()
	same.sort()
	var want := active.duplicate()
	want.sort()
	_check(same == want, "The draft order is every founding club once (%d)" % order.size())
	# A national draftee needs room on the senior list (RookieList.SENIOR_SPOTS):
	# the coach takes the founding club with the most room.
	var me := ""
	for code in active:
		if me == "" or RookieList.draft_size(GameState.league_lists[code]) < RookieList.draft_size(GameState.league_lists[me]):
			me = code
	var vet: Dictionary = {}
	for q in GameDB.club_list(me):
		if GameDB.departure_kind(q) == "":
			vet = q
			break
	GameState.choose_real_club(me)
	_check(GameState.my_club == me and GameState.draft.user_club == me and GameState.has_career(),
			"Choosing a club takes its real list; the career can now be saved")
	_check(GameState.save_career() and GameState.load_career() and GameState.opening_draft
			and GameState.draft != null and GameState.draft.intake_mode and GameState.start_mode == "real",
			"A real-lists career saves and resumes mid-draft")
	GameState.close_first_offseason()   # trades first, then the draft, as the draft screen's Start runs them
	# A founding club whose real senior list is already full (38) takes no
	# national draftee in the opening draft: it passes.
	var full_before := PackedStringArray()
	for code in GameState.draft.existing_sizes:
		if int(GameState.draft.existing_sizes[code]) >= GameState.draft.senior_cap:
			full_before.append(str(code))
	var guard := 0
	while not GameState.draft.is_finished() and guard < 400:
		guard += 1
		if GameState.draft.is_user_turn():
			var board: Array = GameState.draft.board("", "", "", "overall", true)
			if board.is_empty() or not GameState.draft.pick(board[0]):
				break
	_check(GameState.draft.is_finished(), "The 2026 National Draft runs to the end")
	var full_picked := 0
	for h in GameState.draft.pick_history:
		if full_before.has(str(h["club"])):
			full_picked += 1
	_check(GameState.draft.senior_cap == RookieList.SENIOR_SPOTS and not full_before.has(me) and full_picked == 0,
			"A club with a full senior list passes the opening draft (%d full: %s)" % [full_before.size(), ", ".join(full_before)])
	_check(GameState.finish_intake_draft() and GameState.season != null and GameState.season_year == GameDB.START_YEAR
			and not GameState.opening_draft, "Finishing the draft starts the 2027 season")
	var rookies := 0
	for q in GameState.my_list:
		if int(q.get("drafted_year", 0)) == GameDB.DATA_SEASON and str(q.get("drafted_type", "")) == "national":
			rookies += 1
	_check(rookies >= 1, "Your 2026 draftees are on your 2027 list (%d)" % rookies)
	# The opening draft ticks no contract before 2027 starts, so its
	# father-son and NGA picks keep the plain rookie deal (row 86).
	var opening_ties := []
	for code in GameState.season.lists:
		for q in GameState.season.lists[code]:
			if int(q.get("drafted_year", 0)) == GameDB.DATA_SEASON and str(q.get("drafted_type", "")) in ["FS", "NGA"]:
				opening_ties.append(int(q.get("contract_years", 0)))
	# Ten are tied in the class (three of them, McCartney, Hodge and Boi, added
	# from the real draft); West Coast, at 43 of the 44, has room for one of its
	# three (RookieList.add_block), so eight are listed as ties and its other
	# two go through the open draft.
	_check(opening_ties.size() == 8 and opening_ties.all(func(y): return y == Contracts.ROOKIE_YEARS),
			"The 2026 class's eight listed father-son and NGA picks start 2027 with two seasons left (%s)" % str(opening_ties))
	var same_vet: Dictionary = {}
	for q in GameState.my_list:
		if str(q["id"]) == str(vet["id"]):
			same_vet = q
	_check(not same_vet.is_empty() and is_equal_approx(float(same_vet.get("age", 0.0)), float(vet.get("age", 0.0)))
			and int(Ovr.of(same_vet)) == int(Ovr.of(vet)),
			"Real players start 2027 as the data has them: nothing aged or developed twice")
	GameState.reset()
	_check(GameState.start_mode == "redraft" and not GameState.opening_draft, "A new career is a redraft unless chosen")


## Director, 2026-11-17: a generated player is copied from a real player of a season from
## 2012 to 2026 ("they arent based on players pre-2012", "every other year"), and each
## copied skill is moved by its own roll of up to 5% ("10% different ... to give a
## fingerprint", then "5%").
## The real 2027 lists (director, 2026-12-02: "there should be no draft AFTER
## the draft / just begin pre season with real life lists"): every man taken at
## the real 2026 National Draft opens on the club that took him, with his real
## pick; the prospects nobody took are passed over, and the career starts in
## the 2027 pre-season with no draft, no Rookie Draft and no 2026 off-season.
func _test_real_lists_after_draft() -> void:
	_check(GameDB.national_draft.size() == 65, "The real 2026 National Draft is loaded: 65 picks (%d)" % GameDB.national_draft.size())
	var missing := []
	for row in GameDB.national_draft:
		if str(row["kind"]) == "redrafted" or str(row["last"]) == "Knevitt":
			continue
		var found := false
		for q in GameDB.draftees:
			if GameDB.national_pick(q) == row:
				found = true
		if not found:
			missing.append("%s %s" % [row["first"], row["last"]])
	_check(missing.is_empty(), "Every real draftee is in the 2026 class (missing: %s)" % str(missing))
	GameState.reset()
	GameState.replay_seed = 4243
	GameState.real_after_draft = true
	GameState.begin_real_lists()
	var placed := 0
	var wrong := []
	var picks_seen := {}
	for code in GameState.league_lists:
		for q in GameState.league_lists[code] as Array:
			var row: Dictionary = GameDB.national_pick(q)
			if row.is_empty() or bool(q.get("generated", false)):
				continue
			placed += 1
			picks_seen[int(row["pick"])] = true
			if str(code) != str(row["club"]) or str(q["club"]) != str(row["club"]) \
					or int(q.get("drafted_pick", 0)) != int(row["pick"]):
				wrong.append("%s %s at %s pick %d" % [row["first"], row["last"], code, int(q.get("drafted_pick", 0))])
	_check(placed == 65 and picks_seen.size() == 65 and wrong.is_empty(),
			"All 65 real picks open on the club that took them, once, with their pick (%d placed, wrong: %s)" % [placed, str(wrong)])
	_check(GameState.draft.pool.is_empty() and GameState.draft.is_finished()
			and GameState.free_agents.all(func(q): return GameDB.national_pick(q).is_empty()),
			"No draft after the draft: the opening draft's pool is empty and no real draftee is a free agent (%d left)" % GameState.draft.pool.size())
	var passed := GameState.draftee_pool.filter(func(q): return int(q.get("draft_year", 0)) == 2026)
	_check(passed.size() > 0 and passed.all(func(q): return GameDB.national_pick(q).is_empty()),
			"The 2026 prospects nobody took are passed over, in the pool for a later draft (%d)" % passed.size())
	var who := {}
	for code in GameState.league_lists:
		for q in GameState.league_lists[code] as Array:
			if str(q.get("last", "")) in ["Knevitt", "Ugle-Hagan", "Cochrane", "Burrows"]:
				who[str(q["last"])] = str(code)
	_check(who.get("Knevitt", "") == "SYD" and who.get("Ugle-Hagan", "") == "GCS"
			and who.get("Cochrane", "") == "PAD" and who.get("Burrows", "") == "MEL",
			"Knevitt (delisted by Geelong) is a Swan, Ugle-Hagan back at Gold Coast, Cochrane at Port, Burrows at Melbourne (%s)" % str(who))
	# Everyone who joined a list after the draft (data/list_signings_2026.csv,
	# the clubs' lists as they stood on 28 Dec 2026): on the list that took
	# him, once, and neither a free agent nor a passed-over prospect.
	var signed: Array = GameDB.list_signings
	var found := {}
	var off := []
	for code in GameState.league_lists:
		for q in GameState.league_lists[code] as Array:
			var k: String = GameDB._look_key(q)
			for row in signed:
				if str(row["key"]) == k and not bool(q.get("generated", false)):
					found[k] = int(found.get(k, 0)) + 1
					if str(code) != str(row["club"]) or str(q["club"]) != str(row["club"]):
						off.append("%s %s at %s" % [row["first"], row["last"], code])
	var loose := (GameState.free_agents + GameState.draftee_pool).filter(func(q):
			return signed.any(func(row): return str(row["key"]) == GameDB._look_key(q)))
	_check(signed.size() == 47 and found.size() == signed.size() and found.values().all(func(n): return n == 1)
			and off.is_empty() and loose.is_empty(),
			"All 33 who joined a list after the draft and the 14 upgraded rookies open on it, once (%d of %d placed, wrong: %s, still loose: %d)" % [
				found.size(), signed.size(), str(off), loose.size()])
	var at := {}
	for code in GameState.league_lists:
		for q in GameState.league_lists[code] as Array:
			if str(q.get("real_name", "")) in ["Steely Green", "Bailey Banfield", "Cody Templeton", "Liam Jones",
					"Kai Parker", "Kobe McDonald"] and not bool(q.get("generated", false)):
				at[str(q["real_name"])] = q
	var green: Dictionary = at.get("Steely Green", {})
	var banfield: Dictionary = at.get("Bailey Banfield", {})
	_check(str(green.get("club", "")) == "RIC" and str(green.get("list_type", "")) == "rookie"
			and str(banfield.get("club", "")) == "ESS" and str(banfield.get("data_club", "")) == "FRE"
			and str(banfield.get("list_type", "")) == "rookie" and not banfield.has("released_by"),
			"Delisted and taken back: Steely Green on Richmond's rookie list, Bailey Banfield (Fremantle's) on Essendon's")
	var templeton: Dictionary = at.get("Cody Templeton", {})
	_check(str(templeton.get("club", "")) == "ADE" and str(templeton.get("list_type", "")) == "rookie"
			and str(templeton.get("drafted_type", "")) == "rookie" and int(templeton.get("drafted_pick", 0)) == 10
			and int(templeton.get("drafted_year", 0)) == 2026 and bool(templeton.get("draft_class", false)),
			"Cody Templeton, of the 2026 class, is Adelaide's Rookie Draft pick 10 (%s)" % str(templeton.get("club", "-")))
	var jones: Dictionary = at.get("Liam Jones", {})
	var parker: Dictionary = at.get("Kai Parker", {})
	_check(str(jones.get("club", "")) == "GCS" and str(jones.get("list_type", "")) == "cat_b"
			and int(jones.get("stats_year", 0)) == 2024 and str(parker.get("club", "")) == "BRL"
			and int(parker.get("drafted_pick", 0)) == 15 and not parker.has("stats_year")
			and str(at.get("Kobe McDonald", {}).get("club", "")) == "STK",
			"New to the game: Liam Jones on Gold Coast's list, rated on his 2024 season; Kai Parker, Brisbane's pick 15, as a prospect; Kobe McDonald a Saint")
	# The eight Category B rookies the clubs announced that DraftGuru's lists still lacked
	# on 28 Dec 2026 (Roarty and Carr signed before the draft, so they are list additions).
	var late := {"Kobe Williams": "ADE FWD", "Josh Edwards": "BRL RUCK", "Noah Byrne": "BRL MID", "Jai Leach": "CAR RUCK",
			"Finnbarr Roarty": "COL DEF", "Evan Boyle": "RIC DEF", "Patrick Carr": "RIC RUCK", "Cooper Craig-Peters": "WBD MID"}
	var late_at := {}
	for code in GameState.league_lists:
		for q in GameState.league_lists[code] as Array:
			var who_is := str(q.get("real_name", ""))
			if late.has(who_is) and not bool(q.get("generated", false)) and str(q.get("list_type", "")) == "cat_b":
				late_at[who_is] = "%s %s" % [code, q["role"]]
	_check(late_at == late, "The eight late Category B rookies are at their real clubs (%s)" % str(late_at))
	var nums_ok := true
	for code in GameState.league_lists:
		var seen := {}
		for q in GameState.league_lists[code] as Array:
			var n := int(q.get("num", 0))
			if n <= 0 or seen.has(n):
				nums_ok = false
			seen[n] = true
	_check(nums_ok, "Every list still has one guernsey number per player")
	# "the idea was every player has at least a locked bronze" (director, 17 Dec
	# 2026): every real man on a 2027 list holds a DNA.
	var no_dna := []
	var listed := 0
	for code in GameState.league_lists:
		for q in GameState.league_lists[code] as Array:
			if bool(q.get("generated", false)):
				continue
			listed += 1
			if (q.get("dna", []) as Array).is_empty():
				no_dna.append("%s %s (%s)" % [q.get("first", ""), q.get("last", ""), code])
	_check(listed > 700 and no_dna.is_empty(), "Every real man on a 2027 list holds at least one DNA (%d listed; none: %s)" % [
			listed, str(no_dna.slice(0, 8))])
	GameState.choose_real_club("MEL")
	_check(GameState.my_club == "MEL" and GameState.draft.user_club == "MEL" and GameState.first_offseason == 0
			and GameState.save_career() and GameState.load_career() and GameState.real_after_draft,
			"A real 2027 lists career has no 2026 off-season, and saves and resumes with the choice kept")
	# The club taken: straight to the 2027 pre-season on the lists as they stand.
	var started: bool = GameState.finish_intake_draft()
	var rd: Dictionary = GameState.rookie_draft
	var short := []
	var lo := 999
	var hi := 0
	for code in (GameState.season.lists if GameState.season != null else {}):
		var n := (GameState.season.lists[code] as Array).size()
		lo = mini(lo, n)
		hi = maxi(hi, n)
		if n < Contracts.min_list():
			short.append("%s %d" % [code, n])
	_check(started and not GameState.opening_draft and GameState.season_year == 2027 and GameState.season != null
			and bool(rd.get("done", false)) and (rd.get("picks", []) as Array).is_empty() and short.is_empty(),
			"The 2027 pre-season starts with no Rookie Draft, every list at least %d (lists %d to %d, short: %s)" % [
				Contracts.min_list(), lo, hi, str(short)])
	# The 14 rookies the clubs moved up for 2027 (director 2026-12-28, "Yes, move them all up"),
	# and with them every club inside the AFL's 2027 Category B rule.
	var up := {}
	for row in signed:
		if str(row["kind"]) == "upgraded":
			up[str(row["key"])] = true
	var seen_up := 0
	var still := []
	var outside := []
	var b_at := {}
	for code in (GameState.season.lists if GameState.season != null else {}):
		var arr: Array = GameState.season.lists[code]
		b_at[code] = RookieList.cat_b_count(arr)
		if not RookieList.cat_b_fits(arr):
			outside.append("%s %d" % [code, b_at[code]])
		for q in arr:
			if not bool(q.get("generated", false)) and up.has(GameDB._look_key(q)):
				seen_up += 1
				if RookieList.is_rookie(q):
					still.append("%s %s" % [code, q.get("real_name", "?")])
	_check(up.size() == 14 and seen_up == 14 and still.is_empty(),
			"All 14 upgraded rookies start 2027 on the senior list (%d found; still rookies: %s)" % [seen_up, str(still)])
	_check(RookieList.cat_b_spots() == 3 and b_at.size() == 18 and outside.is_empty(),
			"Every club starts inside the 2027 Category B rule (outside: %s; %s)" % [str(outside), str(b_at)])
	_check(int(b_at.get("BRL", 0)) == 2 and int(b_at.get("STK", 0)) == 2 and int(b_at.get("GWS", 0)) == 3 and int(b_at.get("RIC", 0)) == 3,
			"Brisbane and St Kilda start with two Category B rookies, GWS and Richmond with three (%s)" % str(b_at))
	GameState.real_after_draft = false
	GameState.replay_seed = 0


## RATING_REBUILD §4: a generated draftee is one of his line's types, each drawn as often
## as real first-season players of it were, and a class's level falls with the pick.
func _test_draftee_types() -> void:
	var seen := {}
	var by_band := {"1-5": [], "6-20": [], "21-40": [], "41+": []}
	var lines_ok := true
	var inside := true
	var n := 0
	for y in range(2031, 2041):
		for p in Prospects.generate_class(y, 777):
			n += 1
			var t := Prospects.type_named(str(p.get("type", "")))
			if t.is_empty() or str(t["line"]) != str(p["role"]):
				lines_ok = false
			elif not p.has("attr_bias") and not _in_type_envelope(p, t):
				inside = false
			seen[str(p.get("type", ""))] = int(seen.get(str(p.get("type", "")), 0)) + 1
			var r := int(p["draft_rank"])
			by_band["1-5" if r <= 5 else "6-20" if r <= 20 else "21-40" if r <= 40 else "41+"].append(int(Ovr.of(p)))
	_check(n > 400, "Ten classes are drawn (%d prospects)" % n)
	_check(lines_ok, "Every generated prospect is one of his line's types")
	_check(inside, "Every prospect but an international sits around his type's baseline at his pick")
	_check(seen.size() == Prospects.types().size(), "Every type turns up across ten classes (%s)" % str(seen))
	var med := []
	for b in ["1-5", "6-20", "21-40", "41+"]:
		var v: Array = by_band[b]
		v.sort()
		med.append(int(v[v.size() / 2]) if not v.is_empty() else 0)
	_check(med[0] > med[1] and med[1] > med[2] and med[2] > med[3],
			"Talent runs in rank order: median OVR by picks 1-5, 6-20, 21-40, 41+ is %s" % str(med))
	# Seeded by the prospect alone: the same class twice is the same class.
	var one: Array = Prospects.generate_class(2031, 777)
	var two: Array = Prospects.generate_class(2031, 777)
	_check(one.size() == two.size() and one[0]["attr"] == two[0]["attr"] and str(one[-1]["type"]) == str(two[-1]["type"]),
			"The same class is drawn the same way twice")


## Row 104 (4.Q10): generated players carry the special traits at the
## real players' rates. Eight seeded classes (career seed 9000 + year), each grown five
## seasons by the development rules. Hothead is the one rolled trait left (the old
## Football DNA, Contested bull among it, retired on 21 Dec 2026).
func _test_gen_traits_rates() -> void:
	# The 2026 lists as the game loads them: the hand-set OVR rows on (run_tests.sh plays
	# the suites without them), and none of the earlier tests' career changes.
	GameDB.reload()
	# Reference: real players with senior games (a list player projected from no senior
	# game got his temperament from the old formula, never a hothead).
	var real := []
	for c in GameDB.club_order:
		for p in GameDB.club_list(c):
			if not bool(p.get("generated", false)) and not bool(p.get("projected", false)):
				real.append(p)
	var listed_attr := {}
	for p in GameDB.list_additions:
		listed_attr[str(p["id"])] = (p["attr"] as Dictionary).duplicate()
	# Players with under 10 senior games are rated from their draft pick (projected), so
	# about 70 fewer count here than before that rule (director 2026-11-17).
	_check(real.size() > 590, "The real 2026 lists give the reference rates (%d players)" % real.size())
	var real_hot := 0
	for p in real:
		real_hot += 1 if Traits.of(p).has("hothead") else 0
	var drafted := []
	var grown := []
	for y in range(2027, 2035):
		for p in Prospects.generate_class(y, 9000 + y):
			drafted.append(p.duplicate(true))
			for k in range(1, 6):
				Prospects.age_player(p, y + k)
				Growth.play_games(p, 22)   # a season of ordinary games (Growth)
			grown.append(p)
	var hot := 0
	for i in range(drafted.size()):
		hot += 1 if Traits.of(grown[i]).has("hothead") else 0
	var on := {"n": drafted.size(), "hot": 100.0 * hot / grown.size(),
			"disc": [drafted[0]["attr"]["discipline"], drafted[1]["attr"]["discipline"]]}
	var rh := 100.0 * real_hot / real.size()
	_check(on["n"] > 300, "Eight classes are drawn (%d players)" % on["n"])
	_check(BalanceGate.held(absf(on["hot"] - rh) <= 2.5, "generated hothead rate vs real"),
			"Hotheads roll at the real rate: %.1f%% generated against %.1f%% real" % [on["hot"], rh])
	# The same seeds give the same prospects: the temperament draw is seeded per player.
	var again: Array = Prospects.generate_class(2027, 9000 + 2027)
	# Only generated players take the real rates: real-list players projected from no
	# senior game load the same every time, and a coach's Forge prospect is his own.
	var forge := {"first": "Gabe", "last": "Tester", "role": "MID", "height_cm": 184,
			"style": "inside", "strengths": ["contested"], "weaknesses": ["running"]}
	var forge_a: Dictionary = Prospects.make_custom(forge, 2027, 777)
	GameDB.reload()
	var same_listed := listed_attr.size() > 0
	for p in GameDB.list_additions:
		if not listed_attr.has(str(p.get("id", ""))) or p["attr"] != listed_attr[str(p["id"])] \
				or (bool(p.get("generated", false)) and not bool(p.get("user_created", false))):
			same_listed = false
	var forge_b: Dictionary = Prospects.make_custom(forge, 2027, 777)
	GameDB.reload()
	_check(same_listed, "The real-list players projected from no senior game are not generated and load unchanged (%d)" % listed_attr.size())
	_check(bool(forge_a.get("user_created", false)) and forge_a["attr"] == forge_b["attr"],
			"A coach's Forge prospect is his own and comes out the same every time")
	_check(again[0]["attr"]["discipline"] == on["disc"][0] and again[1]["attr"]["discipline"] == on["disc"][1],
			"A seeded class rolls the same temperaments every time")

## Row 114, Rebuild: the bottom club's three best walk out before the 2026
## National Draft, and once it is done they go to market among the rival clubs
## for 2027 (never with you, never back at the club they left), each signing on
## a deal that covers 2027. A rival needs a free senior spot to sign one
## (director 2026-11-10: a club with 38 seniors is blocked, no bumping a
## rookie), so a walkout no rival can fit stays a free agent. You take over the
## bottom club.
func _test_rebuild_walkouts_sign() -> void:
	GameState.reset()
	GameState.replay_seed = 4242
	GameState.challenge = {"kind": "rebuild"}
	GameState.begin_real_lists()
	GameState.choose_real_club(str(GameState.challenge.get("club", "")))
	var club := str(GameState.challenge.get("club", ""))
	var gone: Array = GameState.challenge.get("gone", [])
	_check(club != "" and GameState.my_club == club and gone.size() == 3,
			"Rebuild takes over the bottom club, three gone (%s, %d)" % [club, gone.size()])
	# Its off-season closes before the first pick, as the draft screen's
	# Start does (row 199): the clubs draft to the lists free agency left them.
	GameState.close_first_offseason()
	var guard := 0
	while GameState.draft != null and not GameState.draft.is_finished() and guard < 400:
		guard += 1
		if GameState.draft.is_user_turn():
			var board: Array = GameState.draft.board("", "", "", "overall", true)
			if board.is_empty() or not GameState.draft.pick(board[0]):
				break
	_check(GameState.finish_intake_draft() and GameState.season != null, "(setup) the 2026 National Draft finishes and 2027 starts")
	if GameState.season == null:
		GameState.reset()
		return
	var where := {}
	for code in GameState.season.lists:
		for q in GameState.season.lists[code]:
			where[str(q["id"])] = [str(code), q]
	var still := GameState.free_agents.filter(func(q): return gone.any(func(g): return str(g["id"]) == str(q["id"])))
	var placed := 0
	var wrong := []
	for g in gone:
		var at = where.get(str(g["id"]))
		if at == null:
			if not still.any(func(q): return str(q["id"]) == str(g["id"])):
				wrong.append("%s lost (on no list, not a free agent)" % str(g["id"]))
			continue
		if str(at[0]) == club or str(at[0]) == GameState.my_club or int(at[1].get("contract_years", 0)) < 1:
			wrong.append("%s at %s" % [str(g["id"]), str(at[0])])
			continue
		placed += 1
	_check(wrong.is_empty() and placed + still.size() == 3,
			"Each walkout signs with a rival club for 2027 or stays a free agent (%s)" % ", ".join(wrong))
	var over := []
	for g in gone:
		var at = where.get(str(g["id"]))
		if at != null and RookieList.senior_count(GameState.season.lists[str(at[0])]) > RookieList.SENIOR_SPOTS:
			over.append(str(at[0]))
	_check(over.is_empty(), "No club signs a walkout past %d seniors (%s)" % [RookieList.SENIOR_SPOTS, ", ".join(over)])
	if still.size() > 0:
		var room := []
		for code in GameState.season.lists:
			if str(code) != club and str(code) != GameState.my_club and RookieList.senior_spot_free(GameState.season.lists[code]):
				room.append(str(code))
		print("  rebuild: %d of 3 walkouts left in free agency; rivals with a senior spot: %s" % [still.size(), ", ".join(room)])
	GameState.reset()


## The draft is checked against the cap (director, 2026-11-25, "Hold room").
## Each club drafts into its room for next season: its cap, less dead cap and
## next season's payroll. A club with no room makes no pick; your pick is
## refused in words, and a club with no room may pass even short of the
## minimum. No club drafts past its room.
func _test_draft_checks_the_cap() -> void:
	_offseason_open()
	var me: String = GameState.my_club
	var clubs: Array = GameDB.active_clubs(GameState.season_year)
	var broke := str(clubs[0]) if str(clubs[0]) != me else str(clubs[1])
	# No tied (father-son, academy) draftees for the club with no room or for
	# us: a bid matched is a pick of its own, and matching one can spend ours.
	for p in GameState.draftee_pool:
		if str(p.get("tied_club", "")) in [broke, me]:
			p["tied_club"] = ""
	# Our pick comes up only with a senior list spot: the career this suite
	# shares can reach the draft with ours full, and free agents still sign as
	# it opens. Four spots spare.
	var mine: Array = GameState.season.lists[me]
	while RookieList.draft_size(mine) > RookieList.senior_spots() - 4:
		for i in range(mine.size() - 1, -1, -1):
			if not RookieList.is_rookie(mine[i]):
				mine.remove_at(i)
				break
	_check(GameState.begin_intake_draft(), "The draft opens")
	var draft: Draft = GameState.draft
	_check(draft.room_year == GameState.season_year + 1 and draft.club_room.size() == clubs.size() and clubs.size() >= 18,
			"Every club's room is counted, in next season's money (%d of %d, %d)" % [draft.club_room.size(), clubs.size(), draft.room_year])
	var differ := []
	for code in clubs:
		var want: int = GameState._trade_cap(str(code)) - Contracts.payroll(GameState.league_lists.get(code, []))
		if int(draft.club_room.get(str(code), -1)) != want:
			differ.append(str(code))
	_check(differ.is_empty(), "Each club's room is its cap less dead cap and next season's payroll (differ: %s)" % str(differ))
	# Its room is what it has spent tonight: nothing left for another pick.
	var broke_had := draft.count_for(broke)
	draft.club_room[broke] = int(draft.room_spent.get(broke, 0))
	draft.auto_until_user_turn()
	_check(draft.is_user_turn(), "Our pick comes up")
	if not draft.is_user_turn():
		return
	var spent := int(draft.room_spent.get(me, 0))
	var wage := draft.pick_wage()
	var p := {}
	for q in draft.pool:
		if not draft.picked.has(str(q["id"])) and not draft.too_old_for_user(q):
			p = q
			break
	var sizes_were: Variant = draft.existing_sizes.get(me, 0)
	draft.existing_sizes[me] = Contracts.min_list() - 5
	draft.club_room[me] = spent + wage - 1000
	var why := draft.pick_block_reason(p)
	_check(why == "Not enough cap room: pick %d is paid %s.\nWe have %s left." % [draft.pick_index + 1, Contracts.money(wage), Contracts.money(wage - 1000)],
			"A pick we have no room for is refused in words (%s)" % why)
	_check(draft.pass_block_reason() == "", "Short of the minimum with no room, we may pass (%s)" % draft.pass_block_reason())
	_check(draft.pick_for_me_passes(), "Pick for me passes when the cap has no room for the wage")
	draft.club_room[me] = spent + wage
	_check(not draft.pick_block_reason(p).contains("cap room"), "With the room, the pick is not refused for room (%s)" % draft.pick_block_reason(p))
	_check(draft.pass_block_reason() != "", "With the room, the minimum holds: no pass")
	draft.existing_sizes[me] = sizes_were
	draft.club_room[me] = 999999999
	for i in range(600):
		if draft.is_finished():
			break
		if draft.is_user_turn():
			draft.pick_for_me()
		else:
			draft.auto_until_user_turn()
	_check(draft.is_finished(), "The draft finishes")
	_check(draft.count_for(broke) == broke_had, "%s, with no room, made no pick after (%d before, %d after)" % [
			broke, broke_had, draft.count_for(broke)])
	var past := []
	for code in draft.club_room:
		if int(draft.room_spent.get(code, 0)) > int(draft.club_room[code]):
			past.append(str(code))
	_check(past.is_empty(), "No club drafts past its room (%s)" % str(past))


## The person, 2026-11-27 ("Why pick 19? That's not the draft pick Melbourne
## held going into this draft"): a career saved "Before the draft" runs the
## opening 2026 National Draft in its real order, each club with the picks it
## really held (traded and compensation picks included), and a pick a club used
## to match a bid on its own academy or father-son man comes up as made.
func _test_real_opening_picks() -> void:
	GameState.reset()
	GameState.replay_seed = 4244
	GameState.real_after_draft = false
	GameState.begin_real_lists()
	var d: Draft = GameState.draft
	var real_mel := []
	var real_ric := []
	for row in GameDB.national_draft:
		if str(row["club"]) == "MEL":
			real_mel.append(int(row["pick"]))
		if str(row["club"]) == "RIC":
			real_ric.append(int(row["pick"]))
	var mel := []
	var ric := []
	for i in range(d.pick_sequence.size()):
		if int(d.pick_rounds[i]) > 4:
			break
		if str(d.pick_sequence[i]) == "MEL":
			mel.append(i + 1)
		if str(d.pick_sequence[i]) == "RIC":
			ric.append(i + 1)
	_check(mel == real_mel and mel == [7, 15, 49, 52],
			"Melbourne hold the picks they really held: %s (real %s)" % [str(mel), str(real_mel)])
	_check(ric == real_ric, "Richmond's real picks, Port Adelaide's compensation pick among them: %s (real %s)" % [str(ric), str(real_ric)])
	_check(str(d.pick_origin[6]) == "PAD" and GameState.pick_owner_of(2026, 1, "PAD") == "MEL"
			and GameState.pick_story(2026, 1, "PAD").contains("Port Adelaide"),
			"Pick 7 is Port Adelaide's, traded to Melbourne, and the board says so (%s)" % GameState.pick_story(2026, 1, "PAD"))
	var comp: Dictionary = d.comp_at(7)
	_check(str(d.pick_sequence[7]) == "RIC" and str(comp.get("name", "")) == "Butters",
			"Pick 8 is the compensation pick for Butters, held by Richmond (%s)" % str(comp))
	GameState.choose_real_club("MEL")
	GameState.close_first_offseason()   # trades first, then the draft, as the draft screen's Start runs them
	d = GameState.draft
	var first: Dictionary = d.pick_history[0] if not d.pick_history.is_empty() else {}
	_check(bool(first.get("matched", false)) and str(first.get("club", "")) == "PAD" and int(first.get("pick", 0)) == 1
			and str(first.get("player_name", "")).contains("Cochrane"),
			"Pick 1 is Port Adelaide matching the bid on their academy man, made as the draft opens (%s)" % str(first))
	_check(d.is_user_turn() and d.pick_index == 6 and d.upcoming_picks("MEL", 4) == [7, 15, 49, 52],
			"Melbourne are on the clock at pick 7, then 15, 49 and 52 (%s)" % str(d.upcoming_picks("MEL", 4)))
	var guard := 0
	while not d.is_finished() and guard < 400:
		if d.is_user_turn():
			if not d.pick_for_me():
				d.user_pass()
		else:
			d.auto_until_user_turn()
		guard += 1
	var tied_twice := false
	for code in d.club_lists:
		for q in d.club_lists[code] as Array:
			if GameState.drafted_draftees.has(str(q["id"])):
				tied_twice = true
	_check(d.is_finished() and not tied_twice, "The draft runs to the end and no matched man is drafted twice")
	GameState.reset()
	# A Club Forge club in the league gets its one new-club pick, pick 3
	# (director, 2026-12-05: "Fewer picks, 5 drafts"); the real order runs around it.
	GameState.replay_seed = 4244
	_check(GameState.create_club({"name": "Port Melbourne", "short": "Borough", "code": "PMB",
			"location": "port-melbourne", "primary": "#1B3A8C", "secondary": "#C8102E",
			"accent": "#FFFFFF", "design": "hoops", "kit": "p/s/a"}) == "", "A Forge club is made")
	GameState.real_after_draft = false
	GameState.begin_real_lists()
	d = GameState.draft
	var pmb := []
	for i in range(14):
		if str(d.pick_sequence[i]) == "PMB":
			pmb.append(i + 1)
	_check(pmb == [3] and str(d.pick_sequence[0]) == "PAD",
			"With a Forge club, its one new-club pick is pick 3 and the real order runs around it (%s)" % str(pmb))
	GameState.reset()
