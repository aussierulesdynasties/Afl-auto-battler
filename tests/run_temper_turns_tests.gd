extends SceneTree
## godot --headless --path . --script tests/run_temper_turns_tests.gd
## How a coach changes who a player is (TemperTurns.gd, data/relations/turns.json,
## data/stories/turns.json). No match is played: broken words, the captaincy and
## the season's close go through the game's own calls; games played, finals and
## opinions are set by hand. Seeded by design: replay_seed 2031.

const CLUB := "FRE"
const RIVAL := "GEE"

var _gs: Node
var _db: Node
var _checks := 0
var _failures: Array[String] = []
var _turns: GDScript
var _temper: GDScript
var _opinion: GDScript
var _deck: GDScript
var _engine: GDScript
var _stories: GDScript
var _promises: GDScript
var _captaincy: GDScript
var _career: GDScript


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	_gs = root.get_node("GameState")
	_db = root.get_node("GameDB")
	_gs.autosave_enabled = false
	_gs.save_path = "user://test_temper_turns.save"
	_gs.settings_path = "user://test_settings.cfg"
	_turns = load("res://scripts/sim/TemperTurns.gd")
	_temper = load("res://scripts/sim/Temperament.gd")
	_opinion = load("res://scripts/sim/Opinion.gd")
	_deck = load("res://scripts/sim/StoryDeck.gd")
	_engine = load("res://scripts/sim/StoryEngine.gd")
	_stories = load("res://scripts/state/ClubStories.gd")
	_promises = load("res://scripts/sim/Promises.gd")
	_captaincy = load("res://scripts/sim/Captaincy.gd")
	_career = load("res://scripts/sim/Career.gd")
	_gs.replay_seed = 2031
	_gs.reset()
	_gs.start_season(CLUB, _db.club_list(CLUB))
	_gs.tutorials = false
	_t("_test_rules_file")
	_t("_test_cards")
	_t("_test_swap")
	_t("_test_odds")
	_t("_test_broken_word")
	_t("_test_word_twice")
	_t("_test_captaincy")
	_t("_test_final")
	_t("_test_soured_twice")
	_t("_test_comes_good")
	_t("_test_good_years")
	_t("_test_leaders_full")
	_t("_test_once_in_three_seasons")
	_t("_test_previews")
	_t("_test_words")
	_t("_test_real_close_and_save")
	_gs.delete_saved_career()
	_gs.replay_seed = 0
	print(Ran.line("Temper turns", self))
	for f in _failures:
		print("FAIL: ", f)
	quit(0 if _failures.is_empty() else 1)


## Seven rounds in, nobody with a turn, a promise or an opinion behind him, and every
## chance a sure thing (`sure`) or as the file has it.
func _fresh(sure := true) -> void:
	_turns.reload()
	if sure:
		_turns.cfg()["one_in"] = 1
		_turns.cfg()["young_one_in"] = 1
	_gs.season.round_index = 6
	_gs.last_label = "Round 6"
	_gs.relations = {}
	_gs.career_facts = {}
	_gs.season_tally = {}
	_gs.news = []
	_gs.week_events = []
	_gs.coach_word = {}
	for code in _gs.season.lists:
		for p in _gs.season.lists[code]:
			for k in [_turns.TRY, _turns.SOURED, _turns.LED, _turns.CARD, "ambition", "expects_game"]:
				p.erase(k)


func _man(club: String, temper: Array, at := 30) -> Dictionary:
	var p: Dictionary = _gs.club_roster(club)[at]
	p["temperament"] = temper.duplicate()
	p["age"] = 26.0
	return p


## A promised senior game that never came, through the promise ledger.
func _break_word(p: Dictionary) -> void:
	var o: Dictionary = _promises.card_made(_gs, p, {"op": "promise", "kind": "senior_game", "weeks": 2})
	o["by"] = _gs.story_week()
	_promises.check_open(_gs, null)


func _think(p: Dictionary, trust: int) -> void:
	_opinion.change(_gs.relations, _opinion.player_key(str(p["id"])), 0, "", 0, "")
	_gs.relations[_opinion.player_key(str(p["id"]))] = {"t": trust, "log": []}


