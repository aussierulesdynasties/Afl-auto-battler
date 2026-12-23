class_name CombineScreen
extends Control
## The National Draft Combine (row 83): the day's results to browse in the draft
## room. "The day" leads with who stood out in each test, what the test says about his
## football and where he stood against the whole class (a block for every prospect,
## DraftParts.Crowd); a test's own page is the class, best first, by position or name. A
## tap on a name opens his sheet over this screen, so closing it comes back to the same
## place. Results only as Combine.gd holds them: nobody who missed testing gets a figure,
## and nothing here says who to take.

## The pieces the draft room's screens share.
const Parts := preload("res://scripts/ui/DraftParts.gd")

## Sent with a prospect's id when his row is tapped.
signal inspect(id: String)
## Sent when the screen closes.
signal closed

## How many rows a phone list shows at a time.
const PAGE := 40
## The tabs: the day, then each test.
const TABS := [["day", "The day"], ["sprint", "Sprint"], ["trial", "2 km"], ["leap", "Jump"], ["kick", "Kick"]]
## The position filters.
const ROLES := ["DEF", "MID", "RUCK", "FWD"]
## The phone column's widest width (px).
const MAX_WIDTH := 640.0
## The smallest difference between two results in each test, in its own unit.
const UNIT := {"sprint": 0.01, "trial": 1.0, "leap": 1.0, "kick": 1.0}
## Said once, wherever the results are.
const CAVEAT := "A quick time doesn't make a footballer. His junior football and our scouts' read are on his sheet: tap a name."

## The draft whose class is shown.
var draft: Draft
## The player's club code.
var club := ""
## Where the coach is, kept by the draft screen for the next visit:
## {"view", "role", "search", "shown", "scroll", "page"}.
var place := {}

## The whole class, drafted or not.
var _pool: Array = []
## Each test's ranked results.
var _ranked := {}    # test -> Combine.ranked
## Each test's results, for standings.
var _fields := {}    # test -> every result, for Combine.standing
## The page margin.
var _margin: MarginContainer
## The page's column.
var _root: VBoxContainer
## The view's content.
var _body: VBoxContainer
## The view's scroll, when it has one.
var _scroll: ScrollContainer
## The list of prospect rows.
var _rows: BoxContainer

# A PC (UI batch 5, the director's board A, "four tests across"): the window,
# not a phone column. The day's four tests side by side and the turned heads
# in a row under them; a test's class in one-line rows, two columns where there is
# room, a page at a time. Nothing scrolls.
## The day on a PC, roomiest first: the size of the best man's figure, how tall the crowd
## under him is at the least, the room between a test's parts, and the size of what each test
## tells you (0: only its own page says it). The first that ends above the window's foot is used.
const DAY_FITS := [[UiKit.HERO, 64.0, 14, UiKit.BODY], [UiKit.HERO, 44.0, 8, UiKit.BODY],
		[UiKit.HERO, 44.0, 8, UiKit.SECONDARY], [UiKit.RATING, 34.0, 6, UiKit.SECONDARY],
		[UiKit.RATING, 0.0, 3, UiKit.SECONDARY], [UiKit.RATING, 0.0, 3, 0]]
## How a test's class is ordered, said at the foot of its page.
const ORDER := {"sprint": "Fastest first", "trial": "Fastest first", "leap": "Highest first", "kick": "Best first"}
## The columns of a PC row: his place, his positions, his figure, where it stands.
const PC_COLUMNS := [26, 66, 62, 104]
## The space between the PC's two columns.
const PC_BETWEEN := 20
## A PC row at least this wide has a column for his positions beside how he plays; a narrower
## one says how he plays in their ink.
const PC_FULL_ROW := 540.0
## The least a PC row is wide (both at the standard text): a page too narrow for two such
## columns has one.
const PC_LEAN_ROW := 440.0
## What a man of one position is called when he is no special kind of it: his tag has said it.
const PLAIN_KIND := {"DEF": "Defender", "MID": "Midfielder", "RUCK": "Ruck", "FWD": "Forward"}
## True when the PC layout shows.
var _pc := false
## The size at the last fit.
var _fitted := Vector2.ZERO
## The DAY_FITS step the day uses.
var _day_fit := 0
## On a PC test page, the space the rows fill.
var _room: Control
## The room's height when its rows were last laid out.
var _laid_h := -1
## On a PC test page, the page line and its buttons.
var _pager: HBoxContainer


## Ranks the class in every test, builds the page over the club backdrop and goes back to the
## coach's place.
func _ready() -> void:
	name = "CombineScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_pool = _whole_class()
	for t in Combine.TESTS:
		var key := str(t[0])
		_ranked[key] = Combine.ranked(_pool, key, draft.seed)
		_fields[key] = (_ranked[key] as Array).map(func(r): return float(r["result"]))
	var page := ColorRect.new()
	page.color = UiKit.BG
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(page)
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(ClubBackdrop.new().setup(club))
	_margin = MarginContainer.new()
	_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_margin)
	_root = UiKit.vbox(UiKit.GAP)
	_margin.add_child(_root)
	_pc = _wide()
	_fitted = size
	resized.connect(_fit)
	_fit()
	_build()
	_return_to_place()


