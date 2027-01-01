extends RefCounted
## Old players who remember you once they coach (OldPlayers.gd; the draft of 2027-01-01): what each brings
## from his playing days, who he'll work for, the job he waits for, the man who chases your staff, the cards
## and both answers, the one who is helped, rival coaches' old players, an heir, an older save, and a save and
## load. No match is played: careers are ended by hand. Run through tests/run_old_players_tests.gd.

const Ran := preload("res://tests/functions_ran.gd")
const SEED := 7219
const CLUB := "CAR"

var failures: Array[String] = []
var checks := 0
var _start := {}


func run(_tree: SceneTree) -> void:
	GameState.replay_seed = SEED
	GameState.reset()
	GameState.career_seed = SEED
	GameState.start_season(CLUB, GameDB.club_list(CLUB))
	for k in ["season_year", "coaches", "relations", "council", "preseason", "board", "career_facts", "captaincy", "honour_roll"]:
		var v: Variant = GameState.get(k)
		_start[k] = v.duplicate(true) if v is Dictionary or v is Array else v
	for t in ["_test_file_fit", "_test_cut_kid", "_test_flag_captain", "_test_neutral", "_test_hiring", "_test_waits", "_test_hunts",
			"_test_rivals", "_test_first_job_card", "_test_week_cards", "_test_free_agents", "_test_helped", "_test_real_player",
			"_test_heir", "_test_older_save", "_test_profile_words", "_test_save"]:
		await Ran.one(self, t, [])
	GameState.delete_saved_career()
	GameState.replay_seed = 0
	print(Ran.line("Old players", self))


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)


func _year() -> int:
	return int(GameState.season_year)


func _fresh() -> void:
	for k in _start:
		var v: Variant = _start[k]
		GameState.set(k, v.duplicate(true) if v is Dictionary or v is Array else v)
	GameState.my_club = CLUB
	GameState.news = []
	GameState.staff_vacancies = []
	GameState.coach_approaches = []
	GameState.week_events = []
	GameState.coach_arcs = {}
	GameState.season.round_index = 0
	GameState.season.finals = {}
	var st := ClubArcs._st(GameState)
	st["coach"]["clubs"] = [{"code": CLUB, "name": GameDB.club_name(CLUB), "from": _year() - 6, "to": 0, "why": "first job"}]
	st["coach"]["start"] = _year() - 6
	st["coach"]["seen"] = _year() - 1
	for d in CoachArcs.all():
		if not [OldPlayers.ARC, OldPlayers.WEEK_ARC].has(str(d["id"])):
			st["done"][str(d["id"])] = {"ending": "faded", "year": _year() + 50, "times": 1}
	for c in GameState.coaches.values():
		CoachMarket.ensure_fields(c, _year())


## A man who played `games` for `club` and left its coach `how`, `years` ago, thinking `o` of him. He coaches now.
func _man(id: String, name: String, club: String, how: String, age: int, games: int, o: int, years := 4, more := {}) -> Dictionary:
	var left := _year() - years
	var view := {"o": o}
	if club == CLUB:
		view["you"] = true
	view.merge(more)
	Departures.add(GameState.career_facts, id, left, "", club, how, "", {"coach": GameState.coach_of_record(club), "view": view})
	var p := {"id": id, "generated": true, "first": name.get_slice(" ", 0), "last": name.get_slice(" ", 1), "generic_name": name, "name": name, "age": age, "role": "FWD",
			"career": {"games": games, "goals": 5, "stints": [[club, left - 3, left, games, 5]], "unknown": []}}
	var c := CoachPathway.make_coach(p, CoachPathway.snapshot(p, left, []), left, SEED)
	c["status"] = "free"
	c["note"] = ""
	c["free_from"] = left + 1
	GameState.coaches[c["cid"]] = c
	CoachMarket.ensure_fields(c, _year())
	OldPlayers.remember(GameState, str(c["cid"]))
	OldPlayers.sync(GameState)
	return c


