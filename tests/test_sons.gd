extends RefCounted
## Run by tests/run_sons_tests.gd (suite "sons").
## Sons who remember how you treated their dads (Sons.gd, director 2026-12-31): what is kept when a
## dad leaves, what his son makes of it, who won't nominate, the two cards and the turnaround, dads
## of this career ahead of the past greats, and one real off-season and draft with a bitter and a
## grateful son in it, through a save and an older save.

var _tree: SceneTree
var checks := 0
var failures: Array[String] = []

const SUITE_SEED := 2031
const CLUB := "FRE"
const Ran := preload("res://tests/functions_ran.gd")


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)


func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func run(tree: SceneTree) -> void:
	_tree = tree
	await _tree.process_frame
	GameState.replay_seed = SUITE_SEED
	GameState.autosave_enabled = false
	GameState.save_path = "user://test_sons.save"
	GameState.settings_path = "user://test_sons.cfg"
	GameState.delete_saved_career()
	_t("_test_words")
	_t("_test_start")
	_t("_test_dads_of_this_career_first")
	GameState.reset()
	GameState.start_season(CLUB, GameDB.club_list(CLUB))
	GameState.tutorials = false
	_t("_test_what_is_kept")
	_t("_test_older_save_dad")
	_t("_test_nominating")
	_t("_test_rival_coach")
	_t("_test_cards")
	_t("_test_won_over")
	_t("_test_real_draft")
	GameState.delete_saved_career()
	GameState.replay_seed = 0
	print(Ran.line("Sons", self))
	for f in failures:
		print("  FAIL: " + f)


## A retired man of `club` with this name, as the game keeps him, and the row of how he left.
func _dad(id: String, name: String, how: String, view: Dictionary, club := CLUB, coach := Departures.YOU, asked := "", year := 2032) -> void:
	GameState.departed_names[id] = {"real_name": "", "generic_name": name, "first": "", "last": "",
			"age": 45.0, "year": int(GameState.season_year), "club": club, "fs_clubs": [club]}
	GameState.career_facts.erase(id)
	Departures.add(GameState.career_facts, id, year, "", club, how, "GEE" if how == "traded" else "",
			{"coach": coach, "asked": asked, "view": view})


func _son(id: String, name: String, dad: String, club := CLUB) -> Dictionary:
	GameState.relations.erase(Opinion.player_key(id))
	return {"id": id, "generated": true, "generic_name": name, "name": name, "tied_club": club, "tied_type": "FS",
			"draft_year": int(GameState.season_year), "family": [{"relation": "son of", "id": dad, "club": club, "former": true}]}


func _view(o: int, marks := [], flags := []) -> Dictionary:
	return {"o": o, "you": true, "marks": marks, "flags": flags}


