class_name TrainingScene
extends Control
## Training. Every listed player is here. XP is personal and earned every
## game; each player's training plan spends it automatically after the game.

## Each position's word on the card of stats that "Does little for a ruck in a match".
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
## How far the PC panel had to shorten the focus cards to hold them all (_shorten_plans; 0: not
## at all), and whose cards those were.
var _plans_step := 0
var _plans_for := ""
## Whether the screen is wide enough for the PC layout, set on each build.
var _wide := false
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
## The least a row is tall; the rows share out whatever height the box has over that,
## up to PC_ROW_MAX.
const PC_ROW_H := 23.0
## A PC row easy to point at, 44 px on a 1080p screen: the list goes four across to get it.
const PC_ROW_EASY := 29.5
## The most a PC row is tall.
const PC_ROW_MAX := 34.0
## The gap between a PC list's rows.
const PC_ROW_SEP := 3.0
## A PC row's height at the last fill.
var _pc_row_h := PC_ROW_H


## The least a PC row is tall at this text size.
func _pc_least() -> float:
	return roundf(PC_ROW_H * UiKit.text_scale)


## The most men across a band before the list would need a scroll.
const PC_BAND_MAX := 6
## A choice on a PC: a click target, not a thumb's; less in a short window.
const PC_CHOICE_H := 40.0
const PC_CHOICE_SHORT_H := 36.0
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
## The PC list box's height at the last measure.
var _pc_area_h := 0.0
## The PC list's grid, null on a phone.
var _pc_grid: GridContainer = null
## How deep the news band last stood, for the group's bar that takes its place.
var _band_h := 0.0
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
			_plans_step = 0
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
		var l := UiKit.lbl(line, UiKit.SECONDARY, UiKit.TEXT)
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
	# A back and a Stat guide a thumb can hit.
	guide.custom_minimum_size = Vector2(96, GRID_TOUCH)
	var back := bar.find_child("TopBarBack", true, false) as Control
	if back != null:
		back.custom_minimum_size = Vector2(GRID_TOUCH, GRID_TOUCH)
	bar.name = "TrainingHeader"
	_root.add_child(bar)
	var pc := _pc_mode()
	if pc != "":
		_build_pc(pc)
		UiKit.restore_scroll(_detail_scroll, detail_y)
		return
	if _paged():
		# Training grid on a phone: the news, the tabs and the cards are one
		# page that scrolls as a whole (no list scrolling inside a page).
		var page := UiKit.vbox(UiKit.GAP)
		page.add_child(_summary())
		page.add_child(_list_panel())
		_list_scroll = UiKit.scroll(page)
		_list_scroll.name = "ListScroll"
		_root.add_child(_list_scroll)
		if not _bulk_selected.is_empty():
			# The group bar is docked under the page: it takes room from the
			# page's foot, so no card moves when it comes and goes.
			_root.add_child(_bulk_bar())
	else:
		_root.add_child(_detail_panel())
	UiKit.restore_scroll(_list_scroll, list_y)
	UiKit.restore_scroll(_detail_scroll, detail_y)


## Training on a PC (director's board, Batch 5, "A: one page"): on a window 640
## tall or more (more again at a larger text size), the squad list sits beside the
## picked player; on a shorter one the screen is two stages, the squad and the player.
func _short_pc() -> bool:
	return UiKit.view_height(self) < 640.0 * UiKit.text_scale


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
	var group := not _bulk_selected.is_empty()
	if mode == "squad" and group:
		# The group's bar stands where the news does, as deep, so no row moves.
		var bar := _bulk_bar()
		bar.custom_minimum_size.y = maxf(BAR_SLOT, _band_h)
		_root.add_child(bar)
	else:
		var band := _band()
		band.resized.connect(func() -> void: _band_h = band.size.y)
		_root.add_child(band)
	if mode == "one":
		var body := UiKit.hbox(UiKit.Space.ROOM)
		body.name = "TrainingBody"
		body.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_root.add_child(body)
		body.add_child(_pc_list(true))
		body.add_child(_pc_group() if group else _pc_player(false))
	else:
		_root.add_child(_pc_list(false))


## The week's news as one band across the top: the gear (where the window has the
## height for it), how many rose and who, the training report and the season plan.
func _band() -> Control:
	var panel := UiKit.panel(UiKit.PANEL, UiKit.Space.PAD, 8)
	panel.name = "TrainingBand"
	var h := UiKit.hbox(UiKit.Space.LOOSE)
	panel.add_child(h)
	var short := _short_pc()
	var hero := null if short else UiArt.view("training_gear", 64.0)
	if hero != null:
		hero.name = "TrainingHero"
		hero.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(hero)
	var report: Dictionary = GameState.last_training_report
	var played := int(report.get("count", 0)) > 0
	var rows: Array = GameState.training_rise_rows() if played else []
	var rises: GridContainer = null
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
		rises = _rise_list(rows, fresh) as GridContainer
		rises.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rises.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		for r in rises.get_children():
			(r as Control).custom_minimum_size.x = float(UiKit.px(RISE_W))
		h.add_child(rises)
	else:
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if played:
			v.add_child(UiKit.lbl(str(report.get("label", "Last game")), UiKit.BODY, UiKit.EMPH, true))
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
	var links := UiKit.vbox(UiKit.Space.CLOSE)
	links.name = "TrainingLinks"
	links.custom_minimum_size.x = float(UiKit.px(280))
	links.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if played:
		var month := TrainingReportSheet.link(self, _open_to_learn)
		if month != null:
			links.add_child(month)
		else:
			var reserves := GameState.reserves_summary_line()
			if reserves != "":
				v.add_child(UiKit.lbl(reserves, UiKit.SECONDARY, UiKit.MUTED))
	var plan_line := SeasonPlanSheet.line(self, func(): _build())
	if plan_line != null:
		links.add_child(plan_line)
	if links.get_child_count() > 0:
		h.add_child(links)
	else:
		links.free()
	if rises != null:
		# Two deep, in as many columns as the rest of the band leaves room for.
		var room := UiKit.view_width(self) - 2.0 * UiKit.Space.PAD
		rises.columns = 1
		# A small window at the largest text: the links give up width before the page grows past it.
		var over := panel.get_combined_minimum_size().x - room
		if over > 0.0 and is_instance_valid(links):
			links.custom_minimum_size.x = maxf(links.custom_minimum_size.x - over, LINKS_LEAST)
		room -= panel.get_combined_minimum_size().x - float(UiKit.px(RISE_W))
		var fit := floori((room + UiKit.Space.GUTTER) / (UiKit.px(RISE_W) + UiKit.Space.GUTTER))
		rises.columns = clampi(ceili(rows.size() / 2.0), 1, clampi(fit, 1, 3))
	return panel


## The least a riser takes in the PC's band: his name, what he was and what he is.
const RISE_W := 190
## The least its links take: "Training report" whole on one line.
const LINKS_LEAST := 200.0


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
	var hint := UiKit.fit_line(_group_hint(), UiKit.SECONDARY, _soft())
	hint.name = "GroupHint"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slot.add_child(hint)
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
	var fit := maxi(2, int((sc.size.y + PC_ROW_SEP) / (_pc_least() + PC_ROW_SEP)))
	if fit != _pc_fit_rows or absf(sc.size.x - _pc_area_w) > 1.0 or absf(sc.size.y - _pc_area_h) > 1.0:
		_pc_fit_rows = fit
		_pc_area_w = sc.size.x
		_pc_area_h = sc.size.y
		if is_instance_valid(_pc_grid):
			_pc_fill.call_deferred(_pc_grid)


