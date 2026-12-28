class_name MatchPoster
extends Control
## Your next match as a match-day poster (director, 2026-10-08: "dark mode
## doesn't need to be boring mode"): the two clubs' colours meet on a
## diagonal under a soft light, mown-turf bands across it, a guernsey at each
## side with the real ball between them, the club names as big as they fit in
## the scoreboard face, and the ground and the forecast underneath. The tale of
## the tape stands on it at the foot, ours at the left edge and theirs at the
## right. A final says which one it is over the guernseys, in gold.
## The hub's hero. Reads; changes nothing.

## The least the poster is tall on a phone, where nobody asks for more (stand).
const H_NARROW := 264.0
## The same on a wide screen.
const H_WIDE := 240.0
## And in a low PC window, so more of the week's jobs show under it.
const H_LOW := 176.0
## The match ball between the two clubs, where the "v" was (director,
## 2026-10-14: "Bigger, in real colours", then "footy is too big"): a real
## footy, the size he settled on. The guernseys grow round it; it doesn't.
const BALL_NARROW := 44.0
## The ball's size on a wide screen.
const BALL_WIDE := 50.0
## And in a low PC window.
const BALL_LOW := 34.0
## The most the ball is wide against a guernsey as drawn.
const BALL_SHARE := 1.4
## The clear edge round what is on the poster (px).
const INSET := 16.0
## The guernseys take the height that is left: the least and the most.
const CREST_LEAST := 56.0
## The most a guernsey's box is.
const CREST_MOST := 200.0
## How tall such a poster gets, as a share of its width: no tower in a very tall window.
const TALLEST := 0.95
## The most the poster's words and guernseys spread across: on a wide screen the two sides stay
## beside each other, and each value on the tape stays beside what it is.
const MEASURE := 440.0
## The ball keeps at least this far from each guernsey, however narrow the phone.
const BALL_CLEAR := 8.0
## How far under the ball's middle its shadow ends, in ball heights.
const SHADOW_FOOT := 0.69
## The share of the poster above the clubs' names, where only the guernseys are.
const OPEN := 0.4
## How much of its box a guernsey fills across.
const GUERNSEY_FILL := 0.6
## The least a line of the tape is tall; at the bigger texts its words set its height.
const BOARD_ROW := 30.0
## The least a result's square on the tape is wide.
const LEAST_PILL := 16.0
## How tall the cup stands between the two Grand Finalists, and in a low PC window.
const CUP := [112.0, 72.0]
## How far off its place a guernsey starts when the two come in from the sides.
const ARRIVE_FROM := 110.0
## How long the two take to come in, and how long the page's own fade gets first.
const ARRIVE := [0.24, 0.24]

## Your club.
var _mine := ""
## The opponent.
var _opp := ""
## What stands behind everything, cut off at the poster's edges: the clubs' colours, or what the
## caller gave (scene).
var _behind: Control
## The two clubs' colours.
var _duel: ClubDuel
## What the caller gave to stand behind the poster, or null.
var _back: Control = null
## What is on the poster, top to bottom.
var _column: VBoxContainer
## The least it is tall (stand).
var _least := 0.0
## The ball between the guernseys.
var _ball: TextureRect
## Its size as asked for.
var _ball_size := Vector2.ZERO
## The ball's shadow.
var _ball_shadow: TextureRect
## The "v" label.
var _versus: Label
## The fixture line under the clubs.
var _venue: Label
## Your guernsey's place.
var _crest_box: CrestRoom
## The opponent's guernsey's place.
var _crest_other: CrestRoom
## The two clubs' name labels.
var _names: Array[Label] = []
## The line the two names stand on.
var _names_row: Container
## Whether it stands in a low PC window.
var _low := false
## The biggest the names are set.
var _name_size := UiKit.HERO
## What keeps to MEASURE: the picture's own content, then each line of the tape.
var _held: Array[MarginContainer] = []

static var _shadow_tex: GradientTexture2D