func _ambition(p: Dictionary, state: String) -> void:
	p["ambition"] = {"k": "bigger_role", "y": int(_gs.season_year), "state": state, "have": 0, "need": 15, "target": 0, "c0": 1}


func _last(p: Dictionary) -> Dictionary:
	var had: Array = _turns.all(_gs.career_facts, str(p["id"]))
	return {} if had.is_empty() else had.back()


func _test_rules_file() -> void:
	_fresh(false)
	var bad: Array = _turns.check_file(_turns.cfg())
	_check(bad.is_empty(), "the rules are sound: %s" % [bad])
	_check(int(_turns.cfg()["young_one_in"]) == 3 and int(_turns.cfg()["one_in"]) == 6, "1 in 3 young, 1 in 6 older, as okayed")
	var want := {"clubman": "mercenary", "professional": "mercenary", "quiet_achiever": "fiery", "leader": "fiery",
			"competitor": "mercurial", "mercenary": "clubman", "fiery": "leader", "mercurial": "professional"}
	for from in _temper.keys():
		_check(str(_turns.rule(from)["to"]) == str(want[from]), "%s turns %s" % [from, want[from]])
	# A reworded broken promise fails here and never quietly stops a turn.
	var text := FileAccess.get_file_as_string("res://scripts/state/GameState.gd") + FileAccess.get_file_as_string("res://scripts/sim/Promises.gd")
	for open in _turns.WORD_OPENS:
		_check(text.contains("\"" + str(open)), "the game still writes the reason '%s'" % open)


func _test_cards() -> void:
	_fresh()
	var bad: Array = _deck.validate(_deck.all())
	_check(bad.is_empty(), "the deck is fit to play: %s" % [bad])
	for from in _temper.keys():
		var t: Dictionary = _deck.by_id(_deck.all(), _turns.CARD_PREFIX + from)
		_check(not t.is_empty() and bool(t.get("scripted", false)), "%s has its card, and the week never draws it" % from)
		var p := _man(CLUB, [from])
		p[_turns.CARD] = from
		_gs.career_facts = {}
		_turns._turn(_gs, p, CLUB, from, "You left {name} out of a final when he was fit to play.", "Round 6")
		var got: Array = _turns.take_card(_gs)
		_check(got.size() == 3 and str(got[1]) == str(t["id"]), "%s: his card is next" % from)
		var card: Dictionary = _stories.card_for(_gs, str(got[1]), got[0], got[2])
		var said := str(card["title"]) + " " + str(card["text"])
		_check(not said.contains("{") and not said.contains("temperament") and said.begins_with(_db.player_display_name(p)), "%s: %s" % [from, said])
		for c in card["options"]:
			_check(CopyRules.check((said + " " + str(c["label"])).replace("_", " ")).is_empty(), "%s keeps the copy rules" % from)
			var lines := "\n".join(_engine.stakes_lines(c["effects"], card["facts"]))
			_check(lines.contains(_engine.GAIN_MARK) and lines.contains(_engine.COST_MARK), "%s/%s states a gain and a cost (%s)" % [from, c["key"], lines])
		for i in (card["options"] as Array).size():
			_stories.apply_choice(_gs, card, i)
		_check(_turns.take_card(_gs).is_empty(), "%s: told once" % from)


func _test_swap() -> void:
	_check(_turns.turned(["clubman", "leader"], "clubman", "mercenary") == ["mercenary", "leader"], "the other one stays")
	_check(_turns.turned(["leader", "quiet_achiever"], "leader", "fiery") == ["fiery"], "one that clashes goes with it")
	_check(_turns.turned(["competitor", "professional"], "competitor", "mercurial") == ["mercurial"], "both ways round")
	for a in _temper.keys():
		for b in [""] + _temper.keys():
			if a == b or _temper.clashes(a).has(b):
				continue
			var got: Array = _turns.turned([a] if b == "" else [a, b], a, str(_turns.rule(a)["to"]))
			_check(got.size() in [1, 2] and got.has(str(_turns.rule(a)["to"])) and not got.has(a) \
					and (got.size() == 1 or not _temper.clashes(str(got[0])).has(str(got[1]))), "%s and %s end as %s" % [a, b, got])