func _put(c: Dictionary, club: String, job: String) -> void:
	var now := str(Coaches.staff(GameState.coaches, club).get(job, ""))
	if now != "":
		CoachMarket._leave_job(GameState.coaches[now], _year())
	CoachMarket._appoint(c, club, job, _year(), SEED)
	OldPlayers.sync(GameState)


func _test_file_fit() -> void:
	var errs: Array = CoachArcs.validate(CoachArcs.all())
	_check(errs.is_empty(), "The arcs file is fit to play: %s" % [errs])


func _test_cut_kid() -> void:
	_fresh()
	var c := _man("zz_kid", "Brodie Lanyon", CLUB, "delisted", 20, 11, 48)
	_check(OldPlayers.opinion(GameState, c) == 33 and OldPlayers.bitter(GameState, c), "A kid you cut can't forgive you (%d)" % OldPlayers.opinion(GameState, c))
	_check(OldPlayers.did(GameState, c) == "You cut Brodie Lanyon from Carlton in %d after he had played only 11 games." % (_year() - 4), OldPlayers.did(GameState, c))
	_check(OldPlayers.wont(c, CLUB, "FWD") and not CoachMarket.would_take(c, CLUB, "FWD", _year()), "He won't work for you")
	_check(CoachMarket.would_take(c, "GEE", "FWD", _year()), "He works for anyone else")
	_check(CoachBoard.come_line(c, CLUB, _year()) == "He doesn't want to work for you", "The coach board says so")
	var vet := _man("zz_vet", "Dale Haines", CLUB, "delisted", 31, 180, 52)
	_check(not OldPlayers.bitter(GameState, vet), "A veteran you cut gets over it (%d)" % OldPlayers.opinion(GameState, vet))
	var asked := _man("zz_ask", "Lee Mawson", CLUB, "delisted", 20, 11, 48)
	asked.erase("bosses")
	GameState.relations.erase("x:" + str(asked["cid"]))
	GameState.career_facts["zz_ask"][0][CareerFacts.MORE]["own"] = true
	OldPlayers.remember(GameState, str(asked["cid"]))
	_check(OldPlayers.opinion(GameState, asked) == 48, "One who chose to go has nothing more against you")


func _test_flag_captain() -> void:
	_fresh()
	var c := _man("zz_cap", "Corey Haldane", CLUB, "retired", 33, 240, 70, 2, {"flags": [_year() - 2], "captain": true})
	_check(OldPlayers.opinion(GameState, c) == 75 and OldPlayers.likes_you(GameState, c), "Your premiership captain likes you (%d)" % OldPlayers.opinion(GameState, c))
	_check(OldPlayers.did(GameState, c) == "Corey Haldane was your captain when you won the %d flag at Carlton." % (_year() - 2), OldPlayers.did(GameState, c))
	var log := Opinion.reasons(GameState.relations, "x:" + str(c["cid"]))
	_check(log.reduce(func(t, r): return t + int(r["o"]), 0) == 25, "The reasons on his profile add up to it (%s)" % [log])


func _test_neutral() -> void:
	_fresh()
	var c := _man("zz_mid", "Joel Tanner", CLUB, "free_agent", 27, 90, 51)
	_check(not OldPlayers.likes_you(GameState, c) and not OldPlayers.bitter(GameState, c) and not c.has("likes") and not c.has("wont"), "One with no strong feelings changes nothing")
	var out := GameState.coaches.values().filter(func(x): return x.has("bosses") and str(x["cid"]) != str(c["cid"]))
	_check(out.is_empty(), "Nobody else carries any of it")


