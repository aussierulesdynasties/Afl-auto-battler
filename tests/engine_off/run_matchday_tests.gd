extends SceneTree
const Ovr := preload("res://tests/ovr.gd")
## godot --headless --path . --script tests/run_matchday_tests.gd
## Matchday words (tests/test_matchday.gd), then your match on a phone: the
## score, clock and leader at a glance, a feed of what matters, the breaks
## as "what happened, then your calls", and Back closing a report first.

const Tap := preload("res://tests/tap.gd")
const Hub := preload("res://tests/screens/hub.gd")
const Interview := preload("res://tests/screens/interview.gd")
const Match := preload("res://tests/screens/match.gd")
const MatchPreview := preload("res://tests/screens/match_preview.gd")
const Press := preload("res://tests/screens/press.gd")
const SeasonReview := preload("res://tests/screens/season_review.gd")
const Selection := preload("res://tests/screens/selection.gd")
const Sheets := preload("res://tests/screens/sheets.gd")
const SUITE_SEED := 2027

var _state: Node
var _checks := 0
var _failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	_state = root.get_node("GameState")
	_state.autosave_enabled = false
	# These tests drive the hub for other things: no club card opens over it
	# (_test_event_card_then_the_week turns it back on for its own case).
	_state.event_sheets = false
	_state.save_path = "user://test_career.save"
	_state.settings_path = "user://test_settings.cfg"
	# Return visits: the first-visit intros (FirstVisitIntro.gd) have their own suite.
	for key in load("res://scripts/ui/FirstVisitIntro.gd").TEXT:
		_state.set_setting("seen_%s_intro" % key, true)
	# Never the clock: every season in this suite starts from a fixed seed, so
	# a run can't pass or fail on which opponent it happened to draw.
	_state.replay_seed = SUITE_SEED
	var script = load("res://tests/test_matchday.gd")
	if script == null or not script.can_instantiate():
		push_error("Could not load res://tests/test_matchday.gd")
		quit(1)
		return
	var suite = script.new()
	suite.run()
	_checks += suite.checks
	_failures.append_array(suite.failures)
	# A fixed season seed: the clock would pick a different opponent each run,
	# and the break would differ from run to run.
	_state.replay_seed = 2026
	for sz in [Vector2i(420, 860), Vector2i(360, 740)]:
		await _t("_test_phone_match", [sz])
	await _t("_test_ground_fit")
	_state.replay_seed = SUITE_SEED
	await _t("_test_plan_at_first_bounce")
	await _t("_test_break_panes_layout")
	for sz in [Vector2i(390, 844), Vector2i(1280, 720)]:
		await _t("_test_coach_descriptions", [sz])
		await _t("_test_tag_targets", [sz])
		await _t("_test_minder_cards", [sz])
		await _t("_test_df_how_its_going", [sz])
		await _t("_test_loose_interceptor", [sz])
		await _t("_test_best_so_far", [sz])
		await _t("_test_one_line_break", [sz])
	for sz in [Vector2i(390, 844), Vector2i(1280, 720), Vector2i(2560, 1440)]:
		await _t("_test_tag_tap_keeps_columns", [sz])
	for sz in [Vector2i(390, 844), Vector2i(1280, 720)]:
		await _t("_test_pre_match_one_screen", [sz])
	for sz in [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(390, 844)]:
		await _t("_test_pc_oval_left", [sz])
	for sz in [Vector2i(390, 844), Vector2i(1280, 720)]:
		await _t("_test_bench_shuts_under_a_break", [sz])
	_t("_test_club_ink_all")
	for club in ["COL", "GWS", "STK"]:
		await _t("_test_pc_break_worst_case", [club])
	await _t("_test_tag_not_saved")
	await _t("_test_pillar_swap_tap")
	await _t("_test_loose_man_moved_to_midfield")
	await _t("_test_bounce_close_up")
	await _t("_test_ballup_two_scene")
	await _t("_test_hot_tag_tap")
	await _t("_test_playtest_bounce_scene")
	await _t("_test_rings_on_the_oval")
	await _t("_test_first_goal_line")
	await _t("_test_feed_colours")
	await _t("_test_momentum_meter")
	await _t("_test_score_bug")
	await _t("_test_banner_3d")
	await _t("_test_stat_card_numbers")
	await _t("_test_vignettes_setting")
	await _t("_test_game_feel_effects")
	_t("_test_broken_calls")
	await _t("_test_vignettes_off_match")
	await _t("_test_match_day_setup")
	await _t("_test_match_preview")
	await _t("_test_skip_to_break")
	await _t("_test_side_keeps_calls")
	await _t("_test_match_way_poster")
	await _t("_test_old_key_moments_setting")
	for sz in [Vector2i(390, 844), Vector2i(1280, 720)]:
		await _t("_test_event_card_then_the_week", [sz])
	# A PC (UI batch 5): the preview, the press conference and the interview.
	for sz in [Vector2i(1280, 720), Vector2i(960, 540)]:
		await _t("_test_preview_pc", [sz])
		await _t("_test_press_pc", [sz])
		await _t("_test_interview_pc", [sz])
	# A phone with the room on: the room first, then the answers (row 167).
	await _t("_test_press_phone_stages")
	_t("_test_appearance")
	# Battery: nothing is redrawn unless it changes, and never above 60 fps.
	_t("_test_battery")
	print(Ran.line("Matchday + match screen", self, [suite]))
	quit(0 if _failures.is_empty() else 1)


## Battery: idle screens are not redrawn and frames are capped (the check written in _run).
func _test_battery() -> void:
	_check(bool(ProjectSettings.get_setting("application/run/low_processor_mode", false))
			and int(ProjectSettings.get_setting("application/run/max_fps", 0)) == 60,
			"Idle screens are not redrawn every frame, and frames are capped at 60")


## The plan you take into a live match is the plan at the first bounce: the
## pre-bounce box shows it, Start without touching it keeps it, and a change
## in the box is what plays. Read from the engine's own record of the
## quarter (tactics_history), not from a stored setting or a label.
func _test_plan_at_first_bounce() -> void:
	var db = root.get_node("GameDB")
	for want in [["defensive", ""], ["controlled", "contest"]]:
		var chosen := str(want[0])
		var change := str(want[1])
		_state.reset()
		_state.start_season("COL", db.club_list("COL"))
		root.size = Vector2i(420, 860)
		_state.set_club_plan(chosen)
		_check(_state.prepare_interactive_match(), "A live match is prepared (plan %s)" % chosen)
		var m: Control = load("res://scenes/MatchScene.tscn").instantiate()
		root.add_child(m)
		await _settle()
		var box: Node = Match.coach_box(self, m, true)
		_check(box != null, "The pre-bounce box opens (plan %s)" % chosen)
		if box == null:
			m.queue_free()
			continue
		var shown: Button = Match.plan_choice(self, chosen, box, true)
		_check(shown != null and shown.get_theme_stylebox("normal").border_width_left == 2,
				"The pre-bounce box shows the plan you took in (%s)" % chosen)
		if change != "":
			var other: Button = Match.plan_choice(self, change, box, true)
			_check(other != null, "Another plan can be picked before the bounce (%s)" % change)
			if other != null:
				other.emit_signal("pressed")
				await _settle()
		var start: Button = Match.start_button(self, box, true)
		start.emit_signal("pressed")
		await _settle()
		var sim = _state.pending_sim
		var side := int(sim.moment_side)
		var hist: Array = sim.tactics_history
		var played := str(((hist[0] as Dictionary)["plans"][side] as Dictionary).get("gameplan", "")) if not hist.is_empty() else ""
		var expect := change if change != "" else chosen
		_check(played == expect, "The first quarter is played on %s (engine: %s)" % [expect, played])
		m.queue_free()
		await _settle()


func _test_ground_fit() -> void:
	# The wide layout and the whole-ground camera follow the screen's shape, not
	# the platform: the web build (is_desktop() false) gets them on a PC-sized
	# window, and a phone-sized one keeps the close-up (director, 2026-10-12).
	var sl = load("res://scripts/core/ScreenLayout.gd")
	var db = root.get_node("GameDB")
	sl.force_web = true
	_check(sl.roomy(1280.0, 720.0) and sl.roomy(1920.0, 1080.0) and not sl.roomy(390.0, 844.0),
			"Wide layouts follow the window's shape, on the web as on a desktop")
	for sz in [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(390, 844)]:
		_state.reset()
		_state.replay_seed = 2026
		_state.start_season("COL", db.club_list("COL"))
		root.size = sz
		_state.prepare_interactive_match()
		var m: Control = load("res://scenes/MatchScene.tscn").instantiate()
		root.add_child(m)
		await _settle()
		var pitch = m.get("_pitch")
		var wide: bool = sz.x > sz.y
		_check(not pitch.camera_enabled and pitch.upright == (not wide),
				"The whole ground shows, left to right in a wide window and top to bottom on a phone held upright, web or not (%dx%d: camera %s, upright %s)" % [
				sz.x, sz.y, str(pitch.camera_enabled), str(pitch.upright)])
		if wide:
			var panel: Control = m.get("_side_panel")
			var ground: Rect2 = pitch.call("pitch_rect")
			var gr := Rect2((pitch as Control).get_global_rect().position + ground.position, ground.size)
			_check((pitch as Control).get_global_rect().encloses(gr) and (pitch as Control).get_global_rect().end.x <= panel.get_global_rect().position.x + 1.0,
					"The whole ground sits inside the pitch, left of the side panel (%dx%d)" % [sz.x, sz.y])
		m.queue_free()
		await _settle()
	sl.force_web = false
	# A phone's browser (web_android / web_ios) is a phone: the close-up camera and
	# its own layouts, wide window or not (a phone turned sideways), and "Tap".
	sl.force_web_phone = true
	_check(not sl.roomy(844.0, 390.0) and sl.tap_word() == "Tap" and not sl.is_desktop(),
			"A phone's browser, even turned sideways (844x390), keeps the phone layouts and says Tap")
	_state.reset()
	_state.replay_seed = 2026
	_state.start_season("COL", db.club_list("COL"))
	root.size = Vector2i(844, 390)
	_state.prepare_interactive_match()
	var side: Control = load("res://scenes/MatchScene.tscn").instantiate()
	root.add_child(side)
	await _settle()
	_check(side.get("_pitch").camera_enabled and not side.get("_pitch").upright,
			"A phone sideways keeps the close-up camera, the ground left to right")
	side.queue_free()
	await _settle()
	sl.force_web_phone = false
	_check(sl.tap_word() == "Click", "Click on a desktop or a PC browser")


func _test_phone_match(sz: Vector2i) -> void:
	var tag := "%dx%d" % [sz.x, sz.y]
	var db = root.get_node("GameDB")
	_state.reset()
	_state.start_season("COL", db.club_list("COL"))
	root.size = sz
	_check(_state.prepare_interactive_match(), "A live match is prepared (%s)" % tag)
	var m: Control = load("res://scenes/MatchScene.tscn").instantiate()
	root.add_child(m)
	await _settle()
	var viewport := Rect2(Vector2.ZERO, Vector2(sz))

	# Before the bounce: the calls, no report.
	var box: Node = Match.coach_box(self, m, true)
	_check(box != null, "The match opens on your calls (%s)" % tag)
	var text := _text(box)
	for n in ["PlanPicker", "TagPicker", "PepPicker", "LegsView", "TagNote"]:
		_check(box.find_child(n, true, false) != null, "The coach box keeps %s (%s)" % [n, tag])
	_check(not text.to_lower().contains("recommend") and not text.to_lower().contains("should"),
			"The coach box never advises (%s)" % tag)
	var start: Button = Match.start_button(self, box, true)
	_check(start != null and start.size.y >= 44, "Starting is one thumb-sized tap (%s)" % tag)

	# The calls are taps, not dropdowns.
	_check(box.find_children("*", "OptionButton", true, false).is_empty(), "No dropdowns at the break (%s)" % tag)
	# Tag: a few players first, "Other player..." for the rest of their side.
	var tag_box: Node = Match.tag_picker(self, box, true)
	var tag_choices := Match.tag_choices(self, tag_box)
	_check(tag_choices.size() >= 3 and tag_choices.size() <= 6, "Tag shows a few players, not a wall (%d, %s)" % [tag_choices.size(), tag])
	var tag_other: Button = Match.tag_other(self, tag_box, true)
	# A tag is a midfield job, offered on their listed midfielders only: each
	# is a name here or behind "Other midfielder...", which is not drawn when
	# every one of them is already a name.
	var tag_sim = _state.pending_sim
	var opp_side: Array = (m.get("_res")["roster"][1 - int(m.get("_my_side"))] as Array).filter(
			func(r): return bool(m.call("_taggable_now", tag_sim, r)) and bool(m.call("_can_play_midfield", tag_sim, r)))
	var named := tag_choices.size() - 1
	_check((tag_other != null and tag_other.text == "Other player…") or named == opp_side.size(),
			"Every listed midfielder is a name or behind Other midfielder (%s: %d of %d named)" % [tag, named, opp_side.size()])
	if tag_other != null:
		tag_other.emit_signal("pressed")
		await _settle()
		var sheet: Node = Match.player_sheet(self, m, true)
		_check(sheet != null and Match.sheet_buttons(self, sheet).size() == opp_side.size() - named,
				"The list behind it has their other listed midfielders, each once (%s)" % tag)
		var backed: bool = m.call("handle_back")
		await _settle()
		_check(backed and Match.player_sheet(self, m, true) == null
				and Match.coach_box(self, m, true) != null, "Back closes the list and keeps the break (%s)" % tag)
		tag_other.emit_signal("pressed")
		await _settle()
		sheet = Match.player_sheet(self, m, true)
		var last: Button = Match.sheet_buttons(self, sheet).back()
		var picked_id := str(last.name).trim_prefix("Sheet_")
		last.emit_signal("pressed")
		await _settle()
		_check(Match.tag_choice(self, picked_id, box, true) != null,
				"A player picked from the list joins the choices (%s)" % tag)
	var small_calls := []
	for b in box.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and b.size.y < 44:
			small_calls.append(b.name)
	_check(small_calls.is_empty(), "Every call is thumb-sized (%s: %s)" % [tag, str(small_calls)])
	start.emit_signal("pressed")
	await _settle()
	_check(Match.coach_box(self, m, true) == null, "The box closes and play starts (%s)" % tag)
	var setup: Control = Match.setup_line(self, m, true)
	_check(setup != null and setup.visible and _plain(setup).contains("tagging "),
			"The live screen says your gameplan and who you are tagging (%s: %s)" % [tag, _plain(setup) if setup else "-"])
	var clock: Label = Match.clock(self, m, true)
	var lead: Label = Match.lead_line(self, m, true)
	_check(clock != null and clock.text.begins_with("Q1") and viewport.encloses(clock.get_global_rect()),
			"The clock is on screen (%s)" % tag)
	_check(lead != null and lead.text == "Scores level", "Who leads, before a score: level (%s)" % tag)

	# Play the quarter out fast, watching the feed.
	var pitch = m.get("_pitch")
	pitch.set_speed(8.0)
	var guard := 0
	# Drive playback in fixed steps, not wall-clock frames, so a slow runner
	# plays the same quarter (long frames release the same events: see
	# test_match_visual).
	while Match.coach_box(self, m, true) == null and guard < 4000:
		if pitch.playing:
			pitch._process(0.25)
		await process_frame
		guard += 1
		var card = Match.moment_card(self, m, true)
		if card != null:
			var pick: Button = Match.moment_answer(self, 0, card, true)
			if pick != null:
				pick.emit_signal("pressed")
			await _settle()
	box = Match.coach_box(self, m, true)
	_check(box != null, "Quarter time opens the break (%s)" % tag)
	var feed: Node = Match.feed(self, m, true)
	var feed_text := _text(feed)
	_check(not feed_text.contains(" def ") and not feed_text.contains("defeated"),
			"No result words in the live feed (%s)" % tag)
	for w in ["marks", "handballs", "tackles", "clanger", "rebounds it", "sends it inside 50"]:
		_check(not feed_text.contains(w), "Routine play stays off the feed: %s (%s)" % [w, tag])
	_check(feed_text.contains("Quarter time: "), "The feed calls quarter time (%s)" % tag)
	var g: Array = m.get("_shown_goals")
	var shown := 0
	for c in feed.get_children():
		if str(c.get_meta("feed_kind", "")) == "goal":
			shown += 1
	_check(shown == int(g[0]) + int(g[1]), "Every goal has its own row (%d of %d, %s)" % [shown, int(g[0]) + int(g[1]), tag])
	var score_text: String = Match.lead_words(self, m)
	var sc := [int(g[0]) * 6 + int(m.get("_shown_behinds")[0]), int(g[1]) * 6 + int(m.get("_shown_behinds")[1])]
	_check(score_text == ("Scores level" if sc[0] == sc[1] else "%s by %d" % [
			db.club_short(str(m.get("_res")["home"] if sc[0] > sc[1] else m.get("_res")["away"])), absi(sc[0] - sc[1])]),
			"The lead line matches the scoreboard (%s: %s)" % [tag, score_text])

	# The break: the score, what happened, then the calls.
	# The scoreboard says the score wherever the sheet leaves it in view (a phone, a wide PC window); only
	# where the sheet covers it does the break carry it, as the same scoreboard in one low row.
	_check((Match.break_score(self, box, true) != null) != bool(m.call("_board_in_view", bool(m.call("_wide_break"))))
			and Match.quarter_facts(self, box, true) != null,
			"Quarter time says what happened, and the score only where the sheet hides the scoreboard (%s)" % tag)
	var facts: Node = Match.quarter_facts(self, box, true)
	_check(facts != null and facts.get_child_count() <= 3,
			"What happened in the quarter is three things at most (%s)" % tag)
	var bt := _text(box)
	_check(not bt.contains(" def ") and not bt.contains("defeated"), "The break shows no result words (%s)" % tag)
	_check(bt.contains("Tag on ") and Match.calls_did(self, box, true) != null,
			"The break says what your calls did, your tag among them (%s)" % tag)
	var dn: Node = Match.calls_did_note(self, box, true)
	_check(dn != null and _plain(dn) == load("res://scripts/ui/match/MatchNotes.gd").CALLS_DID_NOTE,
			"What our calls did says what its numbers are (%s)" % tag)
	var qh: Label = Match.quarter_heading(self, box, true)
	_check(qh != null and qh.text == "First quarter" and not bt.contains("What's happening"),
			"Quarter time leads with the quarter just played, by name (%s)" % tag)
	# One line a call from quarter time on: each call's row is in view, its
	# choices one tap behind it (the pickers are still on the break).
	var rows_seen := true
	for rk in ["plan", "tag", "pep"]:
		var call_row: Control = Match.call_row(self, rk, box, true)
		rows_seen = rows_seen and call_row != null and call_row.is_visible_in_tree()
	_check(Match.more_calls_toggle(self, box, true) == null and rows_seen
			and Match.plan_picker(self, box, true) != null and Match.tag_picker(self, box, true) != null
			and Match.pep_picker(self, box, true) != null and Match.rotation_picker(self, box, true) == null,
			"Every call is in view at the break, with no More calls button (%s)" % tag)
	_check((Match.break_columns(self, box, true) != null) == bool(m.call("_wide_break")),
			"A wide PC window lays the break out in columns; a phone keeps one (%s)" % tag)
	# Play through (director, 2026-11-07: back, in the slot Key match-ups had):
	# a finger picks the midfield pillar, and the note under it says what the
	# pick does or that it waits.
	var fp: Node = Match.focus_picker(self, "focus_mid", box, true)
	_check(fp != null and Match.focus_picker(self, "focus_fwd", box, true) != null
			and Match.focus_picker(self, "focus_def", box, true) != null,
			"The break offers the three play-through picks (%s)" % tag)
	var fbtn: Button = null
	if fp != null:
		for b2 in Match.focus_choices(self, "focus_mid", fp):
			if str(b2.name) != "FocusPicker_focus_midGrid_" and fbtn == null:
				fbtn = b2
	# Required: without a player to pick the checks below would be skipped.
	_check(fbtn != null, "The midfield pick offers a player (%s)" % tag)
	if fbtn != null:
		# Real taps from here (tests/tap.gd): a touch on the screen, not a call
		# to the handler. First, the tool itself: a sheet over the button must
		# take the tap.
		await _open_call_of(m, fbtn)
		var cover := ColorRect.new()
		cover.color = Color(0, 0, 0, 0)
		cover.set_anchors_preset(Control.PRESET_FULL_RECT)
		m.add_child(cover)
		await _settle()
		# On a phone the call opens as its own sheet, outside the coach box.
		var fnote: Label = Match.focus_note(self, "focus_mid", m, true)
		var note_was := fnote.text if fnote != null else ""
		var blocked: String = await Tap.tap(fbtn)
		_check(blocked != "" and fnote != null and fnote.text == note_was,
				"A tap on a covered button doesn't reach it (%s: %s)" % [tag, blocked])
		cover.queue_free()
		await _settle()
		var fid := str(fbtn.name).trim_prefix("FocusPicker_focus_midGrid_")
		var why: String = await Tap.tap(fbtn)
		_check(why == "", "A finger's tap picks the midfield pillar (%s: %s)" % [tag, why])
		await _settle()
		_check(fnote != null and fnote.text != "" and fnote.text == str(m.call("_focus_note_text", "focus_mid", fid)),
				"The note under the pick says what it does or that it waits (%s: %s)" % [tag, fnote.text if fnote != null else "none"])
	var small := []
	for b in box.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and b.size.y < 40:
			small.append("%s %.0f" % [b.name, b.size.y])
	_check(small.is_empty(), "Every break button is thumb-sized (%s: %s)" % [tag, str(small)])
	for c in m.find_children("*", "Control", true, false):
		if c is Label and c.is_visible_in_tree() and c.get_global_rect().end.x > sz.x + 1:
			_check(false, "Nothing runs off the side of the phone: %s (%s)" % [c.name, tag])
			break

	# Half time: the full match stats are one tap away and Back closes them.
	var sim = _state.pending_sim
	# Get to half time without watching: play out each segment at once, the
	# way the pitch does when a quarter is skipped (frame counts vary by box).
	guard = 0
	while not (sim.current_quarter >= 3 and Match.coach_box(self, m, true) != null) and guard < 40:
		guard += 1
		var sb = Match.start_button(self, m, true)
		if sb != null:
			sb.emit_signal("pressed")
			await _settle()
		var card = Match.moment_card(self, m, true)
		if card != null:
			var pick: Button = Match.moment_answer(self, 0, card, true)
			if pick != null:
				pick.emit_signal("pressed")
			await _settle()
		if Match.coach_box(self, m, true) == null and Match.moment_card(self, m, true) == null:
			pitch.skip_to_end()
			await _settle()
	await _settle()
	box = Match.coach_box(self, m, true)
	# From quarter time on the break is one line a call: the match stats sit
	# beside Best so far, each one tap from the break.
	var best_open_h: Button = Match.best_so_far_open(self, box, true) if box != null else null
	if best_open_h != null:
		_check((await Tap.tap(best_open_h)) == "", "Best so far opens from the half-time break with a real tap (%s)" % tag)
		await _settle()
		_check(m.call("handle_back") == true and Match.coach_box(self, m, true) != null,
				"Back closes Best so far and keeps the break (%s)" % tag)
		await _settle()
	var stats_b: Button = Match.break_stats(self, m, true) if box != null else null
	_check(stats_b != null and Match.half_time_report(self, box, true) == null,
			"Half time offers the match stats, not a prose report (%s)" % tag)
	if stats_b != null:
		_check((await Tap.tap(stats_b)) == "", "The Match stats button takes a tap (%s)" % tag)
		await _settle()
		var sheet: Node = Match.break_stats_sheet(self, m, true)
		var bs: Node = Match.break_box_score(self, sheet, true) if sheet != null else null
		var bs_text := _text(bs) if bs != null else ""
		# Four boxes all match: a quarter still to come is its name alone, with no score and nothing to press.
		var to_come: Node = Match.quarter_to_come(self, 3, bs, true) if bs != null else null
		_check(bs != null and bs_text.contains("Q2") and Match.box_quarter(self, 2, bs, true) != null
				and Match.box_quarter(self, 3, bs, true) == null and to_come != null and _text(to_come).strip_edges() == "Q3"
				and Match.worm(self, bs, true) != null,
				"The box score shows the quarters played so far, and the worm (%s)" % tag)
		# A finger on a quarter's column says that quarter (director, 2026-10-08).
		var q1: Button = Match.box_quarter(self, 1, bs, true) if bs != null else null
		var says: Label = Match.worm_says(self, bs, true) if bs != null else null
		var why_q: String = (await Tap.tap(q1)) if q1 != null else "no Q1 column"
		await _settle()
		_check(why_q == "" and says != null and says.text.begins_with("Q1:"),
				"A finger on Q1 says the first quarter (%s: %s)" % [tag, why_q if why_q != "" else (says.text if says else "-")])
		# One tap arrives as a touch and an emulated click in the same frame;
		# the pick must stay picked, not toggle on then off.
		var worm = Match.worm(self, bs, true) if bs != null else null
		if worm != null:
			bs._pick = {}
			var touch := InputEventScreenTouch.new()
			touch.pressed = true
			touch.position = Vector2(worm.size.x * 0.5, 10.0)
			var click := InputEventMouseButton.new()
			click.pressed = true
			click.button_index = MOUSE_BUTTON_LEFT
			click.position = touch.position
			worm._gui_input(touch)
			worm._gui_input(click)
		_check(worm != null and bs._pick.has("q"),
				"One tap delivered as touch and click picks the quarter once (%s)" % tag)
		var team_t: Node = Match.team_stats(self, sheet, true) if sheet != null else null
		_check(team_t != null and Match.team_row(self, "disposals", team_t, true) != null,
				"Team stats open first, both clubs side by side (%s)" % tag)
		# Laid out for the phone from the first look, not only after a
		# quarter is picked (director's playtest, 2026-10-08).
		var first_spill := ""
		for c in sheet.find_children("*", "Control", true, false):
			if c is Label and c.is_visible_in_tree() and c.get_global_rect().end.x > sz.x + 1:
				first_spill = str(c.name)
				break
		var view_script = load("res://scripts/ui/match/MatchStatsView.gd")
		_check(team_t is GridContainer and (team_t as GridContainer).columns
				== clampi(int(sz.x / (float(view_script.GROUP_W) + 40.0)), 1, (view_script.GROUPS as Array).size())
				and first_spill == "", "The stats open laid out for this screen (%s%s)"
				% [tag, (": " + first_spill) if first_spill != "" else ""])
		var so_far := 0
		var mine_d: Node = Match.team_row(self, "disposals", team_t, true) if team_t != null else null
		if mine_d != null:
			so_far = int(str((mine_d.get_child(0) as Label).text))
		var q2: Button = Match.stats_scope(self, 2, sheet, true) if sheet != null else null
		_check(q2 != null and Match.stats_scope(self, 3, sheet, true) == null,
				"Each quarter played can be seen on its own, no more (%s)" % tag)
		if q2 != null:
			q2.emit_signal("pressed")
			await _settle()
			var q_d: Node = Match.team_row(self, "disposals", sheet, true)
			var in_q := int(str((q_d.get_child(0) as Label).text)) if q_d != null else -1
			_check(in_q > 0 and in_q < so_far, "The second quarter alone is less than the match so far (%d of %d, %s)" % [in_q, so_far, tag])
		var players_tab: Button = Match.stats_view(self, "players", sheet, true) if sheet != null else null
		if players_tab != null:
			players_tab.emit_signal("pressed")
			await _settle()
		var ptable: Node = Match.player_stats(self, sheet, true) if sheet != null else null
		var roster_h: Array = m.get("_res")["roster"]
		_check(ptable != null and Match.player_row_buttons(self, ptable).size()
				== (roster_h[m.get("_my_side")] as Array).size(), "Player stats list every one of yours at the break (%s)" % tag)
		_check(ptable != null and Match.stats_key(self, ptable, true) != null,
				"A key spells out the column headings (%s)" % tag)
		var spill := ""
		for c in sheet.find_children("*", "Control", true, false):
			if c is Label and c.is_visible_in_tree() and c.get_global_rect().end.x > sz.x + 1:
				spill = str(c.name)
				break
		_check(spill == "", "The stats fit the screen (%s%s)" % [tag, (": " + spill) if spill != "" else ""])
		_check(m.call("handle_back") == true, "Back is handled on the stats (%s)" % tag)
		await _settle()
		_check(Match.break_stats_sheet(self, m, true) == null and Match.coach_box(self, m, true) != null,
				"Back closes the stats and keeps the break (%s)" % tag)
	_check(m.call("handle_back") == true and Match.coach_box(self, m, true) != null,
			"Back cannot abandon a live match (%s)" % tag)

	# Full time: the result word belongs here.
	m.call("_on_skip")
	for i in range(60):
		await process_frame
	# A milestone farewell plays over full time and holds until Continue
	# (director, 2026-11-26): the coach closes it with a tap, as a phone would.
	var fw: Node = Match.farewell(self, true)
	if fw != null and fw.call("is_open"):
		var fw_go := Match.farewell_continue(self, true)
		_check(fw_go != null and (await Tap.tap(fw_go)) == "", "Continue on the farewell takes a real tap (%s)" % tag)
		await _settle()
		_check(not is_instance_valid(fw) or not fw.call("is_open"), "Continue closes the farewell over full time (%s)" % tag)
	var ft_box: Node = Match.full_time(self, m, true)
	var ft := _text(ft_box)
	_check(ft_box != null and ft.contains("Full time"), "Full time is unmistakable (%s)" % tag)
	var verdict: Label = Match.verdict(self, ft_box, true) if ft_box != null else null
	_check(verdict != null and (verdict.text.begins_with("Won by") or verdict.text.begins_with("Lost by")
			or verdict.text == "Draw"), "Full time leads with the result (%s: %s)" % [tag, verdict.text if verdict else "-"])
	for n in ["MatchFactors", "BestPlayers", "StandoutVotes"]:
		_check(ft_box != null and ft_box.find_child(n, true, false) != null, "Full time shows %s (%s)" % [n, tag])
	# The final score is the scoreboard's, in view over the review.
	var final_sc: Array = m.get("_res")["score"]
	for side in 2:
		var fs: Label = Match.final_score(self, side, m, true)
		_check(fs != null and fs.text == str(int(final_sc[side])) and fs.is_visible_in_tree(),
				"Full time shows the final score of side %d (%s: %s)" % [side, tag, fs.text if fs != null else "-"])
	# The coaches' votes as the AFL gives them (director, 2026-11-08): every
	# player either coach voted for is listed with his total.
	if ft_box != null:
		var ft_votes: Dictionary = load("res://scripts/ui/match/MatchNotes.gd").coaches_votes(m.get("_res"))
		var vote_bad := []
		for id in ft_votes:
			var vrow: Node = Match.best_row(self, str(id), ft_box, true)
			var vl: Label = Match.standout_votes(self, vrow, true) if vrow != null else null
			var n_v := int(ft_votes[id])
			if vl == null or not vl.visible or vl.text != "%d vote%s" % [n_v, "" if n_v == 1 else "s"]:
				vote_bad.append("%s %s" % [str(id), vl.text if vl != null else "missing"])
		_check(ft_votes.size() >= 5 and vote_bad.is_empty(),
				"Full time lists all %d players the coaches voted for, each with his votes (%s: %s)" % [ft_votes.size(), tag, str(vote_bad)])
		# One ranked list across both clubs, most votes first, each name in its
		# club's colour beside its club's bar (director, 2026-11-08).
		var best: Node = Match.best_players(self, ft_box, true)
		var rank_bad := []
		var last := 99
		var pair: Array = load("res://scripts/ui/UiKit.gd").club_ink_pair(str(m.get("_res")["home"]), str(m.get("_res")["away"]))
		var uk2 = load("res://scripts/ui/UiKit.gd")
		var ranked := 0
		for wrap in (best.get_children() if best != null else []):
			var row: Node = Match.best_row(self, "*", wrap, true)
			if row == null:
				continue
			ranked += 1
			var id := str(row.name).trim_prefix("BestRow_")
			var nv := int(ft_votes.get(id, 0))
			if nv > last:
				rank_bad.append("%s (%d) after %d" % [id, nv, last])
			last = nv
			var side := int(row.get_meta("side", -1))
			var bar: ColorRect = Match.club_bar(self, wrap, true)
			if side < 0 or bar == null or bar.color != pair[side]:
				rank_bad.append("%s bar" % id)
			var nm: Label = Match.standout_name(self, row, true)
			if nm == null or uk2.contrast(nm.get_theme_color("font_color"), uk2.BG) < 4.5:
				rank_bad.append("%s name ink" % id)
		_check(best != null and Match.best_side(self, 0, best, true) == null and ranked == ft_votes.size() and rank_bad.is_empty(),
				"Full time's votes are one ranked list across both clubs, club colour on each name (%s: %d rows, %s)" % [tag, ranked, str(rank_bad)])
	_check(RegEx.create_from_string("\\bpts\\b").search(ft) == null and not ft.contains("Expected points")
			and not ft.contains("Possession chains"),
			"The full-time screen keeps the analysis a tap away (%s)" % tag)
	_check(not ft.contains(" XP"), "Development reads in words at full time, not XP (%s)" % tag)
	# One review, three tabs, one way out: the Summary is the one report, Our calls what our coaching was worth.
	for n in ["ReviewTab_summary", "ReviewTab_calls", "ReviewTab_stats", "FullTimeContinue"]:
		_check(ft_box != null and ft_box.find_child(n, true, false) != null, "Full time has %s (%s)" % [n, tag])
	_check(ft_box != null and Match.review_tab(self, "report", ft_box, true) == null
			and not ft.contains("Second-half notes") and not ft.contains("Match read"),
			"One coaching report, not a summary plus a report (%s)" % tag)
	var stats_btn: Button = Match.review_tab(self, "stats", ft_box, true) if ft_box != null else null
	_check(stats_btn != null and stats_btn.size.y >= 44, "Match stats is one tap away (%s)" % tag)
	if stats_btn != null:
		stats_btn.emit_signal("pressed")
		await _settle()
		var ms: Node = Match.match_stats(self, m, true)
		_check(ms != null and Match.box_score(self, ms, true) != null and Match.team_stats(self, ms, true) != null
				and Match.stats_view(self, "players", ms, true) != null,
				"Match stats holds the full numbers: team stats, players a tab away (%s)" % tag)
		# The four numbers the Summary used to carry stand in the team stats, both clubs side by side.
		for k in ["disposals", "inside50", "clearances", "pressure_rating"]:
			_check(ms != null and Match.team_row(self, k, ms, true) != null, "Full time shows the key stats: %s (%s)" % [k, tag])
		var ptab: Button = Match.stats_view(self, "players", ms, true) if ms != null else null
		if ptab != null:
			ptab.emit_signal("pressed")
			await _settle()
		var table: Node = Match.player_stats(self, ms, true) if ms != null else null
		var roster: Array = m.get("_res")["roster"]
		var my_side: int = m.get("_my_side")
		_check(table != null and Match.player_row_buttons(self, table).size()
				== (roster[my_side] as Array).size(), "Every player of yours has a row (%s)" % tag)
		if table != null:
			var other: Button = Match.stats_tab(self, (1 - my_side), table, true)
			other.emit_signal("pressed")
			await _settle()
			_check(Match.player_row_buttons(self, table).size()
					== (roster[1 - my_side] as Array).size(), "...and so does every opponent (%s)" % tag)
			var sort_d: Button = Match.sort_by(self, "disposals", table, true)
			sort_d.emit_signal("pressed")
			await _settle()
			var cells := []
			for row in Match.player_row_buttons(self, table):
				cells.append(int((row.find_child("Cell_disposals", true, false) as Label).text))
			var sorted_ok := true
			for i in range(1, cells.size()):
				if int(cells[i]) > int(cells[i - 1]):
					sorted_ok = false
			_check(sorted_ok and not cells.is_empty(), "A column header sorts the table (%s)" % tag)
			var first_row: Button = Match.player_row_buttons(self, table)[0]
			first_row.emit_signal("pressed")
			await _settle()
			_check(Match.player_detail(self, table, true) != null, "A tap opens the rest of his line (%s)" % tag)
			var more = Match.player_detail(self, table, true)
			_check(more != null and str(more.text).contains(" gained") and str(more.text).contains("disposal efficiency"),
					"His line includes metres gained and disposal efficiency (%s)" % tag)
			var one_rx := RegEx.create_from_string("(^|, )1 [a-z' -]*s(,|$)")
			_check(more != null and one_rx.search(str(more.text)) == null
					and table.detail_words("behinds", 1) == "behind" and table.detail_words("behinds", 2) == "behinds"
					and table.detail_words("hit-outs to advantage", 1) == "hit-out to advantage"
					and table.detail_words("frees against", 1) == "free against"
					and table.detail_words("frees against", 2) == "frees against"
					and table.detail_words("metres gained", 1) == "metre gained"
					and table.detail_words("inside 50s", 1) == "inside 50",
					"A count of one reads singular: 1 behind, 1 hit-out to advantage (%s)" % tag)
			var fits := true
			for row in Match.player_row_buttons(self, table):
				if row.is_visible_in_tree() and row.get_global_rect().end.x > sz.x + 1:
					fits = false
			_check(fits, "The player table fits the phone (%s)" % tag)
		_check(m.find_children("*", "Control", true, false).filter(func(c): return str(c.name) == "FullTime").size() == 1,
				"Stats opens in the same review, not a new layer (%s)" % tag)
		_check(m.call("handle_back") == true, "Back on Stats is handled (%s)" % tag)
		await _settle()
		_check(Match.match_stats(self, m, true) == null and Match.best_players(self, m, true) != null,
				"...and returns to Summary (%s)" % tag)
		_check(m.call("handle_back") == false, "Back on Summary leaves as full time always has (%s)" % tag)
	m.queue_free()
	await _settle()


