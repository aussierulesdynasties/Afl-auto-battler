extends SceneTree
## godot --headless --path . --script tests/run_council_tests.gd
## The Council (scripts/sim/Council.gd): eight seats at every club, agendas
## and manners from the data, loyalty in the Opinion shape, one signed pitch a
## card with its stakes, what taking or going against it does, the side each
## club picks read by the same rule, walk-outs and lost coaches felt by their
## players, a faction's sway, the save, the cards' advisors, a real tap on a
## pitched card, and no effect on the match dice.
## Seeded by design: the career uses replay_seed 4242.

const Tap := preload("res://tests/tap.gd")
const Sheets := preload("res://tests/screens/sheets.gd")

var _state: Node
var _db: Node
var _council
var _opinion
var _squad
var _match_sim
var _clubstories
var _storyengine
var _promises
var _coachmarket
var _eventcardview
var _copyrules
var _checks := 0
var _failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	_state = root.get_node("GameState")
	_state.autosave_enabled = false
	_state.save_path = "user://test_council.save"
	_state.settings_path = "user://test_settings.cfg"
	_db = root.get_node("GameDB")
	_council = load("res://scripts/sim/Council.gd")
	_opinion = load("res://scripts/sim/Opinion.gd")
	_squad = load("res://scripts/sim/Squad.gd")
	_match_sim = load("res://scripts/sim/MatchSim.gd")
	_clubstories = load("res://scripts/state/ClubStories.gd")
	_storyengine = load("res://scripts/sim/StoryEngine.gd")
	_promises = load("res://scripts/sim/Promises.gd")
	_coachmarket = load("res://scripts/sim/CoachMarket.gd")
	_eventcardview = load("res://scripts/ui/EventCardView.gd")
	_copyrules = load("res://scripts/core/CopyRules.gd")
	_state.replay_seed = 4242
	_state.reset()
	_state.start_season("COL", _db.club_list("COL"))

	_t("_test_data_sound")
	_t("_test_every_club_seated")
	_t("_test_advisor_seats")
	_t("_test_pitch_and_answer")
	_t("_test_no_pitch_without_a_view")
	_t("_test_card_moves_a_named_seat")
	_t("_test_card_moves_the_second_man")
	_t("_test_staff_lines_fit_the_card")
	_t("_test_no_advice_on_your_own_card")
	_t("_test_armband_promise")
	_t("_test_finish_on_the_record")
	_t("_test_side_read_every_club")
	_t("_test_walk_out")
	_t("_test_lost_coach_marks")
	_t("_test_faction_sway")
	_t("_test_save")
	await _t("_test_pitch_card_real_tap")
	_t("_test_no_match_effect")
	_state.replay_seed = 0
	print(Ran.line("Council", self))
	for f in _failures:
		print("FAIL: ", f)
	quit(0 if _failures.is_empty() else 1)


## The agendas file and the new marks pass their own checks.
func _test_data_sound() -> void:
	var bad: Array = _council.check_agendas(_council.agendas())
	_check(bad.is_empty(), "the agendas file is sound: %s" % [bad])
	var marks: Array = _opinion.check_defs(_opinion.defs())
	_check(marks.is_empty(), "the opinion marks are sound: %s" % [marks])
	for k in ["advice_taken", "advice_overruled", "agenda_served", "agenda_crossed", "coach_sacked", "coach_left"]:
		_check(not _opinion.def(k).is_empty(), "the %s mark is defined" % k)
	for a in _council.agendas():
		for m in _council.MANNERS:
			for line in (_council.agenda(a)["voice"][m] as Array):
				var say := str(line["say"]) if line is Dictionary else str(line)
				_check(_copyrules.words_in(say).is_empty(), "%s %s voice uses no banned words: %s" % [a, m, say])


## Every club has its list manager and head of high performance; every member
## has an agenda from the file and a manner. Seven at your table, eight at a rival's.
func _test_every_club_seated() -> void:
	var clubs: Array = _state.season.lists.keys()
	_check(clubs.size() >= 18, "the league has its 18 clubs (%d)" % clubs.size())
	for code in clubs:
		var ms: Array = _council.members(_state, str(code))
		var jobs := {}
		for m in ms:
			jobs[str(m["job"])] = true
			_check(_council.agendas().has(str(m["agenda"])), "%s %s has a known agenda (%s)" % [code, m["job"], m["agenda"]])
			_check(_council.MANNERS.has(str(m["manner"])), "%s %s has a manner" % [code, m["job"]])
			_check(str(m["name"]) != "", "%s %s has a name" % [code, m["job"]])
		_check(jobs.has("LM") and jobs.has("HP"), "%s has a list manager and a head of high performance" % code)
		if str(code) == "COL":
			_check(not jobs.has("SC"), "your own seat is not at your table")
			_check(ms.size() == 7, "seven people sit at your table (%d)" % ms.size())
		else:
			_check(ms.size() == 8, "%s has eight seats filled (%d)" % [code, ms.size()])
	# The same person always wants the same thing.
	_check(_council.pick_agenda("X1", "DEV") == _council.pick_agenda("X1", "DEV"), "an agenda is picked the same way every time")
	_check(_council.ensure(_state) == 0, "ensure adds nobody once every club is seated")


