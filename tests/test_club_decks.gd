extends RefCounted
## Each club's own deck of event cards (TODO row 157): about 25 cards for every
## club, the Brisbane Bears, Fitzroy, Tasmania and Canberra included; each card
## valid, every choice with a gain and a cost, drawn only for its own club, a
## controversy only with the switch on, and every choice playable. Run through
## tests/run_club_decks_tests.gd.

var failures: Array[String] = []
var checks := 0

const SUITE_SEED := 157
## "25ish cards for each club" (director 2026-11-11).
## Adelaide gave its homesick card to the shared one (family_homesick, Card Pass 1).
const DECK_MIN := 22
const DECK_MAX := 28


func run() -> void:
	failures.clear()
	checks = 0
	GameState.replay_seed = SUITE_SEED
	GameDB.reload()
	StoryDeck.reload()
	_t("_test_every_club_has_its_deck")
	_t("_test_cards_are_valid")
	_t("_test_every_choice_has_gain_and_cost")
	_t("_test_era_agnostic")
	_t("_test_drawn_for_its_club_only")
	_t("_test_controversy_switch")
	_t("_test_bears_draw_their_own_deck")
	_t("_test_odds_roll")
	_t("_test_every_choice_plays")
	_t("_test_shared_kid_cards")
	_t("_test_shared_cards_play")
	_t("_test_captaincy_loser")
	_t("_test_staff_named_on_their_cards")
	print(Ran.line("Club decks", self))


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)

## Runs one test function; it must make at least one check (tests/functions_ran.gd).
const Ran := preload("res://tests/functions_ran.gd")
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func _deck(code: String) -> Array:
	return StoryDeck.load_file("%s%s.json" % [StoryDeck.CLUBS_DIR, code.to_lower()])


func _test_every_club_has_its_deck() -> void:
	for code in StoryDeck.CLUB_DECKS:
		var deck := _deck(str(code))
		# A shared card in the club's own words still counts as one of its cards
		# (the nights out and the kid cards merged in row 214).
		var own := deck.size() + StoryDeck.all().filter(
				func(t): return (t.get("club_variants", {}) as Dictionary).has(str(code))).size()
		_check(own >= DECK_MIN and own <= DECK_MAX,
				"%s has about 25 cards in its own words (%d)" % [code, own])
		for t in deck:
			_check(str(t.get("club", "")) == str(code), "%s is in %s's file and names that deck" % [t["id"], code])
			_check(str(t["id"]).begins_with(str(code).to_lower() + "_"), "%s's id starts with its deck" % t["id"])
	# Every club the game can field, past and future, has a deck.
	for code in GameDB.CLUB_ORDER + GameDB.PAST_CLUBS.keys():
		_check(StoryDeck.CLUB_DECKS.has(ClubStories.deck_code(str(code))), "%s has a deck" % code)


func _test_cards_are_valid() -> void:
	var errs := StoryDeck.validate(StoryDeck.all())
	_check(errs.is_empty(), "Every card, club decks included, passes the deck checks: %s" % "; ".join(PackedStringArray(errs)))
	# The checks catch a club card's own faults.
	var bad := StoryDeck.normalise({"id": "x_bad", "club": "XYZ", "category": "board", "title": ["t"], "text": ["t"],
			"choices": [{"key": "a", "label": "A", "effects": [{"op": "odds", "chance": 99, "hit": [{"op": "board", "d": 2}]}]},
				{"key": "b", "label": "B", "effects": [{"op": "odds", "chance": 50, "hit": [{"op": "odds", "chance": 50}]}]}]})
	var said := " ".join(PackedStringArray(StoryDeck.validate([bad])))
	_check(said.contains("unknown club deck"), "An unknown deck is caught: %s" % said)
	_check(said.contains("odds of 99"), "Odds outside 5..95 are caught")
	_check(said.contains("cannot roll"), "A roll inside a roll is caught")


