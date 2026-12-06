extends RefCounted
## The state leagues' seasons (TODO row 128): the men's ratings from their
## real 2026 stats, the real 2026 draws and their AFL weeks, the quick result
## model, a whole state season with its finals, a later year's draw, and a
## career playing the state rounds in step with the AFL's weeks (saved and
## loaded, and an older save catching up), with nothing written back to an
## AFL man. Run through tests/run_state_seasons_tests.gd.
## Seeded: every season and career sets its seed.

var failures: Array[String] = []
var checks := 0

## Each league's real 2026 draw: rounds and games.
const DRAW := {"VFL": [21, 198], "SANFL": [19, 90], "WAFL": [20, 90]}
## The real 2026 AFL home-and-away rounds (an Opening Round and 24).
const AFL_2026 := 25


func run() -> void:
	failures.clear()
	checks = 0
	GameDB.reload()
	_t("_test_ratings")
	_t("_test_draws")
	_t("_test_quick_model")
	_t("_test_whole_season")
	_t("_test_later_year")
	_t("_test_reserves_pool")
	_t("_test_career_weeks")
	_t("_test_save_and_old_save")
	_t("_test_new_year")
	print(Ran.line("State seasons", self))


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)


const Ran := preload("res://tests/functions_ran.gd")
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func _test_ratings() -> void:
	var rated := 0
	var bad := []
	var by_league := {}
	for p in GameDB.state_players:
		if not p.has("attr"):
			continue
		rated += 1
		for k in Attributes.KEYS:
			var v := int(p["attr"][k])
			if v < 1 or v > 99:
				bad.append("%s %s=%d" % [p["id"], k, v])
		var lg := str(GameDB.state_clubs[p["club"]]["league"])
		by_league[lg] = by_league.get(lg, []) + [float(Rating.ovr(p, 0))]
	_check(rated == 1720, "Every senior-listed state man is rated from his stats (1720, got %d)" % rated)
	_check(bad.is_empty(), "Every attribute is 1-99 (%s)" % [bad.slice(0, 3)])
	var afl := 0.0
	for p in GameDB.players:
		afl += float(Rating.ovr(p, 0))
	afl /= maxf(1.0, GameDB.players.size())
	_check(by_league.size() == 3, "All three leagues have rated men (%s)" % [by_league.keys()])
	for lg in by_league:
		var vals: Array = by_league[lg]
		var mean: float = vals.reduce(func(a, b): return a + b, 0.0) / vals.size()
		_check(mean < afl - 5.0 and mean > afl - 25.0,
				"%s men rate below the AFL's, on its scale (%.1f v AFL %.1f)" % [lg, mean, afl])
	for code in GameDB.state_clubs:
		var side := StateLeagues.side_strength(GameDB.state_rated(code))
		_check(GameDB.state_rated(code).size() >= 22 or str(GameDB.state_clubs[code]["afl_club"]) != "",
				"%s (standalone) has 22 rated men to pick from (%d)" % [code, GameDB.state_rated(code).size()])
		_check(side > 30.0 and side < afl, "%s's picked side rates %.1f, under the AFL's %.1f" % [code, side, afl])


func _test_draws() -> void:
	_check(GameDB.state_quick.size() == 8, "The quick model's eight numbers load (%d)" % GameDB.state_quick.size())
	for id in DRAW:
		var s := StateSeason.new(id, 7, 2026, AFL_2026)
		var games := 0
		var per_club := {}
		for rnd in s.fixture:
			for m in rnd:
				games += 1
				per_club[m["home"]] = per_club.get(m["home"], 0) + 1
				per_club[m["away"]] = per_club.get(m["away"], 0) + 1
		var each := int(GameDB.state_leagues[id]["games_each"])
		_check(s.fixture.size() == DRAW[id][0] and games == DRAW[id][1],
				"%s plays its real draw: %d rounds, %d games (%d, %d)" % [id, DRAW[id][0], DRAW[id][1], s.fixture.size(), games])
		_check(per_club.size() == s.clubs.size() and per_club.values().all(func(n): return n == each),
				"Every %s club plays %d games" % [id, each])
		var rising := true
		for i in range(1, s.weeks.size()):
			rising = rising and int(s.weeks[i]) >= int(s.weeks[i - 1])
		_check(rising and s.weeks.size() == s.fixture.size(), "%s's rounds keep their order in the AFL weeks" % id)
		# The finals end before the AFL Grand Final (the AFL's last finals week).
		var last := s.finals_afl_week(s.finals_weeks())
		_check(last < AFL_2026 + 5, "%s's Grand Final (AFL week %d) is before the AFL's (week %d)" % [id, last, AFL_2026 + 5])
		_check(s.finals_format() == ("wildcard10" if id == "VFL" else "mcintyre5") and s.finalists() == (10 if id == "VFL" else 5),
				"%s plays its own finals (%s, %d)" % [id, s.finals_format(), s.finalists()])
	# The VFL's first round (20 March 2026) fell in the AFL's Round 2, its third week.
	var vfl := StateSeason.new("VFL", 7, 2026, AFL_2026)
	_check(int(vfl.weeks[0]) == 3, "The VFL opens in the AFL's third week (%d)" % int(vfl.weeks[0]))
	# All three Grand Finals were on 20 September, the AFL's preliminary final week.
	for id in DRAW:
		var s := StateSeason.new(id, 7, 2026, AFL_2026)
		_check(s.finals_afl_week(s.finals_weeks()) == AFL_2026 + 4,
				"%s's Grand Final is in the AFL's preliminary final week (%d)" % [id, s.finals_afl_week(s.finals_weeks())])


