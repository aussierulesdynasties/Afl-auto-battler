extends SceneTree
## godot --headless --path . --script tests/run_keyboard_tests.gd
## The phone keyboard, on every screen with a text field (director's clips,
## 2026-10-14, phone on its side: the keyboard opened and closed by itself and
## the letters never reached "Search players").
##
## What a browser does when the keyboard comes up is stood in for here:
##  - the window loses height and keeps its width in pixels (browsers that
##    make room for the keyboard), on a phone on its side, a phone upright and
##    a tablet, the sizes crossing the draft's short-layout line (680 units)
##    and ScreenLayout's 320-unit floor (a phone on its side with the keyboard
##    up is under it);
##  - the letters arrive the way the engine's web keyboard sends them
##    (DisplayServerWeb::_vk_input_text_callback): the whole text of the box
##    is set on whatever has the focus, with its "text changed" signal, then
##    the caret is walked to its place with Right key presses.
## Each time the SAME field must still be there, still have the focus, and the
## text must land in it and filter the list. The web export must have the
## engine's phone keyboard switched on (export_presets.cfg): without it there
## is no keyboard support in a phone's browser at all.
## Not proved here: a real phone's browser. See the PR for the list to try.

const Tap := preload("res://tests/tap.gd")
## [label, a phone's browser, the window, the window with the keyboard up]
const SIZES := [
	["phone on its side", true, Vector2i(800, 360), Vector2i(800, 140)],
	["big phone on its side", true, Vector2i(915, 412), Vector2i(915, 170)],
	["phone upright", true, Vector2i(360, 800), Vector2i(360, 420)],
	["tablet browser", false, Vector2i(1024, 768), Vector2i(1024, 300)],
]
## A PC's browser has no phone keyboard: a shorter window is a shorter window.
const PC_WEB := Vector2i(1280, 720)

## The screens' controls, by name, in one place (tests/screens).
const DraftBoard := preload("res://tests/screens/draft_board.gd")
const Forge := preload("res://tests/screens/forge.gd")
const Selection := preload("res://tests/screens/selection.gd")
const Sheets := preload("res://tests/screens/sheets.gd")

var _state: Node
var _router: Node
var _db: Node
var _checks := 0
var _failures: Array[String] = []

## The career the other screens are opened on starts from this seed; the
## draft is built with its own explicit seed (12345).
const SUITE_SEED := 2027


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
		push_error(message)

## Runs one test function; it must make at least one check (tests/functions_ran.gd).
const Ran := preload("res://tests/functions_ran.gd")
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func _settle(n := 6) -> void:
	for i in range(n):
		await process_frame


func _run() -> void:
	await process_frame
	_state = root.get_node("GameState")
	_router = root.get_node("Router")
	_db = root.get_node("GameDB")
	_state.autosave_enabled = false
	_state.save_path = "user://test_keyboard.save"
	_state.settings_path = "user://test_keyboard.cfg"
	# Return visits: the first-visit intros (FirstVisitIntro.gd) have their own suite.
	for key in load("res://scripts/ui/FirstVisitIntro.gd").TEXT:
		_state.set_setting("seen_%s_intro" % key, true)
	_state.replay_seed = SUITE_SEED
	_state.delete_saved_career()

	for row in SIZES:
		await _t("_test_draft", [row])
	for row in [SIZES[0], SIZES[2]]:
		await _t("_test_screen_field", [row, "selection", "BuilderSearch", _pull_list_up])
		await _t("_test_screen_field", [row, "training", "", Callable()])
		await _t("_test_screen_field", [row, "forge", "ForgeClubName", _open_club_form])
		await _t("_test_screen_field", [row, "list", "NicknameField", _open_nickname])
	await _t("_test_nickname_line", ["PC", false, Vector2i(1280, 720)])
	await _t("_test_nickname_line", ["phone", true, Vector2i(390, 844)])
	await _t("_test_pc_browser_resize")
	_t("_test_touch_wording")
	await _t("_test_focus_ring")

	load("res://scripts/core/ScreenLayout.gd").force_web_phone = false
	load("res://scripts/core/ScreenLayout.gd").force_web = false
	load("res://scripts/core/ScreenLayout.gd").force_touch = false
	print(Ran.line("Keyboard", self))
	for f in _failures:
		print("  FAIL: " + f)
	quit(1 if not _failures.is_empty() else 0)


