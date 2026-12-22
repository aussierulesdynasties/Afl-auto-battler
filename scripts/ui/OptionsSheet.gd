class_name OptionsSheet
extends RefCounted
## Settings, from the main menu and from the hub's top bar: display and flow
## preferences apply at once; career actions keep destructive changes behind
## an explicit confirmation.

## The line under Copy report.
const REPORT_INFO := "Copies the build, the round, this screen and the last 20 lines of the match feed. Paste it into a message. Nothing is sent from the game."
## The line under Text size.
const TEXT_SIZE_INFO := "Makes the game's words bigger."
## The match speeds offered: key and label.
const SPEED_OPTIONS :=[["1", "1x"], ["2", "2x"], ["4", "4x"], ["8", "8x"]]


## Opens the sheet over `host`. `in_career` adds Main menu and Delete this
## career. Returns the overlay (free it to close).
static func open(host: Control, in_career: bool, quit := false) -> Control:
	var box := UiKit.modal_box(host, 440.0, 0.0)
	var overlay: Control = box["overlay"]
	overlay.name = "Settings"
	UiKit.close_on_outside_tap(box)
	var v: VBoxContainer = box["body"]
	v.add_theme_constant_override("separation", UiKit.Space.CLOSE)
	v.add_child(UiKit.heading("Settings", UiKit.H1))

	_row(v, "Text size", "SettingsTextSize", UiKit.TEXT_SIZES, GameState.text_size(), TEXT_SIZE_INFO,
			func(k):
				if GameState.set_text_size(k):
					overlay.queue_free()
					host.get_tree().call_deferred("reload_current_scene"))
	_row(v, "Mute", "SettingsMuteSounds", [["off", "Off"], ["on", "On"]],
			"on" if GameState.sounds_muted() else "off",
			"Silences all music and sound. Matches tell you the same either way.",
			func(k): GameState.set_sounds_muted(k == "on"))
	_volume_row(v)
	if Feel.phone():
		_row(v, "Vibration", "SettingsVibration", [["on", "On"], ["off", "Off"]],
				"on" if GameState.haptics_on() else "off",
				"A light buzz when you press a button. A firmer one when a result lands.",
				func(k): GameState.set_haptics_on(k == "on"))
	_row(v, "Ask before Sim the week", "SettingsSimConfirm", [["on", "On"], ["off", "Off"]],
			"on" if GameState.confirm_sim_round() else "off",
			"Sim the week and Sim to Round 1 play our match without you. With this on, they ask first.",
			func(k): GameState.set_confirm_sim_round(k == "on"))
	_row(v, "Match speed", "SettingsSpeed", SPEED_OPTIONS,
			str(int(GameState.match_speed())), "How fast a match you watch starts. You can change it during the game.",
			func(k): GameState.set_match_speed(float(k)))
	if ScreenLayout.is_desktop():
		var sizes := []
		for row in ScreenLayout.SCREEN_SIZES:
			sizes.append([row[0], row[1]])
		_row(v, "Screen size", "SettingsScreenSize", sizes, GameState.screen_size(),
				"Everything bigger, for a big screen across the room. TV suits a television from the couch.",
				func(k): GameState.set_screen_size(k))
		_row(v, "Display", "SettingsFullscreen", [["on", "Fullscreen"], ["off", "Window"]],
				"on" if GameState.fullscreen() else "off",
				"Fullscreen fills the screen with no border. Window opens maximised. Alt+Enter switches.",
				func(k): GameState.set_fullscreen(k == "on"))
	_row(v, "Tutorials", "SettingsTutorials", [["on", "On"], ["off", "Off"]],
			"on" if GameState.tutorials_on() else "off",
			"A short note the first time you open each screen. Off stops them opening by themselves. Notes you have read don't come back.",
			func(k): GameState.set_tutorials_on(k == "on"))
	_row(v, "Battery saver", "SettingsBatterySaver", [["off", "Off"], ["on", "On"]],
			"on" if GameState.battery_saver() else "off",
			"Draws 30 frames a second instead of 60. Uses less battery. Matches and scenes play the same, a little less smoothly.",
			func(k): GameState.set_battery_saver(k == "on"))
	_row(v, "Screen shake", "SettingsScreenShake", [["on", "On"], ["off", "Off"]],
			"on" if GameState.screen_shake_on() else "off",
			"A small, short shake of the oval when a goal is scored. Off keeps the screen still.",
			func(k): GameState.set_screen_shake_on(k == "on"))
	_row(v, "Reduced motion", "SettingsReducedMotion", [["off", "Off"], ["on", "On"]],
			"on" if GameState.reduced_motion() else "off",
			"On keeps the screen still: no fades, counting numbers, pulses, moving backgrounds or shake. Everything shows the same.",
			func(k): GameState.set_reduced_motion(k == "on"))
	_row(v, "Vignettes", "SettingsVignettes", [["on", "On"], ["off", "Off"]],
			"on" if GameState.vignettes_on() else "off",
			"The match-day scenes: the banner, the centre ball-up, replays, the press conference and the awards. Off skips the scenes. Every call and result stays the same.",
			func(k): GameState.set_vignettes_on(k == "on"))
	if GameState.three_d_in_build():
		_row(v, "Match view", "SettingsMatchFigures",
				[["tokens", "Tokens"], ["figures", "Figures"], ["3d", "3D oval"]],
				"3d" if GameState.match_3d_on() else ("figures" if GameState.match_figures_on() else "tokens"),
				"Figures draws the six players nearest the ball as small footballers on the oval. 3D oval plays the match on a 3D ground, every player a footballer. Prototypes for judging on a phone. The match plays the same either way.",
				func(k):
					GameState.set_match_figures_on(k == "figures")
					GameState.set_match_3d_on(k == "3d"))
		_row(v, "Graphics", "SettingsGraphics",
				[["low", "Low"], ["medium", "Medium"], ["high", "High"]], GameState.graphics_quality(),
				"How much detail the 3D oval draws. Low keeps a weaker phone smooth: fewer shadows, every supporter a flat card. The match plays the same.",
				func(k): GameState.set_graphics_quality(k))
		_grounds(v)
	else:
		# A build without the 3D view (the itch builds until 3D 1.0): tokens or figures only.
		_row(v, "Match view", "SettingsMatchFigures", [["tokens", "Tokens"], ["figures", "Figures"]],
				"figures" if GameState.match_figures_on() else "tokens",
				"Figures draws the six players nearest the ball as small footballers on the oval. The match plays the same either way.",
				func(k): GameState.set_match_figures_on(k == "figures"))

	_saves(v, overlay, host)

	if in_career:
		v.add_child(UiKit.spacer(UiKit.GAP))
		v.add_child(UiKit.rule())
		var menu := UiKit.btn("Main menu", UiKit.NAME)
		menu.name = "OptionsMainMenu"
		menu.custom_minimum_size = Vector2(0, 44)
		menu.pressed.connect(func():
			overlay.queue_free()
			Router.to_main_menu())
		v.add_child(menu)
		var fresh := UiKit.btn("New career", UiKit.NAME)
		fresh.name = "OptionsNewCareer"
		fresh.custom_minimum_size = Vector2(0, 44)
		fresh.tooltip_text = "Your current save is kept until you confirm the new career."
		fresh.pressed.connect(func():
			overlay.queue_free()
			Router.to_new_career_setup())
		v.add_child(fresh)
		var confirm := UiKit.vbox(UiKit.Space.CLOSE)
		confirm.name = "DeleteConfirm"
		confirm.visible = false
		var del := UiKit.danger_btn("Delete this career", UiKit.NAME)
		del.name = "OptionsDelete"
		del.custom_minimum_size = Vector2(0, 44)
		del.pressed.connect(func():
			del.visible = false
			confirm.visible = true)
		v.add_child(del)
		var warn := UiKit.lbl("This deletes your saved career for good. It cannot be undone.",
				UiKit.BODY, UiKit.BAD)
		warn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		confirm.add_child(warn)
		var row := UiKit.hbox(UiKit.GAP)
		var keep := UiKit.btn("Keep it", UiKit.NAME)
		keep.name = "OptionsDeleteCancel"
		keep.custom_minimum_size = Vector2(0, 44)
		keep.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		keep.pressed.connect(func():
			confirm.visible = false
			del.visible = true)
		row.add_child(keep)
		var go := UiKit.btn("Delete career", UiKit.NAME, true)
		go.name = "OptionsDeleteConfirm"
		go.custom_minimum_size = Vector2(0, 44)
		go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		go.pressed.connect(func():
			overlay.queue_free()
			GameState.delete_saved_career()
			GameState.reset()
			Router.to_main_menu(false))
		row.add_child(go)
		confirm.add_child(row)
		v.add_child(confirm)

	if in_career:
		# Read-only: the two dials are chosen at New career and kept with the career.
		v.add_child(UiKit.spacer(UiKit.GAP))
		var dials := UiKit.detail(GameState.career_dials_line())
		dials.name = "OptionsCareerDials"
		v.add_child(dials)

	_report(v, host)

	v.add_child(UiKit.spacer(UiKit.GAP))
	var ver := UiKit.lbl("Version %s" % BuildInfo.label(),
			UiKit.SMALL, UiKit.MUTED)
	ver.name = "OptionsVersion"
	v.add_child(ver)

	var done := UiKit.btn("Done", UiKit.NAME, true)
	done.name = "SettingsDone"
	done.custom_minimum_size = Vector2(0, 44)
	done.pressed.connect(func(): overlay.queue_free())
	box["footer"].add_child(done)
	if quit and not OS.has_feature("web"):
		var q := UiKit.btn("Quit game", UiKit.NAME)
		q.name = "QuitGame"
		q.pressed.connect(func(): host.get_tree().quit())
		box["footer"].add_child(q)
	return overlay


