extends SceneTree
## godot --headless --path . --script tests/run_offseason_cards_tests.gd
## The four cards of the trade period and draft night (OffseasonCards.gd, director 2026-12-31):
## a player you tried to trade, a rival's unhappy star (and yours), your staff over your first
## pick, and the veteran who rings about the kid you drafted. The players are staged: no season is
## played while there is no match engine (row 233).

const Ran := preload("res://tests/functions_ran.gd")
const Tap := preload("res://tests/tap.gd")
const SUITE_SEED := 2027
const ME := "GEE"
const THEM := "SYD"

var _gs: Node
var _db: Node
var _cards: GDScript
var _ties: GDScript
var _opinion: GDScript
var _council: GDScript
var _promises: GDScript
var _checks := 0
var _failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
		push_error(message)


func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func _run() -> void:
	await process_frame
	_gs = root.get_node("GameState")
	_db = root.get_node("GameDB")
	_cards = load("res://scripts/state/OffseasonCards.gd")
	_ties = load("res://scripts/state/ClubTies.gd")
	_opinion = load("res://scripts/sim/Opinion.gd")
	_council = load("res://scripts/sim/Council.gd")
	_promises = load("res://scripts/sim/Promises.gd")
	_gs.autosave_enabled = false
	_gs.event_sheets = true
	_gs.save_path = "user://test_offseason_cards.save"
	_gs.settings_path = "user://test_offseason_cards.cfg"
	for key in load("res://scripts/ui/FirstVisitIntro.gd").TEXT:
		_gs.set_setting("seen_%s_intro" % key, true)
	root.size = Vector2i(390, 844)
	_t("_test_shopped_dealt")
	_t("_test_shopped_answers")
	_t("_test_promise_broken")
	_t("_test_star_dealt")
	_t("_test_star_rung")
	_t("_test_rival_rings_ours")
	_t("_test_first_pick")
	_t("_test_replacement")
	_t("_test_save_and_old_save")
	await _t("_test_trade_page")
	await _t("_test_trade_rows_fit")
	await _t("_test_draft_page")
	_gs.delete_saved_career()
	_gs.reset()
	print(Ran.line("Off-season cards", self))
	quit(1 if not _failures.is_empty() else 0)


## A season at ME with its rounds over, not yet the off-season.
func _season() -> void:
	_gs.reset()
	_gs.replay_seed = SUITE_SEED
	_gs.career_seed = SUITE_SEED
	_gs.start_season(ME, _db.club_list(ME))
	_gs.ensure_contracts()
	# No round is played, so nobody can meet what he wanted from it: nobody sours on it here.
	for c in _gs.season.lists:
		for p in _gs.season.lists[c]:
			p.erase(load("res://scripts/sim/Ambitions.gd").KEY)
	_gs.season.round_index = _gs.season.fixture.size()


## Opening the off-season is most of what these tests cost: done once, saved, and loaded after.
## `stage` "" with nobody unhappy, or the club whose star has fallen out with his coach.
## `night`: on to the National Draft, at our first pick.
var _opened := {}


func _open(stage := "", night := false) -> void:
	var tag := "%s%s" % [stage, "_night" if night else ""]
	var keep: String = _gs.save_path
	_gs.save_path = "user://test_offseason_cards_open_%s.save" % tag
	if not (_opened.has(tag) and _gs.load_career()):
		if night:
			_open(stage)
			_gs.save_path = "user://test_offseason_cards_open_%s.save" % tag
			_gs.begin_intake_draft()
			if _gs.draft != null and not _gs.draft.is_user_turn():
				_gs.draft.auto_until_user_turn()
		else:
			_season()
			if stage != "":
				_check(not _stage_star(stage).is_empty(), "(setup) %s have a star with a manager" % stage)
			_gs.open_offseason()
		_check(_gs.save_career(), "(setup) the off-season is kept")
		_opened[tag] = true
	_gs.save_path = keep
	_gs.replay_seed = SUITE_SEED
	_gs.career_seed = SUITE_SEED


func _key(p: Dictionary) -> String:
	return _opinion.player_key(str(p["id"]))


func _shown(p: Dictionary) -> int:
	return _opinion.opinion(_opinion.value(_gs.relations, _key(p)))


## Which of `card`'s answers is `key`.
func _at(card: Dictionary, key: String) -> int:
	for i in (card["options"] as Array).size():
		if str(card["options"][i]["key"]) == key:
			return i
	return -1