## Every option carries a positive and a negative (bible, principle 4), from
## its own effects, as the card prints them.
func _test_every_choice_has_gain_and_cost() -> void:
	for t in StoryDeck.club_decks():
		for c in t["choices"]:
			var lines := StoryEngine.stakes_lines(c.get("effects", []), {})
			var joined := "\n".join(lines)
			# A bonding card's small choice is a gain alone (rule 69a: "a small
			# choice (gain only) and a big choice (gain plus a cost)").
			var gain_only_ok := (t.get("phase", []) as Array).has("bonding")
			_check(joined.contains(StoryEngine.GAIN_MARK) and (gain_only_ok or joined.contains(StoryEngine.COST_MARK)),
					"%s/%s states a gain and a cost: %s" % [t["id"], c["key"], joined])


## No club card depends on a year (director 2026-11-11: "club decks should be era agnostic").
func _test_era_agnostic() -> void:
	var year := RegEx.create_from_string("\\b(19|20)\\d\\d\\b")
	for t in StoryDeck.club_decks():
		var words := " ".join(PackedStringArray(t["title"] + t["text"]))
		for c in t["choices"]:
			words += " %s %s" % [c.get("label", ""), c.get("result", "")]
		_check(year.search(words) == null, "%s names no year" % t["id"])
		_check(not (t.get("when", {}) as Dictionary).has("year") and not (t.get("when", {}) as Dictionary).has("year_min")
				and not (t.get("when", {}) as Dictionary).has("year_max"), "%s waits for no year" % t["id"])


func _ctx(deck: String, controversies := 1) -> Dictionary:
	# Seated staff, as a real club has (Council.ensure seats the office): cards that name a seat need him.
	var seated := {"high_performance": {"name": "Sam Hale", "role": "head of high performance"},
			"list_manager": {"name": "Rob Kerr", "role": "list manager"},
			"fwd_coach": {"name": "Joe Pratt", "role": "forwards coach"}}
	return {"seed": 1, "year": 2026, "week": 5, "phase": "regular",
			"club": {"club_deck": deck, "opp_deck": "", "controversies": controversies, "round": 5,
				"advisors": seated}, "players": []}


func _can_draw(t: Dictionary, ctx: Dictionary) -> bool:
	var rng := RandomNumberGenerator.new()
	var subj := StoryEngine.eligible_subject(t, ctx, StoryEngine.new_state(), 100, rng)
	return not subj.is_empty()


func _plain(code: String) -> Dictionary:
	for t in _deck(code):
		if (t.get("when", {}) as Dictionary).is_empty() and not bool(t.get("controversy", false)) \
				and str(t["subject"].get("kind", "club")) == "club" and (t["phase"] as Array).has("regular"):
			return t
	return {}


func _test_drawn_for_its_club_only() -> void:
	for code in StoryDeck.CLUB_DECKS:
		var t := _plain(str(code))
		_check(not t.is_empty(), "%s has a plain regular-season club card" % code)
		if t.is_empty():
			continue
		_check(_can_draw(t, _ctx(str(code))), "%s comes up for %s" % [t["id"], code])
		var other := "GEE" if str(code) != "GEE" else "HAW"
		_check(not _can_draw(t, _ctx(other)), "%s never comes up for %s" % [t["id"], other])


func _test_controversy_switch() -> void:
	var n := 0
	for t in StoryDeck.club_decks():
		if not bool(t.get("controversy", false)) or not (t["phase"] as Array).has("regular") \
				or not (t.get("when", {}) as Dictionary).is_empty() or str(t["subject"].get("kind", "club")) != "club":
			continue
		n += 1
		_check(_can_draw(t, _ctx(str(t["club"]), 1)), "%s comes up with Controversies on" % t["id"])
		_check(not _can_draw(t, _ctx(str(t["club"]), 0)), "%s never comes up with Controversies off" % t["id"])
	_check(n > 0, "Some club cards sit behind the Controversies switch (%d)" % n)
	# A shared card merged from club cards keeps their switch (the nights out, row 214).
	var night := StoryDeck.by_id(StoryDeck.all(), "discipline_night_out")
	_check(_can_draw(night, _ctx("HAW", 1)), "The shared night out comes up for any club with Controversies on")
	_check(not _can_draw(night, _ctx("HAW", 0)), "The shared night out never comes up with Controversies off")
	var mad := StoryDeck.by_id(StoryDeck.all(), "discipline_mad_monday")
	var end_on := _ctx("HAW", 1)
	end_on["phase"] = "season_end"
	var end_off := _ctx("HAW", 0)
	end_off["phase"] = "season_end"
	_check(_can_draw(mad, end_on), "Mad Monday comes up at the season's end with Controversies on")
	_check(not _can_draw(mad, end_off), "Mad Monday never comes up with Controversies off")


