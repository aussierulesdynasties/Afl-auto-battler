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

## How wide a club's edge is.
const EDGE := 4
## How strongly every other row is shaded.
const SHADE := 0.055
## How strongly your own club's row is washed in its ink.
const MINE := 0.26
## The column you ranked by is shaded this much, from its head to its foot.
const RANKED := 0.08


## A name or a heading in its club's colour: the club's one ink, the one its bars wear
## (UiKit.club_ink). A red club's is plain TEXT, its red kept for the bar and the
## guernsey (UiKit.club_name_colour); so is a line with no club.
static func ink(code: String) -> Color:
	if code == "" or not GameDB.clubs.has(code):
		return UiKit.TEXT
	return UiKit.club_name_colour(UiKit.club_ink(code))


## A club's line under a name on a Season stats list: the club's one ink
## (UiKit.club_code_colour), never white or the pitch tint (director, 2026-11-06);
## a black-and-white club (Collingwood) plain white (director, 2026-11-07).
## Read at 4.5:1 on every surface such a row sits on: the page and its lighter
## streaks (up to PANEL_ALT), a pressed row (TEXT at 5%), and for your own
## club its row's wash (its ink at MINE).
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
			out.append(b.blend(UiKit.row_wash(UiKit.club_ink(code), MINE)))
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
		flat.bg_color = UiKit.row_wash(UiKit.club_ink(club), MINE)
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


## Washes a dressed row in `club`'s ink over whatever edge it has: your own match, on a
## row that starts with the other club.
static func wash(b: Button, club: String) -> void:
	for s in [["normal", 0.0], ["hover", 0.05], ["pressed", 0.12], ["hover_pressed", 0.12]]:
		var sb := (b.get_theme_stylebox(str(s[0])) as StyleBoxFlat).duplicate() as StyleBoxFlat
		sb.bg_color = UiKit.row_wash(UiKit.club_ink(club), MINE).blend(Color(UiKit.TEXT, float(s[1])))
		b.add_theme_stylebox_override(str(s[0]), sb)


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


## A leader's guernsey on a ranked list, with room for his own number (large text takes
## some of it for the words beside it), and everyone else's.
const LEAD_CREST := 54.0
const ROW_CREST := 26.0
## The bar along the foot of a man's row: the leader's, and everyone else's.
const BAR_H := [8.0, 5.0]
## The furthest a man's figure stands from his name on a list (director, 2026-10-14: "having all
## this space between divorces the number from the source"; the row gap suite's line is at 160).
const NEAR := 150.0
## The least room a bar needs to stand at the end of its row (line_up).
const BAR_LEAST := 130.0


