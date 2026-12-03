extends RefCounted
## Injuries: a realistic rate over a season, durability lowers the chance,
## an injured player misses his club's matches and comes back when healed,
## and everyone heals over the off-season. Run through tests/run_injuries_tests.gd.

var failures: Array[String] = []
var checks := 0

## Every season and draft here is seeded (C15): a clock seed makes a different
## league each run.
const SUITE_SEED := 2027
const BalanceGate := preload("res://tests/balance_gate.gd")


func run() -> void:
	failures.clear()
	checks = 0
	GameState.replay_seed = SUITE_SEED
	GameDB.reload()
	_t("_test_durability_matters")
	_t("_test_season_rate_and_absence")
	_t("_test_heal_at_rollover")
	_t("_test_concussion")
	_t("_test_suspension")
	_t("_test_tribunal_challenge")
	_t("_test_tribunal_fines")
	_t("_test_played_and_simulated_alike")
	_t("_test_no_second_roll")
	GameState.replay_seed = 0
	print(Ran.line("Injuries", self))


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)

## Runs one test function; it must make at least one check (tests/functions_ran.gd).
const Ran := preload("res://tests/functions_ran.gd")
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func _test_durability_matters() -> void:
	var tough := {"attr": {"durability": 95}}
	var fragile := {"attr": {"durability": 25}}
	_check(Injuries.chance(tough) < Injuries.chance(fragile) * 0.6,
			"High durability roughly halves the injury chance")


## The season's injury rate is the odds MatchSim rolls (one Injuries.roll per
## man in the 23, _plan_injuries), so it is worked out from those odds for
## every club's side, not counted over a season of matches. The rest are
## rules, watched over the first rounds of a seeded season: an injured man
## misses his club's matches, each club match he misses heals him a week, and
## every concussion keeps him out at least two.
const RATE_ROUNDS := 3


func _test_season_rate_and_absence() -> void:
	GameState.reset()
	GameState.start_season("GEE", GameDB.club_list("GEE"))
	# The rate: the expected new injuries per side per game, every club's 23.
	var clubs := 0
	var full_sides := 0
	var expected := 0.0
	for code in GameState.season.lists:
		var side := Ratings.select_side(GameState.season.lists[code], {})
		for p in (side["ground"] as Array) + (side["bench"] as Array):
			expected += Injuries.chance(p)
		# A side is the 23: 18 on the ground and five on the bench (Ratings.INTERCHANGE).
		if (side["ground"] as Array).size() == 18 and (side["bench"] as Array).size() == 5:
			full_sides += 1
		clubs += 1
	_check(clubs == 18 and full_sides == 18, "Every club picks a side (%d of %d clubs pick 23)" % [full_sides, clubs])
	var rate := expected / float(maxi(1, clubs))
	_check(BalanceGate.held(rate > 0.35 and rate < 1.3, "injury rate per side per game"),
			"About one new injury per side per game (%.2f expected)" % rate)
	# The absence and the healing, round by round.
	var missed_ok := true
	var healed_ok := true
	var absences := 0
	var healed := 0
	var concussions := 0
	var concussion_ok := true
	var landed := 0
	for _r in range(RATE_ROUNDS):
		var out := {}   # id -> [club, weeks] for everyone injured before the round
		for code in GameState.season.lists:
			for p in Injuries.injured(GameState.season.lists[code]):
				out[str(p["id"])] = [str(code), int(p["injury_weeks"])]
		GameState.advance()
		var played_clubs := {}
		for res in GameState.last_results:
			for side in range(2):
				var code := str(res["home"] if side == 0 else res["away"])
				played_clubs[code] = true
				for r in res["roster"][side]:
					if out.has(str(r["id"])):
						missed_ok = false
		for id in out:
			if not played_clubs.has(str(out[id][0])):
				continue
			absences += 1
			var now := {}
			for p in GameState.season.lists[str(out[id][0])]:
				if str(p["id"]) == id:
					now = p
			if int(now.get("injury_weeks", 0)) != int(out[id][1]) - 1:
				healed_ok = false
			if int(now.get("injury_weeks", 0)) == 0:
				healed += 1
		for inj in GameState.last_injuries:
			landed += 1
			if str(inj["kind"]) == "concussion":
				concussions += 1
				if int(inj["weeks"]) < Injuries.CONCUSSION_MIN:
					concussion_ok = false
	_check(landed > 0 and absences > 0, "Injuries landed and were missed (%d injuries, %d absences)" % [landed, absences])
	_check(missed_ok, "An injured player misses his club's matches")
	_check(healed_ok and healed > 0, "Each club match he misses heals him a week (%d back)" % healed)
	# Every concussion the dice can make is at least two matches: thousands of
	# rolls of a fragile man, the roll MatchSim plans each injury with.
	var rng := RandomNumberGenerator.new()
	rng.seed = 5150
	var fragile := {"attr": {"durability": 1}}
	var rolled := 0
	for i in range(20000):
		var inj := Injuries.roll(rng, fragile)
		if str(inj.get("kind", "")) == "concussion":
			rolled += 1
			concussion_ok = concussion_ok and int(inj["weeks"]) >= Injuries.CONCUSSION_MIN
	_check(rolled > 0 and concussion_ok,
			"Every concussion is at least two matches (%d rolled, %d in the season)" % [rolled, concussions])


