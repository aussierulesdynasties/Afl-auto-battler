extends SceneTree
## godot --headless --path . --script tests/run_new_dilemmas_tests.gd
## The first new dilemmas (TODO row 214, director 2026-12-31; PlayerCalls.gd,
## CultureCrisis.gd): a dropped man's mate, a blue on the bench, a veteran told he
## will play in the twos, and the culture crisis from its spark to the verdict.
## No match is played: what a round would bring is set on the state by hand.
## Seeded by design: the career uses replay_seed 6161.

var _gs: Node
var _db: Node
var _pc
var _cc
var _stories
var _engine
var _deck
var _arcs
var _club_arcs
var _culture
var _factions
var _opinion
var _promises
var _council
var _bonds
var _copy
var _checks := 0
var _failures: Array[String] = []
const CLUB := "FRE"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	_gs = root.get_node("GameState")
	_db = root.get_node("GameDB")
	_gs.autosave_enabled = false
	_gs.save_path = "user://test_new_dilemmas.save"
	_gs.settings_path = "user://test_new_dilemmas.cfg"
	_pc = load("res://scripts/state/PlayerCalls.gd")
	_cc = load("res://scripts/state/CultureCrisis.gd")
	_stories = load("res://scripts/state/ClubStories.gd")
	_engine = load("res://scripts/sim/StoryEngine.gd")
	_deck = load("res://scripts/sim/StoryDeck.gd")
	_arcs = load("res://scripts/sim/CoachArcs.gd")
	_club_arcs = load("res://scripts/state/ClubArcs.gd")
	_culture = load("res://scripts/sim/Culture.gd")
	_factions = load("res://scripts/sim/Factions.gd")
	_opinion = load("res://scripts/sim/Opinion.gd")
	_promises = load("res://scripts/sim/Promises.gd")
	_council = load("res://scripts/sim/Council.gd")
	_bonds = load("res://scripts/sim/Bonds.gd")
	_copy = load("res://scripts/core/CopyRules.gd")
	_t("_test_words")
	_t("_test_mate_comes")
	_t("_test_mate_answers")
	_t("_test_bench")
	_t("_test_veteran_card")
	_t("_test_veteran_decides")
	_t("_test_the_lie")
	_t("_test_crisis_spark")
	_t("_test_crisis_goals")
	_t("_test_crisis_weeks")
	_t("_test_crisis_exodus")
	_t("_test_crisis_kept")
	_t("_test_crisis_lost")
	_t("_test_save")
	_gs.replay_seed = 0
	print(Ran.line("New dilemmas", self))
	for f in _failures:
		print("FAIL: ", f)
	quit(0 if _failures.is_empty() else 1)


## The career as it was before the first test: the same start for each, without
## the ten seconds a new league takes.
const KEPT := ["relations", "bonds", "factions", "story", "coach_arcs", "board", "news", "last_side", "coach_standing", "trade_requests", "club_labels"]
var _was := {}
var _players := {}
var _finals := {}


func _fresh() -> void:
	if _was.is_empty():
		_gs.reset()
		_gs.replay_seed = 6161
		_gs.start_season(CLUB, _db.club_list(CLUB))
		_gs.tutorials = false
		for k in KEPT:
			_was[k] = _gs.get(k).duplicate(true)
		_finals = _gs.season.finals.duplicate(true)
		for p in _gs.my_list:
			_players[str(p["id"])] = p.duplicate(true)
	for k in KEPT:
		_gs.set(k, _was[k].duplicate(true))
	for p in _gs.my_list:
		var kept: Dictionary = _players[str(p["id"])].duplicate(true)
		p.clear()
		p.merge(kept)
	_gs.season.finals = _finals.duplicate(true)
	_gs.set_selection({})
	_gs.losing_streak = 0
	_gs.week_events = []
	_gs.season.round_index = 5


