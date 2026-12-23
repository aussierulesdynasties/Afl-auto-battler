extends RefCounted
## The pieces the draft room's screens share (the board, the Combine, the scouting list):
## the star of a listed prospect, a read of him on its plates, a table's row, the words at its
## two ends and the button that turns its page, a position's cell, and a class's results drawn
## as a crowd. Loaded by path (Parts), as PagedRows is.

## A table's row on a PC (px).
const ROW := 30.0
## The line under a list that turns its pages (px).
const PAGER := 34.0


## The star of a prospect on your scouting list; hollow, a place still free on it.
class Star extends Control:
	## Whether it is filled in.
	var full := true
	## Its colour.
	var ink := Color.WHITE

	func _init(is_full := true, the_ink := UiKit.AUTO_COLOUR) -> void:
		full = is_full
		ink = UiKit.TEXT if the_ink == UiKit.AUTO_COLOUR else the_ink
		name = "Listed"
		custom_minimum_size = Vector2(16, 16)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		tooltip_text = "On your scouting list." if full else ""

	func _draw() -> void:
		var points := PackedVector2Array()
		var mid := size / 2.0 + Vector2(0, 0.6)
		for i in range(10):
			var reach := 8.0 if i % 2 == 0 else 3.4
			points.append(mid + Vector2.UP.rotated(TAU * i / 10.0) * reach)
		if full:
			draw_colored_polygon(points, ink)
		else:
			points.append(points[0])
			draw_polyline(points, ink, 1.2, true)


## The words at a row's two ends, in the first of `ways` ([left, right], the fullest first)
## that fits its width: what gives way goes whole, nothing is cut and no type is set smaller.
## The parts are "Lead" and "Side".
class Ends extends Container:
	## What it may say, the fullest first: [left, right].
	var ways: Array = []
	## The words at its left.
	var lead: Label
	## The words at its right.
	var side: Label

	func _init(the_ways: Array, lead_ink: Color, side_ink: Color, side_bold := false) -> void:
		name = "Ends"
		ways = the_ways
		lead = UiKit.line(str(ways[0][0]), UiKit.BODY, lead_ink, true)
		lead.name = "Lead"
		side = UiKit.line(str(ways[0][1]), UiKit.SECONDARY, side_ink, side_bold)
		side.name = "Side"
		for l in [lead, side]:
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(l)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _get_minimum_size() -> Vector2:
		return Vector2(0, maxf(lead.get_combined_minimum_size().y, side.get_combined_minimum_size().y))

	func _notification(what: int) -> void:
		if what != NOTIFICATION_SORT_CHILDREN:
			return
		var way: Array = ways[-1]
		for one in ways:
			if _wide(lead, one[0]) + _beside(one[1]) <= size.x + 0.5:
				way = one
				break
		if lead.text != str(way[0]):
			lead.text = str(way[0])
		if side.text != str(way[1]):
			side.text = str(way[1])
		var taken := _beside(way[1])
		fit_child_in_rect(lead, Rect2(0, 0, maxf(0.0, size.x - taken), size.y))
		var w := _wide(side, way[1])
		fit_child_in_rect(side, Rect2(size.x - w, 0, w, size.y))

	## How wide these words are in a label's type.
	static func _wide(l: Label, words: String) -> float:
		return ceilf(l.get_theme_font("font").get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x)

	## The room the words at the right take, with the gap before them; none when there are none.
	func _beside(words: String) -> float:
		return 0.0 if words == "" else UiKit.GAP + _wide(side, words)