## Every coaching choice says what it does, the neutral one too, and the
## words follow the choice. Real taps (tests/tap.gd) at the break, and the
## plan line under the clock shows every call in full.
func _test_coach_descriptions(sz: Vector2i) -> void:
	var tag := "%dx%d" % [sz.x, sz.y]
	var db = root.get_node("GameDB")
	_state.reset()
	_state.start_season("COL", db.club_list("COL"))
	root.size = sz
	_check(_state.prepare_interactive_match(), "A live match is prepared for the coaching words (%s)" % tag)
	var m: Control = load("res://scenes/MatchScene.tscn").instantiate()
	root.add_child(m)
	await _settle()
	var box: Node = Match.coach_box(self, m, true)
	_check(box != null, "The coaching words are checked on the break (%s)" % tag)
	if box == null:
		m.queue_free()
		return
	# PC is not a big phone (director, 2026-10-11): at 1280x720 every call
	# and its heading is in view before the bounce, nothing scrolls.
	if bool(m.call("_wide_break")) and sz.x >= 1200 and sz.y >= 700:
		var bc: Control = Match.break_columns(self, m, true)
		var bsc: ScrollContainer = null
		var up: Node = bc
		while up != null and bsc == null:
			bsc = up as ScrollContainer
			up = up.get_parent()
		var room := bsc.size.y if bsc != null else 0.0
		var need := (bsc.get_child(0) as Control).get_combined_minimum_size().y if bsc != null else INF
		_check(need <= room + 1.0, "The PC break fits the window without scrolling (%.0f of %.0f, %s)" % [need, room, tag])
	var pep_btn: Button = null
	var pep_grid: Node = Match.pep_picker(self, m, true)
	if pep_grid != null:
		for c in pep_grid.find_children("*", "Button", true, false):
			pep_btn = c
	var why: String = await _tap_call(m, pep_btn)
	_check(why == "" and _tap_steps.size() <= 1 and not _tap_steps.has("back"),
			"A finger reaches a call through its row: one tap on the row at most, then the choice (%s: %s, steps %s)" % [tag, why, str(_tap_steps)])
	await _settle()
	var legs_text := _text(Match.legs_view(self, m, true))

	# Pep talk: all four choices, Composed included, explain themselves.
	var pep_seen := {}
	for k in ["steady", "fire_up", "calm", "heat"]:
		var b: Button = Match.pep_choice(self, k, m, true)
		var w: String = await _tap_call(m, b)
		_check(w == "", "A finger picks the %s pep talk (%s: %s)" % [k, tag, w])
		await _settle()
		var note: Control = Match.pep_note(self, m, true)
		# Gain and Cost, sized (M3, director 2026-11-10), replaced the old words:
		# each is a column of its own, a line for every part, under a head said once over all the cards.
		var gc: Array = load("res://scripts/sim/GateOdds.gd").pep_texts(k, _state.pending_sim.fire_up_contest(int(m.get("_my_side"))))
		_check(note != null and note.is_visible_in_tree() and Match.pep_gain(self, note, true) != null
				and Match.pep_cost(self, note, true) != null
				and _said(_text(Match.pep_gain(self, note, true))) == _said(str(gc[0]))
				and _said(_text(Match.pep_cost(self, note, true))) == _said(str(gc[1]))
				and _headed("GainHead", "Gain", Match.pep_gain(self, note, true), Match.call_body(self, "pep", m, true))
				and _headed("CostHead", "Consequence", Match.pep_cost(self, note, true), Match.call_body(self, "pep", m, true)),
				"The %s pep talk shows its own gain and cost (%s: %s)" % [k, tag, _text(note) if note else "-"])
		pep_seen[_flat(_text(note)) if note != null else ""] = true
	_check(pep_seen.size() == 4, "Each pep talk has its own words (%s)" % tag)
	var composed: Button = Match.pep_choice(self, "steady", m, true)
	await _tap_call(m, composed)
	await _settle()
	var pn: Control = Match.pep_note(self, m, true)
	_check(pn != null and _flat(_text(pn)).contains("no extra wear on the legs"), "Back on Composed, its words return (%s)" % tag)

	# Tag: "No tag" says so; a name brings the tagger line back.
	var tn: Control = Match.tag_note(self, m, true)
	var none: Button = Match.tag_choice(self, "", m, true)
	# The call's Gain / Cost rows (director 2026-11-10, "Gain / Cost everywhere"):
	# No tag has its own gain and its own cost, the touches inside the line.
	# Each man's own usual touches (row 178), as the sim has him today.
	var usual_of := func(id: String) -> int:
		return roundi(float(load("res://scripts/sim/Roles.gd").usual_touches(m.call("_their_player", _state.pending_sim, id))))
	var usual_n := RegEx.create_from_string("usual \\d+ touches")
	var no_tag_ok := func() -> bool:
		var t := _plain(tn)
		return t.begins_with("Gain: our midfielders play their own game") and t.contains("\nConsequence: ") 				and usual_n.search(t) != null and Match.tag_gain(self, tn, true) != null 				and Match.tag_cost(self, tn, true) != null
	_check(tn != null and none != null and no_tag_ok.call(), "With no tag, the tag call says its gain and its cost (%s: %s)" % [tag, _plain(tn) if tn else "-"])
	var named: Button = null
	for b in Match.tag_choices(self, Match.tag_picker(self, m, true)):
		if str(b.name) != "TagPickerGrid_":
			named = b
			break
	_check(named != null, "A player can be tagged (%s)" % tag)
	if named != null:
		var tw: String = await _tap_call(m, named)
		await _settle()
		var usual: int = usual_of.call(str(named.name).trim_prefix("TagPickerGrid_"))
		_check(tw == "" and _plain(tn).contains("usually gets %d touches" % usual) and _plain(tn).contains("on him, about ")
				and _plain(tn).contains("\nConsequence: ") and _plain(tn).contains(str(load("res://scripts/sim/GateOdds.gd").tag_gives())),
				"A real tap on a player sizes the tag: his touches, and what the tagger gives up (%s: %s)" % [tag, _plain(tn)])
		var tw2: String = await _tap_call(m, Match.tag_choice(self, "", m, true))
		await _settle()
		_check(tw2 == "" and no_tag_ok.call(), "Back to no tag, its own gain and cost return (%s: %s)" % [tag, _plain(tn)])
		await _tap_call(m, named)
		await _settle()
		# Who tags: your assistant's man first, another midfielder a real tap away.
		var who_box: Node = Match.tagger_picker(self, m, true)
		var mine_btn: Button = null
		if who_box != null:
			for b in Match.tagger_choices(self, who_box):
				if str(b.name) != "TaggerPickerGrid_":
					mine_btn = b
					break
		_check(who_box != null and mine_btn != null, "You are offered who goes to the tag (%s)" % tag)
		# A phone keeps the cards one tap from the Tag call (Who tags, Change).
		var who_change: Button = Match.who_tags_change(self, m, true)
		if who_change != null:
			var wc: String = await _tap_call(m, who_change)
			await _settle()
			_check(wc == "" and Match.call_sheet(self, "who", m, true) != null, "Change opens who tags with a real tap (%s: %s)" % [tag, wc])
		var dflt: Button = Match.tagger_choice(self, "", who_box, true) if who_box != null else null
		# The card's words are kept on the button (its labels are children); the
		# trade is his season Player rating, never his disposals (director, 2026-10-13);
		# their man's hold is in his touches, usual and tagged (row 120).
		var words := func(b: Button) -> String: return str(b.get_meta("card_text", b.text))
		var gives := func(t: String) -> bool:
			var gv: String = load("res://scripts/sim/GateOdds.gd").tag_gives()
			return t.contains("Gives up " + gv.left(1).to_upper() + gv.substr(1) + " (") and t.contains("their man: Usually ") and t.contains(" touches. Tagged, about ") and not t.get_slice("Gives up", 1).contains("disposals") 					and (t.contains("season rating ") or t.contains("yet to play this season"))
		_check(dflt != null and gives.call(words.call(dflt)) and words.call(dflt).contains("Assistant's pick")
				and mine_btn != null and gives.call(words.call(mine_btn)),
				"Your assistant's tagger shows what he gives up, like the others, marked as the pick (%s: %s)" % [tag, words.call(dflt).replace("\n", " / ") if dflt else "-"])
		# Name bold on top, two labelled facts, their man's touches on a line of
		# their own, the pick a quiet label on his card, your club's rule.
		var cards: Array = Match.tagger_cards(self, who_box) if who_box != null else []
		var shaped := not cards.is_empty()
		for cd in cards:
			shaped = shaped and Match.card_name(self, cd, true) != null and Match.club_rule(self, cd, true) != null 					and (Match.card_facts(self, cd, true) as Container).get_child_count() >= 2 and Match.card_holds(self, cd, true) != null
		_check(shaped, "Each Who tags card is a name, its labelled facts, their man's touches and your club's rule (%s)" % tag)
		# Row 120: the touches line once pushed every card past a phone's edge.
		var wide_cards := cards.filter(func(cd): return (cd as Control).get_global_rect().end.x > float(sz.x) + 1.0)
		_check(wide_cards.is_empty(), "Every Who tags card fits the screen's width (%s: %d over)" % [tag, wide_cards.size()])
		_check(dflt != null and Match.card_pick(self, dflt.get_parent(), true) != null
				and cards.filter(func(cd): return Match.card_pick(self, cd, true) != null).size() == 1,
				"Only your assistant's pick carries the pick label (%s)" % tag)
		if cards.size() >= 2:
			var c0 := (cards[0] as Control).get_global_rect()
			var c1 := (cards[1] as Control).get_global_rect()
			if sz.x < 800:
				# One man to a row, the column's full width, so no fact wraps a
				# word to a line (A2: half-width cards stacked "57 / their / man").
				_check(c1.position.y > c0.position.y + 10.0 and absf(c1.position.x - c0.position.x) < 2.0,
						"The Who tags cards are one man to a row (%s)" % tag)
			else:
				# A PC's sheet is wide enough for two, each as wide as a phone's whole card, so A2's fault can't come back.
				_check(absf(c1.position.y - c0.position.y) < 2.0 and c1.position.x >= c0.end.x and c0.size.x >= 340.0,
						"On a PC the Who tags cards stand two to a row, each as wide as a phone's (%s: %.0f wide)" % [tag, c0.size.x])
			var tall := []
			for cd in cards:
				for f in Match.card_facts(self, cd, true).get_children():
					for l in (f as Node).get_children():
						if l is Label and (l as Label).get_line_count() > 1:
							tall.append((l as Label).text)
			_check(tall.is_empty(), "No Who tags fact wraps inside itself (%s: %s)" % [tag, str(tall)])
		if sz.x < 800:
			var short := []
			for pk in ["TagPicker", "TaggerPicker"]:
				var pk_node: Node = m.find_child(pk, true, false)
				if pk_node != null:
					for b in pk_node.find_children("*", "Button", true, false):
						if (b as Control).is_visible_in_tree() and (b as Control).size.y < 44.0:
							short.append("%s %.0f" % [b.name, (b as Control).size.y])
			_check(short.is_empty(), "Every Tag and Who tags button is a thumb's height on a phone (%s: %s)" % [tag, ", ".join(short)])
		if mine_btn != null:
			# The card's first line is his name; the facts sit under it.
			var mine_name: String = words.call(mine_btn).split("\n")[0].strip_edges()
			var ww: String = await _tap_call(m, mine_btn)
			await _settle()
			_check(ww == "" and _plain(tn).containsn("with %s on him" % mine_name), "The midfielder you tap is the one who goes (%s: %s; tapped %s)" % [tag, _plain(tn), mine_name])
			var wd: String = await _tap_call(m, Match.tagger_choice(self, "", who_box, true))
			await _settle()
			_check(wd == "" and not _plain(tn).containsn("with %s on him" % mine_name), "Back to your assistant's man (%s: %s; was %s)" % [tag, _plain(tn), mine_name])

	# Start with a tag: the plan line names every call, in full, and nothing
	# it sits above is pushed off the screen.
	var go: Button = Match.start_button(self, m, true)
	var gw: String = await _tap_call(m, go)
	_check(gw == "", "A finger starts the quarter (%s: %s)" % [tag, gw])
	await _settle()
	var side := int(m.get("_my_side"))
	var longest := func(roster: Array) -> String:
		var best := ""
		for r in roster:
			var id := str(r["id"])
			if db.player_display_name_by_id(id, "").length() > db.player_display_name_by_id(best, "").length():
				best = id
		return best
	var mine: Array = m.call("_roster_side", side)
	var theirs: Array = m.call("_roster_side", 1 - side)
	var defs := mine.filter(func(r): return str(r["role"]) == "DEF")
	var calls := {"gameplan": "defensive", "tag_id": longest.call(theirs),
			"interceptor_id": longest.call(defs), "spare_accountable": false}
	m.call("_show_setup", calls)
	await _settle()
	var line: Control = Match.setup_line(self, m, true)
	var full := "Our plan: High Press  ·  tagging %s  ·  %s loose behind the ball" % [
			db.player_display_name_by_id(str(calls["tag_id"]), ""), db.player_display_name_by_id(str(calls["interceptor_id"]), "")]
	_check(line != null and line.visible and _plain(line) == full, "The plan line names every call (%s)" % tag)
	_check(line.autowrap_mode != TextServer.AUTOWRAP_OFF and (line is RichTextLabel or line.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING),
			"The plan line wraps, it does not trim (%s)" % tag)
	_check(line.size.y >= line.get_minimum_size().y - 0.5 and line.get_line_count() >= 1 and line.get_visible_line_count() == line.get_line_count(),
			"Every line of the plan is drawn (%s: %d lines)" % [tag, line.get_line_count()])
	var win := Rect2(Vector2.ZERO, Vector2(sz))
	_check(win.encloses(line.get_global_rect()), "The plan line sits on the screen (%s)" % tag)
	var off := []
	for b in m.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and not win.encloses(b.get_global_rect()):
			off.append(str(b.name))
	_check(off.is_empty(), "A long plan line pushes no button off the screen (%s: %s)" % [tag, str(off)])
	m.queue_free()
	await _settle()


## Tag targets are midfielders only, in the suggestions and in "Other
## player...", by where each plays now (the director's PC playtest,
## 2026-10-07). Their ruck is put in a midfield slot and a midfielder in the
## ruck: the roster copy would call the ruck a midfielder. Real taps.
func _test_tag_targets(sz: Vector2i) -> void:
	var tag := "%dx%d" % [sz.x, sz.y]
	var db = root.get_node("GameDB")
	_state.reset()
	_state.start_season("COL", db.club_list("COL"))
	root.size = sz
	_check(_state.prepare_interactive_match(), "A live match is prepared for the tag targets (%s)" % tag)
	var sim = _state.pending_sim
	var me := int(sim.moment_side)
	var opp: Object = sim.squads[1 - me]
	var Rt = load("res://scripts/sim/Ratings.gd")
	var ri := -1
	var mi := -1
	for i in range(opp.ground.size()):
		var r := str(opp.ground[i]["role"])
		if r == "RUCK" and ri < 0:
			ri = i
		if r == "MID" and mi < 0:
			mi = i
	_check(ri >= 0 and mi >= 0, "The other side has a ruck and a midfielder (%s)" % tag)
	var ruck: Dictionary = (opp.ground[ri] as Dictionary).duplicate(true)
	ruck["role2"] = ""
	var mid: Dictionary = opp.ground[mi]
	opp.ground[mi] = Rt._for_slot(ruck, "MID")
	opp.ground[ri] = Rt._for_slot(mid, "RUCK")
	var ruck_id := str(ruck["id"])
	var m: Control = load("res://scenes/MatchScene.tscn").instantiate()
	root.add_child(m)
	await _settle()
	var box: Node = Match.coach_box(self, m, true)
	_check(box != null, "The break opens for the tag targets (%s)" % tag)
	if box == null:
		m.queue_free()
		return
	var eligible := {}
	for p in opp.ground:
		if sim.tag_target_ok(1 - me, str(p["id"])):
			eligible[str(p["id"])] = true
	_check(eligible.size() >= 3 and not eligible.has(ruck_id), "Only midfielders are eligible, their ruck in a midfield slot is not (%s)" % tag)
	var tag_box: Node = Match.tag_picker(self, m, true)
	var wrong := []
	for b in Match.tag_choices(self, tag_box):
		var id := str(b.name).trim_prefix("TagPickerGrid_")
		if id != "" and not eligible.has(id):
			wrong.append(id)
	_check(wrong.is_empty(), "The suggestions are all midfielders (%s: %s)" % [tag, str(wrong)])
	var other: Button = Match.tag_other(self, tag_box, true)
	var named_ids := {}
	for b in Match.tag_choices(self, tag_box):
		if str(b.name) != "TagPickerGrid_":
			named_ids[str(b.name).trim_prefix("TagPickerGrid_")] = true
	var listed_ids := {}
	for id in eligible:
		if bool(m.call("_can_play_midfield", sim, {"id": id})):
			listed_ids[id] = true
	_check(other != null or named_ids.size() == listed_ids.size(),
			"Every listed midfielder is a name or behind Other midfielder (%s: %d of %d named)" % [tag, named_ids.size(), listed_ids.size()])
	var pick: Button = null
	if other != null:
		var why: String = await _tap_call(m, other)
		_check(why == "" and other.text == "Other player…", "A finger opens Other midfielder (%s: %s %s)" % [tag, other.text, why])
		await _settle()
		var sheet: Node = Match.player_sheet(self, m, true)
		var rows: Array = Match.sheet_buttons(self, sheet) if sheet != null else []
		var bad := []
		for b in rows:
			var rid := str(b.name).trim_prefix("Sheet_")
			if not listed_ids.has(rid) or named_ids.has(rid):
				bad.append(rid)
		_check(not rows.is_empty() and bad.is_empty() and rows.size() == listed_ids.size() - named_ids.size(),
				"The list is their other listed midfielders and nobody else (%s: %d of %d, off: %s)" % [tag, rows.size(), listed_ids.size() - named_ids.size(), str(bad)])
		_check(sheet != null and Match.sheet_row(self, ruck_id, sheet, true) == null, "Their ruck is not on the list (%s)" % tag)
		pick = rows.back() if not rows.is_empty() else null
	else:
		# Every listed midfielder is already a name: no button, pick a name.
		_check(Match.tag_choice(self, ruck_id, tag_box, true) == null, "Their ruck is not among the names (%s)" % tag)
		for b in Match.tag_choices(self, tag_box):
			if str(b.name) != "TagPickerGrid_":
				pick = b
	var picked := str(pick.name).trim_prefix("Sheet_").trim_prefix("TagPickerGrid_") if pick != null else ""
	var pw: String = await _tap_call(m, pick)
	await _settle()
	_check(pw == "" and Match.tag_choice(self, picked, m, true) != null,
			"A finger picks a midfielder from the list (%s: %s)" % [tag, pw])
	var go: Button = Match.start_button(self, m, true)
	var q0 := int(sim.current_quarter)
	var gw: String = await _tap_call(m, go)
	await _settle()
	# The quarter can play out in one go here, and at its end your assistant
	# makes his calls for the next one: read the tag the quarter was played on.
	var played := ""
	for h in sim.tactics_history:
		if int(h.get("quarter", 0)) == q0:
			played = str(((h["plans"] as Array)[me] as Dictionary).get("tag_id", ""))
	_check(played == picked,
			"The tag in force is the midfielder picked (%s: %s, %s against %s)" % [tag, gw, played, picked])
	# The sim refuses anything else, whatever asks: no forward, no ruck. The
	# quarter has started, so the rotations may have changed who is on: read
	# the midfield again rather than trusting the list from the break.
	for p in opp.ground:
		if not sim.tag_target_ok(1 - me, str(p["id"])):
			sim.set_tactics(me, {"gameplan": "balanced", "tag_id": str(p["id"])})
			if str((sim.tactics[me] as Dictionary).get("tag_id", "")) != "":
				_check(false, "The sim refuses a tag on a %s (%s)" % [str(p["role"]), tag])
				break
	_check(str((sim.tactics[me] as Dictionary).get("tag_id", "")) == "", "A tag on anyone but a midfielder ends the tag (%s)" % tag)
	m.queue_free()
	await _settle()


## Best so far on the break (director, 2026-10-11): three of each side by match
## rating so far, the numbers the match's own player stats, a real tap on
## "All player stats" opens the full table.
func _test_best_so_far(sz: Vector2i) -> void:
	var tag := "%dx%d" % [sz.x, sz.y]
	var db = root.get_node("GameDB")
	var notes = load("res://scripts/ui/match/MatchNotes.gd")
	_state.reset()
	_state.start_season("COL", db.club_list("COL"))
	root.size = sz
	_check(_state.prepare_interactive_match(), "A live match is prepared for Best so far (%s)" % tag)
	var sim = _state.pending_sim
	var me := int(sim.moment_side)
	sim.run_quarter()
	var res: Dictionary = sim.result()
	var m: Control = load("res://scenes/MatchScene.tscn").instantiate()
	root.add_child(m)
	await _settle()
	var box: Node = Match.coach_box(self, m, true)
	var block: Node = Match.best_so_far(self, box, true) if box != null else null
	_check(block != null, "The break shows Best so far (%s)" % tag)
	if block == null:
		m.queue_free()
		await _settle()
		return
	# On a phone it is one tap from the break, in its own sheet (one line a call).
	var best_open: Button = Match.best_so_far_open(self, box, true)
	if best_open != null:
		_check((await Tap.tap(best_open)) == "" and (block as Control).is_visible_in_tree(),
				"On a phone Best so far opens from the break with a real tap (%s)" % tag)
		await _settle()
	# The top three of each side by match rating so far; no votes at a break
	# (the coaches vote at full time); the subline is the player's two best stats.
	var want := []
	for side in [me, 1 - me]:
		for r in notes.best_so_far(res, side, 3):
			want.append(r)
	var bad := []
	var found := 0
	for r in want:
		var row: Node = Match.best_row(self, str(r["id"]), block, true)
		if row == null:
			# A PC break drops the third of each side when it will not fit 720 high.
			if not sz.x >= 900:
				bad.append("missing " + str(r["id"]))
			continue
		found += 1
		var votes_l: Label = Match.standout_votes(self, row, true)
		if votes_l != null and votes_l.visible:
			bad.append("%s shows votes at a break (%s)" % [str(r["id"]), votes_l.text])
		var line_l: Label = Match.standout_line(self, row, true)
		if line_l == null or line_l.text != str(r["line"]):
			bad.append("%s line %s v %s" % [str(r["id"]), line_l.text if line_l else "-", str(r["line"])])
		if Match.standout_rating(self, row, true) != null:
			bad.append("%s still shows a rating" % str(r["id"]))
	_check((found == want.size() or sz.x >= 900) and bad.is_empty(), "Best so far lists the best of each side with the match's own ratings (%s: %s)" % [tag, str(bad)])
	# Each side under its own club name, even numbers each; on a phone the
	# block sits below the controls, so the next quarter's choices are never
	# pushed under the pinned Start button.
	_check(Match.best_club(self, me, block, true) != null and Match.best_club(self, (1 - me), block, true) != null
			and found > 0, "Best so far has a heading per club and lists its best (%s: %d rows)" % [tag, found])
	for r in Match.standout_votes_labels(self, block):
		_check((r as Label).text != "–", "No row shows a dash for votes (%s)" % tag)
	# Every touch target in the sheet is a full 48 px bar.
	for nm in ["BestSoFarAll", "BreakStats"]:
		var lk: Control = m.find_child(nm, true, false)
		if lk != null and sz.x < 900 and lk.is_visible_in_tree():
			_check(lk.size.y >= 47.5, "%s is at least 48 px tall (%s: %.0f)" % [nm, tag, lk.size.y])
	_check(Match.rating_headings(self, block).is_empty(), "Best so far carries no rating column (%s)" % tag)
	_check(Match.votes_headings(self, block).is_empty(), "Best so far gives no coaches' votes: they come at full time (%s)" % tag)
	var pair_inks: Array = load("res://scripts/ui/UiKit.gd").club_ink_pair(str(res["home"]), str(res["away"]))
	# Allegiance: each side has its club-colour bar; its name and ratings are in
	# the club's readable colour (4.5:1 on the break) or plain text, never a
	# club colour that fails (Carlton, Collingwood on dark).
	var uk = load("res://scripts/ui/UiKit.gd")
	var ally_bad := []
	for side in [me, 1 - me]:
		var code := str(res["home"] if side == 0 else res["away"])
		var bar: Node = Match.club_bar(self, Match.best_side(self, side, block, true), true)
		var nm: Label = Match.best_club(self, side, block, true)
		if bar == null or nm == null:
			ally_bad.append("side %d missing bar/name" % side)
			continue
		if (bar as ColorRect).color != pair_inks[side]:
			ally_bad.append("%s bar is not the pair's ink" % code)
		if (bar as ColorRect).custom_minimum_size.x < 4.0:
			ally_bad.append("%s bar is under 4 px" % code)
		var ink: Color = nm.get_theme_color("font_color")
		if ink != uk.club_name_colour(pair_inks[side]):
			ally_bad.append("%s name is not the club's name colour" % code)
		if uk.contrast(ink, uk.BG) < 4.5:
			ally_bad.append("%s name contrast %.1f" % [code, uk.contrast(ink, uk.BG)])
		for rl in Match.standout_votes_labels(self, bar.get_parent()):
			if (rl as Label).get_theme_color("font_color") != uk.TEXT:
				ally_bad.append("%s votes are not plain bold text" % code)
		for sl in Match.standout_line_labels(self, bar.get_parent()):
			var wash: Color = uk.PANEL.lerp(pair_inks[side], 0.3)
			if (sl as Label).get_theme_font_size("font_size") < 14:
				ally_bad.append("%s subline under 14 px" % code)
			if uk.contrast((sl as Label).get_theme_color("font_color"), wash) < 4.5:
				ally_bad.append("%s subline contrast %.1f" % [code, uk.contrast((sl as Label).get_theme_color("font_color"), wash)])
			# The sheet itself is washed in one colour behind both clubs.
			var sheet: Color = uk.PANEL.lerp(m._wash_col(), 0.3)
			if uk.contrast((sl as Label).get_theme_color("font_color"), sheet) < 4.5:
				ally_bad.append("%s subline contrast on the sheet wash %.1f" % [code, uk.contrast((sl as Label).get_theme_color("font_color"), sheet)])
	_check(ally_bad.is_empty(), "Best so far carries each club's colour, readable (%s: %s)" % [tag, str(ally_bad)])
	# Nothing in the block is clipped: every label's text fits its width.
	var clipped := []
	for lb in block.find_children("*", "Label", true, false):
		var l := lb as Label
		if l.text == "" or not l.is_visible_in_tree():
			continue
		var w := l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x
		if w > l.size.x + 1.0 and l.autowrap_mode == TextServer.AUTOWRAP_OFF:
			clipped.append("%s (%.0f > %.0f)" % [l.text, w, l.size.x])
	_check(clipped.is_empty(), "Best so far clips no text (%s: %s)" % [tag, str(clipped)])
	var plan_pick: Node = Match.plan_picker(self, box, true)
	if sz.x < 900 and plan_pick != null and best_open == null:
		_check((plan_pick as Control).global_position.y < (block as Control).global_position.y,
				"On a phone Best so far sits below the gameplan choices (%s)" % tag)
	var all_b: Control = Match.best_so_far_all(self, m, true)
	_check(all_b != null and (await Tap.tap(all_b)) == "", "All player stats takes a real tap (%s)" % tag)
	await _settle()
	var sheet: Node = Match.break_stats_sheet(self, m, true)
	_check(sheet != null and Match.player_stats(self, sheet, true) != null,
			"...and opens the full player table (%s)" % tag)
	m.queue_free()
	await _settle()


## The break from quarter time on is one line a call (director, 2026-10-14:
## the break was "VERY busy", "a huge info dump", and "it looks bad when the
## extra buttons pop in ... when we choosing our own tagger"). Every decision
## the old break had is a row that shows its answer and opens its own call; who
## tags lives inside the Tag call from the start, so picking a tag moves
## nothing; Back closes a sheet and keeps the break; the picks made behind the
## rows are the ones the quarter starts with. Real taps throughout. Fremantle v
## Melbourne at half time (the first seed from 2050 that draws them), where Melbourne's ruck is running
## through the middle: the tag names are their listed midfielders only.
func _test_one_line_break(sz: Vector2i) -> void:
	var tag := "%dx%d" % [sz.x, sz.y]
	var db = root.get_node("GameDB")
	var was_seed = _state.replay_seed
	root.size = sz
	# Fremantle's first opponent from seed 2050 moved off Melbourne (Essendon
	# now): the first seed from 2050 that draws them, as the call panes test does.
	_check(_fre_v_mel(), "A live match against Melbourne is prepared for the one-line break (%s)" % tag)
	_state.replay_seed = was_seed
	var sim = _state.pending_sim
	var me := int(sim.moment_side)
	var them := str((sim.squads[1 - me] as Object).code)
	# The coach has called no tag himself, so his assistant leaves it be
	# (MatchSim._assistant_calls): with a tagger on the list (#1659's ratings
	# made one of Fremantle's) the assistant would tag at quarter time.
	var no_tag: Dictionary = (sim.tactics[me] as Dictionary).duplicate()
	no_tag["tag_id"] = ""
	no_tag["tag_set"] = true
	sim.set_tactics(me, no_tag)
	sim.run_quarter()
	sim.run_quarter()
	var m: Control = load("res://scenes/MatchScene.tscn").instantiate()
	root.add_child(m)
	await _settle()
	await _settle()
	var box: Control = Match.coach_box(self, m, true)
	_check(box != null and box.has_meta("one_line"), "Half time is the one-line break (%s)" % tag)
	if box == null:
		m.queue_free()
		await _settle()
		return
	var pc := bool(m.call("_wide_break"))
	var keys: Array = []
	for r in Match.call_rows(self, box):
		keys.append(str(r.name).trim_prefix("CallRow_"))
	# Every decision the break had is still a row: none is lost.
	var want := ["plan", "pep", "tag", "pt", "def"]
	_check(not keys.has("rot") and not keys.has("mu") and not keys.has("ruck") and not keys.has("minder") and not keys.has("loose"),
			"No Rotations, Key match-ups, Main ruck or split defensive rows (%s: %s)" % [tag, str(keys)])
	var lost := want.filter(func(k): return not keys.has(k))
	_check(lost.is_empty(), "Every call has its row at the break (%s; missing %s)" % [tag, str(lost)])
	# Each call's own controls are still there, behind its row.
	var controls := {"plan": "PlanPicker", "pep": "PepPicker", "tag": "TagPicker",
			"def": "DefenceSetupPicker", "pt": "FocusPicker_focus_fwd",
			"sit": "SitBlock"}
	var orphan := []
	for k in keys:
		var body: Node = Match.call_body(self, str(k), m, true)
		if body == null or body.find_child(str(controls.get(k, "")), true, false) == null:
			orphan.append(k)
	for slot in ["focus_mid", "focus_def"]:
		var pt_body: Node = Match.call_body(self, "pt", m, true)
		if pt_body == null or Match.focus_picker(self, slot, pt_body, true) == null:
			orphan.append(slot)
	_check(orphan.is_empty(), "Every call keeps its own choices behind its row (%s; without %s)" % [tag, str(orphan)])
	# A row says its answer now.
	var plan_row: Button = Match.call_row(self, "plan", box, true)
	var plan_label := ""
	for g in ((m.get_script() as Script).get_script_constant_map()["GAMEPLANS"] as Array):
		if str(g[0]) == str(m.call("_current_plan", sim)):
			plan_label = str(g[1])
	_check(plan_row != null and _plain(plan_row.get_meta("answer")) == plan_label and plan_label != "",
			"The Game plan row says the plan in force (%s: %s)" % [tag, plan_label])
	var tag_row: Button = Match.call_row(self, "tag", box, true)
	_check(tag_row != null and _plain(tag_row.get_meta("answer")) == "No tag"
			and not (tag_row.get_meta("changed") as Label).visible, "The Tag row says No tag, and is not marked changed (%s)" % tag)
	# The break fits the screen: nothing to scroll for.
	var fit := _break_fit(box)
	_check(fit[0] <= fit[1] + 1.0, "The break fits the screen without scrolling (%s: %.0f of %.0f)" % [tag, fit[0], fit[1]])
	var small := []
	for r in Match.call_rows(self, box):
		if (r as Button).size.y < 43.5:
			small.append(str(r.name))
	_check(small.is_empty(), "Every call row is thumb-sized (%s: %s)" % [tag, str(small)])
	# Every row takes a real tap and opens its call; Back closes it, the break stays.
	var deaf := []
	var unopened := []
	var overflow := []
	var kept := true
	for k in keys:
		var row: Button = Match.call_row(self, str(k), box, true)
		var why: String = await Tap.tap(row)
		await _settle()
		if why != "":
			deaf.append("%s (%s)" % [k, why])
			continue
		var body: Control = Match.call_body(self, str(k), m, true)
		if pc:
			var pane: Node = Match.call_pane(self, box, true)
			if pane == null or str(pane.get_meta("call", "")) != str(k) or body == null or not body.is_visible_in_tree():
				unopened.append(k)
			var f := _break_fit(box)
			if f[0] > f[1] + 1.0:
				overflow.append("%s %.0f of %.0f" % [k, f[0], f[1]])
		else:
			var sheet: Node = Match.call_sheet(self, str(k), m, true)
			if sheet == null or body == null or not sheet.is_ancestor_of(body) or not body.is_visible_in_tree():
				unopened.append(k)
			kept = kept and m.call("handle_back") == true
			await _settle()
			if Match.call_sheet(self, str(k), m, true) != null or Match.coach_box(self, m, true) == null:
				kept = false
	_check(deaf.is_empty(), "Every call row takes a real tap (%s: %s)" % [tag, str(deaf)])
	_check(unopened.is_empty(), "Every row opens its own call (%s: %s)" % [tag, str(unopened)])
	if pc:
		_check(overflow.is_empty(), "Every call fits beside the list on the PC sheet, nothing scrolls (%s: %s)" % [tag, str(overflow)])
	else:
		_check(kept, "Back closes a call's sheet and keeps the break (%s)" % tag)

	# The tag: its names are their listed midfielders, who tags is there before
	# a tag is picked, and picking one moves nothing.
	await Tap.tap(tag_row)
	await _settle()
	# Loaded, not named: the autoloads are not there when this script compiles.
	var rt = load("res://scripts/sim/Ratings.gd")
	var tp: Node = Match.tag_picker(self, m, true)
	var names: Array = []
	var not_listed := []
	var pick: Button = null
	for b in (Match.tag_choices(self, tp) if tp != null else []):
		var id := str(b.name).trim_prefix("TagPickerGrid_")
		if id == "":
			continue
		names.append(db.player_display_name_by_id(id, id))
		if pick == null:
			pick = b
		var p: Dictionary = sim._on_ground(1 - me, id)
		if not p.is_empty() and not rt.positions(p).has("MID"):
			not_listed.append(names.back())
	_check(pick != null and not_listed.is_empty(), "The tag names are their listed midfielders only (%s: %s)" % [tag, str(not_listed)])
	if them == "MEL":
		# Max Gawn (a ruck in a midfield slot) and Jake Bowey (a defender with
		# midfield second) are both taggable in the sim at half time here.
		var through := []
		for p in (sim.squads[1 - me] as Object).ground:
			if sim.tag_target_ok(1 - me, str(p["id"])) and not rt.positions(p).has("MID"):
				through.append(str(p["id"]))
		var offered := through.filter(func(id): return Match.tag_choice(self, str(id), tp, true) != null)
		# Nobody who cannot play midfield is offered (with the new reading of "can
		# play midfield" there may be no such man on the ground at all).
		_check(offered.is_empty(),
				"A ruck or defender running through the middle is not among the tag names (%s: %d such, %d offered)" % [tag, through.size(), offered.size()])
		# "Other midfielder..." lists their listed midfielders not already
		# named, and is not drawn when none is left: nobody running through
		# the middle is behind it either.
		var listed_n := 0
		for r in (m.call("_roster_side", 1 - me) as Array):
			if bool(m.call("_taggable_now", sim, r)) and bool(m.call("_can_play_midfield", sim, r)):
				listed_n += 1
		var other: Button = Match.tag_other(self, tp, true)
		if other != null:
			var w_other: String = await Tap.tap(other)
			await _settle()
			var psheet: Node = Match.player_sheet(self, m, true)
			var rest: Array = Match.sheet_buttons(self, psheet) if psheet != null else []
			var stray := []
			for b in rest:
				var rid := str(b.name).trim_prefix("Sheet_")
				if through.has(rid) or Match.tag_choice(self, rid, tp, true) != null:
					stray.append(rid)
			_check(w_other == "" and other.text == "Other player…" and stray.is_empty() and rest.size() == listed_n - names.size(),
					"Other midfielder lists only their listed midfielders not already named (%s: %d listed, %d named, %d behind, off %s%s)"
					% [tag, listed_n, names.size(), rest.size(), str(stray), (", " + w_other) if w_other != "" else ""])
			m.call("handle_back")
			await _settle()
		else:
			_check(names.size() == listed_n, "With every listed midfielder named there is no Other midfielder button (%s: %d of %d)" % [tag, names.size(), listed_n])
	else:
		_check(false, "(setup) seed 2050 draws Fremantle v Melbourne (%s: drew %s)" % [tag, them])
	var uk = load("res://scripts/ui/UiKit.gd")
	var grey := []
	for grid_name in ["PlanPicker", "TagPickerGrid", "DefenceSetupPicker"]:
		var grid: Node = m.find_child(grid_name, true, false)
		var outlined := 0
		var seen := 0
		for b in (grid.get_children() if grid != null else []):
			if not (b is Button) or str(b.name).ends_with("Other"):
				continue
			seen += 1
			if (b as Button).get_theme_color("font_color") != uk.TEXT:
				grey.append("%s is not body ink" % b.name)
			if ((b as Button).get_theme_stylebox("normal") as StyleBoxFlat).border_width_left >= 2:
				outlined += 1
		if seen < 2 or outlined != 1:
			grey.append("%s: %d choices, %d outlined" % [grid_name, seen, outlined])
	_check(grey.is_empty(), "Game plan, Tag and Loose interceptor choices all read at body strength, only the chosen one outlined (%s: %s)" % [tag, str(grey)])
	var other_tagger: Button = Match.tagger_other(self, m, true)
	_check(other_tagger == null or other_tagger.text == "Other tagger…",
			"Who tags names its own list Other tagger (%s: %s)" % [tag, other_tagger.text if other_tagger != null else "-"])
	var who: Control = Match.who_tags_line(self, m, true) as Control
	var has_who := Match.tagger_picker(self, m, true) != null
	if has_who and pick != null:
		_check(who != null and who.is_visible_in_tree(), "Who tags is in the Tag call before a tag is picked (%s)" % tag)
		var scope: Node = box if pc else Match.call_sheet(self, "tag", m, true)
		var before := _visible_buttons(scope)
		# On a phone the sheet is centred, and a tag note that wraps to a second
		# line below Who tags re-centres the whole sheet: measure Who tags from
		# the sheet's own title, so only a move inside the sheet counts.
		var top: Control = null if pc or scope == null else Match.call_sheet_title(self, scope, true) as Control
		var who_y := (who.global_position.y - (top.global_position.y if top != null else 0.0)) if who != null else -1.0
		var w_pick: String = await Tap.tap(pick)
		await _settle()
		var after := _visible_buttons(scope)
		var who_y2 := (who.global_position.y - (top.global_position.y if top != null else 0.0)) if who != null else -1.0
		_check(w_pick == "" and after == before and who != null and (pc or top != null) and absf(who_y2 - who_y) < 0.5,
				"Picking a tag adds no buttons and moves nothing (%s: %d then %d buttons, Who tags at %.1f then %.1f%s)" % [tag, before, after,
				who_y, who_y2, (", " + w_pick) if w_pick != "" else ""])
		var picked_id := str(pick.name).trim_prefix("TagPickerGrid_")
		# Who tags: choose another man with a real tap.
		var other_card: Button = null
		if true:
			var w_change: String = await Tap.tap(Match.who_tags_change(self, m, true))
			await _settle()
			_check(w_change == "" and Match.call_sheet(self, "who", m, true) != null, "Change opens who tags as its own sheet (%s%s)" % [tag, (": " + w_change) if w_change != "" else ""])
		for b in Match.tagger_choices(self, Match.tagger_picker(self, m, true)):
			if str(b.name) != "TaggerPickerGrid_" and other_card == null:
				other_card = b
		var w_card: String = await Tap.tap(other_card)
		await _settle()
		var tagger_id := str(other_card.name).trim_prefix("TaggerPickerGrid_") if other_card != null else ""
		_check(m.call("handle_back") == true, "Back is handled on who tags (%s)" % tag)
		await _settle()
		_check(Match.call_sheet(self, "who", m, true) == null and (pc or Match.call_sheet(self, "tag", m, true) != null)
				and Match.coach_box(self, m, true) != null,
				"Back closes who tags and keeps the Tag call (%s)" % tag)
		var who_name: Label = Match.who_tags_name(self, m, true)
		_check(who_name != null and who_name.is_visible_in_tree() and who_name.text == db.player_display_name_by_id(tagger_id, "?"),
				"The Tag call names the man you chose (%s: %s)" % [tag, who_name.text if who_name != null else "-"])
		if not pc:
			var w_done: String = await Tap.tap(Match.call_done_button(self, Match.call_sheet(self, "tag", m, true), true))
			await _settle()
			_check(w_done == "" and Match.call_sheet(self, "tag", m, true) == null, "Done closes the Tag sheet (%s%s)" % [tag, (": " + w_done) if w_done != "" else ""])
		var said := _plain(tag_row.get_meta("answer"))
		var surname: String = db.player_display_name_by_id(picked_id, "?").get_slice(" ", 1)
		_check(w_card == "" and said.contains(surname) and said.contains(", by ") and (tag_row.get_meta("changed") as Label).visible,
				"The Tag row says who is tagged and by whom, marked changed this break (%s: %s)" % [tag, said])
		# A plan change behind its row, then Start quarter: the quarter starts with both.
		await Tap.tap(plan_row)
		await _settle()
		var new_plan := "contest" if str(m.call("_current_plan", sim)) != "contest" else "balanced"
		var w_plan: String = await Tap.tap(Match.plan_choice(self, new_plan, m, true))
		await _settle()
		if not pc:
			await Tap.tap(Match.call_done_button(self, Match.call_sheet(self, "plan", m, true), true))
			await _settle()
		_check(w_plan == "" and (plan_row.get_meta("changed") as Label).visible, "A plan picked behind its row marks the row changed (%s%s)" % [tag, (": " + w_plan) if w_plan != "" else ""])
		var w_start: String = await Tap.tap(Match.start_button(self, m, true))
		await _settle()
		var t: Dictionary = sim.tactics[me]
		_check(w_start == "" and Match.coach_box(self, m, true) == null, "Start quarter takes a real tap and closes the break (%s%s)" % [tag, (": " + w_start) if w_start != "" else ""])
		# A tag ends with its man if he goes off hurt or stops being a midfielder.
		var tag_ended := false
		for d in sim.tag_drops:
			tag_ended = tag_ended or str(d.get("id", "")) == picked_id
		for inj in sim.injuries:
			tag_ended = tag_ended or str(inj.get("id", "")) == picked_id
		_check(str(t.get("gameplan", "")) == new_plan and (str(t.get("tag_id", "")) == picked_id or (tag_ended and str(t.get("tag_id", "")) == "")) and str(t.get("tagger_id", "")) == tagger_id,
				"The quarter starts with the calls made behind the rows (%s: %s, tag %s by %s)" % [tag, str(t.get("gameplan", "")), str(t.get("tag_id", "")), str(t.get("tagger_id", ""))])
	else:
		_check(false, "(setup) a tag and a choice of tagger are on offer (%s)" % tag)
	m.queue_free()
	await _settle()