## Everyone in this week's side played last week.
func _played() -> Array:
	var ids := []
	var side: Dictionary = _gs.current_side()
	for k in side:
		for id in side[k]:
			ids.append(str(id))
	_gs.last_side = ids
	return ids


func _card(tid: String) -> Dictionary:
	return _deck.by_id(_deck.all(), tid)


## Deals only this card, the way the week does. {} when it does not come.
func _deal(tid: String) -> Dictionary:
	for s in range(12):
		var ctx: Dictionary = _stories.context(_gs)
		ctx["seed"] = 900 + s
		_gs.story["last"] = {}
		_gs.story["cats"] = []
		var got: Array = _engine.pick_week([_card(tid)], ctx, _gs.story)
		if not got.is_empty():
			return got[0]
	return {}


func _op(p: Dictionary) -> int:
	return _factions.opinion_of(_gs, p, true)


## A close mate pair: one in the side, one fit and out of it.
func _pair() -> Array:
	var ins := _played()
	var a := {}
	var b := {}
	for p in _gs.my_list:
		if ins.has(str(p["id"])) and b.is_empty():
			b = p
		elif not ins.has(str(p["id"])) and a.is_empty() and int(p.get("injury_weeks", 0)) <= 0:
			a = p
	_gs.bonds = _bonds.ensure(_gs.bonds)
	_bonds.forget(_gs.bonds, str(a["id"]))
	_bonds.forget(_gs.bonds, str(b["id"]))
	_bonds.form(_gs.bonds, str(a["id"]), str(b["id"]), "mate", 2, _gs.season_year)
	return [a, b]


func _test_words() -> void:
	_fresh()
	var bad: Array = _deck.validate(_deck.all())
	_check(bad.is_empty(), "the deck is fit to play: %s" % [bad])
	bad = _arcs.validate(_arcs.all())
	_check(bad.is_empty(), "the arcs are fit to play: %s" % [bad])
	bad = _opinion.check_defs(_opinion.defs())
	_check(bad.is_empty(), "the opinion marks are sound: %s" % [bad])
	var lines := []
	for tid in ["selection_mate_wants_him_back", "selection_veteran_twos", "leadership_bench_clash"]:
		lines.append(JSON.stringify(_card(tid)))
	lines.append(JSON.stringify(_arcs.by_id(_arcs.all(), "culture_crisis")))
	lines.append_array(_cc.HEADLINES)
	for l in lines:
		_check(_copy.words_in(str(l)).is_empty(), "no banned words: %s in %s" % [_copy.words_in(str(l)), str(l).left(60)])
	# Every choice of the crisis carries a gain and a cost, as a deck card's must.
	for b in _arcs.by_id(_arcs.all(), "culture_crisis")["beats"]:
		for c in b["choices"]:
			var chips: Array = _engine.stakes_chips(c["effects"], {"first": "Sam", "his_coach": "Pat"})
			_check(chips.any(func(x): return x["kind"] == "gain") and chips.any(func(x): return x["kind"] == "cost"),
					"%s/%s has a gain and a cost" % [b["id"], c["key"]])
			_check(chips.all(func(x): return str(x["what"]) != "other"), "%s/%s: every chip has an icon" % [b["id"], c["key"]])


func _test_mate_comes() -> void:
	_fresh()
	var pr := _pair()
	_check(_deal("selection_mate_wants_him_back").is_empty(), "nobody comes when nobody was dropped")
	_promises.standing(_gs, true)["dropped"] = [str(pr[0]["id"])]
	_pc.week(_gs)
	var card := _deal("selection_mate_wants_him_back")
	_check(not card.is_empty() and str(card["player_id"]) == str(pr[0]["id"]) and str(card["player_b_id"]) == str(pr[1]["id"]),
			"his close mate comes about him (%s)" % str(card.get("title", "no card")))
	_check(not _promises.standing(_gs, true).has("dropped"), "a drop is read once")
	_check(_deal("selection_mate_wants_him_back").is_empty(), "and brings one card only")
	# A mate who is out of the side himself has nothing to say.
	_fresh()
	pr = _pair()
	(_gs.last_side as Array).erase(str(pr[1]["id"]))
	_promises.standing(_gs, true)["dropped"] = [str(pr[0]["id"])]
	_pc.week(_gs)
	_check(_deal("selection_mate_wants_him_back").is_empty(), "a mate who did not play does not come")


