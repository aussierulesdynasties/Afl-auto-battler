extends Control
## Main menu: the ground at dusk with the game's name on its board, your career as the one
## big card with Continue, and New career, Club Forge, How to play and Settings under it.
## New career opens a short setup (the season, then the choices that shape it); the
## club is chosen next, at the start of the draft, where each club's first
## pick is shown. The setup changes nothing until the career starts.

## The ground at dusk behind the menu and New career's first page.
const Dusk := preload("res://scripts/ui/DuskGround.gd")
## The number plates and the option card of the new-career pages.
const Parts := preload("res://scripts/ui/NewCareerParts.gd")
const Lay := preload("res://scripts/ui/LayOut.gd")

## The mown turf behind the setup's steps (the menu itself draws the whole ground).
var _turf: Control
## The page's margins: none on the menu, whose picture runs to the window's edges.
var _frame: MarginContainer
## What stays at the top of a new-career page while the rest scrolls: Back and the title, and the
## setup's step tabs.
var _head: VBoxContainer
## The scroll the page lies in, and its column.
var _page: ScrollContainer
var _content: VBoxContainer
## The setup's "Choose your club" button lives under the scrolling choices, so it
## stays in thumb reach however many choices the setup has.
var _footer: VBoxContainer
## The step shown: "home", "year" or "setup".
var _mode := "home"                 # "home" | "year" | "setup"
## The How to play sheet while it is open.
var _help_panel: Control
## The open confirm or warning sheet.
var _confirm_overlay: Control
## The stat guide while it is open.
var _guide_overlay: Control
## The settings sheet while it is open.
var _settings_overlay: Control
## The line that says why a save could not be loaded or restored.
var _load_error: Label
## "Last good save restored.", under Continue until the menu is left.
var _restore_note := ""
## The setup's choices, applied only when the career starts.
var _pick_board := "fair"
## The rival recruiting dial picked.
var _pick_rivals := "shrewd"
## True when tutorials are picked on.
var _pick_tutorials := true
## True when the league's controversies are picked on.
var _pick_controversies := true
## True when the supplements saga is picked on.
var _pick_supplements := true
## Canberra joins (in 2030).
var _pick_canberra := false
## The setup's Canberra question.
var _canberra_row: VBoxContainer
## The coach has read and confirmed the warning for a start that plays years
## without him (the Tasmania 2028 and Canberra 2030 starts).
var _sim_ahead_ok := false
## The setup's questions on what comes with you from the Club Forge: your club and your prospect,
## each null when none is made.
var _forged_row: VBoxContainer
var _prospect_row: VBoxContainer
## The setup's steps by id, their tabs, and the one shown.
var _steps := {}
var _tabs := {}
var _step := "league"
## How far a tab's words stand from its sides.
var _tab_side := float(UiKit.Space.ROOM)
## How the setup's steps share the window: side by side (`_abreast`), all of them on one page (`_all_steps`) or
## on two; else in turn, on a middling window in two columns (`_two_up`).
var _abreast := false
var _all_steps := false
var _two_up := false
## The size of the words under a question and on its cards, and the air between the questions.
var _say_fs := UiKit.BODY
var _say_air := UiKit.SECTION
## How the next career starts (ARD-M5-016): "redraft" or "real" (the real lists).
var _pick_start := "redraft"
## A challenge start (row 114, Challenge.gd): "none", "youth", "rebuild" or
## "goal"; the goal itself starts unpicked (no recommended goal).
var _pick_challenge := "none"
## The goal picked for a goal challenge, "" until one is.
var _pick_goal := ""
## The setup's start question (real lists or a redraft).
var _start_row: VBoxContainer
## The setup's challenge question.
var _challenge_row: VBoxContainer
## The setup's goal question.
var _goal_row: VBoxContainer
## The setup's start button, and the one that leads on to the next step.
var _start_btn: Button
var _next_btn: Button
## True when your Club Forge player comes into the career.
var _pick_prospect := false
## True when your Club Forge club comes into the career.
var _pick_club := false
## The season the career starts in (Datasets id; TODO row 142 L2): picked on the
## year step, which shows only when this build can start more than one.
var _pick_dataset := Datasets.DEFAULT
## A start on today's lists after the league grows (row 142: "2028 (tassie),
## 2030 (canberra)"): the first season, 2028 or 2030, or 0 for any other start.
var _pick_future := 0
## The state league start (TODO row 128): today's real AFL lists run by every
## club's own staff, and you coach a VFL, SANFL or WAFL club (StatePickScene).
var _pick_state := false
## The web build's one line when the browser refuses to keep the save (P-71), or "".
var _storage_line := ""

## The line under the game's name.
const TAGLINE := "Build your dynasty."
## The promise, printed once on the menu (P-70). tools/check_android_permissions.py
## fails CI if the Android export ever asks for more than vibrate.
const OFFLINE_PROMISE := "Plays offline. No ads, no account."
## Where the career is kept, true on every platform: a browser build keeps it in the
## browser, the app and the desktop game on this device (it said "your phone" on all).
const KEPT_ON_DEVICE := "Your career stays on this device."
## Where the career is kept, on the web build.
const KEPT_IN_BROWSER := "Your career stays in this browser."


## The promise as the menu prints it: two lines, the second naming where the save lives.
static func promise_text(web: bool) -> String:
	return OFFLINE_PROMISE + "\n" + (KEPT_IN_BROWSER if web else KEPT_ON_DEVICE)


## Builds the page's frame, loads the saved setup choices, asks the browser to keep the save
## where needed and starts loading the hub in the background.
func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	# The game boots onto this scene directly, not through the Router: put the
	# menu at the bottom of the stack so a screen opened from it (Club Forge)
	# can step back to it with its on-screen Back.
	if Router.stack.is_empty():
		Router.stack.append("main")
	if GameState.new_career_setup_requested:
		GameState.new_career_setup_requested = false
		# Back from Choose your club: the options again, for the season picked.
		_pick_dataset = GameState.dataset if Datasets.ready(GameState.dataset) else Datasets.DEFAULT
		_mode = "setup"
		if GameState.new_career_state_requested:
			# Back from the state club picker: the state start's setup again.
			GameState.new_career_state_requested = false
			_pick_state = true
			_pick_start = "real"
			_pick_prospect = not GameState.forge_player().is_empty()
			_pick_club = not GameState.forge_club().is_empty()
	_pick_board = GameState.new_career_dial(DifficultyDials.BOARD)
	_pick_rivals = GameState.new_career_dial(DifficultyDials.RIVALS)
	_pick_tutorials = GameState.new_career_tutorials()
	_pick_controversies = GameState.new_career_controversies()
	_pick_supplements = GameState.new_career_supplements()
	_turf = Control.new()
	_turf.set_anchors_preset(Control.PRESET_FULL_RECT)
	_turf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_turf.draw.connect(func() -> void: Dusk.Ground.mow(_turf, _turf.size.x, 0.0, _turf.size.y))
	add_child(_turf)
	_frame = MarginContainer.new()
	_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_frame)
	_content = UiKit.vbox(UiKit.Space.PAD)
	_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var shell := UiKit.vbox(UiKit.Space.PAD)
	_frame.add_child(shell)
	_head = UiKit.vbox(UiKit.GAP)
	shell.add_child(_head)
	_page = UiKit.scroll(_content)
	shell.add_child(_page)
	_footer = UiKit.vbox(0)
	shell.add_child(_footer)
	get_viewport().size_changed.connect(func():
		if not UiKit.keyboard_resize(self):
			_render())
	_render()
	if WebStorage.should_ask(WebStorage.on_web(), bool(GameState.get_setting(WebStorage.ASKED_KEY, false))):
		WebStorage.ask()
		_wait_for_storage_answer()
	# Continue's Hub loads while the menu is up (bug bash M-9).
	Router.warm("hub")


## Poll the browser's answer for a few seconds (a prompt may be open). A final answer is
## remembered so the browser is asked once; a refusal shows its line this visit only.
func _wait_for_storage_answer() -> void:
	for i in range(40):
		await get_tree().create_timer(0.5).timeout
		if not is_inside_tree():
			return
		var got := WebStorage.answer()
		if WebStorage.is_final(got):
			_on_storage_answer(got)
			return


## Remembers the browser's answer; on a first refusal shows its line on the menu.
func _on_storage_answer(got: String) -> void:
	GameState.set_setting(WebStorage.ASKED_KEY, true)
	if not WebStorage.notice_due(got, bool(GameState.get_setting(WebStorage.SHOWN_KEY, false))):
		return
	GameState.set_setting(WebStorage.SHOWN_KEY, true)
	_storage_line = WebStorage.REFUSED_LINE
	if _mode == "home":
		_render()


## Shows the current step. The menu and New career's first page run edge to edge under their own
## ground; the setup keeps to its margins on the turf.
func _render() -> void:
	UiKit.clear(_footer)
	UiKit.clear(_head)
	_page.name = "MenuScroll"
	var bare := _mode != "setup"
	_turf.visible = not bare
	if bare:
		for side in ["left", "right", "top", "bottom"]:
			_frame.add_theme_constant_override("margin_" + side, 0)
	else:
		UiKit.apply_insets(_frame, UiKit.Space.COLUMN)
	_content.add_theme_constant_override("separation", 0 if bare else UiKit.Space.PAD)
	for part in [_head, _footer]:
		part.visible = _mode == "setup"
	if _mode == "year":
		_show_year_step()
	elif _mode == "setup":
		_show_setup()
	else:
		_show_home()


# ---------------------------------------------------------------------------
# Home
# ---------------------------------------------------------------------------
## The menu: the ground with the game's name on its board, the career card, the other ways in,
## and at the foot the offline promise and the version line. On a wide window the buttons stand
## beside the card.
func _show_home() -> void:
	_mode = "home"
	UiKit.clear(_content)
	_content.alignment = BoxContainer.ALIGNMENT_BEGIN
	var view := Vector2(UiKit.view_width(self), UiKit.view_height(self))
	var wide := ScreenLayout.roomy(view.x, view.y)
	var career := _career()
	# Before a career is loaded its club is only known from the save: the colours of the
	# page's main button and the posts' padding are borrowed for this build and given back.
	var lent := UiKit.club_override
	if UiKit.my_club() == "":
		UiKit.club_override = str(career["code"])
	var ground := Dusk.hang(192.0, UiKit.team_button(), "", TAGLINE)
	ground.hoarding.name = "Tagline"
	ground.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ground.size_flags_stretch_ratio = 5.0 if wide else 3.0
	_content.add_child(ground)
	var page := _page_margin(UiKit.Space.PAD, 0)
	_content.add_child(page)
	var col := UiKit.vbox(UiKit.Space.PAD)
	col.name = "MenuButtons"
	var big := wide and view.x >= 1100.0
	# A phone's column takes the page, less when a short window brings up the scroll bar.
	var across := (836.0 if big else 736.0) if wide else minf(view.x - 2.0 * UiKit.Space.COLUMN - UiKit.SCROLL_RAIL, 520.0)
	col.custom_minimum_size.x = across
	if wide or across == 520.0:
		col.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	page.add_child(col)
	if not GameDB.loaded:
		var err := UiKit.lbl("Player data failed to load. Reinstall the game to play.", UiKit.BODY, UiKit.BAD)
		err.name = "DataError"
		err.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(err)
	var has: bool = career["live"] or career["saved"]
	var ways := _ways_in(has)
	if wide:
		var row := UiKit.hbox(UiKit.Space.COLUMN)
		col.add_child(row)
		var side := 300.0 if big else 260.0
		var card := _career_card(career, across - side - UiKit.Space.COLUMN, 170.0 if big else 150.0)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(card)
		var stack := UiKit.vbox(UiKit.Space.PAD if big else UiKit.GAP)
		stack.custom_minimum_size.x = side
		row.add_child(stack)
		for b in ways:
			(b as Control).custom_minimum_size.y = 54.0 if big else 46.0
			(b as Control).size_flags_vertical = Control.SIZE_EXPAND_FILL
			stack.add_child(b)
	else:
		col.add_child(_career_card(career, across, 112.0))
		# Two across, an odd one first on a row of its own.
		while not ways.is_empty():
			var row := UiKit.hbox(UiKit.GAP)
			for i in (1 if ways.size() % 2 == 1 else 2):
				var b: Button = ways.pop_front()
				b.custom_minimum_size.y = 54.0
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row.add_child(b)
			col.add_child(row)
	UiKit.club_override = lent
	var air := Control.new()
	air.custom_minimum_size.y = UiKit.Space.TIGHT
	air.size_flags_vertical = Control.SIZE_EXPAND_FILL
	air.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(air)
	var under := _page_margin(0, UiKit.Space.PAD)
	under.add_child(_menu_foot(wide, career["saved"]))
	_content.add_child(under)