## What the break's list holds against the room it has (a break that fits does not scroll).
func _break_fit(box: Node) -> Array:
	var worst := [INF, 0.0]
	var most := -INF
	# The sheet, and on a PC each of its two sides, scrolls by itself: the one that overruns most is read.
	for sc in box.find_children("*", "ScrollContainer", true, false):
		if (sc as ScrollContainer).vertical_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED \
				or not (sc as Control).is_visible_in_tree():
			continue
		for ch in sc.get_children():
			if ch is Control and not (ch is ScrollBar):
				var over := (ch as Control).get_combined_minimum_size().y - (sc as Control).size.y
				if over > most:
					most = over
					worst = [(ch as Control).get_combined_minimum_size().y, (sc as Control).size.y]
	return worst


## The tallest page the break's sheet can show without scrolling: its overlay's
## height, less the 24 the sheet keeps clear and the sheet's own edge and footer.
func _break_most(box: Node) -> float:
	var shell := _break_shell(box)
	if shell == null:
		return 0.0
	for sc in box.find_children("*", "ScrollContainer", true, false):
		if (sc as ScrollContainer).vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
			return (box as Control).size.y - 24.0 - (shell.size.y - (sc as Control).size.y)
	return 0.0


## The break's sheet itself, edge to edge: the panel its page and its open call stand in.
func _break_shell(box: Node) -> Control:
	if not (box is Control):
		return null
	for sc in box.find_children("*", "ScrollContainer", true, false):
		if (sc as ScrollContainer).vertical_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED:
			continue
		var shell: Node = sc
		while shell != null and not (shell is PanelContainer):
			shell = shell.get_parent()
		return shell as Control
	return null


func _visible_buttons(scope: Node) -> int:
	var n := 0
	if scope != null:
		for b in scope.find_children("*", "Button", true, false):
			if (b as Button).is_visible_in_tree():
				n += 1
	return n


## What the last _tap_call did before its tap on the control itself: "row", "change",
## "back". A check that a call is one tap from the break reads it.
var _tap_steps: Array = []

## A real tap on a control wherever the break keeps it, reached as a player
## would: a choice behind its call's row (the row is tapped first), a Who tags
## card (a phone opens them from the Tag call's Change), or something on the
## break itself (a phone's open call is closed first, with Back).
func _tap_call(m: Node, c: Control) -> String:
	_tap_steps = []
	if c == null or not is_instance_valid(c):
		return "missing"
	var box: Node = Match.coach_box(self, m, true)
	var body: Node = null
	var holder: Node = null
	var up: Node = c
	while up != null and up != m:
		if body == null and str(up.name).begins_with("CallBody_"):
			body = up
		if holder == null and str(up.name).begins_with("CallSheet_"):
			holder = up
		up = up.get_parent()
	var who: Node = Match.tagger_picker(self, m, true)
	var change: Button = Match.who_tags_change(self, m, true)
	if who != null and who.is_ancestor_of(c) and not c.is_visible_in_tree() and change != null:
		var w_change: String = await _tap_call(m, change)
		await _settle()
		_tap_steps.append("change")
		return ("Change: " + w_change) if w_change != "" else await Tap.tap(c)
	if holder != null or (box != null and box.is_ancestor_of(c)):
		for i in range(4):
			var sheets: Array = Match.call_sheets(self, m).filter(
					func(n): return not (n as Node).is_queued_for_deletion())
			if sheets.is_empty() or sheets.back() == holder:
				break
			m.call("handle_back")
			_tap_steps.append("back")
			await _settle()
	if body != null and not c.is_visible_in_tree():
		var row: Button = Match.call_row(self, str(body.name).trim_prefix("CallBody_"), m, true)
		var w_row: String = await Tap.tap(row)
		_tap_steps.append("row")
		await _settle()
		if w_row != "":
			return "row: " + w_row
	var w_job: String = await Match.open_job_of(self, c, m)
	if w_job != "":
		return "job: " + w_job
	return await Tap.tap(c)


## From quarter time on a call's controls sit behind its row: open the call
## that holds `c` with a real tap on its row, as a player would.
func _open_call_of(m: Node, c: Node) -> void:
	var up: Node = c
	while up != null and not str(up.name).begins_with("CallBody_"):
		up = up.get_parent()
	if up == null:
		return
	if (up as Control).is_visible_in_tree():
		await Match.open_job_of(self, c, m)
		return
	var row: Button = Match.call_row(self, str(up.name).trim_prefix("CallBody_"), m, true)
	if row != null:
		await Tap.tap(row)
		await _settle()
	# Play through shows one job at a time: its tab too.
	await Match.open_job_of(self, c, m)


## Every club's two hand-picked inks (director, 2026-10-13: hand-picked, clash
## swap): each reads as text on the page and on a panel (4.5:1); no two clubs'
## first inks are closer than 8 in CIE76 Lab (a clear difference side by side;
## the two reds and two blues that are nearest sit at 8.8 and 9.9); and on a
## screen with both clubs, every pairing in both orders keeps the home ink and
## gives two inks at least 25 apart, so two sides are never near-identical.
## A red ink carries its bar and crest only: the name is plain TEXT.
func _test_club_ink_all() -> void:
	var uk = load("res://scripts/ui/UiKit.gd")
	var db = root.get_node("GameDB")
	var bad := []
	var codes: Array = db.clubs.keys()
	codes.sort()
	for code in codes:
		var c := str(code)
		for ink in [uk.club_ink(c), uk.club_ink_second(c)]:
			if uk.contrast(ink, uk.BG) < 4.5 or uk.contrast(ink, uk.PANEL) < 4.5:
				bad.append("%s ink %s contrast %.1f" % [c, (ink as Color).to_html(false), minf(uk.contrast(ink, uk.BG), uk.contrast(ink, uk.PANEL))])
	_check(codes.size() >= 18 and bad.is_empty(), "All %d clubs' two inks read on the page and a panel (%s)" % [codes.size(), str(bad)])
	var near := []
	for i in range(codes.size()):
		for j in range(i + 1, codes.size()):
			var a: String = codes[i]
			var b: String = codes[j]
			if a == "COL" or b == "COL":
				continue
			var d: float = uk.colour_distance(uk.club_ink(a), uk.club_ink(b))
			if d < 8.0:
				near.append("%s/%s %.1f" % [a, b, d])
	_check(near.is_empty(), "No two clubs' first inks are near-identical (%s)" % str(near))
	var pairs := 0
	var alike := []
	for h in codes:
		for a in codes:
			if h == a:
				continue
			pairs += 1
			var pr: Array = uk.club_ink_pair(str(h), str(a))
			if pr[0] != uk.club_ink(str(h)):
				alike.append("%s keeps its ink v %s" % [h, a])
			var d2: float = uk.colour_distance(pr[0], pr[1])
			if d2 < 25.0:
				alike.append("%s v %s %.1f" % [h, a, d2])
	_check(pairs >= 18 * 17 and alike.is_empty(), "Every pairing (%d, home and away) shows two inks 25 or more apart (%s)" % [pairs, str(alike)])
	var reds := ["ESS", "GCS", "MEL", "STK", "SYD"]
	var red_bad := []
	for code in codes:
		var c := str(code)
		var nm: Color = uk.club_name_colour(uk.club_ink(c))
		if reds.has(c) != (nm == uk.TEXT) and c != "COL":
			red_bad.append("%s name %s" % [c, nm.to_html(false)])
	_check(red_bad.is_empty(), "A red-ink club's name is plain TEXT, every other club's name is its ink (Adelaide's is gold since 2026-10-14) (%s)" % str(red_bad))
	# Part 1: name markup, every club in turn.
	var ni = load("res://scripts/ui/NameInk.gd")
	var markup_bad := []
	var reds_seen := 0
	for code in codes:
		var c2 := str(code)
		var squad: Array = db.club_list(c2)
		if squad.is_empty():
			continue  # an expansion club with no list in this fixture: nothing to check
		reds_seen += 1 if reds.has(c2) else 0
		var who: String = db.player_display_name(squad[0])
		var bb: String = ni.markup(who, ni.from_clubs([c2]))
		# A player's name in running text is in his club's ink, red clubs included
		# (rulings: "Every name in running text is in club ink (UiKit.club_ink, never
		# club_name_colour)"; row 174, "sanders uncoloured?"). Headings stay white.
		var shown := "[color=#%s]" % uk.club_ink(c2).to_html(false)
		var white := "[color=#%s]" % uk.TEXT.to_html(false)
		if not bb.contains(shown) or (reds.has(c2) and bb.contains(white)):
			markup_bad.append("%s %s" % [c2, bb])
	_check(markup_bad.is_empty() and reds_seen == reds.size(), "Every club's player name markup is in its club's ink, a red club's red, never white (%s, %d red clubs checked)" % [str(markup_bad), reds_seen])
	# Part 2 (no screen script paints a name label in a raw club ink) is a static lint now:
	# tools/lint/screens.py check_raw_club_ink.


## The fullest PC break we know (director, 2026-10-11): quarter time, their
## loose defender to answer, at 1280x720 - every call in view, nothing
## scrolls, and Match stats sits with the actions. The break opens over the
## oval (director, 2026-11-12), so Best so far is one tap from the heading.
func _test_pc_break_worst_case(club := "COL") -> void:
	var db = root.get_node("GameDB")
	var Mu = load("res://scripts/sim/Matchups.gd")
	_state.reset()
	_state.start_season(club, db.club_list(club))
	root.size = Vector2i(1280, 720)
	_check(_state.prepare_interactive_match(), "A live match is prepared for the fullest PC break (%s)" % club)
	var sim = _state.pending_sim
	var me := int(sim.moment_side)
	var spare: Dictionary = Mu.best_interceptor((sim.squads[1 - me] as Object).ground, 0.0)
	sim.set_interceptor(1 - me, str(spare.get("id", "")), false)
	# Your own loose man too: from quarter time the break carries his tally
	# ("N intercepts so far"), the fullest the third column gets.
	# The defender with the longest name, and a double-figure tally: the line
	# that wraps in a narrow column.
	var mine: Dictionary = {}
	for q in (sim.squads[me] as Object).ground:
		if str(q["role"]) == "DEF" and (mine.is_empty() or db.player_display_name(q).length() > db.player_display_name(mine).length()):
			mine = q
	# Your own call, so the assistant keeps him loose at quarter time.
	sim.coach_interceptor(me, str(mine.get("id", "")))
	sim.run_quarter()
	(sim.player_stats.get(str(mine["id"]), {}) as Dictionary)["intercepts"] = 12.0
	if not sim.player_stats.has(str(mine["id"])):
		sim.player_stats[str(mine["id"])] = {"intercepts": 12.0}
	sim.set_interceptor(1 - me, str(spare.get("id", "")), true)
	var m: Control = load("res://scenes/MatchScene.tscn").instantiate()
	root.add_child(m)
	await _settle()
	var box: Node = Match.coach_box(self, m, true)
	_check(box != null and Match.loose_tally(self, box, true) != null, "(setup) your loose man's tally is on the break")
	_check(box != null and Match.best_so_far(self, box, true) != null, "Best so far is on the fullest PC break (%s)" % club)
	# One line a call (director, 2026-10-14): the quarter and Best so far, the
	# rows, and the chosen call beside them. Whichever call is open, the sheet
	# fits 1280x720 with room to spare and never changes height.
	await _settle()
	var bc: Control = Match.break_columns(self, box, true) if box != null else null
	_check(bc != null and box.has_meta("one_line") and Match.defence_choice(self, "cover", box, true) != null,
			"Quarter time on a PC is the one-line break, with their loose man to cover (%s)" % club)
	# The page and the open call each have a side of the sheet, and a room of their own.
	var worst := 0.0
	var room := 0.0
	var left_over := INF
	var tall := []
	var heights := {}
	for r in (Match.call_rows(self, box) if box != null else []):
		var w_row: String = await Tap.tap(r)
		await _settle()
		var f := _break_fit(box)
		room = f[1]
		worst = maxf(worst, f[0])
		left_over = minf(left_over, f[1] - f[0])
		heights[snappedf(_break_shell(box).size.y, 1.0)] = true
		if w_row != "" or f[0] > f[1] + 1.0:
			tall.append("%s %.0f of %.0f %s" % [r.name, f[0], f[1], w_row])
	_check(tall.is_empty() and room > 0.0, "Quarter time with both loose men and your tally fits 1280x720 whichever call is open (%s: %s)" % [club, str(tall)])
	# The most the sheet may give its body: the oval's height less the sheet's
	# own margin (UiKit.modal_box keeps 24) and its edge and footer.
	var most := _break_most(box)
	print("PC BREAK %s worst %.0f most %.0f oval %s" % [club, worst, most, str((m.get("_pitch") as Control).get_global_rect())])
	# The break docked over the oval at 1280x720 has 652 px for its page (the oval's 700 less the
	# sheet's margin and edge: the way on stands under the open call, 2026-12-23; it was 604 with a
	# footer across the sheet). Each side is asked for its spare against its own room.
	_check(absf(most - 652.0) < 1.0 and left_over >= 6.0, "...with at least 6 px to spare (%s: %.0f left; the sheet gives its page %.0f of 652)" % [club, left_over, most])
	var page_now: Control = Match.break_page(self, box, true) if box != null else null
	if page_now != null:
		print("PC PAGE %s quarter and legs column %.0f high, %.0f wide" % [club, page_now.get_combined_minimum_size().y, page_now.size.x])
	_check(heights.size() == 1, "Choosing another call never changes the sheet's height (%s: %s)" % [club, str(heights.keys())])
	# The legs line stays beside the quarter it describes; Best so far is one
	# real tap from the quarter's heading, and opens over the oval like the break.
	var legs: Control = Match.legs_view(self, box, true) if box != null else null
	var page: Node = Match.break_page(self, box, true) if box != null else null
	var best_open: Button = Match.best_so_far_open(self, box, true) if box != null else null
	_check(legs != null and page != null and page.is_ancestor_of(legs) and legs.is_visible_in_tree()
			and best_open != null and best_open.is_visible_in_tree(),
			"The legs line and the way to Best so far sit with the quarter, in view (%s)" % club)
	var w_best: String = await Tap.tap(best_open)
	await _settle()
	var best_sheet: Control = Match.call_sheet(self, "best", m, true)
	var best_blk: Control = Match.best_so_far(self, best_sheet, true) if best_sheet != null else null
	var oval: Rect2 = (m.get("_pitch") as Control).get_global_rect()
	_check(w_best == "" and best_blk != null and best_blk.is_visible_in_tree()
			and best_sheet.get_global_rect().grow(2.0).encloses(oval) and oval.grow(2.0).encloses(best_sheet.get_global_rect()),
			"A real tap opens Best so far over the oval, the score and the feed still beside it (%s: %s)" % [club, w_best])
	# What Best so far would need under the legs line, against the room the break has left.
	print("PC BEST %s block %.0f high, %.0f wide in its sheet; break body %.0f of %.0f" % [club,
			best_blk.get_combined_minimum_size().y if best_blk != null else -1.0,
			best_blk.size.x if best_blk != null else -1.0, worst, most])
	_check(m.call("handle_back") == true, "Back closes Best so far (%s)" % club)
	await _settle()
	_check(Match.call_sheet(self, "best", m, true) == null and Match.coach_box(self, m, true) != null,
			"...and keeps the break (%s)" % club)
	var stats: Button = Match.break_stats(self, box, true) if box != null else null
	var w: String = await Tap.tap(stats)
	_check(w == "" and Match.break_stats_sheet(self, m, true) != null, "Match stats opens from the actions row with a real tap (%s)" % w)
	m.queue_free()
	await _settle()
## Defensive set-up (director, 2026-11-03: Defensive forward and Loose
## interceptor are one call): the question, the shapes, your loose man's
## intercepts so far (his match stat in the sim; no loose man, no line), and
## a real tap on a shape names the men a coach would send. Real taps.
func _test_loose_interceptor(sz: Vector2i) -> void:
	var tag := "%dx%d" % [sz.x, sz.y]
	var db = root.get_node("GameDB")
	var notes = load("res://scripts/ui/match/MatchNotes.gd")
	var Mu = load("res://scripts/sim/Matchups.gd")
	for named in [true, false]:
		_state.reset()
		_state.start_season("COL", db.club_list("COL"))
		root.size = sz
		_check(_state.prepare_interactive_match(), "A live match is prepared for the defensive set-up (%s)" % tag)
		var sim = _state.pending_sim
		var me := int(sim.moment_side)
		var loose: Dictionary = Mu.best_interceptor((sim.squads[me] as Object).ground, 0.0) if named else {}
		sim.coach_interceptor(me, str(loose.get("id", "")))
		sim.run_quarter()
		var m: Control = load("res://scenes/MatchScene.tscn").instantiate()
		root.add_child(m)
		await _settle()
		var box: Node = Match.coach_box(self, m, true)
		var block: Node = Match.defence_block(self, box, true) if box != null else null
		_check(block != null, "Quarter time shows the Defensive set-up call (%s, named %s)" % [tag, named])
		if block == null:
			m.queue_free()
			await _settle()
			continue
		await _open_call_of(m, block)
		var ask: Label = Match.defence_question(self, block, true)
		_check(ask != null and ask.text == notes.defence_question(), "The call asks how you set up behind the ball (%s)" % tag)
		var tally: Control = Match.loose_tally(self, block, true)
		var id := str(sim.interceptor[me])
		if not named:
			_check(id == "" and tally == null, "With no loose man there is no intercepts line (%s: %s)" % [tag, id])
		else:
			var n: int = sim.intercepts_since_call(me)
			var who: String = db.player_display_name_by_id(id, "")
			_check(tally != null and _plain(tally) == notes.loose_tally_line(who, n),
					"The line says his intercepts since the call, %d (%s: %s)" % [n, tag, _plain(tally) if tally else "-"])
		var note: Label = Match.defence_note(self, block, true)
		var man_b: Button = Match.defence_choice(self, "man", block, true)
		var w: String = await Tap.tap(man_b)
		await _settle()
		_check(w == "" and note != null and note.text == notes.defence_setup_line("man", "", "", ""),
				"Man on man: every defender on his man (%s: %s)" % [tag, w])
		var loose_b: Button = Match.defence_choice(self, "loose", block, true)
		_check(loose_b != null, "A loose defender is on offer (%s)" % tag)
		if loose_b != null:
			await _open_call_of(m, block)
			var lw: String = await Tap.tap(loose_b)
			await _settle()
			_check(lw == "", "The loose shape takes a real tap (%s: %s)" % [tag, lw])
			var done: Node = Match.call_done_button(self, m, true)
			if done != null and (done as Control).is_visible_in_tree():
				await Tap.tap(done)
				await _settle()
			_check(note.text.contains("sits loose for high balls"), "The loose shape names who plays loose (%s: %s)" % [tag, note.text])
			# The man a coach would pick is read from the ground at the break: the
			# quarter Start plays can interchange him off before the check.
			var want := id if named else str((Mu.interceptor_candidates((sim.squads[me].ground as Array).filter(func(p): return str(p["role"]) == "DEF"))[0] as Dictionary)["id"])
			var gw: String = await Tap.tap(Match.start_button(self, box, true))
			await _settle()
			_check(gw == "" and str(sim.interceptor[me]) == want,
					"Start sends the loose man a coach would pick (%s: %s v %s)" % [tag, str(sim.interceptor[me]), want])
		m.queue_free()
		await _settle()


## A live match is not saved: a career saved and loaded mid-match comes back
## with no match and no tag, so no stale target can survive a load.
## The midfield pillar from another line (director, 2026-12-02: "Yes, move him in",
## "You choose him"), with real taps: Pickett (a forward who also plays midfield)
## picked as the pillar at quarter time asks who goes forward; the note says the
## call waits until a midfielder is tapped; Start makes the switch.
func _test_pillar_swap_tap() -> void:
	var db = root.get_node("GameDB")
	_state.reset()
	_state.replay_seed = SUITE_SEED
	_state.start_season("MEL", db.club_list("MEL"))
	root.size = Vector2i(390, 844)
	_check(_state.prepare_interactive_match(), "A live match is prepared for the pillar switch")
	var sim = _state.pending_sim
	var me := int(sim.moment_side)
	sim.run_quarter()
	var pid := ""
	for p in (sim.squads[me] as Object).ground:
		if str(p.get("real_name", "")) == "Kysaiah Pickett":
			pid = str(p["id"])
	_check(pid != "" and str(sim._on_ground(me, pid)["role"]) == "FWD", "(setup) Pickett is on the ground up forward at quarter time")
	if pid == "":
		return
	var t: Dictionary = (sim.tactics[me] as Dictionary).duplicate()
	t["focus_mid"] = pid
	sim.set_tactics(me, t)
	var m: Control = load("res://scenes/MatchScene.tscn").instantiate()
	root.add_child(m)
	await _settle()
	var swap_box: Control = Match.focus_swap(self, m, true)
	await _open_call_of(m, swap_box)
	var note: Label = Match.focus_note(self, "focus_mid", m, true)
	_check(swap_box != null and swap_box.is_visible_in_tree() and _text(swap_box).contains("Who goes forward?"),
			"Pickett as the midfield pillar asks who goes forward")
	_check(note != null and note.is_visible_in_tree(), "Until a midfielder is tapped the note says the call waits")
	var pick: Button = null
	if swap_box != null:
		for b in Match.focus_swap_choices(self, swap_box):
			if str(b.name) != "FocusSwapPickerGrid_" and pick == null:
				pick = b
	_check(pick != null, "The question offers a midfielder")
	if pick == null:
		m.queue_free()
		await _settle()
		return
	var oid := str(pick.name).trim_prefix("FocusSwapPickerGrid_")
	var why: String = await Tap.tap(pick)
	await _settle()
	_check(why == "" and note != null and not note.is_visible_in_tree(),
			"A finger's tap names the midfielder and the waits note goes (%s)" % why)
	# Done closes the call's sheet; Start is on the break under it.
	var done: Node = Match.call_done_button(self, m, true)
	if done != null and (done as Control).is_visible_in_tree():
		await Tap.tap(done)
		await _settle()
	var start: Button = Match.start_button(self, m, true)
	var why_s: String = (await Tap.tap(start)) if start != null else "no Start"
	await _settle()
	# The quarter may be under way by now (rotations), so the log says who moved.
	var sw: Array = (sim.events as Array).filter(func(e): return str(e.get("kind", "")) == "switch")
	_check(why_s == "" and sw.size() == 1 and str(sw[0].get("player_id", "")) == pid and str(sw[0].get("other_id", "")) == oid
			and str(sw[0].get("text", "")).contains("to the midfield") and str(sw[0].get("text", "")).ends_with("forward"),
			"Start makes the switch: Pickett into the midfield, the midfielder tapped forward (%s: %s)"
			% [why_s, str(sw[0].get("text", "")) if sw.size() == 1 else "%d switches" % sw.size()])
	m.queue_free()
	await _settle()


## A loose man moved into the midfield as the pillar (director, 2026-12-02: "Best
## defender takes it", "At the switch", "Bazzo keeps it"): West Coast's Reuben Ginbey,
## loose and a midfielder too. The best interceptor left in defence takes the job at
## once, still the coach's call; at the next break the sheet names him, not Ginbey, and
## a real tap on Start keeps him loose; Ginbey in the midfield gets no loose man's lift.
func _test_loose_man_moved_to_midfield() -> void:
	var db = root.get_node("GameDB")
	_state.reset()
	_state.replay_seed = SUITE_SEED
	_state.start_season("WCE", db.club_list("WCE"))
	root.size = Vector2i(390, 844)
	_check(_state.prepare_interactive_match(), "A live match is prepared for the loose man moved")
	var sim = _state.pending_sim
	var me := int(sim.moment_side)
	var gid := ""
	for p in (sim.squads[me] as Object).ground:
		if str(p.get("real_name", "")) == "Reuben Ginbey":
			gid = str(p["id"])
	if gid == "":
		_check(false, "(setup) Ginbey is in West Coast's side")
		return
	# Named loose by the coach himself, so the assistant doesn't re-pick at the breaks.
	sim.coach_interceptor(me, gid)
	_check(str(sim.interceptor[me]) == gid, "(setup) Ginbey is West Coast's loose man, the coach's call")
	var swap := ""
	for p in (sim.squads[me] as Object).ground:
		if str(p["role"]) == "MID" and not load("res://scripts/sim/Traits.gd").plays(p, "RUCK"):
			swap = str(p["id"])
			break
	var t: Dictionary = (sim.tactics[me] as Dictionary).duplicate()
	t["focus_mid"] = gid
	t["focus_mid_swap"] = swap
	sim.set_tactics(me, t)
	var bid := str(sim.interceptor[me])
	_check(str(sim._on_ground(me, gid).get("role", "")) == "MID" and bid != gid
			and str(sim._roaming_interceptor(me).get("id", "")) == bid,
			"Ginbey in the midfield plays no loose man's role: the loose man is %s from the first bounce" % db.player_display_name_by_id(bid, "nobody"))
	_check(db.player_display_name_by_id(bid, "") == "Rhett Bazzo" and bid == sim.loose_stand_in(me)
			and bool(sim._own[me]["interceptor"]),
			"The best interceptor left in defence (Bazzo, under the assistant's usual bar) takes it, still the coach's call")
	sim.run_quarter()
	var m: Control = load("res://scenes/MatchScene.tscn").instantiate()
	root.add_child(m)
	await _settle()
	var dnote: Label = Match.defence_note(self, m, true)
	var said := dnote.text if dnote != null else ""
	_check(not said.contains("Ginbey") and said.contains(db.player_display_name_by_id(bid, "?")),
			"Quarter time names the best defender as loose, not Ginbey (%s)" % said)
	var start: Button = Match.start_button(self, m, true)
	await _open_call_of(m, start)
	var why: String = (await Tap.tap(start)) if start != null else "no Start"
	await _settle()
	_check(why == "" and str(sim.interceptor[me]) == bid, "Start keeps him the loose man (%s: %s)" % [why, str(sim.interceptor[me])])
	var bar: Control = Match.setup_line(self, m, true)
	var shown: String = (bar as RichTextLabel).get_parsed_text() if bar is RichTextLabel else (str(bar.get("text")) if bar != null else "")
	var surname: String = db.player_display_name_by_id(bid, "?").split(" ")[-1]
	var named := false
	for bit in shown.split("·"):
		named = named or (bit.contains(surname) and bit.contains("loose behind the ball"))
	_check(named,
			"The set-up bar names him loose (%s)" % shown)
	m.queue_free()
	await _settle()


func _test_tag_not_saved() -> void:
	var db = root.get_node("GameDB")
	_state.reset()
	_state.start_season("COL", db.club_list("COL"))
	_check(_state.prepare_interactive_match(), "A live match is prepared for the save check")
	var sim = _state.pending_sim
	var me := int(sim.moment_side)
	var mid_id := ""
	for p in sim.squads[1 - me].ground:
		if sim.tag_target_ok(1 - me, str(p["id"])):
			mid_id = str(p["id"])
			break
	sim.set_tactics(me, {"gameplan": "balanced", "tag_id": mid_id})
	_check(str((sim.tactics[me] as Dictionary).get("tag_id", "")) == mid_id, "(setup) a tag is in force")
	_check(_state.save_career(), "The career saves")
	_check(_state.load_career(), "The career loads")
	_check(_state.pending_sim == null, "A load brings back no live match, so no tag survives it")
	_check(_state.prepare_interactive_match() and str((_state.pending_sim.tactics[_state.pending_sim.moment_side] as Dictionary).get("tag_id", "")) == "",
			"A match prepared after the load starts with no tag")


## How it's going for your forward on their loose man, under the Defensive
## set-up call from quarter time on, from the sim's numbers.
func _test_df_how_its_going(sz: Vector2i) -> void:
	var tag := "%dx%d" % [sz.x, sz.y]
	var db = root.get_node("GameDB")
	var Mu = load("res://scripts/sim/Matchups.gd")
	var Notes = load("res://scripts/ui/match/MatchNotes.gd")
	for q_done in [0, 2]:
		_state.reset()
		_state.replay_seed = SUITE_SEED
		_state.start_season("MEL", db.club_list("MEL"))
		root.size = sz
		if not _state.prepare_interactive_match():
			_check(false, "A live match is prepared for How it's going (%s)" % tag)
			return
		var sim = _state.pending_sim
		var me := int(sim.moment_side)
		for i in range(q_done):
			sim.run_quarter()
		var spare: Dictionary = sim._roaming_interceptor(1 - me)
		if spare.is_empty():
			spare = Mu.best_interceptor((sim.squads[1 - me] as Object).ground, 0.0)
			sim.set_interceptor(1 - me, str(spare.get("id", "")), false)
		var df: Dictionary = Mu.minder_candidates((sim.squads[me] as Object).ground)[0]
		var t: Dictionary = (sim.tactics[me] as Dictionary).duplicate()
		t["spare_accountable"] = true
		t["spare_minder_id"] = str(df["id"])
		sim.set_tactics(me, t)
		var m: Control = load("res://scenes/MatchScene.tscn").instantiate()
		root.add_child(m)
		await _settle()
		var row: Button = Match.call_row(self, "def", m, true)
		var why: String = await Tap.tap(row)
		await _settle()
		var how: Node = Match.how_its_going(self, m, true)
		if q_done == 0:
			_check(how == null, "No How it's going before the first bounce (%s)" % tag)
		else:
			var res: Dictionary = sim.result()
			var d: Dictionary = Notes.df_duel(res, str(df["id"]), str(spare["id"]))
			var lines: Array = Notes.df_duel_lines(d, Notes._pname(str(df["id"])).split(" ", false, 1)[-1],
					Notes._pname(str(spare["id"])).split(" ", false, 1)[-1])
			var shown := _text(how) if how != null else ""
			_check(why == "" and how != null and how.is_visible_in_tree() and shown.contains(str(lines[1]))
					and shown.contains(str(lines[0])) and shown.contains(str(d["df_rating"])) and shown.contains(str(d["roamer_rating"])),
					"A tap on Defensive set-up shows How it's going from the sim's numbers (%s: %s | %s)" % [tag, why, shown])
		m.queue_free()
		await _settle()


## Defensive set-up, the cover shapes (director, 2026-11-03): with their
## loose man up, "Cover their loose man" sends the forward a coach would
## (Matchups.minder_candidates' first) and the note names both men; with no
## loose man of theirs, no cover shape is offered. Real taps; nothing cut off.
func _test_minder_cards(sz: Vector2i) -> void:
	var tag := "%dx%d" % [sz.x, sz.y]
	var db = root.get_node("GameDB")
	_state.reset()
	_state.start_season("COL", db.club_list("COL"))
	root.size = sz
	_check(_state.prepare_interactive_match(), "A live match is prepared for the cover shape (%s)" % tag)
	var sim = _state.pending_sim
	var me := int(sim.moment_side)
	var Mu = load("res://scripts/sim/Matchups.gd")
	var spare: Dictionary = Mu.best_interceptor((sim.squads[1 - me] as Object).ground, 0.0)
	sim.set_interceptor(1 - me, str(spare.get("id", "")), false)
	var m: Control = load("res://scenes/MatchScene.tscn").instantiate()
	root.add_child(m)
	await _settle()
	var box: Node = Match.coach_box(self, m, true)
	var block: Node = Match.defence_block(self, box, true) if box != null else null
	_check(block != null and Match.minder_block(self, box, true) == null and Match.loose_block(self, box, true) == null,
			"One Defensive set-up block, no separate defensive forward or loose interceptor (%s)" % tag)
	if block == null:
		m.queue_free()
		await _settle()
		return
	await _open_call_of(m, block)
	var cover: Button = Match.defence_choice(self, "cover", block, true)
	_check(cover != null and Match.defence_choice(self, "both", block, true) != null,
			"With their loose man up, the cover shapes are offered (%s)" % tag)
	if cover == null:
		m.queue_free()
		await _settle()
		return
	var why: String = await _tap_call(m, cover)
	await _settle()
	var fwd: Dictionary = Mu.minder_candidates((sim.squads[me] as Object).ground)[0]
	var note: Label = Match.defence_note(self, block, true)
	_check(why == "" and note != null and note.text.contains(db.player_display_name(fwd)) and note.text.contains(db.player_display_name(spare)),
			"Cover names the forward sent and their loose man (%s: %s)" % [tag, note.text if note else "-"])
	var bad := []
	for l in block.find_children("*", "Label", true, false):
		if l.is_visible_in_tree() and l.size.y + 1.0 < l.get_combined_minimum_size().y:
			bad.append(l.text)
	_check(bad.is_empty(), "No line of the call is cut off (%s: %s)" % [tag, str(bad)])
	await _tap_call(m, Match.start_button(self, box, true))
	await _settle()
	var tactics: Dictionary = sim.tactics[me]
	_check(bool(tactics.get("spare_accountable", false)) and str(tactics.get("spare_minder_id", "")) == str(fwd["id"])
			and str(sim.interceptor[me]) == "",
			"Cover sends that forward and no loose man of ours (%s)" % tag)
	if is_instance_valid(m):
		m.queue_free()
	await _settle()


func _text(node: Node) -> String:
	if node == null:
		return ""
	var out := ""
	for n in node.find_children("*", "Control", true, false):
		if n is Label or n is RichTextLabel:
			out += _plain(n) + "\n"
	return out


