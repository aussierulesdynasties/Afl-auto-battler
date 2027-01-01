extends Control
## Coaching: the club from the coach's box. How we play (the game plans, each with the list
## strength it runs on and how well we know it, what the one we play gives and costs, then how we
## win and how we get beaten), who is in and out of form, the lines the assistant follows when a
## week is simmed, the list against the cap, the board and the staff. A phone has it down one
## page; a PC in three columns, a low one in two stages. Facts, never advice.

const Deal := preload("res://scripts/ui/DealParts.gd")
const CallParts := preload("res://scripts/ui/match/CallParts.gd")
const SeasonReview := preload("res://scripts/ui/SeasonReviewScene.gd")

## A PC window under this height is a low one: its page comes in two stages.
const LOW := 640.0
## How a full PC's three columns share the width (how we play half of it), and a low one's.
const SHARES := [620.0, 346.0, 242.0]
const LOW_SHARES := [1.09, 1.0, 1.0]
## A low PC's plan card, against the plans' rows beside it.
const NOTE_SHARE := 1.3
## The line over the game plans saying each has a trade-off.
const TRADE_OFF_LINE := "Each plan buys an edge and gives something up."
## What How we win and How we get beaten measure us by, said once over their lines.
const AGAINST := "against the average side"
## Games played before an empty How we win or How we get beaten stops saying "yet".
const SETTLED_GAMES := 10

## The page's column.
var _root: VBoxContainer
## The open player or coach profile.
var _sheet: Control
## A low PC's page comes in two stages: "play" (How we play) or "club" (The club).
var _stage := "play"
## True on a PC, and on one with a low window.
var _wide := false
var _low := false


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


## Builds the page: one column down a phone; on a PC How we play first and widest, then what the
## side is like and does, then the club; on a low PC those in two stages (director's picks,
## 2026-11-26: the whole page on one screen, nothing to scroll).
func _build() -> void:
	if not is_inside_tree():
		return
	UiKit.clear(_root)
	var high := UiKit.view_height(self)
	_wide = ScreenLayout.roomy(UiKit.view_width(self), high)
	_root.add_child(UiKit.top_bar("Coaching", true, HeirPage.way_in(self, _build) if _wide else null))
	_low = _wide and high < LOW
	var page: Container
	if not _wide:
		page = _stack([_how_we_play(), _form(), _sim_orders(), _list_and_cap(), _board(), _staff()])
	elif _full():
		page = _columns([_how_we_play(), _stack([_strengths(), _style(), _form(), _sim_orders()]),
				_level(_stack([_list_and_cap(), _board(), _staff()]))], SHARES)
	else:
		_root.add_child(_stages())
		page = _how_we_play() if _stage == "play" else _the_club()
	_root.add_child(UiKit.scroll(page))


## True on a PC with the height for the whole page at once.
func _full() -> bool:
	return _wide and not _low


## A low PC's second stage: the games just played, the list and the board, then the lines a sim
## follows and the staff. With nobody and nothing standing out yet the first column has the room
## for the sim's lines, and the staff have the last to themselves.
func _the_club() -> HBoxContainer:
	var form := GameState.player_form()
	var quiet := _quiet() and (form["hot"] as Array).is_empty() and (form["cold"] as Array).is_empty()
	var first := [_form(), _style()]
	var last := []
	(first if quiet else last).append(_sim_orders())
	last.append(_staff(quiet))
	return _columns([_stack(first), _level(_stack([_list_and_cap(), _board()])), _level(_stack(last))], LOW_SHARES)


## A low PC's two stages, the one showing underlined.
func _stages() -> HBoxContainer:
	var tabs := UiKit.hbox(UiKit.Space.TIGHT)
	tabs.name = "CoachingStages"
	for s in [["play", "How we play"], ["club", "The club"]]:
		var t := UiKit.tab(str(s[1]), _stage == str(s[0]))
		t.name = "Stage_" + str(s[0])
		t.pressed.connect(func():
			_stage = str(s[0])
			_build())
		tabs.add_child(t)
	return tabs


