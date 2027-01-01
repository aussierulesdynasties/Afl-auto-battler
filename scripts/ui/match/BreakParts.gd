extends RefCounted
## What a break is drawn with: the board it leads with (how we stand, and by how much), the numbers in a PC's
## column, and how its parts share the room.

## The board a break or full time opens on: how we stand, as large as the board carries, on one flat field, our
## guernsey standing at its far end.
class LeadBoard extends ScoreBug.ResultBand:
	## The sizes the words may take, largest first: they are the one thing said on this board.
	const BIG := [84, 72, 60, UiKit.HERO, UiKit.RATING, UiKit.TITLE, UiKit.HEADING]
	## How tall painted letters stand against their type size.
	const LINE := 1.18
	## A board lower than this, in px, is one strip with no guernsey: it would be cut to a collar.
	const KIT_LEAST := 60.0
	## A guernsey's height against the board's: its foot is cut off, never the club's letters on it.
	const KIT_TALL := 1.12
	## How round the board's top corners are, where it stands across the head of a sheet.
	var round_top := 0
	## The board's height now, before the text size.
	var tall := 0.0
	## The room the words keep at the left, so they start where the page under them does.
	var edge := float(UiKit.Space.LOOSE)

	## Stands the board `h` high.
	func stand(h: float) -> void:
		tall = h
		custom_minimum_size.y = UiKit.px(h)
		_fit()

	## The guernseys at the far end, cut by the board's foot, none on a strip; the words as large as the room
	## beside them and the height take.
	func _fit() -> void:
		var high := custom_minimum_size.y
		var strip := high < KIT_LEAST
		var n := maxi(1, _kits.size())
		var k := 0.0 if strip else roundf(minf(size.y * KIT_TALL, size.x * KITS_MOST / (KIT_W * n)))
		_end_w = 0.0 if strip else roundf(k * KIT_W * n + UiKit.Space.CLOSE)
		for i in _kits.size():
			var kit: Control = _kits[i]
			kit.visible = not strip
			kit.custom_minimum_size = Vector2(k, k)
			kit.size = Vector2(k, k)
			var mid := size.x - _end_w + k * KIT_W * (i + 0.5)
			# One that stands whole inside the board stands in its middle.
			kit.position = Vector2(roundf(mid - k / 2.0), maxf(UiKit.Space.CLOSE, roundf((size.y - k) / 2.0)))
		_pad.add_theme_constant_override("margin_left", int(edge))
		_pad.add_theme_constant_override("margin_right", int(maxf(edge, _end_w + UiKit.GAP)))
		var room := size.x - edge - maxf(edge, _end_w + UiKit.GAP)
		high -= 2.0 * _pad.get_theme_constant("margin_top")
		# The line under the words, where there is one.
		var under := _verdict.get_parent().get_child(1) as Control
		if under.visible:
			high -= under.get_combined_minimum_size().y
		var fs: int = BIG[-1]
		for s: int in BIG:
			if UiKit.px(s) * LINE <= high and UiKit.DISPLAY.get_string_size(_verdict.text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(s)).x <= room:
				fs = s
				break
		UiKit.set_font_size(_verdict, fs)
		_art.queue_redraw()

	## The one flat field.
	func _paint() -> void:
		var face := UiKit.style(_ground, 0, 0)
		face.set_border_width_all(0)
		face.corner_radius_top_left = round_top
		face.corner_radius_top_right = round_top
		_art.draw_style_box(face, Rect2(Vector2.ZERO, _art.size))


## A flat field of `face` round `content`, `pad` clear on every side.
static func field(face: Color, content: Control, pad: int) -> PanelContainer:
	var out := PanelContainer.new()
	out.add_theme_stylebox_override("panel", UiKit.style(face, pad, 0, face))
	out.mouse_filter = Control.MOUSE_FILTER_PASS
	out.add_child(content)
	return out


## A line of a short list: its words alone, the room between lines keeps them apart.
static func fact(words: Control) -> HBoxContainer:
	var h := UiKit.hbox(0)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(words)
	return h


## Takes the coloured squares off every point under `root` (a page another screen builds).
static func plain_points(root: Node) -> void:
	for dot in root.find_children("*", "Control", true, false):
		if dot is UiParts.Bullet:
			(dot as Control).visible = false


## A figure's plate without its box: the figure and its word.
static func plain_plate(plate: PanelContainer) -> PanelContainer:
	plate.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	return plate


## How bright our guernsey stands on the board when we are behind.
const BEHIND_KIT := 0.45


## How the coach of `me` (0 home, 1 away) stands: "Up by 56", "Down by 40", "Scores level".
static func standing(points: Array, me: int) -> String:
	var gap := int(points[me]) - int(points[1 - me])
	if gap == 0:
		return "Scores level"
	return "%s by %d" % ["Up" if gap > 0 else "Down", absi(gap)]