## The late centre-bounce call opens on a close-up of that stoppage
## (ARD-M8-007): only the players at the bounce, from this match, freezing
## before the call; the lines under it are MatchSim's own numbers; the call
## is MatchSim's and closes back to the match view.
func _test_bounce_close_up() -> void:
	var sz := Vector2i(360, 740)
	var db = root.get_node("GameDB")
	_state.reset()
	_state.start_season("COL", db.club_list("COL"))
	root.size = sz
	_check(_state.prepare_interactive_match(), "A live match is prepared (bounce close-up)")
	var m: Control = load("res://scenes/MatchScene.tscn").instantiate()
	root.add_child(m)
	await _settle()
	var start: Button = Match.start_button(self, m, true)
	start.emit_signal("pressed")
	await _settle()
	var pitch = m.get("_pitch")
	pitch.pause()
	var sim = _state.pending_sim
	var me := int(m.get("_my_side"))
	var them := 1 - me
	# A tight last quarter at a centre bounce, as MatchSim would reach it.
	sim.pending_moment = {}
	sim.moment_side = me
	sim.current_quarter = 4
	sim.current_minute = 106
	sim.at_centre = true
	sim.set("_moments_this_q", 0)
	sim.set("_last_moment_chain", -1000)
	sim.set("_run", [0, 0])
	for side in range(2):
		(sim.team_stats[side] as Dictionary)["goals"] = 9.0 + side
		(sim.team_stats[side] as Dictionary)["behinds"] = 8.0
	(sim.team_stats[me] as Dictionary)["clearances"] = 5.0
	(sim.team_stats[them] as Dictionary)["clearances"] = 12.0
	var their_mids: Array = sim.squads[them].ground.filter(
			func(p): return str(p["role"]) == "MID")
	for side in range(2):
		for p in sim.squads[side].ground:
			sim.energy[str(p["id"])] = 90.0
	for p in their_mids:
		sim.energy[str(p["id"])] = 30.0
	_check(sim.call("_boundary_moment") and str(sim.pending_moment.get("kind", "")) == "bounce",
			"MatchSim asks the late centre-bounce call (%s)" % str(sim.pending_moment.get("kind", "-")))
	m.call("_show_moment")
	await _settle()
	var card = Match.moment_card(self, m, true)
	var vig = Match.stoppage_vignette(self, m, true)
	_check(card != null and vig != null, "The call opens on the close-up of the bounce")
	if card == null or vig == null:
		m.queue_free()
		return
	var viewport := Rect2(Vector2.ZERO, Vector2(sz))
	_check(vig.size.y >= 220.0 and viewport.encloses(vig.get_global_rect()),
			"The close-up fills the top of a phone (%s)" % str(vig.get_global_rect()))
	# Only the stoppage: both rucks, the centre-square mids and the wings.
	var tokens: Array = vig.tokens
	var sides := {}
	var names_ok := true
	for t in tokens:
		sides[int(t["side"])] = true
		var found := false
		for p in sim.squads[int(t["side"])].ground:
			if int(p["num"]) == int(t["num"]) and db.player_display_name(p).ends_with(str(t["name"])):
				found = true
		names_ok = names_ok and found
	_check(tokens.size() >= 6 and tokens.size() <= 8 and sides.size() == 2,
			"Only the players at the bounce, both sides (%d)" % tokens.size())
	_check(names_ok, "Every player in the close-up is on the ground in this match")
	_check(tokens.filter(func(t): return str(t["slot"]) == "R").size() == 2, "Both rucks are at the bounce")
	# The players at the bounce are MatchSim's own: its ruck contestant and centre-bounce attendees.
	_check(_bounce_matches_sim(vig.tokens, sim), "The close-up shows MatchSim's rucks and centre-bounce mids")
	var looks_ok := true
	for t in vig.tokens:
		for p in sim.squads[int(t["side"])].ground:
			if str(p["id"]) == str(t["id"]):
				looks_ok = looks_ok and t["look"] == db.figure_look(p)
	_check(looks_ok, "Each player in the scene wears his own look")
	# The resting-ruck case: a midfielder stands in the ruck spot while the ruckman rests
	# up forward. MatchSim sends the ruckman up, so the scene must show him taking the tap.
	var before_at: Dictionary = sim.bounce_attendees(them)
	var resting: Dictionary = before_at["ruck"]
	var stand_in = null
	for p in before_at["mids"]:
		if not sim._is_ruckman(p) and stand_in == null:
			stand_in = p      # one of the inside mids steps into the ruck spot
	if not resting.is_empty() and stand_in != null:
		var saved := [str(resting["role"]), resting.get("own_role", null), str(stand_in["role"]),
				stand_in.get("own_role", null)]
		resting["own_role"] = "RUCK"     # a listed ruckman, resting up forward
		resting["role"] = "FWD"
		# He keeps his own position in the ruck spot, as the game's re-slotting does
		# (Ratings._for_slot): without it the slot would make him a ruckman.
		stand_in["own_role"] = str(stand_in.get("own_role", stand_in["role"]))
		stand_in["role"] = "RUCK"
		vig.setup(sim, me, "")
		var tapper: Array = (vig.tokens as Array).filter(
				func(t): return int(t["side"]) == them and str(t["slot"]) == "R")
		var tapper_is_ruckman := false
		for p in sim.squads[them].ground:
			if not tapper.is_empty() and str(p["id"]) == str(tapper[0]["id"]):
				tapper_is_ruckman = sim._is_ruckman(p)
		_check(tapper.size() == 1 and str(tapper[0]["id"]) != str(stand_in["id"]) and tapper_is_ruckman
				and _bounce_matches_sim(vig.tokens, sim),
				"A midfielder in the ruck spot doesn't take the tap: a ruckman does, as in MatchSim")
		resting["role"] = saved[0]
		if saved[1] == null:
			resting.erase("own_role")
		else:
			resting["own_role"] = saved[1]
		stand_in["role"] = saved[2]
		if saved[3] == null:
			stand_in.erase("own_role")
		else:
			stand_in["own_role"] = saved[3]
		vig.setup(sim, me, "")
	else:
		_check(false, "The resting-ruck case can be staged (a ruck and an inside mid at the bounce)")
	# The players are the pre-rendered figures, each side in its own club's colours.
	var mat := vig.material as ShaderMaterial
	var kits: Array = Array(mat.get_shader_parameter("kit_base")) if mat != null else []
	var designs: Array = Array(mat.get_shader_parameter("kit_design")) if mat != null else []
	var mine: Dictionary = db.club_guernsey(str(sim.squads[me].code))
	var theirs: Dictionary = db.club_guernsey(str(sim.squads[them].code))
	_check(kits.size() == 4 and kits[me] == mine["base"] and kits[them] == theirs["base"]
			and int(designs[me]) == db.GUERNSEY_DESIGNS.find(mine["design"])
			and int(designs[them]) == db.GUERNSEY_DESIGNS.find(theirs["design"]),
			"The players are drawn as figures in both clubs' guernseys")
	# Every club's guernsey names a design the figures can wear, and every colour in it
	# is one of the club's own (p, s, a) or written out (#RRGGBB).
	var guernseys_ok := true
	for code in db.clubs:
		var row: String = str(db.clubs[code].get("guernsey", ""))
		var parts := row.split(":")
		var slots := parts[1].split("/") if parts.size() > 1 else PackedStringArray()
		var colours_ok := slots.size() >= 3 and slots.size() <= 4
		for token in slots:
			colours_ok = colours_ok and (token in ["p", "s", "a"]
					or (token.begins_with("#") and token.length() == 7 and Color.html_is_valid(token)))
		guernseys_ok = guernseys_ok and colours_ok and db.GUERNSEY_DESIGNS.has(parts[0]) \
				and str(db.club_guernsey(str(code))["design"]) == parts[0]
	_check(guernseys_ok and db.clubs.size() >= 18, "Every club's guernsey is a design the figures can wear")
	# What the scene plays: both builds stand, run and tap (the ruck contest, one-handed),
	# facing either way; the umpire (the average build, facing the camera) bounces.
	var moves_ok := _sheet_has(VignetteFigures.BODIES["average"], "bounce", ["front"])
	for build in ["average", "ruck"]:          # the footballers (the sheet also holds the coach)
		for anim in ["idle", "jog", "tap", "tap_b", "ready", "ready_turn"]:
			moves_ok = moves_ok and _sheet_has(VignetteFigures.BODIES[build], anim, ["front", "back"])
	_check(moves_ok and Vector2i((vig.FIGURE_SHADE as Texture2D).get_size()) == VignetteFigures.SHEET_SIZE
			and Vector2i((vig.FIGURE_MASK as Texture2D).get_size()) == VignetteFigures.SHEET_SIZE
			and Vector2i((vig.FIGURE_DESIGN as Texture2D).get_size()) == VignetteFigures.SHEET_SIZE / VignetteFigures.DESIGN_SCALE,
			"The figure sheets hold every move the scene plays, front and back")
	# Living players: the two ruckmen never go up as twins, and men standing in the
	# square are ready (not stock-still) and never all in step.
	var rucks: Array = tokens.filter(func(t): return str(t["slot"]) == "R")
	_check(rucks.size() < 2 or str((rucks[0]["ruck"] as Dictionary)["anim"]) != str((rucks[1]["ruck"] as Dictionary)["anim"]),
			"The two ruckmen contest with different techniques")
	vig.set("_t", 2.5)
	var picks := {}
	var standing := 0
	for t in tokens:
		if str(t["slot"]) == "R" or bool(vig.call("_moving", t)):
			continue
		var pick: Array = vig.call("_frame", t, 0.0, vig.call("_pos", t), bool(t["mine"]))
		standing += 1
		picks["%s/%d/%s" % [pick[0], pick[1], pick[2]]] = true
		moves_ok = moves_ok and str(pick[0]).begins_with("ready")
	_check(standing < 2 or (picks.size() > 1 and moves_ok), "Men standing in the square are ready, and not all in step")
	vig.set("_t", 0.0)
	# It plays as a scene: the players run into the set-up before the freeze.
	var before: Vector2 = vig.call("_pos", tokens[0])
	for i in range(20):
		await process_frame
	_check(float(vig.get("_t")) > 0.0 and (vig.call("_pos", tokens[0]) as Vector2).distance_to(before) > 0.1,
			"The players move into the set-up before the freeze")
	# It plays in, then freezes for the call; no tap makes the call early.
	var b0: Button = Match.moment_answer(self, 0, card, true)
	_check(not vig.is_frozen() and b0 != null and b0.disabled, "The call waits for the bounce")
	vig.finish_now()
	await _settle()
	_check(vig.is_frozen() and not b0.disabled, "Frozen on the bounce, the call is live")
	# No choice looks recommended: every button wears the same style
	# (director's PC playtest, 2026-10-07: the filled first button read as
	# the best call).
	var looks := {}
	for b in Match.moment_answers(self, card):
		var sb := (b as Button).get_theme_stylebox("normal")
		looks[str(sb.bg_color) if sb is StyleBoxFlat else "other"] = true
	_check(looks.size() == 1, "Every choice stands equal, none filled as the recommended one (%s)" % str(looks.keys()))
	var text := _text(card)
	_check(text.contains("They have been winning it out of the middle all day."),
			"The commentary tells the story of the stoppages, from the match (%s)" % text)
	_check(text.contains("Their ") and text.contains("is running on empty."),
			"Their tired midfielder is called out (%s)" % text)
	var said := " ".join(vig.facts)
	_check(not said.contains("%") and not said.contains("clearances") and not text.to_lower().contains("recommend"),
			"No stats, percentages or advice over the scene")
	var t0: float = vig.get("_t")
	await _settle()
	_check(is_equal_approx(float(vig.get("_t")), t0), "The scene holds still while the call is up")
	var off := []
	for b in Match.moment_answers(self, card):
		if not viewport.encloses((b as Button).get_global_rect()) or (b as Button).size.y < 44:
			off.append(b.name)
	_check(off.is_empty(), "Every option is on screen and thumb-sized (%s)" % str(off))
	# The call is MatchSim's; then straight back to the match view.
	var asked: int = sim.moments.size()
	# Two choices, no "play it straight": the first is Flood behind the ball.
	var flood: Button = Match.moment_answer(self, 0, card, true)
	flood.emit_signal("pressed")
	_check(sim.moments.size() == asked + 1 and str((sim.moments[-1] as Dictionary).get("kind", "")) == "bounce",
			"MatchSim takes the call")
	_check(not is_instance_valid(card) or card.name != "MomentCard", "The scene cuts back to the match")
	for i in range(40):
		await process_frame
	_check(not is_instance_valid(card), "The scene is gone once it has faded")
	m.queue_free()
	await _settle()


## Row 15: the late centre ball-up scene offers two choices,
## each with its gain and cost, both reachable by a real tap; the tap makes the call.
func _test_ballup_two_scene() -> void:
	var sz := Vector2i(360, 740)
	_state.reset()
	_state.start_season("COL", root.get_node("GameDB").club_list("COL"))
	root.size = sz
	_check(_state.prepare_interactive_match(), "A live match is prepared (two-choice ball-up)")
	var m: Control = load("res://scenes/MatchScene.tscn").instantiate()
	root.add_child(m)
	await _settle()
	(Match.start_button(self, m, true) as Button).emit_signal("pressed")
	await _settle()
	m.get("_pitch").pause()
	var sim = _state.pending_sim
	var me := int(m.get("_my_side"))
	sim.pending_moment = {}
	sim.moment_side = me
	sim.current_quarter = 4
	sim.current_minute = 106
	# The quarter's chains match the clock (minute 106 is half way through the
	# last quarter): Start may have played the first quarter out already when no
	# call came in it (seed 2087: 68 of 68 chains), and a quarter with no chains
	# left ends on the tap with nothing played under the flood.
	var q_count := int(sim.get("_q_count"))
	sim.set("_q_i", floori(q_count * 0.5))
	sim.set("_q_active", true)
	sim.at_centre = true
	sim.set("_moments_this_q", 0)
	sim.set("_last_moment_chain", -1000)
	# No run of goals against still waiting for its call (it comes first).
	sim.set("_run", [0, 0])
	for side in range(2):
		(sim.team_stats[side] as Dictionary)["goals"] = 9.0 + side
	_check(sim.call("_boundary_moment") and str(sim.pending_moment.get("kind", "")) == "bounce",
			"MatchSim asks the late centre-bounce call (%s)" % str(sim.pending_moment.get("kind", "-")))
	m.call("_show_moment")
	await _settle()
	var card = Match.moment_card(self, m, true)
	var vig = Match.stoppage_vignette(self, m, true)
	_check(card != null and vig != null, "The two-choice call opens on the close-up (art loaded, not a fallback)")
	if card == null or vig == null:
		m.queue_free()
		return
	vig.finish_now()
	await _settle()
	for i in range(30):
		await process_frame      # the call slides up (0.3 s)
	var btns := Match.moment_answers(self, card)
	_check(btns.size() == 2 and Match.moment_answer(self, 2, card, true) == null, "Two choices on the card (%d)" % btns.size())
	_check(Match.moment_title(self, 0, card) == "Flood behind the ball"
			and Match.moment_title(self, 1, card) == "Push numbers forward",
			"The two moves are Flood behind the ball and Push numbers forward (row 151)")
	var pct_lines := 0
	for l in card.find_children("Text", "Control", true, false):
		pct_lines += 1 if _plain(l).contains("%") else 0
	_check(pct_lines >= 4, "Each gain and each cost is sized as a percentage on the card (%d lines)" % pct_lines)
	var gains := 0
	var costs := 0
	for l in card.find_children("Mark", "Label", true, false):
		gains += 1 if (l as Label).text == "Gain" else 0
		costs += 1 if (l as Label).text == "Consequence" else 0
	_check(gains == 2 and costs == 2, "Each choice says its gain and its cost (%d, %d)" % [gains, costs])
	var low := _text(card).to_lower()
	_check(not low.contains("play it straight") and not low.contains("recommend") and not low.contains("best"),
			"No third option and no advice (%s)" % _text(card))
	var asked: int = sim.moments.size()
	var played_from: int = sim.timeline.size()
	var why: String = await Tap.tap(Match.moment_answer(self, 1, card, true))
	_check(why == "", "A real tap on Push numbers forward reaches it (%s)" % why)
	# The tap plays on at once (MatchScene._advance_segment) to the next call or the
	# break, and the break ends every call (MatchSim.end_quarter), so bursts may be
	# empty again by now. The timeline notes each side's calls at every chain played:
	# the push must be in force for the play that followed the tap.
	var push_played := false
	for e in sim.timeline.slice(played_from):
		push_played = push_played or (int(e["side"]) == me and (e["bursts"] as Array).has("push"))
	_check(sim.moments.size() == asked + 1 and str((sim.moments[-1] as Dictionary).get("choice_label", "")) == "Push numbers forward"
			and push_played, "The tap makes the call, and the numbers are forward")
	m.queue_free()
	await _settle()


## Their midfielder has kicked three: the in-match Tag call names the man who
## would go, sizes both answers, and a real tap on "Tag him with ..." puts the
## tag on (T1.R26 M7).
func _test_hot_tag_tap() -> void:
	var sz := Vector2i(390, 844)
	_state.reset()
	_state.start_season("FRE", root.get_node("GameDB").club_list("FRE"))
	root.size = sz
	_check(_state.prepare_interactive_match(), "A live match is prepared (tag call)")
	var m: Control = load("res://scenes/MatchScene.tscn").instantiate()
	root.add_child(m)
	await _settle()
	(Match.start_button(self, m, true) as Button).emit_signal("pressed")
	await _settle()
	m.get("_pitch").pause()
	var sim = _state.pending_sim
	var me := int(m.get("_my_side"))
	sim.pending_moment = {}
	sim.moment_side = me
	sim.set("_moments_this_q", 0)
	sim.set("_last_moment_chain", -1000)
	sim.set("_run", [0, 0])
	sim.tactics[me]["tag_id"] = ""
	var hot: Dictionary = {}
	for p in sim.squads[1 - me].ground:
		if load("res://scripts/sim/MatchSim.gd").taggable(p):
			hot = p
			break
	_check(not hot.is_empty() and sim.tagger_of(me) != null, "They have a midfielder on the ground and you have one to send")
	if hot.is_empty() or sim.tagger_of(me) == null:
		m.queue_free()
		return
	sim.player_stats[str(hot["id"])] = {"goals": 3.0}
	_check(sim.call("_boundary_moment") and str(sim.pending_moment.get("kind", "")) == "hot",
			"MatchSim asks the tag call (%s)" % str(sim.pending_moment.get("kind", "-")))
	var who: String = root.get_node("GameDB").player_display_name(sim.tagger_of(me))
	m.call("_show_moment")
	await _settle()
	var card = Match.moment_card(self, m, true)
	_check(card != null, "The tag call opens")
	if card == null:
		m.queue_free()
		return
	var vig = Match.decision_vignette(self, card, true)
	if vig != null:
		vig.finish_now()
		await _settle()
	for i in range(30):
		await process_frame      # the call slides up (0.3 s)
	var b0: Button = Match.moment_answer(self, 0, card, true)
	_check(b0 != null and Match.moment_title(self, 0, card) == "Tag him with %s" % who,
			"The first answer names the man who goes (%s)" % Match.moment_title(self, 0, card))
	var low := _text(card)
	_check(low.contains("usually gets %d touches" % roundi(float(load("res://scripts/sim/Roles.gd").usual_touches(hot)))) and low.contains(str(load("res://scripts/sim/GateOdds.gd").tag_gives())),
			"The card sizes the tag in touches and what he gives up (%s)" % low)
	var why: String = await Tap.tap(b0)
	_check(why == "", "A real tap on Tag him reaches it (%s)" % why)
	var last: Dictionary = sim.moments[-1] if not sim.moments.is_empty() else {}
	_check(str(last.get("kind", "")) == "hot" and str(last.get("call", "")) == "tag" and str(last.get("player_id", "")) == str(hot["id"]),
			"The tap makes the call: the tag goes on their man (%s)" % str(last.get("choice_label", "-")))
	m.queue_free()
	await _settle()


## The playtest switch (Settings, ARD-M8-007): the centre-bounce scene comes even
## where no call could - early in the last quarter of a blowout, the quarter's calls
## spent - and plays through the real match screen.
func _test_playtest_bounce_scene() -> void:
	var db = root.get_node("GameDB")
	_state.reset()
	_state.start_season("COL", db.club_list("COL"))
	root.size = Vector2i(360, 740)
	_state.set_bounce_scene_every_match(true)
	_check(_state.prepare_interactive_match() and bool(_state.pending_sim.always_offer_bounce),
			"The playtest switch reaches the match")
	var m: Control = load("res://scenes/MatchScene.tscn").instantiate()
	root.add_child(m)
	await _settle()
	Match.start_button(self, m, true).emit_signal("pressed")
	await _settle()
	m.get("_pitch").pause()
	var sim = _state.pending_sim
	var me := int(m.get("_my_side"))
	sim.pending_moment = {}
	sim.moment_side = me
	sim.current_quarter = 4
	sim.current_minute = 91
	sim.at_centre = true
	sim.set("_moments_this_q", 2)
	sim.set("_last_moment_chain", int(sim.get("_chain_no")))
	for side in range(2):
		(sim.team_stats[side] as Dictionary)["goals"] = 6.0 if side == me else 15.0
		(sim.team_stats[side] as Dictionary)["behinds"] = 5.0
	sim.always_offer_bounce = false
	_check(not sim.call("_boundary_moment") and sim.pending_moment.is_empty(),
			"Without the switch, a blowout early in the last quarter brings no call")
	sim.always_offer_bounce = true
	_check(sim.call("_boundary_moment") and str(sim.pending_moment.get("kind", "")) == "bounce"
			and int(sim.get("_moments_this_q")) == 2,
			"With it, the centre-bounce call comes anyway, outside the quarter's calls")
	m.call("_show_moment")
	await _settle()
	_check(Match.stoppage_vignette(self, m, true) != null, "The playtest call opens the centre-bounce scene")
	m.queue_free()
	await _settle()
	_state.set_bounce_scene_every_match(false)


## Your calls ring your people on the oval (MatchRings, drawn by PitchView): no
## one before you have made a call, then the player you play through and the
## player who goes to your tag from the bounce, never the man you tag, and a run
## you promised as the next event plays.
func _test_rings_on_the_oval() -> void:
	var db = root.get_node("GameDB")
	_state.reset()
	_state.start_season("COL", db.club_list("COL"))
	root.size = Vector2i(420, 860)
	_check(_state.prepare_interactive_match(), "A live match is prepared (rings)")
	var m: Control = load("res://scenes/MatchScene.tscn").instantiate()
	root.add_child(m)
	await _settle()
	var pitch = m.get("_pitch")
	var sim = _state.pending_sim
	var me := int(m.get("_my_side"))
	_check(pitch.rings.is_empty(), "No one is ringed before you have made a call")
	var box: Node = Match.coach_box(self, m, true)
	var focus_id := _first_pick(box, "FocusPicker_focus_midGrid_")
	var tag_id := _first_pick(box, "TagPickerGrid_")
	_check(focus_id != "" and tag_id != "", "A play-through and a tag are on offer")
	if focus_id == "" or tag_id == "":
		m.queue_free()
		return
	Match.focus_picker(self, "focus_midGrid_" + focus_id, box, true).emit_signal("pressed")
	Match.tag_choice(self, tag_id, box, true).emit_signal("pressed")
	Match.start_button(self, box, true).emit_signal("pressed")
	await _settle()
	_check(pitch.ringed(focus_id), "The player you play through is ringed from the bounce")
	# The sim has played the stretch ahead of the oval: legs it has spent by the
	# stretch's end carry no tired mark while the oval is still behind.
	var legs_id := ""
	for r in sim.squads[me].ground:
		if not pitch.marks.has(str(r["id"])):
			legs_id = str(r["id"])
			break
	var behind: bool = pitch.current_index() < pitch.events.size()
	var legs_had: bool = sim.energy.has(legs_id)
	var legs_was = sim.energy.get(legs_id, 100.0)
	sim.energy[legs_id] = 10.0
	m.call("_refresh_marks")
	var ahead_marked: bool = pitch.marks.has(legs_id)
	if legs_had:
		sim.energy[legs_id] = legs_was
	else:
		sim.energy.erase(legs_id)
	m.call("_refresh_marks")
	_check(legs_id != "" and behind and not ahead_marked,
			"Tired marks follow the oval, not the sim ahead of it (%s, behind %s, marked %s)" % [legs_id, behind, ahead_marked])
	var tagger = load("res://scripts/sim/MatchSim.gd").tagger_for(sim.squads[me].ground)
	_check(tagger != null and pitch.ringed(str(tagger["id"])), "So is the player who goes to your tag")
	# Who tags is the coach's call: another midfielder on the ground takes the
	# job when named, and it goes back to the assistant's man when the named
	# player is not a midfielder on the ground.
	var MS = load("res://scripts/sim/MatchSim.gd")
	var other_mid = null
	var not_mid = null
	for p in sim.squads[me].ground:
		if MS.midfielder_on_ground(p) and tagger != null and str(p["id"]) != str(tagger["id"]) and other_mid == null:
			other_mid = p
		if not MS.midfielder_on_ground(p) and not_mid == null:
			not_mid = p
	_check(other_mid != null and not_mid != null, "The side has another midfielder to send")
	if other_mid != null and not_mid != null:
		var was: Dictionary = (sim.tactics[me] as Dictionary).duplicate()
		sim.tactics[me]["tagger_id"] = str(other_mid["id"])
		_check(str(sim.tagger_of(me)["id"]) == str(other_mid["id"]), "The midfielder you name goes to the tag")
		_check(str(sim.tagger_of(1 - me)["id"]) == str(MS.tagger_for(sim.squads[1 - me].ground)["id"]),
				"The other side's tagger is its own")
		sim.tactics[me]["tagger_id"] = str(not_mid["id"])
		_check(str(sim.tagger_of(me)["id"]) == str(tagger["id"]), "A player who is not a midfielder on the ground cannot be sent")
		sim.tactics[me] = was
	_check(not pitch.ringed(tag_id), "The man you tag is not ringed")
	var mine := {}
	for r in (m.get("_res")["roster"][me] as Array):
		mine[str(r["id"])] = true
	var only_mine: bool = not pitch.rings.is_empty()
	for id in pitch.rings:
		if not mine.has(str(id)):
			only_mine = false
	_check(only_mine, "Only your own players are ringed")
	# A run you promise shows from the next event.
	var kid := ""
	for r in sim.squads[me].ground:
		if not pitch.ringed(str(r["id"])):
			kid = str(r["id"])
			break
	var backing = load("res://scripts/sim/Backing.gd")
	for p in _state.my_list:
		if str(p["id"]) == kid:
			backing.start(p, 2027, 1, 0)
	var guard := 0
	while not pitch.ringed(kid) and guard < 400:
		pitch._process(0.25)
		guard += 1
	_check(kid != "" and pitch.ringed(kid), "A player you promised a run is ringed as the next event plays")
	m.queue_free()
	await _settle()


## A goal reads in the ink of the club that kicked it (the pair the scoreboard's bars wear), its edge the
## same and its score in full ink; every other line is grey (rows 9 and 161). Collingwood's ink is white,
## Richmond's yellow: both are checked.
func _test_feed_colours() -> void:
	var db = root.get_node("GameDB")
	var ui = load("res://scripts/ui/UiKit.gd")
	var notes = load("res://scripts/ui/match/MatchNotes.gd")
	var ink_of := func(c: Node) -> Color:
		return (c as Control).get_theme_color("default_color" if c is RichTextLabel else "font_color")
	for club in ["COL", "RIC", "HAW"]:
		_state.reset()
		_state.start_season(club, db.club_list(club))
		root.size = Vector2i(420, 860)
		_check(_state.prepare_interactive_match(), "A live match is prepared (feed colours, %s)" % club)
		var m: Control = load("res://scenes/MatchScene.tscn").instantiate()
		root.add_child(m)
		await _settle()
		var me := int(m.get("_my_side"))
		print("  feed colours: %s plays as side %d" % [club, me])
		var feed: Node = Match.feed(self, m, true)
		var res: Dictionary = m.get("_res")
		var pair: Array = ui.club_ink_pair(str(res["home"]), str(res["away"])).map(func(c): return ui.readable_ink(c, ui.PANEL_ALT))
		_check(pair[me] != ui.MUTED and pair[1 - me] != ui.MUTED and pair[0] != pair[1],
				"%s: the two clubs' colours are neither the grey nor each other's" % club)
		var goal := {"kind": "goal", "q": 1, "min": 3, "name": "Test Kicker", "goals": [1, 0], "behinds": [0, 0], "score": [6, 0]}
		goal["side"] = me
		m.call("_feed_add", goal)
		goal["side"] = 1 - me
		m.call("_feed_add", goal)
		var rows := []
		for c in feed.get_children():
			if str(c.get_meta("feed_kind", "")) == "goal":
				rows.append(c)
		_check(rows.size() == 2, "Both goals reach the feed (%d, %s)" % [rows.size(), club])
		if rows.size() == 2:
			for i in 2:
				var side := me if i == 0 else 1 - me
				var head: Control = Match.goal_head(self, rows[i])
				var edge: ColorRect = Match.goal_edge(self, rows[i])
				_check(edge != null and edge.color == pair[side],
						"%s: a goal row's edge is the scoring club's colour (side %d)" % [club, side])
				_check(head != null and ink_of.call(head) == ui.club_name_colour(pair[side]),
						"%s: a goal reads in the scoring club's colour (side %d: %s)" % [club, side,
						ink_of.call(head).to_html(false) if head != null else "-"])
				_check(not (head is RichTextLabel and (head as RichTextLabel).text.contains("[color=")),
						"%s: a goal row's names are in the line's colour" % club)
				for l in rows[i].find_child("GoalScore", true, false).get_children():
					_check(ink_of.call(l) == ui.TEXT, "%s: the score a goal made reads in full ink" % club)
		# A behind, a coach's call, a run of goals, a break and a hint: every other line is
		# grey. Every text line goes through _feed_text, which sets the grey itself.
		var before := feed.get_child_count()
		m.call("_feed_add", {"kind": "behind", "q": 1, "min": 4, "side": me, "name": "Test Kicker", "score": [6, 1]})
		var named: String = db.player_display_name(_state.pending_sim.squads[1 - me].ground[0])
		m.call("_feed_add", {"kind": "moment", "q": 1, "min": 5, "side": me,
				"text": "Coach's call: Go long past %s" % named})
		for i in 3:
			m.call("_track_run", me)
		m.call("_feed_add", {"kind": "quarter", "q": 1, "min": 30, "text": "End of Q1", "score": [6, 1]})
		m.call("_feed_hint", "Tap a player's name to follow him")
		var kinds := []
		for i in range(before, feed.get_child_count()):
			var c: Node = feed.get_child(i)
			kinds.append(str(c.get_meta("feed_kind", "")))
			_check(ink_of.call(c) == ui.MUTED, "%s: a %s reads grey (%s)" % [club,
					kinds[-1], ink_of.call(c).to_html(false)])
		var call_row: Node = feed.get_child(before + 1)
		var call_bb := (call_row as RichTextLabel).text if call_row is RichTextLabel else ""
		_check(call_bb.contains("[url=") and not call_bb.contains("[color="),
				"%s: a name in a grey line stays grey and still opens him (%s)" % [club, call_bb])
		_check(kinds == ["PlayLine", "PlayLine", "RunLine", "BreakLine", "Hint"],
				"%s: the behind, call, run, break and hint lines reach the feed (%s)" % [club, str(kinds)])
		m.queue_free()
		await _settle()


## The live feed says a first AFL goal for one of yours: the screen is told who it
## could be (GameState.first_goal_candidates), and says it once, and only of them.
func _test_first_goal_line() -> void:
	var db = root.get_node("GameDB")
	_state.reset()
	_state.start_season("COL", db.club_list("COL"))
	root.size = Vector2i(420, 860)
	_check(_state.prepare_interactive_match(), "A live match is prepared (first goal)")
	var sim = _state.pending_sim
	var me := 0 if str(_state.pending_match["home"]) == _state.my_club else 1
	# One of your side, on a career on record in full with no goal yet.
	var kicker: Dictionary = sim.squads[me].ground[0]
	var pid := str(kicker["id"])
	var p: Dictionary = _state.list_player(pid)
	p["career"] = {"games": 3, "goals": 0, "stints": [], "through": _state.season_year - 1, "unknown": []}
	_state.season_tally.erase(pid)
	var m: Control = load("res://scenes/MatchScene.tscn").instantiate()
	root.add_child(m)
	await _settle()
	var told: Dictionary = m.get("_duel_mem").get("first_goal", {})
	var opp_ids := {}
	for r in sim.squads[1 - me].ground:
		opp_ids[str(r["id"])] = true
	var only_mine: bool = not told.is_empty()
	for id in told:
		if opp_ids.has(id):
			only_mine = false
	_check(told.has(pid) and only_mine, "The screen is told whose first goal it could be, and only yours")
	var feed: Node = Match.feed(self, m, true)
	var said := func() -> Array:
		var out := []
		for c in feed.get_children():
			if str(c.get_meta("feed_kind", "")) == "StoryLine":
				out.append(str(c.text))
		return out
	var goal := {"kind": "goal", "q": 1, "min": 3, "side": me, "player_id": pid, "name": "Test Kicker",
			"score": [6, 0]}
	m.call("_story_feed", goal)
	var rows: Array = said.call()
	_check(rows.size() == 1 and str(rows[0]).ends_with("First AFL goal for Test Kicker."),
			"His first goal reaches the feed (%s)" % str(rows))
	m.call("_story_feed", goal)
	_check((said.call() as Array).size() == 1, "...once")
	var theirs := goal.duplicate()
	theirs["side"] = 1 - me
	theirs["player_id"] = str((sim.squads[1 - me].ground[0] as Dictionary)["id"])
	theirs["name"] = "Their Kicker"
	m.call("_story_feed", theirs)
	_check((said.call() as Array).size() == 1, "Nothing is said of the other side's first goals")
	m.queue_free()
	await _settle()


## The momentum meter (director, 2026-10-07): labelled, the club on top
## named, its colour from the centre; a real tap explains it and Back closes
## that; the first match you watch says what it is once.
func _test_momentum_meter() -> void:
	var db = root.get_node("GameDB")
	_state.set_vignettes_on(false)
	_state.set_setting("seen_momentum_intro", false)
	_state.reset()
	_state.replay_seed = SUITE_SEED
	_state.start_season("COL", db.club_list("COL"))
	root.size = Vector2i(390, 844)
	_state.prepare_interactive_match()
	var m: Control = load("res://scenes/MatchScene.tscn").instantiate()
	root.add_child(m)
	await _settle()
	var box = Match.coach_box(self, m, true)
	var start: Button = Match.start_button(self, box, true) if box != null else null
	if start != null:
		start.emit_signal("pressed")
	await _settle()
	var res: Dictionary = m.get("_res")
	var bar: Button = Match.momentum_bar(self, m, true)
	var word: Label = Match.momentum_word(self, m, true)
	_check(bar != null and _text(bar).contains("Momentum") and word != null, "The meter is labelled Momentum")
	_check(bar != null and bar.size.y >= 44.0, "The momentum bar is a thumb's target on a phone, 44 px high (%.0f)" % (bar.size.y if bar != null else 0.0))
	m.call("_track_momentum", {"mom": 0.0})
	_check(word != null and word.text == "Even", "Level, it says Even (%s)" % (word.text if word else "-"))
	await _settle()
	var note: Label = Match.momentum_note(self, m, true)
	var pitch: Control = m.get("_pitch")
	var ground_before: Rect2 = pitch.get_global_rect() if pitch != null else Rect2()
	_check(note != null and note.modulate.a == 0.0 and not bool(_state.get_setting("seen_momentum_intro", false)),
			"Before momentum moves, the line is unseen and not yet counted as seen")
	m.call("_track_momentum", {"mom": 0.6})
	_check(word.text == "%s on top" % db.club_short(str(res["home"])), "Home on top is named (%s)" % word.text)
	_check(note != null and note.visible and note.modulate.a == 1.0
			and bool(_state.get_setting("seen_momentum_intro", false)),
			"The first match you watch says what it is, once it moves")
	await _settle()
	var ground_after: Rect2 = pitch.get_global_rect() if pitch != null else Rect2(-1, -1, -1, -1)
	_check(pitch != null and ground_before.size.y > 0.0 and ground_after == ground_before,
			"The ground does not move when the line appears (%s -> %s)" % [ground_before, ground_after])
	m.call("_track_momentum", {"mom": -0.6})
	_check(word.text == "%s on top" % db.club_short(str(res["away"])), "Away on top is named (%s)" % word.text)
	var why: String = await Tap.tap(bar)
	await _settle()
	_check(why == "" and Match.momentum_info(self, m, true) != null
			and _text(Match.momentum_info(self, m, true)).contains("halves at every break"),
			"A finger on the meter explains it (%s)" % why)
	_check(m.call("handle_back") == true, "Back is handled on the explanation")
	await _settle()
	_check(Match.momentum_info(self, m, true) == null, "Back closes it")
	# Row 78: the sheet says what a runaway does.
	why = await Tap.tap(bar)
	await _settle()
	var info_on: Node = Match.momentum_info(self, m, true)
	_check(why == "" and info_on != null and _text(info_on).contains("run away with it")
			and not _text(info_on).contains("a small edge"),
			"The meter's sheet explains a runaway (%s)" % why)
	m.call("handle_back")
	await _settle()
	m.queue_free()
	await _settle()
	# A later match: no note.
	_state.prepare_interactive_match()
	var m2: Control = load("res://scenes/MatchScene.tscn").instantiate()
	root.add_child(m2)
	await _settle()
	m2.call("_track_momentum", {"mom": 0.6})
	var note2: Label = Match.momentum_note(self, m2, true)
	_check(note2 != null and not note2.visible, "The next match does not say it again, nor keeps its room")
	m2.queue_free()
	await _settle()