## One man on a ranked list, the one way every such list shows him: his place, his
## club's guernsey, his name over a line about him, his figure big at the right, and a
## bar along the foot on the leader's scale. The leader stands taller, his own number on
## the guernsey. `m` holds club, num, name, place (0: unranked, nothing written) or lead
## (words in its place: a round), place_w, first, band, line (a Control under his name),
## beside (a Control next to it instead: a short row), large (that row's name a size up),
## crest (his guernsey's size, his number on it), figure (none: no figure) and figure_name, faint (a figure that isn't
## ranked), under (the small words beneath it), share (0 to 1; none: no bar) and ink (the
## bar's).
static func man_row(m: Dictionary) -> UiParts.RowButton:
	var club := str(m.get("club", ""))
	var first := bool(m.get("first", false))
	var short := m.has("beside")
	var b := UiParts.RowButton.new()
	dress(b, club, bool(m.get("band", false)), club == GameState.my_club)
	b.inset(EDGE + UiKit.Space.CLOSE, UiKit.Space.ROOM, UiKit.Space.ROOM if first else (UiKit.Space.TIGHT if short else UiKit.Space.CLOSE))
	b.least = 44.0 if short and not first else 56.0
	b.set_meta("leads", first)
	b.row.add_theme_constant_override("separation", UiKit.GAP)
	UiKit.feel(b, "soft")
	var place := int(m.get("place", 0))
	var said := str(m.get("lead", str(place) if place > 0 else ""))
	var pos := UiKit.figure(said, UiKit.NUMBER) if first else UiKit.line(said, UiKit.BODY, UiKit.TEXT, not m.has("lead"))
	pos.name = "Rank"
	pos.custom_minimum_size.x = float(m.get("place_w", 24.0))
	pos.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if m.has("lead") else HORIZONTAL_ALIGNMENT_RIGHT
	pos.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.row.add_child(pos)
	if club != "":
		var big := first or m.has("crest")
		var crest := guernsey(club, int(m.get("num", 0)) if big else 0,
				roundf(LEAD_CREST / UiKit.text_scale) if first else float(m.get("crest", ROW_CREST)))
		crest.name = "ClubMark"
		b.row.add_child(crest)
	var fs := UiKit.HEADING if first else (UiKit.BODY if short and not bool(m.get("large", false)) else UiKit.NAME)
	if short and not first:
		# His club beside his name, or under it where a long name needs the line.
		var flow := HFlowContainer.new()
		flow.name = "Words"
		flow.add_theme_constant_override("h_separation", UiKit.GAP)
		flow.add_theme_constant_override("v_separation", 0)
		flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		flow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var who := UiKit.line(str(m.get("name", "")), fs, UiKit.TEXT, true)
		who.name = "Name"
		flow.add_child(who)
		flow.add_child(m["beside"])
		b.row.add_child(flow)
	else:
		var words := BoxContainer.new()
		words.name = "Words"
		words.vertical = true
		words.add_theme_constant_override("separation", 0)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		words.add_child(UiKit.name_label(str(m.get("name", "")), fs, UiKit.TEXT, true))
		var about: Control = m.get("beside", m.get("line"))
		if about != null:
			words.add_child(about)
		b.row.add_child(words)
	if m.has("figure"):
		var figs := UiKit.vbox(0)
		figs.name = "Figs"
		figs.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.row.add_child(figs)
		var fig := UiKit.figure(str(m["figure"]), UiKit.RATING if first else (UiKit.HEADING if short else UiKit.NUMBER),
				UiKit.MUTED if bool(m.get("faint", false)) else UiKit.TEXT)
		fig.name = str(m.get("figure_name", "Figure"))
		fig.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		figs.add_child(fig)
		if str(m.get("under", "")) != "":
			var u := UiKit.line(str(m["under"]), UiKit.SECONDARY, UiKit.MUTED)
			u.name = "Under"
			u.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			figs.add_child(u)
	if m.has("share"):
		var share := clampf(float(m["share"]), 0.0, 1.0)
		var bar := UiKit.meter(share, m.get("ink", UiKit.club_ink(club) if club != "" else UiKit.TEXT), BAR_H[0] if first else BAR_H[1])
		bar.name = "Bar"
		bar.set_meta("share", share)
		b.under(bar)
	for n in b.find_children("*", "Control", true, false):
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


## Sets a ranked list (`list`, of man_rows) on a wide screen, `room` px across, so that every
## figure stands by its man. Where a bar has room at the end of every row the list is a board:
## names, clubs, figures and bars, a column each. Where it has not, the bars keep the foot of
## their rows and the clubs make a column between the names and the figures.
static func line_up(list: Control, room: float) -> void:
	measured(list, func() -> void: _line_up(list, room))


## line_up, once the list has joined the page.
static func _line_up(list: Control, room: float) -> void:
	var men := []
	for c in list.get_children():
		if c is UiParts.RowButton and (c as UiParts.RowButton).row.has_node("Figs"):
			men.append(Man.new(c))
	var names := 0.0
	var clubs := 0.0
	for m: Man in men:
		if not m.leads:
			names = maxf(names, m.name_w)
			clubs = maxf(clubs, m.x + m.name_w)
	var words := 0.0
	var figures := 0.0
	for m: Man in men:
		words = maxf(words, m.x + (names + UiKit.GAP + m.club_w if m.short else maxf(m.name_w, m.club_w)))
		figures = maxf(figures, m.figs_w)
	var right := room - UiKit.Space.ROOM
	if right - words - UiKit.Space.GUTTER - figures - UiKit.Space.COLUMN >= BAR_LEAST:
		for m: Man in men:
			m.board(names, words + UiKit.Space.GUTTER - UiKit.GAP, figures)
		return
	# Rows with the club under the name bring it beside when any figure is out of reach, all
	# of them alike; the leader's row, set larger, by its own gap.
	var apart := men.any(func(m: Man) -> bool: return not m.leads and not m.short and m.gap(right) > NEAR)
	# How much further apart than NEAR any of them would stand with his club just past the
	# longest name: the column of clubs moves that far to the right.
	clubs += UiKit.GAP
	var far := 0.0
	for m: Man in men:
		if (m.short or (apart and not m.leads)) and m.club_w > 0.0 and clubs + m.club_w + UiKit.GAP + m.figs_w <= right:
			far = maxf(far, right - m.figure_w - clubs - m.club_w - NEAR)
	for m: Man in men:
		if m.short or (m.gap(right) > NEAR if m.leads else apart):
			m.beside(clubs + far, right)


