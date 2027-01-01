extends SceneTree
## godot --headless --path . --script tests/run_combine_screen_tests.gd
## The Combine screen (row 83): reached from the draft room with real taps, the
## day, each test's whole class best first, position and search, a prospect's
## sheet and back to the same place, nobody given a figure he didn't record.
const Tap := preload("res://tests/tap.gd")
const Ran := preload("res://tests/functions_ran.gd")

## The screens' controls, by name, in one place (tests/screens).
const DraftBoard := preload("res://tests/screens/draft_board.gd")
const Sheets := preload("res://tests/screens/sheets.gd")

var _state: Node
var _Combine
var _checks := 0
var _failures: Array[String] = []
var _ui: Control


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	_state = root.get_node("GameState")
	_Combine = load("res://scripts/sim/Combine.gd")
	_state.autosave_enabled = false
	_state.event_sheets = false   # no off-season card opens over the draft here
	_state.save_path = "user://test_combine_screen.save"
	_state.settings_path = "user://test_combine_screen_settings.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_state.settings_path))
	_state.replay_seed = 8331
	_state.reset()
	_state.start_season("COL", root.get_node("GameDB").club_list("COL"))
	root.size = Vector2i(390, 844)
	await _t("_test_model")
	await _t("_test_entry_and_first_visit")
	await _t("_test_day")
	await _t("_test_board_and_return")
	await _t("_test_filters")
	await _t("_test_missed_never_invented")
	await _t("_test_pick_from_sheet")
	await _t("_test_league_draft_has_none")
	await _t("_test_meeting_door")
	await _t("_test_widths")
	await _t("_test_row_lists_settle")
	for sz in [Vector2i(1280, 720), Vector2i(960, 540)]:
		await _t("_test_pc", [sz])
	root.size = Vector2i(390, 844)
	print(Ran.line("CombineScreen", self))
	quit(0 if _failures.is_empty() else 1)


func _open_room(meeting_done := true) -> void:
	if _ui != null:
		_ui.queue_free()
		await _settle()
	var clubs := ["COL", "CAR"]
	var sizes := {"COL": 34, "CAR": 34}
	var counts := {
		"COL": {"RUCK": 2, "MID": 13, "DEF": 9, "FWD": 10},
		"CAR": {"RUCK": 2, "MID": 13, "DEF": 9, "FWD": 10},
	}
	var prospects: Array = load("res://scripts/sim/Prospects.gd").generate_class(_state.season_year + 1, 7331)
	_state.draft = load("res://scripts/sim/Draft.gd").build_intake(prospects, clubs, clubs, 551, sizes, counts)
	_state.draft.start_for_user("COL")
	_state.my_club = "COL"
	_state.draft_meeting_year = _state.season_year if meeting_done else _state.season_year - 1
	_ui = load("res://scenes/DraftScene.tscn").instantiate()
	root.add_child(_ui)
	await _settle()



## Tap `c` (a control the screens' getters found); `what` names it in the checks.
func _tap(c: Control, what: String, why: String) -> void:
	var b := c as Button
	_check(b != null, "%s is there" % what)
	if b != null:
		var missed: String = await Tap.tap(b)
		_check(missed == "", "%s takes a finger: %s" % [why, missed])
	await _settle()


## The class's order, ranks, words and day lines, off the same results the sheet shows.
func _test_model() -> void:
	var prospects: Array = load("res://scripts/sim/Prospects.gd").generate_class(_state.season_year + 1, 7331)
	_check(prospects.size() > 40, "A real class to rank")
	for t in _Combine.TESTS:
		var key := str(t[0])
		var rows: Array = _Combine.ranked(prospects, key, 551)
		var missed: Array = _Combine.untested(prospects, 551)
		_check(rows.size() + missed.size() == prospects.size(), "%s: everyone is ranked or missed" % key)
		for i in rows.size() - 1:
			var a := float(rows[i]["result"])
			var b := float(rows[i + 1]["result"])
			if not ((a <= b) if bool(t[3]) else (a >= b)):
				_check(false, "%s: best first at %d" % [key, i])
				break
		for r in rows:
			if float(r["result"]) != _Combine.result(r["p"], key, 551):
				_check(false, "%s: the screen's figure is the sheet's figure" % key)
				break
		var line: String = _Combine.day_line(key, rows, "Next Man")
		_check(line != "", "%s: a day line" % key)
		var gap: float = absf(float(rows[0]["result"]) - float(rows[1]["result"]))
		_check(gap == 0.0 or line.contains(_Combine.text(key, float(rows[1]["result"]))),
				"%s: the day line quotes the real next result: %s" % [key, line])
		_check(_Combine.day_line(key, rows.slice(0, 1), "") == "", "%s: nobody to compare, no line" % key)
	_check(_Combine.top_ten_words(["sprint", "leap"]) == "Top ten in the sprint and the jump", "Two tests read")
	_check(_Combine.top_ten_words(["sprint", "trial", "kick"]) == "Top ten in the sprint, the time trial and the kicking test", "Three tests read")
	for r in _Combine.all_rounders(prospects, 551):
		_check((r["tests"] as Array).size() >= 2, "Turned heads: two tests or more")
	_check(_Combine.ranked([], "sprint", 551).is_empty() and _Combine.middle([]) == -1.0, "No class, no figures")