func _test_heal_at_rollover() -> void:
	GameState.reset()
	GameState.start_season("ADE", GameDB.club_list("ADE"))
	# Five men hurt at every club, the long-term kind still out next year;
	# the season is skipped to its end (no match is under test here).
	var hurt := 0
	for code in GameState.season.lists:
		for p in (GameState.season.lists[code] as Array).slice(0, 5):
			p["injury_weeks"] = 9
			p["injury_kind"] = "knee"
			hurt += 1
	_check(hurt >= 18 * 5 and Injuries.injured(GameState.my_list).size() == 5,
			"Every club goes into the off-season with men hurt (%d)" % hurt)
	GameState.season.round_index = GameState.season.fixture.size()
	_check(GameState.start_next_season(), "The season rolls over")
	var any := 0
	for code in GameState.season.lists:
		any += Injuries.injured(GameState.season.lists[code]).size()
	_check(any == 0, "Everyone heals over the off-season")


## A concussion keeps him out for two matches: no early return, no naming
## him in the side, the same rule for every club, and it survives a save.
func _test_concussion() -> void:
	GameState.reset()
	GameState.autosave_enabled = false
	GameState.save_path = "user://test_concussion.save"
	GameState.start_season("GEE", GameDB.club_list("GEE"))
	var p: Dictionary = GameState.my_list[0]
	p["injury_weeks"] = 2
	p["injury_kind"] = "concussion"
	_check(Injuries.concussion_text(p) == "Concussion — 2 matches", "Out two matches reads as a concussion")
	# Named in the centre square, he still does not play.
	var named := {"MID": [str(p["id"])]}
	var side := Ratings.select_side(GameState.my_list, named)
	var plays := false
	for g in (side["ground"] as Array) + (side["bench"] as Array):
		if str(g["id"]) == str(p["id"]):
			plays = true
	_check(not plays, "Naming a concussed player does not get him on the ground")
	_check(GameState.save_career() and GameState.load_career(), "The career saves and loads")
	var back := GameState.list_player(str(p["id"]))
	_check(int(back.get("injury_weeks", 0)) == 2 and str(back.get("injury_kind", "")) == "concussion",
			"A concussion survives a save, matches to miss and all")
	Injuries.tick([back])
	_check(not Ratings.available(back) and Injuries.concussion_text(back) == "Concussion — 1 match",
			"After one match he still has one to miss")
	Injuries.tick([back])
	_check(Ratings.available(back) and Injuries.concussion_text(back) == "",
			"After two matches he is available again")
	GameState.delete_saved_career()