func _test_quick_model() -> void:
	var s := StateSeason.new("SANFL", 11, 2026, AFL_2026)
	var a := s.quick_result("NWD", "PAM", 1.0, 12345)
	var b := s.quick_result("NWD", "PAM", 1.0, 12345)
	_check(a == b, "The same seed gives the same result")
	var exact := true
	for p in range(1, 200):
		var g := StateSeason.goals_in(p, 0.55)
		exact = exact and g >= 0 and p - 6 * g >= 0
	_check(exact, "Every score splits into goals and behinds")
	s.set_strengths({"NWD": 66.0, "PAM": 56.0})
	var wins := 0
	var margin := 0.0
	var total := 0.0
	var n := 400
	for i in range(n):
		var r := s.quick_result("NWD", "PAM", 0.0, 1000 + i)
		var sc: Array = r["score"]
		_check_score(r)
		wins += 1 if sc[0] > sc[1] else 0
		margin += sc[0] - sc[1]
		total += sc[0] + sc[1]
	var want := float(GameDB.state_quick["slope"]) * 10.0
	_check(wins > n * 0.6, "The stronger side wins most (%d of %d)" % [wins, n])
	_check(absf(margin / n - want) < 6.0, "The average margin follows the measured slope (%.1f v %.1f)" % [margin / n, want])
	_check(absf(total / n - float(GameDB.state_quick["total_base"])) < 20.0,
			"The average total is near the measured total (%.1f)" % (total / n))


## One result's score, goals and behinds agree.
func _check_score(r: Dictionary) -> void:
	var sc: Array = r["score"]
	var g: Array = r["goals"]
	var bh: Array = r["behinds"]
	if sc[0] != 6 * g[0] + bh[0] or sc[1] != 6 * g[1] + bh[1] or bh[0] < 0 or bh[1] < 0:
		_check(false, "Score %s is not %s goals and %s behinds" % [sc, g, bh])


func _test_whole_season() -> void:
	for id in DRAW:
		var s := StateSeason.new(id, 21, 2026, AFL_2026)
		var str := {}
		for code in s.clubs:
			str[code] = StateLeagues.side_strength(GameDB.state_rated(code))
		s.set_strengths(str)
		var played := s.play_to(5)
		var due := 0
		for w in s.weeks:
			due += 1 if int(w) <= 5 else 0
		_check(s.round_index == due, "%s plays only the rounds due by week 5 (%d of %d)" % [id, s.round_index, due])
		played.append_array(s.play_out())
		_check(s.is_season_over() and str(s.finals["premier"]) != "" and s.clubs.has(str(s.finals["premier"])),
				"%s plays out to a premier (%s)" % [id, s.finals.get("premier", "")])
		var p := 0
		for row in s.ladder.values():
			p += int(row["p"])
		_check(p == DRAW[id][1] * 2, "%s's ladder counts every game (%d)" % [id, p])
		var finals := played.filter(func(r): return r.has("tag"))
		var want := 11 if id == "VFL" else 6
		_check(finals.size() == want, "%s plays %d finals (%d)" % [id, want, finals.size()])
		_check((s.finals["top"] as Array).size() == s.finalists(), "%s's top %d make the finals" % [id, s.finalists()])


func _test_later_year() -> void:
	var a := StateSeason.new("WAFL", 5, 2026, AFL_2026)
	var b := StateSeason.new("WAFL", 5, 2027, 24)
	var same_shape := a.fixture.size() == b.fixture.size()
	for i in range(mini(a.fixture.size(), b.fixture.size())):
		same_shape = same_shape and (a.fixture[i] as Array).size() == (b.fixture[i] as Array).size()
	_check(same_shape, "A later year keeps the real draw's rounds and byes")
	_check(str(a.fixture) != str(b.fixture), "A later year draws other pairings")
	_check(int(b.weeks[-1]) == int(a.weeks[-1]) - 1, "A 24-round AFL year keeps the same gap to its end (%d v %d)"
			% [int(b.weeks[-1]), int(a.weeks[-1])])


