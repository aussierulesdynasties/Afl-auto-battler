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
## The pick log's count line.
var _history_info: Label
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
## The line saying a pick of yours passed for a full list.
var _passed_line: Label   # your picks that passed for a full list (YourPicksPassed)
## The last few picks on the live board, side by side, the newest first.
var _recent_box: HBoxContainer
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
		FirstVisitIntro.show_if_due.call_deferred(self, _intro_key())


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
	return "%s/%s/%s/%d/%s/%s/%s" % [ScreenLayout.wide_view(area.x, area.y, 760.0),
			area.y < 680.0, area.y < RECENT_TALL, _grid_columns(), _pc_gate(area), area.x < PC_SMALL_W,
			_stacked_rows()]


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
	_root.add_theme_constant_override("separation", UiKit.Space.CLOSE)
	if _phase == "club":
		_show_club_select()
	else:
		_show_board()


## Sets the outer margins from the screen size and safe insets.
func _apply_margins() -> void:
	var safe := ScreenLayout.safe_insets()
	var pad := 10 if UiKit.view_width(self) < 600.0 or UiKit.view_height(self) < 680.0 else 18
	if _pc:
		pad = 16
	_margin.add_theme_constant_override("margin_left", pad + ceili(safe.x))
	_margin.add_theme_constant_override("margin_top", 8 + ceili(safe.y))
	_margin.add_theme_constant_override("margin_right", pad + ceili(safe.z))
	_margin.add_theme_constant_override("margin_bottom", 8 + ceili(safe.w))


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
## Choose your club: the heading and line for this kind of start, then a tile
## per club with its first pick (or the year it joins), name and ground.
func _show_club_select() -> void:
	UiKit.clear(_root)
	# A career starts with the clubs active in its first season - the
	# founding eighteen in the first season, more once expansion clubs arrive.
	var real := GameState.opening_draft
	var later := GameState.choosing_club()   # real lists, 2027-2029 played without you
	var active := GameDB.active_clubs(GameDB.START_YEAR if real else GameState.season_year)
	# Rebuild: the bottom club of 2026, or a club joining the league (row T5.Q25).
	var rebuild := real and Challenge.kind(GameState) == "rebuild"
	# A past season (Legacy mode, TODO row 142 L2): its real lists, its own
	# season first, no draft before it.
	var past := real and GameState.dataset != Datasets.DEFAULT
	if rebuild:
		active = [str(GameState.challenge.get("club", ""))]
	if later:
		# The clubs in this draft: Canberra's first list is still being built.
		active = _draft.clubs
	if later:
		_root.add_child(_header("Choose your club",
				"2027 to 2029 played  /  the %d National Draft, then %d" % [
					GameState.season_year, GameState.season_year + 1]))
		_root.add_child(UiKit.lbl(
				"Every club's own staff ran it from the real 2027 lists. Tasmania joined in 2028. Canberra are building their first list for 2030. Take any club from this draft. Canberra keep their new-club picks. Your first season is 2030.",
				UiKit.BODY, UiKit.MUTED))
	elif past:
		_root.add_child(_header("Choose your club",
				"Real %d lists  /  the %d season" % [GameDB.START_YEAR, GameDB.START_YEAR]))
		_root.add_child(UiKit.lbl(
				"Every club starts with its real %d list. You take over from the club's senior coach. He joins the coaches any club can hire." % GameDB.START_YEAR,
				UiKit.BODY, UiKit.MUTED))
	elif rebuild:
		_root.add_child(_header("Choose your rebuild",
				"Real 2027 lists  /  the 2027 season"))
		_root.add_child(UiKit.lbl(Challenge.choice_line(GameState), UiKit.BODY, UiKit.MUTED))
	elif real:
		_root.add_child(_header("Choose your club",
				"Real 2027 lists  /  the 2027 season"))
		_root.add_child(UiKit.lbl(
				"Every club starts with its real 2027 list: the 2026 National Draft is done, each draftee at the club that picked him. Those who retired or were delisted after 2026 are gone; the delisted are free agents. The 2027 pre-season starts next.",
				UiKit.BODY, UiKit.MUTED))
	else:
		_root.add_child(_header("Choose your club",
				"%d  /  A fresh start for all %d clubs" % [GameState.season_year, active.size()]))
		_root.add_child(UiKit.lbl(
				"One player pool. One salary cap. The whole league re-drafts in a random snake order."
				+ (" You take over from the club's senior coach. He joins the coaches any club can hire."
					if GameState.dataset != Datasets.DEFAULT else ""),
				UiKit.BODY, UiKit.MUTED))
	var grid := GridContainer.new()
	grid.name = "ClubGrid"
	grid.columns = _grid_columns()
	grid.add_theme_constant_override("h_separation", UiKit.Space.ROOM)
	grid.add_theme_constant_override("v_separation", UiKit.Space.ROOM)
	_root.add_child(UiKit.scroll(grid))
	var waits: Array = GameState.waiting_clubs()
	var waiting := GameState.waiting_club()
	var tiles: Array = active.duplicate()
	tiles.append_array(waits)
	for code in tiles:
		var b := UiKit.btn("", UiKit.NAME)
		b.name = "Choose_" + code
		b.custom_minimum_size = Vector2(0, 110)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var inner := MarginContainer.new()
		inner.set_anchors_preset(Control.PRESET_FULL_RECT)
		for edge in ["left", "right", "top", "bottom"]:
			inner.add_theme_constant_override("margin_" + edge, 12)
		b.add_child(inner)
		var v := UiKit.vbox(UiKit.Space.SNUG)
		inner.add_child(v)
		var row := UiKit.hbox(UiKit.GAP)
		v.add_child(row)
		row.add_child(UiKit.club_badge(code, 13, true))
		var first: Array = _draft.upcoming_picks(code, 1)
		var pick_text := "Pick %d" % int(first[0]) if not first.is_empty() else "No pick"
		if waits.has(code):
			pick_text = "From %d" % GameDB.enter_year(code)
		elif past:
			pick_text = ""
		var pick_label := UiKit.lbl(pick_text, UiKit.SMALL, UiKit.EMPH)
		pick_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pick_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(pick_label)
		v.add_child(UiKit.lbl(GameDB.club_name(code), UiKit.HEADING, UiKit.TEXT, true))
		v.add_child(UiKit.ellipsis(GameDB.ground_shown(str(GameDB.club(code).get("ground", ""))), UiKit.SMALL, UiKit.MUTED))
		_ignore_mouse(inner)
		if waits.has(code):
			b.pressed.connect(_open_wait_sheet.bind(code))
		else:
			b.pressed.connect(_on_club_chosen.bind(code))
		grid.add_child(b)
	if later:
		_root.add_child(UiKit.subtitle("Each card shows the club's first pick in the %d National Draft." % GameState.season_year))
	elif rebuild or past:
		pass
	elif real:
		_root.add_child(UiKit.subtitle("Each card shows the club's first pick in the 2026 National Draft." if waiting == ""
				else "Each card shows the club's first pick in the 2026 National Draft. %s join in %d." % [
					GameDB.club_name(waiting), GameDB.enter_year(waiting)]))
	else:
		_root.add_child(UiKit.subtitle("Every club drafts %d players. Each card shows the club's first pick." % _draft.target_size))



