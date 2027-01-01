extends Control
## One draft, two layouts: pool + activity side by side in landscape; four
## focused tabs in portrait. The model owns every pick, never the view tree.

## The four positions, in filter order.
const ROLES := ["DEF", "MID", "RUCK", "FWD"]
## The League draft's sort orders, as key and label.
const SORTS := [["overall", "Best rated"], ["potential", "Highest potential"], ["value", "Lowest cost"],
	["goals", "Most goals"], ["disposals", "Most disposals"], ["name", "Name A–Z"]]
## The National Draft's sort orders, as key and label.
const INTAKE_SORTS := [["overall", "Best scouted"], ["potential", "Highest upside"],
	["goals", "Junior goals"], ["disposals", "Junior disposals"], ["name", "Name A–Z"]]
## How many rows a list builds at a time.
const PAGE_SIZE := 60

## What the board says of a pick the AFL gave a struggling club (AflHelp).
const AFL_HELP_PICK := "Extra pick: AFL help"

## The draft being shown (GameState.draft).
var _draft: Draft
## The recruiting meeting, while it is open.
var _meeting: Control = null    # the recruiting meeting, while it is open
var _staff_btn: Button = null   # opens our staff's argument over our first pick
## Your club in this draft ("" before you choose).
var _club := ""
## "club" while choosing a club, "board" once drafting.
var _phase := "club"
## The position the pool shows ("" for all).
var _role := ""
## The pool's three controls: position, sort and search (director's cut,
## 2026-11-03: club, career stage, style, trait, availability and Combine
## filters went; a prospect's sheet still shows his Combine and traits).
var _search := ""
## The pool's sort key.
var _sort := "overall"
## The club the pick log shows ("" for every club).
var _history_club := ""
## How many pool rows to build.
var _shown := PAGE_SIZE
## How many pick log rows to build.
var _history_shown := PAGE_SIZE
## The tab on show in the phone layout: pool, picks, squad or order.
var _tab := "pool"
## The activity panel's tab: picks, squad or order.
var _side_tab := "picks"
## True when the pool and the activity sit side by side.
var _wide := false
## True on a short screen that is not a PC: the compact header.
var _short := false
## The layout the screen was last built for.
var _layout_key := ""
## True while a relayout waits for the next frame.
var _resize_queued := false
## The screen width the layout was built at.
var _built_width := 0.0
## Where the pick history stood before your latest pick, pass or trade; your
## landed pick is looked for from here.
var _last_batch_start := 0

## The screen's outer margin.
var _margin: MarginContainer
## The screen's main column.
var _root: VBoxContainer
## The line naming the pick on the clock.
var _status: Label
## The round line under the status.
var _round_info: Label
## The salary cap line, or at the National Draft how many prospects are left.
var _cap: Label
## What this pick may cost, under the cap line (League draft).
var _cap_note: Label
## Each position filter's count label, by position.
var _role_labels := {}
## Each position filter's button, by position.
var _role_buttons := {}
## Each position filter's need label, by position.
var _need_labels := {}
## The main tab row (phone, or a small PC's two stages).
var _main_tabs: HBoxContainer
## The activity panel's tab row.
var _side_tabs: HBoxContainer
## The draft pool panel.
var _pool_panel: PanelContainer
## The activity panel: the pick log, your list and the order.
var _activity_panel: PanelContainer
## The pick log's view.
var _history_view: VBoxContainer
## True when the pick log missed a pick while out of view.
var _history_stale := false   # the pick log missed a pick while out of view
## True when your list missed a pick while out of view.
var _mine_stale := false      # your list, likewise
## True when the order missed a pick while out of view.
var _order_stale := false     # the order, likewise
## True while a refresh keeps the pool rows still on the board.
var _keep_rows := false       # _refresh_board keeps rows still on the board (a pick)
## The pool's players as last listed.
var _last_rows: Array = []    # the board's players as _refresh_board last listed them
## The My list view.
var _squad_view: VBoxContainer
## The order view.
var _order_view: VBoxContainer
## The All position filter.
var _all_button: Button
## The player search field.
var _search_field: LineEdit
## Delays the pool's refresh while typing in the search.
var _search_timer: Timer
## The pool's filter line.
var _board_info: Label
## The count of players still available.
var _pool_total: Label
## The pool's rows.
var _board_box: Container
## The pick log's rows.
var _history_box: Container
## Your list's rows.
var _mine_box: Container
## The order's rows.
var _order_box: Container
## The pool's scroll (none on a PC).
var _board_scroll: ScrollContainer
## The pick log's scroll.
var _history_scroll: ScrollContainer
## Your list's scroll.
var _mine_scroll: ScrollContainer
## The order's scroll.
var _order_scroll: ScrollContainer
## Draft night (P-15): the live board under the header, the stage beat on
## your pick, and the board's replay of the rival picks that followed it.
var _board: PanelContainer
## The line naming your next pick.
var _your_pick: Label
## The line saying which of your picks have no spot on the list to fill.
var _spots_line: Label
## The line saying a pick of yours passed for a full list (YourPicksPassed), and what it says:
## which passed, and why.
var _passed_line: Label
var _passed_said := []
## The last few picks on the live board, side by side, the newest first.
var _recent_box: Container
## The run of coming picks on the live board: a guernsey over each pick number, ours lit.
var _run_box: HBoxContainer
## What the run shows now, so it is only rebuilt when that changes.
var _run_key := ""
## The club the live board is dressed for ("" before it is).
var _board_club := ""
## The pick the stage is reading, or -1.
var _stage_pick := -1          # while the stage reads your pick, the board holds on it
## How many rows the pool lists.
var _pool_rows_n := 0         # rows the pool shows (its filter line's count)
## How many picks the replay has shown, or -1 for all.
var _shown_upto := -1        # pick_history entries the board shows; -1 is all of them
## Steps the replay of rival picks.
var _replay_timer: Timer
## The stage beat on your pick, while it is up.
var _beat: Control
## Ends the stage beat.
var _beat_timer: Timer
## The line saying why a rival took or passed on a prospect you opened.
var _why_box: VBoxContainer   # one line: why a rival took or passed on a prospect you opened
## The footer line: why a button waits, or what the finished list needs.
var _next_picks: Label
## The foot's buttons for a pick (Pick for me, Pass, Trade picks); Finish takes their
## place once the draft is over.
var _acts: HBoxContainer
## The Finish draft or Start season button.
var _finish_btn: Button
## The Pass button (National Draft only).
var _pass_btn: Button
## The Pick for me button.
var _pick_me_btn: Button
## The Trade picks button (National Draft only).
var _trade_btn: Button        # draft night: the pick-trade sheet (director 2026-10-25)
## The pick trade sheet, while it is open.
var _trade_sheet: Control = null
## Player name -> club, for the ink in a pick's story.
var _name_index := {}
## The player being inspected ("" when none).
var _detail_id := ""
## The player sheet, while it is open.
var _detail: Control
## True when the player sheet shows his full ratings.
var _detail_all := false
## The Combine (row 83): its screen while open, and where the coach was in it.
var _combine: CombineScreen = null
## Where the coach was in the Combine, kept for its next opening.
var _combine_place := {}
## Draft fit (row 127): prospect id -> the marks your coach's archetypes put
## on him (DraftFit.marks), read once per screen.
var _fit = null


## Opens the draft: the press interview first when it is due, else the club
## choice or the board, with timers for search, replay and the stage beat,
## and the rivals run on if they were on the clock.
func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if GameState.draft == null:
		GameState.begin_draft()
	_draft = GameState.draft
	# A rival's bid on our father-son or academy prospect waits for our answer
	# while the draft is on screen (row 214 part C).
	Draft.ask_bids = true
	_bids_said = _draft.bids.size()
	# A new coach faces the press before his first pick, a draft resumed from
	# a save included (director, 2026-11-11: "its meant to go before the draft").
	if GameState.interview_before_draft():
		InterviewScene.back_to_draft = true
		Router.replace("interview")
		return
	if _season_without_draft():
		return
	_club = _draft.user_club
	_phase = "club" if _club.is_empty() else "board"
	# The redraft wears the chosen club's colours before my_club is set, a
	# draft resumed from a save included.
	UiKit.club_override = _club
	UiKit.shade_ground()
	for i in range(_draft.pick_history.size() - 1, -1, -1):
		if str(_draft.pick_history[i]["club"]) == _club:
			_last_batch_start = int(_draft.pick_history[i]["pick"])
			break

	_margin = MarginContainer.new()
	_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_margin)
	_root = UiKit.vbox(UiKit.GAP)
	_margin.add_child(_root)
	_search_timer = Timer.new()
	_search_timer.one_shot = true
	_search_timer.wait_time = 0.12
	_search_timer.timeout.connect(func(): _refresh_board(true))
	add_child(_search_timer)
	_replay_timer = Timer.new()
	_replay_timer.one_shot = true
	_replay_timer.timeout.connect(_replay_step)
	add_child(_replay_timer)
	_beat_timer = Timer.new()
	_beat_timer.one_shot = true
	_beat_timer.timeout.connect(_end_beat)
	add_child(_beat_timer)
	get_viewport().size_changed.connect(_on_resize)
	_build_layout()
	if _phase == "board":
		_run_rivals(func() -> void: pass)   # a draft saved while rivals were on the clock
	# The draft's tip waits for the first off-season to close (row 199): it
	# would cover the off-season's own buttons, and Start the draft shows it.
	if _phase == "board" and GameState.first_offseason != 1 and not _meet_if_due():
		_intro_then_cards.call_deferred()


## The draft's tip: the League redraft builds a whole list from the league's
## players; the National Draft (and the real lists' opening draft) is the kids.
## Each opens on the board, never over Choose your club (row T3.R56).
func _intro_key() -> String:
	return "draft" if _draft.intake_mode or GameState.opening_draft else "league_draft"


## Off the draft, colour reads GameState.my_club alone again.
func _exit_tree() -> void:
	Draft.ask_bids = false
	UiKit.club_override = ""
	UiKit.shade_ground()


## Queues a relayout on a resize.
func _on_resize() -> void:
	if not _resize_queued:
		_resize_queued = true
		_reflow.call_deferred()


## Rebuilds the layout when its shape changed, keeping scroll places and the
## search focus; the phone keyboard does not count.
func _reflow() -> void:
	_resize_queued = false
	if not is_inside_tree():
		return
	_apply_margins()
	# The phone keyboard shrinks the window's height only: leave the screen
	# (and the focused search field) alone until it goes away.
	if UiKit.keyboard_resize(self, _built_width):
		return
	if _layout_signature() != _layout_key:
		var scrolls := _scroll_positions()
		var search_focus := is_instance_valid(_search_field) and _search_field.has_focus()
		var caret := _search_field.caret_column if search_focus else 0
		_build_layout()
		_restore_scrolls(scrolls)
		if search_focus and is_instance_valid(_search_field):
			_search_field.grab_focus()
			_search_field.caret_column = caret


## The screen's size inside its safe insets.
func _usable_size() -> Vector2:
	var safe := ScreenLayout.safe_insets()
	return Vector2(UiKit.view_width(self) - safe.x - safe.z,
			UiKit.view_height(self) - safe.y - safe.w)


## A key for the layout's shape: rebuilt only when it changes.
func _layout_signature() -> String:
	var area := _usable_size()
	return "%s/%s/%s/%d/%s/%s/%s/%s" % [ScreenLayout.wide_view(area.x, area.y, 760.0),
			area.y < 680.0, area.y < RECENT_TALL, _grid_columns(), _pc_gate(area), area.x < PC_SMALL_W,
			UiParts.one_column(), _filters_in_line(area)]


## Builds the screen for its size: the club choice or the board.
func _build_layout() -> void:
	# A rebuild (rotation, a resize) never leaves draft night half-shown.
	_finish_night()
	_club_backdrop()
	var area := _usable_size()
	_wide = ScreenLayout.wide_view(area.x, area.y, 760.0)
	_pc = _pc_gate(area)
	_pc_small = _pc and area.x < PC_SMALL_W
	_short = area.y < 680.0 and not _pc
	_layout_key = _layout_signature()
	_built_width = UiKit.view_width(self)
	_apply_margins()
	if _phase == "club":
		_show_club_select()
	else:
		_show_board()


## Sets the outer margins from the screen size and safe insets. Choose your club runs edge to
## edge: its parts keep their own margins (_inset).
func _apply_margins() -> void:
	var safe := ScreenLayout.safe_insets()
	var pad := 10 if UiKit.view_width(self) < 600.0 or UiKit.view_height(self) < 680.0 else 18
	if _pc:
		pad = 16
	var sides := {"left": pad + ceili(safe.x), "top": 8 + ceili(safe.y), "right": pad + ceili(safe.z), "bottom": 8 + ceili(safe.w)}
	for side in sides:
		_margin.add_theme_constant_override("margin_" + side, 0 if _phase == "club" else int(sides[side]))


## The four lists' scroll places.
func _scroll_positions() -> Array:
	var values := []
	for sc in [_board_scroll, _history_scroll, _mine_scroll, _order_scroll]:
		values.append(UiKit.scroll_place(sc) if is_instance_valid(sc) else 0)
	return values


## Puts the four lists back at their scroll places.
func _restore_scrolls(values: Array) -> void:
	var scrolls := [_board_scroll, _history_scroll, _mine_scroll, _order_scroll]
	for i in range(scrolls.size()):
		if is_instance_valid(scrolls[i]):
			UiKit.restore_scroll(scrolls[i], int(values[i]))


# ---------------------------------------------------------------------------
# Club selection
# ---------------------------------------------------------------------------
const Dusk := preload("res://scripts/ui/DuskGround.gd")
## The clubs to a row on Choose your club on a phone.
const PHONE_CLUBS := 4
## How small and how big a guernsey may be there.
const CLUB_LEAST := 40.0
const CLUB_MOST := 104.0
## The same on Choose your rebuild, whose two or three clubs have the page.
const REBUILD_LEAST := 76.0
const REBUILD_MOST := 230.0
## Under this height a phone lies on its side: Choose your club has a plain title bar there.
const CLUBS_LOW := 480.0
## The club looked at on Choose your club, before you take it ("" for none).
var _looked := ""
## What this start is, in a few words, and the clubs you can take in it.
var _start_words := ""
var _club_codes: Array = []
## The foot of Choose your club: the start's words, or the club looked at.
var _club_foot: PanelContainer
## Each club's cell there, by code.
var _club_cells := {}
## Each club's team rating there, by code, as they are worked out (_rate_clubs).
var _club_ratings := {}


## Choose your club: the ground at dusk, and across its turf every club's guernsey pegged on
## the line. A tap looks at a club (its list, its picks and its cap at the foot of the page)
## and "Take Geelong" takes it. A club that joins later opens what waiting for it means. A
## rebuild has two or three clubs, each with what taking it means beside it.
func _show_club_select() -> void:
	var was := _looked
	UiKit.club_override = ""   # nobody's colours until a club is looked at
	UiKit.clear(_root)
	_root.add_theme_constant_override("separation", 0)
	_club_cells = {}
	var start := _club_start()
	_club_codes = start["clubs"]
	_start_words = str(start["words"])
	var one := _club_codes.size() == 1
	var area := _usable_size()
	_root.add_child(_club_sky(area, str(start["board"]), str(start["line"])))
	var rack := _rebuild_rack(area) if one else _club_rack(area)
	var turf := _inset(rack, UiKit.Space.CLOSE, UiKit.Space.CLOSE)
	turf.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var scroll := UiKit.scroll(turf)
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER   # the next row's guernseys show there is more
	scroll.resized.connect((_fit_rebuild if one else _fit_clubs).bind(scroll, rack))
	_root.add_child(scroll)
	_club_foot = PanelContainer.new()
	_club_foot.name = "ClubFoot"
	# As tall from the start as a club's figures need, so the guernseys stay where they are.
	_club_foot.custom_minimum_size.y = 48.0 + 108.0 * UiKit.text_scale if not one else 0.0
	if area.x >= CLUBS_WIDE:
		_club_foot.custom_minimum_size.y = maxf(80.0, 2.0 * (UiKit.GAP + UiKit.Space.ROOM)
				+ UiKit.DISPLAY.get_height(UiKit.px(UiKit.NUMBER)) + UiKit.FONT.get_height(UiKit.px(UiKit.FINE)))
	_root.add_child(_inset(_club_foot, 0, UiKit.GAP + ceili(ScreenLayout.safe_insets().w)))
	_look_at(str(_club_codes[0]) if one else (was if _club_codes.has(was) else ""))
	_rate_clubs()


## The top of Choose your club: the ground at dusk, `board` on its sign and `line` on its
## fence. A phone on its side has a title bar over the same turf instead: the guernseys need
## the height.
func _club_sky(area: Vector2, board: String, line: String) -> Control:
	var leave := func() -> bool:
			back_to_menu()
			return true
	var top: Control
	if area.y < CLUBS_LOW:
		var said := UiKit.line(line, UiKit.BODY, UiKit.TEXT)
		said.name = "DraftSubtitle"
		said.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var bar := UiKit.top_bar(board, true, said, leave)
		Parts.title_left(bar)
		top = _inset(bar, UiKit.Space.TIGHT + ceili(ScreenLayout.safe_insets().y), UiKit.Space.TIGHT)
		top.draw.connect(func() -> void: Dusk.Ground.mow(top, UiKit.view_width(self), top.size.y, UiKit.view_height(self)))
	else:
		var tall := _dusk_height(area)
		var ground: Dusk.Ground = LowGround.new() if tall < 120.0 else Dusk.Ground.new()
		ground.setup(tall, UiKit.team_button(), board, line, leave)
		ground.hoarding.name = "DraftSubtitle"
		if area.x < CLUBS_WIDE:
			# Close to the edge, clear of the goal post.
			(ground.find_child("TopBarBack", true, false).get_parent() as Control).position.x = UiKit.Space.TIGHT + ScreenLayout.safe_insets().x
		top = ground
	var back := top.find_child("TopBarBack", true, false) as Button
	back.name = "BackToMenu"
	back.tooltip_text = "Back to the new career's options."
	return top


## The clubs to take, pegged in rows across the page; those that join later hang last, or on
## a wide page on a line of their own at the right.
func _club_rack(area: Vector2) -> BoxContainer:
	var waits: Array = GameState.waiting_clubs()
	var rack := UiKit.hbox(0)
	var grid := GridContainer.new()
	grid.name = "ClubGrid"
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 0)
	grid.add_theme_constant_override("v_separation", UiKit.Space.TIGHT)
	rack.add_child(grid)
	var on_line: Array = _club_codes.duplicate()
	var wide := area.x >= CLUBS_WIDE
	if area.y < CLUBS_LOW:
		rack.size_flags_vertical = Control.SIZE_SHRINK_CENTER   # what two rows leave is shared over and under them
	if wide:
		var rows := 2.0 if area.y < CLUBS_LOW else 3.0
		grid.columns = maxi(5, ceili(on_line.size() / rows))
	else:
		on_line.append_array(waits)
		grid.columns = PHONE_CLUBS
	for i in range(on_line.size()):
		grid.add_child(_club_cell(str(on_line[i]), i % grid.columns == 0,
				i % grid.columns == grid.columns - 1 or i == on_line.size() - 1))
	if wide and not waits.is_empty():
		var later := UiKit.vbox(UiKit.Space.TIGHT)
		later.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		later.size_flags_stretch_ratio = 1.0 / float(grid.columns)
		for code in waits:
			later.add_child(_club_cell(str(code), true, true))
		rack.add_child(later)
	return rack


## The clubs of a rebuild on their line: down a phone's page, across a wide one.
func _rebuild_rack(area: Vector2) -> BoxContainer:
	var down := area.x < CLUBS_WIDE
	var rack: BoxContainer = UiKit.vbox(UiKit.GAP) if down else UiKit.hbox(0)
	rack.name = "ClubGrid"
	rack.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var codes: Array = _club_codes + GameState.waiting_clubs()
	for i in range(codes.size()):
		rack.add_child(_rebuild_cell(str(codes[i]), down or i == 0, down or i == codes.size() - 1, down or area.y < CLUBS_LOW))
	return rack


## What taking a club means on Choose your rebuild: the bottom club loses its three best; one
## that joins later is built from nothing, and the bottom club keeps them.
func _rebuild_terms(code: String) -> String:
	var bottom := str(GameState.challenge.get("club", ""))
	if code == bottom:
		return "Last in 2026. Their three best players walk out before the 2026 National Draft."
	return "Join in %d. Build a new club from nothing. %s keep their three best." % [
			GameDB.enter_year(code), GameDB.club_name(bottom)]


## A club on Choose your rebuild: its guernsey on the line, and its name with what taking it
## means `beside` it, or else under it.
func _rebuild_cell(code: String, first: bool, last: bool, beside: bool) -> UiParts.RowButton:
	var b := UiParts.RowButton.new()
	b.name = "Choose_" + code
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = GameDB.club_name(code)
	b.inset(0, UiKit.GAP if beside else 0, UiKit.Space.SLIM)
	var hung := Hung.new(UiKit.club_marker(code, REBUILD_LEAST + 2.0), first, last)
	var words := UiKit.vbox(UiKit.Space.SLIM)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var name_l := UiKit.heading(GameDB.club_name(code), UiKit.SECTION_HEAD)
	name_l.name = "ClubName"
	name_l.add_theme_color_override("font_color", UiKit.club_name_colour(UiKit.club_ink(code, UiKit.BG)))
	words.add_child(name_l)
	var said := Parts.sentence(_rebuild_terms(code), UiKit.BODY)
	said.name = "Terms"
	words.add_child(said)
	# Clear of the edge the club looked at has.
	var m := MarginContainer.new()
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.add_child(words)
	if beside:
		for edge in ["top", "bottom"]:
			m.add_theme_constant_override("margin_" + edge, UiKit.Space.CLOSE)
		hung.size_flags_horizontal = Control.SIZE_FILL
		b.row.add_child(hung)
		b.row.add_child(m)
	else:
		var v := UiKit.vbox(UiKit.Space.CLOSE)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.row.add_child(v)
		v.add_child(hung)
		# And clear of the next club's words.
		m.add_theme_constant_override("margin_left", UiKit.Space.GUTTER)
		m.add_theme_constant_override("margin_right", UiKit.Space.GUTTER)
		m.add_theme_constant_override("margin_bottom", UiKit.GAP)
		v.add_child(m)
		name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		said.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _club_codes.has(code):
		b.pressed.connect(_look_at.bind(code))
	else:
		b.pressed.connect(_open_wait_sheet.bind(code))
	_ignore_mouse(b.row)
	_dress_cell(b, false, code)
	UiKit.feel(b, "tick")
	_club_cells[code] = b
	return b


## Sizes a rebuild's guernseys to the room their page leaves beside or over the words.
func _fit_rebuild(scroll: ScrollContainer, rack: BoxContainer) -> void:
	var n := rack.get_child_count()
	var s := scroll.size.y - 2.0 * UiKit.Space.CLOSE - 2.0 * UiKit.Space.SLIM
	if rack is VBoxContainer:
		s = minf((s - UiKit.GAP * (n - 1)) / n, scroll.size.x * 0.36)
	elif _usable_size().y < CLUBS_LOW:
		s = minf(s, scroll.size.x / n * 0.4)
	else:
		s -= UiKit.section_height() + 4.0 * UiKit.px(UiKit.BODY) * 1.36 + UiKit.GAP
	for b in rack.get_children():
		(b.find_child("Hung", true, false) as Hung).fit(clampf(floorf(s - Hung.DROP), REBUILD_LEAST, REBUILD_MOST))


## The width from which Choose your club is laid out wide.
const CLUBS_WIDE := 700.0


## `child` with the page's side margins, `over` and `under` it.
func _inset(child: Control, over: int, under: int) -> MarginContainer:
	var safe := ScreenLayout.safe_insets()
	var side := UiKit.Space.COLUMN if _usable_size().x >= CLUBS_WIDE else UiKit.Space.ROOM
	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_theme_constant_override("margin_left", side + ceili(safe.x))
	m.add_theme_constant_override("margin_right", side + ceili(safe.z))
	m.add_theme_constant_override("margin_top", over)
	m.add_theme_constant_override("margin_bottom", under)
	m.add_child(child)
	return m


## How tall the ground at dusk is on Choose your club, so the guernseys keep the most of it.
func _dusk_height(area: Vector2) -> float:
	if area.x >= CLUBS_WIDE:
		return 112.0 if area.y < 680.0 else 168.0
	return 104.0 if area.y < 700.0 else 124.0


## The ground at dusk where it has little height: its sign comes down to the hoarding, so the
## words on it stay big.
class LowGround extends Dusk.Ground:
	## The board and the posts over the low hoarding, the posts clear of the back arrow.
	func _fit() -> void:
		super()
		var room := hoarding.position.y - UiKit.Space.THIN
		board.fit(size.x * 0.46 if _wide else size.x - 120.0, room, 3)
		board.position = Vector2(roundf((size.x - board.size.x) / 2.0), roundf(maxf(0.0, room - board.size.y)))
		_out = maxf(board.size.x / 2.0 + UiKit.Space.LOOSE, hoarding.size.x / 2.0 + UiKit.Space.LOOSE)
		_out = minf(_out, size.x / 2.0 - _arrow.position.x - 45.0)   # never across the Back arrow


## This start's own words on Choose your club: {"board": what the board says, "line": what the
## fence says, "words": what the start is, "clubs": the clubs you can take}.
func _club_start() -> Dictionary:
	# A career starts with the clubs active in its first season: the founding eighteen in the
	# first season, more once expansion clubs arrive.
	var real := GameState.opening_draft
	var clubs: Array = GameDB.active_clubs(GameDB.START_YEAR if real else GameState.season_year)
	var hired := "You take over from the club's senior coach. He joins the coaches any club can hire."
	if GameState.choosing_club():
		# Real lists, 2027-2029 played without you: the clubs in this draft, for Canberra's
		# first list is still being built.
		return {"board": "Choose your club", "line": "2027 to 2029 played", "clubs": _draft.clubs.duplicate(),
				"words": ("Every club's own staff ran those seasons from the real 2027 lists. Tasmania joined in 2028. Canberra are building their first list for 2030. Take any club from the %d National Draft. Canberra keep their new-club picks. Your first season is %d."
						% [GameState.season_year, GameState.season_year + 1])}
	if real and GameState.dataset != Datasets.DEFAULT:
		# A past season (Legacy mode, TODO row 142 L2): its real lists, its own season first,
		# no draft before it.
		return {"board": "Choose your club", "line": "Real %d lists, %d season" % [GameDB.START_YEAR, GameDB.START_YEAR],
				"clubs": clubs, "words": "Every club starts with its real %d list. %s" % [GameDB.START_YEAR, hired]}
	if real and Challenge.kind(GameState) == "rebuild":
		# The bottom club of 2026, or a club joining the league (row T5.Q25).
		return {"board": "Choose your rebuild", "line": "Real 2027 lists, 2027 season",
				"clubs": [str(GameState.challenge.get("club", ""))], "words": ""}   # each club says its own (_rebuild_terms)
	if real:
		return {"board": "Choose your club", "line": "Real 2027 lists, 2027 season", "clubs": clubs,
				"words": "Every club starts with its real 2027 list. The 2026 National Draft is done: each draftee is at the club that picked him. Those who retired or were delisted after 2026 are gone; the delisted are free agents. The 2027 pre-season starts next."}
	return {"board": "Choose your club", "line": "%d: a fresh start for all %d clubs" % [GameState.season_year, clubs.size()],
			"clubs": clubs, "words": "One player pool. One salary cap. The whole league re-drafts in a random snake order: %d players a club.%s" % [
				_draft.target_size, " " + hired if GameState.dataset != Datasets.DEFAULT else ""]}


## A club on Choose your club: its guernsey on the line, its name under it in its own ink, and
## for a club not in the league yet the year it joins. `first` and `last`: at an end of its row,
## where the line runs on.
func _club_cell(code: String, first: bool, last: bool) -> Button:
	var waits: bool = GameState.waiting_clubs().has(code)
	var b := UiKit.btn("", UiKit.BODY)
	b.name = "Choose_" + code
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.tooltip_text = GameDB.club_name(code)
	var v := UiKit.vbox(0)
	v.name = "Club"
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_top = UiKit.Space.SLIM
	b.add_child(v)
	var hung := Hung.new(UiKit.club_marker(code, CLUB_LEAST + 2.0), first, last)
	v.add_child(hung)
	var name_l := UiKit.fit_line(PackedStringArray([GameDB.club_name(code), GameDB.club_short(code)]), UiKit.BODY,
			UiKit.club_name_colour(UiKit.club_ink(code, UiKit.BG)), true)
	name_l.name = "ClubName"
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Clear of the names on either side of it.
	var clear := MarginContainer.new()
	clear.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right"]:
		clear.add_theme_constant_override("margin_" + side, UiKit.Space.TIGHT)
	clear.add_child(name_l)
	v.add_child(clear)
	if waits:
		var when := UiKit.line("From %d" % GameDB.enter_year(code), UiKit.SECONDARY, UiKit.TEXT)
		when.name = "JoinsIn"
		when.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(when)
		b.pressed.connect(_open_wait_sheet.bind(code))
	else:
		b.pressed.connect(func(): _look_at("" if _looked == code and _club_codes.size() > 1 else code))
	_ignore_mouse(v)
	_dress_cell(b, false, code)
	UiKit.feel(b, "tick")
	_club_cells[code] = b
	return b


