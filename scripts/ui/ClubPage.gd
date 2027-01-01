class_name ClubPage
extends RefCounted
## A club's page (C-PC-15, P-53; rulings 5.11 no. 113): what a supporter knows
## about a club, opened by tapping its name anywhere (ClubLink). Its guernsey, its
## place and record, its ground, coach and captain, its trophies, the last five, the
## best 23 as a team sheet and the players it has swapped with you. Public facts only:
## a rival's ratings, moods and plans stay hidden (#759). Two places read the rival
## coach, in words only and never as numbers (RivalRead, director 2026-11-08):
## the Assistant's report on this week's opponent (WeekPreview: their list's
## fit and how well they know each plan, from hidden ratings; his habits and
## his box) and the match break sheet (MatchScene: what the scoreboard has
## him doing, from his box and his habits; why their legs are going). This
## page still shows none of it. Your own club's page leads to
## the honour board (rulings no. 112, HonourBoard). The trophies (ClubTrophies)
## moved here from Season stats (director, 2026-11-06). Under them, a club
## with a premiership side on record sets it against its list today
## (PremiershipSide, row T5.r158); a club without one shows nothing.
##
## Look-up only; nothing here touches a match or a player.

## The club page's node name.
const SHEET_NAME := "ClubPage"
## The honour board sheet's node name.
const BOARD_NAME := "HonourBoardSheet"
## A board player's facts sheet's node name.
const FACTS_NAME := "HonourFacts"
## The trophies sheet's node name.
const TROPHIES_NAME := "ClubTrophiesSheet"
## The best 23 in words, back to front as a team sheet reads.
const LINES := [["DEF", "Defence"], ["MID", "Midfield"], ["WING", "Wings"], ["RUCK", "Ruck"],
		["FWD", "Forwards"], ["BENCH", "Interchange"]]
## The most players shown each way in the swapped list.
const SWAPPED_SHOWN := 6
## The board's extra columns (Brownlow, All-Australian) fit from this width; its sheet's widest.
const BOARD_WIDE := 640.0
const BOARD_W := 860.0
## From this width the page stands in two columns; the page's widest under it and from it.
const WIDE := 900.0
const PAGE_W := [620.0, 1120.0]
## From this width a one-column page sets a result on one line, the score after the club's name.
const LEVEL_W := 480.0
## The guernsey at the head of the page, on a phone and on a wide screen, and at the head of
## the sheets it opens.
const CREST := [64.0, 76.0]
const SHEET_CREST := 48.0
## The type the page is set in, [names, words]: the usual, and a wide screen's while the whole
## page still shows at it (_type).
const TYPE := [[UiKit.BODY, UiKit.SECONDARY], [UiKit.NAME, UiKit.BODY]]
## What the screen's edges, a sheet's buttons and this page's head take of a wide screen's height.
const CHROME := 214.0
## How tall one of the last five is, on a phone and on a wide screen.
const RESULT_ROW := [44.0, 36.0]
## The other club's guernsey on it.
const RESULT_CREST := 26.0
## The honour board's lettering.
const GOLD := Color("dcb96b")


# ---------------------------------------------------------------------------
# The page
# ---------------------------------------------------------------------------
## Opens the club's page over host. About the club: its head, ground, coach and leaders,
## trophies (and your honour board), any premiership side, its last five. Then its side: the
## best 23, and the players swapped with you. A wide screen has the two side by side.
static func open(host: Control, code: String) -> Control:
	var mine := code == GameState.my_club
	var wide := UiKit.view_width(host) >= WIDE
	var box := UiKit.modal_box(host, PAGE_W[1 if wide else 0], 0.0, _wash(code))
	var overlay: Control = box["overlay"]
	overlay.name = SHEET_NAME
	overlay.set_meta("club_code", code)
	UiKit.close_on_outside_tap(box)
	var lines := _side_lines(code, mine)
	var games := _recent(code)
	var crossed := [] if mine else _crossed(code)
	var type := _type(host, code, lines, games, crossed) if wide else TYPE[0] as Array
	var body: VBoxContainer = box["body"]
	body.add_child(_club_head(code, wide))
	var page: BoxContainer = UiKit.hbox(UiKit.Space.SPREAD) if wide else UiKit.vbox(UiKit.Space.COLUMN)
	page.name = "ClubColumns"
	body.add_child(page)
	var about := UiKit.vbox(UiKit.Space.PAD)
	about.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_child(about)
	about.add_child(_facts(code, mine, type))
	var rivalry := _rivalry(code, type)
	if rivalry != null:
		about.add_child(rivalry)
	var view := null if mine else _view(code, type)
	if view != null:
		about.add_child(view)
	about.add_child(_rooms(host, code, mine, wide, type))
	var eras := _premiership_side(code, type[0])
	if eras != null:
		about.add_child(eras)
	# A phone on its side has the room for a wide screen's rows: each score beside its club.
	var across := minf(PAGE_W[0], UiKit.view_width(host) - 24.0) - 2.0 * UiKit.Space.COLUMN - UiKit.Space.WIDE
	_last_five(about, code, games, _column(host) if wide else (across if across >= LEVEL_W else 0.0), type)

	var side := UiKit.vbox(UiKit.Space.PAD)
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_child(side)
	_best22(side, code, mine, lines, type)
	_swapped(host, side, crossed, type)

	var close := UiKit.btn("Close", UiKit.NAME)
	close.name = "CloseClub"
	close.pressed.connect(func(): overlay.queue_free())
	var field := UiKit.btn("See the side on the ground", UiKit.NAME)
	field.name = "SideOnGround"
	field.pressed.connect(func(): open_side(host, code))
	UiParts.foot(box["footer"], null, [close, field], wide)
	return overlay


## How wide each of a wide screen's two columns is.
static func _column(host: Control) -> float:
	return (minf(PAGE_W[1], UiKit.view_width(host) - 24.0) - 2.0 * UiKit.Space.COLUMN - UiKit.Space.SPREAD) * 0.5


