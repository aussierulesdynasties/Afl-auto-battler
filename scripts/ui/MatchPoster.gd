class_name MatchPoster
extends Control
## Your next match as a match-day poster (director, 2026-10-08: "dark mode
## doesn't need to be boring mode"): the two clubs' colours meet on a
## diagonal under a soft light, mown-turf bands across it, both guernseys big
## and the club names in the scoreboard face; the round, home or away, the
## ground and the forecast underneath. The hub's hero. Reads; changes nothing.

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
## The ball's shadow.
var _ball_shadow: TextureRect
## The "v" label.
var _versus: Label
## Your guernsey.
var _crest_box: Control
## The opponent's guernsey.
var _crest_other: Control
## The two clubs' name labels.
var _names: Array[Label] = []
## The ball keeps at least this far from each guernsey, however narrow the phone.
const BALL_CLEAR := 8.0
## The share of the poster above the clubs' names, where only the guernseys are.
const OPEN := 0.36
## How much of its box a guernsey fills across.
const GUERNSEY_FILL := 0.6

static var _shadow_tex: GradientTexture2D


## `line` is the fixture line under the clubs ("Round 1 · Away · Optus
## Stadium · Hot"). Your club sits on the left whoever is at home. `low`: a PC
## window with little height.
func setup(my_club: String, opp: String, is_home: bool, line: String, narrow: bool, low := false) -> MatchPoster:
	_mine = my_club
	_opp = opp
	_home = is_home
	_cols = [(GameDB.club_colours(my_club) as Array)[0], (GameDB.club_colours(opp) as Array)[0]]
	name = "MatchPoster"
	low = low and not narrow
	var least := H_NARROW if narrow else (H_LOW * UiKit.text_scale if low else H_WIDE)
	custom_minimum_size = Vector2(0, least)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clip_contents = true
	add_child(ClubDuel.new().setup(my_club, opp, 0.55, OPEN))
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, int(INSET))
	# A long ground's name wraps: the poster grows with it, so nothing on it is cut.
	v.minimum_size_changed.connect(func():
		custom_minimum_size.y = maxf(least, v.get_combined_minimum_size().y + INSET * 2.0))
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(v)
	var row := UiKit.hbox(UiKit.Space.ROOM)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	var crest := 88.0 if narrow else (60.0 if low else 92.0)
	var mine := _side(my_club, crest, narrow)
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
	var theirs := _side(opp, crest, narrow)
	_crest_other = theirs.get_child(0)
	row.add_child(theirs)
	# The opponent's full name for screen readers and tests, as before.
	var who := UiKit.lbl(GameDB.club_name(opp), UiKit.SMALL, Color(1, 1, 1, 0.0))
	who.name = "Opponent"
	who.visible = false
	v.add_child(who)
	var where := UiKit.lbl(line, UiKit.BODY, Color(1, 1, 1, 0.92), true)
	where.name = "MatchVenue"
	where.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	where.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_shade(where)
	v.add_child(where)
	return self


## The ball centred on the "v"'s slot, level with the guernseys, its shadow
## under it.
func _place_ball() -> void:
	if _ball == null or _versus == null or _crest_box == null:
		return
	var bs := _ball.custom_minimum_size
	# Never closer than BALL_CLEAR to a guernsey: on a narrow phone the ball
	# gives way, the guernseys do not.
	var mine := _guernsey_rect(_crest_box)
	var theirs := _guernsey_rect(_crest_other)
	var drawn := mine.size.x * GUERNSEY_FILL
	var room := theirs.get_center().x - mine.get_center().x - drawn - 2.0 * BALL_CLEAR
	if room > 0.0 and bs.x > room:
		bs *= room / bs.x
	_ball.custom_minimum_size = bs
	var centre := Vector2(_versus.global_position.x + _versus.size.x / 2.0,
			_crest_box.global_position.y + _crest_box.size.y / 2.0) - global_position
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


## A club's side of the poster: its guernsey and its short name.
func _side(code: String, crest: float, narrow: bool) -> Control:
	var s := UiKit.vbox(UiKit.Space.TIGHT)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.alignment = BoxContainer.ALIGNMENT_CENTER
	var c := CenterContainer.new()
	c.add_child(UiKit.club_marker(code, crest))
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
