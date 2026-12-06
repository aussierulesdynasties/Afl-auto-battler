extends Control
## Choose your state league club (TODO row 128, the state league start): the
## standalone clubs of the VFL, SANFL and WAFL, a league to a tab. Each tile
## gives the club's 2026 ladder finish and where its list ranks on paper in its
## league for the coming season (StateJob.ranks), never which is better. A tap
## opens the sheet with the board's goal for the year (StateJob.first_goal);
## Take signs, saves the career for the first time and opens the State Hub.
##
## Main runs the 2026 National Draft and opens the pre-season before this
## screen, so the aligned and reserves sides already hold their AFL clubs'
## spare men when the lists are ranked. Nothing is saved while you choose
## (GameState.state_picking); Back drops the unsaved career and returns to
## the new career's options with the state start still picked.

## The three leagues, a tab each: [key, label].
const LEAGUES := [["VFL", "VFL"], ["SANFL", "SANFL"], ["WAFL", "WAFL"]]

## The league on show.
var _league := "VFL"
## The page's column, rebuilt by _build.
var _root: VBoxContainer
## Each league's list ranks, worked out once: league -> {code: rank}.
var _ranks := {}
## The tile grid's columns when last built.
var _built_cols := 0


## Builds the picker, or goes to the main menu when no state start is waiting.
func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if not GameState.state_picking or GameState.season == null:
		Router.replace("main")
		return
	UiKit.club_override = ""
	StateLists.ensure(GameState)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	UiKit.apply_insets(margin, 12)
	add_child(margin)
	_root = UiKit.vbox(UiKit.Space.EASY)
	margin.add_child(_root)
	get_viewport().size_changed.connect(func():
		if is_inside_tree() and _columns() != _built_cols:
			_build())
	_build()


## Android Back and Escape: an open club sheet closes first; otherwise the
## same as the top bar's back.
func handle_back() -> bool:
	var sheet := find_child("StatePickSheet", true, false)
	if sheet != null and not sheet.is_queued_for_deletion():
		sheet.queue_free()
		return true
	return _back()


## Drops the unsaved career and returns to the new career's options, the state
## start still picked.
func _back() -> bool:
	GameState.reset()
	GameState.new_career_setup_requested = true
	GameState.new_career_state_requested = true
	Router.replace("main")
	return true


## One tile on a narrow phone, up to four on a PC (as Choose your club).
func _columns() -> int:
	var w := UiKit.view_width(self)
	if w < 360.0:
		return 1
	if w < 760.0:
		return 2
	return 3 if w < 1060.0 else 4


## This league's list ranks, worked out on first sight.
func _ranks_of(id: String) -> Dictionary:
	if not _ranks.has(id):
		_ranks[id] = StateJob.ranks(GameState, id)
	return _ranks[id]


## The page: the title, the line, the league tabs and the league's clubs.
func _build() -> void:
	UiKit.clear(_root)
	_built_cols = _columns()
	_root.add_child(UiKit.top_bar("Choose your club", true, null, _back))
	var intro := UiKit.lbl("Every AFL club starts %d with its own staff. Coach a state club and earn a senior AFL job."
			% int(GameState.season_year), UiKit.SECONDARY, UiKit.TEXT)
	intro.name = "StatePickIntro"
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_root.add_child(intro)
	_root.add_child(UiKit.segmented("StateLeague", LEAGUES, _league, func(k: String):
		_league = k
		_build()))
	var n := GameDB.league_clubs(_league).size()
	var finals := int(GameDB.state_leagues.get(_league, {}).get("finals_teams", 0))
	var about := UiKit.lbl("%d clubs in the %s. The top %d play finals." % [n, _league, finals],
			UiKit.SECONDARY, UiKit.MUTED)
	about.name = "StatePickLeague"
	_root.add_child(about)
	var grid := GridContainer.new()
	grid.name = "StateGrid"
	grid.columns = _built_cols
	grid.add_theme_constant_override("h_separation", UiKit.Space.ROOM)
	grid.add_theme_constant_override("v_separation", UiKit.Space.ROOM)
	var page := UiKit.scroll(grid)
	page.name = "StatePickScroll"
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root.add_child(page)
	var codes: Array = StateJob.standalone(_league)
	codes.sort_custom(func(a, b): return GameDB.club_name(str(a)) < GameDB.club_name(str(b)))
	var ranks := _ranks_of(_league)
	for code in codes:
		grid.add_child(_tile(str(code), int(ranks.get(code, 0)), n))


