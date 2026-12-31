extends RefCounted
## The player managers (PlayerManagers.gd; director, 2026-12-31): who has one, what each kind of
## deal does to his opinion of a coach, what good and bad terms do to a price, a free agent's
## choice and a trade request, the words, undo, an older save and a save and load. No match is
## played: the off-season opens on a season whose rounds are skipped. Run through
## tests/run_player_managers_tests.gd.

const Ran := preload("res://tests/functions_ran.gd")
const SEED := 5117
const CLUB := "CAR"
const OLD_SAVE := "res://tests/fixtures/career_v4_2026-11-26.save.gz"

var failures: Array[String] = []
var checks := 0
var _tree: SceneTree


func run(tree: SceneTree) -> void:
	_tree = tree
	_t("_test_older_save")
	GameState.replay_seed = SEED
	GameState.reset()
	GameState.career_seed = SEED
	GameState.start_season(CLUB, GameDB.club_list(CLUB))
	GameState.tutorials = false
	_t("_test_who_has_one")
	_t("_test_memory")
	_t("_test_wears_off")
	_t("_test_follows_the_coach")
	_t("_test_price")
	_t("_test_requests")
	_t("_test_promises")
	_t("_test_kids")
	_t("_test_words")
	GameState.season.round_index = GameState.season.fixture.size()   # no match is played: the season is over
	GameState.open_offseason()
	_t("_test_own_talks")
	_t("_test_undo")
	_t("_test_free_agent")
	_t("_test_trade")
	await _t("_test_talks_screen")
	_t("_test_save")
	GameState.delete_saved_career()
	GameState.replay_seed = 0
	print(Ran.line("Player managers", self))


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)


func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


## The managers remember nothing.
func _clear() -> void:
	PlayerManagers.put_back(GameState.relations, {})


## His opinion of you.
func _of_you(mid: String) -> int:
	return PlayerManagers.opinion(GameState.relations, mid, Departures.YOU, int(GameState.season_year))


## One of yours with this manager.
func _mine(mid: String, at := 0) -> Dictionary:
	var p: Dictionary = GameState.my_list[at]
	p[PlayerManagers.KEY] = mid
	return p


func _test_who_has_one() -> void:
	var counts := []
	var seen := {}
	for code in GameState.season.lists:
		var list: Array = GameState.season.lists[code]
		var has := list.filter(func(p): return PlayerManagers.of(p) != "")
		counts.append(has.size())
		var least := 999
		for p in has:
			least = mini(least, int(Rating.ovr(p)))
			seen[PlayerManagers.of(p)] = int(seen.get(PlayerManagers.of(p), 0)) + 1
		_check(list.all(func(p): return PlayerManagers.of(p) != "" or int(Rating.ovr(p)) <= least), "%s: the best have one" % code)
	_check(counts.all(func(n): return n == PlayerManagers.A_CLUB), "Five at every club: %s" % [counts])
	_check(seen.size() == PlayerManagers.ALL.size(), "All six have players: %s" % seen)
	var was := {}
	for p in GameState.my_list:
		was[str(p["id"])] = PlayerManagers.of(p)
	PlayerManagers.ensure(GameState)
	_check(GameState.my_list.all(func(p): return was[str(p["id"])] == PlayerManagers.of(p)), "He keeps the manager he has")
	for mid in PlayerManagers.ALL:
		var who := str(PlayerManagers.ALL[mid]["name"])
		_check(GameDB.players.all(func(p): return str(p.get("real_name", "")) != who), "%s is nobody real in the game" % who)