## Take a club that joins next season (director, 2026-11-09): the sheet says
## what it costs and gives, and nothing is played until its own button is pressed.
func _open_wait_sheet(code: String) -> void:
	var year := GameDB.enter_year(code)
	var name_ := GameDB.club_name(code)
	var box := UiKit.modal_box(self, 460.0, 0.0)
	var overlay: Control = box["overlay"]
	overlay.name = "WaitForClub"
	var v: VBoxContainer = box["body"]
	v.add_child(UiKit.heading("Start with %s in %d?" % [name_, year], UiKit.H1))
	var lines := WaitWords.lines(code)
	if Challenge.kind(GameState) == "rebuild":
		lines.append("Your Rebuild is %s, built from nothing. %s keep their three best." % [
				name_, GameDB.club_name(str(GameState.challenge.get("club", "")))])
	for line in lines:
		var l := UiKit.lbl(line, UiKit.BODY, UiKit.TEXT)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(l)
	var row := UiKit.hbox(UiKit.GAP)
	box["footer"].add_child(row)
	var back := UiKit.btn("Back", UiKit.NAME)
	back.name = "WaitBack"
	var go := UiKit.btn("Take %s" % name_, UiKit.NAME, true)
	go.name = "WaitGo"
	for b in [back, go]:
		(b as Control).custom_minimum_size = Vector2(0, 48)
		(b as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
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


## The club grid's columns for the width.
func _grid_columns() -> int:
	var w := _usable_size().x
	if w < 360.0:
		return 1
	if w < 760.0:
		return 2
	return 3 if w < 1060.0 else 4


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
		FirstVisitIntro.show_if_due.call_deferred(self, _intro_key())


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


## The header: the back button, title and subtitle, and the Combine button on
## the National Draft board.
func _header(title_text: String, sub: String) -> Control:
	var h := UiKit.hbox(UiKit.Space.ROOM)
	var back := UiKit.btn("‹", UiKit.GLYPH)
	back.name = "BackToMenu"
	back.custom_minimum_size = Vector2(44, 44)
	back.tooltip_text = "Back to the menu. The draft waits for you to come back."
	back.pressed.connect(back_to_menu)
	h.add_child(back)
	var v := UiKit.vbox(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	v.add_child(UiKit.heading(title_text, UiKit.H1 if _short else 30))
	if not _short:
		# Whole, never cut off: it wraps on a phone.
		var sub_l := UiKit.lbl(sub, UiKit.SECONDARY, UiKit.MUTED)
		sub_l.name = "DraftSubtitle"
		sub_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(sub_l)
	if _phase == "board" and _draft != null and _draft.intake_mode:
		h.add_child(_combine_button())
	return h


## The board's title bar: back, the draft's name (with its year where there is room for
## it) and, at the National Draft, the way into the Combine.
func _board_bar() -> HBoxContainer:
	var title := "National Draft" if _draft.intake_mode else "League draft"
	var dated := "%d %s" % [GameState.season_year, title]
	var room := _usable_size().x - 44.0 - (150.0 if _draft.intake_mode else 40.0) * UiKit.text_scale
	if UiKit.DISPLAY.get_string_size(dated, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(UiKit.H1)).x <= room:
		title = dated
	var bar := UiKit.top_bar(title, true, _combine_button() if _draft.intake_mode else null,
			func() -> bool:
				back_to_menu()
				return true)
	var back := bar.get_node("TopBarBack") as Button
	back.name = "BackToMenu"
	back.tooltip_text = "Back to the menu. The draft waits for you to come back."
	return bar


## The button that opens the Combine.
func _combine_button() -> Button:
	var b := UiKit.btn("Combine", UiKit.BODY)
	b.name = "CombineEntry"
	b.custom_minimum_size = Vector2(92, 44)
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
const STAGE_NARROW := 56.0
## The stage's height on a wide screen.
const STAGE_WIDE := 68.0
## PC: the guernsey leads the clock strip.
const STAGE_PC := 48.0
## The guernsey's square against the stage's height.
const GUERNSEY_SHARE := 0.96
## The holder of the guernsey on the stage.
var _hung: Control
## The club whose guernsey is on the stage.
var _hung_code := ""


## The stage's height for the layout.
func _stage_h() -> float:
	if _pc:
		return STAGE_PC
	return STAGE_WIDE if _wide else STAGE_NARROW


## The guernsey's size on the stage.
func _crest_size() -> float:
	return floor(_stage_h() * GUERNSEY_SHARE)


## The stage: your club's guernsey, taking no taps.
func _stage() -> Control:
	var h := UiKit.hbox(UiKit.GAP)
	h.name = "DraftStage"
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_hung = Control.new()
	_hung.name = "DraftGuernsey"
	_hung.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hung.custom_minimum_size = Vector2(round(_crest_size() * 0.82), _stage_h())
	h.add_child(_hung)
	_hung_code = ""
	_hang(_club)
	return h


## Show `code`'s guernsey on the stage.
func _hang(code: String) -> void:
	if not is_instance_valid(_hung) or code == "" or code == _hung_code:
		return
	_hung_code = code
	UiKit.clear(_hung)
	var s := _crest_size()
	var w := _hung.custom_minimum_size.x
	var crest := UiKit.club_marker(code, s + 2.0)
	crest.size = Vector2(s, s)
	crest.position = Vector2(round((w - s) / 2.0), _stage_h() - s)
	_hung.add_child(crest)


## A real-lists career's off-season, before the opening National Draft (row
## 199; director, 2026-11-15: "yes, should be the full off season"): trades
## and free agency are open, and close when the coach starts the draft (on a
## Legacy start, the season).
func _show_first_offseason() -> void:
	var legacy := GameDB.draftees.is_empty()
	_root.add_child(_header("The %d off-season" % GameState.season_year, GameDB.club_name(_club)))
	var v := UiKit.vbox(UiKit.Space.ROOM)
	v.name = "FirstOffseason"
	_root.add_child(v)
	# Free agency from 2012 (EraRules); a Legacy start before it has the trade period alone.
	var open_l := UiKit.lbl(("The trade period and free agency are open. Every club can trade players "
			+ "and picks, and sign free agents, the players delisted this year among them.") if EraRules.on("free_agency")
			else "The trade period is open. Every club can trade players and picks, and sign the players delisted this year.",
			UiKit.BODY, UiKit.TEXT, true)
	open_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(open_l)
	var close_text := "They close when the National Draft starts."
	if legacy:
		close_text = "They close when the %d season starts. There is no National Draft before it." \
				% GameState.season_year
	var close_l := UiKit.lbl(close_text, UiKit.SECONDARY, UiKit.MUTED)
	close_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(close_l)
	# Your challenge, said here too: free agency is where a Rebuild's rule bites.
	var rule := Challenge.stated_line(GameState) if Challenge.kind(GameState) in ["youth", "rebuild"] else ""
	if rule != "":
		var said := UiKit.lbl(rule, UiKit.SMALL, UiKit.EMPH)
		said.name = "ChallengeRule"
		said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(said)
	var trades := UiKit.btn("Trades & Contracts", UiKit.NAME)
	trades.name = "FirstOffseasonTrades"
	trades.custom_minimum_size = Vector2(0, 48)
	trades.pressed.connect(func() -> void: Router.go("offseason"))
	v.add_child(trades)
	var start_text := "Start the %d season" % GameState.season_year if legacy else "Start the draft"
	var start := UiKit.btn(start_text, UiKit.NAME, true)
	start.name = "FirstOffseasonStart"
	start.custom_minimum_size = Vector2(0, 48)
	start.pressed.connect(_end_first_offseason)
	v.add_child(start)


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
		FirstVisitIntro.show_if_due.call_deferred(self, _intro_key())


# ---------------------------------------------------------------------------
# Persistent summary and responsive workspace
# ---------------------------------------------------------------------------
## The board: the first off-season while it is open; else the title bar, the live
## board, the pages (Prospects, Picks, My list, Order) and the foot (its own layout
## on a PC).
func _show_board() -> void:
	_search_timer.stop()
	UiKit.clear(_root)
	if GameState.first_offseason == 1:
		_show_first_offseason()
		return
	_board = null
	_your_pick = null
	_recent_box = null
	_run_box = null
	_run_key = ""
	_board_club = ""
	_why_box = null
	_role_labels.clear()
	_role_buttons.clear()
	_need_labels.clear()
	_pc_side = null
	_pc_card = null
	_pc_latest = null
	_pc_reason = null
	_pc_dot = null
	if _pc:
		_show_board_pc()
		return
	if _short:
		_root.add_child(_compact_header())
	else:
		_root.add_child(_board_bar())
		_board = _live_board()
		_root.add_child(_board)
	_challenge_line(_root)
	if _short:
		# No board on a short landscape screen: the reason line sits under the header.
		_why_box = UiKit.vbox(0)
		_why_box.name = "RivalWhy"
		_why_box.visible = false
		_root.add_child(_why_box)

	_main_tabs = UiKit.hbox(0)
	_main_tabs.visible = not _wide
	_root.add_child(_main_tabs)
	var body := UiKit.hbox(UiKit.Space.PAD)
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
		_activity_panel.custom_minimum_size.x = clampf(UiKit.view_width(self) * 0.29, 276, 360)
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
# The PC layout (row 171, board A "one-line rows + his card"; director,
# 2026-11-26: "every sheet gets a wide layout", "No scrolling: split a screen
# into stages instead"). 1280 units wide: the pool, the card of the player you
# picked out and the pick log side by side. 960: the pool and the card, and
# the picks so far as a second stage across the whole width. Lists turn pages.
# ---------------------------------------------------------------------------
## The paged list the PC layout uses.
const PagedRows := preload("res://scripts/ui/PagedRows.gd")
## A PC pool row's height.
const PC_ROW := 26.0
## Narrower than this (in units) the PC layout splits into two stages.
const PC_SMALL_W := 1100.0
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
## The latest picks under the card on a small PC.
var _pc_latest: Container      # 960: the latest picks under the card
## The pool's Previous button.
var _pc_prev: Button
## The pool's Next button.
var _pc_next: Button
## The footer's second line: why a button waits, or what to do.
var _pc_reason: Label          # the footer's second line: why, or what to do
## The dot between the round and your next pick on the clock strip.
var _pc_dot: Label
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


## The PC board: header, clock strip, pool, card and activity side by side,
## and the footer.
func _show_board_pc() -> void:
	# A room grows to its contents and never shrinks back: the club chooser, and
	# the board's first layout before its text knows its width, leave it
	# thousands of units tall. The PC board fits the window, so the room snaps
	# back now and again on the frame after each refresh, once the layout has settled.
	_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_theme_constant_override("separation", 8)
	if _draft.intake_mode:
		_root.add_child(_pc_header("%d National Draft" % GameState.season_year,
				"Lowest on the ladder picks first."))
	else:
		_root.add_child(_pc_header("League draft", "%d  /  %d clubs  /  Snake draft" % [
				GameState.season_year, _draft.clubs.size()]))
	_board = _pc_clock()
	_root.add_child(_board)
	_why_box = UiKit.vbox(0)
	_why_box.name = "RivalWhy"
	_why_box.visible = false
	_root.add_child(_why_box)
	if _draft.intake_mode:
		var fam := UiKit.lbl(TeamFamiliarity.draft_line(), UiKit.SMALL, UiKit.TEXT)
		fam.name = "DraftFamiliarity"
		fam.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_root.add_child(fam)
	var rule := Challenge.stated_line(GameState) if Challenge.kind(GameState) in ["youth", "rebuild"] else ""
	if rule != "":
		var said := UiKit.lbl(rule, UiKit.SMALL, UiKit.EMPH)
		said.name = "ChallengeRule"
		said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_root.add_child(said)
	var body := UiKit.hbox(24)
	body.name = "DraftWorkspace"
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root.add_child(body)
	var left := UiKit.vbox(8)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(left)
	_main_tabs = UiKit.hbox(6)
	_main_tabs.visible = _pc_small
	left.add_child(_main_tabs)
	_pool_panel = _pc_pool()
	left.add_child(_pool_panel)
	_pc_side = UiKit.vbox(12)
	_pc_side.name = "DraftSide"
	_pc_side.custom_minimum_size.x = 330 if _pc_small else 400
	_pc_side.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_pc_side)
	_pc_card = UiKit.vbox(4)
	_pc_card.name = "DraftCard"
	_pc_side.add_child(_pc_card)
	_activity_panel = _build_activity()
	_activity_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_activity_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if _pc_small:
		left.add_child(_activity_panel)
		_pc_side.add_child(_pc_latest_box())
	else:
		_pc_side.add_child(_activity_panel)
	_root.add_child(_pc_footer())
	_refresh()
	_update_visibility()


## The PC header: back, title and subtitle, and the Combine button.
func _pc_header(title_text: String, sub: String) -> Control:
	var h := UiKit.hbox(12)
	var back := UiKit.btn("‹", UiKit.GLYPH)
	back.name = "BackToMenu"
	back.custom_minimum_size = Vector2(40, 40)
	back.tooltip_text = "Back to the menu. The draft waits for you to come back."
	back.pressed.connect(back_to_menu)
	h.add_child(back)
	var v := UiKit.vbox(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(v)
	v.add_child(UiKit.heading(title_text, UiKit.H1))
	var sub_l := UiKit.lbl(sub, UiKit.SMALL, UiKit.TEXT)
	sub_l.name = "DraftSubtitle"
	sub_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(sub_l)
	if _draft.intake_mode:
		var c := _combine_button()
		c.custom_minimum_size = Vector2(0, 40)
		_pad_sides(c, 20)
		h.add_child(c)
	return h


## The clock as one strip: the guernsey, "Pick 16: Melbourne", the round, your
## next pick and the prospects left. A click opens the picks so far.
func _pc_clock() -> PanelContainer:
	var p := PanelContainer.new()
	var sb := UiKit.style(UiKit.PANEL, 8, 4)
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	p.add_theme_stylebox_override("panel", sb)
	p.name = "LiveBoard"
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.tooltip_text = "Tap to see every club's selections."
	p.gui_input.connect(_on_board_input)
	var col := UiKit.vbox(2)
	p.add_child(col)
	var top := UiKit.hbox(10)
	top.name = "OnTheClock"
	col.add_child(top)
	top.add_child(_stage())
	_status = UiKit.line("", UiKit.BODY, UiKit.TEXT, true)
	_status.name = "DraftStatus"
	_status.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(_status)
	_round_info = UiKit.line("", UiKit.SMALL, UiKit.TEXT)
	_round_info.name = "ClockRound"
	_round_info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(_round_info)
	_pc_dot = UiKit.line("·", UiKit.SMALL, UiKit.MUTED)
	_pc_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(_pc_dot)
	_your_pick = UiKit.lbl("", UiKit.SMALL, UiKit.EMPH, true)
	_your_pick.name = "YourNextPick"
	_your_pick.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_your_pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_your_pick.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(_your_pick)
	_cap = UiKit.line("", UiKit.SMALL, UiKit.TEXT, true)
	_cap.name = "SalaryCap"
	_cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(_cap)
	_passed_line = UiKit.lbl("", UiKit.SMALL, UiKit.BAD, true)
	_passed_line.name = "YourPicksPassed"
	_passed_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_passed_line.visible = false
	col.add_child(_passed_line)
	_ignore_mouse(col)
	return p


## The PC pool: position filters, search and sort, paged rows and the pager.
func _pc_pool() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	panel.name = "DraftPool"
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var v := UiKit.vbox(6)
	panel.add_child(v)
	if not _pc_small:
		v.add_child(UiKit.heading("Draft pool", UiKit.H2))
	_pool_total = UiKit.line("", UiKit.FINE, UiKit.MUTED)
	_pool_total.visible = false
	v.add_child(_pool_total)
	v.add_child(_pc_filters())
	_refresh_role_tabs()
	var search_row := UiKit.hbox(8)
	v.add_child(search_row)
	_search_field = UiKit.search_field(_search)
	_search_field.name = "PlayerSearch"
	var col_w := _usable_size().x - 32.0 - (330.0 if _pc_small else 400.0) - 24.0
	_search_field.custom_minimum_size = Vector2(minf(320.0, col_w * 0.55), 32)
	_search_field.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	UiKit.set_font_size(_search_field, UiKit.BODY)
	for st in ["normal", "focus"]:
		var sb := UiKit.style(UiKit.INK, 8, 4, UiKit.MUTED if st == "focus" else UiKit.LINE)
		sb.content_margin_top = 4
		sb.content_margin_bottom = 4
		_search_field.add_theme_stylebox_override(st, sb)
	_search_field.text_changed.connect(func(text: String):
		_search = text
		_shown = PAGE_SIZE
		_search_timer.start())
	search_row.add_child(_search_field)
	var sort := _sort_picker()
	sort.custom_minimum_size = Vector2(170, 32)
	sort.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	search_row.add_child(sort)
	var rows := PagedRows.new()
	rows.name = "PlayerRows"
	rows.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rows.paged.connect(_pc_pool_paged)
	v.add_child(rows)
	_board_box = rows
	var pager := UiKit.hbox(8)
	pager.name = "PoolPager"
	pager.custom_minimum_size.y = 30
	v.add_child(pager)
	_board_info = UiKit.lbl("", UiKit.SMALL, UiKit.MUTED)
	_board_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_board_info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pager.add_child(_board_info)
	_pc_prev = _pc_link("‹ Previous")
	_pc_prev.name = "PoolPrev"
	_pc_prev.pressed.connect(func(): (_board_box as PagedRows).prev_page())
	pager.add_child(_pc_prev)
	_pc_next = _pc_link("Next ›")
	_pc_next.name = "PoolNext"
	_pc_next.pressed.connect(_pc_pool_next)
	pager.add_child(_pc_next)
	_board_scroll = null
	return panel


## All, then a button per position sized to its words: "DEF 12  light".
func _pc_filters() -> Control:
	var h := UiKit.hbox(6)
	h.name = "PositionFilters"
	_all_button = UiKit.btn("All", UiKit.SMALL)
	_all_button.name = "Filter_ALL"
	_all_button.custom_minimum_size = Vector2(44, 32)
	_all_button.tooltip_text = "Show every position."
	_all_button.pressed.connect(_set_role.bind(""))
	h.add_child(_all_button)
	for role in ROLES:
		var b := UiKit.btn("", UiKit.SMALL)
		b.name = "Position_" + role
		_role_buttons[role] = b
		b.custom_minimum_size = Vector2(0, 32)
		var inner := UiKit.hbox(8)
		inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		inner.alignment = BoxContainer.ALIGNMENT_CENTER
		b.add_child(inner)
		var count_label := UiKit.line("", UiKit.SMALL, UiKit.ROLE_COLOUR[role], true)
		count_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		inner.add_child(count_label)
		_role_labels[role] = count_label
		var need := UiKit.line("", UiKit.SMALL, UiKit.MUTED)
		need.name = "Need_" + role
		need.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		inner.add_child(need)
		_need_labels[role] = need
		b.tooltip_text = "Tap to show only %s; tap again for all." % str(UiKit.ROLE_LABEL[role]).to_lower()
		_ignore_mouse(inner)
		inner.minimum_size_changed.connect(func():
			b.custom_minimum_size.x = inner.get_combined_minimum_size().x + 24.0)
		b.pressed.connect(func(): _set_role("" if _role == role else role))
		h.add_child(b)
	return h


## What a pool row and the card say of him: age, the read of his OVR and POT
## (a range while your scouts only have a read), where from and his price.
func _pc_facts(p: Dictionary) -> Dictionary:
	var out := {"age": "", "ovr": "", "pot": "", "where": "", "price": "", "word": ""}
	if float(p.get("age", 0.0)) > 0.0:
		out["age"] = "%d yo" % int(p["age"])
	var ovr := ""
	var pot := ""
	if bool(p.get("projected", false)):
		var where := str(p.get("draft_team", p["club"]))
		if InternationalProspects.is_international(p):
			where = "%s, %s" % [where, str(p.get("draft_state", ""))]
		out["where"] = where
		if _draft.intake_mode:
			var scout := DraftScouting.projection(p, _club, _draft.seed, _draft.scouting_mult_for(_club))
			ovr = DraftScouting.range_text(scout["overall"])
			pot = DraftScouting.range_text(scout["potential"])
			out["word"] = "scouted"
		else:
			var proj_view := _draft.user_view(p)
			if bool(proj_view["scouted"]):
				ovr = DraftScouting.range_text(proj_view["overall"])
				pot = DraftScouting.range_text(proj_view["potential"])
			else:
				ovr = "%d" % int(Rating.ovr(p))
				pot = "%d" % int(p.get("potential", Rating.ovr(p)))
			out["word"] = "projected"
	else:
		out["where"] = GameDB.club_short(str(p["club"]))
		var view := _draft.user_view(p)
		if bool(view["scouted"]):
			ovr = DraftScouting.range_text(view["overall"])
			pot = DraftScouting.range_text(view["potential"])
		else:
			ovr = "%d" % int(Rating.ovr(p))
			pot = "%d" % int(p.get("potential", Rating.ovr(p)))
		out["price"] = Contracts.money(_draft.price(p))
	out["ovr"] = ovr + " OVR"
	out["pot"] = pot + " POT"
	return out


## A fixed-width cell in a PC row.
func _pc_cell(text: String, fs: int, colour: Color, bold: bool, w: float) -> Label:
	var l := UiKit.line(text, fs, colour, bold)
	l.custom_minimum_size.x = w
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l


## A pool row on one line (board A): role, name, age, OVR, POT and, at 1280,
## where from and his type, then his fit. A click puts him on the card; the
## card's button drafts him.
func _pc_player_row(p: Dictionary) -> Control:
	var id := str(p["id"])
	var row := PanelContainer.new()
	row.name = "Player_" + id
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_theme_stylebox_override("panel", _pc_row_style(id == _pc_sel))
	var inspect := Button.new()
	inspect.name = "Inspect_" + id
	inspect.flat = true
	inspect.focus_mode = Control.FOCUS_NONE
	inspect.mouse_filter = Control.MOUSE_FILTER_PASS
	inspect.custom_minimum_size.y = PC_ROW
	inspect.tooltip_text = GameDB.player_display_name(p)
	inspect.pressed.connect(_pc_pick_row.bind(id))
	row.add_child(inspect)
	var h := UiKit.hbox(0)
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inspect.add_child(h)
	var f := _pc_facts(p)
	var role := str(p["role"])
	h.add_child(_pc_cell(Ratings.role_tag(p), UiKit.SMALL, UiKit.ROLE_COLOUR.get(role, UiKit.TEXT), true, 62))
	var name_l := UiKit.ellipsis(GameDB.player_display_name(p), UiKit.BODY, UiKit.TEXT, true)
	name_l.custom_minimum_size.x = 138
	if not _pc_small:
		name_l.size_flags_horizontal = Control.SIZE_FILL
	name_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(name_l)
	h.add_child(_pc_cell(str(f["age"]), UiKit.SMALL, UiKit.TEXT, false, 44))
	h.add_child(_pc_cell(str(f["ovr"]), UiKit.SMALL, UiKit.TEXT, true, 74))
	h.add_child(_pc_cell(str(f["pot"]), UiKit.SMALL, UiKit.TEXT, false, 72))
	if not _pc_small:
		var kind: PackedStringArray = []
		if str(f["price"]) != "":
			kind.append(str(f["price"]))
		kind.append(str(f["where"]))
		if _tie_word(p) != "":
			kind.append(_tie_word(p))
		kind.append(PlayerProfile.player_type(_draft.scouted_copy(p)))
		var kind_l := UiKit.ellipsis(" · ".join(kind), UiKit.SMALL, UiKit.MUTED)
		kind_l.name = "Kind_" + id
		kind_l.custom_minimum_size.x = 120
		kind_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(kind_l)
		var fits := _fit_of(p)
		var push: Control
		if not fits.is_empty():
			var m: Dictionary = fits[0]
			push = _pc_cell(str(m["text"]), UiKit.SMALL, _fit_colour(), true, 200)
			push.name = "Fit_%s_%s" % [id, str(m["arch"])]
		else:
			push = Control.new()
			push.custom_minimum_size.x = 200
		h.add_child(push)
	var own := OwnProspect.tag(p)
	if own != "":
		var own_l := _pc_cell(own, UiKit.SMALL, UiKit.EMPH, true, 0)
		own_l.name = "Own_" + id
		h.add_child(own_l)
	_ignore_mouse(h)
	return row


## A PC pool row's style, chosen or not.
func _pc_row_style(selected: bool) -> StyleBoxFlat:
	if _pc_row_on == null:
		_pc_row_on = StyleBoxFlat.new()
		_pc_row_on.bg_color = UiKit.PANEL_ALT
		_pc_row_on.set_border_width_all(1)
		_pc_row_on.border_color = UiKit.TEXT
		_pc_row_on.set_corner_radius_all(3)
		_pc_row_off = StyleBoxFlat.new()
		_pc_row_off.bg_color = Color.TRANSPARENT
		_pc_row_off.border_width_bottom = 1
		_pc_row_off.border_color = UiKit.LINE
		for sb in [_pc_row_on, _pc_row_off]:
			sb.content_margin_left = 6
			sb.content_margin_right = 6
			sb.content_margin_top = 0
			sb.content_margin_bottom = 0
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


## The pool's page changed: its line ("Best scouted · 1-14 of 37"), the page
## buttons and the card.
func _pc_pool_paged() -> void:
	if not is_instance_valid(_board_box) or not is_instance_valid(_pc_next):
		return
	var box := _board_box as PagedRows
	_refresh_pool_info()
	var left := _pool_rows_n + _hidden_in_filter() - (box.first + box.shown)
	_pc_next.text = "Next %d ›" % mini(maxi(box.shown, 1), maxi(left, 0))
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


## The pool's page line: the position, search and sort, then the rows shown of all.
func _pc_page_words(n: int, sort_label: String) -> String:
	var lead := sort_label.left(1).to_upper() + sort_label.substr(1)
	if _search.strip_edges() != "":
		lead = "\"%s\"  ·  %s" % [_search.strip_edges(), lead]
	if not _role.is_empty():
		lead = "%s  ·  %s" % [_role, lead]
	var box := _board_box as PagedRows
	if n > 0 and box != null and box.shown > 0:
		return "%s  ·  %d-%d of %d" % [lead, box.first + 1, mini(box.first + box.shown, n), n]
	return lead


## His card: name, the facts that decide a pick, how he plays, his fit, and
## the button that drafts him.
func _pc_card_refresh() -> void:
	if not is_instance_valid(_pc_card):
		return
	UiKit.clear(_pc_card)
	var rule := ColorRect.new()
	rule.color = UiKit.LINE
	rule.custom_minimum_size.y = 1
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pc_card.add_child(rule)
	var p := _player_by_id(_pc_sel) if _pc_sel != "" else {}
	if p.is_empty():
		_pc_card.add_child(UiKit.lbl("No player selected.", UiKit.SMALL, UiKit.MUTED))
		return
	var id := str(p["id"])
	var name_l := UiKit.name_label(GameDB.player_display_name(p), UiKit.H1, UiKit.TEXT)
	name_l.name = "CardName"
	name_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pc_card.add_child(name_l)
	var f := _pc_facts(p)
	var line := UiKit.hbox(8)
	_pc_card.add_child(line)
	var role := str(p["role"])
	var role_l := UiKit.line(Ratings.role_tag(p), UiKit.SMALL, UiKit.ROLE_COLOUR.get(role, UiKit.TEXT), true)
	role_l.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	line.add_child(role_l)
	var bits: PackedStringArray = []
	if str(f["age"]) != "":
		bits.append(str(f["age"]))
	var word := str(f["word"])
	bits.append((word + " " if word != "" else "") + str(f["ovr"]))
	bits.append(str(f["pot"]))
	if str(f["price"]) != "":
		bits.append(str(f["price"]))
	if _draft.has(id):
		bits = ["Pick %d to %s" % [int(_draft.pick_details(id).get("pick", 0)),
				GameDB.club_short(_draft.drafted_by(id))]]
	var facts := UiKit.lbl(" · ".join(bits), UiKit.SMALL, UiKit.TEXT)
	facts.name = "CardFacts"
	facts.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	facts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(facts)
	var seen := _draft.scouted_copy(p)
	var kind: PackedStringArray = [str(f["where"]), PlayerProfile.player_type(seen)]
	if _tie_word(p) != "":
		kind.insert(1, _tie_word(p))
	kind.append_array(_kind_words(seen))
	var kind_l := UiKit.lbl(" · ".join(kind), UiKit.SMALL, UiKit.TEXT)
	kind_l.name = "CardKind"
	kind_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pc_card.add_child(kind_l)
	var like := PlaysLikeLine.make(p)
	if like != null:
		_pc_card.add_child(like)
	for m in _fit_of(p):
		var fit_l := UiKit.lbl(str(m["text"]), UiKit.SMALL, _fit_colour(), true)
		fit_l.name = "CardFit_" + str(m["arch"])
		fit_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_pc_card.add_child(fit_l)
	var own := OwnProspect.tag(p)
	if own != "":
		var own_l := UiKit.lbl(own, UiKit.SMALL, UiKit.EMPH, true)
		own_l.name = "Own_" + id
		_pc_card.add_child(own_l)
	var acts := UiKit.hbox(8)
	acts.name = "CardActions"
	_pc_card.add_child(UiKit.spacer(4))
	_pc_card.add_child(acts)
	var b := UiKit.btn("", UiKit.BODY)
	b.name = "Pick_" + id
	b.custom_minimum_size = Vector2(0, 40)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.set_meta("outline", b.get_theme_stylebox("normal"))
	b.pressed.connect(_on_pick.bind(p))
	acts.add_child(b)
	_set_pick_state(b, b, p)
	_pad_sides(b, 24)
	var push := Control.new()
	push.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	acts.add_child(push)
	var sheet := _pc_link("His sheet ›")
	sheet.name = "HisSheet"
	sheet.pressed.connect(_open_player.bind(id))
	acts.add_child(sheet)


## A text button: words only, no box.
func _pc_link(text: String) -> Button:
	var b := UiKit.btn(text, UiKit.BODY)
	b.flat = true
	b.add_theme_color_override("font_color", UiKit.TEXT)
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b


## `n` units either side of a button's words (board A: buttons sized to their words).
func _pad_sides(b: Button, n: float) -> void:
	for st in ["normal", "hover", "pressed", "disabled"]:
		var sb := b.get_theme_stylebox(st)
		if sb == null:
			continue
		sb = sb.duplicate()
		sb.content_margin_left = n
		sb.content_margin_right = n
		b.add_theme_stylebox_override(st, sb)


## A footer button sized to its words.
func _pc_act(text: String, node_name: String, call: Callable, primary := false) -> Button:
	var b := UiKit.btn(text, UiKit.BODY, primary)
	b.name = node_name
	b.custom_minimum_size = Vector2(0, 40)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(call)
	_pad_sides(b, 14 if _pc_small else 20)
	return b


## The footer: what you have signed and your next picks, the reason line
## under them, and the night's buttons, each sized to its words.
func _pc_footer() -> Control:
	var h := UiKit.hbox(8)
	h.name = "DraftFooter"
	var v := UiKit.vbox(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(v)
	_next_picks = UiKit.lbl("", UiKit.SMALL, UiKit.TEXT, true)
	_next_picks.name = "UpcomingPicks"
	_next_picks.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_next_picks)
	_pc_reason = UiKit.lbl("", UiKit.SMALL, UiKit.TEXT)
	_pc_reason.name = "UpcomingWhy"
	_pc_reason.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pc_reason.visible = false
	v.add_child(_pc_reason)
	_pick_me_btn = _pc_act("Pick for me", "PickForMe", _on_pick_for_me)
	h.add_child(_pick_me_btn)
	if _draft.intake_mode:
		_pass_btn = _pc_act("Pass", "PassPick", _on_pass)
		h.add_child(_pass_btn)
		_trade_btn = _pc_act("Trade picks", "TradePicks", _on_trade_picks)
		h.add_child(_trade_btn)
	_finish_btn = _pc_act("Finish draft" if _draft.intake_mode else "Start season", "StartSeason", _on_finish, true)
	UiKit.feel(_finish_btn, "end")     # the end of the draft: the siren
	h.add_child(_finish_btn)
	return h


## The footer's words on two lines: the first line and the next picks, then
## the rest (why a button waits, what to fix). The cap reads on one line.
func _pc_footer_words() -> void:
	if is_instance_valid(_cap):
		_cap.text = _cap.text.replace("\n", "  ·  ")
	if not is_instance_valid(_pc_reason):
		return
	var lines := _next_picks.text.split("\n")
	var head := lines[0]
	var rest := lines.slice(1)
	if not rest.is_empty() and (rest[0].begins_with("Our next pick") or rest[0].begins_with("Our picks")):
		head += "  ·  " + rest[0]
		rest = rest.slice(1)
	_next_picks.text = head
	_pc_reason.text = "\n".join(rest)
	_pc_reason.visible = not rest.is_empty()


## The tabs: at 960 the two stages ("Draft pool" / "The picks so far"); the
## log's own tabs (Picks, My list, Order) at both widths.
func _pc_tabs() -> void:
	if _pc_small:
		var pool := _pc_stage_btn("Draft pool", _tab == "pool")
		pool.name = "Tab_pool"
		pool.pressed.connect(_select_tab.bind("pool"))
		_main_tabs.add_child(pool)
		var picks := _pc_stage_btn("The picks so far", _tab != "pool")
		picks.name = "Tab_picks"
		picks.pressed.connect(func(): _select_tab(_side_tab))
		_main_tabs.add_child(picks)
	var called := _shown_picks() + _shown_passes()
	for item in [["picks", "Picks"], ["squad", "My list"], ["order", "Order"]]:
		var key: String = item[0]
		var label := str(item[1])
		if key == "picks" and called > 0:
			label += " (%d)" % called
		var side := UiKit.tab(label, _side_tab == key)
		side.name = "SideTab_" + key
		side.pressed.connect(_select_tab.bind(key))
		_side_tabs.add_child(side)


## A small PC's stage button, on or off.
func _pc_stage_btn(text: String, on: bool) -> Button:
	var b := UiKit.btn(text, UiKit.BODY)
	b.custom_minimum_size = Vector2(0, 36)
	var sb := UiKit.style(UiKit.PANEL_ALT if on else UiKit.INK, 20, 6, UiKit.TEXT if on else UiKit.LINE)
	if on:
		sb.set_border_width_all(2)
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	for st in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(st, sb)
	b.add_theme_color_override("font_color", UiKit.TEXT if on else UiKit.MUTED)
	b.add_theme_color_override("font_hover_color", UiKit.TEXT)
	return b


## A paged list for the PC layout (two columns on a small PC).
func _pc_rows_box(node_name: String, gap := 0.0) -> Container:
	var box := PagedRows.new()
	box.name = node_name
	box.gap = gap
	box.columns = 2 if _pc_small else 1
	box.col_gap = 32.0
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return box


## "‹ Newer picks" and "Older picks ›" under a paged list, each shown only
## when there is a page that way.
func _pc_pager(box: Container, prefix: String, more_text: String, back_text: String) -> Control:
	var h := UiKit.hbox(8)
	h.name = prefix + "Pager"
	h.custom_minimum_size.y = 30
	var back := _pc_link("‹ " + back_text)
	back.name = prefix + "Back"
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.pressed.connect(func(): (box as PagedRows).prev_page())
	h.add_child(back)
	var push := Control.new()
	push.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(push)
	var more := _pc_link(more_text + " ›")
	more.name = prefix + "More"
	more.pressed.connect(_pc_more.bind(box))
	h.add_child(more)
	back.visible = false
	more.visible = false
	var rows := box as PagedRows
	rows.paged.connect(func():
		var total := _history_total if box == _history_box else rows.total
		more.visible = total - rows.first - rows.shown > 0
		back.visible = rows.first > 0)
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


## A pick in the log on one line: number, club, name (or why it passed), and
## his position at the right. A click on a pick opens his sheet.
func _pc_log_row(entry: Dictionary, prefix := "History") -> Control:
	var code := str(entry["club"])
	var mine := code == _club
	var passed := entry.has("why")
	var no := int(entry["pick"])
	var row := PanelContainer.new()
	row.name = "%s%s_%d" % [prefix, "Pass" if passed else "Pick", no]
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	var sb := StyleBoxFlat.new()
	sb.bg_color = UiKit.PANEL_ALT if mine else Color.TRANSPARENT
	sb.border_width_bottom = 1
	sb.border_color = UiKit.LINE
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 0
	sb.content_margin_bottom = 0
	row.add_theme_stylebox_override("panel", sb)
	row.custom_minimum_size.y = PC_ROW
	var h := UiKit.hbox(8)
	if passed:
		row.add_child(h)
	else:
		var tap := Button.new()
		tap.name = "%sInspect_%d" % [prefix, no]
		tap.flat = true
		tap.focus_mode = Control.FOCUS_NONE
		tap.mouse_filter = Control.MOUSE_FILTER_PASS
		tap.custom_minimum_size.y = PC_ROW
		tap.pressed.connect(_open_player.bind(str(entry.get("player_id", ""))))
		row.add_child(tap)
		h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tap.add_child(h)
	h.add_child(_pc_cell("%d" % no, UiKit.SMALL, UiKit.EMPH if mine else UiKit.MUTED, false, 26))
	h.add_child(_pc_cell(code, UiKit.SMALL, UiKit.club_name_colour(UiKit.club_ink(code)), true, 36))
	if passed:
		var why := UiKit.ellipsis("passed: " + str(PASS_WHY.get(str(entry["why"]), "passed")),
				UiKit.SMALL, UiKit.EMPH if mine else UiKit.MUTED)
		why.name = "%sPassWhy_%d" % [prefix, no]
		why.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		why.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(why)
	else:
		var who := _entry_player_name(entry)
		if bool(entry.get("released", false)):
			who += "  ·  released"
		var name_l := UiKit.ellipsis(who, UiKit.BODY, UiKit.TEXT, true)
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(name_l)
		var role := str(entry.get("role", ""))
		var role_l := _pc_cell(role, UiKit.SMALL, UiKit.ROLE_COLOUR.get(role.split("/")[0], UiKit.MUTED), true, 0)
		role_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		h.add_child(role_l)
	_ignore_mouse(h)
	return row


## 960: the newest picks under the card, and the way to all of them.
func _pc_latest_box() -> Control:
	var v := UiKit.vbox(6)
	v.name = "LatestPicks"
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(UiKit.lbl("Latest picks", UiKit.BODY, UiKit.HEAD, true))
	var rows := _pc_rows_box("LatestRows")
	rows.columns = 1
	_pc_latest = rows
	v.add_child(rows)
	var all := _pc_link("All picks ›")
	all.name = "AllPicks"
	all.pressed.connect(_select_tab.bind("picks"))
	v.add_child(all)
	return v


## Fills the latest picks under the card, newest first.
func _pc_latest_refresh(upto: int) -> void:
	if not is_instance_valid(_pc_latest):
		return
	UiKit.clear(_pc_latest)
	var events := _night_events(upto, true).filter(func(e): return not e.has("buyer"))
	events.reverse()
	for e in events.slice(0, 8):
		_pc_latest.add_child(_pc_log_row(e, "Latest"))
	if events.is_empty():
		_pc_latest.add_child(UiKit.lbl("No picks yet.", UiKit.SMALL, UiKit.MUTED))


## The short screen's header: back, the status and round, the cap and the
## Combine button.
func _compact_header() -> Control:
	var h := UiKit.hbox(UiKit.Space.ROOM)
	var back := UiKit.btn("‹", UiKit.GLYPH)
	back.custom_minimum_size.x = 44
	back.pressed.connect(back_to_menu)
	h.add_child(back)
	var v := UiKit.vbox(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	_status = UiKit.lbl("", UiKit.NAME, UiKit.EMPH, true)
	_status.name = "DraftStatus"
	v.add_child(_status)
	_round_info = UiKit.lbl("", UiKit.SMALL, UiKit.MUTED)
	v.add_child(_round_info)
	var cap := _cap_lines()
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(cap)
	if _draft.intake_mode:
		h.add_child(_combine_button())
	return h


## The live board (P-15), on a tint of the colour of the club on the clock: its guernsey,
## "Pick 12: Fremantle" in its ink, the round, your next pick ("Your pick: 14, two away")
## and what is left; under them the run of coming picks, ours lit, and the last ones
## made. A tap opens the pick log (and finishes a replay).
func _live_board() -> PanelContainer:
	var p := PanelContainer.new()
	p.name = "LiveBoard"
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.tooltip_text = "Tap to see every club's selections."
	p.gui_input.connect(_on_board_input)
	_board = p
	_dress_board(_club)
	var col := UiKit.vbox(UiKit.Space.CLOSE)
	p.add_child(col)
	var top := UiKit.hbox(UiKit.Space.ROOM)
	top.name = "OnTheClock"
	col.add_child(top)
	top.add_child(_stage())
	top.add_child(_clock_words())
	col.add_child(_run_row())
	_recent_box = UiKit.hbox(UiKit.GAP)
	_recent_box.name = "RecentPicks"
	col.add_child(_recent_box)
	# Why a rival took or passed on a prospect you opened (P-18): on the board, in the
	# last picks' place, so it never takes the pool's room. Hidden while it has nothing to say.
	_why_box = UiKit.vbox(0)
	_why_box.name = "RivalWhy"
	_why_box.visible = false
	col.add_child(_why_box)
	_ignore_mouse(col)
	return p


## The words beside the guernsey on the live board: the pick on the clock and its round,
## your next pick and what is left, and a pick of yours that passed.
func _clock_words() -> VBoxContainer:
	var v := UiKit.vbox(UiKit.Space.SLIM)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var one := UiKit.hbox(UiKit.GAP)
	v.add_child(one)
	_status = UiKit.fit_line(PackedStringArray([""]), UiKit.SECTION_HEAD, UiKit.TEXT, true)
	_status.name = "DraftStatus"
	_status.add_theme_font_override("font", UiKit.DISPLAY)
	UiKit.shade(_status, UiKit.SECTION_HEAD)
	one.add_child(_status)
	_round_info = UiKit.line("", UiKit.SECONDARY, UiKit.MUTED)
	_round_info.name = "ClockRound"
	_round_info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	one.add_child(_round_info)
	var two := UiKit.hbox(UiKit.GAP)
	two.alignment = BoxContainer.ALIGNMENT_END
	v.add_child(two)
	_your_pick = UiKit.lbl("", UiKit.BODY, UiKit.TEXT, true)
	_your_pick.name = "YourNextPick"
	_your_pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	two.add_child(_your_pick)
	two.add_child(_cap_lines())
	_passed_line = UiKit.lbl("", UiKit.SECONDARY, UiKit.BAD, true)
	_passed_line.name = "YourPicksPassed"
	_passed_line.visible = false
	v.add_child(_passed_line)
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


## Dresses the live board in the colour of the club on the clock: its tint, and its ink
## down the edge.
func _dress_board(code: String) -> void:
	if not is_instance_valid(_board) or code == "" or code == _board_club:
		return
	_board_club = code
	var ground := _board_ground(code)
	_board.add_theme_stylebox_override("panel", UiKit.card_box(UiKit.club_ink(code, ground), UiKit.GAP, ground))


## The ground the live board has while `code` is on the clock.
func _board_ground(code: String) -> Color:
	return UiKit.tinted("card", UiKit.club_wash(code))


## The clock's words, longest first (the row takes the longest that fits), in `ink`.
func _say_status(words: PackedStringArray, ink: Color) -> void:
	_status.add_theme_color_override("font_color", ink)
	if _status is UiKit.FitLine:
		var line := _status as UiKit.FitLine
		line.choices = words
		line.tooltip_text = words[0]
		line.text = words[0]
		line._choose()
	else:
		_status.text = words[0]


## One coming pick's width in the run, and its guernsey's: the club's code is on the
## chest from 32 px.
const RUN_CELL := 36.0
## The guernsey's size in the run.
const RUN_CREST := 34.0


## The run of coming picks: a holder as wide as the board, filled by _fill_run, again when
## its width changes. The holder asks for no width of its own, so the board can shrink.
func _run_row() -> Control:
	var hold := Control.new()
	hold.name = "ComingPicks"
	hold.clip_contents = true
	hold.custom_minimum_size.y = RUN_CREST + ceilf(UiKit.px(UiKit.FINE) * 1.25) + 6.0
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
	hold.visible = clock_pick >= 0 and clock_pick < seq.size()
	if not hold.visible:
		return
	var fit := maxi(1, int((hold.size.x - 2.0) / (RUN_CELL + float(UiKit.Space.TIGHT))))
	var ours: Array = []
	if not _draft.passed_clubs.has(_club):
		for no in range(clock_pick + 1, seq.size() + 1):
			if str(seq[no - 1]) == _club:
				ours.append(no)
				if ours.size() == 2:
					break
	var far: Array = []
	var coming: Array = []
	for go in range(3):
		coming = range(clock_pick + 1, mini(clock_pick + fit - far.size(), seq.size()) + 1)
		var out := ours.filter(func(no): return not coming.has(no)) if fit > 4 else []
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


## One coming pick in the run: the club's guernsey over the pick's number. Ours stands in
## a well, over our colour, its number in bold.
func _run_cell(no: int) -> PanelContainer:
	var code := str(_draft.pick_sequence[no - 1])
	var ours := code == _club
	var p := PanelContainer.new()
	p.name = "RunPick_%d" % no
	p.custom_minimum_size.x = RUN_CELL
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := UiKit.style(UiKit.INK if ours else Color.TRANSPARENT, 0, 4)
	sb.set_border_width_all(0)
	sb.content_margin_top = UiKit.Space.SLIM
	sb.content_margin_bottom = UiKit.Space.HAIR
	sb.border_width_bottom = 3
	sb.border_color = UiKit.label_ink() if ours else Color.TRANSPARENT
	p.add_theme_stylebox_override("panel", sb)
	var v := UiKit.vbox(0)
	p.add_child(v)
	var crest := UiKit.club_marker(code, RUN_CREST)
	crest.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(crest)
	var n := UiKit.line(str(no), UiKit.FINE, UiKit.TEXT if ours else UiKit.MUTED, ours)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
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
	_all_button.custom_minimum_size = Vector2(46, FILTER_H)
	_all_button.tooltip_text = "Show every position."
	_all_button.pressed.connect(_set_role.bind(""))
	h.add_child(_all_button)
	for role in ROLES:
		var b := UiKit.btn("", UiKit.BODY)
		b.name = "Position_" + role
		_role_buttons[role] = b
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var v := UiKit.vbox(UiKit.Space.TUCK)
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		b.add_child(v)
		var count_label := UiKit.line("", UiKit.BODY, UiKit.ROLE_COLOUR[role], true)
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
			b.custom_minimum_size = Vector2(least.x + 8.0, maxf(FILTER_H, least.y + 8.0))
		v.minimum_size_changed.connect(fit)
		fit.call()
		b.pressed.connect(func(): _set_role("" if _role == role else role))
		h.add_child(b)
	return h


## The least a position filter is tall.
const FILTER_H := 48.0


## The foot: the pick's own buttons in one row (Pick for me, Pass, Trade picks), and,
## once the draft is over, the one that finishes it in their place. The line over them
## shows only when it has something to say: why a button waits, or what the list needs.
func _footer() -> Control:
	var col := UiKit.vbox(UiKit.Space.CLOSE)
	col.name = "DraftFooter"
	_next_picks = UiKit.lbl("", UiKit.BODY, UiKit.TEXT)
	_next_picks.name = "UpcomingPicks"
	_next_picks.visible = false
	col.add_child(_next_picks)
	# Plain buttons for your own pick; none is the recommended one.
	_acts = UiKit.hbox(UiKit.GAP)
	_acts.name = "PickActions"
	col.add_child(_acts)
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
	_finish_btn = UiKit.btn("Finish draft" if _draft.intake_mode else "Start season", UiKit.NAME, true)
	_finish_btn.name = "StartSeason"
	_finish_btn.custom_minimum_size = Vector2(0, 48)
	_finish_btn.pressed.connect(_on_finish)
	UiKit.feel(_finish_btn, "end")     # the end of the draft: the siren
	col.add_child(_finish_btn)
	return col


## One of the foot's plain buttons.
func _act_button(text: String, node_name: String, call: Callable) -> Button:
	var b := UiKit.btn(text, UiKit.BODY)
	b.name = node_name
	b.custom_minimum_size = Vector2(0, 48)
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


## Shows the panels and views for the tab and layout, refreshing any that
## missed a pick.
func _update_visibility() -> void:
	var active := _side_tab if _wide else _tab
	if _pc:
		# 960: two stages, the pool (with the card) or the picks so far across
		# the width. 1280: everything at once.
		var stage2 := _pc_small and _tab != "pool"
		_pool_panel.visible = not stage2
		_pc_side.visible = not stage2
		_activity_panel.visible = stage2 or not _pc_small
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


## Rebuilds the tab rows; the Picks tab carries its count.
func _refresh_tabs() -> void:
	UiKit.clear(_main_tabs)
	UiKit.clear(_side_tabs)
	if _pc:
		_pc_tabs()
		return
	for item in [["pool", "Prospects" if _draft.intake_mode else "Players"], ["picks", "Picks"],
			["squad", "My list"], ["order", "Order"]]:
		var key: String = item[0]
		var label := str(item[1])
		# Every pick called so far, passes included, so the count matches the log.
		var called := _shown_picks() + _shown_passes()
		if key == "picks" and called > 0:
			label += " (%d)" % called
		var b := UiKit.tab(label, _tab == key)
		b.name = "Tab_" + key
		b.pressed.connect(_select_tab.bind(key))
		_main_tabs.add_child(b)
		if key != "pool":
			var side := UiKit.tab(label, _side_tab == key)
			side.name = "SideTab_" + key
			side.pressed.connect(_select_tab.bind(key))
			_side_tabs.add_child(side)


# ---------------------------------------------------------------------------
# Draft pool. Short screens scroll the filters with the rows, rather than
# leaving only a few pixels for players below a fixed filter toolbar.
# ---------------------------------------------------------------------------
## The draft pool: its filters over its rows in a scroll, straight on the page on a
## phone, on a panel beside the picks.
func _build_pool() -> PanelContainer:
	var panel := UiKit.panel(UiKit.PANEL, UiKit.Space.ROOM)
	if not _wide:
		panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	panel.name = "DraftPool"
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	panel.add_child(v)
	var filters := _filters()
	_board_box = UiKit.vbox(UiKit.Space.TIGHT)
	_board_box.name = "PlayerRows"
	if _short:
		var content := UiKit.vbox(UiKit.Space.CLOSE)
		content.add_child(filters)
		content.add_child(_board_box)
		_board_scroll = UiKit.scroll(content)
		v.add_child(_board_scroll)
	else:
		v.add_child(filters)
		_board_scroll = UiKit.scroll(_board_box)
		v.add_child(_board_scroll)
	_board_scroll.name = "PoolScroll"
	return panel


## The pool's filters: a cell per position, then search and sort, then (while a filter or
## a search is on) what is listed and what our list has there.
func _filters() -> Control:
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	_pool_total = UiKit.line("", UiKit.FINE, UiKit.MUTED)
	_pool_total.visible = false
	v.add_child(_pool_total)
	v.add_child(_position_filters())
	_refresh_role_tabs()

	var search_row := UiKit.hbox(UiKit.Space.CLOSE)
	v.add_child(search_row)
	_search_field = UiKit.search_field(_search)
	_search_field.name = "PlayerSearch"
	_search_field.text_changed.connect(func(text: String):
		_search = text
		_shown = PAGE_SIZE
		_search_timer.start())
	search_row.add_child(_search_field)
	search_row.add_child(_sort_picker())
	_board_info = UiKit.lbl("", UiKit.SECONDARY, UiKit.MUTED)
	v.add_child(_board_info)
	return v


## The sort picker.
func _sort_picker() -> OptionButton:
	var sort_option := UiKit.option()
	sort_option.name = "SortPlayers"
	var sort_options := _sort_options()
	for i in range(sort_options.size()):
		sort_option.add_item(str(sort_options[i][1]))
		if str(sort_options[i][0]) == _sort:
			sort_option.select(i)
	sort_option.item_selected.connect(func(idx: int):
		_sort = str(sort_options[idx][0])
		_shown = PAGE_SIZE
		_refresh_board(true))
	return sort_option


## Restyles the position filters for the one chosen: raised, in its position's ink.
func _refresh_role_tabs() -> void:
	for key in [""] + ROLES:
		var b: Button = _all_button if key == "" else _role_buttons[key]
		var on: bool = _role == key
		UiKit.paint_choice(b, on, true)
		var tick := b.get_node_or_null("ChoiceTick") as Control
		if tick != null:
			tick.visible = false   # these cells are too narrow for a corner tick beside the words
		if on and key != "":
			var sb := b.get_theme_stylebox("normal").duplicate() as StyleBoxFlat
			sb.border_color = UiKit.ROLE_COLOUR[key]
			for state in ["normal", "hover", "pressed", "hover_pressed"]:
				b.add_theme_stylebox_override(state, sb)


## Filters the pool to a position ("" for all).
func _set_role(role: String) -> void:
	_role = role
	_shown = PAGE_SIZE
	_refresh_role_tabs()
	_refresh_board(true)


## His DNA and his other traits as the board's rows name them: "Contested Bull,
## dormant", "Hothead" (director 18 Dec 2026: the DNA replace the old Football DNA).
func _kind_words(p: Dictionary) -> PackedStringArray:
	var out: PackedStringArray = []
	for d in PlayerDNA.of(p):
		out.append(PlayerDNA.label(d))
	for t in PlayerDNA.other_traits(p):
		out.append(UiKit.trait_label(str(t)))
	return out


## The pool's players for the filters and sort.
func _board_rows(available := true) -> Array:
	return _draft.board(_role, "", _search.strip_edges(), _sort, available)


## The pool's filter line. A position chosen: how many are left there, what our list has,
## and the order ("31 MID left · we have 12, light 1 · best scouted"); a search: how many
## it found. With neither it holds the order alone and a phone hides it: the strip says how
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
		_board_info.text = _pc_page_words(n, sort_label)
		return
	var searching := _search.strip_edges() != ""
	_board_info.visible = _role != "" or searching
	if _role == "" and not searching:
		_board_info.text = sort_label.left(1).to_upper() + sort_label.substr(1)
		return
	var bits: PackedStringArray = ["%d %s%s" % [n, "" if _role == "" else _role + " ", "found" if searching else "left"]]
	if _role != "":
		var st: Dictionary = _draft.position_status()[_role]
		bits.append("we have %d, %s" % [int(st["count"]), Draft.need_word(st, _role)])
	bits.append(sort_label)
	_board_info.text = " · ".join(bits)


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
		_board_box.add_child(UiKit.lbl("Try another position or player name.", UiKit.SECONDARY, UiKit.MUTED))
		var reset := UiKit.btn("Clear filters", UiKit.SECONDARY)
		reset.pressed.connect(_clear_filters)
		_board_box.add_child(reset)
	elif shown < rows.size() and not _pc:
		var more := UiKit.btn("Show more  ·  %d of %d" % [shown, rows.size()], UiKit.SECONDARY)
		more.name = "MorePlayers"
		more.pressed.connect(func():
			_shown += PAGE_SIZE
			_refresh_board())
		_board_box.add_child(more)
	if _pc:
		# Pages, not a scroll: a new filter or sort starts at page one.
		if reset_scroll:
			(_board_box as PagedRows).to_start()
		(_board_box as PagedRows).repage()
		_pc_sync_sel()
	elif reset_scroll:
		_board_scroll.set_deferred("scroll_vertical", 0)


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


## A prospect on the board: his position's colour down the edge; his name, with a star when
## he is on your scouting list and "Suits us" when he fits how your coach plays; what kind
## of player he is, then his age and where he is from (a club's tie to him first); his OVR
## and POT on two plates, a range while your scouts only have a read; and the button that
## picks him, live on your turn. A tap anywhere else opens his sheet. On a PC the one-line row.
func _player_row(p: Dictionary) -> Control:
	if _pc:
		return _pc_player_row(p)
	var id := str(p["id"])
	var f := _facts_of(p)
	var ink := _role_ink(p)
	var row := PanelContainer.new()
	row.name = "Player_" + id
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	var face := UiKit.card_box(ink, 0)
	face.content_margin_right = UiKit.Space.CLOSE
	row.add_theme_stylebox_override("panel", face)
	var h := UiKit.hbox(0)
	row.add_child(h)
	# Tapping the player inspects him; only the button at the right drafts.
	var inspect := UiParts.RowButton.new()
	inspect.name = "Inspect_" + id
	inspect.focus_mode = Control.FOCUS_NONE
	inspect.dress(Color.TRANSPARENT, Color.TRANSPARENT, UiKit.GAP)
	inspect.inset(UiKit.GAP, UiKit.Space.CLOSE, UiKit.Space.TIGHT)
	inspect.least = ROW_LEAST
	inspect.row.add_theme_constant_override("separation", UiKit.GAP)
	inspect.tooltip_text = "Inspect %s" % GameDB.player_display_name(p)
	inspect.pressed.connect(_open_player.bind(id))
	h.add_child(inspect)
	var who := UiKit.vbox(0)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	inspect.row.add_child(who)
	who.add_child(_row_name(p))
	who.add_child(_row_kind(p, f, ink))
	who.add_child(_row_from(p, f))
	var plates := UiKit.hbox(UiKit.Space.TIGHT)
	plates.name = "Plates"
	plates.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	plates.add_child(_read_plate(str(f["ovr"]), "OVR"))
	plates.add_child(_read_plate(str(f["pot"]), "POT"))
	if _stacked_rows():
		plates.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		inspect.under(plates)
	else:
		inspect.row.add_child(plates)
	_ignore_mouse(who)
	_ignore_mouse(plates)
	var b := UiKit.btn("Pick", UiKit.BODY)
	b.name = "Pick_" + id
	b.custom_minimum_size = Vector2(50, 44)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(_on_pick.bind(p))
	row.set_meta("pick", b)
	h.add_child(b)
	_set_pick_state(row, b, p)
	return row


## The least a prospect's row is tall.
const ROW_LEAST := 60.0


## Whether a prospect's figures stand under his name: a phone at the largest text, where
## beside it they would leave the name no room.
func _stacked_rows() -> bool:
	return UiKit.text_scale > 1.15 and _usable_size().x < 600.0


## His position's ink.
func _role_ink(p: Dictionary) -> Color:
	return UiKit.ROLE_COLOUR.get(str(p["role"]).split("/")[0], UiKit.TEXT)


## The first line of a prospect's row: his name, then what your club has marked on him.
func _row_name(p: Dictionary) -> HBoxContainer:
	var h := UiKit.hbox(UiKit.Space.CLOSE)
	var name_l := UiKit.person_line(GameDB.player_display_name(p))
	name_l.name = "PlayerName"
	h.add_child(name_l)
	# Draft fit (row 127): he suits how your coach plays. How, with your scouts' read, is
	# on his sheet. Your club's colour: it is about your club.
	var fits := _fit_of(p)
	if not fits.is_empty():
		var fit := UiKit.line("Suits us", UiKit.SECONDARY, _fit_colour(), true)
		fit.name = "Fit_%s_%s" % [str(p["id"]), str(fits[0]["arch"])]
		fit.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		fit.tooltip_text = "\n".join(fits.map(func(m): return str(m["text"])))
		h.add_child(fit)
	if ScoutingList.has(GameState, str(p["id"])):
		h.add_child(Star.new())
	return h


## The second line of a prospect's row: what kind of player he is in his position's ink,
## and how tall (his age, in the League draft).
func _row_kind(p: Dictionary, f: Dictionary, ink: Color) -> HBoxContainer:
	var h := UiKit.hbox(UiKit.Space.CLOSE)
	var type_l := UiKit.line(str(f["type"]), UiKit.SECONDARY, ink, true)
	h.add_child(type_l)
	var rest := UiKit.facts_line(PackedStringArray([str(f["height"]) if _draft.intake_mode else str(f["age"])]),
			UiKit.SECONDARY, UiKit.TEXT)
	rest.name = "Kind_" + str(p["id"])
	h.add_child(rest)
	return h


## The third line of a prospect's row: the club with a tie to him, or that he is the one
## you made, or his price; then his age and where he is from. For a man already taken, who
## took him and when.
func _row_from(p: Dictionary, f: Dictionary) -> HBoxContainer:
	var id := str(p["id"])
	var h := UiKit.hbox(UiKit.Space.CLOSE)
	var bits: PackedStringArray = []
	var lead: Label = null
	if _draft.has(id):
		bits = ["Pick %d to %s" % [int(_draft.pick_details(id).get("pick", 0)),
				GameDB.club_short(_draft.drafted_by(id))]]
	else:
		var own := OwnProspect.tag(p)
		if own != "":
			lead = UiKit.line(own, UiKit.SECONDARY, UiKit.TEXT, true)
			lead.name = "Own_" + id
		elif _tie_word(p) != "":
			var tied := str((_draft.bid_ties[id] as Dictionary)["club"])
			lead = UiKit.line(_tie_word(p), UiKit.SECONDARY,
					UiKit.club_name_colour(UiKit.club_ink(tied, UiKit.PANEL_ALT)), true)
		elif str(f["price"]) != "":
			lead = UiKit.line(str(f["price"]), UiKit.SECONDARY, UiKit.TEXT, true)
		if not _draft.intake_mode and str(f["word"]) != "":
			bits.append(str(f["word"]))
		if _draft.intake_mode and str(f["age"]) != "":
			bits.append(str(f["age"]))
		bits.append(str(f["where"]))
	var choices := PackedStringArray()
	if lead != null:
		h.add_child(lead)
		bits.reverse()        # beside a lead there may be room for one fact: where he is from
	for n in range(bits.size(), 0, -1):
		choices.append(" · ".join(bits.slice(0, n)))
	if lead != null:
		choices.append("")    # or for none: his sheet has it
	h.add_child(UiKit.fit_line(choices, UiKit.SECONDARY, UiKit.MUTED))
	return h


## One read on its plate ("66-70" over "OVR"); lit from the rating that lights a player's.
func _read_plate(read: String, caption: String) -> PanelContainer:
	return UiKit.plate(read, caption, UiKit.lit_rating(float(read.split("-")[0])), UiKit.HEADING)


## The star of a prospect on your scouting list.
class Star extends Control:
	func _init() -> void:
		name = "Listed"
		custom_minimum_size = Vector2(16, 16)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		tooltip_text = "On your scouting list."

	func _draw() -> void:
		var points := PackedVector2Array()
		var mid := size / 2.0 + Vector2(0, 0.6)
		for i in range(10):
			var reach := 8.0 if i % 2 == 0 else 3.4
			points.append(mid + Vector2.UP.rotated(TAU * i / 10.0) * reach)
		draw_colored_polygon(points, UiKit.TEXT)


## What the board says of him, each fact in words: "age" ("18 yo"), "height" ("178 cm"),
## "type" ("Small defender", as your scouts read him), the read of his OVR and his POT
## ("66-70" while there is only a read, else the figure), "word" for whose read it is
## ("scouted", "projected", "" once it is known), "where" he is from, and his "price" in
## the League draft.
func _facts_of(p: Dictionary) -> Dictionary:
	var out := {"age": "", "height": "", "type": PlayerProfile.player_type(_draft.scouted_copy(p)),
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
## others pick or with the reason he cannot be yours, gone once he is taken or the draft is
## over. A row kept across a pick (_refresh_board) is brought up to date here; the rest of
## it does not change with a pick.
func _set_pick_state(row: Control, b: Button, p: Dictionary) -> void:
	var taken := _draft.has(str(p["id"]))
	var can_pick := _draft.can_pick_player(p)
	var text := "Pick"
	var reason := "Draft %s for %s" % [GameDB.player_display_name(p), Contracts.money(_draft.price(p))]
	if _draft.intake_mode:
		reason = "Select %s in the National Draft" % GameDB.player_display_name(p)
	if taken:
		reason = "Drafted by %s at pick %d" % [GameDB.club_name(_draft.drafted_by(str(p["id"]))),
				int(_draft.pick_details(str(p["id"])).get("pick", 0))]
	elif not _draft.is_user_turn():
		reason = "The draft is complete." if _draft.is_finished() else "Waiting for our next pick."
	elif not can_pick:
		reason = _draft.pick_block_reason(p)
		text = "Rucks" if reason.contains("rucks") else ("Full" if reason.contains("full") else ("Cap" if reason.contains("cap") else "No"))
	b.text = text
	b.disabled = not can_pick
	b.tooltip_text = reason
	b.visible = not taken and not _draft.is_finished()
	if bool(p.get("projected", false)) and _draft.intake_mode:
		var production := PlayerProfile.production(p)
		row.tooltip_text = "%s · %s\n%s\n%s" % [
				GameDB.player_display_name(p), str(p.get("draft_team", p["club"])),
				str(production.get("line", "")), reason]
	else:
		row.tooltip_text = "%s · %s\n%d games · %.1f disposals/game · %d goals\n%s" % [
			GameDB.player_display_name(p), GameDB.club_name(str(p["club"])), int(p["gm"]),
			float(p["di"]) / maxf(1.0, float(p["gm"])), int(p["gl"]), reason]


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
		_bid_if_due.call_deferred()   # a bid the replayed picks stopped at


## Whether the board is replaying rival picks.
func replaying() -> bool:
	return _shown_upto >= 0


## How many picks the board and the pick log show: all of them, or during a
## replay the ones it has reached.
func _shown_picks() -> int:
	var all: int = _draft.pick_history.size()
	return all if _shown_upto < 0 else mini(_shown_upto, all)


## The live board, the pick log and its tab, as far as the replay has reached.
func _refresh_shown(settle := false) -> void:
	_refresh_live(settle)
	if is_instance_valid(_main_tabs):
		_refresh_tabs()
	if is_instance_valid(_history_box) and _history_box.is_visible_in_tree():
		_refresh_history()
	_refresh_pool_info()
	_refresh_why()


## Ends the replay and shows every pick.
func _finish_replay() -> void:
	if is_instance_valid(_replay_timer):
		_replay_timer.stop()
	if _shown_upto >= 0:
		_shown_upto = -1
		_refresh_shown()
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


## The stage beat: the new man on the award stage in your club's guernsey, the
## pick read out in words and the recruiter's one line. Over the pool (PC:
## beside the pick log; phone: under the board). A tap ends it.
func _show_beat(entry: Dictionary) -> void:
	var p := _player_by_id(str(entry.get("player_id", "")))
	if p.is_empty() or not is_instance_valid(_pool_panel):
		_end_beat()
		return
	# PC: over the pool, beside the pick log. Phone: the whole workspace under
	# the board, tabs included.
	var area := _pool_panel.get_global_rect()
	if not _wide:
		area = (_pool_panel.get_parent() as Control).get_global_rect()
		if is_instance_valid(_main_tabs) and _main_tabs.is_visible_in_tree():
			area = area.merge(_main_tabs.get_global_rect())
	var stage := Button.new()
	stage.name = "DraftNightStage"
	stage.flat = true
	stage.focus_mode = Control.FOCUS_NONE
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		stage.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	stage.tooltip_text = "Tap to carry on."
	stage.position = area.position - get_global_rect().position
	stage.size = area.size
	stage.set_meta("announcement", DraftNight.announcement(int(entry["pick"]), _club, p))
	stage.set_meta("recruiter", DraftNight.recruiter_line(p, _club))
	add_child(stage)
	_beat = stage
	# While his name is read, Pick for me and Pass wait (disabled look, no tap).
	_hold_pick_buttons(true)
	if is_instance_valid(_recent_box):
		_recent_box.visible = _recent_wanted()
	var panel := UiKit.panel(UiKit.BG, 0)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage.add_child(panel)
	var v := UiKit.vbox(0)
	panel.add_child(v)
	if GameState.vignettes_on():
		var scene := AwardWinnerVignette.new()
		scene.name = "DraftNightVignette"
		scene.medal = false
		scene.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scene.custom_minimum_size = Vector2(0, 160)
		v.add_child(scene)
		scene.setup_winner(_club, 0, str(p.get("id", "")))
	var words := MarginContainer.new()
	for edge in ["left", "right"]:
		words.add_theme_constant_override("margin_" + edge, 14)
	words.add_theme_constant_override("margin_top", UiKit.Space.ROOM)
	words.add_theme_constant_override("margin_bottom", UiKit.Space.PAD)
	if not GameState.vignettes_on():
		words.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(words)
	var say := UiKit.vbox(UiKit.Space.THIN)
	say.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_child(say)
	# The pick in the club's ink, his name big, where from and what he plays,
	# then the recruiter's line in his own words.
	var pick_l := _beat_line(DraftNight.clock_line(int(entry["pick"]), _club),
			UiKit.HEADING, UiKit.club_name_colour(UiKit.club_ink(_club)), true)
	pick_l.name = "BeatPick"
	say.add_child(pick_l)
	var name_l := _beat_line(GameDB.player_display_name(p), UiKit.TITLE, UiKit.TEXT, true)
	name_l.name = "BeatName"
	name_l.add_theme_font_override("font", UiKit.DISPLAY)
	say.add_child(name_l)
	var from := DraftNight.from_words(p)
	var where_l := _beat_line(((from + ", ") if from != "" else "") + DraftNight.position_words(p),
			UiKit.BODY, UiKit.TEXT)
	where_l.name = "BeatFrom"
	say.add_child(where_l)
	var rec := _beat_line("Recruiting note: %s" % DraftNight.recruiter_line(p, _club), UiKit.BODY, UiKit.TEXT)
	rec.name = "BeatRecruiter"
	say.add_child(rec)
	_ignore_mouse(panel)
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


## Pick for me and Pass held while the stage plays; released to their own
## state (_refresh_status) when it ends.
func _hold_pick_buttons(hold: bool) -> void:
	if hold:
		for b in [_pick_me_btn, _pass_btn]:
			if is_instance_valid(b):
				b.disabled = true
	elif is_instance_valid(_status):
		_refresh_status()


## A centred, wrapping line on the stage.
func _beat_line(text: String, fs: int, colour: Color, bold := false) -> Label:
	var l := UiKit.lbl(text, fs, colour, bold)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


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
## rival picks after it; Pick for me and Pass come back.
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
	if FirstVisitIntro.close_open(self):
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


## Opens the bid sheet when a bid waits for us, or says the bids that
## touched us, once the night's stage and replay are done.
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
	var lines: Array = []
	for i in range(_bids_said, _draft.bids.size()):
		var b: Dictionary = _draft.bids[i]
		if _club in [str(b["club"]), str(b["bidder"])]:
			lines.append(_draft.bid_line(b, GameDB.player_display_name))
			if str(b["bidder"]) == _club and bool(b.get("matched", false)):
				lines.append("Our pick moves to %d." % (int(b["pick"]) + 1))
	_bids_said = _draft.bids.size()
	if lines.is_empty():
		return
	var box := UiKit.modal_box(self, 520.0, 0.0)
	_bid_box = box["overlay"]
	_bid_box.name = "DraftBidNews"
	var v: VBoxContainer = box["body"]
	v.add_child(UiKit.sheet_title("A bid"))
	for line in lines:
		var l := UiKit.lbl(str(line), UiKit.SECONDARY, UiKit.TEXT)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(l)
	var ok := UiKit.btn("Back to the draft", UiKit.BODY)
	ok.name = "BidNewsDone"
	ok.custom_minimum_size.y = 48
	var overlay := _bid_box
	ok.pressed.connect(func():
		overlay.queue_free()
		_bid_box = null)
	(box["footer"] as VBoxContainer).add_child(ok)


## The bid on our prospect: who bid, at what pick, what matching costs in
## points and picks, and what letting him go means.
func _show_bid() -> void:
	var b: Dictionary = _draft.pending_bid
	var p := _player_by_id(str(b["id"]))
	var plan := _draft.match_plan(_club, p, int(b["pick"]) - 1)
	var box := UiKit.modal_box(self, 520.0, 0.0)
	_bid_box = box["overlay"]
	_bid_box.name = "DraftBid"
	var v: VBoxContainer = box["body"]
	var bidder := GameDB.club_name(str(b["bidder"]))
	var who := GameDB.player_display_name(p)
	var title := UiKit.sheet_title("%s bid on %s" % [bidder, who])
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(title)
	for line in _bid_lines(b, p, plan):
		var l := UiKit.lbl(str(line), UiKit.SECONDARY, UiKit.TEXT)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(l)
	var footer: VBoxContainer = box["footer"]
	var look := UiKit.btn("His sheet", UiKit.BODY)
	look.name = "BidSheet"
	look.custom_minimum_size.y = 48
	look.pressed.connect(_open_player.bind(str(b["id"])))
	footer.add_child(look)
	# Neither answer is the primary button: the choice is ours.
	var row := UiKit.hbox(UiKit.GAP)
	footer.add_child(row)
	var go := UiKit.btn("Let him go", UiKit.BODY)
	go.name = "BidLetGo"
	go.custom_minimum_size.y = 48
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go.pressed.connect(_answer_bid.bind(false))
	row.add_child(go)
	var match_btn := UiKit.btn("Match", UiKit.BODY)
	match_btn.name = "BidMatch"
	match_btn.custom_minimum_size.y = 48
	match_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	match_btn.pressed.connect(_answer_bid.bind(true))
	row.add_child(match_btn)


## The bid sheet's facts, a line each.
func _bid_lines(b: Dictionary, p: Dictionary, plan: Dictionary) -> Array:
	var out: Array = []
	var pick := int(b["pick"])
	if str(b["kind"]) == "FS":
		var father := ""
		for f in p.get("family", []):
			if str(f.get("relation", "")) == "son of":
				father = GameDB.player_display_name_by_id(str(f.get("id", "")), "")
		out.append("Our father-son: son of %s." % father if father != "" else "Our father-son.")
	else:
		out.append("From our Next Generation Academy.")
	var pts := DraftPoints.points(pick)
	out.append("Their bid: pick %d, worth %s points." % [pick, Draft._thousands(pts)])
	var price := int(plan["price"])
	var finish := int(_draft.ladder_pos.get(_club, 0))
	if price > pts:
		out.append("We finished %s: we pay %d%% more, %s points." % [
				GameState.ordinal(finish), roundi(100.0 * (price - pts) / pts), Draft._thousands(price)])
	elif price < pts:
		out.append("We finished %s: we pay 10%% less, %s points." % [
				GameState.ordinal(finish), Draft._thousands(price)])
	var pays: Array = plan["pays"]
	if pays.is_empty():
		out.append("We hold no later pick to pay with.")
	else:
		var got := 0
		for n in pays:
			got += DraftPoints.points(int(n))
		out.append("Matching uses %s %s (%s points)." % ["pick" if pays.size() == 1 else "picks",
				Draft.picks_words(pays), Draft._thousands(got)])
	if int(plan["short"]) > 0:
		out.append("%s points short: off our first pick next year." % Draft._thousands(int(plan["short"])))
	elif int(plan["change"]) > 0:
		out.append("Pick %d keeps %s points: now pick %d." % [
				int(pays[-1]), Draft._thousands(int(plan["change"])), _draft.change_pick_spot(plan, pick - 1)])
	out.append("Let him go: %s takes him at pick %d." % [GameDB.club_name(str(b["bidder"])), pick])
	return out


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


## Before the National Draft: what the list does well, where it is short,
## and a few prospects recruiting liked - a starting point, not an answer.
func _show_meeting() -> void:
	var notes := RecruitMeeting.notes(_draft, GameState.my_list, GameState.list_profile(), GameState.club_plan)
	var box := UiKit.modal_box(self, 520.0, 0.0)
	var overlay: Control = box["overlay"]
	overlay.name = "DraftMeeting"
	_meeting = overlay
	var v: VBoxContainer = box["body"]
	v.add_child(UiKit.sheet_title("Before the draft"))
	if not (notes["list"] as Array).is_empty():
		v.add_child(UiKit.subhead("Our list"))
		for line in notes["list"]:
			var l := UiKit.lbl(str(line), UiKit.SECONDARY, UiKit.TEXT)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			v.add_child(l)
	if not (notes["names"] as Array).is_empty():
		v.add_child(UiKit.spacer(UiKit.Space.TIGHT))
		v.add_child(UiKit.subhead("Recruiting liked"))
		for row in notes["names"]:
			var id := str(row["id"])
			var b := UiKit.btn(str(row["line"]), UiKit.SECONDARY)
			b.name = "MeetingName_" + id
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			b.custom_minimum_size.y = 44
			b.pressed.connect(func():
				overlay.queue_free()
				_open_player(id))
			v.add_child(b)
	var go := UiKit.btn("To the draft", UiKit.BODY, true)
	go.name = "MeetingDone"
	go.custom_minimum_size.y = 48
	# The panel meets first; the draft's own tip follows it, once.
	go.pressed.connect(func():
		overlay.queue_free()
		FirstVisitIntro.show_if_due.call_deferred(self, _intro_key()))
	var day := UiKit.btn("See the Combine", UiKit.BODY)
	day.name = "MeetingCombine"
	day.custom_minimum_size.y = 48
	day.pressed.connect(_open_combine)
	(box["footer"] as VBoxContainer).add_child(day)
	(box["footer"] as VBoxContainer).add_child(go)


## Closes the player sheet.
func _close_player() -> void:
	if is_instance_valid(_detail):
		_detail.queue_free()
	_detail = null
	_detail_id = ""
	_detail_all = false


## Opens a player's sheet: who he is, your read of him, his type, traits and
## fit, the Combine, his production, the full ratings, and the button that
## drafts him.
func _open_player(id: String) -> void:
	var p := _player_by_id(id)
	if p.is_empty():
		return
	var keep_all := _detail_all and id == _detail_id
	_close_player()
	_detail_id = id
	if not _draft.has(id):
		_draft.wanted()[id] = true  # he's on your mind: a rival passing on him says why
	_detail_all = keep_all
	var box := UiKit.modal_box(self, 560.0, 0.0)
	_detail = box["overlay"]
	_detail.name = "PlayerDetail"
	_bid_after_close(_detail)
	var v: VBoxContainer = box["body"]
	var projected := bool(p.get("projected", false))
	var scouted := projected and _draft.intake_mode
	# Your club's read: a range for anyone you have not drafted (League Draft
	# players too), exact once he is yours.
	var view := _draft.user_view(p)
	var read := bool(view["scouted"])
	# Everything below the read (type, strengths, traits, full ratings) is as
	# your scouts see him (row T1.R26 L1, director 2026-11-10).
	var seen := _draft.scouted_copy(p)

	# Who he is.
	var name_l := UiKit.person_title(GameDB.player_display_name(p))
	name_l.name = "DetailName"
	name_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(name_l)
	var who: PackedStringArray = [Ratings.role_tag(p)]
	if float(p.get("age", 0.0)) > 0.0:
		who.append("%d yo" % int(p["age"]))
	if float(p.get("height_cm", 0.0)) > 0.0 and not projected:
		who.append("%d cm" % int(p["height_cm"]))
	if not projected:
		who.append(GameDB.club_name(str(p["club"])))
	v.add_child(UiKit.lbl("  ·  ".join(who), UiKit.SECONDARY, UiKit.MUTED))
	var like := PlaysLikeLine.make(p)
	if like != null:
		like.name = "DetailPlaysLike"
		v.add_child(like)
	var ped := PlayerProfile.pedigree(p)
	if ped != "":
		var pl := UiKit.lbl(ped, UiKit.SECONDARY, UiKit.MUTED)
		pl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(pl)
	var intl_note := InternationalProspects.note(p)
	if intl_note != "":
		var il := UiKit.lbl(intl_note, UiKit.SECONDARY, UiKit.MUTED)
		il.name = "DetailInternational"
		il.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(il)
	var family := FamilyLine.make(p, self)
	if family != null:
		v.add_child(family)
	var status := _draft_status(p)
	var st := UiKit.lbl(status[0], UiKit.SECONDARY, status[1])
	st.name = "DetailStatus"
	st.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(st)

	# How good, and how much room. National Draft prospects stay inside the
	# club's scouting view rather than revealing hidden true ratings.
	var nums := UiKit.hbox(UiKit.SECTION)
	v.add_child(nums)
	if read:
		nums.add_child(_big_range(view["overall"], "Projected OVR" if projected else "OVR", "DetailOVR"))
		nums.add_child(_big_range(view["potential"], "POT", "DetailPOT"))
	else:
		nums.add_child(_big_number(int(Rating.ovr(p)), "Projected OVR" if projected else "OVR", "DetailOVR"))
		nums.add_child(_big_number(int(p.get("potential", Rating.ovr(p))), "POT", "DetailPOT"))
	var room := UiKit.lbl("Scouting estimate" if read else GameState.development_state(p), UiKit.SECONDARY,
			UiKit.MUTED if read else UiKit.TEXT)
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	room.size_flags_vertical = Control.SIZE_SHRINK_END
	room.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nums.add_child(room)
	# His price rides on the Draft button; the intake has none worth a line.

	# What kind of footballer: type, then what he is picked for. Flat, no box.
	v.add_child(UiKit.spacer(UiKit.Space.TIGHT))
	var kv := UiKit.vbox(UiKit.Space.THIN)
	v.add_child(kv)
	var type_l := UiKit.lbl(Roles.label(seen), UiKit.HEADING, UiKit.TEXT, true)
	type_l.name = "DetailType"
	kv.add_child(type_l)
	PlayerSheet.top_attributes_block(kv, seen, scouted, 14, UiKit.SECONDARY)
	var dna := UiKit.dna_block(seen, UiKit.SECONDARY, UiKit.SECONDARY)
	if dna.get_child_count() > 0:
		kv.add_child(UiKit.spacer(UiKit.Space.TIGHT))
		kv.add_child(dna)
	var traits: Array = PlayerDNA.other_traits(seen)
	if not traits.is_empty():
		kv.add_child(UiKit.spacer(UiKit.Space.TIGHT))
		for t in traits:
			var tl := UiKit.lbl("%s. %s" % [UiKit.trait_label(str(t)), Traits.scout(str(t))], UiKit.SMALL,
					UiKit.BAD if Traits.is_bad(str(t)) else UiKit.TEXT)
			tl.name = "Trait_" + str(t)
			tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			if TraitLink.known(str(t)):
				TraitLink.tappable(tl, str(t))
			kv.add_child(tl)

	# Draft fit (row 127): how he suits your coach's game.
	var fits := _fit_of(p)
	if not fits.is_empty():
		kv.add_child(UiKit.spacer(UiKit.Space.TIGHT))
		for m in fits:
			var fl := UiKit.lbl(str(m["text"]), UiKit.SECONDARY, _fit_colour(), true)
			fl.name = "DetailFit_" + str(m["arch"])
			fl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			kv.add_child(fl)

	# The Combine: his results on the day (measured, the same for every club),
	# then the scouts' read of what they say about his football.
	if _draft.intake_mode and bool(p.get("projected", false)):
		v.add_child(UiKit.spacer(UiKit.Space.TIGHT))
		var tested_head := UiKit.lbl("Combine testing", UiKit.SECONDARY, UiKit.MUTED, true)
		tested_head.name = "CombineTesting"
		v.add_child(tested_head)
		if not Combine.tested(p, _draft.seed):
			var missed := UiKit.lbl("He missed testing this year.", UiKit.SECONDARY, UiKit.MUTED)
			missed.name = "Tested_none"
			v.add_child(missed)
		for t in (Combine.TESTS if Combine.tested(p, _draft.seed) else []):
			var key := str(t[0])
			var r := Combine.result(p, key, _draft.seed)
			var tr := UiKit.hbox(UiKit.GAP)
			tr.name = "Tested_" + key
			var tn := UiKit.lbl(str(t[1]), UiKit.SECONDARY, UiKit.TEXT)
			tn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tr.add_child(tn)
			var stand := Combine.standing(key, r, Combine.field(_draft.pool, key, _draft.seed))
			if stand != "":
				tr.add_child(UiKit.line(stand, UiKit.SMALL, UiKit.MUTED))
			tr.add_child(UiKit.line(Combine.text(key, r), UiKit.SECONDARY, UiKit.TEXT if r >= 0.0 else UiKit.MUTED, r >= 0.0))
			v.add_child(tr)
	# Seen in your pre-season match: what he did that day.
	var seen_line := PreSeason.seen_line(p, _club)
	if seen_line != "":
		v.add_child(UiKit.spacer(UiKit.Space.TIGHT))
		var seen_lbl := UiKit.lbl(seen_line, UiKit.SECONDARY, UiKit.TEXT, true)
		seen_lbl.name = "SeenPreSeason"
		seen_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(seen_lbl)
	if scouted:
		v.add_child(UiKit.spacer(UiKit.Space.TIGHT))
		var combine_head := UiKit.lbl("What the scouts saw", UiKit.SECONDARY, UiKit.MUTED, true)
		combine_head.name = "CombineHeading"
		v.add_child(combine_head)
		for result in DraftScouting.combine_lines(p, _club, _draft.seed,
				_draft.scouting_mult_for(_club)):
			var cr := UiKit.hbox(UiKit.GAP)
			cr.name = "Combine_" + str(result["label"]).replace(" ", "_").replace("/", "_")
			var cl := UiKit.lbl(str(result["label"]), UiKit.SECONDARY, UiKit.TEXT)
			cl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cr.add_child(cl)
			cr.add_child(UiKit.line(str(result["grade"]), UiKit.SECONDARY, UiKit.MUTED))
			v.add_child(cr)
		var combine_note := UiKit.lbl("Testing is one part of our scouts' read. Junior football still counts.", UiKit.SMALL, UiKit.MUTED)
		combine_note.name = "CombineNote"
		combine_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(combine_note)

	# What he has done.
	var prod := PlayerProfile.production(p)
	v.add_child(UiKit.spacer(UiKit.Space.TIGHT))
	v.add_child(UiKit.lbl(str(prod["title"]), UiKit.SECONDARY, UiKit.MUTED))
	var pl2 := UiKit.lbl(str(prod["line"]) if str(prod["line"]) != "" else "No stats on record.",
			UiKit.SECONDARY, UiKit.TEXT if str(prod["line"]) != "" else UiKit.MUTED)
	pl2.name = "DetailProduction"
	pl2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(pl2)
	if projected:
		var tie := str(p.get("tied_club", ""))
		var bid_tie: Dictionary = _draft.bid_ties.get(str(p["id"]), {})
		if not bid_tie.is_empty():
			# Open to bids: the rule in a line (Bible rule 34).
			var tie_club := GameDB.club_name(str(bid_tie["club"]))
			var tl := UiKit.lbl("%s tie to %s. Any club may bid; %s may match." % [
					_tie_kind(str(bid_tie["kind"])), tie_club, tie_club], UiKit.SMALL, UiKit.TEXT)
			tl.name = "DetailTie"
			tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			v.add_child(tl)
		elif tie != "":
			v.add_child(UiKit.lbl("%s tie to %s" % [_tie_kind(str(p.get("tied_type", ""))), GameDB.club_name(tie)], UiKit.SMALL, UiKit.TEXT))
		var note := str(p.get("note", ""))
		if note != "":
			var nl := UiKit.lbl(note, UiKit.SECONDARY, UiKit.MUTED)
			nl.name = "DetailNote"
			nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			v.add_child(nl)

	# Established players can expose their exact sheet. A draft prospect cannot:
	# funding changes uncertainty only if hidden ratings remain hidden.
	if not scouted:
		var all := UiKit.btn("Hide full ratings" if _detail_all else "Full ratings", UiKit.SECONDARY)
		all.name = "DetailAllRatings"
		all.custom_minimum_size = Vector2(0, 44)
		all.pressed.connect(func():
			_detail_all = not _detail_all
			_open_player(id))
		v.add_child(all)
		if _detail_all:
			if read:
				var rl := UiKit.lbl("Our scouts' read. Each rating can be out as far as his OVR range.",
						UiKit.SECONDARY, UiKit.MUTED)
				rl.name = "DetailAttributesRead"
				rl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				v.add_child(rl)
			var groups := PlayerSheet.attr_groups(self, seen["attr"])
			groups.name = "DetailAttributes"
			v.add_child(groups)

	# The decision.
	var footer: VBoxContainer = box["footer"]
	# Before the opening National Draft (its off-season still open) nobody can be
	# picked yet: the button is greyed and the line says why (director,
	# 2026-11-25, bug bash batch F).
	var before_draft := GameState.first_offseason == 1
	var can := _draft.can_pick_player(p) and not before_draft
	# A taken player's status already says where he went.
	if not can and not _draft.has(id):
		var why := "The National Draft hasn't started. The trade period and free agency are still open." \
				if before_draft else _draft.pick_block_reason(p)
		var wl := UiKit.lbl(why if why != "" else "He cannot be picked right now.", UiKit.SECONDARY, UiKit.BAD)
		wl.name = "DetailBlocked"
		wl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		footer.add_child(wl)
	var buttons := UiKit.hbox(UiKit.GAP)
	footer.add_child(buttons)
	var close := UiKit.btn("Close", UiKit.BODY)
	close.name = "DetailClose"
	close.custom_minimum_size = Vector2(96, 48)
	close.pressed.connect(_close_player)
	buttons.add_child(close)
	if not _draft.has(id):
		var who_name := GameDB.player_display_name(p)
		var act := UiKit.btn("Sign " + who_name if _draft.intake_mode
				# His name heads the sheet: the button keeps the price whole on a phone
				# (Redraft salaries are always clear, director 2026-11-10).
				else "Draft for %s" % Contracts.money(_draft.price(p)), UiKit.BODY, true)
		act.name = "DetailDraft"
		act.clip_text = true
		act.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		act.custom_minimum_size = Vector2(0, 48)
		act.disabled = not can
		act.pressed.connect(func():
			var target := _player_by_id(id)
			_close_player()
			_on_pick(target))
		buttons.add_child(act)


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


## A large figure over its label.
func _big_number(value: int, label: String, node_name: String) -> Control:
	var col := UiKit.vbox(0)
	col.name = node_name
	col.add_child(UiKit.line(str(value), UiKit.RATING, UiKit.TEXT, true))
	col.add_child(UiKit.line(label, UiKit.FINE, UiKit.MUTED))
	return col


## A large scouted range over its label.
func _big_range(values: Array, label: String, node_name: String) -> Control:
	var col := UiKit.vbox(0)
	col.name = node_name
	col.add_child(UiKit.line(DraftScouting.range_text(values), UiKit.TITLE, UiKit.TEXT, true))
	col.add_child(UiKit.line(label, UiKit.FINE, UiKit.MUTED))
	return col


# ---------------------------------------------------------------------------
# League activity: every selection, your list, and the current snake round.
# ---------------------------------------------------------------------------
## The activity panel: its tabs, the pick log with a club filter, your list
## and the order.
func _build_activity() -> PanelContainer:
	var p := UiKit.panel(UiKit.PANEL, UiKit.Space.ROOM, 10)
	p.name = "DraftActivity"
	if _pc:
		p.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var v := UiKit.vbox(8 if _pc else UiKit.GAP)
	p.add_child(v)
	_side_tabs = UiKit.hbox(UiKit.Space.SLIM)
	_side_tabs.visible = _wide or _pc
	v.add_child(_side_tabs)

	_history_view = UiKit.vbox(UiKit.Space.CLOSE)
	_history_view.name = "PickLog"
	_history_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_history_view)
	var head := UiKit.hbox(UiKit.GAP)
	_history_view.add_child(head)
	var title_label := UiKit.heading("Pick log", UiKit.H1)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title_label)
	# The tab already says how many picks: the log's header does not repeat it.
	_history_info = UiKit.line("", UiKit.FINE, UiKit.MUTED)
	_history_info.visible = false
	head.add_child(_history_info)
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
	_history_view.add_child(clubs)
	if _pc:
		# Pages, not a scroll (row 171): "Older picks ›" turns the log.
		head.visible = false
		clubs.custom_minimum_size = Vector2(300 if _pc_small else 0, 30)
		if _pc_small:
			clubs.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		_history_box = _pc_rows_box("PickLogRows")
		_history_view.add_child(_history_box)
		_history_view.add_child(_pc_pager(_history_box, "Log", "Older picks", "Newer picks"))
		_history_scroll = null
	else:
		var log_rows := UiKit.vbox(UiKit.Space.TIGHT)
		log_rows.name = "PickLogRows"
		_history_box = log_rows
		if _short:
			# Filters scroll with the log on low-height screens as well.
			_history_view.remove_child(head)
			_history_view.remove_child(clubs)
			var content := UiKit.vbox(UiKit.Space.CLOSE)
			head.visible = false
			content.add_child(head)
			content.add_child(clubs)
			content.add_child(_history_box)
			_history_scroll = UiKit.scroll(content)
		else:
			_history_scroll = UiKit.scroll(_history_box)
		_history_view.add_child(_history_scroll)

	_squad_view = UiKit.vbox(UiKit.Space.CLOSE)
	_squad_view.name = "MySquad"
	_squad_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_squad_view)
	if _pc:
		_mine_box = _pc_rows_box("MineRows", 4.0)
		_squad_view.add_child(_mine_box)
		_squad_view.add_child(_pc_pager(_mine_box, "Mine", "Next", "Previous"))
		_mine_scroll = null
	else:
		_squad_view.add_child(UiKit.heading("Our list", UiKit.H1))
		_mine_box = UiKit.vbox(UiKit.Space.SNUG)
		_mine_scroll = UiKit.scroll(_mine_box)
		_squad_view.add_child(_mine_scroll)

	_order_view = UiKit.vbox(UiKit.Space.CLOSE)
	_order_view.name = "DraftOrder"
	_order_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_order_view)
	if _pc:
		_order_box = _pc_rows_box("OrderRows", 4.0)
		_order_view.add_child(_order_box)
		_order_view.add_child(_pc_pager(_order_box, "Order", "Next", "Previous"))
		_order_scroll = null
	else:
		_order_view.add_child(UiKit.heading("Draft order", UiKit.H1))
		_order_box = UiKit.vbox(UiKit.Space.TIGHT)
		_order_scroll = UiKit.scroll(_order_box)
		_order_view.add_child(_order_scroll)
	return p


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
	var upto := _shown_picks()
	var hist: Array = _draft.pick_history
	var next := int(hist[upto]["pick"]) if upto < hist.size() else int(_draft.pick_index) + 1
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
	var picks_n := 0
	var passed_n := 0
	# During draft night's replay the log holds back the picks the board has not shown.
	# Newest first: a pick trade sits under the pick it was struck before, never
	# above it, where it would read as a deal for a pick already called (row 175).
	for e in _night_events(_shown_picks(), true):
		if e.has("buyer"):
			if _history_club.is_empty() or str(e["buyer"]) == _history_club or str(e["seller"]) == _history_club:
				entries.append(e)
		elif _history_club.is_empty() or str(e["club"]) == _history_club:
			entries.append(e)
			if e.has("why"):
				passed_n += 1
			else:
				picks_n += 1
	entries.reverse()
	_history_total = entries.size()
	_history_info.text = "%d %s" % [picks_n, "pick" if picks_n == 1 else "picks"]
	if passed_n > 0:
		_history_info.text += ", %d passed" % passed_n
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
	if entries.is_empty():
		_history_box.add_child(UiKit.lbl("No picks yet" if _history_club.is_empty() else "No picks for this club yet", UiKit.HEADING, UiKit.TEXT, true))
		_history_box.add_child(UiKit.lbl(
				"Every pick shows here, from all %d rival clubs too. The newest come first." % maxi(1, _draft.clubs.size() - 1), UiKit.BODY, UiKit.MUTED))
	if _pc:
		(_history_box as PagedRows).repage()
	elif _history_shown < entries.size():
		var more := UiKit.btn("Earlier picks  ·  %d more" % (entries.size() - _history_shown), UiKit.SECONDARY)
		more.name = "EarlierPicks"
		more.pressed.connect(func():
			_history_shown += PAGE_SIZE
			_refresh_history())
		_history_box.add_child(more)