## The whole class, drafted or not: the day doesn't change once he's gone. A
## drafted man stays in the draft's pool as well as its picks: list him once.
func _whole_class() -> Array:
	var seen := {}
	var out := []
	for p in draft.pool + draft.picked.values():
		var id := str(p.get("id", ""))
		if not seen.has(id) and bool(p.get("projected", false)):
			seen[id] = true
			out.append(p)
	return out


## A phone column on a narrow window; on a PC, the whole window, its margins the board's.
func _fit() -> void:
	UiKit.apply_insets(_margin, UiKit.Space.ROOM)
	if size != _fitted:
		_fitted = size
		var pc := _wide()
		if pc != _pc or (pc and _view() == "day"):
			_pc = pc
			_day_fit = 0
			_build.call_deferred()
	if _pc:
		_margin.add_theme_constant_override("margin_left", UiKit.Space.COLUMN)
		_margin.add_theme_constant_override("margin_right", UiKit.Space.COLUMN)
		return
	var spare := (size.x - MAX_WIDTH) * 0.5
	if spare > 12.0:
		_margin.add_theme_constant_override("margin_left", int(spare))
		_margin.add_theme_constant_override("margin_right", int(spare))


## Scrolls back to the saved place, two frames after the build.
func _return_to_place() -> void:
	var at := int(place.get("scroll", 0))
	if at <= 0:
		return
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(_scroll):
		_scroll.scroll_vertical = at


## True when the window is roomy enough for the PC layout.
func _wide() -> bool:
	return ScreenLayout.roomy(UiKit.view_width(self), UiKit.view_height(self))


## The open view: "day" or a test key.
func _view() -> String:
	return str(place.get("view", "day"))


## The position filter, "" for all.
func _role() -> String:
	return str(place.get("role", ""))


## The name search.
func _search() -> String:
	return str(place.get("search", ""))


## How many rows the phone list shows.
func _shown() -> int:
	return int(place.get("shown", PAGE))


## Saves the scroll place, sends closed and frees the screen.
func close() -> void:
	if is_instance_valid(_scroll):
		place["scroll"] = _scroll.scroll_vertical
	closed.emit()
	queue_free()


## Builds the page: the title bar and its pages (in the bar on a PC), then the day or a test's
## class.
func _build() -> void:
	UiKit.clear(_root)
	_scroll = null
	_room = null
	_pager = null
	var tabs := _tabs()
	var bar := UiKit.top_bar("The Combine", true, tabs if _pc else null, func() -> bool:
		close()
		return true)
	_root.add_child(bar)
	if _pc:
		Parts.title_left(bar)
	else:
		_root.add_child(tabs)
	# The day scrolls in a window as low as a phone on its side: a little air under its title.
	var low := _pc and _view() == "day" and size.y < 500.0
	_root.add_theme_constant_override("separation", UiKit.Space.LOOSE if low else UiKit.GAP)
	_body = UiKit.vbox(UiKit.GAP)
	_body.name = "CombineBody"
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if _pc and _view() != "day":
		_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_root.add_child(_body)
		_test_board_pc(_view())
		return
	_scroll = UiKit.scroll(_body)
	_scroll.name = "CombineScroll"
	_root.add_child(_scroll)
	if _pc:
		# The day is sized to fit; the scroll is a last resort for a tiny window.
		_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_day_pc()
		_check_day_fit()
	elif _view() == "day":
		_day()
	else:
		_test_board(_view())


## The pages: the day, then each test; sized to their words on a PC.
func _tabs() -> HBoxContainer:
	var tabs := UiKit.hbox(0)
	tabs.name = "CombineTabs"
	for t in TABS:
		var key := str(t[0])
		var b := UiKit.tab(str(t[1]), _view() == key)
		b.name = "CombineTab_" + key
		b.custom_minimum_size.y = 44
		if _pc:
			b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var face := b.get_theme_stylebox("normal") as StyleBoxFlat
			face.content_margin_left = UiKit.Space.COLUMN
			face.content_margin_right = UiKit.Space.COLUMN
		b.pressed.connect(_open_view.bind(key), CONNECT_DEFERRED)
		tabs.add_child(b)
	return tabs


## Opens a view at its top.
func _open_view(key: String) -> void:
	place["view"] = key
	place["shown"] = PAGE
	place["page"] = 0
	place["scroll"] = 0
	_build()


# ---------------------------------------------------------------------------
# What the day and the tests are made of.
# ---------------------------------------------------------------------------
## How many tested, and that those who missed it have no results.
func _count_line() -> Label:
	var missed := Combine.untested(_pool, draft.seed).size()
	var said := "All %d prospects tested." % _pool.size()
	if missed > 0:
		said = "%d of %d prospects tested. %d missed testing, so there are no results for %s." % [
				_pool.size() - missed, _pool.size(), missed, "him" if missed == 1 else "them"]
	var count := UiKit.lbl(said, UiKit.SECONDARY, UiKit.TEXT)
	count.name = "CombineCount"
	return count


