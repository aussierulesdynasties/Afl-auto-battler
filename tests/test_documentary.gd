extends RefCounted
## The documentary crew (Documentary.gd); run by tests/run_documentary_tests.gd.

const Ran := preload("res://tests/functions_ran.gd")
const CLUB := "GEE"
const RIVAL := "CAR"
var _tree: SceneTree
var _gs: Node
var _db: Node
var _d
var _f
var _opinion
var _made
var _checks := 0
var _failures: Array[String] = []
var _first := {}
var _start := {}


func run(tree: SceneTree) -> Array:
	_tree = tree
	_gs = tree.root.get_node("GameState")
	_db = tree.root.get_node("GameDB")
	_gs.autosave_enabled = false
	_gs.save_path = "user://test_documentary.save"
	_gs.settings_path = "user://test_documentary.cfg"
	_d = load("res://scripts/state/Documentary.gd")
	_f = load("res://scripts/state/Feuds.gd")
	_opinion = load("res://scripts/sim/Opinion.gd")
	_made = load("res://tests/made_season.gd")
	_gs.reset()
	_gs.replay_seed = 4242
	_gs.career_seed = 4242
	_gs.start_season(CLUB, _db.club_list(CLUB))
	_gs.tutorials = false
	_first = _gs._save_state().duplicate(true)
	_t("_test_first_season")
	_t("_test_whose_turn")
	_t("_test_offer")
	_t("_test_say_no")
	_t("_test_only_training")
	_t("_test_fight")
	_t("_test_feud")
	_t("_test_promise")
	_t("_test_group")
	_t("_test_three_times_at_most")
	_t("_test_words")
	_t("_test_rival_year")
	_over()
	_t("_test_cut")
	_t("_test_air_known")
	_t("_test_air_promise")
	_t("_test_quiet_show")
	_t("_test_rival_airs")
	_t("_test_left_the_club")
	_t("_test_save_and_old_save")
	_t("_test_whole_offseason")
	await _t("_test_sheet")
	_gs.delete_saved_career()
	_gs.reset()
	_gs.replay_seed = 0
	print(Ran.line("Documentary", self))
	return _failures


func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func _check(ok: bool, message: String) -> void:
	_checks += 1
	if not ok:
		_failures.append(message)
		push_error(message)


## Round 6 of a season she spends with `club`, filming `how`.
func _season(how := "all", club := CLUB) -> void:
	_gs.reset()
	_gs._restore_career(_first.duplicate(true))
	_gs.replay_seed = 4242
	_gs.bonds["by"] = {}
	_gs.week_events = []
	_gs.season.round_index = 5
	_film(how, club)


## The same week afresh, without loading the career again: what the last try did is undone.
func _again(how := "all", club := CLUB) -> void:
	_gs.bonds["by"] = {}
	_gs.relations = {}
	_gs.coach_standing = {}
	_gs.club_standing = {}
	_gs.factions = {}
	_gs.week_events = []
	_film(how, club)


func _film(how: String, club: String) -> void:
	_gs.documentary = {"had": {club: _gs.season_year}, "y": _gs.season_year, "club": club, "how": how, "you": club == CLUB, "asks": 0, "scenes": []}


func _over() -> void:
	_gs.reset()
	_gs._restore_career(_first.duplicate(true))
	_gs.replay_seed = 4242
	_gs.bonds["by"] = {}
	_gs.season.round_index = 0
	var order: Array = _gs.season.lists.keys()
	order.sort()
	# Tenth: no premier's coach, so no other club writes to you.
	order.erase(CLUB)
	order.insert(9, CLUB)
	_made.finish(_gs, order)
	_gs._close_season_awards()
	_start = _gs._save_state().duplicate(true)


## The season is over, the off-season still to open, and she has been at `club`.
func _season_over(how := "all", club := CLUB) -> void:
	_gs.reset()
	_gs._restore_career(_start.duplicate(true))
	_gs.replay_seed = 4242
	_gs.bonds["by"] = {}
	_gs.week_events = []
	_film(how, club)