## A whole class's results in one test, as the crowd on a terrace: a block for every
## prospect who tested, stood where his result falls, the best at the right. A line marks
## the middle of the class.
class Crowd extends Control:
	## A block for each: [how good, from 0 (the last) to 1 (the best), its colour], those
	## that stand out first (they stand at the foot of their column).
	var marks: Array = []
	## Where the middle of the class falls, 0 to 1; under 0 for none.
	var middle := -1.0
	## How many different results lie between the last and the best.
	var steps := 1
	## The least a column is wide, its gap included.
	const COLUMN := 7.0
	## The tallest a block is, its gap included.
	const BLOCK := 7.0

	func _init(the_marks: Array, the_middle: float, the_steps: int, h: float) -> void:
		name = "Crowd"
		marks = the_marks
		middle = the_middle
		steps = maxi(1, the_steps)
		custom_minimum_size = Vector2(80, h)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			queue_redraw()

	func _draw() -> void:
		var columns := clampi(steps + 1, 2, maxi(2, floori(size.x / COLUMN)))
		var wide := size.x / columns
		var stood := PackedInt32Array()
		stood.resize(columns)
		var at := PackedInt32Array()
		for m in marks:
			var c := clampi(roundi(float(m[0]) * (columns - 1)), 0, columns - 1)
			at.append(c)
			stood[c] += 1
		var tallest := 1
		for n in stood:
			tallest = maxi(tallest, n)
		var ground := size.y - 1.0
		var step := minf(BLOCK, (ground - 1.0) / tallest)
		var gap := 1.0 if step >= 3.0 else 0.0
		if middle >= 0.0:
			var x := roundf(wide * (roundf(middle * (columns - 1)) + 0.5))
			draw_rect(Rect2(x - 1.0, 0, 2.0, ground), Color(UiKit.TEXT, 0.35))
		stood.fill(0)
		for i in marks.size():
			var c := at[i]
			stood[c] += 1
			draw_rect(Rect2(roundf(wide * c) + 0.5, ground - step * stood[c],
					maxf(2.0, roundf(wide) - 1.0), step - gap), marks[i][1])
		draw_rect(Rect2(0, ground, size.x, 1.0), UiKit.LINE)


## A bid's price met with later picks: a block for every pick that pays, as wide as the points
## it is worth, its number in it. What a pick keeps past the price is faint; what the picks
## leave owing is a bare slot.
class Payment extends Control:
	## The picks that pay, in the order they are used.
	var picks: Array = []
	## What each is worth, in draft points.
	var worth: Array = []
	## What there is to pay, in draft points.
	var price := 0
	## The blocks' colour.
	var ink := Color.WHITE

	func _init(the_picks: Array, the_worth: Array, the_price: int, the_ink: Color) -> void:
		name = "Payment"
		picks = the_picks
		worth = the_worth
		price = the_price
		ink = the_ink
		custom_minimum_size = Vector2(80, UiKit.px(UiKit.BODY) + UiKit.Space.PAD)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			queue_redraw()

	func _draw() -> void:
		var all := 0
		for w in worth:
			all += int(w)
		var per := size.x / maxf(1.0, float(maxi(all, price)))
		draw_rect(Rect2(Vector2.ZERO, size), UiKit.INK)
		var x := 0.0
		var fs := UiKit.px(UiKit.BODY)
		for i in picks.size():
			var w := float(int(worth[i])) * per
			var paid := clampf(price * per - x, 0.0, w)
			draw_rect(Rect2(x, 0, maxf(1.0, w - (1.0 if x + w < size.x - 1.0 else 0.0)), size.y), Color(ink, 0.35))
			draw_rect(Rect2(x, 0, maxf(1.0, paid - (1.0 if paid >= w and x + w < size.x - 1.0 else 0.0)), size.y), ink)
			var words := str(int(picks[i]))
			var wide := UiKit.DISPLAY.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			if wide + UiKit.GAP <= paid:
				draw_string(UiKit.DISPLAY, Vector2(x + UiKit.Space.CLOSE, roundf((size.y + fs * 0.7) / 2.0)), words,
						HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiKit.readable_on(ink))
			x += w


## His position's ink.
static func role_ink(p: Dictionary) -> Color:
	return UiKit.ROLE_COLOUR.get(str(p.get("role", "")).split("/")[0], UiKit.TEXT)


## Your club's ink for what suits your coach's game (draft fit): a red club (whose red stays
## off text, club_name_colour) uses its second, so the mark still reads as yours and never as
## white.
static func fit_colour(club: String) -> Color:
	var ink := UiKit.club_name_colour(UiKit.club_ink(club))
	if ink == UiKit.TEXT:
		ink = UiKit.club_name_colour(UiKit.club_ink_second(club))
	return ink


## One read on its plate ("66-70" over "OVR"); lit from the rating that lights a player's.
static func read_plate(read: String, caption: String) -> PanelContainer:
	return UiKit.plate(read, caption, UiKit.lit_rating(float(read.split("-")[0])), UiKit.HEADING)