## What testing isn't.
func _caveat() -> Label:
	var note := Parts.sentence(CAVEAT, UiKit.SECONDARY, UiKit.MUTED)
	note.name = "CombineCaveat"
	return note


## A test's name, painted.
func _test_name(t: Array, node_name: String) -> Label:
	var l := UiKit.heading(str(t[1]), UiKit.SECTION_HEAD)
	l.name = node_name
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	return l


## How good a result is, from 0 (the last of the class) to 1 (the best).
func _share(key: String, value: float) -> float:
	var rows: Array = _ranked[key]
	var best := float(rows[0]["result"])
	var last := float(rows[-1]["result"])
	return 1.0 if best == last else (value - last) / (best - last)


## Everybody's result in a test as a crowd, the best lit and our own men in our colour, with
## the middle of the class said under it. On a test's own page (`ends`) the figures at its
## two ends are said too, and a position picked out there stands out in its ink. Crowds side by
## side say their middle the same way (`voice`).
func _crowd(key: String, tall: float, ends: bool, voice: Parts.Voice = null) -> VBoxContainer:
	var rows: Array = _ranked[key]
	var stand_out := []
	var rest := []
	for r in rows:
		var p: Dictionary = r["p"]
		var good := _share(key, float(r["result"]))
		if int(r["rank"]) == 1:
			stand_out.push_front([good, UiKit.TEXT])
		elif draft.drafted_by(str(p.get("id", ""))) == club:
			stand_out.append([good, UiKit.club_vivid(club)])
		elif ends and _role() != "" and str(p.get("role", "")) == _role():
			stand_out.append([good, UiKit.ROLE_COLOUR[_role()]])
		else:
			rest.append([good, Color(UiKit.MUTED, 0.5)])
	var mid := Combine.middle(rows)
	var spread := absf(float(rows[0]["result"]) - float(rows[-1]["result"]))
	var v := UiKit.vbox(UiKit.Space.HAIR)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if tall > 0.0:
		v.add_child(Parts.Crowd.new(stand_out + rest, _share(key, mid), roundi(spread / float(UNIT[key])), tall))
	var says := UiKit.hbox(UiKit.Space.CLOSE)
	says.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(says)
	if ends:
		says.add_child(UiKit.line(Combine.text(key, float(rows[-1]["result"])), UiKit.FINE, UiKit.MUTED))
	var m := Parts.same_line(voice, PackedStringArray(["The middle of the class: %s." % Combine.text(key, mid),
			"The middle: %s." % Combine.text(key, mid)]), UiKit.FINE, UiKit.MUTED)
	m.name = "CombineMiddle"
	if tall > 0.0:   # centred as the crowd over it is; with no crowd it starts where the rest does
		m.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	says.add_child(m)
	if ends:
		says.add_child(UiKit.line(Combine.text(key, float(rows[0]["result"])), UiKit.FINE, UiKit.TEXT, true))
	return v


## A row or a card that opens his sheet, his position's colour down its edge.
func _his_button(node_name: String, p: Dictionary) -> UiParts.RowButton:
	var id := str(p.get("id", ""))
	var b := UiParts.RowButton.new()
	b.name = node_name
	b.focus_mode = Control.FOCUS_NONE
	b.dress(Parts.role_ink(p))
	b.set_meta("prospect_id", id)
	b.pressed.connect(func(): inspect.emit(id))
	return b


## His name (MUTED once he is gone), with the star of the scouting list.
func _name_row(p: Dictionary) -> HBoxContainer:
	var id := str(p.get("id", ""))
	var h := UiKit.hbox(UiKit.Space.CLOSE)
	var name_l := UiKit.person_line(GameDB.player_display_name(p), UiKit.NAME, UiKit.MUTED if draft.has(id) else UiKit.TEXT)
	name_l.name = "PlayerName"
	h.add_child(name_l)
	if ScoutingList.has(GameState, id):
		h.add_child(Parts.Star.new())
	return h


## His positions in their ink and what kind of player he is, unless that only says his one
## position again; once he's gone, where he went.
func _kind_row(p: Dictionary) -> HBoxContainer:
	var h := UiKit.hbox(UiKit.Space.CLOSE)
	var tag := Ratings.role_tag(p)
	h.add_child(UiKit.line(tag, UiKit.SECONDARY, Parts.role_ink(p), true))
	var ways := _kind_ways(p)
	if ways[0] != str(PLAIN_KIND.get(tag, "")):
		h.add_child(UiKit.fit_line(ways, UiKit.SECONDARY, UiKit.MUTED))
	return h