func _test_hiring() -> void:
	_fresh()
	var c := _man("zz_cap", "Corey Haldane", CLUB, "retired", 33, 240, 70, 2, {"flags": [_year() - 2]})
	var at := CoachMarket.hire_score(c, CLUB, "FWD", _year(), SEED)
	c.erase("likes")
	_check(is_equal_approx(at - CoachMarket.hire_score(c, CLUB, "FWD", _year(), SEED), OldPlayers.LIKED), "He is a better bet for you than for a stranger")
	_put(c, "GEE", "FWD")
	var with := GameState.coach_offer_weight(str(c["cid"]), "SA")
	c.erase("likes")
	_check(GameState.coach_offer_weight(str(c["cid"]), "SA") - with in [0, OldPlayers.PULL] and with <= GameState.coach_offer_weight(str(c["cid"]), "SA"), "Geelong find him harder to keep from you")
	OldPlayers.sync(GameState)
	_put(c, CLUB, "FWD")
	OldPlayers.hired(GameState, "FWD", str(c["cid"]), false)
	_check(Opinion.opinion(Opinion.value(GameState.relations, "s:" + str(c["cid"]))) == 75, "He starts out as loyal as he was fond of you")


func _test_waits() -> void:
	_fresh()
	var c := _man("zz_cap", "Corey Haldane", CLUB, "retired", 33, 240, 70, 2, {"flags": [_year() - 2], "captain": true})
	var old: Dictionary = GameState.club_staff(CLUB)["FWD"]
	_check(not OldPlayers.waits(GameState.coaches, c, CLUB, _year()), "With no job open he looks elsewhere")
	CoachMarket._leave_job(old, _year())
	GameState.staff_vacancies = [{"job": "FWD", "reason": ""}]
	_check(OldPlayers.waits(GameState.coaches, c, CLUB, _year()), "With one open he waits for you")
	OldPlayers.after_market(GameState, OldPlayers.jobs(GameState))
	var said := GameState.news.map(func(n): return str(n["text"]))
	_check(said.has("Corey Haldane wants to be your forwards coach. Corey Haldane was your captain when you won the %d flag at Carlton. He will be hurt if you choose someone else for the job." % (_year() - 2)), "The news says so (%s)" % [said])
	_check(GameState.staff_shortlist("FWD").any(func(x): return x["cid"] == c["cid"]), "He is on the shortlist")
	_check(OldPlayers.wants_line(GameState, c, "FWD") != "" and OldPlayers.wants_line(GameState, c, "DEF") == "", "His line is on that job's shortlist only")
	GameState.auto_fill_staff("FWD")
	var got: Dictionary = GameState.club_staff(CLUB)["FWD"]
	if got["cid"] != c["cid"]:
		_check(OldPlayers.opinion(GameState, c) == 69, "Passed over, he thinks less of you (%d)" % OldPlayers.opinion(GameState, c))
	_check(not c.has("wants"), "The job is gone either way")
	OldPlayers.hired(GameState, "FWD", str(got["cid"]), true)
	c["wants"] = [_year(), "DEF"]
	OldPlayers.hired(GameState, "DEF", str(GameState.club_staff(CLUB)["DEF"]["cid"]), true)
	_check(str(Opinion.reasons(GameState.relations, "x:" + str(c["cid"]))[0]["why"]).begins_with("You chose "), "It says who you chose")


func _test_hunts() -> void:
	_fresh()
	var c := _man("zz_kid", "Brodie Lanyon", CLUB, "delisted", 20, 11, 48)
	_put(c, "FRE", "SC")
	var mine: Dictionary = GameState.club_staff(CLUB)["FWD"]
	_check((mine.get("hunted", []) as Array) == ["FRE"], "Brodie's club is after your assistants (%s)" % [mine.get("hunted")])
	_check(is_equal_approx(OldPlayers.score(mine, "FRE", "SA"), OldPlayers.LIKED) and OldPlayers.score(mine, "GEE", "SA") == 0.0, "Only his")
	_check(OldPlayers.behind(GameState, mine, "FRE").begins_with("Fremantle's senior coach is Brodie Lanyon. You cut Brodie Lanyon from Carlton"), OldPlayers.behind(GameState, mine, "FRE"))
	_check(OldPlayers.behind(GameState, mine, "GEE") == "", "Nobody is behind Geelong's")