## The show goes on TV and the clubs start ringing, as the off-season opens (GameState.open_offseason),
## without the market that follows. _test_whole_offseason opens it for real.
func _air() -> void:
	_gs.offseason_year = _gs.season_year
	_d.air(_gs)
	Raids.on_you(_gs)


func _men(club := CLUB) -> Array:
	var out: Array = (_gs.season.lists[club] as Array).filter(func(p): return not TradeRequests.first_contract(p, _gs.season_year) \
			and float(p["age"]) >= 22.0 and float(p["age"]) <= 29.0 and int(p.get("contract_years", 1)) > 1 and not _gs.retiring_now(p))
	out.sort_custom(func(a, b): return int(Rating.ovr(a, 0)) > int(Rating.ovr(b, 0)))
	return out


func _id(p: Dictionary) -> String:
	return str(p["id"])


func _scenes() -> Array:
	return _gs.documentary["scenes"]


## The card waiting this week, after the week is dealt.
func _card() -> Dictionary:
	_gs.week_events = []
	_d.week(_gs)
	return {} if _gs.week_events.is_empty() else _gs.week_events[0]


func _pick(key: String) -> String:
	var c: Dictionary = _gs.week_events[0]
	for i in (c["options"] as Array).size():
		if str(c["options"][i]["key"]) == key:
			return _gs.resolve_card(0, i)
	return "no such answer"


func _respect() -> int:
	return Promises.respect(_gs)


func _opinion_of(p: Dictionary) -> int:
	return _opinion.opinion(_opinion.value(_gs.relations, _opinion.player_key(_id(p))))


# ---------------------------------------------------------------------------

func _test_first_season() -> void:
	_gs.reset()
	_gs._restore_career(_first.duplicate(true))
	var d: Dictionary = _gs.documentary
	_check(str(d["club"]) != "" and str(d["club"]) != CLUB and not d.has("offer"), "In your first season she films another club (%s)" % str(d.get("club")))
	_check(_gs.news.any(func(n): return str(n["kind"]) == _d.KIND), "and the news says whose season it is")
	_check(not _d.filming(_gs, CLUB) and _d.filming(_gs, str(d["club"])), "She films that club and no other")


func _test_whose_turn() -> void:
	_season()
	_gs.coach_arcs["coach"]["clubs"][-1]["from"] = _gs.season_year - 1
	var year0: int = _gs.season_year
	var mine := []
	var films := {}
	for seed in 8:
		_gs.career_seed = 100 + seed
		_gs.documentary = {}
		_gs.season.round_index = 0
		var last := 0
		for y in 40:
			_gs.season_year = year0 + y
			_gs.week_events = []
			_d.week(_gs)
			if not _gs.week_events.is_empty():
				_check(str(_gs.week_events[0]["tid"]) == _d.TID_OFFER, "Before Round 1 she has one thing to ask")
				if last > 0:
					mine.append(y - last)
				last = y
				_pick("all" if y % 2 == 0 else "no")
			var who := str(_gs.documentary["club"])
			_check(who != "", "She films a club every season")
			films[who] = int(films.get(who, 0)) + 1
	_gs.season_year = year0
	var sum := 0
	for g in mine:
		sum += g
	print("seasons between your turns: ", mine, " mean %.1f" % (float(sum) / maxf(1.0, mine.size())), "; films by club ", films)
	_check(mine.size() >= 6 and mine.min() >= _d.GAP and mine.max() <= _d.GAP_MOST and float(sum) / mine.size() <= 20.0, "Your turn comes 15 to 20 seasons apart")
	_check(mine.min() < mine.max(), "and you can't count on which")
	_check(films.size() == _gs.season.lists.size(), "Every club has its turn (%d)" % films.size())


func _offered() -> Dictionary:
	_season()
	_gs.season.round_index = 0
	_gs.documentary = {"had": {CLUB: _gs.season_year}, "y": _gs.season_year, "offer": {"next": RIVAL}}
	return _card()


