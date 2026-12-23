extends Control
## Your list is over the season's spots: you pick who goes. It began with
## the Fitzroy merger (director 2026-11-15: "I pick, delist screen") and opens
## whenever a Legacy season has fewer spots than your list (director
## 2026-11-25, "You pick"). Rival clubs cut by their own rule
## (GameState._era_trim_rivals). The hub opens this screen until the list
## fits; a career that reaches Round 1 without it has the club delist the rest
## by that rule (GameState._merger_cut_by_club).

## A player as the off-season's contracts show him: the same card, money and stakes.
const Deal := preload("res://scripts/ui/DealParts.gd")

## The page's column.
var _root: VBoxContainer
## The ids you marked to go.
var _going: Array = []
## Why the last confirm failed ("" for none).
var _notice := ""
## How many each list kind must lose (GameState.merger_cut_needs()).
var _needs := {}
# A PC (UI batch 5, the director's board A): the man on the card and the
# list's page on a narrow window.
## The player whose card shows on a wide screen.
var _sel := ""
## The list's page on a narrow wide-screen window.
var _page := 0

# What a mark changes on the open page, so nothing is built again under your thumb.
## How many are still to pick, and the bar that fills as they are.
var _left: Label
var _bar: Lengths
## Each list kind's "8 to go".
var _heads := {}
## The cards (a phone) or rows (a PC) on the page, by player id.
var _shown := {}
## The column the picked man's card stands in on a PC (null on a phone).
var _side: VBoxContainer
## Why the confirm failed, and the confirm.
var _say: Label
var _go: Button


## Back to the main menu with no season; otherwise builds the page over your club's backdrop.
func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if GameState.season == null:
		Router.replace("main")
		return
	# Your club's colour behind the page, as on the hub and match day.
	add_child(ClubBackdrop.new().setup(GameState.my_club))
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	UiKit.apply_insets(margin, 12)
	add_child(margin)
	_root = UiKit.vbox(UiKit.GAP)
	margin.add_child(_root)
	get_viewport().size_changed.connect(func():
		if is_inside_tree() and not UiKit.keyboard_resize(self):
			_build())
	_build()


## Your list for this season.
func _list() -> Array:
	return GameState.season.lists.get(GameState.my_club, GameState.my_list)


## The player on your list with this id, or {}.
func _player(id: String) -> Dictionary:
	for p in _list():
		if str(p["id"]) == id:
			return p
	return {}


## Marked to go, per list kind ("" senior, "A" Category A rookie).
func _picked(kind: String) -> int:
	var n := 0
	for id in _going:
		if str(_player(id).get("rookie_list", "")) == kind:
			n += 1
	return n


## True on a wide or tall screen.
func _wide() -> bool:
	return ScreenLayout.roomy(UiKit.view_width(self), UiKit.view_height(self))


## Builds the page: how many must go, pinned at its top, then on a phone every player's card under
## why, and on a wide screen the board; the confirm at its foot.
func _build() -> void:
	if not is_inside_tree():
		return
	UiKit.clear(_root)
	_needs = GameState.merger_cut_needs()
	_heads.clear()
	_shown.clear()
	_side = null
	# No way round it: Back leaves for the title, as the hub's does.
	_root.add_child(UiKit.top_bar("After the merger" if GameState.list_cut_after_merger() else "List cut", false))
	if _wide():
		_build_pc()
	else:
		_root.add_child(_tally())
		var body := UiKit.vbox(UiKit.Space.CLOSE)
		body.name = "MergerRows"
		body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		body.add_child(_lead())
		for kind in _needs:
			body.add_child(_heading(kind))
			for p in _rows(kind):
				var card := _card(p)
				_shown[str(p["id"])] = card
				body.add_child(card)
		_root.add_child(UiKit.scroll(body))
		_root.add_child(_foot(false))
	_refresh()


## One list kind's players, the lowest rated first: they are who you are here to look at.
func _rows(kind: String) -> Array:
	var rows := _list().filter(func(q): return str(q.get("rookie_list", "")) == kind)
	rows.sort_custom(func(a, b):
		if int(Rating.ovr(a, 0)) != int(Rating.ovr(b, 0)):
			return int(Rating.ovr(a, 0)) < int(Rating.ovr(b, 0))
		return str(a["id"]) < str(b["id"]))
	return rows