## A band per position (director, 2026-11-26: "B: band per position"): its
## head runs across the list and its men fill three across beneath it, best
## first. Four across where three would make its rows thin (PC_ROW_EASY), and up
## to six rather than scroll. Every band shares one grid of columns.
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
	if _pc_area_h > 0.0 and _pc_area_h / float(_pc_band_lines(groups, n)) - PC_ROW_SEP < PC_ROW_EASY * UiKit.text_scale:
		n = 4
	while n < PC_BAND_MAX and _pc_band_lines(groups, n) > _pc_fit_rows:
		n += 1
	if _pc_band_lines(groups, n) > _pc_fit_rows:
		# It scrolls whatever it does: the names' room comes first then.
		n = 3 if _pc_compact or UiKit.text_scale > 1.2 else 4
	# Five and six across, and beside a player's page, the names need the gaps' room more
	# than the gaps do.
	var air: int = UiKit.Space.LOOSE if n < 5 and not _pc_compact else UiKit.GAP
	var colw := (_pc_area_w - float(air) * float(n - 1)) / float(n) if _pc_area_w > 0.0 else 300.0
	var lines := _pc_band_lines(groups, n)
	_pc_row_h = _pc_least()
	if _pc_area_h > 0.0:
		_pc_row_h = clampf(floorf(_pc_area_h / float(lines)) - PC_ROW_SEP, _pc_least(), PC_ROW_MAX * UiKit.text_scale)
	for g in groups:
		var role := str(g[0])
		var men: Array = g[1]
		grid.add_child(_pc_item(["head", UiKit.ROLE_LABEL[role], role, men.size()], colw))
		var band := GridContainer.new()
		band.name = "Band_" + role
		band.columns = n
		band.add_theme_constant_override("h_separation", air)
		band.add_theme_constant_override("v_separation", int(PC_ROW_SEP))
		band.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(band)
		for p in men:
			band.add_child(_pc_item(["p", p], colw))
		# The last row filled out, so its columns are the other bands' columns.
		for i in range((n - men.size() % n) % n):
			var gap := Control.new()
			gap.custom_minimum_size.y = _pc_row_h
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
		var head := UiKit.lbl("%s  ·  %d" % [it[1], int(it[3])], UiKit.BODY, UiKit.HEAD, true)
		# One name per band: siblings that share a name are renamed by Godot.
		head.name = "GroupHead_" + str(it[2])
		head.custom_minimum_size.y = _pc_row_h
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
	b.custom_minimum_size = Vector2(0, _pc_row_h)
	_paint_row(b, in_group or (_bulk_selected.is_empty() and _pc_compact and id == _selected))
	var face := UiKit.hbox(UiKit.Space.TIGHT)
	face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var side: int = UiKit.Space.TIGHT if _pc_compact else UiKit.Space.CLOSE
	face.offset_left = side
	face.offset_right = -side
	b.add_child(face)
	var n := UiKit.person_line(GameDB.player_display_name(p), UiKit.SMALL)
	n.name = "TraineeName"
	n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	face.add_child(n)
	if colw >= PC_POS_MIN_W:
		var pos := UiKit.line(_card_position(p), UiKit.SECONDARY, UiKit.MUTED)
		pos.custom_minimum_size.x = 48
		pos.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		face.add_child(pos)
	var rise := _last_rise(id)
	var ovr := UiKit.line(("▲ " if rise.size() > 0 else "") + str(int(Rating.ovr(p))), UiKit.BODY,
			UiKit.GOOD if rise.size() > 0 else UiKit.TEXT, true)
	ovr.name = "Rating"
	# Where nothing stands between the two, a long name runs up to the figure.
	ovr.custom_minimum_size.x = 38 if colw >= PC_POS_MIN_W else 0
	ovr.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ovr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	face.add_child(ovr)
	if in_group:
		# A picked man's tick stands where his rating does, which the group's page beside the
		# list has: his name keeps the room it had.
		var tick := _Tick.new()
		tick.name = "Ticked"
		face.add_child(tick)
		ovr.visible = not _pc_compact
	if colw >= (PC_STATUS_MIN_W_BESIDE if _pc_compact else PC_STATUS_MIN_W):
		# Where he stands (injured, omitted, reserves, developing); the name keeps the rest of the row.
		var status := _card_status(p, id, 122.0)
		var st := UiKit.ellipsis(str(status[0]), UiKit.SECONDARY, status[1])
		st.custom_minimum_size.x = 122
		st.size_flags_horizontal = Control.SIZE_FILL
		st.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		face.add_child(st)
	b.tooltip_text = GameDB.player_display_name(p)
	_ignore_mouse(face)
	b.button_down.connect(_begin_player_hold.bind(id))
	b.set_meta(WordPress.OWN_HOLD, true)
	b.button_up.connect(_end_player_hold.bind(id))
	b.pressed.connect(_press_player.bind(id))
	return b


## A man's row on the PC list: a card on the panel, lifted under the pointer; the chosen
## one lifted and outlined in the text colour.
static func _paint_row(b: Button, on: bool) -> void:
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		var lit: bool = on or state != "normal"
		var sb := UiKit.card_box(Color.TRANSPARENT, 0, UiKit.SURFACE if lit else UiKit.PANEL_ALT)
		if on:
			sb.set_border_width_all(2)
			sb.border_color = UiKit.TEXT
		b.add_theme_stylebox_override(state, sb)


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
	var ink := UiKit.club_ink(GameState.my_club)
	var num := UiParts.guernsey(int(p.get("num", 0)), ink, UiKit.RATING)
	num.visible = num.text != ""
	head.add_child(num)
	var words := UiKit.vbox(0)
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(words)
	# He and what he plays are one tap to his profile, on the PC as on a phone.
	words.name = "PlayerNameLink"
	words.custom_minimum_size.y = 44.0
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	NameLink.tappable(words, str(p["id"]))
	words.add_child(_name_header(p))
	var duty := GameState.last_duty(_selected)
	var rise := _last_rise(_selected)
	var says := UiKit.hbox(UiKit.Space.PAD)
	words.add_child(says)
	says.add_child(UiKit.line("%s  ·  %s" % [Ratings.role_tag(p), duty if duty != "" else "Not yet played"], UiKit.SECONDARY, UiKit.MUTED))
	var grows := PackedStringArray([GameState.development_state(p)])
	if rise.size() > 0:
		grows.insert(0, "%s  ·  up from %d last game" % [grows[0], int(rise[0])])
	var state := UiKit.fit_line(grows, UiKit.SECONDARY, UiKit.GOOD if rise.size() > 0 else UiKit.TEXT, true)
	state.name = "DevState"
	says.add_child(state)
	head.add_child(UiParts.rating_plates(int(Rating.ovr(p)), int(p.get("potential", Rating.ovr(p))), rise.size() > 0))
	var stats := _advanced and page
	var adv := UiKit.btn("Hide stats" if stats else "Stats", UiKit.SMALL)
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
		var pot := UiKit.line(_potential_note(p), UiKit.SECONDARY, UiKit.TEXT)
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
		var bar := UiKit.hbox(UiKit.Space.WIDE)
		bar.add_child(tabs)
		outer.add_child(bar)
		outer.move_child(bar, cols.get_index())
		# The stat focus has a figure on every choice and takes the panel. The development
		# focus has his attributes beside it: they are what the choice is made on.
		var dev := _pc_tab != "stat"
		if dev:
			var trade := _trade_off()
			trade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			trade.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			trade.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			bar.add_child(trade)
		var half := _focus_box(p, true, 3 if page else 2, _focus_fs(page)) if dev else _stat_focus_panel(p, 4 if page else 3, true)
		half.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		# Sized to its words, at the end of what it costs.
		var lock := half.find_child("StatFocusLock", true, false) as Control
		if lock != null:
			lock.size_flags_horizontal = Control.SIZE_SHRINK_END
			lock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			lock.custom_minimum_size.x = 260 if page else 180
			(lock as Button).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_detail_scroll = UiKit.scroll(half)
		_detail_scroll.name = "FocusScroll"
		cols.add_child(_detail_scroll)
		if dev:
			cols.add_theme_constant_override("separation", UiKit.Space.WIDE)
			cols.add_child(_pc_attributes(p, page))
			var whose := _selected + (" page" if page else "")
			if _plans_for != whose:
				_plans_for = whose
				_plans_step = 0
			for step in range(1, _plans_step + 1):
				_shorten_plans(half, step, page)
			_detail_scroll.resized.connect(_fit_plans.bind(_detail_scroll, half, page))
	var res_line := _reserves_line(duty)
	if res_line != null:
		foot.add_child(res_line)
	foot.visible = foot.get_child_count() > 0
	return panel


## The view height, at standard text, that sets a man's page in BODY.
const PC_ROOMY_H := 700.0
## The most a focus card, as a share of what it needs, and an attribute's row grow into a page with
## height to spare.
const PLAN_EASE := 1.3
const PC_ATTR_TALLEST := 28.0


## The type of a man's development focus on a PC: BODY on a page of his own with the height for it.
func _focus_fs(page: bool) -> int:
	return UiKit.BODY if page and UiKit.view_height(self) >= PC_ROOMY_H * UiKit.text_scale else UiKit.SECONDARY


## How wide the attributes are beside his development focus on a PC, in SECONDARY and in BODY. They
## widen with the text while that leaves the focus cards PC_CARDS_LEAST.
const PC_ATTR_W := {UiKit.SECONDARY: 272.0, UiKit.BODY: 316.0}
const PC_CARDS_LEAST := 640.0
## The room an attribute's name takes there, the longest ("One-on-one defence") whole.
const PC_ATTR_NAME_W := {UiKit.SECONDARY: 124.0, UiKit.BODY: 140.0}


