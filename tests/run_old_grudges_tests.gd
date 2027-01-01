extends SceneTree
## godot --headless --path . --script tests/run_old_grudges_tests.gd
## A player brings up what you did to him in an earlier season (Grudges.gd,
## data/stories/grudges.json, docs/TODO.md row 214 "scar callbacks"). Every
## mark here is made by the game's own call for it, then the year moves on.
## No match is played. Seeded by design: replay_seed 2031.

const CARDS := ["grudge_broken_word", "grudge_left_out_of_final", "grudge_captaincy"]
## Where each reason Grudges.KINDS looks for is written, so a reworded reason
## fails here and never quietly stops a card.
const SOURCES := ["res://scripts/sim/RecruitPromises.gd", "res://scripts/state/GameState.gd", "res://scripts/sim/Promises.gd",
		"res://data/stories/selection.json", "res://data/stories/health.json"]

var _gs: Node
var _db: Node
var _checks := 0
var _failures: Array[String] = []
var _grudges: GDScript
var _opinion: GDScript
var _deck: GDScript
var _engine: GDScript
var _stories: GDScript
var _promises: GDScript
var _captaincy: GDScript


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	_gs = root.get_node("GameState")
	_db = root.get_node("GameDB")
	_gs.autosave_enabled = false
	_gs.save_path = "user://test_old_grudges.save"
	_gs.settings_path = "user://test_settings.cfg"
	_grudges = load("res://scripts/sim/Grudges.gd")
	_opinion = load("res://scripts/sim/Opinion.gd")
	_deck = load("res://scripts/sim/StoryDeck.gd")
	_engine = load("res://scripts/sim/StoryEngine.gd")
	_stories = load("res://scripts/state/ClubStories.gd")
	_promises = load("res://scripts/sim/Promises.gd")
	_captaincy = load("res://scripts/sim/Captaincy.gd")
	_t("_test_cards_are_valid")
	_t("_test_reasons_still_written")
	_t("_test_broken_word")
	_t("_test_captaincy")
	_t("_test_missed_final")
	_t("_test_only_what_is_on_the_record")
	_t("_test_when_words")
	_t("_test_choices_do_what_they_say")
	_t("_test_dealt_when_true_and_once")
	_t("_test_never_dealt_without_a_mark")
	_t("_test_marks_survive_a_save")
	_gs.replay_seed = 0
	print(Ran.line("Old grudges", self))
	for f in _failures:
		print("FAIL: ", f)
	quit(0 if _failures.is_empty() else 1)


## A fresh season at Fremantle, seven rounds in.
func _season() -> void:
	_gs.replay_seed = 2031
	_gs.reset()
	_gs.start_season("FRE", _db.club_list("FRE"))
	_gs.season.round_index = 6
	_gs.last_label = "Round 6"


## A promised senior game that never came, through the promise ledger.
func _break_word(p: Dictionary) -> void:
	var o: Dictionary = _promises.card_made(_gs, p, {"op": "promise", "kind": "senior_game", "weeks": 2})
	o["by"] = _gs.story_week()
	_promises.check_open(_gs, null)


## The armband taken off the captain mid-season, through the captaincy screen's
## own call, and given to the best leader left; the old captain stays in the
## group. Returns [the old captain's id, the new one's].
func _strip_captain() -> Array:
	var cap := str(_captaincy.ids(_gs.captaincy_record("FRE"), "captain")[0])
	var to := {}
	for q in _gs.my_list:
		if str(q["id"]) != cap and (to.is_empty() or Leadership.of(q) > Leadership.of(to)):
			to = q
	var done: Dictionary = _gs.set_captaincy([{"id": str(to["id"]), "role": "captain"}, {"id": cap, "role": "vice"}])
	_check(bool(done.get("ok", false)), "the armband moves")
	return [cap, str(to["id"])]


## A story card's choice made on player `p`, as the hub makes it.
func _choose(id: String, p: Dictionary, key: String) -> void:
	var card: Dictionary = _stories.card_for(_gs, id, p)
	for i in (card["options"] as Array).size():
		if str(card["options"][i]["key"]) == key:
			_stories.apply_choice(_gs, card, i)
			_engine.record_choice(_gs.story, card, i, _gs.story_week())
			return
	_check(false, "%s has the choice %s" % [id, key])


func _facts(p: Dictionary) -> Dictionary:
	return _grudges.facts(_gs.relations, str(p["id"]), int(_gs.season_year))


func _opinion_of(p: Dictionary) -> int:
	return _opinion.opinion(_opinion.value(_gs.relations, _opinion.player_key(str(p["id"]))))


func _test_cards_are_valid() -> void:
	var deck: Array = _deck.all()
	_check(_deck.validate(deck).is_empty(), "the whole deck is valid (%s)" % str(_deck.validate(deck)))
	for id in CARDS:
		var t: Dictionary = _deck.by_id(deck, id)
		_check(not t.is_empty(), "%s is in the deck" % id)
		_check(CopyRules.check(JSON.stringify([t.get("title"), t.get("text")]).replace("_", " ")).is_empty(), "%s keeps the copy rules" % id)