func _test_entry_and_first_visit() -> void:
	_state.tutorials = true
	_state.set_setting("seen_draft_intro", true)
	_state.set_setting("seen_combine_intro", false)
	await _open_room()
	_check(DraftBoard.combine_intro(self, _ui, true) == null, "No Combine intro before the Combine is opened")
	var entry := DraftBoard.combine_button(self, _ui, true) as Button
	_check(entry != null and entry.size.y >= 44, "The draft room has a thumb-sized way in")
	await _tap(DraftBoard.combine_button(self, _ui, true), "CombineEntry", "Combine in the draft room")
	_check(DraftBoard.combine_screen(self, _ui, true) != null, "The tap opens the Combine")
	_check(DraftBoard.combine_intro(self, _ui, true) != null, "First visit explains what testing is")
	var said := ""
	for l in (DraftBoard.combine_intro(self, _ui, true) as Node).find_children("*", "Label", true, false):
		said += (l as Label).text + " "
	_check(said.contains("Every club") and said.contains("tell us he can play") and said.contains("scouts"),
			"It separates what's measured from what's scouted: %s" % said)
	await _tap(DraftBoard.combine_intro_ok(self, _ui, true), "CombineIntroOk", "Got it")
	_check(DraftBoard.combine_intro(self, _ui, true) == null, "Got it closes it, the Combine stays")
	_check(DraftBoard.combine_screen(self, _ui, true) != null, "...over the board")
	_check(_ui.handle_back(), "Back closes the Combine")
	await _settle()
	_check(DraftBoard.combine_screen(self, _ui, true) == null, "...and it's gone")
	_check(DraftBoard.combine_button(self, _ui, true) != null, "...back in the draft room")
	await _tap(DraftBoard.combine_button(self, _ui, true), "CombineEntry", "Combine, a second time")
	_check(DraftBoard.combine_intro(self, _ui, true) == null, "The intro shows once")
	await _tap(Sheets.back_button(self, _ui, true), "TopBarBack", "The top bar's back")
	_check(DraftBoard.combine_screen(self, _ui, true) == null, "The top bar's back closes it too")


func _test_day() -> void:
	await _open_room()
	await _tap(DraftBoard.combine_button(self, _ui, true), "CombineEntry", "Combine")
	_check(DraftBoard.combine_tab(self, "day", _ui, true) != null and DraftBoard.combine_part(self, "CombineCount", _ui, true) != null, "It opens on the day")
	_check((DraftBoard.combine_part(self, "CombineCount", _ui, true) as Label).text.contains("prospects tested"), "It says who tested")
	for t in _Combine.TESTS:
		var key := str(t[0])
		_check(DraftBoard.combine_headline(self, key, _ui, true) != null, "%s has a headline" % key)
		_check(DraftBoard.combine_day_line(self, key, _ui, true) != null, "%s has a line about the day" % key)
	var said := ""
	for l in _ui.find_children("*", "Label", true, false):
		said += (l as Label).text + " "
	_check(said.contains("Best in the class"), "The best in each test is named as that")
	for word in ["should", "best pick", "recommend", "take him"]:
		_check(not said.to_lower().contains(word), "The day never says who to take (%s)" % word)
	_check(DraftBoard.combine_part(self, "CombineCaveat", _ui, true) != null, "Testing is one part of it, and it says so")
	await _tap(DraftBoard.combine_all_results(self, "leap", _ui, true), "AllResults_leap", "All results")
	_check(DraftBoard.combine_part(self, "CombineTest", _ui, true) != null and (DraftBoard.combine_part(self, "CombineTest", _ui, true) as Label).text == "Running vertical jump",
			"All results opens that test")
	_ui.handle_back()
	await _settle()