## Sections one under the other, those there are.
func _stack(parts: Array) -> VBoxContainer:
	var v := UiKit.vbox(UiKit.SECTION if not _wide else UiKit.Space.LOOSE)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for part in parts:
		if part != null:
			v.add_child(part)
	return v


## The parts side by side, each with its share of the width.
func _columns(parts: Array, shares: Array) -> HBoxContainer:
	var cols := UiKit.hbox(UiKit.Space.BROAD if _low else UiKit.Space.GUTTER)
	cols.name = "CoachingColumns"
	cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for i in parts.size():
		var part: Control = parts[i]
		part.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		part.size_flags_stretch_ratio = shares[i]
		cols.add_child(part)
	return cols


## A column that starts with a heading that is a way in, drawn up so that its words stand level
## with the plain headings beside it: its button is taller than they are, its words in the middle.
func _level(column: VBoxContainer) -> MarginContainer:
	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_theme_constant_override("margin_top", -maxi(0, (48 - UiKit.px(UiKit.SECTION_HEAD)) / 2))
	m.add_child(column)
	return m


# ---------------------------------------------------------------------------
# How we play
# ---------------------------------------------------------------------------
## How we play: the game plans and what the one we play gives and costs. A full PC has them as
## cards, the one we play lying open. A phone has them as rows over that plan's card, then what
## else our list is good at and how we win and lose; a low PC has the card beside the rows, both
## down to the foot of the window.
func _how_we_play() -> BoxContainer:
	var plans := UiKit.vbox(UiKit.GAP)
	plans.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# What it costs and what it buys, in one line (P-63): a full PC has it at the heading's end.
	var trade: Label = null
	if _full() and UiKit.text_scale < 1.2:
		var head := UiKit.section_row("How we play", TRADE_OFF_LINE)
		trade = head.find_child("Side", true, false)
		trade.add_theme_color_override("font_color", UiKit.TEXT)
		plans.add_child(head)
	else:
		trade = UiKit.lbl(TRADE_OFF_LINE, UiKit.SECONDARY, UiKit.TEXT)
		if not _low:
			plans.add_child(UiKit.section("How we play"))
	trade.name = "PlanTradeOff"
	plans.add_child(UiKit.lbl("Each plan runs on one of our side's strengths, as picked, against the rest of the league.",
			UiKit.SECONDARY, UiKit.TEXT))
	if _full():
		plans.name = "HowWePlay"
		if trade.get_parent() == null:
			plans.add_child(trade)
		plans.add_child(PlanTiles.cards(GameState.list_profile(), _plan_note))
		return plans
	var picked := _picked()
	# The page less its gutters and its scroll bar, or the first of a low PC's two columns.
	var across := UiKit.view_width(self) - UiKit.Space.GUTTER - UiKit.SCROLL_RAIL
	if _low:
		across = (across - UiKit.Space.BROAD) / (1.0 + NOTE_SHARE)
	var rows := PlanTiles.column(GameState.list_profile(), func(k: String): _say_plan(picked.get_child(0), k),
			44.0 if _low else 48.0, across)
	plans.add_child(rows)
	if _low:
		for part: Control in [rows, picked] + rows.get_children():
			part.size_flags_vertical = Control.SIZE_EXPAND_FILL
		plans.add_child(_strengths())
		var note := UiKit.vbox(UiKit.GAP)
		note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		note.size_flags_stretch_ratio = NOTE_SHARE
		note.add_child(trade)
		note.add_child(picked)
		var both := UiKit.hbox(UiKit.Space.BROAD)
		both.name = "HowWePlay"
		both.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		both.size_flags_vertical = Control.SIZE_EXPAND_FILL
		both.add_child(plans)
		both.add_child(note)
		return both
	plans.name = "HowWePlay"
	plans.add_child(trade)
	plans.add_child(picked)
	plans.add_child(_strengths())
	plans.add_child(_style())
	return plans


## The card that says what the plan we play is ("PlanNote"), beside or under the plans' rows.
func _picked() -> PanelContainer:
	var p := UiKit.panel(UiKit.PANEL, UiKit.Space.ROOM)
	p.name = "PlanNote"
	p.add_child(UiKit.vbox(UiKit.Space.CLOSE))
	_say_plan(p.get_child(0), GameState.club_plan)
	return p


