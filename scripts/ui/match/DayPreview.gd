extends WeekPreview
## The week's preview as match day opens with it: the same page as Team selection's week column, its two
## guernseys standing taller and the overall ranks painted largest, as they are what this page is about.

## The bars that grow as the page opens.
const BreakParts := preload("res://scripts/ui/match/BreakParts.gd")

## A guernsey's size on a phone, and on a PC with the height for it.
const TALL := 96.0
const TALL_PC := 104.0
## The least a PC's window is tall for the larger one.
const ROOMY_H := 700.0


## A guernsey's size on the board.
func _crest_size() -> float:
	if _low():
		return CREST_LOW
	if not _roomy():
		return TALL
	return TALL_PC if UiKit.view_height(host) >= ROOMY_H else CREST_PC


## The round in white: the heading gold is lost on a gold club's half.
func _heading(nxt: Dictionary) -> VBoxContainer:
	var v := super(nxt)
	(v.get_node("WeekRound") as Label).add_theme_color_override("font_color", Color.WHITE)
	return v


## The lines, their bars growing once from the middle as the page opens.
func _head_to_head(rows: Array, opp: String) -> VBoxContainer:
	var v := super(rows, opp)
	v.ready.connect(func() -> void: BreakParts.grow(v), CONNECT_ONE_SHOT)
	return v


## One line; the overall one's bar stands thickest.
func _h2h_row(row: Dictionary, inks: Array) -> HBoxContainer:
	var h := super(row, inks)
	if str(row["key"]) == "overall" and _leads():
		(h.find_child("Bar", true, false) as Control).custom_minimum_size.y = UiKit.Space.GUTTER
	return h


## One side's place; the overall one is painted larger than the lines under it.
func _h2h_end(row: Dictionary, side: String, ink: Color) -> VBoxContainer:
	var v := super(row, side, ink)
	if str(row["key"]) == "overall" and _leads():
		(v.get_node("H2H_" + side) as Label).add_theme_font_size_override("font_size",
				UiKit.px(UiKit.HERO if _roomy() else UiKit.RATING))
	return v


## Whether the window has the height for the overall ranks to lead.
func _leads() -> bool:
	return not _low() and (not _roomy() or UiKit.view_height(host) >= ROOMY_H)