## `line` is the fixture line under the clubs ("Round 1 · Away · Optus
## Stadium · Hot"). Your club sits on the left whoever is at home. `low`: a PC
## window with little height. `board`: the tale of the tape at its foot (_board).
func setup(my_club: String, opp: String, _is_home: bool, line: String, narrow: bool, low := false,
		board := []) -> MatchPoster:
	_mine = my_club
	_opp = opp
	name = "MatchPoster"
	low = low and not narrow
	_low = low
	if low:
		_name_size = UiKit.RATING
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clip_contents = true
	_behind = Control.new()
	_behind.name = "PosterBack"
	_behind.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_behind.clip_contents = true
	_behind.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_behind)
	_duel = ClubDuel.new().setup(my_club, opp, 0.72, OPEN)
	_behind.add_child(_duel)
	# The clubs, then the tape under them when there is one.
	var parts := UiKit.vbox(0)
	parts.set_anchors_preset(Control.PRESET_FULL_RECT)
	# A long ground's name wraps: the poster grows with it, so nothing on it is cut.
	parts.minimum_size_changed.connect(func():
		custom_minimum_size.y = maxf(_least, parts.get_combined_minimum_size().y))
	add_child(parts)
	stand(H_NARROW if narrow else (H_LOW * UiKit.text_scale if low else H_WIDE))
	var clear := MarginContainer.new()
	clear.mouse_filter = Control.MOUSE_FILTER_PASS
	clear.size_flags_vertical = Control.SIZE_EXPAND_FILL
	clear.add_theme_constant_override("margin_top", UiKit.Space.PAD if not low else UiKit.GAP)
	clear.add_theme_constant_override("margin_bottom", UiKit.GAP if not low else UiKit.Space.TIGHT)
	parts.add_child(clear)
	_held.append(clear)
	_column = UiKit.vbox(UiKit.Space.TIGHT)
	clear.add_child(_column)
	_column.add_child(_guernseys(BALL_NARROW if narrow else (BALL_LOW if low else BALL_WIDE)))
	_column.add_child(_name_line())
	# The opponent's full name for screen readers and tests, as before.
	var who := UiKit.lbl(GameDB.club_name(opp), UiKit.SMALL, Color(1, 1, 1, 0.0))
	who.name = "Opponent"
	who.visible = false
	_column.add_child(who)
	_venue = UiKit.lbl(line, UiKit.BODY, Color(1, 1, 1, 0.92), true)
	_venue.name = "MatchVenue"
	_venue.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_venue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_shade(_venue)
	_column.add_child(_venue)
	if not board.is_empty():
		parts.add_child(_board(board, low))
		if not narrow:
			grow()
	resized.connect(_hold)
	_column.sort_children.connect(_place_ball)
	return self


## The least the poster is tall, `h` px; it grows past it where its words need more.
func stand(h: float) -> MatchPoster:
	_least = h
	custom_minimum_size.y = h
	return self


## Lets the poster take the height its column has to spare, up to TALLEST.
func grow() -> MatchPoster:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	return self


## Runs what stands behind the poster on past its sides, `left` and `right` px, to the screen's
## edges. What stands on it stays inside the page's margins.
func bleed(left: float, right: float) -> MatchPoster:
	clip_contents = false
	_behind.offset_left = -left
	_behind.offset_right = right
	_duel.aside((left - right) / 2.0)
	return self


