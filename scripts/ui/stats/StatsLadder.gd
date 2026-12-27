class_name StatsLadder
extends RefCounted
## Season stats > Ladder: the full ladder in its true order (Season.ladder_sorted,
## the real tiebreaks), a second view of each club's per-game team numbers, any
## column to rank by and a few simple filters. Tap a club for its page. The sort,
## the filter and the view are kept for the visit back from a club's page (STATS
## patch, ROADMAP §1.11).
##
## Both tables wear the ladder's face (StatsSide.row_style): the club's edge and
## guernsey first, its name, then figures under their heads on a dark board. The
## column you rank by is shaded from its head to its foot.

## A row on a wide screen: as tall as shows the whole ladder at once, between these two.
const ROW_H_LEAST := 26
const ROW_H := 36
## A phone's row opens a club: thumb high (CLAUDE.md "Mobile first").
const ROW_H_NARROW := 44
## The heads' strip on a phone (nothing to tap) and on a wide screen (each head sorts).
const HEAD_H := 28
## A head you can tap is a finger tall.
const HEAD_TAP_H := 44
## The gap between columns.
const COL_GAP := 4
## The clear end of a row, past its last figure.
const END_PAD := 8

## The ladder's columns, phone first; a wide screen adds the rest: {key, title,
## least width}. The club column of a phone takes what the figures leave (0).
## Every width grows to what its head and its widest figure need (fit). On a wide
## screen every column you can sort by is a finger wide (44).
## "Rating": the club's best side as the match preview ranks it
## (GameState.club_strength: the best 23, or 22 in a four-man-bench season), to
## one decimal so the order reads as the preview's (row 177).
const LADDER_PHONE := [["pos", "#", 26], ["club", "Club", 0], ["p", "P", 22], ["w", "W", 22],
		["l", "L", 22], ["d", "D", 16], ["pct", "%", 30], ["pts", "Pts", 24], ["rating", "Rating", 32]]
## The club column of a wide screen's tables: a guernsey and the longest nickname.
const WIDE_CLUB := 112
## From this width a one-column page's ladder holds its club column too.
const LEVEL_W := 600.0
## The ladder's columns on a wide screen.
const LADDER_WIDE := [["pos", "#", 44], ["club", "Club", WIDE_CLUB], ["p", "P", 44], ["w", "W", 44],
		["l", "L", 44], ["d", "D", 44], ["pf", "PF", 50], ["pa", "PA", 50], ["pct", "%", 50],
		["pts", "Pts", 44], ["home", "Home", 60], ["away", "Away", 60], ["form", "Form", 0],
		["rating", "Rating", 52]]
## What each column is, in full: the sort's words.
const WORDS := {"pos": "place", "club": "club name", "p": "played", "w": "won", "l": "lost", "d": "drawn",
		"pf": "points for", "pa": "points against", "pct": "percentage", "pts": "points",
		"home": "home record", "away": "away record", "rating": "rating"}
## The columns a phone's Sort sheet offers, in the table's order.
const SORTS := ["pos", "club", "p", "w", "l", "d", "pct", "pts", "rating"]
## The guernsey in a row and the gap after it (UiKit.club_badge): where a name starts.
const NAME_INSET := 26
## What the hub's always-kept scroll bar takes from a phone's content_width.
const BAR_GUTTER := 20.0

## Team stats: every club's game, a match, from GameState.season_team (only what is
## recorded there), in three views of it: {view key, view name, [[season_team key,
## the fact's name], ...]}. A wide screen shows all nine facts, a phone one view.
const TEAM_FACTS := [
	["attack", "Attack", [["for", "Points for"], ["inside50", "Inside 50s"], ["goals", "Goals"]]],
	["defence", "Defence", [["against", "Points against"], ["tackles", "Tackles"], ["rebounds", "Rebound 50s"]]],
	["contest", "Contest", [["contested_possessions", "Contested possessions"], ["clearances", "Clearances"],
			["hitouts", "Hit-outs"]]],
]
## A fact's head where its full name is too wide for its column.
const TEAM_SHORT := {"contested_possessions": "Contested"}
## Facts where fewer is better: the best club is the one with the fewest.
const TEAM_LOW := ["against"]
## Few enough a game that a tenth tells two clubs apart; every other figure is whole.
const TEAM_TENTHS := ["goals"]
## The bar under a team figure.
const TEAM_BAR_H := 5.0

## The ladder's filters, as key and label.
const FILTERS := [["all", "All"], ["top10", "Top 10"], ["near", "Near us"]]
## The page's views, as key and label.
const VIEWS := [["ladder", "Ladder"], ["team", "Team stats"]]

## Kept across a rebuild and a visit to a club's page. "" sorts nothing: the
## true ladder order.
static var _view := "ladder"
static var _sort := ""
static var _desc := true
static var _filter := "all"
static var _team_fact := "for"