## The one figure the screen is about, how many are still to go, over a bar with a length for each
## of them.
func _tally() -> PanelContainer:
	var strip := UiKit.card(Color.TRANSPARENT, UiKit.Space.CLOSE)
	strip.name = "MergerLeft"
	var h := UiKit.hbox(UiKit.Space.PAD)
	strip.add_child(h)
	_left = UiKit.figure("", UiKit.HERO, UiKit.club_vivid(GameState.my_club, UiKit.PANEL_ALT))
	_left.name = "LeftFigure"
	_left.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_left.custom_minimum_size.x = UiKit.px(36)
	h.add_child(_left)
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(v)
	var words := HFlowContainer.new()
	words.add_theme_constant_override("h_separation", UiKit.Space.ROOM)
	words.add_theme_constant_override("v_separation", 0)
	v.add_child(words)
	var still := UiKit.line("still to pick", UiKit.H2, UiKit.TEXT, true)
	still.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_child(still)
	var all := UiKit.line("of %d to delist" % GameState.merger_cut_left(), UiKit.BODY, UiKit.TEXT)
	all.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_child(all)
	_bar = Lengths.new(GameState.merger_cut_left())
	v.add_child(_bar)
	return strip


## The lead: why players must go (the merger, or the season's spots) and what happens to them.
func _lead() -> Control:
	var list := _list()
	var text := ""
	if GameState.list_cut_after_merger():
		var from_fit := list.filter(func(q): return str(q.get("merged_from", "")) != "").size()
		text = "%d of %s's players have joined our list. A club can list %d senior players in %d, and we have %d." % [
				from_fit, GameDB.club_name(LegacyRollover.MERGED),
				RookieList.senior_spots(), GameState.season_year, RookieList.senior_count(list)]
		if _needs.has("A"):
			text += " We have %d Category A rookies for %d spots." % [RookieList.cat_a_count(list), RookieList.cat_a_spots()]
		text += " The ones we delist are free to sign with any club."
	else:
		# One fact a line (the list, the rookies, what happens to them).
		var lines: PackedStringArray = []
		if _needs.has(""):
			lines.append("A club can list %d senior players in %d, and we have %d." % [
					RookieList.senior_spots(), GameState.season_year, RookieList.senior_count(list)])
		if _needs.has("A"):
			lines.append("We have %d Category A rookies for %d spots." % [RookieList.cat_a_count(list), RookieList.cat_a_spots()])
		lines.append("The ones we delist are free to sign with any club.")
		text = "\n".join(lines)
	var l := UiKit.lbl(text, UiKit.BODY, UiKit.TEXT)
	l.name = "MergerLead"
	if not GameState.list_cut_after_merger():
		return l
	# It opens with the guernsey that stands beside each of them in the list, so the mark is explained.
	var row := UiKit.hbox(UiKit.GAP)
	var mark := UiKit.club_marker(LegacyRollover.MERGED, 22.0)
	mark.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(mark)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	return row


## A list kind's heading, with the order of its players and, when both lists must be cut, how many of
## it are still to go.
func _heading(kind: String) -> Control:
	var h := UiKit.section_row("Senior list" if kind == "" else "Category A rookies", "")
	h.name = "MergerHead_" + ("senior" if kind == "" else "rookie")
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_heads[kind] = h.find_child("Side", true, false)
	return h


## The club he came from: the merger's other half, or ours.
func _side_of(p: Dictionary) -> String:
	return str(p.get("merged_from", GameState.my_club))


## "From Fitzroy", in that club's colour, for one who came across with the merger; null for ours.
func _from(p: Dictionary, ground := UiKit.AUTO_COLOUR) -> Label:
	var side := _side_of(p)
	if side == GameState.my_club:
		return null
	var l := UiKit.line("From " + GameDB.club_name(side), UiKit.SECONDARY,
			UiKit.club_ink(side, UiKit.PANEL_ALT if ground == UiKit.AUTO_COLOUR else ground), true)
	l.name = "From"
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l


## What he is on and for how long.
func _pay(p: Dictionary) -> Control:
	var left := int(p.get("contract_years", 1))
	return Deal.pay(Contracts.money(int(p.get("salary", 0))),
			"%d season%s left" % [left, "" if left == 1 else "s"] if left > 0 else "Out of contract")