func _test_board_and_return() -> void:
	await _open_room()
	await _tap(DraftBoard.combine_button(self, _ui, true), "CombineEntry", "Combine")
	await _tap(DraftBoard.combine_tab(self, "sprint", _ui, true), "CombineTab_sprint", "Sprint tab")
	var rows := DraftBoard.combine_part(self, "CombineRows", _ui, true)
	_check(rows != null and rows.get_child_count() > 20, "The whole class to scroll")
	_check(DraftBoard.combine_part(self, "CombineMiddle", _ui, true) != null, "It gives the middle of the class to compare to")
	var first := rows.get_child(0) as Button
	var result := DraftBoard.combine_row_part(self, "Result", first, true) as Label
	_check(result != null and result.text.ends_with(" s"), "Results read in their unit")
	var standing := DraftBoard.combine_row_part(self, "Standing", first, true) as Label
	_check(standing != null and standing.text == "Best in the class", "Standing in words")
	var scroll := DraftBoard.combine_part(self, "CombineScroll", _ui, true) as ScrollContainer
	scroll.scroll_vertical = 500
	await _settle()
	var at := scroll.scroll_vertical
	_check(at > 0, "The list scrolls")
	var row := rows.get_child(14) as Button
	var id := str(row.name).trim_prefix("Prospect_")
	var missed: String = await Tap.tap(row)
	_check(missed == "", "A row takes a finger: %s" % missed)
	await _settle()
	var sheet := DraftBoard.detail(self, _ui, true)
	_check(sheet != null, "A row opens his sheet")
	_check(sheet != null and sheet.get_index() > DraftBoard.combine_screen(self, _ui, true).get_index(), "...over the Combine")
	_check(_ui._detail_id == id, "...the man tapped")
	_check(not DraftBoard.combine_reads(self, _ui, true).is_empty(), "...with the scouts' read on it")
	_check(_ui.handle_back(), "Back closes the sheet")
	await _settle()
	_check(DraftBoard.detail(self, _ui, true) == null and DraftBoard.combine_screen(self, _ui, true) != null, "...not the Combine")
	_check(DraftBoard.combine_part(self, "CombineTest", _ui, true) != null and (DraftBoard.combine_part(self, "CombineTest", _ui, true) as Label).text == "20 m sprint", "Same test")
	_check(scroll.scroll_vertical == at, "Same place in the list")
	_check(_ui.handle_back(), "Back again closes the Combine")
	await _settle()
	await _tap(DraftBoard.combine_button(self, _ui, true), "CombineEntry", "Combine again")
	_check((DraftBoard.combine_part(self, "CombineTest", _ui, true) as Label).text == "20 m sprint", "A later visit comes back to the same test")
	await _settle()
	_check((DraftBoard.combine_part(self, "CombineScroll", _ui, true) as ScrollContainer).scroll_vertical == at, "...and the same place")
	_ui.handle_back()
	await _settle()


func _test_filters() -> void:
	await _open_room()
	await _tap(DraftBoard.combine_button(self, _ui, true), "CombineEntry", "Combine")
	await _tap(DraftBoard.combine_tab(self, "kick", _ui, true), "CombineTab_kick", "Kick tab")
	await _tap(DraftBoard.combine_role(self, "RUCK", _ui, true), "CombineRole_RUCK", "RUCK filter")
	var rows := DraftBoard.combine_part(self, "CombineRows", _ui, true)
	_check(rows.get_child_count() > 0, "Some rucks in the class")
	for r in rows.get_children():
		var id := str(r.name).trim_prefix("Prospect_").trim_prefix("Missed_")
		if id.begins_with("CombineMore"):
			continue
		_check(str(_ui._player_by_id(id).get("role", "")) == "RUCK", "Only rucks: %s" % id)
	var field := DraftBoard.combine_part(self, "CombineSearch", _ui, true) as LineEdit
	_check(field != null, "A search box")
	field.text = "zzzz"
	field.text_changed.emit("zzzz")
	await _settle()
	_check(DraftBoard.combine_part(self, "CombineNone", _ui, true) != null, "No match says so")
	await _tap(DraftBoard.combine_part(self, "CombineClear", _ui, true), "CombineClear", "Clear")
	_check((DraftBoard.combine_part(self, "CombineSearch", _ui, true) as LineEdit).text == "", "Clear empties the search")
	_check(DraftBoard.combine_part(self, "CombineNone", _ui, true) == null, "...and the class is back")
	_check(DraftBoard.combine_part(self, "CombineRows", _ui, true).get_child_count() > 20, "...all of it")
	var more := DraftBoard.combine_part(self, "CombineMore", _ui, true) as Button
	_check(more != null, "A long class pages")
	if more != null:
		var before := DraftBoard.combine_part(self, "CombineRows", _ui, true).get_child_count()
		_check((await Tap.tap(more)) == "", "Show more takes a finger")
		await _settle()
		_check(DraftBoard.combine_part(self, "CombineRows", _ui, true).get_child_count() > before, "Show more shows more")
	_ui.handle_back()
	await _settle()


