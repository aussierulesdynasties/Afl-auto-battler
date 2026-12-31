extends RefCounted
## Run by tests/run_comebacks_tests.gd (suite "comebacks").
## A player traded or delisted without asking to leave comes back a little hurt
## (Comebacks.gd, director 2026-12-31): who takes the mark and who does not, its
## size and how it fades, the words, every club by the same rule, an undone
## signing, a new coach, a save and an older save.

var _tree: SceneTree
var checks := 0
var failures: Array[String] = []

## Seeded: the career runs from SUITE_SEED.
const SUITE_SEED := 2027
const Ran := preload("res://tests/functions_ran.gd")


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)


func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func run(tree: SceneTree) -> void:
	_tree = tree
	await _tree.process_frame
	GameState.replay_seed = SUITE_SEED
	GameState.autosave_enabled = false
	GameState.save_path = "user://test_comebacks.save"
	GameState.settings_path = "user://test_comebacks.cfg"
	GameState.delete_saved_career()
	_t("_test_who_is_owed")
	_t("_test_mild")
	_t("_test_back_with_you")
	_t("_test_rival_club")
	_t("_test_signed_and_undone")
	_t("_test_before_free_agency")
	_t("_test_new_coach")
	_t("_test_club_yet_to_play")
	_t("_test_save")
	GameState.delete_saved_career()
	GameState.replay_seed = 0
	print(Ran.line("Comebacks", self))
	for f in failures:
		print("  FAIL: " + f)


func _start() -> void:
	GameState.reset()
	GameState.start_season("MEL", GameDB.club_list("MEL"))
	GameState.tutorials = false


## Trade `p` from one club to another for nothing, the way a trade moves him.
func _trade(p: Dictionary, from: String, to: String) -> void:
	GameState._execute_trade(from, to, [p], [])


func _marks(id: String) -> Array:
	return Opinion.mods(GameState.relations, Opinion.player_key(id)).filter(func(m): return m["k"] == Comebacks.MARK)


func _test_who_is_owed() -> void:
	var cases := [
		["traded by him", "traded", {"coach": "c1"}, true],
		["delisted by him", "delisted", {"coach": "c1"}, true],
		["let go by another coach", "traded", {"coach": "c2"}, false],
		["let go by the club itself", "delisted", {"coach": Departures.CLUB}, false],
		["asked for the trade", "traded", {"coach": "c1", "asked": "home"}, false],
		["left as a free agent", "free_agent", {"coach": "c1"}, false],
		["turned down a new deal before free agency", "delisted", {"coach": "c1", "own": true}, false],
		["retired", "retired", {"coach": "c1"}, false],
		["already back once", "traded", {"coach": "c1", "back": 2030}, false],
	]
	for c in cases:
		var s := {}
		Departures.add(s, "p", 2029, "", "FRE", c[1], "GEE", c[2])
		_check(not Comebacks.owed(s, "p", "c1").is_empty() == bool(c[3]), "%s: owed %s" % [c[0], c[3]])
	var s := {}
	Departures.add(s, "p", 2029, "", "FRE", "traded", "GEE", {"coach": "c1"})
	Departures.add(s, "p", 2031, "", "GEE", "delisted", "", {"coach": "c2"})
	_check(int(Comebacks.owed(s, "p", "c1").get("y", 0)) == 2029, "What another coach did since does not wipe it")
	Departures.came_back(s, "p", "c1", 2032)
	_check(Comebacks.owed(s, "p", "c1").is_empty() and not Comebacks.owed(s, "p", "c2").is_empty(), "Back with one coach settles that coach only")
	Departures.add(s, "p", 2033, "", "FRE", "free_agent", "GEE", {"coach": "c1"})
	_check(Comebacks.owed(s, "p", "c1").is_empty(), "The last time he left by his own choice")
	Departures.add(s, "p", 2035, "", "FRE", "traded", "GEE", {"coach": "c1"})
	_check(int(Comebacks.owed(s, "p", "c1").get("y", 0)) == 2035, "Let go again, hurt again")
	_check(Comebacks.owed({}, "p", "c1").is_empty() and Comebacks.owed(s, "p", "").is_empty(), "No record or no coach: nothing")


