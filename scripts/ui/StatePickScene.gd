extends Control
## Choose your state league club (TODO row 128, the state league start): the
## standalone clubs of the VFL, SANFL and WAFL, a league to a tab, as Choose
## your club shows the AFL's (DraftScene): the ground at dusk, and across its
## turf every club's guernsey pegged on the line, with its 2026 ladder finish
## and where its list ranks on paper in its league for the coming season
## (StateJob.ranks), never which is better. A tap looks at a club: the foot of
## the page says its record, its ground and the board's goal for the year
## (StateJob.first_goal). Take signs, saves the career for the first time and
## opens the State Hub.
##
## Main runs the 2026 National Draft and opens the pre-season before this
## screen, so the aligned and reserves sides already hold their AFL clubs'
## spare men when the lists are ranked. Nothing is saved while you choose
## (GameState.state_picking); Back drops the unsaved career and returns to
## the new career's options with the state start still picked.

## The ground at dusk, and the AFL picker's pegged guernsey and low sign.
const Dusk := preload("res://scripts/ui/DuskGround.gd")
const AflPicker := preload("res://scripts/ui/DraftScene.gd")
const Parts := preload("res://scripts/ui/DraftParts.gd")
## The three leagues, a tab each: [key, label].
const LEAGUES := [["VFL", "VFL"], ["SANFL", "SANFL"], ["WAFL", "WAFL"]]
## The width from which the page is laid out wide, and the height under which a phone lies on its
## side: a plain title bar there, for the guernseys need the height.
const WIDE := 700.0
const LOW := 480.0
## How small and how big a guernsey may be.
const LEAST := 52.0
const MOST := 240.0
## The guernsey beside a club's figures at the foot of a wide page.
const FOOT_CREST := 58.0
## The least room the board's goal takes beside those figures on one line.
const GOAL_W := 196.0
## The air between two lines of a wrapped label.
const LINE_AIR := 3.0
## What stands in the foot before a club is looked at.
const ASK := "Pick a club to look it over."

## The league on show.
var _league := "VFL"
## The club looked at, before you take it ("" for none).
var _looked := ""
## The page's column, rebuilt by _build.
var _root: VBoxContainer
## Each club's cell on show, by code.
var _cells := {}
## The foot of the page: what this start is, or the club looked at.
var _foot: PanelContainer
## Each league's list ranks, worked out once: league -> {code: rank}.
var _ranks := {}
## Each club's goal in words, worked out once (_goal_line).
var _goals := {}


## Builds the picker, or goes to the main menu when no state start is waiting.
func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if not GameState.state_picking or GameState.season == null:
		Router.replace("main")
		return
	UiKit.club_override = ""
	StateLists.ensure(GameState)
	_root = UiKit.vbox(0)
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	get_viewport().size_changed.connect(func():
		if is_inside_tree():
			_build())
	_build()


## The colours of a club only looked at stay on this page; the State Hub sets its own.
func _exit_tree() -> void:
	if Router.current() != "state_hub":
		UiKit.club_override = ""


## Android Back and Escape: a club looked at goes back on the line first; otherwise the same as the
## page's Back arrow.
func handle_back() -> bool:
	if _looked != "":
		_look_at("")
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


## The window inside its safe insets.
func _area() -> Vector2:
	var safe := ScreenLayout.safe_insets()
	return Vector2(UiKit.view_width(self) - safe.x - safe.z, UiKit.view_height(self) - safe.y - safe.w)


## This league's list ranks, worked out on first sight.
func _ranks_of(id: String) -> Dictionary:
	if not _ranks.has(id):
		_ranks[id] = StateJob.ranks(GameState, id)
	return _ranks[id]


## The page: the ground at dusk, the leagues' tabs, the league's guernseys on their lines and, at
## the foot, what this start is or the club looked at.
func _build() -> void:
	UiKit.clear(_root)
	_cells = {}
	var area := _area()
	_root.add_child(_sky(area))
	_root.add_child(_inset(_tabs(area), 0, 0))
	var rack := _rack(area)
	var turf := _inset(rack, UiKit.GAP, UiKit.Space.CLOSE)
	turf.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var page := UiKit.scroll(turf)
	page.name = "StatePickScroll"
	page.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	page.resized.connect(_fit.bind(page, rack))
	_root.add_child(page)
	_foot = PanelContainer.new()
	_foot.name = "StatePickFoot"
	_foot.custom_minimum_size.y = _foot_h(area)
	_root.add_child(_inset(_foot, 0, UiKit.GAP + ceili(ScreenLayout.safe_insets().w)))
	_look_at(_looked if _cells.has(_looked) else "")