func _test_mate_answers() -> void:
	for choice in [0, 1]:
		_fresh()
		var pr := _pair()
		_promises.standing(_gs, true)["dropped"] = [str(pr[0]["id"])]
		_pc.week(_gs)
		var card := _deal("selection_mate_wants_him_back")
		if card.is_empty():
			_check(false, "the card is dealt")
			return
		var whose: Array = _engine.stakes_chips(card["options"][choice]["effects"], card["facts"]).filter(func(x): return x["what"] == "opinion").map(func(x): return x["when"])
		_check(whose == [str(card["facts"]["first"]), str(card["facts"]["first_b"])], "each opinion says whose it is: %s" % [whose])
		var was := [_op(pr[0]), _op(pr[1]), _promises.authority(_gs)]
		_stories.apply_choice(_gs, card, choice)
		if choice == 0:
			_check(_op(pr[0]) < was[0] and _op(pr[1]) < was[1] and _promises.authority(_gs) > was[2],
					"no: both think less of you, and your Authority rises")
		else:
			_check(_op(pr[0]) > was[0] and _op(pr[1]) > was[1] and _promises.authority(_gs) < was[2],
					"yes: both think more of you, and your Authority falls")
			_check(pr[0].has("expects_game") and _gs.in_current_side(pr[0]), "yes: he is in this week's side, and owed the game")
	# The group itself: enough men, all low enough on you to stay, and a second round keeps it.
	_fresh()
	var two := _pair()
	var n: int = _pc.band_together(_gs, str(two[0]["id"]), str(two[1]["id"]))
	_check(n >= int(_factions.num("min_members")), "their mates make a group (%d)" % n)
	var f: Dictionary = _factions.of_player(_gs, CLUB, str(two[0]["id"]))
	_check(not f.is_empty() and (f["members"] as Array).has(str(two[1]["id"])) and str(f["leader"]) != "", "both of them are in it, and it has a leader")
	var games := {}
	for p in _gs.my_list:
		games[str(p["id"])] = _gs.games_played(p)
	_factions.round_tick(_gs, CLUB, _gs.my_list, true, games, _gs.story_week() + 1)
	_check(not (_factions.of_player(_gs, CLUB, str(two[0]["id"])) as Dictionary).is_empty(), "the group is still there a round later")
	# On the card the chance is the one that is rolled: over many seeds, about a quarter.
	var hits := 0
	for s in range(400):
		if _engine.risk_hit(s, 2026, 6, "x", 25):
			hits += 1
	_check(hits > 60 and hits < 140, "25 in 100 is about that often (%d of 400)" % hits)


func _test_bench() -> void:
	for choice in range(3):
		_fresh()
		_played()
		_gs.losing_streak = 2
		var card := _deal("leadership_bench_clash")
		_check(not card.is_empty(), "a fiery player and his coach go at it after a loss")
		if card.is_empty():
			return
		var p: Dictionary = _gs.list_player(str(card["player_id"]))
		_check(load("res://scripts/sim/Temperament.gd").has(p, "fiery"), "it is a fiery player")
		var c: Dictionary = _pc.line_coach(_gs, p)
		_check(str(card["title"]).contains(str(c["name"])) and str(card["text"]).contains(str(c["role"])), "the card names the coach of his line (%s)" % card["title"])
		var m := _member(str(c["job"]))
		var was := [_op(p), _council.loyalty(_gs, m)]
		_stories.apply_choice(_gs, card, choice)
		var now := [_op(p), _council.loyalty(_gs, m)]
		match choice:
			0:
				_check(now[0] > was[0] and now[1] < was[1], "back the player: %s to %s" % [was, now])
			1:
				_check(now[0] < was[0] and now[1] > was[1], "back the coach: %s to %s" % [was, now])
			2:
				_check(now[0] < was[0] and now[1] < was[1], "stay out: both think less of you, %s to %s" % [was, now])


