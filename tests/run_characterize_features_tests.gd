extends SceneTree
## godot --headless --path . --script tests/run_characterize_features_tests.gd
## Characterization tests (intake:testing-features, 2026-12-03): they pin what
## the game does today, not what it should do.
##   - RealFinals: where a Legacy season's finals are played (no test before).
##   - Potential's pure helpers and the 8-games rule its comment leans on.
##   - The Youth challenge's age helpers.
##   - Open findings F-044, F-049, F-052 and F-053 (docs/intake-findings.md):
##     each has a passing test of today's behaviour and a strict expected-fail
##     test of the intended one (_xfail). When a fix lands, the expected-fail
##     check fails and says so: delete the characterization test, and make the
##     intended one a plain _check.

var _state: Node
var _db: Node
var _checks := 0
var _failures: Array[String] = []
## Finding ids whose intended-behaviour check still fails, as expected.
var _xfails: Array[String] = []
const SUITE_SEED := 2041

var RF
var Pot
var Ch
var LR
var RL
var EB
var CL
var CP
var Rat
var TR


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	_state = root.get_node("GameState")
	_db = root.get_node("GameDB")
	RF = load("res://scripts/sim/RealFinals.gd")
	Pot = load("res://scripts/sim/Potential.gd")
	Ch = load("res://scripts/state/Challenge.gd")
	LR = load("res://scripts/state/LegacyRollover.gd")
	RL = load("res://scripts/state/RookieList.gd")
	EB = load("res://scripts/state/ExpansionBuild.gd")
	CL = load("res://scripts/sim/ClubLife.gd")
	CP = load("res://scripts/ui/ClubPage.gd")
	Rat = load("res://scripts/sim/Ratings.gd")
	TR = load("res://scripts/sim/TradeRequests.gd")
	_state.autosave_enabled = false
	_state.event_sheets = false
	_state.save_path = "user://test_characterize_features.save"
	_state.settings_path = "user://test_characterize_features_settings.cfg"
	# RealFinals
	_t("_test_real_finals_years")
	_t("_test_real_finals_rows")
	_t("_test_real_finals_no_history")
	_t("_test_real_finals_victorian_host")
	_t("_test_real_finals_interstate_host")
	_t("_test_real_finals_same_final_same_ground")
	_t("_test_real_finals_grounds_parity")
	_t("_test_real_finals_states_parity")
	# Potential
	_t("_test_ageing_age")
	_t("_test_retire_age")
	_t("_test_rehab_pull")
	_t("_test_recent_peak")
	_t("_test_pedigree_potential")
	_t("_test_history_seasons_have_eight_games")
	# Challenge
	_t("_test_youth_over_age")
	_t("_test_youth_block_reason")
	# Findings
	_t("_test_F044_foundation_rookie_stored_as_true_current")
	_t("_test_F044_foundation_rookie_is_category_a_intended")
	_t("_test_F044_saved_true_reads_as_category_a_intended")
	_t("_test_F049_sacked_card_says_two_seasons_current")
	_t("_test_F049_sacked_card_count_matches_board_intended")
	_t("_test_F052_youth_club_signs_over_24_in_first_season_current")
	_t("_test_F052_youth_club_signs_nobody_over_24_intended")
	await _t("_test_F053_club_page_heads_23_names_best_22_current")
	await _t("_test_F053_club_page_heading_matches_names_intended")
	_state.reset()
	_state.delete_saved_career()
	_state.replay_seed = 0
	print(Ran.line("Characterize features", self))
	print("Characterize features expected failures: %d (%s)" % [_xfails.size(), ", ".join(_xfails)])
	quit(0 if _failures.is_empty() else 1)


# ---------------------------------------------------------------------------
# RealFinals (scripts/sim/RealFinals.gd), read from data/legacy/finals.csv
# ---------------------------------------------------------------------------
## The table covers 1990 to 2025 and nothing either side.
func _test_real_finals_years() -> void:
	_check(RF.has_year(1990) and RF.has_year(2025), "RealFinals has 1990 and 2025")
	_check(not RF.has_year(1989) and not RF.has_year(2026), "RealFinals has no 1989 and no 2026")
	for y in range(1990, 2026):
		_check(RF.has_year(y), "RealFinals has %d" % y)