func _test_odds() -> void:
	_fresh(false)
	for row in [[19.0, 3], [22.9, 3], [23.0, 6], [33.0, 6]]:
		var n := 0
		for i in 6000:
			if _turns.hits({"id": "x%d" % i, "age": row[0]}, 2027, "word", "1", 77):
				n += 1
		_check(absf(n / 6000.0 - 1.0 / float(row[1])) < 0.02, "age %s: 1 in %d (%d of 6000)" % [row[0], row[1], n])
	var p := {"id": "x", "age": 20.0}
	_check(_turns.hits(p, 2027, "captaincy", "", 5) == _turns.hits(p, 2027, "captaincy", "", 5), "asked again, the same answer")


func _test_broken_word() -> void:
	_fresh()
	var p := _man(CLUB, ["clubman", "competitor"])
	var other := _man(CLUB, ["quiet_achiever"], 31)
	_break_word(p)
	_break_word(other)
	_check(_temper.of(p) == ["clubman", "competitor"], "he takes the broken word as the man he was")
	_turns.week(_gs)
	_check(_temper.of(p) == ["mercenary", "competitor"], "a Clubman you broke your word to turns Mercenary (%s)" % [_temper.of(p)])
	_check(_temper.of(other) == ["quiet_achiever"], "a Quiet achiever does not turn over it")
	var t := _last(p)
	_check(_turns.why_text(t, "Sam Day") == "You promised Sam Day a senior game, and he never got to play it." and str(t["at"]) == "Round 6" and str(t["coach"]) == "you", "it is on his record (%s)" % [t])
	_check(_gs.news.any(func(n): return str(n["text"]).ends_with("He now cares more about his next contract than about the club.")), "and in the news")
	var cards: Array = _stories.pick(_gs)
	_check(not cards.is_empty() and str(cards[0]["tid"]) == "turn_clubman" and str(cards[0]["player_id"]) == str(p["id"]), "his card is the week's first")
	_check(not _stories.pick(_gs).any(func(c): return str(c["tid"]) == "turn_clubman"), "and comes once")
	# Kept words change nobody.
	_fresh()
	p = _man(CLUB, ["clubman"])
	_promises.settle(_gs, p, "senior_game", "kept")
	_promises.settle(_gs, p, "senior_game", "lapsed")
	_turns.week(_gs)
	_check(_temper.of(p) == ["clubman"], "a word kept, or one that lapsed, changes nobody")


func _test_word_twice() -> void:
	_fresh()
	var p := _man(CLUB, ["professional"])
	_break_word(p)
	_turns.week(_gs)
	_check(_temper.of(p) == ["professional"], "a Professional gives you one")
	_break_word(p)
	_turns.week(_gs)
	_check(_temper.of(p) == ["mercenary"], "and turns Mercenary on the second")


func _test_captaincy() -> void:
	_fresh()
	var cap := str(_captaincy.ids(_gs.captaincy_record(CLUB), "captain")[0])
	var p: Dictionary = _gs.list_player(cap)
	p["temperament"] = ["leader", "clubman"]
	var to := ""
	for q in _gs.my_list:
		if str(q["id"]) != cap and not _captaincy.is_named(_gs.captaincy_record(CLUB), str(q["id"])):
			to = str(q["id"])
			break
	var slots := [{"id": to, "role": "captain"}, {"id": cap, "role": "vice"}]
	var pv: Dictionary = _gs.captaincy_preview(slots)
	_check((pv["lines"] as Array).any(func(l): return str(l) == "If you take the captaincy off %s, there is a 1 in 1 chance that he stays angry with you for a long time." % _db.player_display_name(p)), "the page says so first (%s)" % [pv["lines"]])
	_gs.set_captaincy(slots)
	_check(_temper.of(p) == ["fiery", "clubman"], "a Leader who loses the captaincy turns Fiery (%s)" % [_temper.of(p)])
	_check(str(_last(p)["why"]) == "You took the captaincy off {name}.", "for that reason")
	# A rival's captain, by the same rule.
	var them: Dictionary = _man(RIVAL, ["leader"])
	_turns.lost_captaincy(_gs, them, RIVAL, "Round 6")
	_check(_temper.of(them) == ["fiery"] and _turns.why_text(_last(them), "Sam Day") == "Geelong took the captaincy off Sam Day.", "a rival's too")
	_check(not them.has(_turns.CARD), "with no card for you")