## A club's cell as it looks when it is the one looked at (`on`), or not.
func _dress_cell(b: Button, on: bool, code: String) -> void:
	var quiet := StyleBoxEmpty.new()
	var lit := UiKit.style(UiKit.SURFACE, 0, 4, UiKit.club_ink(code, UiKit.SURFACE))
	lit.set_border_width_all(2)
	b.add_theme_stylebox_override("normal", lit if on else quiet)
	for st in ["hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(st, lit if on else UiKit.row_hover(0.10 if st == "hover" else 0.16, 4))


## Sizes the guernseys to the room their page has, so every row of them shows where it can.
func _fit_clubs(scroll: ScrollContainer, rack: BoxContainer) -> void:
	var grid := rack.get_child(0) as GridContainer
	var rows := ceili(float(grid.get_child_count()) / float(grid.columns))
	var each := (scroll.size.y - UiKit.Space.PAD) / float(rows) - UiKit.Space.TIGHT
	var name_h := UiKit.px(UiKit.BODY) * 1.36
	var wide := scroll.size.x / float(grid.columns + (1 if rack.get_child_count() > 1 else 0)) - UiKit.Space.CLOSE
	var s := clampf(floorf(minf(each - name_h - Hung.DROP - UiKit.Space.CLOSE, wide)), CLUB_LEAST, CLUB_MOST)
	for code in _club_cells:
		var b: Button = _club_cells[code]
		if not is_instance_valid(b):
			continue
		# A name that needs its cell's whole width takes the air it keeps clear of those beside it.
		var least := UiKit.BOLD.get_string_size(GameDB.club_short(code), HORIZONTAL_ALIGNMENT_LEFT, -1,
				ceili(UiKit.px(UiKit.BODY) * UiKit.FitLine.LEAST)).x
		var clear := (b.find_child("ClubName", true, false) as Control).get_parent() as MarginContainer
		for side in ["margin_left", "margin_right"]:
			clear.add_theme_constant_override(side, UiKit.Space.HAIR if least > wide - UiKit.Space.SLIM else UiKit.Space.TIGHT)
		var when := b.find_child("JoinsIn", true, false) as Control
		var hung: Hung = b.get_node("Club/Hung")
		# A club that joins later has a line more to say: its guernsey is that much smaller.
		hung.fit(s - (when.get_combined_minimum_size().y if when != null else 0.0))
		b.custom_minimum_size.y = s + Hung.DROP + name_h + UiKit.Space.CLOSE


## Looks at a club ("" at none): its cell is lit and the foot of the page says what it has.
func _look_at(code: String) -> void:
	for was in _club_cells:
		_dress_cell(_club_cells[was], str(was) == code, str(was))
	_looked = code
	UiKit.club_override = code   # the button that takes it wears its colours
	_club_says()


## The foot of Choose your club: what this start is until a club is looked at, then that
## club's figures and the button that takes it. It keeps its height from one to the next, so
## the guernseys stay where they are.
func _club_says() -> void:
	var foot := _club_foot
	foot.custom_minimum_size.y = maxf(foot.custom_minimum_size.y, foot.size.y)
	UiKit.clear(foot)
	var wide := _usable_size().x >= CLUBS_WIDE
	foot.add_theme_stylebox_override("panel", UiKit.card_box(
			Color.TRANSPARENT if _looked == "" else UiKit.club_ink(_looked, UiKit.PANEL), UiKit.Space.ROOM, UiKit.PANEL))
	if _looked == "":
		var start: BoxContainer = UiKit.hbox(UiKit.Space.GUTTER) if wide else UiKit.vbox(UiKit.Space.TIGHT)
		foot.add_child(start)
		var ask := UiKit.heading("Pick a club to look it over.", UiKit.HEADING)
		ask.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		start.add_child(ask)
		if wide:
			ask.autowrap_mode = TextServer.AUTOWRAP_OFF
		var said := UiKit.lbl(_start_words, UiKit.BODY, UiKit.TEXT)
		Parts.hold(said, ["%d players a club." % _draft.target_size, Parts.tail(_start_words)])
		said.name = "StartWords"
		said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		said.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		start.add_child(said)
		return
	var figures := _club_figures(_looked)
	var full := GameDB.club_name(_looked)
	var form := _foot_form(_looked, figures) if wide else {"name": full, "take": "Take " + full, "crest": true, "size": UiKit.NUMBER}
	var name_l := UiKit.heading(str(form["name"]), UiKit.SECTION_HEAD)
	name_l.name = "LookedAt"
	name_l.add_theme_color_override("font_color", UiKit.club_name_colour(UiKit.club_ink(_looked, UiKit.PANEL)))
	name_l.autowrap_mode = TextServer.AUTOWRAP_OFF
	var ground := GameDB.ground_shown(str(GameDB.club(_looked).get("ground", "")))
	var home: Control = UiKit.fit_line(PackedStringArray([ground, ""]), UiKit.SECONDARY, UiKit.TEXT) if wide \
			else UiKit.line(ground, UiKit.SECONDARY, UiKit.TEXT)
	home.name = "HomeGround"
	var take := UiKit.btn(str(form["take"]), UiKit.NAME, true)
	take.name = "TakeClub"
	take.custom_minimum_size = Vector2(0, 48)
	take.pressed.connect(_on_club_chosen.bind(_looked))
	UiKit.feel(take, "main")
	var strip: Control = Parts.figures(figures, int(form["size"])) if not figures.is_empty() else null
	if wide:
		var h := UiKit.hbox(UiKit.Space.COLUMN)
		foot.add_child(h)
		if bool(form["crest"]):
			h.add_child(UiKit.club_marker(_looked, FOOT_CREST))
		var who := UiKit.vbox(0)
		who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		who.add_child(name_l)
		who.add_child(home)
		h.add_child(who)
		if strip != null:
			strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			strip.size_flags_stretch_ratio = 2.0
			strip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			strip.custom_minimum_size.x = float(form["wide"])
			h.add_child(strip)
		take.custom_minimum_size.x = _take_w(take.text)
		take.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(take)
		return
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.alignment = BoxContainer.ALIGNMENT_END
	foot.add_child(v)
	var top := HFlowContainer.new()   # a long name leaves the ground no room beside it: then it goes under
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override("h_separation", UiKit.Space.ROOM)
	top.add_theme_constant_override("v_separation", 0)
	v.add_child(top)
	top.add_child(name_l)
	home.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(home)
	if strip != null:
		v.add_child(strip)
	v.add_child(take)


## The guernsey beside a club's figures on a wide page.
const FOOT_CREST := 58.0


## How wide the button that takes a club is on a wide page, `words` what it says.
func _take_w(words: String) -> float:
	return maxf(200.0, _widest([words], UiKit.NAME) + 2.0 * UiKit.Space.WIDE)


## How the foot of a wide page says a club so that all of it and its `figures` stand on one
## line, the fullest way that fits: {"name", "take": what its button says, "crest": whether its
## guernsey is there too, "size": its figures', "wide": how wide they are}.
func _foot_form(code: String, figures: Array) -> Dictionary:
	var room := _usable_size().x - 2.0 * (UiKit.Space.COLUMN + UiKit.Space.ROOM)
	var full := GameDB.club_name(code)
	var nick := GameDB.club_short(code)
	var take := "Take " + nick if nick == full else "Take the " + nick
	var out := {}
	for way: Array in [[full, "Take " + full, true, UiKit.NUMBER], [nick, take, true, UiKit.NUMBER],
			[nick, take, false, UiKit.NUMBER], [nick, take, false, UiKit.HEADING]]:
		var strip := 0.0
		if not figures.is_empty():
			strip = 2.0 * UiKit.GAP + UiKit.Space.CLOSE * (figures.size() - 1)
			for one: Array in figures:
				strip += maxf(_widest([one[0]], int(way[3]), UiKit.DISPLAY), _widest([one[1]], UiKit.FINE, UiKit.FONT))
		out = {"name": way[0], "take": way[1], "crest": way[2], "size": way[3], "wide": strip}
		var wide := _widest([way[0]], UiKit.SECTION_HEAD, UiKit.DISPLAY) + UiKit.Space.COLUMN + _take_w(str(way[1])) \
				+ (FOOT_CREST + UiKit.Space.COLUMN if bool(way[2]) else 0.0) + (strip + UiKit.Space.COLUMN if strip > 0.0 else 0.0)
		if wide <= room:
			if strip > 0.0:
				# The figures stand further apart in what the name and the ground under it leave.
				var ground := _widest([GameDB.ground_shown(str(GameDB.club(code).get("ground", "")))], UiKit.SECONDARY, UiKit.FONT)
				var spare := room - wide - maxf(0.0, ground - _widest([way[0]], UiKit.SECTION_HEAD, UiKit.DISPLAY))
				out["wide"] = strip + clampf(spare, 0.0, float(UiKit.Space.LOOSE * figures.size()))
			return out
	out["wide"] = 0.0
	return out


## What a club has, before you take it: [[figure, what it is]...]. On real lists how good its
## list is, where that ranks, the room under its cap and how many players it has; in the League
## draft its first two picks, how many it drafts and the cap; its next pick where a National
## Draft is still ahead. None for a rebuild, whose list is about to change.
func _club_figures(code: String) -> Array:
	var out := []
	var first: Array = _draft.upcoming_picks(code, 2)
	if not _draft.intake_mode:
		for i in range(first.size()):
			out.append([str(first[i]), ["first pick", "second pick"][i]])
		out.append([str(_draft.target_size), "to draft" if UiParts.one_column() else "players to draft"])
		out.append([Contracts.money(_draft.budget), "salary cap"])
		return out
	if Challenge.kind(GameState) == "rebuild":
		return out
	_rate_clubs(true)
	var mine := float(_club_ratings.get(code, -1.0))
	if mine >= 0.0:
		var ahead := _club_ratings.values().filter(func(r): return float(r) > mine).size()
		out.append(["%.1f" % mine, "team rating"])
		out.append([GameState.ordinal(ahead + 1), "of %d clubs" % _club_ratings.size()])
	if not first.is_empty():
		out.append([str(first[0]), "first %d pick" % GameState.season_year])
	var list := _list_now(code)
	if not list.is_empty():
		out.append([Contracts.money(_room_now(code, list)), "cap room"])
		if first.is_empty():
			out.append([str(list.size()), "players"])
	return out


## The list a club has while you choose: this season's, or the real one it starts with.
func _list_now(code: String) -> Array:
	if GameState.season != null:
		return GameState.season.lists.get(code, [])
	return GameState.league_lists.get(code, [])


## The room under a club's cap while you choose. A real list's first contracts are written as
## the season starts and fitted under the cap, with room kept for each open place
## (GameState.ensure_contracts), so it is never less than that room.
func _room_now(code: String, list: Array) -> int:
	var room := GameState.cap_for(code) - GameState.dead_for(code) - Contracts.payroll(list)
	if GameState.salary_cap > 0:
		return room
	return maxi(room + Contracts.salary_cap_for_year(GameDB.START_YEAR),
			maxi(0, Contracts.max_list() - list.size()) * Contracts.senior_min())


## Works out every club's team rating as the ladder will show it (GameState.club_strength),
## a club a frame so the page opens at once; `now`: the rest of them at once.
func _rate_clubs(now := false) -> void:
	if not _draft.intake_mode or Challenge.kind(GameState) == "rebuild":
		return
	for code in _club_codes:
		if _club_ratings.has(code):
			continue
		if not now:
			await get_tree().process_frame
			if not is_inside_tree() or _phase != "club":
				return
			if _club_ratings.has(code):
				continue
		_club_ratings[code] = snappedf(Squad.new(code, _list_now(code), false, code, {}).strength(), 0.1)


## A club's guernsey pegged on the line that runs along its row of clubs.
class Hung extends Control:
	## How far under the line's height between two clubs a guernsey hangs.
	const DROP := 6.0
	## How far the line runs on past either end of its row.
	const RUN := 1600.0
	## The pegs' wood.
	const PEG := Color("e8dcc0")
	var _crest: Control
	var _pegs := Control.new()
	var _first := false
	var _last := false

	func _init(crest: Control, first: bool, last: bool) -> void:
		name = "Hung"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_first = first
		_last = last
		_crest = crest
		add_child(crest)
		_pegs.name = "Pegs"
		_pegs.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_pegs.set_anchors_preset(Control.PRESET_FULL_RECT)
		_pegs.draw.connect(_draw_pegs)
		add_child(_pegs)
		resized.connect(_place)

	## Takes a guernsey `s` across.
	func fit(s: float) -> void:
		_crest.custom_minimum_size = Vector2(s, s)
		custom_minimum_size = Vector2(s, s + DROP)
		_place()

	## Hangs it in the middle of its width.
	func _place() -> void:
		var s := _crest.custom_minimum_size.x
		_crest.size = Vector2(s, s)
		_crest.position = Vector2(roundf((size.x - s) / 2.0), DROP)
		queue_redraw()
		_pegs.queue_redraw()

	## Where the pegs hold it: on its shoulders.
	func _shoulders() -> Array:
		var s := _crest.size.x
		return [Vector2(_crest.position.x + s * 0.29, DROP + s * 0.075), Vector2(_crest.position.x + s * 0.71, DROP + s * 0.075)]

	func _draw() -> void:
		var at := _shoulders()
		var cord := UiKit.HEAD.lerp(UiKit.BG, 0.45)
		draw_polyline(PackedVector2Array([Vector2(-RUN if _first else 0.0, 1.0), Vector2(0.0, 1.0), at[0], at[1],
				Vector2(size.x, 1.0), Vector2(size.x + (RUN if _last else 0.0), 1.0)]), cord, 1.6, true)

	## The two pegs, over its shoulders.
	func _draw_pegs() -> void:
		var w := maxf(3.0, roundf(_crest.size.x * 0.05))
		var h := roundf(_crest.size.x * 0.13)
		for at in _shoulders():
			var top := Vector2(roundf(at.x - w / 2.0), roundf(at.y - h * 0.45))
			_pegs.draw_rect(Rect2(top, Vector2(w, h)), PEG)
			_pegs.draw_rect(Rect2(top + Vector2(0, h - 2.0), Vector2(w, 2.0)), PEG.darkened(0.35))


## Take a club that joins next season (director, 2026-11-09): the sheet says
## what it costs and gives, and nothing is played until its own button is pressed.
func _open_wait_sheet(code: String) -> void:
	if not GameState.years_can_play(GameDB.enter_year(code),
			GameState.custom_prospect_id != "" or not GameState.custom_club.is_empty()):
		UiKit.no_match_engine(self)
		return
	var club := GameDB.club_name(code)
	var ink := UiKit.club_ink(code, UiKit.PANEL)
	var box := UiKit.modal_box(self, 480.0, 0.0, UiKit.PANEL)
	var overlay: Control = box["overlay"]
	overlay.name = "WaitForClub"
	var v: VBoxContainer = box["body"]
	var head := UiKit.hbox(UiKit.Space.PAD)
	head.add_child(UiKit.club_marker(code, 66.0))
	var title := UiKit.sheet_title("Start with %s in %d?" % [club, GameDB.enter_year(code)])
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Parts.hold(title, [club, "in %d?" % GameDB.enter_year(code)])
	head.add_child(title)
	v.add_child(head)
	var lines := WaitWords.lines(code)
	if Challenge.kind(GameState) == "rebuild":   # the page behind says it too, but this is where it is agreed to
		lines.append("Your Rebuild is %s, built from nothing. %s keep their three best." % [
				club, GameDB.club_name(str(GameState.challenge.get("club", "")))])
	for said in lines:
		v.add_child(UiParts.point(Parts.sentence(str(said), UiKit.BODY), ink))
	var back := UiKit.btn("Back", UiKit.NAME)
	back.name = "WaitBack"
	var looked := UiKit.club_override
	UiKit.club_override = code   # the button that takes it wears its colours
	var go := UiKit.btn("Take %s" % club, UiKit.NAME, true)
	UiKit.club_override = looked
	go.name = "WaitGo"
	UiParts.foot(box["footer"], null, [back, go], _usable_size().x >= CLUBS_WIDE)
	back.pressed.connect(overlay.queue_free)
	go.pressed.connect(func():
		overlay.queue_free()
		_wait_for_club(code))


## The year or so without you, under the cover, then the club is yours and its
## first National Draft opens.
func _wait_for_club(code: String) -> void:
	if not GameState.waiting_clubs().has(code):
		return
	var first_season := GameDB.enter_year(code)
	ScreenTransition.run("Playing %s..." % WaitWords.years_without(code), func():
		await ScreenTransition.drawn()
		if GameState.begin_from_history(first_season):
			GameState.choose_sim_ahead_club(code)
			Router.go("draft")
			return
		GameState.begin_wait_for_club(code)
		while true:
			var line := GameState.sim_ahead_step()
			if line == "":
				break
			ScreenTransition.show_line(line)
			await ScreenTransition.drawn()
		GameState.choose_sim_ahead_club(code)
		Router.go("draft"))


## The sort orders for this draft.
func _sort_options() -> Array:
	return INTAKE_SORTS if _draft != null and _draft.intake_mode else SORTS


## How Choose your club is laid out for the width: 1 wide, 0 as on a phone.
func _grid_columns() -> int:
	return 1 if _usable_size().x >= CLUBS_WIDE else 0


## Takes the chosen club, starts its draft, then the interview, the season or
## the board.
func _on_club_chosen(code: String) -> void:
	_club = code
	UiKit.club_override = code
	UiKit.shade_ground()
	_phase = "board"
	_last_batch_start = _draft.pick_history.size()
	if GameState.choosing_club():
		GameState.choose_sim_ahead_club(code)
	elif GameState.opening_draft:
		GameState.choose_real_club(code)
	else:
		_held(_draft.start_for_user.bind(code))
	GameState.mark_dirty()
	if GameState.interview_before_draft():
		InterviewScene.back_to_draft = true
		Router.replace("interview")
		return
	if _season_without_draft():
		return
	_club_backdrop()
	_show_board()
	_run_rivals(func() -> void: pass)
	# A club taken on this screen meets its recruiting panel here, before the
	# first pick, not only once the draft is opened again.
	if GameState.first_offseason != 1 and not _meet_if_due():
		_intro_then_cards.call_deferred()


## A past season (Legacy mode, TODO row 142 L2) has no National Draft before
## it: its lists already hold that year's draftees. Nor have the real 2027
## lists: the real 2026 draft is on them (GameState.real_after_draft). Once your
## club is taken (and the press met), the season starts; an empty board is
## never shown. True when it moved on.
func _season_without_draft() -> bool:
	if not GameState.opening_draft or _draft.user_club == "":
		return false
	var legacy := GameState.dataset != Datasets.DEFAULT and GameDB.draftees.is_empty()
	if not legacy and not GameState.real_after_draft:
		return false
	# Its off-season comes first (row 199): the season starts when it closes.
	if GameState.first_offseason == 1:
		return false
	if GameState.finish_intake_draft():
		Router.replace("hub")
		return true
	return false


## The recruiting panel meets once before each National Draft, once the club
## is yours: true when it meets now.
func _meet_if_due() -> bool:
	if not _draft.intake_mode or _phase != "board" or _draft.is_finished() \
			or GameState.draft_meeting_year == GameState.season_year \
			or GameState.first_offseason == 1:
		return false
	GameState.draft_meeting_year = GameState.season_year
	# Saved at once: a career loaded mid-draft has had its meeting.
	GameState.mark_dirty()
	GameState.autosave()
	_show_meeting()
	return true


## Your club's colour behind the board once you have one (director,
## 2026-10-10: every screen in the gameday style); none on club choice.
func _club_backdrop() -> void:
	if _club == "" or get_node_or_null("ClubBackdrop") != null:
		return
	var bd := ClubBackdrop.new().setup(_club)
	add_child(bd)
	move_child(bd, 0)


## The top of the board: back, the live board and, at the National Draft, the way into the
## Combine, all on one band across the window (Parts.Band).
func _board_top() -> Parts.Band:
	var top := Parts.Band.new()
	_top = top
	_top_combine = null
	top.custom_minimum_size.y = _band_h()
	top.add_theme_constant_override("separation", UiKit.Space.PAD if _pc else UiKit.Space.TIGHT)
	var back := UiKit.btn("‹", 26)
	back.name = "BackToMenu"
	back.flat = true
	back.custom_minimum_size = Vector2(44, 44) if _pc else Vector2(48, 48)
	back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	back.tooltip_text = "Back to the menu. The draft waits for you to come back."
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		back.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	back.pressed.connect(back_to_menu)
	if _pc:
		top.add_child(back)
	else:
		# A thumb wide, it reaches over the page's margin to the window's edge.
		var edge := float(_margin.get_theme_constant("margin_left"))
		var seat := Control.new()
		seat.name = "BackSeat"
		seat.mouse_filter = Control.MOUSE_FILTER_IGNORE
		seat.custom_minimum_size = Vector2(48.0 - edge, 48)
		seat.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		seat.add_child(back)
		back.position.x = -edge
		back.size = back.custom_minimum_size
		top.add_child(seat)
	_back = back
	_board = _live_board()
	_board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_board)
	if _draft.intake_mode:
		var combine := _combine_button()
		if not _pc:
			UiKit.set_font_size(combine, UiKit.SECONDARY)
		top.add_child(combine)
		_top_combine = combine
	top.bleed = Vector3(_margin.get_theme_constant("margin_left"), _margin.get_theme_constant("margin_top"),
			_margin.get_theme_constant("margin_right"))
	_board_club = ""
	_dress_board(_club, false)
	return top


## The band across the top, its back arrow, and whether it is painted as ours now.
var _top: Parts.Band
var _back: Button
## The way into the Combine on the band, or null.
var _top_combine: Button
var _board_ours := false
## The least the band is tall under the window's top margin: a phone, a PC and a small PC.
const BAND_PHONE := 88.0
const BAND_PC := 88.0
const BAND_PC_SMALL := 66.0


## How tall the band is in this layout.
func _band_h() -> float:
	if _pc:
		return BAND_PC_SMALL if _pc_small else BAND_PC
	return BAND_PHONE


## The longest of `forms` (the fullest first) that a title bar has room for, beside the way
## into the Combine when that is on it too (`combine`).
func _bar_title(forms: Array, combine: bool) -> String:
	var room := _usable_size().x - 44.0 - (150.0 if combine else 40.0) * UiKit.text_scale
	for form: String in forms:
		if UiKit.DISPLAY.get_string_size(form, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(UiKit.H1)).x <= room:
			return form
	return str(forms[-1])


## A title bar whose arrow leaves for the menu, with `right` at its other end.
func _back_bar(title: String, right: Control = null) -> HBoxContainer:
	var bar := UiKit.top_bar(title, true, right,
			func() -> bool:
				back_to_menu()
				return true)
	var back := bar.get_node("TopBarBack") as Button
	back.name = "BackToMenu"
	back.tooltip_text = "Back to the menu. The draft waits for you to come back."
	return bar


## The button that opens the Combine.
func _combine_button() -> Button:
	var b := Parts.go("Combine", "CombineEntry", UiKit.BODY, HORIZONTAL_ALIGNMENT_RIGHT)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(_open_combine)
	return b


## The Combine (row 83): over the board, so the pool stays where it was left. A
## prospect's sheet opens over it in turn and comes back to the same place.
func _open_combine() -> void:
	_finish_night()
	if is_instance_valid(_combine):
		return
	_combine = CombineScreen.new()
	_combine.draft = _draft
	_combine.club = _club
	_combine.place = _combine_place
	_combine.inspect.connect(_open_player)
	add_child(_combine)
	_bid_after_close(_combine)
	FirstVisitIntro.show_if_due(self, "combine")


## Draft night's hero (director, 2026-10-14): the guernsey of the club on the
## clock, on its own - the club's own guernsey, as everywhere else in the
## game. No hanger ("remove the coat hanger from the guernsey") and no lectern.
## Decoration: it takes no tap.
## The guernsey's square against the band's least height: it stands whole on the stripes.
const GUERNSEY_SHARE := 0.94
## The holder of the guernsey on the stage.
var _hung: Control
## The club whose guernsey is on the stage.
var _hung_code := ""


## The guernsey's size on the stage.
func _crest_size() -> float:
	return floorf(_band_h() * GUERNSEY_SHARE)


## The stage: the guernsey of the club on the clock, taking no taps.
func _stage() -> Control:
	var h := UiKit.hbox(0)
	h.name = "DraftStage"
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hung = Control.new()
	_hung.name = "DraftGuernsey"
	_hung.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hung.resized.connect(_seat_crest)
	_hung.custom_minimum_size = Vector2(round(_crest_size() * (0.8 if _pc else 0.68)), 0)
	h.add_child(_hung)
	# The narrowest phone, or a small one at the largest text, keeps the room for the words and the
	# Combine; the band has the club's colour.
	h.visible = _pc or _usable_size().x >= _band_least()
	_hung_code = ""
	_hang(_club)
	return h


## The least width a phone's band holds everything in: its fixed parts, the longest of the plain
## words beside the guernsey, and the Combine.
func _band_least() -> float:
	var fs := UiKit.px(UiKit.SECONDARY)
	var words := UiKit.BOLD.get_string_size("100 prospects left", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var combine := UiKit.BOLD.get_string_size("Combine ›", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 24.0
	return 164.0 + words + (combine if _draft.intake_mode else 0.0)


## Show `code`'s guernsey on the stage.
func _hang(code: String) -> void:
	if not is_instance_valid(_hung) or code == "" or code == _hung_code:
		return
	_hung_code = code
	UiKit.clear(_hung)
	var s := _crest_size()
	var crest := UiKit.club_marker(code, s)
	crest.size = Vector2(s, s)
	_hung.add_child(crest)
	_seat_crest()


## Stands the guernsey in the middle of the band, however tall its words have made it.
func _seat_crest() -> void:
	if _hung.get_child_count() == 0:
		return
	var crest := _hung.get_child(-1) as Control
	crest.position = Vector2(round((_hung.custom_minimum_size.x - crest.size.x) / 2.0),
			maxf(0.0, round((_hung.size.y - crest.size.y) / 2.0)))


## A real-lists career's off-season, before the opening National Draft (row
## 199; director, 2026-11-15: "yes, should be the full off season"): trades
## and free agency are open, and close when the coach starts the draft (on a
## Legacy start, the season). Our guernsey on our stripes, and beside it (on a phone under it)
## what is open and until when.
func _show_first_offseason() -> void:
	var legacy := GameDB.draftees.is_empty()
	var agents := EraRules.on("free_agency")   # from 2012; a Legacy start before it has the trade period alone
	var big := _wide and UiKit.view_height(self) >= FIRST_TALL
	_root.add_theme_constant_override("separation", UiKit.Space.PAD)
	# The class can be looked over before the draft: the Combine opens from here too.
	var combine := _combine_button() if _draft.intake_mode and not legacy else null
	_root.add_child(_back_bar(_bar_title(["The %d off-season" % GameState.season_year,
			"%d off-season" % GameState.season_year, "Off-season"], combine != null), combine))
	var page := UiKit.panel(UiKit.PANEL, 0, 0)
	page.name = "FirstOffseason"
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var halves := BoxContainer.new()
	halves.vertical = not _wide
	halves.mouse_filter = Control.MOUSE_FILTER_IGNORE
	halves.size_flags_vertical = Control.SIZE_EXPAND_FILL
	halves.add_theme_constant_override("separation", 0)
	var stage := UiParts.ClubStage.new(_club, _wide)
	halves.add_child(stage)
	var room := MarginContainer.new()
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "top", "right", "bottom"]:
		room.add_theme_constant_override("margin_" + side, UiKit.Space.APART if big else (UiKit.Space.GUTTER if _pc else UiKit.Space.COLUMN))
	halves.add_child(room)
	var said := UiKit.vbox(UiKit.Space.WIDE if big else UiKit.Space.ROOM)
	var open_l := UiKit.lbl("Trades and free agency are open" if agents else "The trade period is open", UiKit.RATING, UiKit.TEXT, true)
	open_l.add_theme_font_override("font", UiKit.DISPLAY)
	Parts.hold(open_l, ["are open", "is open"])
	said.add_child(open_l)
	var points := ["Every club can trade players and picks.",
			"Every club can sign free agents, the players delisted this year among them."] if agents \
			else ["Every club can trade players and picks, and sign the players delisted this year."]
	points.append("They close when the National Draft starts." if not legacy
			else "They close when the %d season starts. There is no National Draft before it." % GameDB.START_YEAR)
	for words in points:
		said.add_child(Parts.sentence(str(words), UiKit.BODY))
	# Your challenge, said here too: free agency is where a Rebuild's rule bites.
	var rule := Challenge.stated_line(GameState) if Challenge.kind(GameState) in ["youth", "rebuild"] else ""
	if rule != "":
		var rule_l := UiKit.lbl(rule, UiKit.BODY, UiKit.TEXT, true)
		Parts.hold(rule_l, [Parts.tail(rule)])
		rule_l.name = "ChallengeRule"
		said.add_child(rule_l)
	_say_first(said, FIRST_SIZES[-1])
	var trades := UiParts.link_row("Trades & Contracts", "Trade, sign and re-sign before they close." if agents
			else "Trade and re-sign before it closes.")
	trades.name = "FirstOffseasonTrades"
	var until := trades.find_child("Detail", true, false) as Label
	Parts.hold(until, [Parts.tail(until.text)])
	trades.pressed.connect(func() -> void: Router.go("offseason"))
	var start := UiKit.btn("Start the %d season" % GameDB.START_YEAR if legacy else "Start the draft", UiKit.NAME, true)
	start.name = "FirstOffseasonStart"
	start.custom_minimum_size = Vector2(0, 48)
	if big:
		# The ways on stand as big as the words over them.
		trades.least = 64.0 / UiKit.text_scale
		UiKit.set_font_size(trades.find_child("Title", true, false), UiKit.NAME)
		UiKit.set_font_size(until, UiKit.BODY)
		UiKit.set_font_size(start, UiKit.HEADING)
		start.custom_minimum_size.y = 56.0
	start.pressed.connect(_end_first_offseason)
	UiKit.feel(start, "main")
	# A phone on its side has the two ways on beside each other.
	var acts: BoxContainer = UiKit.hbox(UiKit.Space.PAD) if _wide and not _pc else UiKit.vbox(UiKit.Space.PAD)
	for b: Control in [trades, start]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		acts.add_child(b)
	if _wide:
		stage.size_flags_stretch_ratio = FIRST_STAGE if _pc else FIRST_STAGE_LOW
		page.custom_minimum_size.x = minf(FIRST_W, _usable_size().x - 2.0 * UiKit.Space.COLUMN)
		page.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		page.add_child(halves)
		var col := UiKit.vbox(UiKit.Space.APART if big else (UiKit.Space.BROAD if _pc else UiKit.Space.LOOSE))
		room.add_child(col)
		var scroll := UiKit.scroll(said)
		col.add_child(scroll)
		col.add_child(acts)
		_root.add_child(page)
		if _pc:
			# The words and the two ways on are one block, halfway down our stripes.
			col.alignment = BoxContainer.ALIGNMENT_CENTER
			scroll.size_flags_vertical = Control.SIZE_FILL
			var fit := _fit_first.bind(col, scroll, said, acts)
			for told: Signal in [col.resized, said.minimum_size_changed, acts.minimum_size_changed]:
				told.connect(fit)
			fit.call()
	else:
		stage.custom_minimum_size.y = FIRST_LEAST
		room.add_child(said)
		page.add_child(UiKit.scroll(halves))
		_root.add_child(page)
		_root.add_child(acts)


## The sizes of the first off-season's heading and of the points under it, the biggest first. A
## PC takes the first that leaves room for the ways on (_fit_first); a phone has the last.
const FIRST_SIZES := [[UiKit.HERO, UiKit.SHEET_TITLE], [UiKit.HERO, UiKit.HEADING], [UiKit.HERO, UiKit.NAME],
	[UiKit.RATING, UiKit.HEADING], [UiKit.RATING, UiKit.NAME], [UiKit.RATING, UiKit.BODY]]


## Gives the first off-season's words their biggest sizes that fit over the ways on (`acts`), and
## the room they need, no more.
func _fit_first(col: VBoxContainer, scroll: ScrollContainer, said: VBoxContainer, acts: Control) -> void:
	if col.size.x <= 1.0 or col.size.y <= 1.0:
		return
	var tall := col.size.y - acts.get_combined_minimum_size().y - col.get_theme_constant("separation")
	for sizes: Array in FIRST_SIZES:
		if _first_tall(said, sizes, col.size.x) <= tall or sizes == FIRST_SIZES[-1]:
			_say_first(said, sizes)
			break
	scroll.custom_minimum_size.y = minf(said.get_combined_minimum_size().y, tall)


## Sets the first off-season's heading and points at `sizes`, each point's square level with its
## first line.
static func _say_first(said: VBoxContainer, sizes: Array) -> void:
	if said.get_meta("sizes", []) == sizes:
		return
	said.set_meta("sizes", sizes)
	for part in said.get_children():
		if part is Label:
			UiKit.set_font_size(part, int(sizes[0]))
			UiKit.shade(part, int(sizes[0]))
		else:
			UiKit.set_font_size(part.get_child(1), int(sizes[1]))
			(part.get_child(0) as Control).custom_minimum_size.y = UiKit.px(int(sizes[1])) * 1.3


## How tall the first off-season's words stand at `sizes`, `wide` across.
static func _first_tall(said: VBoxContainer, sizes: Array, wide: float) -> float:
	var tall := float(said.get_theme_constant("separation") * (said.get_child_count() - 1))
	for part in said.get_children():
		var l := (part if part is Label else part.get_child(1)) as Label
		var fs := UiKit.px(int(sizes[0 if part is Label else 1]))
		var room := wide if part is Label else wide - UiKit.Space.CLOSE - (part.get_child(0) as Control).custom_minimum_size.x
		var font := l.get_theme_font("font")
		var h := font.get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, room, fs).y
		tall += h + l.get_theme_constant("line_spacing") * roundf(h / font.get_height(fs))
	return tall


## The first off-season: the height from which its words are at their largest, the widest it
## stands, our stripes against the words beside them (on a phone on its side too), and the least
## they are tall over them.
const FIRST_TALL := 640.0
const FIRST_W := 1280.0
const FIRST_STAGE := 0.72
const FIRST_STAGE_LOW := 0.44
const FIRST_LEAST := 168.0


## A panel in a club's colour as a sheet has it: our edge along its top, the club's wash
## fading down it.
static func _washed(code: String) -> PanelContainer:
	var p := PanelContainer.new()
	var face := UiKit.style(UiKit.PANEL, 0, 0)
	face.set_border_width_all(0)
	face.border_width_top = UiKit.SHEET_EDGE
	face.border_color = UiKit.label_ink()
	p.add_theme_stylebox_override("panel", face)
	var lead := UiKit.club_wash(code)
	p.draw.connect(func() -> void:
		var top := Color(lead, float(UiKit.TINT_SHARE["sheet"]))
		var none := Color(lead, 0.0)
		var h := minf(p.size.y * 0.5, 220.0)
		p.draw_polygon(PackedVector2Array([Vector2(0, UiKit.SHEET_EDGE), Vector2(p.size.x, UiKit.SHEET_EDGE),
				Vector2(p.size.x, h), Vector2(0, h)]), PackedColorArray([top, top, none, none])))
	return p


## A club's guernsey as big as its room lets it be, up to `most`, in the middle of it.
class BigGuernsey extends Control:
	var _most := 0.0
	var _crest: Control

	func _init(code: String, least: float, most: float) -> void:
		name = "BigGuernsey"
		_most = maxf(least, most)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(least, least)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		_crest = UiKit.club_marker(code, least)
		add_child(_crest)
		resized.connect(_place)

	## As big as the room lets it be, in the middle of it.
	func _place() -> void:
		var s := floorf(clampf(minf(size.x, size.y - 2.0 * UiKit.Space.PAD), custom_minimum_size.y, _most))
		_crest.custom_minimum_size = Vector2(s, s)
		_crest.size = Vector2(s, s)
		_crest.position = ((size - _crest.size) / 2.0).floor()


## Start on the first off-season: through a loading screen when there is a draft.
func _end_first_offseason() -> void:
	# Closing the trade period and free agency takes a moment (0.5-0.8 s, bug
	# bash 2026-11-25): the cover and its line go up first (director, batch F).
	if not GameDB.draftees.is_empty():
		ScreenTransition.run("Starting the draft...", _close_first_offseason)
		return
	_close_first_offseason()


## Closes the first off-season and saves, then the season or the board.
func _close_first_offseason() -> void:
	# The rival picks the close starts (trades first, then the draft) are
	# spread over frames like any other run of them.
	_last_batch_start = _draft.pick_history.size()
	_held(GameState.close_first_offseason)
	GameState.autosave()
	if _season_without_draft():
		return
	_show_board()
	_run_rivals(func() -> void: pass)
	if not _meet_if_due():
		_intro_then_cards.call_deferred()


# ---------------------------------------------------------------------------
# Persistent summary and responsive workspace
# ---------------------------------------------------------------------------
## The board: the first off-season while it is open; else the title bar, the live
## board, the pages (Prospects, Picks, My list, Order) and the foot (its own layout
## on a PC).
func _show_board() -> void:
	_search_timer.stop()
	_apply_margins()   # Choose your club has none
	_root.add_theme_constant_override("separation", UiKit.Space.CLOSE)   # nor any gaps
	UiKit.clear(_root)
	if GameState.first_offseason == 1:
		_show_first_offseason()
		return
	_board = null
	_your_pick = null
	_spots_line = null
	_recent_box = null
	_run_box = null
	_run_key = ""
	_board_club = ""
	_why_box = null
	_top = null
	_back = null
	_board_ours = false
	_role_labels.clear()
	_role_buttons.clear()
	_need_labels.clear()
	_pc_side = null
	_pc_card = null
	_captions = null
	if _pc:
		_show_board_pc()
		return
	if _short:
		_root.add_child(_compact_header())
	else:
		_root.add_child(_board_top())
		_root.add_child(_night_line())
		_root.add_child(_why_line())
	_challenge_line(_root)
	if _short:
		# No board on a short landscape screen: the reason line sits under the header.
		_root.add_child(_why_line())

	_main_tabs = UiKit.hbox(0)
	_main_tabs.visible = not _wide
	_root.add_child(_main_tabs)
	var body := UiKit.hbox(UiKit.Space.GUTTER)
	body.name = "DraftWorkspace"
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root.add_child(body)
	_pool_panel = _build_pool()
	_pool_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pool_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_pool_panel)
	_activity_panel = _build_activity()
	_activity_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if _wide:
		# Beside the pool; wider with the text, up to half the page, where it is as wide as a phone.
		var room := UiKit.view_width(self)
		_activity_panel.custom_minimum_size.x = minf(clampf(room * 0.36, 276, 360) * (1.6 * UiKit.text_scale - 0.6),
				floorf(room / 2.0) - UiKit.Space.COLUMN)
	else:
		_activity_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(_activity_panel)
	_root.add_child(_footer())
	_refresh()
	_update_visibility()


## Your challenge, said on the board where it bites (Youth only, Rebuild).
func _challenge_line(into: Control) -> void:
	var rule := Challenge.stated_line(GameState) if Challenge.kind(GameState) in ["youth", "rebuild"] else ""
	if rule == "":
		return
	var said := UiKit.lbl(rule, UiKit.SECONDARY, UiKit.TEXT)
	said.name = "ChallengeRule"
	into.add_child(said)


# ---------------------------------------------------------------------------
# The PC layout (row 171; director, 2026-11-26: "every sheet gets a wide layout",
# "No scrolling: split a screen into stages instead"). 1280 units wide: the picks so
# far, the prospects as a table and the page of the one picked out, side by side. 960:
# the prospects and the picks are pages of one column, his page stays beside them.
# Lists turn pages.
# ---------------------------------------------------------------------------
## The paged list the PC layout uses.
const PagedRows := preload("res://scripts/ui/PagedRows.gd")
## The pieces the draft room's screens share.
const Parts := preload("res://scripts/ui/DraftParts.gd")
## Narrower than this (in units) the PC layout has the prospects and the picks as pages of
## one column.
const PC_SMALL_W := 1100.0
## How wide the picks' column is.
const PC_LOG_W := 256.0
## How wide the page of the prospect picked out is.
const PC_PAGE_W := 332.0
## The same on a small PC.
const PC_PAGE_SMALL_W := 316.0
## How wide the clock's words are on the live board.
const PC_CLOCK_W := 280.0
## The same on a small PC.
const PC_CLOCK_SMALL_W := 256.0
## How wide a prospect's sheet is on a PC, in two columns.
const PC_SHEET_W := 900.0
## The same for a man who has played, with every rating on it.
const PC_SHEET_KNOWN_W := 1080.0
## A sheet on a small PC, which is lower: in three.
const PC_SHEET_SMALL_W := 936.0
## The same on a wide one at the larger text.
const PC_SHEET_BIG_W := 1240.0
## True in the PC layout.
var _pc := false
## True on a PC narrower than PC_SMALL_W: two stages.
var _pc_small := false
## The player on the card.
var _pc_sel := ""              # the player on the card
## The PC column holding the card and the activity.
var _pc_side: VBoxContainer
## The PC card of the chosen player.
var _pc_card: VBoxContainer
## The pool's Previous button.
var _pc_prev: Button
## The pool's Next button.
var _pc_next: Button

## How many entries the pick log has in all.
var _history_total := 0        # pick log entries in all, built or not
## The chosen pool row's style.
var _pc_row_on: StyleBoxFlat
## A pool row's style.
var _pc_row_off: StyleBoxFlat


## Whether the area is roomy enough for the PC layout.
func _pc_gate(area: Vector2) -> bool:
	return ScreenLayout.roomy(area.x, area.y) and area.y >= 500.0


## Fits the margin to the whole screen.
func _pc_fit_window() -> void:
	if is_instance_valid(_margin):
		_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_root.queue_sort()   # the rows keep the tall room otherwise, Pass off the foot of it


## The PC board: the band with the live board across the window; under them the picks
## (or our list, or the order), the prospects, and the page of the one picked out over the
## pick's buttons. On a small PC the first two take turns in one column.
func _show_board_pc() -> void:
	# A room grows to its contents and never shrinks back: the club chooser, and
	# the board's first layout before its text knows its width, leave it
	# thousands of units tall. The PC board fits the window, so the room snaps
	# back now and again on the frame after each refresh, once the layout has settled.
	_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_board_top())
	_challenge_line(_root)
	var body := UiKit.hbox(UiKit.Space.GUTTER)
	body.name = "DraftWorkspace"
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root.add_child(body)
	_activity_panel = _build_activity()
	_activity_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if _pc_small:
		_activity_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		_activity_panel.custom_minimum_size.x = PC_LOG_W
	_pool_panel = _pc_pool()
	_main_tabs = UiKit.hbox(0)
	if _pc_small:
		# The prospects and the picks take turns under their own tabs, beside his page.
		var turns := UiKit.vbox(UiKit.Space.CLOSE)
		turns.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		turns.add_child(_main_tabs)
		turns.add_child(_activity_panel)
		turns.add_child(_pool_panel)
		body.add_child(turns)
	else:
		_main_tabs.visible = false
		body.add_child(_main_tabs)
		body.add_child(_activity_panel)
		body.add_child(_pool_panel)
	_pc_side = UiKit.vbox(UiKit.GAP)
	_pc_side.name = "DraftSide"
	# Wider for larger text, so his words keep their lines.
	_pc_side.custom_minimum_size.x = _pc_page_w(_pc_small)
	_pc_side.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_pc_side)
	_pc_card = UiKit.vbox(UiKit.Space.ROOM)
	_pc_card.name = "DraftCard"
	_pc_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_pc_side.add_child(_pc_card)
	_pc_side.add_child(_footer())
	_refresh()
	_update_visibility()


## How wide the page of the prospect picked out is at this text size, on a `small` PC or not.
static func _pc_page_w(small: bool) -> float:
	return (PC_PAGE_SMALL_W if small else PC_PAGE_W) + roundf((UiKit.text_scale - 1.0) * 130.0)


## The PC pool: the filters, then the prospects as a table with its captions, whose pages
## turn from the line under it.
func _pc_pool() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	panel.name = "DraftPool"
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	panel.add_child(v)
	v.add_child(_filters())
	var table := UiKit.vbox(UiKit.Space.HAIR)
	table.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(table)
	table.add_child(_pc_captions())
	var rows := PagedRows.new()
	rows.name = "PlayerRows"
	rows.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rows.paged.connect(_pc_pool_paged)
	table.add_child(rows)
	_board_box = rows
	var pager := UiKit.hbox(UiKit.GAP)
	pager.name = "PoolPager"
	pager.custom_minimum_size.y = Parts.PAGER
	v.add_child(pager)
	if _low_page():
		# The filters' row has no room for it at the larger text.
		var sort := _sort_picker()
		sort.custom_minimum_size.y = Parts.PAGER
		sort.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pager.add_child(sort)
	_board_info = UiKit.ellipsis("", UiKit.SECONDARY, UiKit.MUTED)
	_board_info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pager.add_child(_board_info)
	_pc_prev = _page_turn("‹ Back", "PoolPrev", HORIZONTAL_ALIGNMENT_RIGHT)
	_pc_prev.pressed.connect(func(): (_board_box as PagedRows).prev_page())
	pager.add_child(_pc_prev)
	_pc_next = _page_turn("More prospects" if _draft.intake_mode else "More players", "PoolNext", HORIZONTAL_ALIGNMENT_RIGHT)
	_pc_next.pressed.connect(_pc_pool_next)
	pager.add_child(_pc_next)
	_board_scroll = null
	return panel


## The table's columns: his age and his price (League draft), a rating.
## His age's column.
const PC_AGE_W := 30
## The price's column.
const PC_PRICE_W := 58
## A rating's column.
const PC_READ_W := 56