## A rival's coach and his old players, by the same rules.
func _test_rivals() -> void:
	_fresh()
	var boss := str(Coaches.staff(GameState.coaches, "GEE")["SC"])
	var c := _man("zz_gee", "Ned Carrick", "GEE", "delisted", 20, 11, 48)
	_check(int(c["bosses"][boss]) == 33 and not OldPlayers.knows_you(c), "He remembers Geelong's coach, not you (%s)" % [c["bosses"]])
	_check(OldPlayers.wont(c, "GEE", "FWD") and not OldPlayers.wont(c, CLUB, "FWD"), "He won't work for him")
	_put(GameState.coaches[boss], "SYD", "SC")
	_check(OldPlayers.wont(c, "SYD", "FWD") and not OldPlayers.wont(c, "GEE", "FWD"), "It follows the coach to his next club")


func _week(round_index := 1) -> Dictionary:
	GameState.season.finals = {}
	GameState.preseason["year"] = _year()
	GameState.preseason["done"] = true
	GameState.season.round_index = round_index
	GameState.week_events = []
	ClubArcs.week(GameState)
	for card in GameState.week_events:
		if [OldPlayers.ARC, OldPlayers.WEEK_ARC].has(str(card.get("coach_arc", ""))):
			return card
	return {}


func _play(club: String) -> Dictionary:
	for i in range(1, GameState.season.fixture.size()):
		for m in GameState.season.fixture[i]:
			if [str(m["home"]), str(m["away"])].has(CLUB) and [str(m["home"]), str(m["away"])].has(club):
				return _week(i)
	return {}


func _answer(card: Dictionary, key: String) -> void:
	for i in card["options"].size():
		if str(card["options"][i]["key"]) == key:
			card["outcome"] = ClubStories.apply_choice(GameState, card, i)
			ClubArcs.answered(GameState, card, i)
	GameState.week_events = []


func _clean(card: Dictionary, what: String) -> void:
	_check(not card.is_empty(), "%s: the card comes" % what)
	if card.is_empty():
		return
	print("  [", what, "] ", card["title"], " | ", card["text"])
	var all := "%s %s" % [card["title"], card["text"]]
	for o in card["options"]:
		print("      ", o["label"], " | ", o["detail"], " | ", o["result"])
		all += " %s %s %s" % [o["label"], o["detail"], o["result"]]
		_check(str(o["detail"]).contains(" up ") and str(o["detail"]).contains(" down "), "%s: %s has a gain and a cost (%s)" % [what, o["label"], o["detail"]])
	_check((card["options"] as Array).size() == 2 and not all.contains("{") and CopyRules.check(all).is_empty(), "%s: two answers, filled in, no banned words (%s %s)" % [what, all, CopyRules.check(all)])


## He gets his first job: the news replaces the market's own, and the card comes that season.
func _test_first_job_card() -> void:
	for how in ["delisted", "traded", "free_agent"]:
		_fresh()
		var c := _man("zz_kid", "Brodie Lanyon", CLUB, how, 20, 11, 30)
		var before := OldPlayers.jobs(GameState)
		_put(c, "FRE", "FWD")
		var plain := OldPlayers.after_market(GameState, before)
		_check(plain.size() == 1 and str(plain[0]).contains("has been appointed Fremantle's forwards coach"), "The plain news is replaced (%s)" % [plain])
		var n: Array = GameState.news.filter(func(x): return str(x["kind"]) == OldPlayers.NEWS_KIND)
		_check(n.size() == 1 and CopyRules.check(str(n[0]["text"])).is_empty(), "One story (%s)" % [n])
		if not n.is_empty():
			print("  ", n[0]["text"])
			var s := NewsFront.story(n[0], CLUB)
			_check(str(s["headline"]) == "Fremantle have hired Brodie Lanyon as their forwards coach" and int(s["weight"]) >= NewsFront.SECONDARY_MIN, "On the front page (%s)" % [s])
		GameState.season_year += 1
		GameState.board["confidence"] = 60
		var card := _week()
		_clean(card, "hired, " + how)
		if card.is_empty():
			continue
		var side := str({"delisted": "cut", "traded": "traded", "free_agent": "sour"}[how])
		var was := OldPlayers.opinion(GameState, c)
		if how == "delisted":
			_answer(card, "stand_" + side)
			_check(OldPlayers.opinion(GameState, c) == was - 6 and OldPlayers.wont(c, CLUB, "FWD"), "Stand by it, and he still won't come")
		else:
			_answer(card, "admit_" + side)
			_check(OldPlayers.opinion(GameState, c) == was + 10 and not OldPlayers.wont(c, CLUB, "FWD") and int(GameState.board["confidence"]) == 58, "Admit it, and he would work for you")
		_check(_week(2).is_empty(), "It is asked once")


