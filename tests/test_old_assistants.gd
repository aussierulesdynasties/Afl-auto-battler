extends RefCounted
## Old assistants who remember you (OldAssistants.gd; director, 2026-12-31): how each exit is kept
## and what it does to his opinion of you, the news when one gets a senior job, the card the week
## you play him (every way it ended, both answers, the second meeting, no third), his profile, an
## older save and a save and load. No match is played: a season's close is made by hand and the
## week's card by the story engine's own week. Run through tests/run_old_assistants_tests.gd.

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
	_start = {"season_year": GameState.season_year, "coaches": GameState.coaches.duplicate(true),
			"relations": GameState.relations.duplicate(true), "council": GameState.council.duplicate(true),
			"preseason": GameState.preseason.duplicate(true), "board": GameState.board.duplicate(true)}
	_t("_test_file_fit")
	_t("_test_never_yours")
	_t("_test_let_go")
	_t("_test_market_news")
	_t("_test_walked_and_unpaid")
	_t("_test_you_leave")
	_t("_test_older_save")
	_t("_test_card")
	_t("_test_card_waits_for_him")
	_t("_test_one_club_one_coach")
	_t("_test_card_every_ending")
	_t("_test_front_page")
	await _t("_test_profile")
	_t("_test_save")
	GameState.delete_saved_career()
	GameState.replay_seed = 0
	print(Ran.line("Old assistants", self))


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)


func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


## The career's coaches, opinions and club back as they started, with the arcs' own record of your clubs open.
func _fresh() -> void:
	for k in _start:
		var v: Variant = _start[k]
		GameState.set(k, v.duplicate(true) if v is Dictionary else v)
	GameState.my_club = CLUB
	GameState.news = []
	GameState.staff_vacancies = []
	GameState.coach_approaches = []
	GameState.week_events = []
	GameState.coach_arcs = {}
	GameState.season.round_index = 0
	GameState.season.finals = {}
	var st := ClubArcs._st(GameState)
	st["coach"]["clubs"] = [{"code": CLUB, "name": GameDB.club_name(CLUB), "from": _year() - 3, "to": 0, "why": "first job"}]
	st["coach"]["start"] = _year() - 3
	st["coach"]["seen"] = _year() - 1
	st["people"]["journalist"] = "Pat Writer"
	# One new story a week at most: the others wait, so the week under test is his.
	for d in CoachArcs.all():
		if str(d["id"]) != OldAssistants.ARC:
			st["done"][str(d["id"])] = {"ending": "faded", "year": _year() + 50, "times": 1}
	for c in GameState.club_staff(CLUB).values():
		CoachMarket.ensure_fields(c, _year())
		c["stints"] = [[CLUB, c["job"], _year() - 3, 0]]


func _year() -> int:
	return int(GameState.season_year)


func _mine(job: String) -> Dictionary:
	return GameState.club_staff(CLUB).get(job, {})


## The season marked over, so staff can be released.
func _over() -> void:
	GameState.season.round_index = GameState.season.fixture.size()
	GameState.ensure_finals()
	GameState.season.finals["done"] = true


## Puts `c` in `club`'s senior job for next season, whoever had it let go.
func _senior(c: Dictionary, club: String) -> void:
	var now := ClubMoves._senior_coach(GameState, club)
	if not now.is_empty():
		CoachMarket._leave_job(now, _year())
	CoachMarket._appoint(c, club, "SC", _year(), SEED)


## The next season, in a week you play `club`: the week's own story pick, as the game makes it.
func _play(club: String) -> Dictionary:
	GameState.season_year += 1
	GameState.season.finals = {}
	GameState.preseason["year"] = _year()
	GameState.preseason["done"] = true
	for i in range(GameState.season.fixture.size()):
		for m in GameState.season.fixture[i]:
			if [str(m["home"]), str(m["away"])].has(CLUB) and [str(m["home"]), str(m["away"])].has(club) and i > 0:
				GameState.season.round_index = i
				GameState.week_events = []
				ClubArcs.week(GameState)
				for card in GameState.week_events:
					if str(card.get("coach_arc", "")) == OldAssistants.ARC:
						return card
				return {}
	return {}


func _answer(card: Dictionary, i: int) -> void:
	card["outcome"] = ClubStories.apply_choice(GameState, card, i)
	ClubArcs.answered(GameState, card, i)
	GameState.week_events = []