## A row of the menu's page, kept off the window's sides (and a phone's own insets).
func _page_margin(top: int, bottom: int) -> MarginContainer:
	var m := MarginContainer.new()
	var safe := ScreenLayout.safe_insets()
	m.add_theme_constant_override("margin_left", UiKit.Space.COLUMN + ceili(safe.x))
	m.add_theme_constant_override("margin_right", UiKit.Space.COLUMN + ceili(safe.z))
	m.add_theme_constant_override("margin_top", top)
	m.add_theme_constant_override("margin_bottom", bottom + (ceili(safe.w) if bottom > 0 else 0))
	return m


## The career the menu opens: `live` (in memory, back from the hub or the draft) or `saved` (on
## disk), its club's code, its summary, whether it opens at the draft, and why a file on disk
## cannot be continued ("" when nothing is wrong).
func _career() -> Dictionary:
	var saved := not GameState.has_career() and GameState.has_saved_career()
	var at_draft := GameState.draft != null and not GameState.draft.user_club.is_empty() \
			and (GameState.season == null or GameState.club_yet_to_play() or GameState.first_offseason == 1)
	var live := at_draft or GameState.season != null
	var meta: Dictionary = GameState._save_meta() if live else (GameState.saved_career_meta() if saved else {})
	return {"live": live, "saved": saved and not live, "at_draft": at_draft, "meta": meta,
			"code": str(meta.get("club", "")),
			"why": "" if GameState.has_career() or saved else GameState.saved_career_problem()}


## The menu's other buttons, in order. With no career to go on with, New career is the card's own.
func _ways_in(has_career: bool) -> Array:
	var out := []
	if has_career:
		out.append(_new_career_button(false))
	for way in [["Club Forge", "ClubForge", func(): Router.go("forge")], ["How to play", "MenuHelp", _show_help],
			["Settings", "MenuSettings", _show_settings]]:
		var b := UiKit.btn(str(way[0]), UiKit.NAME)
		b.name = str(way[1])
		b.pressed.connect(way[2])
		out.append(b)
	return out


## New career. No career can start on missing or incomplete player data.
func _new_career_button(primary: bool) -> Button:
	var b := UiKit.btn("New career", UiKit.H2 if primary else UiKit.NAME, primary)
	b.name = "NewCareer"
	b.disabled = not GameDB.loaded
	b.pressed.connect(_on_new_career)
	return b


## The one big card, `w` wide: the career Continue opens, its guernsey on the club's colour (`block`
## wide), or the way to start one.
func _career_card(career: Dictionary, w: float, block: float) -> PanelContainer:
	var has: bool = career["live"] or career["saved"]
	var why := str(career["why"])
	var look := _club_look(career) if has else {"short": "Start a career", "field": Color("35558f"), "edge": UiKit.team_button(), "crest": null}
	var card := PanelContainer.new()
	card.name = "CareerCard"
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	card.clip_contents = true
	card.add_theme_stylebox_override("panel", UiKit.card_box(UiKit.BAD if why != "" else look["edge"], 0))
	var v := UiKit.vbox(UiKit.Space.PAD)
	# A save that cannot be opened has no club to paint: its words take the whole card.
	var text_w := w - 2.0 * UiKit.Space.COLUMN
	var row := UiKit.hbox(0)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if why == "":
		var field := ClubBlock.new()
		field.ink = look["field"]
		field.across = block
		card.add_child(field)
		var from := block + ClubBlock.SLANT + UiKit.Space.CLOSE
		text_w = w - 4.0 - from - UiKit.Space.PAD
		var pic: Control = look["crest"] if look["crest"] != null else UiArt.view("match_ball", roundf((block - 24.0) * 283.0 / 450.0))
		row.add_child(_picture_cell(pic, from, block))
	var words := UiKit.vbox(UiKit.Space.SLIM)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(words)
	if why != "":
		words.add_child(UiKit.sheet_title("Your saved career"))
		row.size_flags_vertical = Control.SIZE_FILL
	else:
		var title := UiKit.figure(str(look["short"]), UiKit.RATING, UiKit.TEXT)
		title.name = "CareerClub"
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.add_child(title)
	if has:
		_career_words(words, career, text_w)
	elif why == "":
		words.add_child(UiKit.lbl("Pick a season, then a club.", UiKit.BODY))
	v.add_child(_padded(row, UiKit.Space.COLUMN if why != "" else 0, UiKit.Space.PAD, 0, UiKit.Space.PAD))
	_load_error = UiKit.lbl(why, UiKit.NAME, UiKit.TEXT, true)
	_load_error.name = "SaveProblem"
	_load_error.visible = why != ""
	var said := _padded(_load_error, UiKit.Space.COLUMN, 0, 0, UiKit.Space.PAD)
	said.visible = why != ""
	if why != "":
		said.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_load_error.visibility_changed.connect(func() -> void: said.visible = _load_error.visible)
	v.add_child(said)
	var go := UiKit.btn("Continue", UiKit.H2, true) if has else _new_career_button(true)
	if has:
		go.name = "ResumeCareer" if career["live"] else "ContinueCareer"
		if career["live"]:
			var to := "draft" if career["at_draft"] else ("state_hub" if StateJob.on(GameState) or StateJob.over(GameState) else "hub")
			go.pressed.connect(func(): Router.go(to))
		else:
			go.pressed.connect(_on_continue)
	go.custom_minimum_size.y = 52
	v.add_child(_padded(go, UiKit.Space.ROOM, 0, UiKit.Space.PAD, UiKit.Space.PAD))
	card.add_child(v)
	return card


## `c` with room round it: left, top, bottom and right.
func _padded(c: Control, left: int, top: int, bottom: int, right: int) -> MarginContainer:
	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.size_flags_vertical = c.size_flags_vertical
	for side in [["left", left], ["top", top], ["bottom", bottom], ["right", right]]:
		m.add_theme_constant_override("margin_" + str(side[0]), int(side[1]))
	m.add_child(c)
	return m


## The card's picture, centred on the club's colour (`block` wide) in a cell `w` wide.
func _picture_cell(pic: Control, w: float, block: float) -> Control:
	var cell := Control.new()
	cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell.custom_minimum_size = Vector2(w, pic.custom_minimum_size.y if pic != null else 0.0)
	if pic != null:
		cell.add_child(pic)
		var place := func() -> void:
			pic.size = pic.custom_minimum_size
			pic.position = Vector2(roundf((block + 2.0 - pic.size.x) / 2.0), roundf((cell.size.y - pic.size.y) / 2.0))
		cell.resized.connect(place)
	return cell


## The paint behind a club's guernsey: the strongest of its colours, the first given a start,
## lifted when it is too dark to show on the card (Carlton's navy).
func _field_colour(cols: Array) -> Color:
	var best: Color = cols[0]
	for c in cols:
		if (c as Color).s * (c as Color).v > best.s * best.v * 1.1:
			best = c
	return Color.from_hsv(best.h, best.s, maxf(best.v, 0.5))


## How the career's club shows: its nickname, the paint behind its guernsey (`field`), the card's
## edge and the guernsey itself, `px` tall. A
## created club joins the league only when its career loads, so until then its colours come from
## the Forge, when the club kept there is the same one.
func _club_look(career: Dictionary, px := 140.0) -> Dictionary:
	var code := str(career["code"])
	if not GameDB.club(code).is_empty():
		return {"short": GameDB.club_short(code), "field": _field_colour(GameDB.club_marker_colours(code)),
				"edge": UiKit.club_ink(code, UiKit.PANEL_ALT), "crest": UiKit.club_marker(code, px)}
	var made := GameState.forge_club()
	var full := str((career["meta"] as Dictionary).get("club_name", code))
	if code == "" or str(made.get("code", "")) != code:
		return {"short": full if full != "" else "Your career", "field": UiKit.KEY, "edge": UiKit.MUTED, "crest": null}
	var cols := []
	for key in ["primary", "secondary", "accent"]:
		cols.append(Color.from_string(str(made.get(key, "")), Color.WHITE))
	return {"short": str(made.get("short", full)), "field": _field_colour(cols), "edge": UiKit.readable_ink(cols[0], UiKit.PANEL_ALT),
			"crest": UiKit.colour_marker(cols, px - 2.0, str(made.get("design", "plain")), code)}


## The career in words, under its club's name: the season and round; then, for the career in memory,
## the ladder place, the record, the last five results and the last match; for one on disk, when it
## was saved. `w` is the room they have.
func _career_words(words: VBoxContainer, career: Dictionary, w: float) -> void:
	var meta: Dictionary = career["meta"]
	if str(meta.get("club", "")) != "":
		var info := UiKit.lbl(_meta_line(meta), UiKit.BODY, UiKit.TEXT, true)
		info.name = "CareerMeta"
		# Too long for one line, it breaks after the club's name and never inside it.
		if UiKit.BOLD.get_string_size(info.text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(UiKit.BODY)).x > w:
			info.text = info.text.replace(str(meta.get("club_name", "")) + "  ·  ", str(meta.get("club_name", "")) + "\n")
		words.add_child(info)
	if _restore_note != "":
		var note := UiKit.lbl(_restore_note, UiKit.BODY, UiKit.GOOD, true)
		note.name = "RestoreNote"
		words.add_child(note)
	if career["saved"]:
		var when := OptionsSheet.saved_words(str(meta.get("saved_at", "")))
		if when != "":
			words.add_child(UiKit.lbl(when, UiKit.BODY, UiKit.TEXT))
		return
	if GameState.season == null or not GameState.season.lists.has(GameState.my_club):
		return
	var lr := GameState.my_ladder_row()
	var form := str(GameState.club_form_info(GameState.my_club)["last"])
	if form == "":
		return
	words.add_child(UiKit.spacer(UiKit.Space.THIN))
	var place := UiKit.hbox(UiKit.Space.ROOM)
	var spot := UiKit.plate(GameState.ordinal(GameState.my_position()), "Ladder")
	spot.name = "CareerPlace"
	place.add_child(spot)
	var beside := UiKit.vbox(UiKit.Space.THIN)
	beside.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	beside.alignment = BoxContainer.ALIGNMENT_CENTER
	beside.add_child(UiKit.lbl(_record_words(lr), UiKit.BODY))
	place.add_child(beside)
	words.add_child(place)
	var pills := UiParts.form_pills(form)
	var pills_w := form.length() * float(UiKit.px(24)) + (form.length() - 1) * UiKit.Space.THIN
	(beside if pills_w <= w - UiKit.px(UiKit.PLATE_W) - UiKit.Space.CLOSE - UiKit.Space.ROOM else words).add_child(pills)
	var last := _last_words()
	if last != "":
		words.add_child(UiKit.lbl(last, UiKit.BODY))


## A season's record in words: "6 wins, 2 losses", with draws only when there are some.
func _record_words(row: Dictionary) -> String:
	var said := PackedStringArray()
	for k in [["w", "win", "wins"], ["l", "loss", "losses"], ["d", "draw", "draws"]]:
		var n := int(row.get(k[0], 0))
		if n > 0 or k[0] != "d":
			said.append("%d %s" % [n, k[1] if n == 1 else k[2]])
	return ", ".join(said)