## `child` with the page's side margins, `over` and `under` it.
func _inset(child: Control, over: int, under: int) -> MarginContainer:
	var safe := ScreenLayout.safe_insets()
	var side := UiKit.Space.COLUMN if _area().x >= WIDE else UiKit.Space.ROOM
	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_theme_constant_override("margin_left", side + ceili(safe.x))
	m.add_theme_constant_override("margin_right", side + ceili(safe.z))
	m.add_theme_constant_override("margin_top", over)
	m.add_theme_constant_override("margin_bottom", under)
	m.add_child(child)
	return m


## The top of the page: the ground at dusk with the page's name on its board; on a phone on its side
## a title bar.
func _sky(area: Vector2) -> Control:
	if area.y < LOW:
		var bar := _inset(UiKit.top_bar("Choose your club", true, null, _back),
				UiKit.Space.TIGHT + ceili(ScreenLayout.safe_insets().y), 0)
		bar.draw.connect(func() -> void: Dusk.Ground.mow(bar, UiKit.view_width(self), bar.size.y, UiKit.view_height(self)))
		return bar
	var tall := 112.0 if area.y < 680.0 else 168.0
	if area.x < WIDE:
		tall = 104.0 if area.y < 700.0 else 124.0
	var ground: Dusk.Ground = AflPicker.LowGround.new() if tall < 120.0 else Dusk.Ground.new()
	ground.setup(tall, UiKit.team_button(), "Choose your club", "VFL, SANFL and WAFL, %d season" % int(GameState.season_year),
			_back, "%d season" % int(GameState.season_year))
	if area.x < WIDE:
		# Close to the edge, clear of the goal post.
		(ground.find_child("TopBarBack", true, false).get_parent() as Control).position.x = \
				UiKit.Space.TIGHT + ScreenLayout.safe_insets().x
	return ground


## The three leagues' tabs; beside them on a wide page how the one on show runs (a phone says it at
## the foot, until a club is looked at).
func _tabs(area: Vector2) -> Control:
	var tabs := UiKit.segmented("StateLeague", LEAGUES, _league, func(k: String):
		_league = k
		_looked = ""
		UiKit.club_override = ""
		_build())
	if area.x < WIDE:
		return UiKit.strip(tabs)
	var runs := UiKit.lbl("%d clubs in the %s. The top %d play finals." % [_clubs(), _league, _finalists()], UiKit.BODY, UiKit.TEXT)
	runs.name = "StatePickLeague"
	var row := UiKit.hbox(UiKit.Space.GUTTER)
	row.add_child(tabs)
	runs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	runs.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(runs)
	return row


## How many clubs the league on show has.
func _clubs() -> int:
	return GameDB.league_clubs(_league).size()


## And how many of them play finals.
func _finalists() -> int:
	return int((GameDB.state_leagues.get(_league, {}) as Dictionary).get("finals_teams", 0))


## The league's clubs in rows across the page, by name.
func _rack(area: Vector2) -> GridContainer:
	var grid := GridContainer.new()
	grid.name = "StateGrid"
	grid.columns = 4 if area.x >= WIDE else (2 if UiParts.one_column() else 3)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 0)
	grid.add_theme_constant_override("v_separation", UiKit.Space.TIGHT)
	var codes: Array = StateJob.standalone(_league)
	codes.sort_custom(func(a, b): return GameDB.club_name(str(a)) < GameDB.club_name(str(b)))
	var cell := (area.x - 2.0 * (UiKit.Space.COLUMN if area.x >= WIDE else UiKit.Space.ROOM)) / grid.columns - 2.0 * UiKit.Space.TIGHT
	# A wide page says both facts on one line, where the longest of them fits its cell with air either side.
	var one_line := area.x >= WIDE and _widest(codes.map(func(c): return "  ·  ".join(_facts(str(c)))),
			UiKit.SECONDARY, UiKit.FONT) <= cell - UiKit.Space.COLUMN
	for i in codes.size():
		var at := i % grid.columns
		# A name too long for its cell takes a second line, and then every name in its row has the room of two.
		var row := codes.slice(i - at, i - at + grid.columns)
		var lines := 2 if row.any(func(c): return _widest([GameDB.club_name(str(c))], UiKit.BODY) > cell) else 1
		grid.add_child(_cell(str(codes[i]), at == 0, at == grid.columns - 1 or i == codes.size() - 1, lines, one_line))
	return grid