## The type a wide screen sets the page in: the larger of TYPE while both columns still show
## whole at it, measured from what the club has to say, so nothing starts to scroll.
static func _type(host: Control, code: String, lines: Array, games: Array, crossed: Array) -> Array:
	var big: Array = TYPE[1]
	var w := _column(host)
	var one := StatsSide.wrapped_tall("1", w, big[0])
	var small := StatsSide.wrapped_tall("1", w, big[1])
	var heading := UiKit.section_height() + UiKit.SectionLabel.AIR + UiKit.Space.PAD
	# About the club: its facts two by two, the rows into its rooms, any premiership side and
	# the last five.
	var facts := ceili((2 + _leaders(code).size()) * 0.5)
	var left := facts * (one + small + UiKit.LINE_AIR + UiKit.Space.ROOM) + heading
	left += maxf(56.0, one + StatsSide.wrapped_tall("No premierships on record", w * 0.3, big[1]) + 2.0 * UiKit.GAP) + 2.0 * UiKit.Space.PAD
	var told := ClubRivals.story(GameState, code)
	if not told.is_empty():
		left += small + UiKit.Space.PAD
		for words in told:
			left += StatsSide.wrapped_tall(words, w, big[0])
	var rows := (2 if code == GameState.my_club else 1) + (0 if ClubEras.of(GameState, code).is_empty() else 1) + (0 if PastCoaches.of(code).is_empty() else 1)
	if rows > 2:
		left += 56.0 + UiKit.Space.PAD
	if code != GameState.my_club:
		for words in _view_words(code):
			left += StatsSide.wrapped_tall(words, w, big[0])
	if not PremiershipSide.remains(GameState.honour_roll, code, _list(code), int(GameState.season_year)).is_empty():
		left += 2.0 * one + UiKit.Space.PAD
	left += maxf(one, games.size() * (RESULT_ROW[1] * UiKit.text_scale + UiKit.Space.TIGHT))
	# Its side: each line of the team sheet as its names wrap, then who crossed.
	var right := heading + small + UiKit.Space.PAD
	for ln in lines:
		var names := PackedStringArray(ln[2].map(func(m): return GameDB.player_display_name(m[0]).replace(" ", "\u00a0")))
		right += StatsSide.wrapped_tall(", ".join(names), w - _lead_w(big[0]) - UiKit.Space.APART, big[0]) + 2.0 * UiKit.Space.NEAT
	if not crossed.is_empty():
		right += heading + UiKit.Space.PAD + crossed.size() * (one + small + UiKit.LINE_AIR + 3.0 * UiKit.Space.TIGHT)
	return big if maxf(left, right) <= UiKit.view_height(host) - CHROME else TYPE[0]


## The wash at the top of a club's sheet: its vivid colour, or the black of a
## black-and-white club, never the grey of its third colour (director
## 2026-11-07, "fix Pies").
static func _wash(code: String) -> Color:
	return UiKit.club_black(code) if UiKit.club_is_black(code) else UiKit.club_vivid(code)


## A club's ink for the top of its own sheet, where its colour (_wash) is strongest, whoever you coach.
static func wash_ink(code: String) -> Color:
	return UiKit.club_ink(code, UiKit.sheet_wash(_wash(code), 0.0)[0])


## The top of a club's sheet: its guernsey, then what the sheet is in the club's ink with
## `under` below it.
static func _head(code: String, title: String, node_name: String, crest := SHEET_CREST, under: Control = null) -> HBoxContainer:
	var h := UiKit.hbox(UiKit.Space.PAD)
	h.name = "ClubHead"
	var g := UiKit.club_marker(code, crest)
	g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(g)
	var words := UiKit.vbox(UiKit.Space.SLIM)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(words)
	var t := UiKit.person_title(title, UiKit.club_name_colour(wash_ink(code)))
	t.name = node_name
	words.add_child(t)
	if under != null:
		words.add_child(under)
	return h


## The club page's head: guernsey and name, and once it has played its place on the ladder and
## its wins, losses and draws: under the name on a phone, large right after it on a wide screen.
static func _club_head(code: String, wide: bool) -> Control:
	var season: Season = GameState.season
	var row: Dictionary = season.ladder.get(code, {}) if season != null else {}
	var wld := "%d-%d-%d" % [int(row.get("w", 0)), int(row.get("l", 0)), int(row.get("d", 0))]
	var spot := 0
	if wld != "0-0-0":
		for r in season.ladder_sorted():
			spot += 1
			if str(r["code"]) == code:
				break
	var stands: BoxContainer = null
	if spot > 0:
		stands = UiKit.hbox(UiKit.Space.PAD)
		stands.name = "ClubStanding"
		stands.add_child(UiKit.figure(GameState.ordinal(spot), UiKit.HERO if wide else UiKit.NUMBER, wash_ink(code)))
		if wide:
			var words := UiKit.vbox(0)
			words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			words.add_child(UiKit.line("on the ladder", UiKit.BODY))
			words.add_child(UiKit.figure(wld, UiKit.NUMBER))
			stands.add_child(words)
		else:
			stands.add_child(UiKit.figure(wld, UiKit.NUMBER))
	var h := _head(code, GameDB.club_name(code), "ClubName", CREST[1 if wide else 0], null if wide else stands)
	if wide and stands != null:
		var words := h.find_child("ClubName", true, false).get_parent() as Control
		words.size_flags_horizontal = Control.SIZE_FILL
		words.custom_minimum_size.x = ceilf(StatsSide.figure_wide(GameDB.club_name(code), UiKit.SHEET_TITLE)) + UiKit.Space.GUTTER
		h.add_child(stands)
	return h


## The club's ground, senior coach, captain and vice-captain, two to a line (one each at the
## largest text on a phone).
static func _facts(code: String, mine: bool, type: Array) -> Control:
	var grid := GridContainer.new()
	grid.name = "ClubFacts"
	grid.columns = 1 if UiParts.one_column() else 2
	grid.add_theme_constant_override("h_separation", UiKit.Space.PAD)
	grid.add_theme_constant_override("v_separation", UiKit.Space.ROOM)
	var ground := str((GameDB.clubs.get(code, {}) as Dictionary).get("ground", ""))
	if ground != "":
		grid.add_child(_fact("Home ground", GameDB.ground_shown(ground), "Ground", type))
	grid.add_child(_fact("Senior coach", _coach(code, mine), "Coach", type))
	for f in _leaders(code):
		grid.add_child(_fact(str(f[0]), str(f[1]), str(f[2]), type))
	return grid


## A rival of ours: since when and why in bold, then the newest of what has happened between the
## two clubs, a line each (ClubRivals.story). Null for any other club.
static func _rivalry(code: String, type: Array) -> Control:
	var told := ClubRivals.story(GameState, code)
	if told.is_empty():
		return null
	var r := _fact("Our rival", _esc(told[0]), "ClubRivalry", type) as RichTextLabel
	for words in told.slice(1):
		r.text += "\n" + _esc(words)
	return r