## Your last match in a few words: "Beat Hawthorn by 12"; "" when there is none to tell.
func _last_words() -> String:
	var res: Dictionary = GameState.last_match
	if res.is_empty() or not res.has("score") or not GameState.is_my_match(res):
		return ""
	var s: Array = res["score"]
	var me := 0 if str(res["home"]) == GameState.my_club else 1
	var opp := GameDB.club_name(str(res["away"] if me == 0 else res["home"]))
	var by := int(s[me]) - int(s[1 - me])
	if by == 0:
		return "Drew with %s" % opp
	return "%s %s by %d" % ["Beat" if by > 0 else "Lost to", opp, absi(by)]


## The foot of the menu: Restore last good save and Exit game when they apply, the offline promise
## and the version line. In a line on a wide window, stacked on a phone.
func _menu_foot(wide: bool, saved: bool) -> Control:
	var foot: BoxContainer = UiKit.hbox(UiKit.Space.COLUMN) if wide else UiKit.vbox(UiKit.Space.TIGHT)
	# Well apart, for one of them closes the game; two lines where the largest text needs them.
	var quiet: Container = UiKit.hbox(UiKit.Space.GUTTER) if wide else HFlowContainer.new()
	if quiet is HFlowContainer:
		(quiet as HFlowContainer).alignment = FlowContainer.ALIGNMENT_CENTER
		quiet.add_theme_constant_override("h_separation", UiKit.Space.GUTTER)
		quiet.add_theme_constant_override("v_separation", UiKit.GAP)
	# The save from before the one Continue opens (row T7.R84). Only asked of a
	# career on disk: one in memory goes back through Settings, Earlier saves.
	if saved and CareerSave.has_backup(GameState.save_path):
		var back := UiKit.text_action(RESTORE_LAST_GOOD, UiKit.BODY)
		back.name = "RestoreLastGood"
		back.pressed.connect(_confirm_restore)
		quiet.add_child(back)
	# Last in the row, desktop only (director, 2026-10-12): Android Back already leaves
	# the app from this menu, iOS and the web have no quit of their own. The gate is the
	# platform (ScreenLayout.is_desktop), never the window width.
	if ScreenLayout.is_desktop():
		var exit := UiKit.text_action("Exit game", UiKit.BODY)
		exit.name = "ExitGame"
		exit.custom_minimum_size = Vector2(120, 48)
		exit.pressed.connect(func(): Router.quit_game())
		quiet.add_child(exit)
	var said := UiKit.vbox(UiKit.Space.SLIM)
	var promise := UiKit.lbl(promise_text(WebStorage.on_web()), UiKit.SECONDARY, UiKit.MUTED)
	promise.name = "OfflinePromise"
	said.add_child(promise)
	if _storage_line != "":
		var storage := UiKit.lbl(_storage_line, UiKit.SECONDARY, UiKit.TEXT)
		storage.name = "StorageNotice"
		said.add_child(storage)
	# The quiet version line.
	var build := UiKit.lbl("Build " + BuildInfo.label(), UiKit.FINE, UiKit.MUTED)
	build.name = "BuildLabel"
	for l in said.get_children() + [build]:
		(l as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if wide else HORIZONTAL_ALIGNMENT_CENTER
	if wide:
		build.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		for side in [said, build]:
			(side as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			(side as Control).size_flags_vertical = Control.SIZE_SHRINK_END
		foot.add_child(said)
		foot.add_child(quiet)
		foot.add_child(build)
		return foot
	if quiet.get_child_count() > 0:
		foot.add_child(quiet)
	else:
		quiet.queue_free()
	foot.add_child(said)
	foot.add_child(build)
	return foot


## The left of the career card in your club's colour, as the hub's match poster paints it: darker to
## the foot, mown bands across, a soft light at the top, cut on the diagonal.
class ClubBlock extends Control:
	## How far the cut leans either side of `across`.
	const SLANT := 22.0

	## The club's colour.
	var ink := Color.BLACK
	## Where the cut crosses the middle of the card.
	var across := 112.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)

	func _draw() -> void:
		var h := size.y
		var shape := PackedVector2Array([Vector2.ZERO, Vector2(across + SLANT, 0.0), Vector2(across - SLANT, h), Vector2(0.0, h)])
		var top := ink.darkened(0.06)
		var foot := ink.darkened(0.46)
		draw_polygon(shape, PackedColorArray([top, top, foot, foot]))
		var x := -34.0 * (int(h / 34.0) / 2 * 2 + 2)
		while x < across + SLANT + h * 0.6:
			var band := PackedVector2Array([Vector2(x, 0.0), Vector2(x + 34.0, 0.0), Vector2(x + 34.0 - h * 0.6, h), Vector2(x - h * 0.6, h)])
			for bit in Geometry2D.intersect_polygons(shape, band):
				draw_colored_polygon(bit, Color(0, 0, 0, 0.09))
			x += 68.0
		var glow := Rect2(across / 2.0 - h * 0.75, -h * 0.7, h * 1.5, h * 1.5)
		var at := PackedVector2Array()
		for p in shape:
			at.append((p - glow.position) / glow.size)
		draw_polygon(shape, PackedColorArray([Color.WHITE]), at, ClubDuel._glow_tex())
		draw_line(Vector2(across + SLANT, 0.0), Vector2(across - SLANT, h), Color(1, 1, 1, 0.5), 1.5, true)


## A saved career's club, year and stage, in one line.
func _meta_line(meta: Dictionary) -> String:
	var club := str(meta.get("club", ""))
	var bits: PackedStringArray = []
	if club != "":
		# A created club is only registered once its career loads.
		bits.append(str(meta.get("club_name", "")) if str(meta.get("club_name", "")) != "" else GameDB.club_name(club))
	bits.append(str(meta.get("year", "")))
	if str(meta.get("stage", "")) != "":
		bits.append(str(meta["stage"]))
	return "  ·  ".join(bits)


## Loads the saved career behind the loading cover and opens its screen, or shows why it failed.
func _on_continue() -> void:
	# Loading a career takes seconds on a phone: the cover and its line go up
	# first, and the screen change joins the same cover. Nothing here awaits
	# the cover: this screen is freed by the change, and a function resumed
	# after that errors ("class instance is gone").
	ScreenTransition.run("Loading your career...", func():
		if GameState.load_career():
			# The off-season before the opening draft (row 199) is reached from the draft.
			Router.go(GameState.resume_screen())
		else:
			_show_load_error())


## Shows why the saved career cannot be loaded.
func _show_load_error() -> void:
	var why := GameState.saved_career_problem()
	_load_error.text = why if why != "" else GameState.SAVE_UNREADABLE
	_load_error.visible = true


## Resets the setup's choices and opens the year step, or the setup when there is one start.
func _on_new_career() -> void:
	_pick_board = GameState.new_career_dial(DifficultyDials.BOARD)
	_pick_rivals = GameState.new_career_dial(DifficultyDials.RIVALS)
	_pick_tutorials = GameState.new_career_tutorials()
	_pick_controversies = GameState.new_career_controversies()
	_pick_supplements = GameState.new_career_supplements()
	_pick_canberra = false
	_sim_ahead_ok = false
	_pick_challenge = "none"
	_pick_goal = ""
	_pick_prospect = not GameState.forge_player().is_empty()
	_pick_club = not GameState.forge_club().is_empty()
	_pick_dataset = Datasets.DEFAULT
	_pick_future = 0
	_pick_state = false
	_step = STEPS[0][0]
	_mode = "year" if _has_year_step() else "setup"
	_render()


# ---------------------------------------------------------------------------
# New career: the year step (Legacy mode, TODO row 142 L2; director 2026-11-13,
# "Year step in setup")
# ---------------------------------------------------------------------------
## Each start's words: the heading and the one line under it. The figure is the
## first season the coach plays. What every past season has in common is said once,
## over the group (PAST_LINE).
const YEAR_WORDS := {
	"2020": ["The hub season", "18 clubs, a 17-round season of shortened games."],
	"2026": ["Today's league", "18 clubs. The real lists after the 2026 season, or a league redraft."],
	"2000": ["From the turn of the century", "16 clubs. Coach on through the years to today."],
	"1990": ["From the first AFL season", "14 clubs. Coach on through the years to today."],
	"2010": ["Before the Suns and Giants", "16 clubs. Gold Coast join in 2011 and GWS in 2012."],
}
## What every past season shares.
const PAST_LINE := "Every club is on its real list. You take over from your club's senior coach and coach on through the years."


## The starts on today's real lists that wait for a new club (TODO row 142;
## director 2026-11-11: "2028 (tassie), 2030 (canberra)"): the year step's id,
## the club whose entry year is the first season, and the words on its card.
## 2028 is the Tasmania start (row 129: 2027 plays without you and Tasmania are
## yours); 2030 is Canberra's entry (2027 to 2029 play without you, then any
## of the 20 clubs).
const FUTURE_STARTS := {"2028": "TAS", "2030": "CANB"}
## The state league start's card (TODO row 128): its id, heading and line.
const STATE_START := "state"
const STATE_WORDS := ["A state league club", "Coach a VFL, SANFL or WAFL club and earn an AFL job."]
## Each new club's start: its heading and line.
const FUTURE_WORDS := {
	"2028": ["Tasmania join", "19 clubs. 2027 plays out without you, then you build Tasmania's first list."],
	"2030": ["Canberra join", "20 clubs. 2027 to 2029 play out without you, then any club can be yours, Canberra included."],
}

## Every start the year step offers, in order: today's league first, the
## starts that wait for a new club, then back through the years.
func _year_ids() -> Array:
	var ids := Datasets.ready_ids()
	ids.reverse()
	var at := ids.find(Datasets.DEFAULT)
	if at >= 0:
		var later := FUTURE_STARTS.keys()
		later.sort()
		for i in range(later.size()):
			ids.insert(at + 1 + i, later[i])
		# The state league start sits beside today's league: the same 2027.
		ids.insert(at + 1, STATE_START)
	return ids


## The step shows when this build has more than one start.
func _has_year_step() -> bool:
	return _year_ids().size() > 1


## A start in a past season (not today's league).
func _past_start() -> bool:
	return _pick_dataset != Datasets.DEFAULT


## Today's league as it starts in 2027: not a past season, and not a start
## that waits for Tasmania or Canberra.
func _today_start() -> bool:
	return not _past_start() and _pick_future == 0 and not _pick_state


## The new club a start waits for: "TAS" on the Tasmania start, "CANB" on the
## Canberra start, "" on every other start. Canberra's Yes/No does not change
## which start this is (director, 2026-12-02: Canberra is optional on every start).
func _future_club() -> String:
	for id in FUTURE_STARTS:
		if _pick_future > 0 and _start_year_of(str(id)) == _pick_future:
			return str(FUTURE_STARTS[id])
	return ""


## The first season the coach plays for a year step id.
func _start_year_of(id: String) -> int:
	if FUTURE_STARTS.has(id):
		return GameDB.data_enter_year(str(FUTURE_STARTS[id]))
	if id == STATE_START:
		return _today_first()
	return int(Datasets.get_set(id).get("start_year", 0))


## The first season of the start picked.
func _first_season() -> int:
	return _pick_future if _pick_future > 0 else int(Datasets.get_set(_pick_dataset).get("start_year", 2027))


## How tall a start's card stands, the lowest it goes, and what the headings and the gaps take of a wide
## window's column of four.
const YEAR_CARD := 88.0
const YEAR_CARD_LOW := 60.0
const YEAR_HEADS := 96.0

## The year step: the menu's ground with the question on its fence, then today's starts, the new
## clubs' and the way back through the years. One column on a phone, two side by side on a wide
## window, where the cards are as low as it takes to see all of them at once.
func _show_year_step() -> void:
	_mode = "year"
	UiKit.clear(_content)
	_content.alignment = BoxContainer.ALIGNMENT_BEGIN
	_page.name = "StartsScroll"
	var view := Vector2(UiKit.view_width(self), UiKit.view_height(self))
	var wide := ScreenLayout.wide_view(view.x, view.y, 700.0)
	var band := 130.0 if wide and view.y < 640.0 else 150.0
	var tall := YEAR_CARD
	if wide:
		var room := view.y - band - UiKit.Space.PAD - UiKit.Space.COLUMN
		tall = clampf((room / UiKit.text_scale - YEAR_HEADS) / 4.0, YEAR_CARD_LOW, YEAR_CARD)
	var ground := Dusk.hang(band, UiKit.team_button(), "New career", "Which season do you start in?", func():
		_close_setup()
		return true, "Which season?")
	# A phone keeps it in view over the list; a shorter window scrolls it with the page.
	var pinned := not wide and view.y >= 700.0
	if pinned:
		_head.add_child(ground)
		_head.show()
	else:
		ground.size_flags_vertical = Control.SIZE_EXPAND_FILL
		ground.size_flags_stretch_ratio = 5.0
		_content.add_child(ground)
	var starts: BoxContainer = UiKit.hbox(UiKit.Space.GUTTER) if wide else UiKit.vbox(UiKit.SECTION)
	starts.name = "Starts"
	var now := UiKit.vbox(UiKit.GAP)
	var back := UiKit.vbox(UiKit.GAP) if wide else now
	for col in ([now, back] if wide else [now]):
		(col as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		starts.add_child(col)
	var ids := _year_ids()
	var past := ids.filter(func(id): return id != Datasets.DEFAULT and id != STATE_START and not FUTURE_STARTS.has(id))
	for group in [[now, "Today", "", [Datasets.DEFAULT, STATE_START]],
			[now, "When a new club joins", "", FUTURE_STARTS.keys()], [back, "Back in time", PAST_LINE, past]]:
		var on: Array = (group[3] as Array).filter(func(id): return ids.has(id))
		if on.is_empty():
			continue
		var col: VBoxContainer = group[0]
		col.add_child(UiKit.section(str(group[1])))
		if str(group[2]) != "":
			col.add_child(UiKit.lbl(str(group[2]), UiKit.SECONDARY, UiKit.TEXT))
		for id in on:
			col.add_child(_year_button(str(id), tall))
	var page := _page_margin(0 if pinned else UiKit.Space.PAD, UiKit.Space.COLUMN)
	page.add_child(UiKit.reading_column(starts, 1040.0) if wide else starts)
	_content.add_child(page)
	_content.add_child(_air(1.0))


## Clear space that takes `share` of what the page has left.
func _air(share: float) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.size_flags_stretch_ratio = share
	return c


## One start, the whole row one tap and at least `tall`: its first season hung in number plates, what it
## is, and one line on what you take on.
func _year_button(id: String, tall: float) -> Button:
	var year := _start_year_of(id)
	var words: Array = YEAR_WORDS.get(id, ["The %d season" % year, ""])
	if FUTURE_STARTS.has(id):
		words = FUTURE_WORDS[id]
	elif id == STATE_START:
		words = STATE_WORDS
	var b := UiParts.RowButton.new()
	b.name = "StartYear_" + id
	b.tooltip_text = "Start in %d" % year
	b.dress()
	b.least = tall
	b.row.add_theme_constant_override("separation", UiKit.Space.PAD)
	b.row.add_child(Parts.Tins.new(str(year), 40))
	var text := UiKit.vbox(UiKit.Space.SLIM)
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_child(UiKit.lbl(str(words[0]), UiKit.NAME, UiKit.TEXT, true))
	if str(words[1]) != "":
		text.add_child(UiKit.lbl(str(words[1]), UiKit.SECONDARY, UiKit.TEXT))
	for l in text.get_children():
		(l as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.row.add_child(text)
	b.row.add_child(UiKit.chevron())
	UiKit.feel(b, "soft")
	b.pressed.connect(_on_pick_year.bind(id))
	return b


## Takes a start and opens the setup, setting the lists, challenge and Canberra to suit it.
func _on_pick_year(id: String) -> void:
	_sim_ahead_ok = false
	_pick_state = id == STATE_START
	if _pick_state:
		# Today's real lists, every AFL club run by its own staff; you take a
		# state club on the picker. No challenge: a challenge is about your AFL list.
		if _pick_future > 0:
			_pick_canberra = false
		_pick_dataset = Datasets.DEFAULT
		_pick_future = 0
		_pick_start = "real"
		_pick_challenge = "none"
		_pick_goal = ""
		_mode = "setup"
		_render()
		return
	if FUTURE_STARTS.has(id):
		# Today's real lists, played on until the new club joins: Tasmania in
		# 2028 (director 2026-11-09, "Yes, start 2028"), Canberra in 2030. The
		# Tasmania start asks Canberra like every start, No until you say Yes
		# (director 2026-12-02: "i want canberra to be optional for EVERY era").
		# A challenge belongs to the 2027 start; your Club Forge prospect comes
		# on every start (director 2026-11-15: "EVERY mode needs to be able to
		# host our forge creations").
		_pick_dataset = Datasets.DEFAULT
		_pick_future = _start_year_of(id)
		_pick_start = "real"
		_pick_challenge = "none"
		_pick_goal = ""
		_pick_canberra = str(FUTURE_STARTS[id]) == "CANB"
		_mode = "setup"
		_render()
		return
	if _pick_future > 0:
		# Back from a new club's start: today's league asks Canberra afresh.
		_pick_canberra = false
	_pick_future = 0
	_pick_dataset = id
	if _past_start():
		# A past season starts on its real lists, or a League redraft of its
		# clubs (director 2026-11-13); a challenge belongs to today's league.
		# Canberra is asked here too, No until you say Yes, and join in 2030
		# (director 2026-12-02, "A: always 2030"). Your Club Forge club and
		# prospect come on every start (director 2026-11-15).
		_pick_start = "real"
		_pick_challenge = "none"
		_pick_goal = ""
		_pick_canberra = false
	_mode = "setup"
	_render()


## Back from the setup: to the year step when there is one, else the menu.
func _back_from_setup() -> void:
	if _has_year_step():
		_mode = "year"
		_render()
	else:
		_close_setup()


# ---------------------------------------------------------------------------
# New career setup
# ---------------------------------------------------------------------------
## The setup's steps in order: the id and its tab. A phone shows one at a time, a wide
## window all of them side by side where they fit.
const STEPS := [["league", "League"], ["forge", "Forge"], ["challenge", "Challenge"], ["difficulty", "Difficulty"],
		["extras", "Extras"]]
## The narrowest window that shows every step at once, at the standard text size: larger words ask for as
## much more, and the steps take turns there rather than scroll side by side.
const ALL_STEPS_W := 1180.0
## The widest a step's column gets on such a window.
const STEP_W := 340.0
## What the steps side by side can be set in, the largest first: their words, and the air between their
## questions (_fit_steps).
const STEP_CASTS := [[UiKit.BODY, UiKit.SECTION], [UiKit.BODY, UiKit.Space.PAD], [UiKit.SECONDARY, UiKit.Space.PAD]]
## The ways the steps can share a wide window: side by side on one page, side by side on two, a page to each.
## The setup takes the first in which nothing has to scroll (_show_setup).
enum {ONE_PAGE, TWO_PAGES, TURNS}

## The setup: what the league starts as, the challenge, both dials and the switches, each a
## question whose answers say what they change, and the button that goes on to choose your club.
func _show_setup(way := ONE_PAGE) -> void:
	_mode = "setup"
	for part in [_head, _content, _footer]:
		UiKit.clear(part)
	_content.alignment = BoxContainer.ALIGNMENT_BEGIN
	_page.name = "SetupScroll"
	var view := Vector2(UiKit.view_width(self), UiKit.view_height(self))
	_abreast = way != TURNS and view.x >= ALL_STEPS_W * UiKit.text_scale
	_all_steps = _abreast and way == ONE_PAGE
	_two_up = not _abreast and ScreenLayout.roomy(view.x, view.y)
	# On a wide window they have the most of its height.
	(_head.get_parent() as Control).add_theme_constant_override("separation",
			UiKit.GAP if _abreast or _two_up else UiKit.Space.PAD)
	var bar := UiKit.top_bar("New career", true, null, func():
		_back_from_setup()
		return true)
	var title := bar.find_children("*", "Label", true, false)[0] as Label
	title.name = "SetupTitle"
	if _has_year_step():
		_hang_year(bar, title, _first_season())
	_head.add_child(bar)
	# A plain box, not a column: each step opens its own page, so its first heading has no rule over it.
	var form := BoxContainer.new()
	form.vertical = not _abreast
	form.add_theme_constant_override("separation", UiKit.Space.GUTTER if _abreast else 0)
	form.name = "NewCareerSetup"
	_steps = {}
	for step in STEPS:
		var id := str(step[0])
		var col := UiKit.vbox(UiKit.SECTION)
		col.name = "Step_" + id
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		# Equal columns, whatever their words; on two pages the longest step of each has two.
		col.custom_minimum_size.x = 1.0
		if _abreast and not _all_steps and id in ["extras", "challenge" if _today_start() else "difficulty"]:
			col.size_flags_stretch_ratio = 2.0
		_steps[id] = col
		form.add_child(col)
	_say_fs = UiKit.BODY
	_say_air = UiKit.SECTION
	_fill_steps()
	var pages := _step_pages()
	var across: float = pages[0].size() if _all_steps else 4
	_content.add_child(UiKit.reading_column(form, across * (STEP_W + UiKit.Space.GUTTER) if _abreast else ALL_STEPS_W))
	_tabs = {}
	if pages.size() > 1:
		var row := UiKit.hbox(0)
		var long := 0.0
		for page in pages:
			var t := UiKit.tab(_step_words(page[0]), false)
			t.name = "StepTab_" + str(page[0])
			t.pressed.connect(_show_step.bind(str(page[0])))
			row.add_child(t)
			_tabs[page[0]] = t
			long += _words_w(t.text, UiKit.BODY)
		_tab_side = clampf(floorf((UiKit.view_width(self) - 2.0 * UiKit.Space.COLUMN - long) / (2.0 * _tabs.size() - 2.0)),
				UiKit.Space.TIGHT, UiKit.Space.ROOM)
		_head.add_child(UiKit.strip(row))
	_setup_foot()
	_refresh_start()
	var open := _step if _step_ids().has(_step) else "league"
	var fits := not (_abreast or _two_up) or _fit_steps()
	_show_step(open)
	if not fits and _abreast:
		_show_setup(TWO_PAGES if _all_steps else TURNS)


## Puts each step's questions in its column.
func _fill_steps() -> void:
	for col in _steps.values():
		UiKit.clear(col)
		(col as Control).add_theme_constant_override("separation", _say_air)
	_forged_row = _club_question()
	_prospect_row = _prospect_question()
	_league_step(_steps["league"])
	_forge_step(_steps["forge"])
	_challenge_step(_steps["challenge"])
	_difficulty_step(_steps["difficulty"])
	_extras_step(_steps["extras"])


## On a wide window the steps are set in the first of STEP_CASTS in which none of them has to scroll, whatever
## is picked; in turns their words keep their size. False where even the last is too tall.
func _fit_steps() -> bool:
	# A bar would take its lane from the words.
	_page.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	var fits := false
	for cast in STEP_CASTS.filter(func(c): return _abreast or c[0] == UiKit.BODY):
		if cast != [_say_fs, _say_air]:
			_say_fs = cast[0]
			_say_air = cast[1]
			_fill_steps()
		fits = true
		for page in _step_pages():
			_show_step(page[0])
			fits = fits and _steps_tall() <= _page.size.y
		if fits:
			break
	_page.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	return fits


## How tall the open page's steps stand side by side at their fullest: the goals open, and every short answer at
## its longest on whichever way today's league starts.
func _steps_tall() -> float:
	var goals := _goal_row.visible
	_goal_row.visible = _today_start()
	Lay.out(_frame)
	var was := [_pick_start, _pick_challenge]
	var starts := [["redraft", "none"], ["real", "none"], ["real", "rebuild"]] if _today_start() else [was]
	var on := func(start: Array) -> void:
		_pick_start = start[0]
		_pick_challenge = start[1]
	var asked := _content.find_children("*", "VBoxContainer", true, false).filter(func(q):
		return q.has_meta("keys") and q.is_visible_in_tree())
	var picked := asked.map(func(q): return q.get_meta("picked"))
	for q in asked:
		var pick: Callable = q.get_meta("select")
		var fullest := [0.0]
		for start in starts:
			on.call(start)
			for k in q.get_meta("keys"):
				pick.call(k)
				var tall := Lay.needs(q, q.size.x)
				if tall > fullest[0]:
					fullest = [tall, start, k]
		on.call(fullest[1])
		pick.call(fullest[2])
	on.call(was)
	Lay.out(_frame)
	var most := _content.get_combined_minimum_size().y
	for i in asked.size():
		(asked[i].get_meta("select") as Callable).call(picked[i])
	_goal_row.visible = goals
	return most


## Hangs a start's first season in number plates after a page's title, and keeps them with its
## words: at the left on a phone, the two together in the middle of a wide window's `bar`.
func _hang_year(bar: Control, title: Label, year: int) -> void:
	var plates := Parts.Tins.new(str(year), 26)
	plates.name = "SetupYear"
	plates.tooltip_text = "Starting in %d" % year
	plates.mouse_filter = Control.MOUSE_FILTER_PASS
	var gap := float(UiKit.Space.PAD)
	var room := StyleBoxEmpty.new()
	room.content_margin_right = gap + plates.custom_minimum_size.x
	title.add_theme_stylebox_override("normal", room)
	title.add_child(plates)
	var place := func() -> void:
		var wide := bar.size.x >= UiKit.TITLE_CENTRED
		var words := title.get_theme_font("font").get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
				title.get_theme_font_size("font_size")).x
		var from := (title.size.x - words) / 2.0 if wide else 0.0
		plates.position = Vector2(roundf(from + words + gap), roundf((title.size.y - plates.size.y) / 2.0))
	bar.resized.connect(place)
	title.resized.connect(place)


## The setup's steps on the start picked: a challenge belongs to today's league, and the Forge's step to
## what you made there. Where every step shows at once that stands with the challenge, and keeps its
## column open on any start.
func _step_ids() -> Array:
	var made := _forged_row != null or _prospect_row != null
	var open := {"forge": made and not _all_steps, "challenge": _today_start() or (_all_steps and made)}
	return STEPS.map(func(s): return str(s[0])).filter(func(id): return open.get(id, true))


## The setup's pages in order, each the steps that stand side by side on it. On two of them the first is the
## league's and yours, the second how hard it all is.
func _step_pages() -> Array:
	var ids := _step_ids()
	if _all_steps:
		return [ids]
	if not _abreast:
		return ids.map(func(id): return [id])
	var hard := ["challenge", "difficulty"]
	return [ids.filter(func(id): return not hard.has(id)), ids.filter(func(id): return hard.has(id))]


## What a step is called: on its tab, and on the tab of the page it opens.
static func _step_words(id: String) -> String:
	return str(STEPS.filter(func(s): return s[0] == id)[0][1])


## Shows a step: the page it stands on, and its tab.
func _show_step(id: String) -> void:
	var pages := _step_pages()
	var at := maxi(0, pages.find_custom(func(page): return page.has(id)))
	_step = id
	for s in _steps:
		(_steps[s] as Control).visible = pages[at].has(s)
	for s in _tabs:
		UiKit.paint_tab(_tabs[s], s == pages[at][0])
		# The first tab's words stand at the page's own edge, over the headings and the cards, and the last's at the other.
		var face := (_tabs[s] as Button).get_theme_stylebox("normal") as StyleBoxFlat
		face.content_margin_left = 0.0 if s == pages[0][0] else _tab_side
		face.content_margin_right = 0.0 if s == pages[-1][0] else _tab_side
	_page.scroll_vertical = 0
	if not is_instance_valid(_next_btn):
		return
	# Next leads on through the pages; on the last one the button to your club does.
	var more := at < pages.size() - 1
	_next_btn.visible = more
	if more:
		_next_btn.text = _next_words(pages[at + 1][0])
	UiKit.style_button(_start_btn, UiKit.NAME if more else UiKit.H2, not more)
	# Before the last page the way on is Next; going straight to the clubs is a word beside it.
	_start_btn.flat = more
	if more:
		for state in ["normal", "hover", "pressed", "hover_pressed"]:
			_start_btn.add_theme_stylebox_override(state, UiKit.style(Color.TRANSPARENT, UiKit.GAP, 0, Color.TRANSPARENT))


## How wide `words` are in bold at `fs`.
func _words_w(words: String, fs: int) -> float:
	return UiKit.BOLD.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(fs)).x


## The setup's foot: the button to your club, in thumb reach on every step, and Next: one over the other
## where a phone has no room for the two beside each other.
func _setup_foot() -> void:
	var wide := _abreast or _two_up
	var pages := _step_pages()
	var stacked := false
	if not wide:
		var next := pages.map(func(page): return _words_w(_next_words(page[0]), UiKit.NAME))
		stacked = _words_w(_start_words(), UiKit.NAME) + float(next.max()) + 5.0 * UiKit.GAP \
				> UiKit.view_width(self) - 2.0 * UiKit.Space.COLUMN
	var row: BoxContainer = UiKit.vbox(UiKit.Space.CLOSE) if stacked else UiKit.hbox(UiKit.GAP)
	row.name = "SetupFoot"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_start_btn = UiKit.btn(_start_words(), UiKit.H2, true)
	_start_btn.name = "StartCareer"
	_start_btn.pressed.connect(_on_start)
	_start_btn.draw.connect(func() -> void:
		if _start_btn.flat:
			UiKit._underline(_start_btn))
	_next_btn = UiKit.btn("Next", UiKit.NAME, true)
	_next_btn.name = "SetupNext"
	_next_btn.pressed.connect(func() -> void:
		var at := pages.find_custom(func(page): return page.has(_step))
		_show_step(str(pages[mini(at + 1, pages.size() - 1)][0])))
	for b in [_start_btn, _next_btn]:
		(b as Control).custom_minimum_size = Vector2(300.0 if wide else 0.0, 48.0 if wide else 52.0)
		(b as Control).size_flags_horizontal = Control.SIZE_SHRINK_CENTER if wide else Control.SIZE_EXPAND_FILL
		row.add_child(b)
	_footer.add_child(row)


## What the button that leads on to the step `id` says.
static func _next_words(id: String) -> String:
	return "Next: %s" % _step_words(id)


## Puts a step's questions in its column: one under the other, or on a middling window, and where it has the
## room of two, in two columns, `left` and `right`. One that does not apply is null.
func _lay_step(step: VBoxContainer, left: Array, right: Array) -> void:
	left = left.filter(func(q): return q != null)
	right = right.filter(func(q): return q != null)
	if right.is_empty() or not (_two_up or step.size_flags_stretch_ratio > 1.0):
		for q in left + right:
			step.add_child(q)
		return
	var row := UiKit.hbox(UiKit.Space.GUTTER)
	step.add_child(row)
	for side in [left, right]:
		var col := UiKit.vbox(_say_air)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.custom_minimum_size.x = 1.0
		for q in side:
			col.add_child(q)
		row.add_child(col)


## The first step: what the league starts as, and Canberra (and your prospect, where every step shows at
## once and your club stands with the challenge).
func _league_step(step: VBoxContainer) -> void:
	var first := int(Datasets.get_set(_pick_dataset).get("start_year", 2027))
	_start_row = _card_choice("How the league starts", "StartMode",
			[["redraft", "League redraft"], ["real", "Real %d lists" % first]], _pick_start,
			func(k): return (_real_start_line() if k == "real"
					else "The whole league re-drafts from one player pool before %d, in a random snake order.%s" % [
						first, _past_coach_line()]),
			_on_pick_start)
	_start_row.visible = _pick_future == 0 and not _pick_state
	var left := [_start_row]
	if _pick_future > 0 or _pick_state:
		# A new club's start has one shape (today's real lists), said in place of the
		# start's question; so has the state league start.
		var how := UiKit.vbox(UiKit.Space.CLOSE)
		how.add_child(UiKit.section("How it starts"))
		var note := Parts.Facts.new("SetupYearNote", _say_fs)
		note.say(_state_facts() if _pick_state else _future_facts())
		how.add_child(note)
		left.push_front(how)
	# Canberra, the second new club: a choice made once, here (director,
	# 2026-10-14), asked as a question (2026-11-08), on every start (2026-12-02:
	# "i want canberra to be optional for EVERY era"). Yes brings them in in
	# 2030 and never moves your first season ("A: always 2030"). The Canberra
	# start is theirs, so it does not ask. What it means is in _canberra_facts.
	_canberra_row = _short_choice("Canberra joins?", "Canberra", [["yes", "Yes"], ["no", "No"]],
			"yes" if _pick_canberra else "no",
			func(k): return _canberra_facts(str(k)),
			func(k):
				_pick_canberra = k == "yes"
				_repaint_canberra())
	_canberra_row.name = "Canberra"
	_canberra_row.visible = _future_club() != "CANB"
	var right := [_canberra_row]
	if _all_steps and _today_start() and _forged_row != null:
		right.append(_prospect_row)
	_lay_step(step, left, right)


## What comes with you from the Club Forge: your club, your prospect. A page of its own wherever the steps
## take turns.
func _forge_step(step: VBoxContainer) -> void:
	var made := [_forged_row, _prospect_row].filter(func(q): return q != null)
	if _all_steps or made.is_empty():
		return
	if _two_up and made.size() == 1:
		# Alone it keeps to its half of the page, as it does with the other beside it.
		made.append(Control.new())
	_lay_step(step, made.slice(0, 1), made.slice(1))


## Your Club Forge club, if you made one: an extra club in this career on
## every start (director, 2026-11-15: "EVERY mode needs to be able to host
## our forge creations"). A League redraft drafts its list; real lists bring
## it in as a new club on the new-club package (TODO row 172).
func _club_question() -> VBoxContainer:
	var club := GameState.forge_club()
	if club.is_empty():
		return null
	var q := _short_choice("Your club", "ForgedClub", [["in", "Bring " + str(club.get("name", ""))], ["out", "Not this time"]],
			"in" if _pick_club else "out",
			func(k): return _forged_facts(k == "in"),
			func(k):
				_pick_club = k == "in"
				_repaint_canberra())
	q.name = "ForgedClub"
	return q


## Your Club Forge player, if you made one: he enters this career's first
## National Draft like any other prospect, on every start (director
## 2026-11-15: "EVERY mode needs to be able to host our forge creations").
func _prospect_question() -> VBoxContainer:
	var forged := GameState.forge_player()
	if forged.is_empty():
		return null
	var who := "%s %s" % [forged.get("first", ""), forged.get("last", "")]
	return _short_choice("Your prospect", "Prospect", [["in", "Bring " + who], ["out", "Not this time"]],
			"in" if _pick_prospect else "out",
			func(k): return _prospect_facts(k == "in"),
			func(k): _pick_prospect = k == "in")


## The challenge step (ruling 115): one rule for the whole career, said here before you begin,
## and for a goal of your own which goal it is.
func _challenge_step(step: VBoxContainer) -> void:
	# On a page of its own the tab over it says Challenge already. Its cards stand two by two where it has the room.
	var across := not _all_steps and (_abreast or _two_up)
	_challenge_row = _card_choice("Challenge" if _abreast else "", "Challenge",
			[["none", "None"], ["youth", "Youth only"], ["rebuild", "Rebuild"], ["goal", "Your goal"]],
			_pick_challenge, func(k): return _challenge_says(str(k)), _on_pick_challenge, across)
	# A past season: its real lists or a redraft, and no challenge (today's league only).
	_challenge_row.visible = _today_start()
	# Your goal: none is picked for you, and Choose your club waits for one.
	var goals := []
	for id in Challenge.GOAL_ORDER:
		goals.append([id, GOAL_BUTTONS.get(id, id)])
	_goal_row = _card_choice("Which goal?", "Goal", goals, _pick_goal,
			func(k): return Challenge.goal_detail(str(k)),
			func(k):
				_pick_goal = k
				_refresh_start(), across)
	_goal_row.visible = _pick_challenge == "goal" and _today_start()
	if not _all_steps:
		# The goal's own cards stand in the row under them.
		_lay_step(step, [_challenge_row, _goal_row], [])
	elif _today_start():
		# Four challenges and a club fill this column; a prospect beside them stands with the league.
		_lay_step(step, [_challenge_row, _goal_row, _forged_row, null if _forged_row != null else _prospect_row], [])
	else:
		_lay_step(step, [_forged_row, _prospect_row, _challenge_row, _goal_row], [])


## A challenge's rule without its name in front, which its card says already.
func _challenge_says(k: String) -> String:
	var said := Challenge.rule_line(k).trim_prefix(Challenge.label(k) + ": ")
	return said.left(1).to_upper() + said.substr(1)


## The difficulty step: how long the board waits, and how hard the other clubs trade. Sizes stay
## in data/difficulty_dials.json and never reach the screen.
func _difficulty_step(step: VBoxContainer) -> void:
	_lay_step(step, [_dial_choice(DifficultyDials.BOARD, "BoardPatience", _pick_board, func(k): _pick_board = k)],
			[_dial_choice(DifficultyDials.RIVALS, "RivalRecruiting", _pick_rivals, func(k): _pick_rivals = k)])


## A difficulty dial: its three named steps, each saying what it means.
func _dial_choice(dial: String, prefix: String, current: String, on_pick: Callable) -> VBoxContainer:
	return _card_choice(DifficultyDials.title(dial), prefix,
			DifficultyDials.order(dial).map(func(k): return [k, DifficultyDials.label(dial, str(k))]), current,
			func(k): return DifficultyDials.text(dial, str(k)), on_pick)


## The last step: the notes on first visits, and the league's two sets of real scandals.
func _extras_step(step: VBoxContainer) -> void:
	var notes := _short_choice("Tutorials", "Tutorials", [["on", "On"], ["off", "Off"]],
			"on" if _pick_tutorials else "off",
			func(k): return [["", "A short note the first time you open each screen, saying what it shows and how to use it." if k == "on"
					else "No notes open by themselves. You can change this later in Settings."]],
			func(k): _pick_tutorials = k == "on")
	# The league's real scandals in a past-season career (director: real
	# penalties land, behind a switch at game creation).
	var scandals := _short_choice("Controversies", "Controversies", [["on", "On"], ["off", "Off"]],
			"on" if _pick_controversies else "off",
			func(k): return ([["", "Drug scandals, salary cap rorts and the rest happen in their real seasons"],
						["", "The real penalties land: fines, lost draft picks, a finals ban"]] if k == "on"
					else [["", "The league's scandals never happen: no fines, lost picks or bans."]]),
			func(k): _pick_controversies = k == "on")
	# The supplements saga, its own switch (director, 2026-11-13: its "full 1
	# year ban of list" is far more severe than the other controversies).
	var saga := _short_choice("Supplements saga", "Supplements", [["on", "On"], ["off", "Off"]],
			"on" if _pick_supplements else "off",
			func(k): return ([["2013", "Essendon are fined $2 million, thrown out of the finals and lose four draft picks"],
						["2016", "A dozen of their best players miss the whole season, and five more at other clubs"],
						["", "Essendon can sign up to ten top-up players"],
						["", "Controversies does not switch this on or off"]] if k == "on"
					else [["", "The saga never happens: no 2013 penalties and no 2016 bans, whatever Controversies is set to."]]),
			func(k): _pick_supplements = k == "on")
	_lay_step(step, [notes, scandals], [saga])


## The goal cards' short names (the full goal is in Challenge.GOALS).
const GOAL_BUTTONS := {"flag_homegrown": "Home-grown flag", "coach_300": "300 games"}


## Rebuild takes over the bottom club of the real 2026 ladder, so it needs
## the real lists: choosing a League redraft drops it.
func _on_pick_start(k: String) -> void:
	_pick_start = k
	_sim_ahead_ok = false
	if k != "real" and _pick_challenge == "rebuild":
		_pick_challenge = "none"
		(_challenge_row.get_meta("select") as Callable).call("none")
	_show_forged_row()
	_repaint_canberra()
	_refresh_start()


## Takes a challenge: Rebuild forces the real lists, and the goal row shows for a goal challenge.
func _on_pick_challenge(k: String) -> void:
	_pick_challenge = k
	_sim_ahead_ok = false
	if k == "rebuild" and _pick_start != "real":
		_pick_start = "real"
		(_start_row.get_meta("select") as Callable).call("real")
	if is_instance_valid(_goal_row):
		_goal_row.visible = k == "goal"
		if k == "goal":
			_show_goals(false)
	_show_forged_row()
	_repaint_canberra()
	_refresh_start()


## What your Forge club gets on the start picked: a League redraft drafts its
## list like everyone's; real lists bring it in as a new club playing the first
## season at once, on its own package (director, 2026-12-05, row 228:
## Expansion.FORGE_FIRST_PICK).
func _forged_facts(joins: bool) -> Array:
	if not joins:
		return [["", "It sits this career out and stays in the Club Forge."]]
	if _pick_start != "real" and _pick_challenge != "rebuild":
		return [["", "It joins the competition as an extra club and drafts its list in the League Draft like everyone else"],
				["", "Choose it as your club next, or coach against it"]]
	var tail := "Choose it as your club next, or coach against it"
	if _pick_state:
		tail = "Its own staff run it while you coach in the state leagues"
	elif _pick_challenge == "rebuild" or _future_club() == "TAS":
		tail = "You coach against it"
	# A past season has no draft before it: the picks wait a year (ExpansionBuild).
	var when := "after its first season" if _past_start() else "before it"
	return [[str(_today_first() if _pick_future > 0 else _first_season()), "It joins as a new club and plays"],
			[str(Expansion.FOUNDATION_SIZE), "players from the state leagues to start with"],
			["Pick %d" % Expansion.FORGE_FIRST_PICK, "in the National Draft %s" % when],
			["Pick %d" % Expansion.FORGE_LATER_PICK, "in each of the next %s" % MatchNotes.count_word(Expansion.FORGE_LATER_DRAFTS)],
			["+%d%%" % int(round(Expansion.FORGE_CAP_SHARE * 100.0)),
				"salary cap for its first %s seasons" % MatchNotes.count_word(Expansion.FORGE_CAP_SEASONS)],
			["", tail]]


## Where your Forge prospect is drafted, for the start picked: the career's
## first National Draft. On a new club's start that draft plays out without
## you, and the line says so.
func _prospect_facts(joins: bool) -> Array:
	if not joins:
		return [["", "He sits this career out and stays in the Club Forge."]]
	return [["", "He enters the 2026 National Draft, which plays out without you" if _pick_future > 0
				else "He enters this career's first National Draft"],
			["", "No club is told to take him: the draft decides"]]


## The Forge club's row shows on every start; its line follows the start.
func _show_forged_row() -> void:
	if is_instance_valid(_forged_row):
		_forged_row.visible = true
		(_forged_row.get_meta("select") as Callable).call("in" if _pick_club else "out")


## Your Forge club comes into this career.
func _forged_joins() -> bool:
	return _pick_club and not GameState.forge_club().is_empty()


## What the Canberra question's answer means for the start picked, season by season (director,
## 2026-12-02: "i want canberra to be optional for EVERY era", answered "A: always 2030"):
## on Yes Canberra join in 2030 and build their first list as a new club, and
## your first season stays the one you picked; on No they never join. A
## redraft is the 2027 clubs only, Tasmania joining in 2028 (director,
## 2026-11-12: "Join in 2028").
func _canberra_facts(k: String) -> Array:
	var yes := k == "yes"
	var n := 18 + (1 if _forged_joins() else 0)
	var build := "%s join and build their first list as a new club"
	var tas := "%d clubs" % (n + 1)
	var both := "%d clubs" % (n + 2)
	var rows := []
	if _past_start():
		var first := _first_season()
		rows = [[str(first), "You start", "", true]]
		rows.append(["2030", "Canberra join, in your %s season, and build their first list as a new club" % GameState.ordinal(2030 - first + 1)] if yes
				else ["", "Canberra never join"])
	elif _pick_state:
		rows = [["2030", "Canberra join the AFL and build their first list as a new club", both]] if yes \
				else [["2028", "Tasmania join the AFL", tas], ["", "Canberra never join"]]
	elif _future_club() == "TAS":
		rows = [["2028", "You take Tasmania", tas, true]]
		rows.append(["2030", build % "Canberra", both] if yes else ["", "Canberra never join"])
	elif _pick_challenge == "rebuild":
		rows = [["2027", "Rebuild starts, in the pre-season", "", true], ["2028", "Or take Tasmania and build from nothing", tas]]
		rows.append(["2030", "Canberra join. Or take them and build from nothing", both] if yes else ["", "Canberra never join"])
	elif _pick_start != "real":
		rows = [["2027", "League redraft", "%d clubs" % n, true], ["2028", build % "Tasmania", tas]]
		rows.append(["2030", build % "Canberra", both] if yes else ["", "Canberra never join"])
		rows.append(["", "To coach a new club, pick its start year" if yes else "To coach Tasmania, pick the 2028 start"])
	else:
		rows = [["2027", "You start, in the pre-season", "", true], ["2028", "Tasmania join: take them and you start here", tas]]
		rows.append(["2030", build % "Canberra", both] if yes else ["", "Canberra never join"])
		if yes:
			rows.append(["", "To coach Canberra, pick the 2030 start"])
	rows.append([Parts.Facts.LOCKED, "It cannot be changed once the career starts"])
	return rows


## The real-lists start in one line; which season you start in is in _canberra_facts. Canberra's Yes
## never moves it (director, 2026-12-02, "A: always 2030").
func _real_start_line() -> String:
	if _past_start():
		return "Every club keeps its real %d list.%s" % [
			int(Datasets.get_set(_pick_dataset).get("start_year", 0)), _past_coach_line()]
	return "Every club starts on its real 2027 list, with its picks from the real 2026 National Draft."


## The state league start: the AFL on its real lists without you, and the state club you choose next.
func _state_facts() -> Array:
	return [[str(_today_first()), "You start, at a VFL, SANFL or WAFL club you choose next", "", true],
			["", "Every AFL club starts on its real %d list and is run by its own staff" % _today_first()]]


## A new club's start: what plays without you, and what is yours.
func _future_facts() -> Array:
	var rows := [[str(_today_first()), "Every club starts on its real list"]]
	if _future_club() == "TAS":
		rows.append(["", "%d plays out without you" % (_pick_future - 1)])
		rows.append(["", "You take over %s at the %d National Draft and build their first list" % [
				GameDB.club_name("TAS"), _pick_future - 1]])
		rows.append([str(_pick_future), "Your first season", "", true])
		return rows
	rows.append(["", "%d to %d play out without you" % [_today_first(), _pick_future - 1]])
	rows.append(["", "Then you choose any of the %d clubs, %s included" % [20 + (1 if _forged_joins() else 0), GameDB.club_name("CANB")]])
	rows.append([str(_pick_future), "Your first season", "", true])
	return rows


## Today's league's first season (2027), whichever season GameDB holds now.
func _today_first() -> int:
	return int(Datasets.get_set(Datasets.DEFAULT).get("start_year", 2027))


## A past start, either way: you take over from your club's senior coach.
func _past_coach_line() -> String:
	if not _past_start():
		return ""
	return " You take over from your club's senior coach, and he joins the coaches any club can hire."


## The Canberra rule follows the start and the Forge club's pick.
func _repaint_canberra() -> void:
	if is_instance_valid(_canberra_row):
		(_canberra_row.get_meta("select") as Callable).call("yes" if _pick_canberra else "no")


## What the button to your club says: the goal it waits for, while Your goal has none picked.
func _start_words() -> String:
	if _goal_missing():
		return "Pick a goal first"
	return "Take %s" % GameDB.club_name("TAS") if _future_club() == "TAS" else "Choose your club"


## Your goal is the challenge, and no goal is picked for it.
func _goal_missing() -> bool:
	return _pick_challenge == "goal" and _pick_goal == ""


## The button to your club follows the picks, and waits for the data.
func _refresh_start() -> void:
	if not is_instance_valid(_start_btn):
		return
	_start_btn.text = _start_words()
	_start_btn.disabled = not GameDB.loaded


## Brings the goals into view once they are laid out. `ask` brightens them, for the button that
## waits for one.
func _show_goals(ask: bool) -> void:
	for i in 2:
		await get_tree().process_frame
	if not is_instance_valid(_goal_row) or not _goal_row.is_visible_in_tree():
		return
	_page.ensure_control_visible(_goal_row)
	if ask:
		UiKit.attention(_goal_row, 0.0)


## The challenge as GameState keeps it ({} for none).
func _challenge_state() -> Dictionary:
	match _pick_challenge:
		"youth":
			return {"kind": "youth"}
		"rebuild":
			return {"kind": "rebuild"}
		"goal":
			return {"kind": "goal", "goal": _pick_goal, "met_year": 0}
	return {}


## A question answered by cards, each saying what picking it changes. The picked card's line is
## named "<prefix>Note", the cards "<prefix>_<key>". `says` gives a key's line; `on_pick` records a
## pick; another question moves this one's pick through the row's "select" (Rebuild needs the real
## lists). No heading when `title` is "". `pairs` stands the cards two to a row.
func _card_choice(title: String, prefix: String, options: Array, current: String, says: Callable, on_pick: Callable,
		pairs := false) -> VBoxContainer:
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	if title != "":
		v.add_child(UiKit.section(title))
	var cards := {}
	var paint := func(on: String) -> void:
		for k in cards:
			(cards[k] as Parts.Option).paint(k == on, prefix + "Note")
	for opt in options:
		var key := str(opt[0])
		var b := Parts.Option.new(str(opt[1]), str(says.call(key)), UiKit.BODY if pairs else _say_fs)
		b.name = "%s_%s" % [prefix, key]
		b.pressed.connect(func() -> void:
			paint.call(key)
			on_pick.call(key))
		if pairs and cards.size() % 2 == 1:
			var first := cards.values()[-1] as Parts.Option
			first.beside = b
			b.beside = first
			first.get_parent().add_child(b)
		elif pairs:
			var row := UiKit.hbox(UiKit.Space.CLOSE)
			row.add_child(b)
			v.add_child(row)
		else:
			v.add_child(b)
		cards[key] = b
	paint.call(current)
	v.set_meta("select", paint)
	return v


## A question with short answers side by side, the picked one filled and ticked, and under them what
## it means, a row to a fact ("<prefix>Note"): `says` gives a key's rows (Facts.say).
func _short_choice(title: String, prefix: String, options: Array, current: String, says: Callable, on_pick: Callable) -> VBoxContainer:
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.add_child(UiKit.section(title))
	var row := UiKit.hbox(UiKit.Space.CLOSE)
	v.add_child(row)
	var note := Parts.Facts.new(prefix + "Note", _say_fs)
	v.add_child(note)
	var buttons := {}
	var paint := func(on: String) -> void:
		for k in buttons:
			UiKit.paint_choice(buttons[k], k == on, true)
		note.say(says.call(on))
		v.set_meta("picked", on)
	for opt in options:
		var key := str(opt[0])
		var b := UiKit.btn(str(opt[1]), UiKit.BODY)
		b.name = "%s_%s" % [prefix, key]
		b.custom_minimum_size = Vector2(0, 48)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		# "Bring <a long name>" goes on to a second line, never past the edge.
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.pressed.connect(func() -> void:
			on_pick.call(key)
			paint.call(key))
		row.add_child(b)
		buttons[key] = b
	paint.call(current)
	v.set_meta("select", paint)
	v.set_meta("keys", buttons.keys())
	return v


## Back to the menu.
func _close_setup() -> void:
	_mode = "home"
	_render()


## Starts the career: first the warning for a start that plays years without you, then the confirm
## when a career already exists. Your goal without a goal goes to the goals instead.
func _on_start() -> void:
	if _goal_missing():
		_show_step("challenge")
		_show_goals(true)
		return
	# A new club's start: the warning that years play out without you first,
	# if the coach has not confirmed it for this setup.
	if _plays_years_without_you() and not _sim_ahead_ok:
		_open_sim_ahead_sheet(true)
		return
	if GameState.has_career() or GameState.has_saved_career():
		_confirm_new_career()
		return
	_start_new_career()


## Saves the setup's choices, resets the game for the start picked, brings in the Club Forge
## creations and opens the draft, or first plays the years a new club's start runs without you.
func _start_new_career() -> void:
	GameState.set_new_career_dial(DifficultyDials.BOARD, _pick_board)
	GameState.set_new_career_dial(DifficultyDials.RIVALS, _pick_rivals)
	GameState.set_new_career_tutorials(_pick_tutorials)
	GameState.set_new_career_controversies(_pick_controversies)
	GameState.set_new_career_supplements(_pick_supplements)
	# The old save stays on disk until the new career has a club and its first
	# save replaces it: backing out of Choose your club must not cost the player
	# the career they had (reset() clears memory only).
	GameState.reset(_pick_dataset)
	# Today's real lists are the real 2027 lists: the real 2026 National Draft
	# is placed and the career starts in the 2027 pre-season, with no draft
	# after it (director, 2026-12-02: "there should be no draft AFTER the draft /
	# just begin pre season with real life lists"). The Tasmania and Canberra
	# starts play their years without you from the same lists.
	GameState.real_after_draft = not _past_start() and (_pick_start == "real" or _pick_challenge == "rebuild") \
			and not GameDB.national_draft.is_empty()
	if _past_start():
		# A past season: its clubs on their real lists, or a League redraft of
		# its clubs, straight to Choose your club. Canberra join in 2030 on Yes
		# (director, 2026-12-02, "A: always 2030").
		GameState.set_canberra(_pick_canberra)
		GameState.interview_due = true
		GameState.challenge = {}
		_bring_forged()
		if _pick_start == "real":
			GameState.begin_real_lists()
		else:
			GameState.begin_draft()
		Router.go("draft")
		return
	GameState.set_canberra(_pick_canberra)
	if _pick_state:
		# The state league start (TODO row 128): the real 2027 lists and the
		# pre-season with every AFL club run by its own staff, then the state
		# club picker, which reads each state club's men as they stand for 2027.
		# No AFL appointment interview: you are not an AFL club's coach.
		# Nothing is saved until you take a club (GameState.state_picking).
		GameState.challenge = {}
		GameState.state_picking = true
		_bring_forged()
		GameState.begin_real_lists()
		ScreenTransition.run("Setting up the %d season..." % _today_first(), func():
			GameState.draft.start_for_user("")
			GameState.finish_intake_draft()
			Router.go("state_pick"))
		return
	# A new career opens with the appointment interview (row 119).
	GameState.interview_due = true
	if _future_club() == "TAS":
		# The Tasmania start: 2027 without you, then Tasmania are yours.
		GameState.challenge = {}
		_bring_forged()
		_play_until_club("TAS")
		return
	GameState.challenge = _challenge_state()
	if _pick_challenge == "rebuild":
		_pick_start = "real"
	_bring_forged()
	if _plays_years_without_you():
		_play_years_without_you()
		return
	if _pick_start == "real":
		GameState.begin_real_lists()
	else:
		GameState.begin_draft()
	Router.go("draft")


## Your Club Forge creations, brought into the career on every start (director
## 2026-11-15: "EVERY mode needs to be able to host our forge creations"). A
## created club has no real list: a League redraft drafts one, and real lists
## bring it in as a new club on the new-club package (TODO row 172).
func _bring_forged() -> void:
	if _pick_club:
		var club := GameState.forge_club()
		if not club.is_empty():
			GameState.create_club(club)
	if _pick_prospect:
		var forged := GameState.forge_player()
		if not forged.is_empty():
			GameState.add_custom_prospect(forged)


## A new club's start from the year step (Tasmania 2028, Canberra 2030): the
## years before it play out without you. Canberra's Yes on any other start
## never moves your first season (director, 2026-12-02, "A: always 2030").
func _plays_years_without_you() -> bool:
	return _pick_future > 0


## The warning before a new club's start commits (director, 2026-11-10: "you
## should be warned that the game will sim to 2030"). Back closes it; the
## other button starts the career.
func _open_sim_ahead_sheet(from_start: bool) -> void:
	_close_confirm()
	var tas := _future_club() == "TAS"
	var first := _pick_future if tas else GameState.SIM_AHEAD_TO
	var box := UiKit.modal_box(self, 480.0, 0.0)
	_confirm_overlay = box["overlay"]
	_confirm_overlay.name = "SimAheadWarning"
	var v: VBoxContainer = box["body"]
	v.add_theme_constant_override("separation", UiKit.Space.PAD)
	v.add_child(UiKit.sheet_title("Your first season is %d" % first))
	# The seasons on the scoreboard: the ones played without you dark, yours lit.
	var years := HFlowContainer.new()
	years.add_theme_constant_override("h_separation", UiKit.GAP)
	years.add_theme_constant_override("v_separation", UiKit.GAP)
	for y in range(_today_first(), first + 1):
		var one := UiKit.vbox(UiKit.Space.THIN)
		one.add_child(Parts.Tins.new(str(y), 26, y == first))
		one.add_child(UiKit.line("Yours" if y == first else "Without you", UiKit.FINE, UiKit.TEXT, y == first))
		years.add_child(one)
	v.add_child(years)
	var lines: Array = WaitWords.lines("TAS", _today_first()) if tas else [
			"Canberra join the league in %d. With them in, %d to %d play out without you." % [first, _today_first(), first - 1],
			"Every club is run by its own staff in those three seasons: they pick the sides, trade, sign free agents and draft.",
			"Tasmania join in %d, Canberra build their first list, and three premierships are decided." % GameDB.data_enter_year("TAS"),
			"At the %d National Draft you choose any of the %d clubs, face the press as their new coach and start in %d." % [first - 1, 20 + (1 if _forged_joins() else 0), first]]
	for line in lines:
		v.add_child(UiKit.lbl(line, UiKit.BODY, UiKit.TEXT))
	var back := UiKit.btn("Back", UiKit.NAME)
	back.name = "SimAheadBack"
	var go := UiKit.btn("Start in %d" % first, UiKit.NAME, true)
	go.name = "SimAheadConfirm"
	UiParts.foot(box["footer"], null, [back, go], _roomy())
	back.pressed.connect(_cancel_sim_ahead)
	go.pressed.connect(func():
		_sim_ahead_ok = true
		_close_confirm()
		if from_start:
			_on_start())


## True on a window with room for a wide layout.
func _roomy() -> bool:
	return ScreenLayout.roomy(UiKit.view_width(self), UiKit.view_height(self))

## Back on the warning: the setup is as it was.
func _cancel_sim_ahead() -> void:
	_close_confirm()


## The Canberra start from the year step: 2027 to 2029 play out under the
## cover, a line for each round, then Choose your club opens at the 2029
## National Draft.
func _play_years_without_you() -> void:
	ScreenTransition.run("Playing 2027 to 2029...", func():
		await ScreenTransition.drawn()
		if GameState.begin_from_history(GameState.SIM_AHEAD_TO):
			Router.go("draft")
			return
		GameState.begin_sim_ahead()
		while true:
			var line := GameState.sim_ahead_step()
			if line == "":
				break
			ScreenTransition.show_line(line)
			await ScreenTransition.drawn()
		Router.go("draft"))


## The Tasmania start from the year step (director 2026-11-09, "Yes, start
## 2028"): the real 2027 lists, the year before Tasmania join played under the
## cover, then Tasmania are yours at their first National Draft, as when you
## take them on Choose your club (DraftScene._wait_for_club).
func _play_until_club(code: String) -> void:
	var first := GameDB.enter_year(code)
	ScreenTransition.run("Playing %s..." % WaitWords.years_without(code), func():
		await ScreenTransition.drawn()
		if GameState.begin_from_history(first):
			GameState.choose_sim_ahead_club(code)
			Router.go("draft")
			return
		GameState.begin_real_lists()
		GameState.begin_wait_for_club(code)
		while true:
			var line := GameState.sim_ahead_step()
			if line == "":
				break
			ScreenTransition.show_line(line)
			await ScreenTransition.drawn()
		GameState.choose_sim_ahead_club(code)
		Router.go("draft"))


## Asks before a new career replaces the current or saved one, showing which.
func _confirm_new_career() -> void:
	var box := UiKit.modal_box(self, 460.0)
	_confirm_overlay = box["overlay"]
	_confirm_overlay.name = "ConfirmNew"
	var v: VBoxContainer = box["body"]
	v.add_theme_constant_override("separation", UiKit.Space.PAD)
	v.add_child(UiKit.sheet_title("Start a new career?"))
	var meta := GameState.saved_career_meta()
	if meta.is_empty():
		v.add_child(UiKit.lbl("This replaces your current career.", UiKit.BODY))
	else:
		v.add_child(UiKit.lbl("This replaces your saved career:", UiKit.BODY))
		v.add_child(_career_strip(meta, UiKit.lbl(_save_words(meta), UiKit.BODY, UiKit.TEXT, true)))
	v.add_child(UiKit.lbl("It cannot be undone.", UiKit.BODY, UiKit.TEXT, true))
	var cancel := UiKit.btn("Cancel", UiKit.NAME)
	cancel.pressed.connect(_close_confirm)
	var go := UiKit.btn("Start new career", UiKit.NAME, true)
	go.name = "ConfirmNewCareer"
	go.pressed.connect(func():
		_close_confirm()
		_start_new_career())
	UiParts.foot(box["footer"], null, [cancel, go], _roomy())


## A saved career on a sheet: its club's guernsey, and its words beside it.
func _career_strip(meta: Dictionary, words: Label) -> PanelContainer:
	var look := _club_look({"code": str(meta.get("club", "")), "meta": meta}, 56.0)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.card_box(look["edge"], UiKit.Space.ROOM))
	var row := UiKit.hbox(UiKit.Space.PAD)
	card.add_child(row)
	if look["crest"] != null:
		var crest: Control = look["crest"]
		crest.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(crest)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(words)
	return card