## A club on the line: its guernsey, its name in its own ink, and its last finish and its list's
## rank, side by side when `one_line`. `first` and `last`: at an end of its row, where the line runs
## on. `lines`: how many its name has room for.
func _cell(code: String, first: bool, last: bool, lines: int, one_line: bool) -> Button:
	var b := UiKit.btn("", UiKit.BODY)
	b.name = "StatePick_" + code
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.tooltip_text = GameDB.club_name(code)
	var v := UiKit.vbox(0)
	v.name = "Club"
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_top = UiKit.Space.SLIM
	b.add_child(v)
	v.add_child(AflPicker.Hung.new(UiKit.club_marker(code, LEAST), first, last))
	# The words stand clear of those on either side; the line over them runs on.
	var clear := MarginContainer.new()
	for side in ["left", "right"]:
		clear.add_theme_constant_override("margin_" + side, UiKit.Space.TIGHT)
	v.add_child(clear)
	var words := UiKit.vbox(0)
	words.name = "Words"
	clear.add_child(words)
	var said := UiKit.lbl(GameDB.club_name(code), UiKit.BODY, UiKit.TEXT, true)
	said.name = "ClubName"
	said.custom_minimum_size.y = ceilf(UiKit.BOLD.get_height(UiKit.px(UiKit.BODY)) + LINE_AIR) * lines
	said.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	words.add_child(said)
	var facts := _facts(code)
	if one_line:
		facts = PackedStringArray(["  ·  ".join(facts)])
	for i in facts.size():
		var fact := UiKit.line(str(facts[i]), UiKit.SECONDARY, UiKit.TEXT)
		fact.name = ["Finish", "ListRank"][i]
		words.add_child(fact)
	for l: Label in words.get_children():
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ignore_mouse(v)
	b.pressed.connect(func(): _look_at("" if _looked == code else code))
	UiKit.feel(b, "tick")
	_cells[code] = b
	return b


## What a cell says of a club under its name: its last finish and its list's rank, those there are.
func _facts(code: String) -> PackedStringArray:
	return PackedStringArray([_finish_short(code), _rank_line(int(_ranks_of(_league).get(code, 0)))].filter(func(w): return w != ""))


