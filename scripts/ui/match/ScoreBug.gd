class_name ScoreBug
extends HBoxContainer
## The score on the 3D picture, as a TV score bug (rule 2.107, director 2026-11-17:
## "we can put an on screen scoreboard like in ss2"): each club's guernsey and its
## points on its own colour, the quarter and the minute between them. It sits at
## the foot of the picture, in the middle, and takes no tap.
## The painted scoreboard over the flat oval is built from two parts kept here:
## NameBoard (a club's name on its colour) and Tally (its score on hung plates).

# Sized as on the board he chose (rule 2.107, option C): beside the Bench tab, 1.6 times
# its width and a little lower than its pill. Fixed, like the tab, not by the text size.
## The bug's height in px.
const H := 28.0          # the bug's height
## Each club's cell width in px.
const CELL_W := 57.0     # each club's cell
## The clock's width in px.
const MID_W := 36.0      # the clock between them
## The points' font size, fixed.
const SCORE_FS := 22
## The clock lines' font size, fixed.
const CLOCK_FS := 11
## The clock cell's colour.
const MID_COLOUR := Color(0.204, 0.227, 0.259, 0.92)

## The home club's points label.
var _home_score: Label
## The away club's points label.
var _away_score: Label
## The clock's top line (the quarter, or a stoppage's first word).
var _top: Label
## The clock's bottom line (the minute, or a stoppage's second word).
var _bottom: Label


## The two colours the clubs' names are painted on: the inks the screen's bars and names use
## (UiKit.club_ink_pair, so two alike clubs never share one), deepened until white type reads.
static func board_colours(home: String, away: String) -> Array:
	var out := []
	for ink: Color in UiKit.club_ink_pair(home, away):
		var c := ink
		var guard := 0
		while guard < 20 and UiKit.contrast(c, Color.WHITE) < 4.6:
			c = c.darkened(0.08)
			guard += 1
		out.append(c)
	return out


## A club's name painted on its own colour. The end by the clock is cut on the slant the game's
## bands have, with the club's other colour along the cut; the guernsey stands at the outer end.
class NameBoard extends MarginContainer:
	## How far the cut leans, in px, and how wide the other colour runs along it.
	const SLANT := 12.0
	const SLASH := 5.0
	## The sizes the name may take, largest first.
	const SIZES := [22, 20, 18, 16, 14]
	## The board's colour and the colour along its cut.
	var _face := Color.BLACK
	var _slash := Color.WHITE
	## The home club's board is on the left, its cut at the right; the away club's mirrors it.
	var _home := true
	## The club's name.
	var name_label: Label
	## The guernsey's width with its gap.
	var _marker_w := 0.0

	## Builds the board of `code` on `face`, `h` px tall.
	func setup(code: String, home: bool, face: Color, h: float) -> NameBoard:
		_home = home
		_face = face
		var far := -1.0
		for c: Color in GameDB.club_colours(code):
			var d := UiKit.colour_distance(c, face)
			if d > far:
				far = d
				_slash = c
		name = "NameBoard_%d" % (0 if home else 1)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		custom_minimum_size = Vector2(0, h)
		var inner := UiKit.GAP
		add_theme_constant_override("margin_left", inner if home else int(SLANT + SLASH))
		add_theme_constant_override("margin_right", int(SLANT + SLASH) if home else inner)
		var row := UiKit.hbox(UiKit.Space.CLOSE)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.alignment = BoxContainer.ALIGNMENT_BEGIN if home else BoxContainer.ALIGNMENT_END
		var marker := UiKit.club_marker(code, h - UiKit.Space.CLOSE)
		marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
		marker.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_marker_w = marker.get_combined_minimum_size().x + UiKit.Space.CLOSE
		name_label = UiKit.figure(GameDB.club_short(code), SIZES[0], Color.WHITE)
		name_label.clip_text = true
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if home else HORIZONTAL_ALIGNMENT_RIGHT
		name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(marker if home else name_label)
		row.add_child(name_label if home else marker)
		add_child(row)
		resized.connect(_fit)
		return self

	## The largest of SIZES at which the whole name fits, and a repaint of the board.
	func _fit() -> void:
		var room := size.x - SLANT - SLASH - UiKit.GAP - _marker_w
		var fs: int = SIZES[-1]
		for s: int in SIZES:
			if UiKit.DISPLAY.get_string_size(name_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(s)).x <= room:
				fs = s
				break
		UiKit.set_font_size(name_label, fs)
		queue_redraw()

	## The board, and the other colour along its cut.
	func _draw() -> void:
		var w := size.x
		var h := size.y
		if _home:
			var e := w - SLASH
			draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2(e, 0), Vector2(e - SLANT, h), Vector2(0, h)]), _face)
			draw_colored_polygon(PackedVector2Array([Vector2(e, 0), Vector2(w, 0), Vector2(w - SLANT, h), Vector2(e - SLANT, h)]), _slash)
		else:
			var e := SLANT + SLASH
			draw_colored_polygon(PackedVector2Array([Vector2(e, 0), Vector2(w, 0), Vector2(w, h), Vector2(SLASH, h)]), _face)
			draw_colored_polygon(PackedVector2Array([Vector2(SLANT, 0), Vector2(e, 0), Vector2(SLASH, h), Vector2(0, h)]), _slash)


