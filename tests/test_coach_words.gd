extends RefCounted
## A coach the game calls "she" (Coaches.SHE) is "she" and "her" in every line about a coach: the coach's
## page, offers, the market's news, the cards, the match-week report and a career carried on as that coach.
## Each scene is set twice with the same coach, once under another id that reads as "he": the two sets of
## lines must match word for word but for those words, so nobody else's lines have moved.
## Run by tests/run_coach_words_tests.gd (suite "coach_words"). PRINT=1 prints each changed line, old over new.

const Ran := preload("res://tests/functions_ran.gd")
const SEED := 4403
const CLUB := "COL"
const HER := "C_chloe_mcmillan"
## The same coach under an id nobody calls "she".
const HIM := "C_stand_in"

var failures: Array[String] = []
var checks := 0
var _tree: SceneTree
var _start := {}
var _men: RegEx


func run(tree: SceneTree) -> void:
	_tree = tree
	_men = RegEx.create_from_string("(?i)\\b(he|him|his|himself)\\b")
	GameState.replay_seed = SEED
	GameState.reset()
	GameState.career_seed = SEED
	GameState.start_season(CLUB, GameDB.club_list(CLUB))
	_start = {"season_year": GameState.season_year, "coaches": GameState.coaches.duplicate(true),
			"relations": GameState.relations.duplicate(true), "board": GameState.board.duplicate(true)}
	_t("_test_words")
	_t("_test_page")
	_t("_test_offers")
	_t("_test_market")
	_t("_test_rival_offer")
	_t("_test_report")
	_t("_test_cards")
	_t("_test_moves")
	_t("_test_books")
	_t("_test_hall")
	_t("_test_carry_on")
	GameState.delete_saved_career()
	GameState.replay_seed = 0
	print(Ran.line("Coach words", self))


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)


func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func _year() -> int:
	return int(GameState.season_year)


## The career as it started, with the coach under `cid`, in our `job`.
func _cast(cid: String, job := "DEV") -> Dictionary:
	for k in _start:
		var v: Variant = _start[k]
		GameState.set(k, v.duplicate(true) if v is Dictionary else v)
	GameState.my_club = CLUB
	GameState.coach_name = "Sam Doyle"
	GameState.news = []
	GameState.staff_vacancies = []
	GameState.coach_approaches = []
	GameState.coach_arcs = {}
	GameState.season.round_index = 0
	GameState.season.finals = {}
	var st := ClubArcs._st(GameState)
	st["coach"]["clubs"] = [{"code": CLUB, "name": GameDB.club_name(CLUB), "from": _year() - 3, "to": 0, "why": "first job"}]
	st["coach"]["start"] = _year() - 3
	var c: Dictionary = GameState.coaches[HER]
	GameState.coaches.erase(HER)
	c["cid"] = cid
	GameState.coaches[cid] = c
	if job != "DEV":
		CoachMarket._leave_job(GameState.club_staff(CLUB)[job], _year())
		c["job"] = job
	c["stints"] = [[CLUB, job, _year() - 3, 0]]
	CoachMarket.ensure_fields(c, _year())
	return c


## `scene` is a Callable(cid) -> the lines it shows. The lines under each id must be the same but for the words.
func _both(what: String, scene: Callable) -> void:
	var old: Array = scene.call(HIM)
	var new: Array = scene.call(HER)
	_check(old.size() == new.size() and not old.is_empty(), "%s: the same lines for both (%d and %d)" % [what, old.size(), new.size()])
	var moved := 0
	for i in mini(old.size(), new.size()):
		var was := str(old[i])
		var now := str(new[i])
		_check(_men.search(now) == null, "%s: nobody is called \"he\" in \"%s\"" % [what, now])
		if was == now:
			continue
		moved += 1
		# "gave him his due" has her name in it, so it never reads "gave her her due".
		_check(now == Coaches.said(was, {"cid": HER}).replace("her her ", "McMillan her "), "%s: only those words change (\"%s\" and \"%s\")" % [what, was, now])
		if OS.get_environment("PRINT") != "":
			print("LINE|%s|%s|%s" % [what, was, now])
	_check(moved > 0, "%s: a line that used to say \"he\" is among them" % what)


## Every label and button under `n`, top to bottom.
func _said_on(n: Node) -> Array:
	var out := []
	for l in n.find_children("*", "", true, false):
		if (l is Label or l is Button) and str(l.text).strip_edges() != "":
			out.append(str(l.text))
	n.free()
	return out


