extends RefCounted
## The pieces the draft room's screens share (the board, the Combine, the scouting list):
## the star of a listed prospect, a read of him on its plates, a table's row, the words at its
## two ends and the button that turns its page, a position's cell, a class's results drawn
## as a crowd, a list's places; and the men left to take, for the sheets that offer them (the
## Rookie Draft, the mid-season one, the top-up list). Loaded by path (Parts), as PagedRows is.

## A table's row on a PC (px).
const ROW := 30.0
## The line under a list that turns its pages (px).
const PAGER := 34.0
## How many men a sheet that offers them shows.
const MEN_SHOWN := 8
## How wide such a sheet is, on a PC and on a phone.
const MEN_W := [1080.0, 560.0]
## The least it is wide inside for a line for each man, at normal text.
const MEN_LINES_W := 868.0
## A man's line: its height, and how wide his name, his position and his age are (where he is
## from and who he plays like share the rest).
const MEN_LINE_H := 38.0
const MEN_COLUMNS := [166.0, 112.0, 42.0]
## How wide the button beside a man is, at normal text.
const MEN_KEY_W := 68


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
		tooltip_text = "On our scouting list." if full else ""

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


## What the lines of one list agree on, so that they all say their words the same way: each
## says how far down its ways it has to go to fit, and they all go as far as the one with the
## least room.
class Voice extends RefCounted:
	## The way they all use has moved.
	signal changed
	## The way they all use.
	var level := 0
	## The first way that fits each line, by its instance id.
	var _needs := {}

	## `line` fits from its way `way` on.
	func needs(line: Object, way: int) -> void:
		if int(_needs.get(line.get_instance_id(), -1)) != way:
			_needs[line.get_instance_id()] = way
			_agree()

	## `line` has left the list.
	func gone(line: Object) -> void:
		if _needs.erase(line.get_instance_id()):
			_agree()

	## The shortest way that any of them needs is the one they all take.
	func _agree() -> void:
		var most := 0
		for way: int in _needs.values():
			most = maxi(most, way)
		if most != level:
			level = most
			changed.emit()


## A line that takes the longest of its `choices` that fits, as the kit's own does
## (UiKit.fit_line), along with the rest of its list: see Voice.
class SameLine extends UiKit.FitLine:
	## Its list's voice, or null for a line that speaks for itself.
	var voice: Voice:
		set(v):
			voice = v
			if voice != null:
				voice.changed.connect(_choose)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_PREDELETE and voice != null:
			voice.gone(self)

	## Takes the longest way that fits, or a shorter one the list has agreed on.
	func _choose() -> void:
		if voice == null or choices.is_empty() or size.x <= 1.0:
			super()
			return
		_full = get_theme_font_size("font_size") if _small == 0 else _full
		var at := 0
		while at < choices.size() - 1 and _wide(choices[at]) > floorf(size.x):
			at += 1
		voice.needs(self, at)
		var all := choices
		choices = all.slice(clampi(voice.level, at, all.size() - 1))
		super()
		choices = all


## UiKit.fit_line for a line of a list whose lines all say the same: `voice` is the list's (null: it
## stands alone).
static func same_line(voice: Voice, choices: PackedStringArray, fs := UiKit.BODY, ink := UiKit.AUTO_COLOUR, bold := false) -> SameLine:
	var l := SameLine.new()
	l.voice = voice
	l.choices = choices
	l.text = choices[0]
	l.tooltip_text = choices[0]
	l.add_theme_font_override("font", UiKit.BOLD if bold else UiKit.FONT)
	UiKit.set_font_size(l, fs)
	l.add_theme_color_override("font_color", UiKit.TEXT if ink == UiKit.AUTO_COLOUR else ink)
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


## The words at a row's two ends, in the first of `ways` ([left, right], the fullest first)
## that fits its width: what gives way goes whole, nothing is cut and no type is set smaller.
## The left of a way may be a list of forms, the longest first: it takes the longest that fits
## beside the right. With a `voice`, the rows of one list all speak in the same way. The parts
## are "Lead" and "Side".
class Ends extends Container:
	## What it may say, the fullest first: [left, right].
	var ways: Array = []
	## Its list's voice, or null.
	var voice: Voice
	## The words at its left.
	var lead: Label
	## The words at its right.
	var side: Label

	func _init(the_ways: Array, lead_ink: Color, side_ink: Color, side_bold := false, the_voice: Voice = null) -> void:
		name = "Ends"
		ways = the_ways
		voice = the_voice
		if voice != null:
			voice.changed.connect(queue_sort)
		lead = UiKit.line(str(_forms(ways[0])[0]), UiKit.BODY, lead_ink, true)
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
		if what == NOTIFICATION_PREDELETE and voice != null:
			voice.gone(self)
		if what != NOTIFICATION_SORT_CHILDREN or size.x <= 1.0:
			return
		var at := 0
		while at < ways.size() - 1 and _left(ways[at]) == null:
			at += 1
		if voice != null:
			voice.needs(self, at)
			at = clampi(voice.level, at, ways.size() - 1)
		var way: Array = ways[at]
		var said: Variant = _left(way)
		if said == null:
			said = _forms(way)[-1]
		if lead.text != str(said):
			lead.text = str(said)
		if side.text != str(way[1]):
			side.text = str(way[1])
		var taken := _beside(way[1])
		fit_child_in_rect(lead, Rect2(0, 0, maxf(0.0, size.x - taken), size.y))
		var w := _wide(side, way[1])
		fit_child_in_rect(side, Rect2(size.x - w, 0, w, size.y))

	## The forms a way has for the left, the longest first.
	static func _forms(way: Array) -> Array:
		return Array(way[0]) if way[0] is Array or way[0] is PackedStringArray else [way[0]]

	## The longest form of a way's left that stands clear of its right, or null.
	func _left(way: Array) -> Variant:
		var room := floorf(size.x) - _beside(str(way[1]))
		for words in _forms(way):
			if _wide(lead, str(words)) <= room:
				return str(words)
		return null

	## How wide these words are in a label's type.
	static func _wide(l: Label, words: String) -> float:
		return ceilf(l.get_theme_font("font").get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x)

	## The room the words at the right take, with the gap before them; none when there are none.
	func _beside(words: String) -> float:
		return 0.0 if words == "" else UiKit.GAP + _wide(side, words)