## What the club thinks of you and why (ClubTies): null when it has no view of you.
static func _view(code: String, type: Array) -> Control:
	var words := _view_words(code)
	if words.is_empty():
		return null
	var r := _fact("What %s think of you" % GameDB.club_name(code), _esc(words[0]), "ClubView", type) as RichTextLabel
	r.text += "\n" + _esc("\n".join(words.slice(1)))
	return r


## The club's view of you in a sentence, then its reasons, a sentence each; [] for no view.
static func _view_words(code: String) -> PackedStringArray:
	var said := ClubTies.view_line(GameState, code)
	return PackedStringArray([said] + ClubTies.reasons(GameState, code) if said != "" else [])


## What it is, muted and small, over the fact in bold.
static func _fact(label: String, value: String, node_name: String, type: Array) -> Control:
	var r := NameInk.rich(type[0], UiKit.TEXT)
	r.name = node_name
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.text = "[font_size=%d][color=#%s]%s[/color][/font_size]\n[b]%s[/b]" % [UiKit.px(type[1]),
			UiKit.MUTED.to_html(false), _esc(label), value]
	NameLink.wire(r)
	return r


## s with its opening square brackets escaped for BBCode.
static func _esc(s: String) -> String:
	return s.replace("[", "[lb]")


## A player's name in a line, a tap to his profile, never broken between its words.
static func _man(p: Dictionary, id: String) -> String:
	return NameLink.url(_esc(GameDB.player_display_name(p)).replace(" ", "\u00a0"), id)


## The club's senior coach's name, a tap to his page ("You" at your club, "Not named" for none).
static func _coach(code: String, mine: bool) -> String:
	if mine:
		return "You"
	var sc: Dictionary = GameState.club_staff(code).get("SC", {})
	return PastCoaches.url(_esc(GameDB.player_display_name(sc)).replace(" ", "\u00a0"), str(sc["cid"])) if not sc.is_empty() else "Not named"


## Captain and vice-captain, or two or more of them, as _fact()'s [what, who, node], each name a
## tap to his profile.
static func _leaders(code: String) -> Array:
	var rec := GameState.captaincy_record(code)
	var list := _list(code)
	var out := []
	for role in [["captain", "Captain", "Captain"], ["vice", "Vice-captain", "ViceCaptain"]]:
		var names := []
		for id in Captaincy.ids(rec, role[0]):
			var p := _in(list, str(id))
			if not p.is_empty():
				names.append(_man(p, str(id)))
		if not names.is_empty():
			out.append([role[1] + ("s" if names.size() > 1 else ""), ", ".join(names), role[2]])
	return out if not out.is_empty() else [["Captain", "No captain named", "Captain"]]


## The rows that open the club's trophies, at your club its honour board, and its named eras once it
## has any: side by side on a wide screen.
static func _rooms(host: Control, code: String, mine: bool, wide: bool, type: Array) -> Control:
	var rooms: BoxContainer = UiKit.hbox(UiKit.Space.PAD) if wide else UiKit.vbox(UiKit.GAP)
	rooms.name = "ClubRooms"
	var ink := UiKit.club_ink(code)
	var trophies := _room("Trophies", _flags(code), ClubTrophies.small_art("premiership_cup", 40), ink, type)
	trophies.name = "TrophiesLink"
	trophies.pressed.connect(func(): open_trophies(host, code))
	rooms.add_child(trophies)
	if mine:
		var n := HonourBoard.rows(GameState.honour_board, GameState.my_list).size()
		var board := _room("Honour board", "No one on it yet" if n == 0 else "%d player%s" % [n, "" if n == 1 else "s"],
				Plaque.new(), ink, type)
		board.name = "HonourBoardButton"
		board.pressed.connect(func(): open_board(host))
		rooms.add_child(board)
		if wide:
			# Each has half the column, less its edge and air, its picture and its arrow.
			var words := (_column(host) - UiKit.Space.PAD) * 0.5 - StatsSide.EDGE - 4.0 * UiKit.Space.ROOM - 40.0 - StatsSide.wide("\u203a", UiKit.NUMBER)
			StatsSide.company(trophies.find_child("Detail", true, false), words, type[1])
	var more := []
	var named := ClubEras.of(GameState, code)
	if not named.is_empty():
		var eras := _room("Eras", EraCards.holds(named), ErasMark.new(code), ink, type)
		eras.name = "ErasLink"
		eras.pressed.connect(func(): open_eras(host, code))
		more.append(eras)
	var men := PastCoaches.of(code)
	if not men.is_empty():
		var coaches := _room("Past coaches", PastCoaches.holds(men), PastCoaches.Board.new(code), ink, type)
		coaches.name = "PastCoachesLink"
		coaches.pressed.connect(func(): open_coaches(host, code))
		more.append(coaches)
	# No more than two stand side by side: what is left goes under them.
	while not more.is_empty() and (not wide or rooms.get_child_count() < 2):
		rooms.add_child(more.pop_front())
	if more.is_empty():
		return rooms
	var both := UiKit.vbox(UiKit.Space.PAD)
	both.add_child(rooms)
	var under := UiKit.hbox(UiKit.Space.PAD)
	both.add_child(under)
	for row in more:
		under.add_child(row)
	return both


## A row that opens a room of the club: its picture, what it is and what is in it.
static func _room(what: String, holds: String, picture: Control, ink: Color, type: Array) -> UiParts.RowButton:
	var b := UiParts.link_row(what, holds, "", ink)
	UiKit.set_font_size(b.find_child("Title", true, false), type[0])
	UiKit.set_font_size(b.find_child("Detail", true, false), type[1])
	b.row.add_child(picture)
	b.row.move_child(picture, 0)
	b.least = 56.0
	return b


## A club's great and terrible years: a line that climbs and falls in the club's colour.
class ErasMark extends Control:
	var _ink := UiKit.TEXT

	func _init(code: String) -> void:
		_ink = UiKit.club_ink(code)
		custom_minimum_size = Vector2(34, 40)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_line(Vector2(1, size.y - 7), Vector2(size.x - 1, size.y - 7), UiKit.MUTED, 1.5, true)
		draw_polyline(PackedVector2Array([Vector2(2, 26), Vector2(9, 12), Vector2(16, 9), Vector2(23, 27), Vector2(size.x - 2, 18)]), _ink, 3.0, true)


## A small honour board: gold lines on dark boards in a timber frame.
class Plaque extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(34, 40)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), HonoursArt.Frame.LIT)
		draw_rect(Rect2(3, 3, size.x - 6, size.y - 6), ClubTrophies.Cabinet.BACK[1])
		for i in 5:
			var w := 12.0 if i == 0 else 22.0
			draw_rect(Rect2((size.x - w) * 0.5, 8 + i * 5 + (2 if i > 0 else 0), w, 2), ClubPage.GOLD)