func _member(job: String) -> Dictionary:
	for m in _council.members(_gs, CLUB):
		if str(m["job"]) == job:
			return m
	return {}


## A veteran in the side with the kid he taught ready behind him.
func _veteran() -> Array:
	var ins := _played()
	var vet := {}
	var kid := {}
	for p in _gs.my_list:
		if vet.is_empty() and ins.has(str(p["id"])):
			vet = p
		elif kid.is_empty() and not ins.has(str(p["id"])) and int(p.get("injury_weeks", 0)) <= 0:
			kid = p
	vet["age"] = 32.0
	vet["contract_years"] = 3
	vet["play_on"] = _gs.season_year + 1   # the ageing rule does not retire him this year
	_gs.bonds = _bonds.ensure(_gs.bonds)
	_bonds.forget(_gs.bonds, str(vet["id"]))
	_bonds.forget(_gs.bonds, str(kid["id"]))
	_bonds.form(_gs.bonds, str(vet["id"]), str(kid["id"]), "protege", 2, _gs.season_year)
	return [vet, kid]


func _test_veteran_card() -> void:
	_fresh()
	var pr := _veteran()
	_check(str(_gs.bond_actor(str(pr[0]["id"]), "protege")) == str(pr[1]["id"]), "the kid is the one he taught")
	var fact: Dictionary = _pc.facts(_gs, pr[0])
	_check(str(fact["twos"]) == "WAFL", "Fremantle's second side plays in the WAFL (%s)" % fact["twos"])
	var where: Dictionary = _card("selection_veteran_twos")["subject"]["where"]
	_check(float(where["age_min"]) >= 30.0, "it is a veteran")
	# Who is ready for his spot: the kid he taught when close, else the best kid of his position.
	var vet := {"id": "v", "pos": "Wing", "overall": 80, "actors": {"protege": "t"}}
	var far := {"id": "t", "pos": "Ruck", "overall": 70, "age": 21.0}
	var near := {"id": "n", "pos": "Wing", "overall": 76, "age": 20.0}
	var better := {"id": "b", "pos": "Wing", "overall": 79, "age": 22.0}
	var older := {"id": "o", "pos": "Wing", "overall": 82, "age": 27.0}
	var playing := {"id": "p", "pos": "Wing", "overall": 80, "age": 22.0, "selected": true}
	var all := [vet, far, near, better, older, playing]
	_check(_engine.understudy(vet, all, {}, {}, 5) == "b", "the best kid of his position who is out of the side")
	far["overall"] = 76
	_check(_engine.understudy(vet, all, {}, {}, 5) == "t", "the kid he taught comes first when he is close")
	_check(_engine.understudy(vet, [vet, older, playing], {}, {}, 5) == "", "nobody when no kid is close")
	for how in ["valued", "straight"]:
		_pc.told(_gs, pr[0], how)
		_check(str(pr[0]["twos_talk"]["how"]) == how and bool(_pc.facts(_gs, pr[0])["twos_told"]), "what you told him is kept (%s)" % how)