## The line on how clear of the next man the best was, or null.
func _day_line(key: String) -> Label:
	var rows: Array = _ranked[key]
	var next_name := GameDB.player_display_name(rows[1]["p"]) if rows.size() > 1 else ""
	var line := Combine.day_line(key, rows, next_name)
	if line == "":
		return null
	var l := UiKit.lbl(line, UiKit.SECONDARY, UiKit.TEXT)
	l.name = "DayLine_" + key
	# The next man's figure keeps the word before it.
	var next := Combine.text(key, float(rows[1]["result"]))
	Parts.hold(l, ["on %s." % next, "was %s." % next])
	return l


## A prospect in the top ten of more than one test: who he is, and which tests.
func _turned_head(r: Dictionary) -> UiParts.RowButton:
	var p: Dictionary = r["p"]
	var b := _his_button("TurnedHeads_" + str(p.get("id", "")), p)
	var who := UiKit.vbox(0)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.size_flags_vertical = Control.SIZE_SHRINK_BEGIN   # names side by side on a PC stand level
	b.row.add_child(who)
	who.add_child(_name_row(p))
	who.add_child(_kind_row(p))
	who.add_child(Parts.sentence(Combine.top_ten_words(r["tests"])))
	_ignore_mouse(who)
	return b


# ---------------------------------------------------------------------------
# The day: who stood out, test by test.
# ---------------------------------------------------------------------------
## The day on a phone: how many tested, each test's best, the turned heads and a caveat.
func _day() -> void:
	_body.add_child(_count_line())
	for t in Combine.TESTS:
		_body.add_child(UiKit.spacer(UiKit.SECTION - 2 * UiKit.GAP))
		_body.add_child(_headline(t))
	var heads := Combine.all_rounders(_pool, draft.seed)
	if not heads.is_empty():
		_body.add_child(UiKit.section("Turned heads"))
		for r in heads:
			_body.add_child(_turned_head(r))
	_body.add_child(_caveat())


## One test on the day: its name (the way to all its results), what it says about his
## football, then the best man on a card: his figure, where he stood against everybody else
## and how far clear he was.
func _headline(t: Array) -> VBoxContainer:
	var key := str(t[0])
	var rows: Array = _ranked[key]
	var v := UiKit.vbox(0)
	v.name = "Headline_" + key
	var head := UiKit.section_link(str(t[1]), "All results ›", "AllResults_" + key)
	head.pressed.connect(_open_view.bind(key), CONNECT_DEFERRED)
	v.add_child(head)
	v.add_child(Parts.sentence(str(t[4]), UiKit.SECONDARY, UiKit.MUTED))
	v.add_child(UiKit.spacer(UiKit.Space.CLOSE))
	if rows.is_empty():
		v.add_child(UiKit.lbl("Nobody tested.", UiKit.SECONDARY, UiKit.TEXT))
		return v
	var p: Dictionary = rows[0]["p"]
	var b := _his_button("Prospect_" + str(p.get("id", "")), p)
	v.add_child(b)
	var who := UiKit.vbox(0)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.row.add_child(who)
	who.add_child(_name_row(p))
	who.add_child(_kind_row(p))
	b.row.add_child(_result(Combine.text(key, float(rows[0]["result"])), "Best in the class", UiKit.RATING))
	b.under(_crowd(key, 40.0, false))
	var line := _day_line(key)
	if line != null:
		b.under(line)
	_ignore_mouse(b.row)
	return v


## A figure and where it stands under it, at the right of a row.
func _result(figure: String, standing: String, fs: int) -> VBoxContainer:
	var v := UiKit.vbox(0)
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if figure != "":
		var f := UiKit.figure(figure, fs)
		f.name = "Result"
		f.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		v.add_child(f)
	var s := UiKit.line(standing, UiKit.FINE, UiKit.MUTED)
	s.name = "Standing"
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(s)
	return v


# ---------------------------------------------------------------------------
# One test: the whole class, best first.
# ---------------------------------------------------------------------------
## A test on a phone: its name and what it says, the class as a crowd, the position filters, a
## search and the rows.
func _test_board(key: String) -> void:
	var t := Combine.test(key)
	var head := UiKit.vbox(0)
	head.add_child(_test_name(t, "CombineTest"))
	head.add_child(Parts.sentence(str(t[4]), UiKit.SECONDARY, UiKit.MUTED))
	_body.add_child(head)
	if not (_ranked[key] as Array).is_empty():
		_body.add_child(_crowd(key, 44.0, true))
	_body.add_child(_places(44.0))
	_body.add_child(_name_search(key, 44.0))
	_rows = UiKit.vbox(UiKit.Space.TIGHT)
	_rows.name = "CombineRows"
	_body.add_child(_rows)
	_fill_rows(key)