## The last picks side by side: each cell the room its words need and an equal share of what is
## left. Where they don't all fit, the longest is said shorter first (its last part is a
## UiKit.FitLine); where even their shortest don't, the last cell, the oldest pick, is left out.
class Latest extends Container:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _get_minimum_size() -> Vector2:
		var tall := 0.0
		for c in _cells():
			tall = maxf(tall, c.get_combined_minimum_size().y)
		return Vector2(0, tall)

	func _notification(what: int) -> void:
		if what != NOTIFICATION_SORT_CHILDREN or size.x <= 1.0:
			return
		var cells := _cells()
		var wide: Array = []
		var n := cells.size()
		while n > 0 and wide.is_empty():
			wide = _shares(cells.slice(0, n))
			n -= 1
		var x := 0.0
		for i in cells.size():
			var cell: Control = cells[i]
			if cell.visible != (i < wide.size()):
				cell.visible = i < wide.size()
			if i < wide.size():
				fit_child_in_rect(cell, Rect2(x, 0, wide[i], size.y))
				x += float(wide[i]) + UiKit.GAP

	## What it holds and is not on its way out.
	func _cells() -> Array:
		return get_children().filter(func(c): return c is Control and not c.is_queued_for_deletion())

	## How wide each of these stands; none when they don't fit side by side at their shortest.
	func _shares(cells: Array) -> Array:
		var at: Array = cells.map(func(_c): return 0)
		while true:
			var need: Array = []
			var spare := size.x - UiKit.GAP * (cells.size() - 1)
			for i in cells.size():
				need.append(_need(cells[i], at[i]))
				spare -= float(need[i])
			if spare >= 0.0 or cells.size() == 1:
				return need.map(func(w): return maxf(1.0, float(w) + spare / cells.size()))
			var long := -1
			for i in cells.size():
				if at[i] < _line(cells[i]).choices.size() - 1 and (long < 0 or float(need[i]) > float(need[long])):
					long = i
			if long < 0:
				return []
			at[long] += 1
		return []

	## The words of a cell, or null for one that is a single line of words.
	static func _line(cell: Control) -> UiKit.FitLine:
		return (cell.get_child(cell.get_child_count() - 1) as UiKit.FitLine) if cell.get_child_count() > 0 else null

	## The room a cell needs to say its words in their `k`-th form.
	static func _need(cell: Control, k: int) -> float:
		var line := _line(cell)
		if line == null:
			return cell.get_combined_minimum_size().x
		return cell.get_combined_minimum_size().x - line.get_combined_minimum_size().x + Ends._wide(line, line.choices[k])


## The figures of a strip (figures) side by side: equal shares where the longest word fits one,
## else each the room its words need; on as many lines as it takes for all of them to fit, what
## is over on the last one sharing the whole of it. Loose ones, on no strip (`spread` off), keep
## to the left, each as wide as the widest of them.
class Figures extends Container:
	## Whether they share the whole width.
	var spread := true
	## The gap between two of them (px).
	var gap := float(UiKit.Space.CLOSE)
	## How many lines they stand on.
	var _lines := 1

	func _get_minimum_size() -> Vector2:
		return Vector2(_need().reduce(func(most, w): return maxf(most, w), 0.0), _tall() * _lines + gap * (_lines - 1))

	## The room each one's words need.
	func _need() -> Array:
		var need := get_children().map(func(c): return (c as Control).get_combined_minimum_size().x)
		if not spread and not need.is_empty():
			need.fill(need.max())
		return need

	## What is left of the width with `row` of them side by side (under 0: they don't fit).
	func _spare(row: Array) -> float:
		return size.x - gap * (row.size() - 1) - float(row.reduce(func(sum, w): return sum + w, 0.0))

	## The needs as they stand on `lines` lines: [[need...]...].
	static func _rows(need: Array, lines: int) -> Array:
		var across := ceili(need.size() / float(lines))
		return range(0, need.size(), across).map(func(at): return need.slice(at, at + across))

	## How tall one line of them is.
	func _tall() -> float:
		var tall := 0.0
		for c in get_children():
			tall = maxf(tall, (c as Control).get_combined_minimum_size().y)
		return tall

	func _notification(what: int) -> void:
		if what != NOTIFICATION_SORT_CHILDREN or size.x <= 1.0 or get_child_count() == 0:
			return
		var need := _need()
		var lines := 1
		while lines < need.size() and _rows(need, lines).any(func(row): return _spare(row) < 0.0):
			lines += 1
		var rows := _rows(need, lines)
		var share := func(row: Array) -> float: return (size.x - gap * (row.size() - 1)) / row.size()
		# Equal shares on every line or on none, so figures stand under each other.
		var equal: bool = rows.all(func(row): return float(row.max()) <= share.call(row))
		var tall := _tall()
		var i := 0
		for at in rows.size():
			var x := 0.0
			for w: float in rows[at]:
				var wide: float = w
				if spread:
					wide = share.call(rows[at]) if equal else w + _spare(rows[at]) / rows[at].size()
				fit_child_in_rect(get_child(i), Rect2(x, (tall + gap) * at, wide, tall))
				x += wide + gap
				i += 1
		if lines != _lines:
			_lines = lines
			update_minimum_size()


## A place in a deal with nothing in it yet: a dashed outline round what goes there.
class Slot extends PanelContainer:
	func _init(words: String) -> void:
		name = "EmptySlot"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size.y = 56.0
		var box := StyleBoxEmpty.new()
		box.set_content_margin_all(UiKit.GAP)
		add_theme_stylebox_override("panel", box)
		var l := UiKit.lbl(words, UiKit.SECONDARY, UiKit.MUTED)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		add_child(l)

	func _draw() -> void:
		var at := Rect2(Vector2(1, 1), size - Vector2(2, 2))
		var corners := [at.position, Vector2(at.end.x, at.position.y), at.end, Vector2(at.position.x, at.end.y)]
		for i in 4:
			draw_dashed_line(corners[i], corners[(i + 1) % 4], Color(UiKit.TEXT, 0.4), 1.5, 6.0)