func _test_final() -> void:
	for club in [CLUB, RIVAL]:
		_fresh()
		var regular := _man(club, ["quiet_achiever"])
		var never := _man(club, ["quiet_achiever"], 31)
		regular["injury_weeks"] = 0
		never["injury_weeks"] = 0
		_gs.season_tally[str(regular["id"])] = {"club": club, "games": 14}
		_gs.season_tally[str(never["id"])] = {"club": club, "games": 2}
		# The round's own call, with a final neither man played in.
		_gs.last_label = "Semi Final"
		_gs._opinion_after_round([{"home": CLUB, "away": RIVAL, "tag": "SF", "score": [80, 70], "roster": [[], []]}])
		_check(_temper.of(regular) == ["fiery"], "%s: a regular left out of a final turns Fiery (%s)" % [club, _temper.of(regular)])
		_check(_temper.of(never) == ["quiet_achiever"], "%s: a man who was never going to play does not" % club)
		_check(_turns.history(_gs.career_facts, str(regular["id"]), "Sam Day")[0].begins_with("Sam Day was a Quiet achiever until the %d finals. " % int(_gs.season_year)), "%s: %s" % [club, _turns.history(_gs.career_facts, str(regular["id"]), "Sam Day")])


func _test_soured_twice() -> void:
	for club in [CLUB, RIVAL]:
		_fresh()
		var year := int(_gs.season_year)
		var p := _man(club, ["competitor"])
		_ambition(p, "soured")
		_turns.season_end(_gs)
		_check(_temper.of(p) == ["competitor"], "%s: one season without is only a season" % club)
		_gs.season_year = year + 1
		_ambition(p, "soured")
		_turns.season_end(_gs)
		_check(_temper.of(p) == ["mercurial"], "%s: two running and he turns Mercurial" % club)
		_check(not str(_last(p)["why"]).contains("{want}") and str(_last(p)["why"]).contains(str(year + 1)), "%s: it says what he wanted and when (%s)" % [club, _last(p)["why"]])
		_gs.season_year = year
		_fresh()
		p = _man(club, ["competitor"])
		_ambition(p, "soured")
		_turns.season_end(_gs)
		_gs.season_year = year + 2
		_ambition(p, "soured")
		_turns.season_end(_gs)
		_check(_temper.of(p) == ["competitor"], "%s: two with a year between are not two running" % club)
		_gs.season_year = year


func _test_comes_good() -> void:
	for club in [CLUB, RIVAL]:
		_fresh()
		var year := int(_gs.season_year)
		var mine: bool = club == CLUB
		var rate := func(p: Dictionary, points: int) -> void:
			_gs.relations[_opinion.player_key(str(p["id"]))] = {"t": points * 2, "log": []} if mine \
					else {"t": 0, "log": [], "mods": [{"k": "x", "v": float(points), "f": 0.0, "tag": "x", "why": "x", "y": year, "w": "", "c": club}]}
		var man := _man(club, ["mercenary"])
		man["career"] = {"games": 90, "goals": 0, "through": year - 1, "unknown": [], "stints": [["XXX", year - 9, year - 5, 40, 0], [club, year - 4, year - 1, 50, 0]]}
		rate.call(man, 24)
		_turns.season_end(_gs)
		_check(_temper.of(man) == ["mercenary"], "%s: an opinion of 74 is short" % club)
		rate.call(man, 25)
		man["career"]["stints"][1][1] = year - 3
		_turns.season_end(_gs)
		_check(_temper.of(man) == ["mercenary"], "%s: four seasons are short" % club)
		man["career"]["stints"][1][1] = year - 4
		_turns.season_end(_gs)
		_check(_temper.of(man) == ["clubman"], "%s: five seasons and 75, and a Mercenary turns Clubman" % club)
		# Three seasons as a regular.
		var kid := _man(club, ["mercurial"], 31)
		rate.call(kid, 20)
		kid["career"] = {"games": 40, "goals": 0, "through": year - 1, "unknown": [], "stints": [[club, year - 2, year - 1, 40, 0]],
				"lines": [[year - 2, club, 20, PackedInt32Array(), 0, 0], [year - 1, club, 14, PackedInt32Array(), 0, 0]]}
		_gs.season_tally[str(kid["id"])] = {"club": club, "games": 18}
		_turns.season_end(_gs)
		_check(_temper.of(kid) == ["mercurial"], "%s: 14 games is not a regular's season" % club)
		kid["career"]["lines"][1][2] = 15
		_turns.season_end(_gs)
		_check(_temper.of(kid) == ["professional"], "%s: three seasons as a regular and 70, and he turns Professional" % club)
		_check(str(_last(kid)["at"]) == "Off-season", "%s: when the season closed" % club)