func _test_reserves_pool() -> void:
	_new_career("HAW", 4242)
	var box := "BOX"
	_check(str(GameDB.state_clubs[box]["afl_club"]) == "HAW", "Box Hill is Hawthorn's side")
	var list: Array = GameState.season.lists["HAW"]
	var named := []
	for p in list.slice(0, 23):
		named.append(str(p["id"]))
	GameState.state_last_22["HAW"] = named
	var hurt: Dictionary = list[30]
	hurt["injury_weeks"] = 3
	var pool := StateLeagues.side_pool(GameState, box)
	var ids := pool.map(func(p): return str(p["id"]))
	_check(not ids.has(named[0]) and not ids.has(named[22]), "No man from Hawthorn's last side plays for Box Hill")
	_check(not ids.has(str(hurt["id"])), "An injured Hawthorn man does not play for Box Hill")
	_check(ids.has(str(list[31]["id"])) and pool.size() == GameDB.state_rated(box).size() + list.size() - 24,
			"Box Hill picks from its own men and Hawthorn's fit men outside the side (%d)" % pool.size())
	hurt["injury_weeks"] = 0
	GameState.state_last_22.erase("HAW")
	var before := StateLeagues.side_pool(GameState, box).size()
	var side := Ratings.select_side(list)
	var picked: Array = side["ground"] + side["bench"]
	_check(picked.size() >= 22 and before == GameDB.state_rated(box).size() + list.size() - picked.size(),
			"Before Hawthorn's first game its picked side (%d) stands in (%d)" % [picked.size(), before])
	var alone := StateLeagues.side_pool(GameState, "WER")
	_check(alone == StateLists.men(GameState, "WER"), "A standalone club picks from its own men only")


func _test_career_weeks() -> void:
	_new_career("CAR", 777)
	_check(GameState.state_seasons.size() == 3, "A career starts the three state seasons (%d)" % GameState.state_seasons.size())
	var afl_before := var_to_str(GameState.season.lists)
	var t_afl := 0
	var spent0 := StateLeagues.spent_usec
	for i in range(6):
		var t0 := Time.get_ticks_usec()
		GameState.advance()
		t_afl += Time.get_ticks_usec() - t0
	var t_state := StateLeagues.spent_usec - spent0
	# Every state round due by the AFL week is played, none later.
	var week := StateLeagues.afl_weeks_played(GameState.season)
	_check(week == 6, "Six AFL weeks played (%d)" % week)
	for id in GameState.state_seasons:
		var s: StateSeason = GameState.state_seasons[id]
		var due := 0
		for w in s.weeks:
			due += 1 if int(w) <= week else 0
		_check(s.round_index == due, "%s has played its %d rounds due by AFL week %d (%d)" % [id, due, week, s.round_index])
	_check(not GameState.state_last_22.is_empty(), "The AFL clubs' last sides are noted for their reserves")
	# Nothing a state match does is written back to an AFL man.
	var lists_now := var_to_str(GameState.season.lists)
	var again := StateLeagues.play_week(GameState)
	for s in GameState.state_seasons.values():
		var str := StateLeagues.strengths(GameState, (s as StateSeason).clubs)
		(s as StateSeason).set_strengths(str)
	_check(again.is_empty(), "A week already played plays nothing again")
	_check(var_to_str(GameState.season.lists) == lists_now, "Picking the state sides changes no AFL man")
	_check(afl_before != lists_now, "(the AFL lists did move over six weeks of play)")
	_check_season_end_development()
	print("State seasons: six AFL weeks %d ms, of them the state leagues %d ms (%.1f%%)"
			% [t_afl / 1000, t_state / 1000, 100.0 * t_state / maxf(1.0, t_afl - t_state)])