## His attributes beside his development focus on a PC, each with its bar: the three it works
## on in the club's colour, then the ones that count where he plays, the rest quiet and last.
## As many as fit, and how many more Stats has; it has every one with what it does. `page`: he has
## the whole screen.
func _pc_attributes(p: Dictionary, page: bool) -> Control:
	var v := UiKit.vbox(UiKit.Space.TIGHT)
	v.name = "PlayerAttributes"
	var fs := _focus_fs(page)
	var wide: float = PC_ATTR_W[fs] * UiKit.text_scale
	if not page or UiKit.view_width(self) - wide < PC_CARDS_LEAST + UiKit.Space.APART * 2.0:
		wide = PC_ATTR_W[fs]
	v.custom_minimum_size.x = wide
	var head := UiKit.hbox(UiKit.GAP)
	v.add_child(head)
	var title := UiKit.subhead("Attributes")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var on := _worked_on(p)
	if not on.is_empty():
		head.add_child(UiKit.line("Working on", UiKit.SECONDARY, UiKit.label_ink(), true))
	var rows := UiParts.FitRows.new(UiKit.Space.HAIR)
	rows.name = "AttributeRows"
	rows.most = float(UiKit.px(PC_ATTR_TALLEST))
	v.add_child(rows)
	var rest := _stat_list(p)
	var stats := []
	for key in on:
		stats.append_array(rest.filter(func(s): return str(s[0]) == str(key)))
	stats.append_array(rest.filter(func(s): return not on.has(str(s[0]))))
	for s in stats:
		var key := str(s[0])
		var lit := on.has(key)
		var share := float((p["attr"] as Dictionary).get(key, 0)) / 99.0
		var ink := UiKit.label_ink() if lit else (UiKit.TEXT if bool(s[2]) else UiKit.FAINT)
		var row := UiParts.bar_row(str(s[1]), PlayerProfile.attr_text(p, key), share, ink, PC_ATTR_NAME_W[fs], fs, wide)
		row.name = "Attribute_" + key
		# Closer than a list of its own, so more of them fit.
		row.custom_minimum_size.y -= float(UiKit.px(4))
		var word := row.find_child("Name", true, false) as Label
		word.add_theme_color_override("font_color", ink if lit else (UiKit.TEXT if bool(s[2]) else UiKit.MUTED))
		if lit:
			word.add_theme_font_override("font", UiKit.BOLD)
		rows.add_child(row)
	var more := UiKit.line("", UiKit.SECONDARY, UiKit.MUTED)
	more.name = "MoreAttributes"
	rows.closing(more, func(n: int) -> void: more.text = "%d more in Stats" % n)
	return v


## The most a bar takes of a line of his stat sheet.
const STAT_BAR_MOST := 220.0


## His full page on a PC as a stat sheet: a line each, so his figures read down one column. The
## stat, its bar and figure, then what it does; the ones that do little where he plays come last,
## quiet, two across under a line that says so once.
func _pc_stats(p: Dictionary) -> Control:
	var v := UiKit.vbox(UiKit.Space.SLIM)
	v.name = "PlayerStats"
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var background := _background_line(p)
	if background != "":
		var bl := UiKit.lbl(background, UiKit.SECONDARY, UiKit.MUTED)
		bl.name = "BackgroundLine"
		v.add_child(bl)
	var list := UiKit.vbox(0)
	list.name = "StatSheetRows"
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var sc := UiKit.scroll(list)
	sc.name = "StatBox"
	v.add_child(sc)
	var fs := UiKit.SECONDARY if _short_pc() else UiKit.BODY
	var rows := _stat_list(p)
	var name_w := 0.0
	var longest := 0.0
	for r in rows:
		name_w = maxf(name_w, UiKit.BOLD.get_string_size(str(r[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(fs)).x)
		if bool(r[2]):
			longest = maxf(longest, UiKit.FONT.get_string_size(StatGuide.short(str(r[0])),
					HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(fs)).x)
	var bars: Array[Control] = []
	list.resized.connect(func() -> void: _fit_stat_bars(bars, list.size.x - ceilf(longest), ceilf(name_w)))
	for r in rows.filter(func(row): return bool(row[2])):
		var bar := _stat_bar(p, r, fs, ceilf(name_w))
		bars.append(bar)
		list.add_child(_stat_line(r, bar, fs))
	var idle := rows.filter(func(row): return not bool(row[2]))
	if idle.is_empty():
		return v
	var says := UiKit.lbl(_idle_words(p), fs, UiKit.TEXT, true)
	says.name = "IdleStats"
	says.size_flags_vertical = Control.SIZE_EXPAND_FILL
	says.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	list.add_child(says)
	var pair: HBoxContainer = null
	for i in range(idle.size()):
		if i % 2 == 0:
			pair = UiKit.hbox(UiKit.Space.WIDE)
			pair.size_flags_vertical = Control.SIZE_EXPAND_FILL
			list.add_child(pair)
		var bar := _stat_bar(p, idle[i], fs, ceilf(name_w))
		bars.append(bar)
		pair.add_child(bar)
	return v


## The bars of a stat sheet take the room (`left`) its longest sentence leaves beside it, so no
## sentence wraps while a bar has any to give. With too little for a bar the figure stands alone.
func _fit_stat_bars(bars: Array[Control], left: float, name_w: float) -> void:
	var rest := name_w + UiKit.px(28) + 2.0 * UiKit.Space.ROOM
	var bar_w := minf(left - rest - UiKit.Space.WIDE - 2.0, STAT_BAR_MOST)
	var shown := bar_w >= UiParts.BAR_LEAST
	for bar in bars:
		(bar.find_child("Meter", true, false) as Control).visible = shown
		bar.custom_minimum_size.x = rest + bar_w if shown else rest - UiKit.Space.ROOM


## One line of the stat sheet: the stat's name, bar and figure (`bar`), then what it does, over a rule.
func _stat_line(r: Array, bar: Control, fs: int) -> Control:
	var line := PanelContainer.new()
	line.name = "StatLine_" + str(r[0])
	line.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var sb := UiKit.style(Color.TRANSPARENT, 0, 0, UiKit.LINE)
	sb.set_border_width_all(0)
	sb.border_width_bottom = 1
	line.add_theme_stylebox_override("panel", sb)
	var h := UiKit.hbox(UiKit.Space.WIDE)
	line.add_child(h)
	h.add_child(bar)
	var does := UiKit.lbl(StatGuide.short(str(r[0])), fs, UiKit.TEXT)
	does.name = "Does"
	does.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	does.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(does)
	return line


## A stat's name, bar and figure on the stat sheet; _fit_stat_bars gives every line the same width.
## One that does little where he plays is quiet.
func _stat_bar(p: Dictionary, r: Array, fs: int, name_w: float) -> Control:
	var key := str(r[0])
	var cur := float((p["attr"] as Dictionary).get(key, 1))
	var row := UiParts.bar_row(str(r[1]), PlayerProfile.attr_text(p, key), cur / 99.0,
			PlayerSheet.attr_colour(cur) if bool(r[2]) else UiKit.FAINT, 0.0, fs)
	var nm := row.find_child("Name", true, false) as Label
	nm.custom_minimum_size.x = name_w
	if bool(r[2]):
		nm.add_theme_font_override("font", UiKit.BOLD)
	else:
		nm.add_theme_color_override("font_color", UiKit.MUTED)
	row.custom_minimum_size.y = UiKit.px(fs) + UiKit.Space.THIN
	return row


## The grid on a phone with the list open: one page, one scroll.
func _paged() -> bool:
	return not _wide and not (_showing_detail and _selected != "")


## The phone's news: the last game's risers or its news line, the training report or
## the reserves line, and the season plan. No picture and no standing explanation, so
## the players get the screen; what a focus costs and buys is on his page and in the
## intro.
func _summary() -> Control:
	var v := UiKit.vbox(UiKit.GAP)
	v.name = "TrainingSummary"
	var report: Dictionary = GameState.last_training_report
	var played := int(report.get("count", 0)) > 0
	var plan_line := SeasonPlanSheet.line(self, func(): _build())
	if played or plan_line == null:
		var panel := UiKit.panel(UiKit.PANEL, UiKit.Space.PAD)
		v.add_child(panel)
		var news := UiKit.vbox(UiKit.Space.TIGHT)
		panel.add_child(news)
		_news(news, panel, report, played)
	if played:
		var month := TrainingReportSheet.link(self, _open_to_learn)
		if month != null:
			v.add_child(month)
	if plan_line != null:
		v.add_child(plan_line)
	return v


## What the last game's training did, into `v`: who rose, the biggest first (row V5: the
## risers lead as one figure, then every one of them by name, director 2026-10-19), or
## the news in a line.
func _news(v: VBoxContainer, panel: Control, report: Dictionary, played: bool) -> void:
	if not played:
		v.add_child(UiKit.lbl("No game played yet. Our players develop after every game.", UiKit.BODY, UiKit.EMPH, true))
		return
	var rows := GameState.training_rise_rows()
	if rows.is_empty():
		v.add_child(UiKit.lbl(str(report.get("label", "Last game")), UiKit.H2, UiKit.EMPH, true))
		var line := GameState.training_summary_line()
		var what: Control = _news_line(line) if line != "" else UiKit.lbl("No rating moved after the last game.", UiKit.BODY, UiKit.TEXT)
		what.name = "TrainingNews"
		v.add_child(what)
	else:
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
	if TrainingReport.current(GameState).is_empty():
		var reserves := GameState.reserves_summary_line()
		if reserves != "":
			v.add_child(UiKit.lbl(reserves, UiKit.SECONDARY, UiKit.MUTED))


## The kinds of footballer he could become, a card each (_plan_card), his own ticked. Positions
## he could learn have their own group (_learn_picker).
func _plan_picker(p: Dictionary, on_pick: Callable, fs := UiKit.SECONDARY) -> Control:
	# A dual-role player's Position plan trains his first role: say which.
	var first := str(p.get("role", ""))
	var dual := str(p.get("role2", "")) != "" and str(p.get("role2", "")) != first
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.name = "PlayerPlan"
	for key in GameState.plans_for(p):
		if key.begins_with(GameState.LEARN_PREFIX):
			continue
		var label := GameState.train_plan_label(key)
		if key == "position" and dual:
			label = "By position (%s)" % PlayerProfile.role_word(first).to_lower()
		var b := _plan_card(key, label, GameState.train_plan_description(key, first if first != "" else "MID"), [p], fs)
		b.name = "PlayerPlan_" + key
		b.pressed.connect(on_pick.bind(key))
		v.add_child(b)
	return v


## One development focus to tap: its name ("PlanName"), what it makes of a player ("PlanSays",
## in `fs`) and the stats it works most on ("PlanWorks"): with his figures when `men` is one
## player, by name for several. Ticked when every one of them trains it.
func _plan_card(key: String, label: String, says: String, men: Array, fs := UiKit.SECONDARY) -> UiParts.RowButton:
	var b := UiParts.RowButton.new()
	b.dress()
	var on := men.all(func(p: Dictionary) -> bool: return GameState.plan_for(p) == key)
	UiKit.paint_choice(b, on, true)
	b.set_meta("on", on)
	var words := UiKit.vbox(UiKit.Space.HAIR)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	b.row.add_child(words)
	var nm := UiKit.lbl(label, UiKit.NAME, UiKit.TEXT, true)
	nm.name = "PlanName"
	words.add_child(nm)
	var line := UiKit.lbl(says, fs, UiKit.TEXT)
	line.name = "PlanSays"
	words.add_child(line)
	var one: Dictionary = men[0] if men.size() == 1 else {}
	# By position trains each of several by his own.
	var keys: Array = _worked_on(one, key) if not one.is_empty() or key != "position" else []
	if not keys.is_empty():
		var ink := UiKit.label_ink(UiKit.SURFACE) if on else UiKit.MUTED
		var facts := keys.map(func(k: String) -> Array:
			return [GameState.train_stat_label(k), "" if one.is_empty() else PlayerProfile.attr_text(one, k)])
		var works := UiParts.fact_line(facts, UiKit.SECONDARY, ink)
		works.name = "PlanWorks"
		var lead := UiKit.line("Works most on", UiKit.SECONDARY, UiKit.MUTED)
		works.add_child(lead)
		works.move_child(lead, 0)
		words.add_child(works)
	_ignore_mouse(b.get_child(0))
	return b


## Every option's key: they are all the coach's to pick, so all read in full.
static func _keys_of(options: Array) -> Array:
	return options.map(func(o): return str(o[0]))


## The positions he could learn, under their own heading, so the training
## report's "Learn key forward" button lands on a "Learn key forward" choice
## (director, 2026-11-12: "i cant find the button to retrain them"). The rule
## is the report's (GameState.open_jobs): when the club already runs its two
## projects, it names who holds them instead of offering a tap. Null when he
## cannot learn one at all.
func _learn_picker(p: Dictionary, on_pick: Callable, across := 2, fs := UiKit.SECONDARY) -> Control:
	var learning := GameState.project_job(p)
	var open: Array = GameState.open_jobs(p)
	if learning == "" and open.is_empty():
		return null
	var v := UiKit.vbox(UiKit.Space.TIGHT)
	v.name = "LearnPosition"
	if learning != "":
		# He is learning one: that card alone, with how far he has come.
		var key := GameState.LEARN_PREFIX + learning
		var grid := UiKit.vbox(0)
		grid.name = "PlayerLearn"
		v.add_child(grid)
		var card := _plan_card(key, GameState.train_plan_label(key), GameState.train_plan_description(key), [p], fs)
		card.name = "PlayerLearn_" + key
		card.pressed.connect(on_pick.bind(key))
		var progress := UiKit.lbl(_project_line(p), fs, UiKit.TEXT, true)
		progress.name = "ProjectProgress"
		card.under(progress)
		progress.visible = progress.text != ""
		grid.add_child(card)
		return v
	var head := UiKit.subhead("Learn a new position")
	head.name = "LearnHead"
	v.add_child(head)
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
				" or ".join(words), " and ".join(names)], fs if _wide else UiKit.SECONDARY, UiKit.TEXT)
		full.name = "LearnFull"
		full.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(full)
		return v
	# What a project costs, before the tap that starts it: a point for each part of it on a
	# phone, one line on a PC, which has little height to give.
	var said := _learn_cost(str(options[0][0]), options.size() > 1)
	var cost: Control = UiKit.lbl(said, fs, UiKit.TEXT) if _wide else _learn_points(said)
	cost.name = "LearnCost"
	v.add_child(cost)
	v.add_child(UiKit.choice_grid("PlayerLearn", options, GameState.plan_for(p), across, on_pick, _keys_of(options)))
	return v