## Back to the opening view: the ladder, in true order, unfiltered.
static func reset() -> void:
	_view = "ladder"
	_sort = ""
	_desc = true
	_filter = "all"
	_team_fact = "for"


## The Ladder page: where you stand (a phone), the view and what it is ranked by on
## one line, then the table.
static func build(host: Control) -> Control:
	var season: Season = GameState.season
	var v := UiKit.vbox(UiKit.GAP)
	v.name = "StatsLadder"
	var wide := bool(host.call("wide"))
	var low := host.has_method("low") and bool(host.call("low"))
	if not wide and not low and host.has_method("hero"):
		v.add_child(host.call("hero"))
	# The hub's scroll bar always keeps its rail at the right.
	var width := float(host.call("content_width")) - (0.0 if wide else BAR_GUTTER)
	var bar := HFlowContainer.new()
	bar.name = "Controls"
	bar.add_theme_constant_override("h_separation", UiKit.GAP)
	bar.add_theme_constant_override("v_separation", UiKit.Space.CLOSE)
	v.add_child(bar)
	var views := UiKit.segmented("View", VIEWS, _view, func(key: String):
		_view = key
		_sort = ""
		host.call("refresh"))
	views.name = "Views"
	views.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(views)
	if _view == "team":
		_team_table(host, season, v, bar, width, wide)
		return v
	if wide:
		if _filter != "all" or _sort != "":
			var said := _status(host)
			said.size_flags_horizontal = Control.SIZE_SHRINK_END
			bar.add_child(said)
		bar.add_child(_filter_choice(host))
	else:
		var by := StatsSide.drop("Sorted by " + str(WORDS[_sort if _sort != "" else "pos"]))
		by.name = "SortBy"
		by.pressed.connect(func(): _sort_sheet(host))
		bar.add_child(by)
		if _filter != "all" or _sort != "":
			v.add_child(_status(host))

	# Every club's row, built once: the columns fit all of them, so a filter
	# never changes their widths.
	var all := rows(season)
	var shown := visible_rows(season, GameState.my_club, _filter, _sort, _desc, all)
	var cols := columns(wide)
	# A phone on its side: the club keeps its width and the figures share the rest, beside it.
	var level := not wide and width >= LEVEL_W
	if level:
		cols = cols.duplicate(true)
		cols[1][2] = WIDE_CLUB
	var specs := fit(cols, all, width)
	var form := _name_form(specs, all, width)
	var t := UiKit.vbox(0)
	t.name = "LadderTable"
	v.add_child(t)
	if wide or level:
		# As wide as the page, its figure columns sharing what is left over.
		t.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_spread(specs, width)
	t.add_child(_header(host, specs, form, wide))
	var tall := _row_height(host, all.size(), bar, UiKit.px(UiKit.FINE) + 6.0) if wide else float(ROW_H if low else ROW_H_NARROW)
	for i in range(shown.size()):
		var r: Dictionary = shown[i]
		t.add_child(_row(host, r, specs, form, i % 2 == 0, tall))
		# The cut for the finals, as the home screen's ladder draws it.
		if _sort == "" and _filter == "all" and int(r["pos"]) == season.finalists() \
				and int(r["pos"]) < season.ladder.size():
			t.add_child(UiKit.FinalsLine.new())
	if shown.is_empty():
		t.add_child(UiKit.lbl("No clubs to show.", UiKit.BODY, UiKit.TEXT))
	return v


## A wide screen's row: a table of `n` clubs, its heads and the controls over it (and
## `line` high for the finals line) in the height the page has (ROW_H_LEAST to ROW_H).
static func _row_height(host: Control, n: int, controls: Control, line := 0.0) -> float:
	if not host.has_method("content_height"):
		return float(ROW_H)
	# The controls' own height: their flow says nothing of it before it is laid out.
	var over := 0.0
	for c in controls.get_children():
		over = maxf(over, (c as Control).get_combined_minimum_size().y)
	var room := float(host.call("content_height")) - over - UiKit.GAP - HEAD_TAP_H - line
	return clampf(floorf(room / maxf(1.0, float(n))), ROW_H_LEAST * UiKit.text_scale, ROW_H * UiKit.text_scale)


## Shares what is left of `width` between the figures' columns, so a table is as wide
## as the page.
static func _spread(specs: Array, width: float) -> void:
	var figures := specs.filter(func(c): return not str(c[0]) in ["pos", "club"])
	var spare := width - table_width(specs)
	for i in range(figures.size()):
		figures[i][2] = int(figures[i][2]) + part(spare, figures.size(), i)