## The cards' advisors include the new seats, so a card that names them can come up.
func _test_advisor_seats() -> void:
	var seats: Dictionary = _state.council_seats()
	_check(seats.has("list_manager") and seats.has("high_performance"), "the cards see the list manager and the head of high performance")
	var adv: Dictionary = _clubstories.advisors(_state)
	_check(adv.has("list_manager") and adv.has("senior_assistant"), "ClubStories.advisors names the council")
	for s in seats:
		_check(_storyengine.ADVISOR_SEATS.has(str(s)), "every seat is one a card may name (%s)" % s)


## A card where one choice suits a member's agenda: he backs it in his own
## words; taking it lifts his loyalty, going against it costs loyalty and
## builds your Authority.
func _test_pitch_and_answer() -> void:
	_set_agendas("COL", "fitness", {"LM": "youth"})
	var card := _card([{"op": "start_backing"}, {"op": "xp", "d": 2}], [{"op": "board", "d": 2}])
	var p: Dictionary = _council.pitch(_state, card)
	_check(not p.is_empty() and str(p["job"]) == "LM", "the youth-minded list manager backs a choice (%s)" % [p])
	_check(int(p.get("option", -1)) == 0, "he backs the choice that backs a kid")
	card["pitch"] = p
	var lines: Array = _council.pitch_lines(card)
	_check(lines.size() == 4, "the card says who backs what, then three stakes lines (%d)" % lines.size())
	_check(str(lines[0]).find(str(p["name"])) >= 0 and str(lines[0]).find("list manager") >= 0, "the pitch is signed: %s" % lines[0])
	for line in lines:
		_check(_copyrules.words_in(str(line)).is_empty(), "no banned words on the gate: %s" % line)
		_check(str(line).to_lower().find("best") < 0, "the gate never says which is best: %s" % line)
	var m := _member("COL", "LM")
	var before: int = _council.loyalty(_state, m)
	_council.answered(_state, card, 0)
	var after: int = _council.loyalty(_state, m)
	_check(after > before, "taking his advice lifts his loyalty (%d -> %d)" % [before, after])
	var auth0: int = _promises.authority(_state)
	var card2 := _card([{"op": "back_kid"}], [{"op": "board", "d": 2}])
	card2["tid"] = "test_two"
	card2["pitch"] = _council.pitch(_state, card2)
	_council.answered(_state, card2, 1)
	_check(_council.loyalty(_state, m) < after, "going against him costs loyalty")
	_check(_promises.authority(_state) == auth0 + int(_council.OVERRULE[1]), "going against him builds your Authority")


## A card nobody has a clear view on carries no pitch; one choice, no pitch.
func _test_no_pitch_without_a_view() -> void:
	_set_agendas("COL", "fitness", {})
	_check(_council.pitch(_state, _card([{"op": "board", "d": 2}], [{"op": "board", "d": -2}])).is_empty(),
			"nobody whose agenda is untouched backs a choice")
	var one := _card([{"op": "rest"}], [])
	(one["options"] as Array).resize(1)
	_check(_council.pitch(_state, one).is_empty(), "a card with one choice has no pitch")
	# Mind-the-bodies men back the rest when one choice rests a sore man.
	var rest := _card([{"op": "rest"}], [{"op": "heavy_legs"}])
	_check(int(_council.pitch(_state, rest).get("option", -1)) == 0, "the fitness view backs the rest")