## The Brisbane club draws the Bears' deck while it plays as the Bears, the Lions' after.
func _test_bears_draw_their_own_deck() -> void:
	GameDB.apply_era(1993)
	_check(ClubStories.deck_code("BRL") == "BRB", "Brisbane in 1993 draws the Bears' deck (%s)" % ClubStories.deck_code("BRL"))
	_check(ClubStories.deck_code("BRB") == "BRB", "The Bears' own code draws the Bears' deck")
	GameDB.apply_era(2026)
	_check(ClubStories.deck_code("BRL") == "BRL", "Brisbane in 2026 draws the Lions' deck")
	_check(ClubStories.deck_code("FOO") == "WBD", "Footscray draws the Bulldogs' deck")
	_check(ClubStories.deck_code("FIT") == "FIT", "Fitzroy draws its own deck")


## A rolled outcome says its odds both ways, and lands one way, the same way for the same save.
func _test_odds_roll() -> void:
	var e := {"op": "odds", "chance": 60, "hit": [{"op": "board", "d": 4}], "miss": [{"op": "board", "d": -3}]}
	var lines := "\n".join(StoryEngine.stakes_lines([e], {}))
	_check(lines.contains("60% chance") and lines.contains("40% chance"), "The roll prints both odds: %s" % lines)
	_check(lines.contains(StoryEngine.GAIN_MARK) and lines.contains(StoryEngine.COST_MARK), "The roll is a gain one way and a cost the other")
	GameState.reset()
	GameState.replay_seed = SUITE_SEED
	GameState.start_season("GEE", GameDB.club_list("GEE"))
	var facts := {"_tid": "odds_test", "year": 2026, "round": 3}
	var before := GameState.board_confidence()
	ClubStories._apply(GameState, e, {}, facts, {})
	var moved := GameState.board_confidence() - before
	_check(moved == 4 or moved == -3, "The roll lands one way (%d)" % moved)
	var again := GameState.board_confidence()
	ClubStories._apply(GameState, e, {}, facts, {})
	_check(GameState.board_confidence() - again == moved, "The same save rolls the same way")
	var rolls := 0
	for t in StoryDeck.club_decks():
		for c in t["choices"]:
			for ef in c.get("effects", []):
				if str(ef.get("op", "")) == "odds":
					rolls += 1
	_check(rolls > 0, "Club cards roll odds where the draft named them (%d)" % rolls)


## Every choice of every club card plays through the game without a fault.
func _test_every_choice_plays() -> void:
	GameState.reset()
	GameState.replay_seed = SUITE_SEED
	GameState.start_season("GEE", GameDB.club_list("GEE"))
	var p: Dictionary = GameState.my_list[3]
	for t in StoryDeck.club_decks():
		var player := str(t["subject"].get("kind", "club")) == "player"
		for i in range((t["choices"] as Array).size()):
			var card := GameState.story_card(str(t["id"]), p if player else {})
			_check(not card.is_empty(), "%s builds" % t["id"])
			if card.is_empty():
				break
			var shown := "%s %s" % [card["title"], card["text"]]
			_check(not shown.contains("{"), "%s fills every placeholder: %s" % [t["id"], shown])
			for o in card["options"]:
				_check(not str(o["detail"]).contains("{") and str(o["detail"]) != "",
						"%s/%s says what it does: %s" % [t["id"], o["key"], o["detail"]])
			GameState.week_event = card
			var out = GameState.resolve_week_event(i)
			_check(str(out) != "" and not str(out).contains("{"), "%s/%d plays: %s" % [t["id"], i, str(out)])


