extends RefCounted
## The new career's own parts (Main.gd): a season hung in tin number plates, the way a suburban
## ground's scoreboard shows its figures; the option card that says on its face what picking it
## changes; and the facts under a question, a row to each.


## A number as a scoreboard hangs it: a painted plate for each figure, side by side on their
## hooks. `lit` plates are painted the other way round, for the season that is yours.
class Tins extends Control:
	## A plate's width for its height, the gap between two, and how tall the figure stands on it.
	const WIDE := 0.66
	const GAP := 2.0
	const STANDS := 0.62
	## What the plates say, and how tall they are.
	var words := ""
	var tall := 40.0
	## True for a light plate with a dark figure.
	var lit := false

	func _init(number := "", height := 40, bright := false) -> void:
		words = number
		tall = float(UiKit.px(height))
		lit = bright
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		custom_minimum_size = Vector2(span(number, height), tall)

	## How wide `number` hangs on plates `height` tall.
	static func span(number: String, height: int) -> float:
		return number.length() * (roundf(float(UiKit.px(height)) * WIDE) + GAP) - GAP

	## A plate's width in whole pixels.
	func _across() -> float:
		return roundf(tall * WIDE)

	func _draw() -> void:
		var w := _across()
		var face := UiKit.TEXT if lit else UiKit.INK
		var ink := UiKit.INK if lit else UiKit.TEXT
		var fs := int(roundf(tall * STANDS / GameLogo.CAP))
		for i in words.length():
			var x := i * (w + GAP)
			draw_rect(Rect2(x, 0.0, w, tall), face)
			# The light falls from above: a bright top edge, a dark foot.
			draw_rect(Rect2(x, 0.0, w, 1.0), Color(1, 1, 1, 0.55 if lit else 0.2))
			draw_rect(Rect2(x, tall - 2.0, w, 2.0), Color(0, 0, 0, 0.3))
			for hook in [0.22, 0.78]:
				draw_circle(Vector2(x + w * hook, tall * 0.09), 1.2, Color(ink, 0.45))
			var across := UiKit.DISPLAY.get_string_size(words[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string(UiKit.DISPLAY, Vector2(x + (w - across) / 2.0, roundf(tall * (1.0 + STANDS) / 2.0) + 1.0),
					words[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)


## What a pick means, a row to a fact: at the left its season in number plates, beside it what
## happens, and at the right end how many clubs that makes. A fact without a season takes a point,
## its figure in bold in front; one that is locked in takes a padlock; one alone is a plain sentence.
class Facts extends VBoxContainer:
	## How tall a season's plates hang, and how big the padlock is.
	const PLATE := 22
	const LOCK := 16
	## Said in place of a season by a fact that is locked in once the career starts.
	const LOCKED := "locked"
	## The rows in words, a line to each: "2030: Canberra join (20 clubs)".
	var text := ""
	## How wide the line that joins the seasons is.
	const JOIN := 4.0
	## The words' size.
	var _fs := UiKit.BODY
	## The seasons' plates, the first at the top.
	var _seasons: Array[Control] = []

	func _init(node_name: String, fs := UiKit.BODY) -> void:
		name = node_name
		_fs = fs
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		add_theme_constant_override("separation", UiKit.Space.CLOSE if fs >= UiKit.BODY else UiKit.Space.TIGHT)
		sort_children.connect(queue_redraw)

	## A line down from each season's plates to the next's: the years as one timeline.
	func _draw() -> void:
		var own := get_global_transform().affine_inverse()
		for i in range(1, _seasons.size()):
			var above := _seasons[i - 1]
			var from: Vector2 = own * above.get_global_transform() * Vector2(above.size.x / 2.0, above.size.y)
			var to: Vector2 = own * _seasons[i].get_global_transform().origin
			draw_rect(Rect2(roundf(from.x - JOIN / 2.0), from.y, JOIN, to.y - from.y), UiKit.OUTLINE)

	## Shows `rows`, each [figure, words, clubs, yours]: a season ("2030") or another figure
	## ("Pick 3"), "" for none; how many clubs that makes, and whether the season is yours to play
	## (its plates are lit), both of which can be left out.
	func say(rows: Array) -> void:
		UiKit.clear(self)
		_seasons = []
		var said := PackedStringArray()
		# The lane the seasons hang in, the last of them, and the lane of the points under it.
		var lane := 0.0
		var last := -1
		var points := 6.0
		for i in rows.size():
			var what := str(rows[i][0])
			said.append(_aloud(rows[i]))
			if _is_season(what):
				last = i
				lane = maxf(lane, Tins.span(what, PLATE))
			elif what == LOCKED:
				points = float(UiKit.px(LOCK))
		text = "\n".join(said)
		if rows.size() == 1 and str(rows[0][0]) == "":
			add_child(_words(str(rows[0][1]), 0.0))
			return
		for i in rows.size():
			add_child(_row(rows[i], lane if i <= last else points, i < last))
		queue_redraw()

	## One fact in its row: what stands before it in a lane `lane` wide (at the lane's far end, by
	## its words, for a point between two seasons), then its words.
	func _row(r: Array, lane: float, between: bool) -> HBoxContainer:
		var what := str(r[0])
		var head := _head(what, r.size() > 3 and bool(r[3]))
		var row := UiKit.hbox(UiKit.GAP)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var cell := UiKit.hbox(0)
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.custom_minimum_size.x = lane
		if not _is_season(what):
			cell.alignment = BoxContainer.ALIGNMENT_END if between else BoxContainer.ALIGNMENT_CENTER
		head.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		cell.add_child(head)
		row.add_child(cell)
		var down := maxf(0.0, roundf((head.get_combined_minimum_size().y - _line()) / 2.0))
		var words := _words(str(r[1]), down)
		if what in ["", LOCKED] or _is_season(what):
			row.add_child(words)
		else:
			# "Pick 3" in bold, then what it is.
			var both := UiKit.hbox(UiKit.Space.TIGHT)
			both.mouse_filter = Control.MOUSE_FILTER_IGNORE
			both.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var figure := UiKit.line(what, _fs, UiKit.TEXT, true)
			figure.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			both.add_child(figure)
			both.add_child(words)
			row.add_child(both)
		if r.size() > 2 and str(r[2]) != "":
			var clubs := UiKit.line(str(r[2]), UiKit.HEADING if _fs >= UiKit.BODY else _fs, UiKit.TEXT, true)
			clubs.name = "Clubs"
			clubs.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			# Its larger figures stand level with the plates.
			_lower(clubs, maxf(0.0, down - (clubs.get_combined_minimum_size().y - _line()) / 2.0))
			row.add_child(clubs)
		return row

	## A line of the words, from top to bottom.
	func _line() -> float:
		return UiKit.FONT.get_height(UiKit.px(_fs))

	## A fact's season, "2030", is hung in number plates.
	static func _is_season(what: String) -> bool:
		return what.length() == 4 and what.is_valid_int()

	## What stands before a fact: its season, a padlock or a point.
	func _head(what: String, yours: bool) -> Control:
		if _is_season(what):
			var plates := Tins.new(what, PLATE, yours)
			_seasons.append(plates)
			return plates
		if what == LOCKED:
			var lock := TextureRect.new()
			var side := UiKit.px(LOCK)
			lock.texture = StakeIcons.texture("locked", side, UiKit.TEXT)
			lock.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			lock.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
			lock.custom_minimum_size = Vector2(side, _line())
			return lock
		var dot := UiParts.Bullet.new()
		dot.ink = UiKit.label_ink()
		dot.custom_minimum_size.y = _line()
		return dot

	## A fact's words, their first line level with what stands before them.
	func _words(what: String, down: float) -> Label:
		var l := UiKit.lbl(what, _fs, UiKit.TEXT)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_lower(l, down)
		return l

	## Moves a label's words `down` in its own box.
	static func _lower(l: Label, down: float) -> void:
		if down <= 0.0:
			return
		var box := StyleBoxEmpty.new()
		box.content_margin_top = down
		l.add_theme_stylebox_override("normal", box)

	## A row in words.
	static func _aloud(r: Array) -> String:
		var what := str(r[0])
		var words := str(r[1])
		if not what in ["", LOCKED]:
			words = ("%s: %s" if _is_season(what) else "%s %s") % [what, words]
		return words + (" (%s)" % r[2] if r.size() > 2 and str(r[2]) != "" else "")


## One option of a question: its name, and under it what picking it changes, the whole card one
## tap. Outlined; the one picked is filled, with a ticked corner (UiKit.paint_choice).
class Option extends Button:
	## The clear space round its words: at the sides, above and below, and between the two.
	const SIDE := 12.0
	const EDGE := 8.0
	const BETWEEN := 1.0
	## What picking it changes.
	var line: Label
	## The card beside it in a row of two: both are as tall as the one with more to say.
	var beside: Option
	## The height its own words need.
	var _need := 0.0

	func _init(title := "", says := "", fs := UiKit.SECONDARY) -> void:
		text = title
		UiKit.style_button(self, UiKit.NAME)
		alignment = HORIZONTAL_ALIGNMENT_LEFT
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line = UiKit.lbl(says, fs, UiKit.TEXT)
		line.name = "Says"
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(line)
		resized.connect(fit)
		line.minimum_size_changed.connect(fit)

	## Paints it picked or not, and names its line `named` ("Says" when not picked).
	func paint(on: bool, named: String) -> void:
		UiKit.paint_choice(self, on, true)
		line.name = named if on else "Says"
		fit()

	## Sets the name over its line and the card as tall as the two.
	func fit() -> void:
		var room := size.x - 2.0 * SIDE
		if room < 40.0:
			return
		# The words wrap to the width they are given first; only then is their height known.
		if not is_equal_approx(line.size.x, room):
			line.size = Vector2(room, line.size.y)
		var said := line.get_minimum_size().y
		line.size = Vector2(room, said)
		var head := UiKit.BOLD.get_height(UiKit.px(UiKit.NAME))
		var need := EDGE + head + BETWEEN + said + EDGE
		var other := not is_equal_approx(need, _need)
		_need = need
		if beside != null:
			need = maxf(need, beside._need)
			if other:
				beside.fit()
		var face := get_theme_stylebox("normal") as StyleBoxFlat
		face.content_margin_left = SIDE
		face.content_margin_right = SIDE
		face.content_margin_top = EDGE
		face.content_margin_bottom = need - EDGE - head
		custom_minimum_size.y = need
		# Taller than it needs (stretched), the two stay together in its middle.
		line.position = Vector2(SIDE, roundf((maxf(size.y, need) - need) / 2.0 + EDGE + head + BETWEEN))
