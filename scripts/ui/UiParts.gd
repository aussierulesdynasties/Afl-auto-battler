class_name UiParts
extends RefCounted
## The kit's made-up parts: a row that opens something, a job's tick, a run of
## results, a stat as a bar, a state as a tile, a guernsey number. UiKit holds the
## colours, the type, the boxes and the buttons they are made of; a screen builds
## with both, so one thing looks one way on every screen.


## The ground at dusk, for a page with nothing on it yet (nothing_yet).
const Dusk := preload("res://scripts/ui/DuskGround.gd")
## The most its painted board is wide.
const NOTHING_BOARD := 380.0
## The page width under which `nothing_yet` stands its picture in the middle: a phone's.
const NOTHING_NARROW := 600.0


## The mark at the end of a row that opens a page under it: an arrow head down while the page is closed, up while
## it is open.
class Fold extends Control:
	## Whether the page under the row is open.
	var open := false:
		set(v):
			open = v
			queue_redraw()

	func _init() -> void:
		name = "Fold"
		custom_minimum_size = Vector2(18, 18)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size * 0.5
		var tip := -4.0 if open else 4.0
		draw_polyline(PackedVector2Array([c + Vector2(-7, -tip), c + Vector2(0, tip), c + Vector2(7, -tip)]), UiKit.TEXT, 2.5, true)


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
	var _lines := VBoxContainer.new()

	func _init() -> void:
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_PASS
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_pad.set_anchors_preset(Control.PRESET_FULL_RECT)
		_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.name = "Row"
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", UiKit.Space.ROOM)
		row.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_lines.alignment = BoxContainer.ALIGNMENT_CENTER
		_lines.add_theme_constant_override("separation", UiKit.Space.THIN)
		_lines.add_child(row)
		_pad.add_child(_lines)
		add_child(_pad)
		_pad.minimum_size_changed.connect(_fit)
		# Words changed in place can measure the same as before once they have their width again: no
		# signal then, but the row is laid out.
		_pad.sort_children.connect(_fit)

	## Its box: `bg` (none when transparent), its own face tinted with `edge` (plain when
	## transparent), `pad` round the content; it lifts under a pointer and sinks
	## under a finger.
	func dress(edge := Color.TRANSPARENT, bg := UiKit.AUTO_COLOUR, pad := UiKit.Space.ROOM) -> void:
		var face := UiKit.PANEL_ALT if bg == UiKit.AUTO_COLOUR else bg
		if edge.a > 0.0 and face == UiKit.PANEL_ALT:
			face = UiKit.tinted("row", edge)
		var normal := UiKit.card_box(Color.TRANSPARENT, pad, face)
		var clear := face.a == 0.0
		var hover := UiKit.card_box(Color.TRANSPARENT, pad, Color(UiKit.TEXT, 0.05) if clear else face.lightened(0.05))
		var down := UiKit.card_box(Color.TRANSPARENT, pad, Color(UiKit.TEXT, 0.09) if clear else face.darkened(0.15))
		add_theme_stylebox_override("normal", normal)
		add_theme_stylebox_override("hover", hover)
		add_theme_stylebox_override("pressed", down)
		add_theme_stylebox_override("hover_pressed", down)
		add_theme_stylebox_override("disabled", normal)
		add_theme_stylebox_override("focus", UiKit.focus_ring())
		inset(int(normal.content_margin_left), pad, mini(pad, UiKit.GAP))

	## The clear space round its content: left, right, and above and below it.
	func inset(left: int, right: int, up_down: int) -> void:
		_pad.add_theme_constant_override("margin_left", left)
		_pad.add_theme_constant_override("margin_right", right)
		_pad.add_theme_constant_override("margin_top", up_down)
		_pad.add_theme_constant_override("margin_bottom", up_down)
		_fit()

	## Its content starts at the top where the row is stretched, so names level with a taller
	## neighbour's.
	func from_top() -> void:
		row.size_flags_vertical = Control.SIZE_FILL
		_lines.alignment = BoxContainer.ALIGNMENT_BEGIN

	## Puts `c` under the row, across its whole width.
	func under(c: Control) -> void:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_lines.add_child(c)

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


## A link row whose title is a sentence with names in it: it takes a second line where it needs
## one, and never ends in "…".
static func whole_title(b: RowButton) -> void:
	var t := b.find_child("Title", true, false) as Label
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING


## A player as a row that opens something, the one way he looks on a list: his number on
## his club's plate, his name in bold and a line of who he is under it
## ("Detail"), led by what matters most now in its own ink ("Status": out, unhappy).
## The caller puts his figures at the right (rating_plates) and any more lines under
## his name ("Who"). `club` "" for a man without one.
static func player_row(p: Dictionary, club: String, detail: String, status := "", status_ink := UiKit.AUTO_COLOUR) -> RowButton:
	var b := RowButton.new()
	var ink := UiKit.club_ink(club, UiKit.PANEL_ALT) if club != "" else UiKit.MUTED
	b.dress(Color.TRANSPARENT, UiKit.AUTO_COLOUR, UiKit.Space.CLOSE)
	b.least = 56.0
	b.row.add_theme_constant_override("separation", UiKit.Space.PAD)
	b.row.add_child(guernsey(int(p.get("num", 0)), ink))
	var who := UiKit.vbox(0)
	who.name = "Who"
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.alignment = BoxContainer.ALIGNMENT_CENTER
	who.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.row.add_child(who)
	var n := UiKit.person_line(GameDB.player_display_name(p))
	n.name = "PlayerName"
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	who.add_child(n)
	if status != "" or detail != "":
		# Side by side, or his details under it when the text is too big for both.
		var second := HFlowContainer.new()
		second.add_theme_constant_override("h_separation", UiKit.GAP)
		second.add_theme_constant_override("v_separation", 0)
		second.mouse_filter = Control.MOUSE_FILTER_IGNORE
		who.add_child(second)
		if status != "":
			var s := UiKit.line(status, UiKit.SECONDARY, UiKit.TEXT if status_ink == UiKit.AUTO_COLOUR else status_ink, true)
			s.name = "RowStatus"
			s.mouse_filter = Control.MOUSE_FILTER_IGNORE
			second.add_child(s)
		var d := UiKit.facts_line(detail.split(" · ", false), UiKit.SECONDARY, UiKit.MUTED)
		d.name = "RowIdentity"
		d.custom_minimum_size.x = minf(150.0, UiKit.FONT.get_string_size(d.choices[d.choices.size() - 1],
				HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(UiKit.SECONDARY)).x)
		d.mouse_filter = Control.MOUSE_FILTER_IGNORE
		second.add_child(d)
	UiKit.feel(b, "soft")
	return b


