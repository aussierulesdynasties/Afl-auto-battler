extends Control
## Coaching: the club from the coach's box. How we play (the standing game
## plan, each beside the list strength it runs on against this league, then
## how we win and how we get beaten), who is in and out of form,
## the list and the cap, the board, and the staff. Plain football first;
## the supporting number comes after it. Facts, never advice.

## The page's column.
var _root: VBoxContainer
## The open player or coach profile.
var _sheet: Control
## A short PC's page comes in two stages: "play" (How we play) or "club" (The club).
var _stage := "play"


## Back to the main menu with no season; otherwise builds the page over your club's backdrop and
## shows the first-visit intro when due.
func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if GameState.season == null:
		Router.replace("main")
		return
	# Your club's colour behind the page, as on the hub and match day
	# (director, 2026-10-10: every screen in the gameday style).
	add_child(ClubBackdrop.new().setup(GameState.my_club))
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	UiKit.apply_insets(margin, 12)
	add_child(margin)
	_root = UiKit.vbox(UiKit.Space.ROOM)
	margin.add_child(_root)
	get_viewport().size_changed.connect(_on_resize)
	_build()
	FirstVisitIntro.show_if_due.call_deferred(self, "coaching")


## Rebuilds the page for the new size, keeping the scroll places (not for a keyboard resize).
func _on_resize() -> void:
	if UiKit.keyboard_resize(self):
		return
	# A resize rebuilds the page: the player keeps their place on it.
	var places := UiKit.scroll_places(_root)
	_build()
	UiKit.restore_places(_root, places)


## Builds the page: staged on a short wide screen, three columns on a wide one, otherwise one
## scrolling column (how we play, form, sim orders, list and cap, board, staff).
func _build() -> void:
	if not is_inside_tree():
		return
	UiKit.clear(_root)
	_root.add_child(UiKit.top_bar("Coaching", true))
	if _wide() and _short_pc():
		_staged()
		return
	var body := UiKit.vbox(UiKit.SECTION)
	body.name = "CoachingBody"
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not _wide():
		body.add_child(_how_we_play())
		body.add_child(_form())
		body.add_child(_sim_orders())
		body.add_child(_list_and_cap())
		var b := _board()
		if b != null:
			body.add_child(b)
		body.add_child(_staff())
		_root.add_child(UiKit.scroll(body))
		return
	# A PC: the whole page on one screen in three columns, how we play, recent
	# games and the sim, then the club (director's pick C, 2026-11-26).
	var mid := UiKit.vbox(UiKit.SECTION)
	mid.add_child(_form())
	mid.add_child(_sim_orders())
	var right := UiKit.vbox(UiKit.SECTION)
	right.add_child(_list_and_cap())
	var board := _board()
	if board != null:
		right.add_child(board)
	right.add_child(_staff())
	var hw := _how_we_play()
	hw.size_flags_stretch_ratio = 1.3
	body.add_child(_columns([hw, mid, right]))
	_root.add_child(UiKit.scroll(body))


## A PC window under 640 units tall (960x540) can't hold the page in columns.
func _short_pc() -> bool:
	return UiKit.view_height(self) < 640.0


## A short PC: How we play | The club, each stage laid in columns so neither scrolls
## (director's pick C, B's two stages at 960x540).
func _staged() -> void:
	var tabs := UiKit.hbox(UiKit.Space.TIGHT)
	tabs.name = "CoachingStages"
	_root.add_child(tabs)
	for s in [["play", "How we play"], ["club", "The club"]]:
		var t := UiKit.tab(str(s[1]), _stage == str(s[0]))
		t.name = "Stage_" + str(s[0])
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.pressed.connect(func():
			_stage = str(s[0])
			_build())
		tabs.add_child(t)
	var body := UiKit.vbox(UiKit.SECTION)
	body.name = "CoachingBody"
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var parts: Array = []
	if _stage == "club":
		# The staff section has no room here: its button sits beside My list.
		var mid := UiKit.vbox(UiKit.SECTION)
		mid.add_child(_list_and_cap())
		mid.add_child(_sim_orders())
		parts = [_form(), mid]
		var board := _board()
		if board != null:
			parts.append(board)
	else:
		# The plans on the left; the rest of the list, the note and how we win and lose beside them.
		var rest := UiKit.vbox(UiKit.Space.CLOSE)
		var hw := _how_we_play(rest)
		hw.size_flags_stretch_ratio = 1.3
		parts = [hw, rest]
	body.add_child(_columns(parts))
	_root.add_child(UiKit.scroll(body))