func _test_missed_never_invented() -> void:
	await _open_room()
	var pool: Array = _state.draft.pool.filter(func(p): return bool(p.get("projected", false)))
	var missed: Array = _Combine.untested(pool, _state.draft.seed)
	_check(not missed.is_empty(), "This class has someone who missed testing")
	await _tap(DraftBoard.combine_button(self, _ui, true), "CombineEntry", "Combine")
	_check((DraftBoard.combine_part(self, "CombineCount", _ui, true) as Label).text.contains("missed testing"), "The day says some missed it")
	await _tap(DraftBoard.combine_tab(self, "trial", _ui, true), "CombineTab_trial", "2 km tab")
	_ui._combine_place["shown"] = 999
	_ui._combine._fill_rows("trial")
	await _settle()
	var row := DraftBoard.combine_missed(self, str(missed[0]["id"]), _ui, true)
	_check(row != null, "He's listed")
	_check(row != null and DraftBoard.combine_row_part(self, "Result", row, true) == null, "...with no figure")
	_check(row != null and (DraftBoard.combine_row_part(self, "Standing", row, true) as Label).text == "Did not test", "...and it says why")
	var rows := DraftBoard.combine_part(self, "CombineRows", _ui, true)
	_check(rows.get_child(rows.get_child_count() - 1).name.begins_with("Missed_"), "...below everyone who tested")
	var ranked_x: float = _name_x(rows.get_child(0))
	_check(row != null and is_equal_approx(_name_x(row), ranked_x), "...in the same columns as the ranked rows")
	_ui._combine_place["shown"] = 40
	_ui.handle_back()
	await _settle()


## A pick from a sheet over the Combine lands back on the board; the man's row
## then says where he went.
func _test_pick_from_sheet() -> void:
	await _open_room()
	await _tap(DraftBoard.combine_button(self, _ui, true), "CombineEntry", "Combine")
	await _tap(DraftBoard.combine_tab(self, "sprint", _ui, true), "CombineTab_sprint", "Sprint tab")
	var rows := DraftBoard.combine_part(self, "CombineRows", _ui, true)
	var id := str(rows.get_child(0).name).trim_prefix("Prospect_")
	_check((await Tap.tap(rows.get_child(0) as Button)) == "", "A row takes a finger")
	await _settle()
	await _tap(DraftBoard.detail_draft_button(self, _ui, true), "DetailDraft", "Draft from his sheet")
	_check(_state.draft.has(id), "The pick is made")
	_check(DraftBoard.combine_screen(self, _ui, true) == null, "...and lands on the board")
	await _settle()
	_ui.call("_finish_night")
	await _settle()
	await _tap(DraftBoard.combine_button(self, _ui, true), "CombineEntry", "Combine after the pick")
	var row := DraftBoard.combine_prospect(self, id, _ui, true)
	_check(row != null, "He's still in the day's results")
	var said := ""
	if row != null:
		for l in row.find_children("*", "Label", true, false):
			said += (l as Label).text + " "
	_check(said.contains("on our list"), "...and it says he's yours: %s" % said)
	# He stays in the draft's pool and joins its picks: still one man, one row.
	await _tap(DraftBoard.combine_tab(self, "day", _ui, true), "CombineTab_day", "The day after the pick")
	var class_size: int = _state.draft.pool.filter(func(p): return bool(p.get("projected", false))).size()
	_check((DraftBoard.combine_part(self, "CombineCount", _ui, true) as Label).text.contains("of %d prospects" % class_size)
			or (DraftBoard.combine_part(self, "CombineCount", _ui, true) as Label).text.begins_with("All %d" % class_size),
			"The class is the same size after a pick: %s" % (DraftBoard.combine_part(self, "CombineCount", _ui, true) as Label).text)
	await _tap(DraftBoard.combine_tab(self, "sprint", _ui, true), "CombineTab_sprint", "Sprint tab after the pick")
	_ui._combine_place["shown"] = 999
	_ui._combine._fill_rows("sprint")
	await _settle()
	var his := 0
	var ids := {}
	var doubled := 0
	for r in DraftBoard.combine_part(self, "CombineRows", _ui, true).get_children():
		var rid := str(r.get_meta("prospect_id", ""))
		if rid == id:
			his += 1
		if rid != "" and ids.has(rid):
			doubled += 1
		ids[rid] = true
	_check(his == 1, "He's on the board once: %d" % his)
	_check(doubled == 0, "Nobody is on the board twice: %d" % doubled)
	_ui._combine_place["shown"] = 40
	_ui.handle_back()
	await _settle()