## Draft night's stage, the whole window of it: one curtain in the drafting club's colour that falls
## away into the dark, one light from the rig, and him in it, near us, his boots in the pool it
## throws. Nothing else stands there. The words are the screen's own, over it.
class Night extends AwardWinnerVignette:
	## How many folds the curtain hangs in, across the window.
	const FOLDS := 22
	## A club colour darker than this has its curtain lighter than its guernsey, not darker.
	const DARK_CLUB := 0.16
	## Where he stands across the window and where his boots are down it, each 0 to 1, and how tall
	## he is with his arms down, in px. The screen sets these (stand).
	var spot := Vector2(0.5, 0.72)
	var tall := 300.0
	## What hangs behind him and what lies in front of his boots.
	var _behind := Control.new()
	var _before := Control.new()
	## How far he walks on, in his own heights, and the seconds the light takes to come up.
	const WALK := 0.75
	const LIGHT_UP := 0.35

	func _init() -> void:
		for one: Control in [_behind, _before]:
			one.mouse_filter = Control.MOUSE_FILTER_IGNORE
			one.set_anchors_preset(Control.PRESET_FULL_RECT)
			add_child(one)
		_behind.show_behind_parent = true
		_behind.draw.connect(_draw_house)
		_before.draw.connect(_draw_front)

	## Stands him at `at` (each way 0 to 1), `h` px tall.
	func stand(at: Vector2, h: float) -> void:
		spot = at
		tall = h
		queue_redraw()

	## The curtain's colour: the club's first, set apart from the guernsey in front of it.
	func cloth() -> Color:
		return cloth_of(_colours[0])

	## The same for a club's colours, without a stage.
	static func cloth_of(cols: Array) -> Color:
		var lead: Color = cols[0]
		return lead.lightened(0.16) if lead.get_luminance() < DARK_CLUB else lead.darkened(0.38)

	## Where his boots are now: walking on, easing to a stop on his mark.
	func _boots() -> Vector2:
		var k := clampf(_t / WALK_END, 0.0, 1.0)
		var on := 1.0 - (1.0 - k) * (1.0 - k)
		var mark := size * spot
		return Vector2(mark.x - tall * WALK * (1.0 - on), mark.y)

	func _draw() -> void:
		_behind.queue_redraw()
		_before.queue_redraw()
		if size.x <= 0.0 or size.y <= 0.0 or (_colours[0] as Array).is_empty():
			return
		_view = Transform2D.IDENTITY
		var scale := tall / FIGURE_PX
		var boots := _boots()
		var hip := Vector2(boots.x, boots.y - 38.0 * scale)
		var steps := maxi(2, roundi(tall * WALK / (PX_PER_M * scale) / STEP_M))
		if _t < WALK_END:
			var gone := (boots.x - (size.x * spot.x - tall * WALK)) / maxf(1.0, tall * WALK)
			_figure(hip, scale, 0, "walk", "front_r", int(gone * steps * 4.0) % 8, 0, _look)
		elif _t < ARMS_START:
			_poses(PLANT_END, [["walk", "front_r", (steps * 4) % 8], ["idle", "front", 0]], hip, scale)
		else:
			_poses(ARMS_START, [["idle", "front", 0], ["leap", "front", 1], ["leap", "front", 2],
					["leap", "front", 3], ["celebrate", "front", 0]], hip, scale)

	## The curtain, the light on it and the boards.
	func _draw_house() -> void:
		var cols: Array = _colours[0]
		if cols.is_empty():
			return
		var lit := smoothstep(0.0, LIGHT_UP, _t)
		house(_behind, cols, _boots(), tall, lit)

	## Paints the empty stage on `on` for a club's colours: the light falls at `mark`, for a man
	## `h` px tall, `lit` (0 to 1) of the way up.
	static func house(on: Control, cols: Array, mark: Vector2, h: float, lit := 1.0) -> void:
		var w := on.size.x
		var down := on.size.y
		var c := cloth_of(cols)
		on.draw_rect(Rect2(Vector2.ZERO, on.size), Color(0.03, 0.027, 0.04))
		var fold := w / FOLDS
		for i in FOLDS * 2:
			var from := i * fold * 0.5
			var to := from + fold * 0.5
			var shades := []
			for x: float in [from, to]:
				# In the light near him, gone at the sides; every second edge is the back of a fold.
				var near := 1.0 - smoothstep(h * 0.12, h * 1.25, absf(x - mark.x))
				var crest := 1.0 if (roundi(x / (fold * 0.5)) % 2) == 1 else 0.52
				shades.append(c * Color(1, 1, 1) * (0.16 + 0.84 * near * (0.35 + 0.65 * lit)) * crest)
			for pair in [[0.0, mark.y - h * 0.62, 0.30, 1.0], [mark.y - h * 0.62, mark.y, 1.0, 0.72]]:
				var top := maxf(0.0, float(pair[0]))
				var foot := maxf(top, float(pair[1]))
				var cs := PackedColorArray()
				for one in [[0, 2], [1, 2], [1, 3], [0, 3]]:
					var shade: Color = shades[one[0]] * float(pair[one[1]])
					shade.a = 1.0
					cs.append(shade)
				on.draw_polygon(PackedVector2Array([Vector2(from, top), Vector2(to, top), Vector2(to, foot), Vector2(from, foot)]), cs)
		_glow(on, Vector2(mark.x, mark.y - h * 0.55), Vector2(h * 0.85, h * 0.95), Color(1.0, 0.95, 0.85, 0.30 * lit))
		# The beam, soft at both its edges.
		var src := Vector2(mark.x - h * 0.45, -h * 0.35)
		for half in [-1.0, 1.0]:
			on.draw_polygon(PackedVector2Array([src, src + Vector2(half * h * 0.16, 0), mark + Vector2(half * h * 0.5, 0), mark]),
					PackedColorArray([Color(1, 0.96, 0.86, 0.17 * lit), Color(1, 0.96, 0.86, 0.0),
					Color(1, 0.96, 0.86, 0.0), Color(1, 0.96, 0.86, 0.10 * lit)]))
		# The boards, and the pool of light on them.
		var boards := c.lerp(Color(0.16, 0.13, 0.12), 0.72)
		boards.a = 1.0
		on.draw_polygon(PackedVector2Array([Vector2(0, mark.y - h * 0.03), Vector2(w, mark.y - h * 0.03), Vector2(w, down), Vector2(0, down)]),
				PackedColorArray([boards.darkened(0.35), boards.darkened(0.35), boards.darkened(0.88), boards.darkened(0.88)]))
		_glow(on, mark, Vector2(h * 0.62, h * 0.13), Color(1.0, 0.94, 0.82, 0.62 * lit))

	## A soft round light on `on`, bright in the middle and gone at its rim.
	static func _glow(on: Control, at: Vector2, reach: Vector2, ink: Color) -> void:
		const RINGS := [[0.0, 1.0], [0.25, 0.80], [0.5, 0.42], [0.75, 0.13], [1.0, 0.0]]
		const SIDES := 40
		for r in RINGS.size() - 1:
			for i in SIDES:
				var a := Vector2.from_angle(TAU * i / SIDES) * reach
				var b := Vector2.from_angle(TAU * (i + 1) / SIDES) * reach
				var inner := Color(ink, ink.a * float(RINGS[r][1]))
				var outer := Color(ink, ink.a * float(RINGS[r + 1][1]))
				var near := float(RINGS[r][0])
				var far := float(RINGS[r + 1][0])
				if near == 0.0:
					on.draw_polygon(PackedVector2Array([at, at + a * far, at + b * far]), PackedColorArray([inner, outer, outer]))
				else:
					on.draw_polygon(PackedVector2Array([at + a * near, at + a * far, at + b * far, at + b * near]),
							PackedColorArray([inner, outer, outer, inner]))

	## The dark in front of the stage, over his boots, that the words under him stand on.
	func _draw_front() -> void:
		var y := size.y * spot.y
		if size.y - y < tall * 0.2:
			return
		var dark := Color(0.03, 0.027, 0.04)
		_before.draw_polygon(PackedVector2Array([Vector2(0, y + tall * 0.03), Vector2(size.x, y + tall * 0.03),
				Vector2(size.x, y + tall * 0.2), Vector2(0, y + tall * 0.2)]),
				PackedColorArray([Color(dark, 0.0), Color(dark, 0.0), Color(dark, 0.78), Color(dark, 0.78)]))
		_before.draw_rect(Rect2(0, y + tall * 0.2, size.x, size.y), Color(dark, 0.78))