## A player's rating on its plate, and his potential beside it when `pot` is given
## (0 hides it): cream when he is a star, green with a ▲ when it has `risen`.
static func rating_plates(ovr: int, pot := 0, risen := false) -> HBoxContainer:
	var h := UiKit.hbox(UiKit.Space.TIGHT)
	h.name = "Plates"
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var o := UiKit.plate(("▲" if risen else "") + str(ovr), "OVR", UiKit.lit_rating(ovr), UiKit.NUMBER,
			UiKit.GOOD if risen else UiKit.AUTO_COLOUR)
	o.name = "RowOvr"
	h.add_child(o)
	if pot > 0:
		var t := UiKit.plate(str(pot), "POT", false, UiKit.NUMBER, UiKit.MUTED)
		t.name = "RowPot"
		h.add_child(t)
	return h


## Whose page this is: his number and his name large, what kind of player he is, then his
## rating and potential on their plates with `lines` beside them (how he is developing,
## his age and height), on a tint of his club's colour. `pot` is his
## potential in words: a rival's is a range. The parts are "Guernsey", "ProfileName",
## "ProfileType", "HeadWho" (the words' column), "ProfileOVR", "ProfilePOT", "HeadLines".
## `across`: all of it in one row ("HeadRow"), for a wide sheet, where more can stand at its end.
static func player_head(p: Dictionary, club: String, type: String, pot: String, lines: Array,
		across := false) -> PanelContainer:
	var known := club != "" and GameDB.clubs.has(club)
	var ground := UiKit.tinted("card", UiKit.club_wash(club)) if known else UiKit.PANEL_ALT
	var ink := UiKit.club_ink(club, ground) if known else UiKit.TEXT
	var box := PanelContainer.new()
	box.name = "PlayerHead"
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	var face := UiKit.card_box(ink, UiKit.Space.PAD, ground)
	box.add_theme_stylebox_override("panel", face)
	var v: BoxContainer = UiKit.hbox(UiKit.Space.SPREAD) if across else UiKit.vbox(UiKit.Space.ROOM)
	v.name = "HeadRow"
	box.add_child(v)
	if across:
		face.content_margin_top = UiKit.GAP
		face.content_margin_bottom = UiKit.GAP
	var top := UiKit.hbox(UiKit.Space.PAD)
	v.add_child(top)
	var num := guernsey(int(p.get("num", 0)), ink, HEAD_NUMBER)
	num.visible = num.text != ""
	top.add_child(num)
	if num.visible:
		(num as NumberPlate).stand_on(box)
	var who := UiKit.vbox(0)
	who.name = "HeadWho"
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(who)
	var n := UiKit.person_title(GameDB.player_display_name(p), UiKit.club_name_colour(ink))
	n.name = "ProfileName"
	n.autowrap_mode = TextServer.AUTOWRAP_OFF if across else TextServer.AUTOWRAP_WORD_SMART
	who.add_child(n)
	var t := UiKit.line(type, UiKit.BODY, UiKit.TEXT, true) if across else UiKit.lbl(type, UiKit.BODY, UiKit.TEXT, true)
	t.name = "ProfileType"
	who.add_child(t)
	var nums := UiKit.hbox(UiKit.Space.CLOSE)
	v.add_child(nums)
	var ovr := UiKit.plate(str(int(Rating.ovr(p))), "OVR", UiKit.lit_rating(Rating.ovr(p)), UiKit.RATING)
	ovr.name = "ProfileOVR"
	nums.add_child(ovr)
	var room := UiKit.plate(pot, "POT", false, UiKit.RATING, UiKit.MUTED)
	room.name = "ProfilePOT"
	nums.add_child(room)
	for one in [ovr, room]:
		(one as Control).custom_minimum_size.x = float(UiKit.px(64))
	var says := UiKit.vbox(UiKit.Space.HAIR)
	says.name = "HeadLines"
	says.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	says.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	nums.add_child(UiKit.spacer(0))
	nums.add_child(says)
	for l in lines:
		says.add_child(l)
	if across:
		for side: Control in [who, says]:
			side.size_flags_horizontal = Control.SIZE_FILL
	return box


## The guernsey number's size on player_head.
const HEAD_NUMBER := 46


