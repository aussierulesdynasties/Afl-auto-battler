class_name StatsSide
extends RefCounted
## Whose side a name, a row or a heading is on, for the season stats pages
## (director, 2026-10-13, the design bible's second pillar: allegiance is
## obvious at a glance, sections are set apart). Only UiKit's own helpers are
## used here: the club colour says WHO, never what happened (GOOD and BAD are
## the game's, for state), and a colour that fails contrast is not used as ink
## (the dark clubs fall back to plain TEXT, and carry their side by the
## guernsey marker beside the name or by the row's thin rule).
## Every table row here wears the ladder's face (UiKit.ladder_table): its club's
## edge down the left, turn-about shade, and your own club's row washed in its ink.

## The room a row leaves on its left for the rule, so no text sits on it.
const RULE_INSET := 8
## How wide a club's edge is.
const EDGE := 4
## How strongly every other row is shaded.
const SHADE := 0.055
## How strongly your own club's row is washed in its ink.
const MINE := 0.26
## The column you ranked by is shaded this much, from its head to its foot.
const RANKED := 0.08


## A club's colour as ink where it reads at 4.5:1; plain TEXT when it does not
## or when there is no club.
static func ink(code: String) -> Color:
	if code == "" or not GameDB.clubs.has(code):
		return UiKit.TEXT
	return UiKit.club_name_colour(UiKit.score_colour(code))


## A club's line under a name on a Season stats list: its strongest real
## colour that reads (director, 2026-11-06), never white or the pitch tint;
## a black-and-white club (Collingwood) plain white (director, 2026-11-07).
## Read at 4.5:1 on every surface such a row sits on: the page and its lighter
## streaks (up to PANEL_ALT), a pressed row (TEXT at 5%), and for your own
## club its row's tint (its vivid colour at 22%).
static func code_ink(code: String) -> Color:
	if code == "" or not GameDB.clubs.has(code):
		return UiKit.MUTED
	return UiKit.club_code_colour(code, row_surfaces(code))


## The surfaces a club's Season stats row can sit on (see code_ink).
static func row_surfaces(code: String) -> Array:
	var out := []
	for base in [UiKit.BG, UiKit.PANEL, UiKit.PANEL_ALT]:
		var b: Color = base
		out.append(b)
		out.append(b.lerp(UiKit.TEXT, 0.06))
		if code == GameState.my_club:
			out.append(b.lerp(UiKit.club_vivid(code), 0.22))
	return out


## Your club's colour as ink (a section heading), else TEXT.
static func mine_ink() -> Color:
	return ink(GameState.my_club)


## A section heading in your club's colour where it reads: the page's sections
## are told apart by it as well as by their weight.
static func heading(text: String) -> Label:
	var l := UiKit.section(text)
	l.add_theme_color_override("font_color", mine_ink())
	return l


## A row's face: its club's edge (when `club` is given), so the side shows before a
## name is read, every other row shaded (`band`), and your own club's row in a wash
## of its ink.
static func row_style(club: String, band := false, mine := false) -> StyleBoxFlat:
	var flat := StyleBoxFlat.new()
	flat.bg_color = Color(UiKit.TEXT, SHADE) if band else Color.TRANSPARENT
	if club == "" or not GameDB.clubs.has(club):
		return flat
	flat.border_width_left = EDGE
	flat.border_color = UiKit.club_ink(club)
	if mine:
		flat.bg_color = Color(UiKit.club_ink(club), MINE)
	return flat


## Puts row_style on a row you can tap: the same face lifts under a pointer and
## lights under a finger, its edge kept.
static func dress(b: Button, club: String, band := false, mine := false) -> void:
	var flat := row_style(club, band, mine)
	b.add_theme_stylebox_override("normal", flat)
	for s in [["hover", 0.05], ["pressed", 0.12], ["hover_pressed", 0.12]]:
		var lit := flat.duplicate() as StyleBoxFlat
		lit.bg_color = flat.bg_color.blend(Color(UiKit.TEXT, float(s[1])))
		b.add_theme_stylebox_override(str(s[0]), lit)
	b.add_theme_stylebox_override("focus", UiKit.focus_ring())


## The board a table's heads stand on: a dark strip across the table, as on a
## painted scoreboard.
static func head_board(h: Control) -> void:
	h.draw.connect(func() -> void:
		h.draw_rect(Rect2(Vector2.ZERO, h.size), UiKit.INK))


## A button that opens a list of choices: the one in use now, and a small arrow
## pointing down at its end.
static func drop(text: String, fs := UiKit.BODY) -> Button:
	var b := UiKit.btn(text, fs)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		var sb := b.get_theme_stylebox(state) as StyleBoxFlat
		sb.content_margin_left = UiKit.Space.PAD
		sb.content_margin_right = DROP_ROOM
	b.draw.connect(func() -> void:
		var x := b.size.x - DROP_ROOM / 2.0 - 1.0
		var y := b.size.y / 2.0
		b.draw_colored_polygon(PackedVector2Array([Vector2(x - 5.5, y - 3.0), Vector2(x + 5.5, y - 3.0),
				Vector2(x, y + 4.0)]), UiKit.TEXT))
	return b


## The room a drop button's arrow stands in, at its right.
const DROP_ROOM := 28.0


## A man's club on his row: its guernsey, `side` across, with his own number on the
## chest (from 32 px, where a number can be read; 0 leaves the club's letters there).
static func guernsey(club: String, number: int, side: float) -> Control:
	var g := UiKit.club_marker(club, side)
	if g is GuernseyCrest and number > 0:
		(g as GuernseyCrest).code = str(number)
	g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return g


## Shades a cell of the column a table is ranked by.
static func rank_cell(l: Label) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(UiKit.TEXT, RANKED)
	l.add_theme_stylebox_override("normal", sb)


## A figure's or a head's width at a type size, in the bold cut (the wider of the two).
static func wide(text: String, fs: int) -> float:
	return UiKit.BOLD.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(fs)).x


## Colour the name beside a club_badge's guernsey (and set it bold for yours).
static func badge(b: Node, code: String, bold := false) -> void:
	for c in b.get_children():
		if c is Label:
			var l := c as Label
			l.add_theme_color_override("font_color", ink(code))
			if bold:
				l.add_theme_font_override("font", UiKit.BOLD)


## Weight for every label under a node.
static func embolden(n: Node) -> void:
	if n is Label:
		(n as Label).add_theme_font_override("font", UiKit.BOLD)
	for c in n.get_children():
		embolden(c)