func _test_offer() -> void:
	var c := _offered()
	_check(str(c["tid"]) == _d.TID_OFFER and (c["options"] as Array).size() == 3, "Three answers to her offer")
	var board: int = _gs.board_confidence()
	_pick("all")
	_check(_d.filming(_gs, CLUB) and str(_gs.documentary["how"]) == "all" and _gs.board_confidence() == mini(100, board + _d.BOARD["all"]), "Everything: the board likes it")
	_check(_card().is_empty(), "and nothing more until something happens")
	_offered()
	_pick("ground")
	_check(_d.filming(_gs, CLUB) and str(_gs.documentary["how"]) == "ground", "Training and games only")


func _test_say_no() -> void:
	_offered()
	var board: int = _gs.board_confidence()
	var out := _pick("no")
	var club := str(_gs.documentary["club"])
	_check(not _d.filming(_gs, CLUB) and club != CLUB and club != "" and out.contains(_db.club_name(club)), "Say no and she films another club, by name (%s)" % out)
	_check(_gs.board_confidence() == board + _d.BOARD["no"], "The board doesn't like it")
	_offered()
	_gs._settle_week_event()
	_check(not _d.filming(_gs, CLUB) and str(_gs.documentary["club"]) != "", "Leave it and it goes as no")


func _test_only_training() -> void:
	_season("ground")
	var m := _men()
	_f._fight(_gs, CLUB, _id(m[0]), _id(m[1]))
	_f.clash(_gs, _id(m[2]), _id(m[3]), 90.0, "spot", _id(m[2]))
	_d.word(_gs, CLUB, m[4], "run", "broken")
	_d.group(_gs, CLUB, {"k": "senior", "leader": _id(m[5]), "members": [_id(m[5]), _id(m[6]), _id(m[7])]})
	_check(_scenes().size() == 1 and str(_scenes()[0]["k"]) == "fight", "Only the fight at training is hers (%d)" % _scenes().size())
	_check(_card().is_empty(), "and she asks for nothing private")


func _test_fight() -> void:
	_season()
	var made := {"film": 0, "leave": 0}
	for key in ["film", "leave"]:
		for at in 12:
			_again()
			var m := _men()
			var a: Dictionary = m[at]
			var b: Dictionary = m[at + 1]
			_f._fight(_gs, CLUB, _id(a), _id(b))
			_check(_scenes().size() == 1 and _f.heat(_gs, _id(a), _id(b)) >= _f.FIGHT, "The fight is in the show, and they are at odds")
			var c := _card()
			_check(str(c["tid"]) == _d.TID_ASK and str(c["title"]).contains("fight"), "She asks to film the talk")
			var out := _pick(key)
			var s: Dictionary = _scenes()[0]
			var peace := str(s["talk"]) in ["peace", "quiet"]
			made[key] += int(peace)
			_check(peace == (not _f.at_odds(_gs, _id(a), _id(b))) and peace == out.contains("shake hands"), "What is said is what happened (%s)" % out)
			_check(_d.respect_for(s) == (_d.SETTLED if str(s["talk"]) == "peace" else _d.UNSETTLED), "Only a peace on camera does you good")
			_check(_d.known(_gs, CLUB, s).is_empty() == peace, "Other clubs can ring them only if they are still at odds")
			_check(_d._odds(_gs, CLUB, s, true) < _d._odds(_gs, CLUB, s, false), "A camera makes it harder")
	print("peace made of 12: ", made)
	_check(made["film"] <= made["leave"], "They talk more freely with no camera there")


func _test_feud() -> void:
	_season()
	var m := _men()
	_f.clash(_gs, _id(m[0]), _id(m[1]), 90.0, "spot", _id(m[0]))
	_check(_scenes().is_empty(), "A feud is private until you let her film it")
	var c := _card()
	_check(str(c["text"]).contains("aren't speaking") and str(c["text"]).contains("picked ahead of him"), "The card says why (%s)" % str(c["text"]))
	_pick("leave")
	_check(_scenes().is_empty(), "Shut the door and it isn't in the show")
	_again()
	_f.clash(_gs, _id(m[0]), _id(m[1]), 90.0, "captain", _id(m[0]))
	_card()
	_pick("film")
	_check(_scenes().size() == 1 and str(_scenes()[0]["k"]) == "feud", "Let her in and it is")
	_again()
	_f._fight(_gs, CLUB, _id(m[0]), _id(m[1]))
	_f.clash(_gs, _id(m[0]), _id(m[1]), 60.0, "fight")
	_check(_scenes().size() == 1, "A fight that turns into a feud is one scene")