## One tap picks one, as UiKit.choice_grid, each option with its own figure and a bar of
## how much of the most it could be. `options` is [[key, words, figure, share], ...];
## the buttons are named "<node_name>_<key>", their parts "Words", "Figure" and "Meter".
## on_pick(key) runs after the grid repaints. `least` is a row's least height: a thumb's
## target unless a pointer is what taps it.
static func figure_choices(node_name: String, options: Array, current: String, columns: int,
		on_pick: Callable, least := 48.0) -> GridContainer:
	var grid := GridContainer.new()
	grid.name = node_name
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", UiKit.Space.CLOSE)
	grid.add_theme_constant_override("v_separation", UiKit.Space.CLOSE)
	var buttons := {}
	var paint := func(on: String) -> void:
		for k in buttons:
			UiKit.paint_choice(buttons[k], str(k) == on)
	for o in options:
		var key := str(o[0])
		var b := RowButton.new()
		b.name = "%s_%s" % [node_name, key]
		b.tooltip_text = str(o[1])
		# Its right side stands clear of the chosen one's ticked corner.
		b.inset(UiKit.Space.ROOM, UiKit.Space.COLUMN, UiKit.Space.CLOSE)
		b.least = least
		b.row.add_theme_constant_override("separation", UiKit.Space.CLOSE)
		var w := UiKit.lbl(str(o[1]), UiKit.CHOICE, UiKit.TEXT, true)
		w.name = "Words"
		w.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		w.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		w.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.row.add_child(w)
		var f := UiKit.line(str(o[2]), UiKit.NAME, UiKit.TEXT, true)
		f.name = "Figure"
		f.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		f.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.row.add_child(f)
		var m := UiKit.meter(float(o[3]), UiKit.label_ink(), 5.0)
		m.name = "Meter"
		b.under(m)
		b.pressed.connect(func():
			paint.call(key)
			if on_pick.is_valid():
				on_pick.call(key))
		buttons[key] = b
		grid.add_child(b)
	paint.call(current)
	return grid


## The figures of a season side by side: each a figure over the word for it, all the
## same width, on one plate. `items` is [[figure, word], ...]; each is named "Stat". `fs` is the
## figures' size.
static func stat_strip(items: Array, fs := UiKit.NUMBER) -> PanelContainer:
	var p := PanelContainer.new()
	p.name = "StatStrip"
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := UiKit.style(UiKit.INK, UiKit.GAP, 4)
	sb.set_border_width_all(0)
	p.add_theme_stylebox_override("panel", sb)
	# The largest text needs the room between them for its words.
	var h := UiKit.hbox(UiKit.Space.HAIR if one_column() else UiKit.Space.CLOSE)
	p.add_child(h)
	for it in items:
		var v := UiKit.vbox(0)
		v.name = "Stat"
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.size_flags_stretch_ratio = 1.0
		h.add_child(v)
		var f := UiKit.figure(str(it[0]), fs)
		f.name = "Value"
		f.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(f)
		var c := UiKit.lbl(str(it[1]), UiKit.FINE if fs <= UiKit.NUMBER else UiKit.SECONDARY, UiKit.MUTED)
		c.name = "Caption"
		c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		# Its longest word whole, whatever the others have to give for it.
		c.custom_minimum_size.x = 1.0
		for word in str(it[1]).split(" ", false):
			c.custom_minimum_size.x = maxf(c.custom_minimum_size.x, ceilf(c.get_theme_font("font").get_string_size(
					word, HORIZONTAL_ALIGNMENT_LEFT, -1, c.get_theme_font_size("font_size")).x))
		v.add_child(c)
	return p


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


## The shortest bar two values can still be compared by.
const BAR_LEAST := 44.0
## The same at the largest text, where a short bar is lost beside big words.
const BAR_ROOMY := 120.0
## What a row with its bar under the name takes beyond one with it beside.
const UNDER_AIR := 14.0


## A club's stripes with its guernsey standing on them: the picture beside the words of a big
## moment that is still (the end of a career). It takes the room it is given and the guernsey grows
## with it. Beside the words (`leans`) its right edge slopes as the stripes do; over them it is
## straight. The club's ink runs along that edge.
class ClubStage extends Control:
	## How wide a stripe is, and how far the stripes lean for each unit down.
	const SW := 116.0
	const LEAN := 0.26
	## The line along the edge.
	const RIM := 5.0
	## The guernsey against the stage, and the smallest and largest it stands.
	const CREST := 0.62
	const CREST_LEAST := 96.0
	const CREST_MOST := 320.0

	## The club whose stage it is.
	var club := ""
	## Whether the words stand beside it, its right edge leaning.
	var leans := false
	var _stripes := ColorRect.new()
	var _crest := Control.new()

	func _init(code: String, beside: bool) -> void:
		name = "ClubStage"
		club = code
		leans = beside
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = true
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		var cols := GameDB.club_colours(code)
		var sh := Shader.new()
		sh.code = PremiershipCeremony.STRIPES
		var mat := ShaderMaterial.new()
		mat.shader = sh
		mat.set_shader_parameter("sw", SW)
		mat.set_shader_parameter("col_a", cols[0])
		mat.set_shader_parameter("col_b", cols[1])
		_stripes.name = "Stripes"
		_stripes.material = mat
		_stripes.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_stripes)
		var edge := Control.new()
		edge.name = "Edge"
		edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(edge)
		edge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		edge.draw.connect(func() -> void:
			var ink := UiKit.club_ink(club)
			if leans:
				edge.draw_line(Vector2(size.x, 0.0), Vector2(size.x - size.y * LEAN, size.y), ink, RIM, true)
			else:
				edge.draw_rect(Rect2(0.0, size.y - RIM, size.x, RIM), ink))
		_crest.name = "Crest"
		_crest.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_crest)
		resized.connect(_lay)

	func _lay() -> void:
		var run := size.y * LEAN
		var mat := _stripes.material as ShaderMaterial
		_stripes.size = size
		mat.set_shader_parameter("area", size)
		mat.set_shader_parameter("run", run)
		mat.set_shader_parameter("bottom", size.y)
		mat.set_shader_parameter("wipe", size.x if leans else size.x + run)
		var across := size.x - (run if leans else 0.0)
		var side := roundf(clampf(minf(size.y * CREST, across * 0.8), CREST_LEAST, CREST_MOST))
		if not is_equal_approx(_crest.size.x, side):
			UiKit.clear(_crest)
			_crest.size = Vector2(side, side)
			var g := UiKit.club_marker(club, side)
			_crest.add_child(g)
			g.size = _crest.size
			g.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_crest.position = (Vector2(size.x - (run / 2.0 if leans else 0.0), size.y) - _crest.size) / 2.0


