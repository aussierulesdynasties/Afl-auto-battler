extends SceneTree
## godot --headless --path . --script tests/run_awards_night_tests.gd
## AFL Awards night (awards season spec 4.1-4.4, row 229) on a phone in
## portrait, 390x844: the week after the last home-and-away round the hub opens
## it by itself, once; its button opens it again at the saved beat; each award
## is a beat (Continue, Skip the night), the All-Australian team the finale, and
## the results sheet lists every winner; Back keeps the place; a finals week
## played ends it; an award with no winner is left out; Brownlow night after
## the Grand Final no longer presents what the AFL night did; a replay writes
## nothing; the night's place survives a save. Your club's best-and-fairest
## night (spec 4.5): a finalist's waits for the final that ends his season and
## counts it; a club out of the finals has it after AFL Awards night; a sacked
## coach has none; the next finals week passes it; the hub opens it once, its
## count reads game by game, Back keeps its place, the winner gets his own beat
## and then the top three, Done ends it; the season review then opens no night
## and replays it. A Geelong season's record is made
## by hand once (tests/award_count_fixture.gd, plus the awards the AFL night
## adds), the end of its home-and-away season is reached the game's own way
## (_settle_home_and_away_awards), and that career is put back before each test;
## the awards a played season settles are proved in tests/test_awards.gd. Every
## control is pressed with a real tap (tests/tap.gd).
## Classes are reached through load() and autoload nodes (a --script runner
## compiles before the autoloads exist).

const Tap := preload("res://tests/tap.gd")
const Fixture := preload("res://tests/award_count_fixture.gd")
const SeasonReview := preload("res://tests/screens/season_review.gd")
const Hub := preload("res://tests/screens/hub.gd")
const Ran := preload("res://tests/functions_ran.gd")
const PHONE := Vector2i(390, 844)
const SUITE_SEED := 2026
const CLUB := "GEE"

var _state: Node
var _db: Node
var _router: Node
var _night: GDScript
var _checks := 0
var _failures: Array[String] = []
var _host: Control
## The career saved the week the home-and-away season ended, put back by _fresh().
var _snap := {}


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
		push_error(message)


func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func _settle(n := 6) -> void:
	for i in range(n):
		await process_frame


func _run() -> void:
	await process_frame
	_state = root.get_node("GameState")
	_db = root.get_node("GameDB")
	_router = root.get_node("Router")
	_night = load("res://scripts/ui/AwardsNight.gd")
	_state.autosave_enabled = false
	_state.save_path = "user://test_awards_night.save"
	_state.settings_path = "user://test_awards_night.cfg"
	_state.replay_seed = SUITE_SEED
	_state.delete_saved_career()
	root.size = PHONE
	await _settle()

	_state.reset()
	_state.start_season(CLUB, _db.club_list(CLUB))
	_snap = _season_ended()

	await _t("_test_settled")
	await _t("_test_skip_from_first_frame")
	await _t("_test_continue_to_results")
	await _t("_test_back_keeps_place")
	await _t("_test_hub_opens_once")
	await _t("_test_finals")
	await _t("_test_absent_awards")
	await _t("_test_replay_writes_nothing")
	await _t("_test_save")
	await _t("_test_brownlow_night")
	await _t("_test_sacked_hub")
	await _t("_test_long_name")
	await _t("_test_rising_age_moved")
	await _t("_test_fits_the_screen")
	await _t("_test_club_night_when")
	await _t("_test_club_night_after_final")
	await _t("_test_club_night_screen")
	await _t("_test_club_night_review")

	print(Ran.line("Awards night", self))
	for f in _failures:
		print("  FAIL: " + f)
	quit(1 if not _failures.is_empty() else 0)


# ---------------------------------------------------------------------------
# Helpers