## The pick-the-kid look-alikes became shared cards (row 214, director 2026-12-06:
## "Two shared cards + 4 apart", the man in his spot "found by position").
func _test_shared_kid_cards() -> void:
	var gone := ["brb_reserves_flying", "car_reserves_standout", "col_vfl_magpies", "fre_kid_or_the_incumbent",
			"ric_reserves_promotion", "wbd_little_midfielder", "brl_local_kid", "fit_kid_from_inner_north",
			"gcs_grown_on_the_coast", "gws_debut_out_west", "car_number_one_pick", "tas_academy_kid"]
	for t in StoryDeck.club_decks():
		_check(not (str(t["id"]) in gone), "%s is now a shared card, not a club one" % t["id"])
	# The man in his spot: the best selected player in his position rated above him.
	var kid := {"id": "k", "pos": "MID", "overall": 60, "selected": false, "fit": true}
	var players := [kid,
		{"id": "a", "pos": "MID", "overall": 70, "selected": true, "fit": true},
		{"id": "b", "pos": "MID", "overall": 75, "selected": true, "fit": true},
		{"id": "c", "pos": "FWD", "overall": 90, "selected": true, "fit": true},
		{"id": "d", "pos": "MID", "overall": 80, "selected": false, "fit": true}]
	var story := StoryEngine.new_state()
	_check(StoryEngine.spot_holder(kid, players, {}, story) == "b",
			"The man in his spot is the best selected midfielder rated above him")
	var star := kid.duplicate()
	star["overall"] = 85
	_check(StoryEngine.spot_holder(star, players, {}, story) == "",
			"Nobody holds the spot of a man rated above every selected player in his position")
	var reserves := StoryDeck.by_id(StoryDeck.all(), "selection_reserves_form")
	var no_rival := {"id": "k", "name": "Kid Jones", "first": "Kid", "pos": "RUC", "overall": 60, "selected": false, "fit": true}
	_check(StoryEngine.actor_b_facts(reserves, no_rival, players, "", story).is_empty(),
			"With no man in his spot, the reserves card doesn't come")
	# Each club's words over the shared card, by what is true of him.
	var subj := {"id": "k", "name": "Kid Jones", "first": "Kid", "age": 25.0, "games": 3}
	subj.merge(StoryEngine.actor_b_facts(reserves, kid.merged({"name": "Kid Jones", "first": "Kid"}), players.map(
			func(q): return q.merged({"name": "Big Smith", "first": "Big"})), "", story), true)
	_check(str(subj.get("_b_id", "")) == "b", "The reserves card names the man in his spot")
	var rng := RandomNumberGenerator.new()
	var car_old := StoryEngine.build([], reserves, subj, {"club_deck": "CAR"}, rng, 5)
	var young := subj.duplicate()
	young["age"] = 20.0
	var car_young := StoryEngine.build([], reserves, young, {"club_deck": "CAR"}, rng, 5)
	_check(str(car_old["text"]) != str(car_young["text"]), "Carlton's mature-age words are for a mature-age man only")
	var haw := StoryEngine.build([], reserves, subj, {"club_deck": "HAW"}, rng, 5)
	_check(str(haw["text"]).contains("Big Smith"), "The shared words name the man in his spot")
	var labels := (haw["options"] as Array).map(func(o): return str(o["label"]))
	_check(labels == ["Pick him this week", "Make him wait"], "Every club gets both choices (%s)" % str(labels))
	# A club's words that are only true of some men read only for them.
	var made_up := subj.merged({"age": 19.0, "games": 0, "real_named": false}, true)
	var real := subj.merged({"age": 26.0, "games": 40, "real_named": true}, true)
	var fre_kid := StoryEngine.build([], reserves, made_up, {"club_deck": "FRE"}, rng, 5)
	var fre_man := StoryEngine.build([], reserves, real, {"club_deck": "FRE"}, rng, 5)
	_check(str(fre_kid["title"]).contains("kid") and not str(fre_man["title"]).contains("kid"),
			"Fremantle calls him a kid only when he is one (%s / %s)" % [fre_kid["title"], fre_man["title"]])
	var locals := StoryDeck.by_id(StoryDeck.all(), "selection_locals_kid")
	var gws_new := StoryEngine.build([], locals, made_up, {"club_deck": "GWS"}, rng, 5)
	var gws_old := StoryEngine.build([], locals, real, {"club_deck": "GWS"}, rng, 5)
	_check(str(gws_new["title"]).contains("debut") and not str(gws_old["title"]).contains("debut"),
			"The Giants talk of a debut only for a man yet to play (%s / %s)" % [gws_new["title"], gws_old["title"]])
	var gcs_real := StoryEngine.build([], locals, real, {"club_deck": "GCS"}, rng, 5)
	var gcs_made := StoryEngine.build([], locals, made_up, {"club_deck": "GCS"}, rng, 5)
	_check(not ("%s %s" % [gcs_real["title"], gcs_real["text"]]).contains("ome-grown")
			and not str(gcs_real["title"]).contains("Grown"), "No real player gets an invented Gold Coast upbringing")
	_check(str(gcs_made["text"]).contains("home-grown") and str(gcs_made["title"]) == "Grown on the Coast",
			"A made-up Suns kid is the home-grown story (%s)" % gcs_made["title"])
	var prize := StoryDeck.by_id(StoryDeck.all(), "selection_prize_kid")
	var tas_real := StoryEngine.build([], prize, real, {"club_deck": "TAS"}, rng, 5)
	var tas_made := StoryEngine.build([], prize, made_up, {"club_deck": "TAS"}, rng, 5)
	_check(not ("%s %s" % [tas_real["title"], tas_real["text"]]).contains("academy")
			and str(tas_real["title"]) != "The island's kid", "No real player gets an invented Tasmanian academy story")
	_check(str(tas_made["text"]).contains("academy"), "A made-up Tasmanian kid comes out of the academy")