## Every word a card shows, for reading.
func _says(card: Dictionary) -> String:
	var out := "%s | %s" % [card["title"], card["text"]]
	for o in card["options"]:
		out += "\n  [%s]" % o["label"]
		for e in o["effects"]:
			out += "\n    %s: %s | %s | %s" % [e["side"], e["words"], e["line"], e["when"]]
	print(out)
	return out


## One of `club`'s best players falls out with his coach. Staged with nobody else unhappy.
func _stage_star(club: String) -> Dictionary:
	var stars: Dictionary = _gs.franchise_players(club)
	var best := {}
	for p in _gs.season.lists[club]:
		if stars.has(str(p["id"])) and str(stars[str(p["id"])]) != "captain" and load("res://scripts/sim/TradePrice.gd").rated(p) >= 80 \
				and load("res://scripts/sim/PlayerManagers.gd").of(p) != "" and not load("res://scripts/sim/TradeRequests.gd").first_contract(p, _gs.season_year) \
				and (best.is_empty() or load("res://scripts/sim/TradePrice.gd").rated(p) > load("res://scripts/sim/TradePrice.gd").rated(best)):
			best = p
	if best.is_empty():
		return {}
	best["contract_years"] = 3
	for i in 2:
		_opinion.add_raw(_gs.relations, _key(best), "test%d" % i, -15.0, 0.0, "selection", "Left out", _gs.season_year, "Round 1", club)
	return best


func _shop() -> Dictionary:
	_open()
	var p: Dictionary = _gs.my_list.filter(func(q): return not _gs.retiring_now(q) and not _gs.trade_requests.has(str(q["id"])))[3]
	p["contract_years"] = 3
	_gs.relations.erase(_key(p))
	_gs.trade_table.append(str(p["id"]))
	_cards.trades_closed(_gs)
	return p


func _test_shopped_dealt() -> void:
	_open()
	_cards.trades_closed(_gs)
	_check(_cards.waiting(_gs, "shopped").is_empty(), "Nobody offered around, no card")
	var p := _shop()
	var card: Dictionary = _cards.waiting(_gs, "shopped")
	_check(str(card.get("player_id", "")) == str(p["id"]), "The player we offered and still have has found out")
	if card.is_empty():
		return
	var said := _says(card)
	_check(card["options"].size() == 3, "Three answers with a list manager (%d)" % card["options"].size())
	for o in card["options"]:
		var sides: Array = o["effects"].map(func(e): return e["side"])
		_check(sides.has("gain") and sides.has("cost"), "%s has a gain and a cost" % o["label"])
	_check(not said.contains("%"+"s") and not said.contains("%"+"d"), "No holes in the words")


func _test_shopped_answers() -> void:
	var p := _shop()
	var before := _shown(p)
	var respect := int(_promises.respect(_gs)) if _promises.has_method("respect") else -1
	var out: String = _cards.answer(_gs, "shopped", _at(_cards.waiting(_gs, "shopped"), "own_up"))
	_check(_shown(p) == before - 6, "Owning up costs 6 of his opinion (%d to %d): %s" % [before, _shown(p), out])
	if respect >= 0:
		_check(int(_promises.respect(_gs)) == respect + 2, "and gives 2 Respect")
	_check(_cards.waiting(_gs, "shopped").is_empty() and _cards.answer(_gs, "shopped", 0) == "", "Answered once")
	# The blame: over many careers he finds out about 40 times in 100, and the list manager always minds.
	var found := 0
	var runs := 40
	p = _shop()
	var card: Dictionary = _cards.waiting(_gs, "shopped").duplicate(true)
	var lm: Dictionary = _cards._member(_gs, "LM")
	var words := {}
	for i in runs:
		_gs.career_seed = SUITE_SEED + i
		_gs.relations.erase(_key(p))
		_gs.relations.erase(str(lm["key"]))
		(_cards.record(_gs)["cards"] as Dictionary)["shopped"] = card.duplicate(true)
		words[_cards.answer(_gs, "shopped", _at(card, "blame"))] = true
		var lost := 50 - _shown(p)
		_check(lost == 0 or lost == 10, "He believes you, or loses 10 (%d)" % lost)
		found += 1 if lost == 10 else 0
		_check(_council.loyalty(_gs, lm) == 45, "The list manager loses 5 (%d)" % _council.loyalty(_gs, lm))
	print("found out %d of %d\n%s" % [found, runs, "\n".join(words.keys())])
	_check(found >= 6 and found <= 26, "He finds out some of the time (%d of %d)" % [found, runs])
	_gs.career_seed = SUITE_SEED