## The career the week its home-and-away season ended: the fixture's record as
## this season's home-and-away awards (with a Coaches Award, a Golden Fist,
## captains and a Coach of the Year), the night set by the game itself.
func _season_ended() -> Dictionary:
	Fixture.build(_state, CLUB)
	var ha: Dictionary = (_state.season_awards as Dictionary).duplicate(true)
	_state.season_awards = {}
	var y := int(_state.season_year)
	var lists: Dictionary = _state.season.lists
	var them: Array = lists[Fixture.FINAL_VS]
	(ha["rising_star"][0] as Dictionary)["avg"] = 11.6
	ha["coaches_award"] = [Fixture._row(str(them[2]["id"]), Fixture.FINAL_VS, {"coaches": 96})]
	ha["golden_fist"] = [Fixture._row(str(them[12]["id"]), Fixture.FINAL_VS,
			{"path": "lockdown", "counts": {"spoils": 61, "smothers": 9, "tackles": 40}})]
	(ha["all_australian"][0] as Dictionary)["captain"] = true
	(ha["all_australian"][1] as Dictionary)["vice"] = true
	ha["year"] = y
	_state.coach_of_year = [{"year": y, "club": Fixture.FINAL_VS, "cid": "", "you": false,
			"name": "Jack Ellery", "line": "Took them from ninth to top four.", "when": 24}]
	_state.season.round_index = (_state.season.fixture as Array).size()
	_state.last_phase = "regular"
	_state.ha_awards = {}
	_state._settle_home_and_away_awards()
	_state.ha_awards = ha
	return (_state._save_state() as Dictionary).duplicate(true)


## The career as it stood the week the home-and-away season ended.
func _fresh() -> void:
	_state._restore_career((_snap as Dictionary).duplicate(true))


## The night opened over a fresh full-screen host.
func _open(replay := false, y := -1) -> Control:
	_drop()
	_host = Control.new()
	_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(_host)
	var n: Control = _night.open(_host, replay, y)
	await _settle()
	return n


func _drop() -> void:
	if is_instance_valid(_host):
		_host.free()


func _find(under: Node, name: String) -> Control:
	if under == null or not is_instance_valid(under):
		return null
	return under.find_child(name, true, false) as Control


func _text(n: Node) -> String:
	return str(n.get("text")) if n != null else ""


## Every visible label's words under n, in order.
func _words(n: Node) -> String:
	var out := ""
	if n == null or not is_instance_valid(n):
		return out
	for l in n.find_children("*", "Label", true, false):
		if (l as Label).is_visible_in_tree():
			out += (l as Label).text + " | "
	return out


## Waits (at most 10 s of frames) for the router to show `key` with its cover
## gone; true when it does.
func _on(key: String) -> bool:
	var wipe := root.get_node_or_null("ScreenTransition")
	for i in range(600):
		if _router.current() == key and current_scene != null and current_scene.is_node_ready() 				and (wipe == null or not bool(wipe.get("busy"))):
			await _settle(4)
			return _router.current() == key
		await process_frame
	return false


func _tap(n: Node) -> String:
	var why: String = await Tap.tap(n as Control)
	await _settle(2)
	return why


## A fresh device shows the hub's first-visit guide ("Our week") before
## anything else; a coach closes it with Got it, and the night opens after it.
func _guide_away(key := "awards_night") -> void:
	for i in range(600):
		if _router.current() == key:
			return
		var ok := _find(current_scene, "FinishOnboarding")
		if ok != null and ok.is_visible_in_tree():
			await _settle(4)
			_check((await _tap(ok)) == "", "The hub's first-visit guide is closed with Got it")
			return
		await process_frame


## The week's cards (as over every hub button) are put off first, one after another, as a player
## would: Later on one brings up the next new one.
func _cards_away() -> void:
	for i in range(8):
		var card: Control = Hub.event_sheet(self, current_scene, true)
		if card == null:
			return
		_check((await _tap(Hub.event_later(self, card, true))) == "", "The week's card is put off with Later")
		await _settle(10)
	_check(false, "The week's cards come to an end")


func _beats() -> Array:
	return _night.beats(int(_state.season_year))


## The award on the beat on screen ("" on the results sheet).
func _on_screen(n: Control) -> String:
	var b: Variant = n.get("beat")
	if b == null or not is_instance_valid(b):
		return ""
	return str((b.get("data") as Dictionary).get("award", ""))


# ---------------------------------------------------------------------------
# The tests