## What learning a position costs, a point for each part of the sentence that says it.
static func _learn_points(said: String) -> VBoxContainer:
	var v := UiKit.vbox(UiKit.Space.THIN)
	for part in said.trim_suffix(".").replace(": ", ". ").split(". ", false):
		v.add_child(UiParts.point(UiKit.lbl(part.substr(0, 1).to_upper() + part.substr(1), UiKit.SECONDARY, UiKit.TEXT)))
	return v


## What learning the position of plan `key` costs; `several`: told for any of the positions
## he can choose from, not that one by name.
static func _learn_cost(key: String, several: bool) -> String:
	var text := GameState.train_plan_description(key)
	if not several:
		return text
	var word := str(GameState.LEARN_JOBS[key.trim_prefix(GameState.LEARN_PREFIX)]["word"])
	return text.replace("as %s %s alongside" % ["an" if word.substr(0, 1) in ["a", "e", "i", "o", "u"] else "a", word],
			"in the new position alongside")


## The line after a focus change: his OVR rise, banked development spent, or
## that it starts after the next game.
func _spend_notice(gains: Dictionary, ov_before: int, ov_after: int) -> String:
	if ov_after > ov_before:
		return "Focus changed. Banked development lifted his OVR from %d to %d." % [ov_before, ov_after]
	if not gains.is_empty():
		return "Focus changed. Banked development went straight into it."
	return "Focus changed. It starts after the next game."


## Helper text and quiet tabs that still read: between the muted grey and the
## text colour, nearer the text.
static func _soft() -> Color:
	return UiKit.MUTED.lerp(UiKit.TEXT, 0.7)


## The phone list: the position tabs, the search, the group hint and the rows, straight
## on the page (one page, one scroll; the group bar is docked under it).
func _list_panel() -> Control:
	var v := UiKit.vbox(UiKit.GAP)
	v.name = "TrainingListPanel"
	var tabs := UiKit.hbox(0)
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
	var hint := UiKit.lbl(_group_hint()[0], UiKit.SECONDARY, _soft())
	hint.name = "GroupHint"
	v.add_child(hint)
	var rows := UiKit.vbox(UiKit.GAP)
	rows.name = "TrainingRows"
	_rows = rows
	v.add_child(rows)
	_fill_rows(rows)
	return v


## A role tab a thumb tall, its words readable when it is not the chosen one.
static func _strengthen_tab(b: Button, active: bool) -> void:
	b.custom_minimum_size.y = GRID_TOUCH
	b.add_theme_color_override("font_color", UiKit.TEXT if active else _soft())


## Picks a position tab and rebuilds.
func _set_role(role: String) -> void:
	_role = role
	_build()


## How a group is started, or added to once there is one.
func _group_hint() -> PackedStringArray:
	if not _bulk_selected.is_empty():
		return PackedStringArray(["%s a player to add him or take him out." % ScreenLayout.tap_word(),
				"%s to add him or take him out." % ScreenLayout.tap_word()])
	return PackedStringArray(["%s and hold a player to pick several." % ("Press" if _pc_mode() != "" else "Touch"),
			"Hold a player to pick several.", "Hold to pick several."])