func _test_league_draft_has_none() -> void:
	if _ui != null:
		_ui.queue_free()
		await _settle()
	var db := root.get_node("GameDB")
	_state.draft = load("res://scripts/sim/Draft.gd").new(db.all_players_sorted() + db.all_draftees_sorted(),
			db.active_clubs(2027).duplicate(), 12345)
	_state.draft.start_for_user("COL")
	_ui = load("res://scenes/DraftScene.tscn").instantiate()
	root.add_child(_ui)
	await _settle()
	_check(DraftBoard.back_to_menu_button(self, _ui, true) != null, "The league draft's room is up")
	_check(DraftBoard.combine_button(self, _ui, true) == null, "A league draft never had a Combine: no way in")


## Before the draft: the meeting has its own door, and closing the Combine comes
## back to the meeting.
func _test_meeting_door() -> void:
	await _open_room(false)
	_check(DraftBoard.meeting(self, _ui, true) != null, "The meeting opens first")
	await _tap(DraftBoard.meeting_combine_button(self, _ui, true), "MeetingCombine", "See the Combine")
	_check(DraftBoard.combine_screen(self, _ui, true) != null, "The meeting's door opens the Combine")
	_check(DraftBoard.combine_screen(self, _ui, true).get_index() > DraftBoard.meeting(self, _ui, true).get_index(), "...over the meeting")
	await _tap(DraftBoard.combine_tab(self, "leap", _ui, true), "CombineTab_leap", "A tab over the meeting")
	_check(DraftBoard.combine_part(self, "CombineTest", _ui, true) != null, "The Combine takes the taps, not the meeting under it")
	_check(_ui.handle_back(), "Back closes the Combine")
	await _settle()
	_check(DraftBoard.combine_screen(self, _ui, true) == null and DraftBoard.meeting(self, _ui, true) != null, "...back to the meeting")


## A list that shows the rows that fit (the news on the home page, our lists) settles at every height it
## is given: a first row that fits only without the closing line once swapped with its short form for
## ever, until the game ran out of memory.
func _test_row_lists_settle() -> void:
	var parts: GDScript = load("res://scripts/ui/UiParts.gd")
	var kit: GDScript = load("res://scripts/ui/UiKit.gd")
	# Wrapped words, as on the screens: a row of them asks for another height each time it is shown.
	var story := func(words: int) -> Control:
		var v := VBoxContainer.new()
		v.add_child(kit.lbl("word ".repeat(words), kit.BODY, kit.TEXT))
		var under := HBoxContainer.new()
		var more: Label = kit.lbl("some more of the story here", kit.SECONDARY, kit.TEXT)
		more.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		under.add_child(more)
		v.add_child(under)
		return v
	var sorts := {}
	var both := []
	var lists := []
	for h in range(120, 260, 4):
		var f: Container = parts.FitRows.new(4.0)
		for words in [30, 12, 12]:
			f.add_child(story.call(words))
		f.brief(story.call(6))
		f.closing(story.call(1), func(_n: int): pass)
		sorts[h] = 0
		f.sort_children.connect(func():
			sorts[h] += 1
			# Far past settling: stopped here, not when the memory runs out.
			if sorts[h] > 60:
				f.set("short", null))
		var box := VBoxContainer.new()
		box.size = Vector2(220, h)
		root.add_child(box)
		box.add_child(f)
		lists.append(f)
	for i in 4:
		await process_frame
	for f: Container in lists:
		if (f.get_child(0) as Control).visible == (f.get_child(3) as Control).visible:
			both.append(int(f.size.y))
		f.get_parent().queue_free()
	var loose := sorts.keys().filter(func(h: int): return sorts[h] > 10)
	_check(loose.is_empty(), "A list of rows settles at every height (never at %s)" % str(loose))
	_check(both.is_empty(), "Its first row or its short form shows, one of the two (not at %s)" % str(both))