func _test_mild() -> void:
	var v := float(Opinion.def(Comebacks.MARK).get("v", 0.0))
	_check(v < 0.0 and v > float(Opinion.def("dropped")["v"]), "Milder than being left out of the side for a week (%.1f)" % v)
	var line := int(Factions.num("join_line"))
	_check(50 + int(v) >= line, "On its own it never puts him with an unhappy group (%d, line %d)" % [50 + int(v), line])
	var rel := {}
	Opinion.add(rel, "p:x", Comebacks.MARK, 2030, "Off-season", "MEL", 1.0, Departures.YOU)
	for i in range(6):
		Opinion.fade_round(rel)
	_check(Opinion.mods(rel, "p:x").is_empty(), "It is gone after six rounds")


func _test_back_with_you() -> void:
	_start()
	var p: Dictionary = GameState.my_list[5]
	var id := str(p["id"])
	var name := GameDB.player_display_name(p)
	var year := int(GameState.season_year)
	_check(Comebacks.page_line(GameState, p) == "", "(setup) nothing between you yet")
	_trade(p, "MEL", "GEE")
	_check(_marks(id).is_empty(), "Being traded marks nothing at his new club")
	_check(Comebacks.page_line(GameState, p) == "%s is still a little hurt that you traded him to Geelong in %d." % [name, year],
			"His page says so before you bring him back: %s" % Comebacks.page_line(GameState, p))
	_trade(p, "GEE", "MEL")
	var m := _marks(id)
	_check(m.size() == 1 and float(m[0]["v"]) == float(Opinion.def(Comebacks.MARK)["v"]), "Back with you, he is a little hurt: %s" % [m])
	_check(not m.is_empty() and str(m[0]["why"]) == "You traded %s to Geelong in %d, and he is still a little hurt" % [name, year],
			"Why, on his page: %s" % [m])
	var said := "%s is back at Melbourne, but he is still a little hurt that you traded him to Geelong in %d." % [name, year]
	_check(GameState.news.any(func(n): return n["text"] == said), "The news says it: %s" % [GameState.news.slice(0, 2)])
	_check(Comebacks.page_line(GameState, p) == "", "Said once he is back, not again")
	# He asks for the next one himself.
	GameState.trade_requests[id] = {"why": "home", "to": ["GEE"], "club": "MEL"}
	GameState.relations.erase("p:" + id)
	_trade(p, "MEL", "GEE")
	_trade(p, "GEE", "MEL")
	_check(_marks(id).is_empty(), "He asked for the trade, so nothing hurts")


func _test_rival_club() -> void:
	_start()
	var p: Dictionary = GameState.season.lists["GEE"][5]
	var id := str(p["id"])
	var news: int = GameState.news.size()
	_trade(p, "GEE", "COL")
	_trade(p, "COL", "GEE")
	var m := _marks(id)
	var coach := str(Coaches.staff(GameState.coaches, "GEE").get("SC", ""))
	_check(m.size() == 1 and str(m[0]["src"]) == coach and coach != "" and float(m[0]["v"]) == float(Opinion.def(Comebacks.MARK)["v"]),
			"A rival coach's player takes the same mark: %s" % [m])
	_check(not GameState.news.slice(0, GameState.news.size() - news).any(func(n): return str(n["text"]).contains("hurt")), "A rival's is not your news")
	# Your player, taken by his club: nothing to do with you.
	_trade(p, "GEE", "MEL")
	_check(_marks(id).is_empty(), "You never let him go, and what was between him and his old coach stays there")


func _test_signed_and_undone() -> void:
	_start()
	GameState.season.round_index = GameState.season.fixture.size()   # no match is played: the season is over
	GameState.open_offseason()
	var mine: Array = GameState.my_list.duplicate()
	mine.sort_custom(func(x, y): return int(Rating.ovr(x)) < int(Rating.ovr(y)))
	var id := str(mine[0]["id"])
	GameState.release_player(id)
	var p: Dictionary = GameState.free_agent(id)
	_check(Comebacks.page_line(GameState, p).contains("you delisted him in"), "A free agent you delisted: %s" % Comebacks.page_line(GameState, p))
	var before: String = JSON.stringify(GameState.relations.get("p:" + id, {}))
	var snap := RecruitUndo.snapshot(GameState, id)
	GameState._sign_fa(p, "MEL", 200000, 1)
	RecruitUndo.push(GameState, snap, "sign", p)
	_check(_marks(id).size() == 1, "Signed back, he is a little hurt")
	_check(bool(RecruitUndo.undo(GameState)["ok"]) and JSON.stringify(GameState.relations.get("p:" + id, {})) == before
			and not Comebacks.owed(GameState.career_facts, id, Departures.YOU).is_empty(), "Undo the signing and it never happened")