func _test_promise() -> void:
	for key in ["film", "leave"]:
		_season()
		var p: Dictionary = _men()[0]
		Promises.settle(_gs, p, "run", "broken")
		var before := _opinion_of(p)
		var r := _respect()
		var c := _card()
		_check(str(c["text"]).contains(_db.player_display_name(p)) and str(c["text"]).contains("a run of games"), "The card names him and the promise (%s)" % str(c["text"]))
		_pick(key)
		if key == "film":
			_check(_scenes().size() == 1 and _opinion_of(p) == before + _d.FRONTED and _respect() == r + _d.FRONTED_RESPECT, "Answer him on camera: he and the players think more of you")
		else:
			_check(_scenes().is_empty() and _opinion_of(p) == before + _d.SHUT_OUT and _respect() == r, "Shut the door: it stays private, and he likes it less")
	_season()
	var q: Dictionary = _men()[1]
	Promises.settle(_gs, q, "run", "kept")
	_check(_scenes().size() == 1 and str(_scenes()[0]["k"]) == "kept" and _card().is_empty(), "A promise kept goes in without a question")
	Promises.settle(_gs, {}, "win", "broken")
	_check(_scenes().size() == 1 and _card().is_empty(), "A promise to the board is not a player's")


func _test_group() -> void:
	_season()
	var m := _men()
	var f := {"k": "senior", "leader": _id(m[0]), "members": [_id(m[0]), _id(m[1]), _id(m[2]), _id(m[3])]}
	for p in m.slice(0, 4):
		_opinion.add_raw(_gs.relations, _opinion.player_key(_id(p)), "test", -40.0, 0.0, "selection", "Left out", _gs.season_year, "Round 1", CLUB)
	_d.group(_gs, CLUB, f)
	var c := _card()
	_check(str(c["text"]).contains("3 other players") and str(c["text"]).contains("a say in how the side is picked"), "Who they are and what they want (%s)" % str(c["text"]))
	_pick("film")
	_check(_d.known(_gs, CLUB, _scenes()[0]).size() == 4, "All four are known to be unhappy")
	_gs.relations.erase(_opinion.player_key(_id(m[0])))
	_check(_d.known(_gs, CLUB, _scenes()[0]).size() == 3, "but not one who has come round since")


func _test_three_times_at_most() -> void:
	_season()
	var m := _men()
	for i in 5:
		_f._fight(_gs, CLUB, _id(m[2 * i]), _id(m[2 * i + 1]))
		var c := _card()
		_check(c.is_empty() == (i >= _d.ASKS), "Three questions a season at most (%d)" % i)
		if not c.is_empty():
			_pick("leave")
	_check(_scenes().size() == 5, "Every fight at training is still in the show")
	_again()
	_f._fight(_gs, CLUB, _id(m[0]), _id(m[1]))
	Promises.settle(_gs, m[2], "run", "broken")
	_check(str(_card()["title"]).contains("your talk with"), "Two in a week: she asks about the bigger one")
	_again()
	_f._fight(_gs, CLUB, _id(m[0]), _id(m[1]))
	_gs.my_list.erase(m[0])
	_check(_card().is_empty(), "A man who has gone is not asked about")


