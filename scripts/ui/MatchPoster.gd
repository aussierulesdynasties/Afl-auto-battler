class_name MatchPoster
extends Control
## Your next match as a match-day poster (director, 2026-10-08: "dark mode
## doesn't need to be boring mode"): the two clubs' colours meet on a
## diagonal under a soft light, mown-turf bands across it, both guernseys big
## and the club names in the scoreboard face; the round, home or away, the
## ground and the forecast underneath. On a PC a board at its foot sets the two
## sides against each other, and the guernseys grow into the height there is.
## The hub's hero. Reads; changes nothing.

## The poster's height on a phone.
const H_NARROW := 216.0
## The poster's height on a wide screen.
const H_WIDE := 220.0
## And in a low PC window, so more of the week's jobs show under it.
const H_LOW := 164.0
## The match ball between the two clubs, where the "v" was (director,
## 2026-10-14: "Bigger, in real colours", then "footy is too big"): a real
## footy beside a jumper, about 1.4 times a drawn guernsey's width (the
## guernsey fills about 0.6 of its box; the ball is wider than tall).
const BALL_NARROW := 44.0
## The ball's size on a wide screen.
const BALL_WIDE := 50.0
## And in a low PC window.
const BALL_LOW := 34.0
## The clear edge round what is on the poster (px).
const INSET := 14.0
## With a board at its foot the guernseys take the height that is left: the least and the most.
const CREST_LEAST := 48.0
## The most a guernsey's box is on a poster with a board.
const CREST_MOST := 200.0
## How tall such a poster gets, as a share of its width: no tower in a very tall window.
const TALLEST := 0.95
## The most each club's side of such a poster is wide: on a very wide screen the two guernseys stay
## beside each other, and each value on the board stays beside what it is.
const SIDE_MOST := 240.0

## Your club.
var _mine := ""
## The opponent.
var _opp := ""
## True when you are at home.
var _home := true
## Each club's first colour, yours then theirs.
var _cols := [Color.BLACK, Color.BLACK]
## The ball between the guernseys.
var _ball: TextureRect
## Its size as asked for.
var _ball_size := Vector2.ZERO
## On a poster whose guernseys grow, the guernsey the ball's size was asked for beside; else 0.
var _crest := 0.0
## The ball's shadow.
var _ball_shadow: TextureRect
## The "v" label.
var _versus: Label
## The fixture line under the clubs.
var _venue: Label
## Your guernsey.
var _crest_box: Control
## The opponent's guernsey.
var _crest_other: Control
## The two clubs' name labels.
var _names: Array[Label] = []
## What keeps to SIDE_MOST: the picture's own content, then each line of the board.
var _held: Array[MarginContainer] = []
## The ball keeps at least this far from each guernsey, however narrow the phone.
const BALL_CLEAR := 8.0
## How far under the ball's middle its shadow ends, in ball heights.
const SHADOW_FOOT := 0.69
## The share of the poster above the clubs' names, where only the guernseys are.
const OPEN := 0.36
## How much of its box a guernsey fills across.
const GUERNSEY_FILL := 0.6

static var _shadow_tex: GradientTexture2D


