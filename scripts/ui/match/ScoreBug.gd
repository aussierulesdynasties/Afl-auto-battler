class_name ScoreBug
extends HBoxContainer
## The score on the 3D picture, as a TV score bug (rule 2.107, director 2026-11-17:
## "we can put an on screen scoreboard like in ss2"): each club's guernsey and its
## points on its own colour, the quarter and the minute between them. It sits at
## the foot of the picture, in the middle, and takes no tap.
## The painted scoreboard over the flat oval is built from two parts kept here:
## NameBoard (a club's name on its colour) and Tally (its score on hung plates); LowBoard is that
## scoreboard as one low row, for a sheet that covers the real one.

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
const CLOCK_FS := UiKit.FINE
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
## (UiKit.club_ink_pair, so two alike clubs never share one), deepened until the type on them reads (deep).
static func board_colours(home: String, away: String) -> Array:
	var out := []
	for ink: Color in UiKit.club_ink_pair(home, away):
		out.append(deep(ink))
	return out


## The colour a club's name is painted on: its ink darkened until white type reads on it. A yellow has no dark
## shade of its own, only olive, so it keeps its gold and takes dark type (type_on).
static func deep(ink: Color) -> Color:
	if UiKit.is_yellow(ink):
		return ink
	var c := ink
	var guard := 0
	while guard < 20 and UiKit.contrast(c, Color.WHITE) < 4.6:
		c = c.darkened(0.08)
		guard += 1
	return c


## The colour of type on a painted `face`: dark on a yellow club's gold, white on every other club's.
static func type_on(face: Color) -> Color:
	return UiKit.INK if UiKit.is_yellow(face) else Color.WHITE


## Paints `l` to stand on `face`. Dark type on gold lies flat: a shade under it would only smudge it.
static func paint_on(l: Label, face: Color) -> void:
	l.add_theme_color_override("font_color", type_on(face))
	if UiKit.is_yellow(face):
		l.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)


## The club's colour that stands out most from `face`: the stripe along a painted board's cut.
static func other_colour(code: String, face: Color) -> Color:
	var out := Color.WHITE
	var far := -1.0
	for c: Color in GameDB.club_colours(code):
		var gap := UiKit.colour_distance(c, face)
		if gap > far:
			far = gap
			out = c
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
		_slash = ScoreBug.other_colour(code, face)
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
		ScoreBug.paint_on(name_label, face)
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
	## A plate's width and height against its figure's size, and the gap between two plates in px. The
	## figure all but fills its plate, as a ground's do.
	const PLATE_W := 0.54
	const PLATE_H := 0.82
	const GAP := 2.0
	## How tall a painted figure is against its size.
	const DIGIT_H := 0.69
	## The score, as one label over the plates ("40").
	var label: Label
	## The points on show, and whether this side is in front.
	var points := 0
	var lit := false
	## The figure's size now (a role, before the text size).
	var _fs := UiKit.HERO

	## Builds the plates at figure size `fs`.
	func setup(fs: int) -> Tally:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_vertical = Control.SIZE_SHRINK_END
		label = Label.new()
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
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
		UiKit.set_font_size(label, _fs)
		label.add_theme_color_override("font_color", UiKit.BG if lit else UiKit.TEXT)
		var whole := Vector2(width_of(label.text, _fs), roundf(fs * PLATE_H))
		custom_minimum_size = whole
		size = whole
		# The figure itself in the plate's middle, not its line: the type sits high in its line.
		label.position = Vector2(roundf((plate - one) / 2.0),
				roundf((whole.y + fs * DIGIT_H) / 2.0 - UiKit.DISPLAY.get_ascent(fs)))
		label.size = Vector2(whole.x, 0)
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