## The lines among `lines` that talk of a coach as he or she, so a page shared with others is read for its own words only.
func _about(lines: Array) -> Array:
	return lines.filter(func(t): return _men.search(str(t)) != null or RegEx.create_from_string("(?i)\\b(she|her|herself)\\b").search(str(t)) != null)


func _test_words() -> void:
	var her := {"cid": HER}
	_check(Coaches.said("He thinks his side let him down, and he's right. This is the other Himself.", her)
			== "She thinks her side let her down, and she's right. This is the other Herself.", "Each word, with its capital (%s)" % Coaches.said(
			"He thinks his side let him down, and he's right. This is the other Himself.", her))
	_check(Coaches.said("The chief has a history with this team, then.", her) == "The chief has a history with this team, then.", "Never inside another word")
	_check(Coaches.said("He knows his side.", {"cid": "C_ben_rutten"}) == "He knows his side." and Coaches.said("He knows his side.", {}) == "He knows his side.",
			"Everyone else as before")


## The coach's page: at another club, one of ours with every mark and promise, and once ours however it ended.
func _test_page() -> void:
	var host := Control.new()
	host.size = Vector2(390, 844)
	_tree.root.add_child(host)
	var open := func(c): return _said_on(CoachSheet.open(host, c))
	_both("coach page, one of ours", func(cid):
		var c := _cast(cid)
		for k in ["bench_backed", "bench_crossed", "bench_left", "called_out", "won_back"]:
			Opinion.add(GameState.relations, Council.KEY_PREFIX + cid, k, _year(), "Round 1", CLUB)
		c["broken"] = {CLUB: 1}
		return open.call(c))
	for how in ["let_go", "unpaid", "walked", "backed", "left"]:
		_both("coach page, once ours (%s)" % how, func(cid):
			var c := _cast(cid)
			OldAssistants.gone(GameState, cid, how)
			c["stints"] = [[CLUB, "DEV", _year() - 3, _year()], ["GEE", "DEV", _year() + 1, 0]]
			c["club"] = "GEE"
			return open.call(c))
	_both("coach page, has your old job", func(cid):
		var c := _cast(cid)
		OldAssistants.you_leave(GameState, CLUB)
		ClubArcs._st(GameState)["coach"]["clubs"][0]["to"] = _year()
		CoachMarket._appoint(c, CLUB, "SC", _year(), SEED)
		GameState.my_club = "GEE"
		return open.call(c))
	host.free()
	_both("Football department wages", func(cid):
		var c := _cast(cid)
		for other in GameState.club_staff(CLUB).values():
			other["contract_to"] = _year() + 3
		c["contract_to"] = _year()
		GameState.season.round_index = GameState.season.fixture.size()
		GameState.season.finals = {"done": true}
		var v := VBoxContainer.new()
		DepartmentMoney.coaches(v)
		return _about(_said_on(v)))
	_both("the inner circle", func(cid):
		_cast(cid)
		Opinion.add(GameState.relations, Council.KEY_PREFIX + cid, "bench_crossed", _year(), "Round 1", CLUB)
		var scene: Control = load("res://scripts/ui/InnerCircleScene.gd").new()
		var m: Dictionary = Council.members(GameState, CLUB).filter(func(x): return str(x["id"]) == cid)[0]
		var out := _said_on(scene._member(m))
		scene.free()
		return out)


## Going after a coach: what is asked, how an offer is weighed, and what a hire costs.
func _test_offers() -> void:
	_both("what a coach asks", func(cid):
		_cast(cid)
		return _said_on(CoachOffer.ask(cid, "FWD")))
	_both("offers to a rival's coach", func(cid):
		_cast(cid)["club"] = "GEE"
		return _said_on(CoachOffer.offers(cid, "FWD", func(_over): pass)))
	_both("what a hire would do", func(cid):
		var out := []
		for v in [{"rep": 99}, {"born": _year() - 64}, {}]:
			var c := _cast(cid)
			c["rep"] = 20
			c["born"] = _year() - 40
			c.merge(v, true)
			for side in CoachEffects.hire_lines(c, "DEV", _year()).values():
				out.append_array(side)
		return out)
	_both("the coach board", func(cid):
		var c := _cast(cid)
		c["shuns"] = CLUB
		var out := [CoachBoard.come_line(c, CLUB, _year()), CoachBoard.stayed_line(c, "GEE", "promise", {"flag": true}), CoachBoard.stayed_line(c, "GEE", "stay", {})]
		for job in ["DEV", "SA"]:
			for open in [[], ["DEV"]]:
				c["job"] = job
				out.append(CoachBoard.room_answer(c, open, _year())["line"])
		return out)