## The engine's web keyboard: every letter typed or deleted, the browser's
## text box hands over its whole text. The engine sets it on the control that
## has the focus ("_set_text" with the signal, from the window's text input
## callback) and presses Right once per character to put the caret at the end.
func _web_keyboard(text: String) -> void:
	var owner := root.gui_get_focus_owner()
	if owner == null or not owner.has_method("_set_text"):
		return
	owner.call("_set_text", text, true)
	for i in range(text.length()):
		for down in [true, false]:
			var k := InputEventKey.new()
			k.keycode = KEY_RIGHT
			k.pressed = down
			Input.parse_input_event(k)
	Input.flush_buffered_events()
	await process_frame


## Stand in for the web build: a phone's browser, or a tablet's (a touch
## screen with a desktop user agent), or a PC's (touch false).
func _platform(phone: bool, touch := true) -> void:
	var layout = load("res://scripts/core/ScreenLayout.gd")
	layout.force_web_phone = phone
	layout.force_web = not phone
	layout.force_touch = touch and not phone


## A PC's browser made shorter with a text field focused is laid out again for
## the shorter window: the phone keyboard rule is for touch screens only.
func _test_pc_browser_resize() -> void:
	_platform(false, false)
	root.size = PC_WEB
	await _settle()
	var field := LineEdit.new()
	root.add_child(field)
	field.grab_focus()
	await _settle()
	var before := _units()
	root.size = Vector2i(PC_WEB.x, 300)
	await _settle()
	var layout := root.get_node("ScreenLayout")
	_check(not bool(layout.keyboard_up), "PC browser: a shorter window is not a phone keyboard")
	_check(absf(_units().y - before.y) > 1.0 or absf(_units().x - before.x) > 1.0,
			"PC browser: the shorter window is laid out again (%s, was %s)" % [str(_units()), str(before)])
	field.queue_free()
	root.size = PC_WEB
	await _settle()


## A tablet's browser with a desktop user agent says Tap; a PC's says Click;
## the layout of either follows its size, not the touch screen.
func _test_touch_wording() -> void:
	var layout = load("res://scripts/core/ScreenLayout.gd")
	var intro = load("res://scripts/ui/FirstVisitIntro.gd")
	_platform(true, true)
	_check(str(intro.lines_for("list")[1]).begins_with("Tap a player"), "Phone: the list's first note says Tap")
	_platform(false, true)
	_check(layout.tap_word() == "Tap", "Tablet browser: Tap")
	_check(layout.roomy(1280, 720), "Tablet browser: a roomy screen keeps the wide layout")
	_platform(false, false)
	_check(layout.tap_word() == "Click", "PC browser: Click")
	_check(str(intro.lines_for("list")[1]).begins_with("Click a player"), "PC browser: the list's first note says Click")


func _units() -> Vector2:
	return root.get_visible_rect().size


## Keyboard up and down three times: the same field, focused, text kept, and
## the screen's width in units as it was (so nothing is laid out again).
func _cycles(label: String, field: LineEdit, full: Vector2i, up: Vector2i, finder: Callable) -> void:
	var width := _units().x
	var text := field.text
	for cycle in range(3):
		for size in [up, full]:
			var word := "up" if size == up else "down"
			root.size = size
			await _settle()
			var ok := is_instance_valid(field)
			_check(ok, "%s, keyboard %s %d: the field was not freed" % [label, word, cycle])
			if not ok:
				return
			_check(finder.call() == field, "%s, keyboard %s %d: it is the same field" % [label, word, cycle])
			_check(field.has_focus() and field.is_editing(),
					"%s, keyboard %s %d: the field still has the focus" % [label, word, cycle])
			_check(field.text == text, "%s, keyboard %s %d: its text is kept" % [label, word, cycle])
			_check(absf(_units().x - width) < 1.0,
					"%s, keyboard %s %d: the screen is as wide as it was (%s, was %s)"
					% [label, word, cycle, str(_units().x), str(width)])


func _new_draft() -> Control:
	_state.reset()
	_state.draft = load("res://scripts/sim/Draft.gd").new(_db.all_players_sorted(),
			_db.active_clubs(2026).duplicate(), 12345)
	var ui: Control = load("res://scenes/DraftScene.tscn").instantiate()
	root.add_child(ui)
	ui.call("_on_club_chosen", "COL")
	return ui