## A man's row as line_up sees it: its parts and what each needs across.
class Man:
	extends RefCounted
	var row: UiParts.RowButton
	var words: Container
	var name: Label
	## His club, or what else stands with his name; null for neither.
	var club: Control
	var figs: Control
	## Where his words start.
	var x := float(EDGE + UiKit.Space.CLOSE)
	var name_w := 0.0
	var club_w := 0.0
	## His figure on its own, and with its unit under it.
	var figure_w := 0.0
	var figs_w := 0.0
	## His club is on his name's line already; he leads the list, his words a size up.
	var short := false
	var leads := false

	func _init(b: UiParts.RowButton) -> void:
		row = b
		words = b.row.get_node("Words")
		figs = b.row.get_node("Figs")
		name = words.get_node("Name")
		club = words.get_child(1) if words.get_child_count() > 1 else null
		short = words is HFlowContainer
		leads = bool(b.get_meta("leads"))
		for c in b.row.get_children():
			if c == words:
				break
			x += (c as Control).get_combined_minimum_size().x + UiKit.GAP
		name_w = ceilf(name.get_theme_font("font").get_string_size(name.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
				name.get_theme_font_size("font_size")).x) + 1.0
		club_w = club.get_combined_minimum_size().x if club != null else 0.0
		figure_w = (figs.get_child(0) as Control).get_combined_minimum_size().x
		figs_w = figs.get_combined_minimum_size().x

	## How far his figure stands from his words with the figure's right edge at `right`.
	func gap(right: float) -> float:
		return right - figure_w - x - (name_w + UiKit.GAP + club_w if short else maxf(name_w, club_w))

	## His row on a board: his words as far as `to` (his club after `names` px of name), his
	## figure in a column `figures` px wide and his bar after it.
	func board(names: float, to: float, figures: float) -> void:
		if short:
			name.custom_minimum_size.x = names
		words.size_flags_horizontal = Control.SIZE_FILL
		words.custom_minimum_size.x = to - x
		figs.custom_minimum_size.x = figures
		var bar := row.find_child("Bar", true, false) as Control
		if bar == null:
			return
		var seat := MarginContainer.new()
		seat.add_theme_constant_override("margin_left", UiKit.Space.COLUMN - UiKit.GAP)
		seat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		seat.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.row.add_child(seat)
		bar.reparent(seat, false)
		bar.custom_minimum_size.y = BAR_H[0]

	## His club on his name's line, at `at` where his name leaves it free, else right after his
	## name; nothing moves where the line has not the room before `right`.
	func beside(at: float, right: float) -> void:
		at = maxf(at, x + name_w + UiKit.GAP)
		if club == null or at + club_w + UiKit.GAP + figs_w > right:
			return
		name.custom_minimum_size.x = at - x - UiKit.GAP
		if short:
			return
		(words as BoxContainer).vertical = false
		words.add_theme_constant_override("separation", UiKit.GAP)
		name.size_flags_horizontal = Control.SIZE_FILL
		club.size_flags_vertical = Control.SIZE_SHRINK_CENTER


## What the ground on an empty page is at the least, in px: what a short window leaves it at the largest text.
const EMPTY_LEAST := 130.0


