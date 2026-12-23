extends Control
## The scouting list (row 130, ScoutingList), reached from My list: the prospects your scouts
## watch every week, and the rest of the coming class to add from, in your recruiters' order.
## Each has your recruiters' read of him (OVR and POT ranges) and the draft-fit marks your
## coach's archetypes put on him (DraftFit). A listed one also has that read drawn on a line,
## where it stood when he went on faint behind it, so a look says how far it has closed in.
## Facts only: no order of preference beyond the recruiters' own ranking. A phone scrolls one
## page (two side by side when it lies flat); a PC has the list's eight places beside the
## class as a table whose pages turn, or one of the two at a time where larger text leaves a
## small one no room for both.

## The pieces the draft room's screens share.
const Parts := preload("res://scripts/ui/DraftParts.gd")
## The list whose pages turn.
const PagedRows := preload("res://scripts/ui/PagedRows.gd")
## The most a phone's page is wide (px), so a tablet's rows stay one glance across.
const PAGE_W := 640.0
## How wide the list is on a PC, and on a small one (px).
const LIST_W := 556.0
const LIST_SMALL_W := 484.0
## How wide his read is on half a small PC's page (px).
const HALF_READ_W := 152
## A PC narrower than this (in units) is a small one.
const SMALL_W := 1100.0
## The room between two places of the list on a PC.
const PLACE_GAP := UiKit.Space.TIGHT
## A place this tall has room for a third line.
const PLACE_TALL := 62
## The least a place is tall: two lines.
const PLACE_LEAST := 40
## A row of the class on a wide PC (px), its button as tall as a small one's whole row.
const ROW_TALL := 35.0
## The table's columns: his rank, his positions, his age, a rating, the button.
const RANK_W := 34
const TAG_W := 62
const AGE_W := 26
const READ_W := 54
const ACT_W := 58

## The page's margins.
var _margin: MarginContainer
## The page's column, rebuilt by _build.
var _root: VBoxContainer
## The layout the page was last built for (_shape).
var _built := ""
## The class, in your recruiters' order.
var _class: Array = []
## Your recruiters' read of each prospect, by id (GameState.prospect_reads).
var _reads := {}
## The draft-fit marks, by id (DraftFit.marks).
var _fit := {}
## The lowest OVR the lines are drawn from, the same for everyone on the list.
var _low := 40.0
## The list's part of the page and the class's, each under its heading.
var _mine: VBoxContainer
var _rest: VBoxContainer
## The scroll the class is in on a phone (null on a PC).
var _scroll: ScrollContainer
## On a PC, the class table's rows, the room they fill, and the line that turns its pages.
var _rows: VBoxContainer
var _room: Control
var _pager: HBoxContainer
## The class table's page.
var _page := 0
## How wide the class's ranks are, the widest of them (_build).
var _rank_wide := 0.0
## Where a PC shows one part at a time (_one_part): the part up ("list" or "class"), and how
## many of the list's places are taken, in the title bar.
var _part := "list"
var _count: HBoxContainer


## Builds the screen over the club's backdrop and rebuilds it when the window takes another
## shape; with no club it goes to the main menu.
func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if GameState.my_club == "":
		Router.replace("main")
		return
	WeekChecklist.mark(GameState, "superdraft")
	add_child(ClubBackdrop.new().setup(GameState.my_club))
	_margin = MarginContainer.new()
	_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_margin)
	_root = UiKit.vbox(UiKit.GAP)
	_margin.add_child(_root)
	get_viewport().size_changed.connect(func():
		if not is_inside_tree() or UiKit.keyboard_resize(self):
			return
		if _shape() != _built:
			_build()
		elif _on_pc() and is_instance_valid(_mine):
			_fill_mine())
	_build()


## The layout for the window: "pc", "small" (a small PC), "wide" (a phone lying flat) or "tall".
func _shape() -> String:
	var w := UiKit.view_width(self)
	var h := UiKit.view_height(self)
	if ScreenLayout.roomy(w, h) and h >= 500.0:
		return "small" if w < SMALL_W else "pc"
	return "wide" if w >= 760.0 else "tall"


## Whether the page is a PC's.
func _on_pc() -> bool:
	return _built == "pc" or _built == "small"


## Whether a PC's page shows the list and the class one at a time: a small one with its text
## set larger, where side by side neither has room for a man's name.
func _one_part() -> bool:
	return _built == "small" and UiKit.text_scale > 1.0


## Whether a phone's cards have little width for their words: the largest text, upright or with
## the two parts side by side. His rank goes with his age, and his plates one over the other.
func _tight() -> bool:
	return UiParts.one_column() or (_built == "wide" and UiKit.text_scale > 1.2)