func _test_words() -> void:
	for c in [["You left him out of the final", "you left Col out of the final"],
			["You broke your word on his run of games", "you promised Col a run of games, then left him out"],
			["You promised him a new deal and it didn't come", "you promised Col a new deal, but it never happened"],
			["You passed him over for the captaincy", "you made someone else captain ahead of Col"],
			["You asked him to play the week his first child was born", "you asked Col to play the week his first child was born"],
			["You owned up to a broken promise", ""], ["Our captain asked to leave", ""]]:
		_check(Sons.retell(c[0], "Col") == c[1], "Retold: %s" % Sons.retell(c[0], "Col"))
	# Every reason worded here is one the game writes, and none breaks the copy rules.
	var written := ""
	for path in ["res://scripts/state/GameState.gd", "res://scripts/state/PlayerCalls.gd", "res://scripts/sim/Promises.gd"]:
		written += FileAccess.get_file_as_string(path)
	for t in StoryDeck.all():
		written += JSON.stringify(t)
	written += FileAccess.get_file_as_string("res://data/arcs/coach_arcs.json")
	for why in Sons.SAID:
		_check(written.contains(why), "The game still writes: %s" % why)
		_check(str(Sons.SAID[why]).contains("{dad}") and CopyRules.check(str(Sons.SAID[why]).replace("{dad}", "Col")).is_empty(), "Worded: %s" % Sons.SAID[why])
	var hurt := [[-20, "You left him out of the final", 2031, "Grand Final"]]
	var cases := [
		["delisted", _view(20, hurt), "", 2031, "You left Col out of the 2031 Grand Final, and you delisted him later that year."],
		["delisted", _view(20, hurt), "", 2032, "You left Col out of the 2031 Grand Final, and you delisted him in 2032."],
		["delisted", _view(50), "", 2032, "You delisted Col in 2032."],
		["traded", _view(40), "", 2032, "You traded Col to Geelong in 2032."],
		["traded", _view(20), "home", 2032, "Col didn't trust you."],
		["traded", _view(44), "home", 2032, "Col had doubts about you as a coach."],
		["free_agent", _view(20, [[-8, "You took the armband off him", 2030, "Round 4"]]), "", 2032, "In 2030, you took the captaincy off Col."],
		["retired", _view(86, [], [2029]), "", 2032, "Col played in the premiership side you coached in 2029. You were still coaching Col when he retired in 2032."],
		["retired", _view(86, [], [2029, 2031]), "", 2032, "Col played in the premiership sides you coached in 2029 and 2031. You were still coaching Col when he retired in 2032."],
		["traded", _view(90, [], [2029, 2030, 2031]), "", 2032, "Col played in three premiership sides that you coached."],
		["free_agent", _view(80, [[16, "You gave him his chance to play in the Grand Final", 2030, "Grand Final"]]), "", 2032,
				"You gave Col the chance to play in the 2030 Grand Final."],
		["retired", _view(70), "", 2032, "Col trusted you. You were still coaching Col when he retired in 2032."],
		["free_agent", _view(58), "", 2032, "Col liked having you as his coach."],
		["retired", _view(50), "", 2032, "You were still coaching Col when he retired in 2032."],
		["medical", _view(50), "", 2032, "You were still coaching Col when he was forced to stop playing in 2032."],
	]
	GameState.my_club = CLUB
	for c in cases:
		_dad("dad", "Col Brandt", c[0], c[1], CLUB, Departures.YOU, c[2], c[3])
		var p := _son("kid", "Tom Brandt", "dad")
		Sons.class_in(GameState, [p])
		var said := Sons.did(GameState, p)
		_check(said == c[4], "Got \"%s\", want \"%s\"" % [said, c[4]])
		_check(CopyRules.check(said).is_empty(), "No banned words: %s" % said)
	# A son with his dad's first name.
	_dad("dad", "Tom Brandt", "delisted", _view(50))
	var same := _son("kid", "Tom Brandt", "dad")
	Sons.class_in(GameState, [same])
	_check(Sons.did(GameState, same) == "You delisted his dad in 2032.", Sons.did(GameState, same))


func _test_start() -> void:
	for c in [["retired", 86, 70], ["retired", 100, 70], ["retired", 76, 68], ["retired", 50, 55], ["delisted", 24, 32], ["delisted", 0, 30],
			["traded", 50, 45], ["asked", 50, 50], ["free_agent", 60, 55], ["", 40, 45], ["medical", 40, 50]]:
		var got := Sons.start_from({"how": c[0], "view": {"o": c[1]}})
		_check(got == c[2], "%s at %d: starts at %d, want %d" % [c[0], c[1], got, c[2]])
	_check(Sons.start_from({}) == 50, "A son of a man he never coached starts at 50")


func _test_dads_of_this_career_first() -> void:
	var cards := {}
	for i in range(3):
		cards["mine%d" % i] = {"generic_name": "Al Moss%d" % i, "age": 45.0, "year": 2040, "club": CLUB, "fs_clubs": [CLUB]}
	var past := PastFathers.entries(2040, GameDB.DATA_SEASON)
	_check(past.size() > 100, "(setup) the past greats are in the pool: %d" % past.size())
	var total := 0
	for year in [2040, 2041]:
		var entries := FamilyTies.retired_entries(cards, year)
		entries.append_array(past)
		var cls := []
		for i in range(110):
			cls.append({"id": "k%d_%d" % [year, i], "generated": true, "age": 18.0, "generic_name": "Kid Smith"})
		FamilyTies.assign(cls, year, 7, entries)
		var fs := FamilyTies.assign_fs(cls, year, 7, entries, GameDB.club_order)
		_check(fs >= 1 and fs <= 9, "About as many father-sons as before: %d" % fs)
		FamilyTies.count_sons(cls, cards)
		var mine := 0
		for p in cls:
			for t in p.get("family", []):
				if str(t["relation"]) == "son of":
					total += 1
					mine += 1 if cards.has(str(t["id"])) else 0
		if year == 2040:
			_check(mine == 3 and cards.values().all(func(c): return int(c.get("sons", 0)) == 1), "All three men of this career have a son first: %d" % mine)
		else:
			_check(mine <= 1, "After one son each they wait with everyone else: %d" % mine)
	_check(total > 4, "(setup) sons were made: %d" % total)
	_check(PastFathers.has_real_sons("Peter", "Daicos", PastFathers.dob("past_Peter_Daicos")) or PastFathers.dob("past_Peter_Daicos") == "",
			"A man with real sons in the AFL is known")