## What delisting him gains the club and costs it, as every delisting states them (our voice, ruling 38).
func _stakes(p: Dictionary) -> BoxContainer:
	var box := UiParts.stakes(Deal.stake_lines(ListCosts.RELEASE_GAIN % Contracts.money(int(p.get("salary", 0)))),
			[["leaves", "%s leaves us for nothing" % GameDB.player_display_name(p), ""], ["contract", "Free for any club to sign", ""]])
	box.name = "DelistStakes"
	box.get_node("Gain").get_child(1).name = "DelistGain"
	box.get_node("Cost").get_child(1).name = "DelistCost"
	return box


## Delist, or Keep once he is marked: the same button in the same place takes him off and puts him back.
func _act(id: String) -> Button:
	var b := UiKit.btn("Delist", UiKit.BODY)
	b.name = "Delist"
	b.custom_minimum_size = Vector2(UiKit.px(96), 44)
	b.pressed.connect(_mark.bind(id))
	return b


## Why he has no Delist: he was talked round to play on.
func _held() -> Label:
	var l := UiKit.lbl(ListCosts.HELD_LINE, UiKit.SECONDARY, UiKit.TEXT)
	l.name = "ReleaseHeld"
	return l


## One player on a phone: who he is, his best three, what he is on, which side he came from, and
## Delist or Keep.
func _card(p: Dictionary) -> PanelContainer:
	var id := str(p["id"])
	var card := Deal.man_card(p, _side_of(p), [Ratings.role_tag(p), "%d years old" % int(p.get("age", 0))],
			str(int(p.get("potential", Rating.ovr(p, 0)))))
	card.name = "MergerRow_" + id
	var v := card.get_node("Card")
	var figures := [_pay(p)]
	var from := _from(p)
	if from != null:
		figures.append(from)
	var held := ListStings.release_held(p, GameState.season_year)
	v.add_child(Deal.card_foot(figures, null if held else _act(id)))
	if held:
		v.add_child(_held())
	return card


## Marks him to go, or takes him back.
func _mark(id: String) -> void:
	_notice = ""
	if _going.has(id):
		_going.erase(id)
	else:
		_going.append(id)
	_refresh()


## Says on the open page who is marked and how many are left to pick.
func _refresh() -> void:
	var left := maxi(0, GameState.merger_cut_left() - _going.size())
	if is_instance_valid(_left):
		_left.text = str(left)
		_bar.done = _going.size()
	for kind in _heads:
		var says := _heads[kind] as UiKit.FitLine
		# One list to cut: the figure over the bar says how many.
		says.choices = PackedStringArray(["Lowest rated first"])
		if _needs.size() > 1:
			var to_go := "%d to go" % maxi(0, int(_needs[kind]) - _picked(kind))
			says.choices = PackedStringArray([to_go + ", lowest rated first", to_go])
		says.text = says.choices[0]
		says.notification(NOTIFICATION_RESIZED)
	for id in _shown:
		if _side == null:
			_paint_card(_shown[id], id)
		else:
			_paint_row(_shown[id], id)
	if _side != null and _side.get_child_count() > 0:
		_paint_card(_side.get_child(0), _sel)
	var ready := not _needs.is_empty()
	for kind in _needs:
		if _picked(kind) != int(_needs[kind]):
			ready = false
	_go.text = "Delist %d player%s" % [_going.size(), "" if _going.size() == 1 else "s"] if ready else "Pick %d more" % left
	_go.disabled = not ready
	_say.text = _notice
	_say.visible = _notice != ""


## His card as he stands now: once marked, his name struck through, Keep where Delist was, and on a
## phone what delisting him gains and costs under him (a PC's card shows it from the start).
func _paint_card(card: Control, id: String) -> void:
	var p := _player(id)
	var marked := _going.has(id)
	if _side == null:
		_strike(card.find_child("PlayerName_" + id, true, false) as Label, marked, UiKit.TEXT)
	else:
		_strike(card.find_child("CardName", true, false) as Label, marked, card.get_meta("name_ink"))
	var act := (card.find_child("Keep", true, false) if card.find_child("Keep", true, false) != null
			else card.find_child("Delist", true, false)) as Button
	if act == null:
		return
	act.name = "Keep" if marked else "Delist"
	act.text = "Keep" if marked else "Delist"
	var kind := str(p.get("rookie_list", ""))
	act.disabled = not marked and _picked(kind) >= int(_needs.get(kind, 0))
	if _side != null:
		return
	var says := card.find_child("DelistStakes", true, false)
	if marked and says == null:
		card.get_node("Card").add_child(_stakes(p))
	elif not marked and says != null:
		says.get_parent().remove_child(says)
		says.queue_free()