## A final: `words` over the guernseys in gold, between two gold lines. `grand`: the Grand Final,
## its name at the biggest size and the premiership cup where the ball was.
func stake(words: String, grand := false) -> MatchPoster:
	_duel.gold()
	var l := UiKit.figure(words, UiKit.TITLE if not grand else (UiKit.RATING if _low else UiKit.HERO), UiKit.HEAD)
	l.name = "MatchStake"
	# Edged in ink: it stands over whatever is behind the poster.
	l.add_theme_color_override("font_outline_color", UiKit.INK)
	l.add_theme_constant_override("outline_size", UiKit.Space.CLOSE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_column.add_child(l)
	_column.move_child(l, 0)
	if grand:
		_put_cup()
	return self


## Stands `back` behind everything on the poster in place of the two clubs' colours; called after
## setup, null for the colours. It fills the poster edge to edge and follows its size, takes no taps
## and never makes the poster bigger. It crops itself and brings its own dark foot for the words: the
## poster draws no fade over it, only a thin line in each club's colour along its side of the foot.
## The poster owns it from here and frees the one it had.
func scene(back: Control) -> MatchPoster:
	if _back != null and is_instance_valid(_back) and _back != back:
		_back.queue_free()
	_back = back
	_duel.quiet(back != null)
	if back == null:
		return self
	if back.get_parent() != _behind:
		_behind.add_child(back)
	_behind.move_child(back, 0)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return self


## The two guernseys come in from the poster's sides to face each other, once, as the page opens.
func arrive() -> void:
	if not UiKit.motion_on():
		return
	_come(1.0)
	var start := func() -> void:
		Feel.moved.append("reveal")
		var tw := create_tween()
		tw.tween_interval(ARRIVE[1])
		tw.tween_method(_come, 1.0, 0.0, ARRIVE[0]).set_trans(UiKit.Motion.TRANS_IN).set_ease(UiKit.Motion.EASE_IN)
	if is_inside_tree():
		start.call()
	else:
		tree_entered.connect(start, CONNECT_ONE_SHOT)


## Puts both guernseys `t` of the way off their places.
func _come(t: float) -> void:
	_crest_box.away(t)
	_crest_other.away(t)


## The two guernseys, one to each edge, and the ball's place between them.
func _guernseys(ball: float) -> Control:
	var row := UiKit.hbox(UiKit.Space.ROOM)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_crest_box = CrestRoom.new()
	_crest_box.side = -1.0
	_crest_box.add_child(_marker(_mine))
	row.add_child(_crest_box)
	_versus = UiKit.figure("v", UiKit.RATING, Color(1, 1, 1, 0.85))
	_versus.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_versus.name = "Versus"
	row.add_child(_versus)
	_crest_other = CrestRoom.new()
	_crest_other.side = 1.0
	_crest_other.add_child(_marker(_opp))
	row.add_child(_crest_other)
	# The ball takes the "v"'s place and none of the names' room: the "v"
	# keeps its slot, unseen, and the ball sits over it at the guernseys'
	# height. Without the picture the "v" shows, as before.
	_ball = UiArt.view("match_ball", ball)
	if _ball != null:
		_versus.self_modulate.a = 0.0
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
		resized.connect(_place_ball)
	return row


## A club's guernsey, as big as its place lets it be.
func _marker(code: String) -> Control:
	var marker := UiKit.club_marker(code, CREST_LEAST)
	marker.custom_minimum_size = Vector2.ZERO
	marker.size_flags_vertical = Control.SIZE_FILL
	return marker


## The premiership cup, still to be won, where the ball was.
func _put_cup() -> void:
	if _ball != null:
		_ball.visible = false
		_ball_shadow.visible = false
	var cup := FinalsBracket.won_cup("", CUP[1 if _low else 0])
	cup.name = "PosterCup"
	cup.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cup.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cup.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var row := _versus.get_parent()
	row.add_child(cup)
	row.move_child(cup, _versus.get_index())
	_versus.visible = false


## The two names on one line, one to each edge, so both can be set at the biggest size.
func _name_line() -> Control:
	_names_row = Container.new()
	_names_row.name = "PosterNames"
	_names_row.mouse_filter = Control.MOUSE_FILTER_PASS
	for code in [_mine, _opp]:
		var n := UiKit.figure(GameDB.club_short(code), _name_size, Color.WHITE)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if _names.size() == 1 else HORIZONTAL_ALIGNMENT_LEFT
		n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		n.clip_text = true
		_names.append(n)
		_names_row.add_child(n)
	_names_row.custom_minimum_size.y = ceilf(UiKit.DISPLAY.get_height(UiKit.px(_name_size)))
	_names_row.sort_children.connect(_fit_names)
	return _names_row


## Both names at the biggest size of the type that keeps the two whole on their line (Kangaroos on
## a narrow phone steps down): the two clubs always read as equals.
func _fit_names() -> void:
	var room := _names_row.size.x
	if room < 2.0:
		return
	var wide := [0.0, 0.0]
	for fs: int in [UiKit.HERO, UiKit.RATING, UiKit.SCORE, UiKit.HEADING, UiKit.BODY]:
		if fs > _name_size:
			continue
		for i in 2:
			UiKit.set_font_size(_names[i], fs)
			wide[i] = ceilf(UiKit.DISPLAY.get_string_size(_names[i].text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(fs)).x) + 2.0
		if wide[0] + wide[1] + UiKit.Space.COLUMN <= room:
			break
	var tall := _names_row.size.y
	_names_row.fit_child_in_rect(_names[0], Rect2(0.0, 0.0, wide[0], tall))
	_names_row.fit_child_in_rect(_names[1], Rect2(room - wide[1], 0.0, wide[1], tall))


## No taller than TALLEST, its two sides no further apart than MEASURE, about the middle, and each
## run of results as wide as its side of the tape lets it be.
func _hold() -> void:
	if size_flags_vertical == Control.SIZE_EXPAND_FILL:
		custom_maximum_size.y = maxf(size.x * TALLEST, custom_minimum_size.y)
	var edge := int(maxf(INSET, floorf((size.x - MEASURE * UiKit.text_scale) / 2.0)))
	for part in _held:
		if part.get_theme_constant("margin_left") != edge:
			part.add_theme_constant_override("margin_left", edge)
			part.add_theme_constant_override("margin_right", edge)
	for line in _held.slice(1):
		_widen(line, size.x - 2.0 * edge)


## Gives the squares of a run of results on one line of the tape the width there is, `room` in all.
func _widen(line: Control, room: float) -> void:
	var row := line.get_child(0)
	var word := (row.get_node("What") as Control).get_combined_minimum_size().x
	for part: Node in row.get_children():
		if not (part is BoxContainer):
			continue
		var pills := part.get_children().filter(func(c): return c is PanelContainer)
		var gaps := float((part as Control).get_theme_constant("separation")) * (pills.size() - 1)
		var each := ((room - word) / 2.0 - UiKit.GAP - gaps) / maxf(1.0, pills.size())
		for pill: Control in pills:
			pill.custom_minimum_size.x = clampf(floorf(each), LEAST_PILL, float(UiKit.px(24)))


## The tale of the tape: one thing to a line, ours at the left edge, theirs at the right, and what
## it is between them. A row is [our value, what it is, their value], the values controls. They
## stand straight on the clubs' colours, so their words are white.
func _board(rows: Array, low: bool) -> Control:
	var board := UiKit.vbox(0)
	board.name = "PosterBoard"
	board.mouse_filter = Control.MOUSE_FILTER_PASS
	for i in rows.size():
		var line := MarginContainer.new()
		line.name = "BoardLine_%d" % i
		line.mouse_filter = Control.MOUSE_FILTER_PASS
		line.custom_minimum_size.y = BOARD_ROW if not low else BOARD_ROW - 4.0
		line.draw.connect(func() -> void:
			var edge := float(line.get_theme_constant("margin_left"))
			line.draw_rect(Rect2(edge, 0.0, line.size.x - 2.0 * edge, 1.0), Color(1, 1, 1, 0.22)))
		board.add_child(line)
		_held.append(line)
		var h := UiKit.hbox(UiKit.GAP)
		line.add_child(h)
		var what := UiKit.line(str(rows[i][1]), UiKit.SECONDARY, Color(1, 1, 1, 0.9))
		what.name = "What"
		_shade(what)
		for part: Control in [rows[i][0], what, rows[i][2]]:
			part.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(part)
			if part != what:
				_to_edge(part, part == rows[i][2])
	board.add_child(UiKit.spacer(UiKit.GAP if not low else UiKit.Space.TIGHT))
	return board


## Stands a value of the tape at its club's edge, in white, its results narrow until there is room.
func _to_edge(part: Control, right: bool) -> void:
	part.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if part is Label:
		(part as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_LEFT
		part.add_theme_color_override("font_color", Color.WHITE)
	elif part is BoxContainer:
		(part as BoxContainer).alignment = BoxContainer.ALIGNMENT_END if right else BoxContainer.ALIGNMENT_BEGIN
		for pill: Node in part.get_children():
			if pill is PanelContainer:
				(pill as Control).custom_minimum_size.x = LEAST_PILL


## The ball centred on the "v"'s slot, level with the guernseys, its shadow
## under it.
func _place_ball() -> void:
	if _ball == null or not is_inside_tree():
		return
	# Never closer than BALL_CLEAR to a guernsey: on a narrow phone the ball
	# gives way, the guernseys do not.
	var mine := _guernsey_rect(_crest_box)
	var theirs := _guernsey_rect(_crest_other)
	var drawn := mine.size.x * GUERNSEY_FILL
	var bs := _ball_size
	var room := minf(theirs.get_center().x - mine.get_center().x - drawn - 2.0 * BALL_CLEAR, drawn * BALL_SHARE)
	if room > 0.0 and bs.x > room:
		bs *= room / bs.x
	var centre := Vector2((mine.get_center().x + theirs.get_center().x) / 2.0, mine.get_center().y) - global_position
	# Nor over the names: in a flat poster the ball and its shadow stop above them.
	var under := _names_row.global_position.y - global_position.y - centre.y
	if under > 0.0 and bs.y * SHADOW_FOOT > under:
		bs *= under / (bs.y * SHADOW_FOOT)
	_ball.custom_minimum_size = bs
	_ball.size = bs
	_ball.position = (centre - bs / 2.0).round()
	_ball_shadow.size = Vector2(bs.x * 0.96, bs.y * 0.36)
	_ball_shadow.position = Vector2(centre.x - bs.x * 0.46, centre.y + bs.y * 0.33).round()


## Where a side's guernsey stands at rest.
func _guernsey_rect(box: CrestRoom) -> Rect2:
	var at := box.at_rest()
	return Rect2(box.global_position + at.position, at.size)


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


## A guernsey as big as its place lets it be, up to CREST_MOST, as drawn against its club's edge of
## the poster.
class CrestRoom extends Container:
	## Which edge the guernsey stands against: -1 the left, 1 the right.
	var side := -1.0
	## How far it still is from its place (1: ARRIVE_FROM off, unseen).
	var _away := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size.y = CREST_LEAST
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL

	func _notification(what: int) -> void:
		if what != NOTIFICATION_SORT_CHILDREN:
			return
		var at := at_rest()
		at.position.x += side * _away * ARRIVE_FROM
		for c in get_children():
			fit_child_in_rect(c, at)

	## The guernsey's box once it stands still: the clear air at each side of it in its box hangs
	## over the edge.
	func at_rest() -> Rect2:
		var tall := floorf(minf(minf(size.y, size.x / GUERNSEY_FILL), CREST_MOST))
		var air := tall * (1.0 - GUERNSEY_FILL) / 2.0
		return Rect2(Vector2(-air if side < 0.0 else size.x - tall + air, (size.y - tall) / 2.0).floor(), Vector2(tall, tall))

	## Puts the guernsey `t` of the way off its place.
	func away(t: float) -> void:
		_away = t
		modulate.a = 1.0 - t
		queue_sort()


## Gives the label a dark drop shadow.
func _shade(l: Label) -> void:
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 2)