## The club's last premiership side in this career against its list today
## (PremiershipSide, row T5.r158): null when none is on record. Each name
## opens his profile.
static func _premiership_side(code: String, fs: int) -> Control:
	var list := _list(code)
	var r := PremiershipSide.remains(GameState.honour_roll, code, list, int(GameState.season_year))
	var words := PremiershipSide.line(r, func(id: String) -> String:
		return NameLink.url(_esc(GameDB.player_display_name(_in(list, id))), id))
	if words.is_empty():
		return null
	var l := NameInk.rich(fs, UiKit.TEXT)
	l.name = "PremiershipSide"
	l.text = _esc(str(words[0]))
	if str(words[1]) != "":
		# "21 of 23" never breaks at a line's end.
		l.text = "%s:  [b]%s[/b]" % [_esc(str(words[0])), str(words[1]).replace(" of ", "\u00a0of\u00a0")]
	NameLink.wire(l)
	return l


## How many flags: this career's and the club's history before it.
static func _flags(code: String) -> String:
	var years := {}
	for y in GameState.premiership_years(code):
		years[int(y)] = true
	var hist := ClubHistory.before_career(code)
	for y in hist.get("years", []):
		years[int(y)] = true
	if years.is_empty():
		return "No premierships on record"
	return "%d %s" % [years.size(), "premiership" if years.size() == 1 else "premierships"]


# ---------------------------------------------------------------------------
# Trophies (rulings 118, 118a)
# ---------------------------------------------------------------------------
## The club's trophies over its page: the flags and the players' honours of
## this career after the flags before it; for your club, your time there too.
static func open_trophies(host: Control, code: String) -> Control:
	var box := UiKit.modal_box(host, ClubTrophies.ROOM_W[0 if code == GameState.my_club else 1], 0.0, _wash(code))
	var overlay := _over(host, box, TROPHIES_NAME)
	var body: VBoxContainer = box["body"]
	body.add_child(_head(code, GameDB.club_name(code), "TrophiesTitle", SHEET_CREST,
			UiKit.lbl("Trophies", UiKit.BODY, UiKit.TEXT, true)))
	var holder := UiKit.vbox(0)
	holder.name = "TrophiesBody"
	body.add_child(holder)
	# A filter lays the trophies out afresh in place.
	var fill := [Callable()]
	fill[0] = func() -> void:
		for c in holder.get_children():
			holder.remove_child(c)
			c.queue_free()
		holder.add_child(ClubTrophies.build(host, code, func(): (fill[0] as Callable).call_deferred()))
	(fill[0] as Callable).call()
	_close(host, box, "CloseTrophies")
	return overlay


# ---------------------------------------------------------------------------
# Eras
# ---------------------------------------------------------------------------
## The club's named eras over its page (ClubEras).
static func open_eras(host: Control, code: String) -> Control:
	var box := UiKit.modal_box(host, EraCards.READ_W, 0.0, _wash(code))
	var overlay := _over(host, box, EraCards.SHEET_NAME)
	var body: VBoxContainer = box["body"]
	body.add_child(_head(code, GameDB.club_name(code), "ErasTitle", SHEET_CREST, UiKit.lbl("Eras", UiKit.BODY, UiKit.TEXT, true)))
	body.add_child(EraCards.build(code, false))
	_close(host, box, "CloseEras")
	return overlay


## The club's past senior coaches over its page, each a tap to his career (PastCoaches).
static func open_coaches(host: Control, code: String) -> Control:
	var box := UiKit.modal_box(host, EraCards.READ_W, 0.0, _wash(code))
	var overlay := _over(host, box, PastCoaches.SHEET_NAME)
	var body: VBoxContainer = box["body"]
	body.add_child(_head(code, GameDB.club_name(code), "PastCoachesTitle", SHEET_CREST, UiKit.lbl("Past coaches", UiKit.BODY, UiKit.TEXT, true)))
	body.add_child(PastCoaches.build(host, code))
	_close(host, box, "ClosePastCoaches")
	return overlay


## A sheet over the club's page, named `node_name`: Back and a tap outside close it before the
## page under it.
static func _over(host: Control, box: Dictionary, node_name: String) -> Control:
	var overlay: Control = box["overlay"]
	overlay.name = node_name
	overlay.set_meta("club_link", true)
	UiKit.close_on_outside_tap(box)
	ClubLink.keep(host, overlay)
	return overlay


## The Close button at a sheet's foot.
static func _close(host: Control, box: Dictionary, node_name: String) -> void:
	var close := UiKit.btn("Close", UiKit.NAME)
	close.name = node_name
	close.pressed.connect(func(): (box["overlay"] as Control).queue_free())
	UiParts.foot(box["footer"], null, [close], UiKit.view_width(host) >= WIDE)


## The club's list this season ([] with no season).
static func _list(code: String) -> Array:
	if code == GameState.my_club:
		return GameState.my_list
	var season: Season = GameState.season
	if season == null:
		return []
	return season.lists.get(code, [])


## The player with this id in list, or {}.
static func _in(list: Array, id: String) -> Dictionary:
	for p in list:
		if str(p.get("id", "")) == id:
			return p
	return {}


## The club's last five games this season, newest first.
static func _recent(code: String) -> Array:
	var season: Season = GameState.season
	var games := []
	if season != null:
		var rounds: Array = season.results.duplicate()
		rounds.append_array(season.finals.get("weeks", []))
		for rnd in rounds:
			for res in rnd:
				if str(res.get("home", "")) == code or str(res.get("away", "")) == code:
					games.append(res)
	games = games.slice(-5)
	games.reverse()
	return games


## This season's last five results; each opens the opponent's page. In a wide screen's column, `w` px
## wide (0: a phone), the scores stand in one line close after the longest name.
static func _last_five(about: VBoxContainer, code: String, games: Array, w: float, type: Array) -> void:
	about.add_child(UiKit.section("Last five"))
	var v := UiKit.vbox(UiKit.Space.TIGHT)
	v.name = "LastFive"
	about.add_child(v)
	if games.is_empty():
		v.add_child(UiKit.lbl("No games played yet this season.", type[0]))
		return
	var names := 0.0
	var rest := 0.0
	var scores := 0.0
	for g in games:
		names = maxf(names, StatsSide.wide(_met(g, code)[0], type[0]))
		rest = maxf(rest, StatsSide.wide(str(g.get("label", "")), type[1]))
		scores = maxf(scores, ceilf(StatsSide.figure_wide(_score(g, code), UiKit.HEADING)) + 1.0)
	rest += StatsSide.EDGE + 6.0 * UiKit.Space.ROOM + RESULT_CREST + _how_wide(type) + scores
	names = minf(ceilf(names) + 1.0, w - ceilf(rest)) if w > 0.0 else 0.0
	for i in games.size():
		var b := _result(games[i], code, names, scores, type)
		b.name = "Result%d" % i
		v.add_child(b)