## The empty stage with the club's guernsey hung in the light, where match scenes are switched off.
class Hung extends Control:
	var _club := ""
	var _spot := Vector2(0.5, 0.72)
	var _tall := 300.0
	var _kit: Control

	func _init(club: String) -> void:
		_club = club
		name = "BigGuernsey"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_kit = UiKit.club_marker(club, 200.0)
		add_child(_kit)
		resized.connect(_place)

	## Hangs it where a man `h` px tall would stand at `at` (each way 0 to 1).
	func stand(at: Vector2, h: float) -> void:
		_spot = at
		_tall = h
		_place()

	func _place() -> void:
		var s := floorf(minf(_tall * 0.92, size.x * 0.92))
		_kit.custom_minimum_size = Vector2(s, s)
		_kit.size = Vector2(s, s)
		_kit.position = (size * _spot - Vector2(s * 0.5, s + _tall * 0.08)).floor()
		queue_redraw()

	func _draw() -> void:
		Night.house(self, GameDB.club_marker_colours(_club), size * _spot, _tall)


## The top of the draft board: a band across the window, up to its very top. While a rival is on the
## clock it is a quiet panel in his club's tint; when it is our turn it is our painted board, cut on
## the slant with our other colour along the cut.
class Band extends HBoxContainer:
	## How far the cut leans over the band's height, and how wide the stripe along it is, in px.
	const SLANT := 22.0
	const STRIPE := 6.0
	## The painted face (our turn) or the quiet ground.
	var face := UiKit.PANEL
	## The stripe's colour; clear while it is not our turn.
	var stripe := Color.TRANSPARENT
	## How far the band runs past its own box, to the window's left, top and right edges.
	var bleed := Vector3.ZERO
	## What stands past the cut (the way into the Combine), or null.
	var past: Control
	## How far this one's cut leans, and how far it stands off what is past it.
	var slant := SLANT
	var lead := float(UiKit.Space.PAD)

	func _init() -> void:
		name = "DraftTop"
		sort_children.connect(queue_redraw)

	## Room kept clear for the cut and its stripes at the end of what is written on the band.
	func keep_clear() -> void:
		var gap := Control.new()
		gap.name = "CutRoom"
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		gap.custom_minimum_size.x = maxf(0.0, lead + STRIPE + 7.0 + slant / 2.0 - get_theme_constant("separation"))
		add_child(gap)

	## Paints it for `code`: our board when `ours`, else a tint of the club's colour.
	func dress(code: String, ours: bool) -> void:
		face = painted(code) if ours else UiKit.tinted("card", UiKit.club_wash(code))
		stripe = ScoreBug.other_colour(code, face) if ours else Color.TRANSPARENT
		queue_redraw()

	## The colour our board is painted.
	static func painted(code: String) -> Color:
		return ScoreBug.deep(UiKit.club_ink(code))

	func _draw() -> void:
		var top := -bleed.y
		var right := size.x + bleed.z
		draw_rect(Rect2(-bleed.x, top, right + bleed.x, size.y - top), face)
		if stripe.a <= 0.0:
			return
		var at := (past.position.x if past != null else size.x) - lead
		cut(self, at, top, size.y, right, face, stripe, slant)

	## The slanted cut on `on` at `at`: the far side of it darker, the stripe and its fine line along it.
	static func cut(on: CanvasItem, at: float, top: float, foot: float, right: float, ground: Color, ink: Color,
			slanted := SLANT) -> void:
		var lean := slanted / 2.0
		on.draw_colored_polygon(PackedVector2Array([Vector2(at + lean, top), Vector2(right, top), Vector2(right, foot),
				Vector2(at - lean, foot)]), ground.darkened(0.42))
		for band in [[0.0, STRIPE], [STRIPE + 4.0, 2.0]]:
			var r := at - float(band[0])
			var l := r - float(band[1])
			on.draw_colored_polygon(PackedVector2Array([Vector2(l + lean, top), Vector2(r + lean, top),
					Vector2(r - lean, foot), Vector2(l - lean, foot)]), ink)