## A year's rows: 1990's seven (the drawn qualifying final and its replay
## both), week then date order, handed out as a copy.
func _test_real_finals_rows() -> void:
	var rows: Array = RF.for_year(1990)
	_check(rows.size() == 7, "1990 has seven finals rows, the replay included (%d)" % rows.size())
	var qf := rows.filter(func(r): return str(r["kind"]) == "QF")
	_check(qf.size() == 2 and str(qf[0]["home"]) == "COL" and str(qf[1]["home"]) == "COL",
			"1990's two qualifying-final rows are both Collingwood's (the replay)")
	var ordered := true
	for i in range(1, rows.size()):
		var a: Dictionary = rows[i - 1]
		var b: Dictionary = rows[i]
		if [int(a["week"]), str(a["date"])] > [int(b["week"]), str(b["date"])]:
			ordered = false
	_check(ordered, "1990's rows come week then date")
	rows[0]["ground"] = "Changed"
	rows.clear()
	var again: Array = RF.for_year(1990)
	_check(again.size() == 7 and str(again[0]["ground"]) == "Waverley Park",
			"for_year hands out a copy: changing it changes nothing (%s)" % str(again[0].get("ground", "")))
	_check(RF.for_year(2026).is_empty(), "A year without real finals gives no rows")


## No history: the Grand Final, and a year the table does not have.
func _test_real_finals_no_history() -> void:
	_check(RF.venue(2000, 4, "GF", "ESS", "MEL", "MCG") == "", "The Grand Final is never placed here (SeasonRules gf_venue)")
	_check(RF.venue(1989, 1, "QF1", "COL", "WCE", "Victoria Park") == "", "1989 has no real finals: keep the host's ground")
	_check(RF.venue(2030, 1, "QF1", "COL", "WCE", "MCG") == "", "2030 has no real finals: keep the host's ground")


## A Victorian host goes where Victorian clubs hosted that week: the final of
## its kind, else any that week; a club's own ground only for that club; the
## final's number wraps over the real ones.
func _test_real_finals_victorian_host() -> void:
	_check(RF.venue(1990, 1, "QF1", "COL", "WCE", "Victoria Park") == "Waverley Park", "1990 QF1, Collingwood: Waverley Park")
	_check(RF.venue(1990, 1, "QF", "COL", "WCE", "Victoria Park") == "Waverley Park", "A tag with no number is the first of its kind")
	_check(RF.venue(1990, 1, "EF1", "MEL", "HAW", "MCG") == "MCG", "1990 EF1, Melbourne: the MCG")
	_check(RF.venue(1990, 1, "EF3", "MEL", "HAW", "MCG") == "MCG", "1990 had one EF: EF3 wraps to it")
	_check(RF.venue(2013, 1, "QF2", "GEE", "FRE", "GMHBA Stadium") == "GMHBA Stadium",
			"2013 QF2, Geelong: Kardinia Park, the ground it really hosted at")
	_check(RF.venue(2013, 1, "QF2", "HAW", "SYD", "UTAS Stadium") == "MCG",
			"2013 QF2, Hawthorn: the MCG, never Geelong's own ground")
	_check(RF.venue(2013, 1, "QF1", "GEE", "SYD", "GMHBA Stadium") == "MCG",
			"2013 QF1, Geelong: the first Victorian-hosted QF that week, the MCG")
	_check(RF.venue(2020, 1, "QF1", "GEE", "PAD", "GMHBA Stadium") == "The Gabba",
			"2020: no QF hosted by a Victorian club, so that week's EF ground, the Gabba")
	_check(RF.venue(2021, 1, "EF1", "WBD", "ESS", "Marvel Stadium") == "York Park",
			"2021 EF1, the Bulldogs: York Park, as they really hosted")