## A stat as a bar: its name, how much of the most it could be, its figure at the
## end. A column of them lines up when they share `name_w`. The parts are "Name",
## "Meter" and "Value". Where the name leaves too short a bar beside it (BAR_LEAST; at the
## largest text BAR_ROOMY, or no `room` said), the bar runs under the name instead. `room` is how
## wide the row will be.
static func bar_row(what: String, value: String, share: float, ink := UiKit.AUTO_COLOUR,
		name_w := 132.0, fs := UiKit.BODY, room := INF) -> HBoxContainer:
	var h := UiKit.hbox(UiKit.Space.ROOM)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.custom_minimum_size.y = float(UiKit.px(roundi(fs * 1.62)))
	var n := UiKit.ellipsis(what, fs, UiKit.TEXT)
	n.name = "Name"
	var m := UiKit.meter(share, UiKit.label_ink() if ink == UiKit.AUTO_COLOUR else ink, 9.0)
	m.name = "Meter"
	var left := room - UiKit.px(name_w) - UiKit.px(28) - UiKit.Space.ROOM * 2.0
	var big := UiKit.text_scale > 1.2
	if name_w > 100.0 and (left < (BAR_ROOMY if big else BAR_LEAST) or (big and room == INF)):
		h.custom_minimum_size.y += UNDER_AIR
		var both := UiKit.vbox(UiKit.Space.THIN)
		both.mouse_filter = Control.MOUSE_FILTER_IGNORE
		both.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		both.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		both.add_child(n)
		both.add_child(m)
		h.add_child(both)
	else:
		n.size_flags_horizontal = Control.SIZE_FILL
		n.custom_minimum_size.x = float(UiKit.px(name_w))
		h.add_child(n)
		h.add_child(m)
	var v := UiKit.line(value, fs, UiKit.TEXT, true)
	v.name = "Value"
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.custom_minimum_size.x = float(UiKit.px(28))
	h.add_child(v)
	return h


## Rows down a column, as many as fit whole in the room it is given: the ones with no room
## are left out, last first, and `rest` says how many. Its width is its widest row's; it asks
## for no height.
class FitRows extends Container:
	## The room between two rows.
	var gap := 0.0
	## Where every row fits they share the height that is left, up to this much each (0: none of it).
	var most := 0.0
	## The line that stands last when rows are left out (closing), and what it says for `n` of them.
	var rest: Control = null
	## What stands for the first row where that one has no room (brief).
	var short: Control = null
	## The width each row was last laid out at.
	var _laid := {}
	var _say := Callable()

	func _init(p_gap := 0.0) -> void:
		gap = p_gap
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL

	func _get_minimum_size() -> Vector2:
		var w := 0.0
		for c in get_children():
			w = maxf(w, (c as Control).get_combined_minimum_size().x)
		return Vector2(w, 0.0)

	## Asks for room for the first `n` rows, and for the closing line when there are more.
	func least(n: int) -> void:
		var rows := get_children().filter(func(c): return c != rest and c != short)
		var tall := 0.0
		for c in rows.slice(0, n):
			tall += (c as Control).get_combined_minimum_size().y + gap
		if n < rows.size() and rest != null:
			tall += UiKit.FONT.get_height(UiKit.px(UiKit.SECONDARY)) + gap
		custom_minimum_size.y = maxf(0.0, tall - gap)

	## `line` stands in the first row's place where that one has no room.
	func brief(line: Control) -> void:
		short = line
		add_child(line)

	## `line` stands under the last row that fits when some do not; `say` is told how many.
	func closing(line: Control, say: Callable) -> void:
		rest = line
		_say = say
		add_child(line)

	func _notification(what: int) -> void:
		if what != NOTIFICATION_SORT_CHILDREN:
			return
		if size.x > 1.0 and is_visible_in_tree():
			for c in get_children():
				if _laid.get(c) != size.x:
					_laid[c] = size.x
					_wrap(c)
		var rows := get_children().filter(func(c): return c != rest and c != short)
		if short != null and not rows.is_empty():
			_stand_in(rows)
		var tall := rows.map(func(c): return (c as Control).get_combined_minimum_size().y)
		var fit := _fitting(tall, size.y)
		if rest != null and fit < rows.size():
			fit = _fitting(tall, size.y - rest.get_combined_minimum_size().y - gap)
		if most > 0.0 and fit > 0 and fit == rows.size():
			var each := floorf(minf(most, (size.y - gap * (fit - 1)) / fit))
			if each > float(tall.max()):
				tall.fill(each)
		var y := 0.0
		for i in rows.size():
			(rows[i] as Control).visible = i < fit
			fit_child_in_rect(rows[i], Rect2(0.0, y, size.x, float(tall[i])))
			y += float(tall[i]) + gap if i < fit else 0.0
		if rest == null:
			return
		rest.visible = fit > 0 and fit < rows.size()
		if rest.visible:
			_say.call(rows.size() - fit)
			fit_child_in_rect(rest, Rect2(0.0, y, size.x, rest.get_combined_minimum_size().y))

	## Lays a row out at the column's width at once, so its height is that of its wrapped words before it
	## is shown or left out: the engine lays out nothing inside a row that is out of sight, and it would
	## keep for good the height its words had before they had a width (a word a line).
	func _wrap(row: Control) -> void:
		row.visible = true
		row.size = Vector2(size.x, 0.0)
		_lay_out(row)

	static func _lay_out(c: Control) -> void:
		if c is Container:
			c.notification(NOTIFICATION_SORT_CHILDREN)
		for k in c.get_children():
			if k is Control and (k as Control).visible:
				_lay_out(k)
		c.update_minimum_size()

	## Puts the brief line in the first row's place in `rows` where that row has no room, the closing
	## line under it counted when not every row fits; the other one of the two goes out of sight. The one
	## that stands is shown with the rows, once: shown here and left out there, it would ask for another
	## layout without end.
	func _stand_in(rows: Array) -> void:
		var tall := rows.map(func(c): return (c as Control).get_combined_minimum_size().y)
		var room := size.y
		if rest != null and _fitting(tall, room) < rows.size():
			room -= rest.get_combined_minimum_size().y + gap
		if _fitting(tall, room) > 0:
			short.visible = false
		else:
			(rows[0] as Control).visible = false
			rows[0] = short

	## How many rows of these heights fit whole in `room`.
	func _fitting(tall: Array, room: float) -> int:
		var y := 0.0
		for i in tall.size():
			if y + float(tall[i]) > room + 0.5:
				return i
			y += float(tall[i]) + gap
		return tall.size()