func _test_draft(row: Array) -> void:
	var label := "Draft, %s" % str(row[0])
	var full: Vector2i = row[2]
	var up: Vector2i = row[3]
	_platform(bool(row[1]))
	root.size = full
	await _settle()
	var ui := _new_draft()
	await _settle()
	ui.call("_select_tab", "pool")
	await _settle()
	var finder := func(): return DraftBoard.search(self, ui, true)
	var field: LineEdit = finder.call()
	_check(field != null and field.is_visible_in_tree(), "%s: Search players is on the pool" % label)
	if field == null:
		ui.queue_free()
		return
	var why: String = await Tap.tap(field)
	_check(field.has_focus(), "%s: a real tap on Search players gives it the focus (%s)" % [label, why])
	var key_before: String = ui.get("_layout_key")
	await _cycles(label, field, full, up, finder)
	if not is_instance_valid(field):
		ui.queue_free()
		return
	_check(ui.get("_layout_key") == key_before, "%s: the draft kept its layout" % label)

	# Typing with the keyboard up: the engine's web keyboard sends the box's
	# whole text each time a letter is added or deleted.
	root.size = up
	await _settle()
	for typed in ["v", "va", "van"]:
		await _web_keyboard(typed)
	await create_timer(0.4).timeout
	await _settle()
	_check(is_instance_valid(field) and field.text == "van" and field.caret_column == 3,
			"%s: typing van with the keyboard up fills the field (%s)" % [label, field.text])
	var all_n: int = _state.draft.board("", "", "", "overall", true).size()
	var want: int = _state.draft.board("", "", "van", "overall", true).size()
	_check(str(ui.get("_search")) == "van" and want < all_n,
			"%s: the pool is filtered to van (%s)" % [label, str(ui.get("_search"))])
	_check(str(ui.get("_board_info").text).contains(str(want)),
			"%s: the list shows the %d found (%s)" % [label, want, ui.get("_board_info").text])
	_check(finder.call() == field and field.has_focus(),
			"%s: the list filtering leaves the field alone" % label)
	await _web_keyboard("va")
	await create_timer(0.4).timeout
	await _settle()
	_check(field.text == "va" and str(ui.get("_search")) == "va",
			"%s: deleting a letter reaches the field and the list (%s)" % [label, field.text])
	root.size = full
	await _settle()
	_check(is_instance_valid(field) and field.has_focus() and field.text == "va",
			"%s: keyboard down, the field and its text are as they were" % label)

	# Turning the phone while typing: the draft lays itself out for the new
	# shape, and the search text and the focus come with it.
	root.size = Vector2i(full.y, full.x)
	await _settle()
	var turned: LineEdit = finder.call()
	_check(ui.get("_layout_key") != key_before or bool(row[1]) == false,
			"%s: turning the phone lays the draft out again" % label)
	_check(turned != null and turned.text == "va" and turned.has_focus(),
			"%s: turning the phone keeps the search text and the focus" % label)
	if turned != null:
		turned.release_focus()
	ui.queue_free()
	root.size = full
	await _settle()


func _fresh_career() -> void:
	_state.reset()
	_state.replay_seed = SUITE_SEED
	_state.start_season("COL", _db.club_list("COL"))
	_state.tutorials = false


func _open_club_form() -> void:
	var b: Button = Forge.create_club_button(self, null, true)
	if b != null:
		await Tap.tap(b)
		await _settle()
		# The club's name is on a page of its own on a phone.
		Forge.club_name_field(self)
		await _settle()


## On a phone Team selection's list rests as one line (director, 2026-11-25):
## a real tap on its pull brings the search field up with the cards.
func _pull_list_up() -> void:
	var pull: Control = Selection.list_pull(self, null, true)
	if pull != null and pull.is_visible_in_tree():
		await Tap.tap(pull)
		await Tap.steady(Selection.list_sheet(self, null, true))


## A player of your own, his profile, and "Add a nickname".
func _open_nickname() -> void:
	var sheet = load("res://scripts/ui/PlayerSheet.gd")
	var mine: Array = _state.my_list() if _state.has_method("my_list") else []
	var p: Dictionary = mine[0] if not mine.is_empty() else {}
	if p.is_empty():
		for q in _db.club_list("COL"):
			if not _state.list_player(str(q.get("id", ""))).is_empty():
				p = _state.list_player(str(q["id"]))
				break
	if p.is_empty():
		return
	sheet.open(current_scene, p)
	await _settle()
	await Sheets.turn_profile(self, "club")
	var edit: Button = Sheets.nickname_edit(self, null, true)
	if edit != null:
		await Tap.tap(edit)
		await _settle()