## Good years last (GoodYears.gd): a regular's season and a flag count for good at every
## club, once a year, and only for the coach they were earned under.
func _test_good_years() -> void:
	var good = load("res://scripts/sim/GoodYears.gd")
	for club in [CLUB, RIVAL]:
		_fresh()
		var year := int(_gs.season_year)
		var mine: bool = club == CLUB
		var p := _man(club, ["professional"])
		var fringe := _man(club, ["professional"], 31)
		var key: String = _opinion.player_key(str(p["id"]))
		var now := func(q: Dictionary) -> int: return _opinion.coach_opinion(_gs.relations, _opinion.player_key(str(q["id"])), mine)
		_gs.season_tally[str(p["id"])] = {"club": club, "games": 15}
		_gs.season_tally[str(fringe["id"])] = {"club": club, "games": 14}
		good.season_end(_gs)
		good.season_end(_gs)
		_check(now.call(p) == 53 and now.call(fringe) == 50, "%s: a season as a regular counts once, 14 games is not one (%s, %s)" % [club, now.call(p), now.call(fringe)])
		_check(_opinion.mark_text(_opinion.breakdown(_gs.relations, key)[0]) == "You picked him regularly for a season: +3. It stays.", "%s: %s" % [club, _opinion.breakdown(_gs.relations, key)])
		for i in 40:
			_opinion.fade_round(_gs.relations)
		_gs.season_year = year + 1
		good.season_end(_gs)
		_check(now.call(p) == 56, "%s: it never fades, and the next season adds to it (%d)" % [club, now.call(p)])
		_check(str(_opinion.breakdown(_gs.relations, key)[0]["why"]) == "You picked him regularly for two seasons", "%s: it says how many" % club)
		for i in 12:
			_opinion.add_raw(_gs.relations, key, "x%d" % i, 7.0, 1.0, "x", "x", year, "", club)
		_check(_opinion.mods(_gs.relations, key).any(func(m): return str(m["k"]) == "good_years"), "%s: smaller things never push it out" % club)
		_gs.relations[key]["mods"] = _gs.relations[key]["mods"].filter(func(m): return str(m["k"]) == "good_years")
		for i in 14:
			_gs.season_year = year + 2 + i
			good.season_end(_gs)
		_check(now.call(p) == 90, "%s: never worth more than 40 (%d)" % [club, now.call(p)])
		# A new coach starts without them.
		if not mine:
			for cid in _gs.coaches:
				var c: Dictionary = _gs.coaches[cid]
				if str(c.get("club", "")) == club and str(c.get("job", "")) == "SC":
					c["job"] = "gone"
					good.drop_old_coaches(_gs)
					_check(now.call(p) == 50, "a new coach starts without the old one's good years")
					c["job"] = "SC"
					break
		_gs.season_year = year
	# A flag, for the men who played in it.
	_fresh()
	var won := _man(CLUB, ["professional"])
	var out := _man(CLUB, ["professional"], 31)
	var was: Dictionary = _gs.season.finals
	_gs.season.finals = {"premier": CLUB, "weeks": [[{"tag": "GF", "home": CLUB, "away": RIVAL, "winner": 0,
			"roster": [[{"id": str(won["id"])}], []], "players": {str(won["id"]): {}}}]]}
	good.season_end(_gs)
	_gs.season.finals = was
	_check(_opinion.value(_gs.relations, _opinion.player_key(str(won["id"]))) == 16 and _opinion.value(_gs.relations, _opinion.player_key(str(out["id"]))) == 0, "a flag counts for good, for those who played in it")
	_check(str(_opinion.breakdown(_gs.relations, _opinion.player_key(str(won["id"])))[0]["why"]) == "You won a flag together", "and it says so")