func _test_what_is_kept() -> void:
	var p: Dictionary = GameState.my_list[3]
	var key := Opinion.player_key(str(p["id"]))
	GameState.relations.erase(key)
	Opinion.change(GameState.relations, key, -20, "You left him out of the final", 2027, "Semi Final")
	Opinion.add(GameState.relations, key, "dropped_final", 2028, "Preliminary Final", CLUB)
	GameState.honour_roll.append({"year": 2027, "my_club": CLUB, "premier": CLUB, "premier_side": [str(p["id"])]})
	var facts: Dictionary = GameState.career_facts.duplicate(true)
	GameState.note_left(CLUB, p, "delisted")
	var row := Departures.last_from(GameState.career_facts, str(p["id"]), CLUB)
	_check(int(row["view"]["o"]) == Opinion.opinion(Opinion.value(GameState.relations, key)) and int(row["view"]["o"]) < 40,
			"What he thought of you that day is kept: %s" % row["view"])
	_check(row["view"]["flags"] == [2027] and (row["view"]["marks"] as Array).size() == 2, "So are his flag and what you did: %s" % row["view"])
	# A man let go and never signed keeps it when his career ends.
	Departures.ended(GameState.career_facts, str(p["id"]), int(GameState.season_year) + 1, "", CLUB, "retired", "", [], {"o": 50})
	_check(Departures.last_from(GameState.career_facts, str(p["id"]), CLUB)["view"] == row["view"], "And keeps it once he is gone")
	var rival := str(GameState.season.lists.keys().filter(func(c): return str(c) != CLUB)[0])
	var r: Dictionary = GameState.season.lists[rival][0]
	GameState.note_left(rival, r, "delisted")
	_check((Departures.last_from(GameState.career_facts, str(r["id"]), rival)["view"] as Dictionary).is_empty(), "A rival's man with nothing to say keeps nothing")
	GameState.career_facts = facts
	GameState.honour_roll.pop_back()
	GameState.relations.erase(key)


## A dad who left before this was kept: only what is still on record counts.
func _test_older_save_dad() -> void:
	_dad("olddad", "Ray Hill", "delisted", {})
	Opinion.change(GameState.relations, "p:olddad", -20, "You took the armband off him", 2029, "Round 2")
	Opinion.change(GameState.relations, "p:olddad", -20, "You broke your word on his run of games", 2030, "Round 9")
	var p := _son("oldkid", "Jim Hill", "olddad")
	Sons.class_in(GameState, [p])
	_check(int(p["son"]["start"]) == 35, "40 trust down is 30 out of 100: half of that, and the delisting: %s" % p["son"])
	_check(Sons.did(GameState, p) == "In 2030, you promised Ray a run of games, then left him out, and you delisted him in 2032.", Sons.did(GameState, p))
	# No departure on record at all, only his opinion.
	GameState.career_facts.erase("olddad")
	var q := _son("oldkid2", "Joe Hill", "olddad")
	Sons.class_in(GameState, [q])
	_check(int(q["son"]["start"]) == 40, "Only his opinion then: %s" % q["son"])
	# A past great, whom you never coached.
	var r := _son("pastkid", "Max Davey", "past_Aaron_Davey", "MEL")
	Sons.class_in(GameState, [r])
	_check(not r.has("son") and not GameState.relations.has("p:pastkid") and str(r["tied_club"]) == "MEL" and Sons.line(GameState, r) == "",
			"A past great's son has no view of you")