func _test_promise_broken() -> void:
	for how in ["traded", "delisted"]:
		var p := _shop()
		print(_cards.answer(_gs, "shopped", _at(_cards.waiting(_gs, "shopped"), "stay")))
		_check(_shown(p) == 55, "A promise that he is staying lifts his opinion by 5 (%d)" % _shown(p))
		_check(_promises.owes(_gs, str(p["id"]), "stays"), "and it is owed")
		_cards.left(_gs, ME, p, how)
		_check(not _promises.owes(_gs, str(p["id"]), "stays") and _shown(p) == 50, "%s, it is broken on the spot and costs 5 (%d)" % [how, _shown(p)])
	var q := _shop()
	_cards.answer(_gs, "shopped", _at(_cards.waiting(_gs, "shopped"), "stay"))
	_cards.left(_gs, ME, q, "retired")
	_check(_promises.owes(_gs, str(q["id"]), "stays"), "One who retires hasn't been let down")


func _test_star_dealt() -> void:
	_open()
	var none: Dictionary = _cards.waiting(_gs, "star")
	_check(none.is_empty(), "With nobody unhappy there is no card (%s: %s)" % [none.get("title", ""), str(_gs.relations.get(_opinion.player_key(str(none.get("star_id", ""))), {}))])
	_open(THEM)
	var card: Dictionary = _cards.waiting(_gs, "star")
	_check(str(card.get("club", "")) == THEM, "The star who fell out with his coach is on the card")
	if not card.is_empty():
		_says(card)


func _test_star_rung() -> void:
	var got := 0
	var shut := 0
	var runs := 12
	_open(THEM)
	var kept: Dictionary = _cards.waiting(_gs, "star").duplicate(true)
	_check(not kept.is_empty(), "(setup) his card is out")
	if kept.is_empty():
		return
	for i in runs:
		_gs.career_seed = SUITE_SEED + i
		_gs.trade_requests.erase(str(kept["star_id"]))
		_cards.record(_gs)["shut"] = {}
		var card: Dictionary = kept.duplicate(true)
		_cards.record(_gs)["cards"]["star"] = card
		var id := str(card["star_id"])
		var p: Dictionary = _gs._find_player(id)
		var mine: Array = [str(_gs.my_list.filter(func(q): return not _gs.retiring_now(q) and not _gs.trade_requests.has(str(q["id"])))[0]["id"])]
		var before: Dictionary = _gs.evaluate_trade(THEM, mine, [id])
		var out: String = _cards.answer(_gs, "star", _at(card, "ring"))
		if _gs.trade_requests.has(id):
			got += 1
			_check(_gs.trade_requests[id]["to"] == [ME], "He asks to come to us and nobody else")
			var after: Dictionary = _gs.evaluate_trade(THEM, mine, [id])
			_check(float(after["out"]) < float(before["out"]) * 0.75, "He costs a lot less (%.0f, then %.0f)" % [float(before["out"]), float(after["out"])])
			_check(not _cards.shut(_gs, THEM), "and his club still deals with us")
			_check(_ties.band(_gs, THEM, _ties.YOU) == "", "and thinks no less of us")
			if got == 1:
				print(out, "\n", _cards.wants_line(_gs, p))
		else:
			shut += 1
			_check(_cards.shut(_gs, THEM), "Found out, his club is shut to us")
			_check(_ties.band(_gs, THEM, _ties.YOU) == "sour" and str(_ties.reasons(_gs, THEM)[0]).contains(" manager in "), "and likes us less (%s)" % str(_ties.reasons(_gs, THEM)))
			_gs.club_ties = {}
			_check(str(_gs.evaluate_trade(THEM, mine, [id])["code"]).begins_with("trade_shut"), "and turns every deal down (%s)" % str(_gs.evaluate_trade(THEM, mine, [id])))
			_check(str(_gs.evaluate_trade("CAR", mine, [str(_gs.season.lists["CAR"][0]["id"])]).get("code", "")) != "trade_shut", "Other clubs still deal")
			_gs.season_year += 1
			_check(not _cards.shut(_gs, THEM), "By the next off-season they deal again")
			_gs.season_year -= 1
			if shut == 1:
				print(out, "\n", _cards.refusal(_gs, THEM))
	print("asked %d, shut %d of %d" % [got, shut, runs])
	_check(got > 0 and shut > 0 and got + shut == runs, "It goes both ways (%d asked, %d shut)" % [got, shut])