## Every card and scene in words: names in full, nothing unfilled, no banned word.
func _test_words() -> void:
	var said := []
	var c := _offered()
	said.append(c)
	_season()
	var m := _men()
	_f._fight(_gs, CLUB, _id(m[0]), _id(m[1]))
	said.append(_card())
	_again()
	_f.clash(_gs, _id(m[0]), _id(m[1]), 90.0, "spot", _id(m[0]))
	said.append(_card())
	for kind in _d.PROMISED:
		_again()
		_d.word(_gs, CLUB, m[2], kind, "broken")
		said.append(_card())
	for k in Factions.kinds():
		_again()
		_d.group(_gs, CLUB, {"k": k, "leader": _id(m[3]), "members": [_id(m[3]), _id(m[4]), _id(m[5])]})
		said.append(_card())
	_check(said.size() == 3 + _d.PROMISED.size() + Factions.kinds().size(), "Every card was made")
	for card in said:
		var lines := [str(card["title"]), str(card["text"])]
		for o in card["options"]:
			lines.append_array([str(o["label"]), str(o["result"])])
			var chips: Array = StoryEngine.stakes_chips(o["effects"], card["facts"])
			_check(chips.any(func(x): return x["kind"] == "gain") and chips.any(func(x): return x["kind"] == "cost"), "%s: an upside and a downside (%s)" % [card["title"], o["label"]])
			for x in chips:
				lines.append_array([str(x["text"]), "%s %s" % [x["fig"], x["when"]]])
		for l in lines:
			_check(CopyRules.check(l).is_empty() and not l.contains("%") == (l.find("%s") < 0 and not l.contains("%")) and not l.contains("{"), "Plain and filled in: %s %s" % [l, CopyRules.check(l)])
		print("\n".join(PackedStringArray(lines)), "\n")


func _test_rival_year() -> void:
	_season("all", RIVAL)
	var m := _men(RIVAL)
	_f._fight(_gs, RIVAL, _id(m[0]), _id(m[1]))
	_check(_scenes().size() == 1 and _scenes()[0].has("talk") and _card().is_empty(), "A rival's coach gives his own answer")
	RecruitPromises.signed(_gs, m[2], RIVAL, {"promise": "games"}, false)
	Promises.standing(_gs, true, RIVAL)["respect"] = 60
	RecruitPromises.settle(_gs, RIVAL, m[2], "broken")
	_check(_scenes().any(func(s): return str(s["k"]) == "promise"), "and lets her film more when his players respect him")
	_gs.documentary["scenes"] = []
	Promises.standing(_gs, true, RIVAL)["respect"] = 30
	_d.word(_gs, RIVAL, m[3], "recruit_games", "broken")
	_check(_scenes().is_empty(), "and less when they don't")
	_f._fight(_gs, CLUB, _id(_men()[0]), _id(_men()[1]))
	_check(_scenes().is_empty(), "Nothing at your club is in his show")


func _stage(k: String, men: Array, more := {}) -> void:
	_scenes().append(_d._scene(_gs, k, men.map(func(p): return _id(p)), more))


func _at_odds(a: Dictionary, b: Dictionary) -> void:
	_f.clash(_gs, _id(a), _id(b), 50.0, "fight")
	_gs.documentary.erase("ask")


func _test_cut() -> void:
	_season_over()
	var m := _men()
	_at_odds(m[0], m[1])
	_stage("fight", [m[0], m[1]], {"talk": "no"})
	_stage("promise", [m[2]], {"what": "run"})
	_stage("debut", [m[3]])
	var c := _card()
	_check(str(c["tid"]) == _d.TID_CUT and (c["options"] as Array).size() == 3, "Two scenes worth cutting, and nothing at all")
	_check(str(c["options"][0]["label"]).contains("broken promise") and str(c["options"][-1]["key"]) == "none", "The worst comes first (%s)" % str(c["options"][0]["label"]))
	for o in c["options"]:
		print(o["label"], " | ", StoryEngine.stakes_chips(o["effects"], {}).map(func(x): return "%s: %s" % [x["kind"], x["text"]]), " | ", o["result"])
	_gs.resolve_card(0, 0)
	_check(int(_gs.documentary["cut"]) == 1 and str(_gs.news[0]["headline"]).contains("cut"), "It is cut, and the papers say so")
	_check(_card().is_empty(), "You see the show once")
	_air()
	var a: Dictionary = _d.aired(_gs)
	_check(not (a["scenes"] as Array).any(func(s): return str(s["k"]) == "promise") and int(a["word"]) == 0, "The cut scene never goes on TV")
	_season_over()
	_at_odds(m[0], m[1])
	_stage("fight", [m[0], m[1]], {"talk": "no"})
	var r := _respect()
	_card()
	_gs.resolve_card(0, 1)
	_check(_respect() == r + _d.NO_CUT and int(_gs.documentary.get("cut", -1)) < 0, "Cut nothing and the players respect it")