## Our turn, said once: our painted board drops over the whole window with the pick on it as large as
## it goes and our guernsey under it, holds long enough to read, and folds up into the band. While it
## is up no tap, click or key reaches the page it hides; the first one ends it early.
class Turn extends Control:
	## Seconds it takes to drop, how long it holds, and how long it takes to fold away.
	const DROP := 0.18
	const HOLD := 0.62
	const FOLD := 0.24
	## How thick the board's painted foot is, and the width from which its parts stand side by side.
	const FOOT := 5.0
	const WIDE := 480.0
	## On a phone: how far down the cut runs, and how far it falls from the right edge to the left.
	const CUT_AT := 0.47
	const CUT_FALL := 0.13
	var _face := Color.BLACK
	var _stripe := Color.WHITE
	## The board, which cuts off what stands past its foot.
	var _board := Control.new()
	var _kit: Control
	var _pick: Label
	var _said: Label
	## How tall it is dropped, and folded.
	var _full := 0.0
	var _low := 0.0
	## The width it was last laid out for.
	var _laid := 0.0
	## The longest it waits, ended early, for the finger that ended it to lift (seconds).
	const LIFT := 0.5
	## Its drop, hold and fold; whether it was ended early; and the presses it took, till they lift.
	var _show: Tween
	var _ended := false
	var _held := {}

	func _init(club: String, pick: int, full: float, low: float) -> void:
		name = "OurTurn"
		mouse_filter = Control.MOUSE_FILTER_STOP
		_full = full
		_low = low
		_face = Band.painted(club)
		_stripe = ScoreBug.other_colour(club, _face)
		_board.name = "TurnBoard"
		_board.clip_contents = true
		_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_board)
		_board.draw.connect(_paint)
		_board.resized.connect(_place)
		_kit = UiKit.club_marker(club, 400.0)
		_board.add_child(_kit)
		_pick = _painted("Pick %d" % pick)
		_said = _painted("We're on the clock")
		resized.connect(func() -> void: _board.size.x = size.x)

	## A line painted on the board.
	func _painted(words: String) -> Label:
		var l := UiKit.line(words, UiKit.HERO)
		l.add_theme_font_override("font", UiKit.DISPLAY)
		UiKit.shade(l, UiKit.HERO)
		ScoreBug.paint_on(l, _face)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_board.add_child(l)
		return l

	## The guernsey at the far end (under the words on a phone), cut off by the board's foot; the
	## pick as large as the rest holds.
	func _place() -> void:
		_board.queue_redraw()
		var wide := _board.size.x
		if wide <= 1.0 or wide == _laid:
			return
		_laid = wide
		var beside := wide >= WIDE
		var s := minf(_full * 1.02, wide * 0.44) if beside else minf(wide * 1.14, _full * 0.56)
		_kit.custom_minimum_size = Vector2(s, s)
		_kit.size = Vector2(s, s)
		_kit.position = Vector2(wide - s * 0.97, _full - s * 0.9) if beside else Vector2((wide - s) * 0.5, _full - s * 0.9)
		# Beside the guernsey they stop clear of the cut where it leans in lowest.
		var room := (wide - s * 0.93 - _full * 0.05 if beside else wide) - UiKit.Space.GUTTER * 2.0
		var tall := 0.0
		for one in [[_pick, _full * (0.5 if beside else 0.24)], [_said, _full * (0.17 if beside else 0.08)]]:
			var l: Label = one[0]
			var long := UiKit.DISPLAY.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x / 100.0
			UiKit.set_font_size(l, floori(minf(float(one[1]), room / long)), "font_size", true)
			l.reset_size()
			l.position = Vector2(UiKit.Space.GUTTER if beside else roundf((wide - l.size.x) * 0.5), tall)
			tall += l.size.y * 0.86
		# The two of them in the middle of their part of the board.
		var part := _full if beside else _full * (CUT_AT - CUT_FALL * 0.5)
		for l: Label in [_pick, _said]:
			l.position.y += roundf((part - tall) * 0.5)
			l.pivot_offset = l.size * 0.5

	func _paint() -> void:
		var w := _board.size.x
		_board.draw_rect(Rect2(Vector2.ZERO, _board.size), _face)
		if w >= WIDE:
			Band.cut(_board, w - _kit.size.x * 0.93, 0.0, _full, w, _face, _stripe, _full * 0.16)
		else:
			var far := _full * CUT_AT
			var fall := w * CUT_FALL
			_board.draw_colored_polygon(PackedVector2Array([Vector2(0, far + fall), Vector2(w, far - fall),
					Vector2(w, _full), Vector2(0, _full)]), _face.darkened(0.42))
			for band in [[0.0, 9.0], [15.0, 3.0]]:
				var y := far - float(band[0])
				var up := y - float(band[1])
				_board.draw_colored_polygon(PackedVector2Array([Vector2(0, up + fall), Vector2(w, up - fall),
						Vector2(w, y - fall), Vector2(0, y + fall)]), _stripe)
		# The painted edge along its foot, seen as it drops and folds; down, it runs off the window.
		if _board.size.y < _full - 0.5:
			_board.draw_rect(Rect2(0, _board.size.y - FOOT, w, FOOT), _stripe)

	## Plays it once; with motion off it never shows.
	func play() -> void:
		if not UiKit.motion_on():
			queue_free()
			return
		_board.size = Vector2(size.x, _low)
		var tw := create_tween()
		_show = tw
		tw.tween_property(_board, "size:y", _full, DROP).set_trans(UiKit.Motion.TRANS_IN).set_ease(UiKit.Motion.EASE_IN)
		tw.tween_interval(HOLD)
		tw.tween_property(_board, "size:y", _low, FOLD).set_trans(UiKit.Motion.TRANS_IN).set_ease(Tween.EASE_IN_OUT)
		tw.parallel().tween_property(_board, "modulate:a", 0.0, FOLD * 0.25).set_delay(FOLD * 0.75)
		tw.tween_callback(queue_free)
		# The pick lands as the board does, with the kit's own weight, sound and buzz.
		UiKit.land(_pick, DROP * 0.8)

	## Every press goes no further than this, with its lift: a finger's touch comes as a click too,
	## and neither may land on a button the board hides. A press begun before the board came keeps its lift.
	func _input(e: InputEvent) -> void:
		var which := ""
		if e is InputEventScreenTouch:
			which = "touch%d" % (e as InputEventScreenTouch).index
		elif e is InputEventMouseButton:
			which = "mouse%d" % (e as InputEventMouseButton).button_index
		elif e is InputEventKey:
			which = "key%d" % (e as InputEventKey).physical_keycode
		elif e is InputEventJoypadButton:
			which = "pad%d" % (e as InputEventJoypadButton).button_index
		if which == "":
			return
		if e.is_pressed():
			get_viewport().set_input_as_handled()
			if not e.is_echo():
				_held[which] = true
				end()
		elif _held.erase(which):
			get_viewport().set_input_as_handled()
			if _held.is_empty():
				queue_free()

	## Ends it early: the band shows at once, and this goes when the press that ended it lifts.
	func end() -> void:
		if _ended:
			return
		_ended = true
		if _show != null:
			_show.kill()
		_board.hide()
		get_tree().create_timer(LIFT).timeout.connect(queue_free)