## An interstate host stays home ("") unless that real final left home: the
## host itself taken elsewhere, or an interstate club brought to Victoria to
## play a Victorian one.
func _test_real_finals_interstate_host() -> void:
	_check(RF.venue(2021, 1, "EF1", "SYD", "GWS", "SCG") == "York Park", "2021 EF1, Sydney: Launceston, as it really was")
	_check(RF.venue(2021, 1, "EF2", "SYD", "GWS", "SCG") == "", "2021 EF2 was a Victorian club's: Sydney stays home")
	_check(RF.venue(2004, 3, "PF2", "BRL", "GEE", "The Gabba") == "MCG", "2004 PF2, Brisbane: the MCG")
	_check(RF.venue(2004, 3, "PF1", "BRL", "GEE", "The Gabba") == "", "2004 PF1 was at Port Adelaide's own ground: stay home")
	_check(RF.venue(1990, 2, "SF1", "WCE", "MEL", "Subiaco Oval") == "Waverley Park", "1990 SF1, West Coast: Waverley Park")
	_check(RF.venue(1990, 2, "SF1", "ADE", "MEL", "Football Park") == "Waverley Park",
			"An interstate host in a final played in Victoria against a Victorian club goes there")
	_check(RF.venue(1990, 2, "SF1", "ADE", "SYD", "Football Park") == "",
			"Against an interstate club it stays home")
	_check(RF.venue(1990, 1, "QF1", "ADE", "SYD", "Football Park") == "", "A real final a Victorian club hosted: stay home")
	_check(RF.venue(1990, 1, "QF3", "ADE", "MEL", "Football Park") == "", "A final number past the real ones: stay home")


## The same final gets the same ground whoever the away club is.
func _test_real_finals_same_final_same_ground() -> void:
	var seen := {}
	for away in ["FRE", "SYD", "COL", "WCE", "ADE"]:
		seen[RF.venue(2013, 1, "QF2", "GEE", away, "GMHBA Stadium")] = true
		seen[RF.venue(2004, 3, "PF2", "BRL", "GEE", "The Gabba") + "|b"] = true
	_check(seen.size() == 2 and seen.has("GMHBA Stadium") and seen.has("MCG|b"), "The away club never moves a final: %s" % str(seen.keys()))


## Parity: every ground in the finals file is a ground the game draws
## (data/grounds.json), and each ground has one in_vic value, 1 for the
## Victorian ones.
func _test_real_finals_grounds_parity() -> void:
	var gj: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/grounds.json"))
	var grounds: Dictionary = (gj as Dictionary).get("grounds", {}) if gj is Dictionary else {}
	_check(grounds.size() > 20, "data/grounds.json lists the grounds (%d)" % grounds.size())
	var in_vic := {}
	var n := 0
	for y in range(1990, 2026):
		for r in RF.for_year(y):
			n += 1
			var g := str(r["ground"])
			_check(grounds.has(g) or grounds.has(_db.ground_key(g)), "%d %s: %s is a ground the game knows" % [y, str(r["label"]), g])
			if not in_vic.has(g):
				in_vic[g] = {}
			(in_vic[g] as Dictionary)[str(r["in_vic"])] = true
	_check(n == 317, "The finals file has 317 rows (%d)" % n)
	for g in in_vic:
		_check((in_vic[g] as Dictionary).size() == 1, "%s has one in_vic value: %s" % [g, str((in_vic[g] as Dictionary).keys())])
	for g in ["MCG", "Waverley Park", "Marvel Stadium", "GMHBA Stadium"]:
		_check(in_vic.has(g) and (in_vic[g] as Dictionary).has("1"), "%s is marked in Victoria" % g)


## Parity: RealFinals.VIC_CLUBS and TradeRequests.CLUB_STATES agree on the
## Victorian clubs (Fitzroy, gone since 1996, is only in VIC_CLUBS).
func _test_real_finals_states_parity() -> void:
	var states: Dictionary = TR.CLUB_STATES
	var vic: Dictionary = RF.VIC_CLUBS
	_check(states.size() >= 18 and vic.size() == 11, "Both tables are filled (%d states, %d Victorian)" % [states.size(), vic.size()])
	for code in states:
		_check((str(states[code]) == "VIC") == vic.has(code), "%s: CLUB_STATES %s, in VIC_CLUBS %s" % [code, states[code], vic.has(code)])
	for code in vic:
		_check(states.has(code) or code == "FIT", "%s in VIC_CLUBS is a club CLUB_STATES knows (Fitzroy aside)" % code)