## A score as the ground hangs it: one plate for each figure. The side in front has its plates painted
## (dark figures on cream), so who leads is seen before a figure is read; level, neither has.
class Tally extends Control:
	## A plate's width and height against its figure's size, and the gap between two plates in px.
	const PLATE_W := 0.64
	const PLATE_H := 0.94
	const GAP := 2.0
	## The score, as one label over the plates ("40").
	var label: Label
	## The points on show, and whether this side is in front.
	var points := 0
	var lit := false
	## The figure's size now (a role, before the text size).
	var _fs := 44

	## Builds the plates at figure size `fs`.
	func setup(fs: int) -> Tally:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_vertical = Control.SIZE_SHRINK_END
		label = Label.new()
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		add_child(label)
		_fs = fs
		show_points(0, false)
		return self

	## How wide `text` is hung at figure size `fs`.
	static func width_of(text: String, fs: int) -> float:
		return text.length() * (roundf(UiKit.px(fs) * PLATE_W) + GAP) - GAP

	## The figure size to hang the score at.
	func set_size_role(fs: int) -> void:
		if fs != _fs:
			_fs = fs
			_lay()

	## The score, and whether this side leads.
	func show_points(n: int, in_front: bool) -> void:
		points = n
		lit = in_front
		label.text = str(n)
		_lay()

	## Spaces the figures so each stands in the middle of its plate, and sizes the whole.
	func _lay() -> void:
		var fs := UiKit.px(_fs)
		var plate := roundf(fs * PLATE_W)
		var one := UiKit.DISPLAY.get_string_size("0", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var f := FontVariation.new()
		f.base_font = UiKit.DISPLAY
		f.spacing_glyph = roundi(plate + GAP - one)
		label.add_theme_font_override("font", f)
		label.add_theme_font_size_override("font_size", fs)
		label.add_theme_color_override("font_color", UiKit.BG if lit else UiKit.TEXT)
		var whole := Vector2(width_of(label.text, _fs), roundf(fs * PLATE_H))
		custom_minimum_size = whole
		size = whole
		label.position = Vector2(roundf((plate - one) / 2.0), 0)
		label.size = Vector2(whole.x, whole.y)
		label.pivot_offset = label.size / 2.0
		queue_redraw()

	## The plates, each with the shade of the one it hangs over.
	func _draw() -> void:
		var plate := roundf(UiKit.px(_fs) * PLATE_W)
		var face := StyleBoxFlat.new()
		face.bg_color = UiKit.TEXT if lit else UiKit.PANEL_ALT
		face.set_corner_radius_all(3)
		var y := (size.y - custom_minimum_size.y) / 2.0
		for i in label.text.length():
			var r := Rect2(i * (plate + GAP), y, plate, custom_minimum_size.y)
			draw_style_box(face, r)
			draw_rect(Rect2(r.position.x, r.end.y - 2.0, plate, 2.0), Color(0, 0, 0, 0.35))


## Builds the bug for the home and away clubs: the home cell, the two-line clock, the away cell. Gives
## itself; it takes no tap.
func setup(home: String, away: String) -> ScoreBug:
	name = "ScoreBug"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 0)
	var h := H
	add_child(_cell(home, true, h))
	var mid := PanelContainer.new()
	mid.name = "Clock"
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var msb := UiKit.style(MID_COLOUR, 0, 0)
	msb.set_border_width_all(0)
	mid.add_theme_stylebox_override("panel", msb)
	mid.custom_minimum_size = Vector2(MID_W, h)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", UiKit.Space.TUCK)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid.add_child(v)
	_top = UiKit.line("", UiKit.SECONDARY, Color.WHITE, true)
	_bottom = UiKit.line("", UiKit.SECONDARY, Color.WHITE, true)
	for l: Label in [_top, _bottom]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UiKit.set_font_size(l, CLOCK_FS, "font_size", true)  # fixed, as the board
		v.add_child(l)
	add_child(mid)
	add_child(_cell(away, false, h))
	return self