## The picked players' page, beside the list on a PC where the one player's stands: how many
## there are, what they can all train as (a tap sets it for every one of them), and each of
## them with what he trains now.
func _pc_group() -> Control:
	var panel := UiKit.panel(UiKit.PANEL, UiKit.Space.PAD, 8)
	panel.name = "BulkTraining"
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.size_flags_stretch_ratio = 1.25
	var v := UiKit.vbox(UiKit.Space.PAD)
	panel.add_child(v)
	var head := UiKit.hbox(UiKit.Space.LOOSE)
	v.add_child(head)
	var count := _bulk_selected.size()
	var title := UiKit.heading("%d %s picked" % [count, "player" if count == 1 else "players"])
	title.name = "BulkCount"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(_clear_bulk(PC_CHOICE_H))
	var cols := UiKit.hbox(UiKit.Space.WIDE)
	cols.name = "BulkColumns"
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(cols)
	var men := _picked_men()
	_detail_scroll = UiKit.scroll(_group_choices(men))
	_detail_scroll.name = "FocusScroll"
	cols.add_child(_detail_scroll)
	cols.add_child(_group_men(men))
	return panel


## The players picked for the group, in the order they were picked.
func _picked_men() -> Array:
	var men: Array = []
	for id in _bulk_selected:
		var p := GameState.list_player(str(id))
		if not p.is_empty():
			men.append(p)
	return men


## What all of `men` can train as, each with what it does; the one they are all on is marked.
## The positions they could all learn follow, with what learning costs.
func _group_choices(men: Array) -> Control:
	var v := UiKit.vbox(UiKit.GAP)
	v.name = "BulkRow"
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(UiKit.section("Development focus"))
	if _notice != "":
		v.add_child(_bulk_notice())
	var plans := _bulk_plans()
	# One line of work between them: what training by position means is told for it.
	var role := str(men[0].get("role", "")) if not men.is_empty() else ""
	if men.any(func(p: Dictionary) -> bool: return str(p.get("role", "")) != role):
		role = ""
	var learn := []
	for raw in plans:
		var key := str(raw)
		if key.begins_with(GameState.LEARN_PREFIX):
			learn.append([key, "Learn " + str(GameState.LEARN_JOBS[key.trim_prefix(GameState.LEARN_PREFIX)]["word"])])
			continue
		var b := _plan_card(key, GameState.train_plan_label(key), GameState.train_plan_description(key, role), men)
		b.name = "GroupPlan_" + key
		b.pressed.connect(_apply_bulk_plan.bind(key))
		v.add_child(b)
	if role == "" and plans.size() == 1:
		v.add_child(UiKit.lbl("Pick players of one position to give them its own focuses.", UiKit.SECONDARY, UiKit.TEXT))
	if learn.is_empty():
		return v
	v.add_child(UiKit.spacer(UiKit.Space.TIGHT))
	v.add_child(UiKit.subhead("Learn a new position"))
	v.add_child(UiKit.lbl(_learn_cost(str(learn[0][0]), learn.size() > 1), UiKit.SECONDARY, UiKit.TEXT))
	var free := GameState.PROJECT_MAX - GameState.active_projects()
	if men.size() > free:
		v.add_child(UiKit.lbl("Only the first %s: a club trains %d new positions at a time." % [
				"one starts" if free == 1 else "%d start" % free, GameState.PROJECT_MAX], UiKit.SECONDARY, UiKit.TEXT, true))
	var grid := UiKit.choice_grid("GroupPlan", learn, "", 1 if UiParts.one_column() else 2, _apply_bulk_plan, _keys_of(learn))
	if _wide:
		_pc_choices(grid)
	v.add_child(grid)
	return v


## Everyone picked, each with his number, what he trains now and his rating. His name opens
## his profile.
func _group_men(men: Array) -> Control:
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.name = "BulkMen"
	v.custom_minimum_size.x = PC_ATTR_W[UiKit.SECONDARY]
	v.add_child(UiKit.section("Training now"))
	var rows := UiParts.FitRows.new(UiKit.Space.CLOSE)
	rows.name = "BulkRows"
	v.add_child(rows)
	for p: Dictionary in men:
		var id := str(p["id"])
		var row := UiKit.hbox(UiKit.GAP)
		row.name = "Picked_" + id
		row.add_child(UiParts.guernsey(int(p.get("num", 0)), UiKit.club_ink(GameState.my_club)))
		var who := UiKit.vbox(0)
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(who)
		var nm := UiKit.person_line(GameDB.player_display_name(p))
		nm.name = "PickedName"
		NameLink.tappable(nm, id)
		who.add_child(nm)
		var now := UiKit.ellipsis(GameState.train_plan_label(GameState.plan_for(p)), UiKit.SECONDARY, UiKit.MUTED)
		now.name = "PickedNow"
		who.add_child(now)
		var ovr := UiKit.line(str(int(Rating.ovr(p))), UiKit.NAME, UiKit.TEXT, true)
		ovr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(ovr)
		rows.add_child(row)
	var rest := UiKit.lbl("", UiKit.SECONDARY, UiKit.MUTED)
	rows.closing(rest, func(n: int) -> void: rest.text = "%d more" % n)
	return v


## Lets the whole group go.
func _clear_bulk(tall: float) -> Button:
	var clear := UiKit.btn("Clear", UiKit.SECONDARY)
	clear.name = "ClearBulk"
	clear.custom_minimum_size.y = tall
	clear.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	clear.pressed.connect(func():
		_bulk_selected.clear()
		_notice = ""
		_build())
	return clear


## What the last choice for the group did.
func _bulk_notice() -> Label:
	var note := UiKit.lbl(_notice, UiKit.SECONDARY, UiKit.GOOD)
	note.name = "BulkNotice"
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return note


