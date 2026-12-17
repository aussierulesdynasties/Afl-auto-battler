class_name TrainingScene
extends Control
## Training. Every listed player is here. XP is personal and earned every
## game; each player's training plan spends it automatically after the game.

## Each position's word in a stat row's warning ("Does little for a ruck in a match").
const ROLE_NOUN := {"RUCK": "ruck", "MID": "midfielder", "DEF": "defender", "FWD": "forward"}
## The position tabs in order, as [key, label]. Only the key is read: each
## tab's word comes from GRID_TAB_NAMES.
const ROLE_TABS := [["", "All"], ["DEF", "DEF"], ["MID", "MID"], ["RUCK", "RUCK"], ["FWD", "FWD"]]
## How long a player is held before the press starts a group.
const LONG_PRESS_SECONDS := 0.45

## Set by the training report: open this player's page when Training opens.
static var open_player_id := ""
## The position tab chosen; "" shows all players.
var _role := ""
## The search box's text that filters the players.
var _query := ""
## The view width at the last build, so a keyboard resize does not rebuild.
var _built_width := 0.0
## The id of the player picked.
var _selected := ""
## Whether the picked player's own page is open instead of the list.
var _showing_detail := false
## The line shown after a focus change or a group plan, cleared on the next pick.
var _notice := ""
## Whether his stats are shown on his page.
var _advanced := false
## The stat focus tapped but not yet locked in (row 97).
var _focus_choice := ""
## The line shown after a stat focus is locked in.
var _focus_notice := ""
## Whether the screen is wide enough for the PC layout, set on each build.
var _wide := false
## Training cards in a row on a phone: 2, or 1 when a skill's line cannot fit half the row.
var _across := 2   # training cards a row: 2, or 1 when a skill's line can't fit half the row
## Long-press one player to enter group selection. Once active, ordinary
## taps add/remove players; the group picker only offers plans valid for all.
var _bulk_selected := {}
## The token of each player's live long press, by id; a newer press or a release cancels it.
var _hold_tokens := {}
## Players whose long press just fired, so the release that follows does not open or untick them.
var _suppress_open := {}
## Counts long presses, to give each one its token.
var _hold_serial := 0
## Where the finger went down: a press that turns into a scroll is neither
## a tap nor a long press.
var _press_scroll := 0
## Where the finger went down, in screen units.
var _press_pos := Vector2.ZERO
## The tab words in sentence case, by position key.
const GRID_TAB_NAMES := {"": "All", "DEF": "Def", "MID": "Mid", "RUCK": "Ruck", "FWD": "Fwd"}
## The short position word on a training card.
const GRID_POS_NAME := {"RUCK": "Ruck", "MID": "Mid", "DEF": "Def", "FWD": "Fwd"}
## What development costs and buys, in one line, under the news and in a PC's focus box.
const GRID_TRADE_OFF_LINE := "A player earns development every game. His development focus decides which stats it lifts."
## A thumb target's size.
const GRID_TOUCH := 48.0         # a thumb target: tabs, back, Stat guide
## A card's inner padding, left and right.
const CARD_PAD := 10             # inside a card, left and right
## A card's inner padding, top and bottom.
const CARD_PAD_V := 6            # inside a card, top and bottom
## The width of the club colour bar down a card's left edge.
const CARD_BAR := 6.0            # the club's colour down a card's left edge
# The card surface carries UiKit.TINT_SHARE["card"] of the club's colour (UiKit.tinted).
## The font size of a card's position line.
const CARD_FS := 14              # position line on a card
## The font size of a card's trait, top three and status lines.
const CARD_FS_LOW := 13          # trait and status lines on a card
## The font size of a card's name.
const CARD_NAME_FS := 15         # every name, whatever its length; only the longest drop a size
## The height kept for the group hint or the group bar.
const BAR_SLOT := 60.0           # the group bar's room, kept whether or not it is showing
## How far the finger may travel before a press counts as a scroll.
const DRAG_SLOP := 12.0   # the list's scroll deadzone
## The page's column under the club backdrop; every build clears and refills it.
var _root: VBoxContainer
## The scroll that holds the list (or the whole page on a phone grid).
var _list_scroll: ScrollContainer
## The phone list's rows, refilled when the search changes.
var _rows: VBoxContainer
## The scroll on the player's page.
var _detail_scroll: ScrollContainer
## The open stat guide or intro, if any.
var _overlay: Control
## Opened from the training report's "Learn ..." button: bring his new-position
## choices into view once the page is built.
var _scroll_to_learn := false
## A PC's squad list: one-line rows, down then across in as many columns as fit.
const PC_ROW_H := 22.0
## The gap between a PC list's rows.
const PC_ROW_SEP := 2.0
## The most men across a band before the list would need a scroll.
const PC_BAND_MAX := 6
## A stat-sheet row (_pc_sheet): a click target, not a thumb's.
const PC_SHEET_ROW_H := 36.0
## The narrowest list column that still shows a man's position beside his name.
const PC_POS_MIN_W := 200.0
## The narrowest list column that also shows where he stands (injured, omitted...).
const PC_STATUS_MIN_W := 380.0
## The same beside the player: a 32:9 screen's boxes (357 units) keep where he
## plays and where he stands instead of a long gap between name and OVR
## (director's pick B, 2026-11-27).
const PC_STATUS_MIN_W_BESIDE := 300.0
## How many PC rows fit the list's box, measured by _pc_fit.
var _pc_fit_rows := 99
## The PC list box's width at the last measure.
var _pc_area_w := 0.0
## The PC list's grid, null on a phone.
var _pc_grid: GridContainer = null
## Whether the PC list sits beside the player rather than on its own.
var _pc_compact := false
## Stats beside the list open his full page (the panel has no room for every stat).
var _pc_page := false
## Which half of his training a PC shows: "dev" (Development focus) or "stat"
## (Stat focus). It stays as you click down the list.
var _pc_tab := "dev"


## Sends you to the main screen without a club or a list. Otherwise ticks
## training on the weekly checklist, builds the page over the club backdrop,
## opens a player the training report asked for, and shows the intro the first time.
func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if GameState.my_club == "" or GameState.my_list.is_empty():
		Router.replace("main")
		return
	# Opening it ticks the job on the Hub's weekly checklist (when on).
	WeekChecklist.mark(GameState, "training")
	# Your club's colour behind the page, as on the hub and match day
	# (director, 2026-10-10: every screen in the gameday style).
	add_child(ClubBackdrop.new().setup(GameState.my_club))
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	UiKit.apply_insets(margin, 12)
	add_child(margin)
	_root = UiKit.vbox(UiKit.GAP)
	margin.add_child(_root)
	get_viewport().size_changed.connect(func():
		if is_inside_tree() and not UiKit.keyboard_resize(self, _built_width):
			_build())
	_build()
	if open_player_id != "":
		var want := open_player_id
		open_player_id = ""
		if not GameState.list_player(want).is_empty():
			_open_to_learn(want)
	if GameState.intro_due("training"):
		GameState.set_setting("seen_training_intro", true)
		_show_intro()


## Router back hook: close the stat guide or intro, or step out of the
## player detail back to the list, before leaving Training. Returning false
## lets the router take the scene back to whatever was viewed before.
func handle_back() -> bool:
	if TrainingReportSheet.close_top(self):
		return true
	var plan_sheet := get_node_or_null("SeasonPlanSheet")
	if plan_sheet != null and is_instance_valid(plan_sheet) and not plan_sheet.is_queued_for_deletion():
		plan_sheet.queue_free()
		_build()
		return true
	if is_instance_valid(_overlay):
		if StatGuide.back(_overlay):
			return true
		_overlay.queue_free()
		_overlay = null
		return true
	if not _bulk_selected.is_empty():
		_bulk_selected.clear()
		_notice = ""
		_build()
		return true
	if _pc_page:
		_pc_page = false
		_advanced = false
		_build()
		return true
	if _showing_detail:
		_showing_detail = false
		_build()
		return true
	return false


## Opens the stat guide, closing any overlay first.
func _open_guide() -> void:
	if is_instance_valid(_overlay):
		_overlay.queue_free()
	_overlay = StatGuide.show(self)


## Shown once, the first time Training is opened.
func _show_intro() -> void:
	var box := UiKit.modal_box(self, 560.0, 0.0)
	_overlay = box["overlay"]
	_overlay.name = "TrainingIntro"
	UiKit.close_on_outside_tap(box)
	var v: VBoxContainer = box["body"]
	v.add_child(UiKit.heading("How training works", UiKit.TITLE))
	for line in [
		"Pick the kind of footballer each player becomes. That is his development focus. What a player earns each game goes on it. An inside midfielder works on winning the ball. A key forward works on marking and goals.",
		"By position trains what a player's position is judged on. Change a focus any time. Banked development goes into the new one straight away.",
		"Nothing develops a player like senior football. A fit player we leave out develops in the reserves, at about half the rate. Injured and rested players barely develop.",
		"Young players a long way short of their potential improve quicker than the rest.",
	]:
		var l := UiKit.lbl(line, 14, UiKit.TEXT)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(l)
	var guide := UiKit.btn("Open stat guide", UiKit.NAME)
	guide.custom_minimum_size = Vector2(0, 44)
	guide.pressed.connect(func():
		_overlay.queue_free()
		_open_guide())
	box["footer"].add_child(guide)
	var ok := UiKit.btn("Got it", UiKit.NAME, true)
	ok.custom_minimum_size = Vector2(0, 44)
	ok.pressed.connect(func():
		_overlay.queue_free()
		_overlay = null)
	box["footer"].add_child(ok)


## Rebuilds the page for the current width: the header with the Stat guide
## button, then the PC layout, the phone grid page, or the news with the
## list or the player's page. Scroll places are kept.
func _build() -> void:
	_wide = ScreenLayout.wide_view(UiKit.view_width(self), 0.0, 760.0, false)
	_built_width = UiKit.view_width(self)
	var list_y := UiKit.scroll_place(_list_scroll) if is_instance_valid(_list_scroll) else 0
	var detail_y := UiKit.scroll_place(_detail_scroll) if is_instance_valid(_detail_scroll) else 0
	UiKit.clear(_root)
	_list_scroll = null
	_rows = null
	_pc_grid = null
	_detail_scroll = null
	var guide := UiKit.btn("Stat guide", UiKit.SECONDARY)
	guide.name = "StatGuideButton"
	guide.custom_minimum_size = Vector2(96, 44)
	guide.pressed.connect(_open_guide)
	# The top-bar back steps out of the player detail first, then leaves.
	var bar := UiKit.top_bar("Training", true, guide, Callable(self, "handle_back"))
	# Opaque behind the title and the button so the club's stripes never
	# show through the words, and a back and a Stat guide a thumb can hit.
	guide.custom_minimum_size = Vector2(96, GRID_TOUCH)
	var back := bar.find_child("TopBarBack", true, false) as Control
	if back != null:
		back.custom_minimum_size = Vector2(GRID_TOUCH, GRID_TOUCH)
	var backing := UiKit.panel(UiKit.PANEL, UiKit.Space.TIGHT, UiKit.RADIUS)
	backing.name = "TrainingHeader"
	backing.add_child(bar)
	_root.add_child(backing)
	var pc := _pc_mode()
	if pc != "":
		_build_pc(pc)
		return
	if _paged():
		# Training grid on a phone: the news, the tabs and the cards are one
		# page that scrolls as a whole (no list scrolling inside a page).
		var page := UiKit.vbox(UiKit.GAP)
		page.add_child(_summary())
		page.add_child(_list_panel())
		_list_scroll = UiKit.scroll(page)
		_list_scroll.name = "ListScroll"
		_list_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
		_root.add_child(_list_scroll)
		if not _bulk_selected.is_empty():
			# The group bar is docked under the page: it takes room from the
			# page's foot, so no card moves when it comes and goes.
			_root.add_child(_bulk_bar())
	else:
		_root.add_child(_summary())
	if _paged():
		pass
	elif _showing_detail and _selected != "":
		_root.add_child(_detail_panel())
	else:
		_root.add_child(_list_panel())
	UiKit.restore_scroll(_list_scroll, list_y)
	UiKit.restore_scroll(_detail_scroll, detail_y)