func _test_air_known() -> void:
	_season_over()
	var m := _men()
	_at_odds(m[0], m[1])
	_stage("fight", [m[0], m[1]], {"talk": "shout"})
	var r := _respect()
	_air()
	_check(_respect() == r + _d.UNSETTLED, "A fight you didn't settle costs you Respect")
	var g: Dictionary = Raids.group(_gs, CLUB)
	_check(str(g.get("k", "")) == "show" and (g["ids"] as Array).size() == 2 and bool(g["you"]), "Other clubs know who is unhappy")
	var raid: Dictionary = Raids.theirs(_gs)
	_check(not raid.is_empty(), "and one of them rings him")
	if not raid.is_empty():
		var line: String = _gs.trade_request_line(str(raid["id"]))
		_check(line.contains("can't stand his teammate"), "He says why he wants to go (%s)" % line)
	for l in _d.came_of_it(_gs):
		print("  after: ", l)
	_season_over()
	_stage("fight", [m[0], m[1]], {"talk": "peace"})
	r = _respect()
	_air()
	_check(_respect() == r + _d.SETTLED and Raids.group(_gs, CLUB).is_empty(), "A fight you settled on camera does you good, and nobody rings")


func _test_air_promise() -> void:
	_season_over()
	var m := _men()
	var before: float = RecruitPromises.share(_gs, CLUB)
	_stage("promise", [m[0]], {"what": "game"})
	_air()
	_check(before == 1.0 and RecruitPromises.share(_gs, CLUB) == _d.BROKE_SHARE and RecruitPromises.share(_gs, RIVAL) == 1.0, "Free agents half believe you, and only you")
	print(RecruitPromises.believed_line(_gs, "Sam Tighe"))
	_gs.season_year += 1
	_check(RecruitPromises.share(_gs, CLUB) == 1.0, "for one off-season")
	_gs.season_year -= 1
	_season_over()
	_stage("kept", [m[0]], {"what": "game"})
	_air()
	_check(RecruitPromises.share(_gs, CLUB) == _d.KEPT_SHARE, "A promise kept on TV counts for you")
	print(RecruitPromises.believed_line(_gs, "Sam Tighe"))


func _test_quiet_show() -> void:
	_season_over("ground")
	var r := _respect()
	_check(_card().is_empty(), "Nothing to cut, no card")
	_air()
	_check(_respect() == r and not _d.unseen(_gs).is_empty(), "A quiet season makes a quiet show")
	_check(_gs.news.any(func(n): return str(n["kind"]) == _d.KIND and str(n["headline"]).contains("goes on TV")), "and the news says it was on")


func _test_rival_airs() -> void:
	_season_over("all", RIVAL)
	var m := _men(RIVAL)
	_at_odds(m[-1], m[-2])
	_stage("fight", [m[-1], m[-2]], {"talk": "no"})
	_stage("fight", [m[-3], m[-4]], {"talk": "peace"})
	Promises.standing(_gs, true, RIVAL)["respect"] = 60
	_air()
	_check(_d.unseen(_gs).is_empty() and Raids.open(_gs).has(RIVAL), "Their show tells you who to ring")
	var said: String = Raids.pitch(_gs, RIVAL)
	print(said)
	_check(said.contains("can't stand each other"), "Your list manager saw it")
	var p: Dictionary = Raids.gettable(_gs, RIVAL)[0]
	var out: Dictionary = Raids.go(_gs, RIVAL, _id(p), "quiet")
	print(out["reason"])
	_check(bool(out["ok"]), "and you can ring him")
	_season_over("all", RIVAL)
	_at_odds(m[-1], m[-2])
	_stage("fight", [m[-1], m[-2]], {"talk": "no"})
	Promises.standing(_gs, true, RIVAL)["respect"] = 30
	_air()
	_check((_d.aired(_gs)["scenes"] as Array).is_empty() and not Raids.open(_gs).has(RIVAL), "A coach short of Respect has it cut")