func _test_leaders_full() -> void:
	for club in [CLUB, RIVAL]:
		for full in [true, false]:
			_fresh()
			var year := int(_gs.season_year)
			var id := str(_captaincy.ids(_gs.captaincy_record(club), "vice")[0])
			var p := {}
			var n := 0
			for q in _gs.club_roster(club):
				if str(q["id"]) == id:
					p = q
				elif full and n < 5:
					q["temperament"] = ["leader"]
					n += 1
				elif _temper.has(q, "leader"):
					q["temperament"] = ["competitor"]
			p["temperament"] = ["fiery"]
			_turns.season_end(_gs)
			_check(_temper.of(p) == ["fiery"], "%s: one season as a leader is not two" % club)
			_gs.season_year = year + 1
			_turns.season_end(_gs)
			_check(_temper.of(p) == (["fiery"] if full else ["leader"]), "%s: two seasons, and %s (%s)" % [club, "no room among five Leaders" if full else "he turns Leader", _temper.of(p)])
			_gs.season_year = year


func _test_once_in_three_seasons() -> void:
	_fresh()
	var year := int(_gs.season_year)
	var p := _man(CLUB, ["clubman", "leader"])
	_break_word(p)
	_turns.week(_gs)
	_check(_temper.of(p) == ["mercenary", "leader"], "he turns once")
	for gap in [0, 1, 2]:
		_gs.season_year = year + gap
		_turns.lost_captaincy(_gs, p, CLUB, "Round 6")
		_check(_temper.of(p) == ["mercenary", "leader"], "%d seasons on nothing more changes him" % gap)
	_gs.season_year = year + 3
	_turns.lost_captaincy(_gs, p, CLUB, "Round 6")
	_check(_temper.of(p) == ["mercenary", "fiery"], "three seasons on something can")
	_check(_turns.history(_gs.career_facts, str(p["id"]), "Sam Day").size() == 2, "and his sheet says both")
	_gs.season_year = year


func _test_previews() -> void:
	_fresh(false)
	var p := _man(CLUB, ["clubman"])
	_check(_turns.risk_line(_gs, p, "word") == "If you break your promise to %s, there is a 1 in 6 chance that he stops caring about the club." % _db.player_display_name(p), "it says what breaking a promise risks (%s)" % _turns.risk_line(_gs, p, "word"))
	p["age"] = 20.0
	_check(_turns.risk_line(_gs, p, "word") == "If you break your promise to %s, there is a 1 in 3 chance that he stops caring about the club." % _db.player_display_name(p), "a kid is likelier")
	p["temperament"] = ["professional"]
	_check(_turns.risk_line(_gs, p, "word") == "", "a first broken word risks nothing with a Professional")
	_break_word(p)
	_turns.week(_gs)
	_check(_turns.risk_line(_gs, p, "word") == "If you break your promise to %s, there is a 1 in 3 chance that he stops caring about the club." % _db.player_display_name(p), "a second does")
	p["temperament"] = ["quiet_achiever"]
	_check(_turns.risk_line(_gs, p, "final") == "", "a final risks nothing with a man who hasn't been playing")
	_gs.season_tally[str(p["id"])] = {"club": CLUB, "games": 12}
	var rv = load("res://scripts/ui/RelationsView.gd")
	_check(rv.drop_preview(_gs, p, _gs.relations, true)["turns"] == {"final": "If you leave %s out of this final, there is a 1 in 3 chance that he stays angry with you for a long time." % _db.player_display_name(p)}, "the drop preview says it in a final")
	_check((rv.drop_preview(_gs, p, _gs.relations, false)["turns"] as Dictionary).is_empty(), "and not in a home and away game")