## A suspension is match-based availability just like the fixture needs:
## same rule for AI/human selection, survives save/load, and counts down only
## when the club plays.
func _test_suspension() -> void:
	GameState.reset()
	GameState.autosave_enabled = false
	GameState.save_path = "user://test_suspension.save"
	GameState.start_season("GEE", GameDB.club_list("GEE"))
	var p: Dictionary = GameState.my_list[0]
	var id := str(p["id"])
	var report := {"side": 0, "id": id, "name": GameDB.player_display_name(p),
			"victim_id": "v", "victim_name": "Victim", "reason": "rough conduct",
			"outcome": "suspension", "weeks": 2}
	GameState._process_discipline([{"home": "GEE", "away": "COL", "reports": [report]}])
	_check(int(p.get("suspension_weeks", 0)) == 2 and not Ratings.available(p),
			"A two-match MRO suspension makes the player unavailable immediately")
	var named := {"MID": [id]}
	var side := Ratings.select_side(GameState.my_list, named)
	var selected := false
	for q in (side["ground"] as Array) + (side["bench"] as Array):
		selected = selected or str(q["id"]) == id
	_check(not selected, "Naming a suspended player cannot bypass the suspension")
	var lines := GameState.my_mro_lines()
	_check(not lines.is_empty() and str(lines[0]).contains("2 matches"),
			"The round review reports the MRO suspension in football language")
	_check(GameState.save_career() and GameState.load_career(),
			"A career with a suspension saves and reloads")
	var back := GameState.list_player(id)
	_check(int(back.get("suspension_weeks", 0)) == 2 and not Ratings.available(back),
			"The suspension survives save/load with its matches remaining")
	GameState._process_discipline([{"home": "GEE", "away": "COL", "reports": []}])
	_check(int(back.get("suspension_weeks", 0)) == 1 and not Ratings.available(back),
			"After one club match, one match of the suspension remains")
	GameState._process_discipline([{"home": "GEE", "away": "COL", "reports": []}])
	_check(Ratings.available(back) and int(back.get("suspension_weeks", 0)) == 0,
			"After the second club match the player is available again")
	GameState.delete_saved_career()