## The name of the player a pick took.
func _entry_player_name(entry: Dictionary) -> String:
	return GameDB.player_display_name_by_id(str(entry.get("player_id", "")),
			str(entry.get("player_name", "Player")))


## Why a pick passed, after "passed: " in its log row.
const PASS_WHY := {"list_full": "list full", "passed": "the club passed",
		"no_pick": "nobody left it would take"}


## A passed pick in the log: its number, the club and why ("14 STK passed:
## list full"). Short and muted, so the picks made still lead the log.
func _history_pass_row(entry: Dictionary) -> Control:
	var code := str(entry["club"])
	var mine := code == _club
	var p := _row_panel(mine)
	p.name = "HistoryPass_%d" % int(entry["pick"])
	p.custom_minimum_size.y = 36   # a short row: nobody joined
	var h := UiKit.hbox(UiKit.Space.NEAT)
	p.add_child(h)
	var number := UiKit.line("%d" % int(entry["pick"]), UiKit.SECONDARY, UiKit.EMPH if mine else UiKit.MUTED)
	number.custom_minimum_size.x = 32
	h.add_child(number)
	var badge := UiKit.club_badge(code, UiKit.SMALL, true)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(badge)
	var why := "passed: " + str(PASS_WHY.get(str(entry["why"]), "passed"))
	var words := UiKit.ellipsis(why, UiKit.SMALL, UiKit.EMPH if mine else UiKit.MUTED)
	words.name = "HistoryPassWhy_%d" % int(entry["pick"])
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(words)
	return p