## The week the home-and-away season ends the night is set for this season,
## due before a final; its beats run Coach of the Year to the team, each with
## a winner the season's awards name.
func _test_settled() -> void:
	_fresh()
	var y := int(_state.season_year)
	var nights: Dictionary = _state.awards_nights
	_check(int(nights.get("year", 0)) == y and str(nights.get("afl", "")) == "due" and int(nights.get("afl_beat", -1)) == 0,
			"The night is set for this season when the home-and-away season ends (%s)" % str(nights))
	_check(_night.due() and _night.opens_itself() and _night.held(y), "Due, opens by itself, held this season")
	var beats := _beats()
	var names: Array = beats.map(func(b: Variant) -> String: return str((b as Dictionary)["award"]))
	_check(beats.size() >= 4 and str(names[-1]) == "All-Australian team" and names.has("Rising Star")
			and names.has("Coleman Medal") and names.has("Coaches Award"),
			"Each award has its beat, the team last (%s)" % str(names))
	_check(not names.has("Coach of the Year") or names.find("Coach of the Year") == 0, "Coach of the Year opens the night")
	var rs: Dictionary = (_state.ha_awards["rising_star"] as Array)[0]
	var rb: Dictionary = beats[names.find("Rising Star")]
	_check(str(rb["id"]) == str(rs["id"]) and str(rb["line"]).begins_with("Nominated in "),
			"The Rising Star beat names the winner and his nomination (%s)" % str(rb["line"]))
	_check(_state.season_awards.get("year", 0) != y, "The season itself is not closed")


## Skip the night from the first beat's first frame: the results sheet lists
## every winner and the team, and the night counts as seen.
func _test_skip_from_first_frame() -> void:
	_fresh()
	var n := await _open()
	var skip := _find(n, "SkipNight")
	_check(skip != null and skip.is_visible_in_tree(), "Skip the night is there on the first frame")
	var why := await _tap(skip)
	var sheet := _find(n, "AwardsNightResults")
	_check(why == "" and sheet != null, "One tap on Skip the night reaches the results (%s)" % why)
	var words := _words(sheet)
	var missing: Array = []
	for b in _beats():
		var d: Dictionary = b
		if str(d["kind"]) == "award":
			if not words.contains(str(d["award"])) or not words.contains(str(d["name"])):
				missing.append(d["award"])
		else:
			for ln in d["lines"]:
				for r in ln[1]:
					if not words.contains(_state.award_name(r)):
						missing.append(_state.award_name(r))
	_check(missing.is_empty(), "The results name every award, winner and team member (missing %s)" % str(missing))
	_check(str(_state.awards_nights["afl"]) == "done" and not _night.due(), "Skipped, the night is over")
	# The sheet fits the phone: Done on screen and tappable.
	var done := _find(n, "AwardsNightDone")
	var r := done.get_global_rect() if done != null else Rect2()
	_check(done != null and r.end.y <= PHONE.y and r.position.x >= 0 and r.end.x <= PHONE.x,
			"Done sits on the phone's screen (%s)" % str(r))
	var closed := [false]
	n.closed.connect(func() -> void: closed[0] = true)
	why = await _tap(done)
	_check(why == "" and closed[0], "Done closes the night (%s)" % why)
	_drop()


## Continue through every beat: each one's winner, then the results sheet.
func _test_continue_to_results() -> void:
	_fresh()
	var n := await _open()
	var beats := _beats()
	var seen: Array = []
	var guard := 0
	while _on_screen(n) != "" and guard < 20:
		seen.append(_on_screen(n))
		var b: Control = n.get("beat")
		_check(_words(b).contains(str((b.get("data") as Dictionary).get("award", ""))), "The beat shows its award's name")
		var why := await _tap(_find(b, "BeatContinue"))
		_check(why == "", "Continue takes a tap (%s)" % why)
		guard += 1
	var want: Array = beats.map(func(b: Variant) -> String: return str((b as Dictionary)["award"]))
	_check(seen == want, "Continue goes through every beat in order (%s)" % str(seen))
	_check(_find(n, "AwardsNightResults") != null and str(_state.awards_nights["afl"]) == "done",
			"After the team, the results; the night is over")
	_drop()