## Tribunal challenges are one-shot and deterministic. An MRO sanction
## makes the player Brownlow-ineligible while votes remain elsewhere; a
## successful challenge clears both the sanction and that ineligibility.
func _test_tribunal_challenge() -> void:
	GameState.reset()
	GameState.autosave_enabled = false
	GameState.start_season("GEE", GameDB.club_list("GEE"))
	var cleared: Dictionary = GameState.my_list[0]
	var cleared_id := str(cleared["id"])
	var success_report := {"side": 0, "id": cleared_id, "name": GameDB.player_display_name(cleared),
			"victim_id": "v1", "victim_name": "Victim", "reason": "rough conduct",
			"outcome": "suspension", "weeks": 1, "tribunal_roll": 0.0, "challenged": false}
	GameState._process_discipline([{"home": "GEE", "away": "COL", "reports": [success_report]}])
	_check(bool(cleared.get("brownlow_ineligible", false)) and not Ratings.available(cleared),
			"An MRO suspension immediately makes the player unavailable and Brownlow-ineligible")
	var pending := GameState.pending_mro_challenges()
	_check(pending.size() == 1 and str(pending[0].get("case", "")) != "",
			"A live MRO sanction exposes one Tribunal challenge with a case assessment")
	# C1 (row T1.R26, director 2026-11-10): the case states its real odds
	# and the cost of losing it.
	var gate: Array = GameState.tribunal_gate(pending[0])
	_check(str(gate[0]) == "Gain: 34% chance he's cleared: no suspension, and Brownlow-eligible again"
			and str(gate[1]) == "Consequence: if it fails (66%), the board's confidence drops 5%",
			"The Tribunal case says its odds and what losing costs (%s / %s)" % gate)
	GameState.board["confidence"] = 60
	var win := GameState.challenge_mro(cleared_id)
	_check(GameState.board_confidence() == 60, "Winning at the Tribunal costs the board nothing")
	_check(bool(win.get("success", false)) and Ratings.available(cleared)
			and not bool(cleared.get("brownlow_ineligible", false)),
			"A successful Tribunal challenge clears the ban and restores Brownlow eligibility")
	_check(GameState.pending_mro_challenges().is_empty(),
			"A Tribunal sanction cannot be challenged twice")
	_check(str(win.get("stage", "")) == "tribunal" and int(win.get("weeks_before", -1)) == 1
			and int(win.get("weeks_after", -1)) == 0 and is_equal_approx(float(win.get("odds", 0.0)), 0.34)
			and bool(win.get("brownlow_ok", false)) and str(win.get("club", "")) == "GEE"
			and str(win.get("risked", "")).contains("5%") and str(win.get("paid", "")) == "nothing",
			"A won challenge reports the ban before (1) and after (0), the odds, Brownlow and the cost for its sheet")

	var upheld: Dictionary = GameState.my_list[1]
	var upheld_id := str(upheld["id"])
	var fail_report := {"side": 0, "id": upheld_id, "name": GameDB.player_display_name(upheld),
			"victim_id": "v2", "victim_name": "Victim", "reason": "rough conduct",
			"outcome": "suspension", "weeks": 2, "tribunal_roll": 0.99, "appeal_roll": 0.0,
			"challenged": false, "appealed": false}
	GameState._process_discipline([{"home": "GEE", "away": "COL", "reports": [fail_report]}])
	var loss := GameState.challenge_mro(upheld_id)
	_check(GameState.board_confidence() == 55,
			"Losing at the Tribunal drops the board's confidence 5 (%d)" % GameState.board_confidence())
	_check(not bool(loss.get("success", true)) and int(upheld.get("suspension_weeks", 0)) == 2
			and bool(upheld.get("brownlow_ineligible", false)),
			"A failed Tribunal challenge leaves the original ban and Brownlow ineligibility intact")
	_check(int(loss.get("weeks_before", -1)) == 2 and int(loss.get("weeks_after", -1)) == 2
			and is_equal_approx(float(loss.get("next_odds", -1.0)), 0.10)
			and not bool(loss.get("brownlow_ok", true))
			and str(loss.get("paid", "")) == "the board's confidence, down 5%",
			"A lost challenge reports the ban unchanged at 2, Brownlow lost, the appeal's odds and the board's 5% for its sheet")
	var appeal_pending := GameState.pending_mro_challenges()
	_check(appeal_pending.size() == 1 and str(appeal_pending[0].get("stage", "")) == "appeal",
			"A failed Tribunal suspension can be taken once to the Appeals Board")
	if appeal_pending.size() == 1:
		var ag: Array = GameState.tribunal_gate(appeal_pending[0])
		_check(str(ag[0]).begins_with("Gain: 10% chance") and str(ag[1]).contains("(90%)"),
				"The appeal states the Appeals Board's narrower odds (%s)" % ag[0])
	var appeal := GameState.appeal_mro(upheld_id)
	_check(bool(appeal.get("success", false)) and Ratings.available(upheld)
			and not bool(upheld.get("brownlow_ineligible", false)),
			"A successful appeal overturns the suspension and restores Brownlow eligibility")
	_check(str(appeal.get("stage", "")) == "appeal" and int(appeal.get("weeks_after", -1)) == 0
			and float(appeal.get("next_odds", 0.0)) < 0.0,
			"A won appeal reports the ban cleared and no further hearing")
	_check(GameState.pending_mro_challenges().is_empty(),
			"A resolved Appeals Board case cannot be appealed twice")


	var prior: Dictionary = GameState.my_list[2]
	var prior_id := str(prior["id"])
	prior["brownlow_ineligible_cases"] = ["earlier-case"]
	prior["brownlow_ineligible"] = true
	var later_report := {"side": 0, "id": prior_id, "name": GameDB.player_display_name(prior),
			"victim_id": "v3", "victim_name": "Victim", "reason": "rough conduct",
			"outcome": "suspension", "weeks": 1, "tribunal_roll": 0.0, "appeal_roll": 0.0,
			"challenged": false, "appealed": false}
	GameState._process_discipline([{"home": "GEE", "away": "COL", "reports": [later_report]}])
	GameState.challenge_mro(prior_id)
	_check(bool(prior.get("brownlow_ineligible", false))
			and (prior.get("brownlow_ineligible_cases", []) as Array).has("earlier-case"),
			"Winning a later case does not erase Brownlow ineligibility from an earlier upheld case")