## A name crossed off the list: red with a line through it, so the mark is not colour alone.
func _strike(who: Label, marked: bool, ink: Color) -> void:
	who.add_theme_color_override("font_color", UiKit.BAD if marked else ink)
	var line := who.get_node_or_null("CrossedOff")
	if marked and line == null:
		who.add_child(Strike.new())
	elif not marked and line != null:
		who.remove_child(line)
		line.queue_free()


# -- A PC (UI batch 5, the director's board A): the list in one-line rows, three
# columns across (two on a narrow window, a page at a time), and the picked
# man's card beside them with his gain, his cost and Delist. Nothing scrolls.

## A row is never less tall than this, nor more.
const ROW_LEAST := 24
const ROW_MOST := 40
## The columns his rating and his potential stand in.
const FIG_W := 32


## A window under 1000 units wide (960 x 540) takes two columns and pages.
func _narrow() -> bool:
	return UiKit.view_width(self) < 1000.0


## The wide-screen board: the count beside why across the top, the list in paged columns, and the
## picked man's card over the confirm.
func _build_pc() -> void:
	var narrow := _narrow()
	var kinds := _needs.keys()
	# Every row in list order; a second list kind's heading is a row of its own.
	var items: Array = []
	var players: Array = []
	for kind in kinds:
		if kind != kinds[0]:
			items.append({"head": kind})
		for p in _rows(kind):
			items.append({"p": p})
			players.append(p)
	if players.is_empty():
		_root.add_child(_foot(true))
		return
	if not players.any(func(q): return str(q["id"]) == _sel):
		_sel = str(players[0]["id"])
	var band := UiKit.hbox(UiKit.Space.GUTTER)
	band.name = "MergerBand"
	_root.add_child(band)
	var tally := _tally()
	tally.custom_minimum_size.x = 340 if narrow else 420
	band.add_child(tally)
	var lead := _lead()
	lead.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lead.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	band.add_child(lead)

	var split := UiKit.hbox(UiKit.Space.GUTTER)
	split.name = "MergerSplit"
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root.add_child(split)
	var left := UiKit.vbox(UiKit.Space.TIGHT)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_child(left)
	var top := UiKit.hbox(UiKit.Space.GUTTER)
	top.add_child(_heading(kinds[0]))
	left.add_child(top)
	var cols := 2 if narrow else 3
	left.add_child(_captions(cols))
	# The list's room is whatever the page leaves it; its rows never set its
	# height, so filling it again on a resize can't move it.
	var room := Control.new()
	room.name = "MergerRoom"
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	room.size_flags_vertical = Control.SIZE_EXPAND_FILL
	room.clip_contents = true
	left.add_child(room)
	var grid := UiKit.hbox(UiKit.Space.GUTTER)
	grid.name = "MergerColumns"
	grid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	room.add_child(grid)
	var laid := {"h": -1}
	room.resized.connect(func():
		var h := int(room.size.y)
		if h <= 0 or h == int(laid["h"]):
			return
		laid["h"] = h
		_lay_list(top, grid, items, players, cols, float(h)))

	var right := UiKit.vbox(UiKit.GAP)
	right.name = "MergerSide"
	right.custom_minimum_size.x = 300.0 if narrow else 350.0
	split.add_child(right)
	_side = UiKit.vbox(0)
	_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_child(UiKit.scroll(_side))
	right.add_child(_foot(true))
	_side.add_child(_man(_player(_sel)))


## What the figures at the end of every row are, over each column.
func _captions(cols: int) -> HBoxContainer:
	var h := UiKit.hbox(UiKit.Space.GUTTER)
	h.name = "MergerCaptions"
	for c in cols:
		var cell := MarginContainer.new()
		cell.add_theme_constant_override("margin_right", UiKit.Space.CLOSE)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(cell)
		var row := UiKit.hbox(UiKit.Space.CLOSE)
		row.alignment = BoxContainer.ALIGNMENT_END
		cell.add_child(row)
		for words in ["OVR", "POT"]:
			var l := UiKit.line(words, UiKit.FINE, UiKit.MUTED)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			l.custom_minimum_size.x = UiKit.px(FIG_W)
			row.add_child(l)
	return h


