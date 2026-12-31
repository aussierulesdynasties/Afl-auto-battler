extends RefCounted
## The papers' trade rumours (TradeRumours): when they run, what they rest on, how often each
## journalist is right, and that they only ever read the league. No match is played here: the
## season is put at a late round and the players' games are made up.
## Run through tests/run_trade_rumours_tests.gd.

const SUITE_SEED := 2027
const CLUB := "FRE"

var failures: Array[String] = []
var checks := 0


func run() -> void:
	failures.clear()
	checks = 0
	GameDB.reload()
	GameState.replay_seed = SUITE_SEED
	_late_season()
	_t("_test_only_late")
	_t("_test_one_a_round")
	_t("_test_right_and_wrong")
	_t("_test_true_facts")
	_t("_test_reads_only")
	_t("_test_words")
	_t("_test_send_offs")
	_t("_test_front_page")
	_t("_test_saved")
	_t("_test_called_it")
	GameState.reset()
	GameDB.reload()
	GameState.delete_saved_career()
	GameState.replay_seed = 0
	print(Ran.line("Trade rumours", self))


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)

## Runs one test function; it must make at least one check (tests/functions_ran.gd).
const Ran := preload("res://tests/functions_ran.gd")
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


## A season at the first round the papers talk trades, with the best 22 having played every week,
## the rest a handful of games, and one man in nine sour on his year.
func _late_season() -> void:
	GameState.reset()
	GameState.career_seed = SUITE_SEED
	GameState.start_season(CLUB, GameDB.club_list(CLUB))
	GameState.season.round_index = GameState.season.regular_rounds() - TradeRumours.LEAD_ROUNDS + 1
	GameState.last_label = "Round %d" % GameState.season.round_index
	var n := 0
	for code in GameState.season.lists:
		var side := {}
		for q in Ratings.select_22(GameState.season.lists[code])["ground"]:
			side[str(q["id"])] = true
		for p in GameState.season.lists[code]:
			n += 1
			GameState.season_tally[str(p["id"])] = {"games": 18 if side.has(str(p["id"])) else n % 9}
			if n % 9 == 0:
				p[Ambitions.KEY] = {"k": "senior_spot", "y": GameState.season_year, "state": "soured", "have": 0, "need": 5}


func _clear() -> void:
	GameState.trade_rumours = {}
	GameState.trade_requests = {}


func _test_only_late() -> void:
	_clear()
	var at: int = GameState.season.round_index
	GameState.season.round_index = at - 1
	_check(TradeRumours.week(GameState).is_empty(), "No trade talk before the last %d rounds" % TradeRumours.LEAD_ROUNDS)
	GameState.season.round_index = at
	_check(not TradeRumours.week(GameState).is_empty(), "The talk starts with %d rounds to go" % TradeRumours.LEAD_ROUNDS)


func _test_one_a_round() -> void:
	_clear()
	var at: int = GameState.season.round_index
	var seen := {}
	for i in range(TradeRumours.LEAD_ROUNDS):
		GameState.season.round_index = at + i
		var before := GameState.news.size()
		var r := TradeRumours.week(GameState)
		_check(not r.is_empty() and GameState.news.size() - before == 1, "One rumour in the news after round %d" % (at + i))
		_check(not seen.has(r.get("id", "")), "Nobody is in two rumours a season")
		seen[r.get("id", "")] = true
	GameState.season.round_index = at


## A right one is a man who would ask, linked to a club he'd name; a wrong one wouldn't ask at all.
func _test_right_and_wrong() -> void:
	var league: Dictionary = GameState.trade_ask_league()
	var said := {}
	for sd in range(1, 41):
		_clear()
		GameState.career_seed = sd
		var r := TradeRumours.pick(GameState)
		_check(not r.is_empty(), "There is always something to write (seed %d)" % sd)
		if r.is_empty() or str(r["why"]) == "market":
			continue
		var ask: Dictionary = GameState.trade_ask(r["p"], str(r["club"]), league)
		if bool(r["right"]):
			_check((ask.get("to", []) as Array).has(r["to"]), "A right rumour names a club he'd name (seed %d)" % sd)
		else:
			_check(ask.is_empty(), "A wrong rumour is about a man who won't ask (seed %d)" % sd)
		said[bool(r["right"])] = int(said.get(bool(r["right"]), 0)) + 1
	GameState.career_seed = SUITE_SEED
	_check(int(said.get(true, 0)) > 0 and int(said.get(false, 0)) > 0, "The papers get some right and some wrong: %s" % str(said))