## A stat over its own bar, for two or three side by side: its name and its figure on one
## line, the bar across their whole width under them. The parts are "Name", "Value" and
## "Meter".
static func stat_cell(what: String, value: String, share: float, ink := UiKit.AUTO_COLOUR) -> VBoxContainer:
	var c := UiKit.vbox(UiKit.Space.SLIM)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var h := UiKit.hbox(UiKit.Space.CLOSE)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(h)
	var n := UiKit.ellipsis(what, UiKit.BODY, UiKit.TEXT)
	n.name = "Name"
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(n)
	var v := UiKit.line(value, UiKit.BODY, UiKit.TEXT, true)
	v.name = "Value"
	h.add_child(v)
	var m := UiKit.meter(share, UiKit.label_ink() if ink == UiKit.AUTO_COLOUR else ink, 7.0)
	m.name = "Meter"
	c.add_child(m)
	return c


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
## for two figures, so the names after it line up. "" for a player without one. First in a
## RowButton it stands on a plate of his club's colour (NumberPlate).
static func guernsey(number: int, ink: Color, fs := UiKit.H2) -> Label:
	var l := NumberPlate.new()
	l.text = str(number) if number > 0 else ""
	l.ink = ink
	l.add_theme_font_override("font", UiKit.DISPLAY)
	UiKit.set_font_size(l, fs)
	l.add_theme_color_override("font_color", ink)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UiKit.shade(l, fs)
	l.name = "Guernsey"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.custom_minimum_size.x = float(UiKit.px(roundi(fs * 1.3)))
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l


## A turn in the season said large on one painted board, as a result is (ScoreBug.ResultBand): what it
## is in a few big words ("Bye", "Season over"), then `facts` under it, `club`'s guernsey at its far
## end. `lit` paints the board in the club's colour; otherwise the words stand on a dark one (it
## went against us). Words of a dozen letters or fewer: they never wrap.
static func moment(club: String, words: String, facts: Array, lit := true, node_name := "Moment") -> ScoreBug.ResultBand:
	var face := ScoreBug.deep(UiKit.club_ink(club))
	var ink := ScoreBug.type_on(face) if lit else UiKit.TEXT
	var big := UiKit.figure(words, UiKit.HERO, ink)
	big.name = "MomentWords"
	var under := ScoreBug.FactLines.new().setup(PackedStringArray(facts), UiKit.BODY, ink, true)
	under.name = "MomentFacts"
	if lit:
		ScoreBug.paint_on(big, face)
		ScoreBug.paint_on(under, face)
	var band := ScoreBug.ResultBand.new().setup([club], [face.darkened(0.45) if lit and not UiKit.is_yellow(face) else face],
			face if lit else UiKit.INK, ScoreBug.other_colour(club, face), big, under)
	band.name = node_name
	return band


## The guernsey a man wears, front on, `side` across, his own number on the chest: who a sheet is
## about, at the left of its title. A man with no number has his club's letters.
static func worn(club: String, number: int, side := 64.0) -> Control:
	var g := UiKit.club_marker(club, side)
	if g is GuernseyCrest and number > 0:
		(g as GuernseyCrest).code = str(number)
	g.name = "Worn"
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return g