## What column `i` of `n` gets of `spare` px shared out, the odd ones to the first columns.
static func part(spare: float, n: int, i: int) -> int:
	var whole := maxi(0, floori(spare))
	@warning_ignore("integer_division")
	return whole / maxi(1, n) + (1 if i < whole % maxi(1, n) else 0)


## All, Top 10 or Near us, as three choices side by side: in a phone's sheet (`after`, run on a
## pick) they share its width.
static func _filter_choice(host: Control, after := Callable()) -> Control:
	var g := UiKit.choice_grid("Filter", FILTERS, _filter, FILTERS.size(), func(key: String):
		_filter = key
		if after.is_valid():
			after.call()
		host.call("refresh"))
	g.name = "Filters"
	if not after.is_valid():
		for b in g.get_children():
			(b as Control).custom_minimum_size.x = 96
			(b as Button).autowrap_mode = TextServer.AUTOWRAP_OFF
	return g


## A phone's choice of what to rank the ladder by and which clubs to show: every
## column's full name, the one in use marked. Picking it again turns it round.
static func _sort_sheet(host: Control) -> void:
	var box := UiKit.modal_box(host, 460.0, 0.0, UiKit.AUTO_COLOUR, true)
	var overlay: Control = box["overlay"]
	overlay.name = "SortSheet"
	UiKit.close_on_outside_tap(box)
	host.call("open_sheet", overlay)
	var v: VBoxContainer = box["body"]
	v.add_child(UiKit.sheet_title("Sort the ladder"))
	var now := _sort if _sort != "" else "pos"
	var options := []
	for key in SORTS:
		var words := _sentence(str(WORDS[key]))
		options.append([key, "%s, %s" % [words, _order_words()] if key == _sort else words])
	# Nine words: three rows of three, or two across where the text is large.
	var g := UiKit.choice_grid("Sort", options, now, 3 if UiKit.text_scale < 1.2 else 2, func(key: String):
		host.call("close_sheet")
		_sort_by(host, key))
	g.name = "SortWords"
	v.add_child(g)
	v.add_child(UiKit.section("Clubs on show"))
	v.add_child(_filter_choice(host, func(): host.call("close_sheet")))
	var done := UiKit.btn("Close", UiKit.NAME)
	done.name = "SortSheetClose"
	done.custom_minimum_size.y = 48
	done.pressed.connect(func(): host.call("close_sheet"))
	(box["footer"] as VBoxContainer).add_child(done)


## Words with a capital at the start only ("Club name").
static func _sentence(words: String) -> String:
	return words.left(1).to_upper() + words.substr(1)


## The columns for a width.
static func columns(wide: bool) -> Array:
	return LADDER_WIDE if wide else LADDER_PHONE


## Each fixed column as wide as its title and its widest figure need at the text
## size (Settings); a larger size widens them and a phone's club column, which takes
## what is left, gives up the room. The last five results are squares where there is
## room for them, else letters.
static func fit(specs: Array, rows: Array, width := 9999.0) -> Array:
	var out := []
	for c in specs:
		var key := str(c[0])
		var w := float(c[2])
		if key == "form":
			w = float(UiKit.px(FORM_SQUARE) * 5 + UiKit.Space.THIN * 4 + UiKit.GAP)
		elif key == "club":
			if w > 0.0:
				w = maxf(w, NAME_INSET + _longest_name(rows, "short") + UiKit.GAP)
		else:
			w = maxf(w, StatsSide.wide(str(c[1]), UiKit.FINE) + UiKit.Space.SLIM)
			for r in rows:
				w = maxf(w, StatsSide.wide(cell_text(r, key), UiKit.BODY) + UiKit.Space.SLIM)
			if key == "pos":
				# Clear of the club's edge.
				w = maxf(w, StatsSide.wide("18", UiKit.BODY) + StatsSide.EDGE + UiKit.Space.TIGHT)
		out.append([key, str(c[1]), ceili(w)])
	if table_width(out) > width:
		for c in out:
			if str(c[0]) == "form":
				c[2] = ceili(StatsSide.wide("WWWWW", UiKit.BODY) + UiKit.Space.SLIM)
	return out


## The side of a result's square in the Form column (UiParts.form_pills).
const FORM_SQUARE := 24


## A table's width: its columns, the gaps between them and the clear end of a row.
static func table_width(specs: Array) -> float:
	var w := float(END_PAD - COL_GAP)
	for c in specs:
		w += float(int(c[2]) + COL_GAP)
	return w


## How a club is written in the table: its nickname where the longest of them fits
## its column, else its three letters ("code"), else its guernsey alone ("").
static func _name_form(specs: Array, rows: Array, width: float) -> String:
	for c in specs:
		if str(c[0]) != "club":
			continue
		var room := float(c[2]) if int(c[2]) > 0 else width - table_width(specs)
		for form in ["short", "code"]:
			if NAME_INSET + _longest_name(rows, form) <= room:
				return form
	return ""