## Dims our guernsey on a board that says we are behind, or lost.
static func dim_kit(board: Control) -> void:
	(board.find_child("VerdictKit", true, false) as CanvasItem).modulate = Color(BEHIND_KIT, BEHIND_KIT, BEHIND_KIT)


## The board that says it, `h` high, always under our own guernsey: our colour in front, dark with the
## guernsey dimmed behind, dark when it is level.
static func lead(home: String, away: String, points: Array, me: int, h: float) -> LeadBoard:
	var ours: String = [home, away][me]
	var face: Color = ScoreBug.board_colours(home, away)[me]
	var gap := int(points[me]) - int(points[1 - me])
	var words := UiKit.figure(standing(points, me), UiKit.HEADING, UiKit.TEXT)
	words.name = "MomentWords"
	if gap > 0:
		ScoreBug.paint_on(words, face)
	# The band has a second line; this board says one thing.
	var under := UiKit.lbl("", UiKit.SECONDARY, UiKit.TEXT)
	under.visible = false
	var out := LeadBoard.new()
	out.setup([ours], [], face if gap > 0 else UiKit.INK, UiKit.INK, words, under)
	out.name = "BreakMoment"
	if gap < 0:
		dim_kit(out)
	for side in ["margin_top", "margin_bottom"]:
		(under.get_parent().get_parent() as MarginContainer).add_theme_constant_override(side, UiKit.Space.THIN)
	out.stand(h)
	return out


## Stands `board` across the head of a sheet, edge to edge, over what scrolls.
static func head(box: Dictionary, board: Control) -> void:
	var shell := box["shell"] as PanelContainer
	var edge := shell.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	edge.content_margin_top = 0.0
	if board is LeadBoard:
		(board as LeadBoard).round_top = edge.corner_radius_top_left
	shell.add_theme_stylebox_override("panel", edge)
	var across := MarginContainer.new()
	across.name = "SheetHead"
	across.mouse_filter = Control.MOUSE_FILTER_IGNORE
	across.add_theme_constant_override("margin_left", -int(edge.content_margin_left))
	across.add_theme_constant_override("margin_right", -int(edge.content_margin_right))
	across.add_child(board)
	var outer := box["outer"] as Control
	outer.add_child(across)
	outer.move_child(across, 0)
	# A sheet measures itself again when its foot changes; a head that stands lower must have it do the same.
	var foot := box["footer"] as Control
	across.minimum_size_changed.connect(func() -> void: foot.minimum_size_changed.emit())
	# The tint starts under the head, so it moves with it.
	across.item_rect_changed.connect(shell.queue_redraw)


## Tints the top of a plain sheet in `lead`, the other club's colour on match day (director, 8 Oct and
## 29 Dec 2026): under its board when it has one, inside its round corners when it has none.
static func tint(box: Dictionary, lead: Color) -> void:
	var shell := box["shell"] as PanelContainer
	shell.draw.connect(func() -> void:
		var board := shell.find_child("SheetHead", true, false) as Control
		var from := 0.0
		if board != null and board.is_visible_in_tree():
			from = board.global_position.y - shell.global_position.y + board.size.y
		var deep := minf(shell.size.y * 0.5, 220.0)
		var title := minf(UiKit.SHEET_WASH_TITLE, deep)
		var cols := UiKit.sheet_wash(lead, deep)
		var edge := shell.get_theme_stylebox("panel") as StyleBoxFlat
		var bend := float(edge.corner_radius_top_left) if from < 1.0 else 0.0
		_tint_band(shell, from, from + title, bend, cols[0], cols[1])
		if deep > title:
			_tint_band(shell, from + title, from + deep, 0.0, cols[1], Color(cols[1], 0.0)))
	shell.queue_redraw()


## One band of the tint across `on`, `into` at its foot, its top corners rounded by `bend`.
static func _tint_band(on: Control, y: float, to: float, bend: float, from: Color, into: Color) -> void:
	var w := on.size.x
	var points := PackedVector2Array()
	if bend > 0.0:
		for i in range(9):
			var a := PI + PI * 0.5 * i / 8.0
			points.append(Vector2(bend, y + bend) + Vector2.from_angle(a) * bend)
		for i in range(9):
			var a := -PI * 0.5 + PI * 0.5 * i / 8.0
			points.append(Vector2(w - bend, y + bend) + Vector2.from_angle(a) * bend)
	else:
		points.append(Vector2(0.0, y))
		points.append(Vector2(w, y))
	points.append(Vector2(w, to))
	points.append(Vector2(0.0, to))
	var colours := PackedColorArray()
	for at in points:
		colours.append(from.lerp(into, clampf((at.y - y) / (to - y), 0.0, 1.0)))
	on.draw_polygon(points, colours)