## The same ("PlanNote") inside the plan's own card, which has its name.
func _plan_note(key: String) -> VBoxContainer:
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.name = "PlanNote"
	_say_plan(v, key)
	return v


## Says in `v` what the plan `key` is: its name where nothing over it has it, what it does, what
## it gives and costs our side as picked, coaches and all (M1), the plan it beats and who of ours
## it leans on.
func _say_plan(v: VBoxContainer, key: String) -> void:
	UiKit.clear(v)
	var parts := CoachReport.plan_parts(key)
	var starts := "Every match starts on this plan. Change it at any break."
	if _full():
		# What it does and that line stand side by side where they fit.
		var top := HFlowContainer.new()
		top.add_theme_constant_override("h_separation", UiKit.Space.COLUMN)
		top.add_theme_constant_override("v_separation", UiKit.Space.SLIM)
		top.add_child(_named(UiKit.line(str(parts["does"]), UiKit.BODY, UiKit.TEXT), "PlanDoes"))
		top.add_child(UiParts.point(UiKit.line(starts, UiKit.SECONDARY, UiKit.TEXT)))
		v.add_child(top)
	else:
		v.add_child(UiKit.subhead(CoachReport.plan_label(key)))
		v.add_child(_named(UiKit.lbl(str(parts["does"]), UiKit.BODY, UiKit.TEXT), "PlanDoes"))
	# A low PC's card has the height for its two sides at reading size, but not a TV's.
	var reads := _low and UiKit.text_scale <= 1.0 and UiKit.view_height(self) >= 540.0
	var stakes := PlanTiles.stakes(key, GameState.my_coached_squad(), _wide, UiKit.BODY if reads else UiKit.SECONDARY)
	v.add_child(stakes)
	if parts.has("beats"):
		v.add_child(UiParts.point(_named(UiKit.lbl(str(parts["beats"]), UiKit.SECONDARY, UiKit.TEXT), "PlanBeats")))
	var fit_text := GameState.plan_fit_line(GameState.my_squad().ground, key)
	if fit_text != "":
		# Our own players, so each name wears the club's ink (NameInk).
		var fit := NameInk.rich(UiKit.SECONDARY, UiKit.TEXT)
		fit.name = "PlanFit"
		NameInk.set_line(fit, fit_text, NameInk.from_squads([GameState.my_list], [GameState.my_club]))
		if _full():
			# There the note lies on the lit card of the plan: the names take the ink that reads on it.
			fit.text = fit.text.replace(UiKit.club_ink(GameState.my_club).to_html(false),
					UiKit.club_ink(GameState.my_club, UiKit.SURFACE).to_html(false))
		v.add_child(UiParts.point(fit))
	if not _full():
		v.add_child(UiParts.point(UiKit.lbl(starts, UiKit.SECONDARY, UiKit.TEXT)))


## The label `l`, called `node`.
func _named(l: Label, node: String) -> Label:
	l.name = node
	return l


## What else our list is good at: the two strengths no game plan runs on, each a bar in the
## plans' steps. A tap on one says what it is and who leads it. A full PC has the plans' four over
## them until the season has something to say in How we win. A PC with less room has the two side by
## side, and what a tap says under both.
func _strengths() -> VBoxContainer:
	var v := UiKit.vbox(UiKit.Space.CLOSE if not _low else UiKit.Space.TIGHT)
	v.name = "ListProfile"
	var all := _full() and _quiet()
	var title := "Our list's strengths" if all else "Also on our list"
	v.add_child(UiKit.section(title) if _full() else UiKit.subhead(title))
	var rows: BoxContainer = v
	# The six share what room the column has; larger text has the page scroll, so there is none to share.
	var share := all and UiKit.text_scale <= 1.0
	if share:
		v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	elif _wide and UiKit.text_scale <= 1.0:
		rows = UiKit.hbox(UiKit.Space.CLOSE)
		v.add_child(rows)
	for row in GameState.list_profile():
		var on_a_plan := PlanTiles.PLAN_STRENGTH.values().has(str(row["dim"]))
		if on_a_plan and not all:
			continue
		var b := _strength(row, rows == v)
		b.name = ("PlanStrength_" if on_a_plan else "Profile_") + str(row["dim"])
		rows.add_child(b)
		if all:
			b.least = 36.0
		if share:
			b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var said := _strength_said(str(row["dim"]))
		v.add_child(said)
		b.pressed.connect(func(): said.visible = not said.visible)
	return v