## How tall a row of the class is on a PC.
func _row_h() -> float:
	return maxf(ROW_TALL if _built == "pc" else Parts.ROW, Parts.row_h())


## Fills the page with the scouting list and the next draft class (or a line saying that class
## is not out yet), keeping scroll places.
func _build() -> void:
	var places := UiKit.scroll_places(_root)
	UiKit.clear(_root)
	_built = _shape()
	_scroll = null
	_room = null
	UiKit.apply_insets(_margin, UiKit.Space.ROOM)
	_root.add_theme_constant_override("separation", UiKit.GAP if _on_pc() else UiKit.Space.LOOSE)
	var side := float(UiKit.Space.COLUMN) if _on_pc() else (UiKit.view_width(self) - PAGE_W) / 2.0
	if _on_pc() or (_built == "tall" and side > UiKit.Space.ROOM):
		_margin.add_theme_constant_override("margin_left", int(side))
		_margin.add_theme_constant_override("margin_right", int(side))
	_class = ScoutingList.pool(GameState).duplicate()
	var right: Control = null
	if _on_pc() and not _class.is_empty() and _one_part():
		right = _part_switch()
	var bar := UiKit.top_bar("Scouting list", true, right)
	_root.add_child(bar)
	if _on_pc():
		Parts.title_left(bar)
	if _class.is_empty():
		_root.add_child(_not_out())
		return
	_reads = GameState.prospect_reads(_class)
	_fit = DraftFit.marks(_class, GameState.coach_arch.get("held", {}), GameState.my_club,
			GameState.prospect_read_seed(), GameState.recruiting_uncertainty_mult())
	_class.sort_custom(func(a, b): return _rank(a) < _rank(b))
	_rank_wide = _widest_rank()
	_mine = UiKit.vbox(UiKit.GAP)
	_mine.name = "ScoutListed"
	_rest = UiKit.vbox(UiKit.GAP)
	_rest.name = "ScoutClass"
	var body: BoxContainer = UiKit.vbox(UiKit.SECTION) if _built == "tall" else UiKit.hbox(UiKit.Space.PAD if _on_pc() else UiKit.Space.WIDE)
	body.name = "ScoutBody"
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if _on_pc():
		_root.add_child(body)
		for part in [_mine, _rest]:
			var panel := UiKit.panel(UiKit.PANEL, UiKit.Space.ROOM)
			panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
			panel.add_child(part)
			body.add_child(panel)
			if part == _mine and not _one_part():
				panel.custom_minimum_size.x = LIST_SMALL_W if _built == "small" else LIST_W
			else:
				panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_fill_mine()
		_class_table()
		if _one_part():
			_show_part()
		return
	if _built == "wide":
		_root.add_child(body)
		for part in [_mine, _rest]:
			body.add_child(_scrolling(part))
	else:
		body.add_child(_mine)
		body.add_child(_rest)
		_root.add_child(_scrolling(body))
	_scroll.name = "ScoutScroll"
	_fill_mine()
	_rest.add_child(UiKit.section_row("The class", "by your recruiters' ranking"))
	for p in _class:
		if not ScoutingList.has(GameState, str(p["id"])):
			_rest.add_child(_class_card(p))
	UiKit.restore_places(_root, places)


## Where a PC shows one part at a time: how many places are taken, and the two parts to turn
## between.
func _part_switch() -> HBoxContainer:
	var h := UiKit.hbox(UiKit.Space.GUTTER)
	_count = UiKit.hbox(UiKit.GAP)
	_count.name = "ScoutCount"
	h.add_child(_count)
	h.add_child(UiKit.segmented("ScoutPart", [["list", "On your list"], ["class", "The class"]], _part,
			func(key: String) -> void:
		_part = key
		_show_part()))
	return h


## Shows the part that is up and puts the other away.
func _show_part() -> void:
	(_mine.get_parent() as Control).visible = _part == "list"
	(_rest.get_parent() as Control).visible = _part == "class"


