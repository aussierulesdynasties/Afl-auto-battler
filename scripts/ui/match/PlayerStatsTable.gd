class_name PlayerStatsTable
extends VBoxContainer
## Every player's match, both clubs: a tab per club (yours first), a row per
## player with his rating and the numbers worth comparing down the table,
## sortable by any column. A name is never cut and never far from its figures
## (director, 2026-10-14: "having all this space between divorces the number from
## the source and harms readability"): as many columns stand beside the names as
## the width holds and share what is left of it; where not even the headline ones
## fit (a phone), a name has a line of its own over its figures. A key under the
## table spells out every heading, since a phone has no hover. Tap a row for the
## rest of his line. Reads a match result (finished or at a break); changes nothing.

## Headline columns: [stat key ("rating" is the match rating), header, least width at SECONDARY].
const COLUMNS := [
	["rating", "Rating", 48], ["disposals", "D", 30], ["goals", "G", 26],
	["marks", "M", 28], ["tackles", "T", 28], ["clearances", "CL", 30],
]
## The columns where there is width for them (the director's PC playtest: sparse rows meant scrolling):
## the headline ones and the rest of a line worth comparing. Disposals stays the second column.
const WIDE_COLUMNS := [
	["rating", "Rating", 52], ["disposals", "D", 34], ["kicks", "K", 32], ["handballs", "H", 32],
	["marks", "M", 32], ["contested_marks", "CM", 36], ["tackles", "T", 32], ["clearances", "CL", 34],
	["inside50", "I50", 36], ["intercepts", "INT", 36], ["pressure_acts", "PA", 34],
	["goals", "G", 30], ["behinds", "B", 30],
]
## The ones that give way, first to last, where there isn't: each is in the rest of a player's line (DETAIL).
const GIVE_WAY := ["behinds", "contested_marks", "pressure_acts", "intercepts", "inside50", "handballs", "kicks"]
## The most a name may stand from the first figure of its row, in px.
const NEAR := 160.0
## The clear space after the longest name.
const AFTER_NAME := UiKit.Space.PAD
## The most the columns may grow by, as a share of their own width, where there is width to spare: in more
## than that the table stands only as wide as its columns.
const GROW := 0.6
## Each column's full name, for the key under the table and the sort buttons' tooltips.
const NAMES := {
	"rating": "match rating", "disposals": "disposals", "kicks": "kicks", "handballs": "handballs",
	"marks": "marks", "contested_marks": "contested marks", "tackles": "tackles",
	"clearances": "clearances", "inside50": "inside 50s", "intercepts": "intercepts",
	"pressure_acts": "pressure acts", "goals": "goals", "behinds": "behinds",
}
## The rest of the line, shown when a row is opened.
const DETAIL := [
	["distance_run", "distance covered"], ["pressure_acts", "pressure acts"], ["kicks", "kicks"], ["handballs", "handballs"], ["metres_gained", "metres gained"],
	["behinds", "behinds"], ["score_involvements", "score involvements"],
	["goal_assists", "goal assists"], ["contested_marks", "contested marks"],
	["dont_argues", "don't argues"], ["evaded_tackles", "evaded tackles"], ["intercepts", "intercepts"],
	["contested_possessions", "contested possessions"],
	["cba", "centre ball-up attendances"], ["inside50", "inside 50s"], ["rebounds", "rebound 50s"],
	["one_percenters", "one percenters"], ["spoils", "spoils"], ["hitouts", "hit-outs"], ["hitouts_adv", "hit-outs to advantage"],
	["clangers", "clangers"], ["frees_against", "frees against"],
]
# Labels whose plural is not at their end (or has no trailing s).
## Detail labels whose one-of form is not the plural without its last s.
const DETAIL_ONE := {
	"hit-outs to advantage": "hit-out to advantage", "frees against": "free against",
	"metres gained": "metre gained",
}


## A DETAIL label for a count: "1 behind", "2 behinds".
static func detail_words(words: String, n: int) -> String:
	if n != 1:
		return words
	return str(DETAIL_ONE[words]) if DETAIL_ONE.has(words) else BoxScore._one(words)


## The match result being shown.
var _res: Dictionary
## Your side; its tab comes first.
var _me := 0
## True on a wide screen, where a pointer picks a row: the rows are lower than a thumb's.
var _wide := false
## Every man of both clubs as the table is measured by: [his name, his rating].
var _men := []
## How the table stands now (_set_out).
var _at := {}
## The club whose players are shown (0 home, 1 away).
var _side := 0
## The column sorted by; "rating" is the match rating.
var _sort := "rating"
## The player whose row is opened for the rest of his line; "" for none.
var _open := ""
## The table itself, and the clear room beside it where the page is wider than it should be.
var _page: VBoxContainer
var _beside: Control
## The club tabs.
var _tabs: HBoxContainer
## The header, the rows and the key.
var _rows: VBoxContainer