# ---------------------------------------------------------------------------
# Potential (scripts/sim/Potential.gd): pure helpers
# ---------------------------------------------------------------------------
## Fine Wine takes FINE_WINE_YEARS off the ageing age past 27, never below 27.
func _test_ageing_age() -> void:
	var fw: float = load("res://scripts/sim/Traits.gd").FINE_WINE_YEARS
	_check(is_equal_approx(fw, 3.0), "Fine Wine is three years (%s)" % fw)
	_check(is_equal_approx(Pot.ageing_age(26.0, true), 26.0), "At 26 Fine Wine changes nothing")
	_check(is_equal_approx(Pot.ageing_age(27.0, true), 27.0), "At 27 Fine Wine changes nothing")
	_check(is_equal_approx(Pot.ageing_age(29.0, true), 27.0), "At 29 Fine Wine reads 27, not 26")
	_check(is_equal_approx(Pot.ageing_age(32.0, true), 29.0), "At 32 Fine Wine reads 29")
	_check(is_equal_approx(Pot.ageing_age(32.0, false), 32.0), "Without Fine Wine the age stands")


## The retirement age: three years younger for a Fine Wine player; 26 with no age.
func _test_retire_age() -> void:
	_check(is_equal_approx(Pot.retire_age({"age": 33.0, "fine_wine": true}), 30.0), "Fine Wine at 33 retires as a 30-year-old")
	_check(is_equal_approx(Pot.retire_age({"age": 33.0, "generated": true}), 33.0), "A generated player is never Fine Wine")
	_check(is_equal_approx(Pot.retire_age({"generated": true}), 26.0), "No age reads as 26")


## The rehab pull: 0.9 to 30, eased 12% a year after, never below 40% of it.
func _test_rehab_pull() -> void:
	_check(is_equal_approx(Pot.rehab_pull(24.0), 0.9) and is_equal_approx(Pot.rehab_pull(30.0), 0.9), "0.9 up to 30")
	_check(is_equal_approx(Pot.rehab_pull(31.0), 0.9 * 0.88), "31: 0.792 (%s)" % Pot.rehab_pull(31.0))
	_check(is_equal_approx(Pot.rehab_pull(35.0), 0.9 * 0.4), "35: the floor, 0.36 (%s)" % Pot.rehab_pull(35.0))
	_check(is_equal_approx(Pot.rehab_pull(40.0), 0.36), "40: still the floor (%s)" % Pot.rehab_pull(40.0))


## The best season from peak_from_year on, eased 1.5 a year past 29; 0 with none.
func _test_recent_peak() -> void:
	var y: int = Pot.peak_from_year
	_check(y == 2023, "Recent seasons start at 2023 for the 2026 data (%d)" % y)
	var hist := [[y - 1, 90, 20], [y, 80, 20], [y + 1, 82, 15]]
	_check(is_equal_approx(Pot.recent_peak({"age": 29.0, "history": hist}), 82.0), "An older better season does not count: 82")
	_check(is_equal_approx(Pot.recent_peak({"age": 31.0, "history": hist}), 79.0), "At 31 the peak eases by 3: 79")
	_check(is_equal_approx(Pot.recent_peak({"age": 25.0, "history": [[y - 1, 90, 20]]}), 0.0), "Only old seasons: 0")
	_check(is_equal_approx(Pot.recent_peak({"age": 25.0}), 0.0), "No history: 0")


## A national-draft pick pulls a young player's ceiling toward 90 - 0.3 per
## pick after the first, half way at 19, none from 25.
func _test_pedigree_potential() -> void:
	var p := {"drafted_type": "national", "age": 19.0, "drafted_pick": 1}
	_check(is_equal_approx(Pot.pedigree_potential(p, 70.0), 80.0), "Pick 1 at 19: half way from 70 to 90 (%s)" % Pot.pedigree_potential(p, 70.0))
	var q := {"drafted_type": "national", "age": 22.0, "drafted_pick": 30}
	_check(is_equal_approx(Pot.pedigree_potential(q, 70.0), 70.0 + 11.3 * 0.25), "Pick 30 at 22: a quarter of the way to 81.3")
	_check(is_equal_approx(Pot.pedigree_potential({"drafted_type": "national", "age": 25.0, "drafted_pick": 1}, 70.0), 70.0), "No pull from 25")
	_check(is_equal_approx(Pot.pedigree_potential({"drafted_type": "rookie", "age": 19.0, "drafted_pick": 1}, 70.0), 70.0), "A rookie listing gets none")
	_check(is_equal_approx(Pot.pedigree_potential({"drafted_type": "national", "age": 19.0, "drafted_pick": 60}, 80.0), 80.0),
			"A ceiling under his potential leaves it alone")