func _test_nominating() -> void:
	_dad("bad", "Col Brandt", "delisted", _view(24, [[-20, "You left him out of the final", 2031, "Grand Final"]]), CLUB, Departures.YOU, "", 2031)
	_dad("good", "Dan Rourke", "retired", _view(76, [], [2029]))
	var tom := _son("tom", "Tom Brandt", "bad")
	var jack := _son("jack", "Jack Rourke", "good")
	Sons.class_in(GameState, [tom, jack])
	_check(Opinion.opinion(Opinion.value(GameState.relations, "p:tom")) == 32 and Opinion.opinion(Opinion.value(GameState.relations, "p:jack")) == 68,
			"They start at 32 and 68")
	var why := Opinion.reasons(GameState.relations, "p:tom").map(func(r): return Opinion.reason_text(r))
	_check(why.any(func(w): return w == "Before the draft, %d. You delisted his dad, Col Brandt, in 2031. Opinion of you -5." % GameState.season_year), "The profile says why: %s" % [why])
	_check(str(tom["tied_club"]) == "" and str(tom["no_nomination"]) == CLUB and str(jack["tied_club"]) == CLUB, "Tom won't nominate us, Jack does")
	_check(Sons.line(GameState, tom) == "You used to coach Tom's dad, Col Brandt. You left Col out of the 2031 Grand Final, and you delisted him later that year. Tom's opinion of you is 32 out of 100. Tom won't join us under the father-son rule, but any club can draft him.",
			Sons.line(GameState, tom))
	Sons.class_in(GameState, [tom, jack])
	_check(str(tom["no_nomination"]) == CLUB and (Opinion.reasons(GameState.relations, "p:tom") as Array).size() == 2, "Asked again, nothing doubles up")
	# You leave: his dad's club is his again. You turn up at a club he is tied to: it isn't.
	GameState.my_club = "GEE"
	Sons.nominate(GameState, [tom])
	_check(str(tom["tied_club"]) == CLUB and not tom.has("no_nomination"), "With you gone he nominates")
	var ned := _son("ned", "Ned Brandt", "bad", "GEE")
	Sons.class_in(GameState, [ned])
	_check(str(ned["no_nomination"]) == "GEE", "It is you he won't play for, whatever the club")
	GameState.my_club = CLUB


## The same rule for a rival's coach.
func _test_rival_coach() -> void:
	var rival := "GEE"
	var cid := str(Coaches.staff(GameState.coaches, rival).get("SC", ""))
	_check(cid != "", "(setup) the rival has a coach")
	_dad("theirs", "Vic Shaw", "delisted", {"o": 20}, rival, cid)
	var p := _son("shaw", "Lee Shaw", "theirs", rival)
	Sons.class_in(GameState, [p])
	_check(str(p.get("no_nomination", "")) == rival and not p.has("son"), "A rival's delisted man's son won't nominate them either")
	_check(Sons.no_nomination_line(GameState, p) == "Lee Shaw won't join Geelong under the father-son rule, because of how their coach treated Lee's dad, Vic Shaw. Any club can draft Lee.", Sons.no_nomination_line(GameState, p))
	Sons.drafted(GameState, rival, p)
	_check(Opinion.coach_opinion(GameState.relations, "p:shaw", false) == 30, "Drafted there, he has it in for that coach")
	_check(Opinion.opinion(Opinion.base(GameState.relations, "p:shaw")) == 50, "And nothing against you")
	_dad("theirs2", "Vic Shaw", "delisted", {"o": 20}, rival, "someone_else")
	var q := _son("shaw2", "Lee Shaw", "theirs2", rival)
	Sons.class_in(GameState, [q])
	_check(str(q["tied_club"]) == rival, "The coach who did it has gone: he nominates")


func _on_our_list(id: String, name: String, dad: String) -> Dictionary:
	var p: Dictionary = GameState.my_list[10]
	var kid := _son(id, name, dad)
	Sons.class_in(GameState, [kid])
	for k in ["id", "generated", "generic_name", "name", "family", "son"]:
		p[k] = kid[k]
	p["real_name"] = ""
	p["last"] = ""
	p["drafted_year"] = int(GameState.season_year) - 1
	p["drafted_club"] = CLUB
	p["injury_weeks"] = 0
	return p