## Back on the second beat leaves the night where it is; opened again, it
## starts on that beat, and the hub's button is still there.
func _test_back_keeps_place() -> void:
	_fresh()
	var n := await _open()
	var b: Control = n.get("beat")
	await _tap(_find(b, "BeatContinue"))
	var second := _on_screen(n)
	var closed := [false]
	n.closed.connect(func() -> void: closed[0] = true)
	_check(n.handle_back() and closed[0], "Back leaves the night")
	_check(str(_state.awards_nights["afl"]) == "opened" and int(_state.awards_nights["afl_beat"]) == 1 and _night.due()
			and not _night.opens_itself(), "Left part way, the place is kept and the night stays due (%s)" % str(_state.awards_nights))
	n = await _open()
	_check(_on_screen(n) == second and second != "", "Opened again, it starts on the beat it was left on (%s)" % second)
	_drop()


## The hub opens the night by itself the first time, once; Back returns to the
## hub, which then shows the AFL Awards night button and does not open it again.
func _test_hub_opens_once() -> void:
	_fresh()
	_router.stack = ["main"]
	_router.go("hub")
	await _guide_away()
	_check(await _on("awards_night"), "Arriving at the hub, the night opens by itself (%s)" % _router.current())
	_router.handle_back(true)
	_check(await _on("hub"), "Back returns to the hub (%s)" % _router.current())
	await _settle(120)
	_check(_router.current() == "hub", "The hub does not open the night a second time (%s)" % _router.current())
	await _cards_away()
	var btn := _find(current_scene, "AwardsNightButton")
	_check(btn != null and btn.is_visible_in_tree() and _text(btn) == "AFL Awards night", "The hub offers the night while it is due")
	var why := await _tap(btn)
	_check(why == "" and await _on("awards_night"), "Its button opens the night (%s)" % why)
	_router.handle_back(true)
	await _on("hub")
	_router.stack = ["main"]
	_router.go("main")
	await _settle(10)


## A sacked coach still has the league's night (spec 4.1): it opens over his
## hub once, and after Back his hub keeps its button.
func _test_sacked_hub() -> void:
	_fresh()
	_state.board["sacked"] = true
	_router.stack = ["main"]
	_router.go("hub")
	await _guide_away()
	_check(await _on("awards_night"), "A sacked coach's hub opens the night by itself (%s)" % _router.current())
	_router.handle_back(true)
	_check(await _on("hub"), "Back returns to his hub (%s)" % _router.current())
	var btn := _find(current_scene, "AwardsNightButton")
	_check(btn != null and btn.is_visible_in_tree(), "A sacked coach's hub offers the night while it is due")
	if btn != null:
		var why := await _tap(btn)
		_check(why == "" and await _on("awards_night"), "Its button opens the night (%s)" % why)
		_router.handle_back(true)
		await _on("hub")
	_router.stack = ["main"]
	_router.go("main")
	await _settle(10)