func _test_left_the_club() -> void:
	_season_over("all", RIVAL)
	_gs.documentary["you"] = true   # you coached them through it, and have moved since
	var m := _men(RIVAL)
	_at_odds(m[0], m[1])
	_stage("fight", [m[0], m[1]], {"talk": "no"})
	var r := _respect()
	var theirs: int = Promises.respect(_gs, RIVAL)
	_air()
	_check(_respect() == r and Promises.respect(_gs, RIVAL) == theirs, "A show about a club you have left moves nobody's Respect")
	_check(_d.unseen(_gs).is_empty() and not Raids.open(_gs).has(RIVAL), "and you don't go back for its players")


func _test_save_and_old_save() -> void:
	_season_over()
	var m := _men()
	_at_odds(m[0], m[1])
	_stage("fight", [m[0], m[1]], {"talk": "no"})
	_card()
	_check(bool(_gs.save_career()), "It saves with her card waiting")
	_gs.reset()
	_check(bool(_gs.load_career()) and str(_gs.week_events[0]["tid"]) == _d.TID_CUT, "and loads with it")
	_gs.resolve_card(0, 0)
	_air()
	_check((_d.aired(_gs)["scenes"] as Array).is_empty(), "The answer still lands")
	var old := _first.duplicate(true)
	old.erase("documentary")
	_gs.reset()
	_gs._restore_career(old)
	_gs.season.round_index = 7
	_check(_gs.documentary.is_empty() and _card().is_empty() and str(_gs.documentary.get("club", "")) == "", "An older save mid-season has no crew")
	_gs.season.round_index = 0
	_gs.season_year += 1
	_gs.week_events = []
	_d.week(_gs)
	_check(_gs.documentary.has("offer") or str(_gs.documentary.get("club", "")) != "", "and has one from its next season")
	_gs.season_year -= 1


## The off-season the game itself opens: the show, then a club rings one of the men in it.
func _test_whole_offseason() -> void:
	_season_over()
	var m := _men()
	_at_odds(m[0], m[1])
	_stage("fight", [m[0], m[1]], {"talk": "no"})
	_stage("debut", [m[3]])
	if ClubMoves.letter_open(_gs):
		ClubMoves.decline_letter(_gs)   # the off-season waits on your answer to another club
	_gs.open_offseason()
	_check(_gs.offseason_open() and not _d.unseen(_gs).is_empty(), "The off-season opens with the show on TV")
	_check(str(Raids.group(_gs, CLUB).get("k", "")) == "show" and not Raids.theirs(_gs).is_empty(), "and a club rings one of them")
	_gs.open_offseason()
	_check(_gs.news.filter(func(n): return str(n["kind"]) == _d.KIND and str(n["headline"]).contains("goes on TV")).size() == 1, "It is on TV once")


func _test_sheet() -> void:
	_gs.event_sheets = true
	_gs.set_setting("seen_offseason_intro", true)
	_tree.root.size = Vector2i(390, 844)
	var s: Control = load("res://scenes/OffseasonScene.tscn").instantiate()
	_tree.root.add_child(s)
	for i in 12:
		await _tree.process_frame
	var sheet := s.get_node_or_null("DocumentaryShow")
	_check(sheet != null, "The show comes first when the off-season opens")
	if sheet != null:
		_check(sheet.find_child("ShowScenes", true, false).get_child_count() == 3 and sheet.find_child("ShowAfter", true, false) != null, "Each scene has a line, then what came of it")
		(sheet.find_child("ShowDone", true, false) as Button).pressed.emit()
		for i in 6:
			await _tree.process_frame
		_check(s.get_node_or_null("DocumentaryShow") == null and _d.unseen(_gs).is_empty(), "Done closes it for good")
	s.queue_free()
	await _tree.process_frame