func _test_before_free_agency() -> void:
	var s := {}
	Departures.add(s, "p", 2005, "", "FRE", "delisted", "", {"coach": "you"})
	Departures.own_choice(s, "p")
	_check(Departures.waiting(s, "p") and bool(Departures.all(s, "p")[0]["own"]), "Before free agency a player who walked is on record as his own choice")
	Departures.joined(s, "p", "FRE", 2005)
	_check(not Departures.waiting(s, "p"), "At a club again")
	Departures.add(s, "q", 2030, "", "FRE", "free_agent", "", {"coach": "you"})
	Departures.own_choice(s, "q")
	_check(not bool(Departures.all(s, "q")[0]["own"]), "A free agent's record is left as it is")


func _test_new_coach() -> void:
	_start()
	var p: Dictionary = GameState.season.lists["GEE"][5]
	_trade(p, "GEE", "COL")
	_trade(p, "COL", "GEE")
	Comebacks.new_coaches(GameState)
	_check(_marks(str(p["id"])).size() == 1, "The same coach: it stays")
	GameState.my_club = "GEE"
	Comebacks.new_coaches(GameState)
	_check(_marks(str(p["id"])).is_empty(), "You take over his club: you did not let him go")
	# You take over the club that has a player you once traded, then bring him to the next one.
	_start()
	p = GameState.my_list[5]
	var id := str(p["id"])
	_trade(p, "MEL", "GEE")
	GameState.my_club = "GEE"
	Comebacks.new_coaches(GameState)
	_check(_marks(id).is_empty(), "Nobody brought him back, so nothing is marked")
	GameState.my_club = "COL"
	Comebacks.new_coaches(GameState)
	_check(Comebacks.page_line(GameState, p) == "", "You have coached him since: it is settled")
	_trade(p, "GEE", "COL")
	_check(_marks(id).is_empty(), "Nor does it come up when he follows you")
	# One you let go at the last club, signed at the next.
	var q: Dictionary = GameState.season.lists["COL"][5]
	_trade(q, "COL", "FRE")
	GameState.my_club = "GEE"
	Comebacks.new_coaches(GameState)
	_trade(q, "FRE", "GEE")
	_check(_marks(str(q["id"])).size() == 1 and GameState.news.any(func(n): return str(n["text"]).begins_with(
			"%s joins Geelong, but he is still a little hurt that you traded him to Fremantle in " % GameDB.player_display_name(q))),
			"He remembers you at another club: %s" % GameState.news[0]["text"])


## A new club still building its list, coached by you.
func _test_club_yet_to_play() -> void:
	_start()
	var p: Dictionary = GameState.my_list[5]
	_trade(p, "MEL", "GEE")
	GameState.my_club = "TAS"
	ExpansionBuild._sign(GameState, "TAS", p, 200000, 1)
	_check(_marks(str(p["id"])).size() == 1, "A player you let go joins your new club before it has played")


func _test_save() -> void:
	_start()
	var p: Dictionary = GameState.my_list[5]
	var q: Dictionary = GameState.my_list[6]
	_trade(p, "MEL", "GEE")
	_trade(p, "GEE", "MEL")
	_trade(q, "MEL", "GEE")
	_check(GameState.save_career() and GameState.load_career() and _marks(str(p["id"])).size() == 1
			and not Comebacks.owed(GameState.career_facts, str(q["id"]), Departures.YOU).is_empty()
			and Comebacks.owed(GameState.career_facts, str(p["id"]), Departures.YOU).is_empty(), "All of it is the same after a save and reload")
	# An older save has no record of who let him go: nothing is guessed.
	GameState.career_facts = {}
	_check(GameState.save_career() and GameState.load_career(), "A save with no record loads")
	for r in GameState.season.lists["GEE"]:
		if str(r["id"]) == str(q["id"]):
			_trade(r, "GEE", "MEL")
			break
	_check(_marks(str(q["id"])).is_empty(), "He comes back with nothing against you")
