extends RefCounted
## Your nemesis (Nemesis.gd; director, 2026-12-31): who he is (always invented, never yours), day one,
## an older save, the news and card when he gets a senior job, the week you play him (every count, both
## answers, how often, a final), the night he rings and both ways it can go, your old job and his, the
## count, his end, his profile, your coaching story, a save and a load. No match is played: seasons are
## closed by hand and the week's card is the story engine's own. Run through tests/run_nemesis_tests.gd.

const Ran := preload("res://tests/functions_ran.gd")
const SEED := 4403
const CLUB := "RIC"

var failures: Array[String] = []
var checks := 0
var _tree: SceneTree
var _start := {}


func run(tree: SceneTree) -> void:
	_tree = tree
	GameState.replay_seed = SEED
	GameState.reset()
	GameState.career_seed = SEED
	GameState.start_season(CLUB, GameDB.club_list(CLUB))
	for k in ["season_year", "coaches", "relations", "council", "preseason", "board", "coach_arcs", "news"]:
		var v: Variant = GameState.get(k)
		_start[k] = v.duplicate(true) if v is Dictionary or v is Array else v
	_t("_test_file_fit")
	_t("_test_day_one")
	_t("_test_always_invented")
	_t("_test_older_save")
	_t("_test_gets_a_job")
	_t("_test_week_every_count")
	_t("_test_how_often")
	_t("_test_final")
	_t("_test_he_rings")
	_t("_test_your_old_job")
	_t("_test_his_job")
	_t("_test_wont_work_for_you")
	_t("_test_state_league")
	_t("_test_the_count")
	_t("_test_the_end")
	_t("_test_front_page")
	await _t("_test_profile")
	_t("_test_story")
	_t("_test_save")
	GameState.delete_saved_career()
	GameState.replay_seed = 0
	print(Ran.line("Nemesis", self))


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)


func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


## The career as it started, every other arc held back so the week under test is his.
func _fresh() -> void:
	for k in _start:
		var v: Variant = _start[k]
		GameState.set(k, v.duplicate(true) if v is Dictionary or v is Array else v)
	GameState.my_club = CLUB
	GameState.staff_vacancies = []
	GameState.coach_approaches = []
	GameState.week_events = []
	GameState.season.round_index = 0
	GameState.season.finals = {}
	GameState.state_job = {}
	var st := ClubArcs._st(GameState)
	st["people"]["journalist"] = "Pat Writer"
	for d in CoachArcs.all():
		if not [Nemesis.ARC, Nemesis.WEEK_ARC].has(str(d["id"])):
			st["done"][str(d["id"])] = {"ending": "faded", "year": _year() + 50, "times": 1}


func _year() -> int:
	return int(GameState.season_year)


func _n() -> Dictionary:
	return Nemesis.rec(GameState)


func _him() -> Dictionary:
	return Nemesis.him(GameState)


func _opinion() -> int:
	return OldAssistants.opinion(GameState, _him())


## Puts him in `club`'s senior job for next season and tells the game, as the off-season market does.
func _senior(club: String) -> void:
	var now := ClubMoves._senior_coach(GameState, club)
	if not now.is_empty():
		CoachMarket._leave_job(now, _year())
	CoachMarket._appoint(_him(), club, "SC", _year(), SEED)
	Nemesis.sync(GameState, _year())


## His club sacks him at the season's close.
func _sack() -> void:
	var c := _him()
	c["sacked_by"][str(c["club"])] = _year()
	CoachMarket._leave_job(c, _year())
	Nemesis.sync(GameState, _year())


## The next pre-season opened, as the game opens it: his card, when he has one, before the player meetings.
func _preseason() -> Dictionary:
	GameState.season_year += 1
	GameState.season.round_index = 0
	GameState.season.finals = {}
	GameState.week_events = []
	GameState.open_preseason(false)
	for card in GameState.week_events:
		if str(card.get("coach_arc", "")) == Nemesis.ARC:
			_check(GameState.preseason_stop() == "story", "It waits before the player meetings (%s)" % GameState.preseason_stop())
			return card
	_check(GameState.preseason_stop() == "meetings", "With no card the player meetings come first (%s)" % GameState.preseason_stop())
	return {}