## A nickname reads on one line beside its Change button, also with the field
## open (director 2026-10-14: JEFFO drawn one letter per line).
func _test_nickname_line(label: String, phone: bool, size: Vector2i) -> void:
	_platform(phone)
	root.size = size
	await _settle()
	_fresh_career()
	_router.stack = []
	_router.go("main")
	await _settle()
	_router.go("hub")
	await _settle()
	_router.go("list")
	await _settle()
	var p: Dictionary = {}
	for q in _db.club_list("COL"):
		if not _state.list_player(str(q.get("id", ""))).is_empty():
			p = _state.list_player(str(q["id"]))
			break
	_check(not p.is_empty(), "%s nickname: a player of your own to open" % label)
	if p.is_empty():
		return
	_state.set_player_nickname(str(p["id"]), "Jeffo")
	load("res://scripts/ui/PlayerSheet.gd").open(current_scene, p)
	await _settle()
	await Sheets.turn_profile(self, "club")
	var nl: Label = Sheets.nickname_text(self, null, true)
	var edit: Button = Sheets.nickname_edit(self, null, true)
	_check(nl != null and edit != null, "%s nickname: the nickname and its Change button are there" % label)
	if nl == null or edit == null:
		return
	var line: float = nl.get_theme_font("font").get_height(nl.get_theme_font_size("font_size"))
	_check(nl.size.y < line * 2.0, "%s nickname: one line (%.0f high, a line is %.0f)" % [label, nl.size.y, line])
	_check(edit.size.y < 70.0 and edit.size.y >= line, "%s nickname: Change stays button-sized (%.0f high)" % [label, edit.size.y])
	await Tap.tap(edit)
	await _settle()
	var field: LineEdit = Sheets.nickname_field(self, null, true)
	_check(field != null and field.visible, "%s nickname: a real tap on Change opens the field" % label)
	_check(nl.size.y < line * 2.0, "%s nickname: still one line with the field open (%.0f high)" % [label, nl.size.y])
	_check(edit.text == "Save" and edit.size.y < 70.0, "%s nickname: Save stays button-sized" % label)
	field.text = "Jeff"
	await Tap.tap(edit)
	await _settle()
	_check(nl.text == "\"Jeff\"" and not field.visible, "%s nickname: Save keeps the new nickname" % label)
	# From no nickname, the one you add shows on the profile at once.
	var old_sheet := Sheets.profile(self, null, true)
	if old_sheet != null:
		old_sheet.queue_free()
	await _settle()
	_state.set_player_nickname(str(p["id"]), "")
	load("res://scripts/ui/PlayerSheet.gd").open(current_scene, p)
	await _settle()
	await Sheets.turn_profile(self, "club")
	var add: Button = Sheets.nickname_edit(self, null, true)
	var f2: LineEdit = Sheets.nickname_field(self, null, true)
	var none_yet: Label = Sheets.nickname_text(self, null, true)
	_check(add != null and f2 != null and add.text == "Add a nickname" and (none_yet == null or not none_yet.is_visible_in_tree()),
			"%s nickname: with none, Add a nickname and no empty line" % label)
	if add == null or f2 == null:
		return
	await Tap.tap(add)
	await _settle()
	f2.text = "Jeffo"
	await Tap.tap(add)
	await _settle()
	var shown: Label = Sheets.nickname_text(self, null, true)
	_check(shown != null and shown.is_visible_in_tree() and shown.text == "\"Jeffo\"" and add.text == "Change",
			"%s nickname: one added from none shows on the profile (%s)" % [label, shown.text if shown != null else "no line"])