## After a round every club's youth and win-now members read the side picked,
## by the same rule.
func _test_side_read_every_club() -> void:
	for code in ["CAR", "COL"]:
		_set_agendas(code, "youth", {})
		var list: Array = _state.season.lists[code]
		var kids := []
		var old := []
		for p in list:
			if int(p.get("age", 25)) <= _council.YOUTH_AGE:
				kids.append(p)
			else:
				old.append(p)
		var side := (kids.slice(0, 6) + old).slice(0, 22)
		var res := {"home": code, "away": "", "roster": [side.map(func(p): return {"id": p["id"]}), []]}
		if kids.size() < _council.YOUTH_SERVED:
			_check(true, "%s has too few kids to fill a young side (%d)" % [code, kids.size()])
			continue
		_council.after_round(_state, [res])
		var m := _member(code, "SA")
		var marks: Array = _opinion.breakdown(_state.relations, str(m["key"]))
		var served := false
		for b in marks:
			if str(b["k"]) == "agenda_served":
				served = true
		_check(served, "%s's youth-minded assistant likes a side with kids in it" % code)


## A member whose loyalty has fallen to the walk line walks out at the season's
## close, at a rival club as at yours; an office seat is filled again.
func _test_walk_out() -> void:
	var sa := _member("CAR", "SA")
	var lm := _member("CAR", "LM")
	_opinion.add_raw(_state.relations, str(sa["key"]), "test_low", -40, 0, "council", "Test", 2027, "Round 1")
	_opinion.add_raw(_state.relations, str(lm["key"]), "test_low", -40, 0, "council", "Test", 2027, "Round 1")
	var gone: Array = _council.season_end(_state)
	var ids := {}
	for g in gone:
		ids[str(g["id"])] = true
	_check(ids.has(str(sa["id"])) and ids.has(str(lm["id"])), "both disloyal members walk (%s)" % [gone])
	_check(str(_state.coaches[str(sa["id"])].get("club", "")) == "", "the assistant has left his job")
	_check(_member("CAR", "LM").is_empty(), "the list manager's seat is open until the market fills it")
	_coachmarket.fill_club_job(_state.coaches, "CAR", "LM", int(_state.season_year), 1)
	var lm2 := _member("CAR", "LM")
	_check(not lm2.is_empty() and str(lm2["id"]) != str(lm["id"]), "a new list manager takes the seat")
	_check(_council.loyalty(_state, lm2) == 50, "the new man starts level")
	_check(not _state.relations.has(str(sa["key"])), "a member who walked takes his loyalty with him")
	# His players took it.
	var hit := 0
	for p in _council.attached(_state, "CAR", "SA"):
		for b in _opinion.breakdown(_state.relations, _opinion.player_key(str(p["id"]))):
			if str(b["k"]) == "coach_left":
				hit += 1
	_check(hit > 0 or _council.attached(_state, "CAR", "SA").is_empty(), "the leaders feel their coach walk out (%d)" % hit)
	# The market fills the job: put him back for the tests after.
	_coachmarket._appoint(_state.coaches[str(sa["id"])], "CAR", "SA", int(_state.season_year), 1)


## You let a coach go: the men he coached take a mark naming him.
func _test_lost_coach_marks() -> void:
	var fwds: Array = _council.attached(_state, "COL", "FWD")
	_check(not fwds.is_empty(), "the forwards coach has forwards")
	var n: int = _council.staff_gone(_state, "COL", "FWD", "Test Coach", "sacked")
	_check(n == fwds.size(), "every forward takes it (%d of %d)" % [n, fwds.size()])
	var b: Array = _opinion.breakdown(_state.relations, _opinion.player_key(str(fwds[0]["id"])))
	var found := false
	for x in b:
		if str(x["k"]) == "coach_sacked" and str(x["why"]).find("Test Coach") >= 0:
			found = true
	_check(found, "the mark names the coach let go")
	# A rival's forwards, by the same rule.
	_check(_council.staff_gone(_state, "ESS", "FWD", "Other Coach", "left") > 0, "a rival's men feel it the same way")


## The board's savings (row 214): the card names the head of high performance,
## says whose loyalty moves, and moves it by what the coach does.
func _test_card_moves_a_named_seat() -> void:
	var m := _member("COL", "HP")
	_state.relations.erase(str(m["key"]))
	for pair in [["cut", -1], ["fight", 1]]:
		var card: Dictionary = _clubstories.card_for(_state, "board_savings")
		_check(str(card["text"]).contains(str(m["name"])), "the savings card names who runs high performance")
		var at := -1
		for i in (card["options"] as Array).size():
			if str(card["options"][i]["key"]) == str(pair[0]):
				at = i
		var said: Array = _storyengine.stakes_chips(card["options"][at]["effects"], card["facts"]).filter(func(c): return str(c["what"]) == "loyalty")
		_check(said.size() == 1 and str(said[0]["when"]) == str(m["name"]), "%s: the card says whose loyalty moves" % pair[0])
		var was: int = _council.loyalty(_state, m)
		_clubstories.apply_choice(_state, card, at)
		_check(signi(_council.loyalty(_state, m) - was) == int(pair[1]), "%s: that loyalty moves the way the card said" % pair[0])
		_state.relations.erase(str(m["key"]))


