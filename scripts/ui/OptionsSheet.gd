class_name OptionsSheet
extends RefCounted
## Settings, from the main menu and from the hub's top bar, as pages under tabs: sound, the screen,
## playing, the career's saves, inside a career the career itself, and help. A phone turns to one
## part at a time; a wide window lays the parts on three pages in two columns, or on four where three would
## scroll. No page scrolls at the standard text size. A choice applies at once; a career is deleted only
## behind a question.

## The line under Report a problem.
const REPORT_INFO := "Copies the build, the round, this screen and the last 20 lines of the match feed. Paste it into a message. Nothing is sent from the game."
## The line under Text size.
const TEXT_SIZE_INFO := "Makes the game's words bigger."
## The match speeds offered: key and label.
const SPEED_OPTIONS := [["1", "1x"], ["2", "2x"], ["4", "4x"], ["8", "8x"]]
## How wide the sheet may be on a phone and on a wide window, and how tall it stands there whichever
## page is open, so the tabs and Done keep their places.
const PHONE_W := 440.0
const WIDE_W := 940.0
const WIDE_H := 600.0
## A wide window lower than this sets its rows closer.
const LOW_H := 640.0
const Lay := preload("res://scripts/ui/LayOut.gd")


## Opens the sheet over `host`. `in_career` adds the career's own part, and Main menu at the foot;
## `quit` adds Exit game there. Returns the overlay (free it to close).
static func open(host: Control, in_career: bool, quit := false) -> Control:
	var view := Vector2(UiKit.view_width(host), UiKit.view_height(host))
	var wide := ScreenLayout.roomy(view.x, view.y)
	var box := UiKit.modal_box(host, WIDE_W if wide else PHONE_W, WIDE_H * UiKit.text_scale if wide else 0.0,
			UiKit.AUTO_COLOUR, false, wide)
	var overlay: Control = box["overlay"]
	overlay.name = "Settings"
	UiKit.close_on_outside_tap(box)
	if not wide:
		# A phone's sheet is as tall as its page and hangs from the top, so the tabs stay under the thumb.
		var holds := (box["shell"] as Control).get_parent()
		while holds != null and not holds is CenterContainer:
			holds = holds.get_parent()
		if holds != null:
			(holds as Control).size_flags_vertical = Control.SIZE_SHRINK_BEGIN

	var done := UiKit.btn("Done", UiKit.NAME, true)
	done.name = "SettingsDone"
	done.pressed.connect(func(): overlay.queue_free())
	var feet: Array = [done]
	if in_career:
		var menu := UiKit.btn("Main menu", UiKit.NAME)
		menu.name = "OptionsMainMenu"
		menu.pressed.connect(func():
			overlay.queue_free()
			Router.to_main_menu())
		feet.push_front(menu)
	elif quit and not OS.has_feature("web"):
		var q := UiKit.btn("Exit game", UiKit.NAME)
		q.name = "QuitGame"
		q.pressed.connect(func(): host.get_tree().quit())
		feet.push_front(q)
	UiParts.foot(box["footer"], null, feet, wide)
	var gap := UiKit.Space.CLOSE if wide and view.y < LOW_H else UiKit.Space.LOOSE
	if not _fill(box, _pages(host, overlay, in_career, wide, gap), host, wide) and wide:
		# A window too low for that: a page more, each with less on it.
		_fill(box, _pages(host, overlay, in_career, wide, gap, true), host, wide)
	return overlay


## Hangs `pages` and their tabs in the sheet, the notes in the larger type where no page then has to scroll.
## False where the tallest would, and they have the smaller.
static func _fill(box: Dictionary, pages: Array, host: Control, wide: bool) -> bool:
	var body := box["body"] as Control
	var outer := box["outer"] as Control
	UiKit.clear(body)
	if outer.has_node("SettingsTop"):
		UiKit.drop(outer.get_node("SettingsTop"))
	var row_w := _row_w(host)
	var notes := []
	for p in pages:
		var page := p[2] as Control
		page.name = "SettingsPage_" + str(p[0])
		body.add_child(page)
		_fit_choices(page, row_w)
		notes.append_array(page.find_children("*", "Label", true, false).filter(func(l): return l.has_meta("note")))
	for l in notes:
		UiKit.set_font_size(l, UiKit.BODY)
	var page_w := 2.0 * row_w + UiKit.Space.APART if wide else row_w
	var tall: float = pages.map(func(p): return Lay.needs(p[2], page_w)).max()
	var top := _top(pages, body.get_parent() as ScrollContainer, wide)
	top.name = "SettingsTop"
	outer.add_child(top)
	outer.move_child(top, 0)
	var room := _page_room(box, body.get_parent(),
			minf(UiKit.view_height(host) - 24.0, WIDE_H * UiKit.text_scale if wide else INF))
	if tall > room:
		for l in notes:
			UiKit.set_font_size(l, UiKit.SECONDARY)
	for p in pages:
		# The saves keep theirs for the question and the answers they get there.
		if str(p[0]) != "saves":
			_open_out(p[2], page_w, room)
	return tall <= room