## A pick in the log: number, name, club and position; a tap opens his sheet.
func _history_row(entry: Dictionary) -> Control:
	var mine := str(entry["club"]) == _club
	var p := _row_panel(mine)
	p.name = "HistoryPick_%d" % int(entry["pick"])
	# Tapping a pick inspects the player.
	var tap := Button.new()
	tap.name = "HistoryInspect_%d" % int(entry["pick"])
	tap.flat = true
	tap.focus_mode = Control.FOCUS_NONE
	tap.mouse_filter = Control.MOUSE_FILTER_PASS
	tap.custom_minimum_size.y = 54
	tap.pressed.connect(_open_player.bind(str(entry.get("player_id", ""))))
	p.add_child(tap)
	var h := UiKit.hbox(UiKit.Space.NEAT)
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tap.add_child(h)
	var number := UiKit.line("%d" % int(entry["pick"]), UiKit.SECONDARY, UiKit.EMPH if mine else UiKit.MUTED)
	number.custom_minimum_size.x = 32
	h.add_child(number)
	var info := UiKit.vbox(UiKit.Space.THIN)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(info)
	# His name whole: it wraps to a second line rather than cut, and the row grows.
	info.add_child(UiKit.name_label(_entry_player_name(entry), UiKit.NAME, UiKit.TEXT))
	h.minimum_size_changed.connect(func():
		tap.custom_minimum_size.y = maxf(54.0, h.get_combined_minimum_size().y))
	var club_row := UiKit.hbox(UiKit.Space.CLOSE)
	info.add_child(club_row)
	club_row.add_child(UiKit.club_badge(str(entry["club"]), UiKit.SMALL, true))
	# The club code says who picked him; only your own pick and a release say more.
	var tag := "Our pick" if mine else ""
	if bool(entry.get("matched", false)):
		var bid_word := "matched %s bid" % GameDB.club_short(str(entry.get("bid_by", "")))
		tag = "Our pick · " + bid_word if mine else bid_word
	if bool(entry.get("released", false)):
		tag = "released"
	if tag != "":
		club_row.add_child(UiKit.ellipsis(tag, UiKit.SMALL, UiKit.EMPH if mine else UiKit.MUTED))
	else:
		var push := Control.new()
		push.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		club_row.add_child(push)
	# His position sits at the right end of the club line, so his name has the
	# row's whole width (a name was cut at 960x540 with the chip beside it).
	club_row.add_child(UiKit.role_chip(str(entry["role"])))
	if _draft.intake_mode:
		var picked_player := _player_by_id(str(entry.get("player_id", "")))
		var scout := DraftScouting.projection(picked_player, _club, _draft.seed,
				_draft.scouting_mult_for(_club)) if not picked_player.is_empty() else {}
		var rating := DraftScouting.range_text(scout.get("overall", [])) if not scout.is_empty() else "-"
		p.tooltip_text = "Pick %d · Round %d\n%s selected %s from %s\nScouted %s OVR" % [
				entry["pick"], entry["round"], GameDB.club_name(str(entry["club"])), _entry_player_name(entry),
				str(entry.get("source_club", "")), rating]
	else:
		# Another club's pick is still your recruiters' read of him.
		var seen := str(entry["overall"])
		var who := _player_by_id(str(entry.get("player_id", "")))
		if not who.is_empty() and bool(_draft.user_view(who)["scouted"]):
			seen = DraftScouting.range_text(_draft.user_view(who)["overall"])
		p.tooltip_text = "Pick %d · Round %d\n%s drafted %s from %s\n%s OVR · %s" % [
			entry["pick"], entry["round"], GameDB.club_name(str(entry["club"])), _entry_player_name(entry),
			GameDB.club_name(str(entry["source_club"])), seen, Contracts.money(int(entry["value"]))]
	_ignore_mouse(h)
	return p