func _test_market() -> void:
	_both("end of a contract", func(cid):
		var out := []
		for v in [{"born": _year() - 64}, {"rep": 99}, {"rep": 10}]:
			var c := _cast(cid)
			c["born"] = _year() - 40
			c.merge(v, true)
			out.append(CoachMarket.assistant_stance(c, _year())["text"])
		return out)
	# A broken promise names the coach again and never says "he".
	var let_down := _cast(HER)
	let_down["promise"] = {"club": CLUB, "job": "SA", "by": _year() + 2}
	_check(_men.search(CoachMarket._broken_line(let_down)) == null, "A promise you broke: nobody is called \"he\"")
	_both("a contract you can't pay", func(cid):
		var c := _cast(cid)
		c["contract_to"] = _year()
		c["skills"] = {"teach": 99, "tactics": 99, "manage": 99}
		c["rep"] = 9999
		GameState.season.round_index = GameState.season.fixture.size()
		GameState.season.finals = {"done": true}
		for other in GameState.club_staff(CLUB).values():
			other["wage"] = 90000000 if str(other["cid"]) != cid else 1
			other["contract_to"] = _year() + (0 if str(other["cid"]) == cid else 3)
		GameState._settle_staff_contracts()
		return GameState.news.map(func(n): return n["text"]))
	_both("filled from within", func(cid):
		_cast(cid)["promise"] = {"club": CLUB, "job": "FWD", "by": _year() + 2}
		CoachMarket._leave_job(_mine("FWD"), _year())
		GameState.auto_fill_staff("FWD")
		return GameState.staff_vacancies.map(func(v): return v["reason"]))


## Another club wants one of ours: the facts, each answer and what follows it.
func _test_rival_offer() -> void:
	_both("another club wants our coach", func(cid):
		var out := []
		for job in ["DEV", "SA"]:
			for choice in ["promise", "promote", "stay", "go"]:
				var c := _cast(cid, job)
				if job == "DEV" and GameState.club_staff(CLUB).has("SA"):
					CoachMarket._leave_job(GameState.club_staff(CLUB)["SA"], _year())
				c["rep"] = 10
				GameState.coach_approaches = [{"cid": cid, "from_job": job, "club": "GEE", "job": "SA" if job == "DEV" else "SC",
						"choice": "", "kept": false, "text": "", "over": 0.1}]
				var hub: Control = load("res://scripts/ui/HubScene.gd").new()
				for part in hub._offer_facts(0) + hub._offer_answers(0, func(): pass):
					out.append_array(_said_on(_held(part)))
				hub.free()
				out.append_array([GameState.approach_promise_block(0), GameState.approach_promote_block(0)])
				out.append(GameState.answer_approach(0, choice))
				out.append_array([GameState.approach_promise_block(0), GameState.approach_promote_block(0)])
		return out)


## `part` in a box of its own, so a line that is itself a label is read too.
func _held(part: Control) -> Control:
	var box := VBoxContainer.new()
	box.add_child(part)
	return box


func _test_report() -> void:
	_both("match-week report", func(cid):
		var c := _cast(cid)
		var out := [RivalRead.counter_line(c)]
		for style in MatchSim.COACH_STYLES:
			out.append(RivalRead.coach_line(GameDB.player_display_name(c), str(style), c))
		return out)
	_check(RivalRead.coach_line("", "balanced").contains("he shuts up shop"), "A side with no coach on record reads as before")


## The cards about your senior assistant and about one who used to work for you: every line of both.
func _test_cards() -> void:
	for arc in [["assistant", {"assistant": "Chloe McMillan", "assistant_to": "Geelong"}, "assistant_id"],
			[OldAssistants.ARC, {}, "old_id"]]:
		var def: Dictionary = CoachArcs.all().filter(func(d): return str(d["id"]) == arc[0])[0]
		_both("story card, %s" % def["name"], func(cid):
			var c := _cast(cid)
			var out := []
			for how in ["let_go", "backed"]:
				OldAssistants.gone(GameState, cid, how)
				c["stints"] = [[CLUB, "DEV", _year() - 3, _year()], ["GEE", "SC", _year() + 1, 0]]
				c["club"] = "GEE"
				var mem: Dictionary = arc[1].merged(OldAssistants.facts(c, OldAssistants.spell(GameState, c)))
				mem[arc[2]] = cid
				var facts := ClubArcs._facts(GameState, ClubArcs._st(GameState), {"mem": mem}, {"club": GameDB.club_name(CLUB), "opp": "Geelong"})
				facts["journalist"] = "Pat Writer"
				facts["chairman"] = "Jo Chair"
				for s in _strings(def):
					out.append(StoryEngine.fill(s, facts))
				c["left_you"] = []
				c["club"] = CLUB
			for s in out:
				_check(not str(s).contains("{"), "Nothing left unfilled: %s" % s)
			return out)