## A save in three lines, none of which wraps: its club, how far it is, and when it was saved.
func _save_words(meta: Dictionary) -> String:
	var said := _meta_line(meta)
	var at := said.find("  ·  ")
	if at >= 0:
		said = said.left(at) + "\n" + said.substr(at + 5)
	var when := OptionsSheet.saved_words(str(meta.get("saved_at", "")))
	return said if when == "" else said + "\n" + when

# ---------------------------------------------------------------------------
# Restore last good save (row T7.R84)
# ---------------------------------------------------------------------------
## The restore link's words.
const RESTORE_LAST_GOOD := "Restore last good save"
## The line when the earlier save cannot be read.
const RESTORE_UNREADABLE := "The save before your last one could not be read.\nYour career is unchanged."
## The line under Continue after a restore.
const RESTORED := "Last good save restored."


## Asks first, naming the save it goes back to. The two saves swap, so the
## same entry undoes it.
func _confirm_restore() -> void:
	_restore_note = ""
	var bak := CareerSave.backup(GameState.save_path)
	if not bool(bak["ok"]):
		_load_error.text = RESTORE_UNREADABLE
		_load_error.visible = true
		return
	_close_confirm()
	var box := UiKit.modal_box(self, 460.0)
	_confirm_overlay = box["overlay"]
	_confirm_overlay.name = "RestoreConfirm"
	var v: VBoxContainer = box["body"]
	v.add_theme_constant_override("separation", UiKit.Space.PAD)
	v.add_child(UiKit.sheet_title(RESTORE_LAST_GOOD + "?"))
	v.add_child(UiKit.lbl("This goes back to the save before your last one:", UiKit.BODY))
	var which := UiKit.lbl(_save_words(bak["meta"]), UiKit.BODY, UiKit.TEXT, true)
	which.name = "RestoreWhich"
	v.add_child(_career_strip(bak["meta"], which))
	v.add_child(UiKit.lbl("The save you have now is kept. Restore again to return to it.", UiKit.BODY))
	var cancel := UiKit.btn("Cancel", UiKit.NAME)
	cancel.name = "CancelRestore"
	cancel.pressed.connect(_close_confirm)
	var go := UiKit.btn("Restore", UiKit.NAME, true)
	go.name = "ConfirmRestore"
	go.pressed.connect(func():
		_close_confirm()
		var ok := CareerSave.restore_backup(GameState.save_path)
		_restore_note = RESTORED if ok else ""
		_render()
		if not ok:
			_load_error.text = RESTORE_UNREADABLE
			_load_error.visible = true)
	UiParts.foot(box["footer"], null, [cancel, go], _roomy())