func _test_rival_rings_ours() -> void:
	var asked := 0
	var not_asked := 0
	_open(ME)
	var stars: Array = _cards.unhappy_stars(_gs, ME)
	if stars.is_empty():
		stars = [_gs._find_player(str((_cards.record(_gs)["theirs"] as Dictionary).get("id", "")))]
	var p: Dictionary = stars[0]
	_check(not p.is_empty(), "(setup) we have an unhappy star")
	for i in 12:
		_gs.career_seed = SUITE_SEED + i
		_gs.trade_requests.erase(str(p["id"]))
		_cards.record(_gs)["theirs"] = {}
		_cards._rival_rings(_gs)
		var t: Dictionary = _cards.record(_gs)["theirs"]
		if t.is_empty():
			continue
		var line: String = _cards.their_line(_gs)
		if bool(t["asked"]):
			asked += 1
			_check(_gs.trade_requests.has(str(p["id"])) and _gs.trade_requests[str(p["id"])]["to"] == [str(t["club"])], "He asks to go to the club that rang")
			_check(_gs.can_ask_to_stay(str(p["id"])), "We get our one try to keep him")
		else:
			not_asked += 1
			_check(not _gs.trade_requests.has(str(p["id"])), "He hasn't asked to go")
		if asked + not_asked <= 3:
			print(line)
	print("rival rang: asked %d, not %d" % [asked, not_asked])
	_check(asked > 0 and not_asked > 0, "Rivals ring our stars, at the odds we have (%d asked, %d not)" % [asked, not_asked])
	_gs.trade_requests.erase(str(p["id"]))
	_cards.record(_gs)["theirs"] = {}
	_gs.untouchable[str(p["id"])] = true
	_cards._rival_rings(_gs)
	_check((_cards.record(_gs)["theirs"] as Dictionary).is_empty(), "Nobody rings a player we marked untouchable")


## Makes our staff argue: a line of ours short of players, and a kid for it close to the best.
func _stage_argument() -> Dictionary:
	_open("", true)
	var draft = _gs.draft
	if draft == null or not draft.is_user_turn():
		return {}
	for job in ["MID", "DEF", "FWD"]:
		for p in _gs.my_list:
			p["_role"] = p["role"]
		var other := "DEF" if job != "DEF" else "MID"
		for p in _gs.my_list:
			if str(p["role"]) == job:
				p["role"] = other
		_cards.first_pick_due(_gs)
		var card: Dictionary = _cards.waiting(_gs, "first_pick")
		for p in _gs.my_list:
			p["role"] = p["_role"]
			p.erase("_role")
		if not card.is_empty():
			return card
		(_cards.record(_gs)["cards"] as Dictionary).erase("first_pick")
	return {}


func _test_first_pick() -> void:
	for key in ["lm", "coach", "own"]:
		var card := _stage_argument()
		_check(not card.is_empty(), "With a line short our staff argue")
		if card.is_empty():
			return
		if key == "lm":
			_says(card)
		var lm: Dictionary = _cards._member(_gs, "LM")
		var coach: Dictionary = _cards._member(_gs, str(card["coach_job"]))
		var was := [_council.loyalty(_gs, lm), _council.loyalty(_gs, coach)]
		_check(_cards.answer(_gs, "first_pick", _at(card, key)) == key and not _cards.waiting(_gs, "first_pick").is_empty(), "Said, it waits for the pick itself")
		var id: String = _cards.first_pick_kid(_gs, key)
		var kid := {}
		for p in _gs.draft.pool:
			if str(p["id"]) == id or (id == "" and kid.is_empty() and not str(p["id"]) in [str(card["lm"]), str(card["coach"])]
					and not _gs.draft.picked.has(str(p["id"])) and _gs.draft.can_pick_player(p)):
				kid = p
				if id != "":
					break
		_check(not kid.is_empty() and _gs.draft.pick(kid), "(setup) the pick is made")
		_cards.settle_first_pick(_gs)
		var now := [_council.loyalty(_gs, lm), _council.loyalty(_gs, coach)]
		print("%s: list manager %d to %d, coach %d to %d" % [key, was[0], now[0], was[1], now[1]])
		_check((now[0] > was[0]) == (key == "lm") and (now[1] > was[1]) == (key == "coach"), "Whoever is backed is pleased (%s)" % key)
		_check((now[0] < was[0]) == (key != "lm") and (now[1] < was[1]) == (key != "coach"), "and whoever isn't, isn't (%s)" % key)
		_check(_cards.waiting(_gs, "first_pick").is_empty(), "Settled once")