## The position filters.
func _places(least: float) -> HBoxContainer:
	var filters := UiKit.hbox(UiKit.Space.TIGHT)
	filters.name = "CombineRoles"
	for role in [""] + ROLES:
		var b := Parts.place_cell("CombineRole_" + (role if role != "" else "ALL"), role, _role() == role, least)
		b.pressed.connect(func():
			place["role"] = role
			place["shown"] = PAGE
			place["page"] = 0
			place["scroll"] = 0
			_build.call_deferred())
		filters.add_child(b)
	return filters


## The name search.
func _name_search(key: String, least: float) -> LineEdit:
	var field := UiKit.search_field(_search())
	Parts.fit_search(field, PackedStringArray(["Search prospects...", "Search..."]))
	field.name = "CombineSearch"
	field.custom_minimum_size.y = least
	field.text_changed.connect(func(text: String):
		place["search"] = text
		place["shown"] = PAGE
		place["page"] = 0
		if _pc:
			_fill_pc_rows(key)
		else:
			_fill_rows(key))
	return field


## True when the prospect passes the position filter and the name search.
func _matches(p: Dictionary) -> bool:
	if _role() != "" and str(p.get("role", "")) != _role():
		return false
	var q := _search().strip_edges().to_lower()
	return q == "" or GameDB.player_display_name(p).to_lower().contains(q)


## Says no one matches, with the button that clears the filter and the search.
func _none_match(into: Control) -> void:
	var none := UiKit.lbl("No prospects match.", UiKit.BODY, UiKit.TEXT)
	none.name = "CombineNone"
	into.add_child(none)
	var clear := UiKit.btn("Clear", UiKit.BODY)
	clear.name = "CombineClear"
	clear.custom_minimum_size = Vector2(120, 44)
	clear.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	clear.pressed.connect(func():
		place["role"] = ""
		place["search"] = ""
		place["page"] = 0
		_build.call_deferred())
	into.add_child(clear)


## Fills the phone list: ranked rows then those who missed testing, with Show more, or a Clear
## button when none match.
func _fill_rows(key: String) -> void:
	UiKit.clear(_rows)
	var rows: Array = (_ranked[key] as Array).filter(func(r): return _matches(r["p"]))
	var missed: Array = Combine.untested(_pool, draft.seed).filter(func(p): return _matches(p))
	if rows.is_empty() and missed.is_empty():
		_none_match(_rows)
		return
	var total := rows.size() + missed.size()
	for i in mini(_shown(), total):
		_rows.add_child(_row(rows[i], key) if i < rows.size() else _missed_row(missed[i - rows.size()]))
	if _shown() < total:
		var more := UiKit.btn("Show more  ·  %d of %d" % [_shown(), total], UiKit.BODY)
		more.name = "CombineMore"
		more.custom_minimum_size.y = 48
		more.pressed.connect(func():
			place["shown"] = _shown() + PAGE
			_fill_rows.call_deferred(key))
		_rows.add_child(more)


## A ranked prospect: his place, who he is, his figure over where it stands, and the figure
## as a bar against the best of the class, the middle marked on it.
func _row(r: Dictionary, key: String) -> Control:
	var p: Dictionary = r["p"]
	var v := float(r["result"])
	var b := _face("Prospect_", p, str(int(r["rank"])))
	b.row.add_child(_result(Combine.text(key, v), Combine.standing(key, v, _fields[key]), UiKit.HEADING))
	b.under(UiKit.meter(_bar(key, v), Parts.role_ink(p), 4.0, _bar(key, Combine.middle(_ranked[key]))))
	_ignore_mouse(b.row)
	return b


## A prospect who did not test: no place and no figure.
func _missed_row(p: Dictionary) -> Control:
	var b := _face("Missed_", p, "")
	b.row.add_child(_result("", "Did not test", UiKit.HEADING))
	_ignore_mouse(b.row)
	return b


## How much of a row's bar a result fills: the last of the class still shows a little.
func _bar(key: String, value: float) -> float:
	return lerpf(0.05, 1.0, _share(key, value))


## The left of a phone's row: his place (its column empty when he has none, so the names line
## up), his name and what he is.
func _face(prefix: String, p: Dictionary, rank: String) -> UiParts.RowButton:
	var b := _his_button(prefix + str(p.get("id", "")), p)
	b.least = 56.0
	b.inset(UiKit.GAP, UiKit.Space.ROOM, UiKit.Space.SNUG)
	b.row.add_theme_constant_override("separation", UiKit.GAP)
	var no := UiKit.figure(rank, UiKit.HEADING, UiKit.MUTED)
	no.name = "Rank"
	no.custom_minimum_size.x = UiKit.px(24)
	no.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	no.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.row.add_child(no)
	var who := UiKit.vbox(0)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.row.add_child(who)
	who.add_child(_name_row(p))
	who.add_child(_kind_row(p))
	return b