## My list: the list's spots or the cap, any fix needed, your picks, the
## side's shape, then your players by position.
func _refresh_mine() -> void:
	_mine_stale = false
	UiKit.clear(_mine_box)
	if _draft.intake_mode:
		if _draft.senior_cap > 0:
			var open := _draft.open_spots(_club)
			var head_words := "%d draftee%s signed · senior list %d / %d · %d spot%s open" % [
				_draft.count(), "" if _draft.count() == 1 else "s",
				_draft.list_cap() - open, _draft.list_cap(), open, "" if open == 1 else "s"]
			if _draft.full_at_44(_club):
				# The 44 leaves no spot though the senior list has some: say which.
				head_words = "%d draftee%s signed · list %d / %d (senior list and Category A rookies) · no spot open" % [
					_draft.count(), "" if _draft.count() == 1 else "s", _draft.list_now(_club), Contracts.max_list()]
			var head := UiKit.subhead(head_words)
			head.name = "DraftListSpots"
			head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_mine_box.add_child(head)
			var said := _spots_words()
			if said != "":
				var pl := UiKit.lbl(said, UiKit.SECONDARY, UiKit.BAD, true)
				pl.name = "DraftPassingPicks"
				pl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				_mine_box.add_child(pl)
			var rule := UiKit.lbl(
				"Draftees join the senior list we kept. A club with a full senior list passes its picks. So does a club with %d on its senior and Category A rookie lists. Players we kept cannot be delisted during the draft. The Rookie Draft follows." % Contracts.max_list(),
				UiKit.SMALL, UiKit.MUTED)
			rule.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_mine_box.add_child(rule)
		else:
			_mine_box.add_child(UiKit.lbl("%d draftee%s signed · list %d / %d" % [
				_draft.count(), "" if _draft.count() == 1 else "s",
				int(GameState.league_lists.get(_club, []).size()), Ratings.LIST_SIZE],
				UiKit.BODY, UiKit.EMPH, true))
			_mine_box.add_child(UiKit.lbl(
				"Draftees join the list we kept. There is no cap here. The draft runs until every list is full or the prospects run out.",
				UiKit.SMALL, UiKit.MUTED))
	else:
		_mine_box.add_child(UiKit.lbl("%d / %d signed · %s of %s spent" % [
			_draft.count(), _draft.target_size, Contracts.money(_draft.spent()), Contracts.money(_draft.budget)], UiKit.BODY, UiKit.EMPH, true))
		_mine_box.add_child(UiKit.lbl(
			"Cover 6 DEF, 6 MID and 6 FWD for the ground. Carry at least 2 RUCK. The bench is open. The rest is a guide, not a limit.",
			UiKit.SMALL, UiKit.MUTED))
	var stuck := _draft.can_release()
	if _draft.finished_list_refused():
		var fix := UiKit.lbl("%s Release a player. He goes back into the pool and we pick again." % _draft.invalid_reason(),
				UiKit.SECONDARY, UiKit.BAD)
		fix.name = "DraftFix"
		fix.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_mine_box.add_child(UiKit.spacer(UiKit.Space.CLOSE))
		_mine_box.add_child(fix)
	elif _draft.user_stuck():
		# Only an older save can get here: say so plainly and offer the one
		# legal way on - never a cap breach.
		var why := UiKit.lbl("No player left fits our cap and our list. Release one of our picks to make room. He goes back into the pool. We get an extra pick at the end of the draft.",
				UiKit.SECONDARY, UiKit.BAD)
		why.name = "DraftStuck"
		why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_mine_box.add_child(UiKit.spacer(UiKit.Space.CLOSE))
		_mine_box.add_child(why)
	_my_picks()
	if _draft.count() == 0:
		_mine_box.add_child(UiKit.spacer(UiKit.GAP))
		_mine_box.add_child(UiKit.lbl("Our list starts here.", UiKit.NAME, UiKit.TEXT, true))
		_mine_box.add_child(UiKit.lbl("Take a player from the pool. Tap a position to find the cover we lack.", UiKit.BODY, UiKit.MUTED))
		var pool := UiKit.btn("Explore the player pool", UiKit.BODY, true)
		pool.pressed.connect(func(): _select_tab("pool"))
		_mine_box.add_child(pool)
		return
	_side_shape()
	var counts := _draft.role_counts()
	for role in ROLES:
		_mine_box.add_child(UiKit.spacer(UiKit.Space.CLOSE))
		_mine_box.add_child(UiKit.lbl("%s  /  %d" % [str(UiKit.ROLE_LABEL[role]), counts[role]],
				UiKit.SMALL, UiKit.ROLE_COLOUR[role], true))
		for player in _draft.list():
			if str(player["role"]) == role:
				var entry := _draft.pick_details(str(player["id"]))
				var p := _row_panel(false)
				var v := UiKit.vbox(UiKit.Space.SLIM)
				p.add_child(v)
				var picked_name := UiKit.ellipsis(GameDB.player_display_name(player), UiKit.NAME, UiKit.TEXT, true)
				picked_name.name = "PickedName_" + str(player["id"])
				v.add_child(NameLink.tappable(picked_name, str(player["id"])))
				if _draft.intake_mode:
					var scout := DraftScouting.projection(player, _club, _draft.seed,
							_draft.scouting_mult_for(_club))
					v.add_child(UiKit.lbl("Pick %d · scouted %s OVR" % [
							int(entry.get("pick", 0)), DraftScouting.range_text(scout["overall"])],
							UiKit.FINE, UiKit.MUTED))
				else:
					v.add_child(UiKit.lbl("Pick %d · %d OVR · %s" % [
							int(entry.get("pick", 0)), int(Rating.ovr(player)), Contracts.money(_draft.price(player))],
							UiKit.FINE, UiKit.MUTED))
				var like := PlaysLikeLine.make(player)
				if like != null:
					v.add_child(like)
				if stuck:
					var row := UiKit.hbox(UiKit.GAP)
					v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					p.remove_child(v)
					row.add_child(v)
					var rel := UiKit.btn("Release", UiKit.SECONDARY)
					rel.name = "Release_" + str(player["id"])
					rel.custom_minimum_size = Vector2(92, 44)
					rel.pressed.connect(_on_release.bind(str(player["id"])))
					row.add_child(rel)
					p.add_child(row)
				_mine_box.add_child(p)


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
	var box := UiKit.vbox(UiKit.Space.SLIM)
	box.name = "SideShape"
	_mine_box.add_child(UiKit.spacer(UiKit.GAP))
	box.add_child(UiKit.lbl("Our side so far, against the league", UiKit.BODY, UiKit.TEXT, true))
	for row in Matchup.standing(_club, _draft.club_lists, {}, own):
		box.add_child(UiKit.lbl("%s: %s." % [str(row[0]), str(row[1])], UiKit.BODY, UiKit.TEXT))
	_mine_box.add_child(box)