func _test_widths() -> void:
	for w in [320, 360, 390]:
		root.size = Vector2i(w, 800)
		await _open_room()
		await _tap(DraftBoard.combine_button(self, _ui, true), "CombineEntry", "Combine at %d" % w)
		for view in ["day", "sprint"]:
			await _tap(DraftBoard.combine_tab(self, view, _ui, true), "CombineTab_" + view, "%s at %d" % [view, w])
			var view_rect := Rect2(Vector2.ZERO, root.get_visible_rect().size).grow(1)
			for t in DraftBoard.combine_part(self, "CombineTabs", _ui, true).get_children():
				_check(view_rect.encloses((t as Control).get_global_rect()), "%s fits at %d" % [t.name, w])
				_check((t as Control).size.y >= 44, "%s thumb-sized at %d" % [t.name, w])
			var body := DraftBoard.combine_part(self, "CombineBody", _ui, true) as Control
			var sc := DraftBoard.combine_part(self, "CombineScroll", _ui, true) as Control
			_check(body.size.x <= sc.size.x + 1.0, "%s doesn't run off the side at %d" % [view, w])
		var entry_rect: Rect2 = DraftBoard.combine_screen(self, _ui, true).get_global_rect()
		_check(view_ok(entry_rect), "The Combine fills the screen at %d" % w)
		_ui.handle_back()
		await _settle()
		var entry := DraftBoard.combine_button(self, _ui, true) as Control
		_check(entry != null and Rect2(Vector2.ZERO, root.get_visible_rect().size).grow(1).encloses(entry.get_global_rect()),
				"The way in stays on screen at %d" % w)
	root.size = Vector2i(390, 844)