func _test_file_fit() -> void:
	var errs: Array = CoachArcs.validate(CoachArcs.all())
	_check(errs.is_empty(), "The arcs file is fit to play: %s" % [errs])


func _test_never_yours() -> void:
	_fresh()
	_check(OldAssistants.spell(GameState, _mine("SA")).is_empty(), "A coach still on your staff is not an old one")
	for c in GameState.club_staff("GEE").values():
		_check(OldAssistants.spell(GameState, c).is_empty(), "%s never worked for you" % GameDB.player_display_name(c))
	# He was at Richmond before you were.
	var c: Dictionary = GameState.club_staff("GEE")["FWD"]
	c["stints"] = [[CLUB, "FWD", _year() - 6, _year() - 4], ["GEE", "FWD", _year() - 3, 0]]
	_check(OldAssistants.spell(GameState, c).is_empty(), "One who left before you came never worked for you")


func _test_let_go() -> void:
	_fresh()
	_over()
	var c := _mine("FWD")
	var cid := str(c["cid"])
	Opinion.add_raw(GameState.relations, "s:" + cid, "test", 8, 0.5, "council", "Test", _year(), "Round 1")
	GameState.release_staff(cid)
	var sp := OldAssistants.spell(GameState, c)
	_check(str(sp.get("how", "")) == "let_go" and int(sp["year"]) == _year() and str(sp["job"]) == "FWD", "You let him go, and it is kept (%s)" % [sp])
	_check(OldAssistants.opinion(GameState, c) == 48, "He takes what he thought of you with him, less 10 (%d)" % OldAssistants.opinion(GameState, c))
	_check(not GameState.relations.has("s:" + cid), "His loyalty as one of ours is gone")
	Opinion.fade_round(GameState.relations)
	_check(OldAssistants.opinion(GameState, c) == 48, "It never fades")


## The real coaching off-season: a man you told to take it gets the senior job he was promised, and
## the news says it once, his way.
func _test_market_news() -> void:
	_fresh()
	_over()
	var c := _mine("SA")
	var cid := str(c["cid"])
	c["rep"] = 90
	var old := ClubMoves._senior_coach(GameState, "GWS")
	old["born"] = _year() - 75   # retires, so the job opens
	var gone := _mine("DEF")
	var gone_id := str(gone["cid"])
	GameState.release_staff(gone_id)
	gone["rep"] = 95
	gone["former_sc"] = true
	for k in gone["skills"]:
		gone["skills"][k] = 92
	ClubMoves._senior_coach(GameState, "ESS")["born"] = _year() - 75
	GameState.coach_approaches = [{"cid": cid, "from_job": "SA", "club": "GWS", "job": "SC", "choice": "go", "kept": false, "text": "", "over": 0.0}]
	GameState.news = []
	GameState._coaching_offseason()
	_check(str(c.get("club", "")) == "GWS" and str(c["job"]) == "SC", "(setup) he takes the GWS job (%s %s)" % [c.get("club"), c.get("job")])
	_check(str(OldAssistants.spell(GameState, c)["how"]) == "backed" and OldAssistants.opinion(GameState, c) == 60, "You backed him: up 10 (%d)" % OldAssistants.opinion(GameState, c))
	var said := GameState.news.filter(func(n): return str(n["kind"]) == OldAssistants.NEWS_KIND).map(func(n): return str(n["text"]))
	var name := GameDB.player_display_name(c)
	_check(said.has("%s is %s new senior coach. He was your senior assistant at %s, and you backed him to go." % [
			name, CopyRules.possessive(GameDB.club_name("GWS")), GameDB.club_name(CLUB)]), "The news says how he left you (%s)" % [said])
	_check(not GameState.news.any(func(n): return str(n["text"]) == "%s have appointed %s as senior coach." % [GameDB.club_name("GWS"), name]),
			"The plain line is not said as well")
	# The one you let go, wherever he ended up.
	if str(gone.get("job", "")) == "SC":
		_check(said.any(func(t): return t.contains(GameDB.player_display_name(gone)) and t.contains("You let him go from %s in %d." % [GameDB.club_name(CLUB), _year()])),
				"The one you let go gets his own line (%s)" % [said])
	else:
		_check(not said.any(func(t): return t.contains(GameDB.player_display_name(gone))), "No senior job, no story (%s)" % [gone.get("job")])
	for t in said:
		_check(CopyRules.check(t).is_empty(), "No banned words: %s" % t)
	# A rival's own appointment stays the market's plain line.
	for n in GameState.news:
		if str(n["kind"]) == "coaching" and str(n["text"]).contains("as senior coach"):
			_check(not str(n["text"]).contains(name), "Others keep the plain line: %s" % n["text"])