## A page of the stats with nothing on it yet (`page`): the ground at dusk down to its foot, what
## it waits for on the board (`sign`) and what will stand here and when on the turf (`says`).
static func waiting(page: Control, sign: String, says: String, node: String) -> Control:
	var v := UiParts.nothing_yet(sign, says, 0.0, node)
	(v.get_node("DuskGround") as Control).custom_minimum_size.y = EMPTY_LEAST
	var words := v.find_child("NothingSays", true, false) as Label
	var pad := words.get_parent() as Control
	pad.resized.connect(func() -> void:
		balance(words, pad.size.x - 2.0 * UiKit.Space.GUTTER, UiKit.NAME, Control.SIZE_SHRINK_CENTER))
	for c: Control in [v, page]:
		c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(v)
	return v


## Makes a man_row `tall` px where a wide screen's list has to fit its page: its air gives
## way, never its words.
static func squeeze(b: UiParts.RowButton, tall: float) -> void:
	b.least = tall / UiKit.text_scale
	b.inset(EDGE + UiKit.Space.CLOSE, UiKit.Space.ROOM, UiKit.Space.HAIR if tall < 44.0 else UiKit.Space.TIGHT)


## A club's name as a man's row writes it, in the club's strongest colour that reads
## (director, 2026-11-06).
static func club_line(club: String) -> Label:
	var l := UiKit.line(GameDB.club_short(club) if club != "" else "No club", UiKit.SECONDARY, code_ink(club), true)
	l.name = "Club"
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l


## Shades a cell of the column a table is ranked by.
static func rank_cell(l: Label) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(UiKit.TEXT, RANKED)
	l.add_theme_stylebox_override("normal", sb)


## A figure's or a head's width at a type size, in the bold cut (the wider of the two).
static func wide(text: String, fs: int) -> float:
	return UiKit.BOLD.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(fs)).x


## The least width that sets `text` whole on no more than two lines at a type size.
static func two_lines(text: String, fs: int) -> float:
	var all := text.split(" ", false)
	var least := wide(text, fs)
	for i in range(1, all.size()):
		least = minf(least, maxf(wide(" ".join(all.slice(0, i)), fs), wide(" ".join(all.slice(i)), fs)))
	return ceilf(least)


## The least of its width the last row of a paragraph is to fill.
const LAST_ROW := 0.2


## Words that would leave one alone on their last row in `room` px, at type size `fs`, or a short row of
## them, or part one at its hyphen, held just narrow enough to mend it; where no width does, a word alone
## takes the one before it along, and a word that would part at its hyphen starts a row. Unlike `balance`
## it leaves every other label as wide as it was, so a column of them keeps one edge.
static func company(l: Label, room: float, fs: int) -> void:
	if room <= 0.0:
		return
	# What was mended for another width starts again from the words as given.
	if l.has_meta("said") and l.text == str(l.get_meta("mended")):
		l.text = str(l.get_meta("said"))
	var set_as := TextParagraph.new()
	set_as.add_string(l.text, l.get_theme_font("font"), UiKit.px(fs))
	set_as.width = room
	var rows := set_as.get_line_count()
	var held := 0.0
	var w := room
	while rows > 1 and w > room * 0.6 and set_as.get_line_count() == rows:
		if _in_company(l.text, set_as):
			var full := set_as.get_line_size(rows - 1).x >= room * LAST_ROW
			if held == 0.0 or full:
				held = w
			if full:
				break
		w -= 4.0
		set_as.width = w
	var narrower := held > 0.0 and held < room
	l.custom_minimum_size.x = held if narrower else 0.0
	# A label that takes the rest of its row (after a point's square) still does.
	var rest := l.size_flags_horizontal & Control.SIZE_EXPAND
	l.size_flags_horizontal = rest | (Control.SIZE_SHRINK_BEGIN if narrower else Control.SIZE_FILL)
	if held > 0.0 or rows < 2:
		return
	var said := l.text
	var mended := said
	set_as.width = room
	var last := said.rfind(" ")
	if set_as.get_line_range(rows - 1).x > last and not said.substr(last).contains("\u00a0"):
		mended = said.left(last) + "\u00a0" + said.substr(last + 1)
	set_as.clear()
	set_as.add_string(mended, l.get_theme_font("font"), UiKit.px(fs))
	for i in range(set_as.get_line_count() - 1):
		var at := set_as.get_line_range(i)
		var space := mended.rfind(" ", at.y - 1)
		if mended.substr(at.x, at.y - at.x).strip_edges().ends_with("-") and space > at.x:
			mended = mended.left(space) + "\n" + mended.substr(space + 1)
			break
	if mended != said:
		l.set_meta("said", said)
		l.set_meta("mended", mended)
		l.text = mended