## guernsey()'s label. First in a row that is a button, or on a face handed to `stand_on`,
## his number stands on a plate of his club's colour in that face's corner, its right side
## slanted as the scoreboard's club tabs are: whose man he is, before his name is read.
class NumberPlate extends Label:
	## How far the plate's top leans past its foot.
	const LEAN := 8.0
	## Clear space over or under the number the plate closes, so it runs edge to edge.
	const CLOSE_IN := 18.0
	## The least air between the plate and the words after it.
	const AIR := 8.0
	## The club's ink, the plate's colour (UiKit.plate_fill).
	var ink := Color.WHITE
	var _face: Control = null
	## Room held on its right in a tight row, so the next words clear the lean.
	var _held := 0.0

	func _notification(what: int) -> void:
		if what != NOTIFICATION_ENTER_TREE or _face != null or text == "":
			return
		var up := get_parent()
		if up != null and up.get_child(0) == self:
			while up != null and not (up is RowButton) and up is Container:
				up = up.get_parent()
			if up is RowButton and (up as RowButton).row == get_parent():
				stand_on(up)

	## The room the plate holds on its right in a row whose parts stand `apart` px from each other.
	static func held(apart: float) -> float:
		return maxf(0.0, UiKit.Space.THIN + LEAN + AIR - apart)

	## Paints the plate on `face`, under this number.
	func stand_on(face: Control) -> void:
		_face = face
		var fill := UiKit.plate_fill(ink)
		add_theme_color_override("font_color", UiKit.primary_label(fill))
		add_theme_constant_override("shadow_offset_x", 0)
		add_theme_constant_override("shadow_offset_y", 0)
		add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
		horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_held = held((get_parent() as Control).get_theme_constant("separation"))
		var room := StyleBoxEmpty.new()
		room.content_margin_right = _held
		add_theme_stylebox_override("normal", room)
		# Larger text needs the room for the words: the plate is as wide as two figures, no more.
		if UiKit.text_scale > 1.0:
			var two := get_theme_font("font").get_string_size("00", HORIZONTAL_ALIGNMENT_LEFT, -1, get_theme_font_size("font_size")).x
			custom_minimum_size.x = minf(custom_minimum_size.x, ceilf(two))
		custom_minimum_size.x += _held
		face.draw.connect(_paint.bind(fill))
		item_rect_changed.connect(face.queue_redraw)
		(get_parent() as Control).item_rect_changed.connect(face.queue_redraw)

	func _paint(fill: Color) -> void:
		if not is_visible_in_tree():
			return
		var at := _face.get_global_transform().affine_inverse() * get_global_transform()
		var mine := Rect2(at.origin, size)
		var line := get_parent() as Control
		var over := (_face.get_global_transform().affine_inverse() * line.get_global_transform()).origin.y
		var top := 0.0 if over < CLOSE_IN else over
		var foot := over + line.size.y
		if _face.size.y - foot < CLOSE_IN:
			foot = _face.size.y
		var right := mine.end.x - _held + UiKit.Space.THIN
		var box := StyleBoxFlat.new()
		box.bg_color = fill
		box.corner_radius_top_left = UiKit.RADIUS if top == 0.0 else 0
		box.corner_radius_bottom_left = UiKit.RADIUS if foot == _face.size.y else 0
		_face.draw_style_box(box, Rect2(0, top, right, foot - top))
		_face.draw_colored_polygon(PackedVector2Array([Vector2(right - 1.0, top), Vector2(right + LEAN, top),
				Vector2(right, foot), Vector2(right - 1.0, foot)]), fill)


## One thing a choice moves, as a line: its icon (StakeIcons.OF) in `ink`, what moves and
## by how much in bold ("Words") and, under it, what that hangs on ("When": "30% chance",
## "if we win").
static func stake(what: String, words: String, when: String, ink: Color) -> HBoxContainer:
	var h := UiKit.hbox(UiKit.Space.CLOSE)
	h.name = "Stake"
	var icon := TextureRect.new()
	icon.name = "Icon"
	icon.texture = StakeIcons.texture(what, UiKit.px(STAKE_ICON), ink, STAKE_STROKE)
	icon.custom_minimum_size = Vector2.ONE * float(UiKit.px(STAKE_ICON))
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(icon)
	var v := UiKit.vbox(UiKit.Space.HAIR)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var w := UiKit.lbl(words, UiKit.SECONDARY, UiKit.TEXT, true)
	w.name = "Words"
	v.add_child(w)
	if when != "":
		var cond := UiKit.lbl(when, UiKit.SECONDARY, UiKit.TEXT)
		cond.name = "When"
		v.add_child(cond)
	return h


## A stake's icon against SECONDARY text, and the width of its line.
const STAKE_ICON := 19
const STAKE_STROKE := 2.3
## The least room a side's "when it holds" asks for: in less it runs on to a second line.
const HOLDS_W := 118.0


## True where two columns of words side by side are too narrow to read: the largest text on
## a phone.
static func one_column() -> bool:
	var loop := Engine.get_main_loop() as SceneTree
	return UiKit.text_scale > 1.2 and loop != null and loop.root.get_visible_rect().size.x < 600.0


## A choice's two sides: what it gains on the left, what it costs on the right, a hairline
## between them (one over the other when not `beside`, or in one_column()). `gain` and `cost`
## are lines for stake(): [[what, words, when], ...]; `gain_when` and `cost_when` say when that
## side of it holds ("In September"). The columns are named "Gain" and "Cost", their headings
## "Mark".
static func stakes(gain: Array, cost: Array, beside := true, gain_when := "", cost_when := "") -> BoxContainer:
	beside = beside and not one_column()
	var cols := BoxContainer.new()
	cols.name = "Stakes"
	cols.vertical = not beside
	cols.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", UiKit.Space.ROOM if beside else UiKit.GAP)
	for side in [["Gain", "Gain", gain_when, gain], ["Cost", "Consequence", cost_when, cost]]:
		if beside and cols.get_child_count() > 0:
			var rule := ColorRect.new()
			rule.color = UiKit.LINE
			rule.custom_minimum_size = Vector2(1, 0)
			rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cols.add_child(rule)
		var ink := UiKit.stake_ink(str(side[1]))
		var col := UiKit.vbox(UiKit.Space.THIN)
		col.name = str(side[0])
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.size_flags_stretch_ratio = 1.0
		cols.add_child(col)
		# When it holds goes beside the heading, or under it where there is no room.
		var head := HFlowContainer.new()
		head.mouse_filter = Control.MOUSE_FILTER_IGNORE
		head.add_theme_constant_override("h_separation", UiKit.Space.CLOSE)
		head.add_theme_constant_override("v_separation", 0)
		var mark := UiKit.line(str(side[1]), UiKit.SECONDARY, ink, true)
		mark.name = "Mark"
		# On the first line of what stands beside it, when that runs to two.
		mark.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		head.add_child(mark)
		if str(side[2]) != "":
			var holds := str(side[2])
			var when := UiKit.lbl(holds, UiKit.SECONDARY, UiKit.TEXT)
			when.name = "Holds"
			when.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			when.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			when.custom_minimum_size.x = minf(HOLDS_W, UiKit.FONT.get_string_size(holds,
					HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(UiKit.SECONDARY)).x + 1.0)
			head.add_child(when)
		col.add_child(head)
		for s in side[3]:
			col.add_child(stake(str(s[0]), str(s[1]), str(s[2]), ink))
	return cols


