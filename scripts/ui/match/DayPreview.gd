extends WeekPreview
## The week's preview as match day opens with it: the same page as Team selection's week column, its two
## guernseys standing taller and the overall ranks painted largest, as they are what this page is about.

## What match day's pages share.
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


## The board of the two clubs on one flat field of our colour, their names and guernseys standing on it.
func _club_sides(opp: String, nxt: Dictionary) -> PanelContainer:
	var band := super(opp, nxt)
	var face: Color = ScoreBug.board_colours(GameState.my_club, opp)[0]
	band.add_theme_stylebox_override("panel", UiKit.style(face, 0, 0, face))
	for part in band.find_children("*", "Control", true, false):
		if part is ClubDuel:
			(part as Control).visible = false
		elif part is Label:
			ScoreBug.paint_on(part, face)
		elif str(part.name).begins_with("ClubBar"):
			(part as Control).visible = false
	return band


## Our news, a line each.
func _notes_box() -> VBoxContainer:
	var notes := super()
	if notes != null:
		BreakParts.plain_points(notes)
	return notes


## The way to the assistant's report, a plain line of the page.
func _report_link(code: String) -> Button:
	var b := super(code) as UiParts.RowButton
	b.dress(Color.TRANSPARENT, Color.TRANSPARENT)
	b.inset(0, 0, UiKit.Space.TIGHT)
	return b


## The assistant's report on a plain sheet tinted in their colour, a line to each fact.
func show_report(code: String) -> void:
	super(code)
	BreakParts.plain_points(_overlay)
	for shell in _overlay.find_children("*", "PanelContainer", true, false):
		if not shell.draw.get_connections().is_empty():
			BreakParts.plain({"shell": shell})
			var lead := UiKit.opponent_wash(code)
			BreakParts.tint({"shell": shell}, UiKit.team_wash() if lead == UiKit.TEXT else lead)
			break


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