## A PC (UI batch 5, the director's board A, "four tests across"): the day's four
## tests side by side and the turned heads in a row, nothing scrolling; a test's
## class in one-line rows, two columns, a page at a time; every step a real tap.
func _test_pc(sz: Vector2i) -> void:
	root.size = sz
	var tag := "PC %dx%d" % [sz.x, sz.y]
	await _open_room()
	await _tap(DraftBoard.combine_button(self, _ui, true), "CombineEntry", "%s: Combine" % tag)
	var view := Rect2(Vector2.ZERO, root.get_visible_rect().size).grow(1)
	await _tap(DraftBoard.combine_tab(self, "day", _ui, true), "CombineTab_day", "%s: the day" % tag)
	await _settle()
	var tabs := DraftBoard.combine_part(self, "CombineTabs", _ui, true)
	var widths := []
	for t in tabs.get_children():
		if t is Button:
			widths.append(int((t as Control).size.x))
			_check((t as Control).size.x < 200.0 and (t as Control).size.y >= 44.0
					and view.encloses((t as Control).get_global_rect()),
					"%s: %s is sized to its words, on screen (%s)" % [tag, t.name, str((t as Control).size)])
	_check(widths.size() == 5, "%s: five tabs (%s)" % [tag, widths])
	var across := DraftBoard.combine_part(self, "CombineDay", _ui, true) as HBoxContainer
	var blocks := []
	for key in ["sprint", "trial", "leap", "kick"]:
		var b := DraftBoard.combine_headline(self, key, _ui, true) as Control
		if b != null:
			blocks.append(b)
	_check(across != null and blocks.size() == 4, "%s: the four tests are on the day (%d)" % [tag, blocks.size()])
	if blocks.size() == 4:
		var row_ok := true
		for i in range(1, 4):
			var a: Rect2 = blocks[i - 1].get_global_rect()
			var b: Rect2 = blocks[i].get_global_rect()
			row_ok = row_ok and is_equal_approx(a.position.y, b.position.y) and b.position.x > a.end.x
		_check(row_ok, "%s: the four tests sit side by side" % tag)
		var w0: float = blocks[0].size.x
		_check(blocks.all(func(b): return absf(b.size.x - w0) <= 1.0), "%s: the four tests are the same width" % tag)
	var heads := DraftBoard.combine_part(self, "TurnedHeads", _ui, true) as Control
	var three := []
	if heads != null:
		three = heads.get_children().filter(func(c): return str(c.name).begins_with("TurnedHeads_"))
	_check(three.size() >= 1 and three.size() <= 3
			and three.all(func(c): return is_equal_approx(c.get_global_rect().position.y, three[0].get_global_rect().position.y)),
			"%s: the turned heads sit in a row (%d)" % [tag, three.size()])
	var body := DraftBoard.combine_part(self, "CombineBody", _ui, true) as Control
	var sc := DraftBoard.combine_part(self, "CombineScroll", _ui, true) as Control
	_check(body != null and sc != null and body.get_combined_minimum_size().y <= sc.size.y + 0.5,
			"%s: the day fits the window, nothing scrolls (%.0f in %.0f)" % [tag,
			body.get_combined_minimum_size().y if body != null else 0.0, sc.size.y if sc != null else 0.0])
	var note := DraftBoard.combine_part(self, "CombineCaveat", _ui, true) as Control
	_check(note != null and view.encloses(note.get_global_rect()), "%s: the caveat is on screen" % tag)
	# All results opens that test's class.
	await _tap(DraftBoard.combine_all_results(self, "sprint", _ui, true), "AllResults_sprint", "%s: All results" % tag)
	_check(DraftBoard.combine_part(self, "CombineTest", _ui, true) != null and (DraftBoard.combine_part(self, "CombineTest", _ui, true) as Label).text == "20 m sprint",
			"%s: All results opens the sprint" % tag)
	_check(DraftBoard.combine_part(self, "CombineScroll", _ui, true) == null, "%s: a test's class doesn't scroll" % tag)
	var room := DraftBoard.combine_part(self, "CombineRoom", _ui, true) as Control
	var cols := []
	for c in 2:
		var col := DraftBoard.combine_column(self, c, _ui, true) as Control
		if col != null:
			cols.append(col)
	_check(room != null and cols.size() == 2 and cols[1].get_global_rect().position.x > cols[0].get_global_rect().end.x,
			"%s: the class runs in two columns (%d)" % [tag, cols.size()])
	if room == null or cols.size() < 2:
		_ui.handle_back()
		await _settle()
		return
	var row_h: float = load("res://scripts/ui/DraftParts.gd").row_h()   # by path: it reaches the kit
	var per := int(room.size.y / row_h)
	var shown: int = cols[0].get_child_count() + cols[1].get_child_count()
	var total: int = _state.draft.pool.filter(func(p): return bool(p.get("projected", false))).size()
	_check(cols[0].get_child_count() == mini(per, total) and shown == mini(per * 2, total),
			"%s: as many to a column as the window holds (%d a column, %d shown, %d tall)" % [tag, per, shown, int(room.size.y)])
	var on_screen := true
	for c in cols:
		for r in (c as Control).get_children():
			on_screen = on_screen and view.encloses((r as Control).get_global_rect()) and is_equal_approx((r as Control).size.y, row_h)
	_check(on_screen, "%s: every row is one line and on screen" % tag)
	var page := DraftBoard.combine_part(self, "CombinePager", _ui, true) as Control
	_check(page != null and view.encloses(page.get_global_rect()), "%s: the page's foot is on screen" % tag)
	var info := DraftBoard.combine_part(self, "CombinePageInfo", _ui, true) as Label
	_check(info != null and info.text == "Fastest first  ·  1-%d of %d" % [shown, total],
			"%s: the foot says where you are (%s)" % [tag, info.text if info != null else "-"])
	var first := cols[0].get_child(0) as Button
	var res := DraftBoard.combine_row_part(self, "Result", first, true) as Label
	var st := DraftBoard.combine_row_part(self, "Standing", first, true) as Label
	_check(res != null and res.text.ends_with(" s") and st != null and st.text == "Best in the class",
			"%s: a row reads his time and where it stands" % tag)
	if shown < total:
		await _tap(DraftBoard.combine_part(self, "CombineNext", _ui, true), "CombineNext", "%s: Next" % tag)
		info = DraftBoard.combine_part(self, "CombinePageInfo", _ui, true) as Label
		_check(info != null and info.text.begins_with("Fastest first  ·  %d-" % (shown + 1)),
				"%s: Next turns the page (%s)" % [tag, info.text if info != null else "-"])
		_check(DraftBoard.combine_part(self, "CombinePrev", _ui, true) != null, "%s: ...and there's a way back" % tag)
		await _tap(DraftBoard.combine_part(self, "CombinePrev", _ui, true), "CombinePrev", "%s: Previous" % tag)
		info = DraftBoard.combine_part(self, "CombinePageInfo", _ui, true) as Label
		_check(info != null and info.text.begins_with("Fastest first  ·  1-"), "%s: Previous turns it back" % tag)
	# A row opens his sheet over the class, and back comes back to the same page.
	if shown < total:
		await _tap(DraftBoard.combine_part(self, "CombineNext", _ui, true), "CombineNext", "%s: Next again" % tag)
	var at := (DraftBoard.combine_part(self, "CombinePageInfo", _ui, true) as Label).text
	# The page's last row: a short last page may fill only the first column.
	var last := DraftBoard.combine_column(self, 1, _ui, true) as Control
	if last == null or last.get_child_count() == 0:
		last = DraftBoard.combine_column(self, 0, _ui, true) as Control
	var row := last.get_child(last.get_child_count() - 1) as Button
	var id := str(row.get_meta("prospect_id", ""))
	_check((await Tap.tap(row)) == "", "%s: a row takes a finger" % tag)
	await _settle()
	_check(DraftBoard.detail(self, _ui, true) != null and _ui._detail_id == id, "%s: a row opens his sheet" % tag)
	_check(_ui.handle_back(), "%s: Back closes the sheet" % tag)
	await _settle()
	_check(DraftBoard.combine_part(self, "CombineTest", _ui, true) != null and (DraftBoard.combine_part(self, "CombinePageInfo", _ui, true) as Label).text == at,
			"%s: ...back on the same page (%s)" % [tag, at])
	# The position filter and the search.
	await _tap(DraftBoard.combine_role(self, "RUCK", _ui, true), "CombineRole_RUCK", "%s: RUCK filter" % tag)
	var only := true
	var seen := 0
	for c in 2:
		var col := DraftBoard.combine_column(self, c, _ui, true)
		if col == null:
			continue
		for r in col.get_children():
			seen += 1
			only = only and str(_ui._player_by_id(str(r.get_meta("prospect_id", ""))).get("role", "")) == "RUCK"
	_check(seen > 0 and only, "%s: only rucks (%d)" % [tag, seen])
	var chip := DraftBoard.combine_role(self, "RUCK", _ui, true) as Control
	_check(chip != null and chip.size.x < 120.0 and chip.size.y >= 32.0, "%s: a filter is sized to its word (%s)" % [tag,
			str(chip.size) if chip != null else "-"])
	var field := DraftBoard.combine_part(self, "CombineSearch", _ui, true) as LineEdit
	field.text = "zzzz"
	field.text_changed.emit("zzzz")
	await _settle()
	_check(DraftBoard.combine_part(self, "CombineNone", _ui, true) != null, "%s: no match says so" % tag)
	await _tap(DraftBoard.combine_part(self, "CombineClear", _ui, true), "CombineClear", "%s: Clear" % tag)
	_check(DraftBoard.combine_part(self, "CombineNone", _ui, true) == null and (DraftBoard.combine_part(self, "CombineSearch", _ui, true) as LineEdit).text == "", "%s: ...and the class is back" % tag)
	_check(_ui.handle_back(), "%s: Back closes the Combine" % tag)
	await _settle()


## Where a row's first column after the rank starts.
func _name_x(row: Node) -> float:
	var rank := DraftBoard.combine_row_part(self, "Rank", row, true) as Control
	return -1.0 if rank == null else rank.size.x + rank.global_position.x


func view_ok(r: Rect2) -> bool:
	return r.size.x >= root.get_visible_rect().size.x - 1.0 and r.size.y >= root.get_visible_rect().size.y - 1.0


func _settle() -> void:
	for i in range(6):
		await process_frame


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures.append(what)
		push_error(what)


func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)