## The ways to say how he plays, the fullest first; once he's gone, where he went. With no room
## for either, a man still there is `short`.
func _kind_ways(p: Dictionary, short := "") -> PackedStringArray:
	var id := str(p.get("id", ""))
	if not draft.has(id):
		var kind := PlayerProfile.player_type(p)
		return PackedStringArray([kind, kind.replace("midfielder", "mid"), short])
	var pick := "Pick %d" % int(draft.pick_details(id).get("pick", 0))
	var went := draft.drafted_by(id)
	if went == club:
		return PackedStringArray([pick + ", on our list", pick + ", ours", "ours"])
	return PackedStringArray([pick + ", " + GameDB.club_name(went), pick + ", " + GameDB.club_short(went), pick + ", " + went, pick])


# ---------------------------------------------------------------------------
# A PC: the board the director picked (UI batch 5, "four tests across").
# ---------------------------------------------------------------------------
## The roomiest of DAY_FITS that ends above the window's foot. The day comes up once it fits, and
## its tabs stand still meanwhile.
func _check_day_fit() -> void:
	var at := _day_fit
	_body.modulate.a = 0.0
	for f in 2:
		await get_tree().process_frame
	if not is_instance_valid(_scroll) or not _pc or _view() != "day" or _day_fit != at:
		return
	if _body.get_combined_minimum_size().y <= _scroll.size.y + 0.5 or _day_fit == DAY_FITS.size() - 1:
		_body.modulate.a = 1.0
		return
	_day_fit += 1
	UiKit.clear(_body)
	_day_pc()
	_check_day_fit()


## What a scroll bar takes of the page, where the day may need one (its last fit).
const SCROLL_W := 20.0


## The day on a PC: how many tested, the four tests side by side, the turned heads in a row and
## a caveat, in the DAY_FITS step's sizes.
func _day_pc() -> void:
	_body.add_child(_count_line())
	var fit: Array = DAY_FITS[_day_fit]
	var across: Container = UiKit.hbox(UiKit.Space.PAD)
	var best := _best_words(int(fit[0]), 4)
	if best == "":   # a narrow window at the largest text: two by two
		across.free()
		var grid := GridContainer.new()
		grid.columns = 2
		for way in ["h_separation", "v_separation"]:
			grid.add_theme_constant_override(way, UiKit.Space.PAD)
		across = grid
		best = _best_words(int(fit[0]), 2)
	across.name = "CombineDay"
	across.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(across)
	var voice := Parts.Voice.new()
	var said := []
	for t in Combine.TESTS:
		var panel := _test_pc(t, fit, best, voice)
		across.add_child(panel)
		if int(fit[3]) > 0:
			said.append(panel.find_child("TestSays", true, false))
	for l: Label in said:
		l.resized.connect(_level.bind(said))
	var heads := Combine.all_rounders(_pool, draft.seed)
	if not heads.is_empty():
		var title := UiKit.section("Turned heads")
		title.name = "TurnedHeadsTitle"
		_body.add_child(title)
		var three := UiKit.hbox(UiKit.Space.PAD)
		three.name = "TurnedHeads"
		_body.add_child(three)
		for r in heads:
			three.add_child(_turned_head(r))
		for i in range(heads.size(), 3):
			var keep := Control.new()
			keep.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			three.add_child(keep)
	_body.add_child(_caveat())


## What stands beside the best man's figure, set at `fs`, with `across` tests side by side: "Best in
## the class" where all their cards have room for it, else "Best" on every one, or "" where the
## cards have no room for that either.
func _best_words(fs: int, across: int) -> String:
	var width := func(font: Font, words: String, at: int) -> float:
		return font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(at)).x
	var page := size.x - 2.0 * UiKit.Space.COLUMN - (across - 1.0) * UiKit.Space.PAD
	if _day_fit == DAY_FITS.size() - 1:
		page -= SCROLL_W
	var figure := 0.0
	var room := page
	var share := across
	for t in Combine.TESTS:
		# A name longer than its share of the page leaves the others less.
		var name_w: float = width.call(UiKit.DISPLAY, str(t[1]), UiKit.SECTION_HEAD) + 2.0 * UiKit.Space.PAD
		if name_w > page / across:
			room -= name_w
			share -= 1
		var rows: Array = _ranked[str(t[0])]
		if not rows.is_empty():
			figure = maxf(figure, width.call(UiKit.DISPLAY, Combine.text(str(t[0]), float(rows[0]["result"])), fs))
	var card := room / share - 4.0 * UiKit.Space.PAD
	for words in ["Best in the class", "Best"]:
		if figure + UiKit.GAP + width.call(UiKit.FONT, words, UiKit.SECONDARY) <= card:
			return words
	return ""


## Gives words that stand side by side the height of the longest, so what is under them is
## level.
func _level(said: Array) -> void:
	var tall := 0.0
	for l: Label in said:
		tall = maxf(tall, l.get_minimum_size().y)
	for l: Label in said:
		if not is_equal_approx(l.custom_minimum_size.y, tall):
			l.custom_minimum_size.y = tall