## The list in the room: as many rows to a column as it holds at the board's
## row heights, one page of three columns on a full window, pages of two on a
## narrow one, the pages named by the players on them ("1 to 26").
func _lay_list(top: HBoxContainer, grid: HBoxContainer, items: Array, players: Array, cols: int, room_h: float) -> void:
	var per := int(ceil(float(items.size()) / float(cols)))
	var per_fit := maxi(1, int(room_h / float(UiKit.px(ROW_LEAST))))
	var pages := 1
	if per > per_fit:
		per = per_fit
		pages = int(ceil(float(items.size()) / float(per * cols)))
	# Clamped here only: the room's first size, mid-layout, can fit the list on
	# one page, and clamping _page itself then lost the page you turned to.
	var at := clampi(_page, 0, pages - 1)
	var row_h := floorf(minf(float(UiKit.px(ROW_MOST)), room_h / float(per)))
	var old := top.get_node_or_null("MergerPages")
	if old != null:
		top.remove_child(old)
		old.queue_free()
	if pages > 1:
		var opts: Array = []
		for pg in range(pages):
			var on_page := items.slice(pg * per * cols, (pg + 1) * per * cols).filter(func(it): return it.has("p"))
			var first := players.find(on_page[0]["p"]) + 1
			opts.append([str(pg), "%d to %d" % [first, first + on_page.size() - 1]])
		top.add_child(UiKit.segmented("MergerPages", opts, str(at), func(key: String):
			_page = int(key)
			_lay_list.call_deferred(top, grid, items, players, cols, room_h)))
	for c in grid.get_children():
		grid.remove_child(c)
		c.queue_free()
	_shown.clear()
	var shown := items.slice(at * per * cols, (at + 1) * per * cols)
	for c in range(cols):
		var col := UiKit.vbox(0)
		col.name = "MergerColumn_%d" % c
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(col)
		for it in shown.slice(c * per, (c + 1) * per):
			if it.has("head"):
				var h := _heading(str(it["head"]))
				h.custom_minimum_size.y = row_h
				col.add_child(h)
			else:
				var b := _row(it["p"], row_h)
				_shown[str(it["p"]["id"])] = b
				col.add_child(b)
	_refresh()


## One player on one line: the guernsey of the club he came across from, his name, his role, his rating
## and his potential. A click puts him on the card.
func _row(p: Dictionary, h: float) -> UiParts.RowButton:
	var id := str(p["id"])
	var b := UiParts.RowButton.new()
	b.name = "MergerRow_" + id
	b.least = h / UiKit.text_scale
	b.row.add_theme_constant_override("separation", UiKit.Space.CLOSE)
	b.pressed.connect(_show_man.bind(id))
	UiKit.feel(b, "soft")
	if GameState.list_cut_after_merger():
		var from := Control.new()
		from.name = "FromMark"
		from.custom_minimum_size = Vector2.ONE * 20.0
		if _side_of(p) != GameState.my_club:
			from.add_child(UiKit.club_marker(_side_of(p), 22.0))
		b.row.add_child(from)
	var who := UiKit.person_line(GameDB.player_display_name(p), UiKit.BODY)
	who.name = "PlayerName_" + id
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.row.add_child(who)
	b.row.add_child(UiKit.line(Ratings.role_tag(p), UiKit.SMALL, UiKit.MUTED))
	for f in [[int(Rating.ovr(p, 0)), UiKit.TEXT, true], [int(p.get("potential", Rating.ovr(p, 0))), UiKit.MUTED, false]]:
		var l := UiKit.line(str(f[0]), UiKit.BODY, f[1], bool(f[2]))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		l.custom_minimum_size.x = UiKit.px(FIG_W)
		b.row.add_child(l)
	for c in b.row.get_children():
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		(c as Control).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# A hairline under it, as in every table.
	b.draw.connect(func(): b.draw_rect(Rect2(0, b.size.y - 1.0, b.size.x, 1.0), UiKit.LINE))
	return b


## Puts one player on the card.
func _show_man(id: String) -> void:
	_sel = id
	UiKit.clear(_side)
	var man := _man(_player(id))
	_side.add_child(man)
	_side.move_child(man, 0)
	_refresh()


## A row as it stands now: lit while his card shows, his name struck through once he is marked.
func _paint_row(b: UiParts.RowButton, id: String) -> void:
	var on := id == _sel
	b.dress(UiKit.club_ink(_side_of(_player(id)), UiKit.SURFACE) if on else Color.TRANSPARENT,
			UiKit.SURFACE if on else Color.TRANSPARENT, UiKit.Space.CLOSE)
	b.inset(UiKit.Space.ROOM, UiKit.Space.CLOSE, 0)
	_strike(b.find_child("PlayerName_" + id, true, false) as Label, _going.has(id), UiKit.TEXT)