## The words over the table's figures.
func _pc_captions() -> HBoxContainer:
	var h := UiKit.hbox(UiKit.GAP)
	h.name = "PoolCaptions"
	var lead := Control.new()
	lead.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(lead)
	if not _draft.intake_mode:
		h.add_child(Parts.cell("Age", UiKit.FINE, UiKit.MUTED, false, PC_AGE_W, true))
		h.add_child(Parts.cell("Price", UiKit.FINE, UiKit.MUTED, false, PC_PRICE_W, true))
	h.add_child(_read_caption("OVR"))
	h.add_child(_read_caption("POT"))
	h.add_child(UiKit.spacer(0))
	return h


## The word over a column of reads, in the middle of it as they are.
func _read_caption(word: String) -> Label:
	var l := Parts.cell(word, UiKit.FINE, UiKit.MUTED, false, PC_READ_W)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## A prospect's line in the table: his name (with his positions when he plays two, "Suits us",
## the star of the scouting list, and the guernsey of a club with a tie to him), what kind of
## player he is in his position's ink and how tall (his age and his price in the League draft), his OVR and POT. A tap
## puts him on the page beside it, whose button picks him.
func _pc_player_row(p: Dictionary) -> Control:
	var id := str(p["id"])
	var f := _facts_of(p)
	var row := PanelContainer.new()
	row.name = "Player_" + id
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_theme_stylebox_override("panel", _pc_row_style(id == _pc_sel))
	var made := Parts.row_button("Inspect_" + id, _pc_pick_row.bind(id))
	var inspect: Button = made[0]
	inspect.tooltip_text = _row_tip(p, GameDB.player_display_name(p))
	row.add_child(inspect)
	var h: HBoxContainer = made[1]
	var who := UiKit.hbox(UiKit.Space.CLOSE)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.size_flags_stretch_ratio = 1.0 if UiKit.text_scale > 1.2 else 1.35
	h.add_child(who)
	var name_l := UiKit.person_line(GameDB.player_display_name(p), UiKit.BODY)
	name_l.name = "PlayerName"
	name_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	who.add_child(name_l)
	# At the largest text the League draft's figures leave what he is no room: his positions stay.
	var said := _draft.intake_mode or UiKit.text_scale < 1.2
	if Ratings.role_tag(p).contains("/") or not said:
		var both := UiKit.line(Ratings.role_tag(p), UiKit.FINE, Parts.role_ink(p), true)
		both.name = "Positions"
		both.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		who.add_child(both)
	var fit := _fit_label(p)
	if fit != null:
		who.add_child(fit)
	if ScoutingList.has(GameState, id):
		who.add_child(Parts.Star.new())
	if not _draft.has(id) and _tie_word(p) != "":
		var tie := UiKit.club_marker(str((_draft.bid_ties[id] as Dictionary)["club"]), 24.0)
		tie.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		who.add_child(tie)
	var own := OwnProspect.tag(p)
	if own != "":
		var own_l := UiKit.line(own, UiKit.SECONDARY, UiKit.TEXT, true)
		own_l.name = "Own_" + id
		who.add_child(own_l)
	var kind := UiKit.facts_line(PackedStringArray([str(f["type"])] + ([str(f["height"])] if _draft.intake_mode else [])),
			UiKit.SECONDARY, Parts.role_ink(p))
	kind.name = "Kind_" + id
	kind.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	kind.visible = said
	h.add_child(kind)
	if not _draft.intake_mode:
		h.add_child(Parts.cell(str(f["age"]).replace(" yo", ""), UiKit.SECONDARY, UiKit.TEXT, false, PC_AGE_W, true))
		h.add_child(Parts.cell(str(f["price"]) if str(f["price"]) != "" else "-", UiKit.SECONDARY, UiKit.TEXT, false, PC_PRICE_W, true))
	h.add_child(Parts.Reads.new(str(f["ovr"]), str(f["pot"]), UiKit.NAME, PC_READ_W))
	_ignore_mouse(h)
	return row


## A PC pool row's style: a rule under it; the one whose page is open raised.
func _pc_row_style(selected: bool) -> StyleBoxFlat:
	if _pc_row_on == null:
		_pc_row_off = UiKit.line_row(false)
		_pc_row_on = UiKit.line_row(false)
		_pc_row_on.bg_color = UiKit.SURFACE
		_pc_row_on.border_width_bottom = 0
		for sb in [_pc_row_on, _pc_row_off]:
			for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
				(sb as StyleBoxFlat).set_content_margin(side, 0.0)
	return _pc_row_on if selected else _pc_row_off


## Puts a player on the card.
func _pc_pick_row(id: String) -> void:
	_pc_sel = id
	_pc_paint_rows()
	_pc_card_refresh()


## Restyles the pool rows for the player on the card.
func _pc_paint_rows() -> void:
	if not is_instance_valid(_board_box):
		return
	for c in _board_box.get_children():
		var n := str(c.name)
		if n.begins_with("Player_") and c is PanelContainer:
			(c as PanelContainer).add_theme_stylebox_override("panel", _pc_row_style(n.substr(7) == _pc_sel))


## The card keeps its player while he is on the page; otherwise it takes the
## page's first.
func _pc_sync_sel() -> void:
	if not _pc or not is_instance_valid(_board_box):
		return
	var box := _board_box as PagedRows
	var on_page: Array = []
	var rows := box.rows()
	for i in range(rows.size()):
		var n := str(rows[i].name)
		if n.begins_with("Player_") and (box.shown == 0 or (i >= box.first and i < box.first + box.shown)):
			on_page.append(n.substr(7))
	if not on_page.has(_pc_sel):
		_pc_sel = str(on_page[0]) if not on_page.is_empty() else ""
	_pc_paint_rows()
	_pc_card_refresh()


## The pool's page changed: its line ("DEF  ·  1-14 of 37"), the page
## buttons and the card.
func _pc_pool_paged() -> void:
	if not is_instance_valid(_board_box) or not is_instance_valid(_pc_next):
		return
	var box := _board_box as PagedRows
	_refresh_pool_info()
	var left := _pool_rows_n + _hidden_in_filter() - (box.first + box.shown)
	_pc_next.visible = left > 0
	_pc_prev.visible = box.first > 0
	_pc_sync_sel()


## The pool's next page, building more rows when the page runs out.
func _pc_pool_next() -> void:
	var box := _board_box as PagedRows
	if box.can_next():
		box.next_page()
	elif _shown < _last_rows.size():
		# The next page is past the rows built so far: build the next lot first.
		_shown += PAGE_SIZE
		_keep_rows = true
		_refresh_board()
		_keep_rows = false
		box.next_page(true)


## The pool's page line: the position and the search, then the rows shown of all they find; with
## neither, the rows alone ("Prospects 1-15").
func _pc_page_words(n: int) -> String:
	var said := PackedStringArray()
	if not _role.is_empty():
		said.append(_role)
	if _search.strip_edges() != "":
		said.append("\"%s\"" % _search.strip_edges())
	var box := _board_box as PagedRows
	if n > 0 and box != null and box.shown > 0:
		var at := "%d-%d" % [box.first + 1, mini(box.first + box.shown, n)]
		# The band over the board already says how many are left in all.
		said.append(("Prospects " if _draft.intake_mode else "Players ") + at if said.is_empty() else "%s of %d" % [at, n])
	return "  ·  ".join(said)


## The page of the prospect picked out in the table: who he is and the read of him, then as
## much of his sheet as the column holds, what matters most first; and the button that picks
## him, beside the one that opens the whole sheet.
func _pc_card_refresh() -> void:
	if not is_instance_valid(_pc_card):
		return
	UiKit.clear(_pc_card)
	var p := _player_by_id(_pc_sel) if _pc_sel != "" else {}
	if p.is_empty():
		_pc_card.add_child(Parts.sentence("Nobody picked out. Tap a player to see him here.", UiKit.BODY, UiKit.MUTED))
		return
	var id := str(p["id"])
	_pc_card.add_child(_who_head(p, "Card", true))
	var room := PagedRows.new()
	room.name = "CardBody"
	room.turns = false
	room.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_pc_card.add_child(room)
	for block: Control in [_best_block(p, false), _need_block(p, false), _scouts_block(p, false)]:
		if block == null:
			continue
		if room.get_child_count() > 0:
			block.set_meta("air", UiKit.Space.PAD)
			room.add_child(block)
			continue
		# The first goes in a row at a time: a low window shows as much of it as it can.
		var air := block.get_theme_constant("separation")
		for row in block.get_children():
			block.remove_child(row)
			row.set_meta("air", air)
			room.add_child(row)
		room.get_child(0).set_meta("with_next", true)
		block.queue_free()
	var why := "" if _draft.has(id) or _draft.can_pick_player(p) or _draft.is_finished() else _draft.pick_block_reason(p)
	if why != "":
		var said := Parts.sentence(why, UiKit.SECONDARY, UiKit.BAD if _draft.is_user_turn() else UiKit.TEXT)
		said.name = "CardBlocked"
		_pc_card.add_child(said)
	var acts := UiKit.hbox(UiKit.GAP)
	acts.name = "CardActions"
	_pc_card.add_child(acts)
	var sheet := Parts.go("Full sheet", "HisSheet")
	sheet.custom_minimum_size.x = 92
	sheet.pressed.connect(_open_player.bind(id))
	acts.add_child(sheet)
	var b := UiKit.btn("", UiKit.BODY, true)
	b.name = "Pick_" + id
	b.custom_minimum_size = Vector2(0, 44)
	b.clip_text = true
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(_on_pick.bind(p))
	acts.add_child(b)
	_set_pick_state(b, b, p)
	b.text = _pick_words(p, _pc_side.custom_minimum_size.x - 104.0 - 60.0)


## What the button that picks him says: "Sign Harry Ashcroft" (his name as short as `room`
## asks), or what he costs in the League draft.
func _pick_words(p: Dictionary, room: float) -> String:
	if not _draft.intake_mode:
		return "Draft for %s" % Contracts.money(_draft.price(p))
	var words := ""
	for form in UiKit.name_forms(GameDB.player_display_name(p)):
		words = "Sign " + str(form)
		if UiKit.BOLD.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(UiKit.BODY)).x <= room:
			break
	return words


## A paged list for the PC layout (two columns on a small PC).
func _pc_rows_box(node_name: String, gap := 0.0) -> Container:
	var box := PagedRows.new()
	box.name = node_name
	box.gap = gap
	box.columns = 2 if _pc_small else 1
	box.col_gap = 20.0
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return box


## Words that turn a list's page, at the `side` of the line they stand at.
static func _page_turn(text: String, node_name: String, side: HorizontalAlignment) -> Button:
	var b := Parts.go(text, node_name, UiKit.SECONDARY, side)
	b.custom_minimum_size = Vector2(UiKit.px(64), Parts.PAGER)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b


## The buttons that turn a paged list, under it, each shown only when there is a page
## that way.
func _pc_pager(box: Container, prefix: String, more_text: String, back_text: String) -> Control:
	var h := UiKit.hbox(UiKit.GAP)
	h.name = prefix + "Pager"
	h.custom_minimum_size.y = Parts.PAGER
	var back := _page_turn(back_text, prefix + "Back", HORIZONTAL_ALIGNMENT_LEFT)
	back.pressed.connect(func(): (box as PagedRows).prev_page())
	h.add_child(back)
	var push := Control.new()
	push.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(push)
	var more := _page_turn(more_text, prefix + "More", HORIZONTAL_ALIGNMENT_RIGHT)
	more.pressed.connect(_pc_more.bind(box))
	h.add_child(more)
	back.visible = false
	more.visible = false
	h.visible = false
	var rows := box as PagedRows
	rows.paged.connect(func():
		var total := _history_total if box == _history_box else rows.total
		more.visible = total - rows.first - rows.shown > 0
		back.visible = rows.first > 0
		h.visible = more.visible or back.visible)
	return h


## The next page of a paged list, building more pick log rows when it runs out.
func _pc_more(box: Container) -> void:
	var rows := box as PagedRows
	if rows.can_next():
		rows.next_page()
	elif box == _history_box and _history_shown < _history_total:
		# Older picks than the log has built: build the next lot first.
		_history_shown += PAGE_SIZE
		_refresh_history()
		rows.next_page(true)


## A pick in the log on one line: its number, the club's guernsey, who it took (or whose pick
## passed and why) and his position; ours in the heading's ink. A tap on a pick opens his
## sheet, and the pointer over it says the rest (_log_tip).
func _pc_log_row(entry: Dictionary) -> Control:
	var code := str(entry["club"])
	var mine := code == _club
	var passed := entry.has("why")
	var no := int(entry["pick"])
	var row := PanelContainer.new()
	row.name = "History%s_%d" % ["Pass" if passed else "Pick", no]
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	var sb := UiKit.line_row(false)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		sb.set_content_margin(side, 0.0)
	row.add_theme_stylebox_override("panel", sb)
	var made := Parts.row_button(("HistoryPassLine_%d" if passed else "HistoryInspect_%d") % no,
			func() -> void:
				if not passed:
					_open_player(str(entry.get("player_id", ""))))
	var line := made[0] as Button
	line.disabled = passed or _player_by_id(str(entry.get("player_id", ""))).is_empty()
	line.tooltip_text = "Pick %d · Round %d\n%s %s" % [no, int(entry["round"]), GameDB.club_name(code), _pass_words(entry)] \
			if passed else _log_tip(entry)
	row.add_child(line)
	var h: HBoxContainer = made[1]
	h.add_child(Parts.cell(str(no), UiKit.BODY, UiKit.TEXT if mine else UiKit.MUTED, mine, 24, true))
	var crest := UiKit.club_marker(code, 22.0)
	crest.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(crest)
	if passed:
		h.add_child(_pass_line(entry, UiKit.TEXT if mine else UiKit.MUTED))
	else:
		# What gives way first is a third and a second position, then his first name.
		var forms := UiKit.name_forms(_entry_player_name(entry))
		var roles := str(entry.get("role", "")).split("/")
		h.add_child(Parts.Ends.new([[forms[0], "/".join(roles)], [forms[0], "/".join(roles.slice(0, 2))], [forms[0], roles[0]],
				[forms, roles[0]], [forms, ""]], UiKit.HEAD if mine else UiKit.TEXT, UiKit.ROLE_COLOUR.get(roles[0], UiKit.MUTED), true, _log_men))
		if bool(entry.get("released", false)):
			var gone := UiKit.line("released", UiKit.SECONDARY, UiKit.MUTED)
			gone.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(gone)
	_ignore_mouse(h)
	return row


## How the log's lines agree on what gives way for want of room: the picks made, the picks
## passed, and on a phone what is said of a pick, the club that made it and whose bid it matched.
var _log_men: Parts.Voice
var _log_passes: Parts.Voice
var _log_kinds: Parts.Voice
var _log_clubs: Parts.Voice
var _log_bids: Parts.Voice


## Whose pick passed and why, in one line of the log.
func _pass_line(entry: Dictionary, ink: Color) -> Parts.Ends:
	var ends := Parts.Ends.new(_pass_ways(str(entry["club"]), _pass_words(entry)), ink, ink, false, _log_passes)
	ends.side.name = "HistoryPassWhy_%d" % int(entry["pick"])
	return ends


## The ways a line says whose pick passed and why, the fullest first: the club and "passed:
## list full", or the reason alone beside it; last the reason without the club, for its
## guernsey stands there.
func _pass_ways(code: String, why: String) -> Array:
	var bare := why.trim_prefix("passed: ")
	var ways: Array = []
	for who in [GameDB.club_name(code), GameDB.club_short(code)]:
		ways.append([who, why])
		ways.append([who, bare])
	ways.append(["", bare])
	return ways


## Why a pick passed, for its line in the log: "passed: list full".
func _pass_words(entry: Dictionary) -> String:
	var why := str(entry["why"])
	return "passed: " + str(PASS_WHY[why]) if PASS_WHY.has(why) else "passed"


