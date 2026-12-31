extends RefCounted
## Run by tests/run_club_rivals_tests.gd (suite "club_rivals").
## Rivalries a career makes (Rivalries.gd, ClubRivals.gd, director 2026-12-31): two hurts within five
## seasons make two clubs rivals for good, whichever clubs they are; a final and a star who moves each
## count as they happen; what it does to your board, the news, the trade page and the club page; and an
## older save's finals are judged by the same rule.
## No match is played: the finals are staged results, and the moves are the game's own.

const CLUB := "BRL"
const SEED := 4417
const Ran := preload("res://tests/functions_ran.gd")

var checks := 0
var failures: Array[String] = []


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)


func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func run(tree: SceneTree) -> void:
	await tree.process_frame
	GameState.delete_saved_career()
	_t("_test_two_hurts_make_rivals")
	_t("_test_what_hurts")
	_t("_test_never_fades")
	_t("_test_fixed_rivalries")
	_t("_test_words")
	_t("_test_finals_in_a_career")
	_t("_test_stars_who_move")
	_t("_test_your_board")
	_t("_test_club_you_walk_out_on")
	_t("_test_arc_and_card")
	_t("_test_saves")
	_t("_test_older_saves")
	await _t("_test_screens", [tree])
	GameState.reset()
	GameState.delete_saved_career()
	GameState.replay_seed = 0
	print(Ran.line("Club rivals", self))
	for f in failures:
		print("  FAIL: " + f)


func _fresh() -> void:
	GameState.reset()
	GameState.career_seed = SEED
	GameState.replay_seed = SEED
	GameState.start_season(CLUB, GameDB.club_list(CLUB))
	GameState.tutorials = false


static func _final(home: String, away: String, h: int, a: int, label := "Preliminary Final 1", tag := "PF1") -> Dictionary:
	return {"home": home, "away": away, "score": [h, a], "label": label, "tag": tag}


func _star(club: String, at := 0) -> Dictionary:
	var l: Array = (GameState.season.lists[club] as Array).duplicate()
	l.sort_custom(func(a, b): return int(Rating.ovr(a, 0)) > int(Rating.ovr(b, 0)))
	return l[at]


## Brisbane and Geelong made rivals: a final in 2028, a star in 2029.
static func _made() -> Dictionary:
	var s := {}
	Rivalries.final_played(s, _final("GEE", "BRL", 84, 80), 2028)
	Rivalries.add(s, "BRL", "GEE", {"y": 2029, "k": "signed", "id": "x", "name": "Will Ashcroft", "role": "MID", "ovr": 92})
	return s


func _test_two_hurts_make_rivals() -> void:
	var s := {}
	_check(not Rivalries.final_played(s, _final("GEE", "BRL", 84, 80), 2028), "One hurt is not a rivalry")
	_check(not Rivalries.rivals(s, "BRL", "GEE"), "Not rivals yet")
	_check(Rivalries.add(s, "GEE", "BRL", {"y": 2032, "k": "traded", "name": "A B"}), "A second within five seasons, either way round, is")
	_check(Rivalries.rivals(s, "GEE", "BRL") and Rivalries.since(s, "BRL", "GEE") == 2032, "Rivals since the second")
	_check(not Rivalries.add(s, "GEE", "BRL", {"y": 2033, "k": "traded", "name": "C D"}), "They become rivals once")
	var late := {}
	Rivalries.final_played(late, _final("GEE", "BRL", 84, 80), 2028)
	Rivalries.final_played(late, _final("GEE", "BRL", 84, 80), 2033)
	_check(not Rivalries.rivals(late, "BRL", "GEE"), "Five seasons apart is too far")
	_check(Rivalries.final_played(late, _final("BRL", "GEE", 90, 60, "Grand Final", "GF"), 2034), "But the later one still counts with the next")