## The scoreboard as one low row, for a sheet that covers the real one: each club's name on its colour at
## the outer ends, then its goals and behinds and its points on hung plates, and between the two which
## break it is and who leads by how much.
class LowBoard extends PanelContainer:
	## The points' figure size.
	const POINTS := UiKit.RATING
	## The least the row is tall, in px.
	const LOW_H := 42.0

	## Builds the row: the two clubs' goals and behinds ([home, away]), the break's name and the lead in words.
	func setup(home: String, away: String, goals: Array, behinds: Array, word: String, lead: String) -> LowBoard:
		name = "BreakBand"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ground := UiKit.style(UiKit.INK, 0, 0)
		ground.set_border_width_all(0)
		add_theme_stylebox_override("panel", ground)
		var h := maxf(LOW_H, roundf(UiKit.px(POINTS) * ScoreBug.Tally.PLATE_H) + UiKit.GAP)
		var faces := ScoreBug.board_colours(home, away)
		var pts := [int(goals[0]) * 6 + int(behinds[0]), int(goals[1]) * 6 + int(behinds[1])]
		var row := UiKit.hbox(UiKit.Space.ROOM)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(row)
		var sides := []
		for side in [0, 1]:
			var board := ScoreBug.NameBoard.new().setup(home if side == 0 else away, side == 0, faces[side], h)
			var kicked := UiKit.figure("%d.%d" % [int(goals[side]), int(behinds[side])], UiKit.HEADING)
			kicked.name = "BreakKicked_%d" % side
			kicked.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var points := ScoreBug.Tally.new().setup(POINTS)
			points.name = "BreakPoints_%d" % side
			points.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			points.show_points(pts[side], pts[side] > pts[1 - side])
			sides.append([board, kicked, points])
		var mid := UiKit.vbox(0)
		mid.alignment = BoxContainer.ALIGNMENT_CENTER
		mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var title := UiKit.figure(word, UiKit.HEADING)
		title.name = "BreakTitle"
		var by := UiKit.line(lead, UiKit.SECONDARY, UiKit.TEXT, true)
		by.name = "BreakScore"
		for l: Label in [title, by]:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			mid.add_child(l)
		for c: Control in sides[0] + [mid] + [sides[1][2], sides[1][1], sides[1][0]]:
			row.add_child(c)
		return self


## Builds the bug for the home and away clubs: the home cell, the two-line clock, the away cell. Gives
## itself; it takes no tap.
func setup(home: String, away: String) -> ScoreBug:
	name = "ScoreBug"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 0)
	var h := H
	var faces := board_colours(home, away)
	add_child(_cell(home, true, h, faces[0]))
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
	add_child(_cell(away, false, h, faces[1]))
	return self


## A club's cell: its crest and points on `face`, its colour on the scoreboard, square on the clock's
## side. The crest sits outside the points; the points label is kept for show_score.
func _cell(code: String, home: bool, h: float, face: Color) -> Control:
	var p := PanelContainer.new()
	p.name = "Home" if home else "Away"
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var r := UiKit.RADIUS
	var sb := UiKit.style(Color(face, 0.94), 0, r)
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
	paint_on(score, face)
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


## Facts on as few lines as hold them, each line made of whole facts with a dot (or a comma) between two of them:
## no fact is split while a line holds it, and no dot is left at a line's end.
class FactLines extends Label:
	## What stands between two facts on one line.
	const SPLIT := "  ·  "
	## The facts, in order.
	var facts := PackedStringArray()
	## What stands between two of these on one line: SPLIT, or ", " for a list in a sentence.
	var _between := SPLIT
	## Where the facts go that this label's first line has no room for (null: on lines of its own).
	var rest: FactLines

	## Says `what` in `colour` at `fs`, bold or regular.
	func setup(what: PackedStringArray, fs: int, colour: Color, bold := false, between := SPLIT) -> FactLines:
		facts = what
		_between = between
		text = between.join(facts)
		autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		add_theme_font_override("font", UiKit.BOLD if bold else UiKit.FONT)
		add_theme_color_override("font_color", colour)
		UiKit.set_font_size(self, fs)
		visible = not facts.is_empty()
		return self

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED or what == NOTIFICATION_THEME_CHANGED:
			_fill()

	## Says other facts in the same type.
	func say(what: PackedStringArray) -> void:
		if what == facts:
			return
		facts = what
		visible = not facts.is_empty()
		text = _between.join(facts)
		_fill()

	## Puts each fact on the line before it where that line still holds it, else on a new one.
	func _fill() -> void:
		if facts.is_empty() or size.x < 8.0:
			return
		var font := get_theme_font("font")
		var fs := get_theme_font_size("font_size")
		var lines := PackedStringArray()
		# A comma stays with the fact before it.
		var stop := "" if _between == SPLIT else _between.strip_edges()
		for i in facts.size():
			var f := facts[i] + (stop if i < facts.size() - 1 else "")
			var longer := f if lines.is_empty() else lines[-1] + _between.trim_prefix(stop) + f
			if not lines.is_empty() and font.get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= size.x:
				lines[-1] = longer
			elif rest != null and not lines.is_empty():
				rest.say(facts.slice(i))
				break
			else:
				lines.append(f)
			if rest != null and i == facts.size() - 1:
				rest.say(PackedStringArray())
		var words := "\n".join(lines)
		if words != text:
			text = words