func _test_walked_and_unpaid() -> void:
	_fresh()
	_over()
	var c := _mine("MID")
	Opinion.add_raw(GameState.relations, "s:" + str(c["cid"]), "test", -30, 0, "council", "Test", _year(), "Round 1")
	Council.season_end(GameState)
	_check(str(OldAssistants.spell(GameState, c).get("how", "")) == "walked" and OldAssistants.opinion(GameState, c) == 20,
			"One who walks out keeps the opinion he walked on (%d)" % OldAssistants.opinion(GameState, c))
	var d := _mine("DEV")
	GameState.release_staff(str(d["cid"]), "unpaid")
	_check(str(OldAssistants.spell(GameState, d)["how"]) == "unpaid" and OldAssistants.opinion(GameState, d) == 45, "One you couldn't pay: down 5")


## You go, they stay: read from your own record of clubs, sacked or not, and one who got your job.
func _test_you_leave() -> void:
	for why in ["poached", "sacked"]:
		_fresh()
		var sa := _mine("SA")
		var fwd := _mine("FWD")
		OldAssistants.you_leave(GameState, CLUB)
		var h: Dictionary = ClubArcs._st(GameState)["coach"]["clubs"][0]
		h["to"] = _year()
		h["why_left"] = why
		CoachMarket._appoint(sa, CLUB, "SC", _year(), SEED)
		GameState.my_club = "GEE"
		_check(str(OldAssistants.spell(GameState, sa).get("how", "")) == "took_job", "He has your old job (%s)" % [OldAssistants.spell(GameState, sa)])
		var sp := OldAssistants.spell(GameState, fwd)
		_check(str(sp.get("how", "")) == ("you_sacked" if why == "sacked" else "you_went"), "He stayed when you went, %s (%s)" % [why, sp])
		_check(GameState.relations.has("x:" + str(fwd["cid"])), "He keeps his opinion of you")
		# Years on he is still the man who worked for you until you went.
		CoachMarket._appoint(fwd, "SYD", "SC", _year() + 4, SEED)
		_check(int(OldAssistants.spell(GameState, fwd)["year"]) == _year(), "Years on, it still ended the year you went")


## A save from before any of this was kept: only what his own record shows.
func _test_older_save() -> void:
	_fresh()
	var c := _mine("FWD")
	c["stints"] = [[CLUB, "FWD", _year() - 3, _year() - 2], ["SYD", "FWD", _year() - 1, 0]]
	c["club"] = "SYD"
	_check(str(OldAssistants.spell(GameState, c)["how"]) == "left" and str(OldAssistants.spell(GameState, c)["to"]) == "SYD", "He left for Sydney")
	_check(OldAssistants.opinion(GameState, c) == 50, "Nothing kept, so he starts level")
	c["sacked_by"] = {CLUB: float(_year() - 2)}
	c["stints"] = JSON.parse_string(JSON.stringify(c["stints"]))
	_check(str(OldAssistants.spell(GameState, c)["how"]) == "let_go" and OldAssistants.opinion(GameState, c) == 40, "The club's own sacking record says you let him go")
	c["sacked_by"] = {}
	c["stints"] = [[CLUB, "FWD", _year() - 3, _year() - 2], ["SYD", "FWD", _year(), 0]]
	_check(str(OldAssistants.spell(GameState, c)["how"]) == "worked", "With nothing to say how it ended, nothing is claimed")