## In an AFL career no state league is coached, so each banks its weeks and
## develops its men once, at its season's end (director 2026-12-06, "Your
## league weekly"); its standalone sides stay as picked for the season.
func _check_season_end_development() -> void:
	var s: StateSeason = GameState.state_seasons["VFL"]
	var games := _club_games(s, "WER")
	var men: Array = StateLists.men(GameState, "WER")
	_check(games > 0 and men.size() > 30, "Werribee has played (%d) and has its men (%d)" % [games, men.size()])
	var banked := men.filter(func(p): return int(p.get("dev_games", 0)) == games and int(p.get("xp_games", 0)) == 0)
	_check(banked.size() == men.size(), "Each Werribee man banks his %d matches for the season's end (%d of %d)"
			% [games, banked.size(), men.size()])
	var named := men.filter(func(p): return int(p.get("dev_named", 0)) > 0)
	_check(named.size() >= 22 and named.size() < men.size(), "Only the men named bank match XP (%d of %d)"
			% [named.size(), men.size()])
	var aged := men.all(func(p): return absf(float(p.get("dev_age", 0.0)) - float(men[0].get("dev_age", 0.0))) < 0.0001)
	_check(aged and float(men[0].get("dev_age", 0.0)) > 0.0, "Each banks the same share of the season's ageing (%.3f)"
			% float(men[0].get("dev_age", 0.0)))
	var kept: Array = s.fixed.get("WER", [])
	var picked := {}
	var again := StateLeagues.strengths(GameState, ["WER"], picked, s.fixed)
	_check(kept.size() == 2 and is_equal_approx(float(again["WER"]), float(kept[0])) and picked["WER"] == kept[1],
			"Werribee's side stays as picked while its men stand still")
	var ov_before := var_to_str(men.map(func(p): return Rating.ovr(p, 0)))
	StateLists.develop_season(GameState, "VFL")
	var paid := []
	for p in men:
		if int(p.get("xp_games", 0)) == games and not (p.has("dev_games") or p.has("dev_named") or p.has("dev_age")):
			paid.append(p)
	_check(paid.size() == men.size(), "The season's end pays each man his %d matches at once (%d of %d)"
			% [games, paid.size(), men.size()])
	var after := var_to_str(men)
	StateLists.develop_season(GameState, "VFL")
	_check(var_to_str(men) == after, "Paying twice pays nothing more")
	_check(var_to_str(men.map(func(p): return Rating.ovr(p, 0))) != ov_before, "(the season's XP and ageing moved ratings)")


## Club `code`'s matches so far in state season `s` (rounds and finals).
func _club_games(s: StateSeason, code: String) -> int:
	var n := 0
	for round in s.results:
		for res in round:
			n += 1 if str(res.get("home", "")) == code or str(res.get("away", "")) == code else 0
	for week in s.finals.get("weeks", []):
		for m in week:
			n += 1 if str(m.get("home", "")) == code or str(m.get("away", "")) == code else 0
	return n


func _test_save_and_old_save() -> void:
	_new_career("GEE", 999)
	for i in range(8):
		GameState.advance()
	var before := {}
	for id in GameState.state_seasons:
		var s: StateSeason = GameState.state_seasons[id]
		before[id] = [s.round_index, var_to_str(s.ladder_sorted())]
	var had_results := not GameState.state_results.is_empty()
	var state: Dictionary = GameState._save_state()
	GameState._restore_career(state)
	var same := GameState.state_seasons.size() == 3
	for id in before:
		var s: StateSeason = GameState.state_seasons.get(id)
		same = same and s != null and [s.round_index, var_to_str(s.ladder_sorted())] == before[id]
	_check(same, "A save and load keeps every state ladder and round")
	_check(had_results and GameState.state_results.is_empty(), "A load clears the state results shown from the week before")
	# A save from before the state leagues starts them and catches up.
	state.erase("state_leagues")
	GameState._restore_career(state)
	var caught := GameState.state_seasons.size() == 3
	for id in before:
		var s: StateSeason = GameState.state_seasons.get(id)
		caught = caught and s != null and s.round_index == int(before[id][0])
	_check(caught, "An older save starts the state seasons and plays them up to its week")


## The rollover starts new state seasons for the new AFL year, and a save still
## holding an earlier year's starts this year's when it loads.
func _test_new_year() -> void:
	_new_career("SYD", 2027)
	var y := int(GameState.season_year)
	GameState.season.round_index = GameState.season.fixture.size()
	_check(GameState.start_next_season(), "The season rolls over")
	var fresh := GameState.state_seasons.size() == 3
	for id in GameState.state_seasons:
		var s: StateSeason = GameState.state_seasons[id]
		fresh = fresh and s.year == y + 1 and s.round_index == 0 and s.results.is_empty()
	_check(int(GameState.season_year) == y + 1 and fresh, "Each state league starts the next year's season at Round 1")
	var state: Dictionary = GameState._save_state()
	for id in state["state_leagues"]["seasons"]:
		state["state_leagues"]["seasons"][id]["year"] = y
	GameState._restore_career(state)
	var now := GameState.state_seasons.size() == 3
	for id in GameState.state_seasons:
		now = now and (GameState.state_seasons[id] as StateSeason).year == y + 1
	_check(now, "A save holding last year's state seasons starts this year's")


func _new_career(club: String, seed: int) -> void:
	GameState.reset()
	GameState.replay_seed = seed
	GameState.career_seed = seed
	GameState.start_season(club, GameDB.club_list(club), false)