## Rule 2.115: on the 3D picture your side runs through the banner on the match's own ground before
## the first bounce, with this match's words; a real tap on the picture ends it and the pre-match
## calls open; back from Change the side it does not run again.
func _test_banner_3d() -> void:
	var db = root.get_node("GameDB")
	_state.set_vignettes_on(true)
	_state.set_setting("seen_momentum_intro", true)
	_state.set_match_3d_on(true)
	_state.reset()
	_state.replay_seed = SUITE_SEED
	_state.start_season("COL", db.club_list("COL"))
	root.size = Vector2i(390, 844)
	_state.prepare_interactive_match()
	var mt: Dictionary = _state.pending_match
	var opp := str(mt["away"]) if str(mt["home"]) == "COL" else str(mt["home"])
	var want: String = load("res://scripts/ui/match/PreMatchVignette.gd").banner_text("COL", opp, str(mt.get("label", "")), _state.banner_context(mt))
	var m: Control = load("res://scenes/MatchScene.tscn").instantiate()
	root.add_child(m)
	await _settle()
	var pitch: Control = m.get("_pitch")
	var banner: Node = pitch.find_child("Banner", true, false) if pitch != null else null
	_check(pitch != null and bool(pitch.call("banner_running")) and banner != null,
			"The side runs through the banner on the 3D ground first")
	_check(Match.coach_box(self, m, true) == null, "The pre-match calls wait for the run-through")
	var face = banner.get("_mat") if banner != null else null
	_check(banner != null and face != null and want != "", "The banner carries this match's words (%s)" % want.replace("\n", " / "))
	# A ground with the director's pre-game shot (GroundModels.PREGAME_VIEW) opens on it, at the
	# numbers the inspector printed: facing and looking read back off the camera as the inspector reads them.
	var oval3d = banner.get("oval") if banner != null else null
	var gslug := GroundModels.slug_for(str(oval3d.get("ground"))) if oval3d != null else ""
	if banner != null and GroundModels.has_pregame_view(gslug):
		var cam: Camera3D = oval3d.get("camera")
		var v: Array = GroundModels.PREGAME_VIEW[gslug]
		var want_at: Vector3 = (oval3d as Node3D).global_transform * Vector3(float(v[0]), float(v[1]), float(v[2]))
		var f := -((oval3d as Node3D).global_transform.basis.inverse() * cam.global_basis).z
		var facing := wrapf(rad_to_deg(-atan2(-f.x, -f.z)), 0.0, 360.0)
		var looking := rad_to_deg(asin(clampf(f.y, -1.0, 1.0)))
		_check(float(banner.get("t")) < 0.0 and cam.global_position.distance_to(want_at) < 0.01
				and absf(facing - float(v[3])) < 0.1 and absf(looking - float(v[4])) < 0.1,
				"%s: the scene opens on the pre-game shot (facing %.1f, looking %.1f)" % [gslug, facing, looking])
	# The paper tears where the men go through, and stays up on the rope and the poles.
	if banner != null:
		var burst_at := float(banner.get("_burst_at"))
		_check(float(banner.get("length")) > burst_at + 2.0 and burst_at < 5.0,
				"Through within five seconds, the scene a few seconds more (%.1f s, %.1f s)" % [burst_at, float(banner.get("length"))])
		while float(banner.get("t")) < burst_at + 1.0:
			banner.call("frame", 1.0 / 30.0)
		var cloth = banner.get("cloth")
		var torn: int = cloth.call("cells_torn")
		var whole := 0
		for j in range(Oval3DBannerCloth.NY):
			if cloth.call("_cell_whole", 0, j) and cloth.call("_cell_whole", Oval3DBannerCloth.NX - 1, j):
				whole += 1
		_check(torn >= 8 and torn < Oval3DBannerCloth.NX * Oval3DBannerCloth.NY / 2 and whole == Oval3DBannerCloth.NY,
				"The paper tears where they go through and stays up at the poles (%d cells torn, %d of %d rows whole at the poles)"
				% [torn, whole, Oval3DBannerCloth.NY])
	var why: String = await Tap.tap_at(pitch, pitch.size * 0.5, false)
	await _settle()
	_check(why == "" and not bool(pitch.call("banner_running")) and Match.coach_box(self, m, true) != null,
			"A tap on the picture ends it and the calls open (%s)" % why)
	m.queue_free()
	await _settle()
	# Back from Change the side: the same match, no second run-through.
	var m2: Control = load("res://scenes/MatchScene.tscn").instantiate()
	root.add_child(m2)
	await _settle()
	var pitch2: Control = m2.get("_pitch")
	_check(pitch2 != null and not bool(pitch2.call("banner_running")) and Match.coach_box(self, m2, true) != null,
			"The same match again: straight to the calls")
	m2.queue_free()
	await _settle()
	_state.set_match_3d_on(false)
	_state.set_vignettes_on(false)


## Rule 2.107: with the 3D picture on a phone the scoreboard panel goes; the score sits on the
## picture as a TV score bug and momentum is a thin line along its foot. A finger on the line
## still explains momentum, and the bench tab beside it still opens the bench.
func _test_score_bug() -> void:
	var db = root.get_node("GameDB")
	_state.set_vignettes_on(false)
	_state.set_setting("seen_momentum_intro", true)
	_state.set_match_3d_on(true)
	_state.reset()
	_state.replay_seed = SUITE_SEED
	_state.start_season("COL", db.club_list("COL"))
	root.size = Vector2i(390, 844)
	_state.prepare_interactive_match()
	var m: Control = load("res://scenes/MatchScene.tscn").instantiate()
	root.add_child(m)
	await _settle()
	# Past the pre-match calls, which open over the picture.
	var box = Match.coach_box(self, m, true)
	var start: Button = Match.start_button(self, box, true) if box != null else null
	if start != null:
		start.emit_signal("pressed")
	await _settle()
	var pitch: Control = m.get("_pitch")
	var board: Control = m.get("_board")
	var bug: Control = Match.score_bug(self, m, true)
	var line: Button = Match.momentum_line(self, m, true)
	_check(pitch != null and bool(pitch.get("three_d")), "The match plays in 3D")
	_check(board != null and not board.is_visible_in_tree(), "The scoreboard panel is gone")
	_check(bug != null and bug.is_visible_in_tree() and pitch.get_global_rect().encloses(bug.get_global_rect()),
			"The score sits on the picture")
	_check(line != null and pitch.get_global_rect().encloses(line.get_global_rect())
			and is_equal_approx(line.get_global_rect().end.y, pitch.get_global_rect().end.y),
			"The momentum line runs along the picture's foot")
	m.set("_shown_goals", [3, 1])
	m.set("_shown_behinds", [2, 4])
	m.call("_paint_clock")
	var home_pts: Label = bug.get("_home_score") if bug != null else null
	var away_pts: Label = bug.get("_away_score") if bug != null else null
	_check(home_pts != null and home_pts.text == "20" and away_pts.text == "10",
			"The bug shows points (%s - %s)" % [home_pts.text if home_pts else "-", away_pts.text if away_pts else "-"])
	var meter: Control = Match.momentum_meter(self, line, true) if line != null else null
	m.call("_track_momentum", {"mom": 0.6})
	_check(meter != null and is_equal_approx(float(meter.get("_v")), float(m.get("_momentum"))),
			"The line follows momentum")
	# Thinner and less bright (director, 2026-11-26): 3.0 tall (it stood 13), drawn at 0.6 strength.
	var shade_h: float = (line.get_node("Shade") as Control).size.y if line != null else -1.0
	_check(meter != null and is_equal_approx(meter.size.y, 3.0) and is_equal_approx(shade_h, 3.0)
			and is_equal_approx(meter.modulate.a, 0.6),
			"The line is 3.0 tall at 0.6 strength (%.1f tall, shade %.1f, %.2f strength)" % [
			meter.size.y if meter else -1.0, shade_h, meter.modulate.a if meter else -1.0])
	# A goal's stat card (row 207, rules 2.94-2.95): on the picture's foot, over the bug.
	m.call("_show_stat_card", {"kind": "goal", "name": "Nick Daicos", "club": "COL",
			"card": {"role": "MID", "disposals": 18, "effective_disposals": 16, "clearances": 5,
			"contested_possessions": 11, "tackles": 3, "inside50": 2, "goals": 1}})
	await _settle()
	var card: Control = Match.stat_card(self, pitch, true) if pitch != null else null
	_check(card != null and card.is_visible_in_tree() and pitch.get_global_rect().encloses(card.get_global_rect())
			and card.get_global_rect().end.y <= bug.get_global_rect().position.y,
			"The goal kicker's card sits on the picture, over the bug")
	var nums: Node = Match.stat_card_numbers(self, card, true) if card != null else null
	var said := ""
	if nums != null:
		for l: Label in nums.find_children("*", "Label", true, false):
			said += l.text + " "
	_check(said.strip_edges() == "18 disposals at 89% 11 contested possessions 5 clearances",
			"The card reads disposals at their efficiency, then the role's highest (%s)" % said)
	var why: String = await Tap.tap(line)
	await _settle()
	var info: Node = Match.momentum_info(self, m, true)
	_check(why == "" and info != null, "A finger on the line explains momentum (%s)" % why)
	m.call("handle_back")
	await _settle()
	var drawer = Match.bench_drawer(self, pitch, true) if pitch != null else null
	var tab: Button = drawer.call("tab") if drawer != null else null
	why = await Tap.tap(tab)
	await _settle()
	_check(why == "" and drawer != null and bool(drawer.get("is_open")),
			"The bench tab beside the line still opens the bench, a card up or not (%s)" % why)
	if drawer != null:
		drawer.call("close")
	m.queue_free()
	await _settle()
	_state.set_match_3d_on(false)
	# 3D off: the scoreboard panel stays and no bug is made.
	_state.prepare_interactive_match()
	var m2: Control = load("res://scenes/MatchScene.tscn").instantiate()
	root.add_child(m2)
	await _settle()
	var board2: Control = m2.get("_board")
	_check(board2 != null and board2.is_visible_in_tree() and Match.score_bug(self, m2, true) == null,
			"Without 3D the scoreboard panel stays")
	m2.queue_free()
	await _settle()

## The stat card's numbers (rule 2.95): disposals at their efficiency first, then the two
## highest of the role's set, ties in the set's order; a forward's marks or tackles, whichever
## is more; never a nought. And every goal in a played match carries its kicker's card.
func _test_stat_card_numbers() -> void:
	var SC = load("res://scripts/ui/match/StatCard.gd")
	var t := func(c: Dictionary) -> String:
		return SC.text_of("A B", "Pies", c).trim_prefix("A B, Pies: ")
	_check(t.call({"role": "DEF", "disposals": 18, "effective_disposals": 16, "intercepts": 9, "marks": 7,
			"rebounds": 4, "spoils": 7}) == "18 disposals at 89%   9 intercepts   7 marks",
			"A defender: intercepts, then marks before spoils on a tie")
	_check(t.call({"role": "FWD", "disposals": 9, "effective_disposals": 6, "goals": 2, "score_involvements": 5,
			"marks": 2, "tackles": 4}) == "9 disposals at 67%   5 score involvements   4 tackles",
			"A forward: his tackles stand in for marks when there are more")
	_check(t.call({"role": "MID", "disposals": 1, "effective_disposals": 1, "goals": 1, "inside50": 1})
			== "1 disposal at 100%   1 inside 50   1 goal", "A nought gives way to his goal; singular words")
	_check(t.call({"role": "RUCK", "disposals": 0, "hitouts": 12}) == "0 disposals   12 hitouts",
			"No efficiency without a disposal, and no nought filled in")
	var db = root.get_node("GameDB")
	var MS = load("res://scripts/sim/MatchSim.gd")
	var SQ = load("res://scripts/sim/Squad.gd")
	var sim = MS.new(SQ.new("COL", db.club_list("COL"), true, "COL"),
			SQ.new("CAR", db.club_list("CAR"), false, "CAR"), 4242)
	var res: Dictionary = sim.run()
	var goals := 0
	var carded := 0
	for ev: Dictionary in res.get("events", []):
		if str(ev.get("kind", "")) == "goal":
			goals += 1
			if ev.get("card") is Dictionary and (ev["card"] as Dictionary).has("role"):
				carded += 1
	_check(goals > 0 and carded == goals, "Every goal carries its kicker's card (%d of %d)" % [carded, goals])
	# Big games only (director, 2026-12-08). Goals: "Third, then fifth, then every one".
	var due := []
	for n in range(1, 9):
		if SC.goals_due(n):
			due.append(n)
	_check(due == [3, 5, 6, 7, 8], "A goal's card comes at his third, fifth and each after (%s)" % str(due))
	# Disposals: "25th, then 35th, then every 5".
	var bars := []
	var bar: int = SC.next_touch_bar(0)
	while bar <= 50:
		bars.append(bar)
		bar = SC.next_touch_bar(bar)
	_check(bars == [25, 35, 40, 45, 50], "A disposal card comes at 25, 35 and every five after (%s)" % str(bars))
	# Milestones: a first career goal, a round-number career goal, a best in a game, a milestone game.
	_check(SC.goal_milestone(1, {"goals_before": 0}) and not SC.goal_milestone(2, {"goals_before": 0})
			and not SC.goal_milestone(1, {"goals_before": 7}), "His first career goal is a milestone, once")
	_check(SC.goal_milestone(2, {"goals_before": 198}) and not SC.goal_milestone(1, {"goals_before": 198}),
			"His 200th career goal is a milestone")
	_check(SC.goal_milestone(1, {"goals_before": 40, "milestone_game": true})
			and not SC.goal_milestone(2, {"goals_before": 40, "milestone_game": true}),
			"A milestone game: his first goal that day")
	_check(SC.goal_milestone(4, {"goals_before": 40, "best_goals": 3})
			and not SC.goal_milestone(3, {"goals_before": 40, "best_goals": 3})
			and not SC.goal_milestone(2, {"goals_before": 40, "best_goals": 1})
			and SC.goal_milestone(3, {"goals_before": 40, "best_goals": 1}),
			"The goal that passes his best, from three up")
	_check(not SC.goal_milestone(4, {}), "A man the save cannot vouch for has no milestone")
	# "Shrinks with the match": 5 s at normal speed, 1.25 s at 4x; a slowed match keeps 5 s.
	_check(is_equal_approx(SC.show_seconds(1.0), 5.0) and is_equal_approx(SC.show_seconds(4.0), 1.25)
			and is_equal_approx(SC.show_seconds(8.0), 0.625) and is_equal_approx(SC.show_seconds(0.5), 5.0),
			"The card's seconds shrink with the match's speed")
	# The match notes each count from 20 up once, climbing, with the man's own numbers.
	var seen := {}
	var marks := 0
	var climbs := true
	var honest := true
	for ev: Dictionary in res.get("events", []):
		for tm: Dictionary in ev.get("touch", []):
			marks += 1
			var id := str(tm.get("player_id", ""))
			climbs = climbs and int(tm["n"]) >= 20 and int(tm["n"]) > int(seen.get(id, 0))
			honest = honest and str(tm.get("name", "")) != "" and str(tm.get("club", "")) != "" 					and int((tm["card"] as Dictionary).get("disposals", -1)) == int(tm["n"])
			seen[id] = int(tm["n"])
	var top := 0
	for id in res.get("players", {}).keys():
		top = maxi(top, int(round(float((res["players"][id] as Dictionary).get("disposals", 0)))))
	_check(marks > 0 and climbs and honest and top >= 20,
			"From 20 disposals each new count is noted once (%d notes, %d men, most %d)" % [marks, seen.size(), top])
	# The match screen deals a card only on a big day.
	var MScene = load("res://scripts/ui/MatchScene.gd")
	var ms = MScene.new()
	var touch := func(id: String, n: int) -> Dictionary:
		return {"kind": "mark", "player_id": "", "touch": [{"player_id": id, "n": n, "name": "A B", "club": "COL",
				"card": {"role": "MID", "disposals": n}}]}
	var dealt := []
	for n in [24, 25, 26, 30, 34, 36, 37, 40]:
		if not (ms.call("_card_due", touch.call("a", n)) as Dictionary).is_empty():
			dealt.append(n)
	_check(dealt == [25, 36, 40], "Disposal cards: his 25th, the count that passes 35, his 40th (%s)" % str(dealt))
	ms.set("_card_facts", {"b": {"goals_before": 50, "milestone_game": false, "best_goals": 9, "best_disposals": 21}})
	dealt = []
	for n in [20, 21, 22, 23, 25]:
		if not (ms.call("_card_due", touch.call("b", n)) as Dictionary).is_empty():
			dealt.append(n)
	_check(dealt == [22, 25], "A best with the ball is carded once, as he passes it (%s)" % str(dealt))
	var goal := func(id: String, g: int) -> Dictionary:
		return {"kind": "goal", "player_id": id, "name": "A B", "club": "COL", "card": {"role": "FWD", "goals": g}}
	dealt = []
	for g in range(1, 7):
		if not (ms.call("_card_due", goal.call("c", g)) as Dictionary).is_empty():
			dealt.append(g)
	_check(dealt == [3, 5, 6], "Goal cards: his third, fifth and sixth (%s)" % str(dealt))
	# The card says why it came up (director, 2026-12-08: "whats the point of the cards then").
	_check(SC.why_goal(1, {"goals_before": 0}) == "First career goal"
			and SC.why_goal(2, {"goals_before": 198}) == "200th career goal"
			and SC.why_goal(1, {"goals_before": 40, "milestone_game": true, "game_no": 300}) == "300th game"
			and SC.why_goal(4, {"goals_before": 40, "best_goals": 3}) == "Career-best 4 goals"
			and SC.why_goal(3, {}) == "3 goals today",
			"A goal's card says why: a first, a round number, a milestone game, a best, or his goals today")
	_check(SC.why_touch(25, false) == "25 disposals today" and SC.why_touch(31, true) == "Career-best 31 disposals"
			and SC.ordinal(1) == "1st" and SC.ordinal(22) == "22nd" and SC.ordinal(113) == "113th",
			"A disposals card says why, and counts read 1st, 22nd, 113th")
	var said := str((ms.call("_card_due", touch.call("d", 25)) as Dictionary).get("why", ""))
	var kicked: Dictionary = ms.call("_card_due", goal.call("d", 3))
	_check(said == "25 disposals today" and str(kicked.get("why", "")) == "3 goals today"
			and kicked.get("card") is Dictionary,
			"The match screen hands the card its reason (%s, %s)" % [said, str(kicked.get("why", ""))])
	var built = SC.new().setup("A B", "COL", {"role": "FWD", "goals": 3, "disposals": 5}, "3 goals today")
	var why_l = built.find_child("Why", true, false)
	_check(why_l != null and str(why_l.text).to_lower() == "3 goals today", "The reason is written on the card")
	built.free()
	ms.free()


## The first player a call offers: the id behind a "<prefix><id>" button.
func _first_pick(box: Node, prefix: String) -> String:
	for b in box.find_children(prefix + "*", "Button", true, false):
		var id := str(b.name).trim_prefix(prefix)
		if id != "":
			return id
	return ""


## How players look on the figures (Appearance.gd, data/player_appearance.csv):
## presentation only, never a guess about a real person, never tied to a rating.
func _test_appearance() -> void:
	var db = root.get_node("GameDB")
	# Generated players: from the id alone - stable, and the same whatever the ratings say.
	var fake := Ovr.to({"id": "GEN_1", "generated": true,  "role": "MID"}, 64)
	var again := Ovr.to({"id": "GEN_1", "generated": true,  "role": "RUCK", "potential": 99}, 96)
	var counts := [0, 0, 0, 0, 0, 0]
	for i in range(3000):
		counts[int(db.player_looks({"id": "gen_%d" % i, "generated": true})["skin"])] += 1
	var mix_ok := true
	var total := 0.0
	for w in db.skin_mix:
		total += float(w)
	for t in range(6):
		mix_ok = mix_ok and absf(counts[t] / 3000.0 - float(db.skin_mix[t]) / total) < 0.03
	_check(db.player_looks(fake) == db.player_looks(again) and mix_ok,
			"Generated players' looks come from their id alone, spread like the league (%s)" % str(counts))
	# Real players: their curated row, or the neutral look until one exists - never a random one.
	var curated := 0
	var uncurated_ok := true
	for p in db.players:
		var row: Dictionary = db.appearance.get(db._look_key(p), {})
		if row.is_empty():
			uncurated_ok = uncurated_ok and db.player_looks(p) == Appearance.UNCURATED
		else:
			curated += 1
			uncurated_ok = uncurated_ok and db.player_looks(p) == {"skin": int(row["skin"]), "hair": int(row["hair"])}
	_check(uncurated_ok, "Real players look as curated, or neutral until they are - never guessed")
	# The full look (Club Forge): a real player's style is the plain base,
	# never a guess; a generated one's varies with his id and nothing else.
	var real_ok := true
	for p in db.players.slice(0, 40):
		var full: Dictionary = db.player_appearance(p)
		for k in Appearance.BASE_LOOK:
			if k != "beard_colour":
				real_ok = real_ok and full[k] == Appearance.BASE_LOOK[k]
	_check(real_ok, "A real player's style is the plain base look until it is chosen")
	var styles := {}
	var bald := 0
	var clean := 0
	var inked := 0
	var valid_ok := true
	for i in range(3000):
		var g: Dictionary = db.player_appearance({"id": "gen_%d" % i, "generated": true})
		styles[g["hair_style"]] = true
		bald += 1 if g["hair_style"] == "bald" else 0
		clean += 1 if g["beard"] == "clean" else 0
		inked += 1 if not (g["tattoos"] as Array).is_empty() else 0
		for k in g:
			valid_ok = valid_ok and Appearance.valid(k, g[k])
	_check(db.player_appearance(fake) == db.player_appearance(again) and styles.size() >= 12
			and bald > 30 and bald < 240 and clean > 1200 and clean < 1600 and inked > 600 and inked < 1200 and valid_ok,
			"Generated players vary across the library from their id alone (%d styles, %d bald, %d clean-shaven, %d inked)" % [
					styles.size(), bald, clean, inked])
	# Long sleeves: a player's own, from his id alone - about one in seven, one in four
	# in the wet (everyone who wears them dry still does), and the same every time.
	var dry := 0
	var wet := 0
	var kept := true
	for i in range(3000):
		var id := "gen_%d" % i
		var d := Appearance.long_sleeves(id)
		var w := Appearance.long_sleeves(id, true)
		dry += 1 if d else 0
		wet += 1 if w else 0
		kept = kept and (w or not d) and d == Appearance.long_sleeves(id)
	var fl: Dictionary = db.figure_look(fake)
	_check(dry > 360 and dry < 540 and wet > 630 and wet < 870 and kept
			and fl["long_sleeves"] == Appearance.long_sleeves(str(fake["id"])) and fl["hair_style"] == db.player_appearance(fake)["hair_style"],
			"Long sleeves are a player's own: %d of 3000 dry, %d in the wet, stable per id" % [dry, wet])
	# The figure's draw colour packs kit, sleeves and mirror so the shader reads them back.
	var sv: GDScript = load("res://scripts/ui/match/StoppageVignette.gd")
	var packs := true
	for kit in range(4):
		for sl in [false, true]:
			for mi in [false, true]:
				var code := int(round(float(sv.kit_code(kit, sl, mi)) * 16.0))
				packs = packs and code / 4 == kit and ((code / 2) % 2 == 1) == sl and (code % 2 == 1) == mi
	var plain: Dictionary = db.club_guernsey("COL")
	var hooped := plain.duplicate()
	hooped["sock_hoops"] = 2
	var extra: Array = (sv.figure_material([plain, hooped]) as ShaderMaterial).get_shader_parameter("kit_extra")
	_check(packs and extra.size() == 4 and is_zero_approx((extra[0] as Vector4).y) and int((extra[1] as Vector4).y) == 2,
			"A figure's draw colour carries kit, sleeves and mirror; sock hoops are off unless a kit asks")
	var chosen := {"id": "C_1", "look": {"skin": 5, "hair": 2, "hair_style": "afro", "beard": "nonsense", "scars": 9}}
	var cf: Dictionary = db.player_appearance(chosen)
	_check(cf["hair_style"] == "afro" and cf["beard"] == "clean" and not cf.has("scars")
			and db.player_looks(chosen) == {"skin": 5, "hair": 2} and int(cf["beard_colour"]) == 2,
			"A chosen look is kept where valid, a stale scars key is ignored, and its colours reach the figures")
	# Every curated row is a real player, with a tone, a hair colour, a status and a source.
	var keys := {}
	for p in db.players + db.draftees:
		keys[db._look_key(p)] = true
	var rows_ok := true
	var f := FileAccess.open("res://data/player_appearance.csv", FileAccess.READ)
	var header := f.get_csv_line()
	var n := 0
	while not f.eof_reached():
		var r := f.get_csv_line()
		if r.size() < header.size() or (r.size() == 1 and r[0] == ""):
			continue
		n += 1
		var d := {}
		for j in range(header.size()):
			d[header[j]] = r[j]
		rows_ok = rows_ok and keys.has(db._look_key(d)) and int(d["skin"]) >= 1 and int(d["skin"]) <= 6 \
				and Appearance.HAIR_KEYS.has(d["hair"]) and d["status"] in ["draft", "unsure", "confirmed"] \
				and str(d["source"]).begins_with("http")
	_check(rows_ok and n == db.appearance.size() and curated == n,
			"Every curated look is a real player's, complete and sourced (%d rows)" % n)


## The bounce scene's players, side by side, are MatchSim's: the ruck in the R
## spot and the attending mids in the C, RR and RV spots, in its order.
func _bounce_matches_sim(tokens: Array, sim) -> bool:
	for side in range(2):
		var at: Dictionary = sim.bounce_attendees(side)
		var want := []
		if not (at["ruck"] as Dictionary).is_empty():
			want.append(["R", str(at["ruck"]["id"])])
		var mids: Array = at["mids"]
		for i in range(mids.size()):
			want.append([["C", "RR", "RV"][i], str(mids[i]["id"])])
		var shown := []
		for t in tokens:
			if int(t["side"]) == side:
				shown.append([str(t["slot"]), str(t["id"])])
		if shown != want:
			return false
	return true


## Press answers are rolls with their odds shown (bible §4; director
## 2026-10-18, ch. 30 row 33): each line under an answer gives both ways it
## can land, the odds and the sizes. A real tap on the first answer applies
## the outcome the career's press stream drew, and the sheet after says so.
func _test_press_effects_shown(db) -> void:
	var MC = load("res://scripts/sim/MediaConference.gd")
	_state.media_conference = MC.pick({"club": "COL", "opponent_name": "Carlton", "round": 8,
			"result": {"home": "COL", "away": "CAR", "score": [55, 101]}}, {})
	var opts: Array = _state.media_conference.get("options", [])
	_state.board["confidence"] = 50
	var who: Dictionary = _state.my_list[0]
	who["morale"] = 50
	who.erase("press_lift")
	var hub = load("res://scenes/HubScene.tscn").instantiate()
	root.add_child(hub)
	await _settle()
	if Press.conference(self, hub, true) == null:
		hub.call("_show_media_conference")
		await _settle()
	var PS = load("res://scripts/ui/PressScene.gd")
	var shown := opts.size() == 3
	for i in range(opts.size()):
		var kind: String = MC.kind_of(opts[i], i)
		var c: int = _state.press_chance(i)
		var parts: Dictionary = _state.press_odds_parts(i)
		# Odds as a split bar (row 167): each side's figure at its end, the bar
		# split at the first side's share.
		var fig_a: Control = Press.answer_odds_figure(self, i, "a", hub, true)
		var fig_b: Control = Press.answer_odds_figure(self, i, "b", hub, true)
		var side_a: Control = Press.answer_odds_bar(self, i, hub, true)
		side_a = side_a.find_child("Side_a", false, false) if side_a != null else null
		var line: Control = Press.answer_line(self, i, hub, true)
		var rest: String = MC.SEP.join(parts.get("rest", PackedStringArray()))
		var text: String = MC.SEP.join(Press.answer_line_words(self, i, hub, true))
		shown = shown and int(parts.get("chance", -1)) == c and fig_a != null and fig_a.is_visible_in_tree()
		shown = shown and _plain(fig_a) == "%d%%" % c and fig_b != null and _plain(fig_b) == "%d%%" % (100 - c)
		shown = shown and side_a != null and is_equal_approx(side_a.anchor_right, c / 100.0)
		# Each way's pieces: what happens, then every size it moves.
		shown = shown and Press.answer_way_words(self, i, "a", hub, true) == PS.way_words(str(parts["a"]))
		shown = shown and Press.answer_way_words(self, i, "b", hub, true) == PS.way_words(str(parts["b"]))
		shown = shown and (rest == "" or (line != null and line.is_visible_in_tree() and text == rest))
		# The same words the one-line odds always gave, in their pieces.
		shown = shown and _state.press_odds_line(i).begins_with("%d%% %s" % [c, str(parts["a"])])
		# The Muckraker's twist is on the gate (director 2026-11-06).
		if kind == "criticise":
			shown = shown and text.contains("Gary's headline: 10% less likely") \
					and not text.contains("The Siren gets read upstairs") and not text.contains(MC.FADE_NOTE)
	_check(shown, "Every press answer shows its odds as a split bar, both ways it can land at its ends, and the sizes")
	# The rules paragraph is behind a tap (row 167).
	var rules: Label = Press.rules(self, hub, true)
	var see: Button = Press.rules_tap(self, hub, true)
	var hidden_first: bool = rules != null and not rules.is_visible_in_tree() and see != null and see.text == PS.RULES_SEE
	# The tap sits at the end of his pinned opinion line.
	hidden_first = hidden_first and see.get_parent() != null and str(see.get_parent().name) == "MediaStandingRow"
	var opened: String = await Tap.tap(see) if see != null else "missing"
	await _settle()
	_check(hidden_first and opened == "" and rules.is_visible_in_tree() and see.text == PS.RULES_HIDE
			and rules.text == MC.rules_line(str(_state.media_conference.get("journalist", ""))),
			"The rules are hidden on the gate until a real tap on See the rules shows them (%s)" % ("missing" if rules == null else opened))
	var shut: String = await Tap.tap(see) if see != null else "missing"
	await _settle()
	_check(shut == "" and not rules.is_visible_in_tree() and see.text == PS.RULES_SEE,
			"A second real tap hides the rules again (%s)" % shut)
	var c0: int = _state.press_chance(0)
	var landed := "a" if MC.roll(_state.career_seed, _state.season_year, int(_state.media_conference.get("round", 0)),
			str(_state.media_conference.get("key", "")), 0) <= c0 else "b"
	var fx: Dictionary = MC.effects("criticise", _state.press_context(0))
	var out: Dictionary = fx[landed]
	var jn := str(_state.media_conference.get("journalist", ""))
	var v_before: int = _state.press_standing(jn)
	var answer: Button = Press.answer_button(self, 0, hub, true)
	var tapped: String = await Tap.tap(answer) if answer != null else "missing"
	await _settle()
	var after: Label = Press.outcome_line(self, hub, true)
	_check(tapped == "" and _state.board_confidence() == 50 + int(out["board"])
			and int(who["morale"]) == 50 + int(out["morale"]) and after != null and after.is_visible_in_tree()
			and after.text == str(load("res://scripts/ui/PressScene.gd").outcome_parts(MC.after_line("criticise", landed, fx))[0]) and int(out["board"]) == 1,
			"A real tap on the first answer applies the outcome the press stream drew, and the sheet after says how it landed (%s, %s)" % [tapped, landed])
	# The result's meter (row 167): the odds it was answered on, the side that
	# happened filled, the other left empty.
	var meter: Control = Press.outcome_meter(self, hub, true)
	var other := "b" if landed == "a" else "a"
	var fill_l: ColorRect = Press.outcome_meter_fill(self, landed, meter) if meter != null else null
	var fill_o: ColorRect = Press.outcome_meter_fill(self, other, meter) if meter != null else null
	var fa: Control = Press.outcome_meter_figure(self, "a", hub, true)
	var fb: Control = Press.outcome_meter_figure(self, "b", hub, true)
	_check(meter != null and meter.is_visible_in_tree() and fa != null and _plain(fa) == "%d%%" % c0
			and fb != null and _plain(fb) == "%d%%" % (100 - c0) and fill_l != null and fill_l.anchor_right > 0.0
			and fill_o != null and fill_o.anchor_right == 0.0
			and Press.outcome_chance(self, hub, true) == null,
			"The result shows the odds as a meter, the side that happened filled (%s)" % landed)
	# The pinned line says how he stands with you now, not before the answer.
	var sw_now: Label = Press.standing_word(self, hub, true)
	var v_now: int = _state.press_standing(jn)
	_check(sw_now != null and v_now != v_before and sw_now.text == PS.OPINION % MC.standing_word(v_now),
			"After the answer the pinned line says how he stands with you now (%d to %d: %s)" % [v_before, v_now, "missing" if sw_now == null else sw_now.text])
	var done: Button = Press.outcome_done(self, hub, true)
	var closed: String = await Tap.tap(done) if done != null else "missing"
	await _settle()
	_check(closed == "" and Press.outcome(self, hub, true) == null,
			"A real tap on Done closes the press outcome (%s)" % closed)
	if is_instance_valid(hub):
		hub.queue_free()
	_state.media_conference = {}
	await _settle()


## The press is its own full screen (ruling 3.52): the hub routes to it, a
## real tap answers, the result shows in the scene, and Done returns to the hub.
func _test_press_scene_routed() -> void:
	var MC = load("res://scripts/sim/MediaConference.gd")
	var router = root.get_node("Router")
	_state.media_conference = MC.pick({"club": "COL", "opponent_name": "Carlton", "round": 8,
			"result": {"home": "COL", "away": "CAR", "score": [55, 101]}}, {})
	router.stack = []
	router.go("hub")
	await _settle()
	await _settle()
	var press: Node = current_scene
	_check(press != null and press.name == "PressScene" and router.current() == "press"
			and Press.question(self, press, true) != null,
			"A pending question opens the press conference as its own screen (%s, %s)" % [press.name if press else "-", router.current()])
	var answer: Button = Press.answer_button(self, 0, press, true) if press != null else null
	var tapped: String = await Tap.tap(answer) if answer != null else "missing"
	await _settle()
	var line: Label = Press.outcome_line(self, current_scene, true)
	_check(tapped == "" and current_scene == press and line != null and line.is_visible_in_tree()
			and not _state.media_conference_pending(),
			"A real tap answers and the result shows in the press screen (%s)" % tapped)
	var done: Button = Press.outcome_done(self, current_scene, true)
	var closed: String = await Tap.tap(done) if done != null else "missing"
	await _settle()
	await _settle()
	_check(closed == "" and router.current() == "hub" and current_scene != null and current_scene.name == "HubScene"
			and Press.conference(self, current_scene, true) == null,
			"A real tap on Done returns to the hub (%s, %s)" % [closed, router.current()])
	_state.media_conference = {}


## The press screen at phone size, by real taps (director 2026-11-06, Q4):
## each of the four answers to the Muckraker (the fourth names a player) lands
## in the room and Continue returns to the hub; the Stats Geek shows the
## record; the bottom Skip, the top Skip and Android Back each skip without
## moving anything; Back after an answer leaves.
func _test_press_scene_taps() -> void:
	var MC = load("res://scripts/sim/MediaConference.gd")
	var router = root.get_node("Router")
	_state.set_vignettes_on(false)
	root.size = Vector2i(390, 844)
	var named: Dictionary = _state.my_list[3]
	var other: Dictionary = _state.my_list[4]
	var muck := func() -> Dictionary:
		return MC.pick({"club": "COL", "opponent_name": "Carlton", "round": 8, "year": _state.season_year,
				"result": {"home": "COL", "away": "CAR", "score": [55, 101]},
				"named": {"heavy_loss": {"id": str(named["id"]), "name": str(root.get_node("GameDB").player_display_name(named))}}}, {})
	var open := func(conf: Dictionary) -> Node:
		_state.media_conference = conf
		_state.media_conference["opp"] = "Carlton"
		router.stack = []
		router.go("hub")
		await _settle()
		await _settle()
		return current_scene
	_check((muck.call() as Dictionary).get("options", []).size() == 4,
			"The Muckraker's heavy-loss question offers a fourth answer naming a player")
	var seed_was: int = _state.career_seed
	for i in range(4):
		for p in _state.my_list:
			p.erase("press_lift")
			p.erase("press_wait")
		var press: Node = await open.call(muck.call())
		if i == 3:
			# A career where he takes the call-out personally (director 2026-11-08),
			# so the result shows his opinion of you.
			_state.relations.erase(Trust.player_key(str(named["id"])))
			_state.media_memory.erase("callouts")
			var key3 := str(_state.media_conference.get("key", ""))
			for sd in range(1, 300):
				if MC.roll(sd, _state.season_year, 8, key3, 3) > _state.press_chance(3):
					_state.career_seed = sd
					break
		var label := str((_state.media_conference.get("options", [])[i] as Dictionary).get("label", ""))
		var where: Label = Press.where(self, press, true)
		var answer: Button = Press.answer_button(self, i, press, true)
		var tapped: String = await Tap.tap(answer) if answer != null else "missing"
		await _settle()
		var head: Label = Press.outcome_line(self, press, true)
		var meter: Control = Press.outcome_meter(self, press, true)
		var said: Control = Press.said(self, press, true)
		var named_only := i != 3 or (int(named.get("press_lift", 0)) != 0 and not other.has("press_lift"))
		_check(tapped == "" and press.name == "PressScene" and not _state.media_conference_pending()
				and where != null and where.text == "Round 8 · v Carlton"
				and head != null and head.is_visible_in_tree() and meter != null and meter.is_visible_in_tree()
				and said != null and said.is_visible_in_tree() and Press.answer_button(self, 0, press, true) == null
				and Press.top_skip(self, press, true).disabled and named_only,
				"A real tap on answer %d lands it in the press screen, with its odds and only what it moves (%s; %s)" % [i, tapped, label])
		if i == 3:
			var op: Label = Press.outcome_opinion(self, press, true)
			var want := "%s's opinion of you: 50 → %d out of 100" % [str(root.get_node("GameDB").player_display_name(named)),
					50 - int(MC.CALLOUT_OPINION_DROP)]
			_check(op != null and op.is_visible_in_tree() and op.text == want,
					"After a real tap on the call-out he took personally, the result shows his opinion of you (%s)" % (op.text if op != null else "missing"))
			_state.relations.erase(Trust.player_key(str(named["id"])))
			_state.media_memory.erase("callouts")
			_state.career_seed = seed_was
		var done: Button = Press.outcome_done(self, press, true)
		var closed: String = await Tap.tap(done) if done != null else "missing"
		await _settle()
		await _settle()
		_check(closed == "" and router.current() == "hub" and current_scene.name == "HubScene",
				"A real tap on Continue after answer %d returns to the hub (%s)" % [i, closed])
	# The Stats Geek reads the record on the gate.
	var geek: Dictionary = MC.pick({"club": "COL", "opponent_name": "Carlton", "round": 16, "year": _state.season_year,
			"result": {"home": "COL", "away": "CAR", "score": [80, 83],
			"team": [{"inside50": 54, "clearances": 36}, {"inside50": 41, "clearances": 38}]}}, {})
	var gp: Node = await open.call(geek)
	var rec: Label = Press.record(self, gp, true)
	var jn: Label = Press.journalist(self, gp, true)
	var g1: Button = Press.answer_button(self, 1, gp, true)
	_check(rec != null and rec.is_visible_in_tree() and jn != null and jn.text == "Dev Mehta"
			and Press.answer_button(self, 3, gp, true) == null,
			"The Stats Geek's gate shows who asks and the record line, with three answers")
	var gt: String = await Tap.tap(g1) if g1 != null else "missing"
	await _settle()
	_check(gt == "" and Press.outcome_line(self, gp, true) != null,
			"A real tap answers the Stats Geek in the room (%s)" % gt)
	router.handle_back(true)
	await _settle()
	await _settle()
	_check(router.current() == "hub", "Back after an answer leaves the press screen for the hub")
	# Each way of saying nothing: nothing moves and his standing stays.
	var ways := ["MediaSkip", "MediaTopSkip", "back"]
	for way in ways:
		var before: int = _state.press_standing("muckraker")
		var conf: Dictionary = muck.call()
		var key := str(conf.get("key", ""))
		_state.media_memory.erase(key)
		var sp: Node = await open.call(conf)
		var why := ""
		if way == "back":
			router.handle_back(true)
		else:
			# With the answers on the page the bar's way out says so: "Skip, say nothing".
			var b: Button = Press.top_skip(self, sp) if way == "MediaTopSkip" else Press.skip_button(self, sp)
			why = await Tap.tap(b) if b != null else "missing"
		await _settle()
		await _settle()
		_check(why == "" and router.current() == "hub" and not _state.media_conference_pending()
				and _state.media_memory.has(key) and _state.press_standing("muckraker") == before,
				"%s skips the press: back to the hub, nothing moved (%s)" % ["Android Back" if way == "back" else way, why])
	_state.media_conference = {}