func _deal(tid: String) -> Dictionary:
	var ctx := ClubStories.context(GameState)
	var got: Array = StoryEngine.pick_week([StoryDeck.by_id(StoryDeck.all(), tid)], ctx, GameState.story)
	return got[0] if not got.is_empty() else {}


func _test_cards() -> void:
	var was: Dictionary = GameState.my_list[10].duplicate(true)
	for c in [["son_bitter", "tom2", "Tom Brandt", "bad", 32,
			"You've just drafted Tom Brandt. You used to coach his dad, Col Brandt. You left Col out of the 2031 Grand Final, and you delisted him later that year. Tom's opinion of you is 32 out of 100.", [[8, 0, -1], [-4, 0, 1]]],
			["son_grateful", "jack2", "Jack Rourke", "good", 68,
			"You've just drafted Jack Rourke. You used to coach his dad, Dan Rourke. Dan played in the premiership side you coached in 2029. You were still coaching Dan when he retired in 2032. Jack's opinion of you is 68 out of 100.", [[5, -1, 0], [-3, 1, 0]]]]:
		for choice in range(2):
			var p := _on_our_list(c[1], c[2], c[3])
			GameState.story = StoryEngine.new_state()
			var key := Opinion.player_key(c[1])
			var card := _deal(c[0])
			_check(str(card.get("text", "")) == c[5], "%s: %s" % [c[0], card.get("text", "none")])
			_check(_deal("son_grateful" if c[0] == "son_bitter" else "son_bitter").is_empty(), "Only the card that fits him comes")
			if card.is_empty():
				continue
			var dad: String = GameDB.player_display_name_by_id(c[3])
			var sur: String = str(c[2]).get_slice(" ", 1)
			var names := Sons.hold_dad(GameState, c[1], {sur: CLUB, "#" + sur: c[1], str(c[2]): CLUB, "#" + str(c[2]): c[1]})
			var inked := NameInk.spans_in(card["text"], names).filter(func(s): return str(s[2]) != "").map(func(s): return str(card["text"]).substr(s[0], s[1] - s[0]))
			_check(inked == [c[2]] and names.has(dad),
					"His dad's name in the text doesn't open the son")
			var standing: Dictionary = Promises.standing(GameState, true)
			var before := [Opinion.opinion(Opinion.value(GameState.relations, key)), int(standing["respect"]), int(standing["authority"])]
			_check(before[0] == c[4], "He starts at %d: %d" % [c[4], before[0]])
			GameState.week_events = [card]
			GameState.resolve_card(0, choice)
			var after := [Opinion.opinion(Opinion.value(GameState.relations, key)), int(standing["respect"]), int(standing["authority"])]
			var moved := [after[0] - before[0], after[1] - before[1], after[2] - before[2]]
			_check(moved == c[6][choice], "%s, answer %d moves %s, want %s" % [c[0], choice, moved, c[6][choice]])
			_check(Opinion.mods(GameState.relations, key).is_empty(), "For good")
			_check(_deal(c[0]).is_empty(), "It comes once")
			p["drafted_year"] = 2020
			_check(str(Sons.facts(GameState, p)["son_came"]) == "You used to coach %s dad, %s." % [CopyRules.possessive(c[2]), GameDB.player_display_name_by_id(c[3])], "A son already here isn't called just drafted")
	GameState.my_list[10].clear()
	GameState.my_list[10].merge(was)
	GameState.week_events = []
	for c in [["delisted", 50, "bitter"], ["free_agent", 44, ""], ["retired", 50, "grateful"], ["retired", 44, ""]]:
		_dad("lean", "Al Moss", c[0], _view(c[1]))
		var kid := _son("leankid", "Sam Moss", "lean")
		Sons.class_in(GameState, [kid])
		_check(str(Sons.facts(GameState, kid)["son_side"]) == c[2], "%s: %s" % [c, Sons.facts(GameState, kid)])
	_check(str(Sons.facts(GameState, was)["son_side"]) == "", "A man with no such dad gets no card")