## Training on a PC (director's board, Batch 5, "A: one page"): on a window 640
## tall or more, the squad list sits beside the picked player; on a shorter one
## the screen is two stages, the squad and the player.
func _short_pc() -> bool:
	return UiKit.view_height(self) < 640.0


## "one", "squad" or "player" on a PC; "" on a phone.
func _pc_mode() -> String:
	if _pc_page and (not _wide or _short_pc()):
		# His full page carries over as his own page.
		_pc_page = false
		_showing_detail = true
	if not _wide:
		return ""
	if not _short_pc():
		return "player" if _pc_page else "one"
	return "player" if (_showing_detail and _selected != "") else "squad"


## A PC opens your best player rather than an empty panel (director,
## 2026-10-10: no empty space on a PC).
func _ensure_selected() -> void:
	if not GameState.list_player(_selected).is_empty() or GameState.my_list.is_empty():
		return
	var best: Dictionary = GameState.my_list[0]
	for q in GameState.my_list:
		if int(Rating.ovr(q, 0)) > int(Rating.ovr(best, 0)):
			best = q
	_selected = str(best["id"])


## The PC layout for `mode`: the player's full page, or the news band over the
## list beside the player ("one") or the list alone ("squad").
func _build_pc(mode: String) -> void:
	_ensure_selected()
	if mode == "one":
		# The player beside the list is the one picked: there is no page for Back to close.
		_showing_detail = false
	if mode == "player":
		_root.add_child(_pc_player(true))
		return
	_root.add_child(_band())
	if mode == "one":
		var body := UiKit.hbox(UiKit.Space.ROOM)
		body.name = "TrainingBody"
		body.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_root.add_child(body)
		body.add_child(_pc_list(true))
		body.add_child(_pc_player(false))
	else:
		_root.add_child(_pc_list(false))


## The week's news as one band across the top: the gear, how many rose and
## who, the training report and the season plan.
func _band() -> Control:
	var panel := UiKit.panel(UiKit.PANEL, UiKit.Space.PAD, 8)
	panel.name = "TrainingBand"
	var h := UiKit.hbox(UiKit.Space.LOOSE)
	panel.add_child(h)
	var hero := UiArt.view("training_gear", 64.0)
	if hero != null:
		hero.name = "TrainingHero"
		hero.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(hero)
	var report: Dictionary = GameState.last_training_report
	var played := int(report.get("count", 0)) > 0
	var rows: Array = GameState.training_rise_rows() if played else []
	var v := UiKit.vbox(UiKit.Space.THIN)
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(v)
	if not rows.is_empty():
		var key := _report_key(report, rows)
		var fresh := _counted_report != key
		_counted_report = key
		_wash_head(panel)
		var head := _results_head(report, rows.size(), fresh)
		for l in head.find_children("*", "Label", true, false):
			(l as Label).autowrap_mode = TextServer.AUTOWRAP_OFF
		v.add_child(head)
		var more := GameState.training_unlock_line()
		if more != "":
			var what := _news_line(more)
			what.name = "TrainingNews"
			v.add_child(what)
		var rl := _rise_list(rows, fresh) as GridContainer
		rl.columns = 1 if (_short_pc() or rows.size() < 3) else 2
		rl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		for r in rl.get_children():
			(r as Control).custom_minimum_size.x = 200
		h.add_child(rl)
	else:
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if played:
			v.add_child(UiKit.lbl(str(report.get("label", "Last game")), 15, UiKit.EMPH, true))
			var line := GameState.training_summary_line()
			var what: Control
			if line != "":
				what = _news_line(line)
			else:
				what = UiKit.lbl("No rating moved after the last game.", UiKit.SECONDARY, UiKit.MUTED)
			what.name = "TrainingNews"
			v.add_child(what)
		else:
			v.add_child(UiKit.lbl("No game played yet. Our players develop after every game.", UiKit.BODY, UiKit.EMPH, true))
	if played:
		var month := TrainingReportSheet.link(self, _open_to_learn)
		if month != null:
			month.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(month)
		else:
			var reserves := GameState.reserves_summary_line()
			if reserves != "":
				v.add_child(UiKit.lbl(reserves, UiKit.SECONDARY, UiKit.MUTED))
	var plan_line := SeasonPlanSheet.line(self, func(): _build())
	if plan_line != null:
		plan_line.size_flags_horizontal = Control.SIZE_SHRINK_END
		plan_line.custom_minimum_size.x = 250
		plan_line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(plan_line)
	return panel


## The squad: the tabs, the search and the group hint on one line, then every
## man as a one-line row in a band per position (_pc_fill).
## `compact`: the list beside the player: name and OVR, plus where he plays
## and stands when the boxes are wide (a 32:9 screen).
func _pc_list(compact: bool) -> Control:
	_pc_compact = compact
	var panel := UiKit.panel(UiKit.PANEL, UiKit.Space.PAD, 8)
	panel.name = "TrainingListPanel"
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	panel.add_child(v)
	var top := UiKit.hbox(UiKit.Space.LOOSE)
	v.add_child(top)
	var tabs := UiKit.hbox(0)
	tabs.name = "RoleTabs"
	top.add_child(tabs)
	for item in ROLE_TABS:
		var key := str(item[0])
		var b := UiKit.tab(str(GRID_TAB_NAMES[key]), _role == key)
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		_strengthen_tab(b, _role == key)
		b.custom_minimum_size.y = 40
		b.pressed.connect(_set_role.bind(key))
		tabs.add_child(b)
	var search := UiKit.search_field(_query)
	search.custom_minimum_size = Vector2(200, 40)
	search.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	search.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	search.text_changed.connect(func(text: String):
		_query = text
		_refresh_rows())
	top.add_child(search)
	var slot := UiKit.hbox(0)
	slot.name = "GroupSlot"
	slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slot.alignment = BoxContainer.ALIGNMENT_END
	if _bulk_selected.is_empty():
		var hint := UiKit.lbl("%s and hold a player to pick several." % ("Press" if ScreenLayout.is_touch() else "Click"),
				UiKit.SECONDARY, _soft())
		hint.name = "GroupHint"
		hint.autowrap_mode = TextServer.AUTOWRAP_OFF
		hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		slot.add_child(hint)
	else:
		slot.add_child(_bulk_bar())
	if compact:
		v.add_child(slot)
	else:
		top.add_child(slot)
	var grid := GridContainer.new()
	grid.name = "TrainingRows"
	grid.add_theme_constant_override("h_separation", UiKit.Space.LOOSE)
	grid.add_theme_constant_override("v_separation", int(PC_ROW_SEP))
	_pc_grid = grid
	var sc := UiKit.scroll(grid)
	sc.name = "ListScroll"
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list_scroll = sc
	v.add_child(sc)
	sc.resized.connect(_pc_fit.bind(sc))
	_pc_fill(grid)
	return panel


## When the list box is resized, counts the rows that fit and refills the
## grid if the count or the width changed.
func _pc_fit(sc: Control) -> void:
	if sc.size.y <= 0.0:
		return
	var fit := maxi(2, int((sc.size.y + PC_ROW_SEP) / (PC_ROW_H + PC_ROW_SEP)))
	if fit != _pc_fit_rows or absf(sc.size.x - _pc_area_w) > 1.0:
		_pc_fit_rows = fit
		_pc_area_w = sc.size.x
		if is_instance_valid(_pc_grid):
			_pc_fill.call_deferred(_pc_grid)


## A band per position (director, 2026-11-26: "B: band per position"): its
## head runs across the list and its men fill three across beneath it, best
## first. A list too long for the box goes four across (up to six) rather
## than scroll. Every band shares one grid of columns.
func _pc_fill(grid: GridContainer) -> void:
	if not is_instance_valid(grid):
		return
	UiKit.clear(grid)
	grid.columns = 1
	var groups: Array = []
	for role in ["RUCK", "MID", "DEF", "FWD"]:
		if _role != "" and _role != role:
			continue
		var group: Array = []
		for p in GameState.my_list:
			if _role == "" and str(p.get("role", "")) != role:
				continue
			if _role != "" and not Ratings.plays_role(p, role):
				continue
			if not _matches(p):
				continue
			group.append(p)
		if group.is_empty():
			continue
		group.sort_custom(func(a, b): return int(Rating.ovr(a)) > int(Rating.ovr(b)))
		groups.append([role, group])
	if groups.is_empty():
		grid.add_child(UiKit.lbl("No players match.", UiKit.NAME, UiKit.TEXT, true))
		return
	var n := 3
	while n < PC_BAND_MAX and _pc_band_lines(groups, n) > _pc_fit_rows:
		n += 1
	var colw := (_pc_area_w - float(UiKit.Space.LOOSE) * float(n - 1)) / float(n) if _pc_area_w > 0.0 else 300.0
	for g in groups:
		var role := str(g[0])
		var men: Array = g[1]
		grid.add_child(_pc_item(["head", "%s (%d)" % [UiKit.ROLE_LABEL[role], men.size()], role], colw))
		var band := GridContainer.new()
		band.name = "Band_" + role
		band.columns = n
		band.add_theme_constant_override("h_separation", UiKit.Space.LOOSE)
		band.add_theme_constant_override("v_separation", int(PC_ROW_SEP))
		band.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(band)
		for p in men:
			band.add_child(_pc_item(["p", p], colw))
		# The last row filled out, so its columns are the other bands' columns.
		for i in range((n - men.size() % n) % n):
			var gap := Control.new()
			gap.custom_minimum_size.y = PC_ROW_H
			gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
			band.add_child(gap)


## The lines the bands take at `n` across: a head each, then its rows.
func _pc_band_lines(groups: Array, n: int) -> int:
	var lines := 0
	for g in groups:
		lines += 1 + int(ceil((g[1] as Array).size() / float(n)))
	return lines