func _test_card() -> void:
	_fresh()
	_over()
	var c := _mine("FWD")
	var cid := str(c["cid"])
	GameState.release_staff(cid)
	_senior(c, "GWS")
	GameState.board["confidence"] = 60
	_check(_play("GEE").is_empty(), "No card in a week you play somebody else")
	GameState.season_year -= 1
	var card := _play("GWS")
	_check(not card.is_empty(), "The week you play him, the card comes")
	if card.is_empty():
		return
	print("  ", card["title"], " | ", card["text"])
	for o in card["options"]:
		print("    ", o["label"], " | ", o["detail"], " | ", o["result"])
	_check(str(card["text"]).contains("until you let him go in %d" % (_year() - 1)) and str(card["text"]).contains("Pat Writer asks if you got it wrong"), "It says what happened (%s)" % card["text"])
	_check((card["options"] as Array).size() == 2, "Two answers (%d)" % (card["options"] as Array).size())
	var auth := Promises.authority(GameState)
	_answer(card, 0)
	_check(OldAssistants.opinion(GameState, c) == 34 and Promises.authority(GameState) == auth + 1, "Stand by it: Authority up 1, his opinion of you down 6 (%d)" % OldAssistants.opinion(GameState, c))
	_check((ClubArcs._st(GameState)["active"] as Dictionary).get(OldAssistants.ARC, {}).is_empty(), "The story is done for the season")
	GameState.season_year -= 1
	_check(_play("GWS").is_empty(), "Not twice in a season")
	var again := _play("GWS")
	_check(str(again.get("text", "")).contains("Last time you played him you stood by how it ended"), "The next season he's asked about again, and it looks back (%s)" % again.get("text", ""))
	print("  ", again.get("title", ""), " | ", again.get("text", ""))
	if again.is_empty():
		return
	_answer(again, 1)
	_check(OldAssistants.opinion(GameState, c) == 40 and int(GameState.board["confidence"]) == 58, "Give him his due: his opinion back up 6, board confidence down 2")
	_check(_play("GWS").is_empty(), "Never a third time")


## A week another story takes: his card never turns up the week after, naming the wrong club as his.
func _test_card_waits_for_him() -> void:
	_fresh()
	_over()
	var c := _mine("FWD")
	GameState.release_staff(str(c["cid"]))
	_senior(c, "GWS")
	var st := ClubArcs._st(GameState)
	st["active"][CultureCrisis.ID] = CoachArcs.start(st, CoachArcs.by_id(CoachArcs.all(), CultureCrisis.ID), _year() + 1, 1, "", {})
	_check(_play("GWS").is_empty() and (st["active"] as Dictionary).get(OldAssistants.ARC, {}).is_empty(), "In a culture crisis the papers have another story")
	st["active"].erase(CultureCrisis.ID)
	GameState.season_year -= 1
	_check(not _play("GWS").is_empty(), "The next time you play him, they ask")
	var gws: Dictionary = {"opp": GameDB.club_name("GWS")}
	_check(OldAssistants.here(GameState, str(c["cid"]), gws) and not OldAssistants.here(GameState, str(c["cid"]), {"opp": GameDB.club_name("GEE")}), "and only when he is the one in the other box")


## You told him to take a rival's senior job: that club signs nobody else for it.
func _test_one_club_one_coach() -> void:
	_fresh()
	_over()
	var c := _mine("SA")
	ClubMoves._senior_coach(GameState, "GWS")["born"] = _year() - 75   # retires, so the job opens
	var st := ClubArcs._st(GameState)
	var def := CoachArcs.by_id(CoachArcs.all(), "assistant")
	var rec := CoachArcs.start(st, def, _year(), 1, "", {"assistant": GameDB.player_display_name(c), "assistant_id": str(c["cid"]),
			"assistant_to": GameDB.club_name("GWS"), "assistant_code": "GWS"})
	CoachArcs.answer(def, rec, "arc_assist_lunch", "delegate", 1, _year())
	CoachArcs.answer(def, rec, "arc_assist_offer", "back", 5, _year())
	GameState.coach_approaches = []
	GameState.news = []
	GameState._coaching_offseason()
	_check(str(c.get("club", "")) == "GWS" and str(c["job"]) == "SC", "He gets the job you told him to take (%s %s)" % [c.get("club"), c.get("job")])
	var others := GameState.news.filter(func(n): return str(n["text"]).begins_with("%s have appointed" % GameDB.club_name("GWS")))
	_check(others.is_empty(), "and the news names nobody else in it (%s)" % [others])
	_check(str(OldAssistants.spell(GameState, c)["how"]) == "backed", "He left with your backing")
	_check(GameState._vacancy_open("SA"), "His old job is yours to fill")
	st["active"].erase("assistant")