## Director, 2026-11-14: "in the stats section we should also track how much
## fees players have accrued from tribunal fines". Every club's players are
## fined on the 2025 scale ($1,000, $1,875, then $3,125), a fine cleared at the
## Tribunal is paid back, the totals survive a save, an old save reads as none,
## and Season stats > Players ranks by them.
func _test_tribunal_fines() -> void:
	GameState.reset()
	GameState.autosave_enabled = false
	GameState.save_path = "user://test_tribunal_fines.save"
	GameState.start_season("GEE", GameDB.club_list("GEE"))
	var year := GameState.season_year
	var mine: Dictionary = GameState.my_list[0]
	var rival: Dictionary = GameState.season.lists["COL"][0]
	var fine := func(p: Dictionary, side: int, roll: float) -> Dictionary:
		return {"side": side, "id": str(p["id"]), "name": GameDB.player_display_name(p),
				"victim_id": "v", "victim_name": "Victim", "reason": "rough conduct",
				"outcome": "fine", "weeks": 0, "tribunal_roll": roll, "challenged": false}
	GameState._process_discipline([{"home": "GEE", "away": "COL",
			"reports": [fine.call(mine, 0, 0.99), fine.call(rival, 1, 0.99)]}])
	_check(TribunalFines.season_total(mine, year) == 1000 and TribunalFines.season_total(rival, year) == 1000,
			"A first fine is $1,000, for your player and a rival's alike (%d, %d)"
			% [TribunalFines.season_total(mine, year), TribunalFines.season_total(rival, year)])
	_check(str(GameState.my_mro_lines()[0]).contains("fined $1,000 for rough conduct"),
			"The round review says what the fine cost (%s)" % str(GameState.my_mro_lines()))
	GameState._process_discipline([{"home": "GEE", "away": "COL",
			"reports": [fine.call(rival, 1, 0.99)]}])
	GameState._process_discipline([{"home": "GEE", "away": "COL",
			"reports": [fine.call(rival, 1, 0.99)]}])
	GameState._process_discipline([{"home": "GEE", "away": "COL",
			"reports": [fine.call(rival, 1, 0.99)]}])
	_check(TribunalFines.season_total(rival, year) == 1000 + 1875 + 3125 + 3125
			and TribunalFines.count(rival, year) == 4,
			"Second and later fines step up the scale: $1,875, then $3,125 (%d)" % TribunalFines.season_total(rival, year))
	# A fine cleared at the Tribunal is paid back.
	GameState._process_discipline([{"home": "GEE", "away": "COL",
			"reports": [fine.call(mine, 0, 0.0)]}])
	_check(TribunalFines.season_total(mine, year) == 2875, "A second fine of your own adds $1,875")
	var gate: Array = GameState.tribunal_gate(GameState.pending_mro_challenges()[0])
	_check(str(gate[0]).contains("no $1,875 fine"), "The Tribunal case names the fine at stake (%s)" % str(gate[0]))
	var win := GameState.challenge_mro(str(mine["id"]))
	_check(bool(win.get("success", false)) and TribunalFines.season_total(mine, year) == 1000
			and TribunalFines.count(mine, year) == 1,
			"A fine overturned at the Tribunal comes off his total (%d)" % TribunalFines.season_total(mine, year))
	# Career: every season's fines add up.
	TribunalFines.charge(mine, year - 1)
	_check(TribunalFines.career_total(mine) == 2000 and TribunalFines.career_count(mine) == 2,
			"His career total adds every season's fines (%d)" % TribunalFines.career_total(mine))
	# Save round-trip.
	_check(GameState.save_career() and GameState.load_career(), "A career with fines saves and reloads")
	var back := GameState.list_player(str(mine["id"]))
	var rival_back: Dictionary = {}
	for q in GameState.season.lists["COL"]:
		if str(q["id"]) == str(rival["id"]):
			rival_back = q
	_check(TribunalFines.season_total(back, year) == 1000 and TribunalFines.career_total(back) == 2000
			and TribunalFines.season_total(rival_back, year) == 9125,
			"The fines survive save and load, season and career")
	_check(TribunalFines.next_amount(back, year) == 1875, "After a reload his next fine is still his second")
	# A save from before fines were kept reads as none.
	back.erase(TribunalFines.KEY)
	_check(TribunalFines.season_total(back, year) == 0 and TribunalFines.career_total(back) == 0
			and TribunalFines.next_amount(back, year) == 1000, "A player from an old save has no fines")
	# Season stats > Players: ranked by fines, shown in dollars, never a game.
	StatsPlayers.reset_view()
	StatsPlayers.set_filter("games", "0")
	StatsPlayers.pick_stat("fines")
	var top: Dictionary = StatsPlayers.sorted_rows()[0]
	_check(str(top["id"]) == str(rival["id"]) and StatsPlayers.fmt(StatsPlayers.value(top, "fines", true), "fines", true) == "$9,125",
			"The stats list ranks by fines, in dollars, the same in Per game (%s)" % str(top.get("name", "")))
	StatsPlayers.reset_view()
	GameState.delete_saved_career()