func _test_reasons_still_written() -> void:
	var text := ""
	for path in SOURCES:
		text += FileAccess.get_file_as_string(path)
	for kind in _grudges.KINDS:
		for open in _grudges.KINDS[kind]:
			_check(text.contains("\"" + str(open)), "the game still writes the reason '%s'" % open)
	_check(not _opinion.def(_grudges.LEFT_OUT_MARK).is_empty(), "the left out of a final mark exists")


func _test_broken_word() -> void:
	_season()
	var p: Dictionary = _gs.my_list[34]
	_break_word(p)
	_check(int(_facts(p)["old_word_ago"]) == 0, "nothing to bring up in the same season")
	_gs.season_year += 2
	var f := _facts(p)
	_check(int(f["old_word_ago"]) == 2 and int(f["old_word_year"]) == int(_gs.season_year) - 2, "two seasons on he has it, with its year")
	_check(str(f["old_word_did"]) == "promised him a senior game and it didn't come", "in the record's own words (%s)" % f["old_word_did"])
	var card: Dictionary = _stories.card_for(_gs, "grudge_broken_word", p)
	_check(str(card["text"]).contains("Round 6, %d. You promised him a senior game" % (int(_gs.season_year) - 2)), "the card names the round and year (%s)" % card["text"])
	for why in ["You promised him a game and left him out", "You broke your word on his run of games", "You promised him games in his new position and left him out"]:
		var rel := {}
		_opinion.change(rel, "p:x", -8, why, 2027, "Round 3")
		_check(str(_grudges.facts(rel, "x", 2028)["old_word_did"]) == why.trim_prefix("You "), "read back: %s" % why)


func _test_captaincy() -> void:
	_season()
	var ids := _strip_captain()
	var p: Dictionary = _gs.list_player(str(ids[0]))
	_gs.season_year += 1
	_check(str(_facts(p)["old_captaincy_did"]) == "took the armband off him", "the old captain has it (%s, %s)" % [ids, _gs.relations.get("p:" + str(ids[0]))])
	var card: Dictionary = _stories.card_for(_gs, "grudge_captaincy", p)
	var now: String = _db.player_display_name(_gs.list_player(str(ids[1])))
	_check(str(card["text"]).contains(now + " leads the side now"), "the card names today's captain (%s)" % card["text"])
	var bare: Dictionary = _stories.card_for(_gs, "grudge_captaincy", p, {"captain_name": ""})
	_check(not str(bare["text"]).contains("leads the side"), "with nobody captain it names nobody (%s)" % bare["text"])
	var rel := {}
	_opinion.change(rel, "p:x", -2, "You passed him over for the captaincy", 2027, "Pre-season")
	_check(str(_grudges.facts(rel, "x", 2028)["old_captaincy_did"]) == "passed him over for the captaincy", "a man passed over has it too")


func _test_missed_final() -> void:
	for pair in [["selection_finals_experience", "stick"], ["finals_fitness_test", "out"], ["gf_racing_the_clock", "stay"]]:
		_season()
		var p: Dictionary = _gs.my_list[4]
		_choose(str(pair[0]), p, str(pair[1]))
		_gs.season_year += 1
		_check(int(_facts(p)["old_final_ago"]) == 1, "%s leaves him something to bring up" % pair[0])
	var rel := {}
	_opinion.add(rel, "p:x", _grudges.LEFT_OUT_MARK, 2027, "Semi Final", "FRE")
	_check(str(_grudges.facts(rel, "x", 2028)["old_final_did"]) == "left him out of a final", "so does a final played without him")
	for i in 60:
		_opinion.fade_round(rel)
	_check(int(_grudges.facts(rel, "x", 2028)["old_final_ago"]) == 0, "until that mark has faded")


func _test_only_what_is_on_the_record() -> void:
	var rel := {}
	_check(int(_grudges.facts(rel, "x", 2030)["old_word_ago"]) == 0, "an empty record brings nothing up")
	_opinion.change(rel, "p:x", -10, "You asked him to play while his dad was in hospital", 2027, "Round 3")
	_opinion.change(rel, "p:x", 8, "You promised him a game and he played", 2027, "Round 4")
	var f: Dictionary = _grudges.facts(rel, "x", 2030)
	for kind in _grudges.KINDS:
		_check(int(f["old_%s_ago" % kind]) == 0, "a private mark or a good one is never a grudge (%s)" % kind)
	_opinion.change(rel, "p:x", -8, "You promised him a game and left him out", 2027, "Round 5")
	_opinion.change(rel, "p:x", -8, "You broke your word on his run of games", 2029, "Round 9")
	_check(int(_grudges.facts(rel, "x", 2030)["old_word_year"]) == 2029, "the newest one is the one he raises")