## Every way it can end: the card fills in fully, both answers cost and gain, no banned words.
func _test_card_every_ending() -> void:
	_fresh()
	_over()
	var cid := str(_mine("FWD")["cid"])
	var coaches := GameState.coaches.duplicate(true)
	var arcs: Dictionary = GameState.coach_arcs.duplicate(true)
	var year := _year()
	for how in ["let_go", "unpaid", "walked", "backed", "left", "you_went", "you_sacked", "took_job", "worked"]:
		for said in ["", "stood", "credit"]:
			GameState.coaches = coaches.duplicate(true)
			GameState.coach_arcs = arcs.duplicate(true)
			GameState.season_year = year
			var c: Dictionary = GameState.coaches[cid]
			OldAssistants.gone(GameState, cid, how)
			_senior(c, "GWS")
			if said != "":
				c["you_met"] = {"n": 1, "said": said, "year": year}
			var card := _play("GWS")
			_check(not card.is_empty(), "%s: the card comes" % how)
			if card.is_empty():
				continue
			if said == "":
				print("  [", how, "] ", card["text"])
			var all := "%s %s" % [card["title"], card["text"]]
			for o in card["options"]:
				all += " %s %s %s" % [o["label"], o["detail"], o["result"]]
				_check(str(o["detail"]).contains(" up ") and str(o["detail"]).contains(" down "), "%s: %s has a gain and a cost (%s)" % [how, o["label"], o["detail"]])
			_check((card["options"] as Array).size() == 2 and not all.contains("{") and CopyRules.check(all).is_empty(), "%s %s: two answers, filled in, no banned words (%s)" % [how, said, all])
			_check(CopyRules.check(OldAssistants.headline_line(OldAssistants.spell(GameState, c), "GWS")).is_empty(), "%s: the news line is clean" % how)
	# No answer: the season's start closes it, and nothing is held against anyone.
	ClubArcs.answered(GameState, GameState.week_events.filter(func(e): return str(e.get("coach_arc", "")) == OldAssistants.ARC)[0], -1)
	GameState.season_year += 1
	var st := ClubArcs._st(GameState)
	var rec: Dictionary = st["active"][OldAssistants.ARC]
	_check(CoachArcs.closing(CoachArcs.by_id(CoachArcs.all(), OldAssistants.ARC), rec, {}, _year()) == "quiet", "Left alone, it closes quietly")


func _test_front_page() -> void:
	var s := NewsFront.story({"year": 2030, "when": "Off-season", "kind": OldAssistants.NEWS_KIND, "text": "A. B.", "headline": "A", "standfirst": "B.", "club": "GWS"}, CLUB)
	_check(str(s["headline"]) == "A" and str(s["standfirst"]) == "B." and str(s["club"]) == "GWS" and int(s["weight"]) >= NewsFront.SECONDARY_MIN, "It is a story of its own on the front page (%s)" % [s])


func _test_profile() -> void:
	_fresh()
	_over()
	var c := _mine("FWD")
	GameState.release_staff(str(c["cid"]))
	_senior(c, "GWS")
	var host := Control.new()
	_tree.root.size = Vector2i(390, 844)
	host.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tree.root.add_child(host)
	var sheet: Control = load("res://scripts/ui/CoachSheet.gd").open(host, c)
	await _tree.process_frame
	var words: Array = sheet.find_children("*", "Label", true, false).map(func(l): return (l as Label).text)
	_check(words.has("Forwards coach at %s until you let him go in %d." % [GameDB.club_name(CLUB), _year()]), "His profile says how it ended (%s)" % [words])
	_check(words.has("His opinion of you: 40 out of 100. He holds it against you."), "...and what he thinks of you")
	sheet.queue_free()
	var other: Control = load("res://scripts/ui/CoachSheet.gd").open(host, GameState.club_staff("GEE")["FWD"])
	await _tree.process_frame
	_check(other.find_child("CoachWithYou", true, false) == null, "A coach who never worked for you has no such part")
	host.queue_free()
	await _tree.process_frame


func _test_save() -> void:
	_fresh()
	_over()
	var c := _mine("FWD")
	var cid := str(c["cid"])
	GameState.release_staff(cid)
	c["you_met"] = {"n": 1, "said": "stood", "year": _year()}
	var sp := OldAssistants.spell(GameState, c)
	_check(GameState.save_career() and GameState.load_career(), "(setup) saved and loaded")
	c = GameState.coaches[cid]
	_check(OldAssistants.opinion(GameState, c) == 40 and OldAssistants.spell(GameState, c) == sp
			and str((c.get("you_met", {}) as Dictionary).get("said", "")) == "stood", "A save keeps how it ended, his opinion and what you said (%s)" % [OldAssistants.spell(GameState, c)])
