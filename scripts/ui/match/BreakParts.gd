extends RefCounted
## What a break leads with: who is in front and by how much, painted as the ground would hang it, and the
## quarter's bars growing out from the middle once.

## How long the quarter's bars take to grow, in seconds.
const GROW := 0.24


## The result band with a ceiling on its words, so a break's own page still fits under it.
class LeadBoard extends ScoreBug.ResultBand:
	## The largest size the words may take.
	var most := UiKit.HERO

	## Sets the most the words may take and how low the board may stand.
	func hold(size_role: int) -> LeadBoard:
		most = size_role
		for side in ["margin_top", "margin_bottom"]:
			_pad.add_theme_constant_override(side, UiKit.Space.TIGHT)
		# The figures alone: a painted line stands lower than its type's own line.
		custom_minimum_size.y = roundf(UiKit.px(most) * 1.2) + UiKit.Space.CLOSE
		_fit()
		return self

	## As the band fits its words, and no larger than the ceiling.
	func _fit() -> void:
		super()
		if _verdict.get_theme_font_size("font_size") > UiKit.px(most):
			UiKit.set_font_size(_verdict, most)


## Who leads by how much ("Tigers by 7"), for the coach of `me` (0 home, 1 away): on our own colour when we are
## in front, dark under the leaders' guernsey when we are not, dark with both guernseys when it is level.
static func lead(home: String, away: String, points: Array, me: int, size_role: int) -> LeadBoard:
	var codes := [home, away]
	var boards := ScoreBug.board_colours(home, away)
	var gap := int(points[0]) - int(points[1])
	var front := -1 if gap == 0 else (0 if gap > 0 else 1)
	var ahead := front == me
	var words := UiKit.figure(MatchNotes.lead_text(home, away, points, func(c): return GameDB.club_short(str(c))), size_role,
			UiKit.TEXT if front < 0 else UiKit.margin_colour(false))
	words.name = "MomentWords"
	var under := ScoreBug.FactLines.new().setup(PackedStringArray(), UiKit.BODY, UiKit.TEXT)
	var out := LeadBoard.new()
	if front < 0:
		out.setup(codes, boards, UiKit.INK, UiKit.TEXT, words, under)
	else:
		var face: Color = boards[front]
		if ahead:
			ScoreBug.paint_on(words, face)
		out.setup([codes[front]], [face.darkened(0.45) if ahead and not UiKit.is_yellow(face) else face],
				face if ahead else UiKit.INK, ScoreBug.other_colour(codes[front], face), words, under)
	out.name = "BreakMoment"
	return out.hold(size_role)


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
	for row in box.get_children():
		if row is HBoxContainer and (row as Node).find_child("Bar", true, false) != null:
			(row as Control).size_flags_vertical = Control.SIZE_EXPAND_FILL