## What a member says suits the card it is said on: a line about one player only
## when the choice does something for him, "the kid" only of a young one, a line
## about his body only on a health or training card, and plain words when no
## closer line fits. Every agenda, manner, weekly card and choice.
func _test_staff_lines_fit_the_card() -> void:
	var deck: Array = load("res://scripts/sim/StoryDeck.gd").all()
	var tried := 0
	for t in deck:
		var player := str((t.get("subject", {}) as Dictionary).get("kind", "club")) == "player"
		for age in ([19, 31] if player else [0]):
			var card := {"tid": str(t["id"]), "category": str(t["category"]), "options": t["choices"], "facts": {"age": age}}
			if player:
				card["player_id"] = "x"
			for a in _council.agendas():
				for i in (t["choices"] as Array).size():
					if _council.suits(a, t["choices"][i]["effects"]) <= 0:
						continue
					for m in _council.MANNERS:
						var lines: Array = _council.voice_lines(a, m, card, i)
						tried += 1
						if lines.is_empty():
							_check(false, "%s: the %s %s has nothing to say" % [t["id"], m, a])
						for l in lines:
							var low := str(l).to_lower()
							var kid: bool = _council.reasons(a, card, i).has("back_kid")
							if low.contains("young fella") or low.contains("the kid ") or low.contains("long career ahead"):
								_check((player and age == 19) or kid, "%s: \"%s\" is said of a young player" % [t["id"], l])
							if low.contains("he needs it") or low.contains("he'll remember") or low.contains("players like him"):
								_check(player, "%s: \"%s\" is said of a player the card names" % [t["id"], l])
							if low.contains("load data") or low.contains("cooked") or low.contains("sidelines"):
								_check(str(t["category"]) in ["health", "training"], "%s: \"%s\" is said on a card about a body" % [t["id"], l])
	_check(tried > 500, "the lines were read on the whole deck (%d)" % tried)


## A member whose own loyalty rides on a card gives no advice on it.
func _test_no_advice_on_your_own_card() -> void:
	for tid in ["board_savings", "board_injury_list", "col_legend_assistant"]:
		var card: Dictionary = _clubstories.card_for(_state, tid)
		var seats := []
		for o in card["options"]:
			for e in o["effects"]:
				if str(e.get("op", "")) == "council":
					seats.append(str(e["seat"]))
		_check(not seats.is_empty(), "%s moves somebody's loyalty" % tid)
		var p: Dictionary = _council.pitch(_state, card)
		var c: Dictionary = _council.clash(_state, card, p) if not p.is_empty() else {}
		_check(not seats.has(str(p.get("seat", ""))) and not seats.has(str(c.get("seat", ""))), "%s: the advice comes from someone else" % tid)


## "The armband's his as long as he wants it" is a promise: it holds while he
## has it, the Captaincy page says what breaking it costs, and it costs that.
func _test_armband_promise() -> void:
	var rec: Dictionary = _state.captaincy_record("COL")
	var slots: Array = load("res://scripts/sim/Captaincy.gd").slots(rec).duplicate(true)
	var cap := ""
	for s in slots:
		if str(s["role"]) == "captain":
			cap = str(s["id"])
	var p: Dictionary = _state.list_player(cap)
	_promises.card_made(_state, p, {"kind": "armband"})
	_check(_promises.owes(_state, cap, "armband"), "the promise is on the record")
	_promises.check_open(_state)
	_promises.card_season_end(_state)
	_check(_promises.owes(_state, cap, "armband"), "it runs on past the season while he has the armband")
	var next := []
	for s in slots:
		var n: Dictionary = s.duplicate()
		n["role"] = "captain" if str(s["id"]) != cap and not next.any(func(x): return x["role"] == "captain") else "vice"
		next.append(n)
	var pv: Dictionary = _state.captaincy_preview(next)
	_check((pv["word_broken"] as Array) == [cap] and " ".join(PackedStringArray(pv["lines"])).contains("Breaking your word"), "taking it off him says it breaks your word: %s" % [pv["lines"]])
	var was := int(_promises.standing(_state)["respect"])
	_state.set_captaincy(next)
	_check(int(_promises.standing(_state)["respect"]) == was + int(_promises.BROKEN["armband"][0]), "...and costs the Respect it said")
	_check(not _promises.owes(_state, cap, "armband"), "...once: the promise is gone")
	_state.set_captaincy(slots)