## A week of this season in which you play `club`.
func _play(club: String) -> Dictionary:
	GameState.season.finals = {}
	GameState.preseason["year"] = _year()
	GameState.preseason["done"] = true
	for i in range(1, GameState.season.fixture.size()):
		for m in GameState.season.fixture[i]:
			if [str(m["home"]), str(m["away"])].has(str(GameState.my_club)) and [str(m["home"]), str(m["away"])].has(club):
				GameState.season.round_index = i
				return _card()
	return {}


func _card() -> Dictionary:
	GameState.week_events = []
	ClubArcs.week(GameState)
	for card in GameState.week_events:
		if [Nemesis.ARC, Nemesis.WEEK_ARC].has(str(card.get("coach_arc", ""))):
			return card
	return {}


func _answer(card: Dictionary, i: int) -> void:
	card["outcome"] = ClubStories.apply_choice(GameState, card, i)
	ClubArcs.answered(GameState, card, i)
	GameState.week_events = []


## His news, newest first.
func _said() -> Array:
	return GameState.news.filter(func(i): return str(i["kind"]) == Nemesis.NEWS_KIND).map(func(i): return str(i["text"]))


## A card that fills in, gives two answers that each gain and cost, and has no banned words.
func _fit(what: String, card: Dictionary) -> void:
	_check(not card.is_empty(), "%s: the card comes" % what)
	if card.is_empty():
		return
	print("  [", what, "] ", card["title"], " | ", card["text"])
	var all := "%s %s" % [card["title"], card["text"]]
	for o in card["options"]:
		all += " %s %s %s" % [o["label"], o["detail"], o["result"]]
		_check(str(o["detail"]).contains(" up ") and str(o["detail"]).contains(" down "), "%s: %s has a gain and a cost (%s)" % [what, o["label"], o["detail"]])
	_check((card["options"] as Array).size() == 2 and not all.contains("{") and CopyRules.check(all).is_empty(),
			"%s: two answers, filled in, no banned words (%s)" % [what, all])


func _test_file_fit() -> void:
	var errs: Array = CoachArcs.validate(CoachArcs.all())
	_check(errs.is_empty(), "The arcs file is fit to play: %s" % [errs])
	var bad: Array = CareerTale.validate(CoachTale.bank()["angles"])
	_check(bad.is_empty(), "The coaching story's phrases are fit: %s" % [bad])


func _test_day_one() -> void:
	_fresh()
	var c := _him()
	_check(not _n().is_empty() and str(c["real_name"]) == "" and str(c["job"]) == "SA" and str(c["club"]) != CLUB, "He's an invented senior assistant at a rival (%s)" % [_n()])
	_check(Coaches.grade(Coaches.role_fit(c, "SC")) == "Strong", "He starts as a Strong one (%s)" % Coaches.role_fit(c, "SC"))
	_check(str(_n()["over"]) == CLUB and int(_n()["year"]) == _year() and _opinion() == Nemesis.START_OPINION, "He missed out on your job, and he's crook on you for it (%d)" % _opinion())
	var said := _said()
	_check(said.size() == 1 and str(said[0]).begins_with("%s chose you as coach ahead of %s." % [GameDB.club_name(CLUB), GameDB.player_display_name(c)]), "The news says so, once (%s)" % [said])
	print("  ", said)
	_check(CopyRules.check(str(said[0])).is_empty(), "No banned words")
	_check(_card().is_empty(), "There's no card about him yet")
	ClubArcs.season_start(GameState)
	_check(_said().size() == 1, "The next season's start says nothing more")


## Any club, any career: never a real coach, never one of yours, and the same man for the same seed.
func _test_always_invented() -> void:
	var seen := {}
	for code in GameDB.active_clubs(_year()):
		for s in [1, 2, 3]:
			_fresh()
			GameState.my_club = str(code)
			GameState.career_seed = s
			GameState.coaches = Coaches.seed(str(code))
			var st := ClubArcs._st(GameState)
			st["nemesis"] = {}
			st["coach"]["clubs"] = [{"code": str(code), "name": "", "from": _year(), "to": 0, "why": "first job"}]
			var twice := []
			for i in 2:
				st["nemesis"] = {}
				Nemesis.season_start(GameState)
				twice.append(str(_n().get("cid", "")))
			_check(twice[0] != "" and twice[0] == twice[1], "%s: the same man each time (%s)" % [code, twice])
			_check(str(_him().get("real_name", "x")) == "" and str(_him()["club"]) != str(code), "%s: invented, at a rival (%s)" % [code, _him().get("real_name")])
			seen[twice[0]] = true
	_check(seen.size() >= 3, "Different careers get different ones (%s)" % [seen.keys()])
	GameState.career_seed = SEED