## Every line this can put in front of the coach is whole sentences with every name and
## number filled in, and never opens on a bare "he" (director 2026-12-31: "Every single
## sentence must make sense in context"), and none says how the system works.
func _test_words() -> void:
	_fresh(false)
	var lines := []
	for b in _turns.cfg()["broken"]:
		lines.append(_turns.said(str(b["say"]), {}, "Sam Day"))
	for from in _temper.keys():
		var r: Dictionary = _turns.rule(from)
		for k in ["since", "since_theirs"] + (["then", "then_theirs"] if r.has("then") else []):
			_check(CopyRules.check(str(r[k])).is_empty() and str(r[k]).ends_with(".") and not str(r[k]).replace("{club}", "").contains("{"), str(r[k]))
		for k in ["why", "why_theirs"]:
			if r.has(k):
				lines.append(_turns.said(str(r[k]), r, "Sam Day", "Geelong").replace("{want}", "a new contract").replace("{year}", "2027").replace("{last_year}", "2026"))
	for l in lines:
		_check(CopyRules.check(l).is_empty() and not l.contains("{") and not l.contains("..") and l.ends_with(".") and l.contains("Sam Day") \
				and not l.begins_with("He ") and not l.begins_with("His "), l)
		for w in ["temperament", "chance", "out of 100", " 1 in "]:
			_check(not l.contains(w), "no game workings: %s" % l)
	# Every ambition has words for what he wanted.
	for k in load("res://scripts/sim/Ambitions.gd").kinds():
		_check(str((_turns.cfg()["wants"] as Dictionary).get(str(k), "")) != "", "wants: %s" % k)
	# Every reason the promise ledger can give has its own sentence, a senior game and a new contract named.
	for reason in ["You promised him a game and left him out", "You broke your word on his run of games",
			"You promised him games in his new position and left him out", "You promised him a senior game and it didn't come",
			"You promised him a new deal and it didn't come", "You took the armband you'd promised him"]:
		_check(_turns.broken_text(reason) != "" and _turns.broken_text(reason) != "You broke a promise to {name}.", "%s: %s" % [reason, _turns.broken_text(reason)])


## The off-season the game really opens, on a finished season with made up results:
## turns land before anyone leaves, and all of it is in the save file.
func _test_real_close_and_save() -> void:
	_fresh()
	var p := _man(CLUB, ["clubman"])
	_break_word(p)
	var id := str(p["id"])
	var order: Array = _gs.season.clubs.duplicate()
	load("res://tests/made_season.gd").finish(_gs, order)
	_gs.open_offseason()
	var t: Array = _turns.all(_gs.career_facts, id)
	_check(t.size() == 1 and str(t[0]["at"]) == "Off-season", "a word broken in the last week is judged at the close (%s)" % [t])
	_check(p["temperament"] == ["mercenary"], "he is a Mercenary")
	_check(_gs.save_career(), "the career saves")
	p["temperament"] = ["fiery"]
	_gs.career_facts = {}
	_check(_gs.load_career(), "and loads")
	var back := {}
	for code in _gs.season.lists:
		for q in _gs.season.lists[code]:
			if str(q["id"]) == id:
				back = q
	for q in _gs.free_agents:
		if str(q["id"]) == id:
			back = q
	_check(back.get("temperament", []) == ["mercenary"], "he is still a Mercenary after a load (%s)" % [back.get("temperament")])
	_check(_turns.all(_gs.career_facts, id) == t, "with when and why (%s)" % [_turns.all(_gs.career_facts, id)])


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
		push_error(message)


## Runs one test function; it must make at least one check (tests/functions_ran.gd).
const Ran := preload("res://tests/functions_ran.gd")
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)