func _test_memory() -> void:
	for mid in PlayerManagers.ALL:
		for kind in PlayerManagers.MOVES:
			_clear()
			var p := _mine(mid)
			PlayerManagers.note(GameState, CLUB, p, kind)
			var want := 50 + PlayerManagers.size(mid, kind)
			if kind == "kids" and mid != "costigan":
				want = 50
			_check(_of_you(mid) == want, "%s after %s: %d, not %d" % [mid, kind, _of_you(mid), want])
			PlayerManagers.note(GameState, CLUB, p, kind)
			_check(_of_you(mid) == want, "The same thing with the same player counts once a season")
	_check(PlayerManagers.size("tully", "word") == -20 and PlayerManagers.size("rakic", "low") == -12
			and PlayerManagers.size("sayers", "full") == 10 and PlayerManagers.size("stavrou", "sent") == 10
			and PlayerManagers.size("pruitt", "word") == -10, "Each has the one thing that counts double")
	_clear()
	for i in range(12):
		PlayerManagers.note(GameState, CLUB, _mine("tully", i), "word" if i == 0 else "broke")
	var e: Dictionary = GameState.relations[PlayerManagers.key("tully", Departures.YOU)]
	_check(_of_you("tully") == 50 - PlayerManagers.MOST, "A grudge has a floor")
	_check((e["log"] as Array).size() == PlayerManagers.LOG_KEEP and str(e["log"][0]["k"]) == "word", "The biggest thing is never lost")
	_clear()
	var none: Dictionary = GameState.my_list[30]
	none.erase(PlayerManagers.KEY)
	PlayerManagers.note(GameState, CLUB, none, "word")
	_check(PlayerManagers.kept(GameState.relations).is_empty() and PlayerManagers.off(GameState, CLUB, none) == 0.0,
			"A player with no manager leaves nothing behind")


func _test_wears_off() -> void:
	_clear()
	var year := int(GameState.season_year)
	PlayerManagers.note(GameState, CLUB, _mine("pruitt"), "word")
	PlayerManagers.note(GameState, CLUB, _mine("tully", 1), "word")
	var after := func(mid: String, n: int) -> int: return PlayerManagers.opinion(GameState.relations, mid, Departures.YOU, year + n)
	_check(after.call("pruitt", 1) == 40 and after.call("pruitt", 2) == 50, "Pruitt has forgotten it two years on")
	_check(after.call("tully", 15) == 30, "Tully never does")


func _test_follows_the_coach() -> void:
	_clear()
	var p := _mine("tully")
	PlayerManagers.note(GameState, CLUB, p, "word")
	var other := {}
	for code in GameState.season.lists:
		if str(code) != CLUB:
			other[str(code)] = PlayerManagers.terms(GameState, str(code), p)
	_check(PlayerManagers.terms(GameState, CLUB, p) == -1 and other.values().all(func(t): return t == 0), "It is between him and you, not the league")
	GameState.my_club = "GEE"
	_check(PlayerManagers.terms(GameState, "GEE", p) == -1 and PlayerManagers.terms(GameState, CLUB, p) == 0, "You take it to your next club")
	GameState.my_club = CLUB
	# A rival coach by the same rule, and his goes with him.
	var cid := str(GameState.coach_of_record("GEE"))
	PlayerManagers.note(GameState, "GEE", p, "word")
	_check(PlayerManagers.terms(GameState, "GEE", p) == -1 and GameState.relations.has(PlayerManagers.key("tully", cid)), "Rivals are remembered too")
	_check(is_equal_approx(PlayerManagers.off(GameState, "GEE", p), -PlayerManagers.PRICE), "...at the same price")


func _test_price() -> void:
	_clear()
	var p := _mine("tully")
	var base := GameState.resign_off(CLUB)
	var ask := Contracts.asking_salary(p, GameState.resign_off(CLUB, p))
	_check(GameState.resign_off(CLUB, p) == base, "Nothing changes until he has dealt with you")
	PlayerManagers.note(GameState, CLUB, p, "word")
	var dear := Contracts.asking_salary(p, GameState.resign_off(CLUB, p))
	_clear()
	PlayerManagers.note(GameState, CLUB, _mine("sayers"), "full")
	var cheap := Contracts.asking_salary(p, GameState.resign_off(CLUB, p))
	var bare := Contracts.asking_salary(p)
	_check(absi(dear - ask - roundi(bare * 0.05)) <= 1000 and absi(ask - cheap - roundi(bare * 0.05)) <= 1000,
			"5%% either way: %d, %d, %d" % [cheap, ask, dear])