## Who a club met and where, the club's name long and short: "v Melbourne", "at Melbourne".
static func _met(res: Dictionary, code: String) -> PackedStringArray:
	var home := str(res.get("home", "")) == code
	var opp := str(res.get("away" if home else "home", ""))
	var at := "v " if home else "at "
	return PackedStringArray([at + GameDB.club_name(opp), at + GameDB.club_short(opp)])


## How wide "Won", "Lost" or "Drew" stands on a result.
static func _how_wide(type: Array) -> float:
	return ceilf(StatsSide.wide("Drew", type[0])) + UiKit.Space.THIN


## A result's score, `code`'s first.
static func _score(res: Dictionary, code: String) -> String:
	var side := 0 if str(res.get("home", "")) == code else 1
	var s: Array = res.get("score", [0, 0])
	return "%d-%d" % [int(s[side]), int(s[1 - side])]


## One result from `code`'s side: how it went, who against, the score and the round. On a wide screen the
## name's column is `names` px wide and the score's `scores`; on a phone (0) the round stands under the
## name and the score at the end.
static func _result(res: Dictionary, code: String, names: float, scores: float, type: Array) -> Button:
	var wide := names > 0.0
	var side := 0 if str(res.get("home", "")) == code else 1
	var s: Array = res.get("score", [0, 0])
	var us := int(s[side])
	var them := int(s[1 - side])
	var opp := str(res.get("away" if side == 0 else "home", ""))
	var word := "Won" if us > them else ("Lost" if us < them else "Drew")
	var col := UiKit.GOOD if us > them else (UiKit.BAD if us < them else UiKit.TEXT)
	var b := UiParts.RowButton.new()
	b.dress(UiKit.club_ink(opp), UiKit.PANEL_ALT, UiKit.Space.ROOM)
	b.inset(StatsSide.EDGE + UiKit.Space.ROOM, UiKit.Space.ROOM, UiKit.Space.TIGHT)
	b.least = RESULT_ROW[1 if wide else 0]
	var how := UiKit.line(word, type[0], col, true)
	how.custom_minimum_size.x = _how_wide(type)
	b.row.add_child(how)
	var g := UiKit.club_marker(opp, RESULT_CREST)
	g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.row.add_child(g)
	var who := UiKit.fit_line(_met(res, code), type[0], UiKit.club_name_colour(UiKit.club_ink(opp)), true)
	var when := UiKit.lbl(str(res.get("label", "")), type[1], UiKit.MUTED)
	var score := UiKit.figure(_score(res, code), UiKit.HEADING)
	score.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if wide:
		who.size_flags_horizontal = Control.SIZE_FILL
		who.custom_minimum_size.x = names
		when.autowrap_mode = TextServer.AUTOWRAP_OFF
		when.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		score.custom_minimum_size.x = scores
		score.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		b.row.add_child(who)
		b.row.add_child(score)
		b.row.add_child(when)
	else:
		var words := UiKit.vbox(0)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		words.add_child(who)
		words.add_child(when)
		b.row.add_child(words)
		b.row.add_child(score)
	b.pressed.connect(func(): ClubLink.open(b, opp))
	return b


## The club's best side line by line, back to front: [its key, what it is, its men as [player, id]],
## with no line empty.
static func _side_lines(code: String, mine: bool) -> Array:
	var their: Dictionary = {"side": GameState.current_side(), "list": GameState.my_list} if mine else GameState.opponent_side(code)
	var side: Dictionary = their.get("side", {})
	var list: Array = their.get("list", [])
	var out := []
	for ln in LINES:
		var men := []
		for id in side.get(ln[0], []):
			var p := _in(list, str(id))
			if not p.is_empty():
				men.append([p, str(id)])
		if not men.is_empty():
			out.append([str(ln[0]), str(ln[1]), men])
	return out


## How wide the column of the lines' own names is at a type size.
static func _lead_w(fs: int) -> float:
	var w := 0.0
	for ln in LINES:
		w = maxf(w, ceilf(StatsSide.wide(str(ln[1]), fs)))
	return w


## The best 23 as a team sheet, line by line: names only, never a rating.
static func _best22(v: VBoxContainer, code: String, mine: bool, lines: Array, type: Array) -> void:
	v.add_child(UiKit.section("Best 23" if not mine else "Our best 23"))
	var note := UiKit.lbl(_side_note(code, mine), type[1], UiKit.MUTED)
	note.name = "SideNote"
	v.add_child(note)
	var sheet := UiKit.vbox(0)
	sheet.name = "BestSide"
	v.add_child(sheet)
	var ink := UiKit.club_name_colour(UiKit.club_ink(code))
	# At the largest text on a phone a line's names go under what the line is.
	var stacked := UiParts.one_column()
	var lead := _lead_w(type[0])
	for ln in lines:
		var row := PanelContainer.new()
		row.name = "Row" + str(ln[0])
		var face := StatsSide.row_style(code, sheet.get_child_count() % 2 == 0)
		face.content_margin_left = StatsSide.EDGE + UiKit.Space.ROOM
		face.content_margin_right = UiKit.Space.CLOSE
		face.content_margin_top = UiKit.Space.NEAT
		face.content_margin_bottom = UiKit.Space.NEAT
		row.add_theme_stylebox_override("panel", face)
		var line: BoxContainer = UiKit.vbox(UiKit.Space.SLIM) if stacked else UiKit.hbox(UiKit.Space.PAD)
		row.add_child(line)
		var what := UiKit.line(str(ln[1]), type[0], ink, true)
		what.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		if not stacked:
			what.custom_minimum_size.x = lead
		line.add_child(what)
		var r := NameInk.rich(type[0], UiKit.TEXT)
		r.name = "Line" + str(ln[0])
		r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.text = ", ".join(ln[2].map(func(m): return _man(m[0], m[1])))
		NameLink.wire(r)
		line.add_child(r)
		sheet.add_child(row)
	if sheet.get_child_count() == 0:
		sheet.add_child(UiKit.lbl("No side named yet.", type[0]))