## One line: a position's head, or a man: name, position, OVR (a rise in
## green, as on his card), and in a wide column where he stands. A narrow
## column (six across at 960x540) keeps his name and drops the position word:
## his band already names it.
func _pc_item(it: Array, colw: float) -> Control:
	if str(it[0]) == "head":
		var head := UiKit.lbl(str(it[1]), UiKit.SECONDARY, UiKit.TEXT, true)
		# One name per band: siblings that share a name are renamed by Godot.
		head.name = "GroupHead_" + str(it[2])
		head.custom_minimum_size.y = PC_ROW_H
		head.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		return head
	var p: Dictionary = it[1]
	var id := str(p["id"])
	var in_group := _bulk_selected.has(id)
	var b := Button.new()
	b.name = "Trainee_" + id
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, PC_ROW_H)
	UiKit.paint_choice(b, in_group or (_bulk_selected.is_empty() and _pc_compact and id == _selected))
	var face := UiKit.hbox(UiKit.Space.CLOSE)
	face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	face.offset_left = 6
	face.offset_right = -6
	b.add_child(face)
	if in_group:
		var tick := _Tick.new()
		tick.name = "Ticked"
		face.add_child(tick)
	var full_name := GameDB.player_display_name(p)
	var n := UiKit.ellipsis(full_name, 13, UiKit.TEXT, true)
	n.name = "TraineeName"
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	n.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS_FORCE
	n.resized.connect(func():
		n.text = BenchDrawer._fit_name(full_name, n.size.x, n.get_theme_font_size("font_size")))
	face.add_child(n)
	if colw >= PC_POS_MIN_W:
		var pos := UiKit.line(_card_position(p), 12, UiKit.MUTED)
		pos.custom_minimum_size.x = 48
		pos.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		face.add_child(pos)
	var rise := _last_rise(id)
	var ovr := UiKit.line(("▲ " if rise.size() > 0 else "") + str(int(Rating.ovr(p))), 13,
			UiKit.GOOD if rise.size() > 0 else UiKit.TEXT, true)
	ovr.name = "Rating"
	ovr.custom_minimum_size.x = 38
	ovr.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ovr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	face.add_child(ovr)
	if colw >= (PC_STATUS_MIN_W_BESIDE if _pc_compact else PC_STATUS_MIN_W):
		# Where he stands (injured, omitted, reserves, developing); the name keeps the rest of the row.
		var status := _card_status(p, id, 132.0)
		var st := UiKit.ellipsis(str(status[0]), 12, status[1])
		st.custom_minimum_size.x = 132
		st.size_flags_horizontal = Control.SIZE_FILL
		st.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		face.add_child(st)
	b.tooltip_text = full_name
	_ignore_mouse(face)
	b.button_down.connect(_begin_player_hold.bind(id))
	b.set_meta(WordPress.OWN_HOLD, true)
	b.button_up.connect(_end_player_hold.bind(id))
	b.pressed.connect(_press_player.bind(id))
	return b


## The player: who he is on one line, then Development focus and Stat focus
## as two tabs, one at a time across the panel. `page`: the whole screen (his
## page); else the panel beside the list.
func _pc_player(page: bool) -> Control:
	var panel := UiKit.panel(UiKit.PANEL, UiKit.Space.PAD, 8)
	panel.name = "TrainingPlayer"
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if not page:
		panel.size_flags_stretch_ratio = 1.25
	var outer := UiKit.vbox(UiKit.Space.CLOSE)
	panel.add_child(outer)
	var p := GameState.list_player(_selected)
	if p.is_empty():
		return panel
	var head := UiKit.hbox(UiKit.Space.LOOSE)
	head.name = "PlayerHead"
	outer.add_child(head)
	if page:
		var back := UiKit.text_action("‹ All players", UiKit.BODY)
		back.name = "AllPlayers"
		back.pressed.connect(func():
			_showing_detail = false
			if _pc_page:
				_pc_page = false
				_advanced = false
			_build())
		head.add_child(back)
	var nh := _name_header(p)
	nh.clip_text = false
	head.add_child(nh)
	var duty := GameState.last_duty(_selected)
	var who := UiKit.line("%s  ·  %s" % [Ratings.role_tag(p), duty if duty != "" else "Not yet played"], 13, UiKit.MUTED)
	who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(who)
	var ovr := UiKit.line("OVR %d" % int(Rating.ovr(p)), 22, UiKit.EMPH, true)
	ovr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(ovr)
	var rise := _last_rise(_selected)
	var state := UiKit.line(GameState.development_state(p) + ("  ·  up from %d last game" % int(rise[0]) if rise.size() > 0 else ""), 14,
			UiKit.GOOD if rise.size() > 0 else UiKit.TEXT)
	state.name = "DevState"
	state.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(state)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(gap)
	var stats := _advanced and page
	var adv := UiKit.btn("Hide stats" if stats else "Stats", 13)
	adv.name = "AdvancedToggle"
	adv.custom_minimum_size = Vector2(96, 40)
	adv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	adv.pressed.connect(func():
		if not page:
			# Beside the list: his stats open on his full page.
			_advanced = true
			_pc_page = true
		elif _pc_page:
			# ...and Hide stats takes him back beside the list.
			_advanced = false
			_pc_page = false
		else:
			_advanced = not _advanced
		_build())
	head.add_child(adv)
	var chip_row := UiKit.hbox(UiKit.Space.ROOM)
	chip_row.name = "ChipRow"
	outer.add_child(chip_row)
	if not PlayerDNA.of(p).is_empty() or not PlayerDNA.other_traits(p).is_empty():
		# The chips flow: they need the row's width, or each wraps onto a line of its own.
		var chips := UiKit.trait_chips(p)
		chips.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip_row.add_child(chips)
	if stats:
		# His potential sits on the traits line, so the stats get its room.
		var pot := UiKit.line("Potential %d  ·  %s" % [int(p.get("potential", Rating.ovr(p))), _potential_note(p)], 12, UiKit.MUTED)
		pot.name = "PotentialLine"
		pot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		chip_row.add_child(pot)
	chip_row.visible = chip_row.get_child_count() > 0
	var foot := UiKit.vbox(UiKit.Space.CLOSE)
	outer.add_child(foot)
	var cols := UiKit.hbox(UiKit.Space.ROOM)
	cols.name = "PlayerColumns"
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(cols)
	if stats:
		cols.add_child(_pc_stats(p))
	else:
		# Two tabs, one half at full width, so every player fits with every word
		# (director, 2026-11-26: "A: two tabs for everyone").
		var tabs := UiKit.segmented("FocusTabs", [["dev", "Development focus"], ["stat", "Stat focus"]], _pc_tab,
				func(k: String):
					_pc_tab = k
					_build())
		outer.add_child(tabs)
		outer.move_child(tabs, cols.get_index())
		# The choices as a stat sheet, both tabs alike: three across beside the
		# list, four on the player stage.
		var across := 4 if page else 3
		if _pc_tab == "stat":
			var sf := _stat_focus_panel(p)
			sf.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			# The tab names it; its season stays.
			(sf.find_child("StatFocusTitle", true, false) as Label).text = "%d season" % GameState.season_year
			cols.add_child(sf)
			var pick := sf.find_child("StatFocusPick", true, false) as GridContainer
			if pick != null:
				_pc_sheet(pick, across, _focus_choice if _focus_choice != "" else GameState.stat_focus(p), p)
			# Sized to its words, not stretched across the panel.
			var lock := sf.find_child("StatFocusLock", true, false) as Control
			if lock != null:
				lock.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		else:
			var dev := _focus_box(p, true)
			dev.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			# The tab names it.
			(dev.find_child("FocusTitle", true, false) as Control).visible = false
			cols.add_child(dev)
			for g_name in ["PlayerPlan", "PlayerLearn"]:
				var g := dev.find_child(g_name, true, false) as GridContainer
				if g != null:
					_pc_sheet(g, across, GameState.plan_for(p), {})
	# The nearest Football DNA is a development note: the stats sheet takes
	# every line of a small window without it.
	var hint := null if stats else _trait_hint(p, true)
	if hint != null:
		foot.add_child(hint)
	var res_line := _reserves_line(duty)
	if res_line != null:
		foot.add_child(res_line)
	foot.visible = foot.get_child_count() > 0
	return panel


## A choice grid as a stat sheet (director, 2026-11-26: "A: stat sheet"): a
## row each, its words on the left and, for a stat, his number on the right,
## a thin rule under each; the chosen row outlined in white. `p`: the player
## whose stats the keys are (StatFocusPick); empty for the development plans.
func _pc_sheet(grid: GridContainer, across: int, chosen: String, p: Dictionary) -> void:
	grid.columns = across
	grid.add_theme_constant_override("h_separation", UiKit.Space.LOOSE)
	grid.add_theme_constant_override("v_separation", 0)
	var prefix := str(grid.name) + "_"
	for c in grid.get_children():
		var b := c as Button
		if b == null:
			continue
		var key := str(b.name).trim_prefix(prefix)
		var on := key == chosen
		var words := GameState.train_stat_label(key) if not p.is_empty() else b.text
		b.text = ""
		b.tooltip_text = words
		b.custom_minimum_size.y = PC_SHEET_ROW_H
		var sb := StyleBoxFlat.new()
		sb.content_margin_left = 12
		sb.content_margin_right = 12
		sb.bg_color = UiKit.SURFACE if on else Color(0, 0, 0, 0)
		sb.border_color = UiKit.TEXT if on else UiKit.LINE
		if on:
			sb.set_border_width_all(2)
			sb.set_corner_radius_all(UiKit.RADIUS)
		else:
			sb.border_width_bottom = 1
		for s in ["normal", "hover", "pressed", "hover_pressed"]:
			b.add_theme_stylebox_override(s, sb)
		var face := UiKit.hbox(UiKit.Space.CLOSE)
		face.name = "SheetRow"
		face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		face.offset_left = 12
		face.offset_right = -12
		b.add_child(face)
		var nm := UiKit.line(words, 14, UiKit.TEXT, on)
		nm.name = "SheetWords"
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nm.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		face.add_child(nm)
		if not p.is_empty():
			var num := UiKit.line(PlayerProfile.attr_text(p, key), 14, UiKit.TEXT, true)
			num.name = "SheetNumber"
			num.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			num.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			face.add_child(num)
		_ignore_mouse(face)
	# The last row filled out, so a short sheet keeps the columns of the one above.
	for i in range((across - grid.get_child_count() % across) % across):
		var gap := Control.new()
		gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		grid.add_child(gap)