func _test_requests() -> void:
	var pool := ["A", "B", "C", "D", "E"]
	_check(TradeRequests.choose("home", pool) == {"why": "home", "to": ["A", "B", "C"]}, "No managers in it: as it always was")
	_check(TradeRequests.choose("home", pool, {"E": 1}) == {"why": "home", "to": ["E", "A", "B"], "put": ["E"]}, "Good terms put a club on")
	_check(TradeRequests.choose("home", pool, {"B": -1}) == {"why": "home", "to": ["A", "C", "D"], "cut": ["B"]}, "Bad terms leave it off")
	_check(TradeRequests.choose("home", ["A", "B"], {"A": -1, "B": -1}) == {"why": "home", "to": ["A", "B"]}, "With nowhere else he still names them")
	_check(TradeRequests.choose("home", pool, {"Z": 1})["to"] == ["A", "B", "C"], "Only a club he would go to")
	_clear()
	var p := _mine("tully")
	PlayerManagers.note(GameState, CLUB, p, "word")
	_check(PlayerManagers.terms_all(GameState, p, GameState.season.lists.keys()) == {CLUB: -1}, "Only the clubs he has a view of")
	var line := PlayerManagers.cut_line(GameState, p, "Geelong")
	_check(line.ends_with("because his manager, Merv Tully, has a low opinion of you. You broke a promise to %s in %d." % [GameDB.player_display_name(p), int(GameState.season_year)]), line)


func _test_promises() -> void:
	_clear()
	var p := _mine("tully")
	Promises.settle(GameState, p, "game", "kept")
	_check(_of_you("tully") == 50, "A game this week is not a thing he keeps")
	Promises.settle(GameState, p, "run", "kept")
	_check(_of_you("tully") == 55, "A run you promised and gave is")
	Promises.settle(GameState, p, "deal", "broken")
	_check(_of_you("tully") == 35, "A promised deal that never came")
	Promises.settle(GameState, {}, "win", "broken")
	_check(_of_you("tully") == 35, "The board's promise is nothing to him")


func _test_kids() -> void:
	_clear()
	var kid := _mine("costigan", 2)
	var was := float(kid["age"])
	kid["age"] = 20.0
	var tally: Dictionary = GameState.season_tally.duplicate(true)
	GameState.season_tally[str(kid["id"])] = {"games": PlayerManagers.KID_GAMES - 1}
	PlayerManagers.season_end(GameState)
	_check(_of_you("costigan") == 50, "Not enough games")
	GameState.season_tally[str(kid["id"])] = {"games": PlayerManagers.KID_GAMES}
	PlayerManagers.season_end(GameState)
	_check(_of_you("costigan") == 60, "A season of games for a kid of hers")
	GameState.season_tally = tally
	kid["age"] = was


func _test_words() -> void:
	_clear()
	for mid in PlayerManagers.ALL:
		var p := _mine(mid)
		var fresh := PlayerManagers.talk(GameState, p)
		_check(int(fresh["opinion"]) == 50 and str(fresh["past"]).contains("You haven't dealt with %s before." % PlayerManagers.ALL[mid]["name"]), "%s: %s" % [mid, fresh])
	_check(str(PlayerManagers.talk(GameState, _mine("tully"))["style"]).contains("takes 20 points off his opinion")
			and str(PlayerManagers.talk(GameState, _mine("costigan"))["style"]).contains("aged 22 or younger who plays 12 senior games for you in a season adds 10 points"),
			"What each manager cares about gives the real size")
	var p := _mine("sayers")
	PlayerManagers.note(GameState, CLUB, _mine("sayers", 1), "full")
	var other := GameDB.player_display_name(GameState.my_list[1])
	var m := PlayerManagers.talk(GameState, p)
	var said := str(m["past"])
	_check(str(m["opinion_line"]) == "Bron Sayers' opinion of you" and int(m["opinion"]) == 60, "Where you stand: %s" % m)
	_check(said == "You paid %s the full asking price in %d, so Bron Sayers' players now ask us for 5%% less money." % [other, int(GameState.season_year)], said)
	_clear()
	PlayerManagers.note(GameState, CLUB, p, "word")
	PlayerManagers.note(GameState, CLUB, _mine("sayers", 1), "kept")
	PlayerManagers.note(GameState, CLUB, _mine("sayers", 2), "word")
	_check(PlayerManagers.brings_up(GameState, p).contains(GameDB.player_display_name(GameState.my_list[2])), "The newest of the biggest that fit")
	for kind in PlayerManagers.SAID:
		_check(CopyRules.check(str(PlayerManagers.SAID[kind]) % ["Tom Green", 2028]).is_empty(), "%s reads in the game's voice" % kind)
	var plain: Dictionary = GameState.my_list[30]
	_check(PlayerManagers.talk(GameState, plain).is_empty(), "Nobody for a player without one")