func _test_what_hurts() -> void:
	var s := {}
	Rivalries.final_played(s, _final("GEE", "BRL", 92, 80), 2028)
	_check(Rivalries.hurts(s, "BRL", "GEE").is_empty(), "A final lost by two goals or more is no hurt")
	Rivalries.final_played(s, _final("GEE", "BRL", 120, 60, "Grand Final", "GF"), 2028)
	_check(Rivalries.hurts(s, "BRL", "GEE").size() == 1, "A Grand Final is, whatever the margin")
	var h: Dictionary = Rivalries.hurts(s, "BRL", "GEE")[0]
	_check(h["club"] == "BRL" and h["by"] == "GEE" and int(h["m"]) == 60, "It hurt the club that lost")
	Rivalries.final_played(s, _final("GEE", "BRL", 120, 60, "Grand Final", "GF"), 2028)
	_check(Rivalries.hurts(s, "BRL", "GEE").size() == 1, "The same final told twice counts once")
	Rivalries.final_played(s, {"home": "GEE", "away": "BRL", "score": [80, 79], "label": "Round 4"}, 2029)
	var draw := _final("GEE", "BRL", 80, 80, "Grand Final", "GF")
	draw["replay_due"] = true
	Rivalries.final_played(s, draw, 2029)
	_check(Rivalries.hurts(s, "BRL", "GEE").size() == 1, "Neither a close game in the season nor a draw to be replayed is a hurt")
	var t := {}
	Rivalries.add(t, "BRL", "GEE", {"y": 2029, "k": "traded", "name": "Good", "ovr": 86})
	_check(not Rivalries.add(t, "BRL", "GEE", {"y": 2029, "k": "signed", "name": "Better", "ovr": 91}), "Two stars in one off-season are one hurt")
	_check(str(Rivalries.hurts(t, "BRL", "GEE")[0]["name"]) == "Better", "And the better one is told")
	_check(Rivalries.add(t, "GEE", "BRL", {"y": 2029, "k": "traded", "name": "Back", "ovr": 86}), "One each way in the same off-season is two")


func _test_never_fades() -> void:
	var s := _made()
	Rivalries.final_played(s, _final("GEE", "BRL", 140, 60, "Semi Final 1", "SF1"), 2050)
	_check(Rivalries.rivals(s, "BRL", "GEE") and Rivalries.since(s, "BRL", "GEE") == 2029, "Twenty years on they are still rivals")
	_check(Rivalries.hurts(s, "BRL", "GEE").size() == 3, "Between rivals every final is kept, however it finished")
	for y in range(2051, 2051 + Rivalries.KEPT + 5):
		Rivalries.final_played(s, _final("GEE", "BRL", 140, 60, "Semi Final 1", "SF1"), y)
	_check(Rivalries.hurts(s, "BRL", "GEE").size() == Rivalries.KEPT, "A long history keeps its newest")
	_check(Rivalries.since_line(s, "BRL", "GEE", GameDB.club_name).contains("Will Ashcroft left Brisbane for Geelong"), "And never forgets how it began")


func _test_fixed_rivalries() -> void:
	_check(Rivalries.rivals({}, "COL", "CAR") and Rivalries.rivals({}, "CAR", "COL"), "Fixed rivals from day one")
	var s := {}
	_check(not Rivalries.final_played(s, _final("COL", "CAR", 120, 60), 2028), "They can't become what they are")
	_check(Rivalries.hurts(s, "COL", "CAR").size() == 1 and Rivalries.since(s, "COL", "CAR") == 0, "Their finals are kept all the same")


func _test_words() -> void:
	var s := _made()
	var name := GameDB.club_name
	var made := Rivalries.made_by(s, "BRL", "GEE")
	_check(Rivalries.sentence(made[0], name) == "Geelong beat Brisbane by 4 points in the 2028 preliminary final.", Rivalries.sentence(made[0], name))
	_check(Rivalries.sentence(made[1], name) == "Brisbane's star midfielder Will Ashcroft left to play for Geelong at the end of the 2029 season.", Rivalries.sentence(made[1], name))
	_check(Rivalries.since_line(s, "BRL", "GEE", name) == "Brisbane and Geelong have been rivals since 2029, when Will Ashcroft left Brisbane for Geelong.",
			Rivalries.since_line(s, "BRL", "GEE", name))
	var traded := {"y": 2030, "k": "traded", "club": "WBD", "by": "GEE", "name": "A B", "role": "RUCK"}
	_check(Rivalries.sentence(traded, name) == "Western Bulldogs traded its star ruckman A B to Geelong at the end of the 2030 season.", Rivalries.sentence(traded, name))
	var gf := {"y": 2030, "k": "gf", "club": "WBD", "by": "GEE", "m": 1, "label": "Grand Final"}
	_check(Rivalries.sentence(gf, name) == "Geelong beat Western Bulldogs by 1 point in the 2030 Grand Final.", Rivalries.sentence(gf, name))