## Right or wrong, what a rumour rests on is true.
func _test_true_facts() -> void:
	var league: Dictionary = GameState.trade_ask_league()
	var pools := TradeRumours.candidates(GameState)
	for k in ["asks", "idle", "market"]:
		_check(not (pools[k] as Array).is_empty(), "There is somebody in %s" % k)
		for c in pools[k]:
			var p: Dictionary = c["p"]
			var who := str(p["id"])
			_check(not (c["to"] as Array).has(c["club"]), "%s isn't linked to his own club" % who)
			_check(not TradeRequests.first_contract(p, GameState.season_year) or k == "market", "%s: nobody on his first contract" % who)
			match str(c["why"]):
				"home":
					var home := TradeRequests.home_state(p)
					_check(home != str(league["states"][c["club"]]) and str(league["states"][c["to"][0]]) == home,
							"%s plays away from home and is linked to a club there" % who)
				"games":
					_check(GameState.season_games(who) <= TradeRequests.FRINGE_GAMES, "%s can't get a game" % who)
				"unsettled":
					_check(Ambitions.soured(p, GameState.season_year) or int(p.get("faction_out", 0)) == GameState.season_year,
							"%s has had a sour year" % who)
				"market":
					_check(int(p.get("contract_years", 1)) <= 1, "%s is out of contract" % who)


func _test_reads_only() -> void:
	_clear()
	var before := JSON.stringify([GameState.season.lists, GameState.relations, GameState.trade_requests]).hash()
	TradeRumours.week(GameState)
	_check(JSON.stringify([GameState.season.lists, GameState.relations, GameState.trade_requests]).hash() == before,
			"A rumour changes no player, no opinion and no request")
	var a := TradeRumours.of(GameState, GameState.season_year).duplicate(true)
	_clear()
	TradeRumours.week(GameState)
	_check(TradeRumours.of(GameState, GameState.season_year) == a, "A reload gives the same rumour")


func _test_words() -> void:
	var p: Dictionary = GameState.my_list[0]
	for by in TradeRumours.LINES:
		for why in TradeRumours.LINES[by]:
			for sd in range(6):
				GameState.career_seed = sd
				var said := TradeRumours.words(GameState, p, {"id": p["id"], "club": "WBD", "to": "GWS", "why": why, "by": by})
				var line := "%s %s" % [said["headline"], said["words"]]
				_check(CopyRules.check(line).is_empty() and not line.contains("{") and not line.contains("  "), "Clean copy: %s" % line)
				var j: Dictionary = MediaConference.JOURNALISTS[by]
				for named in [GameDB.player_display_name(p), "the Bulldogs", "the Giants", str(j["name"]), str(j["outlet"])]:
					_check(line.to_lower().contains(str(named).to_lower()), "The line names %s: %s" % [named, line])
				_check(not (" " + line.to_lower() + " ").contains(" he "), "Nobody is only called \"he\": %s" % line)
				_check(str(said["words"]).length() <= 230, "Short enough to read at a glance: %s" % line)
	GameState.career_seed = SUITE_SEED