## A finish promised to the papers is kept or broken where the club finishes,
## and owning up in season takes it off the record.
func _test_finish_on_the_record() -> void:
	var at: int = _state.my_position()
	for pair in [[18, "kept"], [at - 1, "broken"]]:
		if int(pair[0]) < 1:
			continue
		_promises.card_made(_state, {}, {"kind": "finish", "rank": int(pair[0])})
		var st: Dictionary = _promises.standing(_state).duplicate(true)
		var n := int(_promises.word(_state)[pair[1]])
		_promises.card_season_end(_state)
		var move: Array = (_promises.KEPT if str(pair[1]) == "kept" else _promises.BROKEN)["finish"]
		var now: Dictionary = _promises.standing(_state)
		_check(int(_promises.word(_state)[pair[1]]) == n + 1, "finishing %d after naming %d: %s" % [at, pair[0], pair[1]])
		_check(int(now["respect"]) - int(st["respect"]) == int(move[0]) and int(now["authority"]) - int(st["authority"]) == int(move[1]), "...and Respect and Authority move by the table")
	_promises.card_made(_state, {}, {"kind": "finish", "rank": 1})
	var r := int(_promises.standing(_state)["respect"])
	_promises.own_up(_state, "finish")
	_check(not _promises.owes(_state, "", "finish") and int(_promises.standing(_state)["respect"]) == r, "owning up closes it, and the card alone says what that costs")


## The dropped veteran's card: "It's my call" is Authority up, Respect down, and
## the mate it names hears about it; with no mate it names nobody and moves nobody.
func _test_card_moves_the_second_man() -> void:
	var with_mate := {}
	var without := {}
	for p in _state.my_list:
		if str(_state.bond_actor(str(p["id"]), "close_mate")) != "":
			with_mate = p
		else:
			without = p
	_check(not with_mate.is_empty() and not without.is_empty(), "the list has men with a close mate and men without")
	for p in [with_mate, without]:
		var card: Dictionary = _clubstories.card_for(_state, "selection_talk_dropped", p, {"talk_case": "dropped", "talk_text": "He wants to know why."})
		var opt: Dictionary = card["options"][2]
		var bid := str(card["facts"].get("b_id", ""))
		var chips: Array = _storyengine.stakes_chips(opt["effects"], card["facts"])
		var named: Array = chips.filter(func(c): return str(c["what"]) == "opinion" and str(c["when"]) != "")
		var whose := named.map(func(c): return str(c["when"]))
		var f: Dictionary = card["facts"]
		var both := [str(f["name"]), str(f["player_b"])] if str(f["first"]) == str(f["first_b"]) else [str(f["first"]), str(f["first_b"])]
		_check(whose == ([] if bid == "" else both), "his mate's opinion is on the card only when he has one, each under his name: %s" % [whose])
		_check(str(card["text"]).contains(str(card["facts"]["player_b"])), "the card's words name the mate, or his mates")
		var st: Dictionary = _promises.standing(_state).duplicate(true)
		var was := 0.0 if bid == "" else float(_opinion.value(_state.relations, _opinion.player_key(bid)))
		_clubstories.apply_choice(_state, card, 2)
		_check(int(_promises.authority(_state)) == int(st["authority"]) + 1 and int(_promises.respect(_state)) == int(st["respect"]) - 1,
				"\"It's my call\" is one Authority up and one Respect down")
		if bid != "":
			_check(float(_opinion.value(_state.relations, _opinion.player_key(bid))) < was, "his mate thinks less of you")


## Loyal members attached to a faction's men talk it down; restless ones stir it.
func _test_faction_sway() -> void:
	var m := _member("ESS", "FWD")
	var men: Array = _council.attached(_state, "ESS", "FWD").slice(0, 3).map(func(p): return str(p["id"]))
	var f := {"members": men}
	_state.relations.erase(str(m["key"]))
	_opinion.add_raw(_state.relations, str(m["key"]), "test_up", 30, 0, "council", "Test", 2027, "Round 1")
	_check(_council.faction_sway(_state, "ESS", f) < 0, "a loyal forwards coach takes pressure off his forwards' faction")
	_state.relations.erase(str(m["key"]))
	_opinion.add_raw(_state.relations, str(m["key"]), "test_down", -25, 0, "council", "Test", 2027, "Round 1")
	_check(_council.faction_sway(_state, "ESS", f) > 0, "a restless one stirs it")
	_check(absi(_council.faction_sway(_state, "ESS", f)) <= _council.SWAY_MAX, "the sway is capped")
	_check(_council.faction_sway(_state, "ESS", {"members": []}) == 0, "no men, no sway")
	_state.relations.erase(str(m["key"]))


