extends RefCounted
## What a break is drawn with: the board it leads with (how we stand, and by how much), the numbers in a PC's
## column, and how its parts share the room.

## How long the quarter's bars take to grow, in seconds.
const GROW := 0.24


## The board a break opens on, as wide as its sheet: how we stand, in one line as large as the board carries.
class LeadBoard extends ScoreBug.ResultBand:
	## The sizes the words may take, largest first: they are the one thing said on this board.
	const BIG := [84, 72, 60, UiKit.HERO, UiKit.RATING, UiKit.TITLE, UiKit.HEADING]
	## How tall painted letters stand against their type size.
	const LINE := 1.18
	## A board lower than this, in px, is one strip with no guernsey: it would be cut to a collar.
	const KIT_LEAST := 60.0
	## The board's height now, before the text size.
	var tall := 0.0

	## Stands the board `h` high.
	func stand(h: float) -> void:
		tall = h
		custom_minimum_size.y = UiKit.px(h)
		_fit()

	## The guernsey as the band places it, or none on a strip; the words as large as the room beside it and the
	## height take.
	func _fit() -> void:
		super()
		var strip := custom_minimum_size.y < KIT_LEAST
		for kit: CanvasItem in _kits:
			kit.visible = not strip
		if strip:
			# The cut and its stripe stand past the board's end, out of the picture.
			_end_w = -2.0 * SLANT
			_pad.add_theme_constant_override("margin_right", UiKit.Space.LOOSE)
		var room := size.x - 2.0 * UiKit.Space.LOOSE if strip \
				else size.x - UiKit.Space.LOOSE - _end_w - SLANT / 2.0 - STRIPE - UiKit.Space.TIGHT
		var high := custom_minimum_size.y - 2.0 * (UiKit.Space.HAIR if strip else UiKit.Space.THIN)
		var fs: int = BIG[-1]
		for s: int in BIG:
			if UiKit.px(s) * LINE <= high and UiKit.DISPLAY.get_string_size(_verdict.text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(s)).x <= room:
				fs = s
				break
		UiKit.set_font_size(_verdict, fs)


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


## The board that says it, `h` high, always under our own guernsey: painted in our colour in front, dark with
## the guernsey dimmed behind, dark when it is level.
static func lead(home: String, away: String, points: Array, me: int, h: float) -> LeadBoard:
	var ours: String = [home, away][me]
	var face: Color = ScoreBug.board_colours(home, away)[me]
	var gap := int(points[me]) - int(points[1 - me])
	var words := UiKit.figure(standing(points, me), UiKit.HEADING, UiKit.TEXT if gap == 0 else UiKit.margin_colour(false))
	words.name = "MomentWords"
	if gap > 0:
		ScoreBug.paint_on(words, face)
	# The band has a second line; this board says one thing.
	var under := UiKit.lbl("", UiKit.SECONDARY, UiKit.TEXT)
	under.visible = false
	var out := LeadBoard.new()
	out.setup([ours], [face if UiKit.is_yellow(face) and gap >= 0 else face.darkened(0.45)],
			face if gap > 0 else UiKit.INK, ScoreBug.other_colour(ours, face), words, under)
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
	edge.content_margin_top = UiKit.SHEET_EDGE
	shell.add_theme_stylebox_override("panel", edge)
	var across := MarginContainer.new()
	across.name = "SheetHead"
	across.mouse_filter = Control.MOUSE_FILTER_IGNORE
	across.add_theme_constant_override("margin_left", UiKit.SHEET_EDGE - int(edge.content_margin_left))
	across.add_theme_constant_override("margin_right", UiKit.SHEET_EDGE - int(edge.content_margin_right))
	across.add_child(board)
	var outer := box["outer"] as Control
	outer.add_child(across)
	outer.move_child(across, 0)
	# A sheet measures itself again when its foot changes; a head that stands lower must have it do the same.
	var foot := box["footer"] as Control
	across.minimum_size_changed.connect(func() -> void: foot.minimum_size_changed.emit())


## A sheet of match day's own page is plain, a hairline round it: the only colour on it is the clubs' boards.
## (To bring the wash of colour at its top back, take out the first two lines.)
static func plain(box: Dictionary) -> void:
	var shell := box["shell"] as PanelContainer
	for painted in shell.draw.get_connections():
		shell.draw.disconnect(painted["callable"])
	var edge := shell.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	edge.border_color = UiKit.LINE
	shell.add_theme_stylebox_override("panel", edge)


## Grows every two-sided bar under `root` out from the middle, once. Still for a player who asked for less motion.
static func grow(root: Control) -> void:
	if not UiKit.motion_on():
		return
	for bar in root.find_children("*", "Control", true, false):
		if not (bar is MatchStatsView.DuelBar):
			continue
		(bar as MatchStatsView.DuelBar).grown = 0.0
		root.create_tween().tween_property(bar, "grown", 1.0, GROW).set_delay(UiKit.Motion.DUR_FAST) \
				.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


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
	b.dress()
	b.inset(UiKit.Space.ROOM, UiKit.Space.CLOSE, UiKit.Space.TIGHT)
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