func _test_finals_in_a_career() -> void:
	_fresh()
	GameState._record_rivalries([_final("GEE", "BRL", 84, 80)])
	_check(GameState.rivalry_context("BRL", "GEE").is_empty(), "Nothing to say of one close final")
	GameState._record_rivalries([_final("GEE", "BRL", 100, 60, "Grand Final", "GF")])
	_check(ClubRivals.rivals(GameState, "BRL", "GEE"), "A final and a Grand Final make them rivals")
	var n: Dictionary = GameState.news[0]
	_check(str(n["kind"]) == ClubRivals.KIND and str(n["headline"]) == "Brisbane and Geelong are now rivals"
			or str(n["headline"]) == "Geelong and Brisbane are now rivals", "The papers say so: " + str(n["text"]))
	_check(str(n["standfirst"]).contains("preliminary final") and str(n["standfirst"]).contains("Grand Final"), "And why: " + str(n["standfirst"]))
	var s := NewsFront.story(n, CLUB)
	_check(bool(s["mine"]) and str(s["headline"]) == str(n["headline"]) and str(s["standfirst"]) == str(n["standfirst"]), "It is a story of ours")
	var c := GameState.rivalry_context("BRL", "GEE")
	_check(str(c["title"]) == "Rivals" and str(c["detail"]).contains("have been rivals since"), "The week they play: " + str(c))
	_check(str(GameState.rivalry_context("ADE", "PAD")["title"]) == "The Showdown", "A fixed one goes by its name")


func _test_stars_who_move() -> void:
	_fresh()
	var y := int(GameState.season_year)
	GameState.rivalry_history = {}
	var p := _star("MEL")
	_check(ClubRivals.is_star(GameState, "MEL", p), "A club's best man is its star")
	_check(not ClubRivals.is_star(GameState, "MEL", _star("MEL", 12)), "The thirteenth best is not")
	var club := "MEL"
	var star := _star(club)
	star["age"] = 25.0
	GameState._execute_trade(club, "STK", [star], [_star("STK", 20)])
	var h := Rivalries.hurts(GameState.rivalry_history, club, "STK")
	_check(h.size() == 1 and str(h[0]["k"]) == "traded" and str(h[0]["club"]) == club and int(h[0]["y"]) == y, "A star traded hurts the club he left: " + str(h))
	for row in [[25.0, "FRE", 1, "And it hurts when he signs elsewhere"], [33.0, "NTH", 0, "Nobody blames the club that signs an old star"],
			[33.0, "COL", 1, "Unless the two are rivals already"]]:
		var man := _star(club)
		man["age"] = row[0]
		GameState._release(club, man, true)
		_check(man.has(ClubRivals.MARK), "A star goes into free agency marked")
		GameState._join(row[1], man)
		_check(not man.has(ClubRivals.MARK) and Rivalries.hurts(GameState.rivalry_history, club, row[1]).size() == row[2], row[3])
	GameState.rivalry_history[Rivalries.pair_key("HAW", "SYD")] = {"clubs": ["HAW", "SYD"], "since": 2026, "hurts": [], "made": []}
	var hawk := _star("HAW")
	GameState._execute_trade("HAW", "SYD", [hawk], [_star("SYD", 20)])
	_check(str(GameState.news[0]["headline"]) == "Hawthorn has traded %s to its rival, Sydney" % GameDB.player_display_name(hawk), "A star to a rival is news: " + str(GameState.news[0]["text"]))
	# Cut, retired: nobody took him, so nobody is to blame.
	var cut := _star("RIC")
	GameState._release("RIC", cut, false)
	_check(not cut.has(ClubRivals.MARK), "A man his club cut hurts no one")