## Whether `text`, wrapped as `set_as` has it, leaves no word alone on its last row and parts none at
## its hyphen.
static func _in_company(text: String, set_as: TextParagraph) -> bool:
	var rows := set_as.get_line_count()
	for i in range(rows):
		var at := set_as.get_line_range(i)
		var row := text.substr(at.x, at.y - at.x).strip_edges()
		if (i == rows - 1 and not (row.contains(" ") or row.contains("\u00a0"))) or (i < rows - 1 and row.ends_with("-")):
			return false
	return true


## `company` for a line in a column, settled again whenever the column changes its width.
static func keep_company(l: Label, fs: int) -> void:
	var settle := func() -> void: company(l, (l.get_parent() as Control).size.x, fs)
	l.resized.connect(settle)
	measured(l, func() -> void: (l.get_parent() as Control).resized.connect(settle))


## Words that need more than one row in `room` px, at type size `fs`, set so that none stands
## alone on the last: the label is made as narrow as keeps it on the same rows, and held at
## that side of its column (`to`).
static func balance(l: Label, room: float, fs: int, to := Control.SIZE_SHRINK_BEGIN) -> void:
	l.custom_minimum_size.x = 0.0
	l.size_flags_horizontal = Control.SIZE_FILL
	var font := l.get_theme_font("font")
	var px := UiKit.px(fs)
	var deep := func(w: float) -> float:
		return font.get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, w, px).y
	var rows: float = deep.call(room)
	if room <= 0.0:
		return
	if rows < font.get_height(px) * 1.5:
		# One row keeps its own width: beside something, a wrapping label is given none.
		l.custom_minimum_size.x = minf(room, ceilf(font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x) + 2.0)
		l.size_flags_horizontal = to
		return
	var least := room * 0.5
	var most := room
	while most - least > 2.0:
		var mid := (least + most) * 0.5
		if float(deep.call(mid)) > rows:
			least = mid
		else:
			most = mid
	var held := minf(room, ceilf(most) + 2.0)
	# A little wider where that keeps a word from parting at its hyphen.
	var set_as := TextParagraph.new()
	set_as.add_string(l.text, font, px)
	var w := held
	while w <= room:
		set_as.width = w
		if _in_company(l.text, set_as):
			held = w
			break
		w += 4.0
	l.custom_minimum_size.x = held
	l.size_flags_horizontal = to


## How tall `text` stands wrapped at `w` px, known before it is on show.
static func wrapped_tall(text: String, w: float, fs: int, bold := false) -> float:
	var font: Font = UiKit.BOLD if bold else UiKit.FONT
	var one := font.get_height(UiKit.px(fs))
	var lines := maxi(1, roundi(font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, w, UiKit.px(fs)).y / one))
	return lines * (ceilf(one) + UiKit.LINE_AIR) - UiKit.LINE_AIR


## A figure's width in the painted cut.
static func figure_wide(figure: String, fs: int) -> float:
	return UiKit.DISPLAY.get_string_size(figure, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(fs)).x


## Facts on as few lines as fit `room` px: a line ends between two of them, so no fact is
## split and no dot is left hanging.
static func facts(bits: PackedStringArray, fs: int, room: float) -> String:
	var lines := PackedStringArray()
	for bit in bits:
		var longer := lines[-1] + " · " + bit if not lines.is_empty() else bit
		if not lines.is_empty() and wide(longer, fs) <= room:
			lines[-1] = longer
		else:
			lines.append(bit)
	return "\n".join(lines)