## The shared cards merged from club cards (row 214) play through the game, and
## every club's own words on them fill every name.
func _test_shared_cards_play() -> void:
	GameState.reset()
	GameState.replay_seed = SUITE_SEED
	GameState.start_season("GEE", GameDB.club_list("GEE"))
	var ctx := ClubStories.context(GameState, "")
	StoryEngine.ensure(GameState.story)
	var kid := {}
	for f in ctx["players"]:
		if not bool(f.get("selected", false)) and StoryEngine.spot_holder(f, ctx["players"], {"fit": true}, GameState.story) != "":
			kid = GameState.list_player(str(f["id"]))
			break
	_check(not kid.is_empty(), "Someone on the list has a man in his spot")
	var rival := ""
	for f in ctx["players"]:
		if str(f["id"]) == str(kid.get("id", "")):
			rival = StoryEngine.spot_holder(f, ctx["players"], {"fit": true}, GameState.story)
	# What each choice must move (director 2026-12-06): a public fine or a ban = Authority +1,
	# in-house = Respect +1; picking the kid makes him and the man in his spot rivals;
	# "Tell him he's next" is a senior-game promise. "We play to win every week" = Respect +1;
	# promising finals goes on the promise record.
	var standing := {"fine": [0, 1], "inhouse": [1, 0], "ban": [0, 1], "win": [1, 0], "best": [1, 0]}
	for id in ["discipline_night_out", "discipline_mad_monday", "selection_reserves_form", "selection_locals_kid",
			"selection_prize_kid", "board_losing_for_a_pick", "media_tanking_whispers", "members_promise_finals",
			"board_promise_finals_next_year"]:
		var t := StoryDeck.by_id(StoryDeck.all(), id)
		_check(not t.is_empty(), "%s is a shared card" % id)
		if t.is_empty():
			continue
		var player := str(t["subject"].get("kind", "club")) == "player"
		for i in range((t["choices"] as Array).size()):
			var card := GameState.story_card(id, kid if player else {})
			_check(not card.is_empty(), "%s builds" % id)
			if card.is_empty():
				break
			_check(not ("%s %s" % [card["title"], card["text"]]).contains("{"), "%s fills every name: %s" % [id, card["text"]])
			var key := str(card["options"][i]["key"])
			if key in ["pick", "start"]:
				# An earlier card's pick already made them rivals: clear it so this choice has to.
				Bonds.sever(Bonds.ensure(GameState.bonds), str(kid["id"]), rival)
			var r0 := Promises.respect(GameState)
			var a0 := Promises.authority(GameState)
			GameState.week_event = card
			var out = GameState.resolve_week_event(i)
			_check(str(out) != "" and not str(out).contains("{"), "%s/%d plays: %s" % [id, i, str(out)])
			var want: Array = [0, 0] if player else standing.get(key, [0, 0])
			if key == "next":
				# A promise made to a player moves the standing by the promise rule (Promises.MADE);
				# one to the board or the members moves it only when kept or broken.
				want = [int(Promises.MADE[0]), int(Promises.MADE[1])]
			var moved := [Promises.respect(GameState) - r0, Promises.authority(GameState) - a0]
			_check(moved == want, "%s/%s moves Respect and Authority by %s (%s)" % [id, key, str(want), str(moved)])
			if key in ["pick", "start"]:
				var rivals := GameState.bond_ties(str(kid["id"])).filter(
						func(b): return str(b["id"]) == rival and str(b["kind"]) == "rival")
				_check(not rivals.is_empty(), "%s/%s makes him and the man in his spot rivals" % [id, key])
			if key == "next":
				var told := Promises.open(GameState).filter(
						func(o): return str(o.get("k", "")) == "senior_game" and str(o.get("who", "")) == str(kid["id"]))
				_check(not told.is_empty(), "%s/next promises him a senior game" % id)
			if key == "finals":
				var season := int(GameState.season_year) + (1 if id == "board_promise_finals_next_year" else 0)
				var fin := Promises.open(GameState).filter(
						func(o): return str(o.get("k", "")) == "finals" and int(o.get("season", 0)) == season)
				_check(not fin.is_empty(),
						"%s/finals puts finals in %d on the ledger" % [id, season])
		# Each club's words, built as that club would see them.
		var subj := {"kind": "club"}
		if player:
			subj = ClubStories.player_fact(GameState, kid, false, {}, 99, 0)
			subj.merge(StoryEngine.actor_b_facts(t, subj, ctx["players"], "", GameState.story), true)
		for code in (t.get("club_variants", {}) as Dictionary):
			var club: Dictionary = (ctx["club"] as Dictionary).duplicate()
			club["club_deck"] = str(code)
			var built := StoryEngine.build([], t, subj, club, RandomNumberGenerator.new(), 5)
			var words := "%s %s" % [built["title"], built["text"]]
			for o in built["options"]:
				words += " %s %s" % [o["label"], o["result"]]
			_check(not words.contains("{") and str(built["text"]) != "", "%s in %s's words fills every name: %s" % [id, code, words])