## A club's cell: its crest and points on its first colour, rounded on the outer side only. The crest sits
## outside the points; the points label is kept for show_score.
func _cell(code: String, home: bool, h: float) -> Control:
	var p := PanelContainer.new()
	p.name = "Home" if home else "Away"
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var r := UiKit.RADIUS
	var sb := UiKit.style(_club_colour(code), 0, r)
	sb.set_border_width_all(0)
	sb.content_margin_left = UiKit.Space.THIN
	sb.content_margin_right = UiKit.Space.THIN
	# Rounded on the outside only: the clock sits flush between the two cells.
	if home:
		sb.corner_radius_top_right = 0
		sb.corner_radius_bottom_right = 0
	else:
		sb.corner_radius_top_left = 0
		sb.corner_radius_bottom_left = 0
	p.add_theme_stylebox_override("panel", sb)
	p.custom_minimum_size = Vector2(CELL_W, h)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", UiKit.Space.SLIM)
	p.add_child(row)
	var crest := UiKit.club_marker(code, h - 4.0)
	crest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crest.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var score := UiKit.figure("0", UiKit.RATING, Color.WHITE)
	ClubDuel.on_colour(score)
	UiKit.set_font_size(score, SCORE_FS, "font_size", true)  # fixed, as the board
	score.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	score.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if home:
		row.add_child(crest)
		row.add_child(score)
		_home_score = score
	else:
		row.add_child(score)
		row.add_child(crest)
		_away_score = score
	return p


## The club's own first colour, the one its band leads with on the old scoreboard.
static func _club_colour(code: String) -> Color:
	var cols: Array = GameDB.club_colours(code)
	var c: Color = cols[0]
	c.a = 0.92
	return c


## Points only, as a TV bug shows them; the clock in two lines ("Q1" over "7'"),
## or a stoppage's name split over the two ("Half" over "time").
func show_score(home_pts: int, away_pts: int, clock: String) -> void:
	_home_score.text = str(home_pts)
	_away_score.text = str(away_pts)
	var at := clock.find(" ")
	if at < 0:
		at = clock.find("-")
		if at >= 0:
			_top.text = clock.substr(0, at)
			_bottom.text = clock.substr(at + 1)
			return
		_top.text = clock
		_bottom.text = ""
		return
	_top.text = clock.substr(0, at)
	_bottom.text = clock.substr(at + 1)