## True when no way we win or get beaten stands out, or it is too early to say.
func _quiet() -> bool:
	var style := GameState.how_we_play()
	return int(style["games"]) < 3 or ((style["win"] as Array).is_empty() and (style["beaten"] as Array).is_empty())


## A strength's button: its name, its bar and its word against this league, on one `line` or the
## bar under the words.
func _strength(row: Dictionary, line: bool) -> UiParts.RowButton:
	var b := UiParts.RowButton.new()
	b.dress(Color.TRANSPARENT, UiKit.AUTO_COLOUR, UiKit.Space.ROOM)
	b.inset(UiKit.Space.ROOM, UiKit.Space.ROOM, UiKit.Space.TIGHT)
	b.focus_mode = Control.FOCUS_NONE
	var called := UiKit.line(str(row["label"]), UiKit.BODY, UiKit.TEXT)
	b.row.add_child(called)
	var bar := Deal.Steps.new(PlanTiles.STRENGTHS.find(str(row["word"])) + 1, PlanTiles.STRENGTHS.size(), UiKit.label_ink())
	bar.across = true
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var word := _named(UiKit.line(str(row["word"]), UiKit.BODY, UiKit.TEXT, true), "Word")
	if line:
		called.custom_minimum_size.x = UiKit.px(104)
		b.row.add_child(bar)
		word.custom_minimum_size.x = UiKit.px(60)
		b.row.add_child(word)
		b.row.add_child(UiKit.chevron())
	else:
		b.row.add_child(word)
		b.under(bar)
	NewsFront._ignore_mouse(b.row)
	UiKit.feel(b, "soft")
	return b


## What a strength means and who leads it ("Detail_<dim>"), hidden until its button is tapped.
## Our own players, so each name wears the club's ink and is a way to his profile (NameInk).
func _strength_said(dim: String) -> Control:
	var names := PackedStringArray()
	for p in ListProfile.leaders(GameState.my_squad().ground, dim):
		names.append(GameDB.player_display_name(p))
	var l := NameInk.label("%s Leading it: %s." % [str(ListProfile.MEANS[dim]), ", ".join(names)],
			NameInk.from_squads([GameState.my_list], [GameState.my_club]), UiKit.SECONDARY, UiKit.TEXT)
	l.name = "Detail_" + dim
	l.visible = false
	return l


## How we win and how we get beaten, from the season so far: the games it takes to say, or what
## stands out against the average side, each with its figure.
func _style() -> VBoxContainer:
	var v := UiKit.vbox(UiKit.Space.CLOSE if _wide else UiKit.GAP)
	v.name = "Style"
	var style := GameState.how_we_play()
	if int(style["games"]) < 3:
		v.add_child(UiParts.point(UiKit.lbl("After three games, how we win and get beaten shows here.", UiKit.BODY, UiKit.TEXT)))
		return v
	for part in [["How we win", "win", "WinLine", "up", UiKit.GOOD], ["How we get beaten", "beaten", "BeatenLine", "down", UiKit.BAD]]:
		var lines: Array = style[part[1]]
		v.add_child(_marked(str(part[0]), str(part[3]), part[4], AGAINST if not lines.is_empty() else ""))
		if lines.is_empty():
			var quiet := UiKit.lbl(_quiet_line(str(part[1]), int(style["games"])), UiKit.BODY, UiKit.TEXT)
			quiet.name = "%sNone" % part[2]
			v.add_child(quiet)
		for i in lines.size():
			var said := _style_line(str(lines[i]))
			said.name = "%s_%d" % [part[2], i]
			v.add_child(said)
	return v