## Our first pick is a kid who plays as one of our veterans does.
func _stage_call() -> Dictionary:
	_open("", true)
	var draft = _gs.draft
	if draft == null or not draft.is_user_turn():
		return {}
	var words: GDScript = load("res://scripts/ui/DraftNight.gd")
	var side: Array = load("res://scripts/sim/Ratings.gd").select_22(_gs.my_list)["ground"].filter(func(q): return not _gs.retiring_now(q))
	var plays := side.map(func(q): return words.position_words(q))
	var kid := {}
	for p in draft.pool:
		if not draft.picked.has(str(p["id"])) and draft.can_pick_player(p) and draft.tie_of(str(p["id"])) == "" and plays.has(words.position_words(p)):
			kid = p
			break
	if kid.is_empty() or not draft.pick(kid):
		return {}
	var got: Dictionary = {}
	for e in draft.pick_history:
		if str(e["club"]) == ME and str(e["player_id"]) == str(kid["id"]):
			got = e
	got["pick"] = mini(int(got["pick"]), 20)
	for q in side:
		var p: Dictionary = _gs._find_player(str(q["id"]))
		if words.position_words(p) == words.position_words(kid):
			p["age"] = 31.5
			break
	_cards.draft_done(_gs)
	return _cards.waiting(_gs, "replacement")


func _test_replacement() -> void:
	for key in ["teach", "fight"]:
		var card := _stage_call()
		_check(not card.is_empty(), "The veteran rings")
		if card.is_empty():
			return
		if key == "teach":
			_says(card)
		var p: Dictionary = _gs.list_player(str(card["player_id"]))
		var kid: Dictionary = _gs.draft._pool_player(str(card["kid_id"]))
		_gs.relations.erase(_key(p))
		var xp := int(kid.get("xp", 0))
		var bonds: GDScript = load("res://scripts/sim/Bonds.gd")
		print(_cards.answer(_gs, "replacement", _at(card, key)))
		var kind: String = bonds.kind(_gs.bonds, str(p["id"]), str(kid["id"]))
		if key == "teach":
			_check(int(kid["xp"]) == xp + 26 and kind in ["mentor", "protege"], "The kid learns from him (%s, %d)" % [kind, int(kid["xp"]) - xp])
			_check(_promises.owes(_gs, str(p["id"]), "stays"), "and he is owed next season")
		else:
			_check(_shown(p) == 45 and kind == "rival", "He is hurt, and they are rivals (%s, %d)" % [kind, _shown(p)])
		_check(_cards.waiting(_gs, "replacement").is_empty(), "One call a draft")


func _test_save_and_old_save() -> void:
	var p := _shop()
	_check(_gs.save_career() and _gs.load_career(), "Saved and loaded")
	_check(str(_cards.waiting(_gs, "shopped").get("player_id", "")) == str(p["id"]), "The card comes back as it was")
	_cards.answer(_gs, "shopped", 0)
	_check(_cards.waiting(_gs, "shopped").is_empty(), "and can be answered")
	var state: Dictionary = _gs._save_state()
	state.erase("offseason_cards")
	var problem: String = load("res://scripts/state/CareerSave.gd").field_problem(state)
	_check(problem == "", "A save from before the cards reads (%s)" % problem)
	_gs._restore_career(state)
	_check(_gs.offseason_cards == {} and _cards.waiting(_gs, "star").is_empty() and not _cards.shut(_gs, THEM), "with none in it")


func _frames(n := 6) -> void:
	for i in n:
		await process_frame