## Players who have crossed between the two clubs in this career, both ways: each as [his row,
## what he did, the club he is at now].
static func _crossed(code: String) -> Array:
	if GameState.season == null:
		return []
	var out := []
	for row in GameState.former_players(code).slice(0, SWAPPED_SHOWN):
		out.append([row, "Played %d for us" % int(row["games"]), code])
	for row in FormerPlayers.against(GameState.my_list, code, GameState.season_year).slice(0, SWAPPED_SHOWN):
		out.append([row, "Played %d for %s" % [int(row["games"]), GameDB.club_name(code)], GameState.my_club])
	return out


## The players swapped with you, each in the colours of the club he is at now; nothing without any.
static func _swapped(host: Control, side: VBoxContainer, crossed: Array, type: Array) -> void:
	if crossed.is_empty():
		return
	side.add_child(UiKit.section("Players swapped"))
	var v := UiKit.vbox(UiKit.Space.TIGHT)
	v.name = "Swapped"
	side.add_child(v)
	for c in crossed:
		v.add_child(_swap_row(host, c[0], c[1], c[2], type))


## A swapped player: his name, what he did there and his years; the row opens his profile.
static func _swap_row(host: Control, row: Dictionary, what: String, club: String, type: Array) -> Control:
	var id := str(row["id"])
	var b := UiParts.RowButton.new()
	b.name = "Swap_" + id
	b.dress(UiKit.club_ink(club), UiKit.PANEL_ALT, UiKit.Space.ROOM)
	b.inset(StatsSide.EDGE + UiKit.Space.ROOM, UiKit.Space.ROOM, UiKit.Space.TIGHT)
	var g := UiKit.club_marker(club, 26.0)
	g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.row.add_child(g)
	var words := UiKit.vbox(0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.row.add_child(words)
	words.add_child(UiKit.lbl(GameDB.player_display_name(row["p"]), type[0], UiKit.TEXT, true))
	var years := "%d" % int(row["from"]) if int(row["from"]) == int(row["to"]) else "%d-%d" % [int(row["from"]), int(row["to"])]
	words.add_child(UiKit.lbl("%s, %s" % [what, years], type[1]))
	b.row.add_child(UiKit.chevron())
	b.pressed.connect(func(): ClubLink.keep(host, NameLink.open(host, id)))
	return b


## The side as it would take the field, on the shared field view and read-only,
## over the page (moved from the ladder, which now opens the page). A player
## opens his profile over the side.
const SIDE_SHEET := "ClubSide"


## Opens the club's side over host: its outlook, whether the side is named and the team board,
## whose players open their profiles.
static func open_side(host: Control, code: String) -> Control:
	var mine := code == GameState.my_club
	var box := UiKit.modal_box(host, 900.0, 0.0, _wash(code))
	var overlay := _over(host, box, SIDE_SHEET)
	var body: VBoxContainer = box["body"]
	var under := UiKit.vbox(0)
	var outlook := GameState.team_outlook(code)
	if not outlook.is_empty():
		var tl := UiKit.lbl(str(outlook["line"]), UiKit.BODY)
		tl.name = "TeamOutlook"
		under.add_child(tl)
		StatsSide.keep_company(tl, UiKit.BODY)
	var n := UiKit.lbl(_side_note(code, mine), UiKit.SECONDARY, UiKit.MUTED)
	n.name = "SideNote"
	under.add_child(n)
	body.add_child(_head(code, GameDB.club_name(code), "SideTitle", SHEET_CREST, under))
	var their: Dictionary
	if mine:
		their = {"side": GameState.current_side(), "list": GameState.my_list}
	else:
		their = GameState.opponent_side(code)
	var builder := TeamBuilder.new()
	builder.name = "TeamBuilder"
	builder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(builder)
	var wide: bool = bool(host.call("wide")) if host.has_method("wide") \
			else ScreenLayout.roomy(UiKit.view_width(host), UiKit.view_height(host))
	builder.setup(their["side"], wide, their["list"], true)
	_whole_cards(builder, wide)
	StatsAwards.fit_oval(builder, wide)
	builder.inspect.connect(func(id: String):
		for p in their["list"]:
			if str(p["id"]) == id:
				ClubLink.keep(host, NameLink.open(overlay, id))
				return)
	_close(host, box, "CloseSide")
	return overlay


## Every card of the side holds its words whole: one on the oval is as wide as its longer line
## (a man of three positions keeps them on one), so is one on a wide sheet's bench, a phone's
## grows where his wrap, and a list card's position and age wrap where two cards share the
## width, the card growing with them.
static func _whole_cards(builder: TeamBuilder, wide: bool) -> void:
	for card in builder.find_children("Spot_*", "Button", true, false):
		card.set_meta("name_w", maxf(float(card.get_meta("name_w", 0.0)), _line_wide(card)))
	for card in builder.find_children("BenchSpot_*", "Button", true, false):
		if wide:
			(card as Control).custom_minimum_size.x = maxf((card as Control).custom_minimum_size.x, _line_wide(card))
		if card.get_child_count() > 0:
			_grow_with(card as Control, card.get_child(0) as Control, UiKit.Space.CLOSE)
	var list := builder.find_child("NotSelected", true, false)
	for card in list.get_children():
		_whole_card(card)
	# The position filter lays the list out again.
	list.child_entered_tree.connect(_whole_card)


## How wide a card stands with the line under his name whole on one row (0: it has none).
static func _line_wide(card: Node) -> float:
	var w := 0.0
	for line in card.find_children("Sub_*", "Label", true, false):
		w = maxf(w, ceilf(StatsSide.wide((line as Label).text, UiKit.FINE)) + UiKit.Space.PAD)
	return w


## One of the list's cards: the line under the name wraps rather than end in dots.
static func _whole_card(card: Node) -> void:
	var third := card.find_child("Third", true, false) as Label
	if third == null:
		return
	var face := third.get_parent() as Control
	var line := face.get_child(third.get_index() - 1) as Label
	# His age stays in one piece ("20 yo").
	line.text = line.text.replace(" yo", "\u00a0yo")
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	line.add_theme_constant_override("line_spacing", -1)
	_grow_with(card as Control, face, UiKit.Space.PAD)


## Keeps a card at least as tall as the words on its `face`, `clear` px over and under them in all.
static func _grow_with(card: Control, face: Control, clear: int) -> void:
	var least := card.custom_minimum_size.y
	face.minimum_size_changed.connect(func() -> void:
		card.custom_minimum_size.y = maxf(least, face.get_combined_minimum_size().y + clear))


## Whose side it is: yours as it stands, named for this round, or projected.
static func _side_note(code: String, mine: bool) -> String:
	var season: Season = GameState.season
	if mine:
		return "Our side as it stands"
	return "Side named for this round" if season != null and not (season.selections.get(code, {}) as Dictionary).is_empty() \
			else "Projected side: picked on match day"


# ---------------------------------------------------------------------------
# The honour board (rulings no. 112)
# ---------------------------------------------------------------------------
## Every player who left your club with 150 games, a best and fairest, a
## Brownlow or a flag, newest departure first, in gold on a timber board. A name opens his
## career facts.
static func open_board(host: Control) -> Control:
	var code := GameState.my_club
	var box := UiKit.modal_box(host, BOARD_W, 0.0, _wash(code))
	var overlay := _over(host, box, BOARD_NAME)
	var body: VBoxContainer = box["body"]
	var who := UiKit.lbl("Players who left %s with 150 games, a best and fairest, a Brownlow or a flag." % GameDB.club_name(code),
			UiKit.SECONDARY)
	body.add_child(_head(code, "Honour board", "BoardTitle", SHEET_CREST, who))
	StatsSide.keep_company(who, UiKit.SECONDARY)
	var rows := HonourBoard.rows(GameState.honour_board, GameState.my_list)
	var board := Timber.new()
	body.add_child(board)
	var table := UiKit.vbox(0)
	table.name = "BoardTable"
	board.add_child(table)
	if rows.is_empty():
		var none := UiKit.lbl("No one has left the club with 150 games, a best and fairest, a Brownlow or a flag yet.",
				UiKit.BODY, UiKit.HEAD)
		none.name = "BoardEmpty"
		none.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		table.add_child(UiKit.spacer(UiKit.Space.SPREAD))
		table.add_child(none)
		table.add_child(UiKit.spacer(UiKit.Space.SPREAD))
	else:
		var wide := UiKit.view_width(host) >= BOARD_WIDE
		var columns := _columns(wide, rows)
		var names := 0.0
		if wide:
			names = _spread(rows, columns, minf(BOARD_W, UiKit.view_width(host) - 24.0) - 2.0 * (UiKit.Space.COLUMN
					+ Timber.FRAME + UiKit.Space.TIGHT + UiKit.GAP))
		table.add_child(_board_head(names, columns))
		for row in rows:
			table.add_child(_board_row(host, row, names, columns))
	_close(host, box, "CloseBoard")
	return overlay


## Dark varnished boards in a timber frame with a gold bead: what a club paints its names on.
class Timber extends MarginContainer:
	## The frame's width.
	const FRAME := 8.0

	func _init() -> void:
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		for side in ["left", "right", "top", "bottom"]:
			add_theme_constant_override("margin_" + side, int(FRAME) + UiKit.Space.TIGHT)

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), HonoursArt.Frame.WOOD)
		draw_rect(Rect2(0, 0, size.x, 1), HonoursArt.Frame.LIT)
		draw_rect(Rect2(0, 0, 1, size.y), HonoursArt.Frame.LIT)
		var inside := Rect2(Vector2.ZERO, size).grow(-FRAME)
		ClubTrophies.boards(self, inside)
		draw_rect(inside, HonoursArt.Frame.BEAD, false, 1.0)