## Gives what `page` has left of the `room` to the gaps between its settings, up to LOOSE.
static func _open_out(page: Control, page_w: float, room: float) -> void:
	var columns: Array = [page] if page is VBoxContainer else page.get_children()
	var seen := page.visible
	page.visible = true
	for gap in [UiKit.Space.LOOSE, UiKit.Space.PAD, UiKit.Space.ROOM]:
		var was := columns.map(func(c): return c.get_theme_constant("separation"))
		if was.is_empty() or int(was[0]) >= gap:
			break
		for c in columns:
			(c as Control).add_theme_constant_override("separation", gap)
		if Lay.needs(page, page_w) <= room:
			break
		for i in columns.size():
			(columns[i] as Control).add_theme_constant_override("separation", int(was[i]))
	page.visible = seen


## How tall a page may be before the sheet, `most` tall, has to scroll it: what stands round `scroll` with the
## air over the buttons given up.
static func _page_room(box: Dictionary, scroll: Control, most: float) -> float:
	var outer := box["outer"] as Control
	var round_it := (box["shell"] as Control).get_combined_minimum_size().y - scroll.get_combined_minimum_size().y
	var air := float(outer.get_theme_constant("separation") - UiKit.GAP) * (outer.get_child_count() - 1)
	return most - round_it + air


## The pages in their order, each its key, its tab's words and what it holds, rows `gap` apart: a
## part to a page on a phone; on a wide window two columns to a page, three pages or, `apart`, four.
static func _pages(host: Control, overlay: Control, in_career: bool, wide: bool, gap: int, apart := false) -> Array:
	var sound := _sound()
	var screen := _screen(overlay, host)
	var playing := _playing()
	var saves := _saves(overlay, host)
	var career := _career(overlay) if in_career else []
	var help := _help(host)
	if not wide:
		var out := [["sound", "Sound", _column(sound, gap)], ["screen", "Screen", _column(screen, gap)],
				["playing", "Playing", _column(playing, gap)], ["saves", "Saves", _column(saves, gap)]]
		if in_career:
			out.append(["career", "Career", _column(career, gap)])
		out.append(["help", "Help", _column(help, gap)])
		return out
	if gap == UiKit.Space.CLOSE:
		for row in sound + screen + playing + help:
			if row is VBoxContainer:
				(row as Control).add_theme_constant_override("separation", UiKit.Space.TIGHT)
	# The career stands under its backup, or beside it when there is no earlier save to list there. With no
	# career open either, what to do when something is wrong stands there.
	var kept := [UiKit.section("Your career saves"), saves[0]]
	var beside := saves.slice(1)
	var names := ["Playing and help", "Saves"]
	if in_career:
		names[1] = "Saves and career"
		career.push_front(UiKit.section("Career"))
		if beside.is_empty():
			beside = career
		else:
			kept.append_array(career)
	elif beside.is_empty() and not apart:
		names = ["Playing", "Saves and help"]
		beside = help.slice(1)
		help = help.slice(0, 1)
	var kept_page := ["saves", names[1], _column(kept, gap) if beside.is_empty() else _columns(kept, beside, gap)]
	if apart:
		return [["sound", "Sound and help", _columns(sound, help, gap)], ["screen", "Screen", _halves(screen, gap)], ["playing", "Playing", _halves(playing, gap)], kept_page]
	return [["sound", "Sound and screen", _halves(sound + screen, gap)],
			["playing", names[0], _columns(playing.slice(0, -1), [playing[-1]] + help, gap)], kept_page]


## How wide a setting is: the whole sheet on a phone, one of its two columns on a wide window.
static func _row_w(host: Control) -> float:
	var view := Vector2(UiKit.view_width(host), UiKit.view_height(host))
	var wide := ScreenLayout.roomy(view.x, view.y)
	var sheet := minf(WIDE_W if wide else PHONE_W, view.x - 24.0) - 2.0 * UiKit.Space.COLUMN
	return (sheet - UiKit.Space.APART) / 2.0 if wide else sheet