func _test_veteran_decides() -> void:
	var liked: Dictionary = _pc.veteran_weights(31.0, 80, 2, 0, false, "straight")
	var disliked: Dictionary = _pc.veteran_weights(31.0, 25, 2, 0, false, "straight")
	_check(liked["stay"] > disliked["stay"] and liked["trade"] < disliked["trade"], "one who rates you is likelier to stay")
	_check(_pc.veteran_weights(31.0, 50, 0, 0, false, "valued")["trade"] == 0.0, "with no club that would play him he can't ask to go")
	_check(_pc.veteran_weights(34.0, 50, 1, 3, true, "valued")["retire"] > _pc.veteran_weights(30.0, 50, 1, 0, false, "valued")["retire"],
			"a worn body makes retirement likelier")
	var seen := {}
	for i in range(100):
		seen[_pc.veteran_answer(_pc.veteran_weights(33.0, 50, 2, 1, false, "valued"), i / 100.0)] = true
	_check(seen.size() == 3, "all three answers can come (%s)" % [seen.keys()])
	_fresh()
	var vet: Dictionary = _veteran()[0]
	vet.erase("play_on")
	_pc.told(_gs, vet, "straight")
	_pc.season_end(_gs)
	var ans := str(vet["twos_talk"].get("answer", ""))
	_check(["stay", "trade", "retire"].has(ans), "at the season's end he has decided (%s)" % ans)
	_check((ans == "trade") == (int(vet.get("faction_out", 0)) == _gs.season_year), "a trade is asked for only when he says so")
	_check((ans == "retire") == (int(vet.get("retiring", 0)) == _gs.season_year + 1), "he retires only when he says so")


func _test_the_lie() -> void:
	for row in [["valued", 6, true], ["valued", 1, false], ["straight", 6, false]]:
		_fresh()
		var vet: Dictionary = _veteran()[0]
		vet["twos_talk"] = {"year": _gs.season_year - 1, "how": row[0], "out": row[1]}
		var was := _op(vet)
		_gs.season.round_index = _pc.VALUED_ROUND
		_pc.week(_gs)
		var fell := was - _op(vet)
		_check((fell == int(_pc.LIE_COST)) if row[2] else fell == 0, "told %s, left out %d weeks: his opinion falls %d" % [row[0], row[1], fell])
		_pc.week(_gs)
		_check(was - _op(vet) == fell, "and he judges it once")


func _low(strand := "together") -> void:
	for i in range(15):
		_culture.change(_gs.relations, CLUB, strand, -6, "Test", _gs.season_year, "Round 1")


func _start_crisis(strand := "together") -> Dictionary:
	_fresh()
	_low(strand)
	_club_arcs.week(_gs)
	return _cc.record(_gs)


func _test_crisis_spark() -> void:
	_fresh()
	_club_arcs.week(_gs)
	_check(not _cc.on(_gs), "a club whose culture holds has no crisis")
	_check(_start_crisis("together").get("mem", {}).get("crisis_spark", "") == "a divided group", "a divided group sparks it")
	_check(str(_gs.week_events[-1]["tid"]) == "arc_crisis_out" and str(_gs.week_events[-1]["text"]).contains("a divided group"),
			"the first card comes that week (%s)" % _gs.week_events[-1]["text"])
	_check(_start_crisis("standards").get("mem", {}).get("crisis_spark", "") == "a group that has let its standards slip", "so do standards that have slipped")
	# It takes over from the hot seat, which stays away while it runs.
	_fresh()
	var st: Dictionary = _club_arcs._st(_gs)
	_arcs.start(st, _arcs.by_id(_arcs.all(), "hot_seat"), _gs.season_year, _gs.story_week(), "", {})
	_low()
	_gs.season.round_index = 9
	_gs.board["confidence"] = 20
	_club_arcs.week(_gs)
	_check(_cc.on(_gs) and not (st["active"] as Dictionary).has("hot_seat"), "it takes over from the hot seat")
	# A club he has just moved to may be divided already: that is not on him until his second year.
	for from in [_gs.season_year, _gs.season_year - 1]:
		_fresh()
		_low()
		_gs.coach_arcs = {}
		st = _club_arcs._st(_gs)
		st["coach"]["clubs"] = [{"code": "GEE", "from": 2020}, {"code": CLUB, "from": from}]
		_club_arcs.week(_gs)
		_check(_cc.on(_gs) == (from < _gs.season_year), "moved in %d: crisis %s" % [from, _cc.on(_gs)])
	# Too late in the year to be a season's probation: it waits for the next one.
	_fresh()
	_low()
	_gs.season.round_index = 20
	_club_arcs.week(_gs)
	_check(not _cc.on(_gs), "it does not start in Round 20")