## His background and every stat, as the Stats button shows them: two columns
## down then across, more (up to six) only when the box is too short for two.
func _pc_stats(p: Dictionary) -> Control:
	var v := UiKit.vbox(UiKit.Space.SLIM)
	v.name = "PlayerStats"
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var background := _background_line(p)
	if background != "":
		var bl := UiKit.lbl(background, 12, UiKit.MUTED)
		bl.name = "BackgroundLine"
		v.add_child(bl)
	var rows := _stat_list(p)
	var sc := ScrollContainer.new()
	sc.name = "StatBox"
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sc)
	var g := GridContainer.new()
	g.name = "StatColumns"
	g.add_theme_constant_override("h_separation", 16)
	g.add_theme_constant_override("v_separation", 2)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(g)
	var fill := func(k: int) -> void:
		for c in g.get_children():
			g.remove_child(c)
			c.queue_free()
		g.columns = k
		var per := int(ceil(rows.size() / float(k)))
		for i in range(per):
			for j in range(k):
				var idx := j * per + i
				if idx < rows.size():
					var r: Array = rows[idx]
					var sr := _stat_row(p, str(r[0]), str(r[1]), bool(r[2]))
					sr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					# A PC card keeps its words, with less air above and below them.
					var sb := (sr.get_theme_stylebox("panel") as StyleBoxFlat).duplicate() as StyleBoxFlat
					sb.content_margin_top = 4
					sb.content_margin_bottom = 5
					sr.add_theme_stylebox_override("panel", sb)
					(sr.get_child(0) as Control).add_theme_constant_override("separation", 2)
					g.add_child(sr)
				else:
					g.add_child(Control.new())
	fill.call(2)
	sc.resized.connect(func():
		await get_tree().process_frame
		if not is_instance_valid(g) or sc.size.y <= 0.0:
			return
		if g.get_combined_minimum_size().y > sc.size.y + 0.5 and g.columns < 6:
			fill.call(g.columns + 1)
			sc.resized.emit())
	return v


## The grid on a phone with the list open: one page, one scroll.
func _paged() -> bool:
	return not _wide and not (_showing_detail and _selected != "")


## The training gear beside the week's news (director, 2026-10-14: "Bigger,
## in real colours"): a blue tackle bag with a stack of orange cones, in its
## own colours. It may not push the list down or squeeze the news, so on a
## phone it is as tall as the news it stands beside and no wider than before;
## on a wide screen it leads the news from the left.
const HERO_NARROW := 72.0
## The gear picture's height on a wide screen.
const HERO_WIDE := 96.0


## The news panel: the gear picture (not on the compact phone list), the last
## game's risers or news line, the training report link or the reserves line,
## the season plan and the trade-off line.
func _summary() -> Control:
	var panel := UiKit.panel(UiKit.PANEL, UiKit.Space.ROOM, 8)
	var v := UiKit.vbox(UiKit.Space.THIN)
	# Training grid on a phone with the list open: the news in a line or two,
	# no picture and no standing explanation, so the cards get the screen.
	var compact := not _wide and not (_showing_detail and _selected != "")
	# Decoration: it stands on the panel's foot at the right and takes no tap.
	# Without the picture the news has the whole width, as before.
	var hero := UiArt.view("training_gear", HERO_WIDE if _wide else HERO_NARROW) if not compact else null
	if hero == null:
		panel.add_child(v)
	else:
		hero.name = "TrainingHero"
		hero.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var h := UiKit.hbox(UiKit.Space.LOOSE if _wide else UiKit.Space.PAD)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if _wide:
			h.add_child(hero)
			h.add_child(v)
		else:
			h.add_child(v)
			h.add_child(hero)
		panel.add_child(h)
	var report: Dictionary = GameState.last_training_report
	if int(report.get("count", 0)) > 0:
		var rows := GameState.training_rise_rows()
		if rows.is_empty():
			v.add_child(UiKit.lbl(str(report.get("label", "Last game")), 15, UiKit.EMPH, true))
			var line := GameState.training_summary_line()
			var what: Control
			if line != "":
				what = _news_line(line)
			else:
				what = UiKit.lbl("No rating moved after the last game.", UiKit.SECONDARY, UiKit.MUTED)
				what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			what.name = "TrainingNews"
			v.add_child(what)
		else:
			# Row V5, the proof screen for the new look: the risers lead as one
			# figure, then every one of them by name (director, 2026-10-19).
			var key := _report_key(report, rows)
			var fresh := _counted_report != key
			_counted_report = key
			_wash_head(panel)
			v.add_child(_results_head(report, rows.size(), fresh))
			var more := GameState.training_unlock_line()
			if more != "":
				var what := _news_line(more)
				what.name = "TrainingNews"
				v.add_child(what)
			v.add_child(_rise_list(rows, fresh))
		var month := TrainingReportSheet.link(self, _open_to_learn)
		if month != null:
			v.add_child(month)
		else:
			var reserves := GameState.reserves_summary_line()
			if reserves != "":
				v.add_child(UiKit.lbl(reserves, UiKit.SECONDARY, UiKit.MUTED))
	# The season plan in words, one tap from the season line.
	var plan_line := SeasonPlanSheet.line(self, func(): _build())
	if int(report.get("count", 0)) <= 0 and not (compact and plan_line != null):
		v.add_child(UiKit.lbl("No game played yet. Our players develop after every game.", UiKit.BODY, UiKit.EMPH, true))
	if plan_line != null:
		if compact:
			_plan_as_button(plan_line as Button)
		v.add_child(plan_line)
	# What it costs and what it buys, in one line (P-63). The compact phone
	# list leaves it to the intro and the player's page.
	if not compact:
		var trade := UiKit.lbl(GRID_TRADE_OFF_LINE, UiKit.SMALL, UiKit.TEXT)
		trade.name = "TrainingTradeOff"
		trade.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(trade)
	return panel


## This player's plans as taps: Position plan and his roles' archetypes. The
## chosen one is outlined. Positions he could learn have their own group
## (_learn_picker).
func _plan_picker(p: Dictionary, on_pick: Callable) -> Control:
	# A dual-role player's Position plan trains his first role: say which.
	var first := str(p.get("role", ""))
	var dual := str(p.get("role2", "")) != "" and str(p.get("role2", "")) != first
	var options := []
	for key in GameState.plans_for(p):
		if key.begins_with(GameState.LEARN_PREFIX):
			continue
		var label := GameState.train_plan_label(key)
		if key == "position" and dual:
			label = "By position (%s)" % PlayerProfile.role_word(first).to_lower()
		options.append([key, label])
	return UiKit.choice_grid("PlayerPlan", options, GameState.plan_for(p), 2, on_pick)


## The positions he could learn, under their own heading, so the training
## report's "Learn key forward" button lands on a "Learn key forward" choice
## (director, 2026-11-12: "i cant find the button to retrain them"). The rule
## is the report's (GameState.open_jobs): when the club already runs its two
## projects, it names who holds them instead of offering a tap. Null when he
## cannot learn one at all.
func _learn_picker(p: Dictionary, on_pick: Callable) -> Control:
	var learning := GameState.project_job(p)
	var open: Array = GameState.open_jobs(p)
	if learning == "" and open.is_empty():
		return null
	var v := UiKit.vbox(UiKit.Space.TIGHT)
	v.name = "LearnPosition"
	v.add_child(UiKit.lbl("Learn a new position", 12, UiKit.MUTED, true))
	var options := []
	for key in GameState.plans_for(p):
		if key.begins_with(GameState.LEARN_PREFIX):
			options.append([key, "Learn " + str(GameState.LEARN_JOBS[key.trim_prefix(GameState.LEARN_PREFIX)]["word"])])
	if options.is_empty():
		var names := []
		for q in GameState.my_list:
			if GameState.project_job(q) != "":
				names.append(GameDB.player_display_name(q))
		var words := []
		for j in open:
			words.append(str(GameState.LEARN_JOBS[j]["word"]))
		var full := UiKit.lbl("He can learn %s.\nTwo of our players are learning a position already: %s.\nHe can start when one of them finishes or stops." % [
				" or ".join(words), " and ".join(names)], 13, UiKit.TEXT)
		full.name = "LearnFull"
		full.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(full)
		return v
	if learning == "":
		# What a project costs, before the tap that starts it.
		var key0 := str(options[0][0])
		var text := GameState.train_plan_description(key0)
		if options.size() > 1:
			var word := str(GameState.LEARN_JOBS[key0.trim_prefix(GameState.LEARN_PREFIX)]["word"])
			text = text.replace("as %s %s instead" % ["an" if word.substr(0, 1) in ["a", "e", "i", "o", "u"] else "a", word],
					"in the new position instead")
		var cost := UiKit.lbl(text, 13, UiKit.TEXT)
		cost.name = "LearnCost"
		cost.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(cost)
	v.add_child(UiKit.choice_grid("PlayerLearn", options, GameState.plan_for(p), 2, on_pick))
	return v


## The line after a focus change: his OVR rise, banked development spent, or
## that it starts after the next game.
func _spend_notice(gains: Dictionary, ov_before: int, ov_after: int) -> String:
	if ov_after > ov_before:
		return "Focus changed. Banked development lifted his OVR from %d to %d." % [ov_before, ov_after]
	if not gains.is_empty():
		return "Focus changed. Banked development went straight into it."
	return "Focus changed. It starts after the next game."


## The season plan row as a button: outlined, a thumb tall, its second line in
## the text colour (it is a choice the coach makes, not small print).
func _plan_as_button(b: Button) -> void:
	b.flat = false
	_outline(b)
	b.custom_minimum_size.y = GRID_TOUCH + 8
	var inner := b.get_child(0) as Control
	if inner != null:
		inner.offset_left = 12
		inner.offset_right = -12
	var sub := b.find_child("SeasonPlanSub", true, false) as Label
	if sub != null:
		sub.add_theme_color_override("font_color", _soft())


## Helper text and quiet tabs that still read: between the muted grey and the
## text colour, nearer the text.
static func _soft() -> Color:
	return UiKit.MUTED.lerp(UiKit.TEXT, 0.7)


## The phone list: the position tabs, the search, the group hint or bar, and
## the rows (scrolling inside the panel unless the page scrolls).
func _list_panel() -> Control:
	var panel := UiKit.panel(UiKit.PANEL, UiKit.Space.ROOM, 8)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var paged := _paged()
	panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN if paged else Control.SIZE_EXPAND_FILL
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	panel.add_child(v)
	var tabs := UiKit.hbox(UiKit.Space.SLIM)
	tabs.name = "RoleTabs"
	v.add_child(tabs)
	for item in ROLE_TABS:
		var key := str(item[0])
		# Grid: sentence-case names, a thumb tall.
		var b := UiKit.tab(str(GRID_TAB_NAMES[key]), _role == key)
		_strengthen_tab(b, _role == key)
		b.pressed.connect(_set_role.bind(key))
		tabs.add_child(b)
	var search := UiKit.search_field(_query)
	search.text_changed.connect(func(text: String):
		_query = text
		_refresh_rows())
	v.add_child(search)
	if paged:
		var hint := UiKit.lbl(("Touch and hold a player to pick several." if UiKit.view_width(self) < 600.0
				else "Press and hold a player to pick several.") if _bulk_selected.is_empty()
				else "Tap a player to add him or take him out.", UiKit.SECONDARY, _soft())
		hint.name = "GroupHint"
		v.add_child(hint)
	else:
		# One slot for the hint and for the group bar: choosing players swaps
		# one for the other and the cards stay where they are.
		var slot := UiKit.vbox(0)
		slot.name = "GroupSlot"
		slot.custom_minimum_size.y = BAR_SLOT
		slot.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_child(slot)
		if _bulk_selected.is_empty():
			var hint := UiKit.lbl("Touch and hold a player to pick several." if UiKit.view_width(self) < 600.0
					else "Press and hold a player to pick several.", UiKit.SECONDARY, _soft())
			hint.name = "GroupHint"
			slot.add_child(hint)
		else:
			slot.add_child(_bulk_bar())
	var rows := UiKit.vbox(UiKit.Space.TIGHT)
	rows.name = "TrainingRows"
	_rows = rows
	if paged:
		v.add_child(rows)
	else:
		_list_scroll = UiKit.scroll(rows)
		_list_scroll.name = "ListScroll"
		v.add_child(_list_scroll)
	_fill_rows(rows)
	return panel


