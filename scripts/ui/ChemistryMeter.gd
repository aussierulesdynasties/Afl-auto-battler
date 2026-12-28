class_name ChemistryMeter
extends RefCounted
## The Team Chemistry meter above the oval, and the sheet a tap on it opens: what is
## acting on the side, drawn more than written (row 125, director 2026-11-10: "players
## who play together get better at playing together"; "teams with a lot of new players
## take time to gel"; "when we can explain info visually rather than with copy, its
## better"). The trait line combinations stay apart. The sim doesn't read any of this.

## How wide the sheet is, and the sheet width from which its men stand two across.
const SHEET_W := 620.0
const TWO_ACROSS := 560.0
## The guernsey each man from another club is drawn as.
const CREST := 54.0
## How dim an empty guernsey is: the places left before the side pays.
const EMPTY := 0.22
## The fade chart's height (px).
const FADE_H := 132.0
## The least room a man's percentage takes (px).
const PCT_W := 40.0
## A bar tall enough to carry its figure, and the least fill the figure fits inside.
const FIGURE_H := 22.0
## The meter's height on Team selection (px), and its bar's under the figure.
const METER_H := 44.0
const THIN_BAR := 4.0
## The space between the figure and the fill's end (px).
const FIGURE_PAD := 6.0
## The least fill share that carries its figure inside; below it the figure stands on the track.
const FIGURE_INSIDE := 0.3


## A drawn bar, 0 to 1: a dim track and the fill. Passes every touch through.
static func bar(share: float, colour: Color, h := 10.0, fill_name := "") -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(0, h)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var track := ColorRect.new()
	track.color = UiKit.INK
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(track)
	track.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fill := ColorRect.new()
	fill.color = colour
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if fill_name != "":
		fill.name = fill_name
	holder.add_child(fill)
	fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fill.anchor_right = clampf(share, 0.0, 1.0)
	return holder


## The bar with its figure written in it (director, 2026-11-11: "its hard to
## tell if the chem bar is full or not, add a number in the bar with %"). The
## figure rides the end of the fill, so it moves with it; on a short fill it
## stands just past the end, on the track.
static func figure_bar(share: float, colour: Color, fill_name: String) -> Control:
	var holder := bar(share, colour, FIGURE_H, fill_name)
	var fill: Control = holder.get_child(1)
	var fig := UiKit.line("", UiKit.SMALL, UiKit.TEXT, true)
	fig.name = "ChemistryFigure"
	fig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fig.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	fill.add_child(fig)
	_set_figure(fill, share)
	return holder


## 100% only when the side is fully settled: a figure never rounds up to full.
static func percent(share: float) -> int:
	return clampi(int(floor(share * 100.0 + 0.0001)), 0, 100)


## Writes the percentage on fill's figure label, inside the fill's end in ink that reads on it,
## or just past the end on the track for a short fill.
static func _set_figure(fill: Control, share: float) -> void:
	var fig: Label = fill.get_node_or_null("ChemistryFigure") if fill != null else null
	if fig == null:
		return
	fig.text = "%d%%" % percent(share)
	if fig.has_meta("over"):
		return
	var inside := share >= FIGURE_INSIDE
	fig.add_theme_color_override("font_color", UiKit.ink_on((fill as ColorRect).color) if inside else UiKit.TEXT)
	fig.anchor_left = 1.0
	fig.anchor_right = 1.0
	fig.anchor_top = 0.0
	fig.anchor_bottom = 1.0
	fig.grow_horizontal = Control.GROW_DIRECTION_BEGIN if inside else Control.GROW_DIRECTION_END
	# The width below is measured before the figure is on screen, in a wider
	# face than it draws in: the text keeps to the fill's end, so on a phone's
	# short bar "100%" no longer spills left over "Team Chemistry".
	fig.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if inside else HORIZONTAL_ALIGNMENT_LEFT
	var w := fig.get_combined_minimum_size().x
	fig.offset_left = (-w - FIGURE_PAD) if inside else FIGURE_PAD
	fig.offset_right = -FIGURE_PAD if inside else (w + FIGURE_PAD)
	fig.offset_top = 0.0
	fig.offset_bottom = 0.0