## A career from before he was kept: next season he turns up, and only a coach who was in the game when you got your job can say he went for it.
func _test_older_save() -> void:
	_fresh()
	GameState.coaches = Coaches.seed(CLUB)
	GameState.coach_arcs.erase("nemesis")
	GameState.relations = {}
	GameState.news = []
	GameState.season_year += 4
	var late: Dictionary = GameState.club_staff("GEE")["SA"]
	late["real_name"] = ""
	late["stints"] = [["GEE", "SC", _year() - 1, 0]]
	late["job"] = "SC"
	ClubArcs.season_start(GameState)
	_check(not _n().is_empty() and str(_n()["cid"]) != str(late["cid"]) and int(_n()["year"]) == _year() - 4, "An older save gets one who was around when you got the job (%s)" % [_n()])
	_check(Coaches.grade(Coaches.role_fit(_him(), "SC")) == "Strong", "He gets the same start as on day one, or he'd never have a senior job (%s)" % Coaches.role_fit(_him(), "SC"))
	_check(_said().size() == 1 and str(_said()[0]).contains("job that you got in %d" % (_year() - 4)), "The news brings him in (%s)" % [_said()])
	print("  ", _said())


func _test_gets_a_job() -> void:
	for i in 2:
		_fresh()
		GameState.news = []
		_senior("GWS")
		_check(str(_n()["sc"]) == "GWS" and _said().size() == 1, "The news says he has a job (%s)" % [_said()])
		print("  ", _said())
		_check(CopyRules.check(str(_said()[0])).is_empty(), "No banned words")
		var card := _preseason()
		_fit("his job", card)
		if card.is_empty():
			return
		var auth := Promises.authority(GameState)
		GameState.board["confidence"] = 60
		_answer(card, i)
		if i == 0:
			_check(_opinion() == 22 and Promises.authority(GameState) == auth + 1, "Bite back: Authority up 1, his opinion down 8 (%d)" % _opinion())
		else:
			_check(_opinion() == 38 and int(GameState.board["confidence"]) == 58, "Wish him well: his opinion up 8, the board down 2 (%d)" % _opinion())
		_check(str(Opinion.reasons(GameState.relations, OldAssistants.key(str(_n()["cid"])))[0]["w"]) == "Pre-season", "His reason says when")
		_check(GameState.preseason_advance() == "meetings" and GameState.week_events.is_empty() and GameState.preseason_week() == 0, "Then the player meetings, with no week lost (%s, week %d)" % [GameState.preseason_stop(), GameState.preseason_week()])
		_check(_card().is_empty(), "It comes once")
		var met := _play("GWS")
		_check(str(met.get("text", "")).contains("You criticised him in the papers" if i == 0 else "You wished him well"),
				"The first time you play him looks back at what you said (%s)" % met.get("text", ""))
	# The real off-season market: he gets it on his own score, and the plain line isn't said as well.
	_fresh()
	_him()["rep"] = 99
	for k in _him()["skills"]:
		_him()["skills"][k] = 92
	ClubMoves._senior_coach(GameState, "ESS")["born"] = _year() - 75
	_him()["since"] = _year() - 4
	GameState.news = []
	GameState.season.round_index = GameState.season.fixture.size()
	GameState.ensure_finals()
	GameState.season.finals["done"] = true
	GameState._coaching_offseason()
	_check(str(_him()["job"]) == "SC" and _said().size() == 1, "(setup) the market gives him one (%s)" % [_said()])
	var plain := GameState.news.filter(func(x): return str(x["kind"]) == "coaching" and str(x["text"]).contains(str(_n()["name"])))
	_check(plain.is_empty(), "His own news replaces the plain line (%s)" % [plain])