func _settle() -> void:
	for i in range(6):
		await process_frame


## TODO row 25: every pre-match call sits before Start, the side included.
## Play match opens the setup; Change the side opens the same Team selection the
## hub's Team does; the new side is the one that plays. Real taps (tests/tap.gd).
func _test_match_day_setup() -> void:
	_state.set_vignettes_on(false)
	var db = root.get_node("GameDB")
	var router = root.get_node("Router")
	_state.reset()
	_state.replay_seed = SUITE_SEED
	_state.start_season("COL", db.club_list("COL"))
	_state.set_setting("seen_weekly_loop_intro", true)
	root.size = Vector2i(390, 844)
	router.stack = ["hub"]
	var hub: Control = load("res://scenes/HubScene.tscn").instantiate()
	root.add_child(hub)
	await _settle()
	hub.call("_on_play_match")
	await _settle()
	var ms: Node = current_scene
	_check(ms != null and ms.name == "MatchScene" and _state.match_day_setup_open(),
			"Play match opens the match-day setup, nothing bounced yet")
	var side: Control = Match.change_side(self, ms, true) if ms != null else null
	var start: Control = Match.start_button(self, ms, true) if ms != null else null
	_check(side != null and start != null and (start as Button).text == "Start",
			"The setup has Change the side and Start (%s)" % ((start as Button).text if start else "-"))
	# The side is its own row above the calls, and the whole pre-match is one
	# phone screen (director, 2026-11-12: "one screen, tap to change").
	var side_row: Node = Match.side_row(self, ms, true) if ms != null else null
	var calls_head: Control = Match.calls_heading(self, ms, true) if ms != null else null
	_check(side != null and side_row != null and side_row.is_ancestor_of(side) and calls_head != null
			and side.get_global_rect().end.y <= calls_head.get_global_rect().position.y + 1.0
			and side.has_meta("answer") and _plain(side.get_meta("answer")) == "Change the side"
			and side.size.y >= 43.5,
			"Change the side is its own thumb-sized row above your calls (%s)" % (_plain(side.get_meta("answer")) if side != null and side.has_meta("answer") else "-"))
	var setup_fit := _break_fit(Match.coach_box(self, ms, true))
	_check(setup_fit[0] <= setup_fit[1] + 1.0 and start != null
			and Rect2(Vector2.ZERO, Vector2(390, 844)).encloses(start.get_global_rect()),
			"The whole pre-match fits one phone screen at 390x844, Start in view, nothing scrolls (%.0f of %.0f)" % [setup_fit[0], setup_fit[1]])
	var sim_side: int = _state.pending_sim.moment_side
	var dropped := str(_state.pending_sim.squads[sim_side].ground[0]["id"])
	var why: String = await Tap.tap(side)
	await _settle()
	var sel: Node = current_scene
	_check(why == "" and sel != null and sel.name == "SelectionScene",
			"A tap on Change the side opens Team selection (%s)" % why)
	_state.set_selection({"OUT": [dropped]})
	if sel != null:
		sel.call("_build")
		await _settle()
	var back: Control = Selection.back_to_match_day_button(self, sel, true) if sel != null else null
	why = await Tap.tap(back)
	await _settle()
	ms = current_scene
	var ids := []
	for p in _state.pending_sim.squads[sim_side].ground:
		ids.append(str(p["id"]))
	_check(why == "" and ms != null and ms.name == "MatchScene" and not ids.has(dropped)
			and _state.match_day_setup_open(),
			"Back to match day: the setup again, with the new side (%s)" % why)
	start = Match.start_button(self, ms, true) if ms != null else null
	why = await Tap.tap(start)
	await _settle()
	_check(why == "" and not _state.match_day_setup_open() and Match.change_side(self, ms, true) == null,
			"Start bounces the ball and the side is no longer open (%s)" % why)
	# The hub's Team is the same screen.
	router.stack = ["hub"]
	router.go("selection")
	await _settle()
	_check(current_scene != null and current_scene.name == "SelectionScene"
			and Selection.back_to_match_day_button(self, current_scene, true) == null,
			"Team from the hub is the same Team selection, with no match-day way back")
	if current_scene != null:
		current_scene.queue_free()
	if is_instance_valid(hub):
		hub.queue_free()
	_state.pending_sim = null
	_state.side_from_match = false
	await _settle()


## The match preview (director, 2026-11-07: "It deserves its own place in the pre
## game flow"; "Own step before setup"). Real taps on a phone: Play match opens
## the preview, nothing prepared; its Back and Android Back return to the hub with
## nothing started; Continue opens the match-day setup, and full time's way back
## is the hub (the preview is not left under the match).
func _test_match_preview() -> void:
	_state.set_vignettes_on(false)
	_state.set_match_way("watch")
	var db = root.get_node("GameDB")
	var router = root.get_node("Router")
	_state.reset()
	_state.replay_seed = SUITE_SEED
	_state.start_season("COL", db.club_list("COL"))
	_state.set_setting("seen_weekly_loop_intro", true)
	_state.tutorials = false
	root.size = Vector2i(390, 844)
	var round_at: int = _state.season.round_index
	var open_preview := func() -> String:
		router.stack = []
		router.go("hub")
		await _settle()
		var hub: Node = current_scene
		var play: Button = Hub.play_button(self, hub, true) if hub != null else null
		if play == null:
			return "no Play match"
		var why: String = await Tap.tap(play)
		await _settle()
		return why
	var why: String = await open_preview.call()
	var pv: Node = current_scene
	_check(why == "" and pv != null and pv.name == "MatchPreviewScene" and _state.pending_sim == null
			and router.current() == "preview",
			"A real tap on Play match opens the match preview, nothing set up yet (%s)" % why)
	var cont: Button = MatchPreview.continue_button(self, pv, true) if pv != null else null
	var view := Rect2(Vector2.ZERO, Vector2(root.size))
	_check(pv != null and MatchPreview.week_page(self, pv, true) != null
			and MatchPreview.week_heading(self, pv, true) != null
			and MatchPreview.week_clubs(self, pv, true) != null and MatchPreview.key_matchups(self, pv, true) == null
			and Match.head_to_head(self, pv, true) != null,
			"The preview holds the week: the round, you and them, line against line")
	_check(cont != null and cont.size.y >= 56.0 and cont.size.x >= 300.0
			and view.encloses(cont.get_global_rect()),
			"Continue is thumb-sized, across the page and on screen (%s)" % (str(cont.get_global_rect()) if cont else "-"))
	# Back (the top bar's, a real tap): the hub, nothing started.
	var back: Control = MatchPreview.back_button(self, pv, true) if pv != null else null
	why = await Tap.tap(back)
	await _settle()
	_check(why == "" and current_scene != null and current_scene.name == "HubScene" and _state.pending_sim == null
			and _state.season.round_index == round_at,
			"A real tap on Back returns to the hub with nothing started (%s)" % why)
	# Android Back: the same.
	why = await open_preview.call()
	_check(why == "" and current_scene != null and current_scene.name == "MatchPreviewScene",
			"Play match opens the preview again (%s)" % why)
	router.handle_back(true)
	await _settle()
	_check(current_scene != null and current_scene.name == "HubScene" and _state.pending_sim == null,
			"Android Back returns to the hub with nothing started")
	# Continue: the match-day setup, the preview off the back stack.
	why = await open_preview.call()
	cont = MatchPreview.continue_button(self, current_scene, true) if current_scene != null else null
	why = await Tap.tap(cont)
	await _settle()
	var ms: Node = current_scene
	_check(why == "" and ms != null and ms.name == "MatchScene" and _state.match_day_setup_open()
			and Match.start_button(self, ms, true) != null,
			"A real tap on Continue opens the match-day setup, nothing bounced yet (%s)" % why)
	_check(router.stack == ["hub", "match"], "The preview is not left under the match: %s" % str(router.stack))
	if ms != null:
		ms.queue_free()
	_state.pending_sim = null
	_state.pending_match = {}
	await _settle()


## Director's bug (2026-11-06): the calls you set on the match-day setup are
## still set after Change the side, on screen and in the match; a call the new
## side breaks (a dropped player) goes back to the assistant's pick for that
## call only. Real taps (tests/tap.gd).
func _test_side_keeps_calls() -> void:
	_state.set_vignettes_on(false)
	var db = root.get_node("GameDB")
	var router = root.get_node("Router")
	_state.reset()
	_state.replay_seed = SUITE_SEED
	_state.start_season("COL", db.club_list("COL"))
	_state.set_setting("seen_weekly_loop_intro", true)
	root.size = Vector2i(390, 844)
	router.stack = ["hub"]
	var hub: Control = load("res://scenes/HubScene.tscn").instantiate()
	root.add_child(hub)
	await _settle()
	hub.call("_on_play_match")
	await _settle()
	var ms: Node = current_scene
	var sim = _state.pending_sim
	var side: int = sim.moment_side
	var taps := []
	# Every call away from what the sheet opened with.
	var plan := "attacking" if _state.club_plan != "attacking" else "contest"
	await _tap_named(ms, "PlanPicker_" + plan, taps)
	await _tap_named(ms, "PepPicker_fire_up", taps)
	var tag := _first_pick(Match.tag_picker(self, ms, true), "TagPickerGrid_")
	await _tap_named(ms, "TagPickerGrid_" + tag, taps)
	var tagger := _first_pick(Match.tagger_picker(self, ms, true), "TaggerPickerGrid_")
	await _tap_named(ms, "TaggerPickerGrid_" + tagger, taps)
	var def_was := ""
	var def_key := ""
	for k in ["both", "man", "loose", "cover"]:
		if Match.defence_choice(self, k, ms, true) == null:
			continue
		if _is_chosen(ms, "DefenceSetupPicker_" + k):
			def_was = k
		elif def_key == "":
			def_key = k
	await _tap_named(ms, "DefenceSetupPicker_" + def_key, taps)
	# A forward to play through, who isn't the tagger.
	var picked := ""
	var fp: Node = Match.focus_picker(self, "focus_fwd", ms, true)
	if fp != null:
		for b in Match.focus_choices(self, "focus_fwd", fp):
			var id := str(b.name).trim_prefix("FocusPicker_focus_fwdGrid_")
			if picked == "" and id != "" and id != tagger:
				picked = id
	await _tap_named(ms, "FocusPicker_focus_fwdGrid_" + picked, taps)
	_check(taps.is_empty() and tag != "" and tagger != "" and def_key != "" and picked != ""
			and _is_chosen(ms, "FocusPicker_focus_fwdGrid_" + picked),
			"Real taps set a plan, pep talk, tag, tagger, defensive set-up (%s, was %s) and a forward to play through (%s)"
			% [def_key, def_was, str(taps)])
	# Change the side, swap one midfielder nobody's call needs, come back.
	# The sheet's calls go into the match on the tap, so the loose man the
	# defensive set-up names is read after it, not from the opening pick.
	await _tap_named(ms, "ChangeSide", taps)
	var loose_now := str(sim.interceptor[side])
	var busy := {tagger: true, picked: true, loose_now: true}
	var spare := ""
	for p in sim.squads[side].ground:
		if spare == "" and not busy.has(str(p["id"])) and str(p.get("role", "")) == "MID":
			spare = str(p["id"])
	var sel: Node = current_scene
	_state.set_selection({"OUT": [spare]})
	sel.call("_build")
	await _settle()
	await _tap_named(sel, "BackToMatchDay", taps)
	ms = current_scene
	var nsim = _state.pending_sim
	var t: Dictionary = nsim.tactics[side]
	_check(taps.is_empty() and ms != null and ms.name == "MatchScene" and nsim != sim
			and not nsim.taking_part(side, spare),
			"Back to match day with the new side (%s)" % str(taps))
	_check(_is_chosen(ms, "PlanPicker_" + plan) and _is_chosen(ms, "PepPicker_fire_up")
			and _is_chosen(ms, "TagPickerGrid_" + tag) and _is_chosen(ms, "TaggerPickerGrid_" + tagger)
			and _is_chosen(ms, "DefenceSetupPicker_" + def_key) and _is_chosen(ms, "FocusPicker_focus_fwdGrid_" + picked),
			"After Change the side every call is still selected on the sheet")
	_check(str(t.get("gameplan", "")) == plan and str(t.get("pep", "")) == "fire_up"
			and str(t.get("tag_id", "")) == tag and str(t.get("tagger_id", "")) == tagger
			and str(t.get("focus_fwd", "")) == picked
			and str(nsim.interceptor[side]) == loose_now,
			"The new match holds the same calls (%s, loose %s/%s)" % [str(t), str(nsim.interceptor[side]), loose_now])
	# Now drop the forward played through and the tagger.
	await _tap_named(ms, "ChangeSide", taps)
	sel = current_scene
	_state.set_selection({"OUT": [spare, picked, tagger]})
	sel.call("_build")
	await _settle()
	await _tap_named(sel, "BackToMatchDay", taps)
	ms = current_scene
	var nsim2 = _state.pending_sim
	t = nsim2.tactics[side]
	_check(taps.is_empty() and nsim2 != nsim and not nsim2.taking_part(side, picked)
			and not nsim2.taking_part(side, tagger),
			"Back again without the forward played through and the tagger (%s)" % str(taps))
	_check(str(t.get("focus_fwd", "")) == "" and _is_chosen(ms, "FocusPicker_focus_fwdGrid_"),
			"The dropped forward's Play through pick goes back to no one (%s)" % str(t.get("focus_fwd", "")))
	_check(_is_chosen(ms, "TaggerPickerGrid_") and str(t.get("tagger_id", "")) == "",
			"The dropped tagger's job goes back to the assistant's pick")
	_check(_is_chosen(ms, "PlanPicker_" + plan) and _is_chosen(ms, "PepPicker_fire_up")
			and _is_chosen(ms, "TagPickerGrid_" + tag) and _is_chosen(ms, "DefenceSetupPicker_" + def_key)
			and str(t.get("gameplan", "")) == plan and str(t.get("pep", "")) == "fire_up"
			and str(t.get("tag_id", "")) == tag,
			"Every other call is kept, the tag on their player included (%s)" % str(t))
	# The calls reach the match: Start plays them.
	await _tap_named(ms, "StartQuarter", taps)
	# The quarter's own record: the play may already have reached the break,
	# which clears the talk.
	t = nsim2.tactics_history[0]["plans"][side]
	_check(taps.is_empty() and not _state.match_day_setup_open() and str(t.get("gameplan", "")) == plan
			and str(t.get("pep", "")) == "fire_up" and str(t.get("tag_id", "")) == tag,
			"Start plays the kept calls (%s %s)" % [str(taps), str(t)])
	router.stack = ["hub"]
	if current_scene != null:
		current_scene.queue_free()
	if is_instance_valid(hub):
		hub.queue_free()
	_state.pending_sim = null
	_state.side_from_match = false
	await _settle()


## A real tap on the named control under `scene`; what went wrong goes in `taps`.
func _tap_named(scene: Node, node_name: String, taps: Array) -> void:
	var c: Control = scene.find_child(node_name, true, false) if scene != null else null
	var why: String = await _tap_call(scene, c) if c != null else "missing"
	if why != "":
		taps.append("%s: %s" % [node_name, why])
	await _settle()


## Whether the named choice is the outlined (chosen) one.
func _is_chosen(scene: Node, node_name: String) -> bool:
	var b: Button = scene.find_child(node_name, true, false) if scene != null else null
	return b != null and b.get_theme_stylebox("normal").border_width_left == 2


# ---------------------------------------------------------------------------
# Vignettes On/Off (Settings, ROADMAP §1.11)
# ---------------------------------------------------------------------------
## The setting is in the options at a phone's size and a PC's, takes a real
## tap, and stays put across a reload of the settings.
func _test_vignettes_setting() -> void:
	_state.set_vignettes_on(true)
	var options = load("res://scripts/ui/OptionsSheet.gd")
	for sz in [Vector2i(390, 844), Vector2i(1280, 720)]:
		var tag := "%dx%d" % [sz.x, sz.y]
		root.size = sz
		var host := Control.new()
		host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		root.add_child(host)
		host.size = Vector2(sz)
		var sheet: Control = options.open(host, true)
		await _settle()
		var on: Button = Sheets.setting(self, "Vignettes", "on", sheet, true)
		var off: Button = Sheets.setting(self, "Vignettes", "off", sheet, true)
		_check(on != null and off != null and _text(sheet).contains("Vignettes"),
				"Settings has a Vignettes On/Off row (%s)" % tag)
		if off != null:
			await Sheets.turn_to(self, off)
			_check((await Tap.tap(off)) == "", "Vignettes Off takes a real tap (%s)" % tag)
			await _settle()
			_check(not _state.vignettes_on(), "Off turns the vignettes off (%s)" % tag)
		# Battery saver: a real tap caps drawing at 30 frames a second, and Off
		# puts it back to 60.
		if tag == "390x844":
			var saver: Button = Sheets.setting(self, "BatterySaver", "on", sheet, true)
			await Sheets.turn_to(self, saver)
			var tapped: String = await Tap.tap(saver) if saver != null else "missing"
			await _settle()
			_check(tapped == "" and _state.battery_saver() and Engine.max_fps == _state.FPS_SAVER,
					"Battery saver On caps drawing at 30 a second (%s, %d)" % [tapped, Engine.max_fps])
			var normal: Button = Sheets.setting(self, "BatterySaver", "off", sheet, true)
			tapped = await Tap.tap(normal) if normal != null else "missing"
			await _settle()
			_check(tapped == "" and not _state.battery_saver() and Engine.max_fps == _state.FPS_NORMAL,
					"Battery saver Off puts it back to 60 (%s)" % tapped)
			# Graphics: a real tap on Low keeps it for the next 3D match; High is the look as built.
			_check(_state.graphics_quality() == Oval3DQuality.HIGH, "Graphics starts at High")
			var low: Button = Sheets.setting(self, "Graphics", "low", sheet, true)
			await Sheets.turn_to(self, low)
			tapped = await Tap.tap(low) if low != null else "missing"
			await _settle()
			_check(tapped == "" and _state.graphics_quality() == Oval3DQuality.LOW,
					"Graphics Low takes a real tap (%s)" % tapped)
			var high: Button = Sheets.setting(self, "Graphics", "high", sheet, true)
			tapped = await Tap.tap(high) if high != null else "missing"
			await _settle()
			_check(tapped == "" and _state.graphics_quality() == Oval3DQuality.HIGH,
					"Graphics High puts the full look back (%s)" % tapped)
		host.queue_free()
		await _settle()
		# A reload: a fresh read of the settings file, and a fresh career state.
		var cfg := ConfigFile.new()
		_check(cfg.load(_state.settings_path) == OK and cfg.get_value("ui", "vignettes", true) == false,
				"Off is saved with the settings (%s)" % tag)
		_state.reset()
		_check(not _state.vignettes_on(), "Off survives a reload (%s)" % tag)
		host = Control.new()
		host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		root.add_child(host)
		host.size = Vector2(sz)
		sheet = options.open(host, true)
		await _settle()
		on = Sheets.setting(self, "Vignettes", "on", sheet, true)
		if on != null:
			await Sheets.turn_to(self, on)
			_check((await Tap.tap(on)) == "", "Vignettes On takes a real tap (%s)" % tag)
			await _settle()
			_check(_state.vignettes_on(), "On turns them back on (%s)" % tag)
		# Screen size, on a desktop: a finger on TV makes the game bigger.
		var tv: Button = Sheets.setting(self, "ScreenSize", "tv", sheet, true)
		_check(tv != null and Sheets.setting(self, "Fullscreen", "on", sheet, true) != null,
				"Settings has Screen size and Full screen on a desktop (%s)" % tag)
		if tv != null:
			await Sheets.turn_to(self, tv)
			_check((await Tap.tap(tv)) == "", "TV takes a real tap (%s)" % tag)
			await _settle()
			_check(_state.screen_size() == "tv" and is_equal_approx(float(root.get_node("ScreenLayout").ui_scale), 1.6),
					"TV is kept and applied (%s)" % tag)
			_state.set_screen_size("standard")
			await _settle()
		# Phone is portrait only (director, 2026-11-05: "Drop landscape"): no
		# Screen row on a desktop or a phone, and an older saved landscape loads
		# as portrait.
		_check(Sheets.setting(self, "Orientation", "portrait", sheet, true) == null,
				"A desktop has no Screen orientation row (%s)" % tag)
		load("res://scripts/core/ScreenLayout.gd").force_web_phone = true
		host.queue_free()
		host = Control.new()
		host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		root.add_child(host)
		host.size = Vector2(sz)
		sheet = options.open(host, true)
		await _settle()
		_check(Sheets.setting(self, "Orientation", "landscape", sheet, true) == null
				and Sheets.setting(self, "Orientation", "auto", sheet, true) == null
				and Sheets.setting(self, "Orientation", "portrait", sheet, true) == null,
				"A phone's Settings has no Screen row: portrait only (%s)" % tag)
		for old in ["landscape", "auto", "junk"]:
			_state.set_setting("screen_orientation", old)
			_state.clamp_saved_orientation()
			var cfg2 := ConfigFile.new()
			_check(cfg2.load(_state.settings_path) == OK and cfg2.get_value("ui", "screen_orientation") == "portrait",
					"A saved '%s' loads as portrait (%s)" % [old, tag])
		var cfg3 := ConfigFile.new()
		if cfg3.load(_state.settings_path) == OK and cfg3.has_section_key("ui", "screen_orientation"):
			cfg3.erase_section_key("ui", "screen_orientation")
			cfg3.save(_state.settings_path)
		_state.clamp_saved_orientation()
		var cfg4 := ConfigFile.new()
		_check(cfg4.load(_state.settings_path) != OK or not cfg4.has_section_key("ui", "screen_orientation"),
				"No saved orientation stays unsaved after the clamp (%s)" % tag)
		var gs_src := FileAccess.get_file_as_string("res://scripts/state/GameState.gd")
		var ready_body := gs_src.substr(gs_src.find("func _ready("))
		ready_body = ready_body.substr(0, ready_body.find("\nfunc ", 1))
		_check(ready_body.contains("clamp_saved_orientation()"),
				"GameState._ready clamps the saved orientation (%s)" % tag)
		# First tap (director, 2026-11-05): a phone's browser goes fullscreen and
		# holds portrait from a tap's release (the browser's user gesture), once.
		var sl_node: Node = root.get_node("ScreenLayout")
		sl_node.page_lock_done = false
		sl_node.page_lock_sent.clear()
		var key_ev := InputEventKey.new()
		key_ev.pressed = true
		key_ev.keycode = KEY_A
		sl_node._input(key_ev)
		var press := InputEventScreenTouch.new()
		press.pressed = true
		sl_node._input(press)
		var right := InputEventMouseButton.new()
		right.button_index = MOUSE_BUTTON_RIGHT
		sl_node._input(right)
		var no_early: bool = sl_node.page_lock_sent.is_empty()
		var lift := InputEventScreenTouch.new()
		sl_node._input(lift)
		var click_up := InputEventMouseButton.new()
		click_up.button_index = MOUSE_BUTTON_LEFT
		sl_node._input(click_up)
		await process_frame
		sl_node._input(lift)
		_check(no_early and sl_node.page_lock_sent.size() == 1 and sl_node.page_lock_done
				and sl_node.page_lock_sent[0].contains("requestFullscreen")
				and sl_node.page_lock_sent[0].contains("document.documentElement")
				and sl_node.page_lock_sent[0].contains("lock(o)")
				and sl_node.page_lock_sent[0].ends_with("})('portrait');"),
				"A phone browser's first tap release sends the page fullscreen portrait lock once; not a key, a press or a right click (%s)" % tag)
		load("res://scripts/core/ScreenLayout.gd").force_web_phone = false
		var sl_cls = load("res://scripts/core/ScreenLayout.gd")
		_check(sl_cls.page_lock_for(["web", "web_android"]) and sl_cls.page_lock_for(["web", "web_ios"])
				and not sl_cls.page_lock_for(["web"]) and not sl_cls.page_lock_for(["android"])
				and not sl_cls.page_lock_for(["ios"]) and not sl_cls.page_lock_for([]),
				"Only a phone's browser gets the page lock: not a PC browser, a native phone or a desktop (%s)" % tag)
		sl_node.page_lock_done = false
		sl_node.page_lock_sent.clear()
		await process_frame
		sl_node._input(lift)
		_check(sl_node.page_lock_sent.is_empty() and not sl_node.page_lock_done,
				"A desktop's tap sends no page lock (%s)" % tag)
		var proj := FileAccess.get_file_as_string("res://project.godot")
		_check(proj.replace("\r", "").contains("window/handheld/orientation=1\n") and int(ProjectSettings.get_setting("display/window/handheld/orientation")) == DisplayServer.SCREEN_PORTRAIT,
				"project.godot locks handhelds to portrait (%s)" % tag)
		host.queue_free()
		await _settle()


# ---------------------------------------------------------------------------
# Game feel (director, 2026-10-11): button sounds, vibration, reduced motion
# ---------------------------------------------------------------------------
## Every effect runs with its setting on and is skipped with it off: the
## sound, the buzz and the motion of a press, a choice, a big moment, an
## attention pulse and a living background. Read from Feel's own record of
## what it started (Feel.heard / felt / moved), and from the nodes.
func _test_game_feel_effects() -> void:
	var feel = load("res://scripts/ui/Feel.gd")
	var uk = load("res://scripts/ui/UiKit.gd")
	feel.force_phone = true
	feel.test_motion = true
	root.size = Vector2i(390, 844)
	var host := Control.new()
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(host)
	host.size = Vector2(390, 844)
	var bd = load("res://scripts/ui/ClubBackdrop.gd").new().setup("COL")
	host.add_child(bd)
	var v: VBoxContainer = uk.vbox(8)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.add_child(v)
	var main: Button = uk.btn("Play match", uk.HEADING, true)
	main.name = "FeelMain"
	v.add_child(main)
	var soft: Button = uk.btn("Training", uk.BODY)
	v.add_child(soft)
	var grid: GridContainer = uk.choice_grid("FeelChoice", [["a", "Attack"], ["b", "Defend"]], "a", 2)
	v.add_child(grid)
	var big: Label = uk.lbl("Won by 23", 30, uk.TEXT, true)
	v.add_child(big)
	await _settle()
	var run := func() -> Dictionary:
		feel.clear()
		var r := {}
		r["main"] = await Tap.tap(main)
		r["tick"] = await Tap.tap(grid.find_child("FeelChoice_b", true, false))
		uk.land(big)
		uk.attention(soft, 0.0)
		uk.drift(bd, func(_t: float) -> void: bd.queue_redraw(), 0.3, 6.0)
		for i in range(4):
			await process_frame
		r["heard"] = feel.heard.duplicate()
		r["felt"] = feel.felt.duplicate()
		r["moved"] = feel.moved.duplicate()
		return r
	var on: Dictionary = await run.call()
	_check(on["main"] == "" and on["tick"] == "", "The feel buttons take real taps (%s, %s)" % [on["main"], on["tick"]])
	_check(on["heard"] == ["main", "tick", "land"],
			"On: a boot for the main action, a stud tick for a choice, the sting for a big moment (%s)" % str(on["heard"]))
	_check(on["felt"] == [22, 10, 40], "On: a phone buzzes for each, firmest for the big moment (%s)" % str(on["felt"]))
	_check(on["moved"].has("press") and on["moved"].has("land") and on["moved"].has("attention") and on["moved"].has("drift"),
			"On: the press-in, the landing, the pulse and the living background all move (%s)" % str(on["moved"]))
	# The pulse and the background stop: nothing left drawing once they're done.
	await create_timer(2.2).timeout
	var draws := [0]
	var count := func() -> void: draws[0] += 1
	bd.draw.connect(count)
	await create_timer(0.6).timeout
	bd.draw.disconnect(count)
	_check(draws[0] == 0 and bd.find_child("Drift", true, false) == null and soft.modulate == Color.WHITE
			and is_equal_approx(big.scale.x, 1.0),
			"Then everything holds still: no redraws, no timer, colour and size back to rest (%d)" % draws[0])
	_state.set_sounds_muted(true)
	var quiet: Dictionary = await run.call()
	_check(quiet["heard"].is_empty() and quiet["felt"] == [22, 10, 40],
			"Mute: no sound starts; the buzz still comes (%s)" % str(quiet["heard"]))
	_state.set_sounds_muted(false)
	_state.set_volume(0)
	var zero: Dictionary = await run.call()
	_check(zero["heard"].is_empty(), "Volume 0: no sound starts either (%s)" % str(zero["heard"]))
	_state.set_volume(100)
	_state.set_haptics_on(false)
	var still: Dictionary = await run.call()
	_check(still["felt"].is_empty() and still["heard"] == ["main", "tick", "land"],
			"Vibration Off: no buzz; the sounds still play (%s)" % str(still["felt"]))
	_state.set_haptics_on(true)
	await create_timer(2.2).timeout
	_state.set_reduced_motion(true)
	var calm: Dictionary = await run.call()
	_check(calm["moved"].is_empty() and is_equal_approx(main.scale.x, 1.0) and is_equal_approx(big.scale.x, 1.0)
			and soft.modulate == Color.WHITE,
			"Reduced motion: nothing presses in, lands, pulses or drifts (%s)" % str(calm["moved"]))
	_check(calm["heard"] == ["main", "tick", "land"] and calm["felt"] == [22, 10, 40],
			"Reduced motion keeps the sound and the buzz (their own settings)")
	_check(_state.screen_shake_on() and not uk.motion_on(),
			"Reduced motion stills the screen even with Screen shake on")
	_state.set_reduced_motion(false)
	feel.force_phone = false
	var pc: Dictionary = await run.call()
	_check(pc["felt"].is_empty(), "On a PC nothing buzzes")
	feel.test_motion = false
	feel.clear()
	host.queue_free()
	await _settle()
	# The sounds: made in-repo (tools/audio/build_feel.py), each one short and small.
	var bad := []
	for kind in feel.SOUNDS:
		var path := "res://assets/audio/feel/" + str(feel.SOUNDS[kind][0])
		var s := load(path) as AudioStream
		var f := FileAccess.open(path, FileAccess.READ)
		var bytes := f.get_length() if f != null else 0
		if not (s != null and s.get_length() > 0.02 and s.get_length() < 1.5 and bytes > 0 and bytes < 60000):
			bad.append("%s (%.2f s, %d bytes)" % [path.get_file(), s.get_length() if s != null else 0.0, bytes])
	_check(bad.is_empty() and feel.SOUNDS.size() == 5,
			"Every feel sound loads, is short and under 60 KB (%s)" % ", ".join(bad))


## The break's pulse is only for a call the quarter broke.
func _test_broken_calls() -> void:
	var notes = load("res://scripts/ui/match/MatchNotes.gd")
	var last := {"focus_id": "p1", "interceptor_id": "p2", "spare_minder_id": "p3", "tag_id": "o9"}
	var res := {"tag_drops": [{"side": 0, "q": 2, "id": "o9"}]}
	var hurt := [{"side": 0, "q": 2, "id": "p1"}, {"side": 0, "q": 2, "id": "p2"}, {"side": 0, "q": 2, "id": "p3"}]
	_check(notes.broken_calls(res, hurt, 0, 3, last) == ["TagPicker", "DefenceSetupPicker"],
			"Half time: the tag the match ended and a defensive set-up man gone off hurt need the coach, once; an old play-through key never")
	_check(notes.broken_calls({}, [], 0, 3, last).is_empty(),
			"Nothing broken, nothing pulses: an untouched call never nags")
	_check(notes.broken_calls(res, hurt, 0, 1, {}).is_empty(), "Before the first bounce nothing pulses")


## The same seeded match, the same calls, with vignettes on and off: every
## call still comes and is made, no scene is ever built with them off, and
## the football is identical. Then the hub's Play match, the press conference
## and the awards night with them off.
func _test_vignettes_off_match() -> void:
	var with_on: Dictionary = await _drive_match(true)
	var with_off: Dictionary = await _drive_match(false)
	print("Vignettes on: %d scenes, calls %s, %s. Off: %d scenes, calls %s, %s." % [int(with_on["vignettes"]),
			str(with_on["kinds"]), str(with_on["score"]), int(with_off["vignettes"]), str(with_off["kinds"]),
			str(with_off["score"])])
	_check(int(with_on["vignettes"]) > 0, "With vignettes on, the match plays its scenes (%d)" % int(with_on["vignettes"]))
	_check(int(with_off["vignettes"]) == 0, "With vignettes off, no scene is built at any point (%d)" % int(with_off["vignettes"]))
	_check(not (with_off["kinds"] as Array).is_empty() and with_off["kinds"] == with_on["kinds"],
			"With vignettes off every call still comes, the same ones (%s)" % str(with_off["kinds"]))
	_check((with_off["kinds"] as Array).has("bounce") and bool(with_off["bounce_facts"]),
			"The centre ball-up call comes as a card, with its facts (%s)" % str(with_off["kinds"]))
	_check(int(with_off["chosen"]) == int(with_off["offered"]) and int(with_off["offered"]) > 0,
			"Every call offered with vignettes off is chosen by the coach (%d of %d)" % [int(with_off["chosen"]), int(with_off["offered"])])
	_check(with_off["score"] == with_on["score"], "The same result with vignettes on or off (%s v %s)"
			% [str(with_on["score"]), str(with_off["score"])])
	_check(with_off["events"] == with_on["events"], "The same match events, every one")
	_check(with_off["players"] == with_on["players"], "The same player stats")
	_state.set_bounce_scene_every_match(false)

	# The hub: Play match goes straight to the match, no banner scene.
	_state.set_vignettes_on(false)
	var db = root.get_node("GameDB")
	_state.reset()
	_state.replay_seed = SUITE_SEED
	_state.start_season("COL", db.club_list("COL"))
	_state.set_setting("seen_weekly_loop_intro", true)
	root.size = Vector2i(390, 844)
	var seen := [0]
	var watch := func(n: Node) -> void:
		if str(n.name).contains("Vignette") or str(n.name) == "PreMatch":
			seen[0] += 1
	node_added.connect(watch)
	var hub: Control = load("res://scenes/HubScene.tscn").instantiate()
	root.add_child(hub)
	await _settle()
	hub.call("_on_play_match")
	await _settle()
	_check(seen[0] == 0 and _state.pending_sim != null and current_scene != null and current_scene.name == "MatchScene",
			"Play match goes straight to the match with vignettes off (%d scenes)" % seen[0])
	if current_scene != null:
		current_scene.queue_free()
	if is_instance_valid(hub):
		hub.queue_free()
	await _settle()
	# The press conference: the question straight away, no stage.
	_state.reset()
	_state.start_season("COL", db.club_list("COL"))
	_state.media_conference = {"question": "How do you rate the win?", "options": [{"label": "Proud of them"}]}
	hub = load("res://scenes/HubScene.tscn").instantiate()
	root.add_child(hub)
	await _settle()
	if Press.conference(self, hub, true) == null:
		hub.call("_show_media_conference")
		await _settle()
	var q: Label = Press.question(self, hub, true)
	var answer: Button = Press.answer_button(self, 0, hub, true)
	_check(q != null and q.is_visible_in_tree() and answer != null and answer.is_visible_in_tree()
			and Press.stage(self, hub, true) == null and seen[0] == 0,
			"The press conference asks straight away, without its stage")
	hub.queue_free()
	_state.media_conference = {}
	await _settle()
	await _t("_test_press_effects_shown", [db])
	await _t("_test_press_scene_routed")
	await _t("_test_press_scene_taps")
	# A promised run just ended: the sit-down is the week's one ask, and a real
	# tap on Done closes it.
	_state.backing_talk = {"player_id": "calder", "title": "Sit-down with Calder",
			"lines": ["Three games: a goal, 14 disposals a game.", "He is glad of the chance and knows there is more in him."]}
	_state.media_conference = {"question": "How do you rate the win?", "options": [{"label": "Proud of them"}]}
	hub = load("res://scenes/HubScene.tscn").instantiate()
	root.add_child(hub)
	await _settle()
	_check(Hub.backing_talk(self, hub, true) != null and Press.conference(self, hub, true) == null,
			"A sit-down is the week's one ask: the press does not stack on it")
	var done: Button = Hub.backing_talk_done(self, hub, true)
	var tapped: String = await Tap.tap(done) if done != null else "missing"
	await _settle()
	_check(tapped == "" and Hub.backing_talk(self, hub, true) == null and not _state.backing_talk_pending(),
			"Done closes the sit-down with a real tap (%s)" % tapped)
	hub.queue_free()
	_state.media_conference = {}
	await _settle()
	# Awards night: the winner, without the stage.
	var ids := []
	for p in _state.season.lists["COL"]:
		ids.append(str(p["id"]))
	_state.season_awards = {"year": _state.season_year, "brownlow": [{"id": ids[0], "club": "COL", "votes": 30}],
		"coleman": [], "all_australian": [], "best_and_fairest": {}}
	var stage := Control.new()
	stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(stage)
	stage.size = Vector2(390, 844)
	var awards: Control = load("res://scripts/ui/SeasonAwards.gd").open(stage)
	await _settle()
	(SeasonReview.awards_next(self, awards, true) as Button).emit_signal("pressed")
	await _settle()
	_check(SeasonReview.award_winner(self, awards, true) == null and seen[0] == 0
			and _text(awards).contains(_state.award_name({"id": ids[0]})),
			"The Brownlow winner is named, without the stage")
	stage.queue_free()
	_state.season_awards = {}
	node_added.disconnect(watch)
	_state.set_vignettes_on(true)
	await _settle()