## A man's chemistry as a bar with its figure, for his profile.
static func familiarity_row(p: Dictionary, colour: Color) -> Control:
	var row := UiKit.hbox(UiKit.Space.ROOM)
	row.add_child(UiKit.line("Chemistry", UiKit.BODY, UiKit.TEXT, true))
	row.add_child(bar(TeamFamiliarity.value(p) / TeamFamiliarity.FULL, colour))
	row.add_child(UiKit.line("%d%%" % roundi(TeamFamiliarity.value(p)), UiKit.BODY, UiKit.TEXT, true))
	return row


## Your club's ink colour.
static func _ink() -> Color:
	return UiKit.club_ink(GameState.my_club)


## Your side's chemistry, 0 to 1.
static func _share() -> float:
	return TeamFamiliarity.chemistry(GameState.familiarity_side())


## The figure over its own thin bar, no wider than "100%": the size it takes beside a switch.
static func small_bar(share: float, fill_name: String) -> Control:
	var fig := UiKit.line("", UiKit.BODY, UiKit.TEXT, true)
	fig.name = "ChemistryFigure"
	fig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fig.set_meta("over", true)
	var fs := UiKit.px(UiKit.BODY)
	var w := ceilf(UiKit.BOLD.get_string_size("100%", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x) + 2.0
	var line_h := ceilf(UiKit.BOLD.get_height(fs))
	var holder := bar(share, UiKit.TEXT, line_h + THIN_BAR, fill_name)
	holder.custom_minimum_size.x = w
	holder.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	for part: Control in [holder.get_child(0), holder.get_child(1)]:
		part.anchor_top = 1.0
		part.offset_top = -THIN_BAR
	holder.get_child(1).add_child(fig)
	fig.position = Vector2(0.0, -line_h)
	fig.size = Vector2(w, line_h)
	_set_figure(holder.get_child(1), share)
	return holder


## The meter: thumb-sized, the whole strip is the target. It keeps to the end of the line it is on,
## quieter than the switch beside it.
static func meter(on_tap: Callable) -> Button:
	var b := Button.new()
	b.name = "ChemistryMeter"
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = "Team Chemistry"
	b.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	var row := UiKit.hbox(UiKit.Space.CLOSE)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.add_child(UiKit.line("Chemistry", UiKit.BODY, UiKit.TEXT))
	var share := _share()
	row.add_child(small_bar(share, "ChemistryFill"))
	row.add_child(UiKit.chevron(UiKit.TEXT))
	# As wide as what is on it, once it is there to measure.
	var fit := func() -> void: b.custom_minimum_size = Vector2(row.get_combined_minimum_size().x, METER_H)
	row.minimum_size_changed.connect(fit)
	b.ready.connect(fit)
	fit.call()
	b.set_meta("share", share)
	b.pressed.connect(on_tap)
	return b


## Arriving at the screen: the bar fills from empty and its figure counts up
## with it (Reduced motion: both are simply there).
static func arrive(b: Button) -> void:
	var share := float(b.get_meta("share", 0.0))
	var fill: Control = b.find_child("ChemistryFill", true, false)
	var fig: Label = fill.get_node_or_null("ChemistryFigure") if fill != null else null
	UiKit.fill_bar(fill, 0.0, share)
	if fig != null:
		# On the way up the figure sits where the meter puts that figure: past a
		# short fill, inside a long one, never over the words beside the bar.
		var say := func(n: int) -> String:
			_set_figure(fill, n / 100.0)
			return fig.text
		UiKit.count_up(fig, percent(share), say, UiKit.Motion.DUR_BAR)


## The side changed: the bar moves to where it now stands.
static func refresh(b: Button) -> void:
	var share := _share()
	var fill: Control = b.find_child("ChemistryFill", true, false)
	UiKit.fill_bar(fill, float(b.get_meta("share", share)), share)
	_set_figure(fill, share)
	b.set_meta("share", share)


## What is acting on the side: how settled it is, the men from other clubs as guernseys, what
## that costs this round and how it goes with the rounds, then each man. It states the facts and
## never says what to do.
static func open(host: Control, on_close := Callable()) -> Control:
	var side := GameState.familiarity_side()
	var ink := _ink()
	var men := TeamFamiliarity.new_club_men(side)
	var others := side.filter(func(p: Dictionary) -> bool: return TeamFamiliarity.value(p) < TeamFamiliarity.FULL and not men.has(p))
	var box := UiKit.modal_box(host, SHEET_W, 0.0)
	var overlay: Control = box["overlay"]
	overlay.name = "ChemistrySheet"
	UiKit.close_on_outside_tap(box, on_close)
	var v: VBoxContainer = box["body"]
	v.add_child(UiKit.sheet_title("Team Chemistry"))
	v.add_child(figure_bar(TeamFamiliarity.chemistry(side), ink, "SheetChemistryFill"))
	v.add_child(UiKit.section_row("Players from other clubs", "%d or more cost the side" % TeamFamiliarity.TEAM_ARRIVALS))
	v.add_child(_count_row(men))
	v.add_child(UiKit.section_row("Time to gel", "With %d or more, points worse by round" % TeamFamiliarity.TEAM_ARRIVALS,
			"Points worse by round"))
	var stacked := minf(SHEET_W, UiKit.view_width(host)) < TWO_ACROSS
	var gel: BoxContainer = UiKit.vbox(UiKit.GAP) if stacked else UiKit.hbox(UiKit.Space.GUTTER)
	gel.add_child(_cost(TeamFamiliarity.team_points(side)))
	gel.add_child(_fade(TeamFamiliarity.fade_step(side), ink))
	v.add_child(gel)
	if men.is_empty() and others.is_empty():
		var none := UiKit.lbl("Nobody new in this side.", UiKit.BODY, UiKit.TEXT)
		none.name = "ChemistryNobody"
		v.add_child(none)
	if not men.is_empty():
		v.add_child(UiKit.section_row("Man by man", "Chemistry, up 5% a game", "Up 5% a game"))
		var rows := _men_grid(men, ink, stacked)
		rows.name = "ChemistryMen"
		v.add_child(rows)
	if not others.is_empty():
		v.add_child(UiKit.section_row("Draftees and first-gamers", "Don't count"))
		var rest := _men_grid(others, ink, stacked)
		rest.name = "ChemistryDraftees"
		v.add_child(rest)
	var close := UiKit.btn("Close", UiKit.NAME)
	close.name = "ChemistryClose"
	close.pressed.connect(func() -> void:
		overlay.queue_free()
		if on_close.is_valid():
			on_close.call())
	box["footer"].add_child(close)
	return overlay


## The count against the threshold as a picture: our guernsey for each man, his number on it, and
## an empty one for each place left before the side pays for it.
static func _count_row(men: Array) -> Control:
	var row := HFlowContainer.new()
	row.name = "ChemistryPips"
	row.set_meta("men", men.size())
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("h_separation", UiKit.GAP)
	row.add_theme_constant_override("v_separation", UiKit.Space.TIGHT)
	for i in range(maxi(TeamFamiliarity.TEAM_ARRIVALS, men.size())):
		var crest := UiKit.club_marker(GameState.my_club, CREST + 2.0) as GuernseyCrest
		crest.name = "Pip_%d" % i
		if i < men.size():
			crest.code = str(int((men[i] as Dictionary).get("num", 0))) if int((men[i] as Dictionary).get("num", 0)) > 0 else ""
		else:
			crest.code = ""
			crest.modulate = Color(1, 1, 1, EMPTY)
		row.add_child(crest)
	return row


## What the men from other clubs take off the side this round, in points: red once it costs any.
static func _cost(points: int) -> Control:
	var cost := UiKit.hbox(UiKit.Space.ROOM)
	cost.name = "ChemistryCost"
	var pts := UiKit.figure(str(points), UiKit.HERO, UiKit.BAD if points > 0 else UiKit.TEXT)
	pts.name = "ChemistryPoints"
	cost.add_child(pts)
	var words := UiKit.vbox(0)
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_child(UiKit.line("points worse", UiKit.BODY, UiKit.TEXT, true))
	words.add_child(UiKit.line("this round", UiKit.SECONDARY, UiKit.MUTED))
	cost.add_child(words)
	return cost


## Rounds 1 to 7 as falling columns, each with what it costs over it; this side's round is lit.
static func _fade(step: int, ink: Color) -> Control:
	var chart := Control.new()
	chart.name = "ChemistryFade"
	chart.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chart.custom_minimum_size = Vector2(0, FADE_H * UiKit.text_scale)
	chart.set_meta("step", step)
	var values: Array = TeamFamiliarity.fade_points()
	chart.draw.connect(func() -> void:
		var fs := UiKit.px(UiKit.SECONDARY)
		var big := UiKit.px(UiKit.HEADING)
		var col_w := chart.size.x / float(values.size())
		var foot := chart.size.y - UiKit.FONT.get_height(fs) - UiKit.Space.TIGHT
		var tall := foot - UiKit.DISPLAY.get_height(big)
		for i in range(values.size()):
			var pts := float(values[i])
			var lit: bool = i == step
			var h := roundf(tall * pts / float(values[0]))
			var x := roundf(col_w * i)
			if h > 0.0:
				chart.draw_rect(Rect2(x + 3.0, foot - h, col_w - 6.0, h), ink if lit else UiKit.row_wash(ink, 0.34))
			chart.draw_string(UiKit.DISPLAY, Vector2(x, foot - h - UiKit.Space.TIGHT), str(int(pts)),
					HORIZONTAL_ALIGNMENT_CENTER, col_w, big, UiKit.TEXT if lit or step < 0 else UiKit.MUTED)
			chart.draw_string(UiKit.BOLD if lit else UiKit.FONT, Vector2(x, chart.size.y - UiKit.FONT.get_descent(fs)), "R%d" % (i + 1),
					HORIZONTAL_ALIGNMENT_CENTER, col_w, fs, UiKit.TEXT if lit or step < 0 else UiKit.MUTED)
		chart.draw_rect(Rect2(0, foot, chart.size.x, 1.0), UiKit.OUTLINE))
	return chart


## The men as rows, two across on a wide sheet.
static func _men_grid(men: Array, ink: Color, stacked: bool) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 1 if stacked or men.size() < 2 else 2
	grid.add_theme_constant_override("h_separation", UiKit.Space.GUTTER)
	grid.add_theme_constant_override("v_separation", UiKit.Space.PAD)
	for p: Dictionary in men:
		grid.add_child(_man_row(p, ink))
	return grid


## A man's row: his number, his name and what it takes off his footy, over how settled he is as a
## bar with its figure.
static func _man_row(p: Dictionary, ink: Color) -> Control:
	var row := UiKit.hbox(UiKit.GAP)
	row.name = "ChemistryMan_" + str(p["id"])
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(UiParts.guernsey(int(p.get("num", 0)), ink))
	var v := UiKit.vbox(UiKit.Space.THIN)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(v)
	var top := UiKit.hbox(UiKit.GAP)
	top.add_child(UiKit.person_line(GameDB.player_display_name(p), UiKit.BODY, UiKit.TEXT, true))
	top.add_child(UiKit.line("%s off his footy" % TeamFamiliarity.own_percent(p), UiKit.SECONDARY, UiKit.TEXT))
	v.add_child(top)
	var settled := UiKit.hbox(UiKit.GAP)
	settled.add_child(bar(TeamFamiliarity.value(p) / TeamFamiliarity.FULL, ink))
	var pct := UiKit.line("%d%%" % roundi(TeamFamiliarity.value(p)), UiKit.SECONDARY, UiKit.TEXT, true)
	pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pct.custom_minimum_size.x = UiKit.px(roundi(PCT_W))
	settled.add_child(pct)
	v.add_child(settled)
	return row