func _test_crisis_goals() -> void:
	var g: Dictionary = _cc.goal_for("rebuilding", 18, 10)
	_check(_cc.goal_words(g) == "finish 10th or better", "a rebuilding club: %s" % _cc.goal_words(g))
	_check(_cc.met(g, "FRE", 10, {}) and not _cc.met(g, "FRE", 11, {}), "tenth is enough, eleventh is not")
	g = _cc.goal_for("building", 18, 10)
	_check(_cc.goal_words(g) == "win a final", "a wildcard side: %s" % _cc.goal_words(g))
	_check(_cc.met(g, "FRE", 8, {"slots": {"W_WC2": "FRE"}}) and not _cc.met(g, "FRE", 8, {"slots": {"L_WC2": "FRE", "W_WC1": "GEE"}}),
			"winning the wildcard game counts, losing it does not")
	g = _cc.goal_for("contending", 18, 10)
	_check(_cc.goal_words(g) == "make the Grand Final", "a contender: %s" % _cc.goal_words(g))
	_check(_cc.met(g, "FRE", 2, {"premier": "GEE", "runner_up": "FRE"}) and _cc.met(g, "FRE", 2, {"premier": "FRE", "runner_up": "GEE"})
			and not _cc.met(g, "FRE", 1, {"premier": "GEE", "runner_up": "COL", "slots": {"W_QF1": "FRE"}}), "losing it still counts, a preliminary final does not")


## The next weeks' cards in order, each answered with its first choice.
func _test_crisis_weeks() -> void:
	var rec := _start_crisis()
	var order := []
	var news: int = _gs.news.size()
	var board: int = _gs.board_confidence()
	for w in range(12):
		for i in range(_gs.week_events.size()):
			var c: Dictionary = _gs.week_events[i]
			if str(c.get("coach_arc", "")) == "culture_crisis" and not bool(c.get("resolved", false)):
				order.append(str(c["tid"]))
				_check(not str(c["title"]).contains("{") and not str(c["text"]).contains("{"), "%s has no gaps in its words: %s / %s" % [c["tid"], c["title"], c["text"]])
				var out: String = _gs.resolve_card(i, 0)
				_check(not out.contains("{") and out != "", "%s: %s" % [c["tid"], out])
		_gs.season.round_index += 1
		_gs.week_events = []
		_club_arcs.week(_gs)
		_cc.week(_gs)
	_check(order.slice(0, 4) == ["arc_crisis_out", "arc_crisis_hunt", "arc_crisis_support", "arc_crisis_listen"], "the story runs in his order: %s" % [order])
	_check((rec["flags"] as Dictionary).has("told"), "asked, the chairman said what it takes")
	var heads := 0
	for x in _gs.news:
		for h in _cc.HEADLINES:
			if str(x.get("text", x)) == _engine.fill(h, {"club": _db.club_name(CLUB), "journalist": str(_club_arcs._st(_gs)["people"]["journalist"])}):
				heads += 1
	_check(heads >= 10, "the papers run a headline every week (%d, news %d to %d)" % [heads, news, _gs.news.size()])
	_check(_gs.board_confidence() < board, "the board cools (%d to %d)" % [board, _gs.board_confidence()])