## Your expiring player who would take less than he asks, with room for him.
func _expiring(bends := true) -> Dictionary:
	for p in Contracts.expiring(GameState.my_list):
		if bool(p.get("resigned", false)) or p.has("talks") or GameState.retiring_now(p) or GameState.resign_refused(p):
			continue
		var least := Contracts.lowest(p, int(Contracts.wants(p)["years"]))
		if not bends or (least < Contracts.asking_salary(p) and least > 2 * Contracts.senior_min()):
			return p
	return {}


func _test_own_talks() -> void:
	_clear()
	GameState.salary_cap = 60000000
	var p := _expiring()
	_check(not p.is_empty(), "(setup) someone to talk to")
	p[PlayerManagers.KEY] = "rakic"
	var id := str(p["id"])
	var years := int(Contracts.wants(p)["years"])
	var r := GameState.offer_contract(id, Contracts.senior_min(), years)
	_check(str(r["answer"]) == "counter" and _of_you("rakic") == 38, "A low offer (%s): %d" % [r, _of_you("rakic")])
	r = GameState.offer_contract(id, Contracts.senior_min(), years)
	_check(str(r["answer"]) == "walk" and _of_you("rakic") == 33, "Talks break down (%s): %d" % [r, _of_you("rakic")])
	_clear()
	p.erase("talks")
	var q := p.duplicate(true)
	r = GameState.offer_contract(id, Contracts.asking_salary(p, GameState.resign_off(CLUB, p)), years)
	_check(bool(r["ok"]) and _of_you("rakic") == 55, "Full price first up: %s %d" % [r, _of_you("rakic")])
	# He knocks one back first: the same money is no favour.
	GameState.undo_recruit()
	p["talks"] = {"failed": 1}
	r = GameState.offer_contract(id, Contracts.asking_salary(q, GameState.resign_off(CLUB, q)), years)
	_check(bool(r["ok"]) and _of_you("rakic") == 50, "Full price after haggling: %s %d" % [r, _of_you("rakic")])


func _test_undo() -> void:
	_clear()
	var p := _expiring()
	_check(not p.is_empty(), "(setup) another to talk to")
	p[PlayerManagers.KEY] = "sayers"
	PlayerManagers.note(GameState, CLUB, _mine("tully", 3), "word")
	GameState.offer_contract(str(p["id"]), Contracts.asking_salary(p, GameState.resign_off(CLUB, p)), int(Contracts.wants(p)["years"]))
	_check(_of_you("sayers") == 60, "Full price to Sayers counts double")
	_check(bool(GameState.undo_recruit()["ok"]) and _of_you("sayers") == 50 and _of_you("tully") == 30, "Undone, it never happened, and the rest stands")


func _test_free_agent() -> void:
	_clear()
	_check(not GameState.free_agents.is_empty(), "(setup) free agents")
	var p: Dictionary = GameState.free_agents[0]
	for q in GameState.free_agents:
		if int(Rating.ovr(q)) > int(Rating.ovr(p)):
			p = q
	p[PlayerManagers.KEY] = "tully"
	var ask := Contracts.asking_salary(p)
	var flat := GameState.fa_offer_worth(str(p["id"]), ask, 2)
	PlayerManagers.note(GameState, CLUB, p, "word")
	var bad := GameState.fa_offer_worth(str(p["id"]), ask, 2)
	_check(absi(flat - bad - roundi(ask * 0.05)) <= 20000, "Our offer counts for 5%% less with him: %d then %d of %d" % [flat, bad, ask])
	var a := {"club": "A", "salary": ask, "years": 2, "role": "ground", "finish_t": 0.5}
	var b := a.duplicate()
	b["mgr"] = PlayerManagers.points(GameState, CLUB, p)
	_check(Contracts.prefers_why(p, a, b) == [true, "fa_manager"], "Level offers: he goes where his manager would sooner deal")
	# Outbidding a rival is no favour; full price with nobody else in it is.
	_clear()
	PlayerManagers.signed(GameState, CLUB, {"id": "x", "manager": "tully", "offers": [{"club": "GEE"}, {"club": CLUB}]}, 500000, 500000, 450000, 0)
	_check(_of_you("tully") == 50, "A contested free agent")
	PlayerManagers.signed(GameState, CLUB, {"id": "x", "manager": "tully", "offers": [{"club": CLUB}]}, 500000, 500000, 450000, 0)
	_check(_of_you("tully") == 55, "One nobody else wanted")
	_check(Contracts.offer_view(p, b.merged({"mgr": 1.0}, true), a, "Geelong", "Tom Green") == "Tom Green's manager gets on better with Geelong's coach.", "His view of the offer names him")
	_check(AiReasons.line("fa_manager", {"player": "Tom", "club": "Geelong"}).contains("his manager gets on better with the Geelong coach"), "The reason has words")