## `line` is the fixture line under the clubs ("Round 1 · Away · Optus
## Stadium · Hot"). Your club sits on the left whoever is at home. `low`: a PC
## window with little height. `board`: what stands on the board at its foot
## (_board), none on a phone.
func setup(my_club: String, opp: String, is_home: bool, line: String, narrow: bool, low := false,
		board := []) -> MatchPoster:
	_mine = my_club
	_opp = opp
	_home = is_home
	_cols = [(GameDB.club_colours(my_club) as Array)[0], (GameDB.club_colours(opp) as Array)[0]]
	name = "MatchPoster"
	low = low and not narrow
	var least := H_NARROW if narrow else (H_LOW * UiKit.text_scale if low else H_WIDE)
	if not board.is_empty():
		least = 0.0
	custom_minimum_size = Vector2(0, least)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clip_contents = true
	# The picture, then the board under it when there is one.
	var parts := UiKit.vbox(0)
	parts.set_anchors_preset(Control.PRESET_FULL_RECT)
	# A long ground's name wraps: the poster grows with it, so nothing on it is cut.
	parts.minimum_size_changed.connect(func():
		custom_minimum_size.y = maxf(least, parts.get_combined_minimum_size().y))
	add_child(parts)
	var picture := MarginContainer.new()
	picture.mouse_filter = Control.MOUSE_FILTER_PASS
	picture.size_flags_vertical = Control.SIZE_EXPAND_FILL
	picture.add_child(ClubDuel.new().setup(my_club, opp, 0.55, OPEN))
	parts.add_child(picture)
	var clear := MarginContainer.new()
	for edge in ["left", "right", "top", "bottom"]:
		clear.add_theme_constant_override("margin_" + edge, int(INSET))
	picture.add_child(clear)
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	clear.add_child(v)
	var row := UiKit.hbox(UiKit.Space.ROOM)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	var crest := 88.0 if narrow else (60.0 if low else 92.0)
	if not board.is_empty():
		_crest = crest
		row.size_flags_vertical = Control.SIZE_EXPAND_FILL
		clear.add_theme_constant_override("margin_bottom", UiKit.GAP)
		if UiKit.text_scale > 1.2:
			clear.add_theme_constant_override("margin_top", UiKit.GAP)
	var mine := _side(my_club, crest, not board.is_empty())
	_crest_box = mine.get_child(0)
	row.add_child(mine)
	var vs := UiKit.figure("v", UiKit.RATING, Color(1, 1, 1, 0.85))
	vs.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	vs.name = "Versus"
	_versus = vs
	row.add_child(vs)
	# The ball takes the "v"'s place and none of the names' room: the "v"
	# keeps its slot, unseen, and the ball sits over it at the guernseys'
	# height. Without the picture the "v" shows, as before.
	_ball = UiArt.view("match_ball", BALL_NARROW if narrow else (BALL_LOW if low else BALL_WIDE))
	if _ball != null:
		vs.self_modulate.a = 0.0
		_ball.name = "MatchBall"
		_ball_size = _ball.custom_minimum_size
		_ball_shadow = TextureRect.new()
		_ball_shadow.name = "MatchBallShadow"
		_ball_shadow.texture = _shadow()
		_ball_shadow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_ball_shadow.stretch_mode = TextureRect.STRETCH_SCALE
		_ball_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_ball_shadow)
		add_child(_ball)
		row.sort_children.connect(_place_ball)
		v.sort_children.connect(_place_ball)
		resized.connect(_place_ball)
	var theirs := _side(opp, crest, not board.is_empty())
	_crest_other = theirs.get_child(0)
	row.add_child(theirs)
	# The opponent's full name for screen readers and tests, as before.
	var who := UiKit.lbl(GameDB.club_name(opp), UiKit.SMALL, Color(1, 1, 1, 0.0))
	who.name = "Opponent"
	who.visible = false
	v.add_child(who)
	var where := UiKit.lbl(line, UiKit.BODY, Color(1, 1, 1, 0.92), true)
	where.name = "MatchVenue"
	_venue = where
	where.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	where.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_shade(where)
	v.add_child(where)
	if not board.is_empty():
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		_held.append(clear)
		parts.add_child(_board(board, vs))
		resized.connect(_hold)
	return self


## No taller than TALLEST, and its two sides no wider than SIDE_MOST, about the middle.
func _hold() -> void:
	custom_maximum_size.y = maxf(size.x * TALLEST, custom_minimum_size.y)
	var both := 2.0 * (SIDE_MOST * UiKit.text_scale + UiKit.Space.ROOM) + _versus.custom_minimum_size.x
	var edge := int(maxf(INSET, floorf((size.x - both) / 2.0)))
	for part in _held:
		if part.get_theme_constant("margin_left") != edge:
			part.add_theme_constant_override("margin_left", edge)
			part.add_theme_constant_override("margin_right", edge)