## Every sentence in `v`.
func _strings(v: Variant) -> Array:
	var out := []
	if v is Dictionary:
		for k in v:
			if k != "_about":
				out.append_array(_strings(v[k]))
	elif v is Array:
		for x in v:
			out.append_array(_strings(x))
	elif v is String and v.contains(" "):
		out.append(v)
	return out


## The news of who coaches where after you move, and of one of yours getting a top job.
func _test_moves() -> void:
	_both("one of yours gets a senior job", func(cid):
		var out := []
		for how in ["let_go", "unpaid", "walked", "backed", "left"]:
			var c := _cast(cid)
			OldAssistants.gone(GameState, cid, how)
			c["stints"] = [[CLUB, "DEV", _year() - 3, _year()], ["GEE", "SC", _year() + 1, 0]]
			c["club"] = "GEE"
			c["job"] = "SC"
			var there := ClubMoves._senior_coach(GameState, "GEE")
			if str(there["cid"]) != cid:
				CoachMarket._leave_job(there, _year())
			for t in OldAssistants.top_jobs(GameState, {}):
				if str(t["cid"]) == cid:
					out.append_array([t["headline"], t["line"]])
		return out)
	_both("who takes the job you left", func(cid):
		var out := []
		for from in [_year(), _year() + 1]:
			var c := _cast(cid)
			GameState.coaches.values().filter(func(x): return str(x.get("club", "")) == "HAW" and str(x["job"]) == "SC").map(func(x): CoachMarket._leave_job(x, _year()))
			c["stints"] = [["HAW", "SC", from, _year() + 1], [CLUB, "SC", _year() + 1, 0]]
			c["job"] = "SC"
			out.append(ClubMoves.successor_line(GameState, CLUB, "HAW", _year()))
		var gone := _cast(cid)
		gone["stints"] = [["HAW", "SC", _year() - 2, _year()]]
		gone["status"] = "free"
		gone["club"] = ""
		ClubMoves._senior_coach(GameState, "HAW")["stints"] = [["HAW", "SC", _year() + 1, 0]]
		out.append(ClubMoves.why_open_line(GameState, "HAW", _year()))
		return out)


## A rival coach answers a player's bitter book: what the club's players hear of it.
func _test_books() -> void:
	_both("a rival coach answers a book", func(cid):
		var c := _cast(cid, "SA")
		c["club"] = "GEE"
		c["job"] = "SC"
		(Promises.standing(GameState, false, "GEE")["log"] as Array).clear()
		PlayerBooks.answer(GameState, {"id": "x", "name": "Lachie Brandt", "coach": cid, "real": false, "clubs": [], "mates": []}, "again")
		return Promises.standing(GameState, false, "GEE")["log"].map(func(r): return str(r["why"]).replace("His coach", "The player's coach")))