## Releases one of your picks to make room.
func _on_release(id: String) -> void:
	if _draft.release_for_room(id):
		_refresh()


## The order: this round's picks, the one on the clock, who each took, and
## how each pick was got.
func _refresh_order() -> void:
	_order_stale = false
	UiKit.clear(_order_box)
	var by_pick := {}
	for e in _draft.pick_history:
		by_pick[int(e["pick"])] = e
	var round_no := _draft.current_round() if _draft.intake_mode else mini(_draft.current_round(), _draft.target_size)
	var going_back := round_no % 2 == 0 and not _draft.intake_mode
	_order_box.add_child(UiKit.lbl(("Round %d" % round_no) if _draft.intake_mode
			else ("Round %d of %d" % [round_no, _draft.target_size]), UiKit.SMALL, UiKit.MUTED, true))
	var direction := UiKit.heading("‹ Order" if going_back else "Order ›", UiKit.H1)
	direction.add_theme_color_override("font_color", UiKit.EMPH)
	_order_box.add_child(direction)
	_order_box.add_child(UiKit.lbl(
			("Every round runs in the same order, worst club first. Our club is highlighted." if _draft.intake_mode
			else "The arrow shows which way this round runs. It flips every round. Our club is highlighted."),
			UiKit.SMALL, UiKit.MUTED))
	var start := (round_no - 1) * _draft.clubs.size()
	var end := mini(start + _draft.clubs.size(), _draft.pick_sequence.size())
	if _draft.pick_rounds.size() == _draft.pick_sequence.size() and not _draft.pick_rounds.is_empty():
		# Compensation picks sit inside their round: list the round as drafted.
		start = _draft.pick_rounds.find(round_no)
		end = start
		while end < _draft.pick_rounds.size() and int(_draft.pick_rounds[end]) == round_no:
			end += 1
	for index in range(maxi(0, start), end):
		var code := str(_draft.pick_sequence[index])
		var mine := code == _club
		var p := _row_panel(mine)
		var h := UiKit.hbox(UiKit.Space.NEAT)
		p.add_child(h)
		var arrow := UiKit.line("‹" if going_back else "›", UiKit.NAME, UiKit.EMPH, true)
		arrow.custom_minimum_size.x = 16
		h.add_child(arrow)
		var number := UiKit.line("%d" % (index + 1), UiKit.SECONDARY, UiKit.MUTED)
		number.custom_minimum_size.x = 34
		h.add_child(number)
		var v := UiKit.vbox(UiKit.Space.SLIM)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(v)
		# The club by its guernsey and name, as the ladder shows it.
		var badge := UiKit.club_badge(code, 14, false, true)
		badge.alignment = BoxContainer.ALIGNMENT_BEGIN
		v.add_child(badge)
		var description := "Up next"
		if index == _draft.pick_index and not _draft.is_finished():
			description = "On the clock"
		elif index < _draft.pick_index:
			var entry: Dictionary = by_pick.get(index + 1, {})
			description = _entry_player_name(entry) if not entry.is_empty() \
					else "passed"
		v.add_child(UiKit.ellipsis(description, UiKit.SMALL, UiKit.MUTED))
		# Where the club is in its cycle and its list today (TeamRating).
		var outlook := GameState.team_outlook(code)
		if not outlook.is_empty():
			var tl := UiKit.ellipsis("%s · %.1f" % [str(outlook["category"]), float(outlook["rating"])], UiKit.SMALL, UiKit.MUTED)
			tl.name = "OrderOutlook_%d" % index
			v.add_child(tl)
		var comp := _draft.comp_at(index)
		if not comp.is_empty():
			var said := "Compensation for losing %s" % str(comp.get("name", "a free agent"))
			if bool(comp.get("bid_comp", false)):
				said = "Extra pick: first-round pick pushed back by a bid"
			elif bool(comp.get("afl_help", false)):
				said = AFL_HELP_PICK
			elif bool(comp.get("concession", false)):
				var from := GameDB.club_name(str(comp.get("origin", code)))
				said = ("Traded by %s for a senior player" % from) if bool(comp.get("traded", false)) \
						else "%s list-build pick" % from
			var why := UiKit.ellipsis(said, UiKit.SMALL, UiKit.TEXT)
			why.name = "CompPick"
			v.add_child(why)
		elif _draft.intake_mode and index < _draft.pick_origin.size():
			# How the club got this pick, on every row: its own, or from whom and for what.
			var traded := str(_draft.pick_origin[index]) != code
			var story := _story_line(GameState.pick_story(GameState.season_year,
					int(_draft.pick_rounds[index]), str(_draft.pick_origin[index])))
			story.name = "ViaPick" if traded else "OwnPick"
			v.add_child(story)
		elif index < _draft.pick_origin.size() and str(_draft.pick_origin[index]) != code:
			var via := UiKit.ellipsis("Via %s" % GameDB.club_name(str(_draft.pick_origin[index])), UiKit.SMALL, UiKit.TEXT)
			via.name = "ViaPick"
			v.add_child(via)
		var made_text := ("%d signed" % _draft.count_for(code)) if _draft.intake_mode \
				else ("%d/%d" % [_draft.count_for(code), _draft.pick_limit(code)])
		h.add_child(UiKit.line(made_text, UiKit.FINE, UiKit.EMPH if mine else UiKit.MUTED))
		_order_box.add_child(p)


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
	if _draft.bid_waiting() or _draft.bids.size() > _bids_said:
		_bid_if_due.call_deferred()
	if is_instance_valid(_trade_btn):
		var offers := GameState.open_trade_offers().size()
		_trade_btn.text = "Trade picks" if offers == 0 else ("Trade picks (%d offer%s)" % [offers, "" if offers == 1 else "s"])
		_trade_btn.disabled = done or _draft.passed_clubs.has(_club) or _draft.bid_waiting()
		_trade_btn.tooltip_text = "Offer or accept pick trades. The night waits while we deal." if not _trade_btn.disabled \
				else "No picks of ours left to trade tonight."
	_pick_me_btn.disabled = not my_turn
	_pick_me_btn.tooltip_text = "Takes the best available player with this one pick." if my_turn else "Waiting for our pick."
	var why := ""
	if _pass_btn != null:
		var pass_why := _draft.pass_block_reason()
		_pass_btn.disabled = pass_why != ""
		_pass_btn.tooltip_text = "We take no more players in this draft." if pass_why == "" else pass_why
		if my_turn and pass_why != "":
			why = pass_why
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
	_next_picks.text = why
	_next_picks.visible = why != ""
	_acts.visible = not done
	_finish_btn.visible = done
	_refresh_live()
	_refresh_why()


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
	_hang(_club if done else clock_club)
	_dress_board(_club if done else clock_club)
	if _draft.intake_mode:
		# Each pick not yet replayed still has its prospect in the pool.
		var left := _draft.remaining_pool() + hist.size() - upto
		_cap.text = "%d prospect%s left" % [left, "" if left == 1 else "s"]
	if done:
		_say_status(PackedStringArray(["Draft complete"]), UiKit.GOOD if _draft.is_valid() else UiKit.BAD)
	else:
		var ground := UiKit.BG if _short else _board_ground(clock_club)
		_say_status(PackedStringArray([DraftNight.clock_line(clock_pick, clock_club),
				"Pick %d: %s" % [clock_pick, GameDB.club_short(clock_club)]]),
				UiKit.club_name_colour(UiKit.club_ink(clock_club, ground)))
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
	if is_instance_valid(_your_pick):
		_your_pick.text = "" if _stage_pick >= 0 else _your_pick_words(clock_pick, done)
		if _pc:
			_your_pick.text = _your_pick.text.replace("\n", "  ·  ")
		_your_pick.visible = _your_pick.text != ""
		if is_instance_valid(_pc_dot):
			_pc_dot.visible = _your_pick.visible
	_refresh_passed(clock_pick, done)
	_fill_run(-1 if done else clock_pick)
	if _pc:
		_pc_latest_refresh(upto)
	if is_instance_valid(_recent_box):
		_recent_rows(hist, upto, settle)
		_recent_box.visible = _recent_wanted()