## A heading inside a section with its mark, which way things are going, in `ink`, and at its right
## (or under it, where larger text leaves no room) what its lines are measured by.
func _marked(words: String, mark: String, ink: Color, by := "") -> HBoxContainer:
	var h := UiKit.hbox(UiKit.Space.CLOSE)
	var pic := CallParts.icon(mark, UiParts.STAKE_ICON, ink)
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(pic)
	var flow := HFlowContainer.new()
	flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	flow.add_theme_constant_override("h_separation", UiKit.GAP)
	flow.add_theme_constant_override("v_separation", UiKit.Space.HAIR)
	h.add_child(flow)
	var l := UiKit.line(words, UiKit.BODY, UiKit.HEAD, true)
	l.name = "Words"
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.add_child(l)
	if by != "":
		var to := UiKit.line(by, UiKit.SECONDARY, UiKit.TEXT)
		to.size_flags_vertical = Control.SIZE_SHRINK_END
		flow.add_child(to)
	return h


## One of those lines ("We win it at the stoppages: 5 more clearances a game than the average
## side."): its figure painted, what it is in bold, and under it what the figure counts. What it is
## measured against stands in the heading over it (AGAINST).
func _style_line(line: String) -> HBoxContainer:
	var h := UiKit.hbox(UiKit.Space.ROOM)
	var what := line.get_slice(": ", 0)
	var counts := line.trim_prefix(what + ": ").trim_suffix(".")
	var n := counts.get_slice(" ", 0)
	var fig := UiKit.figure(n, UiKit.NUMBER)
	fig.name = "Figure"
	fig.custom_minimum_size.x = UiKit.px(32)
	fig.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	fig.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(fig)
	var v := UiKit.vbox(UiKit.Space.HAIR)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(UiKit.lbl(what, UiKit.BODY, UiKit.TEXT, true))
	v.add_child(UiKit.lbl(counts.trim_prefix(n + " ").trim_suffix(" than " + AGAINST.trim_prefix("against ")), UiKit.SECONDARY, UiKit.TEXT))
	h.add_child(v)
	return h


## An empty How we win / How we get beaten. Early on that is "yet"; once
## half a season is in, nothing standing out is the answer, not a wait.
static func _quiet_line(part: String, games: int) -> String:
	if games < SETTLED_GAMES:
		return "Nothing stands out yet."
	if part == "beaten":
		return "No part of our game is costing us regularly."
	return "No one part of our game stands above the league."


# ---------------------------------------------------------------------------
# Form
# ---------------------------------------------------------------------------
## Recent games: who is in good form and who in poor, side by side, or that nobody stands out.
## The comparison (last three games against the season, GameState.player_form) stays behind the
## words.
func _form() -> VBoxContainer:
	var v := UiKit.vbox(UiKit.GAP)
	v.name = "Form"
	v.add_child(UiKit.section("Recent games"))
	var form := GameState.player_form()
	if (form["hot"] as Array).is_empty() and (form["cold"] as Array).is_empty():
		v.add_child(UiKit.lbl("Nobody is playing well above or below their usual level.", UiKit.BODY, UiKit.TEXT))
		return v
	var sides := BoxContainer.new()
	sides.add_theme_constant_override("separation", UiKit.Space.ROOM)
	# Large type leaves half a phone, or half a low PC's column, no room for a long name: one side
	# goes under the other.
	sides.vertical = not _full() and UiKit.text_scale > (UiKit.view_width(self) / 900.0 if _low else 1.2)
	v.add_child(sides)
	for part in [["In good form", "hot", "up", UiKit.GOOD], ["In poor form", "cold", "down", UiKit.BAD]]:
		var rows: Array = form[part[1]]
		if rows.is_empty():
			continue
		var col := UiKit.vbox(UiKit.Space.TIGHT)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sides.add_child(col)
		var head := _marked(str(part[0]), str(part[2]), part[3])
		head.name = "FormHead_%s" % part[1]
		col.add_child(head)
		for row in rows:
			col.add_child(_form_row(row, str(part[1])))
	return v