## Closes the open confirm sheet.
func _close_confirm() -> void:
	if is_instance_valid(_confirm_overlay):
		_confirm_overlay.queue_free()
	_confirm_overlay = null


# ---------------------------------------------------------------------------
# Settings
# ---------------------------------------------------------------------------
## Display preferences, which apply at once, and (outside the web build) a
## way to quit that does not compete with the menu.
func _show_settings() -> void:
	_settings_overlay = OptionsSheet.open(self, false, true)


## Closes the settings sheet.
func _close_settings() -> void:
	if is_instance_valid(_settings_overlay):
		_settings_overlay.queue_free()
	_settings_overlay = null


## Router back hook: close whatever is open, then leave the setup; on the
## menu itself Back does nothing.
func handle_back() -> bool:
	if is_instance_valid(_guide_overlay):
		if StatGuide.back(_guide_overlay):
			return true
		_guide_overlay.queue_free()
		_guide_overlay = null
		return true
	if is_instance_valid(_confirm_overlay):
		if _confirm_overlay.name == "SimAheadWarning":
			_cancel_sim_ahead()
		else:
			_close_confirm()
		return true
	if is_instance_valid(_settings_overlay):
		_close_settings()
		return true
	if is_instance_valid(_help_panel):
		_close_help()
		return true
	if _mode == "setup":
		_back_from_setup()
		return true
	if _mode == "year":
		_close_setup()
		return true
	return false


