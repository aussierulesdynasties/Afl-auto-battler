extends RefCounted
## What a break leads with: who is in front and by how much, painted as the ground would hang it, and the
## quarter's bars growing out from the middle once.

## How long the quarter's bars take to grow, in seconds.
const GROW := 0.24


## The board a break opens on, as wide as its sheet: who leads over by how much where it stands tall enough
## for two lines, one line where it does not.
class LeadBoard extends ScoreBug.ResultBand:
	## The sizes the margin may take, largest first: it is the one thing said on this board.
	const BIG := [84, 72, 60, UiKit.HERO, UiKit.RATING, UiKit.TITLE, UiKit.HEADING]
	## The least height that carries two lines.
	const TWO_LINES := 104.0
	## How tall painted letters stand against their type size.
	const LINE := 1.18
	## The board's height now, before the text size.
	var tall := 0.0
	## Whether it may say it in two lines.
	var stacks := false
	## The club in front ("Tigers"), over the margin.
	var _who: Label
	## The whole of it ("Tigers by 7"), said on one line.
	var _all := ""

	## Takes the words in: `who` is the club's own line, `said` the whole.
	func words(who: Label, said: String, two_lines: bool) -> LeadBoard:
		_who = who
		_all = said
		stacks = two_lines and said.contains(" by ")
		_who.get_parent().move_child(_who, 0)
		for side in ["margin_top", "margin_bottom"]:
			_pad.add_theme_constant_override(side, UiKit.Space.TIGHT)
		return self

	## Stands the board `h` high.
	func stand(h: float) -> void:
		tall = h
		var two := stacks and h >= TWO_LINES
		_who.visible = two
		_verdict.text = _all.substr(_all.rfind(" by ") + 1) if two else _all
		custom_minimum_size.y = UiKit.px(h)
		_fit()

	## The guernseys as the band places them; the margin as large as the room beside them and the height take.
	func _fit() -> void:
		super()
		var room := size.x - UiKit.Space.LOOSE - _end_w - SLANT / 2.0 - STRIPE - UiKit.Space.TIGHT
		var high := custom_minimum_size.y - 2.0 * UiKit.Space.TIGHT
		if _who.visible:
			high -= _who.get_combined_minimum_size().y
		var fs: int = BIG[-1]
		for s: int in BIG:
			if UiKit.px(s) * LINE <= high and UiKit.DISPLAY.get_string_size(_verdict.text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(s)).x <= room:
				fs = s
				break
		UiKit.set_font_size(_verdict, fs)


## Who leads by how much ("Tigers by 7"), for the coach of `me` (0 home, 1 away), `h` high: on our own colour
## when we are in front, dark under the leaders' guernsey when we are not, dark with both when it is level.
static func lead(home: String, away: String, points: Array, me: int, h: float, two_lines: bool) -> LeadBoard:
	var codes := [home, away]
	var boards := ScoreBug.board_colours(home, away)
	var gap := int(points[0]) - int(points[1])
	var front := -1 if gap == 0 else (0 if gap > 0 else 1)
	var ahead := front == me
	var said := MatchNotes.lead_text(home, away, points, func(c): return GameDB.club_short(str(c)))
	var words := UiKit.figure(said, UiKit.HEADING, UiKit.TEXT if front < 0 else UiKit.margin_colour(false))
	words.name = "MomentWords"
	var who := UiKit.figure(GameDB.club_short(codes[maxi(front, 0)]), UiKit.TITLE, UiKit.TEXT)
	who.name = "MomentClub"
	var out := LeadBoard.new()
	if front < 0:
		out.setup(codes, boards, UiKit.INK, UiKit.TEXT, words, who)
	else:
		var face: Color = boards[front]
		if ahead:
			ScoreBug.paint_on(words, face)
			ScoreBug.paint_on(who, face)
		out.setup([codes[front]], [face.darkened(0.45) if ahead and not UiKit.is_yellow(face) else face],
				face if ahead else UiKit.INK, ScoreBug.other_colour(codes[front], face), words, who)
	out.name = "BreakMoment"
	out.words(who, said, two_lines).stand(h)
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


## Shares a column's height out evenly between the rows of `box`, so its foot stands level with the sheet's.
static func spread(box: Control) -> void:
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var rows := 0
	for row in box.get_children():
		if row is HBoxContainer and not row.is_queued_for_deletion() and (row as Node).find_child("Bar", true, false) != null:
			(row as Control).size_flags_vertical = Control.SIZE_EXPAND_FILL
			rows += 1
	# Its share of a column it stands in with another goes by its rows, so they are as far apart in both.
	box.size_flags_stretch_ratio = maxf(1.0, rows)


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