## A player in or out of form: his number and name, the way to his profile.
func _form_row(row: Dictionary, kind: String) -> UiParts.RowButton:
	var p := GameState.list_player(str(row["id"]))
	var ink := UiKit.club_ink(GameState.my_club, UiKit.PANEL_ALT)
	var b := UiParts.RowButton.new()
	b.name = "Form_%s_%s" % [kind, str(row["id"])]
	b.least = 34.0 if _wide else 44.0
	b.dress(ink, UiKit.AUTO_COLOUR, UiKit.Space.CLOSE)
	b.inset(UiKit.Space.ROOM, UiKit.Space.CLOSE, UiKit.Space.TIGHT)
	b.row.add_theme_constant_override("separation", UiKit.Space.CLOSE)
	b.row.add_child(UiParts.guernsey(int(p.get("num", 0)), ink))
	var called := UiKit.person_line(GameDB.player_display_name(p), UiKit.BODY)
	called.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.row.add_child(called)
	NewsFront._ignore_mouse(b.row)
	b.pressed.connect(func(): _sheet = PlayerSheet.open(self, p, func(): _sheet = null))
	UiKit.feel(b, "soft")
	return b


# ---------------------------------------------------------------------------
# When I sim the week
# ---------------------------------------------------------------------------
## "When I sim the week" (row T3.R43, P-66): the lines the assistant follows
## when you sim, as they stand; its heading is the way into the sheet that sets them.
func _sim_orders() -> VBoxContainer:
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.name = "SimOrdersSection"
	var open := UiKit.section_link("When I sim the week", "Set the lines ›", "SimOrdersOpen")
	open.pressed.connect(func() -> void:
		SimOrdersSheet.open(self, func() -> void:
			if is_instance_valid(self) and is_inside_tree() and not is_queued_for_deletion():
				_build()))
	v.add_child(open)
	# Larger text has each answer under what it answers, on one line.
	var under := UiKit.text_scale > 1.2
	for i in SimOrders.KEYS.size():
		var key := str(SimOrders.KEYS[i])
		var h: BoxContainer = UiKit.vbox(UiKit.Space.HAIR) if under else UiKit.hbox(UiKit.Space.ROOM)
		var asks := UiKit.line(str(SimOrders.SHORT[key]), UiKit.SECONDARY, UiKit.TEXT)
		if not under:
			asks.custom_minimum_size.x = UiKit.px(122)
		h.add_child(asks)
		var set_to := UiKit.lbl(SimOrders.label(key, GameState.sim_order(key)), UiKit.BODY, UiKit.TEXT, true)
		set_to.name = "SimOrderLine_%d" % i
		set_to.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(set_to)
		v.add_child(h)
	return v


# ---------------------------------------------------------------------------
# List and cap
# ---------------------------------------------------------------------------
## The list and the cap: how many are on it, the room under the cap (or how far over it) and the
## wages drawn against it. Its heading is the way to My list.
func _list_and_cap() -> VBoxContainer:
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.name = "ListAndCap"
	var open := UiKit.section_link("List and cap", "My list ›", "OpenList")
	open.pressed.connect(func(): Router.go("list"))
	v.add_child(open)
	var men := GameState.my_list.size()
	if GameState.salary_cap <= 0:
		var only := UiKit.lbl("%d players on our list" % men, UiKit.BODY, UiKit.TEXT)
		only.name = "CapLine"
		v.add_child(only)
	else:
		var room := GameState.cap_room()
		var cap := GameState.cap_for(GameState.my_club)
		var figures := UiKit.hbox(UiKit.Space.GUTTER)
		figures.add_child(Deal.pay(str(men), "players on our list", UiKit.TEXT, UiKit.NUMBER))
		figures.add_child(Deal.pay(Contracts.money(absi(room)), "under the cap" if room >= 0 else "over the cap",
				UiKit.TEXT if room >= 0 else UiKit.BAD, UiKit.NUMBER))
		v.add_child(figures)
		v.add_child(Deal.MoneyBar.new([[GameState.my_payroll(), UiKit.label_ink()]], cap))
		var of := UiKit.lbl("%s of the %s salary cap" % [Contracts.money(GameState.my_payroll()), Contracts.money(cap)],
				UiKit.SECONDARY, UiKit.TEXT)
		of.name = "CapLine"
		v.add_child(of)
	var cut := Contracts.pay_cut_note(Contracts.money_year)
	if cut != "":
		var n := UiKit.lbl(cut, UiKit.SECONDARY, UiKit.TEXT)
		n.name = "PayCutNote"
		v.add_child(UiParts.point(n))
	return v