## A seeded live match played through the match screen, every call answered
## with its first choice. With the centre ball-up call forced in the last
## quarter, so the one call with a scene of its own always comes.
func _drive_match(vignettes: bool) -> Dictionary:
	var db = root.get_node("GameDB")
	_state.set_vignettes_on(vignettes)
	_state.set_bounce_scene_every_match(true)
	_state.reset()
	_state.replay_seed = SUITE_SEED
	_state.start_season("COL", db.club_list("COL"))
	root.size = Vector2i(390, 844)
	_state.set_match_way("watch")
	_state.prepare_interactive_match()
	var seen := [0]
	var watch := func(n: Node) -> void:
		var named := str(n.name).contains("Vignette")
		var script: Script = n.get_script()
		if named or (script != null and str(script.get_global_name()).ends_with("Vignette")):
			seen[0] += 1
	node_added.connect(watch)
	var m: Control = load("res://scenes/MatchScene.tscn").instantiate()
	root.add_child(m)
	await _settle()
	var kinds := []
	var offered := 0
	var chosen := 0
	var bounce_facts := false
	var guard := 0
	while not bool(m.get("_fulltime_shown")) and guard < 60000:
		guard += 1
		var box = Match.coach_box(self, m, true)
		if box != null:
			var start: Button = Match.start_button(self, box, true)
			if start != null:
				start.emit_signal("pressed")
			await _settle()
			continue
		var card = Match.moment_card(self, m, true)
		if card != null:
			if not card.has_meta("counted"):
				card.set_meta("counted", true)
				offered += 1
			var pick: Button = Match.moment_answer(self, 0, card, true)
			if pick != null and not pick.disabled and pick.is_visible_in_tree():
				var kind := str(_state.pending_sim.pending_moment.get("kind", ""))
				kinds.append(kind)
				if kind == "bounce" and not vignettes:
					bounce_facts = Match.bounce_fact(self, card, true) != null
				pick.emit_signal("pressed")
				chosen += 1
				await _settle()
				continue
		var pitch = m.get("_pitch")
		if pitch != null and pitch.playing:
			pitch._process(0.25)
		await process_frame
	var res: Dictionary = m.get("_res")
	var out := {"vignettes": seen[0], "kinds": kinds, "offered": offered, "chosen": chosen,
		"bounce_facts": bounce_facts, "guard": guard,
		"score": "%s-%s" % [str(res.get("goals", [])), str(res.get("behinds", []))],
		"events": JSON.stringify(res.get("events", [])), "players": JSON.stringify(res.get("players", {}))}
	_check(bool(m.get("_fulltime_shown")), "The match reaches full time (vignettes %s)" % ("on" if vignettes else "off"))
	node_added.disconnect(watch)
	m.queue_free()
	await _settle()
	return out


## The poster's two ways to take the match, Watch and Skip (Key moments cut,
## director 2026-11-08): they share one row at equal widths with no hole where
## a third sat; a real tap picks one, the main button says Skip to full time
## only when Skip is chosen, the last one comes up chosen on the next visit, a
## real tap on the main button with Skip chosen goes straight to your full
## time, and with Watch chosen it opens the preview, then the match watched.
func _test_match_way_poster() -> void:
	var db = root.get_node("GameDB")
	_state.set_vignettes_on(true)
	_state.set_match_way("watch")
	_state.reset()
	_state.replay_seed = SUITE_SEED
	_state.start_season("FRE", db.club_list("FRE"))
	_state.set_setting("seen_weekly_loop_intro", true)
	for sz in [Vector2i(390, 844), Vector2i(1280, 720)]:
		root.size = sz
		_state.set_match_way("watch")
		var hub: Control = load("res://scenes/HubScene.tscn").instantiate()
		root.add_child(hub)
		await _settle()
		var grid: Control = Hub.match_way(self, hub, true)
		var skip: Button = Hub.match_way_choice(self, "skip", hub, true)
		var watch: Button = Hub.match_way_choice(self, "watch", hub, true)
		var play: Button = Hub.play_button(self, hub, true)
		var named_km := false
		for c in hub.find_children("*", "Control", true, false):
			if (c is Button or c is Label) and str(c.get("text")).to_lower().contains("key moments"):
				named_km = true
		_check(watch != null and skip != null and grid != null and grid.get_child_count() == 2
				and Hub.match_way_choice(self, "key", hub, true) == null and not named_km
				and _chosen(watch) and not _chosen(skip) and play != null and play.text == "Play match",
				"%dx%d: the poster offers Watch and Skip only, Watch chosen for a new coach, no Key moments anywhere" % [sz.x, sz.y])
		var row_ok := watch != null and skip != null and grid != null
		if row_ok:
			var gr := grid.get_global_rect()
			var wr := watch.get_global_rect()
			var sr := skip.get_global_rect()
			row_ok = (is_equal_approx(wr.position.y, sr.position.y) and wr.position.x < sr.position.x
					and absf(wr.size.x - sr.size.x) <= 1.0 and wr.size.y >= 44.0 and sr.size.y >= 44.0
					and absf(wr.position.x - gr.position.x) <= 1.0 and absf(sr.end.x - gr.end.x) <= 1.0)
			print("%dx%d MatchWay: grid %s, Watch %s, Skip %s" % [sz.x, sz.y, str(gr), str(wr), str(sr)])
		_check(row_ok, "%dx%d: Watch and Skip share one row at equal widths, at least 44 px tall, filling the row edge to edge"
				% [sz.x, sz.y])
		var tapped: String = await Tap.tap(skip) if skip != null else "missing"
		_check(tapped == "" and _state.match_way() == "skip" and _chosen(skip) and not _chosen(watch)
				and play != null and play.text == "Skip to full time",
				"%dx%d: a real tap on Skip chooses it and the main button says Skip to full time (%s, %s)" % [
					sz.x, sz.y, tapped, play.text if play != null else "-"])
		tapped = await Tap.tap(watch) if watch != null else "missing"
		_check(tapped == "" and _state.match_way() == "watch" and _chosen(watch) and not _chosen(skip)
				and play != null and play.text == "Play match",
				"%dx%d: a real tap on Watch chooses it and the main button says Play match again (%s, %s)" % [
					sz.x, sz.y, tapped, play.text if play != null else "-"])
		# Skip again, for the next visit.
		tapped = await Tap.tap(skip) if skip != null else "missing"
		_check(tapped == "" and _state.match_way() == "skip", "%dx%d: a real tap on Skip chooses it again (%s)" % [
				sz.x, sz.y, tapped])
		hub.queue_free()
		await _settle()
	# The next visit: Skip comes up chosen; a real tap on the main button goes
	# straight to your full time.
	root.size = Vector2i(390, 844)
	var hub2: Control = load("res://scenes/HubScene.tscn").instantiate()
	root.add_child(hub2)
	await _settle()
	var skip2: Button = Hub.match_way_choice(self, "skip", hub2, true)
	var play2: Button = Hub.play_button(self, hub2, true)
	_check(skip2 != null and _chosen(skip2) and play2 != null and play2.text == "Skip to full time",
			"The way chosen last comes up chosen on the next visit, the main button in its words")
	var tapped2: String = await Tap.tap(play2) if play2 != null else "missing"
	var saw_box := false
	var m: Node = null
	for i in range(60):
		await process_frame
		if current_scene != null and current_scene.name == "MatchScene":
			m = current_scene
			saw_box = saw_box or Match.coach_box(self, m, true) != null
			if bool(m.get("_fulltime_shown")):
				break
	_check(tapped2 == "" and m != null, "A real tap on Skip to full time opens your match (%s)" % tapped2)
	_check(m != null and bool(m.get("_fulltime_shown")) and not saw_box and _state.pending_sim == null,
			"Skip goes straight to your full time on the plan you took in, no break on the way")
	if m != null:
		m.queue_free()
	if is_instance_valid(hub2):
		hub2.queue_free()
	await _settle()
	# Watch: a real tap on Watch, then on Play match, opens the preview; its
	# Continue opens your match watched, the pre-bounce box up, the speeds there.
	await _watch_path_check("Watch")
	_state.set_match_way("watch")
	_state.set_vignettes_on(true)
	await _settle()


## From a fresh season on a phone: a real tap on Watch (when `tap_watch`), then
## on Play match, opens the match preview; a real tap on its Continue opens
## your match watched: the pre-bounce box, Pause and all four speeds shown at
## least 44 px tall, the oval at your usual speed, no Key moments control.
func _watch_path_check(tag: String, tap_watch := true) -> void:
	var db = root.get_node("GameDB")
	var router = root.get_node("Router")
	_state.set_vignettes_on(false)
	_state.reset()
	_state.replay_seed = SUITE_SEED
	_state.start_season("FRE", db.club_list("FRE"))
	_state.set_setting("seen_weekly_loop_intro", true)
	_state.tutorials = false
	root.size = Vector2i(390, 844)
	router.stack = []
	router.go("hub")
	await _settle()
	var hub: Node = current_scene
	var watch: Button = Hub.match_way_choice(self, "watch", hub, true) if hub != null else null
	var why := ""
	if tap_watch:
		why = await Tap.tap(watch) if watch != null else "missing"
	var play: Button = Hub.play_button(self, hub, true) if hub != null else null
	_check(why == "" and watch != null and _chosen(watch) and _state.match_way() == "watch"
			and play != null and play.text == "Play match",
			"%s: Watch is chosen and the main button says Play match (%s)" % [tag, why])
	why = await Tap.tap(play) if play != null else "missing"
	await _settle()
	var pv: Node = current_scene
	_check(why == "" and pv != null and pv.name == "MatchPreviewScene",
			"%s: a real tap on Play match opens the match preview (%s, %s)" % [tag, why, str(pv.name) if pv != null else "none"])
	var cont: Button = MatchPreview.continue_button(self, pv, true) if pv != null else null
	why = await Tap.tap(cont) if cont != null else "missing"
	await _settle()
	var m: Node = current_scene
	var on_match := m != null and m.name == "MatchScene"
	_check(why == "" and on_match and _state.match_way_live == "watch" and Match.coach_box(self, m, true) != null
			and not bool(m.get("_fulltime_shown")),
			"%s: a real tap on Continue opens your match watched, the pre-bounce box up (%s, live %s)" % [
				tag, why, _state.match_way_live])
	var speeds_ok := on_match
	var tall_ok := on_match
	var km_node := false
	if on_match:
		for b in m.get("_speed_btns"):
			speeds_ok = speeds_ok and (b as Control).is_visible_in_tree()
			tall_ok = tall_ok and (b as Control).size.y >= 44.0
		var pause_btn: Control = m.get("_play_btn")
		tall_ok = tall_ok and pause_btn != null and pause_btn.is_visible_in_tree() and pause_btn.size.y >= 44.0
		for c in m.find_children("*", "Control", true, false):
			if str(c.name).begins_with("KeyMoments"):
				km_node = true
	var pitch = m.get("_pitch") if on_match else null
	_check(speeds_ok and tall_ok and not km_node and pitch != null
			and is_equal_approx(float(pitch.speed), _state.match_speed()),
			"%s: the match bar shows Pause and 1x, 2x, 4x and 8x, each at least 44 px tall, at your usual speed (%sx), no Key moments control"
			% [tag, str(pitch.speed) if pitch != null else "-"])
	if m != null:
		m.queue_free()
	_state.pending_sim = null
	_state.pending_match = {}
	await _settle()


## An install from before the cut has Key moments saved as its way to take the
## match (settings ui/match_way = "key"). It loads as Watch: the hub shows
## Watch chosen and Play match, the match is prepared and opened watched, and
## the old word cannot be set again.
func _test_old_key_moments_setting() -> void:
	var real_path: String = _state.settings_path
	var old_path := "user://test_old_match_way.cfg"
	var cfg := ConfigFile.new()
	cfg.set_value("ui", "match_way", "key")
	cfg.set_value("ui", "seen_weekly_loop_intro", true)
	cfg.save(old_path)
	_state.settings_path = old_path
	_check(_state.match_way() == "watch", "An old Key moments setting reads as Watch (%s)" % _state.match_way())
	# Key moments can no longer be chosen: asking for it leaves Skip in place.
	_state.set_match_way("skip")
	_state.set_match_way("key")
	var back := ConfigFile.new()
	back.load(old_path)
	_check(str(back.get_value("ui", "match_way", "")) == "skip" and _state.match_way() == "skip",
			"Key moments can no longer be chosen: the way taken before stays (%s)" % _state.match_way())
	_state.set_setting("match_way", "key")   # the old setting again, written raw
	var db = root.get_node("GameDB")
	_state.set_vignettes_on(true)
	_state.reset()
	_state.replay_seed = SUITE_SEED
	_state.start_season("FRE", db.club_list("FRE"))
	root.size = Vector2i(390, 844)
	var hub: Control = load("res://scenes/HubScene.tscn").instantiate()
	root.add_child(hub)
	await _settle()
	var watch: Button = Hub.match_way_choice(self, "watch", hub, true)
	var skip: Button = Hub.match_way_choice(self, "skip", hub, true)
	var play: Button = Hub.play_button(self, hub, true)
	_check(watch != null and skip != null and _chosen(watch) and not _chosen(skip)
			and Hub.match_way_choice(self, "key", hub, true) == null and play != null and play.text == "Play match",
			"With the old setting the hub shows Watch chosen and Play match")
	hub.queue_free()
	await _settle()
	_state.match_way_live = "skip"   # a leftover from another match
	_check(_state.prepare_interactive_match() and _state.match_way_live == "watch",
			"With the old setting the match is prepared to be watched (%s)" % _state.match_way_live)
	var m: Control = load("res://scenes/MatchScene.tscn").instantiate()
	root.add_child(m)
	await _settle()
	var speeds_ok := true
	for b in m.get("_speed_btns"):
		speeds_ok = speeds_ok and (b as Control).is_visible_in_tree()
	_check(Match.coach_box(self, m, true) != null and not bool(m.get("_fulltime_shown")) and speeds_ok
			and is_equal_approx(float(m.get("_pitch").speed), _state.match_speed()),
			"With the old setting the match screen opens as Watch: the pre-bounce box, the four speeds, your usual speed")
	m.queue_free()
	_state.pending_sim = null
	_state.pending_match = {}
	await _settle()
	# Through the hub with real taps, the old setting untouched.
	await _watch_path_check("Old Key moments setting", false)
	_state.settings_path = real_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path(old_path))
	_state.set_vignettes_on(true)
	await _settle()


## A new club card over the hub holds a finger until it closes (director,
## 2026-11-08: event cards open as popups); once it closes, real taps reach
## Sim the week and Play match on the rebuilt hub.
func _test_event_card_then_the_week(sz: Vector2i) -> void:
	var tag := "%dx%d" % [sz.x, sz.y]
	var db = root.get_node("GameDB")
	var router = root.get_node("Router")
	_state.reset()
	_state.replay_seed = SUITE_SEED
	_state.start_season("FRE", db.club_list("FRE"))
	_state.set_setting("seen_weekly_loop_intro", true)
	_state.tutorials = false
	_state.event_sheets = true
	_state.week_events = [_state.story_card("members_open_training")]
	root.size = sz
	router.stack = []
	router.go("hub")
	await _settle()
	var hub: Node = current_scene
	var sheet: Node = Hub.event_sheet(self, hub, true)
	_check(sheet != null, "A new card opens over the hub (%s)" % tag)
	var under: Button = Hub.play_button(self, hub, true)
	var blocked: String = await Tap.tap(under)
	await _settle()
	_check(blocked.contains("EventSheet") and _state.pending_sim == null and router.current() == "hub",
			"While the card is up it takes the tap, not Play match (%s: %s)" % [tag, blocked])
	var later: Button = Hub.event_later(self, sheet, true) if sheet != null else null
	var why: String = await Tap.tap(later)
	await _settle()
	_check(why == "" and Hub.event_sheet(self, hub, true) == null,
			"A real tap on Later closes the card (%s: %s)" % [tag, why])
	var sim: Button = Hub.sim_button(self, hub, true)
	why = await Tap.tap(sim)
	await _settle()
	var ask: Node = Hub.sim_confirm(self, hub, true)
	_check(why == "" and ask != null, "With the card closed Sim the week takes a real tap (%s: %s)" % [tag, why])
	var cancel: Button = Hub.sim_confirm_cancel(self, ask, true) if ask != null else null
	await Tap.tap(cancel)
	await _settle()
	var play: Button = Hub.play_button(self, hub, true)
	why = await Tap.tap(play)
	await _settle()
	_check(why == "" and router.current() == "preview",
			"With the card closed Play match takes a real tap (%s: %s, on %s)" % [tag, why, router.current()])
	_state.event_sheets = false
	router.stack = []
	router.go("hub")
	await _settle()


## A choice painted as chosen (UiKit.paint_choice): the 2 px outline.
func _chosen(b: Button) -> bool:
	var sb := b.get_theme_stylebox("normal") as StyleBoxFlat
	# A card's outline, or on a PC a switch's rule under it.
	return sb != null and (sb.border_width_left == 2 or sb.border_width_bottom >= 2)


## True when a body on the figure sheet has the move from every one of those sides.
func _sheet_has(body: Dictionary, anim: String, facings: Array) -> bool:
	for facing in facings:
		var info: Dictionary = ((body["anims"] as Dictionary).get(anim, {}) as Dictionary).get(facing, {})
		if int(info.get("frames", 0)) <= 0:
			return false
	return true


## True when any button or label under a node says the text.
func _any_text(node: Node, text: String) -> bool:
	for n in node.find_children("*", "Control", true, false):
		if (n is Button or n is Label) and str(n.text).contains(text):
			return true
		if n is RichTextLabel and (n as RichTextLabel).get_parsed_text().contains(text):
			return true
	return false


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
		push_error(message)


## The call panes, Fremantle v Melbourne (the lead's captures of 2026-10-18, seed 2050).
## Before the first ball-up: "Tag which player?" is drawn over the tag choices, behind the
## Tag row; on a PC the rows stand beside the one open call and the pane does not scroll.
## At quarter time the play-through row is there (key match-ups cut, director 2026-11-07),
## and Best so far's names are plain white.

## Runs one test function; it must make at least one check (tests/functions_ran.gd).
const Ran := preload("res://tests/functions_ran.gd")
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)
const NB := " "


func _fre_v_mel() -> bool:
	var db = root.get_node("GameDB")
	for tries in range(80):
		_state.reset()
		_state.career_seed = 2050 + tries
		_state.replay_seed = 2050 + tries
		_state.set_setting("seen_training_intro", true)
		_state.start_season("FRE", db.club_list("FRE"))
		_state.prepare_interactive_match()
		var sq = _state.pending_sim.squads
		if str(sq[0].code) == "MEL" or str(sq[1].code) == "MEL":
			return true
	return false


func _test_break_panes_layout() -> void:
	var UK = load("res://scripts/ui/UiKit.gd")
	var db = root.get_node("GameDB")
	var seed_before: int = _state.replay_seed
	for sz in [Vector2i(390, 844), Vector2i(1280, 720)]:
		var tag := "%dx%d" % [sz.x, sz.y]
		root.size = sz
		_check(_fre_v_mel(), "(setup) Fremantle meet Melbourne in a seed from 2050 (%s)" % tag)
		var sim = _state.pending_sim
		var m: Control = load("res://scenes/MatchScene.tscn").instantiate()
		root.add_child(m)
		await _settle()
		await _settle()
		var box: Node = Match.coach_box(self, m, true)
		_check(box != null, "The pre-bounce box opens (%s)" % tag)
		if box == null:
			m.queue_free()
			continue
		var ask: Node = Match.tag_question(self, box, true)
		var tag_picker: Node = Match.tag_picker(self, box, true)
		# One line a call before the bounce too (director, 2026-11-12): the tag's
		# question and choices are behind the Tag row, a real tap away.
		var w_tag: String = await Tap.tap(Match.call_row(self, "tag", box, true))
		await _settle()
		_check(w_tag == "" and ask is Label and (ask as Label).text == "Tag which player?" and (ask as Label).is_visible_in_tree(),
				"Tag which player? is drawn over the tag choices, behind the Tag row (%s: %s)" % [tag, w_tag])
		_check(ask != null and tag_picker != null and ask.get_parent() == tag_picker.get_parent()
				and ask.get_index() < tag_picker.get_index(), "...above the choices, in the Tag block (%s)" % tag)
		await _notes_above_floor(m, "pre-bounce, " + tag)
		if sz.x >= 1200:
			# A PC: the rows on the left, the open call beside them, no scrolling.
			var cols_node: Control = Match.break_columns(self, box, true)
			var cols: Array = cols_node.get_children() if cols_node != null else []
			var pg: Node = Match.break_page(self, box, true)
			var open_call: Node = Match.break_open_call(self, box, true)
			# The page scrolls by itself where it has to, so it stands in a scroll of its own.
			var beside: bool = cols.size() == 2 and pg != null and (cols[0] == pg or (cols[0] as Node).is_ancestor_of(pg)) \
					and cols[1] == open_call
			if beside:
				var lhs := (cols[0] as Control).get_global_rect()
				var rhs := (cols[1] as Control).get_global_rect()
				beside = lhs.end.x <= rhs.position.x + 1.0 and absf(lhs.position.y - rhs.position.y) < 2.0
			_check(beside, "The rows and the open call stand side by side at 1280x720 (%d columns)" % cols.size())
			var rows_in := true
			for rk in ["plan", "pep", "tag", "pt", "def"]:
				var rr: Node = Match.call_row(self, rk, box, true)
				var bb: Node = Match.call_body(self, rk, box, true)
				rows_in = rows_in and pg != null and rr != null and pg.is_ancestor_of(rr) and open_call != null and bb != null and open_call.is_ancestor_of(bb)
			_check(rows_in, "Every call is a row in the list, its choices in the pane beside it")
			var pane: Node = Match.call_pane(self, box, true)
			_check(pane != null and str(pane.get_meta("call", "")) == "tag" and (tag_picker as Control).is_visible_in_tree()
					and not (Match.plan_picker(self, box, true) as Control).is_visible_in_tree(),
					"The pane shows the one call that is open")
			var bsc: ScrollContainer = null
			var up: Node = cols_node
			while up != null and bsc == null:
				bsc = up as ScrollContainer
				up = up.get_parent()
			var need := (bsc.get_child(0) as Control).get_combined_minimum_size().y if bsc != null else INF
			_check(need <= bsc.size.y + 1.0, "The pre-bounce pane does not scroll at 1280x720 (%.0f of %.0f)" % [need, bsc.size.y if bsc else 0.0])
			var sides := _break_fit(box)
			_check(sides[0] <= sides[1] + 1.0, "...and neither does either side of it (%.0f of %.0f)" % [sides[0], sides[1]])
		m.queue_free()
		await _settle()
		# Quarter time: the calls rows and Best so far.
		sim.run_quarter()
		var m2: Control = load("res://scenes/MatchScene.tscn").instantiate()
		root.add_child(m2)
		await _settle()
		await _settle()
		var box2: Node = Match.coach_box(self, m2, true)
		if box2 != null:
			# Each note stands under its own call, and one call is open at a time: the tag's and the defence's
			# are opened too, as a coach would. (What Skip does is said on Skip's own question now.)
			await _notes_above_floor(m2, "quarter time, " + tag, ["tag", "def"])
		_check(box2 != null and Match.call_row(self, "pt", box2, true) != null and Match.call_row(self, "mu", box2, true) == null,
				"Quarter time has the play-through row and no key match-ups row (%s)" % tag)
		var inks: Array = UK.club_ink_pair(str(sim.squads[0].code), str(sim.squads[1].code))
		for side in [0, 1]:
			var wrap: Node = Match.best_side(self, side, m2, true)
			var plain := []
			var count := 0
			for n in (Match.standout_name_labels(self, wrap) if wrap != null else []):
				count += 1
				if (n as Label).get_theme_color("font_color") != UK.TEXT:
					plain.append((n as Label).text)
			_check(count >= 1 and plain.is_empty(), "Best so far names for side %d are plain white (the club colour is the bar and crest) (%s, %d, not: %s)" % [side, tag, count, str(plain)])
		m2.queue_free()
		await _settle()
	_state.replay_seed = seed_before


## The notes under the calls in a break pane are read mid-match (row 109,
## 6.Q18): every word in them is drawn above the 13 px floor at the screen's
## own scale, i.e. at UiKit.NOTE (14) or larger.
const BREAK_NOTES := ["TagNote", "DefenceNote", "LooseTally", "SkipNote", "LegsView", "MyInterceptor", "AssistantNote"]


## `calls`: the calls opened, one after another with a real tap on each one's row, and read as well.
func _notes_above_floor(box: Node, tag: String, calls := []) -> void:
	var found := []
	var small := []
	_read_notes(box, found, small)
	for k in calls:
		var why: String = await Tap.tap(Match.call_row(self, str(k), box, true))
		await _settle()
		_check(why == "", "The %s call opens to be read (%s: %s)" % [k, tag, why])
		_read_notes(box, found, small)
		if Match.call_sheet(self, str(k), box, true) != null:
			box.call("handle_back")
			await _settle()
	_check(found.size() >= 2, "The break pane has its notes (%s: %s)" % [tag, str(found)])
	_check(small.is_empty(), "Break-pane notes are above 13 px (%s: %s)" % [tag, str(small)])


## Adds the notes in view under `box` to `found`, and each of their lines at 13 px or under to `small`.
func _read_notes(box: Node, found: Array, small: Array) -> void:
	for nm in BREAK_NOTES:
		var n: Node = box.find_child(nm, true, false)
		if n == null or not (n as Control).is_visible_in_tree():
			continue
		if not found.has(nm):
			found.append(nm)
		var texts: Array = n.find_children("*", "Control", true, false)
		texts.append(n)
		for c in texts:
			var fs := 0
			if c is RichTextLabel:
				fs = (c as Control).get_theme_font_size("normal_font_size")
			elif c is Label:
				fs = (c as Control).get_theme_font_size("font_size")
			else:
				continue
			if not (c as Control).is_visible_in_tree():
				continue
			var px := float(fs) * (c as Control).get_global_transform().get_scale().y
			if px <= 13.0:
				small.append("%s %.0f px" % [nm, px])


func _plain_of(c: Control) -> String:
	return str(c.get_meta("plain")) if c.has_meta("plain") else (c as Label).text


## Tapping a tag target opens "Who tags", which was there, shut, from the start;
## no section moves, sideways or down, and nothing lies off the screen
## (director, 2026-10-14, A2: "heinous, awful UI design").
## Before the first ball-up nobody has played, so there is no Best so far.
func _test_tag_tap_keeps_columns(sz: Vector2i) -> void:
	var tag := "%dx%d" % [sz.x, sz.y]
	var db = root.get_node("GameDB")
	_state.reset()
	_state.start_season("FRE", db.club_list("FRE"))
	root.size = sz
	_check(_state.prepare_interactive_match(), "A live match is prepared for the tag jump (%s)" % tag)
	var m: Control = load("res://scenes/MatchScene.tscn").instantiate()
	root.add_child(m)
	await _settle()
	var box: Node = Match.coach_box(self, m, true)
	_check(box != null and Match.best_so_far(self, box, true) == null and Match.best_so_far_open(self, box, true) == null,
			"Before the first ball-up there is no Best so far (%s)" % tag)
	# The Tag call is opened from its row, as a player would.
	var pc := bool(m.call("_wide_break"))
	var w_open: String = await Tap.tap(Match.call_row(self, "tag", box, true) if box != null else null)
	await _settle()
	await _settle()
	var scope: Node = box if pc else Match.call_sheet(self, "tag", m, true)
	_check(w_open == "" and scope != null, "A real tap on the Tag row opens the Tag call (%s: %s)" % [tag, w_open])
	if scope == null:
		m.queue_free()
		await _settle()
		return
	# Where each thing is on the screen, as main pins it: the whole sheet jumping on a
	# phone is the fault too, so the sheet's title is pinned with what is in it.
	var names := ["CallRows", "CallRow_plan", "CallRow_tag", "LegsView", "StartQuarter"] if pc else ["CallSheetTitle"]
	names.append_array(["TagPicker", "TagQuestion", "WhoTagsLine"])
	var before := {}
	for n in names:
		var c: Control = m.find_child(n, true, false)
		if c != null and c.is_visible_in_tree():
			before[n] = c.get_global_rect().position
	# Who tags is there before any tag, shut (A2: nothing appears and shoves).
	var who0: Control = Match.who_tags_line(self, m, true)
	var shut := who0 != null and who0.is_visible_in_tree()
	if who0 != null:
		for wb in who0.find_children("*", "Button", true, false):
			shut = shut and (wb as Button).disabled
	_check(shut, "Who tags is in the Tag call before a tag, shut until there is one (%s)" % tag)
	var named: Button = null
	for b in Match.tag_choices(self, Match.tag_picker(self, m, true)):
		if str(b.name) != "TagPickerGrid_":
			named = b
			break
	_check(named != null and before.size() >= (8 if pc else 4), "A tag target and every section pinned are there (%s: %d of %d)" % [tag, before.size(), names.size()])
	if named != null:
		var why: String = await Tap.tap(named)
		await _settle()
		_check(why == "", "A real tap picks the tag target (%s: %s)" % [tag, why])
		for n in before:
			var c2: Control = m.find_child(n, true, false)
			var now: Vector2 = c2.get_global_rect().position if c2 != null else Vector2(-1, -1)
			_check(c2 != null and (now - (before[n] as Vector2)).length() < 6.0,
					"%s stays where it was after the tag tap, not sideways and not down (%s: %s -> %s)" % [n, tag,
					str(before[n]), str(now)])
		var who: Control = Match.who_tags_line(self, m, true)
		var open := who != null
		if who != null:
			for wb in who.find_children("*", "Button", true, false):
				open = open and not (wb as Button).disabled
		_check(open, "Who tags opens after the tag tap (%s)" % tag)
		var out := []
		for c3 in m.find_children("*", "Control", true, false):
			var cc := c3 as Control
			if cc.is_visible_in_tree() and cc.get_global_rect().size.x > 0 and cc.get_global_rect().end.x > m.get_global_rect().end.x + 1.0 \
					and not _inside_scroll(cc):
				out.append(str(cc.name))
		_check(out.is_empty(), "Nothing lies past the right edge after the tag tap (%s: %s)" % [tag, str(out.slice(0, 5))])
	m.queue_free()
	await _settle()


## True when c sits inside a ScrollContainer (its overflow is scrolled, not lost).
func _inside_scroll(c: Node) -> bool:
	var p := c.get_parent()
	while p != null:
		if p is ScrollContainer:
			return true
		p = p.get_parent()
	return false


## True when `column` of a call's card stands under the head that says what it is (`head`, reading `word`):
## in view, over it, and starting where it starts.
func _headed(head: String, word: String, column: Control, call: Node) -> bool:
	var h := Match.stake_head(self, head, call, true)
	return h != null and column != null and h.is_visible_in_tree() and h.text == word \
			and h.get_global_rect().end.y <= column.get_global_rect().position.y + 1.0 \
			and absf(h.get_global_rect().position.x - column.get_global_rect().position.x) < 2.0


## The letters and figures of a text in order: what it says, whatever its lines, capitals and marks.
func _said(s: String) -> String:
	var out := ""
	for c in s.to_lower():
		if (c >= "a" and c <= "z") or (c >= "0" and c <= "9"):
			out += c
	return out


## Words with the line breaks and the colons and semicolons that split a call's
## words into lines taken out, in lower case, so the lines can be compared with
## the call's full sentence.
func _flat(s: String) -> String:
	var out := s.to_lower().replace(":", " ").replace(";", " ").replace("\n", " ")
	while out.contains("  "):
		out = out.replace("  ", " ")
	return out.strip_edges()


## The words a line shows, whether a Label or a tinted RichTextLabel carries them.
func _plain(c: Control) -> String:
	if c.has_meta("plain"):
		return str(c.get_meta("plain"))
	if c is Label:
		return (c as Label).text
	return (c as RichTextLabel).get_parsed_text() if c is RichTextLabel else ""


## Skip to the break (director, 2026-11-06): beside Skip to full time in the
## first three quarters, named for the break it skips to, gone in the last.
## A real tap rolls the rest of the quarter, every event reaches the feed, and
## the break comes up with every call. The same match, watched with the same
## calls, ends with the same result, event for event.
func _test_skip_to_break() -> void:
	_state.set_vignettes_on(false)
	var watched := await _play_match_for_skip(false)
	var skipped := await _play_match_for_skip(true)
	_check(not watched.is_empty() and watched == skipped,
			"Skipping to each break ends the match exactly as watching it does (watched %s, skipped %s)" % [
			str(watched.get("sig", "")), str(skipped.get("sig", ""))])