func _test_week_cards() -> void:
	for kind in [["sour", "delisted", 20, 48, {}], ["warm", "retired", 33, 70, {"flags": [_year() - 4]}], ["even", "free_agent", 27, 51, {}]]:
		_fresh()
		var c := _man("zz_sc", "Brodie Lanyon", CLUB, str(kind[1]), int(kind[2]), 60, int(kind[3]), 4, kind[4])
		var before := OldPlayers.jobs(GameState)
		_put(c, "FRE", "SC")
		OldPlayers.after_market(GameState, before)
		print("  ", GameState.news.filter(func(x): return str(x["kind"]) == OldPlayers.NEWS_KIND).map(func(x): return x["text"]))
		GameState.season_year += 1
		_check(_play("GEE").is_empty(), "No card in a week you play somebody else")
		var card := _play("FRE")
		_clean(card, "week, " + str(kind[0]))
		if card.is_empty():
			continue
		_answer(card, "stand_cut" if kind[0] == "sour" else "beat")
		_check(_play("FRE").is_empty(), "Once a season")
		GameState.season_year += 1
		var again := _play("FRE")
		_clean(again, "week again, " + str(kind[0]))
		if kind[0] == "sour" and not again.is_empty():
			_check(str(again["text"]).contains("You have already said on the radio that you would do it again"), "It looks back")
			_answer(again, "admit_cut")
		GameState.week_events = []
		GameState.season_year += 1
		_check(_play("FRE").is_empty(), "Never a third time")


func _test_free_agents() -> void:
	_fresh()
	var c := _man("zz_kid", "Brodie Lanyon", CLUB, "delisted", 20, 40, 48)
	_put(c, "FRE", "SC")
	var mate := {"id": "zz_mate", "generic_name": "Sam Hart", "name": "Sam Hart", "club": "", "career": {"games": 90, "goals": 3, "stints": [[CLUB, _year() - 7, _year(), 90, 3]], "unknown": []}}
	Departures.add(GameState.career_facts, "zz_mate", _year(), "", CLUB, "free_agent", "", {"coach": Departures.YOU})
	_check(OldPlayers.pull(GameState, mate, "FRE") == {"boss": OldPlayers.MATE_PULL, "boss_with": "Brodie Lanyon"}, "Brodie goes after the man he played with (%s)" % [OldPlayers.pull(GameState, mate, "FRE")])
	_check(OldPlayers.pull(GameState, mate, "GEE").is_empty() and OldPlayers.pull(GameState, mate, CLUB).is_empty(), "Nobody else does")
	mate["career"]["stints"] = [[CLUB, _year() - 3, _year(), 60, 3]]
	_check(OldPlayers.pull(GameState, mate, "FRE").is_empty(), "They never played together")
	var p := {"id": "zz_mate", "age": 26, "role": "MID"}
	p.merge(mate)
	for k in GameState.my_list[0]:
		if not p.has(k):
			p[k] = GameState.my_list[0][k]
	var a := {"club": "FRE", "salary": 400000, "years": 2, "role": "ground", "finish_t": 0.5, "boss": 0.5, "boss_with": "Brodie Lanyon"}
	var b := {"club": CLUB, "salary": 400000, "years": 2, "role": "ground", "finish_t": 0.5}
	_check(Contracts.prefers_why(p, a, b) == [true, "fa_boss"], "All else equal he goes to his old teammate (%s)" % [Contracts.prefers_why(p, a, b)])
	_check(Contracts.offer_view(p, a, b, "Fremantle") == "His old teammate, Brodie Lanyon, coaches Fremantle.", Contracts.offer_view(p, a, b, "Fremantle"))
	_check(AiReasons.line("fa_boss", {"player": "Sam Hart", "club": "Fremantle", "with": "Brodie Lanyon"}) == "Sam Hart chose Fremantle because his old teammate, Brodie Lanyon, coaches them.", AiReasons.line("fa_boss", {"player": "Sam Hart", "club": "Fremantle", "with": "Brodie Lanyon"}))