# ---------------------------------------------------------------------------
# Board
# ---------------------------------------------------------------------------
## The board: how it rates you on its five steps, its goal and where that came from, what last
## moved it, and any final warning; null when the board has no goal.
func _board() -> VBoxContainer:
	if GameState.board_goal_text() == "":
		return null
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.name = "Board"
	v.add_child(UiKit.section("The board"))
	var state := GameState.board_state()
	var at := SeasonReview.MOODS.find(state)
	var mood := UiKit.hbox(UiKit.Space.ROOM)
	var word := UiKit.line(state, UiKit.H2, UiKit.GOOD if at >= 3 else (UiKit.TEXT if at == 2 else UiKit.BAD), true)
	word.name = "BoardConfidence"
	mood.add_child(word)
	mood.add_child(SeasonReview.Mood.new(at))
	v.add_child(mood)
	if bool(GameState.board.get("warned", false)):
		v.add_child(UiKit.lbl("You are on a final warning.", UiKit.BODY, UiKit.BAD, true))
	# The goal itself is the largest thing here: everything else on the page answers to it.
	var goal := UiKit.vbox(0)
	goal.name = "BoardGoal"
	goal.add_child(UiKit.line("Their goal", UiKit.SECONDARY, UiKit.MUTED))
	goal.add_child(UiKit.lbl(GameState.board_goal_text(), UiKit.SECTION_HEAD, UiKit.TEXT, true))
	v.add_child(goal)
	# Where the goal came from: the list's pre-season rank, said aloud (row 115).
	var goal_why := UiKit.lbl(GameState.board_goal_reason(), UiKit.BODY if _low else UiKit.SECONDARY, UiKit.TEXT)
	goal_why.name = "BoardGoalWhy"
	v.add_child(goal_why)
	if GameState.board_why() != "":
		var why := UiKit.lbl(GameState.board_why(), UiKit.BODY, UiKit.TEXT)
		why.name = "BoardWhy"
		v.add_child(UiParts.point(why))
	_president(v)
	# A PC's page fits its window: there it is a sheet, from the top bar.
	if not _wide:
		v.add_child(HeirPage.retiring(_build, true))
	return v


## The president under his board: who he is, the one thing he wants on top of its goal, how that
## is going, and what the next miss means once he has had one (Presidents).
func _president(v: VBoxContainer) -> void:
	var club := GameState.my_club
	if not _wide:
		v.add_child(UiKit.spacer(UiKit.Space.HAIR))
	var him := UiKit.vbox(0)
	him.name = "President"
	him.add_child(UiKit.lbl("President %s's goal" % Presidents.name_of(GameState, club), UiKit.SECONDARY, UiKit.MUTED))
	v.add_child(him)
	var ask := UiKit.lbl(Presidents.ask(GameState, club), UiKit.BODY if not _full() else UiKit.SECONDARY, UiKit.TEXT)
	ask.name = "PresidentAsk"
	him.add_child(ask)
	var going := Presidents.progress(GameState)
	if going != "":
		var l := UiKit.lbl(going, UiKit.BODY if not _full() else UiKit.SECONDARY, UiKit.TEXT)
		l.name = "PresidentProgress"
		v.add_child(UiParts.point(l))
	var stands := Presidents.standing(GameState)
	if stands != "":
		var l := UiKit.lbl(stands, UiKit.BODY if not _full() else UiKit.SECONDARY, UiKit.BAD if Presidents.at_risk(GameState) else UiKit.TEXT, Presidents.at_risk(GameState))
		l.name = "PresidentStanding"
		v.add_child(UiParts.point(l))