## The board at the foot: one thing to a line, ours under our guernsey, theirs under theirs, and
## what it is between them. A row is [our value, what it is, their value], the values controls that
## stand in the middle of their side. `slot`, the ball's place, is made as wide as the longest of
## those words, so the three columns run on up through the picture.
func _board(rows: Array, slot: Control) -> Control:
	var board := UiKit.vbox(0)
	board.name = "PosterBoard"
	board.mouse_filter = Control.MOUSE_FILTER_PASS
	var mid := 0.0
	for r in rows:
		mid = maxf(mid, UiKit.mark_w(str(r[1])))
	slot.custom_minimum_size.x = mid
	var inks := UiKit.club_ink_pair(_mine, _opp)
	for i in rows.size():
		var line := MarginContainer.new()
		line.name = "BoardLine_%d" % i
		line.add_theme_constant_override("margin_left", int(INSET))
		line.add_theme_constant_override("margin_right", int(INSET))
		line.custom_minimum_size.y = BOARD_ROW
		var face := UiKit.PANEL_ALT if i % 2 == 0 else UiKit.PANEL
		line.draw.connect(func() -> void:
			line.draw_rect(Rect2(Vector2.ZERO, line.size), face)
			line.draw_rect(Rect2(0.0, 0.0, 4.0, line.size.y), inks[0])
			line.draw_rect(Rect2(line.size.x - 4.0, 0.0, 4.0, line.size.y), inks[1]))
		board.add_child(line)
		_held.append(line)
		var h := UiKit.hbox(UiKit.Space.ROOM)
		line.add_child(h)
		var what := UiKit.line(str(rows[i][1]), UiKit.SECONDARY, UiKit.MUTED)
		what.name = "What"
		what.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		what.custom_minimum_size.x = mid
		for part: Control in [rows[i][0], what, rows[i][2]]:
			part.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(part)
			if part == what:
				continue
			part.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if part is Label:
				(part as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			elif part is BoxContainer:
				(part as BoxContainer).alignment = BoxContainer.ALIGNMENT_CENTER
	return board


## The least a line of the board is tall; at the bigger texts its words set its height.
const BOARD_ROW := 28


## The ball centred on the "v"'s slot, level with the guernseys, its shadow
## under it.
func _place_ball() -> void:
	if _ball == null or _versus == null or _crest_box == null:
		return
	# Never closer than BALL_CLEAR to a guernsey: on a narrow phone the ball
	# gives way, the guernseys do not.
	var mine := _guernsey_rect(_crest_box)
	var bs := _ball_size
	if _crest > 0.0:
		bs *= mine.size.x / _crest
	var theirs := _guernsey_rect(_crest_other)
	var drawn := mine.size.x * GUERNSEY_FILL
	var room := theirs.get_center().x - mine.get_center().x - drawn - 2.0 * BALL_CLEAR
	if room > 0.0 and bs.x > room:
		bs *= room / bs.x
	var centre := Vector2(_versus.global_position.x + _versus.size.x / 2.0,
			_crest_box.global_position.y + _crest_box.size.y / 2.0) - global_position
	# Nor over the line under the clubs: on a very wide screen the ball and its shadow stop above it.
	if _venue != null:
		var under := _venue.global_position.y - global_position.y - centre.y - UiKit.Space.TIGHT
		if under > 0.0 and bs.y * SHADOW_FOOT > under:
			bs *= under / (bs.y * SHADOW_FOOT)
	_ball.custom_minimum_size = bs
	_ball.size = bs
	_ball.position = (centre - bs / 2.0).round()
	_ball_shadow.size = Vector2(bs.x * 0.96, bs.y * 0.36)
	_ball_shadow.position = Vector2(centre.x - bs.x * 0.46, centre.y + bs.y * 0.33).round()


## Where a side's guernsey is drawn (its marker, centred in its box).
func _guernsey_rect(box: Control) -> Rect2:
	if box != null:
		for c in box.get_children():
			if c is Control:
				return (c as Control).get_global_rect()
	return Rect2(global_position + Vector2(size.x / 2.0, 0), Vector2.ZERO)


## A soft shadow, dark at the centre fading to nothing.
static func _shadow() -> GradientTexture2D:
	if _shadow_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(0, 0, 0, 0.62))
		g.set_color(1, Color(0, 0, 0, 0.0))
		_shadow_tex = GradientTexture2D.new()
		_shadow_tex.gradient = g
		_shadow_tex.fill = GradientTexture2D.FILL_RADIAL
		_shadow_tex.fill_from = Vector2(0.5, 0.5)
		_shadow_tex.fill_to = Vector2(1.0, 0.5)
		_shadow_tex.width = 64
		_shadow_tex.height = 64
	return _shadow_tex


## A guernsey as big as its place lets it be, up to CREST_MOST, in the middle of it.
class CrestRoom extends Container:
	func _notification(what: int) -> void:
		if what != NOTIFICATION_SORT_CHILDREN:
			return
		var side := floorf(minf(minf(size.x, size.y), CREST_MOST))
		for c in get_children():
			fit_child_in_rect(c, Rect2(((size - Vector2(side, side)) / 2.0).floor(), Vector2(side, side)))


## A club's side of the poster: its guernsey and its short name. `grows`: the guernsey takes the
## height there is.
func _side(code: String, crest: float, grows: bool) -> Control:
	var s := UiKit.vbox(UiKit.Space.TIGHT)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.alignment = BoxContainer.ALIGNMENT_CENTER
	var c: Container = CrestRoom.new() if grows else CenterContainer.new()
	var marker := UiKit.club_marker(code, crest)
	if grows:
		# The ball follows its size.
		c.sort_children.connect(_place_ball)
		c.custom_minimum_size.y = CREST_LEAST
		c.size_flags_vertical = Control.SIZE_EXPAND_FILL
		marker.custom_minimum_size = Vector2.ZERO
		marker.size_flags_vertical = Control.SIZE_FILL
	c.add_child(marker)
	s.add_child(c)
	var n := UiKit.figure(GameDB.club_short(code), UiKit.RATING, Color.WHITE)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.clip_text = true
	n.resized.connect(_fit_names)
	_names.append(n)
	s.add_child(n)
	return s


## Both names at the big size, or both a step down when either would be cut off
## (Kangaroos on a narrow phone): the two clubs always read as equals.
func _fit_names() -> void:
	var fits := true
	for n: Label in _names:
		var font: Font = n.get_theme_font("font")
		if font.get_string_size(n.text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(UiKit.RATING)).x > n.size.x:
			fits = false
	for n: Label in _names:
		UiKit.set_font_size(n, UiKit.RATING if fits else UiKit.SCORE)


## Gives the label a dark drop shadow.
func _shade(l: Label) -> void:
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 2)