func _test_week_every_count() -> void:
	for state in ["on", "hates"]:
		for c in [[0, 0, 0], [0, 1, 0], [1, 0, 0], [3, 5, 0], [5, 3, 1], [2, 2, 0], [0, 0, 2], [0, 4, 0]]:
			for phase in ["regular", "finals"]:
				_fresh()
				_senior("GWS")
				_n()["next"] = {}
				_n()["state"] = state
				_n()["w"] = c[0]
				_n()["l"] = c[1]
				_n()["d"] = c[2]
				var card := _play("GWS") if phase == "regular" else _final("GWS")
				_fit("%s %s %d-%d-%d" % [state, phase, c[0], c[1], c[2]], card)
				if c[1] == 5:
					_check(str(card.get("text", "")).contains("He has beaten you in five of your eight games against each other"), "The count is on it (%s)" % card.get("text", ""))
	_fresh()
	_senior("GWS")
	_n()["next"] = {}
	var card := _play("GWS")
	GameState.board["confidence"] = 60
	_answer(card, 0)
	_check(_opinion() == 24 and int(GameState.board["confidence"]) == 58, "Have a crack: his opinion down 6, the board down 2 (%d)" % _opinion())


## A final this week against `club`.
func _final(club: String) -> Dictionary:
	GameState.season.round_index = GameState.season.fixture.size()
	GameState.preseason["year"] = _year()
	GameState.preseason["done"] = true
	var st := ClubArcs._st(GameState)
	var defs := CoachArcs.all()
	var ctx := ClubStories.context(GameState)
	ctx["phase"] = "finals"
	ctx["club"]["opp"] = GameDB.club_name(club)
	ClubArcs._try_starts(GameState, st, defs, ctx, false)
	return ClubArcs._due_card(GameState, st, defs, ctx)


func _test_how_often() -> void:
	_fresh()
	_senior("GWS")
	_n()["next"] = {}
	_check(_play("GEE").is_empty(), "No card in a week you play somebody else")
	var got := []
	for i in 7:
		var card := _play("GWS")
		if not card.is_empty():
			got.append(i)
			_answer(card, 1)
			_check(_play("GWS").is_empty(), "Not twice in a season")
		GameState.season_year += 1
	_check(got == [0, 3, 6], "Every third season (%s)" % [got])


## Other stories don't crowd him out of the one week that counts.
func _test_final() -> void:
	_fresh()
	_senior("GWS")
	_n()["next"] = {}
	var st := ClubArcs._st(GameState)
	for id in ["drought", "rivalry", "media_darling"]:
		st["active"][id] = {"id": id, "start": _year(), "start_w": 0, "beat": 0, "last_w": GameState.story_week(), "last_year": _year(), "wait_from": GameState.story_week(),
				"who": "", "mem": {}, "flags": {}}
	_check(not _play("GWS").is_empty(), "He turns up with a full set of other stories running")
	_fresh()
	_senior("GWS")
	_n()["next"] = {}
	_n()["met"] = _year() - 1
	_check(_play("GWS").is_empty(), "(setup) no home-and-away card this season")
	var card := _final("GWS")
	_check(str(card.get("title", "")).contains("in a final"), "A final doesn't wait its turn (%s)" % card.get("title", ""))