func _test_helped() -> void:
	_fresh()
	var mild := _man("zz_mild", "Joel Tanner", CLUB, "free_agent", 27, 90, 55)
	var angry := _man("zz_kid", "Brodie Lanyon", CLUB, "delisted", 25, 11, 30)
	var boy := _man("zz_boy", "Sam Hart", CLUB, "delisted", 19, 3, 20)
	var unplayed := _man("zz_none", "Tom Reid", CLUB, "delisted", 25, 0, 20)
	var fond := _man("zz_cap", "Corey Haldane", CLUB, "retired", 33, 240, 62, 2)
	var st := ClubArcs._st(GameState)
	st["coach"]["start"] = _year() - OldPlayers.STAR_FROM + 2
	OldPlayers.help_one(GameState)
	_check(OldPlayers.star(GameState).is_empty(), "Nobody is helped early in your career")
	st["coach"]["start"] = _year() - OldPlayers.STAR_FROM + 1
	OldPlayers.help_one(GameState)
	_check(str(OldPlayers.star(GameState).get("cid", "")) == str(angry["cid"]), "The one with the strongest feelings is (%s)" % [OldPlayers.star(GameState)])
	_check(int(angry["skills"]["tactics"]) >= 82 and int(angry["rep"]) >= OldPlayers.STAR_REP and int(fond["skills"]["tactics"]) < 82 and int(mild["skills"]["tactics"]) < 82 and int(boy["skills"]["tactics"]) < 82 and int(unplayed["skills"]["tactics"]) < 82, "He alone is good enough for a senior job")
	OldPlayers.help_one(GameState)
	_check(str(OldPlayers.star(GameState)["cid"]) == str(angry["cid"]), "One a career")
	# Nobody coaching feels strongly: the next one who does goes into coaching.
	_fresh()
	Departures.add(GameState.career_facts, "zz_next", _year(), "", CLUB, "delisted", "", {"coach": Departures.YOU, "view": {"o": 40, "you": true}})
	var played := {"games": 40, "goals": 2, "stints": [[CLUB, _year() - 3, _year(), 40, 2]], "unknown": []}
	_check(OldPlayers.drawn_in(GameState, {"id": "zz_next", "age": 25, "career": played}, _year()), "He takes up coaching")
	_check(not OldPlayers.drawn_in(GameState, {"id": "zz_next", "age": 20, "career": played}, _year()), "A boy of 20 doesn't")
	_check(not OldPlayers.drawn_in(GameState, {"id": "zz_nobody", "age": 25, "career": played}, _year()), "One who never played for you doesn't")
	_man("zz_kid", "Brodie Lanyon", CLUB, "delisted", 25, 11, 30)
	_check(not OldPlayers.drawn_in(GameState, {"id": "zz_next", "age": 25, "career": played}, _year()), "Nor does he while somebody else is there to be helped")


## Nothing a real player says is made up.
func _test_real_player() -> void:
	for how in ["delisted", "retired"]:
		for senior in [false, true]:
			_fresh()
			var c := _man("zz_real", "Real Man", CLUB, how, 20 if how == "delisted" else 33, 11, 48 if how == "delisted" else 75)
			_check(OldPlayers._says(GameState, c, senior).contains(" says "), "An invented man speaks")
			c["real_name"] = "Real Man"
			var said := OldPlayers._says(GameState, c, senior)
			_check(said != "" and not said.contains("says"), "A real one doesn't (%s)" % said)