## On the smallest phone both ratings end before the Profile key on every player's row, and a row that
## says something happened says all of it.
func _test_trade_rows_fit() -> void:
	_open(THEM)
	root.size = Vector2i(360, 740)
	_cards.waiting(_gs, "star")["seen"] = true
	_cards.waiting(_gs, "star")["title"] = "Nasiah Wanganeen-Milera is unhappy at Greater Western Sydney"
	var off: Node = load("res://scenes/OffseasonScene.tscn").instantiate()
	root.add_child(off)
	off.set("_tab", "trade")
	off.call("_build")
	await _frames()
	var title: Label = off.find_child("TradeStar", true, false).find_child("Title", true, false)
	_check(title.get_line_count() > 1 and title.get_visible_line_count() == title.get_line_count(), "The star's row says all of its title")
	var seen := 0
	for key in off.find_children("Profile_*", "Button", true, false):
		var pot: Control = key.get_parent().find_child("RowPot", true, false)
		if pot == null:
			continue
		seen += 1
		# The word stands in the middle of its key.
		var word: float = key.get_theme_font("font").get_string_size(key.text, HORIZONTAL_ALIGNMENT_LEFT, -1, key.get_theme_font_size("font_size")).x
		_check(pot.get_global_rect().end.x < key.get_global_rect().get_center().x - word / 2.0, "%s: his potential ends before the word" % key.name)
		_check(key.size.x >= 44.0 and key.size.y >= 44.0, "%s is a thumb's target" % key.name)
	_check(seen > 10, "The club's players are there: %d" % seen)
	off.queue_free()
	await _frames()
	root.size = Vector2i(390, 844)


func _test_trade_page() -> void:
	_open(THEM)
	for size in [Vector2i(390, 844), Vector2i(1280, 800)]:
		root.size = size
		var card: Dictionary = _cards.waiting(_gs, "star")
		card.erase("seen")
		var off: Node = load("res://scenes/OffseasonScene.tscn").instantiate()
		root.add_child(off)
		off.set("_tab", "trade")
		off.call("_build")
		await _frames()
		var later: Button = off.find_child("OffseasonCardLater", true, false)
		_check(later != null, "%s: his card opens with the Trade tab" % size)
		if later != null:
			_check(await Tap.tap(later) == "", "%s: it can be left for later" % size)
			await _frames()
			_check(off.find_child("OffseasonCard", true, false) == null, "%s: and closes" % size)
		var row: Button = off.find_child("TradeStar", true, false)
		_check(row != null, "%s: a row on the page opens it again" % size)
		if row != null:
			_check(await Tap.tap(row) == "", "%s: the row takes a tap" % size)
			await _frames()
			_check(off.find_child("OffseasonCard", true, false) != null, "%s: the card is back" % size)
			if size.x > 1000:
				var ring: Button = off.find_child("Event_0", true, false)
				_check(ring != null and await Tap.tap(ring) == "", "An answer takes a tap")
				await _frames()
				var done: Button = off.find_child("OffseasonCardDone", true, false)
				_check(done != null, "It says how it went, then Done")
				if done != null:
					await Tap.tap(done)
					await _frames()
				_check(off.find_child("TradeStar", true, false) == null and _cards.waiting(_gs, "star").is_empty(), "Answered, the row is gone")
		off.queue_free()
		await _frames()
	root.size = Vector2i(390, 844)


func _test_draft_page() -> void:
	_open()
	var p: Dictionary = _gs.my_list.filter(func(q): return not _gs.retiring_now(q) and not _gs.trade_requests.has(str(q["id"])))[3]
	p["contract_years"] = 3
	_gs.trade_table.append(str(p["id"]))
	_gs.begin_intake_draft()
	_gs.draft_meeting_year = _gs.season_year
	_check(not _cards.waiting(_gs, "shopped").is_empty() or not _gs.my_list.has(p), "Trades closing deals the card")
	var page: Node = load("res://scenes/DraftScene.tscn").instantiate()
	root.add_child(page)
	await _frames(10)
	var sheet: Node = page.find_child("OffseasonCard", true, false)
	_check(sheet != null, "The draft page opens on it")
	if sheet != null:
		_check(await Tap.tap(sheet.find_child("Event_0", true, false)) == "", "An answer takes a tap")
		await _frames()
		var done: Button = page.find_child("OffseasonCardDone", true, false)
		_check(done != null, "It says how it went")
		if done != null:
			await Tap.tap(done)
		await _frames(10)
		_check(_cards.waiting(_gs, "shopped").is_empty(), "and is answered")
	page.queue_free()
	await _frames()