func _test_when_words() -> void:
	_check(_grudges.when_words("Round 5", 2027) == "Round 5, 2027", "a round")
	_check(_grudges.when_words("Opening Round", 2027) == "Opening Round, 2027", "Opening Round")
	_check(_grudges.when_words("Pre-season", 2027) == "the 2027 pre-season", "the pre-season")
	_check(_grudges.when_words("Preliminary Final", 2027) == "the 2027 finals", "a final")
	_check(_grudges.when_words("", 2027) == "2027", "an unknown week is only its year")


func _test_choices_do_what_they_say() -> void:
	_season()
	var p: Dictionary = _gs.my_list[34]
	_break_word(p)
	_gs.season_year += 1
	var before := _opinion_of(p)
	var auth: int = _promises.authority(_gs)
	_choose("grudge_broken_word", p, "own")
	_check(_opinion_of(p) > before and _promises.authority(_gs) == auth - 2, "owning up: his opinion rises, Authority falls 2")
	var own := _opinion_of(p)
	_choose("grudge_broken_word", p, "earn")
	_check(_opinion_of(p) < own and _promises.authority(_gs) == auth, "telling him to earn it: his opinion falls, Authority rises 2")
	_choose("grudge_broken_word", p, "game")
	_check(p.has("expects_game"), "giving him his game puts a real promise on him")
	_check(not _opinion.mods(_gs.relations, _opinion.player_key(str(p["id"]))).any(func(m): return str(m["k"]).begins_with("card:")),
			"all of it lasts: none of it is a fading mark")
	for id in CARDS:
		for c in _deck.by_id(_deck.all(), id)["choices"]:
			var lines := "\n".join(_engine.stakes_lines(c["effects"], _stories.card_for(_gs, id, p)["facts"]))
			_check(lines.contains(_engine.GAIN_MARK) and lines.contains(_engine.COST_MARK), "%s/%s states a gain and a consequence" % [id, c["key"]])


## The weeks of the season `phase` could deal in, each drawn from the real deck.
## Returns {card id: times dealt}, answering every grudge card with its last choice.
func _deal_season(phase: String) -> Dictionary:
	var seen := {}
	# The players' facts once a season (nothing here changes them week to week).
	var ctx: Dictionary = _stories.context(_gs, phase)
	for w in (range(1, 24) if phase == "regular" else range(25, 29)):
		ctx["week"] = w
		ctx["club"]["round"] = w
		if phase == "finals":
			ctx["club"]["finals_week"] = w - 23
		for c in _engine.pick_week(_deck.all(), ctx, _gs.story):
			var id := str(c["tid"])
			seen[id] = int(seen.get(id, 0)) + 1
			if CARDS.has(id):
				_engine.record_choice(_gs.story, c, (c["options"] as Array).size() - 1, int(c["week"]))
	return seen


func _test_dealt_when_true_and_once() -> void:
	_season()
	var side := {}
	for line in _gs.current_side().values():
		for id in line:
			side[str(id)] = true
	var out: Array = _gs.my_list.filter(func(q): return not side.has(str(q["id"])) and int(q.get("injury_weeks", 0)) <= 0)
	_check(out.size() >= 2, "two fit men are out of the side")
	_break_word(out[0])
	_choose("selection_finals_experience", out[1], "stick")
	var cap: Dictionary = _gs.list_player(str(_strip_captain()[0]))
	_gs.season_year += 1
	_engine.new_season(_gs.story)
	cap["contract_years"] = 1
	var reg := _deal_season("regular")
	_check(int(reg.get("grudge_broken_word", 0)) == 1, "the broken promise comes up once (%s)" % str(reg))
	_check(int(reg.get("grudge_captaincy", 0)) == 1, "the captaincy comes up once")
	_check(not reg.has("grudge_left_out_of_final"), "the missed final waits for finals")
	_check(int(_deal_season("finals").get("grudge_left_out_of_final", 0)) == 1, "and comes up once there")
	_gs.season_year += 1
	_engine.new_season(_gs.story)
	var again := _deal_season("regular")
	_check(not CARDS.any(func(id): return again.has(id)), "answered, none of them comes back the next season (%s)" % str(again))


func _test_never_dealt_without_a_mark() -> void:
	_season()
	_gs.season_year += 1
	var reg := _deal_season("regular")
	var fin := _deal_season("finals")
	_check(reg.size() > 5, "the season deals its other cards (%d kinds)" % reg.size())
	for id in CARDS:
		_check(not reg.has(id) and not fin.has(id), "%s never comes with nothing on the record" % id)


func _test_marks_survive_a_save() -> void:
	_season()
	var p: Dictionary = _gs.my_list[34]
	_break_word(p)
	_gs.season_year += 1
	var was := _facts(p)
	_gs.relations = JSON.parse_string(JSON.stringify(_gs.relations))
	_check(int(was["old_word_ago"]) == 1 and _facts(p) == was, "read the same after a save and a load")


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
		push_error(message)


## Runs one test function; it must make at least one check (tests/functions_ran.gd).
const Ran := preload("res://tests/functions_ran.gd")
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)