## The group's bar: how many are picked and who, Clear, and the button that opens what they
## can all train as (_open_group). What the last choice did stands under them.
func _bulk_bar() -> Control:
	var panel := UiKit.panel(UiKit.SURFACE, UiKit.Space.CLOSE)
	panel.name = "BulkTraining"
	panel.custom_minimum_size.y = BAR_SLOT
	var v := UiKit.vbox(UiKit.Space.TIGHT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(v)
	var row := UiKit.hbox(UiKit.GAP)
	row.name = "BulkBar"
	v.add_child(row)
	var said := UiKit.vbox(0)
	said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	said.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(said)
	var names := PackedStringArray()
	for p: Dictionary in _picked_men():
		names.append(UiKit.name_forms(GameDB.player_display_name(p))[-1])
	var count := UiKit.line("%d picked" % _bulk_selected.size(), UiKit.BODY, UiKit.TEXT, true)
	count.name = "BulkCount"
	said.add_child(count)
	# As many of their names as fit, then how many more.
	var ways := PackedStringArray([", ".join(names)])
	for n in range(names.size() - 1, 0, -1):
		ways.append("%s, %d more" % [", ".join(names.slice(0, n)), names.size() - n])
	ways.append("")
	var who := UiKit.fit_line(ways, UiKit.SECONDARY, UiKit.MUTED)
	who.name = "BulkNames"
	said.add_child(who)
	row.add_child(_clear_bulk(GRID_TOUCH))
	var open := UiKit.btn("Set training", UiKit.BODY, true)
	open.name = "BulkOpen"
	open.custom_minimum_size.y = GRID_TOUCH
	open.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	open.pressed.connect(_open_group)
	row.add_child(open)
	if _notice != "":
		v.add_child(_bulk_notice())
	return panel


## How wide the group's sheet is: on a phone, and on a PC with everyone picked beside the choices.
const GROUP_W := [560.0, 880.0]
## What stands round the picked players on that sheet (its title, their heading, Close), and about
## how tall one of them is.
const GROUP_FRAME := 236.0
const GROUP_ROW := 48


## What the picked players can all train as, on a sheet over the list. A choice sets it for
## every one of them and closes the sheet.
func _open_group() -> void:
	_notice = ""
	var box := UiKit.modal_box(self, GROUP_W[1 if _wide else 0], 0.0)
	_overlay = box["overlay"]
	_overlay.name = "GroupSheet"
	UiKit.close_on_outside_tap(box)
	var v: VBoxContainer = box["body"]
	var men := _picked_men()
	v.add_child(UiKit.sheet_title("Training for %d %s" % [men.size(), "player" if men.size() == 1 else "players"]))
	if _wide:
		var cols := UiKit.hbox(UiKit.Space.GUTTER)
		v.add_child(cols)
		cols.add_child(_group_choices(men))
		cols.add_child(_group_men(men))
		# The sheet is as tall as what is in it: room for as many of them as the window holds.
		(cols.find_child("BulkRows", true, false) as UiParts.FitRows).least(
				maxi(3, int((UiKit.view_height(self) - GROUP_FRAME) / UiKit.px(GROUP_ROW))))
	else:
		v.add_child(_group_choices(men))
	var shut := UiKit.btn("Close", UiKit.NAME)
	shut.name = "GroupClose"
	shut.pressed.connect(_shut_group)
	UiParts.foot(box["footer"], null, [shut], _wide)


## Closes the group's sheet, if it is open.
func _shut_group() -> void:
	if is_instance_valid(_overlay) and _overlay.name == &"GroupSheet":
		_overlay.queue_free()
		_overlay = null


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
	_shut_group()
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
		var head := UiKit.section_row(UiKit.ROLE_LABEL[role], "%d player%s" % [group.size(), "" if group.size() == 1 else "s"])
		# One name each: siblings that share a name are renamed by Godot.
		head.name = "GroupHead_" + role
		if shown > 0:
			rows.add_child(UiKit.spacer(UiKit.Space.CLOSE))
		rows.add_child(head)
		var grid := UiKit.vbox(UiKit.Space.CLOSE)
		grid.name = "TrainingGrid_" + role
		rows.add_child(grid)
		for p in group:
			grid.add_child(_player_card(p))
			shown += 1
	if shown == 0:
		rows.add_child(UiKit.lbl("No players match.", UiKit.NAME, UiKit.TEXT, true))


## Whether the player matches the search text.
func _matches(p: Dictionary) -> bool:
	var q := _query.strip_edges().to_lower()
	if q == "":
		return true
	return GameDB.player_search_text(p).to_lower().contains(q)


## A player on the phone list, one across: his number and name (his position and how
## many more he can play beside it), then his top DNA and where he is in his
## development, then his top three attributes; his rating stands on a plate at the
## right, green with a ▲ when it rose after the last game. Your club's colour runs
## down the left edge. A tap opens his plan, a long press starts a group (the chosen
## ones are outlined and ticked), and his profile is one more tap away from there.
func _player_card(p: Dictionary) -> Control:
	var id := str(p["id"])
	var in_group := _bulk_selected.has(id)
	# His top DNA (director 18 Dec 2026: the DNA replace the old Football DNA), else his
	# first other trait, then where he is in his development in the room that is left.
	var mark := ""
	var mark_ink := UiKit.TEXT
	var dna_list := PlayerDNA.of(p)
	var trait_keys := PlayerDNA.other_traits(p)
	if not dna_list.is_empty():
		mark = PlayerDNA.label(dna_list[0])
		mark_ink = UiKit.dna_tier_ink(dna_list[0])
	elif not trait_keys.is_empty():
		mark = UiKit.trait_label(trait_keys[0])
		mark_ink = UiKit.BAD if Traits.is_bad(trait_keys[0]) else UiKit.TEXT
	var room := _card_text_width() - (UiKit.mark_w(mark) + UiKit.GAP if mark != "" else 0.0)
	var status := _card_status(p, id, room)
	var b := UiParts.player_row(p, GameState.my_club, str(status[0]), mark, mark_ink)
	b.name = "Trainee_" + id
	(b.find_child("RowIdentity", true, false) as Label).add_theme_color_override("font_color", status[1])
	if in_group or (_bulk_selected.is_empty() and id == _selected):
		_outline_card(b)
	if in_group:
		var tick := _Tick.new()
		tick.name = "Ticked"
		b.row.add_child(tick)
		b.row.move_child(tick, 0)
		(b.find_child("Guernsey", true, false) as Control).visible = false
	# Beside his name: where he plays, and how many more places he can.
	var nm := b.find_child("PlayerName", true, false) as UiKit.FitLine
	var pos := UiKit.line(_card_position(p), UiKit.SECONDARY, UiKit.MUTED)
	pos.name = "Position"
	nm.text = _fit_name(nm.text, _card_text_width() - UiKit.mark_w(pos.text) - UiKit.GAP)
	# Fitted here, beside his position: the row leaves it as it is.
	nm.choices = PackedStringArray([nm.text])
	var first := UiKit.hbox(UiKit.GAP)
	nm.add_sibling(first)
	nm.reparent(first, false)
	nm.size_flags_horizontal = Control.SIZE_FILL
	nm.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	pos.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	first.add_child(pos)
	b.row.add_child(UiParts.rating_plates(int(Rating.ovr(p)), 0, _last_rise(id).size() > 0))
	# His top three rated attributes, as every card shows them (row 150).
	b.under(PlayerSheet.top_three(p, UiKit.SECONDARY, true))
	_ignore_mouse(b.get_child(0))
	b.button_down.connect(_begin_player_hold.bind(id))
	b.set_meta(WordPress.OWN_HOLD, true)
	b.button_up.connect(_end_player_hold.bind(id))
	b.pressed.connect(_press_player.bind(id))
	return b


## The chosen player's row: lifted, and outlined in the text colour.
static func _outline_card(b: Button) -> void:
	for state in ["normal", "hover"]:
		var sb := b.get_theme_stylebox(state).duplicate() as StyleBoxFlat
		sb.bg_color = UiKit.SURFACE
		sb.border_color = UiKit.TEXT
		sb.set_border_width_all(2)
		b.add_theme_stylebox_override(state, sb)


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


## How wide a card's words can run beside the number and the rating: the page less its
## margins, the list panel's padding, the card's own, the number's column and the plate.
func _card_text_width() -> float:
	var row := UiKit.view_width(self) - 24.0 - 20.0
	if _wide:
		row = maxf(260.0, (UiKit.view_width(self) - 34.0) * 0.5 - 30.0)
	return row - 16.0 - float(UiKit.px(roundi(UiKit.H2 * 1.3))) - float(UiKit.px(UiKit.PLATE_W)) - 2.0 * UiKit.GAP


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
		if UiKit.FONT.get_string_size(str(o), HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(UiKit.SECONDARY)).x <= width:
			return [o, _soft()]
	return [options.back(), _soft()]


## His name on one line `width` wide at the name size: whole, else shorter
## (UiKit.name_forms), a surname never cut.
static func _fit_name(text: String, width: float) -> String:
	var forms := UiKit.name_forms(text)
	for f in forms:
		if UiKit.mark_w(f, UiKit.NAME) <= width:
			return f
	return forms[forms.size() - 1]


## His name at the head of a PC's plan, with the mark of a way on.
func _name_header(p: Dictionary) -> Control:
	var l := UiKit.person_title(GameDB.player_display_name(p) + "  ›",
			UiKit.club_name_colour(UiKit.club_ink(GameState.my_club)))
	l.name = "PlayerName"
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return l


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
		var top := UiKit.tinted("story", lead)
		var none := Color(top, 0.0)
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


## One riser: his name as a link, "from to", his new OVR in green, every row one size.
## The lead's figure counts up when the news is new.
func _rise_row(r: Dictionary, lead: bool, fresh: bool) -> Control:
	var row := UiKit.hbox(UiKit.GAP)
	row.name = "Rise_" + str(r["id"])
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.custom_minimum_size = Vector2(240 if _wide else 0, 32)
	var nm := NameLink.line(str(r["name"]), {str(r["name"]): str(r["id"])}, UiKit.BODY, UiKit.TEXT)
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nm.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(nm)
	var was := UiKit.line("%d to" % int(r["from"]), UiKit.SECONDARY, UiKit.TEXT)
	was.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(was)
	var now := UiKit.figure(str(r["to"]), UiKit.NUMBER, UiKit.GOOD)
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


## The phone page for the picked player, one scroll: his number, name and rating (a tap
## on his name opens his profile), then the two things a coach decides for him, the kind
## of footballer he becomes and the one stat he works on, then every stat behind a row.
## The bar's back arrow returns to the list.
func _detail_panel() -> Control:
	var body := UiKit.vbox(UiKit.Space.ROOM)
	body.name = "TrainingPlayer"
	_detail_scroll = UiKit.scroll(body)
	_detail_scroll.name = "DetailScroll"
	_detail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var p := GameState.list_player(_selected)
	if p.is_empty():
		body.add_child(UiKit.lbl("Choose a player from the list.", UiKit.NAME, UiKit.TEXT, true))
		body.add_child(UiKit.lbl("Open a player to choose what kind of footballer he develops into.", UiKit.SECONDARY, UiKit.MUTED))
		return _detail_scroll
	# Who he is and where he stands.
	var duty := GameState.last_duty(_selected)
	var rise := _last_rise(_selected)
	var state_l := UiKit.lbl(GameState.development_state(p), UiKit.BODY, UiKit.TEXT, true)
	state_l.name = "DevState"
	var lines: Array = [state_l]
	if rise.size() > 0:
		lines.append(UiKit.lbl("▲ up from %d last game" % int(rise[0]), UiKit.SECONDARY, UiKit.GOOD, true))
	var head := UiParts.player_head(p, GameState.my_club,
			"%s  ·  %s" % [Ratings.role_tag(p), duty if duty != "" else "Not yet played"],
			str(int(p.get("potential", Rating.ovr(p)))), lines)
	# He and what he plays are one tap to his profile, a thumb tall.
	var who := head.find_child("HeadWho", true, false) as VBoxContainer
	(who.get_node("ProfileName") as Label).text += "  ›"
	var link := UiKit.vbox(0)
	link.name = "PlayerNameLink"
	link.custom_minimum_size.y = 44.0
	link.alignment = BoxContainer.ALIGNMENT_CENTER
	for part in who.get_children():
		who.remove_child(part)
		link.add_child(part)
	who.add_child(link)
	NameLink.tappable(link, str(p["id"]))
	if not PlayerDNA.of(p).is_empty() or not PlayerDNA.other_traits(p).is_empty():
		who.add_child(
				UiKit.trait_chips(p, (head.get_theme_stylebox("panel") as StyleBoxFlat).bg_color))
	body.add_child(head)
	# The decision: what kind of footballer he becomes.
	body.add_child(_focus_box(p, false))
	body.add_child(_stat_focus_panel(p))
	# What happened.
	var res_line := _reserves_line(duty)
	if res_line != null:
		body.add_child(res_line)
	# Everything else sits behind one row.
	var adv := UiParts.link_row("Hide stats" if _advanced else "Stats",
			"" if _advanced else "Every rating, and what it does in a match")
	adv.name = "AdvancedToggle"
	adv.pressed.connect(func():
		_advanced = not _advanced
		_build())
	body.add_child(adv)
	if _advanced:
		body.add_child(UiKit.lbl(_potential_note(p), UiKit.SECONDARY, UiKit.TEXT))
		var background := _background_line(p)
		if background != "":
			body.add_child(UiKit.lbl(background, UiKit.SECONDARY, UiKit.MUTED))
		for r in _stat_list(p):
			if bool(r[2]):
				body.add_child(_stat_row(p, str(r[0]), str(r[1])))
		var idle := _idle_stats(p)
		if idle != null:
			body.add_child(idle)
	return _detail_scroll


## Development focus: the kinds of footballer he could become, each a card, his own ticked. A
## position he is learning comes first: it is what his development goes into now. A PC's tab
## names the panel and holds the line on what a focus does. Its words are in `fs`.
func _focus_box(p: Dictionary, pc: bool, across := 2, fs := UiKit.BODY) -> Control:
	var fv := UiKit.vbox(UiKit.Space.CLOSE if pc else UiKit.GAP)
	fv.name = "DevelopmentFocus"
	if not pc:
		var title := UiKit.section("Development focus")
		title.name = "FocusTitle"
		fv.add_child(title)
		fv.add_child(_trade_off())
	var pid := str(p["id"])
	var on_pick := func(key: String):
		var q := GameState.list_player(pid)
		var before := int(Rating.ovr(q, 0))
		var gains := GameState.set_player_plan(pid, key)
		_notice = _spend_notice(gains, before, int(Rating.ovr(GameState.list_player(pid), 0)))
		_build()
	var kinds := _plan_picker(p, on_pick, fs)
	fv.add_child(kinds)
	if pc:
		# A page with height to spare gives some of it to the cards.
		fv.size_flags_vertical = Control.SIZE_EXPAND_FILL
		kinds.size_flags_vertical = Control.SIZE_EXPAND_FILL
		for card: Control in kinds.get_children():
			card.size_flags_vertical = Control.SIZE_EXPAND_FILL
			var ease := func() -> void:
				card.custom_maximum_size.y = ceilf(card.custom_minimum_size.y * PLAN_EASE)
				# Room to spare is shared by height: in equal shares a short card's limit is met first and
				# the box hands it room the tall one needs.
				card.size_flags_stretch_ratio = maxf(1.0, card.custom_minimum_size.y)
			ease.call()
			card.minimum_size_changed.connect(ease)
	var learn := _learn_picker(p, on_pick, across, fs)
	if learn != null:
		if pc:
			_pc_choices(learn.find_child("PlayerLearn", true, false) as GridContainer)
		fv.add_child(UiKit.spacer(UiKit.Space.CLOSE))
		fv.add_child(learn)
		if GameState.project_job(p) != "":
			fv.move_child(learn, kinds.get_index())
			fv.move_child(kinds, -1)
		if _scroll_to_learn:
			_scroll_to_learn = false
			_bring_into_view.call_deferred(learn)
	if _notice != "":
		# On the card it is about, under what that card works on.
		var note := UiKit.lbl(_notice, fs, UiKit.GOOD, true)
		note.name = "FocusNotice"
		note.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var on := fv.find_children("Player*_*", "Button", true, false).filter(func(b: Node) -> bool: return bool(b.get_meta("on", false)))
		if on.is_empty():
			fv.add_child(note)
		else:
			(on[0] as UiParts.RowButton).under(note)
	return fv


## The line on what a development focus does.
func _trade_off() -> Label:
	var trade := UiKit.lbl(GRID_TRADE_OFF_LINE, UiKit.SECONDARY, UiKit.TEXT)
	trade.name = "TrainingTradeOff"
	return trade


## Shortens the focus cards on a PC while they are taller than their panel, so nothing scrolls.
## `_plans_step` keeps the answer for him, so a tap doesn't show the long cards for a frame.
func _fit_plans(sc: Control, half: Control, page: bool) -> void:
	while _plans_step < PLAN_STEPS:
		await get_tree().process_frame
		if not is_instance_valid(half) or not is_instance_valid(sc) or sc.size.y <= 0.0:
			return
		# It runs once for each resize, and another may have shortened them in this frame.
		if _plans_step == PLAN_STEPS or half.get_combined_minimum_size().y <= sc.size.y + 0.5:
			return
		_plans_step += 1
		_shorten_plans(half, _plans_step, page)


## How many ways _shorten_plans has.
const PLAN_STEPS := 6
## How tall a card on one line is at the last of them (a PC window under a phone's height).
const PLAN_LOW := 36.0
## The room a focus's name takes where its stats stand beside it, the longest of a man's own
## ("Inside midfielder") whole.
const PLAN_NAME_W := 124.0


## Step 1: words in BODY go down to SECONDARY. Step 2: the cards that aren't his drop their sentence;
## each still names the stats it works on. Step 3 (a man with a card for every line): they go on one
## line each. Step 4: the button to learn a position stands beside its words with the whole screen
## (`page`), beside their heading in the narrower column. Step 5: the cards on one line close up.
## Step 6: and stand a little lower.
func _shorten_plans(half: Control, step: int, page: bool) -> void:
	if step == 1:
		for said in ["PlanSays", "ProjectProgress", "LearnCost", "LearnFull", "FocusNotice"]:
			for l: Label in half.find_children(said, "Label", true, false):
				UiKit.set_font_size(l, UiKit.SECONDARY)
		return
	if step == 4:
		_learn_beside(half, "LearnCost" if page else "LearnHead")
		return
	if step == 5:
		(half.find_child("PlayerPlan", true, false) as BoxContainer).add_theme_constant_override("separation", UiKit.Space.TIGHT)
	for b: UiParts.RowButton in half.find_children("PlayerPlan_*", "Button", true, false):
		if bool(b.get_meta("on", false)):
			continue
		match step:
			2:
				(b.find_child("PlanSays", true, false) as Control).visible = false
			3:
				_one_line_plan(b)
			5:
				b.inset(UiKit.Space.ROOM, UiKit.Space.ROOM, UiKit.Space.TIGHT)
			6:
				b.least = PLAN_LOW


## A focus card on one line: its name, then the stats it works on, in a column of their own.
func _one_line_plan(b: UiParts.RowButton) -> void:
	var works := b.find_child("PlanWorks", true, false) as Control
	if works == null:
		return
	var nm := b.find_child("PlanName", true, false) as Label
	nm.autowrap_mode = TextServer.AUTOWRAP_OFF
	nm.custom_minimum_size.x = PLAN_NAME_W * UiKit.text_scale
	nm.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	works.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	(works.get_child(0) as Control).visible = false
	var row := UiKit.hbox(UiKit.Space.PAD)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	works.get_parent().add_child(row)
	nm.reparent(row, false)
	works.reparent(row, false)
	b.least = 0.0
	b.inset(UiKit.Space.ROOM, UiKit.Space.ROOM, UiKit.Space.CLOSE)


## Stands the one button to learn a position at the end of the words named `beside`.
func _learn_beside(half: Control, beside: String) -> void:
	var words := half.find_child(beside, true, false) as Control
	var learn := half.find_child("PlayerLearn", true, false) as GridContainer
	if words == null or learn == null or learn.get_child_count() > 1:
		return
	var at := words.get_index()
	var row := UiKit.hbox(UiKit.Space.WIDE)
	words.get_parent().add_child(row)
	row.get_parent().move_child(row, at)
	words.reparent(row, false)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	learn.reparent(row, false)
	learn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	learn.size_flags_horizontal = Control.SIZE_SHRINK_END
	var b := learn.get_child(0) as Button
	b.custom_minimum_size.x = float(b.get_meta("wide")) + UiKit.Space.WIDE


## A PC's grid of choices: a pointer's height, and all of them on one row where their
## words fit it.
func _pc_choices(grid: GridContainer) -> void:
	if grid == null:
		return
	var need := 0.0
	for b: Button in grid.get_children():
		var w := ceilf(b.get_theme_font("font").get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
				b.get_theme_font_size("font_size")).x + b.get_theme_stylebox("normal").get_minimum_size().x) + 1.0
		b.custom_minimum_size.y = _pc_choice_h()
		b.set_meta("wide", w)
		need += w
	need += grid.get_theme_constant("h_separation") * (grid.get_child_count() - 1)
	var most := grid.get_child_count()
	var least := grid.columns
	if most <= least:
		return
	grid.resized.connect(func() -> void:
		var one := grid.size.x >= need
		if one == (grid.columns == most):
			return
		grid.columns = most if one else least
		for b: Button in grid.get_children():
			b.custom_minimum_size.x = float(b.get_meta("wide")) if one else 0.0)