func _test_heir() -> void:
	for rel in [["son", 0.5, "your dad"], ["assistant", 0.25, "Sam Doyle, your old boss"]]:
		_fresh()
		var c := _man("zz_kid", "Brodie Lanyon", CLUB, "delisted", 20, 11, 30)
		var key := "x:" + str(c["cid"])
		c["sorry"] = true
		var was := OldPlayers.opinion(GameState, c)
		Heirs._pass_on(GameState, str(rel[0]), "Sam Doyle")
		_check(GameState.relations.has(key) and absi((50 - OldPlayers.opinion(GameState, c)) - int((50 - was) * float(rel[1]))) <= 1, "A share of it passes to the %s (%d)" % [rel[0], OldPlayers.opinion(GameState, c)])
		Heirs._not_you(GameState, "was_you_0", "")
		ClubArcs._st(GameState)["past"] = [{"name": "Sam Doyle", "from": _year() - 9, "to": _year(), "why": "retired", "record": [], "story": []}]
		_check(OldPlayers.did(GameState, c) == "Brodie Lanyon didn't get on with %s." % rel[2], OldPlayers.did(GameState, c))
		_check(not c.has("sorry"), "What the old coach admitted was his")
	# The heir coached a side himself: the man who played for him keeps his own opinion.
	_fresh()
	var boss := str(Coaches.staff(GameState.coaches, "GEE")["SC"])
	var d := _man("zz_gee", "Ned Carrick", "GEE", "delisted", 20, 11, 48)
	Heirs._pass_on(GameState, "assistant", "Sam Doyle")
	Heirs._not_you(GameState, "was_you_0", boss)
	_check(OldPlayers.knows_you(d) and OldPlayers.opinion(GameState, d) == 33 and OldPlayers.did(GameState, d).begins_with("You cut Ned Carrick from Geelong"), "He played for the heir (%s)" % OldPlayers.did(GameState, d))


## A save from before this: a coach with none of it on his record, and a departure with no opinion kept.
func _test_older_save() -> void:
	_fresh()
	var c := _man("zz_kid", "Brodie Lanyon", CLUB, "delisted", 20, 11, 48)
	c.erase("bosses")
	GameState.relations.erase("x:" + str(c["cid"]))
	(GameState.career_facts["zz_kid"][0][CareerFacts.MORE] as Dictionary).erase("view")
	OldPlayers.season_start(GameState)
	_check(OldPlayers.knows_you(c) and OldPlayers.opinion(GameState, c) == 35, "He is caught up as the season starts (%d)" % OldPlayers.opinion(GameState, c))


func _test_profile_words() -> void:
	_fresh()
	var c := _man("zz_kid", "Brodie Lanyon", CLUB, "delisted", 20, 11, 42)
	var box: Control = load("res://scripts/ui/CoachSheet.gd")._played_for_us(c)
	_check(box != null, "His profile has it")
	var said := PackedStringArray()
	for l in box.find_children("*", "Label", true, false):
		said.append((l as Label).text)
	print("  ", said)
	_check(" ".join(said).contains("His opinion of you is 27 out of 100. He won't work for you."), "What he thinks (%s)" % [said])
	_check(CopyRules.check(" ".join(said)).is_empty(), "No banned words")
	box.free()
	_check(load("res://scripts/ui/CoachSheet.gd")._played_for_us(GameState.club_staff("GEE")["FWD"]) == null, "Not on anyone else's")


func _test_save() -> void:
	_fresh()
	var c := _man("zz_kid", "Brodie Lanyon", CLUB, "delisted", 20, 11, 42)
	var cid := str(c["cid"])
	ClubArcs._st(GameState)["old_star"] = {"cid": cid, "year": _year()}
	_check(GameState.save_career() and GameState.load_career(), "It saves and loads")
	c = GameState.coaches[cid]
	_check(OldPlayers.bitter(GameState, c) and OldPlayers.wont(c, CLUB, "FWD") and str(OldPlayers.star(GameState)["cid"]) == cid, "He feels the same after a load")