## A line of facts in one row, each a word in MUTED and its figure in bold TEXT
## ("Durability 77   Endurance 71"), going on to a second line rather than cutting.
## `facts` is [[word, figure], ...], a figure "" for a word alone; each pair is named "Fact".
## `ink` is the words' colour.
static func fact_line(facts: Array, fs := UiKit.SECONDARY, ink := UiKit.MUTED) -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.add_theme_constant_override("h_separation", UiKit.Space.PAD)
	flow.add_theme_constant_override("v_separation", UiKit.LINE_AIR)
	for f in facts:
		var pair := UiKit.hbox(UiKit.Space.TIGHT)
		pair.name = "Fact"
		pair.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pair.add_child(UiKit.line(str(f[0]), fs, ink))
		if str(f[1]) != "":
			pair.add_child(UiKit.line(str(f[1]), fs, UiKit.TEXT, true))
		flow.add_child(pair)
	return flow


## A figure over the word for it, for a row of two or three ("71.4" / "Team rating").
## The parts are "Value" and "Caption".
static func fact_pair(caption: String, value: String, ink: Color) -> VBoxContainer:
	var v := UiKit.vbox(UiKit.Space.SLIM)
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


## Something that wants your answer: a panel with a coloured edge along its top, its
## title painted, a guernsey before it when a club is asking, and a column named
## "Words" for what is asked and the answers (answer_box). `edge` is your club's colour
## unless the asking club's is given.
static func ask_card(title: String, club := "", edge := UiKit.AUTO_COLOUR) -> PanelContainer:
	var p := UiKit.panel(UiKit.PANEL, UiKit.Space.PAD)
	var sb := p.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	UiKit.rim(sb, edge if edge != UiKit.AUTO_COLOUR else (UiKit.club_ink(club) if club != "" else UiKit.team_wash()))
	p.add_theme_stylebox_override("panel", sb)
	var v := UiKit.vbox(UiKit.GAP)
	v.name = "Words"
	p.add_child(v)
	var h := UiKit.hbox(UiKit.Space.ROOM)
	if club != "":
		h.add_child(UiKit.club_marker(club, 34.0))
	var t := UiKit.sheet_title(title)
	t.name = "AskTitle"
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(t)
	v.add_child(h)
	return p


## An answer's button: its words at the left, over what it does, wrapping rather than
## cutting a long one, with a chevron at its right end.
static func answer_button(words: String) -> Button:
	var b := UiKit.btn(words, UiKit.NAME, false)
	b.custom_minimum_size = Vector2(0, 48)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		var face := b.get_theme_stylebox(state).duplicate() as StyleBox
		face.content_margin_left = UiKit.Space.PAD
		face.content_margin_right = UiKit.Space.PAD * 2.0
		b.add_theme_stylebox_override(state, face)
	var go := UiKit.chevron(UiKit.TEXT)
	go.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	go.offset_left = -float(UiKit.Space.PAD * 2)
	go.offset_right = -float(UiKit.Space.CLOSE)
	go.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	go.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	b.add_child(go)
	return b


## Makes an answer's button the top of its card, edge to edge, its lower corners square.
static func answer_top(b: Button) -> void:
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		var face := b.get_theme_stylebox(state) as StyleBoxFlat
		if face != null:
			face.corner_radius_bottom_left = 0
			face.corner_radius_bottom_right = 0


## One answer as one card: its button is the card's top, edge to edge, then everything it
## does, so no gain or cost can be read as the next answer's. A head that is no button (a
## person's row) stands inside the card with the rest.
static func answer_box(button: Control, what: Array) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var face := answer_face()
	p.add_theme_stylebox_override("panel", face)
	var v := UiKit.vbox(UiKit.GAP)
	if button is Button:
		var inside := UiKit.vbox(0)
		p.add_child(inside)
		answer_top(button as Button)
		inside.add_child(button)
		var pad := MarginContainer.new()
		pad.mouse_filter = Control.MOUSE_FILTER_PASS
		for side in ["left", "right"]:
			pad.add_theme_constant_override("margin_" + side, UiKit.Space.PAD)
		for side in ["top", "bottom"]:
			pad.add_theme_constant_override("margin_" + side, UiKit.GAP)
		face.set_content_margin_all(0)
		inside.add_child(pad)
		pad.add_child(v)
	else:
		p.add_child(v)
		v.add_child(button)
	for c in what:
		v.add_child(c)
	return p


## The box an answer stands in.
static func answer_face() -> StyleBoxFlat:
	var sb := UiKit.style(UiKit.PANEL_ALT, UiKit.GAP, UiKit.RADIUS)
	sb.set_border_width_all(0)
	return sb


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


## How much more or less a thing counts, drawn: a mark in the middle, a bar to its right
## for more and to its left for less. Half as much again (or half as much) fills its side.
class Swing extends Control:
	## -1 (half as much, or less) to 1 (half as much again, or more).
	var share := 0.0

	func _init(mult := 1.0) -> void:
		share = clampf((mult - 1.0) / 0.5, -1.0, 1.0)
		custom_minimum_size = Vector2(56, 9)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var mid := roundf(size.x / 2.0)
		draw_rect(Rect2(Vector2.ZERO, size), UiKit.INK)
		var w := absf(share) * (mid - 1.0)
		draw_rect(Rect2(mid if share > 0.0 else mid - w, 0, w, size.y), UiKit.label_ink())
		draw_rect(Rect2(mid - 1.0, -3, 2, size.y + 6), UiKit.TEXT)