## A choice's height on this PC's window.
func _pc_choice_h() -> float:
	return PC_CHOICE_SHORT_H if _short_pc() else PC_CHOICE_H


## What the reserves gave him last game, against a senior game. Null unless
## he played in the reserves.
func _reserves_line(duty: String) -> Control:
	if duty != "Reserves":
		return null
	var res_line := UiKit.lbl("Developing in the reserves: +%d development points last game. A senior game is worth up to %d." % [
			GameState.xp_gain_for(_selected), _senior_game_xp()], UiKit.SMALL, UiKit.MUTED)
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


## What putting a third of his training into one stat costs him.
const FOCUS_COST := "Each point on one stat costs more as it climbs. So his OVR grows more slowly than with no stat focus."


## One stat a season gets extra work (row 97, director 2026-11-06: "one stat
## focus per player per season, drills do the rest"). Tap a stat, then lock it
## in; it stays until the next season opens. `across` stats in a row, each with his
## figure on it and a bar; `pc`: a pointer taps them, and the tab names the block.
func _stat_focus_panel(p: Dictionary, across := 2, pc := false) -> Control:
	var v := UiKit.vbox(UiKit.Space.CLOSE if pc else UiKit.GAP)
	v.name = "StatFocus"
	var year := GameState.season_year
	var said := UiKit.SECONDARY if pc else UiKit.BODY
	# On a PC the tab above says what this is: the season stands beside the first line.
	var top := UiKit.hbox(UiKit.Space.PAD) if pc else null
	if pc:
		top.add_child(UiKit.line("%d season" % year, UiKit.HEADING, UiKit.HEAD, true))
		v.add_child(top)
	else:
		v.add_child(UiKit.section_row("Stat focus", "%d season" % year))
	v.get_child(0).name = "StatFocusTitle"
	var current := GameState.stat_focus(p)
	if GameState.project_job(p) != "" and GameState.plan_for(p) == GameState.LEARN_PREFIX + GameState.project_job(p):
		var hold := UiKit.lbl("On hold while he learns a position. All his training goes into the new role.", said, UiKit.TEXT)
		hold.name = "StatFocusHold"
		v.add_child(hold)
		return v
	if GameState.focus_locked(p) and current != "":
		var card := UiKit.card()
		v.add_child(card)
		var cv := UiKit.vbox(UiKit.Space.TIGHT)
		card.add_child(cv)
		var row := UiParts.bar_row(GameState.train_stat_label(current), PlayerProfile.attr_text(p, current),
				float((p["attr"] as Dictionary).get(current, 0)) / 99.0)
		(row.find_child("Name", true, false) as Label).name = "StatFocusName"
		cv.add_child(row)
		var locked := UiKit.lbl("Locked in for %d. About a third of his training goes into %s. His development drills get the rest. Change it when the %d season opens." % [
				year, GameState.train_stat_label(current).to_lower(), year + 1], said, UiKit.TEXT)
		locked.name = "StatFocusLocked"
		cv.add_child(locked)
		if _focus_notice != "":
			v.add_child(UiKit.lbl(_focus_notice, UiKit.BODY, UiKit.GOOD, true))
		return v
	# What it is, what a pick buys and costs, the stats to pick from, then the button (a PC has the cost beside the button).
	var intro := "Extra work on one stat, all season."
	if current != "":
		intro = "Last season's focus, %s, carries on until we lock one in for %d." % [
				GameState.train_stat_label(current).to_lower(), year]
	var il := UiKit.lbl(intro, said, UiKit.TEXT)
	il.name = "StatFocusIntro"
	il.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	il.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	(top if pc else v).add_child(il)
	var options := []
	for key in GameState.focus_options(p):
		options.append([key, GameState.train_stat_label(key), PlayerProfile.attr_text(p, key),
				float((p["attr"] as Dictionary).get(key, 0)) / 99.0])
	var chosen := _focus_choice if _focus_choice != "" else current
	var on_pick := func(key: String):
		_focus_choice = key
		_build()
	var costs := FOCUS_COST.trim_suffix(".").split(". ")
	var stakes := UiParts.stakes(
			[["drill", "About a third of his training goes into it", "The rest goes into his development drills"]],
			[["slow", costs[0], costs[1]],
			["locked", "Locked in until the %d season" % (year + 1), ""]])
	stakes.name = "StatFocusStakes"
	# A PC has little height to give: what it costs and the button share the line under the stats.
	var foot: BoxContainer = v
	if pc:
		v.add_child(UiParts.figure_choices("StatFocusPick", options, chosen, across, on_pick, _pc_choice_h()))
		foot = UiKit.hbox(UiKit.Space.WIDE)
		v.add_child(foot)
	foot.add_child(stakes)
	if not pc:
		_stat_groups(v, options, chosen, across, on_pick)
	if chosen != "":
		var lock := UiKit.btn("Lock in %s for %d" % [GameState.train_stat_label(chosen).to_lower(), year], UiKit.BODY, true)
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
		foot.add_child(lock)
	return v