func _test_he_rings() -> void:
	for sacked in [true, false]:
		_fresh()
		_senior("GWS")
		_n()["w"] = Nemesis.RINGS_AFTER
		GameState.season_year += 3
		if sacked:
			_sack()
		else:
			CoachMarket._leave_job(_him(), _year())
			Nemesis.sync(GameState, _year())
		_fit("he rings, sacked %s" % sacked, _preseason())
	for i in 2:
		_fresh()
		_senior("GWS")
		_n()["w"] = Nemesis.RINGS_AFTER
		GameState.season_year += 3
		_sack()
		var card := _preseason()
		if card.is_empty():
			continue
		_answer(card, i)
		_check(str(_n()["state"]) == ("settled" if i == 0 else "hates") and _opinion() == (40 if i == 0 else 20), "%s: %s, %d" % [card["options"][i]["label"], _n()["state"], _opinion()])
		GameState.news = []
		_senior("ESS")
		if i == 0:
			_check(_said().is_empty() and _play("ESS").is_empty() and not _him().has("shuns"), "Peace is peace: no more news, no more cards, and he'd work for you")
		else:
			_check(_said().size() == 1 and str(_said()[0]).contains("their senior coach") and str(_said()[0]).contains("ignored his phone call"), "He gets another go and remembers (%s)" % [_said()])
			print("  ", _said())
			_check(_preseason().is_empty(), "The papers don't ask about a second job")
			_sack()
			_check(_preseason().is_empty(), "He doesn't ring twice")
	# Too soon for that: he goes off to find another job, and turns up again.
	_fresh()
	_senior("GWS")
	_n()["w"] = Nemesis.RINGS_AFTER - 1
	GameState.news = []
	_sack()
	_check(_said().size() == 1 and str(_said()[0]).begins_with("Greater Western Sydney have sacked %s" % _n()["name"]) and _preseason().is_empty(), "Sacked before you've much history: news and no call (%s)" % [_said()])
	_senior("ESS")
	_check(_said().size() == 2 and str(_said()[0]).contains("is a senior coach again") and _preseason().is_empty() and str(_n()["state"]) == "on", "Then he's back (%s)" % [_said()])
	print("  ", _said())
	# Left unanswered, it rang out.
	_fresh()
	_senior("GWS")
	_n()["w"] = Nemesis.RINGS_AFTER
	GameState.season_year += 3
	_sack()
	var card := _preseason()
	ClubArcs.answered(GameState, card, -1)
	GameState.season_year += 1
	ClubArcs.season_start(GameState)
	_check(str(_n()["state"]) == "hates", "No answer is letting it ring (%s)" % _n()["state"])


## You leave, sacked or not, and he goes for the job on his score.
func _test_your_old_job() -> void:
	for good in [true, false]:
		_fresh()
		var c := _him()
		var home := str(c["club"])
		c["since"] = _year() - 4
		for k in c["skills"]:
			c["skills"][k] = 92 if good else 56
		c["rep"] = 99 if good else 20
		GameState.news = []
		var st := ClubArcs._st(GameState)
		st["move"] = {"to": "GWS", "why": "sacked"}
		ClubMoves.apply_move(GameState)
		_check(GameState.my_club == "GWS", "(setup) you're at GWS")
		_check((str(_him()["club"]) == CLUB and str(_him()["job"]) == "SC") == good, "%s: he %s your old job" % [good, "gets" if good else "doesn't get"])
		var said := _said()
		if good:
			_check(said.size() == 1 and str(said[0]).begins_with("%s have given %s your old job" % [GameDB.club_name(CLUB), _n()["name"]]) and str(said[0]).contains("missed out on the %s job when you got it in %d" % [GameDB.club_name(CLUB), _year()]), "The news says what it is to him (%s)" % [said])
			print("  ", said)
			_check(Coaches.staff(GameState.coaches, home).has("SA") and Coaches.staff(GameState.coaches, "GWS").get("SC", {}).is_empty(), "His old club fills his job, and the one he beat is out")
			_check(str(_him().get("shuns", "")) == "GWS", "It's your new club he won't work for")
		else:
			_check(said.is_empty(), "No job, no news (%s)" % [said])
		for code in GameDB.active_clubs(_year()):
			if str(code) != "GWS":
				var heads := GameState.coaches.values().filter(func(x): return str(x.get("club", "")) == str(code) and str(x.get("job", "")) == "SC")
				_check(heads.size() == 1, "%s has one senior coach (%d)" % [code, heads.size()])


## You take his job: he walks into yours, or with your assistant in line for it he's out.
func _test_his_job() -> void:
	for heir in [false, true]:
		_fresh()
		_senior("GWS")
		GameState.news = []
		var st := ClubArcs._st(GameState)
		var move := {"to": "GWS", "why": "letter"}
		if heir:
			var sa: Dictionary = GameState.club_staff(CLUB)["SA"]
			st["done"]["assistant"] = {"ending": "took_job", "year": _year(), "times": 1}
			move["heir"] = str(sa["cid"])
		st["move"] = move
		ClubMoves.apply_move(GameState)
		var said := _said()
		print("  ", said)
		_check(_opinion() == 20 and said.size() == 1, "Taking his job costs you 10 with him (%d, %s)" % [_opinion(), said])
		_check(str(_n()["sc"]) == ("" if heir else CLUB) and str(said[0]).contains("so they could hire you" if heir else "then gave him your old job"), "He's %s (%s)" % ["out" if heir else "in your old one", _n()["sc"]])
		_check(CopyRules.check(str(said[0])).is_empty(), "No banned words")
		_check(_preseason().is_empty(), "He doesn't ring the bloke who took his job")