## The short screen's header: back, the status and round, the cap and the
## Combine button.
func _compact_header() -> Control:
	var h := UiKit.hbox(UiKit.Space.ROOM)
	var back := UiKit.btn("‹", UiKit.TITLE)
	back.flat = true
	back.custom_minimum_size = Vector2(44, 44)
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		back.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	back.pressed.connect(back_to_menu)
	h.add_child(back)
	var v := UiKit.vbox(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	_status = UiKit.fit_line(PackedStringArray([""]), UiKit.SECTION_HEAD, UiKit.TEXT, true)
	_status.name = "DraftStatus"
	_status.add_theme_font_override("font", UiKit.DISPLAY)
	v.add_child(_status)
	_round_info = UiKit.lbl("", UiKit.SECONDARY, UiKit.MUTED)
	v.add_child(_round_info)
	var cap := _cap_lines()
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(cap)
	if _draft.intake_mode:
		h.add_child(_combine_button())
	return h


## The live board (P-15) on the band: the guernsey of the club on the clock, "Pick 12: Fremantle"
## in its ink (painted large on our own colour when it is our turn), our next pick ("Our pick: 14,
## two away"), the round and what is left, and on a PC the run of coming picks, ours lit. A tap
## opens the pick log (and finishes a replay).
func _live_board() -> PanelContainer:
	var p := PanelContainer.new()
	p.name = "LiveBoard"
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.tooltip_text = "Tap to see every club's selections."
	p.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	p.gui_input.connect(_on_board_input)
	var top := UiKit.hbox(UiKit.Space.PAD if _pc else UiKit.Space.CLOSE)
	top.name = "OnTheClock"
	p.add_child(top)
	top.add_child(_stage())
	var words := _clock_words()
	top.add_child(words)
	if _pc:
		var run := _run_row()
		words.size_flags_horizontal = Control.SIZE_FILL
		words.custom_minimum_size.x = _clock_w()
		run.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		run.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		top.add_child(run)
		if not _draft.intake_mode:
			var left := _cap_lines()
			left.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			left.custom_minimum_size.x = PC_LEFT_SMALL_W if _pc_small else PC_LEFT_W
			_spots_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			left.add_child(_spots_line)
			top.add_child(left)
	_ignore_mouse(top)
	return p


## How wide the clock's words stand on a PC at this text size.
func _clock_w() -> float:
	return (PC_CLOCK_SMALL_W if _pc_small else PC_CLOCK_W) + roundf((UiKit.text_scale - 1.0) * 160.0)


## Under the band on a phone, on one line: the last pick made, then the run of coming picks with
## ours lit. While the board replays the night the last picks have all of it.
func _night_line() -> Control:
	var strip := UiKit.vbox(0)
	strip.name = "NightLine"
	strip.mouse_filter = Control.MOUSE_FILTER_STOP
	strip.tooltip_text = "Tap to see every club's selections."
	strip.gui_input.connect(_on_board_input)
	var h := UiKit.hbox(UiKit.GAP)
	strip.add_child(h)
	_recent_box = Parts.Latest.new()
	_recent_box.name = "RecentPicks"
	_recent_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_recent_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(_recent_box)
	var run := _run_row()
	run.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	run.size_flags_stretch_ratio = 2.2
	h.add_child(run)
	_trade_box = UiKit.vbox(0)
	_trade_box.name = "LatestTrade"
	strip.add_child(_trade_box)
	# What needs a sentence has the page's whole width.
	strip.add_child(_passed_line)
	strip.add_child(_spots_line)
	_ignore_mouse(strip)
	return strip


## Why a rival took or passed on a prospect you opened (P-18), under the band on a phone.
## Hidden while it has nothing to say.
func _why_line() -> VBoxContainer:
	_why_box = UiKit.vbox(0)
	_why_box.name = "RivalWhy"
	_why_box.visible = false
	return _why_box


## How wide what is left stands at the right of a PC's live board.
const PC_LEFT_W := 150.0
## The same on a small PC.
const PC_LEFT_SMALL_W := 128.0


## The words beside the guernsey on the live board: the pick on the clock, your next pick, then
## the round and (in the National Draft on a phone) what is left, your picks with no spot on the
## list to fill, and a pick of yours that passed. The line of picks with no spot (_spots_line) is
## made here; a PC places it with what is left (_live_board).
func _clock_words() -> VBoxContainer:
	var v := UiKit.vbox(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	_status = UiKit.fit_line(PackedStringArray([""]), UiKit.SECTION_HEAD, UiKit.TEXT, true)
	_status.name = "DraftStatus"
	_status.add_theme_font_override("font", UiKit.DISPLAY)
	UiKit.shade(_status, UiKit.SECTION_HEAD)
	v.add_child(_status)
	_your_pick = UiKit.lbl("", UiKit.BODY, UiKit.TEXT, true)
	_your_pick.name = "YourNextPick"
	_your_pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# On a phone the round is there only where it fits beside what is left.
	# Which draft it is, and its round where that fits beside it.
	_round_info = UiKit.fit_line(PackedStringArray([""]), UiKit.SECONDARY, UiKit.TEXT)
	_round_info.name = "ClockRound"
	if _pc:
		var two := UiKit.hbox(UiKit.Space.ROOM)
		v.add_child(two)
		two.add_child(_your_pick)
		v.add_child(_round_info)
		if _draft.intake_mode:
			# The coming picks have the rest of the band, so what is left stands here.
			var count := _cap_lines()
			count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			_cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			two.add_child(count)
	else:
		v.add_child(_your_pick)
		v.add_child(_round_info)
		var left := _cap_lines()
		_cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_cap_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		v.add_child(left)
	_spots_line = UiKit.lbl("", UiKit.SECONDARY, UiKit.TEXT)
	_spots_line.name = "SpotsOpen"
	_spots_line.visible = false
	_passed_line = UiKit.lbl("", UiKit.SECONDARY, UiKit.TEXT, true)
	_passed_line.name = "YourPicksPassed"
	_passed_line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_passed_line.visible = false
	if _pc:
		if _draft.intake_mode:
			v.add_child(_spots_line)
		v.add_child(_passed_line)
	else:
		_status.resized.connect(_fit_clock, CONNECT_DEFERRED)
	return v


## What is left to draft from or to spend, at the right of the clock's words: the cap, and
## under it what this pick may cost.
func _cap_lines() -> VBoxContainer:
	var v := UiKit.vbox(0)
	v.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_cap = UiKit.line("", UiKit.SECONDARY, UiKit.TEXT)
	_cap.name = "SalaryCap"
	_cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(_cap)
	_cap_note = UiKit.line("", UiKit.SECONDARY, UiKit.TEXT)
	_cap_note.name = "CapThisPick"
	_cap_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_cap_note.visible = false
	v.add_child(_cap_note)
	return v


## Dresses the band in the stripes of the club on the clock; on our turn (`ours`) its words are larger.
func _dress_board(code: String, ours: bool) -> void:
	if not is_instance_valid(_top) or code == "" or (code == _board_club and ours == _board_ours):
		return
	_board_club = code
	_board_ours = ours
	_top.dress(code)
	if _pc:
		_passed_line.add_theme_color_override("font_color", UiKit.TEXT)   # it stands on the stripes there
	else:
		_passed_line.add_theme_color_override("font_color", UiKit.BAD)


## How large the clock's words are: across the room on our turn, quieter while we wait.
func _status_size() -> int:
	if _short:
		return UiKit.SECTION_HEAD
	if _pc:
		if _pc_small:
			return UiKit.H1 if _board_ours else UiKit.SECTION_HEAD
		return 44 if _board_ours else UiKit.TITLE
	return UiKit.TITLE if _board_ours else UiKit.SECTION_HEAD


## The clock's words, longest first (the row takes the longest that fits), in `ink`.
func _say_status(words: PackedStringArray, ink: Color) -> void:
	_status.add_theme_color_override("font_color", ink)
	var line := _status as UiKit.FitLine
	var fs := _status_size()
	# Display sizes are large enough at every text size: larger, the club's name would not fit.
	UiKit.set_font_size(line, maxi(fs, mini(UiKit.px(fs), UiKit.TITLE)), "font_size", true)
	UiKit.shade(line, fs)
	line.choices = words
	line.tooltip_text = words[0]
	line.text = words[0]
	line._choose()
	_fit_clock()


## One coming pick's width in the run, and its guernsey's: the club's code is on the
## chest from 32 px.
const RUN_CELL := 35.0
## The guernsey's size in the run.
const RUN_CREST := 34.0
## The same on a phone, where the pick's number stands beside the guernsey.
const RUN_CELL_LOW := 43.0
const RUN_CREST_LOW := 22.0


## How wide a coming pick is in this layout, at the text size in use.
func _run_cell_w() -> float:
	return RUN_CELL if _pc else RUN_CREST_LOW + (RUN_CELL_LOW - RUN_CREST_LOW) * UiKit.text_scale


## The run of coming picks: a holder as wide as the board, filled by _fill_run, again when
## its width changes. The holder asks for no width of its own, so the board can shrink.
func _run_row() -> Control:
	var hold := Control.new()
	hold.name = "ComingPicks"
	hold.clip_contents = true
	hold.custom_minimum_size.y = RUN_CREST + ceilf(UiKit.px(UiKit.SECONDARY) * 1.25) + 6.0 if _pc else RUN_CREST_LOW + 4.0
	_run_box = UiKit.hbox(UiKit.Space.TIGHT)
	_run_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hold.add_child(_run_box)
	hold.resized.connect(func() -> void:
		if _run_after >= 0:
			_fill_run(_run_after))
	return hold


## The pick the run follows on from, or -1 when it shows nothing.
var _run_after := -1


## The picks after `clock_pick`, as many as the row holds (nothing for -1). When our own
## next two are further off than that, they take the last places, past a line.
func _fill_run(clock_pick: int) -> void:
	if not is_instance_valid(_run_box):
		return
	_run_after = clock_pick
	var seq: Array = _draft.pick_sequence
	var hold := _run_box.get_parent() as Control
	var some := clock_pick >= 0 and clock_pick < seq.size()
	# On a phone the replay's last picks have the whole line.
	hold.visible = some and (_pc or not replaying())
	if _pc:
		# With no pick to come, what the clock says has the run's room too.
		(_passed_line.get_parent() as Control).size_flags_horizontal = Control.SIZE_FILL if some else Control.SIZE_EXPAND_FILL
	if not some:
		UiKit.clear(_run_box)
		_run_key = ""
		return
	var fit := maxi(1, int((hold.size.x - 2.0) / (_run_cell_w() + float(UiKit.Space.TIGHT))))
	var ours: Array = []
	if not _draft.passed_clubs.has(_club):
		for no in range(clock_pick + 1, seq.size() + 1):
			if str(seq[no - 1]) == _club:
				ours.append(no)
				if ours.size() == (2 if fit > 4 else 1):
					break
	var far: Array = []
	var coming: Array = []
	for go in range(3):
		coming = range(clock_pick + 1, mini(clock_pick + fit - far.size(), seq.size()) + 1)
		var out := ours.filter(func(no): return not coming.has(no)) if fit > 2 else []
		if out.size() == far.size():
			break
		far = out
	var key := "%s|%s|%s" % [coming, far, coming.map(func(no): return seq[no - 1])]
	if key == _run_key:
		return
	_run_key = key
	UiKit.clear(_run_box)
	for no in coming:
		_run_box.add_child(_run_cell(int(no)))
	if not far.is_empty():
		var gap := ColorRect.new()
		gap.color = Color(UiKit.TEXT, 0.28)
		gap.custom_minimum_size = Vector2(2, 0)
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_run_box.add_child(gap)
		for no in far:
			_run_box.add_child(_run_cell(int(no)))


## One coming pick in the run: the club's guernsey over the pick's number, or beside it on a
## phone; the number of ours in bold.
func _run_cell(no: int) -> PanelContainer:
	var code := str(_draft.pick_sequence[no - 1])
	var ours := code == _club
	var p := PanelContainer.new()
	p.name = "RunPick_%d" % no
	p.custom_minimum_size.x = _run_cell_w()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var v: BoxContainer = UiKit.vbox(0) if _pc else UiKit.hbox(UiKit.Space.SLIM)
	p.add_child(v)
	var crest := UiKit.club_marker(code, RUN_CREST if _pc else RUN_CREST_LOW)
	crest.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	crest.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.add_child(crest)
	var n := UiKit.line(str(no), UiKit.SECONDARY, UiKit.TEXT, ours)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.add_child(n)
	_ignore_mouse(v)
	return p


## A tap on the live board ends the replay and opens the pick log.
func _on_board_input(event: InputEvent) -> void:
	if (event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT
			and not event.is_pressed()) or (event is InputEventScreenTouch and not event.is_pressed()):
		_finish_replay()
		_select_tab("picks")
		accept_event()


# One row answers both "what does my list need?" and "show me those players":
# a compact All, then a card per position with the count and the need.
## The position filters: All, then a cell per position with how many our list has there
## and what it still needs.
func _position_filters() -> Control:
	var h := UiKit.hbox(UiKit.Space.TIGHT)
	h.name = "PositionFilters"
	_all_button = UiKit.btn("All", UiKit.BODY)
	_all_button.name = "Filter_ALL"
	_all_button.custom_minimum_size = Vector2(FILTER_ALL_W, 40.0 if _pc else FILTER_H)
	_all_button.tooltip_text = "Show every position."
	_all_button.pressed.connect(_set_role.bind(""))
	h.add_child(_all_button)
	for role in ROLES:
		var b := UiKit.btn("", UiKit.BODY)
		b.name = "Position_" + role
		_role_buttons[role] = b
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var v: BoxContainer = UiKit.hbox(UiKit.Space.CLOSE) if _filters_in_line(_usable_size()) else UiKit.vbox(UiKit.Space.TUCK)
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		b.add_child(v)
		var count_label := UiKit.line("", UiKit.BODY, UiKit.MUTED, true)
		count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(count_label)
		_role_labels[role] = count_label
		# One answer per position: short of the match-day side, light on a
		# full list's depth, or covered. Each player fills one spot only.
		var need := UiKit.line("", UiKit.FINE, UiKit.MUTED)
		need.name = "Need_" + role
		need.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(need)
		_need_labels[role] = need
		b.tooltip_text = "Tap to show only %s; tap again for all." % str(UiKit.ROLE_LABEL[role]).to_lower()
		_ignore_mouse(v)
		# A Button does not measure what is put in it.
		var fit := func() -> void:
			var least := v.get_combined_minimum_size()
			b.custom_minimum_size = Vector2(least.x + FILTER_AIR, maxf(40.0 if _pc else FILTER_H, least.y + FILTER_AIR))
		v.minimum_size_changed.connect(fit)
		fit.call()
		b.pressed.connect(func(): _set_role("" if _role == role else role))
		h.add_child(b)
	return h


## True where a position filter says its count and its need in one line: on a PC whose pool, between
## the picks and his page, holds the longest of all four ("RUCK 44 covered") beside All.
func _filters_in_line(area: Vector2) -> bool:
	if not _pc_gate(area) or area.x < PC_SMALL_W:
		return false
	var need := FILTER_ALL_W
	for role in ROLES:
		need += UiKit.Space.TIGHT + FILTER_AIR + UiKit.Space.CLOSE \
				+ UiKit.BOLD.get_string_size(role + " 44", HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(UiKit.BODY)).x \
				+ UiKit.FONT.get_string_size("covered", HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(UiKit.FINE)).x
	return need <= area.x - PC_LOG_W - _pc_page_w(false) - 2.0 * (UiKit.Space.COLUMN + UiKit.Space.GUTTER)


## The least a position filter is tall, the air round what it says, and how wide All is.
const FILTER_H := 44.0
const FILTER_AIR := 8.0
const FILTER_ALL_W := 46.0


## The foot of the page: what has to be said before the next button is pressed, then our own
## pick's buttons, or the one that ends the draft. In a low window the words stand beside a
## button that has the foot to itself.
func _footer() -> Control:
	var col := UiKit.vbox(UiKit.Space.CLOSE)
	col.name = "DraftFooter"
	_next_picks = UiKit.lbl("", UiKit.BODY, UiKit.TEXT)
	_next_picks.name = "UpcomingPicks"
	_next_picks.visible = false
	var line: BoxContainer = col
	if _wide and not _pc:
		line = UiKit.hbox(UiKit.Space.COLUMN)
		line.name = "FootLine"
		line.alignment = BoxContainer.ALIGNMENT_END
		_next_picks.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_next_picks.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		col.add_child(line)
	line.add_child(_next_picks)
	# Over them, or beside them on a phone on its side, which has no height to spare.
	var beside := _wide and not _pc
	_staff_btn = _act_button("Your staff disagree" if beside else "Your staff disagree on this pick", "StaffDisagree", _ask_staff)
	_staff_btn.visible = false
	if not beside:
		col.add_child(_staff_btn)
	# Plain buttons for your own pick; none is the recommended one.
	_acts = UiKit.hbox(UiKit.GAP)
	_acts.name = "PickActions"
	(col if _draft.intake_mode else line).add_child(_acts)
	if beside:
		_acts.add_child(_staff_btn)
	_pick_me_btn = _act_button("Pick for me", "PickForMe", _on_pick_for_me)
	_acts.add_child(_pick_me_btn)
	if _draft.intake_mode:
		_pass_btn = _act_button("Pass", "PassPick", _on_pass)
		_pass_btn.size_flags_stretch_ratio = 0.6
		_acts.add_child(_pass_btn)
		# Picks trade live on the night (director 2026-10-25), at any time: the
		# sheet pauses the board; players never move on draft night.
		_trade_btn = _act_button("Trade picks", "TradePicks", _on_trade_picks)
		_acts.add_child(_trade_btn)
	elif _wide:
		_acts.alignment = BoxContainer.ALIGNMENT_END
		_pick_me_btn.size_flags_horizontal = Control.SIZE_FILL
		_pick_me_btn.custom_minimum_size.x = LONE_W
	_finish_btn = UiKit.btn("Finish draft" if _draft.intake_mode else "Start season", UiKit.NAME, true)
	_finish_btn.name = "StartSeason"
	_finish_btn.custom_minimum_size = Vector2(LONE_MAIN_W if _wide else 0.0, 48)
	if _wide:
		_finish_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	_finish_btn.pressed.connect(_on_finish)
	UiKit.feel(_finish_btn, "end")     # the end of the draft: the siren
	line.add_child(_finish_btn)
	return col


## The least a button is wide that has the foot of a wide window to itself, and the same for the
## one that ends the draft.
const LONE_W := 128.0
const LONE_MAIN_W := 200.0


## One of the foot's plain buttons.
func _act_button(text: String, node_name: String, call: Callable) -> Button:
	var b := UiKit.btn(text, UiKit.BODY)
	b.name = node_name
	b.custom_minimum_size = Vector2(0, 44 if _pc else 48)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(call)
	return b


## The trade sheet over the board. After a deal the pick on the clock may have
## moved: the model runs on to your next turn and the board replays the picks.
func _on_trade_picks() -> void:
	_finish_night()
	_finish_replay()
	if is_instance_valid(_trade_sheet):
		_trade_sheet.queue_free()
	_trade_sheet = DraftTradeSheet.open(self, _draft, _after_trade)
	_bid_after_close(_trade_sheet)
	FirstVisitIntro.show_if_due(self, "draft_trade")


## After a pick trade: the draft runs on to your turn and the board replays the picks.
func _after_trade() -> void:
	var before := _draft.pick_history.size()
	_held(_draft.auto_until_user_turn)
	GameState.mark_dirty()
	_last_batch_start = before
	_refresh()
	_run_rivals(func() -> void:
		if _draft.pick_history.size() > before:
			_start_replay(before))


## Pick for me: passes when that is the call, else makes the pick.
func _on_pick_for_me() -> void:
	if _draft.pick_for_me_passes():
		_on_pass()
		return
	_finish_night()
	var before := _draft.pick_history.size()
	if _held(_draft.pick_for_me):
		GameState.mark_dirty()
		_last_batch_start = before
		_after_mine(_after_my_pick.bind(before))


## Passes your pick.
func _on_pass() -> void:
	_finish_night()
	var before := _draft.pick_history.size()
	if _held(_draft.user_pass):
		GameState.mark_dirty()
		_last_batch_start = before
		var took := before < _draft.pick_history.size() and str(_draft.pick_history[before].get("club", "")) == _club
		_after_mine(_after_my_pick.bind(before) if took else _start_replay.bind(before))


## Shows a tab.
func _select_tab(key: String) -> void:
	_tab = key
	if key != "pool":
		_side_tab = key
	_update_visibility()
	if key == "order" and is_inside_tree() and not get_tree().process_frame.is_connected(_order_to_clock):
		get_tree().process_frame.connect(_order_to_clock, CONNECT_ONE_SHOT)


## Shows the panels and views for the tab and layout, refreshing any that
## missed a pick.
func _update_visibility() -> void:
	var active := _side_tab if _wide else _tab
	if _pc:
		# 960: the prospects or the picks. 1280: everything at once.
		_pool_panel.visible = not _pc_small or _tab == "pool"
		_activity_panel.visible = not _pc_small or _tab != "pool"
		active = _side_tab
	else:
		_pool_panel.visible = _wide or _tab == "pool"
		_activity_panel.visible = _wide or _tab != "pool"
	_history_view.visible = active == "picks"
	_squad_view.visible = active == "squad"
	_order_view.visible = active == "order"
	_refresh_tabs()
	# The pick log is only rebuilt while in view: catch it up.
	if (replaying() or _history_stale) and _history_view.is_visible_in_tree():
		_refresh_history()
	if _mine_stale and _squad_view.is_visible_in_tree():
		_refresh_mine()
	if _order_stale and _order_view.is_visible_in_tree():
		_refresh_order()
	if is_instance_valid(_recent_box):
		_recent_box.visible = _recent_wanted()


## Rebuilds the tab rows; the Picks tab carries its count. The pages on a phone and a small
## PC include the prospects ("Tab_pool", "Tab_picks", "Tab_squad", "Tab_order"); beside the
## prospects the picks' column has its own ("SideTab_picks" and so on).
func _refresh_tabs() -> void:
	UiKit.clear(_main_tabs)
	UiKit.clear(_side_tabs)
	var picks: Button = null
	var row_w := 0.0
	for item in [["pool", "Prospects" if _draft.intake_mode else "Players"], ["picks", "Picks"],
			["squad", "My list"], ["order", "Order"]]:
		var key: String = item[0]
		var label := str(item[1])
		# Every pick called so far, passes included, so the count matches the log.
		var called := _shown_picks() + _shown_passes()
		if key == "picks" and called > 0:
			label += " (%d)" % called
		if _pc_small or not _pc:
			var b := UiKit.tab(label, _tab == key)
			b.name = "Tab_" + key
			b.pressed.connect(_select_tab.bind(key))
			_main_tabs.add_child(b)
			row_w += b.get_combined_minimum_size().x
			if key == "picks":
				picks = b
		if key != "pool" and not _pc_small:
			var side := UiKit.tab(label, _side_tab == key)
			side.name = "SideTab_" + key
			side.pressed.connect(_select_tab.bind(key))
			_side_tabs.add_child(side)
	if not _wide and row_w > _usable_size().x - 2.0 * UiKit.Space.ROOM:
		picks.text = "Picks"   # a narrow phone at the largest text: the log's first row has the count


# ---------------------------------------------------------------------------
# Draft pool. Short screens scroll the filters with the rows, rather than
# leaving only a few pixels for players below a fixed filter toolbar.
# ---------------------------------------------------------------------------
## The draft pool: its filters over its rows in a scroll, straight on the page on a
## phone, on a panel beside the picks.
func _build_pool() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	panel.name = "DraftPool"
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	panel.add_child(v)
	_board_box = UiKit.vbox(0)
	_board_box.name = "PlayerRows"
	var filters := _filters()
	if _short:
		var content := UiKit.vbox(UiKit.Space.CLOSE)
		content.add_child(filters)
		content.add_child(_board_box)
		_board_scroll = UiKit.scroll(content)
		v.add_child(_board_scroll)
	else:
		v.add_child(filters)
		_board_scroll = UiKit.scroll(_board_box) if _wide else _plain_scroll(_board_box)
		v.add_child(_board_scroll)
	_board_scroll.name = "PoolScroll"
	if not _wide and not _short:
		_square_rows()
	return panel


## How tall a prospect's row is set on a phone, so that a whole number of them fills the page and no
## man is cut in half at its foot; 0 before the page is laid out.
var _row_h := 0.0
## Waits for the list to come to rest after a scroll.
var _rest: Timer
## Seconds the list has been still when it is squared up, and how long that takes.
const REST_WAIT := 0.12
const REST_MOVE := 0.15


## UiKit.scroll without the soft edge at its foot: that would grey out the last whole man, and
## here nothing is cut in half there.
static func _plain_scroll(child: Control) -> ScrollContainer:
	var s := UiKit.Page.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.follow_focus = true
	s.scroll_deadzone = 12
	UiKit.style_scrollbar(s.get_v_scroll_bar())
	child.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.add_child(child)
	UiKit._let_drags_through(s)
	return s


## Watches a phone's list: its rows fit the page, and it comes to rest on a whole man.
func _square_rows() -> void:
	_row_h = 0.0
	_rest = Timer.new()
	_rest.name = "ListRest"
	_rest.one_shot = true
	_rest.wait_time = REST_WAIT
	_rest.timeout.connect(_rest_list)
	_board_scroll.add_child(_rest, false, Node.INTERNAL_MODE_BACK)
	_board_scroll.resized.connect(_fit_rows, CONNECT_DEFERRED)
	_board_scroll.get_v_scroll_bar().value_changed.connect(func(_at: float) -> void:
		if _rest.is_inside_tree():
			_rest.start())


## Sets every row as tall as lets a whole number of them fill the page.
func _fit_rows() -> void:
	if _pc or _short or not is_instance_valid(_board_scroll) or not is_instance_valid(_board_box) or _board_scroll.size.y < ROW_LEAST:
		return
	var rows: Array = _board_box.get_children().filter(func(c: Node) -> bool: return c.has_meta("reads") and not c.is_queued_for_deletion())
	var tall := ROW_LEAST
	for row: Control in rows:
		row.custom_minimum_size.y = 0.0
		tall = maxf(tall, row.get_combined_minimum_size().y)
	var page := _board_scroll.size.y
	_row_h = floorf(page / maxf(1.0, floorf(page / tall)))
	for row: Control in rows:
		row.custom_minimum_size.y = _row_h
	# The button for more has as much room as a man, so the end of the list is square too.
	var more := _board_box.get_node_or_null("MoreSeat") as Control
	if more != null:
		more.custom_minimum_size.y = _row_h


## Brings a list left between two men to the nearer of them.
func _rest_list() -> void:
	if _row_h <= 0.0 or not is_instance_valid(_board_scroll) or not UiKit.motion_on():
		return
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_rest.start()   # a finger still holds it
		return
	var bar := _board_scroll.get_v_scroll_bar()
	var to := roundf(bar.value / _row_h) * _row_h
	if absf(to - bar.value) < 1.0 or bar.value + bar.page >= bar.max_value - 1.0:
		return
	create_tween().tween_property(_board_scroll, "scroll_vertical", int(to), REST_MOVE) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## The pool's filters: a cell per position, then search and sort (beside them on a small PC,
## which has no height to spare), then, while a filter or a search is on, what is listed
## and what our list has there (a PC says it beside the page buttons).
func _filters() -> Control:
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	_pool_total = UiKit.line("", UiKit.FINE, UiKit.MUTED)
	_pool_total.visible = false
	v.add_child(_pool_total)
	var places := _position_filters()
	v.add_child(places)
	_refresh_role_tabs()

	var search_row: Control = places
	if not _pc_small:
		search_row = UiKit.hbox(UiKit.Space.CLOSE)
		v.add_child(search_row)
	_search_field = UiKit.search_field(_search)
	_search_field.name = "PlayerSearch"
	_search_field.text_changed.connect(func(text: String):
		_search = text
		_shown = PAGE_SIZE
		_search_timer.start())
	Parts.fit_search(_search_field, PackedStringArray(["Search players...", "Search..."]))
	Parts.flat_field(_search_field, UiKit.GAP if _pc else 0)
	search_row.add_child(_search_field)
	if not _low_page():
		search_row.add_child(_sort_picker())
	if _pc_small:
		_search_field.custom_minimum_size.x = 96
		for role in ROLES:
			(_role_buttons[role] as Button).size_flags_horizontal = Control.SIZE_FILL
	if not _pc:
		_board_info = UiKit.lbl("", UiKit.SECONDARY, UiKit.MUTED)
		v.add_child(_board_info)
		if not _tight():
			_reads_captions(search_row, v)
	return v


## The words over the two columns of reads on a phone, once for the whole list: at the end of the
## search and sort line, whose search is then a glass that opens as it is tapped; or on a line of
## their own where that one has no room for them.
func _reads_captions(tools: Control, under: Control) -> void:
	_captions = Control.new()
	_captions.name = "ReadsCaptions"
	_captions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_captions.custom_minimum_size.y = UiKit.px(UiKit.SECONDARY) + UiKit.Space.TIGHT
	for word in ["OVR", "POT"]:
		var l := UiKit.line(word, UiKit.SECONDARY, UiKit.MUTED)
		l.name = word
		_captions.add_child(l)
	if _wide or _usable_size().x < TOOLS_W:
		_captions.size_flags_horizontal = Control.SIZE_SHRINK_END
		under.add_child(_captions)
	else:
		_captions.size_flags_vertical = Control.SIZE_FILL
		# What the sort leaves is theirs to stand at the end of; an open search takes it.
		_captions.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
		_captions.size_flags_stretch_ratio = 0.01
		tools.add_child(_captions)
		_glass_search()
	# Again once the line itself is laid out: the rows may be in place before it is.
	(_captions.get_parent() as Container).sort_children.connect(_line_captions, CONNECT_DEFERRED)
	if not _board_box_watched():
		_board_box.sort_children.connect(_line_captions, CONNECT_DEFERRED)


## The captions over the reads, and the least a phone's search and sort line is wide to hold them.
var _captions: Control
const TOOLS_W := 336.0
## The search glass's width while it is shut.
const GLASS_W := 44.0


## Whether the rows' box already tells the captions where the columns are.
func _board_box_watched() -> bool:
	return not is_instance_valid(_board_box) or _board_box.sort_children.is_connected(_line_captions)


## Stands the captions over the columns of the first row there is.
func _line_captions() -> void:
	if not is_instance_valid(_captions) or not is_instance_valid(_board_box) or not _captions.is_visible_in_tree():
		return
	for row in _board_box.get_children():
		var reads: Control = row.get_meta("reads") if row.has_meta("reads") else null
		if reads == null or row.is_queued_for_deletion() or reads.size.x <= 1.0:
			continue
		var end := _captions.global_position.x + _captions.size.x
		var lead := reads.find_child("OVR", true, false) as Control
		# The row is laid out from the outside in, so its reads may still move under them.
		if not reads.item_rect_changed.is_connected(_captions_soon):
			reads.item_rect_changed.connect(_captions_soon)
		var need := end - lead.global_position.x
		if need <= 0.0 or need > _usable_size().x * CAPTIONS_MOST:
			_captions.custom_minimum_size.x = 0.0   # not in place yet: never let them push the page wide
			_captions_soon()
			return
		_captions.custom_minimum_size.x = need
		var start := end - _captions.custom_minimum_size.x
		for word in ["OVR", "POT"]:
			var over := reads.find_child(word, true, false) as Control
			var l := _captions.get_node(word) as Label
			l.position = Vector2(roundf(over.global_position.x + (over.size.x - l.get_minimum_size().x) / 2.0 - start), _caption_y(l))
		return


## The most of the page's width the captions are ever given; a row that asks for more isn't laid out yet.
const CAPTIONS_MOST := 0.6


## Stands the captions again next frame, once however often it is asked.
func _captions_soon() -> void:
	if is_inside_tree() and not get_tree().process_frame.is_connected(_line_captions):
		get_tree().process_frame.connect(_line_captions, CONNECT_ONE_SHOT)


## How far down their line the captions stand: on the sort's own baseline where they share it.
func _caption_y(l: Label) -> float:
	var sort := _captions.get_parent().get_node_or_null("SortPlayers") as Control
	if sort == null:
		return 0.0
	var font := sort.get_theme_font("font")
	var fs := sort.get_theme_font_size("font_size")
	var base := sort.global_position.y + (sort.size.y - font.get_height(fs)) / 2.0 + font.get_ascent(fs)
	return roundf(base - _captions.global_position.y - l.get_theme_font("font").get_ascent(l.get_theme_font_size("font_size")))


## The search as a glass a thumb wide, that opens over the sort's place while it is written in and
## stays open while it has words in it.
func _glass_search() -> void:
	Parts.fit_search(_search_field, PackedStringArray(["Search players...", "Search...", ""]))
	_search_field.tooltip_text = "Search players"
	_search_field.draw.connect(func() -> void:
		if not _search_open():
			var at := Vector2(8, _search_field.size.y / 2.0 - 2.0)
			_search_field.draw_arc(at, 7.0, 0.0, TAU, 28, UiKit.TEXT, 2.0, true)
			_search_field.draw_line(at + Vector2(5.2, 5.2), at + Vector2(11, 11), UiKit.TEXT, 2.5, true))
	_search_field.focus_entered.connect(_open_search)
	_search_field.focus_exited.connect(_open_search)
	_search_field.text_changed.connect(func(_said: String) -> void: _open_search())
	_open_search()


## Whether the search is written in, or holds words.
func _search_open() -> bool:
	return _search_field.has_focus() or _search_field.text != ""


## Opens the search glass, or shuts it once it is empty and left.
func _open_search() -> void:
	if not is_instance_valid(_search_field) or not is_instance_valid(_captions):
		return
	var open := _search_open()
	_search_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL if open else Control.SIZE_FILL
	_search_field.custom_minimum_size.x = 0.0 if open else GLASS_W
	_search_field.clear_button_enabled = open
	_search_field.add_theme_constant_override("minimum_character_width", 4 if open else 0)
	Parts.flat_field(_search_field, 0, open)
	var sort := _search_field.get_parent().get_node_or_null("SortPlayers") as Control
	if sort != null:
		sort.visible = not open


## The sort picker.
func _sort_picker() -> OptionButton:
	var sort_option := UiKit.option()
	sort_option.name = "SortPlayers"
	var sort_options := _sort_options()
	for i in range(sort_options.size()):
		sort_option.add_item(str(sort_options[i][1]))
		if str(sort_options[i][0]) == _sort:
			sort_option.select(i)
	Parts.flat_pick(sort_option)
	sort_option.item_selected.connect(func(idx: int):
		_sort = str(sort_options[idx][0])
		_shown = PAGE_SIZE
		_refresh_board(true))
	return sort_option


## Restyles the position filters, as Team selection's: the one chosen in an outline, the rest words alone.
func _refresh_role_tabs() -> void:
	for key in [""] + ROLES:
		var b: Button = _all_button if key == "" else _role_buttons[key]
		TeamBuilder.paint_pick(b, _role == key)
		if key != "":
			_role_labels[key].add_theme_color_override("font_color", UiKit.TEXT if _role == key else UiKit.MUTED)


## Filters the pool to a position ("" for all).
func _set_role(role: String) -> void:
	_role = role
	_shown = PAGE_SIZE
	_refresh_role_tabs()
	_refresh_board(true)


## The pool's players for the filters and sort.
func _board_rows(available := true) -> Array:
	return _draft.board(_role, "", _search.strip_edges(), _sort, available)


## The pool's filter line. A position chosen: how many are left there ("31 MID left"); a search:
## how many it found. With neither it holds the order alone and a phone hides it: the strip says how
## many are left. During draft night's replay the count holds back with the board: a
## prospect whose pick has not been shown yet still counts as left.
func _refresh_pool_info() -> void:
	if not is_instance_valid(_board_info):
		return
	var n := _pool_rows_n + _hidden_in_filter()
	var sort_label := ""
	for sort_entry in _sort_options():
		if str(sort_entry[0]) == _sort:
			sort_label = str(sort_entry[1]).to_lower()
	if _pc:
		_board_info.text = _pc_page_words(n)
		return
	var searching := _search.strip_edges() != ""
	_board_info.visible = _role != "" or searching
	if _role == "" and not searching:
		_board_info.text = sort_label.left(1).to_upper() + sort_label.substr(1)
		return
	_board_info.text = "%d %s%s" % [n, "" if _role == "" else _role + " ", "found" if searching else "left"]


## Prospects picked in the part of the night the board has not replayed yet
## that the pool's filters would show.
func _hidden_in_filter() -> int:
	if _shown_upto < 0:
		return 0
	var hidden := {}
	for i in range(_shown_picks(), _draft.pick_history.size()):
		hidden[str(_draft.pick_history[i].get("player_id", ""))] = true
	if hidden.is_empty():
		return 0
	var n := 0
	for p in _board_rows(false):
		if hidden.has(str(p.get("id", ""))):
			n += 1
	return n


## Rebuilds the pool's rows (keeping rows still there when asked), or says
## nothing matches, with Show more when there are more.
func _refresh_board(reset_scroll := false) -> void:
	if _phase != "board" or not is_instance_valid(_board_box):
		return
	var rows := _board_rows()
	_last_rows = rows
	var shown := mini(_shown, rows.size())
	# After a pick most of the board is the same players as before: their rows
	# stay, with the pick button brought up to date, and only the new ones are
	# built (60 rows rebuilt at every pick froze a phone).
	var keep := {}
	if _keep_rows:
		var wanted := {}
		for i in range(shown):
			wanted["Player_" + str(rows[i]["id"])] = true
		for child in _board_box.get_children():
			if wanted.has(str(child.name)) and not child.is_queued_for_deletion():
				keep[str(child.name)] = child
	_clear_except(_board_box, keep)
	_pool_total.text = "%d available" % (_draft.pool.size() - _draft.picked.size())
	_pool_rows_n = rows.size()
	_refresh_pool_info()
	for i in range(shown):
		var p: Dictionary = rows[i]
		var row: Control = keep.get("Player_" + str(p["id"]))
		if row == null:
			row = _player_row(p)
			_board_box.add_child(row)
		elif row.has_meta("pick"):
			_set_pick_state(row, row.get_meta("pick"), p)
		_board_box.move_child(row, i)
	if rows.is_empty():
		_board_box.add_child(UiKit.lbl("No players match these filters.", UiKit.NAME, UiKit.TEXT, true))
		var hint := UiKit.lbl("Try another position or player name.", UiKit.SECONDARY, UiKit.MUTED)
		hint.set_meta("air", UiKit.Space.TIGHT)
		_board_box.add_child(hint)
		var reset := Parts.key("Clear filters", "ClearFilters")
		reset.set_meta("air", UiKit.GAP)
		reset.pressed.connect(_clear_filters)
		if not _pc:
			# A phone's rows stand with no gap between them.
			var gap := Control.new()
			gap.custom_minimum_size.y = UiKit.Space.PAD
			_board_box.add_child(gap)
		_board_box.add_child(reset)
	elif shown < rows.size() and not _pc:
		var more := Parts.key("Show more: %d of %d" % [shown, rows.size()], "MorePlayers")
		more.pressed.connect(func():
			_shown += PAGE_SIZE
			_refresh_board())
		var seat := CenterContainer.new()
		seat.name = "MoreSeat"
		seat.add_child(more)
		_board_box.add_child(seat)
	if _pc:
		(_pool_panel.find_child("PoolCaptions", true, false) as Control).visible = not rows.is_empty()
		# Pages, not a scroll: a new filter or sort starts at page one.
		if reset_scroll:
			(_board_box as PagedRows).to_start()
		(_board_box as PagedRows).repage()
		_pc_sync_sel()
	elif reset_scroll:
		_board_scroll.set_deferred("scroll_vertical", 0)
	if not _pc:
		_fit_rows.call_deferred()


## UiKit.clear, but the children in `keep` (name -> node) stay where they are.
func _clear_except(box: Node, keep: Dictionary) -> void:
	if keep.is_empty():
		UiKit.clear(box)
		return
	var under: Control = box.get_viewport().gui_get_hovered_control() if box.is_inside_tree() else null
	for child in box.get_children():
		if keep.has(str(child.name)):
			continue
		if under != null and child is CanvasItem and (child == under or child.is_ancestor_of(under)):
			# Hidden after the tap, not during it (UiKit.clear says why).
			child.name = "Leaving_%d" % child.get_instance_id()
			(child as CanvasItem).hide.call_deferred()
			child.queue_free()
			continue
		box.remove_child(child)
		child.queue_free()


## Clears the filters and sort, and rebuilds the board.
func _clear_filters() -> void:
	_role = ""
	_search = ""
	_sort = "overall"
	_shown = PAGE_SIZE
	_show_board()


## A prospect on the board: his name and the two reads lead, then what kind of player he is with
## how tall and how old, then who he plays like, quietest; and the button that picks him, live on
## your turn. Rows stand on the page with a rule between them. On a PC the one-line row.
func _player_row(p: Dictionary) -> Control:
	if _pc:
		return _pc_player_row(p)
	var id := str(p["id"])
	var f := _facts_of(p)
	var row := PanelContainer.new()
	row.name = "Player_" + id
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	var face := UiKit.line_row(false)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		face.set_content_margin(side, 0.0)
	row.add_theme_stylebox_override("panel", face)
	var h := UiKit.hbox(0)
	row.add_child(h)
	# Tapping the player opens his sheet; only the button at the right drafts.
	var inspect := UiParts.RowButton.new()
	inspect.name = "Inspect_" + id
	inspect.focus_mode = Control.FOCUS_NONE
	inspect.dress(Color.TRANSPARENT, Color.TRANSPARENT, UiKit.Space.CLOSE)
	inspect.inset(0, UiKit.GAP, UiKit.Space.CLOSE)
	inspect.least = ROW_LEAST
	inspect.row.add_theme_constant_override("separation", UiKit.GAP)
	inspect.tooltip_text = _row_tip(p, "Inspect %s" % GameDB.player_display_name(p))
	inspect.pressed.connect(_open_player.bind(id))
	h.add_child(inspect)
	var who := UiKit.vbox(0)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# Who he is beside his reads, then a line under both of them: who he plays like, and the club he
	# comes from (at the largest text his sheet has that).
	var all := UiKit.vbox(0)
	all.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	all.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	inspect.row.add_child(all)
	var top := UiKit.hbox(UiKit.Space.SLIM if _star_close(p) else UiKit.GAP)
	all.add_child(top)
	top.add_child(who)
	who.add_child(_board_name(p))
	var kind := _board_kind(p, f)
	who.add_child(kind)
	if _star_low(p) and ScoutingList.has(GameState, id):
		kind.add_child(Parts.Star.new())
	var reads := Parts.Reads.new(str(f["ovr"]), str(f["pot"]), UiKit.SECTION_HEAD, 0, _tight())
	top.add_child(reads)
	row.set_meta("reads", reads)
	var foot := UiKit.hbox(UiKit.GAP)
	all.add_child(foot)
	var like := PlaysLikeLine.fitted(p)
	if like != null:
		like.add_theme_color_override("font_color", UiKit.MUTED)
		like.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		foot.add_child(like)
	if not _draft.intake_mode:
		all.add_child(_row_from(p, f, false))
	elif not _tight() and str(f["where"]) != "":
		foot.add_child(_board_from(str(f["where"])))
	_ignore_mouse(all)
	var b := Parts.key("Pick", "Pick_" + id)
	# A thumb wide and no wider: the row's names need the rest.
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var narrow := b.get_theme_stylebox(state).duplicate() as StyleBox
		narrow.content_margin_left = UiKit.GAP
		narrow.content_margin_right = UiKit.GAP
		b.add_theme_stylebox_override(state, narrow)
	b.custom_minimum_size.x = _pick_w()
	b.pressed.connect(_on_pick.bind(p))
	row.set_meta("pick", b)
	# Its place stays while the others pick, so the reads don't jump sideways at every turn.
	var seat := CenterContainer.new()
	seat.name = "PickSeat"
	seat.custom_minimum_size.x = _pick_w()
	seat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seat.add_child(b)
	h.add_child(seat)
	# Why he can't be ours on our own turn, in its place.
	var no := UiKit.lbl("", UiKit.SECONDARY, UiKit.MUTED)
	no.name = "CantPick"
	no.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	no.custom_minimum_size.x = _pick_w()
	seat.add_child(no)
	_set_pick_state(row, b, p)
	return row


## How wide the button that picks him stands in a phone's row: a thumb, or its word where that is wider.
func _pick_w() -> float:
	return maxf(44.0, ceilf(UiKit.BOLD.get_string_size("Pick", HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(UiKit.BODY)).x) + 2.0 * UiKit.GAP)


## The first line of a prospect's row on the board: his name, his positions when he plays more than
## one, a star when he is on your scouting list, and the guernsey of a club with a tie to him.
func _board_name(p: Dictionary) -> HBoxContainer:
	var id := str(p["id"])
	var h := UiKit.hbox(UiKit.Space.SLIM if _star_close(p) else UiKit.Space.CLOSE)
	var name_l := UiKit.person_line(GameDB.player_display_name(p))
	name_l.name = "PlayerName"
	h.add_child(name_l)
	var tag := Ratings.role_tag(p)
	# His name first: the narrowest phone at the largest text leaves the second position to his page.
	if tag.contains("/") and not _narrow():
		var both := UiKit.line(tag, UiKit.FINE, Parts.role_ink(p), true)
		both.name = "Positions"
		both.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(both)
	if ScoutingList.has(GameState, id) and not _star_low(p):
		h.add_child(Parts.Star.new())
	if not _draft.has(id) and _draft.bid_ties.has(id):
		var tie := UiKit.club_marker(str((_draft.bid_ties[id] as Dictionary)["club"]), 20.0)
		tie.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(tie)
	return h


## Whether his star stands on the second line of his row: beside two positions the largest text and
## the narrowest phone (320 px) have no room for it and his surname.
func _star_low(p: Dictionary) -> bool:
	return Ratings.role_tag(p).contains("/") and (_tight() or _usable_size().x < 350.0)


## Whether his name, two positions and star stand closer on the first line of his row: a small phone
## (360 px), where that leaves room for his initial.
func _star_close(p: Dictionary) -> bool:
	return not _pc and _usable_size().x < 380.0 and not _star_low(p) and Ratings.role_tag(p).contains("/") \
			and ScoutingList.has(GameState, str(p["id"]))


## Where he comes from, at the right of the foot of his row: his junior club, or a club's academy in
## bold. One from overseas has his country too where that leaves half the row.
func _board_from(where: String) -> Label:
	var said := where
	var room := (_usable_size().x - 90.0) * 0.5
	if UiKit.BOLD.get_string_size(where, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(UiKit.SECONDARY)).x > room:
		said = where.get_slice(", ", 0)
	var l := UiKit.line(said, UiKit.SECONDARY, UiKit.TEXT, said.contains("Academy"))
	l.name = "From"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return l


## The second line: what kind of player he is in his position's ink, what stands him apart (the one
## you made, the tie a club has to him, that he suits us), then how tall and how old, as much of it
## as there is room for. In the League draft his age alone: his price has the line under it.
func _board_kind(p: Dictionary, f: Dictionary) -> HBoxContainer:
	var id := str(p["id"])
	var h := UiKit.hbox(UiKit.Space.CLOSE)
	h.add_child(UiKit.line(str(f["type"]), UiKit.SECONDARY, Parts.role_ink(p), true))
	if not _draft.intake_mode:
		var aged := UiKit.fit_line(PackedStringArray([str(f["age"]), ""]), UiKit.SECONDARY, UiKit.TEXT)
		aged.name = "Kind_" + id
		h.add_child(aged)
		return h
	var own := OwnProspect.tag(p)
	if own != "":
		var own_l := UiKit.line(own, UiKit.SECONDARY, UiKit.TEXT, true)
		own_l.name = "Own_" + id
		h.add_child(own_l)
	elif _tie_word(p) != "":
		h.add_child(UiKit.line(_tie_kind(str((_draft.bid_ties[id] as Dictionary)["kind"])), UiKit.SECONDARY, UiKit.TEXT, true))
	else:
		var fit := _fit_label(p)
		if fit != null:
			fit.add_theme_color_override("font_color", Parts.fit_colour(_club, UiKit.BG))
			h.add_child(fit)
	var facts := UiKit.fit_line(PackedStringArray(["%s · %s" % [f["height"], f["age"]], str(f["height"]), str(f["age"]), ""]),
			UiKit.SECONDARY, UiKit.TEXT)
	facts.name = "Kind_" + id
	h.add_child(facts)
	return h


## The face of a prospect's row, over a thin rule: his name, with his
## positions when he plays more than one and a star when he is on your scouting list; what
## kind of player he is and how tall; `third`, the line under them; his OVR and POT,
## a range while your scouts only have a read. All of it is one button that opens
## his sheet, named from `prefix`. `facts`: see _row_kind. Returns [the row, the box a button
## beside it goes in].
func _row_face(p: Dictionary, f: Dictionary, prefix: String, third: Control, facts := PackedStringArray()) -> Array:
	var id := str(p["id"])
	var ink := Parts.role_ink(p)
	var row := PanelContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	var face := UiKit.line_row(false)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		face.set_content_margin(side, 0.0)
	row.add_theme_stylebox_override("panel", face)
	var h := UiKit.hbox(0)
	row.add_child(h)
	# Tapping the player inspects him; only the button at the right drafts.
	var inspect := UiParts.RowButton.new()
	inspect.name = prefix + id
	inspect.focus_mode = Control.FOCUS_NONE
	inspect.dress(Color.TRANSPARENT, Color.TRANSPARENT, UiKit.GAP)
	inspect.inset(0, 0, UiKit.Space.TIGHT)
	inspect.least = ROW_LEAST
	inspect.row.add_theme_constant_override("separation", UiKit.GAP)
	inspect.tooltip_text = _row_tip(p, "Inspect %s" % GameDB.player_display_name(p))
	inspect.pressed.connect(_open_player.bind(id))
	h.add_child(inspect)
	var who := UiKit.vbox(0)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	inspect.row.add_child(who)
	var low := _narrow()
	who.add_child(_row_name(p, not low))
	var kind := _row_kind(p, f, ink, facts)
	who.add_child(kind)
	# The real player he plays like at his best, on every draftee (director 2026-11-12); a row on My list has it as its `third`.
	var like := PlaysLikeLine.fitted(p) if prefix == "Inspect_" else null
	if like != null:
		who.add_child(like)
	who.add_child(third)
	if low and ScoutingList.has(GameState, id):
		kind.add_child(Parts.Star.new())
	# One over the other where the row is narrow: at the largest text, and on My list beside the pool.
	var plates := Parts.plain(Parts.read_plates(str(f["ovr"]), str(f["pot"]), _tight() or (_wide and prefix == "MineInspect_")))
	inspect.row.add_child(plates)
	_ignore_mouse(who)
	_ignore_mouse(plates)
	return [row, h]


## Whether the board's lists have a phone's width at the largest text: on a phone, and beside
## each other on one on its side.
func _tight() -> bool:
	return UiParts.one_column() or (_wide and not _pc and UiKit.text_scale > 1.2)


## Whether the page is the narrowest phone's (360 px) at the largest text, where a row has no room for
## all that it says beside a name.
func _narrow() -> bool:
	return UiParts.one_column() and UiKit.view_width(self) < 380.0


## The least a prospect's row is tall.
const ROW_LEAST := 60.0


## The first line of a prospect's row: his name, his positions when he plays more than one
## ("FWD/RUCK"; the line under it names the one), and a star when he is on your scouting list
## (`starred`: false where the line under it has the star).
func _row_name(p: Dictionary, starred := true) -> HBoxContainer:
	var h := UiKit.hbox(UiKit.Space.CLOSE)
	var name_l := UiKit.person_line(GameDB.player_display_name(p))
	name_l.name = "PlayerName"
	h.add_child(name_l)
	var tag := Ratings.role_tag(p)
	# His name first: the narrowest phone at the largest text leaves the second position to his page.
	if tag.contains("/") and not _narrow():
		var both := UiKit.line(tag, UiKit.FINE, Parts.role_ink(p), true)
		both.name = "Positions"
		both.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(both)
	if starred and ScoutingList.has(GameState, str(p["id"])):
		h.add_child(Parts.Star.new())
	return h


## "Suits us" in your club's colour for a prospect who fits how your coach plays (draft fit,
## row 127), or null. How he does, with your scouts' read, is on his sheet and in his row's tip.
func _fit_label(p: Dictionary) -> Label:
	var fits := _fit_of(p)
	if fits.is_empty():
		return null
	# A PC's row may be the one picked out, on the lightest surface.
	var fit := UiKit.line("Suits us", UiKit.SECONDARY, Parts.fit_colour(_club, UiKit.SURFACE if _pc else UiKit.PANEL_ALT), true)
	fit.name = "Fit_%s_%s" % [str(p["id"]), str(fits[0]["arch"])]
	fit.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return fit


## What the pointer over a prospect's row says: `head`, then in full what the row has room only to
## hint at: the club with a tie to him (its guernsey, on a PC) and how he suits us.
func _row_tip(p: Dictionary, head: String) -> String:
	var said := PackedStringArray([head])
	if not _draft.has(str(p["id"])) and _tie_word(p) != "":
		said.append(_tie_word(p))
	for m in _fit_of(p):
		said.append(str(m["text"]))
	return "\n".join(said)


## The second line of a prospect's row: what kind of player he is in his position's ink,
## and how tall (his age, in the League draft; at the largest text his row has a line of its
## own for those), or the longest of `facts` that fits.
func _row_kind(p: Dictionary, f: Dictionary, ink: Color, facts := PackedStringArray()) -> HBoxContainer:
	var h := UiKit.hbox(UiKit.Space.CLOSE)
	var type_l := UiKit.line(str(f["type"]), UiKit.SECONDARY, ink, true)
	h.add_child(type_l)
	if facts.is_empty():
		var fact := str(f["height"]) if _draft.intake_mode else str(f["age"])
		facts = PackedStringArray(["", ""] if _tight() else [fact, ""])
	var rest := UiKit.fit_line(facts, UiKit.SECONDARY, UiKit.TEXT)
	rest.name = "Kind_" + str(p["id"])
	h.add_child(rest)
	return h


## The third line of a prospect's row: what stands him apart (the club with a tie to him,
## or that he is the one you made, or his price; "Suits us"), then his age (`aged`) and where he is
## from, or at the largest text how tall and how old. For a man already taken, who took him
## and when.
func _row_from(p: Dictionary, f: Dictionary, aged := true) -> HBoxContainer:
	var id := str(p["id"])
	var h := UiKit.hbox(UiKit.Space.CLOSE)
	var bits: PackedStringArray = []
	var led := false
	if _draft.has(id):
		bits = ["Pick %d to %s" % [int(_draft.pick_details(id).get("pick", 0)),
				GameDB.club_short(_draft.drafted_by(id))]]
	else:
		var own := OwnProspect.tag(p)
		if own != "":
			var own_l := UiKit.line(own, UiKit.SECONDARY, UiKit.TEXT, true)
			own_l.name = "Own_" + id
			h.add_child(own_l)
		elif _tie_word(p) != "":
			var tied := str((_draft.bid_ties[id] as Dictionary)["club"])
			h.add_child(UiKit.line(_tie_word(p), UiKit.SECONDARY,
					UiKit.club_name_colour(UiKit.club_ink(tied, UiKit.PANEL_ALT)), true))
		elif str(f["price"]) != "":
			h.add_child(UiKit.line(str(f["price"]), UiKit.SECONDARY, UiKit.TEXT, true))
		var fit := _fit_label(p)
		if fit != null:
			h.add_child(fit)
		led = h.get_child_count() > 0
		if _tight():
			bits = PackedStringArray([f["height"], f["age"]] if _draft.intake_mode else ([f["age"], f["where"]] if aged else [f["where"]]))
		else:
			if not _draft.intake_mode and str(f["word"]) != "":
				bits.append(str(f["word"]))
			if _draft.intake_mode and str(f["age"]) != "":
				bits.append(str(f["age"]))
			bits.append(str(f["where"]))
			if led:
				bits.reverse()        # beside a lead there may be room for one fact: where he is from
	var choices := PackedStringArray()
	for n in range(bits.size(), 0, -1):
		choices.append(" · ".join(bits.slice(0, n)))
	if led:
		choices.append("")    # or for none: his sheet has it
	h.add_child(UiKit.fit_line(choices, UiKit.SECONDARY, UiKit.MUTED))
	return h


## What the board says of him, each fact in words: "age" ("18 yo"), "height" ("178 cm"),
## "type" ("Small defender", as your scouts read him), the read of his OVR and his POT
## ("66-70" while there is only a read, else the figure), "word" for whose read it is
## ("scouted", "projected", "" once it is known), "where" he is from, and his "price" in
## the League draft.
func _facts_of(p: Dictionary) -> Dictionary:
	var out := {"age": "", "height": "", "type": Roles.label(_draft.scouted_copy(p)),
			"ovr": "", "pot": "", "where": "", "price": "", "word": ""}
	if float(p.get("age", 0.0)) > 0.0:
		out["age"] = "%d yo" % int(p["age"])
	if float(p.get("height_cm", 0.0)) > 0.0:
		out["height"] = "%d cm" % int(p["height_cm"])
	var projected := bool(p.get("projected", false))
	if projected:
		out["where"] = str(p.get("draft_team", p["club"]))
		if InternationalProspects.is_international(p):
			out["where"] = "%s, %s" % [out["where"], str(p.get("draft_state", ""))]
		out["word"] = "scouted" if _draft.intake_mode else "projected"
	else:
		out["where"] = GameDB.club_short(str(p["club"]))
		out["price"] = Contracts.money(_draft.price(p))
	var view := DraftScouting.projection(p, _club, _draft.seed, _draft.scouting_mult_for(_club)) \
			if projected and _draft.intake_mode else _draft.user_view(p)
	if (projected and _draft.intake_mode) or bool(view["scouted"]):
		out["ovr"] = DraftScouting.range_text(view["overall"])
		out["pot"] = DraftScouting.range_text(view["potential"])
	else:
		out["ovr"] = "%d" % int(Rating.ovr(p))
		out["pot"] = "%d" % int(p.get("potential", Rating.ovr(p)))
	return out


## The row's pick button and tip as the draft stands: live on your turn, dead while the
## others pick (the board's replay of them too) or with the reason he cannot be yours, gone once he is taken or the draft is
## over. A row kept across a pick (_refresh_board) is brought up to date here; the rest of
## it does not change with a pick.
func _set_pick_state(row: Control, b: Button, p: Dictionary) -> void:
	var taken := _draft.has(str(p["id"]))
	var can_pick := _draft.can_pick_player(p) and not replaying()
	var reason := "Draft %s for %s" % [GameDB.player_display_name(p), Contracts.money(_draft.price(p))]
	if _draft.intake_mode:
		reason = "Select %s in the National Draft" % GameDB.player_display_name(p)
	if taken:
		reason = "Drafted by %s at pick %d" % [GameDB.club_name(_draft.drafted_by(str(p["id"]))),
				int(_draft.pick_details(str(p["id"])).get("pick", 0))]
	elif not _our_go():
		reason = "The draft is complete." if _draft.is_finished() else "Waiting for our next pick."
	elif not can_pick:
		reason = _draft.pick_block_reason(p)
	b.text = "Pick"
	b.disabled = not can_pick
	b.tooltip_text = reason
	b.visible = not taken and not _draft.is_finished()
	var no := row.find_child("CantPick", true, false) as Label
	if no != null:
		# On the board a man has the button only when we can press it.
		var said := "" if not b.visible or can_pick or not _our_go() else _short_reason(reason)
		(b.get_parent() as Control).visible = b.visible
		b.visible = b.visible and can_pick
		no.text = said
		no.visible = said != ""
	if bool(p.get("projected", false)) and _draft.intake_mode:
		var production := PlayerProfile.production(p)
		row.tooltip_text = "%s · %s\n%s\n%s" % [
				GameDB.player_display_name(p), str(p.get("draft_team", p["club"])),
				str(production.get("line", "")), reason]
	else:
		row.tooltip_text = "%s · %s\n%d games · %.1f disposals/game · %d goals\n%s" % [
			GameDB.player_display_name(p), GameDB.club_name(str(p["club"])), int(p["gm"]),
			float(p["di"]) / maxf(1.0, float(p["gm"])), int(p["gl"]), reason]


## Why he can't be ours, in the room his button has ("" where the foot of the page says it for all of
## them). His sheet has the whole of it.
static func _short_reason(reason: String) -> String:
	for one in [["cap", "Over cap"], ["full", "List full"], ["a ruck", "Need a ruck"], ["Youth only", "Too old"]]:
		if reason.contains(one[0]):
			return one[1]
	return ""


## Drafts a player, then the rivals pick.
func _on_pick(player: Dictionary) -> void:
	_finish_night()
	# Made from his sheet over the Combine: the pick lands on the board.
	if is_instance_valid(_combine):
		_combine.close()
	var before := _draft.pick_history.size()
	_last_batch_start = before
	if _held(_draft.pick.bind(player)):
		GameState.mark_dirty()
		_after_mine(_after_my_pick.bind(before))


# ---------------------------------------------------------------------------
# The rival picks after yours, a few a frame (the draft hang, 2026-11-23): up
# to 32 rival picks follow yours at the turn of a League Draft round, and made
# all at once they froze a phone for seconds. The draft makes them a few
# milliseconds at a time (Draft.rivals_step), the same picks in the same order,
# and the board takes each one as it lands. Test and capture runners (a
# scripted main loop) see the end state at once, as before, unless a test turns
# spread_in_runner on.
# ---------------------------------------------------------------------------
## Microseconds of rival picks a frame.
const RIVAL_BUDGET_USEC := 8000
## New board rows built a frame while the rivals pick.
const LANDING_ROWS := 1
static var spread_in_runner := false
## What to run once the rivals have picked.
var _rivals_then := Callable()
## True while rival picks are being made a few a frame.
var _rivals_running := false
## The rival run's stage: picks, rows, buttons or done.
var _rivals_phase := ""
## The pool rows as they stood when the rivals started.
var _landing_rows: Array = []
## How far through those rows the board has topped up.
var _landing_at := 0


## Whether rival picks are spread over frames: in the game, or when a test asks.
func _spread_rivals() -> bool:
	return spread_in_runner or Engine.get_main_loop().get_script() == null


## `call` (a draft call: your pick, pass, Pick for me) with the rival picks
## after it held back for _run_rivals when they are spread over frames.
func _held(call: Callable) -> Variant:
	if not _spread_rivals():
		return call.call()
	Draft.hold_rivals = true
	var out = call.call()
	Draft.hold_rivals = false
	return out


## After your pick, pass or Pick for me: the board as it stands, then the
## rival picks due (a few a frame), then `then`.
func _after_mine(then: Callable) -> void:
	if _spread_rivals() and _draft.rivals_due() and is_instance_valid(_board_box):
		# Only what the pick changed: his row out, every button to Wait. The
		# rest lands as the rivals pick.
		_landing_rows = _last_rows.duplicate()
		_landing_at = _landing_rows.size()
		_land_rivals()
		for c in _board_box.get_children():
			var b: Button = c.get_meta("pick") if c.has_meta("pick") else null
			if b != null:
				b.text = "Pick"
				b.disabled = true
				b.tooltip_text = "Waiting for our next pick."
		if _pc:
			_pc_card_refresh()
		_refresh_tabs()
		_run_rivals(then)
		return
	_refresh_after_pick()
	_run_rivals(then)


## Make the rival picks due now a few a frame, then `then`. At once (and
## `then` straight away) when none are due or they are not spread.
func _run_rivals(then: Callable) -> void:
	if _rivals_running:
		# Still landing the last run (a pick made from a row already up to
		# date): the new run picks up from here.
		_rivals_then = then
		_rivals_phase = "picks"
		_hold_pick_buttons(true)
		return
	if not _spread_rivals() or not _draft.rivals_due():
		then.call()
		_bid_if_due.call_deferred()
		return
	_rivals_then = then
	_rivals_running = true
	_rivals_phase = "picks"
	_landing_rows = _last_rows.duplicate()
	_landing_at = 0
	_hold_pick_buttons(true)
	set_process(true)


## True while rival picks are still being made (or landing) a few a frame.
func rivals_running() -> bool:
	return _rivals_running


## Each frame of a rival run: make picks, top up rows, then update buttons,
## then finish and run what was waiting.
func _process(_delta: float) -> void:
	if not _rivals_running:
		set_process(false)
		return
	match _rivals_phase:
		"picks":
			var made := _draft.pick_history.size()
			if _draft.rivals_step(RIVAL_BUDGET_USEC):
				_rivals_phase = "rows"
			if _draft.pick_history.size() != made:
				_land_rivals(false)   # the new rows come once the picks are made
		"rows":
			# The board topped up to its page, a row a frame.
			if _land_rivals():
				_rivals_phase = "buttons"
				_buttons_at = 0
		"buttons":
			# Each row's button as the draft now stands, a slice a frame.
			var rows: Array = _board_box.get_children().filter(
					func(c): return str(c.name).begins_with("Player_") and not c.is_queued_for_deletion()) \
					if is_instance_valid(_board_box) else []
			var by_id := {}
			for p in _last_rows:
				by_id[str(p["id"])] = p
			var stop := mini(_buttons_at + BUTTONS_A_FRAME, rows.size())
			for i in range(_buttons_at, stop):
				var row: Control = rows[i]
				var id := str(row.name).substr(7)
				var b: Button = row.get_meta("pick") if row.has_meta("pick") else null
				if by_id.has(id) and b != null:
					_set_pick_state(row, b, by_id[id])
			_buttons_at = stop
			if stop >= rows.size():
				_rivals_phase = "done"
		_:
			_rivals_running = false
			set_process(false)
			_land_done()
			_landing_rows = []
			var then := _rivals_then
			_rivals_then = Callable()
			if then.is_valid():
				then.call()
			# A rival's bid on our son stopped the run: its sheet comes up
			# once any show the run started is done.
			_bid_if_due.call_deferred()


## Buttons brought up to date a frame once the rivals have picked.
const BUTTONS_A_FRAME := 12
## How many rows' buttons have been brought up to date.
var _buttons_at := 0


## The rest of the screen once the rivals have picked: the clock, the footer,
## the tabs and the board's counts; the pick log, list and order now if in
## view, else when opened.
func _land_done() -> void:
	_refresh_tabs()
	_refresh_status()
	_refresh_live()
	if is_instance_valid(_board_box):
		_pool_total.text = "%d available" % (_draft.pool.size() - _draft.picked.size())
		var left := 0
		for p in _last_rows:
			if not _draft.has(str(p["id"])):
				left += 1
		_pool_rows_n = left
		_refresh_pool_info()
		var more := _board_box.get_node_or_null("MorePlayers") as Button
		var shown := _board_box.get_children().filter(
				func(c): return str(c.name).begins_with("Player_") and not c.is_queued_for_deletion()).size()
		if more != null:
			if shown >= left:
				more.queue_free()
			else:
				more.text = "Show more  ·  %d of %d" % [shown, left]
		if _pc:
			_pc_card_refresh()
			(_board_box as PagedRows).repage()
	_refresh_side_views()


## The pick log, your list and the order: rebuilt now when in view, else
## marked to catch up when opened.
func _refresh_side_views() -> void:
	if is_instance_valid(_history_view) and not _history_view.is_visible_in_tree():
		_history_stale = true
	else:
		_refresh_history()
	if is_instance_valid(_squad_view) and not _squad_view.is_visible_in_tree():
		_mine_stale = true
	else:
		_refresh_mine()
	if is_instance_valid(_order_view) and not _order_view.is_visible_in_tree():
		_order_stale = true
	else:
		_refresh_order()


## The picks made so far this frame on the board: the clock, the tab's count,
## each taken player's row out, the next players' rows in (LANDING_ROWS a frame).
func _land_rivals(build := true) -> bool:
	_refresh_live()
	if not is_instance_valid(_board_box):
		return true
	var under: Control = get_viewport().gui_get_hovered_control()
	var n := 0
	for c in _board_box.get_children():
		var name_s := str(c.name)
		if not name_s.begins_with("Player_") or c.is_queued_for_deletion():
			continue
		if not _draft.has(name_s.substr(7)):
			n += 1
		elif under != null and (c == under or c.is_ancestor_of(under)):
			# Hidden after the tap, not during it (UiKit.clear says why).
			c.name = "Leaving_%d" % c.get_instance_id()
			(c as CanvasItem).hide.call_deferred()
			c.queue_free()
		else:
			_board_box.remove_child(c)
			c.queue_free()
	var built := 0
	while build and n < _shown and built < LANDING_ROWS and _landing_at < _landing_rows.size():
		var p: Dictionary = _landing_rows[_landing_at]
		_landing_at += 1
		var id := str(p["id"])
		if _draft.has(id) or _board_box.has_node("Player_" + id):
			continue
		var row := _player_row(p)
		_board_box.add_child(row)
		_board_box.move_child(row, n)
		n += 1
		built += 1
	return n >= _shown or _landing_at >= _landing_rows.size()


## _refresh after a pick: the board keeps the rows of the players still on it.
func _refresh_after_pick() -> void:
	_keep_rows = true
	_refresh()
	_keep_rows = false


## Your pick made (entry `at` of the pick history): at the National Draft, his
## name is read on the stage, then the board replays the rival picks that
## followed; elsewhere (and with motion off) it lands as before.
func _after_my_pick(at: int) -> void:
	if not _night_on() or at >= _draft.pick_history.size():
		_land_my_pick()
		return
	if str(_draft.pick_history[at].get("club", "")) != _club:
		_start_replay(at)   # our bid, matched: the pick is his club's
		return
	_shown_upto = at + 1
	_stage_pick = at
	_refresh_shown()
	_refresh_turn()
	_show_beat(_draft.pick_history[at])


# ---------------------------------------------------------------------------
# Draft night (P-15): the stage beat and the board's replay. Presentation only;
# the model has already made every pick. Tests and captures see the end state
# at once unless motion is on (UiKit.motion_on).
# ---------------------------------------------------------------------------
## Seconds the board shows each rival pick (lead, 2026-10-18: 0.3 s; the motion
## critic, same day: 0.45 s, so each name can be read before the next lands).
const REPLAY_STEP := 0.45
## Seconds his name stays on the stage: the walk-on, the turn, arms up.
const BEAT_TIME := 3.2
## Seconds the stage takes to fade back to the board, so the swap does not cut.
const BEAT_FADE := 0.18


## Whether draft night's show plays: the National Draft, with motion allowed.
func _night_on() -> bool:
	return _draft.intake_mode and UiKit.motion_on()


## Replay the picks from history entry `from` on, one at a time.
func _start_replay(from: int) -> void:
	if not _night_on() or from >= _draft.pick_history.size():
		_finish_replay()
		return
	_shown_upto = from
	_refresh_shown()
	_refresh_turn()
	_replay_timer.start(REPLAY_STEP)


## Shows the next rival pick in the replay.
func _replay_step() -> void:
	if _shown_upto < 0:
		return
	_shown_upto += 1
	var ended := _shown_upto >= _draft.pick_history.size()
	if ended:
		_shown_upto = -1
	else:
		_replay_timer.start(REPLAY_STEP)
	_refresh_shown(true)
	if ended:
		_refresh_turn()
		_bid_if_due.call_deferred()   # a bid the replayed picks stopped at


## Whether the board is replaying rival picks.
func replaying() -> bool:
	return _shown_upto >= 0


## Whether the board has us on the clock. The model runs ahead to our turn; while the board
## still shows a rival's pick, nothing can be picked or passed.
func _our_go() -> bool:
	return _draft.is_user_turn() and not replaying()


## Every button that picks or passes, as the board now stands: held as a replay starts, live
## again once it is over.
func _refresh_turn() -> void:
	if not is_instance_valid(_status) or not is_instance_valid(_board_box):
		return
	_refresh_status()
	for row in _board_box.get_children():
		if row.has_meta("pick") and not row.is_queued_for_deletion():
			_set_pick_state(row, row.get_meta("pick"), _player_by_id(str(row.name).trim_prefix("Player_")))
	if _pc:
		_pc_card_refresh()


## How many picks the board and the pick log show: all of them, or during a
## replay the ones it has reached.
func _shown_picks() -> int:
	var all: int = _draft.pick_history.size()
	return all if _shown_upto < 0 else mini(_shown_upto, all)


## The live board, the pick log, the order and the tabs, as far as the replay has reached.
func _refresh_shown(settle := false) -> void:
	_refresh_live(settle)
	if is_instance_valid(_main_tabs):
		_refresh_tabs()
	if is_instance_valid(_history_box) and _history_box.is_visible_in_tree():
		_refresh_history()
	if is_instance_valid(_order_box):
		if _order_box.is_visible_in_tree():
			_refresh_order()
		else:
			_order_stale = true
	_refresh_pool_info()
	_refresh_why()


## Ends the replay and shows every pick.
func _finish_replay() -> void:
	if is_instance_valid(_replay_timer):
		_replay_timer.stop()
	if _shown_upto >= 0:
		_shown_upto = -1
		_refresh_shown()
		_refresh_turn()
		if is_instance_valid(_history_box):
			_refresh_history()
	_bid_if_due.call_deferred()


## Cut straight to the end of the night's show: the stage and the replay.
func _finish_night() -> void:
	if is_instance_valid(_beat_timer):
		_beat_timer.stop()
	var leaving := get_node_or_null("DraftNightStageLeaving")
	if leaving != null:
		leaving.queue_free()
	var had := is_instance_valid(_beat) or leaving != null or _stage_pick >= 0
	if is_instance_valid(_beat):
		_beat.queue_free()
	_beat = null
	_stage_pick = -1
	if _shown_upto < 0 and had:
		_refresh_shown()
	_finish_replay()
	if had:
		_hold_pick_buttons(false)


## The stage beat: the new man on the award stage in your club's guernsey, the pick read out
## in words and the recruiter's one line (_fill_beat). A tap ends it.
func _show_beat(entry: Dictionary) -> void:
	var p := _player_by_id(str(entry.get("player_id", "")))
	if p.is_empty() or not is_instance_valid(_pool_panel):
		_end_beat()
		return
	var stage := Button.new()
	stage.name = "DraftNightStage"
	stage.flat = true
	stage.focus_mode = Control.FOCUS_NONE
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		stage.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	stage.tooltip_text = "Tap to carry on."
	stage.clip_contents = true
	stage.set_meta("announcement", DraftNight.announcement(int(entry["pick"]), _club, p))
	stage.set_meta("recruiter", DraftNight.recruiter_line(p, _club))
	add_child(stage)
	_beat = stage
	_place_beat()
	if not resized.is_connected(_place_beat):
		resized.connect(_place_beat, CONNECT_DEFERRED)
	# While his name is read, Pick for me and Pass wait (disabled look, no tap).
	_hold_pick_buttons(true)
	if is_instance_valid(_recent_box):
		_recent_box.visible = _recent_wanted()
	var name_l := _fill_beat(entry, p)
	stage.pressed.connect(_end_beat)
	# His name lands with weight, as UiKit.land does, on the label's own tween so
	# a tap or Back that frees the stage first leaves nothing waiting on it.
	var tw := name_l.create_tween()
	tw.tween_interval(0.2)
	tw.tween_callback(func() -> void:
		Feel.press("land")
		Feel.moved.append("land")
		name_l.pivot_offset = name_l.size / 2.0
		name_l.scale = Vector2(1.22, 1.22))
	tw.tween_property(name_l, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_beat_timer.start(BEAT_TIME)


## The stage has the whole window: his name is the only thing read while he is on it.
func _place_beat() -> void:
	if is_instance_valid(_beat):
		_beat.position = Vector2.ZERO
		_beat.size = size


## A stage narrower than this has his name under him; a wider one has everything read out at his left.
const BEAT_WIDE := 480.0
## Where he stands: how far across, where his boots are down the window, and how tall he is against
## the window's height (and, on a phone, its width).
const BEAT_SPOT_WIDE := Vector2(0.75, 0.945)
const BEAT_TALL_WIDE := 0.73
const BEAT_SPOT_TALL := Vector2(0.5, 0.645)
const BEAT_TALL_TALL := 0.45
const BEAT_TALL_ACROSS := 0.98


## What stands on the stage, which fills the window: him in our guernsey (the guernsey
## alone where scenes are switched off), and what is read out: "BeatClub", "BeatPick" and "BeatName"
## as large as the window lets them be, "BeatFrom" (where he is from and what he plays) and
## "BeatRecruiter". On a phone the pick stands behind him and his name under his boots; a wide
## window has them all at his left. Returns his name's label.
func _fill_beat(entry: Dictionary, p: Dictionary) -> Label:
	var room := _beat.size
	var wide := room.x >= BEAT_WIDE
	var spot := BEAT_SPOT_WIDE if wide else BEAT_SPOT_TALL
	var tall := room.y * BEAT_TALL_WIDE if wide else minf(room.y * BEAT_TALL_TALL, room.x * BEAT_TALL_ACROSS)
	var back: Control
	if GameState.vignettes_on():
		var act := Parts.Night.new()
		act.name = "DraftNightVignette"
		act.medal = false
		back = act
	else:
		back = Parts.Hung.new(_club)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_beat.add_child(back)
	back.call("stand", spot, tall)
	if back is Parts.Night:
		(back as Parts.Night).setup_winner(_club, 0, str(p.get("id", "")))
	var safe := ScreenLayout.safe_insets()
	var side := roundf(room.x * 0.05) + safe.x if wide else float(UiKit.Space.GUTTER)
	var line_w := room.x * 0.52 - side if wide else room.x - 2.0 * side
	var large := wide and room.y >= 500.0   # read from across the room
	var body := UiKit.HEADING if large else UiKit.BODY
	var club_l: Label
	club_l = _poster_line("BeatClub", GameDB.club_name(_club), line_w, 52 if large else 40)
	# In the club's own colour, as light as it takes to read on the curtain where it falls into the dark.
	var dusk := Parts.Night.cloth_of(GameDB.club_marker_colours(_club)) * 0.3
	dusk.a = 1.0
	club_l.add_theme_color_override("font_color", UiKit.club_name_colour(UiKit.club_ink(_club, dusk)))
	var club_row := UiKit.hbox(UiKit.GAP)
	club_row.name = "BeatClubRow"
	club_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	club_row.add_child(club_l)
	var pick_l := _poster_line("BeatPick", "Pick %d" % int(entry["pick"]), line_w, roundi(room.y * (0.2 if wide else 0.15)))
	var name_l := _beat_name(GameDB.player_display_name(p), line_w, roundi(room.y * (0.16 if wide else 0.095)), wide)
	var from := DraftNight.from_words(p)
	var from_l := UiKit.lbl(((from + ", ") if from != "" else "") + DraftNight.position_words(p), body, UiKit.TEXT, true)
	from_l.name = "BeatFrom"
	if from != "":
		# On two lines they are where he is from and what he plays.
		from_l.resized.connect(func() -> void:
			var said := Parts.halves(from + ",", DraftNight.position_words(p), body, from_l.size.x)
			if from_l.text != said:
				from_l.text = said)
	var note_l := UiKit.lbl("Recruiting note: %s" % DraftNight.recruiter_line(p, _club), UiKit.NAME if large else UiKit.BODY, UiKit.TEXT)
	note_l.name = "BeatRecruiter"
	Parts.hold(note_l, [Parts.tail(note_l.text)])
	var on_l := UiKit.lbl("%s to carry on" % ScreenLayout.tap_word(), UiKit.SECONDARY, UiKit.MUTED)
	on_l.name = "BeatCarryOn"
	var v := UiKit.vbox(UiKit.Space.TIGHT)
	v.name = "BeatWords"
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if wide:
		v.offset_left = side
		v.offset_right = side + line_w - room.x
		v.offset_top = UiKit.Space.PAD
		v.offset_bottom = -UiKit.Space.PAD
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		for l: Control in [club_row, pick_l, name_l, from_l, note_l, on_l]:
			v.add_child(l)
	else:
		v.offset_left = side
		v.offset_right = -side
		v.offset_bottom = -UiKit.Space.LOOSE - safe.w
		v.alignment = BoxContainer.ALIGNMENT_END
		for l: Label in [name_l, from_l, note_l, on_l]:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(l)
		# The club and the pick hang on the curtain, behind him.
		var y := UiKit.Space.GUTTER + safe.y
		club_row.alignment = BoxContainer.ALIGNMENT_CENTER
		pick_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		for l: Control in [club_row, pick_l]:
			l.show_behind_parent = back is Parts.Night
			back.add_child(l)
			l.position = Vector2(side, y)
			l.size = Vector2(line_w, l.get_minimum_size().y)
			y += l.size.y - UiKit.Space.CLOSE
			if back is Parts.Hung:
				back.move_child(l, 0)
	_beat.add_child(v)
	_ignore_mouse(back)
	_ignore_mouse(v)
	return name_l


## A line read out on the stage, painted as large as `room` lets it be on one line and never over
## `most` px.
func _poster_line(node_name: String, words: String, room: float, most: int) -> Label:
	var l := UiKit.line(words, UiKit.HERO)
	l.name = node_name
	l.add_theme_font_override("font", UiKit.DISPLAY)
	_poster_size(l, mini(most, floori(room * 100.0 / _wide_at_100(words))))
	return l


## His name on the stage: on one line in a wide window; on a phone his first name over his surname
## where that makes it larger.
func _beat_name(words: String, room: float, most: int, wide: bool) -> Label:
	var l := UiKit.lbl(words, UiKit.HERO, UiKit.TEXT)
	l.name = "BeatName"
	l.add_theme_font_override("font", UiKit.DISPLAY)
	var fs := mini(most, floori(room * 100.0 / _wide_at_100(words)))
	if not wide:
		var longest := 1.0
		for word in words.split(" ", false):
			longest = maxf(longest, _wide_at_100(word))
		fs = mini(most, floori((room - 4.0) * 100.0 / longest))
	_poster_size(l, fs)
	l.add_theme_constant_override("line_spacing", -roundi(fs * 0.16))
	return l


## Sets a stage label at `fs` px, the same at every text size: it is as large as the window already.
func _poster_size(l: Label, fs: int) -> void:
	UiKit.set_font_size(l, fs, "font_size", true)
	UiKit.shade(l, fs)


## How wide `words` are painted at 100 px.
static func _wide_at_100(words: String) -> float:
	return maxf(1.0, UiKit.DISPLAY.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x)


## Pick for me and Pass held while the stage plays; released to their own
## state (_refresh_status) when it ends.
func _hold_pick_buttons(hold: bool) -> void:
	if hold:
		for b in [_pick_me_btn, _pass_btn]:
			if is_instance_valid(b):
				b.disabled = true
	elif is_instance_valid(_status):
		_refresh_status()


## The beat is over (its time, or a tap): back to the board, which replays
## the rival picks that came after yours.
func _end_beat() -> void:
	if is_instance_valid(_beat_timer):
		_beat_timer.stop()
	var had := is_instance_valid(_beat)
	if had:
		# The stage fades back to the board (BEAT_FADE) rather than cutting; it
		# takes no more taps and is no longer the stage while it goes.
		var leaving := _beat as Button
		leaving.name = "DraftNightStageLeaving"
		leaving.mouse_filter = Control.MOUSE_FILTER_IGNORE
		leaving.disabled = true
		var tw := leaving.create_tween()
		tw.tween_property(leaving, "modulate:a", 0.0, BEAT_FADE).set_ease(Tween.EASE_IN)
		tw.tween_callback(leaving.queue_free)
		tw.tween_callback(_release_stage)
		_beat = null
		return
	_beat = null
	_release_stage()


## The stage has gone: the board moves on from your pick and replays the
## rival picks after it; Pick for me and Pass come back once they are shown.
func _release_stage() -> void:
	var held := _stage_pick >= 0
	_stage_pick = -1
	if _shown_upto >= 0:
		_start_replay(_shown_upto)
	elif held:
		_refresh_shown()
	_hold_pick_buttons(false)


## Your pick lands with weight (director, 2026-10-11): the status line, and
## the pick's row when the picks are in view. Once, then still.
func _land_my_pick() -> void:
	UiKit.land(_status)
	for i in range(_draft.pick_history.size() - 1, _last_batch_start - 1, -1):
		var entry: Dictionary = _draft.pick_history[i]
		if str(entry["club"]) == _club:
			var row := _history_box.get_node_or_null("HistoryPick_%d" % int(entry["pick"])) as Control
			if row != null and row.is_visible_in_tree():
				UiKit.land(row, 0.0, false)
			return


# ---------------------------------------------------------------------------
# Inspecting a player: read-only. Only the Draft / Sign button picks.
# ---------------------------------------------------------------------------
## Android Back and the top-bar back close the player first.
func handle_back() -> bool:
	# Our turn's board ends early on Back, as on any tap.
	var turn := get_node_or_null("OurTurn") as Parts.Turn
	if turn != null:
		turn.end()
		return true
	if FirstVisitIntro.close_open(self):
		return true
	if OffseasonCardSheet.back(self):
		return true
	# The Tasmania sheet closes back to the clubs, as its own Back does.
	var wait_sheet := get_node_or_null("WaitForClub")
	if wait_sheet != null:
		wait_sheet.queue_free()
		return true
	# The bid news closes back to the board, as its own button does.
	if is_instance_valid(_bid_box) and str(_bid_box.name) == "DraftBidNews":
		_bid_box.queue_free()
		_bid_box = null
		return true
	# Back first cuts draft night's show to the end: the stage and the replay.
	if is_instance_valid(_beat) or replaying():
		_finish_night()
		return true
	# The trade sheet closes back to the board, as its own button does.
	if is_instance_valid(_trade_sheet) and not _trade_sheet.is_queued_for_deletion():
		_trade_sheet.queue_free()
		_trade_sheet = null
		return true
	# A sheet over the Combine, the Combine over the meeting: each closes in turn.
	if is_instance_valid(_detail):
		_close_player()
		return true
	if is_instance_valid(_combine) and not _combine.is_queued_for_deletion():
		_combine.close()
		return true
	# The recruiting meeting closes before the draft is left.
	if is_instance_valid(_meeting):
		_meeting.queue_free()
		_meeting = null
		return true
	return false


## Back from the draft: from Choose your club, one step back is the New career
## options it came from; once a club is chosen it is the title, where the draft
## waits to be resumed.
func back_to_menu() -> void:
	_finish_night()
	if _phase == "club":
		GameState.new_career_setup_requested = true
	Router.replace("main")


## A player in the draft by id, picked or in the pool ({} when not found).
func _player_by_id(id: String) -> Dictionary:
	if _draft.picked.has(id):
		return _draft.picked[id]
	for p in _draft.pool:
		if str(p["id"]) == id:
			return p
	return {}


# ---------------------------------------------------------------------------
# Father-son and academy bids (row 214 part C; director, 2026-12-06: "Real
# draft points", "Real 2026 rules"). A rival calls our tied prospect: the
# sheet says the bid, the price and the picks that would pay it, and we match
# or let him go. Facts only: never which is better.
# ---------------------------------------------------------------------------
## The bid sheet while it is open.
var _bid_box: Control = null
## How many of the draft's bids the screen has already said.
var _bids_said := 0


## "Father-son · GEE" for a prospect open to bids, else "".
func _tie_word(p: Dictionary) -> String:
	var t: Dictionary = _draft.bid_ties.get(str(p.get("id", "")), {})
	if t.is_empty():
		return ""
	return "%s · %s" % [_tie_kind(str(t["kind"])), GameDB.club_short(str(t["club"]))]


## "Father-son", "Academy" or "Club" for a tie's kind.
func _tie_kind(kind: String) -> String:
	return {"FS": "Father-son", "NGA": "Academy"}.get(kind, "Club")


## Whether the Combine or a player's sheet is over the board (a bid sheet
## goes over the recruiting panel: it is answered first).
func _overlay_up() -> bool:
	for n in [_combine, _detail]:
		if is_instance_valid(n) and n.is_inside_tree() and not n.is_queued_for_deletion():
			return true
	return false


## When `node` (a panel or sheet over the board) closes, any bid waiting for
## us comes up.
func _bid_after_close(node: Node) -> void:
	node.tree_exited.connect(func() -> void:
		if is_inside_tree() and not is_queued_for_deletion():
			_bid_if_due.call_deferred())


## Puts up what the night owes us about bids once the board is still: the bid that waits for
## our answer, or the news of the ones that touched our club.
func _bid_if_due() -> void:
	if not is_inside_tree() or _draft == null or is_instance_valid(_bid_box):
		return
	if _stage_pick >= 0 or _shown_upto >= 0:
		return   # the show ends first (_finish_replay)
	if _overlay_up():
		return   # the panel or sheet over the board closes first (_bid_after_close)
	if _draft.bid_waiting():
		_show_bid()
		return
	var news := _draft.bids.slice(_bids_said).filter(func(b): return _club in [str(b["club"]), str(b["bidder"])])
	_bids_said = _draft.bids.size()
	if news.is_empty():
		_card_if_due()
		return
	var box := UiKit.modal_box(self, POPUP_W if _wide and news.size() > 1 else 560.0, 0.0, UiKit.PANEL)
	_bid_box = box["overlay"]
	_bid_box.name = "DraftBidNews"
	var v: VBoxContainer = box["body"]
	v.add_child(UiKit.sheet_title("Tonight's bid%s" % ("" if news.size() == 1 else "s")))
	# The one that moved our own pick first, and large; the others as they fell.
	var first: Dictionary = news[0]
	for b in news:
		if _bid_moved_us(b):
			first = b
			break
	var side: BoxContainer = UiKit.hbox(UiKit.Space.GUTTER) if _wide and news.size() > 1 else UiKit.vbox(UiKit.Space.COLUMN)
	v.add_child(side)
	side.add_child(_bid_told(first, true))
	if news.size() > 1:
		var others := UiKit.vbox(UiKit.Space.PAD)
		others.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		others.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		side.add_child(others)
		for b in news:
			if is_same(b, first):
				continue
			if others.get_child_count() > 0:
				others.add_child(UiKit.rule())
			others.add_child(_bid_told(b, false))
	var ok := UiKit.btn("Back to the draft", UiKit.NAME, true)
	ok.name = "BidNewsDone"
	ok.custom_minimum_size.y = 48
	var overlay := _bid_box
	ok.pressed.connect(func():
		overlay.queue_free()
		_bid_box = null
		_card_if_due.call_deferred())
	(box["footer"] as VBoxContainer).add_child(ok)


## The draft's own tip, the first time, then whatever waits for us on the board.
func _intro_then_cards() -> void:
	var tip := FirstVisitIntro.show_if_due(self, _intro_key())
	if tip != null:
		_bid_after_close(tip)
	else:
		_bid_if_due()


## The off-season's cards that are answered here (OffseasonCards), once the board is still and
## nothing stands over it: the player we tried to trade first, then our staff over our first pick,
## when it comes.
func _card_if_due() -> void:
	if not is_inside_tree() or _draft == null or not _draft.intake_mode or _phase != "board" \
			or _stage_pick >= 0 or _shown_upto >= 0 or _rivals_running or OffseasonCardSheet.is_open(self) \
			or is_instance_valid(_bid_box) or _overlay_up() or FirstVisitIntro.is_open(self):
		return
	for n in [_meeting, _trade_sheet]:
		if is_instance_valid(n) and not n.is_queued_for_deletion():
			return
	if GameState.event_sheets and not OffseasonCards.waiting(GameState, "shopped").is_empty():
		OffseasonCardSheet.open(self, "shopped", not _wide, func(_key: String) -> void: _card_if_due.call_deferred())
		return
	OffseasonCards.first_pick_due(GameState)
	_staff_row_state()
	var card := OffseasonCards.waiting(GameState, "first_pick")
	if card.is_empty() or not GameState.event_sheets or not _draft.is_user_turn() or bool(card.get("seen", false)):
		return
	card["seen"] = true
	_ask_staff()


## Our staff's argument over our first pick. Backing one of them drafts his player; picking our
## own goes back to the board.
func _ask_staff() -> void:
	OffseasonCardSheet.open(self, "first_pick", not _wide, func(key: String) -> void:
		var kid := _player_by_id(OffseasonCards.first_pick_kid(GameState, key))
		if not kid.is_empty() and not _draft.picked.has(str(kid["id"])) and _draft.is_user_turn():
			_on_pick(kid)
		else:
			_staff_row_state(), "Look at the players first")


## The button that opens that argument again, while it waits for our pick.
func _staff_row_state() -> void:
	if is_instance_valid(_staff_btn):
		var card := OffseasonCards.waiting(GameState, "first_pick")
		_staff_btn.visible = _draft.is_user_turn() and not card.is_empty() and str(card.get("said", "")) == ""


## Whether a bid of ours was matched, which moves our own pick back one.
func _bid_moved_us(b: Dictionary) -> bool:
	return bool(b.get("matched", false)) and str(b["bidder"]) == _club


## How a bid ended: the guernsey of the club that has him now, that club and the player, how it
## went, and where it leaves our own pick. The one that matters most to us (`lead`) is larger,
## what it did to our pick in the heading cut over it.
func _bid_told(b: Dictionary, lead: bool) -> PanelContainer:
	var kept := bool(b.get("matched", false))
	var has := str(b["club"] if kept else b["bidder"])
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var h := UiKit.hbox(UiKit.Space.PAD)
	card.add_child(h)
	var crest := UiKit.club_marker(has, 72.0 if lead else 36.0)
	crest.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(crest)
	var v := UiKit.vbox(UiKit.Space.TIGHT)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	if lead and _bid_moved_us(b):
		var ours := UiKit.heading("Our pick moves to %d" % (int(b["pick"]) + 1), UiKit.NUMBER)
		ours.name = "BidOurPick"
		v.add_child(ours)
	var who := GameDB.player_display_name(_player_by_id(str(b["id"])))
	var how := UiKit.lbl("%s %s %s" % [GameDB.club_name(has), "keep" if kept else "take", who], UiKit.NAME, UiKit.TEXT, true)
	Parts.hold(how, [GameDB.club_name(has), who])
	v.add_child(how)
	var told := _draft.bid_line(b, GameDB.player_display_name)
	var told_l := UiKit.lbl(told, UiKit.BODY, UiKit.TEXT if lead else UiKit.MUTED)
	Parts.hold(told_l, [who, told.substr(told.rfind("(")) if told.contains("(") else "", Parts.tail(told)])
	v.add_child(told_l)
	if _bid_moved_us(b) and not lead:
		v.add_child(UiKit.lbl("Our pick moves to %d." % (int(b["pick"]) + 1), UiKit.BODY, UiKit.TEXT, true))
	return card


## The bid on our prospect, laid out as the decision it is: who he is (his row opens his
## sheet), what he costs us in points and which picks would pay it, then each answer over what
## it gains and what it costs. Neither is the primary button: the choice is ours.
func _show_bid() -> void:
	var b: Dictionary = _draft.pending_bid
	var p := _player_by_id(str(b["id"]))
	var pick := int(b["pick"])
	var plan := _draft.match_plan(_club, p, pick - 1)
	var bidder := GameDB.club_name(str(b["bidder"]))
	var box := UiKit.modal_box(self, POPUP_W if _wide else 560.0, 0.0, UiKit.PANEL)
	_bid_box = box["overlay"]
	_bid_box.name = "DraftBid"
	(box["footer"] as Control).hide()   # its answers are the buttons
	var across: BoxContainer = UiKit.hbox(UiKit.Space.GUTTER) if _wide else UiKit.vbox(UiKit.Space.PAD)
	(box["body"] as Control).add_child(across)
	var asked := UiKit.vbox(UiKit.Space.PAD)
	var answers := UiKit.vbox(UiKit.Space.WIDE)
	for col in [asked, answers]:
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.custom_minimum_size.x = 1.0
		across.add_child(col)
	var head := UiKit.hbox(UiKit.Space.ROOM)
	asked.add_child(head)
	head.add_child(UiKit.club_marker(str(b["bidder"]), 40.0))
	var words := UiKit.vbox(UiKit.Space.SLIM)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(words)
	var title := UiKit.sheet_title("%s bid on %s" % [bidder, GameDB.player_display_name(p)])
	Parts.hold(title, [bidder, GameDB.player_display_name(p)])
	words.add_child(title)
	var tie := UiKit.lbl(_bid_tie(b, p), UiKit.BODY, UiKit.TEXT)
	Parts.hold(tie, [tie.text.get_slice("son of ", 1), "Next Generation Academy."])
	words.add_child(tie)
	var f := _facts_of(p)
	var row: Control = _row_face(p, f, "Bid_", _row_from(p, f))[0]
	var sheet := row.find_child("Bid_" + str(p["id"]), true, false) as UiParts.RowButton
	sheet.name = "BidSheet"
	sheet.row.add_child(UiKit.chevron())
	asked.add_child(row)
	asked.add_child(_bid_price(b, plan))
	var pays: Array = plan["pays"]
	var picks := _picks_said(pays)
	var lost := []
	if not pays.is_empty():
		lost.append(["pick", "Our %s" % picks, "Pick %d comes back as %s" % [int(pays[-1]),
				Parts.bind("pick %d" % _draft.change_pick_spot(plan, pick - 1))] if int(plan["change"]) > 0 else ""])
	if int(plan["short"]) > 0:
		lost.append(["pick", "%s points off our first pick next year" % Draft._thousands(int(plan["short"])), ""])
	var at := Parts.bind("at pick %d" % pick)
	for one in [["BidMatch", "Match", true, [["contract", "He is ours, %s" % at, ""]], lost],
			["BidLetGo", "Let him go", false, [["pick", "We keep our %s" % picks if not pays.is_empty() else "Our picks stay as they are", ""]],
				[["leaves", "%s take him %s" % [bidder, at], ""]]]]:
		var answer := UiKit.btn(str(one[1]), UiKit.NAME)
		answer.name = str(one[0])
		answer.custom_minimum_size = Vector2(0, 48)
		answer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		answer.pressed.connect(_answer_bid.bind(bool(one[2])))
		# What it gains and what it costs right under it, further from the next answer.
		var said := UiKit.vbox(UiKit.GAP)
		said.add_child(answer)
		said.add_child(UiParts.stakes(one[3], one[4], not _tight()))
		for icon in said.find_children("Icon", "TextureRect", true, false):
			(icon as Control).hide()
		answers.add_child(said)


## Why a bid on him is ours to answer: "Our father-son: son of X.".
func _bid_tie(b: Dictionary, p: Dictionary) -> String:
	if str(b["kind"]) != "FS":
		return "From our Next Generation Academy."
	for f in p.get("family", []):
		if str(f.get("relation", "")) == "son of":
			var father := GameDB.player_display_name_by_id(str(f.get("id", "")), "")
			if father != "":
				return "Our father-son: son of %s." % father
	return "Our father-son."


## Picks in words, "picks 18 and 39": the last two stay together, so that no line starts with a
## number on its own.
func _picks_said(pays: Array) -> String:
	return "%s %s" % ["pick" if pays.size() == 1 else "picks", Draft.picks_words(pays).replace(" and ", Parts.bind(" and "))]


## What a bid costs us, added up as on a receipt: what their pick is worth, what we pay for
## where we finished, what the picks that would pay it are worth, those drawn against the
## price, and what is left over or owed.
func _bid_price(b: Dictionary, plan: Dictionary) -> VBoxContainer:
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.name = "BidPrice"
	var pick := int(b["pick"])
	var pts := DraftPoints.points(pick)
	var price := int(plan["price"])
	var finish := GameState.ordinal(int(_draft.ladder_pos.get(_club, 0)))
	var pays: Array = plan["pays"]
	var worth := pays.map(func(n): return DraftPoints.points(int(n)))
	var got := int(worth.reduce(func(sum, n): return sum + n, 0))
	var rows := [["Their bid: pick %d" % pick, pts]]
	if price > pts:
		rows.append(["We finished %s: we pay %d%% more" % [finish, roundi(100.0 * (price - pts) / pts)], price])
	elif price < pts:
		rows.append(["We finished %s: we pay 10%% less" % finish, price])
	if not pays.is_empty():
		rows.append(["Matching uses %s" % _picks_said(pays), got])
	var head := UiKit.section_row("The price", "in draft points")
	# They name the column of figures under them.
	(head.find_child("Side", true, false) as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(head)
	for i in rows.size():
		if i > 0:
			v.add_child(UiKit.rule())
		var h := UiKit.hbox(UiKit.GAP)
		v.add_child(h)
		var what := Parts.sentence(str(rows[i][0]), UiKit.BODY)
		what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(what)
		var figure := UiKit.figure(Draft._thousands(int(rows[i][1])), UiKit.HEADING)
		figure.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(figure)
	var left := "We hold no later pick to pay with." if pays.is_empty() else ""
	var whole := []   # what of it stays on one line
	if int(plan["short"]) > 0:
		whole = ["%s points short:" % Draft._thousands(int(plan["short"])), "next year."]
		left += "%s%s off our first pick %s" % [" " if left != "" else "", whole[0], whole[1]]
	elif int(plan["change"]) > 0:
		whole = ["Pick %d" % int(pays[-1]), "%s points:" % Draft._thousands(int(plan["change"])),
				"now pick %d." % _draft.change_pick_spot(plan, pick - 1)]
		left = "%s keeps %s %s" % whole
	if left != "":
		var left_l := UiKit.lbl(left, UiKit.BODY, UiKit.TEXT, true)
		Parts.hold(left_l, whole)
		v.add_child(left_l)
	return v


## Our answer to the bid: he is ours at the bid's pick, or the bidder's. The
## night goes on as after any pick of ours.
func _answer_bid(do_match: bool) -> void:
	if is_instance_valid(_bid_box):
		_bid_box.queue_free()
	_bid_box = null
	_close_player()
	var before := _draft.pick_history.size()
	var said := _draft.bids.size()
	if _held(_draft.answer_bid.bind(do_match)):
		_bids_said = mini(_draft.bids.size(), said + 1)   # ours; any after it is news
		GameState.mark_dirty()
		_last_batch_start = before
		_after_mine(_after_my_pick.bind(before) if do_match else _start_replay.bind(before))


## How wide a pop-up over the board is on a wide screen, and the meeting, whose rows are a name and
## his reads: no wider than keeps the two together.
const POPUP_W := 760.0
const MEETING_W := 620.0


## Before the National Draft: what the list does well, where it is short, and a few prospects
## recruiting liked, each as his row on the board with why under it (side by side on a PC) - a
## starting point, not an answer.
func _show_meeting() -> void:
	var notes := RecruitMeeting.notes(_draft, GameState.my_list, GameState.list_profile(), GameState.club_plan)
	var box := UiKit.modal_box(self, MEETING_W if _pc else 560.0, 0.0, UiKit.PANEL)
	var overlay: Control = box["overlay"]
	overlay.name = "DraftMeeting"
	_meeting = overlay
	var v: VBoxContainer = box["body"]
	v.add_child(UiKit.sheet_title("Before the draft"))
	var parts := UiKit.vbox(UiKit.SECTION)
	v.add_child(parts)
	if not (notes["list"] as Array).is_empty():
		var list := UiKit.vbox(UiKit.Space.CLOSE)
		list.add_child(UiKit.section("Our list"))
		for line in notes["list"]:
			list.add_child(Parts.sentence(str(line), UiKit.BODY))
		parts.add_child(list)
	if not (notes["names"] as Array).is_empty():
		var liked := UiKit.vbox(0)
		liked.add_child(UiKit.section("Recruiting liked"))
		var men := UiKit.vbox(0)
		for row in notes["names"]:
			men.add_child(_liked_row(str(row["id"]), str(row["line"])))
		liked.add_child(men)
		parts.add_child(liked)
	var day := Parts.go("See the Combine", "MeetingCombine", UiKit.BODY, HORIZONTAL_ALIGNMENT_CENTER)
	day.pressed.connect(_open_combine)
	var go := UiKit.btn("To the draft", UiKit.NAME, true)
	go.name = "MeetingDone"
	# The panel meets first; the draft's own tip follows it, once.
	go.pressed.connect(func():
		overlay.queue_free()
		_meeting = null
		_refresh_live()
		_intro_then_cards.call_deferred())
	_bid_after_close(overlay)
	UiParts.foot(box["footer"], null, [day, go], _pc)


## A prospect recruiting liked: his row as the board has it over why they did (`line`, whose
## own opening with his name his row already says). A tap leaves the meeting for his sheet.
func _liked_row(id: String, line: String) -> UiParts.RowButton:
	var p := _player_by_id(id)
	var f := _facts_of(p)
	var who := GameDB.player_display_name(p)
	var b := UiParts.RowButton.new()
	b.name = "MeetingName_" + id
	b.dress(Color.TRANSPARENT, Color.TRANSPARENT, UiKit.GAP)
	b.inset(0, 0, UiKit.GAP)
	b.add_theme_stylebox_override("normal", UiKit.line_row(false))
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = "Inspect %s" % who
	var words := UiKit.vbox(0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_child(_row_name(p))
	words.add_child(_row_kind(p, f, Parts.role_ink(p)))
	b.row.add_child(words)
	b.row.add_child(Parts.plain(Parts.read_plates(str(f["ovr"]), str(f["pot"]), UiParts.one_column())))
	b.row.add_child(UiKit.chevron())
	var reason := line.trim_prefix(who + ": ")
	var why := Parts.sentence(reason.left(1).to_upper() + reason.substr(1), UiKit.BODY)
	b.under(why)
	_ignore_mouse(b.row)
	_ignore_mouse(why)
	var overlay := _meeting
	b.pressed.connect(func():
		overlay.queue_free()
		_open_player(id))
	return b


## Closes the player sheet.
func _close_player() -> void:
	if is_instance_valid(_detail):
		_detail.queue_free()
	_detail = null
	_detail_id = ""
	_detail_all = false


## Opens a prospect's sheet: who he is and your read of him, his best attributes, how he fits
## our list, what the scouts saw, the Combine and his season, and the button that drafts him,
## pinned under them. One column on a phone, two on one on its side; on a PC two or three, so
## it never scrolls.
func _open_player(id: String) -> void:
	var p := _player_by_id(id)
	if p.is_empty():
		return
	var keep_all := _detail_all and id == _detail_id
	_finish_night()   # his sheet can pick him: the board is up to date under it
	_close_player()
	_detail_id = id
	if not _draft.has(id):
		_draft.wanted()[id] = true  # he's on your mind: a rival passing on him says why
	_detail_all = keep_all
	var cols := (2 if _wide else 1) if not _pc else (3 if _pc_small or UiKit.text_scale > 1.0 else 2)
	var known := not (bool(p.get("projected", false)) and _draft.intake_mode)
	var wide: float = [560.0, PC_SHEET_W, PC_SHEET_BIG_W][cols - 1]
	if _pc_small:
		wide = PC_SHEET_SMALL_W
	elif _pc and known:
		wide = PC_SHEET_KNOWN_W
	# A small PC's sheet that turns in pages is one height, whichever page is up.
	var turned := _pc_small and (known or _low_page())
	var box := UiKit.modal_box(self, wide, 0.0, UiKit.PANEL, false, turned)
	_detail = box["overlay"]
	_detail.name = "PlayerDetail"
	_bid_after_close(_detail)
	if _pc and known:
		_known_sheet(box["body"], p)
	else:
		var head := _who_head(p, "Detail", false)
		var ratings := _ratings_block(p) if known else null
		var best := _best_block(p, true)
		var need := _need_block(p, true)
		var scouts := _scouts_block(p, true)
		var tests := _tests_block(p)
		var season := _season_block(p)
		var dna := _dna_lines(p)
		if _low_page():
			_paged_sheet(box["body"], [head], [["read", "Strengths", [[best], [scouts]]], ["tests", "Combine and season", [[tests], [season]]],
					["list", "Our list" if dna == null else "Our list and DNA", [[need], [dna]]]])
		else:
			var plan: Array = [[[head, best, need, scouts, tests, season, dna, ratings]],
					[[head, best, need], [scouts, tests, season, dna, ratings]],
					[[head, best], [need, season, dna], [scouts, tests]]][cols - 1]
			# Of three, the last holds the names, the bars and the words of both reads of him.
			_sheet_columns(box["body"], plan, [1.0, 1.0] if cols < 3 else [1.0, 0.86, 1.14])
			if cols == 2 and ratings != null:
				# Every rating, once open, stands under both columns, as wide as they are.
				for part in ratings.get_children().slice(1):
					part.reparent(box["body"], false)

	# The decision. Before the opening National Draft (its off-season still open) nobody can
	# be picked yet: the button is greyed and the line says why (director, 2026-11-25, bug
	# bash batch F).
	var before_draft := GameState.first_offseason == 1
	var can := _draft.can_pick_player(p) and not before_draft
	var said: Label = null
	# A taken player's status already says where he went.
	if not can and not _draft.has(id):
		var why := "The National Draft hasn't started. The trade period and free agency are still open." \
				if before_draft else _draft.pick_block_reason(p)
		said = Parts.sentence(why if why != "" else "He cannot be picked right now.", UiKit.SECONDARY,
				UiKit.BAD if before_draft or _draft.is_user_turn() else UiKit.TEXT)
		said.name = "DetailBlocked"
	var close := Parts.key("Close", "DetailClose")
	close.pressed.connect(_close_player)
	var buttons: Array = [close]
	if not _draft.has(id):
		var act := UiKit.btn(_pick_words(p, 180.0 if not _pc else 240.0), UiKit.BODY, true)
		act.name = "DetailDraft"
		act.clip_text = true
		act.disabled = not can
		act.pressed.connect(func():
			var target := _player_by_id(id)
			_close_player()
			_on_pick(target))
		buttons.append(act)
	UiParts.foot(box["footer"], said, buttons, _pc)


# ---------------------------------------------------------------------------
# What there is to say of a prospect, in blocks: his sheet has them all, the PC's page
# beside the table as many as it holds. `sheet` heads a block as a section of the sheet;
# without it, as a small heading in the page's column. Everything below the read (his type,
# his strengths, his traits, the full ratings) is as your scouts see him (row T1.R26 L1,
# director 2026-11-10).
# ---------------------------------------------------------------------------
## A block with its heading.
func _block(title: String, sheet: bool, node_name := "") -> VBoxContainer:
	# Where a row's bar stands under its words, more air keeps it theirs.
	var v := UiKit.vbox(UiKit.GAP if _grades_under() else UiKit.Space.TIGHT)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var head: Label = UiKit.section(title) if sheet else UiKit.subhead(title)
	if node_name != "":
		head.name = node_name
	v.add_child(head)
	return v


## Who he is: his name painted, what kind of player he is in his position's ink, who he plays
## like, his positions, age and height, where he is from and where he ranks in the class; the
## read of him, large (`beside`, on the PC's page: under his name); a club's
## tie to him and how he suits your coach's game. The parts are named from `prefix`: "DetailName",
## "DetailType", "DetailStatus", "DetailPlaysLike", "DetailFit_" and the game he suits; "CardName",
## "CardFit_" and the rest on the PC's page.
func _who_head(p: Dictionary, prefix: String, beside: bool) -> Control:
	var id := str(p["id"])
	var f := _facts_of(p)
	var fs := UiKit.SECONDARY if beside else UiKit.BODY
	var v := UiKit.vbox(UiKit.GAP)
	v.name = prefix + "Head"
	var who := UiKit.vbox(UiKit.Space.HAIR)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(who)
	var name_l := UiKit.person_title(GameDB.player_display_name(p))
	name_l.name = prefix + "Name"
	UiKit.set_font_size(name_l, UiKit.H1)
	if beside:
		# The largest of the kit's sizes that has him on one line of the page.
		var long := UiKit.DISPLAY.get_string_size(name_l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x / 100.0
		for size_px in [UiKit.RATING, UiKit.H1, UiKit.NUMBER]:
			UiKit.set_font_size(name_l, size_px, "font_size", true)
			if long * size_px <= _pc_side.custom_minimum_size.x - UiKit.Space.TIGHT:
				break
	name_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Parts.hold(name_l, [])   # a double surname stays whole
	who.add_child(name_l)
	var type_l := UiKit.lbl(str(f["type"]), UiKit.NAME, Parts.role_ink(p), true)
	type_l.name = prefix + "Type"
	who.add_child(type_l)
	var rest := who
	var plates := _big_reads(p, prefix) if beside else _read_plates(p, prefix, UiKit.RATING)
	if beside:
		who.add_child(plates)
		rest = UiKit.vbox(UiKit.Space.HAIR)
		v.add_child(rest)
	var status := _draft_status(p)
	var where := [str(status[0]).get_slice(", ", 1)]   # his club, or the pick he was: on one line
	if beside and _draft.has(id):
		var gone := UiKit.lbl(str(status[0]), UiKit.BODY, status[1], true)
		gone.name = prefix + "Status"
		Parts.hold(gone, where)
		rest.add_child(gone)
	var like := PlaysLikeLine.make(p, UiKit.BODY)
	if like != null:
		like.name = prefix + "PlaysLike"
		like.add_theme_font_override("font", UiKit.BOLD)
		Parts.hold(like, [PlaysLike.name_of(p)])
		rest.add_child(like)
	# What he is says his position; two of them are said here.
	var bits := PackedStringArray([Ratings.role_tag(p)] if Ratings.role_tag(p).contains("/") else [])
	for fact in ["age", "height", "price"]:
		if str(f[fact]) != "":
			bits.append(str(f[fact]))
	var facts := Parts.facts(bits, fs)
	facts.name = prefix + "Facts"
	rest.add_child(facts)
	_background(rest, p, prefix, fs)
	if not beside:
		var nums := UiKit.hbox(UiKit.Space.PAD)
		v.add_child(nums)
		nums.add_child(plates)
		var says := UiKit.vbox(UiKit.Space.HAIR)
		says.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		says.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		nums.add_child(says)
		var st := UiKit.lbl(str(status[0]), UiKit.BODY, UiKit.TEXT if status[1] == UiKit.MUTED else status[1], true)
		st.name = prefix + "Status"
		Parts.hold(st, where)
		says.add_child(st)
		says.add_child(_whose_read(p))
		if _grades_under():
			says.reparent(v, false)      # no room for a word beside the plates at the largest text
	elif not _pc_small:
		rest.add_child(_whose_read(p))   # his full sheet has it where the page is short
	var tie := _tie_row(p, prefix)
	if tie != null:
		v.add_child(tie)
	# Draft fit (row 127): how he suits your coach's game, in your club's colour: it is about
	# your club.
	var fits := _fit_of(p)
	if not fits.is_empty():
		var suits := UiKit.vbox(UiKit.Space.SLIM)
		v.add_child(suits)
		for m in fits:
			var fl := UiKit.lbl(str(m["text"]), fs, Parts.fit_colour(_club), true)
			Parts.hold(fl, [Parts.tail(fl.text)])   # his figure keeps its word
			fl.name = "%sFit_%s" % [prefix, str(m["arch"])]
			suits.add_child(fl)
	return v


## Where he comes from, a line each: his club and state, where he ranks in the class with a
## relative in the game right after it, an international's note ("DetailInternational"), a note
## of his own ("DetailNote"), and that he is the one you made.
func _background(into: VBoxContainer, p: Dictionary, prefix: String, fs: int) -> void:
	var from: PackedStringArray = []
	var rank := ""
	for bit in PlayerProfile.pedigree(p).split(" · ", false):
		if bit.begins_with("Ranked #"):
			rank = bit.replace("#%d" % int(p["draft_rank"]), GameState.ordinal(int(p["draft_rank"])))   # "Ranked 25th"
		elif not bit.ends_with(" cm"):
			from.append(str(MidseasonDraft.STATE_WORDS.get(bit, bit)).trim_prefix("the "))   # "VICM": Vic Metro
	if not bool(p.get("projected", false)):
		from.append(GameDB.club_name(str(p["club"])))
	if _low_page() and prefix == "Card":
		# His strengths take the room of these two there; his full sheet has them.
		from.clear()
		rank = ""
	if not from.is_empty():
		var from_l := Parts.facts(from, fs)
		from_l.name = prefix + "From"
		into.add_child(from_l)
	if rank != "":
		var rank_l := UiKit.lbl(rank, fs, UiKit.TEXT)
		rank_l.name = prefix + "Rank"
		into.add_child(rank_l)
	var family := FamilyLine.make(p, self) if prefix == "Detail" else null
	if family != null:
		into.add_child(family)
	# What he makes of you for how you treated his dad, and whether he nominated his dad's club.
	var son := Sons.line(GameState, p) if prefix == "Detail" else ""
	if son != "":
		var son_l := Parts.sentence(son, UiKit.SECONDARY, UiKit.TEXT)
		son_l.name = "DetailSon"
		into.add_child(son_l)
	var own := OwnProspect.tag(p)
	if own != "":
		var own_l := UiKit.lbl(own, fs, UiKit.TEXT, true)
		own_l.name = "Own_" + str(p["id"])
		into.add_child(own_l)
	for note in [[InternationalProspects.note(p), "International"],
			[str(p.get("note", "")) if bool(p.get("projected", false)) else "", "Note"]]:
		if str(note[0]) != "" and prefix == "Detail":
			var nl := Parts.sentence(str(note[0]), UiKit.SECONDARY, UiKit.MUTED)
			nl.name = prefix + str(note[1])
			into.add_child(nl)


## His OVR and his POT: a range while your scouts only have a read, exact once
## he is yours. Each one's column ("DetailOVR", "DetailPOT") holds the figure, then its caption.
func _read_plates(p: Dictionary, prefix: String, fs: int) -> HBoxContainer:
	var f := _facts_of(p)
	var h := UiKit.hbox(UiKit.Space.COLUMN)
	h.name = "Plates"
	var projected := bool(p.get("projected", false)) and prefix == "Detail"
	for one in [["ovr", "Projected OVR" if projected else "OVR", "OVR"], ["pot", "POT", "POT"]]:
		var read := str(f[one[0]])
		var plate := UiKit.plate(read, str(one[1]), UiKit.lit_rating(float(read.split("-")[0])), fs)
		plate.get_child(0).name = prefix + str(one[2])
		plate.custom_minimum_size.x = 0
		h.add_child(Parts.plain(plate))
		for l: Label in plate.find_children("*", "Label", true, false):
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return h


## His OVR and his POT on the PC's page, the largest thing on it, each with its word beside it.
func _big_reads(p: Dictionary, prefix: String) -> HBoxContainer:
	var f := _facts_of(p)
	var h := UiKit.hbox(UiKit.Space.PAD)
	h.name = "Plates"
	for word in ["OVR", "POT"]:
		var one := UiKit.hbox(UiKit.Space.TIGHT)
		one.name = prefix + word
		var fig := UiKit.figure(str(f[word.to_lower()]), UiKit.RATING)
		one.add_child(fig)
		var cap := UiKit.line(word, UiKit.FINE, UiKit.MUTED)
		cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		one.add_child(cap)
		h.add_child(one)
	return h


## Whose figures they are: your scouts' estimate, or how a man you know is developing.
func _whose_read(p: Dictionary) -> Label:
	var read := bool(_draft.user_view(p)["scouted"]) or (bool(p.get("projected", false)) and _draft.intake_mode
			and not _draft.has(str(p["id"])))
	return UiKit.lbl("Scouting estimate" if read else GameState.development_state(p), UiKit.SECONDARY,
			UiKit.MUTED if read else UiKit.TEXT)


## A club's tie to him, its guernsey before the words (null without one). Open to bids: the
## rule in a line (Bible rule 34).
func _tie_row(p: Dictionary, prefix: String) -> Control:
	if not bool(p.get("projected", false)):
		return null
	var bid_tie: Dictionary = _draft.bid_ties.get(str(p["id"]), {})
	var code := str(bid_tie.get("club", p.get("tied_club", "")))
	if code == "":
		return null
	var club := GameDB.club_name(code)
	var words := "%s tie to %s" % [_tie_kind(str(p.get("tied_type", ""))), club]
	if not bid_tie.is_empty():
		words = "%s tie to %s. Any club may bid; %s may match." % [_tie_kind(str(bid_tie["kind"])), club, club]
	var h := UiKit.hbox(UiKit.GAP)
	var crest := UiKit.club_marker(code, 34.0)
	crest.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(crest)
	var l := Parts.sentence(words)
	l.name = prefix + "Tie"
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(l)
	return h


## The words for a man's best attributes against the league's at his position
## (PlayerProfile.grade), the lowest first. That scale has no word for one below Good; the
## game's own ladder of these grades has: "Fair" (Coaches.GRADES).
const ATTRIBUTE_WORDS := ["Fair", "Good", "Strong", "Elite"]
## The scouts' words for what they saw (DraftScouting).
const SCOUT_WORDS := ["Below average", "Developing", "Solid", "Above average", "Strong", "Standout"]
## Where a Combine result stands in the class (Combine.standing).
const STANDING_WORDS := ["Bottom quarter", "Below the middle", "Above the middle", "Top quarter", "Top ten",
		"Best in the class"]


## His best three attributes: a grade in words while your scouts only have a read of him, the
## rating once it is known; then what he needs to work on. Beside the table on a PC (not
## `sheet`) every one of them has a single line, so the three fit a low window.
func _best_block(p: Dictionary, sheet: bool) -> VBoxContainer:
	var seen := _draft.scouted_copy(p)
	var hidden := bool(p.get("projected", false)) and _draft.intake_mode
	var v := _block("Top attributes", sheet, "TopAttributesHead")
	var top := PlayerProfile.top_attributes(seen)
	var name_w := float(UiKit.px(PlayerSheet.ATTR_W))
	if not sheet:
		v.add_theme_constant_override("separation", UiKit.Space.TIGHT)
	var lined := not sheet and UiKit.text_scale > 1.0
	if lined:
		name_w = _widest(top.map(func(t): return t["label"]), UiKit.BODY, UiKit.FONT)
	if not hidden:
		UiKit.drop(v.get_child(0))
		PlayerSheet.top_attributes_block(v, seen, false, UiKit.BODY if sheet else UiKit.SECONDARY, UiKit.SECONDARY)
		var last := v.get_child(-1)
		if last is Label:
			Parts.hold(last, [Parts.tail((last as Label).text)])
		if lined:
			for t in top:
				Parts.lined(v.get_node("TopAttr_" + str(t["key"])), name_w)
		return v
	if top.is_empty():
		var none := UiKit.lbl("No ratings on record yet.", UiKit.SECONDARY, UiKit.MUTED)
		none.name = "TopAttributesNone"
		v.add_child(none)
	for t in top:
		var word := PlayerProfile.grade(PlayerProfile.percentile(seen, str(t["key"])))
		var row := _grade_row("TopAttr_" + str(t["key"]), str(t["label"]), word if word != "" else str(ATTRIBUTE_WORDS[0]),
				ATTRIBUTE_WORDS, name_w, _widest(ATTRIBUTE_WORDS), sheet and _grades_under())
		if lined:
			row.custom_minimum_size.y = 0.0
		v.add_child(row)
	var needs := PlayerProfile.needs_work_line(seen)
	if needs != "":
		var nl := Parts.sentence(needs)
		nl.name = "NeedsWork"
		v.add_child(nl)
	return v


## Whether a small PC is set to the larger text: its window is low for it.
func _low_page() -> bool:
	return _pc_small and UiKit.text_scale > 1.0


## What our list has at each position and what it still needs there, close beside its name. On a
## prospect's sheet his own positions are in bold; on My list (no
## prospect) every one is, and a tap shows who is left there.
func _need_block(p: Dictionary, sheet: bool) -> VBoxContainer:
	var v := _block("Our list by position", sheet)
	v.add_theme_constant_override("separation", UiKit.Space.SLIM)
	var status := _draft.position_status()
	var his := PackedStringArray() if p.is_empty() else Ratings.role_tag(p).split("/")
	for role in ROLES:
		var one: Dictionary = status[role]
		var have := int(one["count"])
		var short := int(one["short"])
		var lit := his.has(role)
		var ink: Color = UiKit.ROLE_COLOUR[role]
		var word := UiKit.line(str(UiKit.ROLE_LABEL[role]), UiKit.BODY, ink, lit or p.is_empty())
		word.custom_minimum_size.x = UiKit.px(68)
		var n := UiKit.line(str(have), UiKit.BODY, UiKit.TEXT, lit or p.is_empty())
		n.custom_minimum_size.x = UiKit.px(22)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var need := UiKit.line(Draft.need_word(one, role), UiKit.SECONDARY, UiKit.BAD if short > 0 else UiKit.TEXT)
		need.custom_minimum_size.x = UiKit.px(52)
		need.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var row: Control
		var h: HBoxContainer
		if p.is_empty():
			var b := UiParts.RowButton.new()
			b.dress(Color.TRANSPARENT, Color.TRANSPARENT, UiKit.GAP)
			b.inset(0, 0, 0)
			b.add_theme_stylebox_override("normal", UiKit.line_row(false))
			b.least = Parts.ROW if _pc else 44.0
			b.focus_mode = Control.FOCUS_NONE
			b.tooltip_text = "See who is left at %s." % str(UiKit.ROLE_LABEL[role]).to_lower()
			b.pressed.connect(func():
				if _role != role:
					_set_role(role)
				_select_tab("pool"))
			h = b.row
			row = b
		else:
			row = PanelContainer.new()
			row.add_theme_stylebox_override("panel", UiKit.line_row(false))
			h = UiKit.hbox(UiKit.Space.ROOM)
			h.custom_minimum_size.y = UiKit.px(26)
			row.add_child(h)
		row.name = "ListHas_" + role
		for part in [word, n, need]:
			h.add_child(part)
		if p.is_empty():
			if not _pc:
				need.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				h.add_child(UiKit.chevron())
			_ignore_mouse(h)
		v.add_child(row)
	return v


## What your scouts saw of a prospect, in their words (null for a man who has played).
func _scouts_block(p: Dictionary, sheet: bool) -> VBoxContainer:
	if not (bool(p.get("projected", false)) and _draft.intake_mode):
		return null
	var v := _block("What the scouts saw", sheet, "CombineHeading")
	for result in DraftScouting.combine_lines(p, _club, _draft.seed, _draft.scouting_mult_for(_club)):
		v.add_child(_grade_row("Combine_" + str(result["label"]).replace(" ", "_").replace("/", "_"),
				str(result["label"]), str(result["grade"]), SCOUT_WORDS, _read_names_w(), _read_words_w(), _grades_under()))
	if sheet:
		var note := Parts.sentence("Testing is one part of our scouts' read. Junior football still counts.",
				UiKit.SECONDARY, UiKit.MUTED)
		note.name = "CombineNote"
		v.add_child(note)
	return v


## The room the names of what the scouts saw and of the Combine's tests get beside their words:
## the longest is a test's.
func _read_names_w() -> float:
	return _widest(Combine.TESTS.map(func(t): return t[1]), UiKit.BODY, UiKit.FONT)


## The room their words get.
func _read_words_w() -> float:
	return maxf(_widest(SCOUT_WORDS), _widest(STANDING_WORDS, UiKit.SECONDARY, UiKit.FONT))


## His results at the Combine, measured on the day and the same for every club: each test,
## its figure, and where that stands in the class. Then what he did in your pre-season match.
## Null when there is neither.
func _tests_block(p: Dictionary) -> VBoxContainer:
	var seen_line := PreSeason.seen_line(p, _club)
	var day := _draft.intake_mode and bool(p.get("projected", false))
	if not day and seen_line == "":
		return null
	var v := _block("Combine testing" if day else "Pre-season", true, "CombineTesting" if day else "")
	if day and not Combine.tested(p, _draft.seed):
		var missed := UiKit.lbl("He missed testing this year.", UiKit.BODY, UiKit.TEXT)
		missed.name = "Tested_none"
		v.add_child(missed)
	elif day:
		for t in Combine.TESTS:
			var key := str(t[0])
			var r := Combine.result(p, key, _draft.seed)
			v.add_child(_grade_row("Tested_" + key, str(t[1]), Combine.standing(key, r, Combine.field(_draft.pool, key, _draft.seed)),
					STANDING_WORDS, _read_names_w(), _read_words_w(), _grades_under(), Combine.text(key, r)))
	if seen_line != "":
		var sl := UiKit.lbl(seen_line, UiKit.SECONDARY, UiKit.TEXT, true)
		sl.name = "SeenPreSeason"
		v.add_child(sl)
	return v


## What he has done: his last season's figures a game, side by side.
func _season_block(p: Dictionary) -> VBoxContainer:
	var prod := PlayerProfile.production(p)
	var title := str(prod["title"]).split(", ")
	var items: Array = prod.get("items", [])
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.name = "Season"
	var over := "" if title.size() < 2 else ("a game over " + title[1] if not items.is_empty() else title[1])
	if (UiParts.one_column() or _pc_small) and over != "":
		# The heading takes the whole line at the largest text and in a narrow column.
		v.add_child(UiKit.section(title[0]))
		v.add_child(UiKit.lbl(over.left(1).to_upper() + over.substr(1), UiKit.SECONDARY, UiKit.MUTED))
	else:
		v.add_child(UiKit.section_row(title[0], over))
	if items.is_empty():
		var none := UiKit.lbl(str(prod["line"]) if str(prod["line"]) != "" else "No stats on record.", UiKit.BODY,
				UiKit.TEXT if str(prod["line"]) != "" else UiKit.MUTED)
		none.name = "DetailProduction"
		v.add_child(none)
		return v
	var strip := Parts.open_figures(items)
	strip.name = "DetailProduction"
	v.add_child(strip)
	if str(prod.get("note", "")) != "":
		var votes := UiKit.lbl(str(prod["note"]), UiKit.SECONDARY, UiKit.TEXT)
		votes.name = "DetailVotes"
		v.add_child(votes)
	return v


## His DNA, in `columns`, then what is not DNA (Hothead), a tap on each saying what it does;
## null when he has neither.
func _dna_lines(p: Dictionary, columns := 1) -> VBoxContainer:
	var seen := _draft.scouted_copy(p)
	var v := UiKit.vbox(UiKit.GAP)
	var dna := UiKit.dna_block(seen, UiKit.BODY)
	if dna.get_child_count() > 0:
		v.add_child(dna)
		for row: Control in dna.find_children("DNA_*", "HBoxContainer", true, false):
			# The kit paints each on a tinted card: on his sheet they stand on the page.
			for painted in row.draw.get_connections():
				row.draw.disconnect(painted["callable"])
			for l in row.get_children():
				(l as Control).add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		if columns > 1:
			var grid := GridContainer.new()
			grid.columns = columns
			grid.add_theme_constant_override("h_separation", UiKit.GAP)
			grid.add_theme_constant_override("v_separation", UiKit.GAP)
			for row in dna.get_children().slice(1):
				row.reparent(grid, false)
				(row as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			dna.add_child(grid)
	for t in PlayerDNA.other_traits(seen):
		var tl := Parts.sentence("%s. %s" % [UiKit.trait_label(str(t)), Traits.scout(str(t))], UiKit.SECONDARY,
				UiKit.BAD if Traits.is_bad(str(t)) else UiKit.TEXT)
		tl.name = "Trait_" + str(t)
		if TraitLink.known(str(t)):
			TraitLink.tappable(tl, str(t))
		v.add_child(tl)
	return v if v.get_child_count() > 0 else null


## A man who has played can show every rating (a draft prospect cannot: funding changes how
## sure the scouts are only if what they can't see stays hidden): at once on a PC, on a phone
## behind the button that opens them.
func _ratings_block(p: Dictionary) -> VBoxContainer:
	var v := UiKit.vbox(UiKit.GAP)
	if not _pc:
		var all := Parts.key("Hide full ratings" if _detail_all else "Full ratings", "DetailAllRatings")
		all.pressed.connect(func():
			_detail_all = not _detail_all
			# The new sheet stands where this one did: the ratings open under the button.
			var places := UiKit.scroll_places(_detail)
			_open_player(str(p["id"]))
			UiKit.restore_places(_detail, places))
		v.add_child(all)
		if not _detail_all:
			return v
	elif not _pc_small and UiKit.text_scale <= 1.0:
		v.add_child(UiKit.section("Ratings"))
	var seen := _draft.scouted_copy(p)
	var groups := PlayerSheet.attr_groups(self, seen["attr"], [], {}, [[0, 2], [1, 3]] if _wide else [])
	groups.name = "DetailAttributes"
	if _pc and UiKit.text_scale > 1.0:
		var name_w := _widest(Attributes.CARD_ROWS.map(func(r): return r[1]), UiKit.BODY, UiKit.FONT)
		for grid in groups.find_children("AttrGrid_*", "", true, false):
			for row in grid.get_children():
				Parts.lined(row, name_w)
	var notes: Array = [v, groups]
	if _pc:
		# What is said of them all stands under the shorter column.
		var under := groups.get_node("AttrColumn_0") as Container
		under.add_child(UiKit.spacer(UiKit.GAP))
		var needs := PlayerProfile.needs_work_line(seen)
		if needs != "":
			var nl := Parts.sentence(needs)
			nl.name = "NeedsWork"
			under.add_child(nl)
		notes = [groups, under]
	if bool(_draft.user_view(p)["scouted"]):
		var rl := Parts.sentence("Our scouts' read. Each rating can be out as far as his OVR range.",
				UiKit.SECONDARY, UiKit.MUTED)
		rl.name = "DetailAttributesRead"
		(notes[1] if _pc else v).add_child(rl)
	v.add_child(groups)
	return v


## The sheet of a man who has played, on a PC: who he is and what our list has at his position
## down the left, every rating beside them, then his season and his DNA. On a small PC, and at
## the larger text, those two have a page of their own, so the sheet never scrolls.
func _known_sheet(into: Container, p: Dictionary) -> void:
	var head := _who_head(p, "Detail", false)
	var need := _need_block(p, true)
	var ratings := _ratings_block(p)
	var season := _season_block(p)
	var dna := _dna_lines(p, 2)
	if not _pc_small and UiKit.text_scale <= 1.0:
		_sheet_columns(into, [[head, need, season], [ratings, dna]], [1.0, 2.0])
		return
	var pages := [["ratings", "Ratings", [[ratings]]], ["season", "Season and DNA" if dna != null else "Season", [[season, dna]]]]
	if not _low_page():
		_paged_sheet(into, [head, need], pages)
		return
	# What is said of all his ratings stands under his card there.
	var said := UiKit.vbox(UiKit.GAP)
	for line in ["NeedsWork", "DetailAttributesRead"]:
		var l := ratings.find_child(line, true, false)
		if l != null:
			l.reparent(said, false)
	_paged_sheet(into, [head, said], pages + [["list", "Our list", [[need]]]])


## Stands the blocks of a sheet in columns: `plan` has the blocks of each (null for one he has
## not got), `shares` how the width is shared. A column with nothing in it is left out.
func _sheet_columns(into: Container, plan: Array, shares: Array) -> void:
	var across := UiKit.hbox(UiKit.Space.GUTTER)
	into.add_child(across)
	for i in plan.size():
		var blocks: Array = plan[i].filter(func(b): return b != null)
		if blocks.is_empty():
			continue
		var col := UiKit.vbox(UiKit.SECTION)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.size_flags_stretch_ratio = shares[i]
		col.custom_minimum_size.x = 1.0
		across.add_child(col)
		for block in blocks:
			col.add_child(block)


## A sheet on a PC whose window cannot hold it all at once: `left` stays, and everything else
## turns in pages beside it, each [key, what its tab says, the blocks of each of its columns].
func _paged_sheet(into: Container, left: Array, pages: Array) -> void:
	var right := UiKit.vbox(UiKit.Space.PAD)
	_sheet_columns(into, [left, [right]], [1.0, 2.0])
	var made := {}
	var turn := func(key: String) -> void:
		for k in made:
			(made[k] as Control).visible = k == key
	right.add_child(UiKit.segmented("DetailPage", pages.map(func(one): return [one[0], one[1]]), str(pages[0][0]), turn))
	for one in pages:
		var page := UiKit.vbox(0)
		right.add_child(page)
		_sheet_columns(page, one[2], [1.0, 1.0])
		made[str(one[0])] = page
	turn.call(str(pages[0][0]))


## A grade as a row: what was graded, then the word in the colour a rating of that standing has (its
## place in `words`), after its `figure` when one was measured. `name_w` is the room (px) the names
## get, so the words of a column start at one place, and `word_w` the most a word has on one line.
## `under`: the name has a line of its own, the word the next.
func _grade_row(node_name: String, what: String, word: String, words: Array, name_w: float, word_w: float,
		under := false, figure := "") -> Control:
	var n := UiKit.lbl(what, UiKit.BODY, UiKit.TEXT)
	n.name = "Name"
	n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# The lowest of a man's best three attributes is no weakness: red is for the six-step grades.
	var share := float(words.find(word) + 1) / float(maxi(1, words.size()))
	var ink := PlayerSheet.attr_colour(99.0 * (maxf(share, 0.4) if words.size() < 6 else share))
	var w := UiKit.line(word, UiKit.BODY, ink, true) if figure == "" else UiKit.line(word, UiKit.SECONDARY, ink)
	w.name = "Word"
	w.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	w.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if w.get_minimum_size().x > word_w:
		w.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var h := UiKit.hbox(UiKit.Space.ROOM)
	if figure != "":
		var f := UiKit.line(figure, UiKit.BODY, UiKit.TEXT, true)
		f.name = "Figure"
		f.custom_minimum_size.x = _widest(["00 / 00"])
		h.add_child(f)
	h.add_child(w)
	if under:
		var v := UiKit.vbox(UiKit.Space.SLIM)
		v.name = node_name
		v.add_child(n)
		v.add_child(h)
		return v
	h.name = node_name
	h.custom_minimum_size.y = UiKit.px(26)
	n.custom_minimum_size.x = name_w
	h.add_child(n)
	h.move_child(n, 0)
	return h


## Whether a grade's word has the line under its name on his sheet: at the largest
## text on a phone, at the larger ones in a small PC's narrow columns.
func _grades_under() -> bool:
	return _tight() or _low_page()


## How wide the longest of `words` is, at the text size in use.
static func _widest(words: Array, fs := UiKit.BODY, font: Font = UiKit.BOLD) -> float:
	var w := 0.0
	for said in words:
		w = maxf(w, font.get_string_size(str(said), HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(fs)).x)
	return ceilf(w) + 1.0


## [text, colour] for where he stands in this draft.
func _draft_status(p: Dictionary) -> Array:
	var id := str(p["id"])
	if _draft.has(id):
		var club := _draft.drafted_by(id)
		var pick := int(_draft.pick_details(id).get("pick", 0))
		if club == _club or club == "":
			return ["On our list" + (", pick %d" % pick if pick > 0 else ""), UiKit.GOOD]
		return ["Pick %d, %s" % [pick, GameDB.club_name(club)], UiKit.MUTED]
	if _draft.is_finished():
		return ["Not drafted", UiKit.MUTED]
	return ["Available", UiKit.MUTED]


# ---------------------------------------------------------------------------
# League activity: every selection, your list, and the current snake round.
# ---------------------------------------------------------------------------
## The activity panel: its tabs beside the prospects, then a page at a time: the pick log
## under its club filter, our list, the order of the round. Straight on the page.
func _build_activity() -> PanelContainer:
	var beside := _wide if not _pc else not _pc_small
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	p.name = "DraftActivity"
	var v := UiKit.vbox(UiKit.GAP)
	p.add_child(v)
	_side_tabs = UiKit.hbox(0)
	_side_tabs.visible = beside
	v.add_child(_side_tabs)

	var clubs := UiKit.option()
	clubs.name = "PickLogClubFilter"
	clubs.add_item("All clubs · newest first")
	for code in _draft.clubs:
		clubs.add_item(GameDB.club_name(code) + (" (us)" if code == _club else ""))
	clubs.select(0 if _history_club.is_empty() else _draft.clubs.find(_history_club) + 1)
	clubs.item_selected.connect(func(idx: int):
		_history_club = "" if idx == 0 else str(_draft.clubs[idx - 1])
		_history_shown = PAGE_SIZE
		_refresh_history()
		if _pc:
			(_history_box as PagedRows).to_start()
		else:
			_history_scroll.set_deferred("scroll_vertical", 0))
	Parts.flat_pick(clubs, UiKit.GAP if _pc else 0)
	if _pc:
		clubs.custom_minimum_size.y = 36
	_log_men = Parts.Voice.new()
	_log_passes = Parts.Voice.new()
	_log_kinds = Parts.Voice.new()
	_log_clubs = Parts.Voice.new()
	_log_bids = Parts.Voice.new()
	var log := _activity_page(v, "PickLog", "PickLogRows", "Log", ["Older picks", "‹ Newer picks"], clubs)
	_history_view = log[0]
	_history_box = log[1]
	_history_scroll = log[2]
	var mine := _activity_page(v, "MySquad", "MineRows", "Mine", ["More", "‹ Back"])
	_squad_view = mine[0]
	_mine_box = mine[1]
	_mine_scroll = mine[2]
	var order := _activity_page(v, "DraftOrder", "OrderRows", "Order", ["More", "‹ Back"])
	_order_view = order[0]
	_order_box = order[1]
	_order_scroll = order[2]
	return p


## One of the activity's pages: its rows scroll on a phone and turn pages on a PC, whose
## buttons read `turns` (on, back). `head` stands over them, in the scroll on a short screen.
## Returns [the page, its rows, its scroll or null].
func _activity_page(into: Container, page_name: String, rows_name: String, prefix: String, turns: Array, head: Control = null) -> Array:
	var page := UiKit.vbox(UiKit.GAP)
	page.name = page_name
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	into.add_child(page)
	if head != null and not _short:
		page.add_child(head)
	if _pc:
		var paged := _pc_rows_box(rows_name)
		page.add_child(paged)
		page.add_child(_pc_pager(paged, prefix, str(turns[0]), str(turns[1])))
		return [page, paged, null]
	var rows := UiKit.vbox(UiKit.Space.TIGHT)
	rows.name = rows_name
	var all := rows
	if head != null and _short:
		all = UiKit.vbox(UiKit.Space.CLOSE)
		all.add_child(head)
		all.add_child(rows)
	var scroll := UiKit.scroll(all)
	page.add_child(scroll)
	return [page, rows, scroll]


## The number of the pick the board is on: the one on the clock, or while draft night is
## replayed the next one it has to show; one past the last once the draft is over.
func _clock_pick() -> int:
	var upto := _shown_picks()
	return int(_draft.pick_history[upto]["pick"]) if upto < _draft.pick_history.size() else int(_draft.pick_index) + 1


## Every pick called so far, as far as the board has shown them, by its number: the log's
## entry for it (who it took, or "why" it passed).
func _called() -> Dictionary:
	var out := {}
	var clock := _clock_pick()
	for entries in [_draft.pick_history, _draft.passed_picks]:
		for e in entries:
			if int(e["pick"]) < clock:
				out[int(e["pick"])] = e
	return out


## The night in order, oldest first, over the first `upto` picks of the log:
## each pick trade just before the pick it was struck before, then the trades
## struck before the next pick still to show. Matched on the pick's number in
## the order, never the log's index: a skipped pick (a full list, a pass) is not
## in the pick history, and counting rows put "before pick 42" after pick 42
## (row 175). With `passes`, each passed pick sits in its place too, so the log
## never skips a number (director, 2026-11-25: "Show passes as rows").
func _night_events(upto: int, passes := false) -> Array:
	var hist: Array = _draft.pick_history
	var trades: Array = _draft.night_trades if _draft.intake_mode else []
	var gone: Array = _draft.passed_picks if passes else []
	var out := []
	var last := 0
	for i in range(upto):
		var no := int(hist[i]["pick"])
		for t in trades:
			if int(t["at"]) > last and int(t["at"]) <= no:
				out.append(t)
		for g in gone:
			if int(g["pick"]) > last and int(g["pick"]) < no:
				out.append(g)
		out.append(hist[i])
		last = no
	var next := int(hist[upto]["pick"]) if upto < hist.size() else int(_draft.pick_index) + 1
	for t in trades:
		if int(t["at"]) > last and int(t["at"]) <= next:
			out.append(t)
	for g in gone:
		if int(g["pick"]) > last and int(g["pick"]) < next:
			out.append(g)
	return out


## The passed picks the log shows: every one, or during a replay those before
## the next pick it has still to show.
func _shown_passes() -> int:
	var next := _clock_pick()
	var n := 0
	for g in _draft.passed_picks:
		if int(g["pick"]) < next:
			n += 1
	return n


## Rebuilds the pick log, newest first, for the chosen club, reusing rows
## already built.
func _refresh_history() -> void:
	_history_stale = false
	var entries := []
	# During draft night's replay the log holds back the picks the board has not shown.
	# Newest first: a pick trade sits under the pick it was struck before, never
	# above it, where it would read as a deal for a pick already called (row 175).
	for e in _night_events(_shown_picks(), true):
		var clubs: Array = [str(e["buyer"]), str(e["seller"])] if e.has("buyer") else [str(e["club"])]
		if _history_club.is_empty() or clubs.has(_history_club):
			entries.append(e)
	entries.reverse()
	_history_total = entries.size()
	# A row already built for an entry that has not changed stays: a new pick
	# adds its own row at the top instead of the whole log being built again
	# (bug bash 2026-11-25, M-6: on a PC-width window every pick rebuilt the
	# log, 34-191 ms and growing). Anything else (the empty note, the Earlier
	# picks button, a row whose entry changed) is built fresh.
	var built := {}
	for c in _history_box.get_children():
		if str(c.name).begins_with("Leaving_"):
			continue
		if c.has_meta("log_sig"):
			built[int(c.get_meta("log_sig"))] = c
		else:
			UiKit.drop(c)
	var rows: Array = []
	for i in range(mini(_history_shown, entries.size())):
		var e: Dictionary = entries[i]
		var sig := e.hash()
		var row: Control = built.get(sig)
		if row != null:
			built.erase(sig)
		else:
			if e.has("buyer"):
				row = _history_trade_row(e)
			elif _pc:
				row = _pc_log_row(e)
			elif e.has("why"):
				row = _history_pass_row(e)
			else:
				row = _history_row(e)
			row.set_meta("log_sig", sig)
			_history_box.add_child(row)
		rows.append(row)
	for gone in built.values():
		UiKit.drop(gone)
	for i in range(rows.size()):
		_history_box.move_child(rows[i], i)
	# Before the first pick the log is all a phone's page holds: no club to choose from yet.
	var waits := entries.is_empty() and _history_club.is_empty() and not _wide
	(_history_view.find_child("PickLogClubFilter", true, false) as Control).visible = not waits
	if entries.is_empty():
		var says := "Every pick shows here, from all %d rival clubs too. The newest come first." % maxi(1, _draft.clubs.size() - 1)
		if waits:
			_history_box.add_child(_first_pick_waits(says))
		else:
			_history_box.add_child(UiKit.lbl("No picks yet" if _history_club.is_empty() else "No picks for this club yet", UiKit.NAME, UiKit.TEXT, true))
			_history_box.add_child(Parts.sentence(says, UiKit.BODY, UiKit.MUTED))
	if _pc:
		(_history_box as PagedRows).repage()
	elif _history_shown < entries.size():
		var more := Parts.key("Earlier picks: %d more" % (entries.size() - _history_shown), "EarlierPicks")
		more.pressed.connect(func():
			_history_shown += PAGE_SIZE
			_refresh_history())
		_history_box.add_child(more)


## The phone's pick log before the first pick: the ground at dusk with what it waits for on its
## board and `says` under it, as tall as the page.
func _first_pick_waits(says: String) -> Control:
	var page := UiParts.nothing_yet("Waiting for pick %d" % _clock_pick(), says, _history_scroll.size.y)
	Parts.hold(page.find_child("NothingSays", true, false) as Label, [Parts.tail(says)])
	var fit := func() -> void: page.custom_minimum_size.y = _history_scroll.size.y
	_history_scroll.resized.connect(fit)
	page.tree_exiting.connect(func() -> void: _history_scroll.resized.disconnect(fit))
	return page


## The name of the player a pick took.
func _entry_player_name(entry: Dictionary) -> String:
	return GameDB.player_display_name_by_id(str(entry.get("player_id", "")),
			str(entry.get("player_name", "Player")))


## Why a pick passed, after "passed: " in its log row; a club that simply passed has none.
const PASS_WHY := {"list_full": "list full", "no_pick": "nobody left it would take"}


## A passed pick in the log: its number, the club and why ("St Kilda  passed: list full").
## Low and quiet on the page itself, so the picks made still lead the log.
func _history_pass_row(entry: Dictionary) -> Control:
	var code := str(entry["club"])
	var no := int(entry["pick"])
	var b := _night_row(no, code)
	b.name = "HistoryPass_%d" % no
	b.disabled = true
	b.mouse_default_cursor_shape = Control.CURSOR_ARROW
	b.least = 40.0
	b.row.add_child(_pass_line(entry, UiKit.TEXT if code == _club else UiKit.MUTED))
	_ignore_mouse(b.row)
	return b


## The least a line of the night is tall on a phone.
const NIGHT_LEAST := 52.0


## A line of the night: the number of a pick and the guernsey of the club that has it, for
## the words to follow, over a thin rule; the number of ours in the heading's ink.
func _night_row(no: int, code: String) -> UiParts.RowButton:
	var slim := _short   # a phone on its side: the picks have a narrow column there
	var b := UiParts.RowButton.new()
	b.focus_mode = Control.FOCUS_NONE
	b.row.add_theme_constant_override("separation", UiKit.Space.CLOSE if slim else UiKit.GAP)
	b.least = Parts.ROW if _pc else NIGHT_LEAST
	b.dress(Color.TRANSPARENT, Color.TRANSPARENT, UiKit.GAP)
	b.inset(UiKit.GAP if _pc else 0, UiKit.GAP if _pc else 0, 0 if _pc else UiKit.Space.TIGHT)
	for st in ["normal", "disabled"]:
		b.add_theme_stylebox_override(st, UiKit.line_row(false))
	var n: Label = UiKit.line(str(no), UiKit.BODY, UiKit.TEXT if code == _club else UiKit.MUTED, code == _club) if _pc \
			else UiKit.figure(str(no), UiKit.HEADING, UiKit.HEAD if code == _club else UiKit.TEXT)
	n.name = "No"
	n.custom_minimum_size.x = UiKit.px(24 if _pc or slim else 28)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.row.add_child(n)
	var crest := UiKit.club_marker(code, 22.0 if _pc else (28.0 if slim else 34.0))
	crest.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.row.add_child(crest)
	return b


## Words in a line of the night: `lead` over what is said of it, and a `third` line where there is
## one.
func _night_words(lead: Label, under: Array, third: Label = null) -> VBoxContainer:
	var v := UiKit.vbox(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.add_child(lead)
	var h := UiKit.hbox(UiKit.Space.CLOSE)
	for l in under:
		h.add_child(l)
	v.add_child(h)
	if third != null:
		v.add_child(third)
	return v


## A pick in the log: its number, the club's guernsey, who it took, what kind of player he
## is, and the read of him; a tap opens his sheet. The guernsey says who picked
## him: only your own pick, a matched bid and a release say more.
func _history_row(entry: Dictionary) -> Control:
	var code := str(entry["club"])
	var no := int(entry["pick"])
	var p := PanelContainer.new()
	p.name = "HistoryPick_%d" % no
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	p.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	p.tooltip_text = _log_tip(entry)
	var b := _night_row(no, code)
	b.name = "HistoryInspect_%d" % no
	b.tooltip_text = p.tooltip_text
	b.pressed.connect(_open_player.bind(str(entry.get("player_id", ""))))
	p.add_child(b)
	var who := _player_by_id(str(entry.get("player_id", "")))
	b.disabled = who.is_empty()   # on his club's list before the draft: there is no sheet of him to open
	var f := _facts_of(who) if not who.is_empty() else {}
	var role := str(entry["role"]).split("/")[0]
	var ink: Color = UiKit.ROLE_COLOUR.get(role, UiKit.TEXT)
	var gone := bool(entry.get("released", false))
	var said := "released" if gone else ("Our pick" if code == _club else "")
	var says := UiKit.TEXT if code == _club else UiKit.MUTED
	var kind := str(f.get("type", UiKit.ROLE_LABEL.get(role, role)))
	var bid: Label = null
	if bool(entry.get("matched", false)) and not gone:   # as long as a club's name is: it has its own line
		var words := _bid_words(entry)
		bid = Parts.same_line(_log_bids, PackedStringArray([words] if str(entry.get("bid_by", "")) == ""
				else [words, words.trim_suffix(" bid")]), UiKit.SECONDARY, says)
	var under: Array = []
	# A narrow column has room for one of them: what makes the pick more than its club's.
	if _short or _narrow():
		if said == "":
			under = [Parts.same_line(_log_kinds, PackedStringArray([kind, role]), UiKit.SECONDARY, ink, true)]
		else:
			under = [UiKit.line(role, UiKit.SECONDARY, ink, true), UiKit.line(said, UiKit.SECONDARY, says)]
	else:
		under = [UiKit.line(kind, UiKit.SECONDARY, ink, true), UiKit.line(said, UiKit.SECONDARY, says) if said != ""
				else Parts.same_line(_log_clubs, PackedStringArray([GameDB.club_name(code), GameDB.club_short(code), ""]),
						UiKit.SECONDARY, says)]
	b.row.add_child(_night_words(UiKit.person_line(_entry_player_name(entry), UiKit.NAME, UiKit.HEAD if code == _club else UiKit.TEXT), under, bid))
	if not f.is_empty():
		b.row.add_child(Parts.plain(Parts.read_plate(str(f["ovr"]), "OVR")))
	_ignore_mouse(b.row)
	return p


## What a pick's row in the log says under the pointer: the pick and its round, who took him
## from where, the read of him, and the bid his club matched.
func _log_tip(entry: Dictionary) -> String:
	var who := _player_by_id(str(entry.get("player_id", "")))
	var head := "Pick %d · Round %d\n%s %s %s" % [entry["pick"], entry["round"], GameDB.club_name(str(entry["club"])),
			"selected" if _draft.intake_mode else "drafted", _entry_player_name(entry)]
	var bid := "\n" + _bid_words(entry) if bool(entry.get("matched", false)) else ""
	if who.is_empty() and bid != "":
		return head + bid   # on his club's list before the draft, which has no read of him
	head += " from %s\n" % (str(entry.get("source_club", "")) if _draft.intake_mode else GameDB.club_name(str(entry["source_club"])))
	if _draft.intake_mode:
		return head + "Scouted %s OVR" % (str(_facts_of(who)["ovr"]) if not who.is_empty() else "-") + bid
	# Another club's pick is still your recruiters' read of him.
	return head + "%s OVR · %s" % [str(_facts_of(who)["ovr"]) if not who.is_empty() else str(entry["overall"]),
			Contracts.money(int(entry["value"]))]


## What is said of a pick whose club matched a bid for him: "Matched Kangaroos bid", or "Matched a
## bid" for one of the real draft's, whose bidder the draft does not hold.
func _bid_words(entry: Dictionary) -> String:
	var bidder := GameDB.club_short(str(entry.get("bid_by", "")))
	return "Matched %s bid" % (bidder if bidder != "" else "a")


## My list: what is signed and what is left to sign, any fix needed, our picks and what each
## brought, who we took, what the list has at each position, and the rules it is held to.
func _refresh_mine() -> void:
	_mine_stale = false
	UiKit.clear(_mine_box)
	_list_state()
	_my_picks()
	if _draft.count() == 0:
		_mine_add(_list_start())
	elif _draft.intake_mode:
		_who_we_took()
	_mine_rows(_need_block({}, true))
	_side_shape()
	if _draft.count() > 0 and not _draft.intake_mode:
		_who_we_took()   # a whole list: after what it adds up to
	for block in _list_rules():
		_mine_add(block)
	if _pc:
		(_mine_box as PagedRows).repage()


## Adds a part to My list. One that opens with a section's heading stands a section clear of
## what is over it; on a PC a heading on its own also stays in the column of what it heads.
func _mine_add(part: Control) -> void:
	var words: Array = [part] if part is Label else part.find_children("*", "Label", true, false)
	if not words.is_empty() and words[0] is UiKit.SectionLabel:
		if _pc:
			part.set_meta("air", UiKit.SECTION)
			if part is UiKit.SectionLabel or part.get_child(0) is UiKit.SectionRule:
				part.set_meta("with_next", true)
		elif _mine_box.get_child_count() > 0:
			_mine_box.add_child(UiKit.spacer(UiKit.SECTION - 2 * UiKit.Space.TIGHT))
	_mine_box.add_child(part)


## Adds a part of My list that is a heading over rows: whole on a phone, whose page scrolls; on
## a PC a row at a time, kept together in one column. The heading keeps the part's name there.
func _mine_rows(part: VBoxContainer) -> void:
	if not _pc:
		_mine_add(part)
		return
	var air := part.get_theme_constant("separation")
	var rows := part.get_children()
	for i in range(rows.size()):
		part.remove_child(rows[i])
		rows[i].set_meta("air", air)
		_mine_add(rows[i])
		if i < rows.size() - 1:
			rows[i].set_meta("with_next", true)
	part.queue_free()


## Where our list stands, as figures (signed, the list's places, what is left), then what is
## wrong with it: picks that will pass, a list the rules refuse, nobody left who fits.
func _list_state() -> void:
	var n := _draft.count()
	var figures := []
	if not _draft.intake_mode:
		figures = [["%d / %d" % [n, _draft.target_size], "signed"], [str(_draft.target_size - n), "left to sign"],
				[Contracts.money(_draft.spent()), "of %s spent" % Contracts.money(_draft.budget)]]
	else:
		figures = [[str(n), "signed" if _pc else ("draftee signed" if n == 1 else "draftees signed")]]
		if _draft.senior_cap <= 0:
			figures.append(["%d / %d" % [int(GameState.league_lists.get(_club, []).size()), Ratings.LIST_SIZE], "on the list"])
		elif _draft.full_at_44(_club):
			# The 44 leaves no spot though the senior list has some: say which.
			figures.append(["%d / %d" % [_draft.list_now(_club), Contracts.max_list()], "senior list and Category A rookies"])
			figures.append(["0", "spots open"])
		else:
			var open := _draft.open_spots(_club)
			figures.append(["%d / %d" % [_draft.list_cap() - open, _draft.list_cap()], "senior list"])
			figures.append([str(open), "spot open" if open == 1 else "spots open"])
	var strip := Parts.open_figures(figures)
	strip.name = "DraftListSpots"
	_mine_box.add_child(strip)
	var later := _draft.upcoming_picks(_club, 3)
	if not _draft.intake_mode and not later.is_empty():
		var next := UiKit.lbl("%s: %s" % ["Our next pick" if later.size() == 1 else "Our next picks",
				", ".join(later.map(func(no): return str(no)))], UiKit.BODY, UiKit.TEXT)
		next.set_meta("air", UiKit.Space.CLOSE)
		_mine_box.add_child(next)
	var bad := [["DraftPassingPicks", _spots_words()]]
	if _draft.finished_list_refused():
		bad.append(["DraftFix", "%s Release a player. He goes back into the pool and we pick again." % _draft.invalid_reason()])
	elif _draft.user_stuck():
		# Only an older save can get here: say so plainly and offer the one
		# legal way on - never a cap breach.
		bad.append(["DraftStuck", "No player left fits our cap and our list. Release one of our picks to make room. He goes back into the pool. We get an extra pick at the end of the draft."])
	for one in bad:
		if str(one[1]) != "":
			var said := UiKit.lbl(str(one[1]), UiKit.BODY, UiKit.BAD, true)
			Parts.hold(said, [Parts.tail(said.text)])
			said.name = str(one[0])
			said.set_meta("air", UiKit.Space.CLOSE)
			_mine_box.add_child(said)


## Before our first pick: what to do about it.
func _list_start() -> Control:
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.add_child(UiKit.section("Our list starts here."))
	v.add_child(Parts.sentence("Take a player from the pool. Tap a position to find the cover we lack.", UiKit.BODY))
	var pool := Parts.go("Explore the player pool", "ExplorePool")
	pool.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	pool.pressed.connect(func(): _select_tab("pool"))
	v.add_child(pool)
	return v


## Who we took: in the order we took them at the National Draft; position by position in
## the League draft, whose list is a whole side.
func _who_we_took() -> void:
	var stuck := _draft.can_release()
	var took: Array = _draft.list().duplicate()
	if _draft.intake_mode:
		_mine_add(UiKit.section_row("Who we took", ""))
		for p in took:
			_mine_box.add_child(_mine_row(p, stuck))
		return
	for role in ROLES:
		var here := took.filter(func(p): return str(p["role"]) == role)
		if here.is_empty():
			continue
		_mine_add(UiKit.section_row(str(UiKit.ROLE_LABEL[role]), "%d player%s" % [here.size(), "" if here.size() == 1 else "s"]))
		for p in here:
			_mine_box.add_child(_mine_row(p, stuck))


## One of ours, as the board shows him, with the pick that took him; his third line is who he
## plays like. A tap opens his sheet; where a pick has to be let go, the button that does.
func _mine_row(p: Dictionary, stuck: bool) -> Control:
	var id := str(p["id"])
	var no := int(_draft.pick_details(id).get("pick", 0))
	var f := _facts_of(p)
	var row: Control
	var side: Container
	if _pc:
		row = PanelContainer.new()
		row.add_theme_stylebox_override("panel", UiKit.line_row(false))
		var h := UiKit.hbox(0)
		row.add_child(h)
		var made := Parts.row_button("MineInspect_" + id, _open_player.bind(id))
		(made[0] as Button).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(made[0])
		var cells: HBoxContainer = made[1]
		cells.add_child(Parts.cell(str(no), UiKit.BODY, UiKit.MUTED, false, 24, true))
		var name_l := UiKit.person_line(GameDB.player_display_name(p), UiKit.BODY)
		name_l.name = "PlayerName"
		name_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		cells.add_child(name_l)
		(made[0] as Button).tooltip_text = "\n".join(PackedStringArray([GameDB.player_display_name(p) + ", " + str(f["type"]),
				PlaysLike.line(p)])).strip_edges()
		cells.add_child(Parts.cell(str(p["role"]), UiKit.SECONDARY, Parts.role_ink(p), true, 0, true))
		cells.add_child(Parts.cell(str(f["ovr"]), UiKit.BODY, UiKit.TEXT, true, 44, true))
		_ignore_mouse(cells)
		side = h
	else:
		var fact := str(f["height"]) if _draft.intake_mode else str(f["age"])
		var third := PlaysLikeLine.fitted(p)
		if third == null:
			third = UiKit.fit_line(PackedStringArray([str(f["where"])]), UiKit.SECONDARY, UiKit.MUTED)
		var made := _row_face(p, f, "MineInspect_", third,
				PackedStringArray(["%s · Pick %d" % [fact, no], "Pick %d" % no]))
		row = made[0]
		side = made[1]
	row.name = "Mine_" + id
	row.find_child("PlayerName", true, false).name = "PickedName_" + id
	if stuck:
		var rel := Parts.key("Release", "Release_" + id, UiKit.SECONDARY if _pc else UiKit.BODY)
		rel.pressed.connect(_on_release.bind(id))
		side.add_child(rel)
	return row


## The rules our list is held to during the draft, a point each, last on its page: one part,
## or on a PC a line at a time, so they fill what room a page has left.
func _list_rules() -> Array:
	var rules := []
	if not _draft.intake_mode:
		rules = ["Cover 6 DEF, 6 MID and 6 FWD for the ground.", "Carry at least 2 RUCK.",
				"The bench is open. The rest is a guide, not a limit."]
	elif _draft.senior_cap > 0:
		rules = ["Draftees join the senior list we kept.",
				"A club with a full senior list passes its picks. So does a club with %d on its senior and Category A rookie lists." % Contracts.max_list(),
				"Players we kept cannot be delisted during the draft.", "The Rookie Draft follows."]
	else:
		rules = ["Draftees join the list we kept. There is no cap here.",
				"The draft runs until every list is full or the prospects run out."]
	if _draft.intake_mode:
		rules.append(TeamFamiliarity.draft_line())
	var v := UiKit.vbox(UiKit.GAP)
	v.name = "ListRules"
	v.add_child(UiKit.section("How the draft works"))
	var out: Array = [v]
	for i in range(rules.size()):
		var said := Parts.sentence(str(rules[i]), UiKit.SECONDARY, UiKit.MUTED)
		if _draft.intake_mode and i == rules.size() - 1:
			said.name = "DraftFamiliarity"
		if _pc and i > 0:
			said.set_meta("air", UiKit.GAP)
			out.append(said)
		else:
			v.add_child(said)
	return out


## The picks a side needs before _side_shape compares it with the others.
const SHAPE_FROM := 8

## Your side so far against every club's, line by line, in the words the
## selection screen uses ("Ruck: among the weakest."). Facts only: which
## player would fix it is the coach's call. From SHAPE_FROM picks, when a
## side is enough of a side to compare; not at the intake draft.
func _side_shape() -> void:
	if _draft.intake_mode or _draft.count() < SHAPE_FROM:
		return
	var own := Squad.new(_club, _draft.club_lists[_club], false, _club)
	var rows := Matchup.standing(_club, _draft.club_lists, {}, own)
	var box := UiKit.vbox(UiKit.Space.TIGHT)
	box.name = "SideShape"
	box.add_child(UiKit.section("Our side so far, against the league"))
	var word_w := minf(_widest(rows.map(func(r): return str(r[1]))), UiKit.px(130))
	for row in rows:
		box.add_child(_grade_row("Shape_" + str(row[0]), str(row[0]), str(row[1]), SHAPE_WORDS, UiKit.px(72), word_w))
	_mine_rows(box)


## Where a side's line can rank in the league (Matchup), the lowest first.
const SHAPE_WORDS := ["among the weakest", "below par", "middle of the pack", "strong", "one of the best",
		"the best in the competition"]


## Releases one of your picks to make room.
func _on_release(id: String) -> void:
	if _draft.release_for_room(id):
		_refresh()


## The order: this round's picks down the page. A pick made shows who it took and the read of
## him, one to come the club that has it, where it is from and how good that club's list is;
## a tap on a row says how the club got the pick. During draft night's replay a pick the
## board has not shown is still to come.
func _refresh_order() -> void:
	_order_stale = false
	UiKit.clear(_order_box)
	_order_men = Parts.Voice.new()
	_order_clubs = Parts.Voice.new()
	_order_from = Parts.Voice.new()
	_order_passed = Parts.Voice.new()
	var total := _draft.pick_sequence.size()
	var clubs := maxi(1, _draft.clubs.size())
	var clock := _clock_pick()
	var at := clampi(clock - 1, 0, maxi(0, total - 1))
	var rounds: Array = _draft.pick_rounds
	var round_no := int(at / clubs) + 1
	var start := (round_no - 1) * clubs
	var end := mini(start + clubs, total)
	if rounds.size() == total and total > 0:
		# Compensation picks sit inside their round: list the round as drafted.
		round_no = int(rounds[at])
		start = rounds.find(round_no)
		end = start
		while end < total and int(rounds[end]) == round_no:
			end += 1
	var head := UiKit.vbox(UiKit.Space.TIGHT)
	head.name = "OrderHead"
	head.set_meta("with_next", true)
	head.add_child(UiKit.section_row(("Round %d" % round_no) if _draft.intake_mode
			else "Round %d of %d" % [round_no, _draft.target_size], "%d picks" % (end - start)))
	var rule := Parts.sentence("Every round runs in the same order, worst club first." if _draft.intake_mode
			else "Snake draft: the order flips every round.", UiKit.SECONDARY, UiKit.MUTED)
	rule.name = "OrderRule"
	if _pc or not _draft.intake_mode:
		head.add_child(rule)
	else:
		# What the figure on each club's plate is, said once over them all.
		var over := UiKit.hbox(UiKit.Space.PAD)
		rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		over.add_child(rule)
		var col := UiKit.line("Team rating", UiKit.SECONDARY, UiKit.TEXT)
		col.name = "OrderRating"
		col.size_flags_vertical = Control.SIZE_SHRINK_END
		over.add_child(col)
		over.add_child(UiKit.spacer(0))
		head.add_child(over)
	# Clear of the first row by GAP, with what stands between the rows of the page.
	head.add_child(UiKit.spacer(UiKit.GAP - UiKit.Space.TIGHT if _pc else 0))
	_order_box.add_child(head)
	var called := _called()
	for index in range(start, end):
		_order_box.add_child(_order_row(index, clock, called))
	if _pc:
		(_order_box as PagedRows).repage()


## The rows of the order opened by a tap, by pick number: they stay open as picks come in.
var _order_open := {}
## How the order's lines agree on what gives way for want of room: the picks made, the clubs'
## names, where a pick came from (off a PC), and in the narrow column why one passed.
var _order_men: Parts.Voice
var _order_clubs: Parts.Voice
var _order_from: Parts.Voice
var _order_passed: Parts.Voice


## A pick in the round's order (see _refresh_order).
func _order_row(index: int, clock: int, called: Dictionary) -> Control:
	var no := index + 1
	var code := str(_draft.pick_sequence[index])
	var e: Dictionary = called.get(no, {})
	var took := str(e.get("player_id", ""))
	var b := _night_row(no, code)
	b.name = "OrderRow_%d" % no
	# Opened, its first line stays where it was.
	b.row.custom_minimum_size.y = b.least * UiKit.text_scale - (0 if _pc else 2 * UiKit.Space.TIGHT)
	var outlook := GameState.team_outlook(code)
	if _pc:
		b.row.add_child(_order_line(index, clock, e))
	else:
		var lead: Label = UiKit.person_line(_entry_player_name(e), UiKit.NAME) if took != "" \
				else Parts.same_line(_order_clubs, PackedStringArray([GameDB.club_name(code), GameDB.club_short(code)]), UiKit.NAME,
				UiKit.HEAD if code == _club else UiKit.TEXT, true)
		# What there is to say of the pick itself, then where it came from; the narrow column has
		# room for one of them, and the row opened says the other.
		var state := _order_state(index, clock, e)
		var from := _pick_from(index)
		var said: Array = []
		if state != "" and _short:
			said.append(Parts.same_line(_order_passed if e.has("why") else null,
					PackedStringArray([state, state.get_slice(": ", 1), "passed"]) if e.has("why") else PackedStringArray([state]),
					UiKit.SECONDARY, UiKit.TEXT, no == clock))
		elif state != "":
			said.append(UiKit.line(state, UiKit.SECONDARY, UiKit.TEXT, no == clock))
		var ways := PackedStringArray([_pick_from(index, true, true), from,
				"finished " + from.get_slice(" ", 0) if from.ends_with(" on the ladder") else from, ""])
		if state == "":
			said.append(Parts.same_line(_order_from, ways, UiKit.SECONDARY, UiKit.MUTED))
		elif from != "" and not _short:
			said.append(UiKit.fit_line(ways, UiKit.SECONDARY, UiKit.MUTED))
		b.row.add_child(_night_words(lead, said))
		var plate: PanelContainer = null
		if took != "":
			# One whose club had him on its list before the draft (a bid matched in the real one) is
			# not in it: our scouts have no read of him.
			var man := _player_by_id(took)
			if not man.is_empty():
				plate = Parts.read_plate(str(_facts_of(man)["ovr"]), "OVR")
		elif not outlook.is_empty():
			plate = UiKit.plate("%.1f" % float(outlook["rating"]), str(outlook["category"]), false, UiKit.HEADING)
			plate.name = "OrderOutlook_%d" % index
		if plate != null:
			b.row.add_child(Parts.plain(plate))
	# Where its list stands is on a phone's row already, unless the man it took is there.
	var fold := _order_fold(index, code, outlook if _pc or took != "" else {})
	if fold.get_child_count() > 0:
		# As clear of the row's foot as its first line is of its top.
		fold.add_child(UiKit.spacer(UiKit.Space.TIGHT if _pc else UiKit.Space.SLIM))
		var mark := FoldMark.new()
		b.row.add_child(mark)
		b.under(fold)
		mark.open = _order_open.has(no)
		fold.visible = mark.open
		b.pressed.connect(func():
			mark.open = not mark.open
			fold.visible = mark.open
			if mark.open:
				_order_open[no] = true
			else:
				_order_open.erase(no)
			_order_in_view(b))
	else:
		b.disabled = true
	_ignore_mouse(b.row)
	_ignore_mouse(fold)
	return b


## Keeps a row of the order in view, whole, once it has opened or shut.
func _order_in_view(row: Control) -> void:
	if _pc:
		(_order_box as PagedRows).keep(row)
		return
	for i in 2:
		await get_tree().process_frame
	if is_instance_valid(row) and is_instance_valid(_order_scroll):
		_order_scroll.ensure_control_visible(row)


## What has become of a pick in the order: the club that used it, that it is on the clock or
## passed, or how far along a club is that has yet to pick in the League draft.
func _order_state(index: int, clock: int, e: Dictionary) -> String:
	var code := str(_draft.pick_sequence[index])
	if e.has("player_id"):
		return GameDB.club_short(code)
	if index + 1 == clock:
		return "On the clock"
	if index + 1 < clock:
		return _pass_words(e) if e.has("why") else "passed"
	return "" if _draft.intake_mode else "%d of %d signed" % [_draft.count_for(code), _draft.pick_limit(code)]


## A pick in the order on a PC's one line, as much of it as fits every row of its kind: who it
## took and at the right his new club, which the guernsey says where there is no room; the club
## that passed and why; or the club still to pick and where the pick came from, when not its
## own, or how many it has signed (League draft).
func _order_line(index: int, clock: int, e: Dictionary) -> Parts.Ends:
	var code := str(_draft.pick_sequence[index])
	var no := index + 1
	var name := GameDB.club_name(code)
	var short := GameDB.club_short(code)
	if e.has("player_id"):
		var forms := UiKit.name_forms(_entry_player_name(e))
		return Parts.Ends.new([[forms[0], short], [forms, ""]], UiKit.TEXT, UiKit.MUTED, false, _order_men)
	# What is said at the right, in full and at its shortest.
	var full := ""
	var brief := ""
	if no < clock:
		full = _pass_words(e) if e.has("why") else "passed"
		brief = full.trim_prefix("passed: ")
	elif no == clock:
		full = "On the clock"
		brief = "Now"
	elif not _draft.intake_mode:
		full = _order_state(index, clock, e)
		brief = "%d signed" % _draft.count_for(code)
	else:
		full = _pick_from(index, false, true)
		brief = _pick_from(index, false).trim_suffix(" pick")
	var ways := [[name, full], [short, full], [short, brief], ["", brief] if no < clock else [short, brief if no == clock else ""]]
	return Parts.Ends.new(ways, UiKit.MUTED if no < clock else UiKit.TEXT, UiKit.TEXT if no == clock else UiKit.MUTED, no == clock, _order_clubs)


## What a row of the order opens to: how the club got the pick in full, how many it has
## signed in this draft, and where its list stands.
func _order_fold(index: int, code: String, outlook: Dictionary) -> VBoxContainer:
	var v := UiKit.vbox(UiKit.Space.SLIM)
	v.name = "Fold"
	var story := _pick_story(index)
	if story != "":
		var comp := not _draft.comp_at(index).is_empty()
		var l: Control = Parts.sentence(story) if comp else _story_line(story)
		l.name = "CompPick" if comp else ("OwnPick" if str(_draft.pick_origin[index]) == code else "ViaPick")
		v.add_child(l)
	if _draft.intake_mode:
		var n := _draft.count_for(code)
		var bits := ["%d draftee%s signed" % [n, "" if n == 1 else "s"]]
		if not outlook.is_empty():
			bits.append("%s, list rated %.1f" % [str(outlook["category"]), float(outlook["rating"])])
		v.add_child(Parts.facts(bits, UiKit.SECONDARY, UiKit.MUTED))
	return v


## Where a pick came from, short enough for its row: "from Cats" for one traded in ("from
## Geelong" when `whole`), "5th on the ladder" for the club's own this year (when `own` is
## asked for), "extra pick" for one the league added; "" when there is nothing to say.
## _pick_story has it in full.
func _pick_from(index: int, own := true, whole := false) -> String:
	if not _draft.comp_at(index).is_empty():
		return "extra pick"
	if index >= _draft.pick_origin.size():
		return ""
	var origin := str(_draft.pick_origin[index])
	if origin != str(_draft.pick_sequence[index]):
		var had := origin
		if _draft.intake_mode:
			had = str((GameState.pick_got.get("%d:%d:%s" % [GameState.season_year, int(_draft.pick_rounds[index]), origin], {})
					as Dictionary).get("from", origin))
		return "from " + (GameDB.club_name(had) if whole else GameDB.club_short(had))
	if own and _draft.intake_mode and GameState.season != null and GameState.season.ladder.has(origin):
		return "%s on the ladder" % GameState.ordinal(GameState.club_position(origin))
	return ""


## How the club that holds a pick got it, in full: an extra pick and what for, its own and
## where it finished, or from whom and for whom.
func _pick_story(index: int) -> String:
	var comp := _draft.comp_at(index)
	if not comp.is_empty():
		if bool(comp.get("bid_comp", false)):
			return "Extra pick: first-round pick pushed back by a bid"
		if bool(comp.get("afl_help", false)):
			return AFL_HELP_PICK
		if bool(comp.get("concession", false)):
			var from := GameDB.club_name(str(comp.get("origin", str(_draft.pick_sequence[index]))))
			return ("Traded by %s for a senior player" if bool(comp.get("traded", false)) else "%s list-build pick") % from
		return "Compensation for losing %s" % str(comp.get("name", "a free agent"))
	if index >= _draft.pick_origin.size():
		return ""
	var origin := str(_draft.pick_origin[index])
	if _draft.intake_mode:
		return GameState.pick_story(GameState.season_year, int(_draft.pick_rounds[index]), origin)
	return "Via %s" % GameDB.club_name(origin) if origin != str(_draft.pick_sequence[index]) else ""


## Brings the pick on the clock into view as the order opens, the two before it over it; a PC's
## last page starts as many picks earlier as fill it.
func _order_to_clock() -> void:
	if not is_instance_valid(_order_box) or not _order_box.is_visible_in_tree():
		return
	var clock := _clock_pick()
	var row := _order_box.get_node_or_null("OrderRow_%d" % (clock - 2)) as Control
	if row == null:
		return
	if not _pc:
		_order_scroll.scroll_vertical = int(row.position.y)
		return
	var on := _order_box.get_node_or_null("OrderRow_%d" % clock) as Control
	var rows := _order_box as PagedRows
	if on != null and on.get_index() >= rows.first + rows.shown:
		rows.first = maxi(0, mini(row.get_index(), rows.total - rows.shown))
		rows.keep(on)


## The mark of a row that opens where it is: pointing down while it is shut, up once open.
class FoldMark extends Control:
	## Whether the row is open.
	var open := false:
		set(v):
			open = v
			queue_redraw()

	func _init() -> void:
		name = "FoldMark"
		custom_minimum_size = Vector2(12, 7)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var tip := 1.0 if open else 6.0
		var ends := 7.0 - tip
		draw_polyline(PackedVector2Array([Vector2(1, ends), Vector2(6, tip), Vector2(11, ends)]), UiKit.MUTED, 2.0, true)


# ---------------------------------------------------------------------------
# Refresh derived values after a real selection (the AI batch is synchronous).
# ---------------------------------------------------------------------------
## Refreshes the tabs, the status, the board and the side views.
func _refresh() -> void:
	_refresh_tabs()
	_refresh_status()
	_refresh_board()
	# The pick log out of view (a phone on another tab) is rebuilt when it is
	# opened, not at every pick: it grows by 30-odd rows a round.
	_refresh_side_views()
	if _pc and is_inside_tree() and not get_tree().process_frame.is_connected(_pc_fit_window):
		get_tree().process_frame.connect(_pc_fit_window, CONNECT_ONE_SHOT)


## The cap, the position counts and needs, the state of each button, and the foot's line
## when something has to be said before the next one is pressed.
func _refresh_status() -> void:
	var done := _draft.is_finished()
	if not _draft.intake_mode:   # "N prospects left" is the live board's (_refresh_live)
		# The cap you have, and what you can actually spend on this pick once
		# enough is kept to fill the rest of your list.
		var usable := maxi(0, _draft.usable_cap_for(_club))
		_cap.text = "Cap left %s" % Contracts.money(_draft.remaining())
		_cap_note.visible = true
		if _draft.count() >= _draft.target_size:
			_cap_note.text = "List complete"
		elif usable < _draft.remaining():
			_cap_note.text = "Up to %s this pick" % Contracts.money(usable)
		else:
			_cap_note.text = "%s spent" % Contracts.money(_draft.spent())
	var status := _draft.position_status()
	for role in ROLES:
		var st: Dictionary = status[role]
		_role_labels[role].text = "%s %d" % [role, int(st["count"])]
		_need_labels[role].text = Draft.need_word(st, role)
		_need_labels[role].add_theme_color_override("font_color",
				UiKit.BAD if int(st["short"]) > 0 else UiKit.MUTED)
	var my_turn := _draft.is_user_turn()
	if my_turn and _draft.intake_mode:
		GameState.make_night_offers()
	OffseasonCards.settle_first_pick(GameState)
	_staff_row_state()
	if _draft.bid_waiting() or _draft.bids.size() > _bids_said:
		_bid_if_due.call_deferred()
	if is_instance_valid(_trade_btn):
		var offers := GameState.open_trade_offers().size()
		var waiting := "%d offer%s" % [offers, "" if offers == 1 else "s"]
		_trade_btn.text = "Trade picks" if offers == 0 else "Trade picks (%s)" % (str(offers) if UiParts.one_column() else waiting)
		_trade_btn.disabled = done or _draft.passed_clubs.has(_club) or _draft.bid_waiting()
		_trade_btn.tooltip_text = "Offer or accept pick trades. The night waits while we deal." if not _trade_btn.disabled \
				else "No picks of ours left to trade tonight."
	var our_go := _our_go()
	_pick_me_btn.disabled = not our_go
	_pick_me_btn.tooltip_text = "Takes the best available player with this one pick." if our_go else "Waiting for our pick."
	var why := ""
	if _pass_btn != null:
		var pass_why := "Waiting for our pick." if replaying() else _draft.pass_block_reason()
		_pass_btn.disabled = pass_why != ""
		_pass_btn.tooltip_text = "We take no more players in this draft." if pass_why == "" else pass_why
		if our_go and pass_why != "":
			why = _no_pass_words(pass_why)
	_finish_btn.disabled = not (done and _draft.is_valid())
	if _draft.intake_mode:
		_finish_btn.tooltip_text = \
				"The draft ends when every pick is made or the pool runs dry."
	else:
		_finish_btn.tooltip_text = "Fill our list under the cap, with at least one ruck."
	if _draft.user_stuck():
		why = "No player fits our cap and list. Release a pick on My list."
	if done:
		why = _finished_words()
	UiKit.set_font_size(_next_picks, UiKit.BODY if done else UiKit.SECONDARY)
	_next_picks.text = why
	Parts.hold(_next_picks, [Parts.tail(why)] if done else [])
	_next_picks.visible = why != ""
	_acts.visible = not done
	_finish_btn.visible = done
	var line := _next_picks.get_parent() as Control
	line.visible = why != "" or done or _acts.get_parent() == line   # a line with nothing on it leaves no gap
	_refresh_live()
	_refresh_why()


## Why we can't pass yet, short enough for one line over the buttons: "33 on our list after
## 4 retire. We need 37, so we can't pass." The figures are Draft.pass_block_reason's; its
## other reason ("Answer the bid first.") stands as it is.
func _no_pass_words(reason: String) -> String:
	if _draft.bid_waiting():
		return reason
	var gone := int(_draft.leaving.get(_club, 0))
	var have := int(_draft.existing_sizes.get(_club, 0)) + _draft.count_for(_club) - gone
	var after := "" if gone <= 0 else (" after %d retire" % gone if gone > 1 else " after 1 retires")
	return ("%d listed%s. We need %d to pass." if _pc_small or UiParts.one_column()
			else "%d on our list%s. We need %d, so we can't pass.") % [have, after, Contracts.min_list()]


## What the finished draft leaves, over the button that ends it. The rules let a full list
## within the cap start even when a position is short, so the button is live then and this
## says who will have to fill in.
func _finished_words() -> String:
	var invalid := _draft.invalid_reason()
	if invalid != "":
		return invalid + ("\nRelease a player on My list to fix it."
				if _draft.finished_list_refused() else "\nStart season waits until that is fixed.")
	var short := _draft.short_positions()
	if short != "":
		return "We're short of %s. Others will fill in." % short
	return "Our list is ready. Time for Round 1."


## The live board from the pick history: everything, or during a replay the
## first `_shown_upto` picks with the next one's club on the clock. `settle`
## eases the newest pick in.
func _refresh_live(settle := false) -> void:
	if not is_instance_valid(_status):
		return
	var hist: Array = _draft.pick_history
	var upto := hist.size() if _shown_upto < 0 else mini(_shown_upto, hist.size())
	if _stage_pick >= 0:
		# The stage is reading your pick: the board stays on it until the stage has gone.
		upto = mini(_stage_pick, hist.size())
	var clock_club := ""
	var clock_pick := 0
	var clock_round := 0
	if upto < hist.size():
		clock_club = str(hist[upto]["club"])
		clock_pick = int(hist[upto]["pick"])
		clock_round = int(hist[upto]["round"])
	elif not _draft.is_finished():
		clock_club = _draft.current_club()
		clock_pick = _draft.pick_index + 1
		clock_round = _draft.current_round()
	var done := clock_club == ""
	var ours := not done and clock_club == _club and not replaying()
	_hang(_club if done else clock_club)
	_dress_board(_club if done else clock_club, ours)
	if _draft.intake_mode:
		# Each pick not yet replayed still has its prospect in the pool.
		var left := _draft.remaining_pool() + hist.size() - upto
		_cap.text = "%d prospect%s left" % [left, "" if left == 1 else "s"]
	if done:
		_say_status(PackedStringArray(["Draft complete"]), UiKit.GOOD if _draft.is_valid() else UiKit.BAD)
	else:
		_say_status(PackedStringArray([DraftNight.clock_line(clock_pick, clock_club),
				"Pick %d: %s" % [clock_pick, GameDB.club_short(clock_club)]]), UiKit.HEAD)
	if _short:
		_round_info.text = "%s · %d signed · Round %d" % [GameDB.club_short(_club), _draft.count(), _draft.current_round()]
		if not _draft.intake_mode:
			_round_info.text = "%s · %d of %d signed · Round %d of %d" % [GameDB.club_short(_club), _draft.count(),
					_draft.target_size, mini(_draft.current_round(), _draft.target_size), _draft.target_size]
	elif done:
		_round_info.text = "%d picks made" % hist.size()
	elif _draft.intake_mode:
		# Rounds run until lists are full, so there is no fixed total to show.
		_round_info.text = "Round %d" % clock_round
	else:
		_round_info.text = "Round %d of %d" % [mini(clock_round, _draft.target_size), _draft.target_size]
	if _round_info is UiKit.FitLine:
		var which := "National Draft" if _draft.intake_mode else "League draft"
		(_round_info as UiKit.FitLine).choices = PackedStringArray(["%d %s · %s" % [GameState.season_year, which, _round_info.text],
				"%s · %s" % [which, _round_info.text], _round_info.text])
		(_round_info as UiKit.FitLine)._choose()
	if is_instance_valid(_your_pick):
		# On two lines, how far away it is stays together.
		_your_pick.text = ("" if _stage_pick >= 0 else _your_pick_words(clock_pick, done)).replace(" away", "\u00a0away") \
				.replace("the clock", "the\u00a0clock")
		_your_pick.visible = _your_pick.text != ""
		_seat_round()
		var spots := "" if _stage_pick >= 0 or _your_pick.text == "" else _spots_words()
		if spots != "":
			# Where it takes two lines they are the spots and the picks.
			var halves := spots.split(": ")
			_spots_line.text = Parts.halves(halves[0] + ":", halves[1], UiKit.SECONDARY,
					(_spots_line.get_parent() as Control).custom_minimum_size.x if _pc else INF)
		_spots_line.visible = spots != ""
	_refresh_passed(clock_pick, done)
	if _pc and _draft.intake_mode:
		# One line there: a pick that passed, else spots left open, else how many are left.
		_spots_line.visible = _spots_line.visible and not _passed_line.visible
		_cap.visible = not (_spots_line.visible or _passed_line.visible)
	_fill_run(-1 if done else clock_pick)
	if is_instance_valid(_recent_box):
		_recent_rows(hist, upto, settle)
		_recent_box.visible = _recent_wanted()
	if is_instance_valid(_top):
		_top.settle.call_deferred()   # the words have changed under the stripes' trim
	if ours and _stage_pick < 0:
		_say_our_turn(clock_pick)


## On a phone the clock keeps the club's full name, and our next pick its one line, wherever type a
## little smaller lets them.
func _fit_clock() -> void:
	if _pc or _short or not is_instance_valid(_status) or not is_instance_valid(_your_pick) or _status.size.x <= 1.0:
		return
	var room := _status.size.x
	var line := _status as UiKit.FitLine
	if line.choices.size() > 1 and line._wide(line.choices[0]) * 0.82 <= room:
		line.choices = line.choices.slice(0, 1)
		line._choose()
	var full := UiKit.px(UiKit.BODY)
	var said := UiKit.BOLD.get_string_size(_your_pick.text, HORIZONTAL_ALIGNMENT_LEFT, -1, full).x + 2.0
	var fs := full if said <= room else maxi(UiKit.FINE, floori(full * room / said))
	var one := said * fs / full <= room + 1.0
	UiKit.set_font_size(_your_pick, fs if one else full, "font_size", true)
	_your_pick.autowrap_mode = TextServer.AUTOWRAP_OFF if one else TextServer.AUTOWRAP_WORD_SMART
	_your_pick.clip_text = one


## On a PC what is left stands right after our next pick, which wraps only where the two have no
## room for one line.
func _seat_round() -> void:
	if not _pc:
		_fit_clock()
		return
	var said := UiKit.BOLD.get_string_size(_your_pick.text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(UiKit.BODY)).x
	var one := said + UiKit.Space.ROOM + (_cap.get_minimum_size().x if _draft.intake_mode else 0.0) + 4.0 <= _clock_w()
	_your_pick.autowrap_mode = TextServer.AUTOWRAP_OFF if one else TextServer.AUTOWRAP_WORD_SMART
	_your_pick.size_flags_horizontal = Control.SIZE_FILL if one else Control.SIZE_EXPAND_FILL


## The last pick of ours the page has made an event of.
var _turn_said := -1


## Our turn, said once for each pick of ours as it comes up (Parts.Turn), and never over a sheet.
## In the League draft, where our picks come around every round, for the first of them alone.
func _say_our_turn(pick: int) -> void:
	if pick == _turn_said or (not _draft.intake_mode and _draft.count() > 0) or not UiKit.motion_on() or not is_instance_valid(_top) or not is_inside_tree():
		return
	if _overlay_up() or is_instance_valid(_meeting) or is_instance_valid(_bid_box) or GameState.first_offseason == 1:
		return
	_turn_said = pick
	var low := _top.global_position.y - global_position.y + _top.size.y
	var turn := Parts.Turn.new(_club, pick, size.y, maxf(low, _band_h()))
	add_child(turn)
	turn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	turn.play()


## "Our pick: 14, two away", or why there is none.
func _your_pick_words(clock_pick: int, done: bool) -> String:
	if done:
		return ""
	if not _draft.user_passed.is_empty() and _draft.passed_clubs.has(_club):
		return ""   # the pass line on the board says it (_refresh_passed)
	if _draft.passed_clubs.has(_club):
		return "We have passed: no more picks"
	if _draft._list_full(_club):
		var left := _draft.upcoming_picks(_club, 0)
		if left.is_empty():
			return "Our list is full"
		return "Our list is full: %s %s will pass" % ["pick" if left.size() == 1 else "picks",
				Draft.picks_words(left)]
	var upcoming := _draft.upcoming_picks(_club, 1)
	if upcoming.is_empty():
		return "No picks left"
	return DraftNight.your_pick_line(int(upcoming[0]), clock_pick)


## Your picks still to come that have no list spot, in words ("" when every
## pick has one, and once the list is full, when the line above says it): "1 spot open:
## pick 49 will pass".
func _spots_words() -> String:
	if not _draft.intake_mode or _draft.is_finished() or _draft._list_full(_club) or _draft.passed_clubs.has(_club):
		return ""
	var plan := _draft.spots_plan(_club)
	var passing: Array = plan["passing"]
	if passing.is_empty():
		return ""
	var open := int(plan["open"])
	return "%d spot%s open: %s %s will pass" % [open, "" if open == 1 else "s",
			"pick" if passing.size() == 1 else "picks", Draft.picks_words(passing)]


## The moment a pick of yours passes for a full list, the board says so, and
## keeps saying it (a rival's pick shows the same way): "Pick 49 passed: your
## senior list is full (38)."
## While the board replays the rival picks, a pass shows once the replay
## reaches it (`clock_pick`: the pick the board is on; `done`: replay over).
func _refresh_passed(clock_pick: int, done: bool) -> void:
	if not is_instance_valid(_passed_line):
		return
	var seen := []
	for e in _draft.user_passed:
		if done or int(e["pick"]) < clock_pick:
			seen.append(int(e["pick"]))
	_passed_said = []
	if _draft.intake_mode and not seen.is_empty():
		_passed_said = ["%s %s passed:" % ["Pick" if seen.size() == 1 else "Picks", Draft.picks_words(seen)], _draft.full_words(_club)]
	_passed_line.text = " ".join(PackedStringArray(_passed_said))
	Parts.hold(_passed_line, _passed_said + [Parts.tail(_passed_line.text)])   # on two lines they are what passed and why
	_passed_line.visible = not _passed_said.is_empty()


## The last three picks the board shows, newest first: number, guernsey and name, side by
## side; two on a phone shorter than RECENT_TALL.
const RECENT := 3
## The screen height from which a phone shows all the recent picks.
const RECENT_TALL := 780.0


## The last-three strip only where nothing else says the same picks: not beside
## the pick log (PC), and not while the stage reads your pick (phone).
func _recent_wanted() -> bool:
	if _wide and _side_tab == "picks":
		return false
	if not _wide and _why_has_line():
		return false
	return not is_instance_valid(_beat)


## Fills the last picks, side by side, newest first; the newest eases in.
func _recent_rows(hist: Array, upto: int, settle: bool) -> void:
	UiKit.clear(_recent_box)
	_latest_trade(upto)
	if upto == 0:
		var none := UiKit.lbl("No picks yet.", UiKit.SECONDARY, UiKit.MUTED)
		none.name = "RecentNone"
		none.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_recent_box.add_child(none)
		return
	var shown := RECENT if _wide or _usable_size().y >= RECENT_TALL else RECENT - 1
	if not replaying():
		shown = 1   # at rest the coming picks have the rest of the line
	if not _wide and _why_has_line():
		# Phone: the rival's reason takes the strip's place on the board (it is about
		# those picks), so the pool keeps its room.
		shown = 0
	# The night in order: a trade struck before pick N sits just before pick N.
	var events := _night_events(upto)
	if is_instance_valid(_trade_box):
		events = events.filter(func(e: Dictionary) -> bool: return not e.has("buyer"))   # it has a line of its own
	for k in range(events.size() - 1, maxi(-1, events.size() - 1 - shown), -1):
		var entry: Dictionary = events[k]
		var newest := k == events.size() - 1
		if entry.has("buyer"):
			_recent_box.add_child(_recent_trade_row(entry))
			continue
		var code := str(entry["club"])
		var row := _recent_cell("RecentPick_%d" % int(entry["pick"]), [code], int(entry["pick"]),
				UiKit.name_forms(_entry_player_name(entry)), code == _club, newest)
		_recent_box.add_child(row)
		if settle and hist.find(entry) == upto - 1 and newest and UiKit.motion_on():
			# The newest pick fades in while the older ones slide along a place.
			row.modulate.a = 0.0
			row.create_tween().tween_property(row, "modulate:a", 1.0, RECENT_SETTLE) \
					.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if settle and UiKit.motion_on():
		_slide_recent.call_deferred()


## The holder of the last trade's line, under the coming picks on a phone.
var _trade_box: VBoxContainer


## The last pick trade struck by pick `upto`, on a line of its own on a phone: both guernseys and as
## much of the deal as fits. The pick log has all of it.
func _latest_trade(upto: int) -> void:
	if not is_instance_valid(_trade_box):
		return
	UiKit.clear(_trade_box)
	var last := {}
	for e: Dictionary in _night_events(upto):
		if e.has("buyer"):
			last = e
	_trade_box.visible = not last.is_empty()
	if last.is_empty():
		return
	var whole := str(last["text"]).replace(" tonight", "").trim_suffix(".")
	var from := whole.get_slice(" for ", 0)
	var row := _recent_cell("RecentTrade_%d_%d" % [int(last["at"]), _draft.night_trades.find(last)],
			[str(last["buyer"]), str(last["seller"])], 0,
			PackedStringArray(["Trade: " + whole, "Trade: " + from, "Trade: " + from.get_slice(" from ", 0), "Trade"]),
			str(last["buyer"]) == _club or str(last["seller"]) == _club, true)
	_trade_box.add_child(row)


## One of the last picks: its number (none for a trade), the guernsey of the club or
## clubs, and who or what, the longest of `words` that fits. Ours is in bold; all but the
## newest are quieter.
func _recent_cell(node_name: String, codes: Array, number: int, words: PackedStringArray, ours: bool, newest: bool) -> HBoxContainer:
	var row := UiKit.hbox(UiKit.Space.TIGHT)
	row.name = node_name
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if number > 0:
		row.add_child(UiKit.line(str(number), UiKit.SECONDARY, UiKit.MUTED))
	for code in codes:
		var marker := UiKit.club_marker(str(code), 20.0)
		marker.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(marker)
	row.add_child(UiKit.fit_line(words, UiKit.SECONDARY, UiKit.TEXT if ours or newest else UiKit.MUTED, ours))
	_ignore_mouse(row)
	return row


## Seconds the newest pick takes to fade in, and the older ones to slide down.
const RECENT_SETTLE := 0.12


## A pick trade among the last picks: both guernseys and what the buyer got. The deal in
## full is in the pick log.
func _recent_trade_row(t: Dictionary) -> Control:
	var buyer := str(t["buyer"])
	var seller := str(t["seller"])
	var got := str(t["text"]).get_slice(" get ", 1).get_slice(" from ", 0).replace(" tonight", "")
	# Two deals can come before the same pick: the deal's place in the night keeps
	# each row's name its own (a repeated name is renamed out of reach).
	return _recent_cell("RecentTrade_%d_%d" % [int(t["at"]), _draft.night_trades.find(t)], [buyer, seller], 0,
			PackedStringArray(["Trade: " + got, "Trade"]), buyer == _club or seller == _club, true)


## A pick trade in the pick log: both guernseys, when it was struck, and the deal in full.
func _history_trade_row(t: Dictionary) -> Control:
	var ours := str(t["buyer"]) == _club or str(t["seller"]) == _club
	var p := PanelContainer.new()
	p.name = "HistoryTrade_%d_%d" % [int(t["at"]), _draft.night_trades.find(t)]
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	var face := UiKit.line_row(false)
	for side in [SIDE_LEFT, SIDE_RIGHT]:
		face.set_content_margin(side, UiKit.GAP if _pc else 0)
	for side in [SIDE_TOP, SIDE_BOTTOM]:
		face.set_content_margin(side, UiKit.GAP)
	p.add_theme_stylebox_override("panel", face)
	var v := UiKit.vbox(UiKit.Space.TIGHT)
	p.add_child(v)
	var head := UiKit.hbox(UiKit.Space.CLOSE)
	v.add_child(head)
	for code in [str(t["buyer"]), str(t["seller"])]:
		var crest := UiKit.club_marker(code, 22.0 if _pc else 34.0)
		crest.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		head.add_child(crest)
	head.add_child(UiKit.line("Trade", UiKit.BODY, UiKit.TEXT, true))
	head.add_child(UiKit.line("before pick %d" % int(t["at"]), UiKit.SECONDARY, UiKit.MUTED))
	var said := UiKit.lbl(str(t["text"]), UiKit.SECONDARY, UiKit.TEXT, ours)
	Parts.hold(said, [Parts.tail(said.text)])
	v.add_child(said)
	return p


## After the board's layout: each older pick starts at its newer neighbour's place, where it
## was, and slides along into its own.
func _slide_recent() -> void:
	if not is_instance_valid(_recent_box):
		return
	var rows: Array = _recent_box.get_children().filter(func(c): return c is Control and c.visible \
			and str(c.name).begins_with("RecentPick_"))
	for k in range(rows.size() - 1, 0, -1):
		var row := rows[k] as Control
		var home := row.position.x
		row.position.x = (rows[k - 1] as Control).position.x
		row.create_tween().tween_property(row, "position:x", home, RECENT_SETTLE) \
				.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Since your last pick, why a rival took a prospect you had opened (or, if
## none was taken, why the latest club passed on one): one line, the club in
## its ink, nothing when you opened no one (P-18).
func _refresh_why() -> void:
	if not is_instance_valid(_why_box):
		return
	UiKit.clear(_why_box)
	_why_box.visible = false
	if not _why_has_line():
		return
	var e := _why_entry()
	_why_box.visible = true
	var club := str(e["club"])
	var index := {GameDB.club_name(club): club}
	var line := NameInk.label(_draft.wanted_line(e, func(q: Dictionary) -> String:
			return GameDB.player_display_name(q) if not q.is_empty() else "another player"), index, UiKit.SECONDARY, UiKit.TEXT)
	line.name = "RivalWhyLine"
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE   # a tap on the board still opens the pick log
	if line is Label:
		(line as Label).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_why_box.add_child(line)


## Whether the reason line has something to say now. During draft night's stage
## and replay the rival picks are not all shown yet: it waits for the board.
func _why_has_line() -> bool:
	if not is_instance_valid(_why_box) or replaying() or _stage_pick >= 0:
		return false
	return not _why_entry().is_empty()


## The latest rival news on a player you wanted since your last pick: a take
## first, else a pass on one still in the pool.
func _why_entry() -> Dictionary:
	var since := 0
	for i in range(_draft.pick_history.size() - 1, -1, -1):
		if str(_draft.pick_history[i]["club"]) == _club:
			since = int(_draft.pick_history[i]["pick"])
			break
	var pass_entry := {}
	for i in range(_draft.wanted_news().size() - 1, -1, -1):
		var e: Dictionary = _draft.wanted_news()[i]
		if int(e["pick"]) <= since:
			break
		if str(e["code"]).begins_with("draft_took"):
			return e
		if pass_entry.is_empty() and not _draft.picked.has(str(e["player_id"])):
			pass_entry = e
	return pass_entry


## Finishes the draft: the National Draft goes to the hub; the League draft
## starts the season and its pre-season.
func _on_finish() -> void:
	if _draft.intake_mode:
		# A veteran whose position we drafted a kid for rings before the night is over.
		if _draft.is_finished():
			OffseasonCards.draft_done(GameState)
			if GameState.event_sheets and not OffseasonCards.waiting(GameState, "replacement").is_empty():
				if not OffseasonCardSheet.is_open(self):
					OffseasonCardSheet.open(self, "replacement", not _wide, func(_key: String) -> void: _on_finish())
				return
		if GameState.finish_intake_draft():
			if GameState.first_staff_open():
				Router.stack.pop_back()
				Router.go_over("hub", "staff")
			else:
				Router.replace("hub")
		return
	if not _draft.is_finished() or not _draft.is_valid():
		return
	# One tap, one save: the season and its pre-season are written together.
	GameState.start_season(_club, _draft.list(), false)
	# A new career's first season starts with a pre-season, like every other.
	GameState.open_preseason(false)
	GameState.autosave()
	# A created club hires its first staff next (director 2026-11-15); Back
	# from it is the Hub.
	if GameState.first_staff_open():
		Router.go_over("hub", "staff")
	else:
		Router.go("hub")


## How a pick was got, in a line that wraps; the players it names wear their
## club's ink. One ink for every line, own or traded: both are facts to read.
func _story_line(text: String) -> Control:
	if _name_index.is_empty() and GameState.season != null:
		_name_index = NameInk.from_lists(GameState.season.lists)
	# After its last comma it says when, never who: that stays whole.
	var l := NameInk.label(Parts.paired(text) if text.contains(", ") else text, _name_index, UiKit.SECONDARY, UiKit.TEXT)
	if l is Label:
		(l as Label).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


## Whether your pick of this number passed for a full list.
func _passed_for_room(pick_no: int) -> bool:
	for e in _draft.user_passed:
		if int(e["pick"]) == pick_no:
			return true
	return false


## Our picks in this draft side by side: each its number over its round, or over the
## name of who it took; a pick traded in wears the guernsey of the club it came from. The
## one chosen (the next to come, until another is tapped) says how we got it. National
## Draft only.
func _my_picks() -> void:
	if not _draft.intake_mode:
		return
	var at := []
	for index in range(_draft.pick_sequence.size()):
		if str(_draft.pick_sequence[index]) == _club:
			at.append(index)
	if at.is_empty():
		return
	var clock := _clock_pick()
	var called := _called()
	if not at.has(_my_pick - 1):
		var later := at.filter(func(i): return i + 1 >= clock)
		_my_pick = int(later[0] if not later.is_empty() else at[at.size() - 1]) + 1
	var box := UiKit.vbox(UiKit.Space.CLOSE)
	box.name = "MyPicks"
	box.add_child(UiKit.section("Our picks"))
	var grid := GridContainer.new()
	# As many across as "Round 2" has room for, or fewer where that leaves one alone on its row.
	var most := (5 if _pc_small else 4) - (1 if _pc and UiKit.text_scale > 1.15 else 0)
	grid.columns = ceili(at.size() / float(ceili(at.size() / float(most))))
	grid.add_theme_constant_override("h_separation", UiKit.Space.CLOSE)
	grid.add_theme_constant_override("v_separation", UiKit.Space.CLOSE)
	box.add_child(grid)
	var told := {}    # pick number -> [its plate, its words]
	for index in at:
		var no := int(index) + 1
		var e: Dictionary = called.get(no, {})
		var cell := _my_pick_cell(int(index), e, no < clock)
		grid.add_child(cell)
		var words := UiKit.vbox(0)
		var head := "Pick %d, Round %d" % [no, int(_draft.pick_rounds[index])]
		if e.has("player_id"):
			head += ": " + _entry_player_name(e)
		elif no < clock:
			head += " passed" + (": list full" if _passed_for_room(no) else "")
		if no <= clock and (e.has("player_id") or no < clock):   # one to come is said in full on its plate
			var head_l := UiKit.lbl(head, UiKit.BODY, UiKit.TEXT, true)
			Parts.hold(head_l, [head.get_slice(": ", 1)])   # his name, or why it passed
			words.add_child(head_l)
		var line := _story_line(_pick_story(int(index)))
		line.name = "MyPickStory_%d" % no
		words.add_child(line)
		box.add_child(words)
		told[no] = [cell, words]
	var show := func() -> void:
		for no in told:
			UiKit.paint_choice(told[no][0], no == _my_pick)
			var tick := (told[no][0] as Node).get_node_or_null("ChoiceTick") as Control
			if tick != null:
				tick.hide()
			(told[no][1] as Control).visible = no == _my_pick
	for no in told:
		(told[no][0] as Button).pressed.connect(func():
			_my_pick = no
			show.call())
	show.call()
	_mine_add(box)


## The pick of ours whose story My list tells (its number).
var _my_pick := 0


## A pick of ours on its plate (see _my_picks): `e` is what the log has of it once called.
func _my_pick_cell(index: int, e: Dictionary, gone: bool) -> Button:
	var b := Button.new()
	b.name = "MyPick_%d" % (index + 1)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.custom_minimum_size = Vector2(0, maxf(44.0, UiKit.px(50)))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := UiKit.vbox(UiKit.Space.TUCK)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = UiKit.Space.TIGHT
	v.offset_right = -UiKit.Space.TIGHT
	b.add_child(v)
	var top := UiKit.hbox(UiKit.Space.TIGHT)
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(top)
	top.add_child(UiKit.figure(str(index + 1), UiKit.NUMBER, UiKit.MUTED if gone else UiKit.TEXT))
	var origin := str(_draft.pick_origin[index]) if index < _draft.pick_origin.size() else _club
	if origin != _club and _draft.comp_at(index).is_empty():
		var crest := UiKit.club_marker(origin, 20.0)
		crest.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		top.add_child(crest)
	var words := PackedStringArray(["Round %d" % int(_draft.pick_rounds[index])])
	if e.has("player_id"):
		var forms := UiKit.name_forms(_entry_player_name(e))
		words = PackedStringArray([forms[forms.size() - 1], "signed"])
	elif gone:
		words = PackedStringArray(["passed"])
	var said := UiKit.fit_line(words, UiKit.FINE, UiKit.TEXT if e.has("player_id") else UiKit.MUTED)
	said.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(said)
	_ignore_mouse(v)
	return b


## Makes a node and everything under it ignore taps.
func _ignore_mouse(node: Control) -> void:
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		if child is Control:
			_ignore_mouse(child)


## The draft-fit marks on prospect `p` ([] for none): only on a National
## Draft class, by the archetypes your coach holds (row 119).
func _fit_of(p: Dictionary) -> Array:
	if not _draft.intake_mode or not bool(p.get("projected", false)):
		return []
	if _fit == null:
		_fit = DraftFit.marks(_draft.pool, GameState.coach_arch.get("held", {}), _club,
				_draft.seed, _draft.scouting_mult_for(_club))
	return (_fit as Dictionary).get(str(p.get("id", "")), [])