## A club's tile: its guernsey and code, its 2026 finish, its name, its ground
## and where its list ranks.
func _tile(code: String, rank: int, n: int) -> Button:
	var b := UiKit.btn("", UiKit.NAME)
	b.name = "StatePick_" + code
	b.custom_minimum_size = Vector2(0, 104)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var inner := MarginContainer.new()
	inner.set_anchors_preset(Control.PRESET_FULL_RECT)
	for edge in ["left", "right", "top", "bottom"]:
		inner.add_theme_constant_override("margin_" + edge, 12)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(inner)
	var v := UiKit.vbox(UiKit.Space.SNUG)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(v)
	var row := UiKit.hbox(UiKit.GAP)
	v.add_child(row)
	row.add_child(UiKit.club_badge(code, 13, true))
	var finish := UiKit.lbl(_finish_short(code), UiKit.SMALL, UiKit.EMPH)
	finish.name = "Finish"
	finish.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	finish.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(finish)
	var title := UiKit.lbl(GameDB.club_name(code), UiKit.HEADING, UiKit.club_name_colour(UiKit.club_ink(code)), true)
	title.name = "ClubName"
	v.add_child(title)
	v.add_child(UiKit.ellipsis(str(GameDB.state_clubs[code].get("ground", "")), UiKit.SMALL, UiKit.MUTED))
	var list := UiKit.lbl(_rank_line(rank, n), UiKit.SMALL, UiKit.TEXT)
	list.name = "ListRank"
	v.add_child(list)
	_ignore_mouse(inner)
	# A button does not size to its children: the tile is as tall as its lines.
	inner.minimum_size_changed.connect(func():
		b.custom_minimum_size.y = inner.get_combined_minimum_size().y)
	b.pressed.connect(_confirm.bind(code))
	return b


## "2nd in 2026": the club's place on its league's home-and-away ladder.
func _finish_short(code: String) -> String:
	var row: Dictionary = GameDB.state_ladder.get(code, {})
	if row.is_empty():
		return ""
	return "%s in %d" % [GameState.ordinal(int(row["pos"])), GameDB.DATA_SEASON]


## "List 3rd of 21 on paper".
func _rank_line(rank: int, n: int) -> String:
	return "List %s of %d on paper" % [GameState.ordinal(rank), n] if rank > 0 else ""


## The tile's insides let a tap through to the tile.
func _ignore_mouse(node: Node) -> void:
	for c in node.get_children():
		if c is Control:
			(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ignore_mouse(c)


## The sheet before you sign: the club's 2026, its list and the board's goal
## for the year; Take signs, Back closes it.
func _confirm(code: String) -> void:
	var full_name := GameDB.club_name(code)
	var id := str(GameDB.state_clubs[code]["league"])
	var n := GameDB.league_clubs(id).size()
	var rank := int(_ranks_of(id).get(code, 0))
	var box := UiKit.modal_box(self, 460.0, 0.0, GameDB.club_colours(code)[0])
	var overlay: Control = box["overlay"]
	overlay.name = "StatePickSheet"
	UiKit.close_on_outside_tap(box)
	var v: VBoxContainer = box["body"]
	v.add_child(UiKit.club_title("Coach %s?" % full_name, UiKit.H1, code, UiKit.PANEL))
	var lines := []
	var row: Dictionary = GameDB.state_ladder.get(code, {})
	if not row.is_empty():
		lines.append(["Finish", "%s finished %s in %d, %d-%d-%d." % [GameDB.club_short(code),
				GameState.ordinal(int(row["pos"])), GameDB.DATA_SEASON, int(row["w"]), int(row["l"]), int(row["d"])]])
	if rank > 0:
		lines.append(["List", "Its list ranks %s of %d in the %s on paper." % [GameState.ordinal(rank), n, id]])
	var goal := StateJob.first_goal(GameState, code, rank)
	if not goal.is_empty():
		lines.append(["Goal", "The board's goal for %d: %s." % [int(GameState.season_year), str(goal["text"]).to_lower()]])
	for line in lines:
		var l := UiKit.lbl(str(line[1]), UiKit.BODY, UiKit.TEXT)
		l.name = "Sheet" + str(line[0])
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(l)
	var buttons := UiKit.hbox(UiKit.GAP)
	box["footer"].add_child(buttons)
	var back := UiKit.btn("Back", UiKit.NAME)
	back.name = "StatePickCancel"
	back.pressed.connect(func(): overlay.queue_free())
	var go := UiKit.btn("Take %s" % GameDB.club_short(code), UiKit.NAME, true)
	go.name = "StatePickTake"
	go.pressed.connect(_take.bind(code))
	for b in [back, go]:
		(b as Control).custom_minimum_size = Vector2(0, 48)
		(b as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		buttons.add_child(b)


## Signs with `code`: the state job starts, the career saves for the first time
## and the State Hub opens.
func _take(code: String) -> void:
	if not StateJob.begin(GameState, code):
		return
	GameState.state_picking = false
	GameState.save_career()
	Router.replace("state_hub")