func _test_your_board() -> void:
	_fresh()
	GameState.rivalry_history = _made()
	_check(ClubRivals.match_board(GameState, "GEE", 5)[0] == ClubRivals.MATCH and ClubRivals.match_board(GameState, "GEE", -5)[0] == -ClubRivals.MATCH,
			"A rival's game means more either way")
	_check(ClubRivals.match_board(GameState, "MEL", 5)[0] == 0 and ClubRivals.match_board(GameState, "GEE", 0)[0] == 0, "Another club's, or a draw, no more than ever")
	var star := _star(CLUB)
	var other := _star(CLUB, 15)
	_check(ClubRivals.is_star(GameState, CLUB, star), "(setup) Brisbane has a star")
	_check(ClubRivals.warning(GameState, "MEL", [str(star["id"])]) == "", "No word about trading him to anyone else")
	_check(ClubRivals.warning(GameState, "GEE", [str(other["id"])]) == "", "Or about the sixteenth best going to a rival")
	var said := ClubRivals.warning(GameState, "GEE", [str(star["id"])])
	_check(said == "Geelong is Brisbane's rival. If you trade %s to Geelong, Brisbane's board will be angry with you." % GameDB.player_display_name(star), said)
	var men := ClubRivals.sold_to(GameState, "GEE", [str(star["id"]), str(other["id"])])
	var before := GameState.board_confidence()
	_check(men.size() == 1 and ClubRivals.sold(GameState, "GEE", men) != "", "Trade him all the same and you are told")
	_check(GameState.board_confidence() == before - ClubRivals.SOLD, "It costs you with the board")
	_check(ClubRivals.sold(GameState, "GEE", []) == "" and GameState.board_confidence() == before - ClubRivals.SOLD, "No star, no cost")
	# A home-and-away win over them, through the round's own close.
	GameState.last_phase = "regular"
	var at := []
	for opp in ["GEE", "MEL"]:
		GameState.board["confidence"] = 50
		GameState.board.erase("promise")
		GameState._board_after_round([{"home": CLUB, "away": opp, "score": [90, 80], "round": 1, "label": "Round 1", "roster": [[], []]}])
		at.append(GameState.board_confidence())
	_check(at[0] - at[1] == ClubRivals.MATCH, "The same win is worth more against a rival: %s" % [at])


## A club you walk out on to coach its rival takes it harder (ClubTies), whether the rivalry is an old
## one or one your career made; and its page tells the rivalry and what it thinks of you, both.
func _test_club_you_walk_out_on() -> void:
	_fresh()
	ClubTies.walked_out(GameState, "GEE", "FRE")
	_check(int(ClubTies.score(GameState, "GEE", ClubTies.YOU)) == int(ClubTies.LEFT), "A club you leave for one that isn't its rival is mad")
	_check(not ClubRivals.rivals(GameState, "SYD", "FRE"), "Sydney and Fremantle start as no rivals")
	Rivalries.add(GameState.rivalry_history, "SYD", "FRE", {"y": GameState.season_year - 1, "k": "traded", "id": "a", "name": "A", "role": "", "ovr": 90})
	Rivalries.add(GameState.rivalry_history, "SYD", "FRE", {"y": GameState.season_year, "k": "traded", "id": "b", "name": "B", "role": "", "ovr": 90})
	_check(ClubRivals.rivals(GameState, "SYD", "FRE"), "A star gone in each of two seasons made them rivals")
	ClubTies.walked_out(GameState, "SYD", "FRE")
	_check(int(ClubTies.score(GameState, "SYD", ClubTies.YOU)) == int(ClubTies.LEFT_RIVAL), "One you leave for a rival your career made is madder")
	ClubTies.walked_out(GameState, "COL", "CAR")
	_check(int(ClubTies.score(GameState, "COL", ClubTies.YOU)) == int(ClubTies.LEFT_RIVAL), "And so is one you leave for an old rival")