## The head of a prospect's page on a PC: a board painted in his position's colour across the top of
## the page, his name and his reads on it, his position in large letters past the slanted cut (both of
## them, one over the other, for a man who plays two).
class Head extends PanelContainer:
	## How wide the end past the cut is, and how far the cut leans.
	const FAR := 86.0
	const LEAN := 26.0
	var _face := Color.BLACK
	var _ink := Color.WHITE
	var _tags := PackedStringArray()
	## How far it runs past its own box, to the page's edges.
	var _bleed := 0.0

	func _init(tag: String, ink: Color, bleed: float) -> void:
		name = "HeadBoard"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_bleed = bleed
		_ink = ink
		_face = ScoreBug.deep(_ink)
		_tags = tag.split("/", false)
		var sb := StyleBoxFlat.new()
		sb.bg_color = _face
		sb.corner_radius_top_left = UiKit.RADIUS
		sb.corner_radius_top_right = UiKit.RADIUS
		sb.expand_margin_left = bleed
		sb.expand_margin_right = bleed
		sb.expand_margin_top = bleed
		sb.content_margin_bottom = UiKit.Space.CLOSE
		sb.content_margin_right = FAR - bleed + LEAN * 0.5 + 12.0
		add_theme_stylebox_override("panel", sb)

	## Everything written on it in what reads there, and `name_l`, his name, as large as one line of a
	## page `wide` px across holds up to `most` px (on two lines where that would be small).
	func paint(name_l: Label, most: float, wide: float) -> void:
		for l: Label in find_children("*", "Label", true, false):
			ScoreBug.paint_on(l, _face)
		var room := wide - _bleed - FAR - LEAN * 0.5 - 14.0
		var one := UiKit.DISPLAY.get_string_size(name_l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x / 100.0
		UiKit.set_font_size(name_l, clampi(floori(room / one), 24, int(most)), "font_size", true)
		name_l.add_theme_constant_override("line_spacing", -6)

	func _draw() -> void:
		var right := size.x + _bleed
		var top := -_bleed
		var at := right - FAR
		var lean := LEAN * 0.5
		var r := float(UiKit.RADIUS)
		var end := PackedVector2Array([Vector2(at + lean, top)])
		for i in 5:
			end.append(Vector2(right - r, top + r) + Vector2.from_angle(-PI * 0.5 + PI * 0.125 * i) * r)
		end.append_array([Vector2(right, size.y), Vector2(at - lean, size.y)])
		draw_colored_polygon(end, _face.darkened(0.45))
		for band in [[0.0, 5.0], [9.0, 2.0]]:
			var x := at - float(band[0])
			var l := x - float(band[1])
			draw_colored_polygon(PackedVector2Array([Vector2(l + lean, top), Vector2(x + lean, top),
					Vector2(x - lean, size.y), Vector2(l - lean, size.y)]), _ink.lightened(0.25))
		# His position, as large as the end holds.
		var room := FAR - LEAN * 0.5 - 10.0
		var fs := 46
		for t in _tags:
			fs = mini(fs, floori(room * 100.0 / UiKit.DISPLAY.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x))
		var mid := (top + size.y) * 0.5 - fs * 0.5 * (_tags.size() - 1)
		for i in _tags.size():
			var long := UiKit.DISPLAY.get_string_size(_tags[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string(UiKit.DISPLAY, Vector2(right - 6.0 - room * 0.5 - long * 0.5, mid + fs * 0.36 + fs * i), _tags[i],
					HORIZONTAL_ALIGNMENT_LEFT, -1, fs, _ink.lightened(0.25))


## What our scouts make of a man, at the right of his row: his OVR and his POT, each in its own
## column so they line up down the list. `stack`: one over the other with its own caption, where the
## row is narrow.
class Reads extends VBoxContainer:
	## A column's width at the text size 1.
	const COLUMN := 47

	func _init(ovr: String, pot: String, fs := UiKit.HEADING, wide := 0, stack := false) -> void:
		name = "Reads"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var both: BoxContainer = UiKit.vbox(0) if stack else UiKit.hbox(UiKit.Space.TIGHT if wide == 0 else UiKit.GAP)
		add_child(both)
		for one in [[ovr, "OVR"], [pot, "POT"]]:
			var l := UiKit.figure(one[0], UiKit.NAME if stack else fs)
			l.name = one[1]
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			l.custom_minimum_size.x = UiKit.px(wide if wide > 0 else COLUMN)
			if not stack:
				both.add_child(l)
				continue
			var h := UiKit.hbox(UiKit.Space.TIGHT)
			h.add_child(l)
			h.add_child(UiKit.line(one[1], UiKit.FINE, UiKit.MUTED))
			both.add_child(h)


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
	## The fewest columns a class is stood in.
	const COLUMNS_LEAST := 10
	## The tallest a block is, its gap included: beside its width, and at all.
	const SQUAT := 1.25
	const BLOCK := 24.0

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

	## Which of `columns` a result stands in.
	static func _column(good: float, columns: int) -> int:
		return clampi(roundi(good * (columns - 1)), 0, columns - 1)

	## How many stand in the fullest of `columns`.
	func _tallest(columns: int) -> int:
		var stood := PackedInt32Array()
		stood.resize(columns)
		var most := 1
		for m in marks:
			var c := _column(float(m[0]), columns)
			stood[c] += 1
			most = maxi(most, stood[c])
		return most

	func _draw() -> void:
		var ground := size.y - 1.0
		# A column for every result there is room for, or as many fewer as it takes for the
		# fullest to reach the top.
		var columns := clampi(steps + 1, 2, maxi(2, floori(size.x / COLUMN)))
		while columns > COLUMNS_LEAST and _tallest(columns) * size.x / columns * SQUAT < ground:
			columns -= 1
		var wide := size.x / columns
		var stood := PackedInt32Array()
		stood.resize(columns)
		var step := minf(minf(BLOCK, wide * SQUAT), (ground - 1.0) / _tallest(columns))
		var gap := 1.0 if step >= 3.0 else 0.0
		if middle >= 0.0:
			var x := roundf(wide * (roundf(middle * (columns - 1)) + 0.5))
			draw_rect(Rect2(x - 1.0, 0, 2.0, ground), Color(UiKit.TEXT, 0.35))
		for i in marks.size():
			var c := _column(float(marks[i][0]), columns)
			stood[c] += 1
			draw_rect(Rect2(roundf(wide * c) + 0.5, ground - step * stood[c],
					maxf(2.0, roundf(wide) - 1.0), step - gap), marks[i][1])
		draw_rect(Rect2(0, ground, size.x, 1.0), UiKit.LINE)


## A list's places, one drawn for each: `taken` of them first, the rest open. Your club's ink
## is on the open ones, or on the taken ones where those are what counts (`count_taken`).
class Places extends Control:
	## How many are taken.
	var taken := 0
	## How many there are.
	var places := 1
	## The ink of the ones that count.
	var ink := Color.WHITE
	## Whether the taken ones are those.
	var count_taken := false

	func _init(is_taken: int, the_places: int, the_ink: Color, taken_count := false) -> void:
		name = "Places"
		taken = is_taken
		places = maxi(1, the_places)
		ink = the_ink
		count_taken = taken_count
		custom_minimum_size = Vector2(80, 16)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			queue_redraw()

	func _draw() -> void:
		var step := size.x / places
		for i in places:
			draw_rect(Rect2(roundf(i * step), 0, maxf(2.0, floorf(step) - 2.0), size.y),
					ink if (i < taken) == count_taken else Color(UiKit.TEXT, 0.28))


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


## A fact held together: its spaces do not break, so a line of facts breaks only between them.
static func bind(words: String) -> String:
	return words.replace(" ", "\u00a0")


## A sentence in two parts that breaks, where it needs two lines of `room`, between them: a part
## one line has room for is held together (bind). `fs`: its type's size.
static func halves(first: String, second: String, fs: int, room: float) -> String:
	var said := PackedStringArray()
	for part in [first, second]:
		said.append(bind(part) if _wide_in(UiKit.FONT, part, fs) <= room else str(part))
	return " ".join(said)


## Keeps each of `parts` of what a label says on one line, where its words need more than one: a
## man's name, a club's, a sentence. A part that no line has room for keeps its last word whole,
## and a word with a hyphen in it that would break there starts a line of its own. To be told
## again whenever the label says something new.
static func hold(l: Label, parts: Array) -> void:
	var told := l.has_meta("held")
	l.set_meta("held", [l.text, parts])
	var say := func() -> void:
		var held: Array = l.get_meta("held")
		var words := str(held[0])
		if line_wide(l, words) > l.size.x:
			var joined := Array(words.replace("\n", " ").split(" ", false)).filter(func(w): return w.length() > 1 and w.contains("-"))
			for part in held[1] + joined:
				words = _kept(l, words, str(part))
		if l.text != words:
			l.text = words
	if not told:
		l.resized.connect(say)
	say.call()


## `words` with `part` of them (or, where no line has room for it, its last word) kept on one
## line of the label (hold).
static func _kept(l: Label, words: String, part: String) -> String:
	if line_wide(l, part) > l.size.x:
		part = part.split(" ")[-1]
	if part == "" or line_wide(l, part) > l.size.x:
		return words
	var whole := bind(part)
	words = words.replace(part, whole)
	return words.replace(" " + whole, "\n" + whole) if part.contains("-") and _broken(l, words, whole) else words


## Whether a label as wide as this one now breaks `words` inside `part` of them.
static func _broken(l: Label, words: String, part: String) -> bool:
	var set_words := TextParagraph.new()
	set_words.width = l.size.x
	set_words.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE \
			| l.autowrap_trim_flags
	set_words.add_string(words, l.get_theme_font("font"), l.get_theme_font_size("font_size"))
	var starts := words.find(part)
	return range(set_words.get_line_count()).any(func(i):
		var ends := set_words.get_line_range(i).y
		return ends > starts and ends < starts + part.length())


## The last two words of what is said: held together (hold), they leave no word alone on a last
## line.
static func tail(words: String) -> String:
	return " ".join(words.split(" ").slice(-2))


## Words that leave none of them alone on a last line, for a paragraph that hold can't mind
## (NameInk's, whose names wear a club's ink).
static func paired(words: String) -> String:
	return words.trim_suffix(tail(words)) + bind(tail(words))


## Words that leave none of them alone on a last line, however wide they stand.
static func sentence(words: String, fs := UiKit.SECONDARY, ink := UiKit.AUTO_COLOUR) -> Label:
	var l := UiKit.lbl(words, fs, UiKit.TEXT if ink == UiKit.AUTO_COLOUR else ink)
	hold(l, [tail(words)])
	return l


## How wide `words` are on one line of a label.
static func line_wide(l: Label, words: String) -> float:
	return l.get_theme_font("font").get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x


## A line of facts with " · " between them that runs on, where it must, to a line that starts
## with a fact: no dot hangs at a line's end, and none breaks inside that a line has room for.
## One too long for a line breaks before its brackets ("Sandringham Dragons", "(Talent League)").
static func facts(list: Array, fs := UiKit.BODY, ink := UiKit.AUTO_COLOUR) -> Label:
	var l := UiKit.lbl(" · ".join(PackedStringArray(list)), fs, UiKit.TEXT if ink == UiKit.AUTO_COLOUR else ink)
	l.resized.connect(func() -> void:
		var lines := PackedStringArray()
		for fact in list:
			var one := bind(str(fact))
			var cut := str(fact).rfind(" (") + 1
			if line_wide(l, str(fact)) > l.size.x:
				one = str(fact) if cut == 0 else str(fact).left(cut) + bind(str(fact).substr(cut))
			if lines.is_empty() or line_wide(l, lines[-1] + " · " + one) > l.size.x:
				lines.append(one)
			else:
				lines[-1] += " · " + one
		var words := "\n".join(lines)
		if l.text != words:
			l.text = words)
	return l


## Stands a stat's bar (UiParts.bar_row) beside its name where the kit has run it under: for a
## column with the width for it and not the height. `name_w`: the names' room (px).
static func lined(row: HBoxContainer, name_w: float) -> void:
	var what := row.find_child("Name", true, false) as Label
	var bar := row.find_child("Meter", true, false) as Control
	var under := what.get_parent()
	if under != row:
		for part in [bar, what]:
			under.remove_child(part)
			row.add_child(part)
			row.move_child(part, 0)
		UiKit.drop(under)
	what.size_flags_horizontal = Control.SIZE_FILL
	what.custom_minimum_size.x = name_w
	row.custom_minimum_size.y = 0.0


## Has a search field say, while it is empty, the longest of `choices` it has room for.
static func fit_search(field: LineEdit, choices: PackedStringArray) -> void:
	var say := func() -> void:
		var room := field.size.x - field.get_theme_stylebox("normal").get_minimum_size().x
		for words in choices:
			field.placeholder_text = words
			if field.get_theme_font("font").get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1,
					field.get_theme_font_size("font_size")).x <= room:
				break
	field.resized.connect(say)


## UiParts.stat_strip whose figures share its width by what their words need (Figures), so no
## word breaks while its neighbour has room to spare. `fs`: the figures' size.
static func figures(items: Array, fs := UiKit.NUMBER) -> PanelContainer:
	var strip := UiParts.stat_strip(items, fs)
	var row := strip.get_child(0)
	var cells := Figures.new()
	cells.name = "Figures"
	cells.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for stat in row.get_children():
		row.remove_child(stat)
		(stat.get_node("Caption") as Label).autowrap_mode = TextServer.AUTOWRAP_OFF
		cells.add_child(stat)
	UiKit.drop(row)
	strip.add_child(cells)
	return strip


## His position's ink.
static func role_ink(p: Dictionary) -> Color:
	return UiKit.ROLE_COLOUR.get(str(p.get("role", "")).split("/")[0], UiKit.TEXT)


## Your club's ink for what suits your coach's game (draft fit), on `surface` (a card by default): a
## red club (whose red stays off text, club_name_colour) uses its second, so the mark still reads as
## yours and never as white.
static func fit_colour(club: String, surface := UiKit.AUTO_COLOUR) -> Color:
	var ink := UiKit.club_name_colour(UiKit.club_ink(club, surface))
	if ink == UiKit.TEXT:
		ink = UiKit.club_name_colour(UiKit.club_ink_second(club, surface))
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


## Stands a title bar's title at its left, beside the back arrow, where the bar holds more
## than the title.
static func title_left(bar: HBoxContainer) -> void:
	var title := bar.get_child(1) as Label
	var place := func() -> void:
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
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


## A quiet button on a surface in a club's colour: lifted from that surface, where the kit's own
## face would sink into it.
static func lift(b: Button, ground: Color) -> void:
	for state in [["normal", 0.16], ["hover", 0.24], ["pressed", 0.10], ["hover_pressed", 0.10]]:
		var face := b.get_theme_stylebox(state[0]).duplicate() as StyleBoxFlat
		face.bg_color = ground.lerp(UiKit.TEXT, state[1])
		b.add_theme_stylebox_override(state[0], face)


## Makes a button low enough for a table's row: less room over and under its word.
static func slim(b: Button) -> void:
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var face := b.get_theme_stylebox(state).duplicate() as StyleBox
		face.content_margin_top = UiKit.Space.HAIR
		face.content_margin_bottom = UiKit.Space.HAIR
		b.add_theme_stylebox_override(state, face)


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


## Whether a sheet over `at` has a PC's room.
static func _roomy(at: Control) -> bool:
	return ScreenLayout.roomy(UiKit.view_width(at), UiKit.view_height(at))


## How wide a sheet that offers men is over `host` (UiKit.modal_box's max_w).
static func men_width(host: Control) -> float:
	return MEN_W[0 if _roomy(host) else 1]


## The top of such a sheet: its title over what is on offer, and its figures (null for none),
## at the right on a PC. `into`: the sheet's body.
static func men_head(into: Container, title: String, words: String, figures: Control = null) -> void:
	var wide := _roomy(into)
	var head: BoxContainer = UiKit.hbox(UiKit.Space.GUTTER) if wide else UiKit.vbox(UiKit.GAP)
	into.add_child(head)
	var v := UiKit.vbox(UiKit.Space.SLIM)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(v)
	v.add_child(UiKit.sheet_title(title))
	var said := UiKit.lbl(words, UiKit.BODY, UiKit.TEXT)
	hold(said, [tail(words)])
	v.add_child(said)
	if figures == null:
		return
	if wide:
		figures.custom_minimum_size.x = UiKit.px(320)
		figures.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(figures)


## The men left to take: the first MEN_SHOWN of `pool`, best first, each on his position's edge
## with a button that says `word`, is named `prefix` and his id, and tells `take` his id. A card
## each on a phone; on a PC a line each, or two cards across in a window too narrow for that.
## Where your challenge bars a man his button is shut and says so, and a line under him says
## why; `challenge` false: it has no say on this sheet.
static func men_left(into: Container, pool: Array, word: String, prefix: String, take: Callable, challenge := true) -> void:
	var wide := _roomy(into)
	var inside := minf(men_width(into), UiKit.view_width(into) - 24.0) - 32.0
	var lines := wide and inside >= MEN_LINES_W * UiKit.text_scale
	var men := into
	if wide:
		var grid := GridContainer.new()
		grid.columns = 1 if lines else 2
		grid.add_theme_constant_override("h_separation", UiKit.GAP)
		grid.add_theme_constant_override("v_separation", UiKit.Space.TIGHT if lines else UiKit.GAP)
		into.add_child(grid)
		men = grid
		inside = (inside - UiKit.GAP) / 2.0
	var shown: Array = pool.slice(0, MEN_SHOWN)
	var under := _button_under(shown, inside - UiKit.SHEET_EDGE - 2.0 * UiKit.GAP, challenge)
	for p in shown:
		var b := UiKit.edged(UiKit.btn(word, UiKit.BODY))
		b.name = prefix + str(p["id"])
		b.custom_minimum_size = Vector2(UiKit.px(MEN_KEY_W), MEN_LINE_H - UiKit.Space.CLOSE if lines else 44.0)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		# Said on the button and in a line under him, never only on hover (a phone has none).
		var barred := Challenge.block_reason(GameState, p) if challenge else ""
		if barred != "":
			b.text = Challenge.short_tag(GameState, p)
			b.disabled = true
		b.pressed.connect(take.bind(str(p["id"])))
		men.add_child(_man_line(p, b, barred) if lines else _man_card(p, b, barred, under))


## Whether the buttons on these men's cards have to stand under the ratings: on a narrow phone at a
## large text size `room` holds a rating, a button and what some man plays with his age no more.
static func _button_under(men: Array, room: float, challenge: bool) -> bool:
	for p in men:
		var kind := _wide_in(UiKit.BOLD, DraftNight.position_words(p), UiKit.SECONDARY) + UiKit.Space.CLOSE \
				+ _wide_in(UiKit.FONT, _man_age(p), UiKit.SECONDARY)
		var shut := Challenge.short_tag(GameState, p) if challenge else ""
		var key := maxf(UiKit.px(MEN_KEY_W), _wide_in(UiKit.BOLD, shut, UiKit.BODY) + 2.0 * UiKit.GAP)
		if kind + UiKit.px(UiKit.PLATE_W) + key + 2.0 * UiKit.GAP > room:
			return true
	return false


## How wide `words` are on one line in `font` at the type size `fs`.
static func _wide_in(font: Font, words: String, fs: int) -> float:
	return ceilf(font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(fs)).x)


## A man left to take, on his position's edge: who he is, his rating and his button; under
## them where he comes from, who he plays like and, when our challenge bars him, why. `under`:
## his button stands under his rating, beside where he comes from.
static func _man_card(p: Dictionary, button: Button, barred: String, under: bool) -> PanelContainer:
	var card := UiKit.card(role_ink(p), UiKit.GAP)
	card.name = "Man_%s" % str(p["id"])
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := UiKit.vbox(UiKit.Space.THIN)
	card.add_child(v)
	var h := UiKit.hbox(UiKit.GAP)
	v.add_child(h)
	var who := UiKit.vbox(0)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(who)
	who.add_child(_man_name(p))
	var kind := UiKit.hbox(UiKit.Space.CLOSE)
	who.add_child(kind)
	kind.add_child(_man_position(p))
	kind.add_child(UiKit.line(_man_age(p), UiKit.SECONDARY, UiKit.TEXT))
	var plates := UiParts.rating_plates(int(Rating.ovr(p, 0)))
	h.add_child(plates)
	var says := v
	if under:
		(plates.get_node("RowOvr") as Control).custom_minimum_size.x = UiKit.px(MEN_KEY_W)
		var low := UiKit.hbox(UiKit.GAP)
		v.add_child(low)
		says = UiKit.vbox(UiKit.Space.THIN)
		says.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		says.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		low.add_child(says)
		low.add_child(button)
	else:
		h.add_child(button)
	says.add_child(_man_from(p))
	var like := _man_like(p)
	if like != null:
		says.add_child(like)
	if barred != "":
		v.add_child(_man_barred(p, barred))
	return card


## The same man on one line of a PC's list.
static func _man_line(p: Dictionary, button: Button, barred: String) -> PanelContainer:
	var card := UiKit.card(role_ink(p), UiKit.GAP)
	card.name = "Man_%s" % str(p["id"])
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var face := card.get_theme_stylebox("panel") as StyleBoxFlat
	face.content_margin_top = 0
	face.content_margin_bottom = 0
	var h := UiKit.hbox(UiKit.Space.PAD)
	h.custom_minimum_size.y = MEN_LINE_H
	card.add_child(h)
	var cells := [_man_name(p), _man_position(p), UiKit.line(_man_age(p), UiKit.SECONDARY, UiKit.TEXT)]
	for i in cells.size():
		(cells[i] as Control).custom_minimum_size.x = UiKit.px(int(MEN_COLUMNS[i]))
		(cells[i] as Control).size_flags_horizontal = Control.SIZE_FILL
		(cells[i] as Control).size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(cells[i])
	var says := UiKit.vbox(0)
	says.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	says.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(says)
	var from := UiKit.hbox(UiKit.Space.PAD)
	says.add_child(from)
	from.add_child(_man_from(p))
	var like := _man_like(p)
	if like != null:
		from.add_child(like)
	for c in from.get_children():
		(c as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		(c as Control).size_flags_stretch_ratio = 1.4 if c.get_index() == 0 else 1.0
	if barred != "":
		says.add_child(_man_barred(p, barred))
	h.add_child(line_plate(str(int(Rating.ovr(p, 0))), "OVR", UiKit.lit_rating(Rating.ovr(p, 0))))
	h.add_child(button)
	return card


## His name, shortened by the club's own forms where it must be.
static func _man_name(p: Dictionary) -> Label:
	var n := UiKit.person_line(GameDB.player_display_name(p))
	n.name = "PlayerName"
	return n


## What he plays, in its ink ("Key defender").
static func _man_position(p: Dictionary) -> Label:
	var words := DraftNight.position_words(p)
	var l := UiKit.line(words.left(1).to_upper() + words.substr(1), UiKit.SECONDARY, role_ink(p), true)
	l.name = "Position"
	return l


## How old he is ("19 yo").
static func _man_age(p: Dictionary) -> String:
	return "%d yo" % int(p.get("age", 0))


## Where he comes from: passed over in a National Draft, or a free agent. Where that takes two
## lines the second is his club.
static func _man_from(p: Dictionary) -> Label:
	var words := MidseasonDraft.from_word(GameState, p)
	var l := UiKit.lbl(words.left(1).to_upper() + words.substr(1), UiKit.SECONDARY, UiKit.TEXT)
	l.name = "From"
	hold(l, [words.get_slice(", ", 1)])
	return l


## Who he plays like, null for nobody; that player's name in one piece.
static func _man_like(p: Dictionary) -> Label:
	var l := PlaysLikeLine.make(p)
	if l != null:
		hold(l, [l.text.get_slice(": ", 1)])
	return l


## Why your challenge bars him.
static func _man_barred(p: Dictionary, barred: String) -> Label:
	var why := UiKit.lbl(barred, UiKit.SECONDARY, UiKit.TEXT, true)
	why.name = "ChallengeWhy_%s" % str(p["id"])
	hold(why, [tail(barred)])
	return why