## Pollard's send-offs: one for every club, each for the right move only, once a season, and never
## from anyone else.
func _test_send_offs() -> void:
	_clear()
	for code in TradeRequests.CLUB_STATES:
		_check(TradeRumours.SEND_OFFS.has(code), "%s has a send-off" % code)
	var p: Dictionary = GameState.my_list[0].duplicate(true)
	p["home_state"] = "VIC"
	for row in [["RIC", "PAD", ["PAD", "SA"]], ["RIC", "ADE", ["ADE", "SA"]], ["ADE", "PAD", ["PAD"]], ["PAD", "ADE", []],
			["RIC", "FRE", ["FRE", "WA"]], ["RIC", "BRL", ["BRL", "QLD"]], ["GCS", "BRL", []], ["RIC", "GWS", ["GWS", "NSW"]],
			["RIC", "TAS", ["TAS"]], ["RIC", "CAR", ["CAR"]], ["ADE", "CAR", ["CAR"]], ["CAR", "GEE", ["GEE"]], ["ADE", "GEE", []]]:
		_check(TradeRumours.send_offs_that_fit(p, row[0], row[1]) == row[2], "%s to %s: %s" % row)
	p["home_state"] = "SA"
	_check(TradeRumours.send_offs_that_fit(p, "RIC", "PAD") == ["PAD"], "A South Australian going home needn't learn it")
	_check(TradeRumours.send_offs_that_fit(p, "ADE", "CAR") == ["CAR", "VIC"], "A South Australian bound for Melbourne gets the weather")
	_check(TradeRumours.send_offs_that_fit(p, "ADE", "GEE") == [], "Geelong isn't Melbourne")
	var r := {"id": p["id"], "club": "RIC", "to": "PAD", "why": "home", "by": "bogan"}
	_check(TradeRumours.send_off_for(GameState, p, r) == "PAD", "Pollard gives a send-off")
	for by in ["stats", "muckraker"]:
		_check(TradeRumours.send_off_for(GameState, p, r.merged({"by": by}, true)) == "", "Nobody else does")
	GameState.trade_rumours = {"year": GameState.season_year, "list": [{"id": "x", "by": "bogan", "why": "games", "send_off": "PAD"}]}
	_check(TradeRumours.send_off_for(GameState, p, r) == "", "Each send-off runs once a season")
	_clear()
	for key in TradeRumours.SEND_OFFS:
		var said := TradeRumours.words(GameState, p, {"id": p["id"], "club": "WBD", "to": "GWS", "why": "games", "by": "bogan", "send_off": key})
		var line := "%s %s" % [said["headline"], said["words"]]
		_check(CopyRules.check(line).is_empty() and not line.contains("{") and line.ends_with("\""), "Clean copy: %s" % line)


func _test_front_page() -> void:
	_clear()
	var r := TradeRumours.week(GameState)
	var st := NewsFront.story(GameState.news[0], CLUB)
	_check(str(st["headline"]) == str(GameState.news[0]["headline"]), "The rumour leads with its headline")
	var j: Dictionary = MediaConference.JOURNALISTS[str(r["by"])]
	_check(str(st["standfirst"]).contains(str(j["name"])) and str(st["standfirst"]).contains(str(j["outlet"])), "It says who wrote it: %s" % str(st["standfirst"]))
	_check(int(st["weight"]) >= NewsFront.SECONDARY_MIN, "It is a story, not a brief")
	var item: Dictionary = GameState.news[0].duplicate()
	item["club"] = "CAR"
	item["to"] = "HAW"
	var theirs := int(NewsFront.story(item, CLUB)["weight"])
	item["to"] = CLUB
	_check(int(NewsFront.story(item, CLUB)["weight"]) > theirs, "A player linked to us runs higher")


func _test_saved() -> void:
	_clear()
	TradeRumours.week(GameState)
	var was := TradeRumours.of(GameState, GameState.season_year).duplicate(true)
	_check(GameState.save_career() and GameState.load_career(), "The career saves and loads")
	var now := TradeRumours.of(GameState, GameState.season_year)
	_check(now.size() == 1 and str(now[0]["id"]) == str(was[0]["id"]) and str(now[0]["to"]) == str(was[0]["to"]), "Its rumours come back")


## The season ends and he does ask: the journalist who had it is named. One who was wrong isn't.
func _test_called_it() -> void:
	_clear()
	var asks: Array = TradeRumours.candidates(GameState)["asks"].filter(func(c): return str(c["club"]) != CLUB and not (c["to"] as Array).has(CLUB))
	var c: Dictionary = asks[0]
	var id := str(c["p"]["id"])
	var row := {"id": id, "club": c["club"], "to": c["to"][0], "why": c["why"], "by": "stats", "right": true, "when": "Round 20"}
	GameState.trade_rumours = {"year": GameState.season_year, "list": [row]}
	GameState._collect_trade_requests()
	var who := GameDB.player_display_name(c["p"])
	var lines := GameState.news.filter(func(i): return str(i["kind"]) == "trade" and str(i["text"]).begins_with(who))
	_check(lines.size() == 1 and str(lines[0]["text"]).ends_with("Dev Mehta of Ladder Watch was the first to report that %s wanted to leave, back in Round 20." % who), "The papers' man asked out, and the news says who had it")
	_check(TradeRumours.called_it(GameState, c["p"], ["XXX"]) == "", "No credit for the wrong club")
	_check(TradeRumours.called_it(GameState, GameState.my_list[0], c["to"]) == "", "No credit for a man nobody wrote about")