## Shows result res, opening on first_side's players; `wide` is a screen with a pointer. Set out again
## whenever its width changes. Gives itself.
func setup(res: Dictionary, first_side: int, wide := false) -> PlayerStatsTable:
	_res = res
	_me = first_side
	_side = first_side
	_wide = wide
	for side in [0, 1]:
		for p in MatchNotes.rated_players(res, side):
			_men.append([str(p["name"]), MatchNotes.rating_text(float(p["rating"]))])
	name = "PlayerStats"
	resized.connect(func() -> void: _refit.call_deferred())
	var across := UiKit.hbox(0)
	add_child(across)
	_page = UiKit.vbox(UiKit.Space.TIGHT)
	_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	across.add_child(_page)
	_beside = Control.new()
	_beside.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	across.add_child(_beside)
	_tabs = UiKit.hbox(UiKit.Space.SLIM)
	_page.add_child(_tabs)
	_rows = UiKit.vbox(0)
	_page.add_child(_rows)
	_rebuild()
	return self


## Rebuilds the tabs, the sortable header, a row per player and the key that spells out every heading.
func _rebuild() -> void:
	_at = _set_out(size.x)
	var over := size.x - float(_at["wide"])
	_beside.visible = over > 1.0
	_page.size_flags_stretch_ratio = float(_at["wide"])
	_beside.size_flags_stretch_ratio = maxf(over, 1.0)
	UiKit.clear(_tabs)
	for side in [_me, 1 - _me]:
		var code := str(_res["home"] if side == 0 else _res["away"])
		var t := UiKit.tab(GameDB.club_name(code) if bool(_at["whole"]) else GameDB.club_short(code), side == _side)
		t.name = "StatsTab_%d" % side
		t.custom_minimum_size.y = 44
		t.pressed.connect(func():
			_side = side
			_open = ""
			_rebuild())
		_tabs.add_child(t)
	UiKit.clear(_rows)
	var head := UiKit.hbox(UiKit.Space.SLIM)
	head.name = "StatsHeader"
	var over_names: Control = null
	if bool(_at["stack"]):
		over_names = Control.new()
		over_names.custom_minimum_size.x = _lead() - UiKit.Space.SLIM
	else:
		over_names = UiKit.line("Player", UiKit.SECONDARY, UiKit.MUTED)
		(over_names as Label).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		over_names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(over_names)
	for i in (_at["cols"] as Array).size():
		var c: Array = _at["cols"][i]
		var key := str(c[0])
		var b := UiKit.btn(str(c[1]), int(_at["fs"]))
		b.name = "Sort_" + key
		UiKit.paint_tab(b, key == _sort)
		# One face for every state: a heading is no wider than its column.
		var face := b.get_theme_stylebox("normal") as StyleBoxFlat
		face.content_margin_left = UiKit.Space.SLIM
		face.content_margin_right = UiKit.Space.SLIM
		b.custom_minimum_size = Vector2(float(_at["widths"][i]), 44)
		b.tooltip_text = "Sort by %s" % str(NAMES.get(key, key))
		b.pressed.connect(func():
			_sort = key
			_rebuild())
		head.add_child(b)
	_rows.add_child(head)
	_rows.add_child(UiKit.rule())
	var shaded := false
	for p in _sorted():
		_rows.add_child(_row(p, shaded))
		shaded = not shaded
	var key_bits: PackedStringArray = []
	for c in _at["cols"]:
		if str(c[0]) != "rating":
			key_bits.append(("%s %s" % [str(c[1]), str(NAMES.get(str(c[0]), ""))]).replace(" ", "\u00a0"))
	var legend := UiKit.lbl(_in_rows(key_bits, "  ·  ", "", float(_at["wide"]), UiKit.SECONDARY), UiKit.SECONDARY, UiKit.MUTED)
	legend.name = "StatsKey"
	legend.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rows.add_child(UiKit.spacer(UiKit.Space.TIGHT))
	_rows.add_child(legend)