func _test_wont_work_for_you() -> void:
	_fresh()
	var c := _him()
	c["contract_to"] = _year()
	c["since"] = _year() - 4
	_check(CoachBoard.jobs_he_would_take(c, CLUB, _year()).is_empty() and CoachBoard.come_line(c, CLUB, _year()) == "He doesn't want to work for you", "He won't come to you (%s)" % CoachBoard.come_line(c, CLUB, _year()))
	CoachMarket._leave_job(c, _year())
	for job in Coaches.JOBS:
		_check(not CoachMarket.shortlist(GameState.coaches, CLUB, str(job), _year(), SEED, 500).has(str(c["cid"])), "He's never on your shortlist (%s)" % job)
	_check(CoachMarket.would_take(c, "GEE", "SA", _year()), "Anyone else can have him")
	# You take the job at the club he's an assistant at.
	_fresh()
	c = _him()
	c["rep"] = 20
	c["since"] = _year()
	var home := str(c["club"])
	GameState.news = []
	ClubArcs._st(GameState)["move"] = {"to": home, "why": "letter"}
	ClubMoves.apply_move(GameState)
	_check(str(c["status"]) == "free" and GameState._vacancy_open("SA") and _said().size() == 1 and str(_said()[0]).contains("has quit his job"), "He walks out rather than work under you (%s)" % [_said()])


func _test_state_league() -> void:
	_fresh()
	var c := _him()
	c["since"] = _year() - 4
	c["rep"] = 99
	for k in c["skills"]:
		c["skills"][k] = 92
	_check(str(Nemesis.for_your_job(GameState, CLUB, {}, _year()).get("cid", "")) == str(c["cid"]), "With nobody in line he has to beat every other coach, and does")
	c["rep"] = 20
	for k in c["skills"]:
		c["skills"][k] = 60
	_check(Nemesis.for_your_job(GameState, CLUB, {}, _year()).is_empty(), "...or doesn't")


func _test_the_count() -> void:
	_fresh()
	_senior("GWS")
	var r := func(home: String, away: String, a: int, b: int, tag := "") -> Dictionary:
		var out := {"home": home, "away": away, "score": [a, b]}
		if tag != "":
			out["tag"] = tag
		return out
	Nemesis.after_round(GameState, [r.call("GEE", "GWS", 90, 80), r.call(CLUB, "ESS", 90, 80)])
	_check(Nemesis.stand(_n()) == "first", "Only your games against him count")
	Nemesis.after_round(GameState, [r.call(CLUB, "GWS", 90, 80)])
	Nemesis.after_round(GameState, [r.call("GWS", CLUB, 90, 80)])
	Nemesis.after_round(GameState, [r.call("GWS", CLUB, 80, 80)])
	Nemesis.after_round(GameState, [r.call("GWS", CLUB, 90, 80, "GF")])
	_check([int(_n()["w"]), int(_n()["l"]), int(_n()["d"]), int(_n()["fl"])] == [1, 2, 1, 1], "Home, away, a draw and a final (%s)" % [_n()])
	_check(Nemesis.count_line(_n()) == "He has beaten you in two of your four games against each other.", Nemesis.count_line(_n()))
	_check((_n()["log"] as Array).any(func(e): return str(e["k"]) == "gf_l"), "A Grand Final is kept")


func _test_the_end() -> void:
	_fresh()
	_senior("GWS")
	_n()["w"] = 4
	_n()["l"] = 2
	GameState.news = []
	GameState.coaches.erase(str(_n()["cid"]))
	Nemesis.sync(GameState, _year())
	_check(str(_n()["state"]) == "gone" and _said().size() == 1 and str(_said()[0]).contains("You beat him in four of your six games against each other."), "When he leaves football it says how it finished (%s)" % [_said()])
	print("  ", _said())
	Nemesis.sync(GameState, _year() + 1)
	ClubArcs.season_start(GameState)
	_check(_said().size() == 1 and str(_n()["state"]) == "gone", "Once, and nobody takes his place")