func _test_arc_and_card() -> void:
	_fresh()
	GameState.rivalry_history = _made()
	_check(Presidents.rival_of(GameState, "BRL") == "GCS", "A president hates the fixed rival first")
	_check(Presidents.rival_of(GameState, "NTH") == "", "And nobody when there is none")
	GameState.rivalry_history[Rivalries.pair_key("NTH", "STK")] = {"clubs": ["NTH", "STK"], "since": 2026, "hurts": [{"y": 2026, "k": "gf", "club": "NTH", "by": "STK"}], "made": []}
	_check(Presidents.rival_of(GameState, "NTH") == "STK", "A rivalry the career made gives him one")
	# The coaching story starts only for a rivalry of your own time at the club.
	var st: Dictionary = ClubArcs._st(GameState)
	st["coach"]["clubs"] = [{"code": CLUB, "name": "Brisbane", "from": int(GameState.season_year), "to": 0, "why": "first job"}]
	var hit := func(since: int) -> bool:
		GameState.rivalry_history["BRL|GEE"]["since"] = since
		return not (ClubArcs.trigger(GameState, st, {"id": "rivalry", "trigger": {"kind": "rivalry"}}, {"club": {}, "players": []}, false) as Dictionary).is_empty()
	_check(hit.call(int(GameState.season_year)), "A rivalry that begins on your watch starts your story about it")
	_check(not hit.call(int(GameState.season_year) - 1), "One from before you came doesn't")


func _test_saves() -> void:
	_fresh()
	GameState.rivalry_history = _made()
	var was := JSON.stringify(GameState.rivalry_history)
	_check(GameState.save_career() and GameState.load_career(), "Saves and loads")
	_check(Rivalries.since(GameState.rivalry_history, "BRL", "GEE") == 2029 and JSON.stringify(GameState.rivalry_history) == was, "With the rivalry as it was")


func _test_older_saves() -> void:
	var old := {
		"BRL|GEE": {"clubs": ["BRL", "GEE"], "score": 16, "events": [
			{"id": "2028:Preliminary Final 1:GEE:BRL", "year": 2028, "reason": "close final", "margin": 4, "points": 5},
			{"id": "2030:Grand Final:GEE:BRL", "year": 2030, "reason": "Grand Final meeting", "margin": 30, "points": 6}]},
		"HAW|SYD": {"clubs": ["HAW", "SYD"], "score": 20, "events": [
			{"id": "2028:Round 3:HAW:SYD", "year": 2028, "reason": "close game", "margin": 4, "points": 2}]},
	}
	var s := Rivalries.upgraded(old, [{"year": 2030, "premier": "GEE", "runner_up": "BRL"}])
	_check(Rivalries.since(s, "BRL", "GEE") == 2030, "An older save's finals make rivals by today's rule")
	_check(Rivalries.since_line(s, "BRL", "GEE", GameDB.club_name) == "Brisbane and Geelong have been rivals since 2030, when Geelong beat Brisbane by 30 points in the Grand Final.",
			Rivalries.since_line(s, "BRL", "GEE", GameDB.club_name))
	_check(Rivalries.sentence(Rivalries.made_by(s, "BRL", "GEE")[0], GameDB.club_name) == "Brisbane and Geelong played a preliminary final decided by 4 points in 2028."
			or Rivalries.sentence(Rivalries.made_by(s, "BRL", "GEE")[0], GameDB.club_name) == "Geelong and Brisbane played a preliminary final decided by 4 points in 2028.",
			"Who won it was never kept, so it isn't said: " + Rivalries.sentence(Rivalries.made_by(s, "BRL", "GEE")[0], GameDB.club_name))
	_check(not Rivalries.rivals(s, "HAW", "SYD"), "Close home-and-away games no longer make rivals")
	_check(JSON.stringify(Rivalries.upgraded(s, [])) == JSON.stringify(s), "Upgrading again changes nothing")
	_check(Rivalries.upgraded({}, []).is_empty(), "A save with none has none")


func _test_screens(tree: SceneTree) -> void:
	_fresh()
	GameState.rivalry_history = _made()
	var host := Control.new()
	host.set_anchors_preset(Control.PRESET_FULL_RECT)
	tree.root.add_child(host)
	var ClubPageScript = load("res://scripts/ui/ClubPage.gd")
	for row in [["GEE", true], ["MEL", false], [CLUB, false]]:
		var page: Control = ClubPageScript.open(host, row[0])
		await tree.process_frame
		var told := page.find_child("ClubRivalry", true, false) as RichTextLabel
		_check((told != null) == row[1], "%s: the page %s of a rivalry" % [row[0], "tells" if row[1] else "says nothing"])
		_check(told == null or told.get_parsed_text().contains("have been rivals since 2029, when Will Ashcroft left Brisbane for Geelong."), "It says since when and why")
		page.queue_free()
		await tree.process_frame
	host.queue_free()
	await tree.process_frame