## Makes a sheet another screen builds plain, as match day's own are (UiKit.modal_box's PANEL wash): no wash and
## no line round it.
static func plain(box: Dictionary) -> void:
	var shell := box["shell"] as PanelContainer
	for painted in shell.draw.get_connections():
		shell.draw.disconnect(painted["callable"])
	var edge := shell.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	edge.set_border_width_all(0)
	shell.add_theme_stylebox_override("panel", edge)


## The quarter's numbers in a phone's width: a name over each column, a line to each club in its ink. `rows` is
## [[what, home, away], ...]; where larger text has no room for them all across, the rest stand in a second lot under the first.
static func figures(clubs: Array, inks: Array, rows: Array, wide: float) -> GridContainer:
	var grid := GridContainer.new()
	grid.name = "QuarterDuels"
	grid.add_theme_constant_override("h_separation", UiKit.Space.PAD)
	grid.add_theme_constant_override("v_separation", 0)
	var font := UiKit.FONT
	var room := wide - maxf(_wide_of(UiKit.BOLD, str(clubs[0]), UiKit.BODY), _wide_of(UiKit.BOLD, str(clubs[1]), UiKit.BODY))
	var across := 0
	for r: Array in rows:
		room -= UiKit.Space.PAD + _wide_of(font, str(r[0]), UiKit.SECONDARY)
		if room < 0.0:
			break
		across += 1
	# Two and two, never three and one.
	if across < rows.size():
		across = clampi(across, 1, ceili(rows.size() / 2.0))
	grid.columns = across + 1
	for from in range(0, rows.size(), across):
		_figure_lot(grid, clubs, inks, rows.slice(from, from + across))
	return grid


## One lot of figures(): the names over `shown`, then a line to each club, filled out to the grid's columns.
static func _figure_lot(grid: GridContainer, clubs: Array, inks: Array, shown: Array) -> void:
	grid.add_child(UiKit.line("", UiKit.SECONDARY))
	for r: Array in shown:
		var head := _at_right(UiKit.line(str(r[0]), UiKit.SECONDARY, UiKit.TEXT), "Head" + str(r[0]).replace(" ", ""))
		# A little room over the names, so the figures stand apart from the words above them.
		head.custom_minimum_size.y = ceilf(UiKit.FONT.get_height(UiKit.px(UiKit.SECONDARY))) + UiKit.Space.CLOSE
		head.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		grid.add_child(head)
	_fill_line(grid)
	for side in [0, 1]:
		var club := UiKit.line(str(clubs[side]), UiKit.BODY, UiKit.club_name_colour(inks[side]), true)
		club.name = "QuarterClub_%d" % side
		club.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		club.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		grid.add_child(club)
		for r: Array in shown:
			grid.add_child(_at_right(UiKit.figure(str(r[side + 1]), UiKit.HEADING),
					"Quarter%s_%d" % [str(r[0]).replace(" ", ""), side]))
		_fill_line(grid)


## Empty cells to the end of the line `grid` is on.
static func _fill_line(grid: GridContainer) -> void:
	while grid.get_child_count() % grid.columns != 0:
		grid.add_child(Control.new())


## How wide `words` stand in `font` at the role `size`.
static func _wide_of(font: Font, words: String, size: int) -> float:
	return font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(size)).x


## A cell of figures() that ends at its column's right edge.
static func _at_right(l: Label, node_name: String) -> Label:
	l.name = node_name
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.size_flags_horizontal = Control.SIZE_FILL
	return l


## How tall a row of a PC's numbers stands, before the text size.
const ROW_H := 30.0
## The room the number's name has at the left of its row.
const NAME_W := 84.0


## The line that keeps the quarter's pair of numbers and the match's apart; in the heads it only holds its place.
static func _divider(drawn: bool) -> Control:
	var line := ColorRect.new()
	line.name = "PairLine"
	line.color = UiKit.LINE if drawn else Color.TRANSPARENT
	line.custom_minimum_size.x = 1.0
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