## The man who misses out on the captaincy thinks less of you, sized by his own
## temperament (director 2026-12-06: "Yes, sized by temperament").
func _test_captaincy_loser() -> void:
	var one_voice := StoryDeck.by_id(_deck("ADE"), "ade_one_voice_or_two")
	var captains_call := StoryDeck.by_id(_deck("GCS"), "gcs_captains_call")
	_check(not one_voice.is_empty() and not captains_call.is_empty(), "Both captaincy cards are in their decks")
	if one_voice.is_empty() or captains_call.is_empty():
		return
	var story := StoryEngine.new_state()
	var players := [
		{"id": "a", "name": "Al Ames", "first": "Al", "leadership": 90, "vice": false, "temper": {"dropped": 1.5}},
		{"id": "b", "name": "Bo Bell", "first": "Bo", "leadership": 80, "vice": true, "temper": {"dropped": 1.5}},
		{"id": "c", "name": "Cy Cole", "first": "Cy", "leadership": 40, "vice": false, "temper": {"dropped": 0.5}}]
	var other := StoryEngine.actor_b_facts(one_voice, players[0], players, "", story)
	_check(str(other.get("_b_id", "")) == "b", "The other leader is the next best leader (%s)" % str(other.get("_b_id", "")))
	# Two vice-captains: the Suns card names the senior one (the better leader).
	var two_vices: Array = players + [{"id": "e", "name": "Ed Earl", "first": "Ed", "leadership": 60, "vice": true, "temper": {}}]
	var vice := StoryEngine.actor_b_facts(captains_call, players[2], two_vices, "", story)
	_check(str(vice.get("_b_id", "")) == "b", "The Suns card names the senior vice-captain (%s)" % str(vice.get("_b_id", "")))
	# The young star is never already the captain or a vice-captain.
	var star_where: Dictionary = captains_call["subject"].get("where", {})
	_check(not StoryEngine.meets({"age": 21, "captain": true, "vice": false}, star_where, {})
			and not StoryEngine.meets({"age": 21, "captain": false, "vice": true}, star_where, {})
			and StoryEngine.meets({"age": 21, "captain": false, "vice": false}, star_where, {}),
			"The Suns card's young star holds no leadership post yet")
	# The facts come from the club's real captaincy.
	GameState.reset()
	GameState.replay_seed = SUITE_SEED
	GameState.start_season("GCS", GameDB.club_list("GCS"))
	var rec: Dictionary = GameState.captaincy_record("GCS")
	_check(not Captaincy.slots(rec).is_empty(), "The Suns have a captain and vice-captains at the start")
	for q in GameState.my_list:
		var f := ClubStories.player_fact(GameState, q, false, {}, 99, 0)
		var role := Captaincy.role_of(rec, str(q["id"]))
		_check(bool(f.get("captain", false)) == (role == "captain") and bool(f.get("vice", false)) == (role == "vice"),
				"%s's captain and vice facts match his post (%s)" % [str(q["id"]), role])
	# Each card's loser, sized as he feels it: a man who takes being passed over hard
	# (x1.5) loses 6, one who shrugs it off (x0.5) loses 2.
	var cases := [[one_voice, "one", "b", other, -6], [captains_call, "star", "b", vice, -6],
			[captains_call, "lifer", "subject", {}, -2]]
	for c in cases:
		var t: Dictionary = c[0]
		var choice: Dictionary = (t["choices"] as Array).filter(func(o): return str(o["key"]) == str(c[1]))[0]
		var moves := (choice["effects"] as Array).filter(
				func(e): return str(e["op"]) == "trust" and str(e.get("who", "subject")) == str(c[2]))
		_check(moves.size() == 1 and str(moves[0].get("temper", "")) == "dropped",
				"%s/%s: the man who misses out thinks less of you, by how he takes being passed over" % [t["id"], c[1]])
		if moves.size() != 1:
			continue
		var facts := {"temper": players[2]["temper"]}
		facts.merge((c[3] as Dictionary).get("_bind", {}), true)
		var d := StoryEngine.effect_d(moves[0], facts)
		_check(d == int(c[4]), "%s/%s sizes the loser's move by his temperament (%d, want %d)" % [t["id"], c[1], d, c[4]])