## One match from the hub at 390x844, the default calls at every break and
## moment. `skip`: a real tap on Skip to the break at each bounce of Q1-Q3.
func _play_match_for_skip(skip: bool) -> Dictionary:
	var db = root.get_node("GameDB")
	var router = root.get_node("Router")
	_state.reset()
	_state.replay_seed = SUITE_SEED
	_state.start_season("COL", db.club_list("COL"))
	_state.set_setting("seen_weekly_loop_intro", true)
	root.size = Vector2i(390, 844)
	router.stack = ["hub"]
	var hub: Control = load("res://scenes/HubScene.tscn").instantiate()
	root.add_child(hub)
	await _settle()
	# Settings live in one file every test run on this machine shares: set
	# vignettes off again right before the match it is meant for.
	_state.set_vignettes_on(false)
	hub.call("_on_play_match")
	await _settle()
	var m: Node = current_scene
	if m == null or m.name != "MatchScene":
		_check(false, "The match opens (skip %s, %s)" % [str(skip), str(m.name) if m != null else "none"])
		# Leave nothing behind for the next test.
		for n in [hub, m, Match.pre_match(self, true)]:
			if n != null and is_instance_valid(n) and n != root:
				n.queue_free()
		_state.pending_sim = null
		await _settle()
		return {}
	var tag := "skip" if skip else "watch"
	var names := ["quarter time", "half time", "three-quarter time"]
	var pv = m.get("_pitch")
	# At each siren the button still names the break that has just sounded:
	# a tap before the break opens lands on that break, not the next one.
	var at_siren: Array = []
	var on_siren := func(ev: Dictionary) -> void:
		var b: Button = Match.skip_to_break_button(self, m, true)
		if str(ev.get("kind", "")) == "quarter" and b != null and at_siren.size() < 3:
			at_siren.append(b.text)
	if not skip:
		pv.event_played.connect(on_siren)
	var guard := 0
	while not bool(m.get("_finished")) and guard < 20000:
		guard += 1
		var sim = _state.pending_sim
		var box = m.get("_coach_overlay")
		var mo = m.get("_moment_overlay")
		if box != null and is_instance_valid(box):
			var start: Control = Match.start_button(self, m, true)
			var why: String = await Tap.tap(start)
			await _settle()
			if why != "":
				_check(false, "A real tap on Start at each break (%s: %s)" % [tag, why])
				break
			var q: int = int(m.get("_breaks_played")) + 1
			var sb: Button = Match.skip_to_break_button(self, m, true)
			if q < 4:
				_check(sb != null and sb.is_visible_in_tree() and sb.text == "Skip to " + names[q - 1]
						and sb.size.y >= 44.0 and sb.get_global_rect().end.x <= 390.0,
						"Q%d: Skip to %s sits beside Skip to full time, thumb-sized (%s, %s)" % [
						q, names[q - 1], sb.text if sb else "-", str(sb.get_global_rect()) if sb else "-"])
				var fnt: Font = sb.get_theme_font("font") if sb else null
				var fs: int = sb.get_theme_font_size("font_size") if sb else 0
				var need := fnt.get_string_size(sb.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x if fnt else 9999.0
				var sty: StyleBox = sb.get_theme_stylebox("normal") if sb else null
				var pad := (sty.get_margin(SIDE_LEFT) + sty.get_margin(SIDE_RIGHT)) if sty else 0.0
				print("skip_to_break width Q%d: text %.0f + pad %.0f in %.0f px (busy text %.0f)" % [q, need, pad, sb.size.x,
						fnt.get_string_size("Playing on...", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x])
				_check(need + pad <= sb.size.x, "Q%d: Skip to %s is read in full, not clipped (%.0f of %.0f px)" % [
						q, names[q - 1], need + pad, sb.size.x if sb else 0.0])
				# Not only at 390: the button never goes below its own text, so a
				# 320-wide screen (a small window, a small phone) reads it in full too.
				_check(sb != null and sb.custom_minimum_size.x >= need + pad,
						"Q%d: Skip to %s keeps room for its words on any width (min %.0f, needs %.0f)" % [
						q, names[q - 1], sb.custom_minimum_size.x if sb else 0.0, need + pad])
				if skip and q == 2:
					# Half way through a quarter, not only at the bounce: some of
					# Q2 is watched first (a call on the way is answered as ever).
					var watch_to: int = int(m.get("_playback_event_index")) + 60
					var g2 := 0
					while int(m.get("_playback_event_index")) < watch_to and g2 < 2000:
						g2 += 1
						var mo2 = m.get("_moment_overlay")
						if mo2 != null and is_instance_valid(mo2) and not sim.pending_moment.is_empty():
							m.call("_on_moment_choice", int(sim.pending_moment.get("default", 0)))
							await process_frame
							continue
						pv.set_speed(8.0)
						if pv.playing:
							pv._process(0.25)
						await process_frame
					var mo3 = m.get("_moment_overlay")
					if mo3 != null and is_instance_valid(mo3) and not sim.pending_moment.is_empty():
						m.call("_on_moment_choice", int(sim.pending_moment.get("default", 0)))
						await process_frame
				if skip:
					var feed_before: int = int(m.get("_playback_event_index"))
					var t0 := Time.get_ticks_usec()
					var why2: String = await Tap.tap(sb)
					var ms := (Time.get_ticks_usec() - t0) / 1000.0
					await _settle()
					var evs: int = (pv.events as Array).size()
					_check(why2 == "" and m.get("_coach_overlay") != null and is_instance_valid(m.get("_coach_overlay"))
							and int(m.get("_playback_event_index")) == evs and int(m.get("_breaks_played")) == q
							and sim.current_quarter == q + 1 and not sim.quarter_in_progress()
							and Match.start_button(self, m, true) != null,
							"Q%d: a real tap skips to %s: the quarter is played, all %d of its events reached the feed, the break is up with Start (%s)" % [
							q, names[q - 1], evs - feed_before, why2])
					print("skip_to_break Q%d: %d events released, tap-to-break %.1f ms" % [q, evs - feed_before, ms])
					# The scoreboard above the break shows the score at the siren.
					var qt: Dictionary = sim.quarter_teams[q - 1] if sim.quarter_teams.size() >= q else {}
					_check(not qt.is_empty() and m.get("_shown_goals") == qt.get("goals")
							and m.get("_shown_behinds") == qt.get("behinds"),
							"Q%d: after the skip the scoreboard shows the %s score (%s.%s, sim %s.%s)" % [
							q, names[q - 1], str(m.get("_shown_goals")), str(m.get("_shown_behinds")),
							str(qt.get("goals")), str(qt.get("behinds"))])
			else:
				_check(sb == null or not sb.is_visible_in_tree(),
						"The last quarter has Skip to full time only (%s)" % tag)
			continue
		if mo != null and is_instance_valid(mo) and sim != null and not sim.pending_moment.is_empty():
			m.call("_on_moment_choice", int(sim.pending_moment.get("default", 0)))
			await process_frame
			continue
		# Watch, fast: the real playback path, a few seconds of play a step.
		pv.set_speed(8.0)
		if pv.playing:
			pv._process(0.5)
		await process_frame
	if not skip:
		var want := names.map(func(n): return "Skip to " + n)
		_check(at_siren == want, "At each siren the button names the break just sounded, not the next (%s)" % str(at_siren))
	var res: Dictionary = m.get("_res")
	var evs_all: Array = res.get("events", [])
	var sig := "%s %s %d events, hash %d" % [str(res.get("goals")), str(res.get("behinds")),
			evs_all.size(), str(evs_all).hash()]
	_check(bool(m.get("_finished")), "The match reaches full time (%s)" % tag)
	if is_instance_valid(hub):
		hub.queue_free()
	if is_instance_valid(m):
		m.queue_free()
	_state.pending_sim = null
	await _settle()
	return {"sig": sig, "goals": res.get("goals"), "behinds": res.get("behinds"),
			"n": evs_all.size(), "h": str(evs_all).hash()}


## Before the bounce is one screen, tap to change (director, 2026-11-12): a row
## for each call with its pick in bold, a real tap opens that call, one Start,
## nothing scrolls, and no word of a break that has not happened. The pick made
## behind a row is the one the first quarter is played on (the engine's record).
func _test_pre_match_one_screen(sz: Vector2i) -> void:
	var tag := "%dx%d" % [sz.x, sz.y]
	var db = root.get_node("GameDB")
	_state.reset()
	_state.replay_seed = SUITE_SEED
	_state.start_season("FRE", db.club_list("FRE"))
	root.size = sz
	_check(_state.prepare_interactive_match(), "A live match is prepared for the pre-match screen (%s)" % tag)
	var sim = _state.pending_sim
	var me := int(sim.moment_side)
	var m: Control = load("res://scenes/MatchScene.tscn").instantiate()
	root.add_child(m)
	await _settle()
	await _settle()
	var box: Control = Match.coach_box(self, m, true)
	_check(box != null and box.has_meta("one_line"), "Before the bounce is one line a call (%s)" % tag)
	if box == null:
		m.queue_free()
		await _settle()
		return
	var pc := bool(m.call("_wide_break"))
	var keys: Array = []
	var blank := []
	for r in Match.call_rows(self, box):
		var k := str(r.name).trim_prefix("CallRow_")
		keys.append(k)
		if not (r as Control).is_visible_in_tree() or (r as Control).size.y < 43.5 \
				or _plain(r.get_meta("answer")).strip_edges() == "" or (r.get_meta("changed") as Label).visible:
			blank.append(k)
	var lost := ["plan", "pep", "tag", "pt", "def"].filter(func(k): return not keys.has(k))
	_check(lost.is_empty() and blank.is_empty(),
			"Every call is a thumb-sized row that says its pick, none marked changed (%s: missing %s, wrong %s)" % [tag, str(lost), str(blank)])
	var head: Label = Match.calls_heading(self, box, true)
	var words := _text(box)
	_check(head != null and head.text == "Our calls" and head.is_visible_in_tree()
			and not words.contains("this break") and not words.contains("Next quarter"),
			"The rows stand under Our calls, with no word of a break (%s: %s)" % [tag, head.text if head != null else "-"])
	_check(Match.quarter_heading(self, box, true) == null and Match.best_so_far_open(self, box, true) == null
			and Match.calls_did_open(self, box, true) == null and Match.break_stats(self, box, true) == null,
			"Nobody has played: no quarter, no Best so far, no Match stats (%s)" % tag)
	var fit := _break_fit(box)
	var start: Button = Match.start_button(self, box, true)
	_check(fit[0] <= fit[1] + 1.0 and start != null and start.text == "Start" and m.get_global_rect().encloses(start.get_global_rect())
			and Match.start_buttons(self, box).size() == 1,
			"The whole pre-match is one screen with one Start, nothing scrolls (%s: %.0f of %.0f)" % [tag, fit[0], fit[1]])
	# Every row takes a real tap and opens its own call.
	var deaf := []
	var unopened := []
	for k in keys:
		var row: Button = Match.call_row(self, str(k), box, true)
		var why: String = await Tap.tap(row)
		await _settle()
		if why != "":
			deaf.append("%s (%s)" % [k, why])
			continue
		var body: Control = Match.call_body(self, str(k), m, true)
		if pc:
			var pane: Node = Match.call_pane(self, box, true)
			var f := _break_fit(box)
			if pane == null or str(pane.get_meta("call", "")) != str(k) or body == null or not body.is_visible_in_tree() or f[0] > f[1] + 1.0:
				unopened.append(k)
		else:
			var sheet: Node = Match.call_sheet(self, str(k), m, true)
			if sheet == null or body == null or not sheet.is_ancestor_of(body) or not body.is_visible_in_tree():
				unopened.append(k)
			if m.call("handle_back") != true:
				unopened.append("%s: Back" % k)
			await _settle()
			if Match.call_sheet(self, str(k), m, true) != null or Match.coach_box(self, m, true) == null:
				unopened.append("%s: sheet stays" % k)
	_check(deaf.is_empty() and unopened.is_empty(),
			"A real tap on each row opens its call, and Back keeps the pre-match (%s: deaf %s, unopened %s)" % [tag, str(deaf), str(unopened)])
	# A plan picked behind its row shows on the row, and plays.
	var new_plan := "contest" if str(m.call("_current_plan", sim)) != "contest" else "balanced"
	var plan_label := ""
	for g in ((m.get_script() as Script).get_script_constant_map()["GAMEPLANS"] as Array):
		if str(g[0]) == new_plan:
			plan_label = str(g[1])
	var w_plan: String = await _tap_call(m, Match.plan_choice(self, new_plan, m, true))
	await _settle()
	var plan_row: Button = Match.call_row(self, "plan", box, true)
	var mark: Label = plan_row.get_meta("changed") as Label
	_check(w_plan == "" and _plain(plan_row.get_meta("answer")) == plan_label and mark.visible and mark.text == "changed",
			"The Game plan row says the new plan and that it changed, not at which break (%s: %s %s, %s)" % [tag, _plain(plan_row.get_meta("answer")), mark.text, w_plan])
	var w_start: String = await _tap_call(m, start)
	await _settle()
	var hist: Array = sim.tactics_history
	var played := str(((hist[0] as Dictionary)["plans"][me] as Dictionary).get("gameplan", "")) if not hist.is_empty() else ""
	_check(w_start == "" and Match.coach_box(self, m, true) == null and played == new_plan,
			"A real tap on Start plays the first quarter on the plan picked (%s: %s, engine %s)" % [tag, w_start, played])
	m.queue_free()
	await _settle()


## A PC is oval left, panels right (director, 2026-11-12): the oval takes about
## two-thirds, and one column beside it holds the scoreboard, momentum, the
## feed, a few live numbers and the controls. A break, a call, Best so far and
## full time open over the oval, so the score and the feed stay in view. The
## live numbers are the stats sheet's own. A phone keeps its layout.
## The bench's drawer never stays open under what opens over the oval (verifier,
## 2026-11-12: left open under a break, a call, a replay or full time, it took the first
## Back). Opened with a real tap in play, it is shut when the first call or the break
## comes up, and Back on a sheet over the break closes that sheet, first press.
func _test_bench_shuts_under_a_break(sz: Vector2i) -> void:
	var tag := "%dx%d" % [sz.x, sz.y]
	var db = root.get_node("GameDB")
	var scenes_were: bool = _state.vignettes_on()
	_state.set_vignettes_on(false)
	_state.reset()
	_state.replay_seed = SUITE_SEED
	_state.start_season("FRE", db.club_list("FRE"))
	root.size = sz
	_check(_state.prepare_interactive_match(), "A live match is prepared for the bench's drawer (%s)" % tag)
	var sim = _state.pending_sim
	var m: Control = load("res://scenes/MatchScene.tscn").instantiate()
	root.add_child(m)
	await _settle()
	await _settle()
	var pitch: Control = m.get("_pitch")
	var start: Button = Match.start_button(self, m, true)
	var why: String = await Tap.tap(start)
	await _settle()
	_check(why == "" and Match.coach_box(self, m, true) == null, "A real tap on Start begins the match (%s: %s)" % [tag, why])
	# In play: a finger opens the drawer from its tab.
	var tab: Button = pitch.bench_drawer().tab()
	why = await Tap.tap(tab)
	await _settle()
	_check(why == "" and pitch.bench_open(), "In play a tap on the tab opens the bench's drawer (%s: %s)" % [tag, why])
	pitch.set_speed(8.0)
	var guard := 0
	var open_under := []
	var calls := 0
	while Match.coach_box(self, m, true) == null and guard < 6000:
		guard += 1
		var mo = m.get("_moment_overlay")
		if mo != null and is_instance_valid(mo) and not sim.pending_moment.is_empty():
			await process_frame
			calls += 1
			if pitch.bench_open():
				open_under.append("call %d" % calls)
				# Back with the drawer still open would go to the drawer: the fault.
			# The next call starts from an open drawer too.
			m.call("_on_moment_choice", int(sim.pending_moment.get("default", 0)))
			await process_frame
			pitch.open_bench()
			continue
		if pitch.playing:
			pitch._process(0.25)
		await process_frame
	var box: Control = Match.coach_box(self, m, true)
	_check(box != null and open_under.is_empty() and not pitch.bench_open(),
			"The drawer is shut under every call and under the break (%s: %d calls, open under %s, open at the break %s)" % [
			tag, calls, str(open_under), str(pitch.bench_open())])
	if box == null:
		_state.set_vignettes_on(scenes_were)
		m.queue_free()
		await _settle()
		return
	await _settle()
	# A sheet over the break: the first Back closes it, and the break stays.
	var stats: Button = Match.break_stats(self, m, true)
	var sheet_name := "BreakStatsSheet"
	if stats == null or not stats.is_visible_in_tree():
		# A phone's break has Match stats inside Best so far: that sheet is the one a tap opens.
		stats = Match.best_so_far_open(self, m, true)
		sheet_name = "CallSheet_best"
	why = (await Tap.tap(stats)) if stats != null else "no sheet to open"
	await _settle()
	var sheet: Node = m.find_child(sheet_name, true, false)
	_check(why == "" and sheet != null and not pitch.bench_open(), "A real tap opens a sheet over the break, the drawer still shut (%s: %s, %s)" % [tag, sheet_name, why])
	var handled: bool = m.call("handle_back")
	await _settle()
	sheet = m.find_child(sheet_name, true, false)
	_check(handled and (sheet == null or sheet.is_queued_for_deletion()) and Match.coach_box(self, m, true) != null,
			"The first Back closes the sheet, not a drawer under it, and the break stays (%s)" % tag)
	_state.set_vignettes_on(scenes_were)
	m.queue_free()
	await _settle()


func _test_pc_oval_left(sz: Vector2i) -> void:
	var tag := "%dx%d" % [sz.x, sz.y]
	var db = root.get_node("GameDB")
	var scenes_were: bool = _state.vignettes_on()
	_state.set_vignettes_on(false)
	_state.reset()
	_state.replay_seed = SUITE_SEED
	_state.start_season("FRE", db.club_list("FRE"))
	root.size = sz
	_check(_state.prepare_interactive_match(), "A live match is prepared for the PC layout (%s)" % tag)
	var sim = _state.pending_sim
	var m: Control = load("res://scenes/MatchScene.tscn").instantiate()
	root.add_child(m)
	await _settle()
	await _settle()
	var view: Rect2 = m.get_global_rect()
	var pitch: Control = m.get("_pitch")
	var col: Control = Match.match_column(self, m, true)
	var live: Control = Match.live_stats(self, m, true)
	var box: Control = Match.coach_box(self, m, true)
	if sz.x < sz.y:
		_check(col == null and (live == null or not live.is_visible_in_tree()) and box != null
				and absf(box.get_global_rect().size.x - view.size.x) < 2.0,
				"A phone keeps its own layout: no column beside the oval, the pre-match across the screen (%s)" % tag)
		_state.set_vignettes_on(scenes_were)
		m.queue_free()
		await _settle()
		return
	_check(col != null and box != null, "A PC has a column beside the oval (%s)" % tag)
	if col == null or box == null:
		_state.set_vignettes_on(scenes_were)
		m.queue_free()
		await _settle()
		return
	var oval := pitch.get_global_rect()
	var share := oval.size.x / view.size.x
	_check(share >= 0.62 and share <= 0.70 and oval.end.x <= col.get_global_rect().position.x + 1.0,
			"The oval takes the left two-thirds (62%% to 70%% of the width), the column to its right (%s: %.1f%%, %.0f of %.0f px)" % [
			tag, share * 100.0, oval.size.x, view.size.x])
	var out := []
	for nm in ["ScoreBand", "MomentumBar", "SetupLine", "Feed", "LiveStats", "MatchControls"]:
		var n: Control = (m.get("_score_band") as Control) if nm == "ScoreBand" else m.find_child(nm, true, false) as Control
		if n == null or not col.is_ancestor_of(n) or n.get_global_rect().end.x > view.end.x + 1.0:
			out.append(nm)
	_check(out.is_empty(), "The scoreboard, momentum, the setup line, the feed, the numbers and the controls are in the column (%s: not %s)" % [tag, str(out)])
	var panel: Control = m.get("_side_panel")
	var feed_scroll: Control = (Match.feed(self, m, true) as Control).get_parent() as Control
	_check(absf(panel.get_global_rect().end.y - oval.end.y) < 12.0 and feed_scroll.size.y >= 80.0,
			"The column runs the oval's full height, the feed taking the room: no empty block (%s: feed %.0f high)" % [tag, feed_scroll.size.y])
	# A sheet over the oval leaves the scoreboard beside it in view.
	var board: Control = m.get("_board")
	var over_oval := func(ov: Control) -> bool:
		return ov != null and oval.grow(2.0).encloses(ov.get_global_rect()) and ov.get_global_rect().grow(2.0).encloses(oval) \
				and not ov.get_global_rect().intersects(board.get_global_rect())
	# Before the bounce there is no play to watch, so the pre-match has the whole window (2026-12-23), and
	# with the scoreboard under it carries the score itself: both clubs, and their points beside them.
	var carried := []
	var clubs_row: Control = Match.break_clubs(self, box, true)
	for side in [0, 1]:
		var pts: Control = Match.break_points(self, side, clubs_row, true) if clubs_row != null else null
		var plate: Label = pts.find_children("*", "Label", true, false)[0] if pts != null and not pts.find_children("*", "Label", true, false).is_empty() else null
		if plate != null and plate.text == "0" and pts.is_visible_in_tree() and view.encloses(pts.get_global_rect()):
			carried.append(plate.text)
	_check(box.get_global_rect().grow(2.0).encloses(view) and carried == ["0", "0"] and clubs_row.is_visible_in_tree()
			and _text(clubs_row).contains(db.club_short(str(sim.squads[0].code)))
			and _text(clubs_row).contains(db.club_short(str(sim.squads[1].code))),
			"The pre-match has the whole window and carries the score itself (%s: %s, %s, %s)" % [tag, str(box.get_global_rect()), str(carried), _text(clubs_row) if clubs_row != null else "-"])
	var i50_row: Node = Match.live_row(self, "inside50", m, true)
	_check(i50_row != null and (Match.home_score(self, i50_row, true) as Label).text == "0" and Match.live_row(self, "shots", m, true) == null
			and Match.live_stats_when(self, m, true) == null
			and Match.live_club(self, 0, m, true) != null and Match.live_club(self, 1, m, true) != null,
			"Before the bounce the numbers are nil-all under both clubs' names, with no break's totals yet (%s)" % tag)
	var ctl := Match.match_controls(self, m, true) as Control
	var feed_low := feed_scroll.get_global_rect().end.y
	_check(ctl != null and not ctl.visible,
			"Under the pre-match the play buttons step out of the column and the feed takes their room (%s: feed to %.0f, panel to %.0f)" % [
			tag, feed_low, panel.get_global_rect().end.y])
	var start_why: String = await Tap.tap(Match.start_button(self, box, true) as Button)
	await _settle()
	_check(start_why == "" and Match.coach_box(self, m, true) == null, "A real tap on Start begins the match (%s: %s)" % [tag, start_why])
	_check(ctl != null and ctl.visible and ctl.modulate.a == 1.0 and feed_scroll.get_global_rect().end.y < feed_low - 40.0,
			"Once the sheet closes the play buttons come back under the feed (%s: feed to %.0f)" % [tag, feed_scroll.get_global_rect().end.y])
	# The first quarter, fast, the real playback path; a call takes its default.
	pitch.set_speed(8.0)
	var guard := 0
	var loose := []
	while Match.coach_box(self, m, true) == null and guard < 6000:
		guard += 1
		var mo = m.get("_moment_overlay")
		if mo != null and is_instance_valid(mo) and not sim.pending_moment.is_empty():
			await process_frame
			if not bool(over_oval.call(mo as Control)):
				loose.append(str((mo as Control).get_global_rect()))
			m.call("_on_moment_choice", int(sim.pending_moment.get("default", 0)))
			await process_frame
			continue
		if pitch.playing:
			pitch._process(0.25)
		await process_frame
	box = Match.coach_box(self, m, true)
	_check(box != null and loose.is_empty(), "Quarter time comes up, and every call on the way opened over the oval (%s: %s)" % [tag, str(loose)])
	if box == null:
		_state.set_vignettes_on(scenes_were)
		m.queue_free()
		await _settle()
		return
	await _settle()
	_check(over_oval.call(box), "The break opens over the oval, the score still in view (%s)" % tag)
	# The numbers beside the oval are the stats sheet's own.
	var team: Array = (sim.quarter_teams[0] as Dictionary).get("team", [])
	var said := func(key: String) -> Array:
		var r: Node = Match.live_row(self, key, m, true)
		return [(Match.home_score(self, r, true) as Label).text, (Match.away_score(self, r, true) as Label).text] if r != null else ["-", "-"]
	var want_i50 := [str(roundi(float((team[0] as Dictionary).get("inside50", 0.0)))), str(roundi(float((team[1] as Dictionary).get("inside50", 0.0))))] if team.size() == 2 else []
	_check(said.call("inside50") == want_i50,
			"Inside 50s counted as they were played match the stats sheet at quarter time (%s: %s v %s)" % [tag, str(said.call("inside50")), str(want_i50)])
	var when: Label = Match.live_stats_when(self, m, true)
	var rest_ok := when != null and when.text == "At quarter time"
	for key in ["disposals", "marks", "tackles", "clearances"]:
		rest_ok = rest_ok and team.size() == 2 and said.call(key) == [str(roundi(float((team[0] as Dictionary).get(key, 0.0)))), str(roundi(float((team[1] as Dictionary).get(key, 0.0))))]
	_check(rest_ok, "Disposals, marks, tackles and clearances are the sheet's totals, and say they are quarter time's (%s: %s)" % [tag, when.text if when != null else "-"])
	_check(live != null and live.is_visible_in_tree() and col.get_global_rect().grow(1.0).encloses(live.get_global_rect()),
			"The numbers sit inside the column, in view (%s)" % tag)
	# Skip to full time: it opens over the oval too, and the meter says who had
	# the run of play at the siren, not the Even it started on.
	m.call("_on_skip")
	guard = 0
	while (not bool(m.get("_finished")) or Match.full_time(self, m, true) == null) and guard < 900:
		guard += 1
		await process_frame
	await _settle()
	var ft: Control = Match.full_time(self, m, true)
	_check(ft != null and over_oval.call(ft), "Full time opens over the oval, the final score beside it (%s)" % tag)
	var mom := float(m.get("_momentum"))
	var even := float((m.get_script() as Script).get_script_constant_map()["MOMENTUM_EVEN"])
	var res: Dictionary = m.get("_res")
	var word: Label = Match.momentum_word(self, m, true)
	var want_word := "Even" if absf(mom) < even else "%s on top" % db.club_short(str(res["home"] if mom > 0.0 else res["away"]))
	_check(word != null and word.text == want_word, "After a skip the meter says the run of play at the siren (%s: %s, momentum %.2f)" % [tag, word.text if word != null else "-", mom])
	var end_team: Array = res.get("team", [])
	when = Match.live_stats_when(self, m, true)
	_check(when != null and when.text == "At full time" and end_team.size() == 2
			and said.call("inside50") == [str(roundi(float((end_team[0] as Dictionary).get("inside50", 0.0)))), str(roundi(float((end_team[1] as Dictionary).get("inside50", 0.0))))]
			and said.call("disposals") == [str(roundi(float((end_team[0] as Dictionary).get("disposals", 0.0)))), str(roundi(float((end_team[1] as Dictionary).get("disposals", 0.0))))],
			"At full time the numbers are the match's own (%s: %s)" % [tag, when.text if when != null else "-"])
	_state.set_vignettes_on(scenes_were)
	m.queue_free()
	_state.pending_sim = null
	await _settle()


## A PC's match preview (UI batch 5, the director's board B): the four lines in a
## board of the two clubs across the top, then each line against the same line (director,
## 2026-11-27: "compare def to def and fwd to fwd, its about lines strength not matchup"), one
## under another as one drawing with the tips beside it (Dec 2026; they ran across the top
## before), Continue sized to its word at the right, and nothing scrolls. A real tap on
## Continue goes on to the match-day setup.
func _test_preview_pc(sz: Vector2i) -> void:
	_state.set_vignettes_on(false)
	_state.set_match_way("watch")
	var db = root.get_node("GameDB")
	var router = root.get_node("Router")
	_state.reset()
	_state.replay_seed = SUITE_SEED
	_state.start_season("COL", db.club_list("COL"))
	_state.set_setting("seen_weekly_loop_intro", true)
	_state.tutorials = false
	var size_before := root.size
	root.size = sz
	var tag := "%dx%d" % [sz.x, sz.y]
	router.stack = []
	router.go("hub")
	await _settle()
	var play: Button = Hub.play_button(self, current_scene, true) if current_scene != null else null
	var why: String = await Tap.tap(play) if play != null else "no Play match"
	await _settle()
	var pv: Node = current_scene
	_check(why == "" and pv != null and pv.name == "MatchPreviewScene",
			"PC %s: a real tap on Play match opens the preview (%s)" % [tag, why])
	if pv == null or pv.name != "MatchPreviewScene":
		root.size = size_before
		return
	var lines: Control = Match.head_to_head(self, pv, true)
	var labels: Array = []
	# Each line is one row with both sides' places on it, and the rows stand one under another.
	var in_line := lines != null
	var foot := -INF
	for key in ["midfield", "ruck", "attack", "defence"]:
		var row: Control = MatchPreview.h2h(self, key, lines, true) if lines != null else null
		var what: Label = row.find_child("What", true, false) if row != null else null
		labels.append(what.text if what != null else "-")
		if row == null:
			in_line = false
			continue
		in_line = in_line and row.get_global_rect().position.y >= foot - 0.5 \
				and MatchPreview.h2h(self, "mine", row, true) != null and MatchPreview.h2h(self, "theirs", row, true) != null
		foot = row.get_global_rect().end.y
	_check(in_line and labels == ["Midfield", "Ruck", "Forwards", "Defence"],
			"PC %s: the four lines stand one under another, each against the same line (%s)" % [tag, labels])
	var tips: Control = MatchPreview.tips(self, pv, true)
	_check(tips == null or lines != null and tips.get_global_rect().position.x >= lines.get_global_rect().end.x,
			"PC %s: the tips stand beside the lines" % tag)
	var scroll: ScrollContainer = MatchPreview.scroll(self, pv, true)
	var page_h: float = (scroll.get_child(0) as Control).get_combined_minimum_size().y if scroll != null else INF
	_check(scroll != null and page_h <= scroll.size.y + 0.5,
			"PC %s: the preview fits the window, nothing scrolls (%.0f in %.0f)" % [tag, page_h, scroll.size.y if scroll != null else 0.0])
	var cont: Button = MatchPreview.continue_button(self, pv, true)
	var view := Rect2(Vector2.ZERO, Vector2(root.size))
	var at: Rect2 = cont.get_global_rect() if cont != null else Rect2()
	_check(cont != null and at.size.x < 300.0 and view.encloses(at) and at.end.x > view.size.x * 0.9,
			"PC %s: Continue is sized to its word, at the right and on screen (%s)" % [tag, str(at)])
	why = await Tap.tap(cont) if cont != null else "missing"
	await _settle()
	var ms: Node = current_scene
	_check(why == "" and ms != null and ms.name == "MatchScene" and _state.match_day_setup_open(),
			"PC %s: a real tap on Continue opens the match-day setup (%s)" % [tag, why])
	if ms != null and ms.name == "MatchScene":
		ms.queue_free()
	_state.pending_sim = null
	_state.pending_match = {}
	await _settle()
	root.size = size_before


## A PC's press conference (UI batch 5, the director's board B): the room a band
## across the top, the question under it, the four answers two by two with their
## effects, where and when at the right of the journalist's line, Skip sized to
## its word, all on screen and nothing scrolling. A real tap on an answer lands
## it; its Continue is sized to its word and a real tap on it returns to the hub.
## A short window (960 x 540; director's pick 2026-12-02, "A: room, then
## Answer") shows the room, the question and "Answer" first, as a phone does: a
## real tap on "Answer" shows the answers, Back goes back to the room, and the
## result lands in the room.
func _test_press_pc(sz: Vector2i) -> void:
	var MC = load("res://scripts/sim/MediaConference.gd")
	var db = root.get_node("GameDB")
	var router = root.get_node("Router")
	_state.reset()
	_state.replay_seed = SUITE_SEED
	_state.start_season("COL", db.club_list("COL"))
	_state.set_setting("seen_weekly_loop_intro", true)
	_state.tutorials = false
	_state.set_vignettes_on(true)
	var size_before := root.size
	root.size = sz
	var tag := "%dx%d" % [sz.x, sz.y]
	var named: Dictionary = _state.my_list[3]
	_state.media_conference = MC.pick({"club": "COL", "opponent_name": "Carlton", "round": 8, "year": _state.season_year,
			"result": {"home": "COL", "away": "CAR", "score": [55, 101]},
			"named": {"heavy_loss": {"id": str(named["id"]), "name": str(db.player_display_name(named))}}}, {})
	_state.media_conference["opp"] = "Carlton"
	router.stack = []
	router.go("hub")
	await _settle()
	await _settle()
	var press: Node = current_scene
	_check(press != null and press.name == "PressScene", "PC %s: the press conference opens" % tag)
	if press == null or press.name != "PressScene":
		_state.set_vignettes_on(false)
		_state.media_conference = {}
		root.size = size_before
		return
	# The coach sits, then the question shows (MediaConferenceVignette.SIT_END, 1.45 s).
	for f in range(120):
		await process_frame
	var view := Rect2(Vector2.ZERO, Vector2(root.size))
	var stage: Control = Press.stage(self, press, true)
	var room: Control = Press.room(self, press, true)
	_check(stage != null and room != null and stage.size.x >= view.size.x * 0.9 and stage.size.y >= 100.0
			and view.encloses(room.get_global_rect().grow(-0.5)),
			"PC %s: the room is a band across the window, framed inside it (%s, %s)" % [tag,
			str(stage.get_global_rect()) if stage != null else "-", str(room.get_global_rect()) if room != null else "-"])
	var go: Button = Press.answer_go(self, press, true)
	if sz.y < 600:
		var a0: Button = Press.answer_button(self, 0, press, true)
		_check(stage != null and stage.size.y >= 250.0 and go != null and go.is_visible_in_tree()
				and view.encloses(go.get_global_rect()) and go.size.x < 300.0 and a0 != null and not a0.is_visible_in_tree(),
				"PC %s: a short window shows the room (%.0f px), the question and Answer first, no answers yet" % [tag,
				stage.size.y if stage != null else 0.0])
		var tapped: String = await Tap.tap(go) if go != null else "missing"
		await _settle()
		router.handle_back(true)
		await _settle()
		_check(tapped == "" and router.current() == "press" and stage.is_visible_in_tree() and go.is_visible_in_tree()
				and _state.media_conference_pending(),
				"PC %s: a real tap on Answer, then Back, goes back to the room (%s)" % [tag, tapped])
		tapped = await Tap.tap(go)
		await _settle()
		_check(tapped == "" and not stage.is_visible_in_tree() and not go.is_visible_in_tree(),
				"PC %s: a real tap on Answer puts the room away for the answers (%s)" % [tag, tapped])
	else:
		_check(go == null, "PC %s: a tall window shows the room, the question and the answers together" % tag)
	var grid: GridContainer = Press.answer_grid(self, press, true)
	var answers: Array = []
	for i in range(4):
		var a: Button = Press.answer_button(self, i, press, true)
		if a != null and a.is_visible_in_tree() and view.encloses(a.get_global_rect()):
			answers.append(a)
	_check(grid != null and grid.columns == 2 and answers.size() == 4
			and is_equal_approx(answers[0].get_global_rect().position.y, answers[1].get_global_rect().position.y)
			and answers[2].get_global_rect().position.y > answers[0].get_global_rect().end.y,
			"PC %s: the four answers sit two by two, on screen (%d)" % [tag, answers.size()])
	var where: Control = Press.where(self, press, true)
	var byline: Control = Press.byline(self, press, true)
	_check(where != null and byline != null and where.get_parent() == byline.get_parent()
			and where.get_global_rect().position.x > byline.get_global_rect().position.x,
			"PC %s: where and when sit at the right of the journalist's line" % tag)
	var skip: Button = Press.skip_button(self, press, true)
	_check(skip != null and skip.size.x < 300.0 and view.encloses(skip.get_global_rect()),
			"PC %s: Skip is sized to its word and on screen (%s)" % [tag, str(skip.size) if skip != null else "-"])
	var column: Control = Press.answers(self, press, true)
	var sheet: ScrollContainer = column.get_parent() as ScrollContainer if column != null else null
	_check(sheet != null and column.get_combined_minimum_size().y <= sheet.size.y + 0.5,
			"PC %s: the question and answers fit, nothing scrolls (%.0f in %.0f)" % [tag,
			column.get_combined_minimum_size().y if column != null else 0.0, sheet.size.y if sheet != null else 0.0])
	var why: String = await Tap.tap(answers[0]) if answers.size() == 4 else "missing"
	await _settle()
	var head: Control = Press.outcome_line(self, press, true)
	var done: Button = Press.outcome_done(self, press, true)
	_check(why == "" and head != null and head.is_visible_in_tree() and not _state.media_conference_pending()
			and stage.is_visible_in_tree(),
			"PC %s: a real tap on an answer lands it, in the room (%s)" % [tag, why])
	_check(done != null and done.size.x < 300.0 and view.encloses(done.get_global_rect())
			and done.get_global_rect().end.x > view.size.x * 0.9,
			"PC %s: Continue is sized to its word, at the right and on screen (%s)" % [tag, str(done.get_global_rect()) if done != null else "-"])
	why = await Tap.tap(done) if done != null else "missing"
	await _settle()
	await _settle()
	_check(why == "" and router.current() == "hub", "PC %s: a real tap on Continue returns to the hub (%s)" % [tag, why])
	_state.set_vignettes_on(false)
	_state.media_conference = {}
	root.size = size_before


## A phone's press conference with the room on (row 167, director's pick
## 2026-12-02, "A: room, then Answer"): first the room, filling the page, with
## the question and "Answer" under it and no answers; a real tap on "Answer"
## puts the room away for the question and the four answers, nothing
## scrolling; Android Back goes back to the room; a real tap on an answer lands
## it back in the room, and Continue returns to the hub.
func _test_press_phone_stages() -> void:
	var MC = load("res://scripts/sim/MediaConference.gd")
	var db = root.get_node("GameDB")
	var router = root.get_node("Router")
	_state.reset()
	_state.replay_seed = SUITE_SEED
	_state.start_season("COL", db.club_list("COL"))
	_state.set_setting("seen_weekly_loop_intro", true)
	_state.tutorials = false
	_state.set_vignettes_on(true)
	var size_before := root.size
	root.size = Vector2i(390, 844)
	var named: Dictionary = _state.my_list[3]
	_state.media_conference = MC.pick({"club": "COL", "opponent_name": "Carlton", "round": 8, "year": _state.season_year,
			"result": {"home": "COL", "away": "CAR", "score": [55, 101]},
			"named": {"heavy_loss": {"id": str(named["id"]), "name": str(db.player_display_name(named))}}}, {})
	_state.media_conference["opp"] = "Carlton"
	router.stack = []
	router.go("hub")
	await _settle()
	await _settle()
	var press: Node = current_scene
	_check(press != null and press.name == "PressScene", "Phone: the press conference opens")
	if press == null or press.name != "PressScene":
		_state.set_vignettes_on(false)
		_state.media_conference = {}
		root.size = size_before
		return
	# The coach sits, then the question shows (MediaConferenceVignette.SIT_END, 1.45 s).
	for f in range(120):
		await process_frame
	var view := Rect2(Vector2.ZERO, Vector2(root.size))
	var stage: Control = Press.stage(self, press, true)
	var q: Control = Press.question(self, press, true)
	var go: Button = Press.answer_go(self, press, true)
	var a0: Button = Press.answer_button(self, 0, press, true)
	var pin: Control = Press.journalist_pin(self, press, true)
	_check(stage != null and stage.is_visible_in_tree() and stage.size.y >= 400.0 and q != null and q.is_visible_in_tree()
			and pin != null and pin.get_global_rect().end.y <= stage.get_global_rect().position.y + 0.5
			and q.get_global_rect().position.y >= stage.get_global_rect().end.y - 0.5
			and go != null and go.is_visible_in_tree() and view.encloses(go.get_global_rect())
			and a0 != null and not a0.is_visible_in_tree() and not Press.skip_button(self, press, true).is_visible_in_tree(),
			"Phone: the room comes first, filling the page, his line over it, the question and Answer under it, no answers yet (%s)"
			% (str(stage.size) if stage != null else "-"))
	var column: Control = Press.answers(self, press, true)
	var sheet: ScrollContainer = column.get_parent() as ScrollContainer if column != null else null
	_check(sheet != null and column.get_combined_minimum_size().y <= sheet.size.y + 0.5,
			"Phone: the room's stage fits, nothing scrolls (%.0f in %.0f)" % [
			column.get_combined_minimum_size().y if column != null else 0.0, sheet.size.y if sheet != null else 0.0])
	var why: String = await Tap.tap(go) if go != null else "missing"
	await _settle()
	var answers: Array = []
	for i in range(4):
		var a: Button = Press.answer_button(self, i, press, true)
		if a != null and a.is_visible_in_tree() and view.encloses(a.get_global_rect()):
			answers.append(a)
	var skip: Control = Press.skip_button(self, press, true)
	_check(why == "" and not stage.is_visible_in_tree() and not go.is_visible_in_tree() and q.is_visible_in_tree()
			and answers.size() == 4 and skip != null and skip.is_visible_in_tree() and view.encloses(skip.get_global_rect())
			and _state.media_conference_pending(),
			"Phone: a real tap on Answer puts the room away for the question and the four answers, on screen (%s, %d)" % [why, answers.size()])
	_check(column.get_combined_minimum_size().y <= sheet.size.y + 0.5,
			"Phone: the answers fit, nothing scrolls (%.0f in %.0f)" % [column.get_combined_minimum_size().y, sheet.size.y])
	router.handle_back(true)
	await _settle()
	_check(router.current() == "press" and stage.is_visible_in_tree() and go.is_visible_in_tree()
			and not answers[0].is_visible_in_tree() and _state.media_conference_pending(),
			"Phone: Back from the answers goes back to the room, the question still to answer")
	why = await Tap.tap(go)
	await _settle()
	why += await Tap.tap(answers[0])
	await _settle()
	var head: Control = Press.outcome_line(self, press, true)
	var done: Button = Press.outcome_done(self, press, true)
	_check(why == "" and head != null and head.is_visible_in_tree() and stage.is_visible_in_tree()
			and not _state.media_conference_pending() and done != null and view.encloses(done.get_global_rect()),
			"Phone: a real tap on an answer lands it back in the room, Continue on screen (%s)" % why)
	why = await Tap.tap(done) if done != null else "missing"
	await _settle()
	await _settle()
	_check(why == "" and router.current() == "hub", "Phone: a real tap on Continue returns to the hub (%s)" % why)
	_state.set_vignettes_on(false)
	_state.media_conference = {}
	root.size = size_before


## A PC's job interview (UI batch 5): "Face the press" is sized to its words at
## the right, as Continue sits, and a real tap on it goes on to the questions.
func _test_interview_pc(sz: Vector2i) -> void:
	var db = root.get_node("GameDB")
	_state.reset()
	_state.replay_seed = SUITE_SEED
	_state.start_season("COL", db.club_list("COL"))
	_state.set_vignettes_on(false)
	_state.interview_due = true
	var size_before := root.size
	root.size = sz
	var tag := "%dx%d" % [sz.x, sz.y]
	var iv: Control = load("res://scenes/InterviewScene.tscn").instantiate()
	root.add_child(iv)
	await _settle()
	var view := Rect2(Vector2.ZERO, Vector2(root.size))
	var field: LineEdit = Interview.coach_name_field(self, iv, true)
	var go: Button = Interview.face_the_press(self, iv, true)
	var at: Rect2 = go.get_global_rect() if go != null else Rect2()
	_check(field != null and go != null and at.size.x < 300.0 and view.encloses(at)
			and at.end.x >= field.get_global_rect().end.x - 1.0,
			"PC %s: Face the press is sized to its words, at the right (%s)" % [tag, str(at)])
	if field != null:
		field.text = "Pat Reid"
		field.text_changed.emit(field.text)
		await _settle()
	var why: String = await Tap.tap(go) if go != null else "missing"
	await _settle()
	_check(why == "" and is_instance_valid(iv) and Interview.face_the_press(self, iv, true) == null,
			"PC %s: a real tap on Face the press goes on to the questions (%s)" % [tag, why])
	if is_instance_valid(iv):
		iv.queue_free()
	_state.interview_due = false
	await _settle()
	root.size = size_before