## `bits` in rows of `room` px at type size `fs`, `between` two of a row and `after` one that another
## row follows: none is parted, nor left alone on the last row where the one over it can spare its last.
static func _in_rows(bits: Array, between: String, after: String, room: float, fs: int) -> String:
	var rows := [[]]
	for bit in bits:
		var row := (rows[-1] as Array) + [bit]
		var w := UiKit.FONT.get_string_size(between.join(row) + after, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(fs)).x
		if ceilf(w) + 2.0 > room and row.size() > 1:
			rows.append([bit])
		else:
			rows[-1] = row
	if rows.size() > 1 and (rows[-1] as Array).size() == 1 and (rows[-2] as Array).size() > 2:
		(rows[-1] as Array).push_front((rows[-2] as Array).pop_back())
	return (after + "\n").join(rows.map(func(row: Array) -> String: return between.join(row)))


## Sets the table out again when its width asks for another way of standing.
func _refit() -> void:
	if is_inside_tree() and size.x > 0.0 and _set_out(size.x) != _at:
		_rebuild()


## How the table stands in `w` px (_columns), and "whole": its tabs have the room for both clubs' whole
## names side by side, else they say their nicknames.
func _set_out(w: float) -> Dictionary:
	var at := _columns(w)
	var said := 0.0
	for code in [_res.get("home", ""), _res.get("away", "")]:
		said += UiKit.mark_w(GameDB.club_name(str(code)), UiKit.BODY) + 2.0 * UiKit.Space.ROOM
	at["whole"] = said + UiKit.Space.SLIM <= w
	return at


## The table's columns in `w` px: "cols", and "widths", theirs; "fs", its type size; "stack", each name on
## a line of its own over its figures; and "wide", how much of `w` it takes. Every column at BODY where they
## all fit beside the names, else as many as do at SECONDARY.
func _columns(w: float) -> Dictionary:
	var cols := WIDE_COLUMNS.duplicate()
	var at := _abreast(w, cols, UiKit.BODY)
	for key in [""] + GIVE_WAY:
		if not at.is_empty():
			return at
		cols = cols.filter(func(c: Array) -> bool: return str(c[0]) != str(key))
		at = _abreast(w, cols, UiKit.SECONDARY)
	if not at.is_empty():
		return at
	# Over its figures: the headline columns share the whole width, each in its own measure.
	var least := COLUMNS.map(func(c: Array) -> float: return _least(c, UiKit.BODY))
	var held := float(least.reduce(func(a: float, b: float) -> float: return a + b, 0.0))
	var room := maxf(w, 260.0) - _lead() - UiKit.Space.SLIM * (COLUMNS.size() - 1)
	return {"cols": COLUMNS, "widths": least.map(func(x: float) -> float: return floorf(x * room / held)), "fs": UiKit.BODY,
			"stack": true, "wide": maxf(w, 1.0)}


## The table with each name beside its figures: `cols` at type size `fs`, or {} where `w` px don't hold
## them with every name in full. What is left of `w` goes evenly to the columns.
func _abreast(w: float, cols: Array, fs: int) -> Dictionary:
	var longest := 0.0
	# Where the first figure may stand at the latest: NEAR past the end of the name furthest from its own.
	var latest := INF
	for man in _men:
		var name_w := UiKit.mark_w(man[0], fs)
		longest = maxf(longest, name_w)
		latest = minf(latest, name_w + NEAR + UiKit.DISPLAY.get_string_size(man[1],
				HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(UiKit.HEADING)).x * 0.5)
	var widths := cols.map(func(c: Array) -> float: return _least(c, fs))
	var held := float(widths.reduce(func(a: float, b: float) -> float: return a + b, 0.0))
	var spare := w - _lead() - longest - AFTER_NAME - held - UiKit.Space.SLIM * cols.size()
	if spare < 0.0:
		return {}
	var more := floori(minf(spare, held * GROW))
	for i in widths.size():
		# Whole pixels: the first columns take the odd ones.
		@warning_ignore("integer_division")
		widths[i] = float(widths[i]) + (more + widths.size() - 1 - i) / widths.size()
	var names := minf(longest + AFTER_NAME, latest - float(widths[0]) * 0.5)
	return {"cols": cols, "widths": widths, "fs": fs, "stack": false,
			"wide": _lead() + names + held + more + UiKit.Space.SLIM * cols.size()}


## The least a column takes at type size `fs`: its own width, grown with the type, or its heading's.
func _least(c: Array, fs: int) -> float:
	return ceilf(maxf(float(c[2]) * UiKit.px(fs) / UiKit.SECONDARY, UiKit.mark_w(str(c[1]), fs) + 2.0 * UiKit.Space.SLIM))