## One test on the day, on its own panel: its name, what it says about his football, the best
## man, his figure and `best` beside it, everybody's result, how clear he was, and the way to
## the rest. `voice`: how the four say the middle of the class.
func _test_pc(t: Array, fit: Array, best: String, voice: Parts.Voice) -> PanelContainer:
	var key := str(t[0])
	var rows: Array = _ranked[key]
	var panel := UiKit.panel(UiKit.PANEL, UiKit.Space.PAD)
	panel.name = "Headline_" + key
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var v := UiKit.vbox(int(fit[2]))
	panel.add_child(v)
	var head := UiKit.vbox(0)
	head.add_child(_test_name(t, "TestName"))
	if int(fit[3]) > 0:
		var says := Parts.sentence(str(t[4]), int(fit[3]), UiKit.MUTED)
		says.name = "TestSays"
		head.add_child(says)
	v.add_child(head)
	if rows.is_empty():
		v.add_child(UiKit.lbl("Nobody tested.", UiKit.SECONDARY, UiKit.TEXT))
	else:
		var p: Dictionary = rows[0]["p"]
		var b := _his_button("Prospect_" + str(p.get("id", "")), p)
		var who := UiKit.vbox(0)
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.row.add_child(who)
		who.add_child(_name_row(p))
		who.add_child(_kind_row(p))
		var big := UiKit.hbox(UiKit.GAP)
		var f := UiKit.figure(Combine.text(key, float(rows[0]["result"])), int(fit[0]))
		f.name = "Result"
		big.add_child(f)
		var said := UiKit.line(best, UiKit.SECONDARY, UiKit.MUTED)
		said.name = "Standing"
		said.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		big.add_child(said)
		who.add_child(big)
		_ignore_mouse(who)
		v.add_child(b)
		v.add_child(_crowd(key, float(fit[1]), false, voice))
		var line := _day_line(key)
		if line != null:
			v.add_child(line)
	# The four panels are as tall as the tallest, so every "All results" is on one line.
	if rows.is_empty() or float(fit[1]) <= 0.0:
		var push := Control.new()
		push.size_flags_vertical = Control.SIZE_EXPAND_FILL
		v.add_child(push)
	var all := UiKit.btn("All results", UiKit.BODY)
	all.name = "AllResults_" + key
	all.custom_minimum_size.y = 40
	all.pressed.connect(_open_view.bind(key), CONNECT_DEFERRED)
	v.add_child(all)
	return panel


## One test's class: its name and what it says over the position filters and the search, the
## class as a crowd at the right, then the class in one-line rows, two columns, as many to a
## column as the window holds, a page at a time.
func _test_board_pc(key: String) -> void:
	var t := Combine.test(key)
	var head := UiKit.hbox(UiKit.Space.GUTTER)
	head.name = "CombineHead"
	_body.add_child(head)
	var left := UiKit.vbox(0)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 1.5
	head.add_child(left)
	left.add_child(_test_name(t, "CombineTest"))
	left.add_child(Parts.sentence(str(t[4]), UiKit.SECONDARY, UiKit.MUTED))
	left.add_child(UiKit.spacer(UiKit.GAP))
	var filters := _places(40.0)
	for b in filters.get_children():
		(b as Control).size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		(b as Control).custom_minimum_size.x = 58
	filters.add_child(UiKit.spacer(0))
	filters.add_child(_name_search(key, 40.0))
	left.add_child(filters)
	if not (_ranked[key] as Array).is_empty():
		head.add_child(_crowd(key, 48.0, true))
	# The rows' room is whatever the page leaves; the rows never set its
	# height, so filling it again on a resize can't move it.
	_room = Control.new()
	_room.name = "CombineRoom"
	_room.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_room.clip_contents = true
	_room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(_room)
	_rows = UiKit.hbox(PC_BETWEEN)
	_rows.name = "CombineRows"
	_rows.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_room.add_child(_rows)
	_pager = UiKit.hbox(UiKit.GAP)
	_pager.name = "CombinePager"
	_pager.custom_minimum_size.y = Parts.PAGER
	_body.add_child(_pager)
	_laid_h = -1
	var room := _room
	room.resized.connect(func():
		if is_instance_valid(room) and int(room.size.y) > 0 and int(room.size.y) != _laid_h:
			_laid_h = int(room.size.y)
			_fill_pc_rows(key))


