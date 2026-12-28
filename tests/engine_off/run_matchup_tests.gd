extends SceneTree
const Ovr := preload("res://tests/ovr.gd")
## godot --headless --path . --script tests/run_matchup_tests.gd
## Opponent facts (tests/test_matchup.gd), then the weekly hub on a phone:
## this week first, at most three facts, an obvious next action, the ladder at
## full height, and sensible states for a bye, a finished season and results.

const Tap := preload("res://tests/tap.gd")
const Hub := preload("res://tests/screens/hub.gd")
const Match := preload("res://tests/screens/match.gd")
const MatchPreview := preload("res://tests/screens/match_preview.gd")
const Press := preload("res://tests/screens/press.gd")
const SeasonReview := preload("res://tests/screens/season_review.gd")
const Sheets := preload("res://tests/screens/sheets.gd")
var _state: Node
var _checks := 0
var _failures: Array[String] = []
## Every season here is seeded: a clock seed plays a different league each run,
## so a check could pass or fail on the opponent it drew.
const SUITE_SEED := 2031


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	_state = root.get_node("GameState")
	_state.autosave_enabled = false
	# These tests drive the hub for other things: no club card opens over it.
	_state.event_sheets = false
	_state.save_path = "user://test_career.save"
	_state.settings_path = "user://test_matchup_settings.cfg"  # its own: other suites on the machine share test_settings.cfg
	# Return visits: the first-visit intros (FirstVisitIntro.gd) have their own suite.
	for key in load("res://scripts/ui/FirstVisitIntro.gd").TEXT:
		_state.set_setting("seen_%s_intro" % key, true)
	var script = load("res://tests/test_matchup.gd")
	if script == null or not script.can_instantiate():
		push_error("Could not load res://tests/test_matchup.gd")
		quit(1)
		return
	var suite = script.new()
	suite.run()
	_checks += suite.checks
	_failures.append_array(suite.failures)
	await _t("_test_hub_tests")
	await _t("_test_poster_ball")
	await _t("_test_hub_hero")
	await _t("_test_facts_without_options")
	_t("_test_no_ruck_tag")
	_t("_test_gate_odds")
	_t("_test_former_rules")
	await _t("_test_former_player")
	_t("_test_old_club_rules")
	await _t("_test_old_club_preview")
	await _t("_test_wide_hub_footer")
	await _t("_test_phone_footer_fits")
	await _t("_test_regular_bye")
	await _t("_test_finals_week_by_week")
	await _t("_test_finals_cup")
	await _t("_test_finals_status_paths")
	await _t("_test_finals_screen_each_era")
	await _t("_test_premiership_streamers")
	await _t("_test_coach_approach_card")
	await _t("_test_coach_approach_sheet")
	await _t("_test_season_wrap")
	await _t("_test_season_wrap_trades")
	await _t("_test_season_wrap_shared_name")
	await _t("_test_season_review_scrolls")
	await _t("_test_pre_match_scene")
	_t("_test_pre_match_captions")
	_t("_test_banner_scene_budget")
	_state.replay_seed = 0
	print(Ran.line("Matchup + hub", self, [suite]))
	quit(0 if _failures.is_empty() else 1)


## A fact's row on the results: the word it stands under, then what it says ("Next: Round 5 at Brisbane").
func _row_said(fact: Control) -> String:
	if fact == null:
		return "-"
	return "%s: %s" % [(fact.get_parent().get_child(0) as Label).text, (fact as Label).text]


func _test_hub_tests() -> void:
	var db = root.get_node("GameDB")
	_reset()
	_state.start_season("COL", db.club_list("COL"))
	for i in range(3):
		_state.advance()
	root.size = Vector2i(420, 860)
	var hub := await _open_hub()
	var week: Control = Hub.this_week(self, hub, true)
	_check(week != null, "The hub leads with this week")
	var opp: Label = Hub.poster_opponent(self, hub, true)
	var nxt: Dictionary = _state.my_next_opponent()
	_check(opp != null and opp.text.contains(db.club_name(str(nxt["code"]))), "The opponent is named at the top")
	var venue: Label = Hub.poster_venue(self, hub, true)
	# "at Adelaide" is the defect; "Adelaide Oval" is a ground (the Crows' own),
	# so the check looks for the word, not the club's name anywhere.
	_check(venue != null and venue.text.begins_with("Home · " if str(nxt["venue"]) == "home" else "Away · ")
			and not venue.text.contains("at " + db.club_name(str(nxt["code"]))),
			"Then where: home or away and the ground, not 'at' the opponent (%s)" % (venue.text if venue else "-"))
	var facts := Hub.facts(self, hub, true)
	_check(facts.size() <= 3, "At most three facts about them (%d)" % facts.size())
	var expected: Array = _state.opponent_facts(str(nxt["code"]))
	# How they play, after three games: at most two lines, words not numbers.
	var style: Array = _state.their_style(str(nxt["code"]))
	var style_ok := style.size() <= 2
	for t in style:
		if not (str(t).begins_with("They ") or str(t).begins_with("Their ")):
			style_ok = false
	_check(style_ok, "Their style reads as football (%s)" % " ".join(style))
	var any_style := false
	for c in _state.season.lists:
		if not _state.their_style(str(c)).is_empty():
			any_style = true
	_check(any_style, "After three rounds some sides have a style worth saying")
	var ppl_ok := true
	for f in _state.opponent_people(str(nxt["code"])):
		if not ["missing", "danger", "form"].has(str(f["key"])):
			ppl_ok = false
	_check(ppl_ok, "The people facts are people, not lines")
	_check(facts.size() == expected.size(), "The hub shows exactly the derived facts")
	var spot: Label = Hub.opp_place(self, hub, true)
	_check(spot != null and spot.text == _state.ordinal(_state.club_position(str(nxt["code"]))),
			"The poster says where they sit (%s)" % (spot.text if spot else "-"))
	# Each result in its own colour, letters kept: a W reads as a win. The two stand on the
	# poster, ours on the left.
	var kit = load("res://scripts/ui/UiKit.gd")
	for side in [["ours", 0, _state.my_club], ["theirs", 1, str(nxt["code"])]]:
		var streak: Node = Hub.poster_form(self, side[1], hub)
		var letters := ""
		var coloured := true
		for pill in (streak.get_children() if streak != null else []):
			var ch := str((pill.get_node("Letter") as Label).text)
			letters += ch
			var want: Color = kit.GOOD if ch == "W" else (kit.BAD if ch == "L" else kit.MUTED)
			var face := (pill as Control).get_theme_stylebox("panel") as StyleBoxFlat
			coloured = coloured and face.bg_color.is_equal_approx(kit.INK.lerp(want, 0.42))
		var info: Dictionary = _state.club_form_info(side[2])
		_check(streak != null and letters == str(info.get("last", "")) and letters != "",
				"The form line keeps the result letters (%s: %s)" % [side[0], letters])
		_check(coloured, "Wins, losses and draws each read in their own colour (%s: %s)" % [side[0], letters])
	var actions: Control = Hub.week_actions(self, hub, true)
	var play := _button(actions, "Play match")
	_check(play != null and play.size.y >= 44, "Play match sits in this week, thumb-sized")
	_check(_button(actions, "Pick the side") != null, "The side is one tap away from the matchup")
	var ladder: Control = Hub.ladder_section(self, hub, true)
	var clubs: int = _state.season.ladder.size()
	# A phone opens on the clubs round ours; the rest are a tap away, on the page itself.
	var near := Hub.whole_ladder(self, hub, true)
	_check(near != null and ladder != null and ladder.size.y < clubs * 16, "The ladder opens round our spot, the whole of it one tap away")
	if near != null:
		near.emit_signal("pressed")
		await _settle()
		_check(not near.is_visible_in_tree(), "Opened, the ladder has nothing more to open")
	_check(ladder != null and ladder.size.y >= clubs * 16, "The ladder gets its full height (%.0f px for %d clubs)" % [ladder.size.y if ladder else 0.0, clubs])
	var footer: Control = Hub.footer(self, hub, true)
	var viewport := Rect2(Vector2.ZERO, Vector2(root.size))
	_check(footer != null and viewport.grow(1).encloses(footer.get_global_rect()), "The footer stays on the phone")
	for b in hub.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and b.size.y < 44:
			_check(false, "Touch target too small: %s" % b.name)

	# Sim a round from the hub: the result says what it means and what's next.
	hub.call("_on_sim_round")
	await _settle()
	var moved := _row_said(Hub.ladder_move(self, hub, true))
	var place := "%s" % _state.ordinal(_state.my_position())
	_check(moved.begins_with("Ladder: ") and moved.ends_with(place), "The results say where you now sit (%s)" % moved)
	var upcoming := _row_said(Hub.next_fixture(self, hub, true))
	_check(upcoming.begins_with("Next: Round"), "The results say who is next (%s)" % upcoming)
	hub.queue_free()
	await _settle()

	# Your best player injured: the week says so.
	var best: Dictionary = _state.my_list[0]
	for p in _state.my_list:
		if int(Ovr.of(p)) > int(Ovr.of(best)):
			best = p
	best["injury_weeks"] = 2
	hub = await _open_hub()
	var note: Control = Hub.own_note(self, 0, hub, true)
	_check(note != null and _plain(note).contains("out injured"), "Your injured star is this week's news")
	best.erase("injury_weeks")
	hub.queue_free()
	await _settle()

	# Run the season out: no fixture, no facts, a clear next step every week.
	# One check per rule however many finals weeks you play, so the check count
	# does not hang on how the season falls. The rest of the home and away
	# season is skipped: only its finals weeks are visited.
	_to_finals()
	var guard := 0
	var weeks := 0
	var facts_bad := []
	var acts_bad := []
	while not _state.season.is_season_over() and guard < 40:
		_state.advance()
		guard += 1
		if _state.season.is_regular_done() and not _state.season.is_season_over():
			weeks += 1
			hub = await _open_hub()
			var status: String = _state.my_finals_status()
			var up := Hub.poster_opponent(self, hub, true) != null
			if not up and not Hub.facts(self, hub, true).is_empty():
				facts_bad.append(status)
			var acts: Control = Hub.week_actions(self, hub, true)
			if not (acts != null and acts.get_child_count() > 0):
				acts_bad.append(status)
			hub.queue_free()
			await _settle()
	_check(weeks > 0, "The finals weeks are visited (%d)" % weeks)
	_check(facts_bad.is_empty(), "No fixture, no facts (%s)" % str(facts_bad))
	_check(acts_bad.is_empty(), "Every finals week has a next action (%s)" % str(acts_bad))
	hub = await _open_hub()
	_check(_screen_text(hub).contains("Season complete"), "A finished season says so")
	_check(Hub.facts(self, hub, true).is_empty(), "No facts once the season is over")
	# A rival club's letter is answered first: the draft button follows it.
	var letter: bool = load("res://scripts/state/ClubMoves.gd").letter_open(_state)
	_check(letter or _button(Hub.week_actions(self, hub, true), "National Draft") != null,
			"The national draft is the next step")
	hub.queue_free()
	await _settle()


## A home-and-away bye (an odd club count rotates one) is a week off, not
## the end of the season: no "missed the finals" copy, no finals controls,
## and simming it plays one round and brings the next match back.
## On a PC window the club buttons stay pinned in view but sit under the
## ladder column, not stretched across the whole page (director: no
## full-width bars on PC). Real taps reach them.
func _test_wide_hub_footer() -> void:
	var db = root.get_node("GameDB")
	_reset()
	_state.start_season("COL", db.club_list("COL"))
	_state.set_setting("seen_weekly_loop_intro", true)
	root.size = Vector2i(1280, 720)
	var hub: Control = await _open_hub()
	var footer: Control = Hub.footer(self, hub, true)
	var viewport := Rect2(Vector2.ZERO, Vector2(root.size))
	var r := footer.get_global_rect() if footer != null else Rect2()
	_check(footer != null and viewport.grow(1).encloses(r), "PC: the club buttons stay on screen")
	_check(r.size.x <= root.size.x * 0.55 and r.position.x >= root.size.x * 0.45,
			"PC: the club buttons sit under the ladder, not across the page (%.0f wide at x %.0f)" % [r.size.x, r.position.x])
	var ladder: Control = Hub.ladder_section(self, hub, true)
	_check(ladder != null and absf(ladder.get_global_rect().position.x - r.position.x) < 24.0,
			"PC: the club buttons line up with the ladder column")
	# A real tap at the button's place (its route to Training unhooked, so
	# the tap does not leave the hub mid-test).
	var training := _button(footer, "Training")
	var why := "no Training button"
	if training != null:
		for c in training.pressed.get_connections():
			training.pressed.disconnect(c["callable"])
		why = await Tap.tap(training)
	_check(why == "", "PC: a real tap on Training reaches the button (%s)" % why)
	hub.queue_free()
	await _settle()
	root.size = Vector2i(390, 844)