## A role tab a thumb tall, its words readable when it is not the chosen one
## and a firmer rule under the one that is.
static func _strengthen_tab(b: Button, active: bool) -> void:
	b.custom_minimum_size.y = GRID_TOUCH
	b.add_theme_color_override("font_color", UiKit.TEXT if active else _soft())
	if active:
		for state_name in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
			var sb := b.get_theme_stylebox(state_name).duplicate() as StyleBoxFlat
			sb.border_width_bottom = 4
			b.add_theme_stylebox_override(state_name, sb)


## Picks a position tab and rebuilds.
func _set_role(role: String) -> void:
	_role = role
	_build()


## Grid: the group bar on one row. The count, one outlined button per plan he
## can all take, Clear; it wraps only if the plans do not fit across.
func _bulk_bar() -> Control:
	var panel := UiKit.panel(UiKit.PANEL_ALT, UiKit.Space.CLOSE, 6)
	panel.name = "BulkTraining"
	var v := UiKit.vbox(UiKit.Space.TIGHT)
	panel.add_child(v)
	panel.custom_minimum_size.y = BAR_SLOT
	var flow := HFlowContainer.new()
	flow.name = "BulkRow"
	flow.add_theme_constant_override("h_separation", UiKit.Space.TIGHT)
	flow.add_theme_constant_override("v_separation", UiKit.Space.TIGHT)
	v.add_child(flow)
	var count := _bulk_selected.size()
	var head := UiKit.line("%d selected" % count, UiKit.SECONDARY, UiKit.TEXT, true)
	head.custom_minimum_size = Vector2(0, GRID_TOUCH)
	head.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	flow.add_child(head)
	for key in _bulk_plans():
		var b := UiKit.btn(_group_button_word(str(key)), UiKit.SECONDARY)
		b.name = "GroupPlan_%s" % str(key)
		b.custom_minimum_size.y = GRID_TOUCH
		_outline(b, 5)
		b.pressed.connect(_apply_bulk_plan.bind(str(key)))
		flow.add_child(b)
	var clear := UiKit.btn("Clear", UiKit.SECONDARY)
	clear.name = "ClearBulk"
	clear.custom_minimum_size.y = GRID_TOUCH
	_outline(clear, 5)
	clear.pressed.connect(func():
		_bulk_selected.clear()
		_notice = ""
		_build())
	flow.add_child(clear)
	if _notice != "":
		var note := UiKit.lbl(_notice, UiKit.SECONDARY, UiKit.GOOD)
		note.name = "BulkNotice"
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(note)
	return panel


## What a group button says: "By position" as it is; a role plan as the job
## it is, "Train as ruck", so it cannot be read as "set them to Ruck".
func _group_button_word(key: String) -> String:
	var label := GameState.train_plan_label(key)
	if key == "position":
		return label
	return "Train as %s" % label.to_lower()