## How to play, in the order a coach meets it: each part's heading and what to know about it.
func _help_parts() -> Array:
	var finals := SeasonRules.how_finals_work(GameState.season.finals_format() if GameState.season != null
			else str(SeasonRules.DEFAULT["finals"]))
	return [
		["Choose your club", ["All %d clubs start with empty lists." % GameDB.active_clubs(GameDB.START_YEAR).size()]],
		["Draft your list", ["Every club drafts from one shared player pool under the same cap.",
				"The random order reverses each round. Rivals pick between your turns.",
				"Tap a player to see what kind of footballer he is; only the Draft button picks him.",
				"Track every selection in Picks.",
				"The position cards in the pool show your list's coverage; tap one to filter the pool. Carry at least one ruck."]],
		["Pick your side", ["Pick your own side on the Team screen, or let the best 23 be picked around injuries.",
				"Two of your five midfielders play the wings: a runner suits it, a ball-winner is wasted there.",
				"A tagger makes a tag bite."]],
		["Play the season", ["Your players' rated abilities drive every match of the home-and-away season.",
				"Set your tactics in the coach box."]],
		["Develop your players", ["After each game every player develops. His development (By position to start) decides the kind of footballer he becomes.",
				"Fit players you leave out develop in the reserves at about half the senior rate.",
				"Choose each player's development in Training."]],
		["Win the flag", [finals + " Win them all for the flag.",
				"The season's awards, the honour roll and league records are in the Season Review."]],
		["Run the off-season", ["Re-sign, release, sign %s and trade in Trades & Contracts, then draft the next class." % (
				"free agents" if EraRules.on("free_agency") else "delisted players"),
				"The hub's League news follows the whole league."]],
	]