## Parity: recent_peak says "8+ games" but does not check games; the history
## files hold only 8+ game seasons (tools/build_history.py MIN_SEASON_GAMES).
func _test_history_seasons_have_eight_games() -> void:
	var files := ["res://data/player_history_2026.csv", "res://data/legacy/1990/history_1990.csv",
			"res://data/legacy/2000/history_2000.csv", "res://data/legacy/2010/history_2010.csv",
			"res://data/legacy/2020/history_2020.csv"]
	for path in files:
		var f := FileAccess.open(path, FileAccess.READ)
		_check(f != null, "%s opens" % path)
		if f == null:
			continue
		var head := Array(f.get_csv_line())
		var col := head.find("seasons")
		var seasons := 0
		var short := []
		while not f.eof_reached():
			var line := f.get_csv_line()
			if col < 0 or line.size() <= col:
				continue
			for chunk in str(line[col]).split(";", false):
				var parts := chunk.split(":")
				if parts.size() != 3:
					continue
				seasons += 1
				if int(parts[2]) < 8:
					short.append(chunk)
		_check(seasons > 500 and short.is_empty(), "%s: %d seasons, none under 8 games %s" % [path, seasons, str(short.slice(0, 3))])


# ---------------------------------------------------------------------------
# Challenge (scripts/state/Challenge.gd): the Youth age rule
# ---------------------------------------------------------------------------
## Over 24 means 25 or older by whole years; draft picks never count.
func _test_youth_over_age() -> void:
	_check(not Ch.over_age({"age": 24.9}), "24.9 is not over 24")
	_check(Ch.over_age({"age": 25.0}), "25.0 is over 24")
	_check(not Ch.over_age({}), "Nobody is not over age")
	_check(not Ch.over_age({"pick": true, "age": 30.0}), "A draft pick is never over age")


## The Youth challenge's refusal, its tag and its limit; none without it.
func _test_youth_block_reason() -> void:
	var held: Variant = _state.challenge
	var p := {"id": "X1", "first": "Sam", "last": "Tester", "real_name": "Sam Tester", "age": 27.4}
	_state.challenge = {}
	_check(Ch.block_reason(_state, p) == "" and Ch.short_tag(_state, p) == "" and Ch.max_age(_state) == 0,
			"No challenge: nothing refused, no tag, no limit")
	_state.challenge = {"kind": "youth"}
	var why: String = Ch.block_reason(_state, p)
	_check(why.begins_with("Youth only: ") and why.ends_with(" is 27, and you cannot bring in a player over 24."),
			"Youth refuses a 27-year-old in words (%s)" % why)
	_check(Ch.short_tag(_state, p) == "Over 24" and Ch.max_age(_state) == 24, "Youth's tag and limit")
	_check(Ch.block_reason(_state, {"age": 24.9}) == "" and Ch.block_reason(_state, {"pick": true}) == "",
			"Youth lets in a 24-year-old and any draft pick")
	_state.challenge = held


# ---------------------------------------------------------------------------
# Findings
# ---------------------------------------------------------------------------
## A Legacy foundation player whose real list was "rookie", as
## LegacyRollover._new_player makes him.
func _foundation_rookie() -> Dictionary:
	return LR._new_player("FIT", 1991, 1, {"first": "Sam", "last": "Tester", "num": "40", "height_cm": "188",
			"dob": "1972-04-01", "list": "rookie", "role": "MID"})


# F-044: today he is stored as rookie_list true. RookieList's counts take him
# as Category A, but _least_worth(list, "A") (a rival's delisting) skips him.
func _test_F044_foundation_rookie_stored_as_true_current() -> void:
	var p := _foundation_rookie()
	_check(typeof(p.get("rookie_list")) == TYPE_BOOL and p.get("rookie_list") == true,
			"F-044: the foundation rookie is stored as true (%s)" % str(p.get("rookie_list")))
	_check(RL.is_rookie(p) and not RL.is_cat_b(p) and RL.cat_a_count([p]) == 1,
			"F-044: RookieList counts him as a Category A rookie")
	var a := p.duplicate(true)
	a["id"] = "FND_FIT_L1991_002"
	a["rookie_list"] = "A"
	_check(_state._least_worth([p], "A").is_empty(), "F-044: a rival's Category A delisting skips him")
	_check(str(_state._least_worth([p, a], "A").get("id", "")) == str(a["id"]),
			"F-044: beside a rookie stored as \"A\", that one is the only Category A candidate")
	_check(_state._least_worth([p], "").is_empty(), "F-044: nor is he a senior")