func _test_crisis_exodus() -> void:
	_start_crisis()
	var men: Array = _gs.my_list.filter(func(p): return _cc.may_ask_out(_gs, p))
	_check(men.size() >= 5, "some players can ask to go (%d)" % men.size())
	_opinion.change(_gs.relations, _opinion.player_key(str(men[1]["id"])), -20, "Test", _gs.season_year, "Round 1")
	_check(_cc.follow(_gs, str(men[0]["id"])) == _db.player_display_name(men[1]), "the one who likes you least follows")
	_check(int(men[1]["faction_out"]) == _gs.season_year and not _cc.may_ask_out(_gs, men[1]), "he will ask at the season's end, once")
	var rookie: Array = _gs.my_list.filter(func(p): return load("res://scripts/sim/TradeRequests.gd").first_contract(p, _gs.season_year))
	_check(rookie.all(func(p): return not _cc.may_ask_out(_gs, p)), "nobody on his first deal asks out")


## The season ends with the goal met or missed.
func _end_season(goal: Dictionary, met: bool) -> Dictionary:
	var rec := _start_crisis()
	rec["mem"]["goal"] = goal
	_gs.season.finals = {"slots": {("W_WC1" if met else "L_WC1"): CLUB}, "top": [CLUB], "done": true}
	_gs.board["confidence"] = 5 if met else 95
	_gs.board["warned"] = met
	return rec


func _test_crisis_kept() -> void:
	_end_season({"key": "win_final"}, true)
	var out: Dictionary = _gs.my_list.filter(func(p): return _cc.may_ask_out(_gs, p))[0]
	_cc.ask_out(_gs, out)
	for i in range(5):
		_opinion.change(_gs.relations, _opinion.player_key(str(out["id"])), 20, "Test", _gs.season_year, "Round 1")
	_gs._board_season_end()
	_check(not _gs.is_sacked() and not bool(_gs.board.get("warned", false)) and _gs.board_confidence() >= _cc.KEPT_BOARD,
			"win the final and you keep the job, whatever the board thought before (%d%%)" % _gs.board_confidence())
	_check(_culture.value(_gs.relations, CLUB, "together") >= _cc.KEPT_CULTURE, "the group is with you again")
	_check(int(out.get("faction_out", 0)) != _gs.season_year, "a man who thinks the world of you now changes his mind")


func _test_crisis_lost() -> void:
	_end_season({"key": "win_final"}, false)
	var men: Array = _gs.my_list.filter(func(p): return _cc.may_ask_out(_gs, p)).slice(0, 6)
	for p in men:
		for i in range(3):
			_opinion.change(_gs.relations, _opinion.player_key(str(p["id"])), -20, "Test", _gs.season_year, "Round 1")
	_gs._board_season_end()
	_check(_gs.is_sacked(), "miss it and you are sacked, even with a board that was happy")
	var n: int = _gs.my_list.filter(func(p): return int(p.get("faction_out", 0)) == _gs.season_year).size()
	_check(n == _cc.EXODUS_MAX, "the men who like you least ask to go (%d)" % n)
	_check(load("res://scripts/ui/HubScene.gd")._sack_reason() == "You lost the players, and the board acted.", "the hub says why")
	_check(_gs.news.any(func(x): return str(x["text"]).ends_with("The board has sacked you. (goal missed: Win a final)")), "and so does the news, not the goal you met")


func _test_save() -> void:
	var rec := _start_crisis()
	var goal := JSON.stringify(rec["mem"])
	var vet: Dictionary = _veteran()[0]
	_pc.told(_gs, vet, "valued")
	_check(_gs.save_career() and _gs.load_career(), "the career saves and loads")
	_check(_cc.on(_gs) and JSON.stringify(_cc.record(_gs)["mem"]) == goal, "the crisis runs on: %s" % goal)
	_check(str((_gs.list_player(str(vet["id"])).get("twos_talk", {}) as Dictionary).get("how", "")) == "valued", "what the veteran was told is kept")
	_check(_cc.goal_words(_cc.record(_gs)["mem"]["goal"]) == str(rec["mem"]["crisis_goal"]), "and what you have to do still reads the same")
	_gs.delete_saved_career()


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
		push_error(message)


## Runs one test function; it must make at least one check (tests/functions_ran.gd).
const Ran := preload("res://tests/functions_ran.gd")
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)