## A secondary button that reads as a button on a dark panel: an outline, no
## fill.
static func _outline(b: Button, margin := 8) -> void:
	var rest := UiKit.style(Color.TRANSPARENT, margin, UiKit.RADIUS, UiKit.MUTED)
	var down := UiKit.style(UiKit.SURFACE, margin, UiKit.RADIUS, UiKit.TEXT)
	b.add_theme_stylebox_override("normal", rest)
	b.add_theme_stylebox_override("focus", rest)
	for state in ["hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(state, down)


## The plans every player in the group can take.
func _bulk_plans() -> Array:
	var ids: Array = _bulk_selected.keys()
	if ids.is_empty():
		return []
	var first := GameState.list_player(str(ids[0]))
	if first.is_empty():
		return []
	var common: Array = GameState.plans_for(first).duplicate()
	for raw_id in ids.slice(1):
		var p := GameState.list_player(str(raw_id))
		if p.is_empty():
			continue
		var valid: Array = GameState.plans_for(p)
		common = common.filter(func(key): return valid.has(key))
	return common


## Sets plan `key` for every player in the group who can take it and says how many changed.
func _apply_bulk_plan(key: String) -> void:
	var changed := 0
	var spent := 0
	for raw_id in _bulk_selected.keys():
		var id := str(raw_id)
		var p := GameState.list_player(id)
		if p.is_empty() or not GameState.plan_valid_for(p, key):
			continue
		var before_xp := int(p.get("xp", 0))
		GameState.set_player_plan(id, key)
		spent += maxi(0, before_xp - int(GameState.list_player(id).get("xp", 0)))
		changed += 1
	var label := GameState.train_plan_label(key)
	_notice = "%s set for %d %s." % [label, changed, "player" if changed == 1 else "players"]
	if spent > 0:
		_notice += " Banked development went straight into it."
	if is_inside_tree():
		_build()


## Adds the player to the group or takes him out, back on the list.
func _toggle_bulk(id: String) -> void:
	if _bulk_selected.has(id):
		_bulk_selected.erase(id)
	else:
		_bulk_selected[id] = true
	_showing_detail = false
	_notice = ""
	if is_inside_tree():
		_build()


## The held button may be rebuilt as soon as the long press fires. A
## suppression flag prevents its eventual pressed signal from immediately
## undoing the selection; the next fresh button-down clears that flag.
func _begin_player_hold(id: String) -> void:
	_suppress_open.erase(id)
	_hold_serial += 1
	var token := _hold_serial
	_hold_tokens[id] = token
	_press_scroll = _list_scroll.scroll_vertical if is_instance_valid(_list_scroll) else 0
	_press_pos = get_global_mouse_position()
	await get_tree().create_timer(LONG_PRESS_SECONDS).timeout
	if int(_hold_tokens.get(id, -1)) != token:
		return
	_hold_tokens.erase(id)
	if _moved_since_press():
		return
	_suppress_open[id] = true
	_toggle_bulk(id)


## Cancels the player's long press when the finger lifts.
func _end_player_hold(id: String) -> void:
	_hold_tokens.erase(id)


## A tap on a player: ignored when it reached his profile link, ended a long
## press or was a scroll; adds or removes him while a group is open; otherwise opens him.
func _press_player(id: String) -> void:
	# The press that opened his profile also reaches the row under it.
	var tap := find_child("Profile_" + id, true, false)
	if tap is Control and (tap as Control).is_visible_in_tree() and (tap as Control).get_global_rect().has_point(get_global_mouse_position()):
		return
	if _suppress_open.has(id):
		_suppress_open.erase(id)
		return
	if _moved_since_press():
		return
	if not _bulk_selected.is_empty():
		_toggle_bulk(id)
		return
	_open_player(id)


## The list scrolled, or the finger travelled, since it went down.
func _moved_since_press() -> bool:
	if is_instance_valid(_list_scroll) and absi(_list_scroll.scroll_vertical - _press_scroll) > 2:
		return true
	return get_global_mouse_position().distance_to(_press_pos) > DRAG_SLOP


## Refills the list after the search changes, rebuilding if there is no list.
func _refresh_rows() -> void:
	if is_instance_valid(_pc_grid):
		_pc_fill(_pc_grid)
		return
	if not is_instance_valid(_rows):
		_build()
		return
	_fill_rows(_rows)


## Fills the phone list: a heading per position with its count, then the
## players best first as cards one or two across. Says so when no one matches.
func _fill_rows(rows: Node) -> void:
	UiKit.clear(rows)
	var shown := 0
	for role in ["RUCK", "MID", "DEF", "FWD"]:
		if _role != "" and _role != role:
			continue
		var group: Array = []
		for p in GameState.my_list:
			# All: each player once, under his own position. A position tab:
			# everyone who can play there (Ratings.plays_role, the rule the
			# draft and selection use), so a MID/FWD is in both.
			if _role == "" and str(p.get("role", "")) != role:
				continue
			if _role != "" and not Ratings.plays_role(p, role):
				continue
			if not _matches(p):
				continue
			group.append(p)
		if group.is_empty():
			continue
		group.sort_custom(func(a, b): return int(Rating.ovr(a)) > int(Rating.ovr(b)))
		# A plain heading in the text colour: position is not a state, so
		# no green or gold here.
		var head := UiKit.lbl("%s (%d)" % [UiKit.ROLE_LABEL[role], group.size()], UiKit.SECONDARY + 1, UiKit.TEXT, true)
		head.name = "GroupHead"
		var air := Control.new()
		air.name = "GroupAir"
		air.custom_minimum_size.y = 6
		air.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rows.add_child(air)
		rows.add_child(head)
		var grid := UiKit.vbox(UiKit.Space.CLOSE)
		grid.name = "TrainingGrid"
		rows.add_child(grid)
		# Two across; an odd one out keeps a half-width card at the left and
		# its row leaves the other half empty, so every card is one width. At
		# a text size where a skill's name and rating can't fit half the row
		# ("Uncontested marking 99" at the largest phone text), one across.
		_across = 2 if _top_three_fits(_card_text_width(2)) else 1
		for i in range(0, group.size(), _across):
			var pair: Array = group.slice(i, i + _across)
			var line := UiKit.hbox(UiKit.Space.CLOSE)
			line.name = "GridRow"
			grid.add_child(line)
			for p in pair:
				line.add_child(_player_card(p))
				shown += 1
			if pair.size() < _across:
				var hole := Control.new()
				hole.name = "GridHole"
				hole.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				hole.mouse_filter = Control.MOUSE_FILTER_IGNORE
				line.add_child(hole)
	if shown == 0:
		rows.add_child(UiKit.lbl("No players match.", UiKit.NAME, UiKit.TEXT, true))


## Whether the player matches the search text.
func _matches(p: Dictionary) -> bool:
	var q := _query.strip_edges().to_lower()
	if q == "":
		return true
	return GameDB.player_search_text(p).to_lower().contains(q)


## Training grid: player cards, two across, every one
## the same width and height. Top to bottom: his position and rating, his name
## (two lines at most, one size), his best trait, his top three attributes, then where he is in his
## development, which is always the bottom line, so statuses sit level across
## a row whatever the names above them do. The club's colour tints the card and
## runs down its left edge. A tap on the card selects him, a
## long press starts a group (the chosen ones carry a tick), and his
## profile is one more tap away from his plan page.
func _player_card(p: Dictionary) -> Control:
	var id := str(p["id"])
	var in_group := _bulk_selected.has(id)
	var selected := in_group or (_bulk_selected.is_empty() and id == _selected)
	var card := UiKit.panel(UiKit.PANEL_ALT, 0, UiKit.RADIUS)
	card.add_theme_stylebox_override("panel", _card_style(selected, UiKit.club_ink(GameState.my_club)))
	card.name = "Card_" + id
	card.custom_minimum_size.y = _card_height()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_FILL
	var text_w := _card_text_width()
	var line_h := _card_line_h()
	var row := UiKit.hbox(0)
	card.add_child(row)
	var bar := ColorRect.new()
	bar.name = "ClubBar"
	bar.color = UiKit.club_ink(GameState.my_club)
	bar.custom_minimum_size = Vector2(CARD_BAR, 0)
	row.add_child(bar)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_left", CARD_PAD)
	pad.add_theme_constant_override("margin_right", CARD_PAD)
	pad.add_theme_constant_override("margin_top", CARD_PAD_V)
	pad.add_theme_constant_override("margin_bottom", CARD_PAD_V)
	row.add_child(pad)
	var v := UiKit.vbox(0)
	pad.add_child(v)
	# Row 1: where he plays, and his rating.
	var top := UiKit.hbox(UiKit.Space.TIGHT)
	top.custom_minimum_size.y = 22
	v.add_child(top)
	if in_group:
		var tick := _Tick.new()
		tick.name = "Ticked"
		top.add_child(tick)
	var pos := UiKit.line(_card_position(p), CARD_FS, UiKit.TEXT)
	pos.name = "Position"
	pos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pos.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.add_child(pos)
	var rise := _last_rise(id)
	var ovr_word := UiKit.line("OVR", CARD_FS, UiKit.MUTED)
	ovr_word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.add_child(ovr_word)
	var ovr := UiKit.line(("▲ " if rise.size() > 0 else "") + str(int(Rating.ovr(p))), UiKit.NAME,
			UiKit.GOOD if rise.size() > 0 else UiKit.TEXT, true)
	ovr.name = "Rating"
	ovr.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.add_child(ovr)
	# Middle: his name, and his trait under it, centred in the room between the
	# top row and the status, so a short name does not leave a hole. A player
	# with no trait keeps the trait line's room, so the names of a row sit at
	# one height (the confirmed name/second-line alignment defect).
	var mid := UiKit.vbox(UiKit.Space.SLIM)
	mid.name = "CardMiddle"
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(mid)
	var full_name := GameDB.player_display_name(p)
	var fitted := _fit_name(full_name, text_w)
	var nm := UiKit.name_label(str(fitted[0]), int(fitted[1]))
	nm.tooltip_text = full_name
	# A name fitted smaller keeps the full size's line, so it stays level too.
	nm.custom_minimum_size.y = UiKit.BOLD.get_height(UiKit.px(CARD_NAME_FS))
	nm.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	mid.add_child(nm)
	# His top DNA, else his first other trait (director 18 Dec 2026: the DNA
	# replace the old Football DNA).
	var dna_list := PlayerDNA.of(p)
	var trait_keys := PlayerDNA.other_traits(p)
	if not dna_list.is_empty():
		var first_dna: Dictionary = dna_list[0]
		var td := UiKit.ellipsis(PlayerDNA.label(first_dna), CARD_FS_LOW, UiKit.MUTED if PlayerDNA.dormant(first_dna)
				else (UiKit.LEGEND_INK if PlayerDNA.legend(first_dna) else UiKit.TEXT), true)
		td.name = "Trait"
		mid.add_child(td)
	elif not trait_keys.is_empty():
		var tr := UiKit.ellipsis(UiKit.trait_label(trait_keys[0]), CARD_FS_LOW,
				UiKit.BAD if Traits.is_bad(trait_keys[0]) else UiKit.TEXT, true)
		tr.name = "Trait"
		mid.add_child(tr)
	else:
		var room := UiKit.ellipsis(" ", CARD_FS_LOW, UiKit.TEXT, true)
		room.name = "TraitRoom"
		mid.add_child(room)
	# His top three rated attributes, as every card shows them (row 150).
	var three := PlayerSheet.top_three(p, CARD_FS_LOW)
	three.custom_minimum_size.y = PlayerSheet.top_three_height(CARD_FS_LOW)
	v.add_child(three)
	# Bottom: one status line, always last, in a lighter weight than the trait.
	var status := _card_status(p, id, text_w)
	var st := UiKit.ellipsis(str(status[0]), CARD_FS_LOW, status[1])
	st.name = "Status"
	st.custom_minimum_size.y = line_h
	st.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	v.add_child(st)
	_ignore_mouse(row)
	var b := UiKit.btn("", 14)
	b.name = "Trainee_" + id
	b.set_anchors_preset(Control.PRESET_FULL_RECT)
	var clear := UiKit.style(Color.TRANSPARENT, 0, UiKit.RADIUS)
	clear.set_border_width_all(0)
	for state_name in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		b.add_theme_stylebox_override(state_name, clear)
	b.button_down.connect(_begin_player_hold.bind(id))
	b.set_meta(WordPress.OWN_HOLD, true)
	b.button_up.connect(_end_player_hold.bind(id))
	b.pressed.connect(_press_player.bind(id))
	card.add_child(b)
	return card


## A tick in a light disc: the mark of a player picked for the group.
class _Tick extends Control:
	## Twenty units square, centred down, and it takes no tap.
	func _init() -> void:
		custom_minimum_size = Vector2(20, 20)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	## A light disc with a dark tick.
	func _draw() -> void:
		draw_circle(size * 0.5, 10.0, UiKit.TEXT)
		draw_polyline(PackedVector2Array([Vector2(5.5, 10.5), Vector2(8.8, 13.8), Vector2(14.5, 6.8)]),
				UiKit.PANEL_ALT, 2.4, true)


## The card's surface: the club's colour tinted into the card, square on the
## left where the club's bar sits; the chosen one is outlined in the text colour.
static func _card_style(selected: bool, club: Color) -> StyleBoxFlat:
	var surface := UiKit.tinted("card", club)
	var sb := UiKit.style(surface, 0, UiKit.RADIUS, UiKit.TEXT if selected else surface)
	sb.set_border_width_all(2 if selected else 0)
	sb.corner_radius_top_left = 0
	sb.corner_radius_bottom_left = 0
	return sb


## One line of card text, with its breathing room.
static func _card_line_h() -> float:
	return ceilf(UiKit.FONT.get_height(UiKit.px(CARD_FS_LOW))) + 1.0


## The same for every card: the room the fullest one needs (two lines of name,
## a trait, his top three, a status, and the top row), so no row differs from another.
static func _card_height() -> float:
	# Two lines of the label, with the gap the label puts between them.
	var name_h := ceilf(UiKit.BOLD.get_height(UiKit.px(CARD_NAME_FS))) * 2.0 + 4.0
	return ceilf(2.0 * CARD_PAD_V + UiKit.px(22) + name_h + 2.0 + _card_line_h() + _card_line_h()
			+ PlayerSheet.top_three_height(CARD_FS_LOW))


## How wide a card's words can run: the page less its margins and the list
## panel's padding, shared between the two cards, less the bar and the padding.
func _card_text_width(across := -1) -> float:
	var n := _across if across < 0 else across
	var row := UiKit.view_width(self) - 24.0 - 20.0
	if _wide:
		row = maxf(260.0, (UiKit.view_width(self) - 34.0) * 0.5 - 30.0)
	var card := (row - 6.0 * float(n - 1)) / float(n)
	return card - CARD_BAR - 2.0 * CARD_PAD


## Whether every skill's name and a two-figure rating fit on a card `width` wide.
static func _top_three_fits(width: float) -> bool:
	return PlayerSheet.top_three_fits(width, CARD_FS_LOW)


## "Mid +1": his own position, then how many more he can play. The full list
## is on his profile.
static func _card_position(p: Dictionary) -> String:
	var tags := Ratings.role_tag(p).split("/")
	var text: String = GRID_POS_NAME.get(tags[0], str(tags[0]).capitalize())
	if tags.size() > 1:
		text += " +%d" % (tags.size() - 1)
	return text


## [text, colour] for the status line: an injury first; otherwise where he is
## in the match-day squad and what he is training as, as much as fits.
func _card_status(p: Dictionary, id: String, width: float) -> Array:
	if int(p.get("injury_weeks", 0)) > 0:
		var wks := int(p["injury_weeks"])
		return ["Injured %d wk%s" % [wks, "" if wks == 1 else "s"], UiKit.BAD]
	var plan := GameState.plan_for(p)
	var texts: Array = []
	if plan == "position":
		texts.append(GameState.development_state(p).replace(" projected peak", " peak"))
	elif plan.begins_with(GameState.LEARN_PREFIX):
		var word := str(GameState.LEARN_JOBS[plan.trim_prefix(GameState.LEARN_PREFIX)]["word"])
		texts.append("Learning to play %s" % word)
		texts.append("Learning %s" % word)
	else:
		var label := GameState.train_plan_label(plan)
		texts.append("Training: %s" % label.to_lower())
		texts.append("Training: %s" % label.to_lower().split(" ")[-1])
		texts.append(label)
	var duty := str({"Interchange": "Bench", "Reserves": "Reserves", "Not selected": "Omitted"}.get(GameState.last_duty(id), ""))
	var options: Array = []
	if duty != "":
		for t in texts:
			options.append("%s · %s" % [duty, t])
		options.append(duty)
	options.append_array(texts)
	for o in options:
		if UiKit.FONT.get_string_size(str(o), HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(CARD_FS_LOW)).x <= width:
			return [o, _soft()]
	return [options.back(), _soft()]


## [name, size]: the whole name at the largest size that keeps it to two
## lines with no word cut; else his first names as initials; else the smallest
## size, where the label's own trim is the last resort.
static func _fit_name(text: String, width: float) -> Array:
	var sizes := [CARD_NAME_FS, 14, 13]
	var tries := [text]
	var parts := text.split(" ")
	if parts.size() > 1:
		var short := ""
		for i in range(parts.size() - 1):
			short += parts[i].substr(0, 1) + ". "
		tries.append(short + parts[parts.size() - 1])
	for t in tries:
		for fs in sizes:
			var size := UiKit.BOLD.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, width, UiKit.px(fs))
			if size.x <= width + 0.5 and size.y <= UiKit.BOLD.get_height(UiKit.px(fs)) * 2.0 + 1.0:
				return [t, fs]
	return [tries.back(), 13]


## His name at the head of the plan: tap it for his profile.
func _name_header(p: Dictionary) -> Control:
	var b := UiKit.btn(GameDB.player_display_name(p) + "  ›", 20)
	b.name = "PlayerNameLink"
	b.flat = true
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	for state in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		var flat := UiKit.style(Color.TRANSPARENT, 0, 0)
		flat.set_border_width_all(0)
		flat.content_margin_top = UiKit.Space.CLOSE
		flat.content_margin_bottom = UiKit.Space.CLOSE
		b.add_theme_stylebox_override(state, flat)
	b.clip_text = true
	b.custom_minimum_size.y = 44
	b.add_theme_color_override("font_color", UiKit.TEXT)
	b.pressed.connect(func(): NameLink.open(self, str(p["id"])))
	return b


## The last game's training news with each name a tap to his profile.
func _news_line(line: String) -> Control:
	var ids := {}
	for q in GameState.my_list:
		ids[GameDB.player_display_name(q)] = str(q["id"])
	return TraitLink.line(line, UiKit.SECONDARY, UiKit.GOOD, ids)