## Full time's result as the ground would paint it: what happened in big letters on a board cut on
## the slant, a guernsey standing at the far end on its club's colour. After a win the whole board is
## the winner's colour; after a loss, or a draw, the words stand on a dark one.
class ResultBand extends PanelContainer:
	## The sizes the verdict may take, largest first.
	const SIZES := [UiKit.HERO, UiKit.RATING, UiKit.TITLE]
	## How far the cut leans over the board's height, and how wide the stripe along it is, in px.
	const SLANT := 24.0
	const STRIPE := 6.0
	## A guernsey's height against the board's (its foot is cut off by the board's edge), the share
	## of its square it fills across, and the most of the board's width the guernseys may take, so
	## a draw's two leave the verdict its room.
	const KIT := 1.3
	const KIT_W := 0.78
	const KITS_MOST := 0.44
	## The words' ground, and the colour behind each guernsey, left to right.
	var _ground := Color.BLACK
	var _far: Array = []
	## The stripe's colour.
	var _stripe := Color.WHITE
	## What happened ("Won by 71").
	var _verdict: Label
	## The guernseys, in a picture as large as the board that cuts off what stands over its edge.
	var _art := Control.new()
	var _kits: Array = []
	## The width the guernseys' end takes, and the words' own margins, which end where it starts.
	var _end_w := 0.0
	var _pad := MarginContainer.new()

	## Builds the board: the clubs whose guernseys stand on it, the colour behind each, the words' ground
	## and the stripe, then the verdict and the line under it.
	func setup(codes: Array, far: Array, ground: Color, stripe: Color, verdict: Label, where: Label) -> ResultBand:
		name = "ResultBand"
		_far = far
		_ground = ground
		_stripe = stripe
		_verdict = verdict
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		var tall := float(UiKit.px(UiKit.HERO) + UiKit.px(UiKit.BODY) + UiKit.Space.ROOM * 2)
		custom_minimum_size.y = tall
		_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_art.clip_contents = true
		_art.draw.connect(_paint)
		add_child(_art)
		for i in range(codes.size()):
			var kit := UiKit.club_marker(str(codes[i]), roundf(tall * KIT))
			kit.name = "VerdictKit" if i == 0 else "VerdictKit%d" % (i + 1)
			_art.add_child(kit)
			_kits.append(kit)
		_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_pad.add_theme_constant_override("margin_left", UiKit.Space.LOOSE)
		_pad.add_theme_constant_override("margin_top", UiKit.Space.ROOM)
		_pad.add_theme_constant_override("margin_bottom", UiKit.Space.ROOM)
		add_child(_pad)
		var words := UiKit.vbox(0)
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# As wide as its letters, so the slam grows it from its own middle.
		verdict.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		words.add_child(verdict)
		words.add_child(where)
		_pad.add_child(words)
		resized.connect(_fit)
		return self

	## The guernseys as tall as the board carries and no wider than their share of it, at its far end; then
	## the largest of SIZES at which the verdict fits beside them.
	func _fit() -> void:
		var n := maxi(1, _kits.size())
		var k := roundf(minf(size.y * KIT, size.x * KITS_MOST / (KIT_W * n)))
		_end_w = roundf(k * KIT_W * n + UiKit.Space.CLOSE)
		_pad.add_theme_constant_override("margin_right", int(_end_w + SLANT / 2.0 + STRIPE + UiKit.Space.TIGHT))
		var room := size.x - UiKit.Space.LOOSE - _end_w - SLANT / 2.0 - STRIPE - UiKit.Space.TIGHT
		var fs: int = SIZES[-1]
		for s: int in SIZES:
			if UiKit.DISPLAY.get_string_size(_verdict.text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(s)).x <= room:
				fs = s
				break
		UiKit.set_font_size(_verdict, fs)
		var one := (_end_w - UiKit.Space.CLOSE) / n
		for i in range(_kits.size()):
			var kit: Control = _kits[i]
			var mid := size.x - _end_w + one * (i + 0.5)
			kit.custom_minimum_size = Vector2(k, k)
			kit.size = Vector2(k, k)
			# One that stands whole inside the board stands in its middle.
			kit.position = Vector2(roundf(mid - k / 2.0), maxf(UiKit.Space.CLOSE, roundf((size.y - k) / 2.0)))
		_art.queue_redraw()

	## The ground, each guernsey's colour past its own cut, and the stripe along the first cut.
	func _paint() -> void:
		var w := _art.size.x
		var h := _art.size.y
		_art.draw_rect(Rect2(0, 0, w, h), _ground)
		var one := _end_w / maxi(1, _far.size())
		for i in range(_far.size()):
			var x := w - _end_w + one * i
			_art.draw_colored_polygon(PackedVector2Array([Vector2(x + SLANT / 2.0, 0), Vector2(w, 0), Vector2(w, h),
					Vector2(x - SLANT / 2.0, h)]), _far[i])
		var at := w - _end_w
		for band in [[0.0, STRIPE], [STRIPE + 4.0, 2.0]]:
			var right := at - float(band[0])
			var left := right - float(band[1])
			_art.draw_colored_polygon(PackedVector2Array([Vector2(left + SLANT / 2.0, 0), Vector2(right + SLANT / 2.0, 0),
					Vector2(right - SLANT / 2.0, h), Vector2(left - SLANT / 2.0, h)]), _stripe)
