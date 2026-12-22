class_name UiParts
extends RefCounted
## The kit's made-up parts: a row that opens something, a job's tick, a run of
## results, a stat as a bar, a state as a tile, a guernsey number. UiKit holds the
## colours, the type, the boxes and the buttons they are made of; a screen builds
## with both, so one thing looks one way on every screen.


## A row that is one big button. A Button does not measure what is put in it, so
## this one stands as tall as its content needs, at least `least`. Its content goes
## in `row`; dress() gives it its box.
class RowButton extends Button:
	## The content, left to right.
	var row := HBoxContainer.new()
	## The least the row is tall: a thumb's target.
	var least := 44.0:
		set(v):
			least = v
			_fit()
	var _pad := MarginContainer.new()

	func _init() -> void:
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_PASS
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_pad.set_anchors_preset(Control.PRESET_FULL_RECT)
		_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.name = "Row"
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", UiKit.Space.ROOM)
		_pad.add_child(row)
		add_child(_pad)
		_pad.minimum_size_changed.connect(_fit)

	## Its box: `edge` down the left side (none when transparent) on `bg` (none when
	## transparent), `pad` round the content; it lifts under a pointer and sinks
	## under a finger.
	func dress(edge := Color.TRANSPARENT, bg := UiKit.AUTO_COLOUR, pad := UiKit.Space.ROOM) -> void:
		var face := UiKit.PANEL_ALT if bg == UiKit.AUTO_COLOUR else bg
		var normal := UiKit.card_box(edge, pad, face)
		var clear := face.a == 0.0
		var hover := UiKit.card_box(edge, pad, Color(UiKit.TEXT, 0.05) if clear else face.lightened(0.05))
		var down := UiKit.card_box(edge, pad, Color(UiKit.TEXT, 0.09) if clear else face.darkened(0.15))
		add_theme_stylebox_override("normal", normal)
		add_theme_stylebox_override("hover", hover)
		add_theme_stylebox_override("pressed", down)
		add_theme_stylebox_override("hover_pressed", down)
		add_theme_stylebox_override("disabled", normal)
		add_theme_stylebox_override("focus", UiKit.focus_ring())
		_pad.add_theme_constant_override("margin_left", int(normal.content_margin_left))
		_pad.add_theme_constant_override("margin_right", pad)
		_pad.add_theme_constant_override("margin_top", mini(pad, UiKit.GAP))
		_pad.add_theme_constant_override("margin_bottom", mini(pad, UiKit.GAP))
		_fit()

	func _fit() -> void:
		custom_minimum_size.y = maxf(least * UiKit.text_scale, _pad.get_combined_minimum_size().y)


## A row that opens something, on its own face: what it is (bold, "Title"), what it
## says now under it ("Detail"), a short fact before the chevron ("Side", "0 of 8").
static func link_row(title: String, detail := "", side := "", edge := Color.TRANSPARENT) -> RowButton:
	var b := RowButton.new()
	b.dress(edge)
	var words := UiKit.vbox(UiKit.Space.HAIR)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.row.add_child(words)
	var t := UiKit.ellipsis(title, UiKit.BODY, UiKit.TEXT, true)
	t.name = "Title"
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_child(t)
	if detail != "":
		var d := UiKit.lbl(detail, UiKit.SECONDARY, UiKit.MUTED)
		d.name = "Detail"
		d.mouse_filter = Control.MOUSE_FILTER_IGNORE
		words.add_child(d)
	if side != "":
		var s := UiKit.line(side, UiKit.SECONDARY, UiKit.TEXT, true)
		s.name = "Side"
		s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		s.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.row.add_child(s)
	b.row.add_child(UiKit.chevron())
	b.least = 48.0
	UiKit.feel(b, "soft")
	return b


## A job's mark: an open ring while it waits, a GOOD disc with a tick when done.
class Tick extends Control:
	## Whether the job is done.
	var done := false:
		set(v):
			done = v
			queue_redraw()

	func _init(is_done := false) -> void:
		name = "Tick"
		done = is_done
		var s := float(UiKit.px(24))
		custom_minimum_size = Vector2(s, s)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size / 2.0
		var r := minf(size.x, size.y) / 2.0 - 1.0
		if not done:
			draw_arc(c, r - 1.0, 0.0, TAU, 40, UiKit.OUTLINE, 2.0, true)
			return
		draw_circle(c, r, UiKit.GOOD, true, -1.0, true)
		draw_polyline(PackedVector2Array([c + Vector2(-0.42, 0.02) * r, c + Vector2(-0.10, 0.34) * r,
				c + Vector2(0.45, -0.32) * r]), UiKit.INK, maxf(2.0, r * 0.22), true)


## A run of results as painted squares, oldest first ("W", "L", "D"): the letter in
## each, on green, red or grey. Each square is named "Result_W" and so on.
static func form_pills(results: String) -> HBoxContainer:
	var h := UiKit.hbox(UiKit.Space.THIN)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for ch in results:
		var good := ch == "W"
		var ink := UiKit.GOOD if good else (UiKit.BAD if ch == "L" else UiKit.MUTED)
		var p := PanelContainer.new()
		p.name = "Result_%s" % ch
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.custom_minimum_size = Vector2.ONE * float(UiKit.px(24))
		var sb := StyleBoxFlat.new()
		sb.bg_color = UiKit.INK.lerp(ink, 0.42)
		sb.set_corner_radius_all(3)
		p.add_theme_stylebox_override("panel", sb)
		var l := UiKit.line(ch, UiKit.SECONDARY, ink.lerp(UiKit.TEXT, 0.78), true)
		l.name = "Letter"
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		p.add_child(l)
		h.add_child(p)
	return h