## The report the figures last counted up for: a figure counts once, when the
## news is new, not again on every tab or rebuild.
static var _counted_report := ""


## The report's label and rise rows as one key.
func _report_key(report: Dictionary, rows: Array) -> String:
	return "%s|%s" % [str(report.get("label", "")), str(rows)]


## Your club's colour washed down from the top of the news (style guide 2.2,
## atmosphere), fading out before the rows need the contrast.
func _wash_head(panel: Control) -> void:
	var lead := UiKit.team_wash()
	panel.draw.connect(func() -> void:
		var w := panel.size.x
		var h := minf(panel.size.y * 0.6, 150.0)
		var top := Color(lead, float(UiKit.TINT_SHARE["story"]))
		var none := Color(lead, 0.0)
		panel.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)]),
				PackedColorArray([top, top, none, none])))


## The headline: how many rose, as the screen's one big figure in your club's
## ink, the words beside it, the game under them and a club rule beneath.
func _results_head(report: Dictionary, n: int, fresh: bool) -> Control:
	var box := UiKit.vbox(UiKit.Space.CLOSE)
	box.name = "TrainingResultsHead"
	var h := UiKit.hbox(UiKit.Space.PAD)
	box.add_child(h)
	var fig := UiKit.figure(str(n), UiKit.HERO, UiKit.label_ink())
	fig.name = "TrainingRiseCount"
	fig.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(fig)
	if fresh:
		UiKit.count_up(fig, n, func(x: int) -> String: return str(x))
	var words := UiKit.vbox(0)
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(words)
	var says := UiKit.lbl("%s in OVR" % ("player rose" if n == 1 else "players rose"), UiKit.HEADING, UiKit.TEXT, true)
	says.name = "TrainingRiseWords"
	words.add_child(says)
	words.add_child(UiKit.lbl("After %s" % _game_words(str(report.get("label", ""))), UiKit.SECONDARY, UiKit.TEXT))
	var rule := ColorRect.new()
	rule.name = "TrainingClubRule"
	rule.color = UiKit.team_wash()
	rule.custom_minimum_size = Vector2(0, 2)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(rule)
	return box


## "Round 4" -> "round 4", "Last game" -> "the last game", "Elimination final"
## -> "the elimination final"; the Grand Final keeps its capitals.
func _game_words(label: String) -> String:
	if label == "" or label == "Last game":
		return "the last game"
	if label.begins_with("Round "):
		return "round " + label.substr(6)
	if label.contains("Grand Final"):
		return "the " + label
	return "the " + label.left(1).to_lower() + label.substr(1)


## Every player who rose, one row each, biggest rise first: his name (a tap to
## his profile) and "74 to 76" with the new rating as a figure in GOOD. The
## first row leads, larger, its figure counting up. One column on a phone, so a
## name never breaks; three on a PC.
func _rise_list(rows: Array, fresh: bool) -> Control:
	var grid := GridContainer.new()
	grid.name = "TrainingRises"
	grid.columns = 3 if _wide else 1
	grid.add_theme_constant_override("h_separation", UiKit.Space.GUTTER)
	grid.add_theme_constant_override("v_separation", UiKit.Space.SLIM)
	for i in range(rows.size()):
		grid.add_child(_rise_row(rows[i], i == 0, fresh))
	return grid


## One riser: his name as a link, "from to", his new OVR in green. The lead
## row is bigger and counts up when the news is new.
func _rise_row(r: Dictionary, lead: bool, fresh: bool) -> Control:
	var row := UiKit.hbox(UiKit.GAP)
	row.name = "Rise_" + str(r["id"])
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.custom_minimum_size = Vector2(240 if _wide else 0, 44 if lead else 30)
	var nm := NameLink.line(str(r["name"]), {str(r["name"]): str(r["id"])},
			UiKit.HEADING if lead else UiKit.BODY, UiKit.TEXT)
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nm.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(nm)
	var was := UiKit.line("%d to" % int(r["from"]), UiKit.SECONDARY, UiKit.TEXT)
	was.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(was)
	var now := UiKit.figure(str(r["to"]), UiKit.RATING if lead else UiKit.NUMBER, UiKit.GOOD)
	now.name = "RiseTo"
	now.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	# One figure column for every row, so each "to" and each figure line up.
	now.custom_minimum_size.x = 44
	now.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(now)
	if lead and fresh:
		UiKit.count_up(now, int(r["to"]), func(x: int) -> String: return str(x), UiKit.Motion.DUR_COUNT, int(r["from"]))
	return row


## [from, to] if training lifted his OVR after the last game, else [].
func _last_rise(id: String) -> Array:
	for r in (GameState.last_training_report.get("auto", {}) as Dictionary).get("rises", []):
		if str(r[0]) == id:
			return [int(r[1]), int(r[2])]
	return []


## A full senior game at this career's difficulty, to set the reserves
## figure against.
func _senior_game_xp() -> int:
	return GameState.XP_SENIOR_GAME


## From the training report: his page, scrolled to his new-position choices.
func _open_to_learn(id: String) -> void:
	_scroll_to_learn = true
	_open_player(id)


## Opens the player's page with its notices and choices cleared.
func _open_player(id: String) -> void:
	_selected = id
	_showing_detail = true
	_notice = ""
	_advanced = false
	_focus_choice = ""
	_focus_notice = ""
	_build()


## Scroll the player page so `c` shows (after layout has placed it).
func _bring_into_view(c: Control) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(c) and is_instance_valid(_detail_scroll):
		_detail_scroll.ensure_control_visible(c)


## The phone page for the picked player: back to all players, his name, role,
## OVR and state, traits, development and stat focus, then a Stats button
## that shows his potential, background and every stat.
func _detail_panel() -> Control:
	var panel := UiKit.panel(UiKit.PANEL, UiKit.Space.ROOM, 8)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size.x = 280
	var outer := UiKit.vbox(UiKit.Space.CLOSE)
	panel.add_child(outer)
	var p := GameState.list_player(_selected)
	if p.is_empty():
		outer.add_child(UiKit.lbl("Choose a player from the list.", UiKit.NAME, UiKit.TEXT, true))
		outer.add_child(UiKit.lbl("Open a player to choose what kind of footballer he develops into.", UiKit.SECONDARY, UiKit.MUTED))
		return panel
	var back := UiKit.btn("‹ All players", UiKit.BODY)
	back.pressed.connect(func():
		_showing_detail = false
		_build())
	outer.add_child(back)
	var body := UiKit.vbox(UiKit.Space.CLOSE)
	_detail_scroll = UiKit.scroll(body)
	_detail_scroll.name = "DetailScroll"
	outer.add_child(_detail_scroll)
	# Who he is and where he stands.
	body.add_child(_name_header(p))
	var duty := GameState.last_duty(_selected)
	body.add_child(UiKit.lbl("%s  ·  %s" % [Ratings.role_tag(p), duty if duty != "" else "Not yet played"],
			13, UiKit.MUTED))
	var standing := UiKit.hbox(UiKit.Space.ROOM)
	body.add_child(standing)
	standing.add_child(UiKit.line("OVR %d" % int(Rating.ovr(p)), 22, UiKit.EMPH, true))
	var rise := _last_rise(_selected)
	var state := GameState.development_state(p)
	var state_l := UiKit.lbl(state + ("  ·  up from %d last game" % int(rise[0]) if rise.size() > 0 else ""), 14,
			UiKit.GOOD if rise.size() > 0 else UiKit.TEXT)
	state_l.name = "DevState"
	state_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	state_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	standing.add_child(state_l)
	if not PlayerDNA.of(p).is_empty() or not PlayerDNA.other_traits(p).is_empty():
		body.add_child(UiKit.trait_chips(p))
	# The decision: what kind of footballer he becomes.
	body.add_child(_focus_box(p, false))
	body.add_child(_stat_focus_panel(p))
	# What is close, and what happened.
	var hint := _trait_hint(p)
	if hint != null:
		body.add_child(hint)
	var res_line := _reserves_line(duty)
	if res_line != null:
		body.add_child(res_line)
	# Everything else sits behind one button.
	var adv := UiKit.btn("Hide stats" if _advanced else "Stats", 13)
	adv.name = "AdvancedToggle"
	adv.custom_minimum_size = Vector2(0, 44)
	adv.pressed.connect(func():
		_advanced = not _advanced
		_build())
	body.add_child(adv)
	if _advanced:
		var pot := UiKit.lbl("Potential %d  ·  %s" % [int(p.get("potential", Rating.ovr(p))), _potential_note(p)],
				12, UiKit.MUTED)
		pot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_child(pot)
		var background := _background_line(p)
		if background != "":
			var bl := UiKit.lbl(background, 12, UiKit.MUTED)
			bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			body.add_child(bl)
		for r in _stat_list(p):
			body.add_child(_stat_row(p, str(r[0]), str(r[1]), bool(r[2])))
	return panel


## Development focus: what kind of footballer he becomes. A PC says here what
## the focus costs and buys, as a phone's news panel does.
func _focus_box(p: Dictionary, pc: bool) -> Control:
	var focus := UiKit.panel(UiKit.PANEL_ALT, UiKit.Space.ROOM, 8)
	focus.name = "DevelopmentFocus"
	var fv := UiKit.vbox(UiKit.Space.TIGHT)
	focus.add_child(fv)
	var title := UiKit.lbl("Development focus", 12, UiKit.MUTED, true)
	title.name = "FocusTitle"
	fv.add_child(title)
	if pc:
		var trade := UiKit.lbl(GRID_TRADE_OFF_LINE, UiKit.SMALL, UiKit.TEXT)
		trade.name = "TrainingTradeOff"
		trade.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		fv.add_child(trade)
	var plan := GameState.plan_for(p)
	var plan_name := UiKit.lbl(GameState.train_plan_label(plan), UiKit.HEADING, UiKit.EMPH, true)
	plan_name.name = "FocusName"
	fv.add_child(plan_name)
	var meaning := UiKit.lbl(GameState.train_plan_description(plan, str(p.get("role", "MID"))), 13, UiKit.TEXT)
	meaning.name = "FocusMeaning"
	meaning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fv.add_child(meaning)
	var progress := _project_line(p)
	if progress != "":
		var pl := UiKit.lbl(progress, UiKit.SECONDARY, UiKit.TEXT, true)
		pl.name = "ProjectProgress"
		pl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		fv.add_child(pl)
	var working := _working_on(p)
	if working != "":
		fv.add_child(UiKit.lbl("Working on: " + working, 12, UiKit.MUTED))
	var pid := str(p["id"])
	var on_pick := func(key: String):
		var q := GameState.list_player(pid)
		var before := int(Rating.ovr(q, 0))
		var gains := GameState.set_player_plan(pid, key)
		_notice = _spend_notice(gains, before, int(Rating.ovr(GameState.list_player(pid), 0)))
		_build()
	fv.add_child(_plan_picker(p, on_pick))
	var learn := _learn_picker(p, on_pick)
	if learn != null:
		fv.add_child(UiKit.spacer(UiKit.Space.CLOSE))
		fv.add_child(learn)
		if _scroll_to_learn:
			_scroll_to_learn = false
			_bring_into_view.call_deferred(learn)
	if _notice != "":
		fv.add_child(UiKit.lbl(_notice, UiKit.SECONDARY, UiKit.GOOD, true))
	return focus