# F-044 intended: he is a Category A rookie to every reader, a rival's
# delisting included, stored as RookieList's header says ("A").
func _test_F044_foundation_rookie_is_category_a_intended() -> void:
	var p := _foundation_rookie()
	var picked: Dictionary = _state._least_worth([p], "A")
	_xfail("F-044", str(p.get("rookie_list", "")) == "A" and str(picked.get("id", "")) == str(p["id"])
			and RL.cat_a_count([p]) == 1 and not RL.is_cat_b(p),
			"a foundation rookie is stored as \"A\" and a rival's Category A delisting can pick him")


# F-044 intended (load): a save that already holds true reads back as "A".
func _test_F044_saved_true_reads_as_category_a_intended() -> void:
	_new_season()
	var state: Dictionary = (_state._save_state() as Dictionary).duplicate(true)
	var lists: Dictionary = state["season"]["lists"]
	var p: Dictionary = (lists["COL"] as Array)[0]
	var id := str(p["id"])
	p["rookie_list"] = true
	var ok: bool = _state._restore_career(state)
	var back := {}
	for q in _state.season.lists.get("COL", []):
		if str(q["id"]) == id:
			back = q
	_check(ok and not back.is_empty(), "F-044: the career restores with the player in it")
	# Today it reads back as stored (true); the intended load lifts it to "A".
	_xfail("F-044", str(back.get("rookie_list", "")) == "A",
			"a saved rookie_list true reads back as \"A\" (now %s)" % str(back.get("rookie_list", "")))


## A started real-lists Geelong career (2027), seeded.
func _new_season() -> void:
	_state.reset()
	_state.career_seed = SUITE_SEED
	_state.replay_seed = SUITE_SEED
	_state.start_season("GEE", _db.club_list("GEE"))


## The board's season-end judgement on a season Geelong finish last (as
## tests/test_club.gd builds it), with confidence 10 going in.
func _poor_season() -> void:
	_state.board["confidence"] = 10
	var season = _state.season
	var codes: Array = season.ladder.keys()
	codes.sort()
	codes.erase("GEE")
	codes.append("GEE")
	for i in range(codes.size()):
		var row: Dictionary = season.ladder[codes[i]]
		row["w"] = 20 - i
		row["l"] = 3 + i
		row["d"] = 0
		row["p"] = 23
		row["pf"] = 2400 - i * 20
		row["pa"] = 2000
	season.round_index = season.fixture.size()
	season.recalc_ladder()
	_state._board_season_end()


## Sacked on the default (Patient) board after three poor seasons, with the
## clubs that have a job open dealt as a career deals them; the Hub's sacked
## card for it.
func _sacked_card_text() -> Array:
	_new_season()
	_state.board_patience = "patient"
	_state.board["goal"] = {"key": "top4", "text": "Finish in the top four", "pos": 0}
	for _i in 3:
		_poor_season()
	var arcs = load("res://scripts/sim/CoachArcs.gd")
	var moves = load("res://scripts/state/ClubMoves.gd")
	_state.coach_arcs = arcs.ensure(_state.coach_arcs)
	var st: Dictionary = _state.coach_arcs
	st["sack"] = {"from": "GEE", "year": int(_state.season_year), "heir": ""}
	st["offers"] = moves._jobs_after_sack(_state, st)
	var hub: Control = load("res://scripts/ui/HubScene.gd").new()
	var card: Control = hub._sacked_card()
	var texts := []
	for l in card.find_children("*", "Label", true, false):
		texts.append((l as Label).text)
	card.free()
	hub.free()
	return texts