## Report a problem (T3.R43): one tap copies a note for the developer (build,
## seed, round, screen, the last twenty match-feed lines). Nothing is sent.
static func _report(v: VBoxContainer, host: Control) -> void:
	v.add_child(UiKit.spacer(UiKit.GAP))
	v.add_child(UiKit.rule())
	var b := UiKit.btn("Report a problem", UiKit.NAME)
	b.name = "ReportProblem"
	b.custom_minimum_size = Vector2(0, 44)
	b.pressed.connect(func():
		var screen := Router.current()
		if screen == "":
			screen = str(host.name)
		ProblemReport.copy(screen)
		_toast(b, "Copied"))
	v.add_child(b)
	var note := UiKit.lbl(REPORT_INFO, UiKit.SMALL, UiKit.MUTED)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(note)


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
	over.get_tree().create_timer(1.6).timeout.connect(func():
		if is_instance_valid(t):
			t.queue_free())


## A labelled row of choices, the current one outlined, with its one-line
## explanation under it.
static func _row(v: VBoxContainer, title: String, node_name: String, options: Array,
		current: String, note: String, on_pick: Callable) -> void:
	v.add_child(UiKit.spacer(UiKit.Space.TIGHT))
	v.add_child(UiKit.lbl(title, UiKit.BODY, UiKit.TEXT, true))
	v.add_child(UiKit.choice_grid(node_name, options, current, options.size(), on_pick))
	var l := UiKit.lbl(note, UiKit.SMALL, UiKit.MUTED)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(l)