## The staff cards name your own staff member, and he wants what he would argue
## for (row 214, director 2026-12-06: "Name him, fix the 8 cards"). Each card's
## choice the words give him, against the agenda his job holds most often: no
## other choice suits it by Council.PITCH_MARGIN or more, so his signed line on
## the card never argues against his own words.
const STAFF_WANTS := {
	"ade_forty_degrees": "cut", "brb_travel_grind": "before", "brb_summer_heat": "dawn",
	"canb_frost_on_manuka": "inside", "car_open_training": "closed", "col_old_ground": "closed",
	"col_mcg_blockbuster": "fresh", "ess_carlton_week": "light", "fre_wafl_final": "standby",
	"fre_longest_flights": "early", "gcs_summer_heat": "dawn", "gee_rest_the_old_boys": "rest",
	"gws_summer_heat": "dawn", "nth_open_gates": "close", "stk_sand_at_sandringham": "walk",
	"stk_marching_in": "rooms", "syd_harbour_life": "beach", "tas_southerly": "in",
	"col_irish_rookie": "sign", "fre_the_ports_own_kid": "best", "gee_local_boy_or_best": "interstate",
	"gee_state_league_find": "mature", "gee_one_more_crack": "trade", "gws_academy_cold_war": "",
	"haw_win_now_trade": "trade", "mel_gaelic_trial": "sign", "pad_local_league_best": "pass",
	"pad_early_approach": "call", "stk_local_kid": "best", "syd_character_call": "take",
	"syd_wa_recruits": "wa", "tas_list_spots": "mature", "wbd_local_kid_trial": "reserves",
	"wbd_build_or_buy": "build", "wce_local_pick": "local", "wce_kimberley_scouting": "fund",
	"ess_mosquito_fleet": "tall",
}