# F-049: on the Patient board (the default) the sack comes on the third poor
# season, and the poor seasons need not run back to back; the card still says
# two seasons and talks of goals.
func _test_F049_sacked_card_says_two_seasons_current() -> void:
	var patient: Dictionary = load("res://scripts/sim/DifficultyDials.gd").step("board_patience", "patient")
	# Poor, then a missed goal with confidence above the line, then poor, poor.
	var e1: Dictionary = CL.season_end(10, false, false, 0, patient)
	var e2: Dictionary = CL.season_end(50, false, bool(e1["warned"]), int(e1["poor_seasons"]), patient)
	var e3: Dictionary = CL.season_end(10, false, bool(e2["warned"]), int(e2["poor_seasons"]), patient)
	var e4: Dictionary = CL.season_end(10, false, bool(e3["warned"]), int(e3["poor_seasons"]), patient)
	_check(int(e2["poor_seasons"]) == 1 and not bool(e3["sacked"]) and bool(e3["warned"]) and bool(e4["sacked"])
			and int(e4["poor_seasons"]) == 3,
			"F-049: a missed goal above the line keeps the count; the third poor season, in the fourth year, sacks")
	var texts := _sacked_card_text()
	_check(_state.is_sacked() and int(_state.board.get("poor_seasons", 0)) == 3,
			"F-049: the Patient board sacked Geelong's coach after three poor seasons (%d)" % int(_state.board.get("poor_seasons", 0)))
	var line := ""
	for t in texts:
		if str(t).contains("Your time at"):
			line = str(t)
	_check(line.begins_with("Two seasons short of the board's goals. Your time at %s is over." % _db.club_name("GEE")),
			"F-049: the card says two seasons short of the goals (%s)" % line)


# F-049 intended: the card's reason does not give a count the board did not
# use. A fix that says three, or drops the count, passes.
func _test_F049_sacked_card_count_matches_board_intended() -> void:
	var texts := _sacked_card_text()
	var line := ""
	for t in texts:
		if str(t).contains("Your time at") or str(t).contains("short of"):
			line = str(t)
	_check(int(_state.board.get("poor_seasons", 0)) == 3, "F-049: the board counted three poor seasons")
	_xfail("F-049", line != "" and not line.contains("Two seasons"), "the sacked card does not say two seasons after three (%s)" % line)


## Geelong's coach under the Youth challenge, Geelong standing in for a new
## club in its first season (its entry year set to this season, the package
## on), and a rival's 27-year-old out of contract placed as a target the way
## LegacyRollover.canon_offseason places one (canon: his club's keep-or-let-go
## call is skipped, so only the challenge is under test). Then the real
## ExpansionBuild.resolve. Returns [player, target].
func _youth_first_season_target() -> Array:
	_new_season()
	_state.challenge = {"kind": "youth"}
	var year := int(_state.season_year)
	_db.set_enter_year("GEE", year)
	# Tasmania build this season too: their approaches are not under test.
	for code in EB.building(_state):
		(EB.state(_state, code)["approached"] as Array).append(year)
	var st: Dictionary = EB.state(_state, "GEE")
	st["package"] = true
	(st["approached"] as Array).append(year)
	var mine: Array = _state.season.lists["GEE"]
	var guard := 0
	while not RL.senior_spot_free(mine) and guard < 20:
		guard += 1
		var seniors: Array = RL.seniors(mine)
		mine.erase(seniors[seniors.size() - 1])
	var min_list: int = load("res://scripts/sim/Contracts.gd").min_list()
	# A rival above the list minimum (a club at it loses nobody): the first by code.
	var rival := ""
	var codes: Array = _state.season.lists.keys()
	codes.sort()
	for code in codes:
		if str(code) != "GEE" and rival == "" and (_state.season.lists[code] as Array).size() > min_list:
			rival = str(code)
	var p: Dictionary = (_state.season.lists[rival] as Array)[5] if rival != "" else {}
	p["age"] = 27.0
	p["contract_years"] = 1
	for k in ["retiring", "resigned", "real_end", "play_on"]:
		p.erase(k)
	var t := {"id": str(p.get("id", "")), "club": rival, "year": year, "name": "x", "status": "asked", "canon": true}
	(st["targets"] as Array).append(t)
	var rival_size := (_state.season.lists.get(rival, []) as Array).size()
	_check(EB.first_season(_state).has("GEE") and RL.senior_spot_free(mine) and Ch.block_reason(_state, p) != ""
			and EB._available(_state, p) and rival_size > min_list and (st["signings"] as Array).is_empty(),
			"F-052 set-up: Geelong are a first-season club with a spot, he is available, and the challenge refuses him (first %s, spot %s, available %s, %s %d over %d)"
			% [EB.first_season(_state).has("GEE"), RL.senior_spot_free(mine), EB._available(_state, p), rival, rival_size, min_list])
	EB.resolve(_state)
	_db.set_enter_year("GEE", _db.data_enter_year("GEE"))
	return [p, t]