## The widest club in `rows`, written as `form` ("short" or "code").
static func _longest_name(rows: Array, form: String) -> float:
	var w := 0.0
	for r in rows:
		w = maxf(w, StatsSide.wide(_club_words(str(r["code"]), form), UiKit.BODY))
	return w


## A club written as `form`.
static func _club_words(code: String, form: String) -> String:
	return GameDB.club_short(code) if form == "short" else (code if form == "code" else "")


## One line that says what is on show, with the way back to the plain ladder.
static func _status(host: Control) -> Control:
	var h := UiKit.hbox(UiKit.Space.ROOM)
	h.name = "LadderStatus"
	var shown := ""
	for o in FILTERS:
		if str(o[0]) == _filter and _filter != "all":
			shown = "Showing " + str(o[1])
	var sorted := ""
	if _sort != "":
		sorted = "sorted by %s, %s" % [WORDS[_sort], _order_words()]
	# "Showing Top 10, sorted by points, highest first"; a sort alone reads
	# "Sorted by points, highest first", never "Showing sorted by".
	var text := shown
	if sorted != "":
		text = shown + ", " + sorted if shown != "" else _sentence(sorted)
	var wide := bool(host.call("wide"))
	var l := UiKit.line(text, UiKit.BODY) if wide else UiKit.lbl(text, UiKit.BODY)
	l.name = "ActiveState"
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	# One way back: Reset. Sorting by place (or a wide screen's "#" head) also
	# restores the true order.
	var rs := UiKit.btn("Reset", UiKit.BODY)
	rs.name = "ResetLadder"
	rs.custom_minimum_size.x = 80
	rs.pressed.connect(func():
		_sort = ""
		_desc = true
		_filter = "all"
		host.call("refresh"))
	h.add_child(rs)
	return h


## Which end comes first, in words: "highest first", or "A–Z first" for names.
static func _order_words() -> String:
	var ends := ["Z–A", "A–Z"] if _sort == "club" else ["highest", "lowest"]
	return "%s first" % (ends[0] if _desc else ends[1])


## The table's heads on their board: plain titles on a phone, sort buttons on a wide
## screen. The one the table is ranked by is bright and shaded.
static func _header(host: Control, specs: Array, form: String, wide := false) -> Control:
	var h := UiKit.hbox(COL_GAP)
	h.name = "LadderHeader"
	h.custom_minimum_size.y = HEAD_TAP_H if wide else HEAD_H * UiKit.text_scale
	StatsSide.head_board(h)
	for c in specs:
		var key := str(c[0])
		var on := key == _sort
		var title := str(c[1])
		if key == "club" and form == "":
			title = ""   # a guernsey alone has no room for the word
		if key == "form" or not wide:
			var t := UiKit.line(title, UiKit.FINE, UiKit.TEXT if on or _is_sorted(key) else UiKit.MUTED, true)
			t.name = "Head_" + key
			t.custom_minimum_size.x = int(c[2])
			t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if key == "club" else HORIZONTAL_ALIGNMENT_RIGHT
			if on:
				StatsSide.rank_cell(t)
			if key == "club":
				if int(c[2]) == 0:
					t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				_inset(t)
			h.add_child(t)
			continue
		h.add_child(_sort_head(host, key, title, int(c[2]), on))
	h.add_child(_end())
	return h


## Starts a club head over the names, not over the guernseys before them.
static func _inset(t: Label) -> void:
	var sb := t.get_theme_stylebox("normal").duplicate() as StyleBox
	if not sb is StyleBoxFlat:
		sb = StyleBoxEmpty.new()
	sb.content_margin_left = NAME_INSET
	t.add_theme_stylebox_override("normal", sb)


## A head you tap to rank by its column, `w` wide.
static func _sort_head(host: Control, key: String, title: String, w: int, on: bool) -> Button:
	var b := Button.new()
	b.name = "Sort_" + key
	b.text = title
	b.tooltip_text = _sentence(str(WORDS[key]))
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", UiKit.BOLD)
	UiKit.set_font_size(b, UiKit.FINE)
	paint_head(b, on or _is_sorted(key), on, NAME_INSET if key == "club" else 0)
	b.custom_minimum_size = Vector2(w, HEAD_TAP_H)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT if key == "club" else HORIZONTAL_ALIGNMENT_RIGHT
	b.pressed.connect(func(): _sort_by(host, key))
	return b