## His OVR and his POT at the right of his row, side by side; `stack`: one over the other, each
## on one line, for a phone at the largest text.
static func read_plates(ovr: String, pot: String, stack: bool) -> BoxContainer:
	var plates: BoxContainer = UiKit.vbox(UiKit.Space.TIGHT) if stack else UiKit.hbox(UiKit.Space.TIGHT)
	plates.name = "Plates"
	plates.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for one in [[ovr, "OVR"], [pot, "POT"]]:
		plates.add_child(line_plate(one[0], one[1], UiKit.lit_rating(float(str(one[0]).split("-")[0]))) if stack
				else read_plate(one[0], one[1]))
	return plates


## A figure and its caption beside each other on one low plate ("66-70 OVR", "14 Round 2").
static func line_plate(figure: String, caption: String, lit := false) -> PanelContainer:
	var p := PanelContainer.new()
	p.name = "Plate"
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var h := UiKit.hbox(UiKit.Space.TIGHT)
	h.alignment = BoxContainer.ALIGNMENT_END
	p.add_child(h)
	var v := UiKit.figure(figure, UiKit.BODY)
	v.name = "Value"
	h.add_child(v)
	var c := UiKit.line(caption, UiKit.FINE, UiKit.MUTED)
	c.name = "Caption"
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(c)
	UiKit.set_plate(p, figure, lit)
	return p


## Stands a title bar's title at its left, beside the back arrow, where the bar holds the
## screen's pages as well.
static func title_left(bar: HBoxContainer) -> void:
	var stack := bar.get_node_or_null("TopBarTitle")
	if stack == null:
		return
	var title := stack.get_child(0) as Label
	var rule := stack.get_node("TopBarRule") as Control
	var place := func() -> void:
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		rule.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	bar.resized.connect(place)
	place.call()


## How tall a table's row is at the text size in use.
static func row_h() -> float:
	return maxf(ROW, float(UiKit.px(27)))


## A flat button the size of a table's row, shaded under the pointer; its contents go in
## the row it returns with it: [the button, the row].
static func row_button(node_name: String, call: Callable) -> Array:
	var b := Button.new()
	b.name = node_name
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.custom_minimum_size.y = row_h()
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for st in ["normal", "disabled", "focus"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	for st in ["hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(st, UiKit.row_hover())
	b.pressed.connect(call)
	var h := UiKit.hbox(UiKit.GAP)
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.offset_left = UiKit.GAP
	h.offset_right = -UiKit.GAP
	b.add_child(h)
	return [b, h]


## A cell of a table's row, as wide as its column; figures stand at its right.
static func cell(text: String, fs: int, colour: Color, bold: bool, w: int, right := false) -> Label:
	var l := UiKit.line(text, fs, colour, bold)
	l.custom_minimum_size.x = UiKit.px(w)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if right:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return l


## A button that turns a list's page.
static func turn(text: String, node_name: String) -> Button:
	var b := UiKit.btn(text, UiKit.SECONDARY)
	b.name = node_name
	b.custom_minimum_size = Vector2(88, PAGER)
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b


## Paints a position's cell (All when `role` is ""): raised and in its position's ink when
## it is the one chosen. The cells are too narrow for a corner tick beside the words.
static func paint_place(b: Button, role: String, on: bool) -> void:
	UiKit.paint_choice(b, on, true)
	var tick := b.get_node_or_null("ChoiceTick") as Control
	if tick != null:
		tick.visible = false
	if on and role != "":
		var sb := b.get_theme_stylebox("normal").duplicate() as StyleBoxFlat
		sb.border_color = UiKit.ROLE_COLOUR[role]
		for state in ["normal", "hover", "pressed", "hover_pressed"]:
			b.add_theme_stylebox_override(state, sb)


## A position's cell for a list that filters by position and has nothing more to say of it:
## its short word in its ink ("All" when `role` is "").
static func place_cell(node_name: String, role: String, on: bool, least: float) -> Button:
	var b := UiKit.btn("All" if role == "" else role, UiKit.BODY)
	b.name = node_name
	b.custom_minimum_size = Vector2(0, least)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	paint_place(b, role, on)
	if role != "":
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(c, UiKit.ROLE_COLOUR[role])
	return b