func _test_front_page() -> void:
	# A hundred and fifty trades after it, the story is still in the feed.
	_fresh()
	GameState.news = []
	_senior("GWS")
	for i in 150:
		GameState.add_news("trade", "Trade %d" % i)
	_check(_said().size() == 1 and GameState.news.size() == GameState.MAX_NEWS and str(GameState.news[0]["text"]) == "Trade 149", "A busy trade period doesn't push him out (%d)" % GameState.news.size())
	var s := NewsFront.story({"year": 2030, "when": "Off-season", "kind": Nemesis.NEWS_KIND, "text": "A. B.", "headline": "A", "standfirst": "B.", "club": "GWS"}, CLUB)
	_check(str(s["headline"]) == "A" and str(s["standfirst"]) == "B." and str(s["club"]) == "GWS" and int(s["weight"]) >= NewsFront.SECONDARY_MIN, "It is a story of its own on the front page (%s)" % [s])


func _test_profile() -> void:
	_fresh()
	_senior("GWS")
	_n()["w"] = 3
	_n()["l"] = 5
	var host := Control.new()
	_tree.root.size = Vector2i(390, 844)
	host.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tree.root.add_child(host)
	var sheet: Control = load("res://scripts/ui/CoachSheet.gd").open(host, _him())
	await _tree.process_frame
	var words: Array = sheet.find_children("*", "Label", true, false).map(func(l): return (l as Label).text)
	for w in ["Your nemesis", "%s chose you as senior coach ahead of him in %d." % [GameDB.club_name(CLUB), _year()], "He has beaten you in five of your eight games against each other.",
			"His opinion of you is 30 out of 100. He doesn't like you."]:
		_check(words.any(func(x): return str(x).to_lower() == w.to_lower()), "His profile says \"%s\" (%s)" % [w, words])
	sheet.queue_free()
	var other: Control = load("res://scripts/ui/CoachSheet.gd").open(host, GameState.club_staff("GEE")["FWD"])
	await _tree.process_frame
	_check(other.find_child("CoachNemesis", true, false) == null, "Nobody else has that part")
	host.queue_free()
	await _tree.process_frame


func _test_story() -> void:
	_fresh()
	_check(Nemesis.tale(GameState).is_empty(), "A coach who has never had a senior job isn't in your story")
	_senior("GWS")
	var n := _n()
	n["w"] = 4
	n["l"] = 5
	var y := _year()
	n["log"] = [{"y": y + 3, "k": "job", "club": "GWS"}, {"y": y + 5, "k": "yours", "club": CLUB}, {"y": y + 9, "k": "settled", "club": ""}]
	var ctx := {"clubs": [{"code": CLUB, "from": y, "to": y + 5, "came": "first job", "left": "sacked"}, {"code": "GEE", "from": y + 6, "to": y + 12, "came": "sacked", "left": ""}],
			"roll": [], "verdicts": [], "left": {}, "state": [], "year": y + 12, "over": true, "retired": y + 12, "coty": [],
			"drafted": func(_id): return [], "player": func(_id): return "", "club_name": func(code): return GameDB.club_name(str(code)),
			"nemesis": Nemesis.tale(GameState)}
	var told := " ".join(PackedStringArray(CoachTale.tell(ctx).map(func(ch): return str(ch["text"]))))
	print("  ", told)
	var name := str(n["name"])
	for line in ["%s wanted the %s job too" % [name, GameDB.club_name(CLUB)], "then gave your old job to %s, who had missed out on it in %d." % [name, y],
			"the two of you made peace", "%s beat you in five of your nine games against each other." % name]:
		_check(told.contains(line), "Your story says \"%s\" (%s)" % [line, told])


func _test_save() -> void:
	_fresh()
	_senior("GWS")
	_n()["l"] = 2
	var was := JSON.stringify(_n())
	_check(GameState.save_career() and GameState.load_career(), "(setup) saved and loaded")
	_check(JSON.stringify(JSON.parse_string(was)) == JSON.stringify(JSON.parse_string(JSON.stringify(_n()))) and _opinion() == 30, "A save keeps him, the count and what he thinks of you (%s)" % [_n()])
	_check(not _preseason().is_empty(), "The card waiting is still dealt after a load")