## The stats to pick from under the four groups his profile has them in, `across` in a row. The
## tapped one alone is ticked: a pick builds the page again.
static func _stat_groups(v: VBoxContainer, options: Array, chosen: String, across: int, on_pick: Callable) -> void:
	for g in Attributes.GROUPS:
		var mine := options.filter(func(o): return str(o[0]) in g[1])
		if mine.is_empty():
			continue
		var one := UiKit.vbox(UiKit.Space.TIGHT)
		one.add_child(UiKit.subhead(str(g[0])))
		one.add_child(UiParts.figure_choices("StatFocusPick", mine, chosen, across, on_pick, GRID_TOUCH))
		v.add_child(one)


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


## The three stats plan `key` (his own when "") spends most on, the heaviest first; empty when
## it has none.
func _worked_on(p: Dictionary, key := "") -> Array:
	var w: Dictionary = GameState.plan_weights(p, key)
	var keys := w.keys()
	keys.sort_custom(func(a, b): return float(w[a]) > float(w[b]))
	return keys.slice(0, 3).map(func(k): return str(k))


## One stat as a card: the name, a bar and his figure, then what it does.
func _stat_row(p: Dictionary, key: String, label: String) -> Control:
	var card := UiKit.card(Color.TRANSPARENT, UiKit.GAP)
	var v := UiKit.vbox(UiKit.Space.SLIM)
	card.add_child(v)
	var cur := int((p["attr"] as Dictionary).get(key, 1))
	var row := UiParts.bar_row(label, PlayerProfile.attr_text(p, key), float(cur) / 99.0,
			PlayerSheet.attr_colour(float(cur)), PlayerSheet.ATTR_W)
	(row.find_child("Name", true, false) as Label).add_theme_font_override("font", UiKit.BOLD)
	v.add_child(row)
	v.add_child(UiKit.lbl(StatGuide.short(key), UiKit.SECONDARY, UiKit.TEXT))
	return card


## What the stats that do little where he plays stand under.
func _idle_words(p: Dictionary) -> String:
	return "Does little for a %s in a match" % ROLE_NOUN.get(str(p.get("role", "MID")), "player")


## The stats that do little where he plays, on one card that says so once: each his name,
## bar and figure, all quiet. Null when every stat counts.
func _idle_stats(p: Dictionary) -> Control:
	var idle := _stat_list(p).filter(func(r): return not bool(r[2]))
	if idle.is_empty():
		return null
	var card := UiKit.card(Color.TRANSPARENT, UiKit.GAP)
	card.name = "IdleStats"
	var v := UiKit.vbox(UiKit.Space.HAIR)
	card.add_child(v)
	v.add_child(UiKit.lbl(_idle_words(p), UiKit.SECONDARY, UiKit.TEXT, true))
	for r in idle:
		var key := str(r[0])
		var row := UiParts.bar_row(str(r[1]), PlayerProfile.attr_text(p, key),
				float((p["attr"] as Dictionary).get(key, 1)) / 99.0, UiKit.FAINT, PlayerSheet.ATTR_W, UiKit.SECONDARY)
		(row.find_child("Name", true, false) as Label).add_theme_color_override("font_color", UiKit.MUTED)
		v.add_child(row)
	return card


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