## How wide the ranks' column is: its usual width, or the widest rank's, so every name starts on
## one line.
func _widest_rank() -> float:
	var w := float(UiKit.px(RANK_W))
	var fs := UiKit.px(UiKit.SECONDARY if _on_pc() else UiKit.BODY)
	for p in _class:
		w = maxf(w, ceilf(UiKit.BOLD.get_string_size(PreSeason.ordinal(_rank(p)), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x))
	return w


## `what` in a scroll of its own that fills the room it is given; the last one made is where
## the class is.
func _scrolling(what: Control) -> ScrollContainer:
	_scroll = UiKit.scroll(what)
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return _scroll


## The list's use and its room, in one sentence.
func _intro() -> Label:
	var l := UiKit.lbl("Your scouts watch every player on this list each week, so their read of him narrows faster. Room for %d."
			% ScoutingList.LIMIT, UiKit.SECONDARY, UiKit.TEXT)
	l.name = "ScoutIntro"
	Parts.hold(l, ["Room for %d." % ScoutingList.LIMIT])
	return l


## The page between a National Draft being due and done: no class to watch yet.
func _not_out() -> Control:
	var card := UiKit.card(UiKit.AUTO_COLOUR, UiKit.Space.PAD)
	var v := UiKit.vbox(UiKit.Space.ROOM)
	card.add_child(v)
	v.add_child(_places(0))
	var none := Parts.sentence("The next draft class is not out yet. It opens once this year's National Draft is done.",
			UiKit.BODY)
	none.name = "ScoutNoClass"
	v.add_child(none)
	if _on_pc():
		card.custom_minimum_size.x = LIST_W
		card.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return card


## Where your recruiters rank him in the class.
func _rank(p: Dictionary) -> int:
	return int((_reads.get(str(p["id"]), {}) as Dictionary).get("rank", 0))


## The list's places as stars: `n` of them taken.
func _places(n: int) -> HBoxContainer:
	var h := UiKit.hbox(UiKit.Space.HAIR)
	h.name = "ListPlaces"
	h.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for i in ScoutingList.LIMIT:
		h.add_child(Parts.Star.new(i < n, UiKit.TEXT if i < n else UiKit.MUTED))
	return h


## Fills the list's part: its heading with the places taken, then everyone on it.
func _fill_mine() -> void:
	UiKit.clear(_mine)
	var listed := ScoutingList.rows(GameState)
	_low = 100.0
	for r in listed:
		for read in [r["entry"].get("first", {}), _reads.get(str(r["entry"]["id"]), {})]:
			_low = minf(_low, float((read.get("overall", [100, 100]) as Array)[0]))
	_low = maxf(0.0, floorf(_low / 10.0) * 10.0 - 5.0)
	var full := listed.size() >= ScoutingList.LIMIT
	var taken := "%d of %d" % [listed.size(), ScoutingList.LIMIT]
	var told := taken + (", list full" if full and _on_pc() else "")
	if _one_part():
		UiKit.clear(_count)
		_count.add_child(UiKit.line(told, UiKit.SECONDARY, UiKit.TEXT))
		_count.add_child(_places(listed.size()))
	else:
		var head := UiKit.section_row("On your list", told, taken)
		(head.get_child(head.get_child_count() - 1) as Container).add_child(_places(listed.size()))
		_mine.add_child(head)
	if _one_part():
		_list_page(listed)
		return
	_mine.add_child(_intro())
	if _on_pc():
		_list_places(listed)
		return
	if listed.is_empty():
		_mine.add_child(_nobody())
	for r in listed:
		_mine.add_child(_listed_card(r["p"], r["entry"]))


## What an empty list says.
func _nobody() -> Label:
	var empty := Parts.sentence("Nobody yet. Add a prospect from the class.", UiKit.BODY)
	empty.name = "ScoutListEmpty"
	return empty


## Puts a prospect on the list or takes him off, and brings the page up to date around him.
## Adding one on a phone makes the list over the class taller: the page moves with it, so the
## next man of the class comes up under the thumb.
func _change(id: String, adding: bool) -> void:
	var was_full := ScoutingList.full(GameState)
	if adding:
		ScoutingList.add(GameState, id)
	else:
		ScoutingList.remove(GameState, id)
	if _on_pc():
		_fill_mine()
		_fill_table()
		return
	var at := _scroll.scroll_vertical
	var tall := _mine.size.y
	var follow := func() -> void:
		if adding and _built == "tall":
			_scroll.scroll_vertical = at + roundi(_mine.size.y - tall)
	_mine.resized.connect(follow)
	_fill_mine()
	var gone := _rest.find_child("ClassRow_" + id, false, false)
	if gone != null:
		UiKit.drop(gone)
	if not adding:
		var spot := 1   # after the heading
		for p in _class:
			if str(p["id"]) == id:
				var card := _class_card(p)
				_rest.add_child(card)
				_rest.move_child(card, spot)
				break
			if not ScoutingList.has(GameState, str(p["id"])):
				spot += 1
	if ScoutingList.full(GameState) != was_full:
		for card in _rest.get_children():
			if card.has_meta("add"):
				_paint_add(card.get_meta("add"))
	for i in 3:
		await get_tree().process_frame
	if is_instance_valid(_mine):
		_mine.resized.disconnect(follow)


## The button that puts a prospect on the list or takes him off.
func _act(id: String, adding: bool) -> Button:
	var b := UiKit.btn("Add" if adding else "Remove", UiKit.BODY)
	b.name = ("ClassAdd_" if adding else "ScoutRemove_") + id
	b.custom_minimum_size = Vector2(56 if adding else 82, 44)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(_change.bind(id, adding), CONNECT_DEFERRED)
	if adding:
		_paint_add(b)
	return b


## An Add button as the list leaves it: live, or saying the list is full.
func _paint_add(b: Button) -> void:
	var full := ScoutingList.full(GameState)
	b.disabled = full
	b.tooltip_text = "List full" if full else ""
	if not _on_pc():
		b.text = "List full" if full else "Add"
		UiKit.set_font_size(b, UiKit.SECONDARY if full else UiKit.BODY)


## His read on `key` ("overall", "potential") in words.
func _range(id: String, key: String) -> String:
	return DraftScouting.range_text((_reads.get(id, {}) as Dictionary).get(key, [0, 0]))


## A prospect's card: his position's colour down its edge, and `pad` of room round its words, or
## `sides` of it at the left and the right.
func _card(p: Dictionary, node_name: String, pad: int, sides := 0) -> PanelContainer:
	var card := UiKit.card(Parts.role_ink(p), pad)
	card.name = node_name
	if sides > pad:
		var box := card.get_theme_stylebox("panel")
		box.content_margin_left += sides - pad
		box.content_margin_right = sides
	return card


## Who he is: his name, then his positions and as many of `facts` as fit, and with `like` the
## player he plays like.
func _who(p: Dictionary, facts: PackedStringArray, like := true, fs := UiKit.NAME) -> VBoxContainer:
	var v := UiKit.vbox(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var top := UiKit.hbox(UiKit.Space.CLOSE)
	v.add_child(top)
	var name_l := UiKit.person_line(GameDB.player_display_name(p), fs)
	name_l.name = "PlayerName"
	top.add_child(name_l)
	var kind := UiKit.hbox(UiKit.Space.CLOSE)
	v.add_child(kind)
	var tag := UiKit.line(Ratings.role_tag(p), UiKit.SECONDARY, Parts.role_ink(p), true)
	tag.name = "Positions"
	kind.add_child(tag)
	kind.add_child(UiKit.facts_line(facts, UiKit.SECONDARY, UiKit.TEXT))
	if like and PlaysLike.line(p) != "":
		v.add_child(_like(p))
	return v


## The real player he plays like at his best (director 2026-11-12) on a line of his own, that
## player's name as short as the room asks.
func _like(p: Dictionary) -> Label:
	var said := PlaysLike.line(p)
	var ways := PackedStringArray([said])
	var from := said.find(": ") + 2
	if from > 1:
		for form in UiKit.name_forms(said.substr(from)):
			ways.append(said.left(from) + str(form))
	var l := UiKit.fit_line(ways, UiKit.SECONDARY, UiKit.TEXT)
	l.name = "PlaysLike_" + str(p["id"])
	return l


## "18 yo".
func _age(p: Dictionary) -> String:
	return "%d yo" % int(float(p.get("age", 18.0)))


## A line for each draft-fit mark on him, in your club's colour: it is about your club.
func _marks(into: VBoxContainer, id: String) -> void:
	var ink := Parts.fit_colour(GameState.my_club)
	for m in _fit.get(id, []):
		var mark := UiKit.lbl(str(m.get("text", "")), UiKit.SECONDARY, ink, true)
		Parts.hold(mark, [Parts.tail(mark.text)])
		into.add_child(UiParts.point(mark, ink))


## How his read has moved since he went on the list, or that it has not.
func _moved(id: String, entry: Dictionary) -> String:
	var said := ScoutingList.change_text(entry, _reads.get(id, {}))
	return said if said != "" else ScoutingList.listed_when(entry) + ": the read has not moved yet"


## How his read has moved in a paragraph's words: each figure stays on one line with its name,
## and "moved yet" together while it has not.
func _moved_words(id: String, entry: Dictionary) -> Label:
	var moved := ScoutingList.change_text(entry, _reads.get(id, {}))
	var l := UiKit.lbl(_moved(id, entry), UiKit.SECONDARY, UiKit.TEXT if moved != "" else UiKit.MUTED)
	l.name = "ScoutChange_" + id
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Parts.hold(l, Array(moved.get_slice(": ", 1).split(", ")) if moved != "" else [Parts.tail(l.text)])
	return l


## A listed prospect on a phone: who he is and the read of him on two plates, that read drawn
## with where it stood when he went on, how far it has moved in words beside the button that
## takes him off, and his fit marks.
func _listed_card(p: Dictionary, entry: Dictionary) -> PanelContainer:
	var id := str(p["id"])
	# With no rank before them the class's names stand at their card's edge: so do these.
	var card := _card(p, "ScoutRow_" + id, UiKit.Space.CLOSE if _tight() else UiKit.GAP)
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	card.add_child(v)
	var top := UiKit.hbox(UiKit.GAP)
	v.add_child(top)
	top.add_child(_who(p, PackedStringArray([_age(p), "Ranked " + PreSeason.ordinal(_rank(p))])))
	top.add_child(Parts.read_plates(_range(id, "overall"), _range(id, "potential"), _tight()))
	v.add_child(_drawn(id, entry))
	var foot := UiKit.hbox(UiKit.GAP)
	v.add_child(foot)
	foot.add_child(_moved_words(id, entry))
	foot.add_child(_act(id, false))
	_marks(v, id)
	return card


## His read drawn: where it is now and where it was when he went on the list.
func _drawn(id: String, entry: Dictionary) -> Reads:
	var now: Dictionary = _reads.get(id, {})
	var first: Dictionary = entry.get("first", {})
	return Reads.new([now.get("overall", [0, 0]), now.get("potential", [0, 0])],
			[first.get("overall", [0, 0]), first.get("potential", [0, 0])], _low)


## A prospect of the class on a phone: his rank, who he is, the read of him on two plates, the
## button that puts him on the list, and his fit marks.
func _class_card(p: Dictionary) -> PanelContainer:
	var id := str(p["id"])
	var tight := _tight()
	var card := _card(p, "ClassRow_" + id, UiKit.Space.CLOSE)
	var v := UiKit.vbox(UiKit.Space.TIGHT)
	card.add_child(v)
	# The narrowest phone's name and facts need the air between the parts.
	var narrow := UiKit.view_width(self) < 380.0
	var h := UiKit.hbox(UiKit.Space.TIGHT if narrow else UiKit.Space.CLOSE)
	v.add_child(h)
	var rank := PreSeason.ordinal(_rank(p))
	if not tight:
		var no := UiKit.line(rank, UiKit.BODY, UiKit.TEXT, true)
		no.name = "Rank"
		no.custom_minimum_size.x = _rank_wide
		no.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(no)
	h.add_child(_who(p, PackedStringArray([rank, _age(p)] if tight else [_age(p)]), false))
	h.add_child(Parts.read_plates(_range(id, "overall"), _range(id, "potential"), tight))
	var b := _act(id, true)
	b.custom_minimum_size.x = 48 if narrow else 52
	h.add_child(b)
	card.set_meta("add", b)
	# The player he plays like has the card's whole width, under his name.
	if PlaysLike.line(p) != "":
		var in_line := UiKit.hbox(UiKit.Space.CLOSE)
		if not tight:
			var lead := Control.new()
			lead.custom_minimum_size.x = _rank_wide
			in_line.add_child(lead)
		in_line.add_child(_like(p))
		v.add_child(in_line)
	_marks(v, id)
	return card


# ---------------------------------------------------------------------------
# PC: the list's eight places down the left, as tall as the window leaves them, and the class
# as a table whose pages turn. Nothing scrolls.
# ---------------------------------------------------------------------------
## The list's places on a PC: everyone on it, then the ones still free. Where the window has no
## room for all eight they turn pages, and the free ones are left out.
func _list_places(listed: Array) -> void:
	var rows := PagedRows.new()
	rows.name = "ListRows"
	rows.gap = PLACE_GAP
	rows.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_mine.add_child(rows)
	var pager := UiKit.hbox(UiKit.GAP)
	pager.name = "ListPager"
	pager.hide()
	_mine.add_child(pager)
	var push := Control.new()
	push.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var back := Parts.turn("Previous", "ListPrev")
	back.pressed.connect(rows.prev_page)
	var more := Parts.turn("Next", "ListNext")
	more.pressed.connect(rows.next_page)
	for c in [push, back, more]:
		pager.add_child(c)
	rows.paged.connect(func():
		back.visible = rows.can_prev()
		more.visible = rows.can_next()
		pager.visible = back.visible or more.visible)
	var fill := func() -> void:
		var tall := floorf((rows.size.y - PLACE_GAP * (ScoutingList.LIMIT - 1)) / ScoutingList.LIMIT)
		if pager.visible or tall == float(rows.get_meta("tall", -1.0)) or rows.size.y <= 0.0:
			return
		rows.set_meta("tall", tall)
		for c in rows.get_children():
			rows.remove_child(c)
			c.queue_free()
		var all := tall >= UiKit.px(PLACE_LEAST)
		for r in listed:
			var row := _listed_line(r["p"], r["entry"], tall >= UiKit.px(PLACE_TALL))
			row.custom_minimum_size.y = tall if all else 0.0
			rows.add_child(row)
		for i in range(listed.size(), ScoutingList.LIMIT if all else mini(1, ScoutingList.LIMIT)):
			var free := _free_place(_nobody() if i == 0 else null)
			free.custom_minimum_size.y = tall if all else 0.0
			rows.add_child(free)
		rows.repage()
	rows.resized.connect(fill)
	fill.call()


## The list with a small PC's page to itself: its eight places two by two, the free ones among
## them, over what the list is for.
func _list_page(listed: Array) -> void:
	var grid := GridContainer.new()
	grid.name = "ListRows"
	grid.columns = 2
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", UiKit.GAP)
	grid.add_theme_constant_override("v_separation", PLACE_GAP)
	_mine.add_child(grid)
	for i in ScoutingList.LIMIT:
		var place: PanelContainer
		if i < listed.size():
			place = _listed_half(listed[i]["p"], listed[i]["entry"])
		else:
			place = _free_place(_nobody() if i == 0 else null)
		place.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		place.size_flags_vertical = Control.SIZE_EXPAND_FILL
		grid.add_child(place)
	_mine.add_child(_intro())


## A place on the list still free: a hollow star (and `says`, on an empty list).
func _free_place(says: Label) -> PanelContainer:
	var p := PanelContainer.new()
	p.name = "FreePlace"
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", UiKit.card_box(Color.TRANSPARENT, UiKit.Space.PAD, Color(UiKit.PANEL_ALT, 0.45)))
	var h := UiKit.hbox(UiKit.Space.PAD)
	p.add_child(h)
	h.add_child(Parts.Star.new(false, UiKit.MUTED))
	if says != null:
		says.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		says.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(says)
	return p


## A listed prospect on a PC: who he is, his read in figures either side of its line, how far
## it has moved, and the button that takes him off. Who he plays like is a `third` line under
## him; with no room for it it is in the row's tip, as what suits your coach is.
func _listed_line(p: Dictionary, entry: Dictionary, third: bool) -> PanelContainer:
	var id := str(p["id"])
	var usual := _built == "pc" and UiKit.text_scale <= 1.0
	var card := _card(p, "ScoutRow_" + id, UiKit.Space.TIGHT, UiKit.GAP if usual else 0)
	card.tooltip_text = _tip(p, entry)
	var h := UiKit.hbox(UiKit.Space.PAD if usual else UiKit.GAP)
	card.add_child(h)
	var rank := PreSeason.ordinal(_rank(p))
	var who := _who(p, PackedStringArray([_age(p), "Ranked " + rank] if usual else [rank, _age(p)]), third, UiKit.BODY)
	h.add_child(who)
	var suits := _suits(id)
	if suits != null:
		who.get_child(0).add_child(suits)
	var read := UiKit.vbox(UiKit.Space.HAIR)
	# Narrower as the text grows on a wide PC, for his second line to keep all it says.
	read.custom_minimum_size.x = UiKit.px(228 if usual else (200 if _built == "pc" else 214))
	read.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(read)
	read.add_child(_read_line(id, entry))
	if third:
		read.add_child(_moved_words(id, entry))
	else:
		var moved := ScoutingList.change_text(entry, _reads.get(id, {}))
		var said := UiKit.fit_line(PackedStringArray([_moved(id, entry),
				moved.get_slice(": ", 1) if moved != "" else ScoutingList.listed_when(entry)]),
				UiKit.SECONDARY, UiKit.TEXT if moved != "" else UiKit.MUTED)
		said.name = "ScoutChange_" + id
		read.add_child(said)
	var off := _act(id, false)
	off.custom_minimum_size = Vector2(76, 32)
	h.add_child(off)
	return card


## A listed prospect on half a small PC's page: who he is beside his read and the player he
## plays like, over how far that read has moved and the button that takes him off.
func _listed_half(p: Dictionary, entry: Dictionary) -> PanelContainer:
	var id := str(p["id"])
	var card := _card(p, "ScoutRow_" + id, UiKit.Space.SLIM, UiKit.GAP)
	card.tooltip_text = _tip(p, entry)
	var v := UiKit.vbox(UiKit.Space.HAIR)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(v)
	var top := UiKit.hbox(UiKit.GAP)
	v.add_child(top)
	var who := _who(p, PackedStringArray([_age(p), "Ranked " + PreSeason.ordinal(_rank(p))]), false, UiKit.BODY)
	top.add_child(who)
	var suits := _suits(id)
	if suits != null:
		who.get_child(0).add_child(suits)
	var read := UiKit.vbox(UiKit.Space.HAIR)
	read.custom_minimum_size.x = UiKit.px(HALF_READ_W)
	top.add_child(read)
	read.add_child(_read_line(id, entry))
	if PlaysLike.line(p) != "":
		read.add_child(_like(p))
	var foot := UiKit.hbox(UiKit.GAP)
	v.add_child(foot)
	foot.add_child(_moved_words(id, entry))
	var off := _act(id, false)
	off.custom_minimum_size = Vector2(76, 32)
	foot.add_child(off)
	return card


## His read in figures either side of its line, OVR first.
func _read_line(id: String, entry: Dictionary) -> HBoxContainer:
	var line := UiKit.hbox(UiKit.Space.CLOSE)
	line.add_child(UiKit.figure(_range(id, "overall"), UiKit.NAME))
	line.add_child(_drawn(id, entry))
	line.add_child(UiKit.figure(_range(id, "potential"), UiKit.NAME))
	return line


## All there is to say of a prospect, for a PC row's tip.
func _tip(p: Dictionary, entry := {}) -> String:
	var id := str(p["id"])
	var said := PackedStringArray(["%s, %s, %s" % [GameDB.player_display_name(p),
			str(UiKit.ROLE_LABEL.get(str(p.get("role", "")), str(p.get("role", "")))), _age(p)]])
	if PlaysLike.line(p) != "":
		said.append(PlaysLike.line(p))
	if not entry.is_empty():
		said.append(_moved(id, entry))
	for m in _fit.get(id, []):
		said.append(str(m.get("text", "")))
	return "\n".join(said)


## "Suits us" in your club's colour for a prospect with a fit mark, as on the draft board (what
## the mark says is in the row's tip), or null.
func _suits(id: String) -> Label:
	if (_fit.get(id, []) as Array).is_empty():
		return null
	var l := UiKit.line("Suits us", UiKit.SECONDARY, Parts.fit_colour(GameState.my_club), true)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l


## The class on a PC: its heading, the table's captions, and the room its rows fill over the
## line that turns the pages.
func _class_table() -> void:
	if not _one_part():
		_rest.add_child(UiKit.section_row("The class", "by your recruiters' ranking"))
	var table := UiKit.vbox(UiKit.Space.HAIR)
	table.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_rest.add_child(table)
	var caps := UiKit.hbox(UiKit.GAP)
	caps.name = "ClassCaptions"
	table.add_child(caps)
	var lead := Control.new()
	lead.custom_minimum_size.x = _rank_wide + UiKit.px(TAG_W) + UiKit.GAP
	caps.add_child(lead)
	var over_name := Control.new()
	over_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caps.add_child(over_name)
	if _whole_table():
		caps.add_child(Parts.cell("Age", UiKit.FINE, UiKit.MUTED, false, AGE_W, true))
		var like := UiKit.line("Plays like", UiKit.FINE, UiKit.MUTED)
		like.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		like.size_flags_stretch_ratio = 0.8
		caps.add_child(like)
	for word in ["OVR", "POT"]:
		caps.add_child(Parts.cell(word, UiKit.FINE, UiKit.MUTED, false, READ_W, true))
	caps.add_child(Parts.cell("", UiKit.FINE, UiKit.MUTED, false, ACT_W))
	_room = Control.new()
	_room.name = "ClassRoom"
	_room.clip_contents = true
	_room.size_flags_vertical = Control.SIZE_EXPAND_FILL
	table.add_child(_room)
	_rows = UiKit.vbox(0)
	_rows.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_room.add_child(_rows)
	_pager = UiKit.hbox(UiKit.GAP)
	_pager.name = "ClassPager"
	_pager.custom_minimum_size.y = Parts.PAGER
	_rest.add_child(_pager)
	_room.resized.connect(_fill_table)
	_fill_table()


## Whether the table has columns for a man's age and the player he plays like.
func _whole_table() -> bool:
	return _built == "pc" or _one_part()


## The table's page: as many of the class as the room holds, and the line under them.
func _fill_table() -> void:
	if not is_instance_valid(_room) or _room.size.y <= 0.0:
		return
	for box in [_rows, _pager]:
		for c in (box as Control).get_children():
			box.remove_child(c)
			c.queue_free()
	var rest := _class.filter(func(p): return not ScoutingList.has(GameState, str(p["id"])))
	var per := maxi(1, int(_room.size.y / _row_h()))
	_page = clampi(_page, 0, maxi(0, ceili(float(rest.size()) / per) - 1))
	var first := _page * per
	var last := mini(rest.size(), first + per)
	for p in rest.slice(first, last):
		_rows.add_child(_class_line(p))
	var info := UiKit.line("%d-%d of %d%s" % [first + 1, last, rest.size(),
			", by your recruiters' ranking" if _one_part() else ""], UiKit.SECONDARY, UiKit.MUTED)
	info.name = "ClassPageInfo"
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_pager.add_child(info)
	for turn in [["ClassPrev", "Previous", _page - 1, _page > 0], ["ClassNext", "Next", _page + 1, last < rest.size()]]:
		if bool(turn[3]):
			var b := Parts.turn(str(turn[1]), str(turn[0]))
			b.pressed.connect(func():
				_page = int(turn[2])
				_fill_table(), CONNECT_DEFERRED)
			_pager.add_child(b)


## A prospect of the class on the table's one line; what it has no room for is in its tip.
func _class_line(p: Dictionary) -> PanelContainer:
	var id := str(p["id"])
	var row := PanelContainer.new()
	row.name = "ClassRow_" + id
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.tooltip_text = _tip(p)
	row.custom_minimum_size.y = _row_h()
	row.add_theme_stylebox_override("panel", UiKit.line_row(false))
	var h := UiKit.hbox(UiKit.GAP)
	row.add_child(h)
	var no := Parts.cell(PreSeason.ordinal(_rank(p)), UiKit.SECONDARY, UiKit.TEXT, true, RANK_W, true)
	no.name = "Rank"
	no.custom_minimum_size.x = _rank_wide
	h.add_child(no)
	h.add_child(Parts.cell(Ratings.role_tag(p), UiKit.SECONDARY, Parts.role_ink(p), true, TAG_W))
	var who := UiKit.hbox(UiKit.Space.CLOSE)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(who)
	var name_l := UiKit.person_line(GameDB.player_display_name(p), UiKit.BODY)
	name_l.name = "PlayerName"
	name_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	who.add_child(name_l)
	var suits := _suits(id)
	if suits != null:
		who.add_child(suits)
	if _whole_table():
		h.add_child(Parts.cell(str(int(float(p.get("age", 18.0)))), UiKit.SECONDARY, UiKit.TEXT, false, AGE_W, true))
		var like := UiKit.fit_line(UiKit.name_forms(PlaysLike.name_of(p)), UiKit.SECONDARY, UiKit.TEXT)
		like.name = "PlaysLike_" + id
		like.size_flags_stretch_ratio = 0.8
		like.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(like)
	h.add_child(Parts.cell(_range(id, "overall"), UiKit.BODY, UiKit.TEXT, true, READ_W, true))
	h.add_child(Parts.cell(_range(id, "potential"), UiKit.BODY, UiKit.TEXT, false, READ_W, true))
	var b := _act(id, true)
	b.custom_minimum_size = Vector2(UiKit.px(ACT_W), _row_h() - UiKit.Space.TIGHT)
	Parts.slim(b)
	h.add_child(b)
	return row


## Your recruiters' read of a listed prospect on a line that runs to 100: his OVR as a light
## block and his POT as one in your club's ink, each as wide as the range it is known to. The
## ranges they had when he went on stand faint behind them, so the closer the read, the
## smaller the block in its shadow.
class Reads extends Control:
	## His OVR and POT ranges now.
	var now: Array
	## The same when he went on the list.
	var first: Array
	## Where the line starts.
	var low := 40.0
	## The least a block is wide (px).
	const LEAST := 5.0

	func _init(the_now: Array, the_first: Array, the_low: float) -> void:
		name = "Reads"
		now = the_now
		first = the_first
		low = the_low
		custom_minimum_size = Vector2(72, 14)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			queue_redraw()

	func _draw() -> void:
		var mid := roundf(size.y / 2.0)
		draw_rect(Rect2(0, mid - 1.0, size.x, 2.0), UiKit.LINE)
		var inks := [UiKit.TEXT, UiKit.label_ink()]
		for i in 2:
			draw_rect(_block(first[i], mid, size.y), Color(inks[i], 0.28))
		for i in 2:
			draw_rect(_block(now[i], mid, size.y - 4.0), inks[i])

	## The block of a range, `h` tall about the line at `mid`.
	func _block(read: Array, mid: float, h: float) -> Rect2:
		var from := roundf(_at(float(read[0])))
		var wide := maxf(LEAST, roundf(_at(float(read[1]))) - from)
		return Rect2(minf(from, size.x - wide), mid - h / 2.0, wide, h)

	## Where a rating falls along the line.
	func _at(rating: float) -> float:
		return size.x * clampf((rating - low) / maxf(1.0, 100.0 - low), 0.0, 1.0)