## What a row holds before a name: his number, the room its plate keeps clear and the space after it.
func _lead() -> float:
	return UiKit.px(roundi(UiKit.NAME * 1.3)) + UiParts.NumberPlate.held(UiKit.Space.SLIM) + 2.0 * UiKit.Space.SLIM + UiKit.Space.TIGHT


## The shown club's players by match rating, or by the sort column (highest first, ties by rating).
func _sorted() -> Array:
	var rows := MatchNotes.rated_players(_res, _side)
	if _sort != "rating":
		rows.sort_custom(func(a, b):
			var x := float((a["stats"] as Dictionary).get(_sort, 0.0))
			var y := float((b["stats"] as Dictionary).get(_sort, 0.0))
			if x != y:
				return x > y
			return float(a["rating"]) > float(b["rating"]))
	return rows


## A player's row: his number and name in his club's ink, then his column numbers (the sorted one bold, a
## nought grey), every second row a shade up so the eye keeps its line. Tapping it opens or closes the rest
## of his line (distance in km, the other counts above nought, disposal efficiency).
func _row(p: Dictionary, shaded := false) -> Control:
	var v := UiKit.vbox(0)
	var id := str(p["id"])
	var ink: Color = UiKit.club_ink_pair(str(_res.get("home", "")), str(_res.get("away", "")))[_side]
	var b := UiParts.RowButton.new()
	b.name = "PlayerRow_" + id
	b.dress(Color.TRANSPARENT, UiKit.PANEL_ALT if _open == id else Color(UiKit.TEXT, 0.05 if shaded else 0.0), 0)
	b.inset(0, 0, UiKit.Space.SLIM)
	b.least = 34.0 if _wide else 44.0
	b.row.add_theme_constant_override("separation", UiKit.Space.SLIM)
	b.pressed.connect(func():
		_open = "" if _open == id else id
		_rebuild())
	UiKit.feel(b, "tick")
	v.add_child(b)
	var st: Dictionary = p["stats"]
	# His name in his club's ink, both clubs alike (director A1, 2026-10-14).
	b.row.add_child(UiParts.guernsey(int(p["num"]), ink, UiKit.NAME))
	var clear := Control.new()
	clear.custom_minimum_size.x = UiKit.Space.TIGHT
	b.row.add_child(clear)
	var fs := int(_at["fs"])
	var who := UiKit.person_line(str(p["name"]), fs, UiKit.club_name_colour(ink))
	who.name = "PlayerName_" + id
	var figures: BoxContainer = b.row
	if bool(_at["stack"]):
		var lines := UiKit.vbox(0)
		lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lines.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.row.add_child(lines)
		lines.add_child(who)
		figures = UiKit.hbox(UiKit.Space.SLIM)
		lines.add_child(figures)
	else:
		b.row.add_child(who)
	for i in (_at["cols"] as Array).size():
		var key := str(_at["cols"][i][0])
		var rating := key == "rating"
		var n := int(float(st.get(key, 0.0)))
		var cell := UiKit.figure(MatchNotes.rating_text(float(p["rating"])), UiKit.HEADING) if rating \
				else UiKit.line(str(n), fs, UiKit.TEXT if n != 0 else UiKit.MUTED, key == _sort)
		cell.name = "Cell_" + key
		cell.custom_minimum_size.x = float(_at["widths"][i])
		cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		figures.add_child(cell)
	for n in b.find_children("*", "Control", true, false):
		(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _open == id:
		var bits: PackedStringArray = []
		for d in DETAIL:
			var key := str(d[0])
			if key == "distance_run":
				var metres := float(st.get(key, 0.0))
				if metres > 0.0:
					bits.append("%.1f km %s" % [metres / 1000.0, str(d[1])])
				continue
			var n := int(round(float(st.get(key, 0.0))))
			if n > 0:
				bits.append("%d %s" % [n, detail_words(str(d[1]), n)])
			if key == "handballs" and st.has("effective_disposals") \
					and float(st.get("disposals", 0.0)) > 0.0:
				bits.append("%d%% disposal efficiency" % MatchSim.disposal_efficiency(st))
		var more := UiKit.lbl(_in_rows(bits, ", ", ",", float(_at["wide"]) - _lead(), UiKit.SECONDARY) if not bits.is_empty()
				else "No other stats.", UiKit.SECONDARY, UiKit.TEXT)
		more.name = "PlayerDetail"
		more.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var held := MarginContainer.new()
		held.add_theme_constant_override("margin_left", roundi(_lead()))
		held.add_theme_constant_override("margin_bottom", UiKit.GAP)
		held.add_theme_constant_override("margin_top", UiKit.Space.TIGHT)
		held.add_child(more)
		v.add_child(held)
	return v