func _test_won_over() -> void:
	var was: Dictionary = GameState.my_list[10].duplicate(true)
	var p := _on_our_list("tom3", "Tom Brandt", "bad")
	var said := "Tom Brandt now trusts you. When he was drafted, he was angry about how you treated his dad, Col Brandt."
	var count := func(): return GameState.news.filter(func(n): return str(n["text"]) == said).size()
	Sons.week(GameState)
	_check(count.call() == 0, "Not while he doesn't")
	for i in range(3):
		Opinion.change(GameState.relations, "p:tom3", 20, "You backed him", int(GameState.season_year), "Round 3")
	Sons.week(GameState)
	Sons.week(GameState)
	_check(count.call() == 1 and int(p["son"]["won"]) == int(GameState.season_year), "Once, when he does: %d" % count.call())
	GameState.my_list[10].clear()
	GameState.my_list[10].merge(was)


## The game's own season's end, off-season and draft, with a bitter and a grateful son put in this
## year's class.
func _test_real_draft() -> void:
	GameState.reset()
	GameState.start_season(CLUB, GameDB.club_list(CLUB))
	GameState.tutorials = false
	var year := int(GameState.season_year)
	_dad("bad", "Col Brandt", "delisted", _view(24, [[-20, "You left him out of the final", 2031, "Grand Final"]]), CLUB, Departures.YOU, "", 2031)
	_dad("good", "Dan Rourke", "retired", _view(76, [], [2029]))
	var kids := []
	for p in GameState.draftee_pool:
		if bool(p.get("generated", false)) and int(p.get("draft_year", 0)) == year and not p.has("family") \
				and str(p.get("tied_club", "")) == "":
			kids.append(p)
	_check(kids.size() > 20, "(setup) this year's class is made up: %d" % kids.size())
	if kids.size() < 2:
		return
	kids.reverse()   # late ones, so neither is gone before our turn
	for i in range(2):
		kids[i].merge(_son(str(kids[i]["id"]), ["Tom Brandt", "Jack Rourke"][i], ["bad", "good"][i]), true)
	var tom: Dictionary = kids[0]
	var jack: Dictionary = kids[1]
	GameState.season.round_index = GameState.season.fixture.size()
	GameState.open_offseason()
	# A class made before this was kept has its mind made up on draft night.
	_check(not tom.has("son") and GameState.begin_intake_draft(), "The draft opens")
	_check(tom.has("son") and not GameState.draft.bid_ties.has(str(tom["id"])) and GameState.draft.bid_ties.has(str(jack["id"])),
			"Jack is ours to match a bid on, Tom is open to everyone")
	_check(GameState.draft.pool.any(func(q): return str(q["id"]) == str(tom["id"])), "And Tom is in the draft")
	_check(GameState.news.any(func(n): return str(n["text"]) == "Tom Brandt won't join us under the father-son rule, because of how you treated his dad, Col Brandt. Any club can draft Tom."), "It makes the news")
	var guard := 0
	while not GameState.draft.is_finished() and guard < 500:
		guard += 1
		GameState.draft.auto_until_user_turn()
		if GameState.draft.is_user_turn():
			GameState.draft.pick_for_me()
	_check(GameState.finish_intake_draft(), "The rollover commits")
	_check(int(GameState.season_year) == year + 1, "A new season")
	var keep := func(): return JSON.stringify([GameState.career_facts, GameState.relations.get("p:" + str(tom["id"])), GameState.relations.get("p:" + str(jack["id"]))])
	var was: String = keep.call()
	_check(GameState.save_career() and GameState.load_career() and keep.call() == was, "All of it is the same after a save and reload")
	# This year's leavers have their views on record, for sons one day.
	var kept := 0
	for id in GameState.career_facts:
		for r in Departures.all(GameState.career_facts, id):
			kept += 1 if (r["view"] as Dictionary).has("you") else 0
	_check(kept > 0, "Our leavers' views are kept: %d" % kept)
	# An older save: no views, no sons, no counts.
	for id in GameState.career_facts:
		for r in GameState.career_facts[id]:
			if str(r[CareerFacts.K]) == Departures.KIND and r.size() > CareerFacts.MORE:
				(r[CareerFacts.MORE] as Dictionary).erase("view")
	for code in GameState.league_lists:
		for p in GameState.league_lists[code]:
			p.erase("son")
	_check(GameState.save_career() and GameState.load_career(), "An older save loads")
	Sons.week(GameState)
	Sons.class_in(GameState, GameState.draftee_pool)
	_check(ClubStories.context(GameState)["players"].size() > 30, "And its cards read")