## "Your pick: 14, two away", or why there is none.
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
	var line := DraftNight.your_pick_line(int(upcoming[0]), clock_pick)
	var said := _spots_words()
	return line + ("\n" + said if said != "" else "")


## Your picks still to come that have no list spot, in words ("" when every
## pick has one): "1 spot open: pick 49 will pass".
func _spots_words() -> String:
	if not _draft.intake_mode or _draft.is_finished():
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
	var text := ""
	if _draft.intake_mode and not seen.is_empty():
		text = "%s %s passed: %s" % ["Pick" if seen.size() == 1 else "Picks",
				Draft.picks_words(seen), _draft.full_words(_club)]
	_passed_line.text = text
	_passed_line.visible = text != ""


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
	if upto == 0:
		var none := UiKit.lbl("No picks yet.", UiKit.SECONDARY, UiKit.MUTED)
		none.name = "RecentNone"
		none.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_recent_box.add_child(none)
		return
	var shown := RECENT if _wide or _usable_size().y >= RECENT_TALL else RECENT - 1
	if not _wide and _why_has_line():
		# Phone: the rival's reason takes the strip's place on the board (it is about
		# those picks), so the pool keeps its room.
		shown = 0
	# The night in order: a trade struck before pick N sits just before pick N.
	var events := _night_events(upto)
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