func _test_save() -> void:
	var lm := _member("COL", "LM")
	var before := JSON.stringify(lm["coach"])
	var agenda := str(_member("COL", "SA")["agenda"])
	_check(_state.save_career(), "the career saves")
	_check(_state.load_career(), "the career loads")
	_check(JSON.stringify(JSON.parse_string(JSON.stringify(_member("COL", "LM")["coach"]))) == JSON.stringify(JSON.parse_string(before)),
			"the list manager comes back as he was")
	_check(str(_member("COL", "SA")["agenda"]) == agenda, "a coach keeps his agenda through a save")


## A pitched card on the hub's card view: the pitch shows under the choices,
## and a finger's tap on the backed choice moves his loyalty.
func _test_pitch_card_real_tap() -> void:
	_set_agendas("COL", "fitness", {"LM": "youth"})
	# Club-wide effects only: the tap applies the choice for real.
	var card := _card([{"op": "xp", "d": 2}], [{"op": "forgo_xp", "d": 2}])
	card["tid"] = "test_tap"
	card["story"] = true
	card["title"] = "A test card"
	card["text"] = "Words."
	card["pitch"] = _council.pitch(_state, card)
	_state.week_events = [card]
	var host := Control.new()
	host.size = Vector2(412, 900)
	root.add_child(host)
	var view: Control = _eventcardview.build(0, true, func(): pass, func(_t): pass)
	host.add_child(view)
	view.size = Vector2(400, 0)
	for i in 3:
		await process_frame
	_check(Sheets.event_pitch_said(self, 0, view, true) != null, "the card shows who backs which choice")
	_check(Sheets.event_pitch_stake(self, 0, 3, view, true) != null, "and every stakes line")
	var m := _member("COL", "LM")
	var before: int = _council.loyalty(_state, m)
	var b := Sheets.event_choice(self, 0, view, true) as Control
	var why: String = await Tap.tap(b)
	_check(why == "", "a finger's tap reaches the backed choice (%s)" % why)
	_check(bool(_state.week_events[0].get("resolved", false)), "the card is answered")
	_check(_council.loyalty(_state, m) > before, "his loyalty rises when you take his advice")
	host.queue_free()
	_state.week_events = []


## The Council never touches the match: MatchSim does not read it, and the
## same match plays the same with or without it.
func _test_no_match_effect() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/sim/MatchSim.gd")
	_check(src.find("Council") < 0 and src.find("council") < 0, "MatchSim does not read the council")
	var home: Array = _state.season.lists["COL"]
	var away: Array = _state.season.lists["CAR"]
	var r1 := _play(home, away)
	var keep: Dictionary = _state.coaches
	_state.coaches = keep.duplicate()
	for cid in keep:
		if keep[cid].has("office"):
			_state.coaches.erase(cid)
	var r2 := _play(home, away)
	_state.coaches = keep
	_check(r1 == r2, "a match plays the same with or without the council (%s / %s)" % [r1, r2])


# ---------------------------------------------------------------------------

func _card(a: Array, b: Array) -> Dictionary:
	return {"tid": "test_card", "options": [{"label": "Back him", "effects": a}, {"label": "Play the side", "effects": b}]}


## Every coach at `club` (and its office) pushes for `ag`, except `but` {job: agenda}.
func _set_agendas(club: String, ag: String, but: Dictionary) -> void:
	for m in _council.members(_state, club):
		var want := str(but.get(str(m["job"]), ag))
		(m["coach"] as Dictionary)["agenda"] = want


func _member(club: String, job: String) -> Dictionary:
	for m in _council.members(_state, club):
		if str(m["job"]) == job:
			return m
	return {}


func _play(home: Array, away: Array) -> String:
	var h = _squad.new("Collingwood", home, true, "COL")
	var a = _squad.new("Carlton", away, false, "CAR")
	var sim = _match_sim.new(h, a, 777)
	sim.run()
	return "%d-%d" % [sim.score(0), sim.score(1)]


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
		push_error(message)

## Runs one test function; it must make at least one check (tests/functions_ran.gd).
const Ran := preload("res://tests/functions_ran.gd")
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)