## One number of a PC's column: its name, then the quarter's and the match's, each side against the other.
## `quarter` and `match_now` are each [home words, away words, home, away]; an empty `quarter` leaves the match's
## alone on the row.
static func number_row(key: String, what: String, quarter: Array, match_now: Array, inks: Array) -> HBoxContainer:
	var row := UiKit.hbox(UiKit.Space.PAD)
	row.name = "LiveRow_" + key
	row.custom_minimum_size.y = UiKit.px(ROW_H)
	row.add_child(_name_cell(what))
	for cell: Array in [["Quarter", quarter], ["", match_now]] if not quarter.is_empty() else [["", match_now]]:
		var of: Array = cell[1]
		var pair := UiKit.hbox(UiKit.Space.CLOSE)
		pair.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var home := UiKit.figure(str(of[0]), UiKit.HEADING)
		var away := UiKit.figure(str(of[1]), UiKit.HEADING)
		home.name = str(cell[0]) + "Home"
		away.name = str(cell[0]) + "Away"
		away.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var bar := MatchStatsView.DuelBar.new()
		bar.name = str(cell[0]) + "Bar"
		bar.set_duel(float(of[2]), float(of[3]), inks)
		bar.custom_minimum_size.y = 6.0
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		# At a larger text size two pairs leave a bar no length worth reading: the figures stand alone.
		bar.modulate.a = 1.0 if UiKit.text_scale <= 1.15 or quarter.is_empty() else 0.0
		for l: Label in [home, away]:
			l.custom_minimum_size.x = UiKit.px(MatchStatsView.DUEL_FIGURE_W - 10)
			l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		for part: Control in [home, bar, away]:
			pair.add_child(part)
		if str(cell[0]) == "" and not quarter.is_empty():
			row.add_child(_divider(true))
		row.add_child(pair)
	return row


## The heads of number_row's two pairs of columns, `first` and `second`, each over both clubs' names; with
## no `first` there is the one pair.
static func number_heads(first: String, second: Label, clubs: Array, inks: Array) -> VBoxContainer:
	var out := UiKit.vbox(0)
	out.name = "LiveStatsHead"
	var over := UiKit.hbox(UiKit.Space.PAD)
	var under := UiKit.hbox(UiKit.Space.PAD)
	over.add_child(_name_cell(""))
	under.add_child(_name_cell(""))
	var heads: Array[Label] = [second]
	if first != "":
		heads.push_front(UiKit.line(first, UiKit.BODY, UiKit.HEAD, true))
		heads[0].name = "LiveQuarterWhen"
	for l: Label in heads:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if l == second and first != "":
			over.add_child(_divider(false))
			under.add_child(_divider(false))
		over.add_child(l)
		var pair := UiKit.hbox(UiKit.Space.TIGHT)
		pair.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for side in [0, 1]:
			var club := UiKit.ellipsis(str(clubs[side]), UiKit.SECONDARY, UiKit.club_name_colour(inks[side]), true)
			club.name = ("LiveClub_%d" if l == second else "QuarterClub_%d") % side
			club.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			club.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if side == 0 else HORIZONTAL_ALIGNMENT_RIGHT
			pair.add_child(club)
		under.add_child(pair)
	out.add_child(over)
	out.add_child(under)
	return out


## The number's name at the left of its row.
static func _name_cell(what: String) -> Label:
	var l := UiKit.line(what, UiKit.SECONDARY, UiKit.TEXT)
	l.name = "What"
	l.custom_minimum_size.x = UiKit.px(NAME_W)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l


## Holds one block and lets it grow into the height its sheet has to spare, by `most` px at the most.
class Stretch extends Container:
	## The most it grows.
	var most := 0.0

	func _get_minimum_size() -> Vector2:
		return (get_child(0) as Control).get_combined_minimum_size() if get_child_count() > 0 else Vector2.ZERO

	func _init() -> void:
		sort_children.connect(_place)

	## Stands the block at the top, as tall as it may grow.
	func _place() -> void:
		if get_child_count() > 0:
			var held := get_child(0) as Control
			fit_child_in_rect(held, Rect2(Vector2.ZERO, Vector2(size.x, minf(size.y, held.get_combined_minimum_size().y + most))))


## Lets `block` take the height that `body`, the call it is part of, has to spare.
static func stretch(block: Control, body: Control, most: float) -> void:
	var held := Stretch.new()
	held.name = "%sRoom" % block.name
	held.most = most
	held.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var from := block.get_parent()
	var at := block.get_index()
	from.remove_child(block)
	held.add_child(block)
	from.add_child(held)
	from.move_child(held, at)
	var up: Node = held
	while up != null and up != body:
		(up as Control).size_flags_vertical = Control.SIZE_EXPAND_FILL
		up = up.get_parent()


## A fact that has a call to answer it, as one tap: its words, and the chevron every way on has.
static func fact_link(words: Control) -> UiParts.RowButton:
	var b := UiParts.RowButton.new()
	b.name = "LeadFactOpen"
	b.least = 48.0
	b.dress(Color.TRANSPARENT, Color.TRANSPARENT)
	b.inset(0, 0, 0)
	b.row.add_theme_constant_override("separation", UiKit.Space.CLOSE)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.row.add_child(words)
	b.row.add_child(UiKit.chevron())
	return b


## A line with thumb-high words on it, taking `by` px less of the page above and below: the words keep their
## whole target, over the air round the line.
static func tuck(line: Control, by: int) -> MarginContainer:
	var out := MarginContainer.new()
	out.name = "%sLine" % line.name
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	out.add_theme_constant_override("margin_top", -by)
	out.add_theme_constant_override("margin_bottom", -by)
	out.add_child(line)
	return out