# ---------------------------------------------------------------------------
# Staff
# ---------------------------------------------------------------------------
## The staff: each job but the senior coach's with who holds it. Its heading is the way to Staff,
## with the jobs still to fill. `alone` when a low PC's column has nothing else in it.
func _staff(alone := false) -> VBoxContainer:
	var v := UiKit.vbox(UiKit.Space.CLOSE if not _wide else UiKit.Space.TIGHT)
	v.name = "Staff"
	var to_fill := GameState.staff_vacancies.size()
	var open := UiKit.section_link("Staff", "%d to fill ›" % to_fill if to_fill > 0 else "Our staff ›", "OpenStaff")
	open.pressed.connect(func(): Router.go("staff"))
	if to_fill > 0:
		(open.find_child("SectionLeadsTo", true, false) as Label).add_theme_color_override("font_color", UiKit.EMPH)
	v.add_child(open)
	var staff := GameState.club_staff(GameState.my_club)
	var vacant := GameState.staff_vacancies.map(func(vac): return str(vac["job"]))
	# The full PC has a row for each; a phone and a low PC two across, under the senior assistant,
	# unless they have the column to themselves.
	var lines := _full() or alone
	# The last of its column: its rows share the room that is left. Larger text has the page
	# scroll, so there is none, and the name goes under the job to stay whole.
	var share := _wide and UiKit.text_scale <= 1.0
	if share:
		v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var pairs := GridContainer.new()
	pairs.columns = 2
	if share:
		pairs.size_flags_vertical = Control.SIZE_EXPAND_FILL
		pairs.size_flags_stretch_ratio = 2.0
	pairs.add_theme_constant_override("h_separation", UiKit.Space.CLOSE)
	pairs.add_theme_constant_override("v_separation", UiKit.Space.CLOSE)
	for job in Coaches.JOBS:
		if job == "SC":
			continue
		var row := _staff_row(job, {} if vacant.has(job) or not staff.has(job) else staff[job], _full() and share)
		if share:
			row.size_flags_vertical = Control.SIZE_EXPAND_FILL
		if lines or v.get_child_count() == 1:
			v.add_child(row)
		else:
			pairs.add_child(row)
	if lines:
		pairs.free()
	else:
		v.add_child(pairs)
	return v


## A job and who holds it, on one line (`line`) or one over the other. A vacancy goes to the
## staff screen, a coach opens his profile.
func _staff_row(job: String, c: Dictionary, line: bool) -> UiParts.RowButton:
	var b := UiParts.RowButton.new()
	b.name = "StaffLine_" + job
	b.least = 34.0 if line else (42.0 if _wide else 48.0)
	b.dress(Color.TRANSPARENT, UiKit.AUTO_COLOUR, UiKit.Space.ROOM)
	b.inset(UiKit.Space.ROOM, UiKit.Space.CLOSE, UiKit.Space.TIGHT)
	var both: BoxContainer = UiKit.hbox(UiKit.Space.ROOM) if line else UiKit.vbox(UiKit.Space.HAIR)
	both.alignment = BoxContainer.ALIGNMENT_BEGIN if line else BoxContainer.ALIGNMENT_CENTER
	both.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.row.add_child(both)
	var role := UiKit.line(str(Coaches.JOB_LABEL[job]), UiKit.SECONDARY, UiKit.TEXT)
	role.name = "Role"
	if line:
		role.custom_minimum_size.x = UiKit.px(98)
	both.add_child(role)
	var who := UiKit.line("Vacant", UiKit.BODY, UiKit.EMPH, true) if c.is_empty() \
			else UiKit.person_line(GameDB.player_display_name(c), UiKit.BODY)
	who.name = "Holder"
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	both.add_child(who)
	NewsFront._ignore_mouse(b.row)
	if c.is_empty():
		b.pressed.connect(func(): Router.go("staff"))
	else:
		b.pressed.connect(func(): _sheet = CoachSheet.open(self, c, func(): _sheet = null))
	UiKit.feel(b, "soft")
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