## Playtest impression: players get hurt more when the round is simulated
## than when it is played. Measured over 600 paired matches: the same players
## were hurt either way in every one (0.685 a team a game, 2.64 weeks,
## 40 concussions each). Injuries are planned at the bounce from their own
## stream; playing the match changes who takes the field, never the plan.
## Six paired matches here (the 600 were the measurement): every one must agree.
func _test_played_and_simulated_alike() -> void:
	var same := true
	var any := false
	for seed in range(7000, 7006):
		var hurt := []
		for live in [false, true]:
			var sim := MatchSim.new(Squad.new("GEE", GameDB.club_list("GEE"), true, "GEE"),
					Squad.new("COL", GameDB.club_list("COL"), false, "COL"), seed)
			var res: Dictionary
			if live:
				sim.moment_side = 0
				while sim.current_quarter <= 4:
					sim.run_quarter()
				res = sim.result()
			else:
				res = sim.run()
			var ids := []
			for inj in res["injuries"]:
				ids.append("%s:%d:%s" % [str(inj["id"]), int(inj["weeks"]), str(inj["kind"])])
			ids.sort()
			hurt.append(ids)
		any = any or not (hurt[0] as Array).is_empty()
		same = same and hurt[0] == hurt[1]
	_check(any and same, "A match played and the same match simulated hurt the same players")


## The other half of that impression: nothing between the match and the
## list rolls again. Over real Sim-round weeks of a career, every injury that
## lands on a list is one MatchSim recorded in that round's results, and
## none is added on top (Injuries.apply_match falls back to the old
## after-the-siren roll only for a result with no injury record at all).
func _test_no_second_roll() -> void:
	GameState.reset()
	GameState.start_season("GEE", GameDB.club_list("GEE"))
	var recorded := 0
	var landed := 0
	var only_recorded := true
	for _week in range(2):
		if not GameState.week_event.is_empty():
			GameState.resolve_week_event(0)
		GameState.advance()
		var ids := {}
		for res in GameState.last_results:
			for inj in res.get("injuries", []):
				ids[str(inj["id"])] = true
				recorded += 1
		for got in GameState.last_injuries:
			landed += 1
			only_recorded = only_recorded and ids.has(str(got["id"]))
	_check(landed > 0 and landed <= recorded and only_recorded,
			"Every injury on a list after a simulated round is one the match recorded (%d of %d)" % [landed, recorded])
	var fragile := {"id": "x", "attr": {"durability": 1}, "sore": true, "heavy_legs": true}
	var lists := {"GEE": [fragile], "COL": []}
	var clean := {"home": "GEE", "away": "COL", "injuries": [], "roster": [[{"id": "x"}], []]}
	var hurt := 0
	for round_no in range(1, 200):
		hurt += Injuries.apply_match(clean, lists, 7, round_no).size()
	_check(hurt == 0 and int(fragile.get("injury_weeks", 0)) == 0,
			"A match that recorded no injuries hurts nobody afterwards, however fragile")
	# A match that recorded one injury lands exactly that one, whoever else
	# played, however fragile they were.
	var others := []
	var roster := [{"id": "x"}]
	for i in range(22):
		others.append({"id": "o%d" % i, "attr": {"durability": 1}, "sore": true, "heavy_legs": true})
		roster.append({"id": "o%d" % i})
	fragile.erase("injury_weeks")
	var one := {"home": "GEE", "away": "COL", "roster": [roster, []],
			"injuries": [{"side": 0, "id": "x", "weeks": 3, "kind": "calf"}]}
	var bad := []
	for round_no in range(1, 50):
		for q in [fragile] + others:
			q.erase("injury_weeks")
		var rows := Injuries.apply_match(one, {"GEE": [fragile] + others, "COL": []}, 7, round_no)
		if rows.size() != 1 or str(rows[0]["id"]) != "x" or int(rows[0]["weeks"]) != 3:
			bad.append("round %d: %s" % [round_no, str(rows)])
	_check(bad.is_empty(), "A match that recorded one injury lands exactly that one (%s)" % str(bad.slice(0, 3)))