## Your career carried on as that coach, and then by the coach who worked for that one.
func _test_carry_on() -> void:
	_both("choosing who to carry on as", func(cid):
		var out := []
		for how in ["", "let_go", "backed"]:
			for feels in [-40, 40]:
				var c := _cast(cid)
				if how != "":
					OldAssistants.gone(GameState, cid, how)
					c["stints"] = [[CLUB, "DEV", _year() - 3, _year()], ["GEE", "DEV", _year() + 1, 0]]
					c["club"] = "GEE"
				GameState.relations[(Council.KEY_PREFIX if how == "" else OldAssistants.KEY_PREFIX) + cid] = {"t": feels}
				# The one who sacked him is a man either way, so that half is read on its own below.
				var line := Heirs._old_line(GameState, c)
				if not line.contains("never forgiven"):
					out.append(line)
		return out)
	_both("a career carried on as that coach", func(cid):
		_cast(cid)
		var l := Heirs.line(GameState)
		l["cid"] = cid
		l["real"] = true
		GameState.coach_name = "Chloe McMillan"
		var sacked := _mine("FWD")
		OldAssistants.gone(GameState, str(sacked["cid"]), "let_go")
		sacked["stints"] = [[CLUB, "FWD", _year() - 3, _year()], ["GEE", "FWD", _year() + 1, 0]]
		sacked["club"] = "GEE"
		var me := Heirs.your_record(GameState)
		var page: Array = [LastClimb.heir_line("Chloe McMillan", me), Heirs._old_line(GameState, sacked)]
		var v := VBoxContainer.new()
		HeirPage._people(v, true, func(): pass, func(): pass, func(_a, _b): pass)
		page.append_array(_about(_said_on(v)).filter(func(t): return str(t).contains("last game")))
		for t in ["You finished 12th, and they sacked you.", "After 2051 you gave it away, on your own terms.", "Carlton gave you your first job in 2027."]:
			page.append(Heirs.about(t, "Chloe McMillan", me))
		# The next coach: a player who remembers the last one, the nemesis, and the last one's own story.
		var p: Dictionary = GameState.my_list[0]
		for why in ["You promised him a game", ""]:
			l["told"] = {}
			l["heir"] = {"rel": "assistant", "of": "Chloe McMillan", "cid": cid, "year": _year() - 1}
			l["felt"] = {str(p["id"]): {"t": -50, "why": why, "y": _year() - 2}}
			page.append(str(Heirs.first_day_card(GameState)["text"]).replace(" he says", " says the player"))
		ClubArcs._st(GameState)["nemesis"] = {"cid": "x", "name": "Tim Clarke", "over": CLUB, "year": _year() - 4, "heir": l["heir"]}
		page.append(Nemesis._spoken(GameState, "assistant").trim_suffix(" he said."))
		var host := Control.new()
		host.size = Vector2(390, 844)
		_tree.root.add_child(host)
		CoachStory._open_past(host, {"name": "Chloe McMillan", "cid": cid, "from": 2030, "to": 2040, "record": [],
				"story": [{"title": "A start", "club": CLUB, "from": 2030, "to": 2040, "text": "Chloe finished first."}]})
		page.append_array(_said_on(host))
		return page)
	# Taking over keeps who you were, for the coach after you.
	var c := _cast(HER)
	ClubArcs._st(GameState)["sack"] = {"from": CLUB, "year": _year(), "heir": "", "why": "retired"}
	Heirs._hand_over(GameState, {"id": HER, "name": "Chloe McMillan", "rel": "assistant", "age": CoachMarket.age(c, _year())})
	_check(str(Heirs.your_record(GameState)["cid"]) == HER and str(Heirs.line(GameState)["heir"]["cid"]) == "", "You are that coach now, after an invented one")
	Heirs._hand_over(GameState, {"id": "C_ben_rutten", "name": "Ben Rutten", "rel": "assistant", "age": 50})
	_check(str(Heirs.line(GameState)["heir"]["cid"]) == HER and str(Heirs.past(GameState)[0]["cid"]) == HER, "And the next coach knows who came before")


func _mine(job: String) -> Dictionary:
	return GameState.club_staff(CLUB).get(job, {})


## The Hall of Fame night: the coach you took over from asks you to speak, and a player who never forgave you
## says so in his speech.
func _test_hall() -> void:
	_both("Hall of Fame", func(cid):
		_cast(cid)
		var l := Heirs.line(GameState)
		l["n"] = 1
		l["cid"] = cid
		l["heir"] = {"rel": "assistant", "of": "Chloe McMillan", "cid": cid, "year": _year() - 1}
		ClubArcs._st(GameState)["past"] = [{"name": "Chloe McMillan", "cid": cid, "from": 2030, "to": 2040, "record": [], "story": []}]
		var boss := {"id": "was_you_0", "name": "Chloe McMillan", "coach": true, "club": CLUB, "flags": [[2031, CLUB]], "lost": 0, "spells": [[CLUB, 2030, 2040]]}
		var out := [HallOfFame.ask_line(GameState, boss)]
		for o in HallOfFame.options(GameState, boss):
			out.append_array([o["words"], o["about"], o["said"]])
		# His speech is read for the line about you: the rest of it is his.
		var sore := {"id": "sore", "name": "Corey Vance", "coach": false, "club": CLUB, "inducted": 2040, "thought": 0, "spells": [[CLUB, 2030, 2036]]}
		var said := HallOfFame.thanks(GameState, sore)
		out.append(said.get_slice("\"", 1))
		return out)