## What a new career's two dials mean, and the word on turning the device, under the numbered parts.
const HELP_MORE := [["Your two dials", ["You set two dials when you start a new career.",
		"Board patience is how many poor seasons the board puts up with before it warns you, and then moves on you.",
		"Rival recruiting is how hard the other clubs bargain when they trade with you.",
		"Players develop by the same rules whatever you pick."]],
		["Any way up", ["Rotate your device at any time. Your draft picks, search and filters stay intact."]]]


## Opens How to play, with a way to the stat guide: its parts numbered like a scoreboard, in two
## columns on a wide window.
func _show_help() -> void:
	var wide := _roomy()
	var box := UiKit.modal_box(self, 940.0 if wide else 560.0)
	_help_panel = box["overlay"]
	_help_panel.name = "HelpSheet"
	var v: VBoxContainer = box["body"]
	v.add_theme_constant_override("separation", UiKit.Space.PAD)
	v.add_child(UiKit.sheet_title("How to play"))
	var cols: BoxContainer = UiKit.hbox(UiKit.Space.SPREAD) if wide else UiKit.vbox(UiKit.SECTION)
	v.add_child(cols)
	var parts := _help_parts()
	var left := UiKit.vbox(UiKit.SECTION)
	cols.add_child(left)
	var right := UiKit.vbox(UiKit.SECTION)
	cols.add_child(right)
	for col in [left, right]:
		(col as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		(col as Control).custom_minimum_size.x = 1.0
	for i in parts.size():
		(left if i < 4 else right).add_child(_help_part(str(i + 1), parts[i]))
	for more in HELP_MORE:
		right.add_child(_help_part("", more))
	var guide := UiKit.btn("Stat guide", UiKit.NAME)
	guide.name = "MenuStatGuide"
	guide.pressed.connect(func():
		_close_help()
		_guide_overlay = StatGuide.show(self))
	var ok := UiKit.btn("Got it", UiKit.NAME, true)
	ok.pressed.connect(_close_help)
	UiParts.foot(box["footer"], null, [guide, ok], wide)


## One part of How to play: its number on a tin plate, its heading, and a point for each thing to know.
func _help_part(number: String, part: Array) -> HBoxContainer:
	var row := UiKit.hbox(UiKit.Space.PAD)
	if number != "":
		var tin := Parts.Tins.new(number, 34)
		tin.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(tin)
	var words := UiKit.vbox(UiKit.Space.TIGHT)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_child(UiKit.heading(str(part[0]), UiKit.H2))
	for said in part[1]:
		words.add_child(UiParts.point(UiKit.lbl(str(said), UiKit.BODY)))
	row.add_child(words)
	return row


## Closes How to play.
func _close_help() -> void:
	if is_instance_valid(_help_panel):
		_help_panel.queue_free()
	_help_panel = null