## Colour the name beside a club_badge's guernsey (and set it bold for yours).
static func badge(b: Node, code: String, bold := false) -> void:
	for c in b.get_children():
		if c is Label:
			var l := c as Label
			l.add_theme_color_override("font_color", ink(code))
			if bold:
				l.add_theme_font_override("font", UiKit.BOLD)


## A wide screen's page head: `stand` (where you are, large) at the page's left edge and its
## `tabs` at the right one, `room` px across, centred beside the `gutter` the page's scroll
## bar keeps. Two lines where one cannot hold both (a small window, large text).
static func page_head(stand: Control, tabs: Control, room: float, gutter: float) -> MarginContainer:
	var seat := MarginContainer.new()
	seat.add_theme_constant_override("margin_right", int(gutter))
	var head := BoxContainer.new()
	head.name = "Head"
	head.add_theme_constant_override("separation", UiKit.Space.SPREAD)
	head.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(stand)
	head.add_child(tabs)
	seat.add_child(head)
	head.custom_minimum_size.x = room
	measured(head, func() -> void:
		var need := stand.get_combined_minimum_size().x + tabs.get_combined_minimum_size().x + UiKit.Space.SPREAD
		if need > room:
			head.vertical = true
			head.add_theme_constant_override("separation", UiKit.GAP))
	return seat


## Runs `fn` once `part` has joined the page, where its type has its true size: before that
## a control measures its words at the default one. A part joins as it is added, so this
## runs before anything is drawn.
static func measured(part: Control, fn: Callable) -> void:
	if part.is_node_ready():
		fn.call()
	else:
		part.ready.connect(fn, CONNECT_ONE_SHOT)


## The width of a row of tabs (UiKit.segmented) before it joins the page: its words and
## their padding.
static func tabs_wide(tabs: BoxContainer) -> float:
	var w := float(tabs.get_theme_constant("separation") * maxi(0, tabs.get_child_count() - 1))
	for t in tabs.get_children():
		var sb := (t as Button).get_theme_stylebox("normal")
		w += wide((t as Button).text, UiKit.BODY) + sb.content_margin_left + sb.content_margin_right
	return w


## A row of tabs that has to share `room` px (a phone): when their words and the kit's
## padding do not fit, the padding gives way first, then the type steps down one size, so
## every tab stays on screen and whole. False when even that does not fit. Measured from the
## words themselves (the row is not on screen yet, so its own sizes are not settled). A pick
## paints the row afresh, so it is done again after each.
static func tighten(tabs: BoxContainer, room: float) -> bool:
	for step in [[10, UiKit.BODY], [4, UiKit.BODY], [2, UiKit.SECONDARY]]:
		var pad := int(step[0])
		var fs := int(step[1])
		var w := float(tabs.get_theme_constant("separation") * maxi(0, tabs.get_child_count() - 1))
		for t in tabs.get_children():
			w += wide((t as Button).text, fs) + 2.0 * pad
		if w > room:
			continue
		for t in tabs.get_children():
			for state in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
				var sb := (t as Button).get_theme_stylebox(state) as StyleBoxFlat
				if sb != null:
					sb.content_margin_left = pad
					sb.content_margin_right = pad
			UiKit.set_font_size(t as Button, fs)
		if not tabs.has_meta("tight"):
			tabs.set_meta("tight", true)
			for t in tabs.get_children():
				(t as Button).pressed.connect(func() -> void: tighten(tabs, room))
		return true
	return false


## Keeps a page's scroll bar in its gutter at all times, so a short page is not laid out
## wider than a long one, and shows it only when there is more than the screen holds.
static func quiet_bar(sc: ScrollContainer) -> void:
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
	var bar := sc.get_v_scroll_bar()
	var seen := func() -> void:
		var more := bar.max_value > bar.page + 0.5
		bar.self_modulate.a = 1.0 if more else 0.0
		bar.mouse_filter = Control.MOUSE_FILTER_STOP if more else Control.MOUSE_FILTER_IGNORE
	bar.changed.connect(seen)
	seen.call()


## Weight for every label under a node.
static func embolden(n: Node) -> void:
	if n is Label:
		(n as Label).add_theme_font_override("font", UiKit.BOLD)
	for c in n.get_children():
		embolden(c)