## The board's columns after the name, [key, head, width]: each as wide as the widest thing in it.
static func _columns(wide: bool, rows: Array) -> Array:
	var cols := [["years", "Years"], ["games", "Games"], ["goals", "Goals"], ["bf", "B&F"], ["flags", "Flags"]]
	if wide:
		cols.append_array([["brownlow", "Brownlow"], ["aa", "All-Aus"]])
	for c in cols:
		var w := StatsSide.wide(str(c[1]), UiKit.SECONDARY)
		for r in rows:
			w = maxf(w, StatsSide.wide(_cell(r, str(c[0])), UiKit.BODY))
		c.append(ceilf(w))
	return cols


## Shares a wide board's row, `room` px across: the names' column is as wide as the longest of them,
## and what is left goes to the `columns` in even parts, so a man's figures start close after his name.
## Gives back the names' width.
static func _spread(rows: Array, columns: Array, room: float) -> float:
	var longest := 0.0
	for r in rows:
		longest = maxf(longest, ceilf(StatsSide.wide(_row_name(r), UiKit.NAME)) + 2.0)
	var left := room - UiKit.Space.WIDE * columns.size()
	for c in columns:
		left -= float(c[2])
	var more := floorf(maxf(0.0, left - longest) / columns.size())
	for c in columns:
		c[2] = float(c[2]) + more
	return minf(longest, left)