func _test_trade() -> void:
	_clear()
	var p := _mine("stavrou", 5)
	var id := str(p["id"])
	GameState.trade_requests[id] = {"why": "home", "to": ["GEE"], "club": CLUB}
	_check(not GameState._request_line(p, GameState.trade_requests[id]).contains("Stavrou"), "Nothing said when he changed nothing")
	var theirs: Dictionary = GameState.season.lists["GEE"][20]
	GameState._execute_trade(CLUB, "GEE", [p], [theirs])
	_check(_of_you("stavrou") == 60, "He went where he asked to go: %d" % _of_you("stavrou"))
	var line := GameState._request_line(theirs.merged({PlayerManagers.KEY: "stavrou"}), {"why": "home", "to": [CLUB], "club": "GEE", "put": [CLUB]})
	_check(line.ends_with("would join our club, because his manager, Con Stavrou, has a high opinion of you."), line)
	_clear()
	var n := _mine("stavrou", 6)
	GameState._execute_trade(CLUB, "GEE", [n], [GameState.season.lists["GEE"][21]])
	_check(_of_you("stavrou") == 50, "A trade he never asked for is no favour")


func _test_talks_screen() -> void:
	_clear()
	var p := _expiring(false)
	p[PlayerManagers.KEY] = "tully"
	PlayerManagers.note(GameState, CLUB, _mine("tully", 3), "word")
	var scene: Control = load("res://scenes/OffseasonScene.tscn").instantiate()
	_tree.root.add_child(scene)
	await _tree.process_frame
	scene._open_talks(str(p["id"]))
	await _tree.process_frame
	var box: Node = scene.find_child("TalkManager", true, false)
	var words := "" if box == null else " ".join(PackedStringArray(box.find_children("*", "Label", true, false).map(func(l): return l.text)))
	_check(words.contains("Merv Tully is %s manager." % CopyRules.possessive(GameDB.player_display_name(p))) and words.contains("Merv Tully's opinion of you: 30 out of 100") and words.contains("5% more money"), "On the talks sheet: %s" % words)
	scene.queue_free()
	await _tree.process_frame


func _test_save() -> void:
	var was := JSON.stringify(PlayerManagers.kept(GameState.relations))
	var who := {}
	for p in GameState.my_list:
		who[str(p["id"])] = PlayerManagers.of(p)
	_check(was != "{}" and GameState.save_career() and GameState.load_career(), "(setup) saved and loaded")
	_check(JSON.stringify(PlayerManagers.kept(GameState.relations)) == was, "They remember it after a save and load")
	_check(GameState.my_list.all(func(p): return who[str(p["id"])] == PlayerManagers.of(p)), "...and look after the same players")


## A career from before there were managers: the best few get one, and nobody makes up a past.
func _test_older_save() -> void:
	var f := FileAccess.open(GameState.save_path, FileAccess.WRITE)
	f.store_buffer(FileAccess.get_file_as_bytes(OLD_SAVE).decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP))
	f.close()
	_check(GameState.load_career(), "(setup) the older save loads")
	var ok := true
	for code in GameState.season.lists:
		var n := (GameState.season.lists[code] as Array).filter(func(p): return PlayerManagers.of(p) != "").size()
		ok = ok and n == PlayerManagers.A_CLUB
	_check(ok, "Five at every club have a manager")
	_check(PlayerManagers.kept(GameState.relations).is_empty(), "None of them has dealt with you yet")
	_check(GameState.my_list.all(func(p): return GameState.resign_off(GameState.my_club, p) == GameState.resign_off(GameState.my_club)), "Every price is as it was")