## The trait he is closest to: "4 more durability and he's an Engine: tires
## 25% slower." Null when none is close. `short` (a PC): only the first part,
## "4 more durability and he's an Engine ›"; a click shows what it does.
func _trait_hint(p: Dictionary, short := false) -> Control:
	# Not the old Football DNA: his DNA replaced it on screen (director 18 Dec 2026).
	var close: Array = Traits.near(p).filter(func(n): return not PlayerDNA.old_dna(str(n["key"])))
	if close.is_empty():
		return null
	var n: Dictionary = close[0]
	var t_text := Traits.text(str(n["key"]))
	var near := "%d more %s and he's %s %s" % [int(n["gap"]), GameState.train_stat_label(str(n["stat"])).to_lower(),
			"an" if "AEIOU".contains(Traits.label(str(n["key"])).left(1)) else "a", Traits.label(str(n["key"]))]
	var hint := UiKit.lbl(near + ("  ›" if short else ": " + t_text.left(1).to_lower() + t_text.substr(1)), 12, UiKit.EMPH)
	hint.name = "TraitHint"
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	TraitLink.tappable(hint, str(n["key"]))
	return hint


## What the reserves gave him last game, against a senior game. Null unless
## he played in the reserves.
func _reserves_line(duty: String) -> Control:
	if duty != "Reserves":
		return null
	var res_line := UiKit.lbl("Developing in the reserves: +%d development points last game. A senior game is worth up to %d." % [
			GameState.xp_gain_for(_selected), _senior_game_xp()], 13, UiKit.MUTED)
	res_line.name = "ReservesLine"
	res_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return res_line


## Every stat as [key, label, useful in his position], the useful ones first.
func _stat_list(p: Dictionary) -> Array:
	var rows := []
	for row in GameState.TRAIN_STATS:
		rows.append([str(row[0]), str(row[1]), GameState.stat_useful_for(p, str(row[0]))])
	rows.sort_custom(func(a, b): return bool(a[2]) and not bool(b[2]))
	return rows


## One stat a season gets extra work (row 97, director 2026-11-06: "one stat
## focus per player per season, drills do the rest"). Tap a stat, then lock it
## in; it stays until the next season opens.
func _stat_focus_panel(p: Dictionary) -> Control:
	var box := UiKit.panel(UiKit.PANEL_ALT, UiKit.Space.ROOM, 8)
	box.name = "StatFocus"
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	box.add_child(v)
	var year := GameState.season_year
	var title := UiKit.lbl("Stat focus  ·  %d season" % year, 12, UiKit.MUTED, true)
	title.name = "StatFocusTitle"
	v.add_child(title)
	var current := GameState.stat_focus(p)
	if GameState.project_job(p) != "" and GameState.plan_for(p) == GameState.LEARN_PREFIX + GameState.project_job(p):
		var hold := UiKit.lbl("On hold while he learns a position. All his training goes into the new role.", 13, UiKit.TEXT)
		hold.name = "StatFocusHold"
		hold.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(hold)
		return box
	if GameState.focus_locked(p) and current != "":
		var name_l := UiKit.lbl("%s  %s" % [GameState.train_stat_label(current), PlayerProfile.attr_text(p, current)],
				UiKit.HEADING, UiKit.EMPH, true)
		name_l.name = "StatFocusName"
		v.add_child(name_l)
		var locked := UiKit.lbl("Locked in for %d. About a third of his training goes into %s. His development drills get the rest. Change it when the %d season opens." % [
				year, GameState.train_stat_label(current).to_lower(), year + 1], 13, UiKit.TEXT)
		locked.name = "StatFocusLocked"
		locked.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(locked)
		_focus_trait_line(v, p, current)
		if _focus_notice != "":
			v.add_child(UiKit.lbl(_focus_notice, UiKit.SECONDARY, UiKit.GOOD, true))
		return box
	var intro := "Extra work on one stat. About a third of his training goes into it. The rest goes into his development drills. Each point on one stat costs more as it climbs. So his OVR grows more slowly than with no stat focus. Locked in until the %d season." % [
			year + 1]
	if current != "":
		intro = "Last season's focus, %s, carries on until we lock one in for %d. " % [
				GameState.train_stat_label(current).to_lower(), year] + intro
	var il := UiKit.lbl(intro, 13, UiKit.TEXT)
	il.name = "StatFocusIntro"
	il.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(il)
	var options := []
	for key in GameState.focus_options(p):
		options.append([key, "%s %s" % [GameState.train_stat_label(key), PlayerProfile.attr_text(p, key)]])
	var chosen := _focus_choice if _focus_choice != "" else current
	v.add_child(UiKit.choice_grid("StatFocusPick", options, chosen, 2, func(key: String):
		_focus_choice = key
		_build()))
	_focus_trait_line(v, p, chosen)
	if chosen != "":
		var lock := UiKit.btn("Lock in %s for %d" % [GameState.train_stat_label(chosen).to_lower(), year], 15, true)
		lock.name = "StatFocusLock"
		lock.custom_minimum_size = Vector2(0, GRID_TOUCH)
		var pid := str(p["id"])
		lock.pressed.connect(func():
			var before := int(Rating.ovr(GameState.list_player(pid), 0))
			if GameState.set_stat_focus(pid, chosen):
				var after := int(Rating.ovr(GameState.list_player(pid), 0))
				_focus_notice = "Banked development lifted his OVR from %d to %d." % [before, after] if after > before else ""
			_focus_choice = ""
			_build())
		v.add_child(lock)
	return box


## The trait a focus grows him toward, as a fact (row 103): "Contested bull
## at 84 contested: 4 to go." Over seasons: the focus carries on until changed.
func _focus_trait_line(v: Control, p: Dictionary, stat: String) -> void:
	var ft := GameState.focus_trait(p, stat)
	# Not the old Football DNA: his DNA replaced it on screen (director 18 Dec 2026).
	if ft.is_empty() or PlayerDNA.old_dna(str(ft["key"])):
		return
	var key := str(ft["key"])
	var gap := int(ft["gap"])
	var named := Traits.label(key) + (", %s" % str(ft["tier"]) if ft.has("tier") else "")
	var text := "%s at %d %s: %s." % [named, int(ft["min"]),
			GameState.train_stat_label(stat).to_lower(),
			("%d to go" % gap) if gap > 0 else ("past the line, his career games hold the tier back" if ft.has("tier")
			else "past the line, but five Football DNA is the most a player carries")]
	var l := UiKit.lbl(text, 13, UiKit.EMPH, true)
	l.name = "StatFocusTrait"
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	TraitLink.tappable(l, key)
	v.add_child(l)


## "Week 3 of 8. As a key forward he rates 66, his own game 71: within 3 by
## week 8 and he can be picked there." The standard he is chasing, plainly.
static func _project_line(p: Dictionary) -> String:
	var job := GameState.project_job(p)
	if job == "":
		return ""
	var role := GameState.project_role(p)
	var there := GameState.rating_as(p, role)
	var own := int(Rating.ovr(p, 0))
	var head := "%s. As a %s he rates %d. In his own position, %d. " % [
		GameState.project_progress(p), str(GameState.LEARN_JOBS[job]["word"]), there, own]
	if there >= own - GameState.PROJECT_PASS:
		return head + "That is up to the standard. He can be picked there after week %d." % GameState.PROJECT_WEEKS
	return head + "Get within %d by week %d and he can be picked there." % [GameState.PROJECT_PASS, GameState.PROJECT_WEEKS]


## "Contested 72 · Disposal 64": what his plan is spending on.
func _working_on(p: Dictionary) -> String:
	var w: Dictionary = GameState.plan_weights(p)
	var keys := w.keys()
	keys.sort_custom(func(a, b): return float(w[a]) > float(w[b]))
	var bits: PackedStringArray = []
	for k in keys.slice(0, 3):
		bits.append("%s %s" % [GameState.train_stat_label(str(k)), PlayerProfile.attr_text(p, str(k))])
	return "  ·  ".join(bits)


## One stat as a card: the name and rating, what it does (or that it does
## little in his position), and a bar.
func _stat_row(p: Dictionary, key: String, label: String, useful := true) -> Control:
	var card := UiKit.panel(UiKit.PANEL_ALT, UiKit.GAP, 6)
	var v := UiKit.vbox(UiKit.Space.TIGHT)
	card.add_child(v)
	var cur := int((p["attr"] as Dictionary).get(key, 1))
	var h := UiKit.hbox(UiKit.GAP)
	v.add_child(h)
	var name := UiKit.ellipsis(label, UiKit.BODY, UiKit.TEXT, true)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(name)
	var value := UiKit.line(PlayerProfile.attr_text(p, key), UiKit.HEADING,
			PlayerSheet.attr_colour(float(cur)), true)
	value.custom_minimum_size.x = 32
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(value)
	var what := UiKit.lbl(StatGuide.short(key) if useful
			else "Does little for a %s in a match." % ROLE_NOUN.get(str(p.get("role", "MID")), "player"),
			12, UiKit.MUTED if useful else UiKit.BAD)
	what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(what)
	v.add_child(_bar(cur))
	return card


## A bar filled to `value` out of 99 in the rating's colour.
func _bar(value: int) -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(0, 8)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var track := ColorRect.new()
	track.color = Color(1, 1, 1, 0.10)
	track.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.add_child(track)
	var fill := ColorRect.new()
	fill.color = PlayerSheet.attr_colour(float(value))
	fill.set_anchors_preset(Control.PRESET_FULL_RECT)
	fill.anchor_right = clampf(float(value) / 99.0, 0.0, 1.0)
	holder.add_child(fill)
	for bar_part in [track, fill]:
		bar_part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return holder


## Lets taps pass through `node` and everything under it.
func _ignore_mouse(node: Control) -> void:
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		if child is Control:
			_ignore_mouse(child)


## What his potential means for his development now (Growth).
func _potential_note(p: Dictionary) -> String:
	var gap := int(p.get("potential", Rating.ovr(p))) - int(Rating.ovr(p))
	if gap <= 0:
		return "At his potential: each summer takes back part of what he trains past it."
	return "Every game he plays brings him closer."


## Where his POT comes from: draft pedigree and recent rated seasons.
func _background_line(p: Dictionary) -> String:
	var bits: PackedStringArray = []
	if p.has("drafted_pick"):
		var kind := str(p.get("drafted_type", "national"))
		bits.append("Pick %d, %d %s draft" % [int(p["drafted_pick"]), int(p.get("drafted_year", 0)),
				"national" if kind == "national" else kind])
	var seasons: PackedStringArray = []
	for season in p.get("history", []):
		if int(season[0]) >= 2023:
			seasons.append("%d  %d" % [int(season[0]), int(season[1])])
	if not seasons.is_empty():
		bits.append("Rated " + " · ".join(seasons))
	return "  ·  ".join(bits)