## A stat as a bar: its name, how much of the most it could be, its figure at the
## end. A column of them lines up when they share `name_w`. The parts are "Name",
## "Meter" and "Value".
static func bar_row(what: String, value: String, share: float, ink := UiKit.AUTO_COLOUR,
		name_w := 132.0) -> HBoxContainer:
	var h := UiKit.hbox(UiKit.Space.ROOM)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.custom_minimum_size.y = float(UiKit.px(26))
	var n := UiKit.ellipsis(what, UiKit.BODY, UiKit.TEXT)
	n.name = "Name"
	n.size_flags_horizontal = Control.SIZE_FILL
	n.custom_minimum_size.x = float(UiKit.px(name_w))
	h.add_child(n)
	var m := UiKit.meter(share, UiKit.label_ink() if ink == UiKit.AUTO_COLOUR else ink, 9.0)
	m.name = "Meter"
	h.add_child(m)
	var v := UiKit.line(value, UiKit.BODY, UiKit.TEXT, true)
	v.name = "Value"
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.custom_minimum_size.x = float(UiKit.px(28))
	h.add_child(v)
	return h


## One state of something as a tile: what it is (MUTED), the word for it now (bold)
## and, given a share from 0 to 1, how much of it as a bar in `ink`. The parts are
## "Caption", "Word" and "Meter".
static func tile(caption: String, word: String, share := -1.0, ink := UiKit.AUTO_COLOUR) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", UiKit.card_box(Color.TRANSPARENT, UiKit.GAP))
	var v := UiKit.vbox(UiKit.Space.HAIR)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(v)
	var c := UiKit.ellipsis(caption, UiKit.FINE, UiKit.MUTED)
	c.name = "Caption"
	v.add_child(c)
	var w := UiKit.ellipsis(word, UiKit.BODY, UiKit.TEXT, true)
	w.name = "Word"
	v.add_child(w)
	if share >= 0.0:
		v.add_child(UiKit.spacer(UiKit.Space.HAIR))
		var m := UiKit.meter(share, ink, 6.0)
		m.name = "Meter"
		v.add_child(m)
	return p


## A guernsey number: the painted cut in the club's own ink, in a column wide enough
## for two figures, so the names after it line up. "" for a player without one.
static func guernsey(number: int, ink: Color, fs := UiKit.H2) -> Label:
	var l := UiKit.figure(str(number) if number > 0 else "", fs, ink)
	l.name = "Guernsey"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.custom_minimum_size.x = float(UiKit.px(roundi(fs * 1.3)))
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l


## A line of facts in one row, each a word in MUTED and its figure in bold TEXT
## ("Durability 77   Endurance 71"), going on to a second line rather than cutting.
## `facts` is [[word, figure], ...]; each pair is named "Fact".
static func fact_line(facts: Array, fs := UiKit.SECONDARY) -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.add_theme_constant_override("h_separation", UiKit.Space.PAD)
	flow.add_theme_constant_override("v_separation", UiKit.Space.TUCK)
	for f in facts:
		var pair := UiKit.hbox(UiKit.Space.TIGHT)
		pair.name = "Fact"
		pair.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pair.add_child(UiKit.line(str(f[0]), fs, UiKit.MUTED))
		pair.add_child(UiKit.line(str(f[1]), fs, UiKit.TEXT, true))
		flow.add_child(pair)
	return flow


## A figure over the word for it, for a row of two or three ("71.4" / "Team rating").
## The parts are "Value" and "Caption".
static func fact_pair(caption: String, value: String, ink: Color) -> VBoxContainer:
	var v := UiKit.vbox(UiKit.Space.TUCK)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var f := UiKit.figure(value, UiKit.H2, ink)
	f.name = "Value"
	f.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(f)
	var c := UiKit.line(caption, UiKit.FINE, UiKit.MUTED)
	c.name = "Caption"
	c.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(c)
	return v


## One point in a short list, a small square in `ink` before it: a list of facts reads
## as a list, not as a paragraph with odd line ends.
static func point(words: Control, ink := UiKit.AUTO_COLOUR) -> HBoxContainer:
	var h := UiKit.hbox(UiKit.Space.CLOSE)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dot := Bullet.new()
	dot.ink = UiKit.label_ink() if ink == UiKit.AUTO_COLOUR else ink
	h.add_child(dot)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(words)
	return h


## point()'s square, level with the first line of the words after it.
class Bullet extends Control:
	## Its colour.
	var ink := Color.WHITE

	func _init() -> void:
		custom_minimum_size = Vector2(6, UiKit.px(UiKit.BODY) * 1.3)
		size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_rect(Rect2(0, roundf(size.y / 2.0 - 3.0), 6, 6), ink)