## A sheet's foot: what to know before you press (`words`, or null) and its buttons,
## the last of them the one that does it. On a phone the words stand over the buttons,
## which share the row, the last one widest (one under the other when larger text leaves
## them no room side by side); on a wide screen the words are at the left and the buttons,
## sized to what they say, at the right.
static func foot(footer: Container, words: Control, buttons: Array, wide: bool) -> void:
	var stacked := not wide and UiKit.text_scale > 1.15 and buttons.size() > 1 \
			and _side_by_side(buttons) > UiKit.view_width(footer) - FOOT_SIDES
	var row: BoxContainer = UiKit.vbox(UiKit.Space.CLOSE) if stacked else UiKit.hbox(UiKit.GAP)
	row.name = "FootButtons"
	if words != null:
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if wide:
			row.add_child(words)
		else:
			footer.add_child(words)
	elif wide:
		row.alignment = BoxContainer.ALIGNMENT_END
	for i in range(buttons.size()):
		var b: Button = buttons[i]
		b.custom_minimum_size = Vector2(FOOT_W[1 if i == buttons.size() - 1 else 0] if wide else 0.0, 48.0)
		b.size_flags_horizontal = Control.SIZE_SHRINK_END if wide else Control.SIZE_EXPAND_FILL
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.size_flags_stretch_ratio = 2.0 if i == buttons.size() - 1 and buttons.size() > 1 else 1.0
		row.add_child(b)
	footer.add_child(row)


## How wide `buttons` are in one row, each no narrower than its words. A button that isn't on
## screen yet can't say: its words are measured in its own face.
static func _side_by_side(buttons: Array) -> float:
	var w := float(UiKit.GAP) * (buttons.size() - 1)
	for b: Button in buttons:
		var words := b.get_theme_font("font").get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
				b.get_theme_font_size("font_size")).x + b.get_theme_stylebox("normal").get_minimum_size().x
		w += maxf(words, b.get_combined_minimum_size().x if b.text == "" else 0.0)
	return w


## The least a foot()'s buttons are wide on a wide screen: any of them, and the last.
const FOOT_W := [140.0, 220.0]
## What a sheet's two sides take of a phone's width.
const FOOT_SIDES := 56.0


## What a football word means, as its sheet says it: the word painted, what kind of
## thing it is under it in `ink`, what it does, and each rule after that as a point.
## Returns the labels in that order ([word, kind, what it does, rules...]) for the
## caller to name.
static func meaning(v: Container, word: String, kind: String, lines: Array, ink := UiKit.AUTO_COLOUR) -> Array:
	var tone := UiKit.label_ink() if ink == UiKit.AUTO_COLOUR else ink
	var head := UiKit.vbox(0)
	v.add_child(head)
	var title := UiKit.sheet_title(word)
	head.add_child(title)
	var what := UiKit.lbl(kind, UiKit.BODY, tone, true)
	head.add_child(what)
	var out: Array = [title, what]
	for i in range(lines.size()):
		var l := UiKit.lbl(str(lines[i]), UiKit.BODY, UiKit.TEXT)
		out.append(l)
		v.add_child(l if i == 0 else point(l, tone))
	return out


## A great's goodbye (Farewell) from his row on the almanac's page: his name over what kind of
## goodbye it is, then its short paragraphs.
static func goodbye(legend: Dictionary) -> VBoxContainer:
	var told: Dictionary = legend.get("farewell", {})
	var v := UiKit.vbox(UiKit.GAP)
	v.name = "Goodbye"
	var head := UiKit.vbox(UiKit.Space.TIGHT)
	v.add_child(head)
	head.add_child(UiKit.lbl(str(legend.get("name", "")), UiKit.SECONDARY, UiKit.HEAD, true))
	head.add_child(UiKit.lbl(str(told.get("title", "")), UiKit.NAME, UiKit.TEXT, true))
	for para in told.get("paras", []):
		v.add_child(UiKit.lbl(str(para), UiKit.BODY))
	# Who got his number (GreatNumbers), once you have given it.
	if str(legend.get("number", "")) != "":
		var number := UiKit.lbl(str(legend["number"]), UiKit.BODY)
		number.name = "GoodbyeNumber"
		v.add_child(number)
	return v


## A page with nothing on it yet, `tall` high: the ground at dusk, what the page waits for on its painted
## board (`says_on_it`, two to four words), and on the turf what will stand here and when (`says`). Only where the
## message is all the page holds: one empty part of a page says it in a line. On a phone the picture is a little
## taller than it is broad and stands in the middle of the page: the whole height would be mostly sky.
static func nothing_yet(says_on_it: String, says: String, tall: float, node_name := "NothingYet") -> VBoxContainer:
	var v := UiKit.vbox(UiKit.Space.LOOSE)
	v.name = node_name
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.custom_minimum_size.y = tall
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ground: Control = Dusk.hang(150.0, UiKit.team_button(), says_on_it).inside(NOTHING_BOARD)
	ground.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(ground)
	v.resized.connect(func():
		var narrow := v.size.x < NOTHING_NARROW
		ground.size_flags_vertical = Control.SIZE_SHRINK_CENTER if narrow else Control.SIZE_EXPAND_FILL
		ground.custom_minimum_size.y = maxf(150.0, minf(v.size.x * 1.2, v.size.y - 100.0 * UiKit.text_scale)) if narrow else 150.0)
	var pad := MarginContainer.new()
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_theme_constant_override("margin_left", UiKit.Space.GUTTER)
	pad.add_theme_constant_override("margin_right", UiKit.Space.GUTTER)
	pad.add_theme_constant_override("margin_bottom", UiKit.Space.GUTTER)
	var words := UiKit.lbl(says, UiKit.NAME, UiKit.TEXT)
	words.name = "NothingSays"
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pad.add_child(words)
	v.add_child(pad)
	return v