## The hub's bottom row on the phone widths players have (360, 390, 412) and at 320, the
## narrowest ScreenLayout allows (a 390 px wide window on a desktop is scaled to 320 units,
## where "Sim the week" was cut to "Sim the we..."): every label shows
## in full (none ellipsised), each button is thumb-high, the row stays on screen, and a real
## finger's tap reaches "Sim the week" where it now sits. Checked with no job open on the
## staff and with one open ("Coaching · 1", the longest label the row carries).
func _test_phone_footer_fits() -> void:
	var db = root.get_node("GameDB")
	_reset()
	_state.start_season("MEL", db.club_list("MEL"))
	_state.set_setting("seen_weekly_loop_intro", true)
	for vacancies in [0, 1]:
		for w in [320, 360, 390, 412]:
			_state.staff_vacancies = [{"reason": "A coach has retired."}] if vacancies > 0 else []
			root.size = Vector2i(w, 844)
			var hub: Control = await _open_hub()
			var footer: Control = Hub.footer(self, hub, true)
			var tag := "%d wide, %d open jobs" % [w, vacancies]
			_check(footer != null, "%s: the bottom row is there" % tag)
			if footer == null:
				hub.queue_free()
				continue
			var texts: Array = []
			for b in footer.find_children("*", "Button", true, false):
				var btn := b as Button
				texts.append(btn.text)
				var font: Font = btn.get_theme_font("font")
				var fs: int = btn.get_theme_font_size("font_size")
				var sb: StyleBox = btn.get_theme_stylebox("normal")
				var room := btn.size.x - (sb.get_margin(SIDE_LEFT) + sb.get_margin(SIDE_RIGHT) if sb != null else 0.0)
				var need := font.get_string_size(btn.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
				_check(need <= room + 0.5, "%s: '%s' shows in full (%.0f px of text in %.0f)" % [tag, btn.text, need, room])
				_check(btn.size.y >= 44.0, "%s: '%s' is thumb-high (%.0f px)" % [tag, btn.text, btn.size.y])
			var sim: Button = Hub.sim_button(self, footer, true) as Button
			_check(sim != null and sim.text == "Sim the week", "%s: the button still says Sim the week (%s)" % [tag, ", ".join(texts)])
			_check(Rect2(Vector2.ZERO, Vector2(root.size)).grow(1).encloses(footer.get_global_rect()), "%s: the row stays on the phone" % tag)
			if vacancies == 0 and sim != null:
				# A real tap at its place (its route unhooked, so the tap does not play a week).
				for c in sim.pressed.get_connections():
					sim.pressed.disconnect(c["callable"])
				var hit := [false]
				sim.pressed.connect(func(): hit[0] = true)
				var why: String = await Tap.tap(sim)
				_check(why == "" and hit[0], "%s: a real tap on Sim the week reaches it (%s)" % [tag, why])
			hub.queue_free()
			await _settle()
	_state.staff_vacancies = []
	root.size = Vector2i(390, 844)


func _test_regular_bye() -> void:
	var db = root.get_node("GameDB")
	_reset()
	_state.start_season("MEL", db.club_list("MEL"))
	var season = _state.season
	# A round MEL plays, with a match the round after (its own bye is elsewhere).
	var plays := func(ri: int) -> bool:
		for m in season.fixture[ri]:
			if m["home"] == "MEL" or m["away"] == "MEL":
				return true
		return false
	var r0 := 14
	while not (plays.call(r0) and plays.call(r0 + 1)):
		r0 += 1
	season.round_index = r0
	var round_matches: Array = season.fixture[r0]
	for m in round_matches.duplicate():
		if m["home"] == "MEL" or m["away"] == "MEL":
			round_matches.erase(m)
	root.size = Vector2i(390, 844)
	var hub: Control = await _open_hub()
	var text := _screen_text(hub)
	_check(text.contains("Bye") and not text.contains("Season over")
			and not text.contains("missed the top"), "A mid-season bye is not the end of the season")
	var actions: Node = Hub.week_actions(self, hub, true)
	_check(actions != null and Hub.finals_week_button(self, actions, true) == null,
			"No finals controls before the home-and-away season is done")
	_check(Hub.finals_button(self, hub, true) == null, "No finals series button before September")
	var sim: Button = Hub.bye_button(self, actions, true) if actions != null else null
	_check(sim != null and sim.text == "Play Round %d" % (r0 + 1), "The bye round can be simmed on its own")
	if sim != null:
		sim.emit_signal("pressed")
		await _settle()
	_check(season.round_index == r0 + 1 and season.finals.is_empty(), "Simming the bye plays one round")
	_check(not (hub.call("_upcoming_match") as Dictionary).is_empty(), "The next home-and-away match is back")
	hub.call("handle_back")
	hub.queue_free()
	await _settle()


## Out of the finals, the league still plays them a week at a time: the hub
## offers the week, shows its results, and the season (and its awards) ends
## only after the Grand Final. There is no skip to the Grand Final.
func _test_finals_week_by_week() -> void:
	var db = root.get_node("GameDB")
	var out := ""
	# One career, its club put at the foot of the ladder by hand before the
	# last round (only its own match played): a club that misses the finals.
	var code := "GWS"
	_reset()
	_state.start_season(code, db.club_list(code))
	var sea = _state.season
	var codes: Array = sea.ladder.keys()
	codes.sort()
	codes.erase(code)
	codes.append(code)
	for i in range(codes.size()):
		var row: Dictionary = sea.ladder[codes[i]]
		row["w"] = 20 - i
		row["l"] = 2 + i
		row["d"] = 0
		row["p"] = 22
		row["pf"] = 2300 - i * 20
		row["pa"] = 2000
	sea.round_index = sea.fixture.size() - 1
	sea.recalc_ladder()
	_mine_only(code)
	_state.advance()
	if not (_state.season.finals["top"] as Array).has(code):
		out = code
	_check(out != "", "A club misses the finals to test with")
	if out == "":
		return
	# The last round lands a training report, which opens over the hub: mark it
	# read, as a player who closed it would, so the tap below reaches Finals.
	if not _state.training_report.is_empty():
		_state.training_report["dismissed"] = true
	root.size = Vector2i(390, 844)
	var hub: Control = await _open_hub()
	# The series beside the ladder: a finger's tap opens it, Back closes it.
	# A press conference waiting over the hub is skipped first, as a player would.
	var guard := 0
	while Press.conference(self, hub, true) != null and guard < 4:
		hub.call("handle_back")
		await _settle()
		guard += 1
	var series: Button = Hub.finals_button(self, hub, true)
	var why: String = await preload("res://tests/tap.gd").tap(series) if series != null else "no Finals button"
	await _settle()
	var sheet: Node = Hub.finals_sheet(self, hub, true)
	_check(why == "" and sheet != null and Hub.finals_bracket(self, sheet, true) != null,
			"In September a tap on Finals opens the series (%s)" % why)
	hub.call("handle_back")
	await _settle()
	_check(Hub.finals_sheet(self, hub, true) == null, "Back closes the finals series")
	var weeks := 0
	var one_at_a_time := true
	while not _state.season.is_season_over() and weeks < 6:
		var actions: Node = Hub.week_actions(self, hub, true)
		var week: Button = Hub.finals_week_button(self, actions, true) if actions != null else null
		if week == null or Hub.sim_to_grand_final(self, actions, true) != null:
			one_at_a_time = false
			break
		var before := int(_state.season.finals.get("week", 0))
		week.emit_signal("pressed")
		await _settle()
		weeks += 1
		one_at_a_time = one_at_a_time and (_state.season.is_season_over()
				or int(_state.season.finals.get("week", 0)) == before + 1)
		# Grand Final week: the Norm Smith Medal first (awards season spec 4.6),
		# then the premiers' flag ceremony, then the week's results (director,
		# 2026-11-25: another club's flag gets the full ceremony, skippable).
		# A real tap on each Continue.
		var norm: Variant = hub.get("_norm")
		if norm != null and is_instance_valid(norm):
			one_at_a_time = one_at_a_time and _state.season.is_season_over()
			var ncont: Control = (norm as Node).find_child("BeatContinue", true, false)
			var nwhy: String = await Tap.tap(ncont) if ncont != null else "no Continue"
			await _settle()
			one_at_a_time = one_at_a_time and nwhy == ""
		var cer: Variant = hub.get("_ceremony")
		if cer != null and is_instance_valid(cer):
			one_at_a_time = one_at_a_time and _state.season.is_season_over()
			var cont: Control = Match.ceremony_continue(self, cer, true)
			var cwhy: String = await Tap.tap(cont) if cont != null else "no Continue"
			await _settle()
			one_at_a_time = one_at_a_time and cwhy == ""
		one_at_a_time = one_at_a_time and hub.get("_results_overlay") != null
		if not _state.season.is_season_over():
			one_at_a_time = one_at_a_time and int(_state.season_awards.get("year", 0)) != _state.season_year
		hub.call("handle_back")
		await _settle()
	_check(one_at_a_time and weeks >= 4, "Out of the finals: every week can be played one at a time, results each week (%d weeks)" % weeks)
	_check(_state.season.is_season_over() and int(_state.season_awards.get("year", 0)) == _state.season_year,
			"The season, and its awards, close only after the Grand Final")
	hub.queue_free()


## A rival's approach for your coach sits on the hub until you answer it: a
## finger's tap on an answer settles it and leaves the outcome in words.
func _test_coach_approach_card() -> void:
	var db = root.get_node("GameDB")
	_reset()
	_state.start_season("GEE", db.club_list("GEE"))
	var mid: Dictionary = _state.club_staff("GEE").get("MID", {})
	_check(not mid.is_empty(), "A midfield coach to approach")
	if mid.is_empty():
		return
	_state.coach_approaches = [{"cid": str(mid["cid"]), "from_job": "MID", "club": "HAW", "job": "SA",
			"choice": "", "kept": false, "text": ""}]
	# A second approach answered with a promise (row 117).
	var fwd: Dictionary = _state.club_staff("GEE").get("FWD", {})
	if not fwd.is_empty():
		fwd["since"] = _state.season_year - 10
		_state.coach_approaches.append({"cid": str(fwd["cid"]), "from_job": "FWD", "club": "CAR", "job": "FWD",
				"choice": "", "kept": false, "text": ""})
	root.size = Vector2i(390, 844)
	var hub: Control = await _open_hub()
	var guard := 0
	while Press.conference(self, hub, true) != null and guard < 4:
		hub.call("handle_back")
		await _settle()
		guard += 1
	var card: Node = Hub.approach(self, 0, hub, true)
	_check(card != null and _screen_text(hub).contains("Hawthorn want"), "The approach is on the hub, the club named")
	var go: Button = Hub.approach_answer(self, 0, "go", hub, true)
	var why: String = await preload("res://tests/tap.gd").tap(go) if go != null else "no Let him go"
	await _settle()
	_check(why == "" and str(_state.coach_approaches[0]["choice"]) == "go", "A tap on Let him go answers it (%s)" % why)
	_check(Hub.approach_answer(self, 0, "go", hub, true) == null and _screen_text(hub).contains("Hawthorn"),
			"The answer replaces the choices, in words")
	if not fwd.is_empty():
		_check(Hub.approach_weight(self, 1, "promise", hub, true) != null and _screen_text(hub).contains("weighs it"),
				"Each answer shows how he weighs it")
		var pr: Button = Hub.approach_answer(self, 1, "promise", hub, true)
		var why2: String = await preload("res://tests/tap.gd").tap(pr) if pr != null else "no Promise the job"
		await _settle()
		_check(why2 == "" and str(_state.coach_approaches[1]["choice"]) == "promise", "A tap on Promise the job answers it (%s)" % why2)
		_check(_screen_text(hub).contains("senior assistant's job by"), "The promise and its season are in words")
	hub.queue_free()
	await _settle()


## On a PC the offers are one line of the week's jobs. It opens a sheet for each in turn, the page
## under it keeps up, and what came of them stays on the page in words.
func _test_coach_approach_sheet() -> void:
	var db = root.get_node("GameDB")
	var size_before := root.size
	_reset()
	_state.start_season("GEE", db.club_list("GEE"))
	_state.week_events = []
	_state.media_conference = {}
	var staff: Dictionary = _state.club_staff("GEE")
	_check(staff.has("MID") and staff.has("FWD"), "Two coaches to approach")
	if not (staff.has("MID") and staff.has("FWD")):
		return
	staff["FWD"]["since"] = _state.season_year - 10
	_state.coach_approaches = [
		{"cid": str(staff["MID"]["cid"]), "from_job": "MID", "club": "HAW", "job": "SA", "choice": "", "kept": false, "text": ""},
		{"cid": str(staff["FWD"]["cid"]), "from_job": "FWD", "club": "CAR", "job": "FWD", "choice": "", "kept": false, "text": ""}]
	root.size = Vector2i(1280, 720)
	var hub: Control = await _open_hub()
	var line: Control = Hub.offers_line(self, hub)
	_check(line != null and Hub.approach_answer(self, 0, "go", hub) == null,
			"On a PC the offers wait as one line, their answers on a sheet")
	var why: String = await Tap.tap(line)
	await _settle()
	var sheet: Control = Hub.offer_sheet(self, hub)
	_check(why == "" and sheet != null and _screen_text(sheet).contains("Offer 1 of 2") and _screen_text(sheet).contains("Hawthorn")
			and Hub.approach_weight(self, 0, "stay", sheet) != null,
			"A tap on the line opens the first offer: who wants him, and how he weighs each answer (%s)" % why)
	why = await Hub.answer_approach(self, 0, "go", hub)
	await _settle()
	_check(why == "" and str(_state.coach_approaches[0]["choice"]) == "go", "Let him go answers it (%s)" % why)
	sheet = Hub.offer_sheet(self, hub)
	_check(sheet != null and _screen_text(sheet).contains(str(_state.coach_approaches[0]["text"])),
			"The sheet says what came of it: %s" % str(_state.coach_approaches[0]["text"]))
	why = await Hub.offer_next(self, hub)
	await _settle()
	sheet = Hub.offer_sheet(self, hub)
	_check(why == "" and sheet != null and _screen_text(sheet).contains("Offer 2 of 2") and _screen_text(sheet).contains("Carlton"),
			"Next offer opens the other one (%s)" % why)
	why = await Hub.offer_later(self, hub)
	await _settle()
	_check(why == "" and Hub.offer_sheet(self, hub) == null and Hub.offers_line(self, hub) != null
			and str(_state.coach_approaches[1]["choice"]) == "",
			"Later puts it off: the line is still on the page (%s)" % why)
	why = await Tap.tap(Hub.offers_line(self, hub))
	await _settle()
	why += await Hub.answer_approach(self, 1, "promise", hub)
	await _settle()
	why += await Hub.offer_done(self, hub)
	await _settle()
	var said := _screen_text(hub)
	_check(why == "" and Hub.offer_sheet(self, hub) == null and str(_state.coach_approaches[1]["choice"]) == "promise"
			and said.contains(str(_state.coach_approaches[0]["text"])) and said.contains(str(_state.coach_approaches[1]["text"])),
			"Both answered, the page says what came of each (%s)" % why)
	_check(Hub.week_job(self, "approach", hub) == null, "Nothing is left to answer")
	hub.queue_free()
	root.size = size_before
	await _settle()


## A page of the Season Review can run past one phone screen: everything under
## the tabs scrolls, and the National Draft button is on the screen on every page,
## at its head and at its foot.
func _test_season_review_scrolls() -> void:
	var db = root.get_node("GameDB")
	_reset()
	_state.start_season("COL", db.club_list("COL"))
	root.size = Vector2i(360, 740)
	var review: Control = load("res://scenes/SeasonReviewScene.tscn").instantiate()
	root.add_child(review)
	await _settle()
	var viewport := Rect2(Vector2.ZERO, Vector2(root.size))
	var tabs := SeasonReview.views(self, review).map(func(b): return str(b.name).trim_prefix("ReviewView_"))
	_check(tabs.has("season") and tabs.has("ladder") and tabs.has("records") and tabs.size() == 3 + int(tabs.has("awards")),
			"A phone's review has its season, ladder and records pages, and awards once there are any (%s)" % str(tabs))
	for view in tabs:
		var why: String = await SeasonReview.open_view(self, view, review)
		await _settle()
		var page: Control = SeasonReview.page(self, review, true)
		var sc := page.get_parent() as ScrollContainer if page != null else null
		_check(why == "" and sc != null, "The Season Review's %s page sits in a scroll (%s)" % [view, why])
		if sc == null:
			continue
		for at in [0, int(page.size.y)]:
			sc.scroll_vertical = at
			await _settle()
			var draft: Button = SeasonReview.draft_button(self, review, true)
			# It stands under the page, whatever the page holds and however far it is scrolled.
			_check(draft != null and draft.is_visible_in_tree() and not sc.is_ancestor_of(draft)
					and viewport.encloses(draft.get_global_rect()),
					"The National Draft button is on screen at the %s of the %s page" % ["head" if at == 0 else "foot", view])
		_check(page.get_global_rect().end.y <= sc.get_global_rect().end.y + 1.0, "...and the %s page's last line can be reached" % view)
	review.queue_free()
	await _settle()


## Every name written on one of the wrap's cards, with its colour, as the text drawn.
func _card_ink(card: Node) -> String:
	var out := ""
	if card != null:
		for n in card.find_children("*", "RichTextLabel", true, false):
			out += (n as RichTextLabel).text + "\n"
	return out


## Whether a wrap card names the club `code` in its own colour, on the line it opens.
func _card_club(card: Node, code: String) -> bool:
	var CL = load("res://scripts/ui/ClubLink.gd")
	var name := str(root.get_node("GameDB").club_short(code))
	return card.find_children("Club", "Label", true, false).any(func(l: Label) -> bool:
		return l.text == name and l.get_theme_color("font_color").is_equal_approx(CL.colour(code)))


## The wrap's Trade period (row 176; director 2026-11-12: "no colour coding on
## names"): every club in its colours and every player in the ink of the club
## he moved to. A fixture: deals forced through the trade log (no valuation),
## chosen so red clubs (St Kilda, Melbourne) are in it; not believable trades.
func _test_season_wrap_trades() -> void:
	var db = root.get_node("GameDB")
	var CL = load("res://scripts/ui/ClubLink.gd")
	var NI = load("res://scripts/ui/NameInk.gd")
	_reset()
	_state.start_season("MEL", db.club_list("MEL"))
	_state.season.round_index = _state.season.fixture.size()
	_state.open_offseason()
	_state.offseason_log = []
	var lists: Dictionary = _state.season.lists
	# A namesake (two Bailey Williamses on the lists) is left uninked on purpose
	# (NameInk._index drops a clash), so the deals use men whose name is theirs alone.
	var seen := {}
	for c in lists:
		for p in lists[c]:
			var nm := str(db.player_display_name(p))
			seen[nm] = int(seen.get(nm, 0)) + 1
	var best := func(code: String, n: int) -> Dictionary:
		var l: Array = (lists[code] as Array).filter(func(p): return int(seen.get(str(db.player_display_name(p)), 0)) == 1)
		l.sort_custom(func(a, b): return int(Ovr.of(a)) > int(Ovr.of(b)))
		return l[n]
	# [buyer, seller, the player the buyer gets, what it gives]
	var pick: Dictionary = _state.pick_asset(_state.pick_id(_state.season_year + 1, 1, "STK"))
	_check(not pick.is_empty(), "St Kilda's first-round pick can be traded")
	var deals := [
		["FRE", "WBD", best.call("WBD", 2), [best.call("FRE", 3)]],
		["STK", "ADE", best.call("ADE", 1), [best.call("STK", 4)] + ([pick] if not pick.is_empty() else [])],
		["WBD", "FRE", best.call("FRE", 5), [best.call("WBD", 6)]],
	]
	var moved := []   # [display name, club he moved to]
	for d in deals:
		_state._log_ai_trade(d[0], d[1], d[2], d[3], "")
		moved.append([db.player_display_name(d[2]), d[0]])
		for g in d[3]:
			if not str(g.get("id", "")).begins_with("pick:"):
				moved.append([db.player_display_name(g), d[1]])
	var lines: Array = _state.offseason_log.map(func(e): return str(e["text"]))
	var ours: Dictionary = best.call("MEL", 0)
	lines.append("You turned down St Kilda's offer for %s." % db.player_display_name(ours))
	moved.append([db.player_display_name(ours), "MEL"])
	_state.season_wrap = {"year": _state.season_year, "seen": false, "ins": [], "outs": [],
			"staff": [], "trades": lines, "goal": "", "reason": ""}
	root.size = Vector2i(390, 844)
	var hub: Control = await _open_hub()
	var marked := ""
	var cards := []
	for i in range(lines.size()):
		var card: Node = Hub.wrap_trade(self, i, hub, true)
		var inked := _card_ink(card)
		_check(card != null and NI.plain(card) == str(lines[i]) and inked != "", "Trade %d has its card, its names inked: %s" % [i, lines[i]])
		marked += inked
		if card != null:
			cards.append(card)
	var ink := func(name: String, col: Color) -> String:
		return "[color=#%s]%s[/color]" % [col.to_html(false), name.replace(" ", NI.NBSP)]
	for m in moved:
		# Exactly his club's name colour: a red club's players are not left white.
		_check(marked.contains(ink.call(str(m[0]), CL.colour(str(m[1])))), "%s wears %s's colours" % [m[0], m[1]])
	for code in ["FRE", "WBD", "STK", "ADE"]:
		_check(cards.any(func(c: Node) -> bool: return _card_club(c, code)), "%s is in its colours" % db.club_name(code))
	hub.queue_free()
	await _settle()


## A name two players share is still coloured on the wrap's trade lines (row
## 235): the wrap keeps each line's player ids, so St Kilda's Max King wears St
## Kilda's colours though Sydney has a Max King too. The wrap is the game's own
## (_build_season_wrap from the off-season's log); a wrap saved before the ids
## still shows its lines, the shared name plain as it was.
func _test_season_wrap_shared_name() -> void:
	var db = root.get_node("GameDB")
	var CL = load("res://scripts/ui/ClubLink.gd")
	var NI = load("res://scripts/ui/NameInk.gd")
	_reset()
	_state.start_season("STK", db.club_list("STK"))
	_state.season.round_index = _state.season.fixture.size()
	_state.open_offseason()
	_state.offseason_log = []
	var lists: Dictionary = _state.season.lists
	# Sydney's Max King has no senior game yet, so he is on the 2026 list file
	# (GameDB.club_additions), which a real-lists career puts on Sydney's list
	# (begin_real_lists); this quick start lists the played men only, so he joins here.
	var listed: Array = db.club_additions("SYD").filter(func(q): return str(db.player_display_name(q)) == "Max King")
	_check(listed.size() == 1, "Sydney's 2026 list has a Max King yet to play")
	if not (lists["SYD"] as Array).any(func(p): return str(db.player_display_name(p)) == "Max King"):
		(lists["SYD"] as Array).append_array(_state._career_copies(listed))
	var kings := {}
	for code in ["STK", "SYD"]:
		for p in lists[code]:
			if str(db.player_display_name(p)) == "Max King":
				kings[code] = p
	_check(kings.has("STK") and kings.has("SYD"), "St Kilda and Sydney each have a Max King: %s" % str(kings.keys()))
	if kings.size() < 2:
		return
	_check(not NI.from_lists(lists).has("Max King"), "The league's names leave the shared name out")
	var stk_id := str(kings["STK"]["id"])
	var gives: Array = (lists["FRE"] as Array).filter(func(p): return str(db.player_display_name(p)) != "Max King")
	gives.sort_custom(func(a, b): return int(Ovr.of(a)) > int(Ovr.of(b)))
	# Sydney's Max King goes to Fremantle; ours is asked after and stays.
	_state._log_ai_trade("FRE", "SYD", kings["SYD"], [gives[3]], "")
	_state.offseason_log.append({"kind": "offer_declined", "club": "ADE", "take": [stk_id],
			"text": "You turned down Adelaide's offer for Max King."})
	_state._build_season_wrap(_state.season_year)
	var w: Dictionary = _state.season_wrap
	var lines: Array = w.get("trades", [])
	var ids: Array = w.get("trade_ids", [])
	_check(lines.size() == 2 and ids.size() == 2, "The wrap keeps a list of ids for each trade line: %s" % str(ids))
	if lines.size() != 2 or ids.size() != 2:
		return
	_check((ids[0] as Array).has(str(kings["SYD"]["id"])) and (ids[1] as Array) == [stk_id],
			"Each line's ids are the players it names: %s" % str(ids))
	var ink := func(col: Color) -> String:
		return "[color=#%s]%s[/color]" % [col.to_html(false), "Max King".replace(" ", NI.NBSP)]
	root.size = Vector2i(390, 844)
	var hub: Control = await _open_hub()
	var moved: Node = Hub.wrap_trade(self, 0, hub, true)
	var ours: Node = Hub.wrap_trade(self, 1, hub, true)
	_check(_card_ink(ours).contains(ink.call(CL.colour("STK"))), "St Kilda's Max King wears St Kilda's colours: %s" % _card_ink(ours))
	_check(_card_ink(ours).contains(stk_id), "A tap on his name opens the St Kilda man")
	_check(_card_ink(moved).contains(ink.call(CL.colour("FRE"))),
			"Sydney's Max King wears Fremantle's, the club he moved to: %s" % _card_ink(moved))
	hub.queue_free()
	await _settle()
	# An older save's wrap: no ids. The lines still show, as they did.
	var old: Dictionary = w.duplicate(true)
	old.erase("trade_ids")
	old["seen"] = false
	_state.season_wrap = old
	hub = await _open_hub()
	var plain: Node = Hub.wrap_trade(self, 1, hub, true)
	_check(plain != null and NI.plain(plain) == str(lines[1]), "A wrap saved without ids still shows the line")
	_check(plain != null and not _card_ink(plain).contains(ink.call(CL.colour("STK"))),
			"Without ids the shared name is plain, as before")
	hub.queue_free()
	await _settle()


## The off-season wrap sits over the hub until you begin the season.
func _test_season_wrap() -> void:
	_reset()
	_state.start_season("GEE", root.get_node("GameDB").club_list("GEE"))
	_state.season_wrap = {"year": _state.season_year, "seen": false,
			"ins": [{"id": "x1", "name": "New Recruit", "how": "pick 7"}],
			"outs": [{"id": "x2", "name": "Old Hand", "how": "retired"}],
			"staff": [], "goal": "Make the finals", "reason": "The board sees a list good enough to play finals."}
	root.size = Vector2i(390, 844)
	var hub: Control = await _open_hub()
	_check(Hub.season_wrap(self, hub, true) != null, "Round 1 waits behind the off-season wrap")
	var goal: Label = Hub.wrap_goal(self, hub, true)
	_check(goal != null and goal.text == "Make the finals", "The wrap names the board's goal")
	_check(Hub.wrap_in(self, 0, hub, true) != null and Hub.wrap_out(self, 0, hub, true) != null,
			"Ins and outs are listed")
	var go: Button = Hub.begin_season_button(self, hub, true)
	go.emit_signal("pressed")
	await _settle()
	_check(Hub.season_wrap(self, hub, true) == null and not _state.needs_season_wrap(),
			"Begin season closes it for good")
	hub.queue_free()
	await _settle()
	var again: Control = await _open_hub()
	_check(Hub.season_wrap(self, again, true) == null, "It does not come back")
	again.queue_free()
	await _settle()
	# A coach leaving your staff is a notice on the hub, not only a badge.
	_state.staff_vacancies = [{"job": "FWD", "reason": "Tom Hart left to become senior coach at Carlton."}]
	var hub2: Control = await _open_hub()
	var notice: Control = Hub.staff_notice(self, hub2, true)
	_check(notice != null and Hub.staff_notice_go(self, hub2, true) != null,
			"A coach leaving your staff shows on the hub with the way to replace him")
	_state.staff_vacancies = []
	hub2.queue_free()
	await _settle()
	var hub3: Control = await _open_hub()
	_check(Hub.staff_notice(self, hub3, true) == null, "No notice once the job is filled")
	hub3.queue_free()
	await _settle()


## The poster leads the hub (6.Q2): first in the week, the week's other asks
## under it, the decision pinned in view on a phone; a card still waiting on the
## coach stands above it (director, 2026-11-08) and the poster still shows.
func _test_hub_hero() -> void:
	var db = root.get_node("GameDB")
	root.size = Vector2i(390, 844)
	_reset()
	_state.set_setting("seen_weekly_loop_intro", true)
	_state.start_season("FRE", db.club_list("FRE"))
	var hub := await _open_hub()
	var week: Control = Hub.this_week(self, hub, true)
	var poster: Control = Hub.match_poster(self, hub, true)
	_check(week != null and poster != null and poster.get_parent() == week and poster.get_index() == 0,
			"The poster is the first thing in the week")
	var page: ScrollContainer = hub.find_children("*", "ScrollContainer", true, false)[0]
	var play: Button = Hub.play_button(self, hub, true)
	var pick: Button = _button(hub, "Pick the side")
	_check(play != null and pick != null and not page.is_ancestor_of(play) and not page.is_ancestor_of(pick),
			"On a phone Pick the side and Play match are pinned under the page")
	var window := Rect2(Vector2.ZERO, hub.get_viewport_rect().size)
	_check(play != null and window.encloses(play.get_global_rect()) and window.encloses(pick.get_global_rect()),
			"Both are on the first screen")
	# Their routes unhooked, so the taps do not leave the hub mid-test.
	for b in [pick, play]:
		for c in b.pressed.get_connections():
			b.pressed.disconnect(c["callable"])
		var why: String = await Tap.tap(b)
		_check(why == "", "A real tap reaches %s where it is pinned (%s)" % [b.text, why])
	hub.queue_free()
	await _settle()
	# A job or a notice sits under the poster, never above it.
	_state.staff_vacancies = [{"reason": "Your head of list management has left."}]
	hub = await _open_hub()
	week = Hub.this_week(self, hub, true)
	poster = Hub.match_poster(self, hub, true)
	var notice: Control = Hub.staff_notice(self, hub, true)
	_check(poster != null and poster.get_index() == 0 and notice != null and notice.get_index() > poster.get_index(),
			"With more to ask, the poster still leads the week")
	_state.staff_vacancies = []
	hub.queue_free()
	await _settle()
	# A card waiting on the coach comes first; the poster is under it with no
	# hole between, so its colours run under the fade.
	var card: Dictionary = _state.story_card("members_open_training")
	card["popped"] = true
	_state.week_events = [card]
	hub = await _open_hub()
	await _settle()
	var waiting: Control = Hub.waiting_events(self, hub, true)
	poster = Hub.match_poster(self, hub, true)
	page = hub.find_children("*", "ScrollContainer", true, false)[0]
	_check(waiting != null and poster != null
			and waiting.get_global_rect().position.y < poster.get_global_rect().position.y,
			"A waiting card stands above the poster")
	_check(poster != null and poster.get_global_rect().position.y < page.get_global_rect().end.y,
			"The poster starts on the first screen under the card (%s in %s)" % [
			poster.get_global_rect() if poster != null else "-", page.get_global_rect()])
	hub.queue_free()
	await _settle()
	_state.week_events = []
	# Every club's name is whole on the poster and the two match, down to 320 wide.
	var codes: Array = db.players_by_club.keys()
	_check(codes.size() >= 18, "Every club is walked (%d)" % codes.size())
	var Poster = load("res://scripts/ui/MatchPoster.gd")
	for w in [320, 390]:
		var whole := true
		var same := true
		for code in codes:
			var holder := Control.new()
			holder.size = Vector2(w - 54, 300)
			root.add_child(holder)
			var other: String = codes[0] if code != codes[0] else codes[1]
			var one: Control = Poster.new().setup(code, other, true, "Home · MCG · Wet", true)
			one.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			holder.add_child(one)
			await _settle()
			var sizes := {}
			for lab: Label in one._names:
				var fs := lab.get_theme_font_size("font_size")
				sizes[fs] = true
				if lab.get_theme_font("font").get_string_size(lab.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > lab.size.x + 0.5:
					whole = false
			same = same and sizes.size() == 1
			holder.free()
		_check(whole, "%d wide: no club's name is cut off on the poster" % w)
		_check(same, "%d wide: the two names are the same size" % w)


## A fresh career on the suite's seeds (tools/audit/README.md: both seeds,
## after reset and before start_season).
## The match ball on the poster (director, 2026-10-14): the real picture
## where the "v" was, never tinted, taking no room from the clubs' names and
## no taps; without the file the "v" is back and nothing has moved.
func _test_poster_ball() -> void:
	var db = root.get_node("GameDB")
	var art = load("res://scripts/ui/UiArt.gd")
	for sz in [Vector2i(390, 844), Vector2i(1280, 720)]:
		var tag := "%dx%d" % [sz.x, sz.y]
		_reset()
		# The first-visit intro is answered, as a returning player has.
		_state.set_setting("seen_weekly_loop_intro", true)
		_state.start_season("FRE", db.club_list("FRE"))
		root.size = sz
		var hub := await _open_hub()
		var poster: Control = Hub.match_poster(self, hub, true)
		var ball: TextureRect = Hub.match_ball(self, poster, true) if poster != null else null
		var tex: Texture2D = ball.texture if ball != null else null
		_check(tex != null and tex.resource_path == "res://assets/ui/models/match_ball.png"
				and float(tex.get_width()) >= 2.0 * ball.size.x,
				"%s: the poster shows the match ball's own picture, sharp at this size (%s)" % [tag, tex.resource_path if tex != null else "missing"])
		if ball == null:
			hub.queue_free()
			await _settle()
			continue
		var img := tex.get_image()
		var mid := img.get_pixel(img.get_width() / 2, img.get_height() / 2)
		_check(img.get_pixel(0, 0).a < 0.05 and mid.a > 0.95 and mid.r > 2.0 * mid.g and mid.r > 2.0 * mid.b
				and ball.modulate == Color.WHITE,
				"%s: it is a red football on a clear background, in no club's colour" % tag)
		var crests := Hub.club_markers(self, poster, true)
		var clear := poster.get_global_rect().grow(0.5).encloses(ball.get_global_rect())
		for c in crests:
			# The guernsey as drawn, narrower than its box.
			var box := (c as Control).get_global_rect()
			var drawn := box.grow_individual(-box.size.x * 0.2, 0, -box.size.x * 0.2, 0)
			clear = clear and not drawn.grow(7.5).intersects(ball.get_global_rect())
		var venue: Label = Hub.poster_venue(self, poster, true)
		clear = clear and not venue.get_global_rect().intersects(ball.get_global_rect())
		_check(crests.size() == 2 and clear and absf(ball.get_global_rect().get_center().x - poster.get_global_rect().get_center().x) <= 1.0,
				"%s: the ball sits between the two guernseys, on the poster's centre, at least 8 from each and clear of the fixture line" % tag)
		var names_fit := true
		var name_places := []
		for l in poster.find_children("*", "Label", true, false):
			var lab := l as Label
			if lab.name == "Versus" or lab.name == "Opponent":
				continue
			name_places.append(lab.get_global_rect())
			var need := lab.get_theme_font("font").get_string_size(lab.text, HORIZONTAL_ALIGNMENT_LEFT, -1, lab.get_theme_font_size("font_size")).x
			if lab.autowrap_mode == TextServer.AUTOWRAP_OFF and need > lab.size.x + 0.5:
				names_fit = false
			if lab.autowrap_mode == TextServer.AUTOWRAP_OFF and Rect2(lab.global_position.x + (lab.size.x - need) / 2.0,
					lab.global_position.y, need, lab.size.y).intersects(ball.get_global_rect()):
				names_fit = false
		_check(names_fit, "%s: both clubs' names are whole and clear of the ball" % tag)
		_check(ball.mouse_filter == Control.MOUSE_FILTER_IGNORE
				and (Hub.match_ball_shadow(self, poster, true) as Control).mouse_filter == Control.MOUSE_FILTER_IGNORE,
				"%s: the ball takes no taps" % tag)
		if sz.x < 600:
			var acts: Control = Hub.week_actions(self, hub, true)
			var first: Button = null
			for b in (acts.find_children("*", "Button", true, false) if acts != null else []):
				if (b as Button).is_visible_in_tree() and not (b as Button).disabled:
					first = b
					break
			var act_h := first.size.y if first != null else 0.0
			var poster_rect := poster.get_global_rect()
			# Its route unhooked, so the tap does not leave the hub mid-test.
			for c in (first.pressed.get_connections() if first != null else []):
				first.pressed.disconnect(c["callable"])
			var why: String = await Tap.tap(first)
			_check(why == "", "%s: a real tap still reaches the week's first action under the poster (%s)" % [tag, why])
			if is_instance_valid(hub):
				hub.queue_free()
			await _settle()
			# Without the file: the "v", and every word where it was.
			art.dir = "res://assets/ui/no_such_folder"
			hub = await _open_hub()
			poster = Hub.match_poster(self, hub, true)
			var v: Label = Hub.versus(self, poster, true)
			var same := poster.get_global_rect().is_equal_approx(poster_rect)
			var i := 0
			for l in poster.find_children("*", "Label", true, false):
				if (l as Label).name != "Versus" and (l as Label).name != "Opponent":
					same = same and i < name_places.size() and (l as Label).get_global_rect().is_equal_approx(name_places[i])
					i += 1
			_check(Hub.match_ball(self, poster, true) == null and v != null and v.self_modulate.a == 1.0 and v.text == "v",
					"%s: without the picture the poster says 'v', as before" % tag)
			_check(same and i == name_places.size(), "%s: the ball moves no word on the poster and does not change its size" % tag)
			acts = Hub.week_actions(self, hub, true)
			first = null
			for b in (acts.find_children("*", "Button", true, false) if acts != null else []):
				if (b as Button).is_visible_in_tree() and not (b as Button).disabled:
					first = b
					break
			_check(first != null and is_equal_approx(first.size.y, act_h) and act_h >= 44.0,
					"%s: the week's actions keep their size, a thumb tall (%d)" % [tag, int(act_h)])
			art.dir = "res://assets/ui/models"
		hub.queue_free()
		await _settle()

## The one who got away (P-16): the rules on their own. A player who played
## for you in this career and left is one; one who never played for you, or
## whose spell with you ended before the game began, is not. The report says
## what he did only when he played most of it or kicked a goal.
func _test_former_rules() -> void:
	var FP = load("res://scripts/sim/FormerPlayers.gd")
	var gone := {"id": "fp_gone", "club": "CAR", "career": {"stints": [["FRE", 2026, 2031, 142, 37], ["CAR", 2032, 2032, 9, 2]]}}
	var never := {"id": "fp_never", "club": "CAR", "career": {"stints": [["CAR", 2027, 2032, 80, 10]]}}
	var before := {"id": "fp_before", "club": "CAR", "career": {"stints": [["FRE", 2019, 2024, 60, 4], ["CAR", 2026, 2032, 70, 3]]}}
	var short := {"id": "fp_short", "club": "CAR", "career": {"stints": [["FRE", 2030, 2031, 12, 1]]}}
	var rows: Array = FP.against([never, short, gone, before], "FRE", 2033, {}, {}, [])
	_check(rows.size() == 2 and str(rows[0]["id"]) == "fp_gone" and str(rows[1]["id"]) == "fp_short",
			"Former players: only those who played for you in this career, most games first (%s)" % str(rows.map(func(r): return r["id"])))
	_check(not rows.is_empty() and int(rows[0]["games"]) == 142 and int(rows[0]["goals"]) == 37
			and int(rows[0]["from"]) == 2026 and int(rows[0]["to"]) == 2031,
			"Former players: his games, goals and years for you come from his career")
	_check(FP.against([gone], "", 2033).is_empty() and FP.against([gone], "CAR", 2033).is_empty(),
			"Former players: none without a club, and none for the club he plays for now")
	var cap := {"slots": [{"id": "fp_gone", "role": "captain"}]}
	var wrap := {"year": 2033, "outs": [{"id": "fp_short", "how": "trade"}, {"id": "fp_gone", "how": "delisted"}]}
	rows = FP.against([gone, short], "FRE", 2033, wrap, cap, [{"year": 2029, "my_club": "FRE", "my_bf": [{"id": "fp_gone"}]}])
	_check(rows.size() == 2 and str(rows[0]["role"]) == "captain" and str(rows[0]["how"]) == "delisted" and rows[0]["bf"] == [2029]
			and str(rows[1]["how"]) == "traded" and bool(rows[1]["moved"]),
			"Former players: how he left, his role now and his best and fairests are what was kept")
	if rows.size() < 2:
		return
	_check(FP.poster_line(rows[0], "Sam Walsh", "Carlton") == "Sam Walsh, 142 games for us, now Carlton's captain.",
			"Poster line with a role: %s" % FP.poster_line(rows[0], "Sam Walsh", "Carlton"))
	_check(FP.poster_line(rows[1], "Jo Bloggs", "Carlton") == "Jo Bloggs, traded to Carlton last year, lines up against us.",
			"Poster line for last year's trade: %s" % FP.poster_line(rows[1], "Jo Bloggs", "Carlton"))
	var older: Array = FP.against([short], "FRE", 2034, wrap)
	_check(older.size() == 1 and FP.poster_line(older[0], "Jo Bloggs", "Carlton") == "Jo Bloggs, 12 games for us, now plays for Carlton.",
			"An older move is not called last year's")
	_check(FP.report_line("Sam Walsh", 31, 1) == "Sam Walsh against his old side: 31 touches, 1 goal."
			and FP.report_line("Sam Walsh", 12, 0) == "Sam Walsh against his old side: 12 touches, no goals.",
			"Report line: %s" % FP.report_line("Sam Walsh", 31, 1))
	# Minutes on the ground from the bench and the interchanges: he starts, goes
	# off at 50 and back on at 80 (90 minutes); a bench player on at 100 (20).
	var res := {"roster": [[{"id": "m1", "num": 1}], [{"id": "fp_gone", "num": 7}, {"id": "fp_short", "num": 30}, {"id": "b2", "num": 31}]],
			"bench": [[], [{"id": "fp_short", "num": 30}]],
			"players": {"fp_gone": {"disposals": 31.0, "goals": 0.0}, "fp_short": {"disposals": 4.0, "goals": 0.0}},
			"events": [{"kind": "sub", "side": 1, "min": 50, "player_id": "b2", "off_num": 7},
				{"kind": "sub", "side": 1, "min": 80, "player_id": "fp_gone", "off_num": 31},
				{"kind": "sub", "side": 1, "min": 100, "player_id": "fp_short", "off_num": 31},
				{"kind": "final", "side": -1, "min": 120}]}
	_check(FP.minutes_on(res, 1, "fp_gone") == 90 and FP.minutes_on(res, 1, "fp_short") == 20
			and FP.minutes_on(res, 1, "nobody") == -1,
			"Minutes on the ground: %d and %d" % [FP.minutes_on(res, 1, "fp_gone"), FP.minutes_on(res, 1, "fp_short")])
	var lines: Array = FP.report_lines(res, 0, rows)
	_check(lines.size() == 1 and str(lines[0]["id"]) == "fp_gone" and str(lines[0]["text"]).ends_with(": 31 touches, no goals."),
			"Report: only the one who played most of it (%s)" % str(lines))
	res["players"]["fp_short"]["goals"] = 1.0
	lines = FP.report_lines(res, 0, rows)
	_check(lines.size() == 2 and str(lines[1]["id"]) == "fp_short",
			"Report: a goal off the bench is said too")
	_check(FP.report_lines(res, 1, rows).is_empty(), "Report: nothing when he is on your side of the sheet")


## A Fremantle player let go and now on the next opponent's list: one line under
## the poster, his name in his new club's ink and a tap on it opens him; nothing
## for one who never played for you. After the match the report says what he did,
## only when he played.
func _test_former_player() -> void:
	var db = root.get_node("GameDB")
	var kit = load("res://scripts/ui/UiKit.gd")
	var FP = load("res://scripts/sim/FormerPlayers.gd")
	_reset()
	_state.set_setting("seen_weekly_loop_intro", true)
	_state.start_season("FRE", db.club_list("FRE"))
	root.size = Vector2i(390, 844)
	var opp := str(_state.my_next_opponent()["code"])
	var hub := await _open_hub()
	_check(Hub.former_players(self, hub, true).is_empty(),
			"No former-player line when none of yours is on their list")
	hub.queue_free()
	await _settle()
	# Your best player, delisted after 42 games, and one who never played for
	# you, both now with the opponent.
	var mine: Array = _state.season.lists["FRE"]
	var best_i := 0
	for i in range(mine.size()):
		if int(Ovr.of(mine[i], 0)) > int(Ovr.of(mine[best_i], 0)):
			best_i = i
	var gone: Dictionary = mine[best_i]
	var never: Dictionary = mine[(best_i + 1) % mine.size()]
	for p in [gone, never]:
		mine.remove_at(mine.find(p))
		if _state.my_list.has(p):
			_state.my_list.erase(p)
		p["club"] = opp
		(_state.season.lists[opp] as Array).append(p)
	gone["career"] = {"games": 42, "goals": 11, "stints": [["FRE", 2023, 2026, 42, 11]], "through": 2025, "unknown": []}
	never["career"] = {"games": 0, "goals": 0, "stints": [], "through": 2025, "unknown": []}
	_state.season_wrap = {"year": _state.season_year, "outs": [{"id": str(gone["id"]), "how": "delisted"},
			{"id": str(never["id"]), "how": "delisted"}], "seen": true}
	var gname: String = db.player_display_name(gone)
	var want := "%s, 42 games for us, now plays for %s." % [gname, db.club_name(opp)]
	for sz in [Vector2i(390, 844), Vector2i(1280, 720)]:
		var tag := "%dx%d" % [sz.x, sz.y]
		root.size = sz
		hub = await _open_hub()
		current_scene = hub
		var got := Hub.former_players(self, hub, true)
		_check(got.size() == 1 and _plain(got[0]) == want,
				"%s: one line for the player you let go, not for one who never played for you (%s)" % [tag, " | ".join(got.map(func(c): return _plain(c)))])
		var line: Control = got[0] if not got.is_empty() else null
		var ink := (line as RichTextLabel).text if line is RichTextLabel else ""
		_check(ink.contains("[color=#%s]" % kit.club_ink(opp).to_html(false)) and not ink.contains(kit.club_ink("FRE").to_html(false)),
				"%s: his name wears %s's ink, not yours" % [tag, opp])
		if line is RichTextLabel:
			var sc: Node = line.get_parent()
			while sc != null and not (sc is ScrollContainer):
				sc = sc.get_parent()
			if sc != null:
				(sc as ScrollContainer).ensure_control_visible(line)
				await _settle()
			var opened := await _tap_scan(line, hub)
			var sheet: Node = hub.get_node_or_null("PlayerProfile")
			var shown := ""
			if sheet != null:
				shown = (Sheets.profile_name(self, sheet, true) as Label).text
			_check(opened and shown == gname, "%s: a tap on his name opens his profile (got '%s')" % [tag, shown])
		hub.queue_free()
		current_scene = null
		await _settle()
	# His role now leads: made their captain.
	_state.captaincy[opp] = {"slots": [{"id": str(gone["id"]), "role": "captain"}], "since": _state.season_year}
	var rows: Array = _state.former_players(opp)
	_check(rows.size() == 1 and FP.poster_line(rows[0], gname, db.club_name(opp)) == "%s, 42 games for us, now %s's captain." % [gname, db.club_name(opp)],
			"His captaincy at his new club is in the line")
	# The match: the report line is there exactly when he played most of it or kicked one.
	root.size = Vector2i(390, 844)
	_mine_only("FRE")
	_check(_state.prepare_interactive_match(), "A live match against your former player is prepared")
	var m: Control = load("res://scenes/MatchScene.tscn").instantiate()
	root.add_child(m)
	await _settle()
	var box: Node = Match.coach_box(self, m, true)
	var start: Button = Match.start_button(self, box, true) if box != null else null
	if start != null:
		start.emit_signal("pressed")
		await _settle()
	m.call("_on_skip")
	for i in range(60):
		await process_frame
	var res: Dictionary = m.get("_res")
	var me := 0 if str(res.get("home", "")) == "FRE" else 1
	var expect: Array = FP.report_lines(res, me, _state.former_players(opp))
	var lines := Match.former_against(self, m)
	var mins: int = FP.minutes_on(res, 1 - me, str(gone["id"]))
	# The screen draws exactly what the rule gives (the rule's own cases are
	# checked above); whether this seeded match clears 60 minutes or a goal
	# moves with every match-engine change.
	var same := lines.size() == expect.size()
	if same and not expect.is_empty():
		same = _plain(lines[0]) == str(expect[0]["text"]) and _plain(lines[0]).begins_with(gname + " against his old side: ")
	_check(same, "The report says what he did against you, exactly when the rule does (%d minutes, %d expected: %s)" % [mins, expect.size(), " | ".join(lines.map(func(c): return _plain(c)))])
	var st: Dictionary = (res.get("players", {}) as Dictionary).get(str(gone["id"]), {})
	_check(lines.is_empty() or _plain(lines[0]).contains(": %d touch" % int(float(st.get("disposals", 0.0)))),
			"The report's touches are his from this match")
	m.queue_free()
	await _settle()



## Storylines before the bounce (T5.Q9, "Build, 100+ games"): the rules on
## their own. 100 games at the old club earns a line, 99 does not; your man
## meeting his old club and theirs meeting yours; most games first; an id
## another line already names is left out; the line says the stored games.
func _test_old_club_rules() -> void:
	var OC = load("res://scripts/sim/OldClubLines.gd")
	var hundred := {"id": "oc_100", "club": "FRE", "career": {"stints": [["CAR", 2014, 2019, 60, 9], ["FRE", 2020, 2025, 50, 3], ["CAR", 2026, 2027, 40, 2]]}}
	var ninety_nine := {"id": "oc_99", "club": "FRE", "career": {"stints": [["CAR", 2015, 2022, 99, 12], ["FRE", 2023, 2025, 30, 1]]}}
	var theirs := {"id": "oc_theirs", "club": "CAR", "career": {"stints": [["FRE", 2012, 2022, 187, 40], ["CAR", 2023, 2025, 44, 6]]}}
	var home := {"id": "oc_home", "club": "CAR", "career": {"stints": [["CAR", 2010, 2025, 250, 80]]}}
	# The rules take the count as given; this one sums the stored stints.
	var stints := func(p: Dictionary, club: String) -> int:
		var g := 0
		for st in p["career"]["stints"]:
			if str(st[0]) == club:
				g += int(st[3])
		return g
	var rows: Array = OC.rows([ninety_nine, hundred], [home, theirs], "FRE", "CAR", stints)
	_check(rows.size() == 2 and str(rows[0]["id"]) == "oc_theirs" and str(rows[1]["id"]) == "oc_100",
			"Old club: 100 games earns a line, 99 does not, nor his own club; most games first (%s)" % str(rows.map(func(r): return r["id"])))
	_check(rows.size() == 2 and str(rows[0]["old"]) == "FRE" and not bool(rows[0]["mine"])
			and str(rows[1]["old"]) == "CAR" and bool(rows[1]["mine"]) and int(rows[1]["games"]) == 100,
			"Old club: which club and whose man come from the stints")
	_check(OC.rows([hundred], [theirs], "FRE", "CAR", stints, {"oc_theirs": true}).size() == 1
			and OC.rows([hundred], [], "", "CAR", stints).is_empty() and OC.rows([hundred], [], "CAR", "CAR", stints).is_empty()
			and OC.rows([hundred], [], "FRE", "CAR", Callable()).is_empty(),
			"Old club: a player already named is not told twice; none without two clubs or a count")
	var counted: Array = OC.rows([ninety_nine], [], "FRE", "CAR", func(_p, _c): return 100)
	_check(counted.size() == 1 and int(counted[0]["games"]) == 100,
			"Old club: the count given (this season included) decides the 100")
	if rows.size() < 2:
		return
	_check(OC.line(rows[1], "Jack Gunston", "Carlton") == "Jack Gunston faces his old club: 100 games for Carlton."
			and OC.line(rows[0], "Sam Walsh", "Fremantle") == "Sam Walsh faces his old club: 187 games for us.",
			"Old club lines: %s | %s" % [OC.line(rows[1], "Jack Gunston", "Carlton"), OC.line(rows[0], "Sam Walsh", "Fremantle")])
	# That MatchSim never names OldClubLines is a static lint: tools/lint/boundaries.py.


## The Hub's preview: a Fremantle man on 100 games for the opponent gets a line,
## one on 99 does not, and their man on 151 for Fremantle gets one; each line
## reads his stored games. Three lines at most; a tap on the name opens him.
func _test_old_club_preview() -> void:
	var db = root.get_node("GameDB")
	var Sq = load("res://scripts/sim/Squad.gd")
	_reset()
	_state.set_setting("seen_weekly_loop_intro", true)
	_state.start_season("FRE", db.club_list("FRE"))
	root.size = Vector2i(390, 844)
	var opp := str(_state.my_next_opponent()["code"])
	# A clean slate: nobody in either list has a record anywhere.
	var blank := {}
	for p in _state.season.lists["FRE"] + _state.season.lists[opp] + _state.my_list:
		p["career"] = {"games": 0, "goals": 0, "stints": [], "through": 2025, "unknown": []}
		blank[str(p.get("id", ""))] = true
	var hub := await _open_hub()
	_check(blank.size() > 40 and Hub.old_clubs(self, hub, true).is_empty(),
			"No old-club line when no one has played for the other club")
	hub.queue_free()
	await _settle()
	# The squads hold match copies: edit the list's own records of the picked men.
	var by_id := {}
	for p in _state.my_list + _state.season.lists[opp]:
		by_id[str(p.get("id", ""))] = p
	var their_sq = Sq.new(db.club_name(opp), _state.season.lists[opp], true, opp, _state.season.selections.get(opp, {}))
	var mine: Array = _state.my_squad().ground.map(func(p): return by_id.get(str(p.get("id", "")), {}))
	var theirs: Array = their_sq.ground.map(func(p): return by_id.get(str(p.get("id", "")), {}))
	_check(mine.size() >= 4 and theirs.size() >= 1, "Both sides are picked (%d, %d)" % [mine.size(), theirs.size()])
	if mine.size() < 4 or theirs.is_empty():
		return
	var a: Dictionary = mine[0]
	var b: Dictionary = mine[1]
	var t: Dictionary = theirs[0]
	a["career"] = {"games": 160, "goals": 25, "stints": [[opp, 2016, 2021, 100, 20], ["FRE", 2022, 2025, 60, 5]], "through": 2025, "unknown": []}
	b["career"] = {"games": 159, "goals": 25, "stints": [[opp, 2016, 2021, 99, 20], ["FRE", 2022, 2025, 60, 5]], "through": 2025, "unknown": []}
	t["career"] = {"games": 201, "goals": 43, "stints": [["FRE", 2014, 2022, 151, 40], [opp, 2023, 2025, 50, 3]], "through": 2025, "unknown": []}
	var an: String = db.player_display_name(a)
	var bn: String = db.player_display_name(b)
	var tn: String = db.player_display_name(t)
	var want := ["%s faces his old club: 151 games for us." % tn,
			"%s faces his old club: 100 games for %s." % [an, db.club_name(opp)]]
	hub = await _open_hub()
	current_scene = hub
	var got := Hub.old_clubs(self, hub, true)
	var said: Array = got.map(func(c): return _plain(c))
	_check(said == want, "The preview says the 100-game men from their records, not the 99 (%s)" % " | ".join(said))
	_check(not " ".join(said).contains(bn), "No line for %s on 99 games" % bn)
	if not got.is_empty():
		var line: Control = got[0]
		var sc: Node = line.get_parent()
		while sc != null and not (sc is ScrollContainer):
			sc = sc.get_parent()
		if sc != null:
			(sc as ScrollContainer).ensure_control_visible(line)
			await _settle()
		var opened := await _tap_scan(line, hub)
		var sheet: Node = hub.get_node_or_null("PlayerProfile")
		var shown := ""
		if sheet != null:
			shown = (Sheets.profile_name(self, sheet, true) as Label).text
		_check(opened and shown == tn, "A tap on his name opens his profile (got '%s')" % shown)
	hub.queue_free()
	current_scene = null
	await _settle()
	# Four with a long record: three lines, the most games first.
	mine[2]["career"] = {"games": 130, "goals": 1, "stints": [[opp, 2012, 2025, 130, 1]], "through": 2025, "unknown": []}
	mine[3]["career"] = {"games": 120, "goals": 1, "stints": [[opp, 2012, 2025, 120, 1]], "through": 2025, "unknown": []}
	hub = await _open_hub()
	got = Hub.old_clubs(self, hub, true)
	said = got.map(func(c): return _plain(c))
	_check(said.size() == 3 and str(said[0]).ends_with("151 games for us.") and str(said[1]).ends_with("130 games for %s." % db.club_name(opp))
			and str(said[2]).ends_with("120 games for %s." % db.club_name(opp)),
			"At most three storylines, the most games first (%s)" % " | ".join(said))
	hub.queue_free()
	await _settle()

## Touch along a line until a profile opens on `host`.
func _tap_scan(label: Control, host: Node) -> bool:
	var r := label.get_global_rect()
	var y := r.position.y + 8.0
	while y < r.end.y:
		var x := r.position.x + 4.0
		while x < r.end.x:
			for down in [true, false]:
				var t := InputEventScreenTouch.new()
				t.index = 0
				t.position = Vector2(x, y)
				t.pressed = down
				Input.parse_input_event(t)
				Input.flush_buffered_events()
				await process_frame
			await process_frame
			await process_frame
			if host.get_node_or_null("PlayerProfile") != null:
				return true
			x += 5.0
		y += 14.0
	return false


## The opposition facts on the hub are facts only (director, 2026-11-08: "These
## functions all belong to the pregame so it's just repetitive"): each fact the
## hub states is its line from opponent_facts, with no response cards under it
## and no gap where they were, and every name in it wears his club's ink. Tag,
## defensive set-up and game plan stay on the pre-bounce setup. Play match
## takes a real tap: with Watch chosen it opens the match preview, with Skip
## chosen it opens your match skipped.
func _test_facts_without_options() -> void:
	var db = root.get_node("GameDB")
	var NI = load("res://scripts/ui/NameInk.gd")
	var kit = load("res://scripts/ui/UiKit.gd")
	# Two clubs whose first opponent (seed 2031) has two or more facts, one
	# naming a player: on the director's ratings (row 200) Brisbane's, Gold
	# Coast, sits mid-table in every line, so the Bulldogs (v Adelaide) stand in.
	# On the rebuilt ratings (2026-11-26) Fremantle's, Collingwood, has no
	# defender who reads the ball well enough to play loose and no top-ten
	# player, so no fact names anyone: Geelong (v Melbourne) stands in. On the
	# step 6.2 ratings (2026-12-01) Adelaide sits mid-table in every line with
	# no top-ten player, so no fact at all: Carlton (v Port Adelaide) stands in.
	for club in ["GEE", "CAR"]:
		_reset()
		_state.set_setting("seen_weekly_loop_intro", true)
		_state.start_season(club, db.club_list(club))
		for sz in [Vector2i(390, 844), Vector2i(1280, 720)]:
			var tag := "%s %dx%d" % [club, sz.x, sz.y]
			root.size = sz
			_state.set_match_way("watch")
			var hub := await _open_hub()
			var opp := str(_state.my_next_opponent()["code"])
			var facts: Array = _state.opponent_facts(opp)
			var index: Dictionary = NI.from_lists(_state.season.lists)
			var opp_ink := "[color=#%s]" % kit.club_ink(opp).to_html(false)
			var said := true
			var close := true
			var inked := true
			var named := 0
			var opp_named := 0
			var bad := ""
			for i in range(facts.size()):
				var fl: Control = Hub.fact(self, i, hub, true)
				var ok: bool = fl != null and _plain(fl) == str(facts[i]["text"])
				if not ok and bad == "":
					bad = "Fact_%d: %s" % [i, _plain(fl) if fl != null else "missing"]
				said = said and ok
				# A name in the fact wears his club's ink: the line is the
				# NameInk markup of its words, the opponent's in theirs.
				var want: String = NI.markup(str(facts[i]["text"]), index)
				if want != "":
					named += 1
					inked = inked and fl is RichTextLabel and (fl as RichTextLabel).text == want
					if want.contains(opp_ink):
						opp_named += 1
				if i > 0 and fl != null:
					# Each stands in its own row, after its mark.
					var before: Control = Hub.fact(self, (i - 1), hub, true)
					close = close and before != null and before.get_parent().get_parent() == fl.get_parent().get_parent() \
							and fl.get_parent().get_index() == before.get_parent().get_index() + 1
			_check(facts.size() >= 2 and said, "%s: each opposition fact is on the hub, word for word (%d facts) %s" % [tag, facts.size(), bad])
			_check(close, "%s: each fact follows the one before it, nothing left between them" % tag)
			_check(named > 0 and inked and opp_named > 0,
					"%s: each name in a fact wears his club's ink, %s's own in theirs (%d named, %d in %s ink)" % [
						tag, opp, named, opp_named, opp])
			var cards := Hub.fact_options(self, hub, true)
			_check(cards.is_empty(), "%s: no response cards under the facts (%d found)" % [tag, cards.size()])
			hub.queue_free()
			await _settle()
		# Skip chosen: the main button says Skip to full time.
		root.size = Vector2i(390, 844)
		_state.set_match_way("skip")
		var hub2 := await _open_hub()
		var play: Button = Hub.play_button(self, hub2, true)
		_check(play != null and play.text == "Skip to full time",
				"%s: with Skip chosen the main button says Skip to full time (%s)" % [club, play.text if play != null else "none"])
		hub2.queue_free()
		await _settle()
		# The setting outlives _reset: put Watch back for the suites after this one.
		_state.set_match_way("watch")
	root.size = Vector2i(390, 844)
	await _play_tap_routes()


## A real tap on the hub's main button, the way a finger reaches it: with Watch
## chosen, Play match opens the match preview; with Skip chosen, Skip to full
## time opens your match, taken as a skip (director, 2026-11-08: the hub's
## facts carry no response cards, so nothing turns a Skip into a Watch).
func _play_tap_routes() -> void:
	var db = root.get_node("GameDB")
	var router = root.get_node("Router")
	var vignettes_were: bool = _state.vignettes_on()
	# One career for both: Watch only opens the preview, so Skip meets the same
	# unplayed Round 1, with only your match in it.
	_reset()
	_state.set_vignettes_on(false)
	_state.start_season("FRE", db.club_list("FRE"))
	_mine_only("FRE")
	for way in ["watch", "skip"]:
		_state.set_match_way(way)
		router.stack = []
		router.go("hub")
		await _settle()
		var hub: Node = get_current_scene()
		var play: Button = Hub.play_button(self, hub, true) if hub != null else null
		var why: String = await Tap.tap(play) if play != null else "missing"
		var want := "MatchPreviewScene" if way == "watch" else "MatchScene"
		var at: Node = null
		var saw_box := false
		for i in range(120):
			await process_frame
			at = get_current_scene()
			if at != null and at.name == "MatchScene":
				saw_box = saw_box or Match.coach_box(self, at, true) != null
			# A skip is let run to its full time before the screen is put away.
			if at != null and at.name == want and (way == "watch" or bool(at.get("_fulltime_shown"))):
				break
		var landed := at != null and at.name == want
		if way == "watch":
			_check(why == "" and landed and MatchPreview.continue_button(self, at, true) != null,
					"Watch chosen: a real tap on Play match opens the match preview (%s, %s)" % [
						why, str(at.name) if at != null else "none"])
		else:
			# MatchScene takes the skip and puts the live way back to Watch, so
			# the proof is the screen: full time, no coach box on the way.
			var ft := landed and bool(at.get("_fulltime_shown"))
			_check(why == "" and ft and not saw_box and _state.pending_sim == null,
					"Skip chosen: a real tap on Skip to full time takes your match straight to full time (%s, %s, full time %s, coach box %s)" % [
						why, str(at.name) if at != null else "none", str(ft), str(saw_box)])
		if at != null:
			at.queue_free()
		_state.pending_sim = null
		_state.pending_match = {}
		router.stack = []
		await _settle()
	_state.set_match_way("watch")
	_state.set_vignettes_on(vignettes_were)


## No one tags ruckmen (director, 2026-10-18): across every club's list, a
## ruck-first player is never a tag target, whatever else he lists.
func _test_no_ruck_tag() -> void:
	var db = root.get_node("GameDB")
	_reset()
	_state.start_season("FRE", db.club_list("FRE"))
	var RT = load("res://scripts/sim/Ratings.gd")
	var MSX = load("res://scripts/sim/MatchSim.gd")
	var ruck_seen := 0
	var ruck_ok := true
	var clubs_seen := 0
	for code in _state.season.lists:
		clubs_seen += 1
		for p in _state.season.lists[code]:
			if str(RT.positions(p)[0]) == "RUCK":
				ruck_seen += 1
				var in_mid: Dictionary = (p as Dictionary).duplicate(true)
				in_mid["own_role"] = "RUCK"
				in_mid["role"] = "MID"
				ruck_ok = ruck_ok and not MSX.can_be_tagged(p) and not MSX.taggable(in_mid)
	_check(ruck_ok and clubs_seen >= 18 and ruck_seen > 18,
			"No ruck-first player on any club's list can be tagged, even picked in the midfield (%d clubs, %d rucks)" % [clubs_seen, ruck_seen])


## Every match-day gate's gain and cost carry the sim's own constants (bible
## §4, director 2026-10-18); the templates hold no figure.
func _test_gate_odds() -> void:
	_gate_odds()


func _reset() -> void:
	_state.reset()
	_state.career_seed = SUITE_SEED
	_state.replay_seed = SUITE_SEED


## The coming round with only `code`'s match left in it, where a test reads
## only that club's week: the other matches are most of a round's time.
func _mine_only(code: String) -> void:
	var s = _state.season
	if s == null or s.round_index >= s.fixture.size():
		return
	var rm: Array = s.fixture[s.round_index]
	for m in rm.duplicate():
		if str(m["home"]) != code and str(m["away"]) != code:
			rm.erase(m)


## Straight to September: the home and away season is not under test, only
## the finals weeks after it.
func _to_finals() -> void:
	_state.season.round_index = _state.season.fixture.size()
	_state.ensure_finals()


## The status line over the bracket on every path a side can take through the finals: a
## qualifying final's loser is still alive (the double chance), every other loser's season
## has ended, the premiers say so (found by uiart: "Our season ended in the Qualifying
## Final 2" over a side in the Grand Final).
func _test_finals_status_paths() -> void:
	var db = root.get_node("GameDB")
	_reset()
	_state.start_season("FRE", db.club_list("FRE"))
	var top: Array = ["A1", "A2", "A3", "A4", "A5", "A6", "A7", "A8", "A9", "A10"]
	var me := "A1"
	var cases := [
		["a week off in the wildcard round", {}, false, "Still alive"],
		["lost the qualifying final", {"L_QF1": me}, false, "Still alive"],
		["lost the qualifying final, won the semi", {"L_QF1": me, "W_SF1": me}, false, "Still alive"],
		["lost the qualifying final, won the semi and the preliminary final", {"L_QF1": me, "W_SF1": me, "W_PF1": me}, false, "Still alive"],
		["lost the qualifying final, then the semi", {"L_QF1": me, "L_SF1": me}, false, "season ended in the Semi Final 1"],
		["won the qualifying final, lost the preliminary final", {"W_QF1": me, "L_PF1": me}, false, "season ended in the Preliminary Final 1"],
		["lost an elimination final", {"L_EF1": me}, false, "season ended in the Elimination Final 1"],
		["lost a wildcard final", {"L_WC1": me}, false, "season ended in the Wildcard Final 1"],
		["lost the Grand Final", {"W_QF1": me, "L_GF": me}, true, "season ended in the Grand Final"],
		["won the Grand Final", {"W_QF1": me, "W_GF": me}, true, "Premiers"],
	]
	for c in cases:
		var f: Dictionary = {"week": 5, "top": top, "slots": (c[1] as Dictionary).duplicate(), "weeks": [], "premier": "", "runner_up": "", "done": bool(c[2])}
		if str(c[3]) == "Premiers":
			f["premier"] = me
		var sea = _state.season
		var saved: Dictionary = sea.finals
		sea.finals = f
		var host := MarginContainer.new()
		root.add_child(host)
		var fb = load("res://scripts/ui/FinalsBracket.gd").new()
		host.add_child(fb)
		fb.setup(sea, me, func(_md): pass)
		await _settle()
		var you: Label = fb.find_child("FinalsYou", true, false)
		var text := you.text if you != null else "-"
		if str(c[3]) == "Premiers":
			# The premiers' cup says it (#736): one "Premiers" over the club's name, and
			# the status line under it stays silent rather than saying it twice.
			var said := ""
			for n in fb.find_children("*", "Label", true, false):
				if (n as Label).text == "Premiers":
					said = (n as Label).text
			_check(said == "Premiers", "Finals status, %s: the cup reads Premiers (%s)" % [c[0], said])
			_check(fb.find_child("FinalsPremier", true, false) != null, "Finals status, %s: the cup names the club" % c[0])
			_check(you == null, "Finals status, %s: the line under it does not say it twice (%s)" % [c[0], text])
		else:
			_check(text.contains(str(c[3])), "Finals status, %s: reads %s (%s)" % [c[0], c[3], text])
		if str(c[3]) == "Still alive":
			_check(not text.contains("ended"), "Finals status, %s: never says the season ended" % c[0])
		host.queue_free()
		sea.finals = saved
		await _settle()


## The cup on the finals series (director, 2026-10-14): the real cup art over
## the Grand Final before it is played, phone and PC, and big in the
## premier's colour once it is won. Every match is still there to tap.
func _test_finals_cup() -> void:
	var db = root.get_node("GameDB")
	var kit = load("res://scripts/ui/UiKit.gd")
	_reset()
	_state.start_season("FRE", db.club_list("FRE"))
	_to_finals()
	var guard := 0
	while guard < 400 and not _state.season.is_season_over():
		var f: Dictionary = _state.season.finals
		if not f.is_empty() and int(f.get("week", 1)) >= 5:
			break
		_state.advance()
		guard += 1
	for decided in [false, true]:
		if decided:
			guard = 0
			while guard < 10 and not _state.season.is_season_over():
				_state.advance()
				guard += 1
		for sz in [Vector2i(390, 844), Vector2i(1280, 720)]:
			var tag := "%dx%d %s" % [sz.x, sz.y, "decided" if decided else "Grand Final week"]
			root.size = sz
			var host := MarginContainer.new()
			root.add_child(host)
			host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			var tapped := []
			var fb = load("res://scripts/ui/FinalsBracket.gd").new()
			host.add_child(fb)
			fb.setup(_state.season, _state.my_club, func(md): tapped.append(str(md["tag"])))
			fb.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			await _settle()
			var gf: Button = fb.find_child("Final_GF", true, false)
			if not decided:
				var cup: Control = fb.find_child("FinalsCup", true, false)
				var art: TextureRect = cup.find_child("Art_premiership_cup", true, false) if cup != null else null
				_check(art != null and art.texture.resource_path == "res://assets/honours/premiership_cup.png" and art.modulate == Color.WHITE
						and art.size.y >= 120.0,
						"%s: the real cup stands over the Grand Final, silver, %d tall" % [tag, int(art.size.y) if art != null else 0])
				_check(gf != null and cup != null and cup.get_global_rect().end.y <= gf.global_position.y + 0.5
						and Rect2(Vector2.ZERO, Vector2(sz)).encloses(cup.get_global_rect()) and gf.size.y >= 44.0,
						"%s: the cup is whole on the screen and the Grand Final sits under it, a thumb tall" % tag)
				if sz.x < 600:
					_check(fb.find_child("FinalsCupBand", true, false) != null and (fb.find_child("FinalsCupBand", true, false) as Control).mouse_filter == Control.MOUSE_FILTER_IGNORE,
							"%s: with both Grand Finalists known the cup stands between their colours" % tag)
				_check(fb.find_child("FinalsRibbons", true, false) == null, "%s: no ribbons before there is a premier" % tag)
				var why: String = await Tap.tap(gf)
				_check(why == "" and tapped == ["GF"], "%s: a real tap still opens the Grand Final (%s)" % [tag, why])
			else:
				var prem := str(_state.season.finals.get("premier", ""))
				var hero: Control = fb.find_child("FinalsHero", true, false)
				var art: TextureRect = hero.find_child("Art_premiership_cup", true, false) if hero != null else null
				_check(art != null and art.texture.resource_path == "res://assets/honours/premiership_cup.png" and art.size.y >= 130.0,
						"%s: the premiers' cup is the real art, big (%d)" % [tag, int(art.size.y) if art != null else 0])
				var wash = hero.find_child("FinalsWash", true, false) if hero != null else null
				var ink: Color = kit.club_ink(prem)
				_check(wash != null and kit.contrast((wash.colour as Color).darkened(0.2), Color.WHITE) >= 3.5
						and (absf((wash.colour as Color).h - ink.h) < 0.03 or ink.s < 0.1),
						"%s: the cup stands in the premier's own colour, dark enough for white type (%s for %s)" % [tag, (wash.colour as Color).to_html(false) if wash != null else "-", prem])
				var who: Label = hero.find_child("FinalsPremier", true, false) if hero != null else null
				var whole := who != null and who.text == str(db.club_short(prem))
				for l in (hero.find_children("*", "Label", true, false) if hero != null else []):
					var lab := l as Label
					if lab.size.y + 1.0 < lab.get_combined_minimum_size().y or not hero.get_global_rect().grow(0.5).encloses(lab.get_global_rect()):
						whole = false
					if lab.autowrap_mode == TextServer.AUTOWRAP_OFF and lab.get_theme_font("font").get_string_size(lab.text,
							HORIZONTAL_ALIGNMENT_LEFT, -1, lab.get_theme_font_size("font_size")).x > lab.size.x + 0.5:
						whole = false
				_check(whole and Rect2(Vector2.ZERO, Vector2(sz)).encloses(hero.get_global_rect()),
						"%s: the premiers are named whole beside the cup, on the screen (%s)" % [tag, who.text if who != null else "-"])
				var you: Label = fb.find_child("FinalsYou", true, false)
				var said := 0
				for l in fb.find_children("*", "Label", true, false):
					if (l as Label).is_visible_in_tree() and (l as Label).text.begins_with("Premiers"):
						said += 1
				_check(said == 1 and ((prem == str(_state.my_club) and you == null)
						or (prem != str(_state.my_club) and you != null and you.text != "" and you.global_position.y >= hero.get_global_rect().end.y - 0.5)),
						"%s: 'Premiers' is said once, and your own finish under it unless the cup is yours (%s)" % [tag, you.text if you != null else "the cup is yours"])
				_check(fb.find_child("FinalsCup", true, false) == null, "%s: one cup on the screen, not two" % tag)
				var rib: Control = hero.find_child("FinalsRibbons", true, false) if hero != null else null
				var rib_art: TextureRect = rib.find_child("Art_premiership_ribbons", true, false) if rib != null else null
				var rib_mat: ShaderMaterial = rib_art.material as ShaderMaterial if rib_art != null else null
				var cols: Array = db.club_colours(prem)
				_check(rib_art != null and rib_art.texture.resource_path == "res://assets/honours/premiership_ribbons.png" and rib_mat != null
						and (rib_mat.get_shader_parameter("primary") as Color).is_equal_approx(cols[0])
						and (rib_mat.get_shader_parameter("secondary") as Color).is_equal_approx(cols[1])
						and art != null and rib_art.get_global_rect().is_equal_approx(art.get_global_rect()),
						"%s: the cup wears the premier's ribbons in the club's two colours, laid straight over it (%s)" % [tag, prem])
				var why: String = await Tap.tap(gf) if gf != null and gf.is_visible_in_tree() else "the Grand Final is not shown"
				_check(why == "" and tapped == ["GF"], "%s: a real tap still opens the Grand Final that was played (%s)" % [tag, why])
			host.queue_free()
			await _settle()
	root.size = Vector2i(390, 844)


func _open_hub() -> Control:
	var hub: Control = load("res://scenes/HubScene.tscn").instantiate()
	root.add_child(hub)
	await _settle()
	return hub


func _button(parent: Node, text: String) -> Button:
	if parent == null:
		return null
	for b in parent.find_children("*", "Button", true, false):
		if str(b.text).contains(text):
			return b
	return null


func _screen_text(node: Node) -> String:
	var out := ""
	for n in node.find_children("*", "Label", true, false):
		out += str(n.text) + "\n"
	return out


func _settle() -> void:
	for i in range(6):
		await process_frame


## The finals screen and the hub's finals words follow the season's real
## finals system (bro, 2026-11-23: a 2010 save showed a wildcard round, which
## the AFL brought in only in 2026). Each era's series is played through on a
## phone and a PC: every week's tabs and headings are that year's, no wildcard
## before 2026, every slot fills (the ranked McIntyre and final-six slots
## too), every later final has its routes in, and the hub names the week.
func _test_finals_screen_each_era() -> void:
	var db = root.get_node("GameDB")
	var hub = load("res://scripts/ui/HubScene.gd")
	_reset()
	_state.start_season("FRE", db.club_list("FRE"))
	var base = _state.season
	# [year, clubs, the hub's first-week button, weeks]
	var eras := [[1990, 14, "Play the finals", 4], [1991, 15, "Play the finals", 4], [1993, 15, "Play the finals", 4],
			[1997, 16, "Play the finals", 4], [2010, 16, "Play the finals", 4], [2026, 18, "Play the wildcard", 5]]
	for era in eras:
		var y := int(era[0])
		var codes: Array = (base.clubs as Array).slice(0, int(era[1]))
		var lists := {}
		for c in codes:
			lists[c] = base.lists[c]
		var s = load("res://scripts/sim/Season.gd").new(codes, lists, 7, y)
		s.round_index = s.fixture.size()
		s.start_finals()
		_state.season = s
		_check(s.finals_weeks() == int(era[3]), "%d: %d finals weeks (%d)" % [y, int(era[3]), s.finals_weeks()])
		_check(str(hub.finals_words(s)[0]) == str(era[2]), "%d: the hub's first finals button reads %s (%s)" % [y, era[2], hub.finals_words(s)[0]])
		_check(SeasonRules.how_finals_work(s.finals_format()).contains("top %d" % s.finalists()),
				"%d: how to play names the top %d" % [y, s.finalists()])
		var guard := 0
		while guard < 8:
			guard += 1
			var done: bool = s.is_season_over()
			var name: String = SeasonRules.week_name(s.finals_format(), int(s.finals.get("week", 1)))
			if not done and (s.finals.get("replay", []) as Array).is_empty():
				_check(str(hub.finals_words(s)[1]).begins_with(name.substr(0, 4)),
						"%d week %d: the hub heads the week %s (%s)" % [y, int(s.finals["week"]), name, hub.finals_words(s)[1]])
			for sz in [Vector2i(390, 844), Vector2i(1280, 720)]:
				root.size = sz
				var host := MarginContainer.new()
				root.add_child(host)
				host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
				var fb = load("res://scripts/ui/FinalsBracket.gd").new()
				host.add_child(fb)
				fb.setup(s, "FRE", func(_md): pass)
				await _settle()
				var words := []
				for n in fb.find_children("*", "Control", true, false):
					if n is Label or n is Button:
						words.append(str(n.text))
				var all := " | ".join(words)
				_check(all.to_lower().contains("wildcard") == (y >= 2026),
						"%d %dx%d week %d: a wildcard round only from 2026 (%s)" % [y, sz.x, sz.y, int(s.finals["week"]), all.left(300)])
				# The whole series is drawn at once, week by week, on a phone too.
				var drawn: Control = fb.find_child("FinalsStage", true, false)
				var finals := 0
				for w in fb._weeks():
					finals += (w[2] as Array).size()
				_check(drawn != null and drawn.get_child_count() == s.finals_weeks()
						and fb.find_children("Final_*", "Button", true, false).size() == finals,
						"%d %dx%d: the series is drawn whole, its %d weeks and %d finals" % [y, sz.x, sz.y, s.finals_weeks(), finals])
				if done:
					_check(not all.contains("Winner of") and not all.contains("Loser of") and not all.contains("-placed")
							and not all.contains(" winner") and not all.contains(" loser")
							and not all.contains("highest") and not all.contains("To be decided"),
							"%d %dx%d: once the flag is decided every final shows its clubs (%s)" % [y, sz.x, sz.y, all.left(400)])
					# Every final after week one has a route in from each side that is not a seed.
					var routes: Array = fb._routes()
					var weeks: Array = fb._weeks()
					for w in range(1, weeks.size()):
						for m in weeks[w][2]:
							var want := 0
							for side in [str(m[2]), str(m[3])]:
								want += 0 if side.begins_with("S") else 1
							var have := routes.filter(func(r): return str(r[1]) == str(m[0])).size()
							_check(have == want, "%d: %s has %d routes in (%d)" % [y, m[0], want, have])
				host.queue_free()
				await _settle()
			if done:
				break
			s.play_finals_week()
		_check(s.is_season_over(), "%d: the series reached a premier" % y)
	root.size = Vector2i(1280, 720)
	_state.season = base


## Premiership streamers (director, 2026-11-04: particles only for the
## premiership and the Brownlow reveal). They fall once when the finals series
## opens with the flag decided, in the premiers' two colours, go through a
## finger, stay clear of Done, and play nowhere else.
func _test_premiership_streamers() -> void:
	var db = root.get_node("GameDB")
	var feel = load("res://scripts/ui/Feel.gd")
	var kit = load("res://scripts/ui/UiKit.gd")
	_reset()
	_state.start_season("FRE", db.club_list("FRE"))
	# The first postseason's intro (FirstVisitIntro, once per career) is its own
	# test: seen already here, so it never lies over Finals. Whether it comes up
	# on these hubs otherwise turns on whether the seeded season leaves a press
	# conference waiting after the Grand Final, which it is held back behind.
	_state.mark_intro_seen("postseason")
	_state.set_setting("seen_weekly_loop_intro", true)
	_state.season.round_index = _state.season.fixture.size() - 1
	_mine_only("FRE")
	_state.advance()
	if not _state.training_report.is_empty():
		_state.training_report["dismissed"] = true
	root.size = Vector2i(390, 844)
	feel.test_motion = true
	var hub: Control = await _open_hub()
	await _clear_hub(hub)
	# September, the flag not yet decided: the series opens with no streamers.
	hub.call("_show_finals")
	await _frames(20)
	_check(Hub.finals_sheet(self, hub, true) != null
			and Hub.premiership_streamers(self, hub, true).is_empty(),
			"Before the Grand Final the finals series has no streamers")
	hub.call("_close_finals")
	hub.queue_free()
	await _settle()
	var guard := 0
	while not _state.season.is_season_over() and guard < 12:
		_state.advance()
		guard += 1
	var premier := str(_state.season.finals.get("premier", ""))
	_check(premier != "", "A premier to celebrate")
	if not _state.training_report.is_empty():
		_state.training_report["dismissed"] = true
	# Reduced motion: nothing falls.
	feel.reduced = true
	hub = await _open_hub()
	await _clear_hub(hub)
	hub.call("_show_finals")
	await _settle()
	_check(Hub.premiership_streamers(self, hub, true).is_empty(),
			"With Reduced motion on, no streamers fall")
	hub.call("_close_finals")
	hub.queue_free()
	await _settle()
	feel.reduced = false
	feel.moved.clear()
	hub = await _open_hub()
	await _clear_hub(hub)
	var series: Button = Hub.finals_button(self, hub, true)
	await Tap.steady(series)
	var why: String = await Tap.tap(series) if series != null else "no Finals button"
	await _frames(20)
	var found := Hub.premiership_streamers(self, hub, true)
	_check(why == "" and found.size() == 1, "The flag decided: a tap on Finals starts the streamers (%s, %d)" % [why, found.size()])
	if found.size() != 1:
		feel.test_motion = false
		hub.queue_free()
		return
	var fall: Control = found[0]
	fall.set_process(false)   # the test moves the clock
	var want: Array = [kit.club_ink(premier), kit.club_ink_second(premier)]
	var cols: Array = fall.get("colours")
	# Whoever this seed's premier is: Collingwood's black and white both read
	# white on the dark page, so two different inks are checked on a fixed club below.
	_check(str(fall.get("club")) == premier and cols.size() == 2 and (cols[0] as Color).is_equal_approx(want[0])
			and (cols[1] as Color).is_equal_approx(want[1]),
			"The streamers are the premiers' two colours (%s)" % premier)
	_check(feel.moved.count("streamers") == 1, "They start once")
	var done: Button = Hub.finals_done(self, hub, true)
	var both := false
	var clear := true
	var t := 0.2
	while t < float(fall.get("DURATION")):
		fall.call("seek", t)
		var seen := [false, false]
		for r in fall.call("ribbons"):
			var c: Color = r[1]
			for i in 2:
				var w: Color = want[i]
				if is_equal_approx(c.r, w.r) and is_equal_approx(c.g, w.g) and is_equal_approx(c.b, w.b):
					seen[i] = true
			for pt in r[0]:
				if (fall.global_position.y + (pt as Vector2).y) >= done.global_position.y:
					clear = false
		if is_equal_approx(t, 1.6):
			both = seen[0] and seen[1]
		t += 0.2
	_check(both, "Mid-fall both colours are on screen")
	_check(clear, "No streamer reaches the Done button at any moment")
	# The board changes when another final is picked: no second fall.
	fall.call("seek", 1.6)
	var drawn: Node = Hub.finals_stage(self, hub, true)
	var tab: Button = null
	if drawn != null:
		for b in drawn.get_parent().find_children("Final_*", "Button", false, false):
			if not (b as Button).disabled and b.name != "Final_GF":
				tab = b
				break
	var tab_why: String = await Tap.tap(tab) if tab != null else "no final to pick"
	await _settle()
	var after := Hub.premiership_streamers(self, hub, true)
	_check(tab_why == "" and after.size() == 1 and after[0] == fall and feel.moved.count("streamers") == 1,
			"A tap goes through the streamers to a final on the bracket, and no second fall starts (%s)" % tab_why)
	# The board names the final picked, whichever it was.
	var on_board := _screen_text(Hub.finals_poster(self, hub, true))
	var picked := ""
	for week in SeasonRules.bracket(_state.season.finals_format()):
		for m in week:
			if tab != null and str(tab.name) == "Final_" + str(m[0]):
				picked = str(m[1])
	_check(picked != "" and on_board.contains(picked), "...and the board shows it (%s: %s)" % [picked, on_board.left(40)])
	# The fall ends and takes itself away; nothing plays again on this visit.
	fall.call("seek", float(fall.get("DURATION")))
	await _settle()
	_check(Hub.premiership_streamers(self, hub, true).is_empty()
			and feel.moved.count("streamers") == 1 and Hub.finals_sheet(self, hub, true) != null,
			"After one fall the streamers are gone and stay gone while the series is open")
	hub.call("_close_finals")
	await _settle()
	# Done under a fall: the finger reaches it.
	hub.call("_show_finals")
	await _frames(20)
	var again := Hub.premiership_streamers(self, hub, true)
	_check(again.size() == 1, "Opening the series again is a new visit: one fall")
	if again.size() == 1:
		(again[0] as Control).set_process(false)
		(again[0] as Control).call("seek", 1.6)
	done = Hub.finals_done(self, hub, true)
	var done_why: String = await Tap.tap(done) if done != null else "no Done"
	await _settle()
	_check(done_why == "" and Hub.finals_sheet(self, hub, true) == null,
			"Done closes the series under falling streamers (%s)" % done_why)
	var box := Control.new()
	root.add_child(box)
	var two: Control = load("res://scripts/ui/PremiershipStreamers.gd").play_over(box, "GCS")
	var gc: Array = two.get("colours") if two != null else []
	_check(gc.size() == 2 and (gc[0] as Color).is_equal_approx(kit.club_ink("GCS"))
			and (gc[1] as Color).is_equal_approx(kit.club_ink_second("GCS"))
			and not (gc[0] as Color).is_equal_approx(gc[1]),
			"A club with two inks gets streamers in both (Gold Coast)")
	box.queue_free()
	feel.test_motion = false
	hub.queue_free()
	await _settle()
	# Nowhere else: only the hub's finals series and the premiership ceremony
	# (director's plan, 2026-11-25) name the streamers.
	var users := []
	_scripts_naming("res://scripts", "PremiershipStreamers", users)
	users.sort()
	_check(users == ["res://scripts/ui/HubScene.gd", "res://scripts/ui/PremiershipStreamers.gd",
			"res://scripts/ui/match/PremiershipCeremony.gd"],
			"Only the finals series and the premiership ceremony play streamers (%s)" % str(users))
	var hub_src := FileAccess.get_file_as_string("res://scripts/ui/HubScene.gd")
	_check(hub_src.count("PremiershipStreamers") == 1, "The hub starts them in one place only")


## Close whatever opened over a fresh hub, as a player would.
func _clear_hub(hub: Control) -> void:
	var guard := 0
	while Press.conference(self, hub, true) != null and guard < 4:
		hub.call("handle_back")
		await _settle()
		guard += 1


## Suites run on a fixed frame clock (60 a second): 20 frames lets a sheet rise.
func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _scripts_naming(dir: String, word: String, out: Array) -> void:
	for d in DirAccess.get_directories_at(dir):
		_scripts_naming(dir + "/" + d, word, out)
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd") and FileAccess.get_file_as_string(dir + "/" + f).contains(word):
			out.append(dir + "/" + f)


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
		push_error(message)


## The words under the pre-match scene are atmosphere, and a final opens with
## its own line. Only a real final counts as one: every final's label does, no
## home-and-away round does, and a missing label is not a final. (Only the
## selection is tested; the fixed words are not.)
## The banner scene's frame budget (web build on a PC ran it slowly): what is the same
## every frame is worked out once, not each frame - the stand ring, the oval's turf and
## markings points - and the banner's tear times are the same as working each piece out.

## Runs one test function; it must make at least one check (tests/functions_ran.gd).
const Ran := preload("res://tests/functions_ran.gd")
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)
func _test_banner_scene_budget() -> void:
	var VG = load("res://scripts/ui/match/VignetteGround.gd")
	var a = VG._ring_columns(74.0, 86.0, 2.1875)
	_check(is_same(a, VG._ring_columns(74.0, 86.0, 2.1875)), "The stand ring is made once, not every frame")
	_check(is_same(VG._ellipse_ring(68.0, 80.0, 0.0, 0.0, 360), VG._ellipse_ring(68.0, 80.0, 0.0, 0.0, 360)),
			"The boundary's points are made once")
	_check(is_same(VG._band(0.0, 12.0), VG._band(0.0, 12.0)), "A mown stripe's points are made once")
	_check(is_same(VG._arc(79.0, 1.0), VG._arc(79.0, 1.0)), "The 50 m arc's points are made once")
	_check((a as Array).size() > 100 and float(a[a.size() - 1][0]) >= TAU - 0.0001, "The ring still closes round the ground")
	var pm = load("res://scripts/ui/match/PreMatchVignette.gd")
	var v = pm.new()
	var crossings := []
	for i in range(23):
		crossings.append([(float(i) - 11.0) * 0.7, 1.0 + float(i) * 0.05])
	var cached: PackedFloat64Array = v._tear_times(crossings)
	_check(cached.size() == pm.BANNER_COLS * pm.BANNER_ROWS, "A tear time for every piece of the banner")
	var cw: float = 2.0 * pm.BANNER_W / pm.BANNER_COLS
	var ch: float = (pm.BANNER_TOP - pm.BANNER_LOW) / pm.BANNER_ROWS
	var same := true
	for c in range(pm.BANNER_COLS):
		for r in range(pm.BANNER_ROWS):
			var want: float = v._tear_time(-pm.BANNER_W + (c + 0.5) * cw, pm.BANNER_LOW + (r + 0.5) * ch, c * 31 + r * 7, crossings)
			if cached[c * pm.BANNER_ROWS + r] != want:
				same = false
	_check(same, "The cached tear times are the piece-by-piece ones")
	v.free()
	var t0 := Time.get_ticks_usec()
	for i in range(200):
		VG._ring_columns(74.0, 86.0, 2.1875)
	_check(Time.get_ticks_usec() - t0 < 50000, "200 frames of the stand ring take under 50 ms (a generous ceiling)")


func _test_pre_match_captions() -> void:
	var db = root.get_node("GameDB")
	_reset()
	_state.start_season("COL", db.club_list("COL"))
	var ground: Array = _state.my_squad().ground
	var pm = load("res://scripts/ui/match/PreMatchVignette.gd")
	_check(pm.is_final("Wildcard Final 1") and pm.is_final("Qualifying Final 2")
			and pm.is_final("Elimination Final 1") and pm.is_final("Semi Final 2")
			and pm.is_final("Preliminary Final 1") and pm.is_final("Grand Final"),
			"Every final's fixture label counts as a final")
	_check(not pm.is_final("Round 1") and not pm.is_final("Round 24") and not pm.is_final(""),
			"No round, and no missing label, counts as a final")
	var final_scene = pm.new()
	final_scene.setup_prematch("COL", "SYD", ground, ground, "Grand Final", true)
	var round_scene = pm.new()
	round_scene.setup_prematch("COL", "SYD", ground, ground, "Round 24", false)
	_check(final_scene.copy == "Finals footy. Here we go.",
			"A final opens with its own line (%s)" % final_scene.copy)
	_check(round_scene.copy == "Warming up",
			"An ordinary round still opens with Warming up (%s)" % round_scene.copy)
	final_scene.free()
	round_scene.free()


## Play match puts the pre-match scene up in the same frame as the tap:
## a couple of seconds of match day (warm-up, final instructions, through the
## banner) while the match is set up, then the match. A tap sends them
## through the banner at once.
func _test_pre_match_scene() -> void:
	var db = root.get_node("GameDB")
	var router = root.get_node("Router")
	for skip in [false, true]:
		_reset()
		_state.start_season("COL", db.club_list("COL"))
		# The round's other matches would play on threads behind this one; the
		# scene is about COL's match alone.
		_mine_only("COL")
		root.size = Vector2i(390, 844)
		var hub: Control = await _open_hub()
		var play := _button(Hub.week_actions(self, hub, true), "Play match")
		play.emit_signal("pressed")
		# Play match opens the match preview first (director, 2026-11-07: its own
		# step before the setup); its Continue starts the match.
		var cont: Button = null
		for i in range(30):
			await process_frame
			var pv := get_current_scene()
			cont = MatchPreview.continue_button(self, pv, true) if pv != null and pv.name == "MatchPreviewScene" else null
			if cont != null:
				break
		_check(cont != null, "Play match opens the match preview, Continue on it")
		if cont == null:
			hub.queue_free()
			return
		cont.emit_signal("pressed")
		var vig = Match.pre_match(self, true)
		_check(vig != null, "Continue cuts to the pre-match scene in the same frame")
		if vig == null:
			hub.queue_free()
			return
		if not skip:
			# The banner is this match's rhyme (Banners.pick on GameState.banner_context).
			var ctx: Dictionary = root.get_node("GameState").banner_context(hub._upcoming_match())
			var want := str(load("res://scripts/core/Banners.gd").pick(ctx))
			_check(vig.banner != "" and vig.banner == (want if want != "" else db.club_name("COL")) 					and str(vig.title).contains(db.club_name("COL")),
					"The scene is your club's: this match's banner and this week's match (%s: %s)" % [str(vig.title), vig.banner])
		var seen := {}
		var frames_before_run := 0
		var frames := 0
		while frames < 900 and (router.current() != "match" or Match.pre_match_layer(self) != null):
			if is_instance_valid(vig):
				if skip and frames == 5:
					var tap := InputEventMouseButton.new()
					tap.button_index = MOUSE_BUTTON_LEFT
					tap.pressed = true
					vig._gui_input(tap)
				seen[str(vig.phase())] = true
				if str(vig.phase()) != "run":
					frames_before_run += 1
			await process_frame
			frames += 1
		if skip:
			_check(frames_before_run <= 8, "A tap sends them through the banner at once (%d frames)" % frames_before_run)
		else:
			_check(seen.has("warm") and seen.has("huddle") and seen.has("run"),
					"Warm-up, final instructions, then through the banner (%s)" % str(seen.keys()))
			_check(frames_before_run >= 100 and frames_before_run <= 240,
					"A couple of seconds of match day, not a wait (%d frames at 60)" % frames_before_run)
		_check(router.current() == "match" and Match.pre_match_layer(self) == null,
				"Then the match, and the scene is gone")
		if get_current_scene() != null:
			get_current_scene().queue_free()
		if is_instance_valid(hub):
			hub.queue_free()
		await process_frame


## The words a line shows, whether a Label or a tinted RichTextLabel carries them.
func _plain(c: Control) -> String:
	if c.has_meta("plain"):
		return str(c.get_meta("plain"))
	if c is Label:
		return (c as Label).text
	return (c as RichTextLabel).get_parsed_text() if c is RichTextLabel else ""


## Each gate's lines name the constant they describe, worked out the way the
## sim uses it, and no template carries a digit of its own.
func _gate_odds() -> void:
	var GO = load("res://scripts/sim/GateOdds.gd")
	var Ms = load("res://scripts/sim/MatchSim.gd")
	var RT = load("res://scripts/sim/Ratings.gd")
	var MU = load("res://scripts/sim/Matchups.gd")
	var digits := RegEx.create_from_string("[0-9]")
	var templates := [GO.GAIN, GO.COST, GO.TAG_GIVES, GO.TAG_TOUCHES, GO.TAG_BREAK_GAIN, GO.TAG_BENCH_COST, GO.TAG_NOBODY_GAIN, GO.TAG_NONE_GAIN, GO.TAG_NONE_COST_ANY, GO.TAG_HOT_GAIN, GO.TAG_HOT_COST, GO.TAG_LEAVE_GAIN, GO.TAG_LEAVE_COST, GO.TAG_MOVE_COST, GO.TAG_STAY_GAIN, GO.SKIP_FIRST, GO.SKIP_LATER,
			GO.FOR_MINUTES, GO.TO_SIREN, GO.TO_BREAK, GO.NONE_GAIN, GO.NONE_COST_RUN, GO.NONE_COST_BOUNCE]
	for d in [GO.BURST_GAIN, GO.BURST_COST]:
		templates.append_array((d as Dictionary).values())
	var literal := templates.filter(func(t): return digits.search(str(t)) != null)
	_check(literal.is_empty(), "No match-day gate template carries a number of its own (%s)" % str(literal))
	var pct := func(x: float) -> String: return GO.pct(x)
	_check(GO.tag_gives().contains(pct.call(Ms.TAGGER_COST)) and GO.tag_gives().contains(pct.call(1.0 - Ms.TAGGER_BALL))
			and str(GO.tag_break_texts("B", "A", 20, 26)[1]).contains(GO.tag_gives())
			and str(GO.tag_break_texts("", "A", 20, 26)[0]).contains(GO.tag_gives())
			and str(GO.tag_break_texts("", "A", 20, 26, "", "C", 23)[1]).contains("C gets his usual 23 touches")
			and str(GO.tag_break_texts("B", "", 0, 26)[0]).begins_with("none"),
			"Tag: the share of his own game given up, from the tagger's constants (%s)" % GO.tag_gives())
	_check(GO.skip_line(1).contains("plan we took in") and GO.skip_line(3).contains("last quarter's calls")
			and GO.skip_line(3).contains("Nothing changed here is kept") and GO.skip_line(1).contains("Nothing changed here is kept"),
			"Skip says what it plays with and that the sheet's other changes are not kept")
	var mins := func(k: String) -> String: return str(roundi(float(Ms.BURSTS[k]["chains"]) * float(Ms.GAME_MINUTES) / float(RT.T["chains_per_game"])))
	var surge: Array = GO.burst_lines("surge", 60)
	_check(str(surge[0]).contains(pct.call(Ms.SURGE_CONTEST)) and str(surge[0]).contains(pct.call(Ms.SURGE_GOAL - 1.0)) and str(surge[0]).contains(mins.call("surge") + " minutes")
			and str(surge[1]).contains(pct.call(Ms.SURGE_OPP_GOAL - 1.0)) and str(surge[1]).contains(pct.call(Ms.SURGE_PACE - 1.0)),
			"Throw numbers: up, down and how long, from its constants (%s / %s)" % surge)
	var hold: Array = GO.burst_lines("hold", 60)
	_check(str(hold[0]).contains(pct.call(1.0 - Ms.HOLD_CLANGERS)) and str(hold[0]).contains(pct.call(1.0 - Ms.HOLD_OPP_GOAL))
			and str(hold[1]).contains(pct.call(1.0 - Ms.HOLD_GOAL)) and str(hold[1]).contains(pct.call(1.0 - Ms.BACK_GAIN)),
			"Slow it down: up and down from its constants (%s / %s)" % hold)
	var stack: Array = GO.burst_lines("stack", 15)
	_check(str(stack[0]).contains(pct.call(Ms.STACK_CONTEST)) and str(stack[0]).contains(pct.call(float(RT.T["contest_clamp"])))
			and str(stack[1]).contains(pct.call(Ms.STACK_OPP_GOAL - 1.0)), "Stack the centre bounce: the edge, its cap and its cost (%s / %s)" % stack)
	_check(str(GO.burst_lines("flood", 20, false)[0]).ends_with(GO.TO_BREAK), "Before the last quarter a call that outlasts it runs to the break")
	var flood: Array = GO.burst_lines("flood", 15)
	_check(str(flood[0]).contains(pct.call(1.0 - Ms.FLOOD_OPP_GOAL)) and str(flood[0]).ends_with(GO.TO_SIREN)
			and str(flood[1]).contains(pct.call(1.0 - Ms.FLOOD_GOAL)), "Flood: to the siren, both sides from its constants (%s / %s)" % flood)
	var push: Array = GO.burst_lines("push", 15)
	_check(str(push[0]).contains(pct.call(Ms.PUSH_GOAL - 1.0)) and str(push[0]).contains(pct.call(Ms.PUSH_GAIN - 1.0)) and str(push[0]).ends_with(GO.TO_SIREN)
			and str(push[1]).contains(pct.call(Ms.PUSH_OPP_GOAL - 1.0)), "Push numbers forward: to the siren, both sides from its constants (%s / %s)" % push)
	var fwd := {"id": "f", "role": "FWD", "height_cm": 196, "attr": {"contested_marking": 80}}
	var back := {"id": "d", "role": "DEF", "height_cm": 192, "attr": {"reading_play": 74, "one_on_one": 68}}
	var want := clampf(MU.MARK_BASE + (MU.forward_air(fwd) - MU.defender_air(back) - MU.DUEL_CENTRE) / MU.DUEL_SCALE,
			MU.MARK_FLOOR, MU.DUEL_CAP)
	_check(is_equal_approx(MU.mark_chance(fwd, back), want),
			"The mark chance is the duel rule's (%.3f)" % want)