## Fills the PC test page: as many rows as the room holds in two columns (one where they would
## be too narrow), a page at a time, with the order, the range shown and the buttons that turn
## the page.
func _fill_pc_rows(key: String) -> void:
	if not is_instance_valid(_room) or not is_instance_valid(_rows):
		return
	for box in [_rows, _pager]:
		for c in (box as Control).get_children():
			box.remove_child(c)
			c.queue_free()
	var rows: Array = (_ranked[key] as Array).filter(func(r): return _matches(r["p"]))
	var missed: Array = Combine.untested(_pool, draft.seed).filter(func(p): return _matches(p))
	var total := rows.size() + missed.size()
	if total == 0:
		var v := UiKit.vbox(UiKit.Space.ROOM)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_rows.add_child(v)
		_none_match(v)
		return
	_kinds = Parts.Voice.new()
	_went = Parts.Voice.new()
	var per := maxi(1, int(_room.size.y / Parts.row_h()))
	var half := (_room.size.x - PC_BETWEEN) * 0.5
	var columns := 2 if half >= PC_LEAN_ROW * UiKit.text_scale else 1
	var full := (half if columns == 2 else _room.size.x) >= PC_FULL_ROW * UiKit.text_scale
	var per_page := per * columns
	var pages := ceili(float(total) / float(per_page))
	var page := clampi(int(place.get("page", 0)), 0, pages - 1)
	place["page"] = page
	var first := page * per_page
	var last := mini(total, first + per_page)
	for c in columns:
		var col := UiKit.vbox(0)
		col.name = "CombineColumn_%d" % c
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_rows.add_child(col)
		for i in range(first + c * per, mini(last, first + (c + 1) * per)):
			col.add_child(_line_row(rows[i]["p"], key, rows[i], full) if i < rows.size()
					else _line_row(missed[i - rows.size()], key, {}, full))
	var info := UiKit.line("%s  ·  %d-%d of %d" % [ORDER.get(key, "Best first"), first + 1, last, total],
			UiKit.SECONDARY, UiKit.MUTED)
	info.name = "CombinePageInfo"
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_pager.add_child(info)
	if page > 0:
		_pager.add_child(_page_button("CombinePrev", "Previous", key, page - 1))
	if last < total:
		_pager.add_child(_page_button("CombineNext", "Next %d" % mini(per_page, total - last), key, page + 1))


## How a PC page's rows agree on how much they say of how a man plays, and of where one went.
var _kinds: Parts.Voice
var _went: Parts.Voice


## A button that turns to page `to`.
func _page_button(node_name: String, text: String, key: String, to: int) -> Button:
	var b := Parts.turn(text, node_name)
	b.pressed.connect(func():
		place["page"] = to
		_fill_pc_rows.call_deferred(key))
	return b


## One prospect on one line: his place, his name, his positions and how he plays (one word in
## its ink when the column is narrow), his figure and where it stands, over the figure as a
## bar against the best of the class. `r` is his ranked result, empty when he did not test. A
## tap anywhere on it opens his sheet.
func _line_row(p: Dictionary, key: String, r: Dictionary, full: bool) -> Button:
	var id := str(p.get("id", ""))
	var made := Parts.row_button(("Missed_" if r.is_empty() else "Prospect_") + id, func(): inspect.emit(id))
	var b: Button = made[0]
	b.set_meta("prospect_id", id)
	var tag := Ratings.role_tag(p)
	var ways := _kind_ways(p, "" if full else str(p.get("role", "")))
	b.tooltip_text = "%s, %s, %s" % [GameDB.player_display_name(p), tag, ways[0]]
	var h: HBoxContainer = made[1]
	var no := Parts.cell("" if r.is_empty() else str(int(r["rank"])), UiKit.SECONDARY, UiKit.MUTED, true, PC_COLUMNS[0], true)
	no.name = "Rank"
	h.add_child(no)
	var who := UiKit.hbox(UiKit.Space.CLOSE)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.size_flags_stretch_ratio = 1.2
	h.add_child(who)
	var name_l := UiKit.person_line(GameDB.player_display_name(p), UiKit.BODY, UiKit.MUTED if draft.has(id) else UiKit.TEXT)
	name_l.name = "PlayerName"
	name_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	who.add_child(name_l)
	if ScoutingList.has(GameState, id):
		who.add_child(Parts.Star.new())
	if full:
		h.add_child(Parts.cell(tag, UiKit.SECONDARY, Parts.role_ink(p), true, PC_COLUMNS[1]))
	var kind := Parts.same_line(_went if draft.has(id) else _kinds, ways, UiKit.SECONDARY, UiKit.MUTED if full else Parts.role_ink(p))
	kind.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(kind)
	var standing := "Did not test"
	if r.is_empty():
		h.add_child(Parts.cell("", UiKit.BODY, UiKit.TEXT, true, PC_COLUMNS[2]))   # the columns stay in line
	else:
		var v := float(r["result"])
		standing = Combine.standing(key, v, _fields[key])
		var res := Parts.cell(Combine.text(key, v), UiKit.BODY, UiKit.TEXT, true, PC_COLUMNS[2], true)
		res.name = "Result"
		h.add_child(res)
		var bar := UiKit.meter(_bar(key, v), Color(Parts.role_ink(p), 0.85), 3.0)
		b.add_child(bar)
		bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		bar.offset_top = -3.0
	var st := Parts.cell(standing, UiKit.SECONDARY, UiKit.MUTED, false, PC_COLUMNS[3], true)
	st.name = "Standing"
	h.add_child(st)
	_ignore_mouse(h)
	return b


## Lets touches pass through node and every control under it.
func _ignore_mouse(node: Control) -> void:
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		if child is Control:
			_ignore_mouse(child)