## A cell's insides let a tap through to the cell.
func _ignore_mouse(node: Node) -> void:
	for c in node.get_children():
		if c is Control:
			(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ignore_mouse(c)


## A club's cell as it looks when it is the one looked at (`on`), or not.
func _dress(b: Button, code: String, on: bool) -> void:
	var lit := UiKit.style(UiKit.SURFACE, 0, 4, UiKit.club_ink(code, UiKit.SURFACE))
	lit.set_border_width_all(2)
	b.add_theme_stylebox_override("normal", lit if on else StyleBoxEmpty.new())
	for state in ["hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(state, lit if on else UiKit.row_hover(0.10 if state == "hover" else 0.16, 4))
	(b.find_child("ClubName", true, false) as Label).add_theme_color_override("font_color",
			UiKit.club_name_colour(UiKit.club_ink(code, UiKit.SURFACE if on else UiKit.BG)))


## Sizes the guernseys to the room their page has, so every row of them shows where it can.
func _fit(page: ScrollContainer, rack: GridContainer) -> void:
	var rows := ceili(float(rack.get_child_count()) / float(rack.columns))
	# What each row takes besides its guernseys: the line they hang from, and its clubs' words.
	var overs: Array[float] = []
	for i in rows:
		var words := 0.0
		for b: Button in rack.get_children().slice(i * rack.columns, (i + 1) * rack.columns):
			var tall := 0.0
			for l: Label in b.find_child("Words", true, false).get_children():
				# A name's own room is set (_cell): a label that wraps has no height to read before it is laid out.
				tall += l.custom_minimum_size.y if l.custom_minimum_size.y > 0.0 else l.get_combined_minimum_size().y
			words = maxf(words, tall)
		overs.append(AflPicker.Hung.DROP + words + UiKit.GAP)
	var room: float = overs.reduce(func(left, over): return left - over - UiKit.Space.TIGHT, page.size.y - UiKit.GAP - UiKit.Space.CLOSE)
	var s := floorf(minf(room / rows, page.size.x / rack.columns - 2.0 * UiKit.Space.COLUMN))
	# Where the smallest still run past the foot, a wide page shows its bar; a phone's next row says it.
	page.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE if s < LEAST and page.size.x >= WIDE \
			else ScrollContainer.SCROLL_MODE_SHOW_NEVER
	s = clampf(s, LEAST, MOST)
	for i in rack.get_child_count():
		var b := rack.get_child(i) as Button
		(b.get_node("Club/Hung") as AflPicker.Hung).fit(s)
		b.custom_minimum_size.y = s + overs[floori(float(i) / rack.columns)]


## "2nd in 2026": the club's place on its league's home-and-away ladder.
func _finish_short(code: String) -> String:
	var row: Dictionary = GameDB.state_ladder.get(code, {})
	if row.is_empty():
		return ""
	return "%s in %d" % [GameState.ordinal(int(row["pos"])), GameDB.DATA_SEASON]


## "List 3rd on paper".
func _rank_line(rank: int) -> String:
	return "List %s on paper" % GameState.ordinal(rank) if rank > 0 else ""


## How wide the widest of `words` is at `fs`.
func _widest(words: Array, fs: int, font := UiKit.BOLD) -> float:
	return words.reduce(func(most, w): return maxf(most, font.get_string_size(str(w), HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(fs)).x), 0.0)


## How tall `text` stands in `fs` on lines of `w`.
func _tall(text: String, fs: int, w: float, font := UiKit.FONT) -> float:
	var each := font.get_height(UiKit.px(fs))
	return roundf(font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, w, UiKit.px(fs)).y / each) * (each + LINE_AIR)


## How tall the foot is from the start, so the guernseys stay where they are when a club is looked at:
## the most any club of the league, or the page before one is picked, needs.
func _foot_h(area: Vector2) -> float:
	var strip := 2.0 * UiKit.GAP + UiKit.DISPLAY.get_height(UiKit.px(UiKit.NUMBER)) + UiKit.FONT.get_height(UiKit.px(UiKit.FINE))
	if area.x < WIDE:
		var w := area.x - 2.0 * (UiKit.Space.ROOM + UiKit.Space.ROOM)
		var goals := _cells.keys().reduce(func(most, c): return maxf(most, _tall(_goal_line(str(c)), UiKit.BODY, w)), 0.0) as float
		var club := UiKit.section_height() + _tall("A", UiKit.SECONDARY, w) + strip + goals + 48.0 + 3.0 * UiKit.Space.CLOSE
		var ask := _tall(ASK, UiKit.SECTION_HEAD, w, UiKit.DISPLAY) + _tall(_intro(), UiKit.NAME, w) + strip + 2.0 * UiKit.GAP
		return ceilf(maxf(club, ask) + 2.0 * UiKit.Space.ROOM)
	var one := maxf(FOOT_CREST, strip) + 2.0 * UiKit.Space.ROOM
	return ceilf(one if _one_line(area) else one + UiKit.GAP + 48.0)


## What this start is.
func _intro() -> String:
	return "Every AFL club starts %d with its own staff. Coach a state club and earn a senior AFL job." % int(GameState.season_year)


## "The board's goal for 2027: make the finals.", "" for a club with none.
func _goal_line(code: String) -> String:
	if not _goals.has(code):
		var goal := StateJob.first_goal(GameState, code, int(_ranks_of(_league).get(code, 0)))
		_goals[code] = "" if goal.is_empty() else "The board's goal for %d: %s." % [int(GameState.season_year),
				str(goal.get("text", "")).to_lower()]
	return _goals[code]


## True where a wide page has the room to say any of the league's clubs, its goal and its buttons on
## one line.
func _one_line(area: Vector2) -> bool:
	var room := area.x - 2.0 * (UiKit.Space.COLUMN + UiKit.Space.ROOM)
	for code: String in _cells:
		var need := FOOT_CREST + GOAL_W + UiKit.GAP + 4.0 * UiKit.Space.COLUMN
		need += maxf(_widest([GameDB.club_name(code)], UiKit.SECTION_HEAD, UiKit.DISPLAY),
				_widest([_ground(code)], UiKit.SECONDARY, UiKit.FONT))
		need += _strip_w(_figures(code))
		need += _button_w("Close") + _button_w("Take " + GameDB.club_name(code))
		if need > room:
			return false
	return true


## The room a club's `figures` need side by side on their strip.
func _strip_w(figures: Array) -> float:
	var out := 2.0 * UiKit.GAP + 2.0 * UiKit.Space.CLOSE * (figures.size() - 1)
	for one: Array in figures:
		out += maxf(_widest([one[0]], UiKit.NUMBER, UiKit.DISPLAY), _widest([one[1]], UiKit.FINE, UiKit.FONT))
	return out


## How wide a button saying `words` is at the foot of a wide page.
func _button_w(words: String) -> float:
	return maxf(120.0, _widest([words], UiKit.NAME) + 2.0 * UiKit.Space.WIDE)


## The club's home ground.
func _ground(code: String) -> String:
	return str(GameDB.state_clubs[code].get("ground", ""))


## A club in figures: where it finished and what it won and lost, and where its list ranks:
## [[figure, what it is, its label's name]...].
func _figures(code: String) -> Array:
	var clubs := _clubs()
	var out := []
	var row: Dictionary = GameDB.state_ladder.get(code, {})
	if not row.is_empty():
		out.append([GameState.ordinal(int(row["pos"])), "of %d in %d" % [clubs, GameDB.DATA_SEASON], "SheetFinish"])
		if int(row["d"]) > 0:
			out.append(["%d-%d-%d" % [int(row["w"]), int(row["l"]), int(row["d"])], "won, lost, drawn", "SheetRecord"])
		else:
			out.append(["%d-%d" % [int(row["w"]), int(row["l"])], "won, lost", "SheetRecord"])
	var rank := int(_ranks_of(_league).get(code, 0))
	if rank > 0:
		out.append([GameState.ordinal(rank), "list, of %d" % clubs if UiParts.one_column() else "list on paper, of %d" % clubs,
				"SheetList"])
	return out


## Looks at a club ("" at none): its cell is lit, and the foot of the page says what it has and holds
## the button that takes it.
func _look_at(code: String) -> void:
	for c: String in _cells:
		_dress(_cells[c], c, c == code)
	_looked = code
	UiKit.club_override = code   # the button that takes it wears its colours
	_foot.custom_minimum_size.y = maxf(_foot.custom_minimum_size.y, _foot.size.y)
	UiKit.clear(_foot)
	_foot.add_theme_stylebox_override("panel", UiKit.card_box(
			Color.TRANSPARENT if code == "" else UiKit.club_ink(code, UiKit.PANEL), UiKit.Space.ROOM, UiKit.PANEL))
	_foot.add_child(_start() if code == "" else _club_card(code))


## What this start is, until a club is looked at; on a phone over how the league on show runs.
func _start() -> Control:
	var wide := _area().x >= WIDE
	var box: BoxContainer = UiKit.hbox(UiKit.Space.GUTTER) if wide else UiKit.vbox(UiKit.GAP)
	var ask := UiKit.heading(ASK, UiKit.HEADING if wide else UiKit.SECTION_HEAD)
	ask.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if wide:
		ask.autowrap_mode = TextServer.AUTOWRAP_OFF
	box.add_child(ask)
	var intro := UiKit.lbl(_intro(), UiKit.BODY if wide else UiKit.NAME, UiKit.TEXT)
	intro.name = "StatePickIntro"
	intro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	intro.size_flags_vertical = Control.SIZE_SHRINK_CENTER if wide else Control.SIZE_EXPAND_FILL
	box.add_child(intro)
	if not wide:
		var runs := Parts.figures([[str(_clubs()), "clubs in the " + _league], ["Top %d" % _finalists(), "play finals"]])
		runs.name = "StatePickLeague"
		box.add_child(runs)
	return box


## The club looked at: its name and ground, its last season and its list in figures, the board's goal
## for the year, and the buttons that put it back on the line or take it.
func _club_card(code: String) -> Control:
	var area := _area()
	var wide := area.x >= WIDE
	var figures := _figures(code)
	var who := UiKit.vbox(0)
	who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var said := UiKit.heading(GameDB.club_name(code), UiKit.SECTION_HEAD)
	said.name = "LookedAt"
	said.autowrap_mode = TextServer.AUTOWRAP_OFF
	said.add_theme_color_override("font_color", UiKit.club_name_colour(UiKit.club_ink(code, UiKit.PANEL)))
	who.add_child(said)
	var home := UiKit.line(_ground(code), UiKit.SECONDARY, UiKit.TEXT)
	home.name = "HomeGround"
	who.add_child(home)
	var strip := Parts.figures(figures)
	strip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var values := strip.find_children("Value", "Label", true, false)
	for i in values.size():
		(values[i] as Label).name = str(figures[i][2])
	var aim := UiKit.lbl(_goal_line(code), UiKit.BODY, UiKit.TEXT)
	aim.name = "SheetGoal"
	aim.visible = aim.text != ""
	aim.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	aim.size_flags_vertical = Control.SIZE_SHRINK_CENTER if wide else Control.SIZE_EXPAND_FILL
	aim.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var back := UiKit.btn("Close", UiKit.NAME)
	back.name = "StatePickCancel"
	back.pressed.connect(_look_at.bind(""))
	var go := UiKit.btn("Take " + GameDB.club_name(code), UiKit.NAME, true)
	go.name = "StatePickTake"
	go.pressed.connect(_take.bind(code))
	UiKit.feel(go, "main")
	for b: Button in [back, go]:
		b.custom_minimum_size = Vector2(_button_w(b.text) if wide else 0.0, 48)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var card: BoxContainer
	if not wide:
		card = UiKit.vbox(UiKit.Space.CLOSE)
		card.add_child(who)
		card.add_child(strip)
		card.add_child(aim)
		card.add_child(_pair(back, go, code, area.x - 2.0 * (UiKit.Space.ROOM + UiKit.Space.ROOM)))
	else:
		var top := UiKit.hbox(UiKit.Space.COLUMN)
		top.add_child(UiKit.club_marker(code, FOOT_CREST))
		top.add_child(who)
		top.add_child(strip)
		strip.custom_minimum_size.x = _strip_w(figures)
		if _one_line(area):
			card = top
			card.add_child(aim)
			card.add_child(_acts(back, go))
		else:
			strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			card = UiKit.vbox(UiKit.GAP)
			card.add_child(top)
			var foot := UiKit.hbox(UiKit.Space.COLUMN)
			foot.add_child(aim)
			foot.add_child(_acts(back, go))
			card.add_child(foot)
	card.name = "StatePickSheet"
	return card


## The two buttons beside each other.
func _acts(back: Button, go: Button) -> HBoxContainer:
	var h := UiKit.hbox(UiKit.GAP)
	h.add_child(back)
	h.add_child(go)
	return h


## The two buttons across a phone, `room` wide, the one that signs with `code` taking what is left; it
## calls the club by its nickname where its whole name has no room.
func _pair(back: Button, go: Button, code: String, room: float) -> HBoxContainer:
	var small := _widest([back.text], UiKit.NAME) + 2.0 * UiKit.Space.LOOSE
	if small + UiKit.GAP + _widest([go.text], UiKit.NAME) + 2.0 * UiKit.Space.LOOSE > room:
		var nick := GameDB.club_short(code)
		go.text = ("Take %s" if GameDB.club_name(code).begins_with(nick) else "Take the %s") % nick
	back.custom_minimum_size.x = small
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return _acts(back, go)


## Signs with `code`: the state job starts, the career saves for the first time
## and the State Hub opens.
func _take(code: String) -> void:
	if not StateJob.begin(GameState, code):
		return
	GameState.state_picking = false
	GameState.save_career()
	Router.replace("state_hub")