## Gives up the air beside the words of `page`'s choices where a row of them would stand wider than
## `row_w` (large text on a narrow phone).
static func _fit_choices(page: Control, row_w: float) -> void:
	for g in page.find_children("Settings*", "GridContainer", true, false):
		var n := (g as GridContainer).columns
		var most := floorf((row_w - UiKit.Space.CLOSE * (n - 1)) / n)
		for b in g.get_children():
			(b as Control).custom_minimum_size.x = minf((b as Control).custom_minimum_size.x, most)


## `rows` one under another.
static func _column(rows: Array, gap: int) -> VBoxContainer:
	var v := UiKit.vbox(gap)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for r in rows:
		v.add_child(r)
	return v


## Two columns of rows, as wide as each other.
static func _columns(left: Array, right: Array, gap: int) -> HBoxContainer:
	var h := UiKit.hbox(UiKit.Space.APART)
	h.add_child(_column(left, gap))
	h.add_child(_column(right, gap))
	return h


## `rows` in two columns, the first half in the left one.
static func _halves(rows: Array, gap: int) -> HBoxContainer:
	var half := ceili(rows.size() / 2.0)
	return _columns(rows.slice(0, half), rows.slice(half), gap)


## The sheet's title and its tabs, which stay while a page is read: one over the other on a phone,
## in one line on a wide window. Opens the first page.
static func _top(pages: Array, page: ScrollContainer, wide: bool) -> BoxContainer:
	var tabs: Array = []
	var turn := func(key: String) -> void:
		for p in pages:
			(p[2] as Control).visible = str(p[0]) == key
		page.scroll_vertical = 0
		if not wide:
			# Six tabs share a phone's width: less air beside their words, which each turn paints anew.
			for b in tabs:
				var face := (b as Button).get_theme_stylebox("normal") as StyleBoxFlat
				face.content_margin_left = UiKit.Space.TIGHT
				face.content_margin_right = UiKit.Space.TIGHT
	var row := UiKit.segmented("SettingsPart", pages.map(func(p): return [p[0], p[1]]), str(pages[0][0]), turn)
	tabs.append_array(row.get_children())
	turn.call(str(pages[0][0]))
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for b in tabs:
		(b as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if not wide:
			UiKit.set_font_size(b, UiKit.SECONDARY)
	var title := UiKit.heading("Settings", UiKit.H1)
	var top: BoxContainer = UiKit.hbox(UiKit.Space.APART) if wide else UiKit.vbox(UiKit.Space.TIGHT)
	top.add_child(title)
	# One line from the start: unplaced, a label that wraps measures a letter to a line.
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	if wide:
		title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(UiKit.strip(row))
	return top


## Sound: how loud, Mute, and a phone's buzz.
static func _sound() -> Array:
	var rows := [_volume_row(), _row("Mute", "SettingsMuteSounds", [["off", "Off"], ["on", "On"]],
			"on" if GameState.sounds_muted() else "off",
			"Silences all music and sound. Matches tell you the same either way.",
			func(k): GameState.set_sounds_muted(k == "on"))]
	if Feel.phone():
		rows.append(_row("Vibration", "SettingsVibration", [["off", "Off"], ["on", "On"]],
				"on" if GameState.haptics_on() else "off",
				"A light buzz when you press a button. A firmer one when a result lands.",
				func(k): GameState.set_haptics_on(k == "on")))
	return rows


## The screen: how big, how still and how often it is drawn. A new text size opens the page again.
static func _screen(overlay: Control, host: Control) -> Array:
	var rows := [_row("Text size", "SettingsTextSize", UiKit.TEXT_SIZES, GameState.text_size(), TEXT_SIZE_INFO,
			func(k):
				if GameState.set_text_size(k):
					overlay.queue_free()
					host.get_tree().call_deferred("reload_current_scene"))]
	if ScreenLayout.is_desktop():
		var sizes := []
		for size in ScreenLayout.SCREEN_SIZES:
			sizes.append([size[0], size[1]])
		rows.append(_row("Screen size", "SettingsScreenSize", sizes, GameState.screen_size(),
				"Everything bigger, for a big screen across the room. TV suits a television from the couch.",
				func(k): GameState.set_screen_size(k)))
		rows.append(_row("Display", "SettingsFullscreen", [["on", "Fullscreen"], ["off", "Window"]],
				"on" if GameState.fullscreen() else "off",
				"Fullscreen fills the screen with no border. Window opens maximised. Alt+Enter switches.",
				func(k): GameState.set_fullscreen(k == "on")))
	rows.append(_row("Reduced motion", "SettingsReducedMotion", [["off", "Off"], ["on", "On"]],
			"on" if GameState.reduced_motion() else "off",
			"On keeps the screen still: no fades, counting numbers, pulses, moving backgrounds or shake. Everything shows the same.",
			func(k): GameState.set_reduced_motion(k == "on")))
	rows.append(_row("Screen shake", "SettingsScreenShake", [["off", "Off"], ["on", "On"]],
			"on" if GameState.screen_shake_on() else "off",
			"A small, short shake of the oval when a goal is scored. Off keeps the screen still.",
			func(k): GameState.set_screen_shake_on(k == "on")))
	rows.append(_row("Battery saver", "SettingsBatterySaver", [["off", "Off"], ["on", "On"]],
			"on" if GameState.battery_saver() else "off",
			"Draws 30 frames a second instead of 60. Uses less battery. Matches and scenes play the same, a little less smoothly.",
			func(k): GameState.set_battery_saver(k == "on")))
	if GameState.three_d_in_build():
		rows.append(_row("Graphics", "SettingsGraphics",
				[["low", "Low"], ["medium", "Medium"], ["high", "High"]], GameState.graphics_quality(),
				"How much detail the 3D oval draws. Low keeps a weaker phone smooth: fewer shadows, every supporter a flat card. The match plays the same.",
				func(k): GameState.set_graphics_quality(k)))
	return rows


## Playing: how a match is watched, the grounds it is watched on, and what the game asks first.
static func _playing() -> Array:
	var rows := [_row("Match speed", "SettingsSpeed", SPEED_OPTIONS,
			str(int(GameState.match_speed())), "How fast a match you watch starts. You can change it during the game.",
			func(k): GameState.set_match_speed(float(k)))]
	if GameState.three_d_in_build():
		rows.append(_row("Match view", "SettingsMatchFigures",
				[["tokens", "Tokens"], ["figures", "Figures"], ["3d", "3D oval"]],
				"3d" if GameState.match_3d_on() else ("figures" if GameState.match_figures_on() else "tokens"),
				"Figures draws the six players nearest the ball as small footballers on the oval. 3D oval plays the match on a 3D ground, every player a footballer. Prototypes for judging on a phone. The match plays the same either way.",
				func(k):
					GameState.set_match_figures_on(k == "figures")
					GameState.set_match_3d_on(k == "3d")))
		var grounds := _grounds()
		if grounds != null:
			rows.append(grounds)
	else:
		# A build without the 3D view (the itch builds until 3D 1.0): tokens or figures only.
		rows.append(_row("Match view", "SettingsMatchFigures", [["tokens", "Tokens"], ["figures", "Figures"]],
				"figures" if GameState.match_figures_on() else "tokens",
				"Figures draws the six players nearest the ball as small footballers on the oval. The match plays the same either way.",
				func(k): GameState.set_match_figures_on(k == "figures")))
	rows.append(_row("Vignettes", "SettingsVignettes", [["off", "Off"], ["on", "On"]],
			"on" if GameState.vignettes_on() else "off",
			"The match-day scenes: the banner, the centre ball-up, replays, the press conference and the awards. Off skips the scenes. Every call and result stays the same.",
			func(k): GameState.set_vignettes_on(k == "on")))
	rows.append(_row("Ask before Sim the week", "SettingsSimConfirm", [["off", "Off"], ["on", "On"]],
			"on" if GameState.confirm_sim_round() else "off",
			"Sim the week and Sim to Round 1 play our match without you. With this on, they ask first.",
			func(k): GameState.set_confirm_sim_round(k == "on")))
	return rows


## The career you are in: how it was set up, a new one, and deleting it behind a question.
static func _career(overlay: Control) -> Array:
	# Read-only: the two dials are chosen at New career and kept with the career.
	var dials := UiKit.lbl(GameState.career_dials_line(), UiKit.BODY)
	dials.name = "OptionsCareerDials"
	var fresh := UiKit.btn("New career", UiKit.BODY)
	fresh.name = "OptionsNewCareer"
	fresh.pressed.connect(func():
		overlay.queue_free()
		Router.to_new_career_setup())
	var del := UiKit.danger_btn("Delete this career", UiKit.BODY)
	del.name = "OptionsDelete"
	var ways := _pair(fresh, del)
	var both := UiKit.vbox(UiKit.Space.TIGHT)
	both.add_child(ways)
	both.add_child(_note("Your current save is kept until you confirm the new career."))
	var confirm := PanelContainer.new()
	confirm.name = "DeleteConfirm"
	confirm.visible = false
	confirm.add_theme_stylebox_override("panel", UiKit.card_box(UiKit.BAD, UiKit.Space.PAD))
	var ask := UiKit.vbox(UiKit.Space.PAD)
	confirm.add_child(ask)
	ask.add_child(UiKit.lbl("This deletes your saved career for good. It cannot be undone.", UiKit.BODY, UiKit.TEXT, true))
	var keep := UiKit.btn("Keep it", UiKit.BODY)
	keep.name = "OptionsDeleteCancel"
	var go := UiKit.danger_btn("Delete career", UiKit.BODY)
	go.name = "OptionsDeleteConfirm"
	ask.add_child(_pair(keep, go))
	del.pressed.connect(func():
		both.visible = false
		confirm.visible = true
		var page := confirm.get_parent()
		while page != null and not page is ScrollContainer:
			page = page.get_parent()
		# The sheet lays the question out first: both its answers come into view.
		for i in 2:
			await confirm.get_tree().process_frame
		if page != null:
			(page as ScrollContainer).ensure_control_visible(confirm))
	keep.pressed.connect(func():
		confirm.visible = false
		both.visible = true)
	go.pressed.connect(func():
		overlay.queue_free()
		GameState.delete_saved_career()
		GameState.reset()
		Router.to_main_menu(false))
	return [dials, both, confirm]


## Two buttons sharing a row, one over the other where their words need it.
static func _pair(a: Button, b: Button) -> HFlowContainer:
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", UiKit.GAP)
	row.add_theme_constant_override("v_separation", UiKit.GAP)
	for x in [a, b]:
		(x as Button).custom_minimum_size.y = 48
		(x as Button).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(x)
	return row


## What a setting does, under it: what you pick by, so in the page's own ink, and body copy as long as every
## page then has the room for it (open).
static func _note(words: String) -> Label:
	var l := UiKit.lbl(words, UiKit.SECONDARY)
	l.set_meta("note", true)
	return l


## Help: whether the first-visit notes open, a way to report a problem, and the version.
static func _help(host: Control) -> Array:
	var ver := UiKit.lbl("Version %s" % BuildInfo.label(), UiKit.FINE, UiKit.MUTED)
	ver.name = "OptionsVersion"
	return [_row("Tutorials", "SettingsTutorials", [["off", "Off"], ["on", "On"]],
			"on" if GameState.tutorials_on() else "off",
			"A short note the first time you open each screen. Off stops them opening by themselves. Notes you have read don't come back.",
			func(k): GameState.set_tutorials_on(k == "on")),
			UiKit.section("Something wrong?"), _report(host), ver]


## Report a problem (T3.R43): one tap copies a note for the developer (build,
## seed, round, screen, the last twenty match-feed lines). Nothing is sent.
static func _report(host: Control) -> VBoxContainer:
	var b := UiKit.btn("Report a problem", UiKit.BODY)
	b.name = "ReportProblem"
	b.custom_minimum_size = Vector2(0, 48)
	b.pressed.connect(func():
		var screen := Router.current()
		if screen == "":
			screen = str(host.name)
		ProblemReport.copy(screen)
		_toast(b, "Copied"))
	var both := UiKit.vbox(UiKit.Space.CLOSE)
	both.add_child(b)
	both.add_child(_note(REPORT_INFO))
	return both


## A short word laid over the button just tapped, in light ink-on-paper so it
## reads as the answer to that tap, and gone again in a moment.
static func _toast(over: Control, text: String) -> void:
	var old := over.get_node_or_null("Toast")
	if old != null:
		old.free()
	var t := PanelContainer.new()
	t.name = "Toast"
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.add_theme_stylebox_override("panel", UiKit.style(UiKit.TEXT, UiKit.GAP, UiKit.RADIUS))
	var l := UiKit.lbl(text, UiKit.NAME, UiKit.BG, true)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	t.add_child(l)
	over.add_child(t)
	t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	over.get_tree().create_timer(1.6).timeout.connect(t.queue_free)


## One setting: its name with its choices at the right, or under it when they need the width, then
## what it does.
static func _row(title: String, node_name: String, options: Array, current: String, note: String,
		on_pick: Callable) -> VBoxContainer:
	var grid := UiKit.choice_grid(node_name, options, current, options.size(), on_pick)
	var widest := 0.0
	for o in options:
		widest = maxf(widest, UiKit.BOLD.get_string_size(str(o[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(UiKit.CHOICE)).x)
	for b in grid.get_children():
		(b as Control).custom_minimum_size.x = ceilf(widest) + UiKit.Space.APART
	var top := HFlowContainer.new()
	top.add_theme_constant_override("h_separation", UiKit.Space.PAD)
	top.add_theme_constant_override("v_separation", UiKit.Space.TIGHT)
	var what := UiKit.line(title, UiKit.BODY, UiKit.TEXT, true)
	what.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(what)
	# Beside the name the choices keep to their words; on a line of their own they fill it.
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_stretch_ratio = 0.001
	top.add_child(grid)
	var one := UiKit.vbox(UiKit.Space.CLOSE)
	one.add_child(top)
	var does := _note(note)
	does.name = node_name + "Note"
	one.add_child(does)
	return one


## The 3D grounds a build fetches one by one (GroundPacks): how many are on this device, and a
## button that fetches the rest now, so a match never waits for its ground. Only in a build
## that fetches its grounds, and not on the Web, where the browser keeps just the latest few (null).
static func _grounds() -> VBoxContainer:
	var listed: Dictionary = GroundPacks.manifest().get("packs", {})
	if listed.is_empty() or OS.has_feature("web"):
		return null
	var box := UiKit.vbox(UiKit.Space.CLOSE)
	box.name = "SettingsGrounds"
	box.add_child(UiKit.lbl("3D grounds", UiKit.BODY, UiKit.TEXT, true))
	var status := _note("")
	status.name = "GroundsStatus"
	box.add_child(status)
	var get_all := UiKit.btn("", UiKit.BODY)
	get_all.name = "GroundsDownloadAll"
	get_all.custom_minimum_size = Vector2(0, 48)
	box.add_child(get_all)
	var state := {"packs": null}
	var refresh := func():
		var left := GroundPacks.missing()
		var mb := 0
		for slug in left:
			mb += GroundPacks.size_mb(slug)
		if state["packs"] == null:
			status.text = "%d of %d grounds are on this phone. A ground downloads the first time you play there." % [
					listed.size() - left.size(), listed.size()]
			get_all.text = "Download every ground (%d MB)" % mb
			get_all.visible = not left.is_empty()
	refresh.call()
	get_all.pressed.connect(func():
		if state["packs"] != null:
			(state["packs"] as GroundPacks).cancel()
			(state["packs"] as GroundPacks).queue_free()
			state["packs"] = null
			refresh.call()
			return
		var left := GroundPacks.missing()
		if left.is_empty():
			return
		var packs := GroundPacks.new()
		packs.name = "GroundsFetch"
		box.add_child(packs)
		state["packs"] = packs
		get_all.text = "Stop"
		var queue := Array(left)
		packs.progress.connect(func(slug: String, done: int, total: int):
			status.text = "Downloading %s: %d of %d MB. %d grounds to go." % [GroundModels.ground_name(slug),
					done / 1000000, total / 1000000, queue.size()])
		packs.finished.connect(func(_slug: String, ok: bool, why: String):
			if state["packs"] != packs:
				return
			if not ok:
				packs.queue_free()
				state["packs"] = null
				refresh.call()
				status.text = why + " Try again when you're online."
				return
			if queue.is_empty():
				packs.queue_free()
				state["packs"] = null
				refresh.call()
				return
			packs.fetch(str(queue.pop_front())))
		packs.fetch(str(queue.pop_front())))
	return box


## Volume (row 98): one slider for every sound - music, the crowd and button
## sounds - between its name and its level.
static func _volume_row() -> VBoxContainer:
	var row := UiKit.hbox(UiKit.Space.PAD)
	var title := UiKit.line("Volume", UiKit.BODY, UiKit.TEXT, true)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(title)
	var s := HSlider.new()
	s.name = "SettingsVolume"
	s.min_value = 0
	s.max_value = 100
	s.step = 5
	s.value = GameState.volume()
	s.custom_minimum_size = Vector2(120, 44)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.focus_mode = Control.FOCUS_NONE
	_paint_slider(s)
	row.add_child(s)
	var pct := UiKit.line("%d%%" % GameState.volume(), UiKit.BODY, UiKit.TEXT, true)
	pct.name = "SettingsVolumeValue"
	# Wide enough for "100%", so the slider never nudges as the thumb moves.
	pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pct.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pct.custom_minimum_size.x = ceilf(UiKit.BOLD.get_string_size("100%", HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(UiKit.BODY)).x)
	row.add_child(pct)
	s.value_changed.connect(func(x: float):
		pct.text = "%d%%" % int(x)
		GameState.set_volume(int(x)))
	var one := UiKit.vbox(0)
	one.add_child(row)
	one.add_child(_note("Music, the crowd and button sounds, all together."))
	return one


## The slider in the sheet's own terms: a thin dark track, the filled part in
## your club's ink as the game's other bars are, a round thumb big enough for
## a thumb.
static func _paint_slider(s: HSlider) -> void:
	var track := UiKit.style(UiKit.INK, UiKit.Space.TIGHT, 2)
	track.set_border_width_all(0)
	var fill := UiKit.style(UiKit.label_ink(), UiKit.Space.TIGHT, 2)
	fill.set_border_width_all(0)
	s.add_theme_stylebox_override("slider", track)
	s.add_theme_stylebox_override("grabber_area", fill)
	s.add_theme_stylebox_override("grabber_area_highlight", fill)
	var dot := _dot(26, UiKit.TEXT)
	s.add_theme_icon_override("grabber", dot)
	s.add_theme_icon_override("grabber_highlight", dot)
	s.add_theme_icon_override("grabber_disabled", dot)


## A round dot texture d pixels across in colour c, its edge softened.
static func _dot(d: int, c: Color) -> ImageTexture:
	var img := Image.create(d, d, false, Image.FORMAT_RGBA8)
	var r := d / 2.0
	for y in d:
		for x in d:
			var dist := Vector2(x + 0.5 - r, y + 0.5 - r).length()
			img.set_pixel(x, y, Color(c, clampf(r - dist, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)


## What a backup is for, and what happens to the career that a backup or an earlier save replaces.
const BACKUP_INFO := "Back up writes your career to a file you keep. Use it to move devices or keep the career safe. Loading a backup or an earlier save keeps the career it replaces in the list below. You can go back to it."


## Backups and earlier saves (row 57): write the career to a file the coach keeps, load one back,
## or go back to one of the last few saves. Loading or restoring keeps the career it replaces as an
## earlier save, so each can be undone from the same list. The backup, then the earlier saves when
## there are any, what becomes of the career replaced said over them.
static func _saves(overlay: Control, host: Control) -> Array:
	var box := UiKit.vbox(UiKit.GAP)
	box.name = "SettingsSaves"
	var status := UiKit.lbl("", UiKit.BODY, UiKit.TEXT, true)
	status.name = "SavesStatus"
	status.visible = false
	var say := func(text: String, bad: bool):
		status.text = text
		status.add_theme_color_override("font_color", UiKit.BAD if bad else UiKit.GOOD)
		status.visible = text != ""
	# Mid-match the career cannot change under the match.
	var locked := not GameState.pending_match.is_empty()
	var backup_btn := UiKit.btn("Back up career", UiKit.BODY)
	backup_btn.name = "SavesExport"
	backup_btn.disabled = locked or not (GameState.has_career() or GameState.has_saved_career())
	backup_btn.pressed.connect(func():
		var bytes := GameState.export_career()
		if bytes.is_empty():
			say.call("There is no saved career to back up yet.", true)
			return
		SaveFiles.save_to_device(host, bytes, GameState.export_file_name(), func(ok: bool):
			say.call("Backed up." if ok else "The backup could not be written there.", not ok)))
	var import_btn := UiKit.btn("Load a backup", UiKit.BODY)
	import_btn.name = "SavesImport"
	import_btn.disabled = locked
	import_btn.pressed.connect(func():
		SaveFiles.pick_from_device(host, func(bytes: PackedByteArray):
			var why := GameState.import_career(bytes)
			if why != "":
				say.call(why, true)
				return
			_open_saved(overlay, say)))
	box.add_child(_pair(backup_btn, import_btn))
	box.add_child(status)
	# What a backup is for stands under its keys; what becomes of the career replaced, over the list it goes to.
	var then := BACKUP_INFO.find("Loading")
	box.add_child(_note(BACKUP_INFO.left(then).strip_edges()))
	var earlier := GameState.saved_career_history()
	if earlier.is_empty():
		return [box]
	var list := UiKit.vbox(UiKit.Space.CLOSE)
	list.name = "EarlierSaves"
	list.add_child(UiKit.section("Earlier saves"))
	list.add_child(_note(BACKUP_INFO.substr(then)))
	for meta in earlier:
		var slot := int(meta["slot"])
		list.add_child(_earlier_save(meta, locked, _row_w(host), func():
			if not GameState.restore_saved_career(slot):
				say.call("That save could not be read. Your career is unchanged.", true)
				return
			_open_saved(overlay, say)))
	return [box, list]


## One earlier save on a card `row_w` wide: its club's guernsey, whose it is, the round it was at and
## when it was written, and the way back to it.
static func _earlier_save(meta: Dictionary, locked: bool, row_w: float, restore: Callable) -> PanelContainer:
	var code := str(meta.get("club", ""))
	var known := not GameDB.club(code).is_empty()
	var card := PanelContainer.new()
	card.name = "EarlierSave%d" % int(meta["slot"])
	var face := UiKit.card_box(UiKit.club_ink(code, UiKit.PANEL_ALT) if known else UiKit.MUTED, UiKit.Space.CLOSE)
	card.add_theme_stylebox_override("panel", face)
	var row := UiKit.hbox(UiKit.Space.ROOM)
	card.add_child(row)
	var go := UiKit.btn("Restore", UiKit.BODY)
	go.name = "Restore"
	go.custom_minimum_size = Vector2(0, 44)
	go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	go.disabled = locked
	go.pressed.connect(restore)
	# What the card's air, the guernsey and the way back leave for the words.
	var room := row_w - face.get_minimum_size().x - 40.0 - 2.0 * UiKit.Space.ROOM - 2.0 * UiKit.GAP \
			- ceilf(UiKit.BOLD.get_string_size(go.text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(UiKit.BODY)).x)
	if known:
		var worn := UiKit.club_marker(code, 40.0)
		worn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(worn)
	var words := UiKit.vbox(UiKit.Space.SLIM)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(words)
	words.add_child(UiKit.lbl(str(meta.get("club_name", "")), UiKit.BODY, UiKit.TEXT, true))
	# Where it was at and when it was written, in one line where they fit, else a line each; a date too long
	# for its line goes on under itself.
	var line := HFlowContainer.new()
	line.add_theme_constant_override("h_separation", UiKit.Space.COLUMN)
	line.add_theme_constant_override("v_separation", UiKit.Space.SLIM)
	words.add_child(line)
	for said in [_save_at(meta), saved_words(str(meta.get("saved_at", "")))]:
		if said != "":
			var l := UiKit.lbl(said, UiKit.SECONDARY)
			l.custom_minimum_size.x = minf(room, ceilf(UiKit.FONT.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1,
					UiKit.px(UiKit.SECONDARY)).x) + 1.0)
			line.add_child(l)
	row.add_child(go)
	return card


## The season and the round a save was at: "2027 · Round 6".
static func _save_at(meta: Dictionary) -> String:
	var bits: PackedStringArray = []
	# A season read back from a file comes as 2027.0.
	if int(meta.get("year", 0)) > 0:
		bits.append(str(int(meta["year"])))
	if str(meta.get("stage", "")) != "":
		bits.append(str(meta["stage"]))
	return " · ".join(bits)


## The months as a save's date names them.
const MONTHS := ["January", "February", "March", "April", "May", "June", "July", "August", "September",
		"October", "November", "December"]


## When a save was written, in words: "Saved today, 8:14 pm" or "Saved 5 November, 2:02 pm", with the
## year once it is another one. `at` is the save's own stamp; "" when it cannot be read.
static func saved_words(at: String) -> String:
	if at.length() < 16:
		return ""
	var hour := int(at.substr(11, 2))
	var time := "%d:%s %s" % [(hour + 11) % 12 + 1, at.substr(14, 2), "am" if hour < 12 else "pm"]
	var now := Time.get_datetime_string_from_system()
	if at.substr(0, 10) == now.substr(0, 10):
		return "Saved today, " + time
	var year := "" if at.substr(0, 4) == now.substr(0, 4) else " " + at.substr(0, 4)
	return "Saved %d %s%s, %s" % [int(at.substr(8, 2)), MONTHS[clampi(int(at.substr(5, 2)) - 1, 0, 11)], year, time]


## The save on disk is now the one chosen: open it where it stands.
static func _open_saved(overlay: Control, say: Callable) -> void:
	if not GameState.load_career():
		say.call(GameState.SAVE_UNREADABLE, true)
		return
	if is_instance_valid(overlay):
		overlay.queue_free()
	Router.go_once(GameState.resume_screen())