func _test_staff_named_on_their_cards() -> void:
	var by_id := {}
	for t in StoryDeck.club_decks():
		by_id[str(t["id"])] = t
	var unnamed := []
	var against := []
	for id in STAFF_WANTS:
		var t: Dictionary = by_id.get(id, {})
		var seats: Array = t.get("advisors", [])
		var seat := str((seats[0] as Dictionary).get("seat", "")) if seats.size() == 1 else ""
		var text := " ".join(PackedStringArray(t.get("text", [])))
		if seat == "" or not text.contains("{%s_name}" % seat):
			unnamed.append(id)
			continue
		if str(STAFF_WANTS[id]) == "":
			continue
		var job := str(Council.SEAT_JOB[seat])
		var main := ""
		for k in Council.agendas():
			if main == "" or int(Council.agenda(k)["jobs"].get(job, 0)) > int(Council.agenda(main)["jobs"].get(job, 0)):
				main = k
		var want := 0
		var found := false
		for o in t["choices"]:
			if str(o["key"]) == str(STAFF_WANTS[id]):
				want = Council.suits(main, o.get("effects", []))
				found = true
		if not found:
			against.append("%s: no choice %s" % [id, STAFF_WANTS[id]])
			continue
		for o in t["choices"]:
			if Council.suits(main, o.get("effects", [])) - want >= Council.PITCH_MARGIN:
				against.append("%s: %s (%s) backs %s over %s" % [id, job, main, o["key"], STAFF_WANTS[id]])
	_check(unnamed.is_empty(), "Every staff card names its staff member's seat in its words: %s" % ", ".join(PackedStringArray(unnamed)))
	_check(against.is_empty(), "No named staff member's usual view argues against what the card says he wants: %s" % " | ".join(PackedStringArray(against)))
	# On a real game the card shows the man in the seat.
	GameState.reset()
	GameState.replay_seed = SUITE_SEED
	GameState.start_season("ADE", GameDB.club_list("ADE"))
	var seated: Dictionary = Council.advisor_seats(GameState)
	for id in ["ade_forty_degrees", "gee_state_league_find", "ess_mosquito_fleet"]:
		var seat := str((by_id[id]["advisors"][0] as Dictionary)["seat"])
		var card := GameState.story_card(id)
		var who := str((seated.get(seat, {}) as Dictionary).get("name", ""))
		_check(who != "" and str(card.get("text", "")).contains(who) and not str(card.get("text", "")).contains("{"),
				"%s names the %s, %s: %s" % [id, seat, who, card.get("text", "")])
		# And as the deck deals it in a week of its phase (Adelaide's own card).
		if str(by_id[id].get("club", "")) != "ADE":
			continue
		var ctx: Dictionary = ClubStories.context(GameState, "")
		ctx["phase"] = str((by_id[id]["phase"] as Array)[0])
		var rng := RandomNumberGenerator.new()
		var subj := StoryEngine.eligible_subject(by_id[id], ctx, StoryEngine.new_state(), GameState.story_week(), rng)
		var dealt := StoryEngine.build(StoryDeck.all(), by_id[id], subj, ctx["club"], rng, GameState.story_week()) if not subj.is_empty() else {}
		_check(str(dealt.get("text", "")).contains(who) and not str(dealt.get("text", "")).contains("{"),
				"%s as dealt names the %s, %s: %s" % [id, seat, who, dealt.get("text", "(not dealt)")])