## The parts side by side, each sharing the width.
func _columns(parts: Array) -> Control:
	var cols := HBoxContainer.new()
	cols.name = "CoachingColumns"
	cols.add_theme_constant_override("separation", UiKit.Space.APART)
	for part in parts:
		(part as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cols.add_child(part)
	return cols


## "When I sim the week" (row T3.R43, P-66): the lines the assistant follows
## when you sim, as they stand, and the way into the sheet that sets them.
func _sim_orders() -> Control:
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.name = "SimOrdersSection"
	v.add_child(_head("When I sim the week"))
	var lines := SimOrdersSheet.summary()
	for i in range(lines.size()):
		var l := _wrapped(str(lines[i]), UiKit.SMALL, UiKit.TEXT)
		l.name = "SimOrderLine_%d" % i
		v.add_child(l)
	# The same button as My list under it: across a phone, sized on a PC.
	var open := UiKit.btn("Set the lines", UiKit.BODY)
	open.name = "SimOrdersOpen"
	open.custom_minimum_size = Vector2(0, 48)
	if _wide():
		open.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		open.custom_minimum_size.x = 180
	open.pressed.connect(func() -> void:
		SimOrdersSheet.open(self, func() -> void:
			if is_instance_valid(self) and is_inside_tree() and not is_queued_for_deletion():
				_build()))
	v.add_child(open)
	return v


## True under 560 px wide.
func _narrow() -> bool:
	return UiKit.view_width(self) < 560.0


## True on a wide or tall screen.
func _wide() -> bool:
	var w := UiKit.view_width(self)
	return ScreenLayout.roomy(w, UiKit.view_height(self))


## A section's heading with a 2 px rule of the club's colour above it, so the
## sections of this screen are told apart (director, 2026-10-13, readability).
## A black-and-white club (team_colour is the red accent) or a red or orange
## one (it would read as BAD or the primary action) gets a quiet TEXT rule.
func _head(text: String) -> Control:
	var v := UiKit.vbox(UiKit.Space.SNUG)
	var rule := ColorRect.new()
	rule.name = "SectionRule"
	rule.custom_minimum_size = Vector2(0, 2)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var col := UiKit.team_colour()
	var warm := col == UiKit.ACCENT or col.h < 0.09 or col.h > 0.96
	rule.color = Color(UiKit.TEXT, 0.6) if warm else col
	v.add_child(rule)
	v.add_child(UiKit.section(text))
	return v


## A word-wrapped label (TEXT unless a colour is given).
func _wrapped(text: String, fs := UiKit.BODY, col := UiKit.AUTO_COLOUR) -> Label:
	if col == UiKit.AUTO_COLOUR:
		col = UiKit.TEXT
	var l := UiKit.lbl(text, fs, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


# ---------------------------------------------------------------------------
# List profile: six strengths, a word each, against this league. Each game
# plan runs on one of them (director, 2026-10-09: "each strength profile
# marries to a gameplan"), so the plans carry their strength's word; the two
# that no plan runs on are listed under them. A tap on one says what it is
# and who leads it. Nothing says which plan to pick: facts, never advice.
# ---------------------------------------------------------------------------
## A list strength's row, its name and word against this league; a tap shows what it means and
## who leads it.
func _profile_row(row: Dictionary, ground: Array) -> Control:
	var dim := str(row["dim"])
	var box := UiKit.vbox(UiKit.Space.SLIM)
	var b := Button.new()
	b.name = "Profile_%s" % dim
	b.flat = true
	b.custom_minimum_size.y = 44
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	for state in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var h := UiKit.hbox(UiKit.GAP)
	b.add_child(h)
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var name_l := UiKit.line(str(row["label"]), UiKit.BODY, UiKit.TEXT)
	name_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(name_l)
	var word := UiKit.line(str(row["word"]), UiKit.BODY, UiKit.TEXT, true)
	UiKit.near_figure(name_l, word, 190.0)
	word.name = "Word"
	word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(word)
	var pad := Control.new()
	pad.custom_minimum_size.x = 10    # clear of the scroll bar
	h.add_child(pad)
	for n in h.find_children("*", "Control", true, false) + [h]:
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(b)
	var names := PackedStringArray()
	for p in ListProfile.leaders(ground, dim):
		names.append(GameDB.player_display_name(p))
	var detail := _wrapped("%s Leading it: %s." % [str(ListProfile.MEANS[dim]), ", ".join(names)],
			UiKit.SMALL, UiKit.MUTED)
	detail.name = "Detail"
	detail.visible = false
	box.add_child(detail)
	b.pressed.connect(func(): detail.visible = not detail.visible)
	return box


## The line over the game plans saying each has a trade-off.
const TRADE_OFF_LINE := "Each plan buys an edge and gives something up. The note below says which."


# ---------------------------------------------------------------------------
# How we play
# ---------------------------------------------------------------------------
## `beside`: a short PC's How we play stage, whose tab names it; the strengths no
## plan runs on and everything after them go in that column.
func _how_we_play(beside: VBoxContainer = null) -> Control:
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.name = "HowWePlay"
	if beside == null:
		v.add_child(_head("How we play"))
	v.add_child(_wrapped("Each plan runs on one of our list's strengths. That is our side as picked, against every list in the league.",
			UiKit.SMALL, UiKit.MUTED))
	# What it costs and what it buys, in one line (P-63).
	var trade := _wrapped(TRADE_OFF_LINE, UiKit.SMALL, UiKit.TEXT)
	trade.name = "PlanTradeOff"
	v.add_child(trade)
	var ground: Array = GameState.my_squad().ground
	var profile := GameState.list_profile()
	# The plan sized for your side as picked, coaches and all (M1).
	var sized_sq := GameState.my_coached_squad()
	var note := _wrapped(CoachReport.plan_summary(GameState.club_plan, sized_sq), UiKit.SMALL, UiKit.TEXT)
	note.name = "PlanNote"
	# His own players, so each name wears the club's ink (NameInk).
	var mine := NameInk.from_squads([GameState.my_list], [GameState.my_club])
	var fit := NameInk.rich(UiKit.SMALL, UiKit.TEXT)
	fit.name = "PlanFit"
	var fit_text := GameState.plan_fit_line(ground, GameState.club_plan)
	NameInk.set_line(fit, fit_text, mine)
	fit.visible = fit_text != ""
	v.add_child(PlanTiles.grid(2 if _narrow() else 3, ground, profile, func(k: String):
		note.text = CoachReport.plan_summary(k, sized_sq)
		var t := GameState.plan_fit_line(ground, k)
		NameInk.set_line(fit, t, mine)
		fit.visible = t != ""))
	# The strengths no plan runs on, as before: a word each, a tap for who leads it.
	var rest := UiKit.vbox(0)
	rest.name = "ListProfile"
	rest.add_child(UiKit.spacer(UiKit.Space.TIGHT))
	rest.add_child(UiKit.lbl("Also on our list", UiKit.SMALL, UiKit.TEXT, true))
	for row in profile:
		if not PlanTiles.PLAN_STRENGTH.values().has(str(row["dim"])):
			rest.add_child(_profile_row(row, ground))
	var out: VBoxContainer = v if beside == null else beside
	out.add_child(rest)
	out.add_child(note)
	out.add_child(fit)
	out.add_child(_wrapped("Every match starts on this plan. Change it at any break.",
			UiKit.SMALL, UiKit.MUTED))

	var style := GameState.how_we_play()
	if int(style["games"]) < 3:
		out.add_child(UiKit.spacer(UiKit.Space.TIGHT))
		out.add_child(_wrapped("After three games, how we win and get beaten shows here.",
				UiKit.BODY, UiKit.MUTED))
		return v
	for part in [["How we win", "win", "WinLine"], ["How we get beaten", "beaten", "BeatenLine"]]:
		var lines: Array = style[part[1]]
		out.add_child(UiKit.spacer(UiKit.Space.TIGHT))
		out.add_child(UiKit.lbl(str(part[0]), UiKit.BODY, UiKit.TEXT, true))
		if lines.is_empty():
			var quiet := _wrapped(_quiet_line(str(part[1]), int(style["games"])), UiKit.BODY, UiKit.MUTED)
			quiet.name = "%sNone" % part[2]
			out.add_child(quiet)
		for i in range(lines.size()):
			var l := _wrapped(str(lines[i]))
			l.name = "%s_%d" % [part[2], i]
			out.add_child(l)
	return v


# ---------------------------------------------------------------------------
# Form
# ---------------------------------------------------------------------------
## The Recent games section: who is in good and poor form, or that nobody stands out.
func _form() -> Control:
	var v := UiKit.vbox(UiKit.Space.TIGHT)
	v.name = "Form"
	v.add_child(_head("Recent games"))
	var form := GameState.player_form()
	if (form["hot"] as Array).is_empty() and (form["cold"] as Array).is_empty():
		v.add_child(_wrapped("Nobody is playing well above or below their usual level.",
				UiKit.BODY, UiKit.MUTED))
		return v
	# Who is in and out of form, by name. The comparison (last three games
	# against the season, GameState.player_form) stays behind the words.
	for part in [["In good form", "hot"], ["In poor form", "cold"]]:
		var rows: Array = form[part[1]]
		if rows.is_empty():
			continue
		var head := UiKit.lbl(str(part[0]), UiKit.BODY, UiKit.GOOD if part[1] == "hot" else UiKit.BAD, true)
		head.name = "FormHead_%s" % part[1]
		v.add_child(head)
		for row in rows:
			v.add_child(_form_row(row, str(part[1])))
		v.add_child(UiKit.spacer(UiKit.Space.TIGHT))
	return v


## A player's name as a flat button that opens his profile.
func _form_row(row: Dictionary, kind: String) -> Control:
	var p := GameState.list_player(str(row["id"]))
	var b := Button.new()
	b.name = "Form_%s_%s" % [kind, str(row["id"])]
	b.flat = true
	b.custom_minimum_size.y = 44
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	for state in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var name_l := UiKit.ellipsis(GameDB.player_display_name(p), UiKit.BODY, UiKit.TEXT, true)
	name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	b.add_child(name_l)
	name_l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.pressed.connect(func(): _sheet = PlayerSheet.open(self, p, func(): _sheet = null))
	return b


## An empty How we win / How we get beaten. Early on that is "yet"; once
## half a season is in, nothing standing out is the answer, not a wait.
static func _quiet_line(part: String, games: int) -> String:
	if games < SETTLED_GAMES:
		return "Nothing stands out yet."
	if part == "beaten":
		return "No part of our game is costing us regularly."
	return "No one part of our game stands above the league."


## Games played before an empty How we win or How we get beaten stops saying "yet".
const SETTLED_GAMES := 10


# ---------------------------------------------------------------------------
# List and cap
# ---------------------------------------------------------------------------
## The List and cap section: list size, payroll against the cap and room, any pay cut note, and
## My list (beside Staff on a short wide screen).
func _list_and_cap() -> Control:
	var v := UiKit.vbox(UiKit.Space.TIGHT)
	v.name = "ListAndCap"
	v.add_child(_head("List and cap"))
	var line := "%d players on the list" % GameState.my_list.size()
	if GameState.salary_cap > 0:
		var room := GameState.cap_room()
		line += "  ·  %s of the %s salary cap  ·  %s" % [Contracts.money(GameState.my_payroll()), Contracts.money(GameState.cap_for(GameState.my_club)),
				("%s under the cap" % Contracts.money(room)) if room >= 0 else ("%s over the cap" % Contracts.money(-room))]
	var l := _wrapped(line)
	l.name = "CapLine"
	v.add_child(l)
	var cut := Contracts.pay_cut_note(Contracts.money_year)
	if cut != "":
		var n := _wrapped(cut, UiKit.SECONDARY)
		n.name = "PayCutNote"
		v.add_child(n)
	var b := UiKit.btn("My list", UiKit.BODY)
	b.name = "OpenList"
	b.custom_minimum_size = Vector2(0, 44)
	if _wide():
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		b.custom_minimum_size.x = 180
	b.pressed.connect(func(): Router.go("list"))
	if not (_wide() and _short_pc()):
		v.add_child(b)
		return v
	# A short PC's club stage has no staff section: the way to the staff sits beside My list.
	var bh := UiKit.hbox(UiKit.GAP)
	v.add_child(bh)
	bh.add_child(b)
	bh.add_child(_staff_button())
	return v


# ---------------------------------------------------------------------------
# Board
# ---------------------------------------------------------------------------
## The board section: its confidence, goal and the reasons, and any final warning; null when the
## board has no goal.
func _board() -> Control:
	if GameState.board_goal_text() == "":
		return null
	var v := UiKit.vbox(UiKit.Space.TIGHT)
	v.name = "Board"
	v.add_child(_head("The board"))
	var state := GameState.board_state()
	var col := UiKit.GOOD if state in ["Very secure", "Secure"] \
			else (UiKit.TEXT if state == "Stable" else UiKit.BAD)
	var l := UiKit.lbl(state, UiKit.H2, col, true)
	l.name = "BoardConfidence"
	v.add_child(l)
	v.add_child(_wrapped("Their goal: %s" % GameState.board_goal_text()))
	# Where the goal came from: the list's pre-season rank, said aloud (row 115).
	# A secondary line under its goal (SMALL), set apart from the "why it moved"
	# line below, which is BODY after a gap, so the two muted lines never run together.
	var goal_why := _wrapped(GameState.board_goal_reason(), UiKit.SMALL, UiKit.MUTED)
	goal_why.name = "BoardGoalWhy"
	v.add_child(goal_why)
	if GameState.board_why() != "":
		v.add_child(UiKit.spacer(UiKit.GAP))
		var why := _wrapped(GameState.board_why(), UiKit.BODY, UiKit.MUTED)
		why.name = "BoardWhy"
		v.add_child(why)
	if bool(GameState.board.get("warned", false)):
		v.add_child(_wrapped("You are on a final warning.", UiKit.BODY, UiKit.BAD))
	return v


# ---------------------------------------------------------------------------
# Staff
# ---------------------------------------------------------------------------
## The Staff section: each job but senior coach with its holder or vacant, and the Staff button.
func _staff() -> Control:
	var v := UiKit.vbox(0)
	v.name = "Staff"
	v.add_child(_head("Staff"))
	v.add_child(UiKit.spacer(UiKit.Space.TIGHT))
	var staff := GameState.club_staff(GameState.my_club)
	var open := {}
	for vac in GameState.staff_vacancies:
		open[str(vac["job"])] = true
	for job in Coaches.JOBS:
		if job == "SC":
			continue
		if open.has(job) or not staff.has(job):
			v.add_child(_staff_row(job, {}))
		else:
			v.add_child(_staff_row(job, staff[job]))
	v.add_child(UiKit.spacer(UiKit.Space.CLOSE))
	v.add_child(_staff_button())
	return v


## The way into the staff, with the jobs still to fill.
func _staff_button() -> Button:
	var jobs := GameState.staff_vacancies.size()
	var b := UiKit.btn("Staff" if jobs == 0 else "Staff  ·  %d to fill" % jobs, UiKit.BODY, jobs > 0)
	b.name = "OpenStaff"
	b.custom_minimum_size = Vector2(0, 44)
	if _wide():
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		b.custom_minimum_size.x = 180
	b.pressed.connect(func(): Router.go("staff"))
	return b


## A job's row: a vacancy goes to the staff screen, a coach opens his profile.
func _staff_row(job: String, c: Dictionary) -> Control:
	var b := Button.new()
	b.name = "StaffLine_" + job
	b.flat = true
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size.y = 44
	b.focus_mode = Control.FOCUS_NONE
	for state in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var label := str(Coaches.JOB_LABEL[job])
	# The job in bold, the man in regular: a vacancy is quiet.
	var h := UiKit.hbox(UiKit.GAP)
	b.add_child(h)
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var role := UiKit.line(label, UiKit.BODY, UiKit.MUTED if c.is_empty() else UiKit.TEXT, true)
	role.name = "Role"
	role.custom_minimum_size.x = 150 if not _narrow() else 118
	role.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(role)
	var who := UiKit.ellipsis("vacant" if c.is_empty() else GameDB.player_display_name(c), UiKit.BODY,
			UiKit.MUTED if c.is_empty() else UiKit.TEXT)
	who.name = "Holder"
	who.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(who)
	for n in h.find_children("*", "Control", true, false) + [h]:
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if c.is_empty():
		b.pressed.connect(func(): Router.go("staff"))
	else:
		b.pressed.connect(func(): _sheet = CoachSheet.open(self, c, func(): _sheet = null))
	return b


## Router back hook: close a profile first.
func handle_back() -> bool:
	if FirstVisitIntro.close_open(self):
		return true
	if _sheet != null and is_instance_valid(_sheet):
		_sheet.queue_free()
		_sheet = null
		return true
	return false