## A tappable head's look: bright (`lit`) when it is what the table is ranked by, with
## its column's shade (`shaded`) and a rule under it in your club's ink. `inset` and
## `right` are the clear space before and after its words.
static func paint_head(b: Button, lit: bool, shaded: bool, inset := 0, right := 0) -> void:
	for col in ["font_color", "font_focus_color"]:
		b.add_theme_color_override(col, UiKit.TEXT if lit else UiKit.MUTED)
	for col in ["font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(col, UiKit.TEXT)
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		var sb := StyleBoxFlat.new()
		var shade := StatsSide.RANKED if shaded else 0.0
		if state != "normal":
			shade += 0.08
		sb.bg_color = Color(UiKit.TEXT, shade)
		sb.border_width_bottom = 3 if lit else 0
		sb.border_color = UiKit.label_ink()
		sb.content_margin_left = inset
		sb.content_margin_right = right
		b.add_theme_stylebox_override(state, sb)
	b.add_theme_stylebox_override("focus", UiKit.focus_ring())


## The clear end of a row, after its last figure.
static func _end() -> Control:
	var c := Control.new()
	c.name = "End"
	c.custom_minimum_size.x = END_PAD - COL_GAP
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## Whether the ladder is sorted by this column: "#" when it is in its true order.
static func _is_sorted(key: String) -> bool:
	return key == _sort or (key == "pos" and _sort == "")


## Rank by a column, biggest first (names A to Z); again to turn it round. The
## place column is the way back to the true order.
static func _sort_by(host: Control, key: String) -> void:
	if key == "pos":
		_sort = ""
		_desc = true
	elif key == _sort:
		_desc = not _desc
	else:
		_sort = key
		_desc = key != "club"
	host.call("refresh")


## An empty row you tap to open a club: its face, and the line its cells stand in.
static func _club_button(host: Control, code: String, shaded: bool, width: float, height: float) -> Button:
	var b := Button.new()
	b.name = "Club_" + code
	b.tooltip_text = GameDB.club_name(code)
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	# A button does not take its child row's width: a table of fixed columns says so.
	b.custom_minimum_size = Vector2(width, height)
	b.clip_contents = true
	StatsSide.dress(b, code, shaded, code == GameState.my_club)
	UiKit.feel(b, "soft")
	var row := UiKit.hbox(COL_GAP)
	b.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.pressed.connect(func(): ClubLink.open(host, code))
	return b


## A club's guernsey and name (`form`) as a table's cell, `w` wide or taking what is left (0).
static func _club_cell(code: String, form: String, w: int) -> Control:
	var h := UiKit.hbox(UiKit.Space.CLOSE)
	h.name = "ClubCell"
	h.custom_minimum_size.x = w
	if w == 0:
		h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var crest := UiKit.club_marker(code)
	crest.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(crest)
	if form != "":
		var n := UiKit.line(_club_words(code, form), UiKit.BODY, UiKit.TEXT, true)
		n.name = "Name"
		n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(n)
	return h


## One club as a tappable row.
static func _row(host: Control, r: Dictionary, specs: Array, form: String, shaded := false, height := float(ROW_H)) -> Control:
	var code := str(r["code"])
	var mine: bool = code == GameState.my_club
	var b := _club_button(host, code, shaded, table_width(specs), height)
	var row := b.get_child(0) as HBoxContainer
	for c in specs:
		var key := str(c[0])
		var w := int(c[2])
		if key == "club":
			row.add_child(_club_cell(code, form, w))
			continue
		if key == "form" and w >= UiKit.px(FORM_SQUARE) * 5:
			var run := UiParts.form_pills(str(r["form"]))
			run.name = "Form"
			run.custom_minimum_size.x = w
			run.alignment = BoxContainer.ALIGNMENT_END
			for square in run.get_children():
				# A square stands clear of the ones over and under it.
				(square as Control).custom_minimum_size = Vector2.ONE * minf(UiKit.px(FORM_SQUARE), height - 5.0)
				(square as Control).size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(run)
			continue
		var text := cell_text(r, key)
		# A zero is quiet, so the figures that say something stand out of the table.
		var l := UiKit.line(text, UiKit.BODY, UiKit.MUTED if _is_zero(text) else UiKit.TEXT,
				mine or key in ["pos", "pts"] or key == _sort)
		l.name = "Cell_" + key
		l.custom_minimum_size.x = w
		l.size_flags_vertical = Control.SIZE_FILL
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		if key == _sort:
			StatsSide.rank_cell(l)
		if key == "pts" and host.has_method("arriving") and bool(host.call("arriving")):
			# Coming in, every club's points count up from nothing (Reduced motion: at once).
			UiKit.count_up(l, int(r["pts"]), func(n): return str(n))
		row.add_child(l)
	row.add_child(_end())
	_ignore(row)
	return b


## "0", "0.0": nothing to read.
static func _is_zero(text: String) -> bool:
	return text.is_valid_float() and float(text) == 0.0


## Makes a node and everything under it ignore taps.
static func _ignore(n: Node) -> void:
	if n is Control:
		(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in n.get_children():
		_ignore(c)


# ---------------------------------------------------------------------------
# Team stats
# ---------------------------------------------------------------------------
## Every club ranked on the chosen fact, a match: all nine facts on a wide screen,
## one view of three on a phone (its choice goes under the page's). Tap a fact's head
## to rank by it. Every figure stands over its bar against the league's best.
static func _team_table(host: Control, season: Season, v: Control, bar: Control, width: float, wide: bool) -> void:
	var board := UiKit.vbox(UiKit.GAP)
	board.name = "TeamBoard"
	var list := team_rows(season, _team_fact)
	var facts := []
	for view in TEAM_FACTS:
		facts.append_array(view[2])
	var club_w := ceili(NAME_INSET + _longest_name(list, "short") + UiKit.GAP)
	var rank_w := ceili(StatsSide.wide("18", UiKit.BODY)) + StatsSide.EDGE + UiKit.Space.TIGHT
	var every := wide and _team_width(facts, list, rank_w, club_w, true) <= width
	if not every:
		facts = _view_of(_team_fact)[2]
		var pick := UiKit.choice_grid("TeamView", _view_choices(), str(_view_of(_team_fact)[0]), TEAM_FACTS.size(),
				func(key: String):
					if key != str(_view_of(_team_fact)[0]):
						_team_fact = str(_facts_of(key)[0][0])
						host.call("refresh"))
		board.add_child(pick)
	var full := _team_width(facts, list, rank_w, club_w, true) <= width
	var widths := _fact_widths(facts, list, full)
	# A phone's club column takes what the facts leave, and the facts grow into what is
	# left over past the longest name.
	var form := "short"
	var fixed := rank_w + COL_GAP + float(END_PAD)
	for w in widths:
		fixed += float(w) + COL_GAP
	if not wide and width - fixed < NAME_INSET + _longest_name(list, "short"):
		form = "code" if width - fixed >= NAME_INSET + _longest_name(list, "code") else ""
		club_w = ceili(NAME_INSET + _longest_name(list, form) + UiKit.Space.TIGHT) if form != "" else NAME_INSET
	# The bars get what is left of the width, so a small lead shows.
	var spare := width - fixed - club_w
	for i in range(widths.size()):
		widths[i] = int(widths[i]) + part(spare, widths.size(), i)
	var t := UiKit.vbox(0)
	t.name = "LadderTable"
	t.size_flags_horizontal = Control.SIZE_SHRINK_CENTER if wide else Control.SIZE_FILL
	board.add_child(t)
	t.add_child(_team_header(host, facts, widths, rank_w, club_w, form, full))
	var best := {}
	for f in facts:
		best[str(f[0])] = team_best(list, str(f[0]))
	var total := rank_w + club_w + COL_GAP * 2 + END_PAD - COL_GAP
	for w in widths:
		total += int(w) + COL_GAP
	var tall := _row_height(host, list.size(), bar) if wide else ROW_H_NARROW * UiKit.text_scale
	for i in range(list.size()):
		var r: Dictionary = list[i]
		var code := str(r["code"])
		var b := _club_button(host, code, i % 2 == 0, float(total), tall)
		var row := b.get_child(0) as HBoxContainer
		var rank := UiKit.line(str(i + 1), UiKit.BODY, UiKit.TEXT, true)
		rank.name = "Rank"
		rank.custom_minimum_size.x = rank_w
		rank.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		rank.size_flags_vertical = Control.SIZE_FILL
		rank.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(rank)
		row.add_child(_club_cell(code, form, club_w))
		for k in range(facts.size()):
			row.add_child(_fact_cell(r, str(facts[k][0]), float(best[str(facts[k][0])]), int(widths[k])))
		row.add_child(_end())
		_ignore(row)
		t.add_child(b)
	# What the figures are, at the end of the views' line.
	var note := UiKit.line("Per game", UiKit.BODY)
	note.name = "TeamNote"
	note.size_flags_horizontal = Control.SIZE_SHRINK_END
	note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_child(note)
	v.add_child(board)


## The three views as choices.
static func _view_choices() -> Array:
	var out := []
	for view in TEAM_FACTS:
		out.append([view[0], view[1]])
	return out


## A view's facts by its key.
static func _facts_of(key: String) -> Array:
	for view in TEAM_FACTS:
		if str(view[0]) == key:
			return view[2]
	return TEAM_FACTS[0][2]


## A fact's head: its full name, or its short one.
static func _fact_head(f: Array, full: bool) -> String:
	return str(f[1]) if full else str(TEAM_SHORT.get(str(f[0]), f[1]))


## Each fact's column: as wide as the longest word of its head and its widest figure.
static func _fact_widths(facts: Array, list: Array, full: bool) -> Array:
	var out := []
	for f in facts:
		var w := 44.0
		for word in _fact_head(f, full).split(" ", false):
			w = maxf(w, StatsSide.wide(word, UiKit.FINE) + UiKit.Space.CLOSE)
		for r in list:
			w = maxf(w, StatsSide.wide(team_text(float(r["t_" + str(f[0])]), str(f[0])), UiKit.BODY) + UiKit.GAP)
		out.append(ceili(w))
	return out


## How wide a table of these facts would be.
static func _team_width(facts: Array, list: Array, rank_w: int, club_w: int, full: bool) -> float:
	var w := float(rank_w + club_w + COL_GAP * 2 + END_PAD)
	for x in _fact_widths(facts, list, full):
		w += float(int(x) + COL_GAP)
	return w


## The facts' heads: each ranks the clubs by its fact.
static func _team_header(host: Control, facts: Array, widths: Array, rank_w: int, club_w: int, form: String,
		full: bool) -> Control:
	var h := UiKit.hbox(COL_GAP)
	h.name = "TeamStat"
	StatsSide.head_board(h)
	var pos := UiKit.line("#", UiKit.FINE, UiKit.MUTED, true)
	pos.name = "Head_rank"
	pos.custom_minimum_size.x = rank_w
	pos.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(pos)
	var club := UiKit.line("Club" if form != "" else "", UiKit.FINE, UiKit.MUTED, true)
	club.name = "Head_club"
	club.custom_minimum_size.x = club_w
	_inset(club)
	h.add_child(club)
	for l in [pos, club]:
		l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		l.size_flags_vertical = Control.SIZE_FILL
		var sb := l.get_theme_stylebox("normal").duplicate() as StyleBox
		sb.content_margin_bottom = UiKit.Space.NEAT
		l.add_theme_stylebox_override("normal", sb)
	for i in range(facts.size()):
		var key := str(facts[i][0])
		var on := key == _team_fact
		var b := Button.new()
		b.name = "TeamStat_" + key
		b.tooltip_text = str(facts[i][1])
		b.text = _fact_head(facts[i], full)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.add_theme_font_override("font", UiKit.BOLD)
		UiKit.set_font_size(b, UiKit.FINE)
		b.alignment = HORIZONTAL_ALIGNMENT_RIGHT
		paint_head(b, on, on)
		b.custom_minimum_size = Vector2(int(widths[i]), HEAD_TAP_H)
		b.pressed.connect(func():
			_team_fact = key
			host.call("refresh"))
		h.add_child(b)
	h.add_child(_end())
	return h


## One fact of one club: its figure over a bar that is full for the league's best. The
## fact the table is ranked by is bold, its bar in the club's ink.
static func _fact_cell(r: Dictionary, key: String, best: float, w: int) -> Control:
	var on := key == _team_fact
	var x := float(r["t_" + key])
	var cell := PanelContainer.new()
	cell.name = "Fact_" + key
	cell.custom_minimum_size.x = w
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(UiKit.TEXT, StatsSide.RANKED if on else 0.0)
	sb.content_margin_left = UiKit.Space.TIGHT
	cell.add_theme_stylebox_override("panel", sb)
	var v := UiKit.vbox(0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	cell.add_child(v)
	var text := team_text(x, key)
	var fig := UiKit.line(text, UiKit.BODY, UiKit.MUTED if _is_zero(text) or x < 0.0 else UiKit.TEXT, on)
	fig.name = "Figure" if on else "Value"
	fig.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(fig)
	var share := team_share(x, best, key)
	var bar := UiKit.meter(share, UiKit.club_ink(str(r["code"])) if on else Color(UiKit.TEXT, 0.34), TEAM_BAR_H)
	bar.name = "Bar" if on else "SideBar"
	bar.set_meta("share", share)
	v.add_child(bar)
	return cell


## Every season_team key a club row carries a game of.
static func team_keys() -> Array:
	var out := []
	for view in TEAM_FACTS:
		for f in view[2]:
			out.append(str(f[0]))
	return out


## Pick the fact the team leaderboard ranks on (tests, a return visit).
static func pick_team_fact(fact: String) -> void:
	_team_fact = fact


## The clubs ranked on a fact, best first (fewest for points against); a club
## yet to play goes last. Ties keep their ladder order.
static func team_rows(season: Season, fact: String) -> Array:
	var list := rows(season)
	var low := TEAM_LOW.has(fact)
	list.sort_custom(func(a, b):
		var x := float(a["t_" + fact])
		var y := float(b["t_" + fact])
		if (x < 0.0) != (y < 0.0):
			return y < 0.0
		if x != y:
			return x < y if low else x > y
		return int(a["pos"]) < int(b["pos"]))
	return list


## The league's best on a fact (-1 before anyone has played).
static func team_best(list: Array, fact: String) -> float:
	var best := -1.0
	for r in list:
		var x := float(r["t_" + fact])
		if x < 0.0:
			continue
		if best < 0.0 or (x < best if TEAM_LOW.has(fact) else x > best):
			best = x
	return best


## A team fact as shown: whole, or to a tenth where a tenth matters (goals).
static func team_text(x: float, fact: String) -> String:
	if x < 0.0:
		return "–"
	return "%.1f" % x if TEAM_TENTHS.has(fact) else "%d" % int(round(x))


## How near a club is to the league's best, 0 to 1 (1 is the best).
static func team_share(x: float, best: float, fact: String) -> float:
	if x <= 0.0 or best <= 0.0:
		return 0.0
	return clampf(best / x if TEAM_LOW.has(fact) else x / best, 0.0, 1.0)


## The view a fact belongs to.
static func _view_of(fact: String) -> Array:
	for view in TEAM_FACTS:
		for f in view[2]:
			if str(f[0]) == fact:
				return view
	return TEAM_FACTS[0]


# ---------------------------------------------------------------------------
# The numbers
# ---------------------------------------------------------------------------
## Every club in the true ladder order, with what the table shows: the
## ladder's own columns, a home and an away record, the last five results, and
## each team stat per game (games are the denominator; no games, no number).
static func rows(season: Season) -> Array:
	var out := []
	var home := {}
	var away := {}
	for rnd in season.results:
		for res in rnd:
			var s: Array = res["score"]
			_tally(home, str(res["home"]), int(s[0]) - int(s[1]))
			_tally(away, str(res["away"]), int(s[1]) - int(s[0]))
	var sorted: Array = season.ladder_sorted()
	for i in range(sorted.size()):
		var l: Dictionary = sorted[i]
		var code := str(l["code"])
		var row := {"pos": i + 1, "code": code, "p": int(l["p"]), "w": int(l["w"]), "l": int(l["l"]),
				"d": int(l["d"]), "pf": int(l["pf"]), "pa": int(l["pa"]), "pct": float(l["pct"]),
				"pts": int(l["pts"]), "home": home.get(code, [0, 0, 0]), "away": away.get(code, [0, 0, 0]),
				"form": "".join(PackedStringArray((season.club_results(code) as Array).slice(-5)))}
		row["rating"] = GameState.club_strength(code)
		var t: Dictionary = GameState.season_team.get(code, {})
		row["games"] = int(t.get("games", 0))
		# A game each over the games that stat was counted for
		# (GameState.club_per_game: an older save counts the newer stats from
		# where it loaded).
		for k in team_keys():
			row["t_" + k] = GameState.club_per_game(code, k)
		out.append(row)
	return out


## Adds a result to a club's win, loss and draw record.
static func _tally(into: Dictionary, code: String, diff: int) -> void:
	var rec: Array = into.get(code, [0, 0, 0])
	if diff > 0:
		rec[0] += 1
	elif diff < 0:
		rec[1] += 1
	else:
		rec[2] += 1
	into[code] = rec


## What the ladder shows for one cell.
static func cell_text(r: Dictionary, key: String) -> String:
	match key:
		"rating":
			return "-" if float(r["rating"]) < 0.0 else "%.1f" % float(r["rating"])
		"pct":
			return "%.0f" % float(r["pct"])
		"home", "away":
			var rec: Array = r[key]
			return "%d-%d" % [rec[0], rec[1]] + ("-%d" % rec[2] if int(rec[2]) > 0 else "")
		"form":
			return str(r["form"])
	return str(int(r[key]))


## The value a column sorts on.
static func sort_value(r: Dictionary, key: String) -> Variant:
	match key:
		"club":
			return GameDB.club_short(str(r["code"]))
		"home", "away":
			var rec: Array = r[key]
			return int(rec[0]) * 1000 + int(rec[2]) * 10 - int(rec[1])
		"pct", "rating":
			return float(r[key])
	return float(int(r.get(key, 0)))


## The clubs on show: filtered from the true ladder, then sorted ("" keeps
## the true order). Ties keep their ladder order.
static func visible_rows(season: Season, mine: String, filter: String, sort: String, desc: bool,
		built: Array = []) -> Array:
	var all := built if not built.is_empty() else rows(season)
	var out := []
	var my_pos := 0
	for r in all:
		if str(r["code"]) == mine:
			my_pos = int(r["pos"])
	for r in all:
		var pos := int(r["pos"])
		match filter:
			"top10":
				if pos > season.finalists():
					continue
			"near":
				if my_pos <= 0 or absi(pos - my_pos) > 2:
					continue
		out.append(r)
	if sort != "":
		var key := sort
		out.sort_custom(func(a, b):
			var x = sort_value(a, key)
			var y = sort_value(b, key)
			if x == y:
				return int(a["pos"]) < int(b["pos"])
			return (x > y) if desc else (x < y))
	return out