## The 3D grounds a build fetches one by one (GroundPacks): how many are on this device, and a
## button that fetches the rest now, so a match never waits for its ground. Only in a build
## that fetches its grounds, and not on the Web, where the browser keeps just the latest few.
static func _grounds(v: VBoxContainer) -> void:
	var listed: Dictionary = GroundPacks.manifest().get("packs", {})
	if listed.is_empty() or OS.has_feature("web"):
		return
	var box := UiKit.vbox(UiKit.Space.CLOSE)
	box.name = "SettingsGrounds"
	v.add_child(UiKit.spacer(UiKit.Space.TIGHT))
	box.add_child(UiKit.lbl("3D grounds", UiKit.BODY, UiKit.TEXT, true))
	var status := UiKit.lbl("", UiKit.SMALL, UiKit.MUTED)
	status.name = "GroundsStatus"
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(status)
	var get_all := UiKit.btn("", UiKit.NAME)
	get_all.name = "GroundsDownloadAll"
	get_all.custom_minimum_size = Vector2(0, 44)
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
	v.add_child(box)


## Volume (row 98): one slider for every sound - music, the crowd and button
## sounds - with the level written beside its name.
static func _volume_row(v: VBoxContainer) -> void:
	v.add_child(UiKit.spacer(UiKit.Space.TIGHT))
	var head := UiKit.hbox(UiKit.GAP)
	var title := UiKit.lbl("Volume", UiKit.BODY, UiKit.TEXT, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var pct := UiKit.lbl("%d%%" % GameState.volume(), UiKit.BODY, UiKit.TEXT, true)
	pct.name = "SettingsVolumeValue"
	# One line, right-aligned and wide enough for "100%", so the number never
	# wraps a digit per line or nudges as the thumb moves.
	pct.autowrap_mode = TextServer.AUTOWRAP_OFF
	pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pct.custom_minimum_size = Vector2(56, 0)
	head.add_child(pct)
	v.add_child(head)
	var s := HSlider.new()
	s.name = "SettingsVolume"
	s.min_value = 0
	s.max_value = 100
	s.step = 5
	s.value = GameState.volume()
	s.custom_minimum_size = Vector2(0, 44)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.focus_mode = Control.FOCUS_NONE
	_paint_slider(s)
	s.value_changed.connect(func(x: float):
		pct.text = "%d%%" % int(x)
		GameState.set_volume(int(x)))
	v.add_child(s)
	var l := UiKit.lbl("Music, the crowd and button sounds, all together.", UiKit.SMALL, UiKit.MUTED)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(l)


## The slider in the sheet's own terms: a thin track, the filled part in the
## text colour (as a chosen option is outlined), a round thumb big enough for
## a thumb.
static func _paint_slider(s: HSlider) -> void:
	var track := UiKit.style(UiKit.LINE, UiKit.Space.THIN, 3)
	track.set_border_width_all(0)
	var fill := UiKit.style(UiKit.TEXT, UiKit.Space.THIN, 3)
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


## Backups and earlier saves (row 57): write the career to a file the coach
## keeps, load one back, or go back to one of the last few saves. Loading or
## restoring keeps the career it replaces as an earlier save, so each can be
## undone from the same list.
const SAVES_INFO := "Back up writes your career to a file you keep. Use it to move devices or keep the career safe. Loading a backup or an earlier save keeps the career it replaces in the list below. You can go back to it."


## Adds the career saves section to v: its words, a status line, Back up career and Load a backup.
static func _saves(v: VBoxContainer, overlay: Control, host: Control) -> void:
	var box := UiKit.vbox(UiKit.Space.CLOSE)
	box.name = "SettingsSaves"
	v.add_child(UiKit.spacer(UiKit.GAP))
	v.add_child(UiKit.rule())
	box.add_child(UiKit.lbl("Your career saves", UiKit.NAME, UiKit.TEXT, true))
	var info := UiKit.detail(SAVES_INFO)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(info)
	var status := UiKit.lbl("", UiKit.BODY, UiKit.TEXT)
	status.name = "SavesStatus"
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.visible = false
	var say := func(text: String, bad: bool):
		status.text = text
		status.add_theme_color_override("font_color", UiKit.BAD if bad else UiKit.TEXT)
		status.visible = text != ""
	# Mid-match the career cannot change under the match.
	var locked := not GameState.pending_match.is_empty()
	var row := UiKit.hbox(UiKit.GAP)
	var backup_btn := UiKit.btn("Back up career", UiKit.NAME)
	backup_btn.name = "SavesExport"
	backup_btn.custom_minimum_size = Vector2(0, 44)
	backup_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	backup_btn.disabled = locked or not (GameState.has_career() or GameState.has_saved_career())
	backup_btn.pressed.connect(func():
		var bytes := GameState.export_career()
		if bytes.is_empty():
			say.call("There is no saved career to back up yet.", true)
			return
		SaveFiles.save_to_device(host, bytes, GameState.export_file_name(), func(ok: bool):
			say.call("Backed up." if ok else "The backup could not be written there.", not ok)))
	row.add_child(backup_btn)
	var import_btn := UiKit.btn("Load a backup", UiKit.NAME)
	import_btn.name = "SavesImport"
	import_btn.custom_minimum_size = Vector2(0, 44)
	import_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	import_btn.disabled = locked
	import_btn.pressed.connect(func():
		SaveFiles.pick_from_device(host, func(bytes: PackedByteArray):
			var why := GameState.import_career(bytes)
			if why != "":
				say.call(why, true)
				return
			_open_saved(overlay, say)))
	row.add_child(import_btn)
	box.add_child(row)
	var earlier := GameState.saved_career_history()
	if not earlier.is_empty():
		box.add_child(UiKit.lbl("Earlier saves", UiKit.BODY, UiKit.TEXT, true))
		for meta in earlier:
			var line := UiKit.hbox(UiKit.GAP)
			line.name = "EarlierSave%d" % int(meta["slot"])
			var what := UiKit.lbl(_save_line(meta), UiKit.BODY, UiKit.TEXT)
			what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			line.add_child(what)
			var go := UiKit.btn("Restore", UiKit.NAME)
			go.name = "Restore"
			go.custom_minimum_size = Vector2(110, 44)
			go.disabled = locked
			var slot := int(meta["slot"])
			go.pressed.connect(func():
				if not GameState.restore_saved_career(slot):
					say.call("That save could not be read. Your career is unchanged.", true)
					return
				_open_saved(overlay, say))
			line.add_child(go)
			box.add_child(line)
	box.add_child(status)
	v.add_child(box)


## "Fremantle · 2027 · Round 6 · saved 5 November, 2:02 pm"
static func _save_line(meta: Dictionary) -> String:
	var bits: PackedStringArray = []
	for k in ["club_name", "year", "stage"]:
		if str(meta.get(k, "")) != "":
			bits.append(str(meta[k]))
	var when := saved_words(str(meta.get("saved_at", "")))
	if when != "":
		bits.append("s" + when.substr(1))
	return "  ·  ".join(bits)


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