## A long winner's name at the largest text size stays on one line inside the
## column on a 390 px phone (it is sized to the column, not clipped).
func _test_long_name() -> void:
	_fresh()
	var kit: GDScript = load("res://scripts/ui/UiKit.gd")
	kit.set("text_scale", 1.3)
	var n: Control = await _open()
	var beat: Control = n.get("beat")
	var name := _find(n, "BeatWinner") as Label
	_check(name != null, "A beat names its winner")
	if name != null:
		var col := name.get_parent() as Control
		# The longest real name on an AFL list fits on one line.
		name.text = "Nasiah Wanganeen-Milera"
		beat.call("_layout")
		await _settle(2)
		var fs := name.get_theme_font_size("font_size")
		var w: float = name.get_theme_font("font").get_string_size(name.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		_check(w <= col.size.x + 0.5 and col.size.x <= 358.5 and name.autowrap_mode == TextServer.AUTOWRAP_OFF,
				"A long real name fits one line at the largest text size (%.0f px in %.0f px, size %d)" % [w, col.size.x, fs])
		# A longer made-up name (the Club Forge) wraps to two lines inside the column.
		name.text = "Bartholomew Montgomery-Fitzwilliam"
		beat.call("_layout")
		await _settle(2)
		_check(col.size.x <= 358.5 and name.size.x <= col.size.x + 0.5 and name.get_line_count() == 2,
				"A longer name wraps inside the column (%.0f px in %.0f px, %d lines)" % [name.size.x, col.size.x, name.get_line_count()])
	kit.set("text_scale", 1.0)
	_drop()


## Every beat, the finale too, sits on one phone screen at rest: its column
## starts inside the top and ends above the buttons, nothing under them, at
## the normal and the largest text size.
func _test_fits_the_screen() -> void:
	var kit: GDScript = load("res://scripts/ui/UiKit.gd")
	for scale in [1.0, 1.3]:
		kit.set("text_scale", scale)
		await _fits_at(scale)
	kit.set("text_scale", 1.0)


func _fits_at(scale: float) -> void:
	_fresh()
	var n: Control = await _open()
	var seen := 0
	for i in range(12):
		var beat: Variant = n.get("beat")
		if beat == null or not is_instance_valid(beat):
			break
		beat.call("jump_to_rest")
		await _settle(4)
		var col := _find(beat, "Column")
		var skip := _find(beat, "SkipNight")
		var award := _on_screen(n)
		_check(col != null and skip != null and col.position.y >= 0.0
				and col.position.y + col.size.y <= skip.position.y + 0.5,
				"%s fits above the buttons at text size %.2f (column %.0f to %.0f, buttons at %.0f)" % [award,
				scale, col.position.y, col.position.y + col.size.y, skip.position.y])
		seen += 1
		(_find(beat, "BeatContinue") as Button).emit_signal("pressed")
		await _settle(4)
	_check(seen == _beats().size(), "Every beat was measured (%d of %d)" % [seen, _beats().size()])
	_drop()


## The Rising Star's line keeps his age when he has since left his club's list
## (a replay after he moved or retired): the age the season recorded.
func _test_rising_age_moved() -> void:
	_fresh()
	_state.rising_star_noms = {"from": 1, "rounds": [{"round": 7, "id": "gone_1", "club": "XXX"}]}
	var line := str(_night.call("_rising_line", {"id": "gone_1", "club": "XXX", "age": 19.0}))
	_check(line.contains("aged 19"), "A Rising Star no longer on a list keeps his age (%s)" % line)


## A final made ready does not end the night; a finals week played does, and
## the hub's button goes. The winners stay in the season's awards.
func _test_finals() -> void:
	_fresh()
	_state.last_phase = "finals"
	_check(_night.due(), "A final made ready but not played leaves the night due")
	_fresh()
	var ha: Dictionary = _state.ha_awards.duplicate(true)
	_state.advance()
	_check(not (_state.season.finals.get("weeks", []) as Array).is_empty() and not _night.due() and not _night.opens_itself(),
			"Once the first finals week is played the night is no longer offered")
	_check(_state.ha_awards == ha, "Its winners stay in the season's awards")


## An award nobody won that season (an era without it, an empty list) has no
## beat; with none at all, the results sheet says so.
func _test_absent_awards() -> void:
	_fresh()
	_state.ha_awards.erase("golden_fist")
	_state.ha_awards["rising_star"] = []
	_state.coach_of_year = []
	var arts: Array = _beats().map(func(b: Variant) -> String: return str((b as Dictionary)["art"]))
	_check(not arts.has("rising_star") and not arts.has("coach_of_the_year") and not arts.has("golden_fist")
			and arts.has("coaches_award"), "Awards without a winner have no beat (%s)" % str(arts))
	for k in ["coaches_award", "coleman", "all_australian"]:
		_state.ha_awards[k] = []
	var n := await _open()
	var sheet := _find(n, "AwardsNightResults")
	_check(sheet != null and _words(sheet).contains("No awards were presented this season."),
			"With no awards the night goes straight to a results sheet that says so")
	_drop()


## A replay (the season review) starts at the first beat and changes nothing.
func _test_replay_writes_nothing() -> void:
	_fresh()
	_state.awards_nights["afl"] = "done"
	var before: Dictionary = _state.awards_nights.duplicate(true)
	var n := await _open(true, int(_state.season_year))
	_check(_on_screen(n) == str((_beats()[0] as Dictionary)["award"]), "A replay starts at the first beat")
	await _tap(_find(n.get("beat"), "BeatContinue"))
	await _tap(_find(n.get("beat"), "SkipNight"))
	_check(_find(n, "AwardsNightResults") != null and _state.awards_nights == before,
			"A replay reaches the results and writes nothing (%s)" % str(_state.awards_nights))
	_drop()


## The night's place survives a save and reload; a save from before it loads
## with none.
func _test_save() -> void:
	_fresh()
	_state.awards_nights["afl"] = "opened"
	_state.awards_nights["afl_beat"] = 2
	var saved: Dictionary = (_state._save_state() as Dictionary).duplicate(true)
	var old: Dictionary = saved.duplicate(true)
	old.erase("awards_nights")
	_check(_state._restore_career(old) and (_state.awards_nights as Dictionary).is_empty() and not _night.due(),
			"An older save without the night loads with none")
	_check(_state._restore_career(saved) and int(_state.awards_nights["afl_beat"]) == 2
			and str(_state.awards_nights["afl"]) == "opened" and _night.due(),
			"The night's place survives a save and reload")


## The season's night after the Grand Final (spec 4.4): its count opens on the
## umpires' votes alone, with no Coleman line, and never breaks for the Rising
## Star. A season with AFL Awards night leaves the Brownlow out once its own
## night came in Grand Final week, and keeps it when that night never came; a
## season without AFL Awards night keeps every award, the Coleman its own stage.
func _test_brownlow_night() -> void:
	var sheet: GDScript = load("res://scripts/ui/SeasonAwards.gd")
	for held in [true, false]:
		_state.reset()
		_state.start_season("COL", _db.club_list("COL"))
		Fixture.build(_state, "COL")
		_state.awards_nights = {"year": int(_state.season_year), "afl": "done", "afl_beat": 0} if held else {}
		_drop()
		_host = Control.new()
		_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		root.add_child(_host)
		var c: Control = sheet.open(_host)
		await _settle()
		var view: Variant = SeasonReview.awards_count(self, c, true)
		_check(view != null and not _words(view).contains("Coleman"),
				"The count opens on the votes alone, no Coleman line (held %s)" % str(held))
		await _tap(SeasonReview.count_part(self, "SkipAll", c, true))
		_check(SeasonReview.count_part(self, "RisingStar", c, true) == null,
				"The count never breaks for the Rising Star (held %s)" % str(held))
		_drop()
	var y := int(_state.season_year)
	var aw := {"brownlow": [{"id": "b", "votes": 30}], "coleman": [{"id": "c", "goals": 60}],
			"rising_star": [{"id": "r"}], "golden_fist": [{"id": "f"}], "all_australian": []}
	var kinds := func() -> Array:
		return sheet._stages("season", aw, y, true).map(func(st): return str(st[3]))
	_state.awards_nights = {"year": y, "afl": "done", "brownlow": "done"}
	_check("votes" not in kinds.call(), "The season night leaves the Brownlow out once its own night came")
	_state.awards_nights = {"year": y, "afl": "done"}
	_check("votes" in kinds.call() and "goals" not in kinds.call(),
			"A season whose Brownlow night never came keeps the Brownlow, not the Coleman")
	_state.awards_nights = {}
	_check("votes" in kinds.call() and "goals" in kinds.call() and "rising" in kinds.call(),
			"A season without AFL Awards night keeps every award, the Coleman its own stage")
	_state.awards_nights = {}


# ---------------------------------------------------------------------------
# Your club's night (spec 4.5)

## The career the week its home-and-away season ended, your club put in the
## top of the ladder (a finalist) or at its foot (out of the finals).
func _club_fresh(finalist: bool) -> void:
	_fresh()
	(_state.season.ladder[CLUB] as Dictionary)["pts"] = 999 if finalist else -1


## When your club's night comes: a finalist's waits; a sacked coach has none;
## out of the finals it comes after Round 24, opening by itself once AFL Awards
## night is seen; the first finals week played passes it.
func _test_club_night_when() -> void:
	var club: GDScript = load("res://scripts/ui/ClubNight.gd")
	_club_fresh(true)
	_state._mark_club_night_due()
	_check(not _state.awards_nights.has("club"), "A finalist's night waits for the match that ends his season")
	_club_fresh(false)
	_state.board["sacked"] = true
	_state._mark_club_night_due()
	_check(not _state.awards_nights.has("club") and not club.due(), "A sacked coach has no club night")
	_club_fresh(false)
	_state._mark_club_night_due()
	_check(club.state() == "due" and club.due() and int(_state.awards_nights.get("club_weeks", -1)) == 0,
			"Out of the finals, the night comes after Round 24 (%s)" % str(_state.awards_nights))
	_check(not club.opens_itself(), "...behind AFL Awards night")
	# A coach who has left the club since (poached, or sacked then hired) has
	# no night for it: the night is the club's (Gemini review).
	_state.my_club = "COL" if CLUB != "COL" else "CAR"
	_check(club.state() == "" and not club.due() and not club.came(_state.season_year) and club.rows().is_empty(),
			"After a move to another club the old club's night is gone (%s)" % str(_state.awards_nights))
	_state.my_club = CLUB
	_state.awards_nights["afl"] = "done"
	_check(club.opens_itself(), "...and opens by itself once AFL Awards night is seen")
	_state.advance()
	_check(not club.due() and club.came(int(_state.season_year)),
			"Once the first finals week is played the night has passed (the review replays it)")


## A finalist's night (AC-11): after the final that ends his season, counting
## that final; the next finals week played passes it.
func _test_club_night_after_final() -> void:
	var club: GDScript = load("res://scripts/ui/ClubNight.gd")
	var counts: GDScript = load("res://scripts/sim/AwardsCount.gd")
	_club_fresh(true)
	_state.awards_nights["afl"] = "done"
	# The fixture's record ends on a made-up final: drop it, so only finals
	# really played are in the count.
	_state.award_counts["rounds"] = (_state.award_counts["rounds"] as Array).filter(
			func(r): return not bool((r as Dictionary).get("final", false)))
	for i in range(8):
		if _state.awards_nights.has("club") or _state.season.is_season_over():
			break
		_state.advance()
	var weeks := (_state.season.finals.get("weeks", []) as Array).size()
	_check(club.state() == "due" and club.due() and weeks > 0 and int(_state.awards_nights.get("club_weeks", -1)) == weeks,
			"The night is due after the final that ends his season (%d finals weeks, %s)" % [weeks, str(_state.awards_nights)])
	var steps: Array = counts.club_steps(_state.award_counts)
	_check(not steps.is_empty() and bool((steps.back() as Dictionary).get("final", false)), "Its count ends on a final")
	if not _state.season.is_season_over():
		_state.advance()
		_check(not club.due(), "Once the next finals week is played it has passed")


## Your club out of the finals, its night due and AFL Awards night seen.
func _club_due() -> void:
	_club_fresh(false)
	_state._mark_club_night_due()
	_state.awards_nights["afl"] = "done"
	# The fixture's season has no match tally: its top three are the record's.
	_state.awards_nights["club_rows"] = ((_state.ha_awards["best_and_fairest"] as Dictionary)[CLUB] as Array).slice(0, 3)


## The night on screen: the hub opens it once; its count reads a game at a
## time; Back keeps its place and the hub's button picks it up there; the
## winner's beat, then the top three; Done ends it.
func _test_club_night_screen() -> void:
	var club: GDScript = load("res://scripts/ui/ClubNight.gd")
	_club_due()
	var rows: Array = _state.awards_nights["club_rows"]
	var award: String = load("res://scripts/core/BestAndFairest.gd").award_name(CLUB)
	_router.stack = ["main"]
	_router.go("hub")
	await _guide_away("club_night")
	_check(await _on("club_night"), "The hub opens your club's night by itself (%s)" % _router.current())
	var view := _find(current_scene, "AwardsCount")
	_check(view != null and str(view.get("kind")) == "bf", "It counts your club's votes")
	var next := _find(current_scene, "AwardsNext")
	for i in range(2):
		await _tap(next)
	_check(view != null and int(view.get("rounds")) == 2 and _text(next) == "Next game", "Next game reads a game at a time")
	_router.handle_back(true)
	_check(await _on("hub"), "Back returns to the hub (%s)" % _router.current())
	_check(club.state() == "opened" and int((_state.awards_nights.get("club_at", {}) as Dictionary).get("round", -1)) == 2,
			"...keeping its place (%s)" % str(_state.awards_nights.get("club_at", {})))
	await _settle(60)
	_check(_router.current() == "hub", "The hub does not open it a second time")
	await _cards_away()
	var btn := _find(current_scene, "ClubNightButton")
	_check(btn != null and btn.is_visible_in_tree() and _text(btn) == award, "The hub offers it while it waits (%s)" % _text(btn))
	var why := await _tap(btn)
	_check(why == "" and await _on("club_night"), "Its button opens it again (%s)" % why)
	view = _find(current_scene, "AwardsCount")
	_check(view != null and int(view.get("rounds")) == 2, "...where it was left")
	await _tap(_find(current_scene, "CountSkipAll"))
	next = _find(current_scene, "AwardsNext")
	_check(_text(next) == "Reveal winner", "Skip to the result ends on Reveal winner (%s)" % _text(next))
	await _tap(next)
	var beat := _find(current_scene, "ClubWinnerBeat")
	var d: Dictionary = beat.get("data") if beat != null else {}
	_check(beat != null and str(d.get("award", "")) == award and str(d.get("id", "")) == str((rows[0] as Dictionary)["id"])
			and int(d.get("num", -1)) == int((rows[0] as Dictionary)["bf"]),
			"The winner gets his own beat (%s)" % str(d))
	var skip := _find(beat, "SkipNight")
	_check(skip == null or not skip.is_visible_in_tree(), "...with no Skip: a beat alone")
	why = await _tap(_find(beat, "BeatContinue"))
	var top := _find(current_scene, "ClubTopThree")
	_check(why == "" and _find(current_scene, "ClubWinnerBeat") == null and top != null
			and top.get_child_count() == mini(3, rows.size()), "Continue shows the top three (%s)" % _words(top))
	# Left at the top three, it comes back there, not to his beat again.
	_router.handle_back(true)
	_check(await _on("hub"), "Back from the top three returns to the hub (%s)" % _router.current())
	why = await _tap(_find(current_scene, "ClubNightButton"))
	_check(why == "" and await _on("club_night") and _find(current_scene, "ClubTopThree") != null
			and _find(current_scene, "ClubWinnerBeat") == null, "...and reopened, the top three again (%s)" % why)
	next = _find(current_scene, "AwardsNext")
	_check(_text(next) == "Done", "...and Done (%s)" % _text(next))
	why = await _tap(next)
	_check(why == "" and await _on("hub") and club.state() == "done" and not club.due(), "Done ends the night (%s)" % why)
	_check(_find(current_scene, "ClubNightButton") == null, "...and the hub no longer offers it")
	_router.stack = ["main"]
	_router.go("main")
	await _settle(10)


## After the Grand Final the season review opens no night when your club's
## came (its award was presented then); a replay of it writes nothing.
func _test_club_night_review() -> void:
	var sheet: GDScript = load("res://scripts/ui/SeasonAwards.gd")
	var y := int(_state.season_year)
	var aw := {"brownlow": [{"id": "b", "votes": 30}], "best_and_fairest": {CLUB: [{"id": "x", "club": CLUB, "bf": 90}]}}
	var kinds := func() -> Array:
		return sheet._stages("season", aw, y, true).map(func(st): return str(st[3]))
	_state.reset()
	_state.start_season(CLUB, _db.club_list(CLUB))
	_state.awards_nights = {"year": y, "afl": "done", "brownlow": "done", "club": "done"}
	_check(kinds.call().is_empty(), "Once your club's night came, the night after the Grand Final has nothing left (%s)" % str(kinds.call()))
	_state.awards_nights = {"year": y, "afl": "done", "brownlow": "done"}
	_check(kinds.call() == ["bf"], "Without it, your club's award stays on that night (%s)" % str(kinds.call()))
	_state.awards_nights = {}
	_check("bf" in kinds.call(), "A season without AFL Awards night keeps it")
	_club_due()
	_state.awards_nights["club"] = "done"
	var before: Dictionary = _state.awards_nights.duplicate(true)
	_drop()
	_host = Control.new()
	_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(_host)
	var c: Control = sheet.open(_host, "club", true)
	await _settle()
	_check(c != null and _find(c, "AwardsCount") != null, "A replay opens your club's count from its first game")
	await _tap(_find(c, "CountSkipAll"))
	await _tap(_find(c, "AwardsNext"))
	await _tap(_find(c, "BeatContinue"))
	await _tap(_find(c, "AwardsNext"))
	_check(not is_instance_valid(c) or c.is_queued_for_deletion(), "...plays through to Done")
	_check(_state.awards_nights == before, "...and writes nothing (%s)" % str(_state.awards_nights))
	_drop()