## The picked man's card: who he is and how good, his best three, what he is on and Delist (or Keep), then
## what that gains and costs.
func _man(p: Dictionary) -> VBoxContainer:
	var id := str(p["id"])
	var side := _side_of(p)
	var ground := UiKit.tinted("card", UiKit.club_wash(side))
	var v := UiKit.vbox(UiKit.Space.ROOM)
	v.name = "MergerCard"
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var lines := [UiKit.lbl("%d years old" % int(p.get("age", 0)), UiKit.BODY, UiKit.TEXT)]
	var from := _from(p, ground)
	if from != null:
		lines.append(from)
	var head := UiParts.player_head(p, side, Ratings.role_tag(p), str(int(p.get("potential", Rating.ovr(p, 0)))), lines)
	var who := head.find_child("ProfileName", true, false) as Label
	who.name = "CardName"
	v.set_meta("name_ink", who.get_theme_color("font_color"))
	v.add_child(head)
	var prof := UiKit.text_action("Profile ›", UiKit.BODY)
	prof.name = "CardProfile"
	prof.pressed.connect(func(): NameLink.open(self, id))
	var acts := UiKit.hbox(UiKit.Space.PAD)
	acts.add_child(prof)
	var held := ListStings.release_held(p, GameState.season_year)
	if not held:
		acts.add_child(_act(id))
	if _narrow():
		v.add_child(PlayerSheet.top_three(p, UiKit.SECONDARY, true))
	else:
		var best := UiKit.vbox(0)
		best.name = "TopThree"
		v.add_child(best)
		for t in PlayerProfile.top_attributes(p):
			best.add_child(UiParts.bar_row(str(t["label"]), str(t["value"]), float(t["value"]) / 100.0, UiKit.TEXT, 132.0, UiKit.SECONDARY))
	v.add_child(UiKit.rule())
	v.add_child(Deal.card_foot([_pay(p)], acts))
	v.add_child(_held() if held else _stakes(p))
	return v


## The confirm, and over it why the last one failed.
func _foot(wide: bool) -> VBoxContainer:
	var foot := UiKit.vbox(UiKit.Space.CLOSE)
	_say = UiKit.lbl("", UiKit.BODY, UiKit.BAD)
	_say.name = "MergerNotice"
	foot.add_child(_say)
	_go = UiKit.btn("", UiKit.NAME, true)
	_go.name = "ConfirmCut"
	_go.pressed.connect(_confirm)
	UiParts.foot(foot, null, [_go], wide)
	return foot


## Delists the marked players and goes to the hub after a save; on a refusal shows why.
func _confirm() -> void:
	var out := GameState.merger_delist(_going)
	if not bool(out["ok"]):
		_notice = str(out["reason"])
		_refresh()
		return
	GameState.autosave()
	Router.replace("hub")


## Back leaves for the title, as from the hub: the cut waits for your return.
func handle_back() -> bool:
	Router.to_main_menu(false)
	return true


## A length for each player who must go, filled in your club's colour as he is picked.
class Lengths extends Control:
	## The gap between two lengths.
	const CUT := 3.0
	## How many must go.
	var of := 1
	## How many are picked.
	var done := 0:
		set(v):
			done = v
			queue_redraw()

	func _init(how_many: int) -> void:
		name = "MergerBar"
		of = maxi(1, how_many)
		custom_minimum_size = Vector2(60, 10)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var long := (size.x - CUT * float(of - 1)) / float(of)
		for k in of:
			draw_rect(Rect2(float(k) * (long + CUT), 0, long, size.y), UiKit.label_ink() if k < done else UiKit.INK)


## The line through a name, along every line the name takes.
class Strike extends Control:
	func _init() -> void:
		name = "CrossedOff"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		var who := get_parent() as Label
		var rows := {}
		for i in who.text.length():
			var at := who.get_character_bounds(i)
			if at.size.x > 0.0:
				var key := roundi(at.position.y)
				rows[key] = (rows[key] as Rect2).merge(at) if rows.has(key) else at
		for r in rows.values():
			draw_rect(Rect2(r.position.x, roundf(r.get_center().y), r.size.x, 2.0), UiKit.BAD)