# F-052: nothing in ExpansionBuild asks Challenge.block_reason, so the
# coach's new club signs a 27-year-old under the Youth challenge.
func _test_F052_youth_club_signs_over_24_in_first_season_current() -> void:
	var got := _youth_first_season_target()
	var p: Dictionary = got[0]
	var t: Dictionary = got[1]
	var joined := (_state.season.lists["GEE"] as Array).has(p)
	_check(str(t["status"]) == "joined" and joined and str(p.get("club", "")) == "GEE",
			"F-052: a 27-year-old joins the Youth challenge's club (%s)" % str(t["status"]))
	_state.challenge = {}


# F-052 intended: no player the challenge refuses joins the coach's club
# through a new club's approaches. This asserts at resolve with a placed
# target, so it passes for a fix in resolve, _settle or _sign. A fix only in
# approach (the finding's recommendation) would still fail it: a placed target,
# as LegacyRollover.canon_offseason places one, never passes through approach.
func _test_F052_youth_club_signs_nobody_over_24_intended() -> void:
	var got := _youth_first_season_target()
	var p: Dictionary = got[0]
	var t: Dictionary = got[1]
	var joined := (_state.season.lists["GEE"] as Array).has(p)
	_xfail("F-052", not joined and str(t["status"]) != "joined",
			"a Youth challenge's first-season club signs nobody over 24 (status %s)" % str(t["status"]))
	_state.challenge = {}


## The club page's best side for `code`: [heading text, names listed].
func _club_page_side(code: String) -> Array:
	var host := Control.new()
	host.size = Vector2(412, 915)
	root.add_child(host)
	var page: Control = CP.open(host, code)
	await process_frame
	var heading := ""
	for l in page.find_children("*", "Label", true, false):
		var s := (l as Label).text
		if s.begins_with("Best ") or s.begins_with("Your best "):
			heading = s
	var names := 0
	var side: Node = page.find_child("BestSide", true, false)
	if side != null:
		for r in side.get_children():
			if r is RichTextLabel:
				names += (r as RichTextLabel).text.count("[url=")
	host.queue_free()
	await process_frame
	return [heading, names]


# F-053: the page heads the side "Best 22" / "Your best 22" over the
# match-day 23 (18 on the ground and Ratings.bench() on the bench).
func _test_F053_club_page_heads_23_names_best_22_current() -> void:
	_new_season()
	var want: int = 18 + int(Rat.bench())
	_check(want == 23, "The game's side is 18 plus a bench of 5 (%d)" % want)
	var theirs: Array = await _club_page_side("MEL")
	_check(str(theirs[0]) == "Best 22" and int(theirs[1]) == want,
			"F-053: a rival's page heads %d names \"%s\"" % [int(theirs[1]), str(theirs[0])])
	var ours: Array = await _club_page_side("GEE")
	_check(str(ours[0]) == "Your best 22" and int(ours[1]) == want,
			"F-053: your page heads %d names \"%s\"" % [int(ours[1]), str(ours[0])])


# F-053 intended: a number in the heading, if it has one, is the number of
# names listed under it, on a rival's page and your own.
func _test_F053_club_page_heading_matches_names_intended() -> void:
	_new_season()
	var fine := true
	var seen := []
	for code in ["MEL", "GEE"]:
		var got: Array = await _club_page_side(code)
		seen.append("%s: %s over %d" % [code, got[0], got[1]])
		var re := RegEx.create_from_string("\\d+")
		var m := re.search(str(got[0]))
		if str(got[0]) == "" or int(got[1]) == 0 or (m != null and int(m.get_string()) != int(got[1])):
			fine = false
	_xfail("F-053", fine, "the heading's number matches the names listed (%s)" % "; ".join(seen))


# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------
func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
		push_error(message)


## A strict expected failure: passes while the intended behaviour of finding
## `id` still does not hold; fails, by name, once it does.
func _xfail(id: String, intended_holds: bool, message: String) -> void:
	_check(not intended_holds, "%s: intended behaviour now holds (%s); delete its characterization test and make this a plain check" % [id, message])
	if not intended_holds:
		_xfails.append(id)


const Ran := preload("res://tests/functions_ran.gd")
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)