## A pick trade in the pick log: "Trade", the buyer's guernsey and the deal in full.
func _history_trade_row(t: Dictionary) -> Control:
	var involved := str(t["buyer"]) == _club or str(t["seller"]) == _club
	var p := _row_panel(involved)
	p.name = "HistoryTrade_%d_%d" % [int(t["at"]), _draft.night_trades.find(t)]
	var h := UiKit.hbox(UiKit.Space.NEAT)
	p.add_child(h)
	var tag := UiKit.line("Trade", UiKit.FINE, UiKit.EMPH, true)
	tag.custom_minimum_size.x = 32
	h.add_child(tag)
	var info := UiKit.vbox(UiKit.Space.THIN)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(info)
	var said := UiKit.lbl(str(t["text"]), UiKit.SECONDARY, UiKit.TEXT, involved)
	said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(said)
	var who := UiKit.hbox(UiKit.Space.CLOSE)
	who.add_child(UiKit.club_badge(str(t["buyer"]), UiKit.SMALL, true))
	who.add_child(UiKit.line("before pick %d" % int(t["at"]), UiKit.FINE, UiKit.MUTED))
	info.add_child(who)
	return p


## After the board's layout: each older pick starts one place back (where it
## was) and slides along into its new one.
func _slide_recent() -> void:
	if not is_instance_valid(_recent_box):
		return
	var rows: Array = _recent_box.get_children().filter(func(c): return c is Control and c.visible \
			and str(c.name).begins_with("RecentPick_"))
	if rows.size() < 2:
		return
	var step: float = (rows[1] as Control).position.x - (rows[0] as Control).position.x
	for k in range(1, rows.size()):
		var row := rows[k] as Control
		var home := row.position.x
		row.position.x = home - step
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
			return GameDB.player_display_name(q) if not q.is_empty() else "another player"), index, UiKit.SMALL, UiKit.TEXT)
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
	var l := NameInk.label(text, _name_index, UiKit.SMALL, UiKit.TEXT)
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


## Your picks in this draft, each with how you got it and who you took with
## it. National Draft only.
func _my_picks() -> void:
	if not _draft.intake_mode:
		return
	var by_pick := {}
	for e in _draft.pick_history:
		by_pick[int(e["pick"])] = e
	var box := UiKit.vbox(UiKit.Space.THIN)
	box.name = "MyPicks"
	box.add_child(UiKit.subhead("Our picks"))
	var shown := 0
	for index in range(_draft.pick_sequence.size()):
		if str(_draft.pick_sequence[index]) != _club:
			continue
		var comp := _draft.comp_at(index)
		var story := ("Extra pick: first-round pick pushed back by a bid" if bool(comp.get("bid_comp", false)) else AFL_HELP_PICK if bool(comp.get("afl_help", false)) else "Compensation for losing %s" % str(comp.get("name", "a free agent"))) if not comp.is_empty() else GameState.pick_story(GameState.season_year, int(_draft.pick_rounds[index]), str(_draft.pick_origin[index]))
		var taken := ""
		if index < _draft.pick_index:
			var entry: Dictionary = by_pick.get(index + 1, {})
			taken = _entry_player_name(entry) if not entry.is_empty() \
					else ("passed: list full" if _passed_for_room(index + 1) else "passed")
		var row := UiKit.vbox(UiKit.Space.HAIR)
		row.name = "MyPick_%d" % (index + 1)
		row.add_child(UiKit.lbl("No. %d  ·  Round %d%s" % [index + 1, int(_draft.pick_rounds[index]),
				("  ·  " + taken) if taken != "" else ""], UiKit.BODY, UiKit.TEXT, true))
		var line := _story_line(story)
		line.name = "MyPickStory_%d" % (index + 1)
		row.add_child(line)
		box.add_child(row)
		shown += 1
		if shown >= 8:
			break
	if shown > 0:
		_mine_box.add_child(box)
		_mine_box.add_child(UiKit.spacer(UiKit.Space.CLOSE))


## A row's panel, marked when it is yours.
func _row_panel(mine: bool) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	var sb := UiKit.style(UiKit.PANEL_ALT if mine else Color.TRANSPARENT, UiKit.Space.NEAT, 4)
	sb.set_border_width_all(0)
	sb.border_width_bottom = 1
	if mine:
		sb.border_width_left = 2
		sb.border_color = UiKit.EMPH
	p.add_theme_stylebox_override("panel", sb)
	p.custom_minimum_size.y = 62
	return p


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


## Your club's ink; a red club (whose red stays off text, club_name_colour)
## uses its second ink, so the mark still reads as yours and never as white.
func _fit_colour() -> Color:
	var ink := UiKit.club_name_colour(UiKit.club_ink(_club))
	if ink == UiKit.TEXT:
		ink = UiKit.club_name_colour(UiKit.club_ink_second(_club))
	return ink

