class_name PlayerStatsTable
extends VBoxContainer
## Every player's match, both clubs: a tab per club (yours first), a row per
## player with his rating and the headline numbers, sortable by any column.
## On a wide screen more columns sit in the row (the director's PC playtest:
## sparse rows meant scrolling); a key under the table spells out every
## heading, since a phone has no hover. Tap a row for the rest of his line.
## Reads a match result (finished or at a break); changes nothing.

## Headline columns: [stat key ("rating" is the match rating), header, width].
const COLUMNS := [
	["rating", "Rating", 48], ["disposals", "D", 30], ["goals", "G", 26],
	["marks", "M", 28], ["tackles", "T", 28], ["clearances", "CL", 30],
]
## A wide screen's columns: the phone's, then the rest of a line worth
## comparing down the table. Disposals stays the second column.
const WIDE_COLUMNS := [
	["rating", "Rating", 52], ["disposals", "D", 34], ["kicks", "K", 32], ["handballs", "H", 32],
	["marks", "M", 32], ["contested_marks", "CM", 36], ["tackles", "T", 32], ["clearances", "CL", 34],
	["inside50", "I50", 36], ["intercepts", "INT", 36], ["pressure_acts", "PA", 34],
	["goals", "G", 30], ["behinds", "B", 30],
]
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
## True while the wide columns are shown.
var _wide := false
## True when the screen is wide enough to ask for the wide columns.
var _wanted_wide := false   # the screen is wide enough to ask for the wide columns
## The table's width when the wide columns cut a name; -1 before that.
var _narrowed_at := -1.0    # the table's width when the wide columns cut a name
## The club whose players are shown (0 home, 1 away).
var _side := 0
## The column sorted by; "rating" is the match rating.
var _sort := "rating"
## The player whose row is opened for the rest of his line; "" for none.
var _open := ""
## The club tabs.
var _tabs: HBoxContainer
## The header, the rows and the key.
var _rows: VBoxContainer


## Shows result res, opening on first_side's players; wide asks for the wide columns. Refits the columns
## whenever it is resized. Gives itself.
func setup(res: Dictionary, first_side: int, wide := false) -> PlayerStatsTable:
	_res = res
	_me = first_side
	_side = first_side
	_wide = wide
	_wanted_wide = wide
	name = "PlayerStats"
	resized.connect(func() -> void: _fit_columns.call_deferred())
	add_theme_constant_override("separation", UiKit.Space.TIGHT)
	_tabs = UiKit.hbox(UiKit.Space.SLIM)
	add_child(_tabs)
	_rows = UiKit.vbox(0)
	add_child(_rows)
	_rebuild()
	return self


## Rebuilds the tabs, the sortable header, a row per player and the key that spells out every heading.
func _rebuild() -> void:
	UiKit.clear(_tabs)
	for side in [_me, 1 - _me]:
		var code := str(_res["home"] if side == 0 else _res["away"])
		var t := UiKit.tab(GameDB.club_name(code), side == _side)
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
	var who := UiKit.line("Player", UiKit.SECONDARY, UiKit.MUTED)
	who.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(who)
	for c in _columns():
		var key := str(c[0])
		var b := UiKit.btn(str(c[1]), UiKit.SECONDARY)
		b.name = "Sort_" + key
		UiKit.paint_tab(b, key == _sort)
		b.custom_minimum_size = Vector2(int(c[2]), 44)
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
	for c in _columns():
		if str(c[0]) != "rating":
			key_bits.append("%s %s" % [str(c[1]), str(NAMES.get(str(c[0]), ""))])
	var legend := UiKit.lbl("  ·  ".join(key_bits), UiKit.SECONDARY, UiKit.MUTED)
	legend.name = "StatsKey"
	legend.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rows.add_child(UiKit.spacer(UiKit.Space.TIGHT))
	_rows.add_child(legend)


## The wide columns only while every name still reads in full: a wide screen
## whose table sits in a narrow pane cut "Zach Merrett" to "Za" (director's
## capture, 2026-11-24). Back to the wide columns when the table grows again.
func _fit_columns() -> void:
	if not is_inside_tree():
		return
	if _wide and _names_cut():
		_wide = false
		_narrowed_at = size.x
		_rebuild()
	elif not _wide and _wanted_wide and size.x > _narrowed_at + 1.0:
		_wide = true
		_rebuild()


## True when any name in the table is cut short by its column.
func _names_cut() -> bool:
	for n in _rows.find_children("PlayerName_*", "Label", true, false):
		var lab := n as Label
		var font := lab.get_theme_font("font")
		var fs := lab.get_theme_font_size("font_size")
		if lab.size.x > 0.0 and font.get_string_size(lab.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > lab.size.x + 1.0:
			return true
	return false


## The wide columns or the phone's.
func _columns() -> Array:
	return WIDE_COLUMNS if _wide else COLUMNS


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


## A player's row: his number and name in his club's ink, then his column numbers, every second row a
## shade up so the eye keeps its line. Tapping it opens or closes the rest of his line (distance in km,
## the other counts above nought, disposal efficiency).
func _row(p: Dictionary, shaded := false) -> Control:
	var v := UiKit.vbox(0)
	var id := str(p["id"])
	var ink: Color = UiKit.club_ink_pair(str(_res.get("home", "")), str(_res.get("away", "")))[_side]
	var b := UiParts.RowButton.new()
	b.name = "PlayerRow_" + id
	b.dress(Color.TRANSPARENT, UiKit.PANEL_ALT if _open == id else Color(UiKit.TEXT, 0.05 if shaded else 0.0), 0)
	b.inset(0, UiKit.Space.TIGHT, UiKit.Space.SLIM)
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
	b.row.add_child(UiKit.spacer(UiKit.Space.TIGHT))
	var who := UiKit.person_line(str(p["name"]), UiKit.SECONDARY, UiKit.club_name_colour(ink))
	who.name = "PlayerName_" + id
	b.row.add_child(who)
	for c in _columns():
		var key := str(c[0])
		var rating := key == "rating"
		var text := MatchNotes.rating_text(float(p["rating"])) if rating else str(int(float(st.get(key, 0.0))))
		var cell := UiKit.figure(text, UiKit.HEADING) if rating else UiKit.line(text, UiKit.SECONDARY)
		cell.name = "Cell_" + key
		cell.custom_minimum_size.x = int(c[2])
		cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		b.row.add_child(cell)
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
		var more := UiKit.lbl(", ".join(bits) if not bits.is_empty() else "No other stats.",
				UiKit.SECONDARY, UiKit.TEXT)
		more.name = "PlayerDetail"
		more.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var held := MarginContainer.new()
		held.add_theme_constant_override("margin_left", UiKit.Space.GUTTER)
		held.add_theme_constant_override("margin_bottom", UiKit.GAP)
		held.add_theme_constant_override("margin_top", UiKit.Space.TIGHT)
		held.add_child(more)
		v.add_child(held)
	return v