## Any other screen with a text field: tap it, keyboard up and down, type.
func _test_screen_field(row: Array, route: String, field_name: String, opener: Callable) -> void:
	var label := "%s, %s" % [route.capitalize(), str(row[0])]
	var full: Vector2i = row[2]
	var up: Vector2i = row[3]
	_platform(bool(row[1]))
	root.size = full
	await _settle()
	_fresh_career()
	_router.stack = []
	_router.go("main")
	await _settle()
	_router.go("hub")
	await _settle()
	_router.go(route)
	await _settle()
	if opener.is_valid():
		await opener.call()
	var finder := func():
		if field_name != "":
			return current_scene.find_child(field_name, true, false)
		for f in current_scene.find_children("*", "LineEdit", true, false):
			if f.is_visible_in_tree():
				return f
		return null
	var field: LineEdit = finder.call()
	_check(field != null and field.is_visible_in_tree(), "%s: the text field is on the screen" % label)
	if field == null or not field.is_visible_in_tree():
		return
	var why: String = await Tap.tap(field)
	await _settle()
	if not is_instance_valid(field):
		_check(false, "%s: the tap freed the field" % label)
		return
	_check(field.has_focus(), "%s: a real tap gives the field the focus (%s)" % [label, why])
	if not field.has_focus():
		field.grab_focus()
	await _cycles(label, field, full, up, finder)
	if not is_instance_valid(field):
		return
	root.size = up
	await _settle()
	await _web_keyboard("Bo")
	await _settle()
	_check(is_instance_valid(field) and finder.call() == field and field.text == "Bo",
			"%s: typing with the keyboard up lands in the field (%s)"
			% [label, field.text if is_instance_valid(field) else "freed"])
	_check(is_instance_valid(field) and field.has_focus(), "%s: and the field keeps the focus" % label)
	root.size = full
	await _settle()
	_check(is_instance_valid(field) and field.has_focus() and field.text == "Bo",
			"%s: keyboard down, the field and its text are as they were" % label)
	if is_instance_valid(field):
		field.release_focus()
	await _settle()


## On PC, Tab walks the controls: tabs, text links and choices wear the
## buttons' focus ring (a 2 px TEXT outline) over their own look, and a click
## or a tap shows none (Godot hides focus gained by a pointer).
func _test_focus_ring() -> void:
	var uk = load("res://scripts/ui/UiKit.gd")
	var host := Control.new()
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.size = Vector2i(960, 540)
	root.add_child(host)
	var v: VBoxContainer = uk.vbox(8)
	v.position = Vector2(20, 20)
	v.size = Vector2(500, 400)
	host.add_child(v)
	var tab: Button = uk.tab("Ladder", true)
	tab.name = "FocusTab"
	v.add_child(tab)
	var seg: HBoxContainer = uk.segmented("FocusSeg", [["a", "Season"], ["b", "Career"]], "a")
	v.add_child(seg)
	var link: Button = uk.text_action("See the rule")
	link.name = "FocusLink"
	v.add_child(link)
	var grid: GridContainer = uk.choice_grid("FocusChoice", [["x", "Attack"], ["y", "Defend"]], "x", 2)
	v.add_child(grid)
	var main: Button = uk.btn("Continue", 16, true)
	v.add_child(main)
	await _settle()
	var want: StyleBoxFlat = main.get_theme_stylebox("focus")
	var all := [tab, seg.get_node("FocusSeg_b"), link, grid.get_node("FocusChoice_y")]
	_check(all.size() == 4 and not all.has(null), "the four kinds of control are built")
	for b in all:
		var ring := b.get_theme_stylebox("focus") as StyleBoxFlat
		var rest: StyleBox = b.get_theme_stylebox("normal")
		_check(ring != null and ring != rest and ring.border_width_left == 2 and ring.border_width_bottom == 2
				and ring.border_color == want.border_color and ring.bg_color.a == 0.0,
				"%s: its focus look is the buttons' ring, not its resting look" % b.name)
	# Tab from the first walks to the next, and that focus shows.
	tab.grab_focus()
	await _settle(2)
	_check(tab.has_focus(true), "the keyboard's focus on a tab shows")
	var k := InputEventAction.new()
	k.action = "ui_focus_next"
	k.pressed = true
	Input.parse_input_event(k)
	Input.flush_buffered_events()
	await _settle(2)
	var next := root.gui_get_focus_owner()
	_check(next != null and next != tab and next.has_focus(true), "Tab walks on, and the next control shows its ring (%s)" % (next.name if next != null else "none"))
	# A real tap on a choice: it takes the press, and no ring shows.
	var y: Button = grid.get_node("FocusChoice_y")
	var why: String = await Tap.tap(y)
	_check(why == "", "a real tap reaches the choice (%s)" % why)
	_check(not y.has_focus(true), "a tap or a click shows no ring")
	host.queue_free()
	await _settle()