## A row of the board's columns, right-aligned; `row` empty for their heads.
static func _cells(row: Dictionary, wide: bool, columns: Array) -> HBoxContainer:
	var h := UiKit.hbox(UiKit.Space.WIDE if wide else UiKit.GAP)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.alignment = BoxContainer.ALIGNMENT_END
	for col in columns:
		var l := UiKit.line(str(col[1]), UiKit.SECONDARY, GOLD, true) if row.is_empty() \
				else UiKit.line(_cell(row, str(col[0])), UiKit.BODY, UiKit.HEAD, true)
		l.custom_minimum_size.x = float(col[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		h.add_child(l)
	return h


## The heads over the board's columns; the names' column is `names` px wide (0: a phone).
static func _board_head(names: float, columns: Array) -> Control:
	var wide := names > 0.0
	var face := MarginContainer.new()
	face.name = "BoardHead"
	for side in ["left", "right"]:
		face.add_theme_constant_override("margin_" + side, UiKit.GAP)
	var h := UiKit.hbox(UiKit.Space.WIDE)
	h.custom_minimum_size.y = UiKit.px(28)
	if wide:
		var name_l := UiKit.line("Player", UiKit.SECONDARY, GOLD, true)
		name_l.custom_minimum_size.x = names
		h.add_child(name_l)
	var heads := _cells({}, wide, columns)
	if not wide:
		heads.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(heads)
	face.add_child(h)
	return face


## A player on the board, a tap to his facts, his name in a column `names` px wide. A phone (0) has
## no room for a name beside five figures: the name takes its own line, then the honours it has no
## column for, then the figures under their heads.
static func _board_row(host: Control, row: Dictionary, names: float, columns: Array) -> Control:
	var wide := names > 0.0
	var b := UiParts.RowButton.new()
	b.name = "Board_" + str(row["id"])
	b.dress(Color.TRANSPARENT, Color.TRANSPARENT, UiKit.GAP)
	b.inset(UiKit.GAP, UiKit.GAP, UiKit.Space.TIGHT if wide else UiKit.GAP)
	# A fine gold line between one man and the next.
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		var face := b.get_theme_stylebox(state) as StyleBoxFlat
		face.border_width_top = 1
		face.border_color = Color(GOLD, 0.35)
	var who := UiKit.fit_line(UiKit.name_forms(_row_name(row)), UiKit.NAME, GOLD, true)
	who.name = "BoardName"
	b.row.add_child(who)
	if wide:
		who.size_flags_horizontal = Control.SIZE_FILL
		who.custom_minimum_size.x = names
		b.row.add_theme_constant_override("separation", UiKit.Space.WIDE)
		b.row.add_child(_cells(row, wide, columns))
	else:
		var extra := _extra_honours(row)
		if extra != "":
			var el := UiKit.lbl(extra, UiKit.SECONDARY, UiKit.HEAD)
			el.name = "BoardHonours"
			b.under(el)
		b.under(_cells(row, wide, columns))
	b.pressed.connect(func(): open_row(host, row))
	return b


## "Brownlow 2031, All-Australian 2030, 2032": the honours a phone row has no column for.
static func _extra_honours(row: Dictionary) -> String:
	var parts := []
	for pair in [["brownlow", "Brownlow"], ["aa", "All-Australian"]]:
		var ys: Array = row.get(pair[0], [])
		if not ys.is_empty():
			parts.append("%s %s" % [pair[1], ", ".join(ys.map(func(y): return str(y)))])
	return ", ".join(parts)


## The board row's player name.
static func _row_name(row: Dictionary) -> String:
	return GameDB.player_display_name(row.get("card", {}))


## Every empty cell on the board, whatever the column: none, or none on record.
const NONE := "-"


## A board cell's text: his years with you, games or goals, or how many of an honour; NONE for
## nothing.
static func _cell(row: Dictionary, key: String) -> String:
	match key:
		"years":
			# His years with you: to his last season here, which a player who
			# left you and retired elsewhere later still reads right.
			var a := int(row.get("from", 0))
			var b := int(row.get("to", 0)) if int(row.get("to", 0)) > 0 else int(row.get("left", 0))
			if a <= 0:
				return "to %d" % b if b > 0 else NONE
			return str(a) if a == b else "%d-%02d" % [a, b % 100]
		"games", "goals":
			# Not on record (an old save's row) or none: the same dash.
			var n := int(row.get(key, 0))
			return NONE if n <= 0 else str(n)
		_:
			var n := (row.get(key, []) as Array).size()
			return str(n) if n > 0 else NONE


## His profile when he is still in the game (a list or the free agents); his
## career facts when he has left it. Never the league's data record, which
## would show a retired player as he was in his first season.
static func open_row(host: Control, row: Dictionary) -> Control:
	var id := str(row.get("id", ""))
	var gone: bool = ["retired", "medical"].has(str(row.get("how", ""))) or GameState.departed_names.has(id)
	if not gone and not GameState._any_player(id).is_empty():
		return ClubLink.keep(host, NameLink.open(host, id))
	return open_facts(host, row)


## How tall an honour stands on a board player's sheet (px).
const FACTS_TALL := 104.0


## Opens a board player's facts: his name and how he left, his games and goals, his honours on
## a shelf with their years, and what the club remembers.
static func open_facts(host: Control, row: Dictionary) -> Control:
	var code := GameState.my_club
	var box := UiKit.modal_box(host, 560.0, 0.0, _wash(code))
	var overlay := _over(host, box, FACTS_NAME)
	var v: VBoxContainer = box["body"]
	var how := _how(row)
	var left := UiKit.lbl(how, UiKit.BODY) if how != "" else null
	v.add_child(_head(code, _row_name(row), "FactsName", SHEET_CREST, left))
	if left != null:
		StatsSide.keep_company(left, UiKit.BODY)
	var figures := _facts_head(row)
	figures.name = "FactsHead"
	v.add_child(figures)
	var shelf := ClubTrophies.Cabinet.new(code)
	shelf.name = "FactsShelf"
	for h in [["flags", "premiership_flag", "Premiership"], ["brownlow", "league_bnf_medal", "Brownlow Medal"],
			["bf", "club_bnf", "Best and fairest"], ["aa", "all_australian", "All-Australian"]]:
		var ys: Array = row.get(h[0], [])
		if ys.is_empty():
			continue
		var art := ClubTrophies.premiership(FACTS_TALL, code, 0) if str(h[0]) == "flags" \
				else ClubTrophies.hang(ClubTrophies.shown(str(h[1]), FACTS_TALL, code, 0, str(h[2])), str(h[1]))
		shelf.add_child(ClubTrophies.standing(art, FACTS_TALL, str(h[2]), ", ".join(ys.map(func(y): return str(y)))))
	if shelf.get_child_count() > 0:
		v.add_child(shelf)
	else:
		shelf.free()
	var facts: Array = row.get("facts", [])
	if not facts.is_empty():
		v.add_child(UiKit.section("What the club remembers"))
		var ink := UiKit.club_ink(code, UiKit.PANEL)
		for f in facts:
			v.add_child(UiParts.point(UiKit.lbl(str(f), UiKit.BODY), ink))
	_close(host, box, "CloseFacts")
	return overlay


## His years with the club, games and goals as figures, or only when he left where his games are
## not on record.
static func _facts_head(row: Dictionary) -> Control:
	var g := int(row.get("games", -1))
	var k := int(row.get("goals", -1))
	if g < 0:
		return UiKit.lbl("With the club until %d" % int(row.get("left", 0)), UiKit.BODY, UiKit.TEXT, true)
	return UiParts.stat_strip([[_cell(row, "years"), "Years"], [g, "Game" if g == 1 else "Games"], [k, "Goal" if k == 1 else "Goals"]])


## How he left the club, in a sentence ("" when unknown).
static func _how(row: Dictionary) -> String:
	match str(row.get("how", "")):
		"retired":
			return "Retired after the %d season." % int(row.get("left", 0))
		"medical":
			return "Retired on medical advice during the %d season, after repeated concussions." % int(row.get("left", 0))
		"delisted":
			return "Delisted after the %d season." % int(row.get("left", 0))
		"free_agent":
			# Free agency from 2012 (EraRules); before it, a player who went is delisted.
			var left := int(row.get("left", 0))
			return ("Left as a free agent after the %d season." if EraRules.on("free_agency", left)
					else "Delisted after the %d season.") % left
		"moved":
			var to := str(row.get("to_club", ""))
			return "Left for %s after the %d season." % [GameDB.club_name(to), int(row.get("left", 0))] if to != "" \
					else "Left the club after the %d season." % int(row.get("left", 0))
	return ""
