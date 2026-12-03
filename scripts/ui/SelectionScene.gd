extends Control
## Team selection: your match-day 23, built on the field (TeamBuilder; the
## director's PC playtest, 2026-10-07). Until you move someone the best side
## is picked for you each week; your first move makes the side yours, and it
## stays yours until you choose an Auto-pick strategy again. A gap (an
## injured player) is filled automatically on match day.
##
## No scrolling (director, 2026-10-13: "team selection being scrollable doesnt
## feel good"): "The side" is the oval, the interchange and the players not
## picked. A PC puts the players not picked in a column beside the oval, with
## the synergies and your own news under them (director, 2026-11-11); a phone
## stacks them under the interchange. The week (the match-up line against line
## and the assistant's report) has its own step between Play match and the
## setup on every screen (the match preview, director 2026-11-07). Player roles,
## game plan and tags are not asked here: they are set on the match-day setup
## before Start (director, 2026-10-13), which opens this screen through
## Change the side and comes back to it with the new side (TODO row 25).

## The week column's narrowest on a wide screen (px).
const WEEK_W_MIN := 460.0
## The week column's widest (px).
const WEEK_W_MAX := 600.0
## Under this width (a 960x540 PC window) the oval and the interchange under it
## don't both fit the height: the six centre cards overlapped and the bench was
## cut at the foot. The oval takes the full height on the left, this wide, and
## the interchange goes to the top of the right-hand column (director,
## 2026-11-25: "A · ground across"). Wider windows keep the interchange under the oval.
const ACROSS_BELOW := 1000.0
## The oval's column width when the interchange goes across (px).
const ACROSS_OVAL_W := 586.0

## The page's column.
var _root: VBoxContainer
## The note on screen after a move or Auto-pick.
var _notice := ""
## The remembered fact about the player the last swap left out (P-37), and the
## note it came with: said only while that note is still the one on screen.
var _memory := ["", ""]
## The week beside the side and its sheets.
var _week: WeekPreview          # the week beside the side (a wide screen), and its sheets
## The open player profile.
var _sheet: Control             # a player's profile, open over the list
## The side before the last Auto-pick, for Undo.
var _undo := {}            # the side before the last Auto-pick, for Undo
## Whose side the oval shows, "mine" or "opp".
var _view := "mine"        # "mine" or "opp": the oval shows them, read-only
## Note: nothing reads or writes this after it is declared (F-039).
var _line_cache := {}      # the other clubs' lines, built once a visit
## True on a wide screen.
var _wide := false
## The open Team Chemistry sheet.
var _chemistry: Control           # the Team Chemistry sheet, open over the side
## A wide screen's column for the players not picked.
var _list_host: VBoxContainer = null  # a wide screen's column for the players not picked
## The interchange's place in that column.
var _bench_host: VBoxContainer = null  # the interchange's place in that column, under ACROSS_BELOW wide
## True once the page was built this visit.
var _settled := false   # built once this visit: a move or a switch rebuilds without the arrival
## Under ACROSS_BELOW wide the screen is two stages (director's board, Batch 5):
## "side", the oval with the interchange and the week beside it, or "rest",
## the players not picked across the page. Each visit opens on the side.
var _stage := "side"
## The stage switch bars on the page.
var _stage_bars: Array = []
## The side stage's columns.
var _side_cols: Control = null
## The stage of the players not picked.
var _rest_page: Control = null
## The picked player's line on the side stage.
var _note_host: VBoxContainer = null  # the picked player's line on the side stage


## Back to the main menu with no season or list; otherwise builds the page over your club's
## backdrop with the week beside it, rebuilds on resize and shows the first-visit intro.
func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if GameState.season == null or GameState.my_list.is_empty():
		Router.replace("main")
		return
	# Your club's colour behind the page, as on the hub and match day
	# (director, 2026-10-10: every screen in the gameday style).
	add_child(ClubBackdrop.new().setup(GameState.my_club))
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	UiKit.apply_insets(margin, 12)
	add_child(margin)
	_root = UiKit.vbox(UiKit.GAP)
	margin.add_child(_root)
	_week = WeekPreview.new(self, func(note: String, undo: Dictionary):
		_undo = undo
		if note != "":
			_notice = note
		_build())
	get_viewport().size_changed.connect(func():
		if is_inside_tree() and not UiKit.keyboard_resize(self):
			_build())
	_build()
	_settled = true
	FirstVisitIntro.show_if_due.call_deferred(self, "selection")


## Builds the page, keeping your place: the top bar with Auto-pick, the oval and interchange, the
## players not picked, the week, and on a wide screen the stages.
func _build() -> void:
	# A move or a resize rebuilds the page: keep your place in the list.
	var places := UiKit.scroll_places(_root)
	UiKit.clear(_root)
	_wide = ScreenLayout.wide_view(UiKit.view_width(self), UiKit.view_height(self), 900.0)
	# Auto-pick is an action, never a mode: choose a strategy and it sets the
	# side; your moves after that stay yours (director, 2026-10-07). It is
	# the top bar's right control (audit §8 Phase 1.4): the board comes first.
	var pick := MenuButton.new()
	pick.name = "AutoPick"
	pick.text = "Auto-pick"
	pick.flat = false
	UiKit.style_button(pick, UiKit.BODY)
	pick.custom_minimum_size = Vector2(0, 44)
	var menu := pick.get_popup()
	menu.add_theme_font_override("font", UiKit.FONT)
	UiKit.set_font_size(menu, UiKit.NAME)
	var strategies := [["best", "Best side"], ["rest", "Rest tired players"], ["youth", "Blood the youth"],
			["mine", "My Selected Best 23"]]
	for i in range(strategies.size()):
		menu.add_item(str(strategies[i][1]), i)
	# One ruck or two only changes who Auto-pick names on the bench, so it sits
	# in this menu, ticked when on.
	menu.add_separator()
	menu.add_check_item("Dual ruck", 100)
	menu.set_item_checked(menu.get_item_index(100), GameState.dual_ruck())
	menu.id_pressed.connect(func(idx: int):
		if idx == 100:
			var on := not GameState.dual_ruck()
			GameState.set_dual_ruck(on)
			_notice = "Dual ruck on. Auto-pick names a second ruck on the bench." if on else "One ruck. Auto-pick fills the bench with the best of the rest."
			_build()
			return
		_apply_strategy(str(strategies[idx][0])))
	var bar := UiKit.top_bar("Team selection", true, pick)
	_root.add_child(bar)
	var auto := GameState.my_selection().is_empty()
	# A side named before the wings existed: split its midfield once.
	if not auto and not GameState.my_selection().has("WING"):
		GameState.set_selection(GameState.current_side())
	if _wide:
		var cols := UiKit.hbox(UiKit.Space.LOOSE)
		cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_root.add_child(cols)
		# The players not picked have the column beside the oval (director,
		# 2026-11-11: "we need to be able to see more of the team selection
		# below... its a problem on pc too"; "the assistant report doesnt need
		# to live here. put the unselected players there"). The synergies and
		# your own news, which move with the side, sit under them.
		_week.with_report = false
		_list_host = UiKit.vbox(UiKit.Space.CLOSE)
		_list_host.name = "NotPickedColumn"
		_list_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var across := UiKit.view_width(self) < ACROSS_BELOW
		_bench_host = null
		_note_host = null
		_stage_bars = []
		_side_cols = cols
		_rest_page = null
		if across:
			_bench_host = UiKit.vbox(UiKit.Space.CLOSE)
			_bench_host.name = "BenchHost"
			_note_host = UiKit.vbox(UiKit.Space.CLOSE)
			_note_host.name = "StageNote"
			_note_host.visible = false
		else:
			_stage = "side"
		var side_page := _side_page(auto)
		if across:
			side_page.custom_minimum_size.x = ACROSS_OVAL_W
		var side := _scroller(side_page, "SelectionScroll")
		cols.add_child(side)
		# The week keeps a readable measure: it does not stretch with the window.
		var right := UiKit.vbox(UiKit.Space.ROOM)
		right.name = "WeekColumn"
		right.size_flags_horizontal = Control.SIZE_FILL
		var measure := clampf(UiKit.view_width(self) * 0.4, WEEK_W_MIN, WEEK_W_MAX)
		right.custom_minimum_size.x = measure
		# ...but gives way before the oval's column is pushed past the window:
		# at 960 wide the two came to 49 more than the screen, and Auto-pick
		# and the right-hand cards ran off its edge.
		var inner := UiKit.view_width(self) - float(_margin_x())
		var give_way := func():
			right.custom_minimum_size.x = clampf(inner - cols.get_theme_constant("separation")
					- side.get_combined_minimum_size().x, 0.0, measure)
		side.minimum_size_changed.connect(give_way)
		give_way.call()
		var week_page := _week.page()
		var week := _scroller(week_page, "WeekScroll")
		if across:
			# Our side | Not picked: the list has a stage of its own, and the
			# week has the column under the interchange.
			var stages := _stage_bar("SelectionStages")
			right.add_child(stages)
			right.add_child(_note_host)
			right.add_child(_bench_host)
			week.size_flags_vertical = Control.SIZE_EXPAND_FILL
			right.add_child(week)
			cols.add_child(right)
			_rest_page = UiKit.vbox(UiKit.Space.CLOSE)
			_rest_page.name = "NotPickedStage"
			_rest_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
			# The switch keeps its place on the page from stage to stage.
			var top := UiKit.hbox(UiKit.Space.CLOSE)
			var gap := Control.new()
			gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
			top.add_child(gap)
			var stages_rest := _stage_bar("SelectionStagesRest")
			var keep_x := func(): stages_rest.custom_minimum_size.x = right.custom_minimum_size.x
			right.minimum_size_changed.connect(keep_x)
			keep_x.call()
			top.add_child(stages_rest)
			_rest_page.add_child(top)
			_rest_page.add_child(_list_host)
			_root.add_child(_rest_page)
			cols.visible = _stage == "side"
			_rest_page.visible = _stage == "rest"
		else:
			week.size_flags_vertical = Control.SIZE_FILL
			# The week's lines are as tall as what they say, never more than a third of the column.
			var fit := func():
				week.custom_minimum_size.y = minf(week_page.get_combined_minimum_size().y, right.size.y * 0.34)
			week_page.minimum_size_changed.connect(fit)
			right.resized.connect(fit)
			fit.call_deferred()
			right.add_child(_list_host)
			right.add_child(week)
			cols.add_child(right)
	else:
		_list_host = null
		_bench_host = null
		_note_host = null
		_stage_bars = []
		_side_cols = null
		_rest_page = null
		_stage = "side"
		# A phone scrolls the page by drag, with no bar (as Training): the bar's
		# strip pushed the page 20 px past a 390 px screen, and the Auto-pick
		# button's right border with it.
		var sc := _scroller(_side_page(auto), "SelectionScroll")
		sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
		_root.add_child(sc)
	if GameState.side_from_match and GameState.match_day_setup_open():
		# Reached from the match-day setup: the way back is the primary action.
		var row := UiKit.hbox(UiKit.GAP)
		row.alignment = BoxContainer.ALIGNMENT_END
		var back := UiKit.btn("Back to match day", UiKit.NAME, true)
		back.name = "BackToMatchDay"
		back.custom_minimum_size = Vector2(minf(240.0, UiKit.view_width(self) - 24.0), 48)
		back.pressed.connect(Router.back)
		row.add_child(back)
		_root.add_child(row)
	UiKit.restore_places(_root, places)


## "Confirm side" ticks the Hub checklist's "Look over the side" job
## (director, 2026-11-03: an explicit button, not merely opening Team). It
## sits at the end of the Interchange row, beside Save as my Best 23, so it
## adds no height: Team selection never scrolls as a page. Its words are no
## wider than "Confirm side" (a phone's row has no room to grow: "Confirmed"
## once pressed, "Confirm" while Undo shares the row). null once the season
## is over.
func _confirm_button(short := false) -> Button:
	if GameState.season.is_season_over():
		return null
	var done := WeekChecklist.is_done(GameState, "team")
	var b := UiKit.btn("Confirmed" if done else ("Confirm" if short else "Confirm side"), UiKit.SECONDARY, not done)
	b.name = "ConfirmSide"
	b.custom_minimum_size = Vector2(0, 44)
	b.disabled = done
	b.pressed.connect(func():
		WeekChecklist.mark(GameState, "team")
		_say("Our side is confirmed for this week."))
	return b


## The page's left and right margins together (the insets around it).
func _margin_x() -> int:
	var m := _root.get_parent() as MarginContainer
	if m == null:
		return 24
	return m.get_theme_constant("margin_left") + m.get_theme_constant("margin_right")


## A page fills the space and scrolls only if something abnormal (a very long
## week) outgrows it; a normal side and week never show a scroll bar.
func _scroller(page: Control, node_name: String) -> ScrollContainer:
	var sc := UiKit.scroll(page)
	sc.name = node_name
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return sc


## The side: the oval you can look at theirs on, your 18 and the bench, and
## the players not picked, with what acts on the side beside the interchange.
func _side_page(auto: bool) -> Control:
	var page := UiKit.vbox(UiKit.GAP)
	page.name = "SidePage"
	var nxt := GameState.my_next_opponent()
	if not nxt.is_empty():
		# Look at them on the same oval (director, 2026-10-07).
		var opp_name := GameDB.club_short(str(nxt["code"]))
		page.add_child(UiKit.segmented("OvalView", [["mine", "Our team"], ["opp", opp_name]], _view, _switch_view))
	var builder := TeamBuilder.new()
	builder.name = "TeamBuilder"
	builder.stacked = true
	builder.rest_host = _list_host if _wide else null
	builder.bench_host = _bench_host if _wide else null
	builder.list_rows = _wide
	if _note_host != null:
		UiKit.clear(_note_host)
		_note_host.visible = false
		builder.note_lift_host = _note_host if _stage == "side" else null
	# A click on a player not picked takes him back to the oval, held, as a
	# phone's raised list drops once a player is tapped.
	builder.tapped.connect(func():
		if _stage == "rest":
			_show_stage("side"))
	builder.pull_up = not _wide
	builder.condition = true
	builder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	builder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	builder.start_note = _notice
	builder.memory_note = str(_memory[1]) if str(_memory[0]) == _notice else ""
	var opp_code := str(nxt.get("code", ""))
	if _view == "opp" and opp_code != "":
		var proj := _week.para("Projected: %s as they would line up this week. They name their side on match day. They kick the other way." % GameDB.club_name(opp_code), 13, UiKit.MUTED)
		proj.name = "OppProjected"
		page.add_child(proj)
		page.add_child(builder)
		var their: Dictionary = GameState.opponent_side(opp_code)
		builder.setup(their["side"], _wide, their["list"], true)
		builder.inspect.connect(_open_opponent.bind(their["list"]))
	else:
		var actions := HBoxContainer.new()
		actions.name = "SideActions"
		actions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		actions.add_theme_constant_override("separation", UiKit.GAP)
		_fill_actions(actions)
		builder.interchange_actions = actions
		builder.hint_extra = "Auto-pick names our side until you move someone." if auto else ""
		# Team Chemistry (row 125), read at a glance above the oval; a tap says
		# why. It shares the line of the Your team / opponent switch, so the
		# height it used goes to the players not picked.
		var meter := ChemistryMeter.meter(_open_chemistry)
		if not _settled:
			ChemistryMeter.arrive(meter)
		var tabs: Control = page.get_node_or_null("OvalView")
		# (A larger text size, Settings, has no room for both on a phone's line.)
		if tabs != null and (_wide or UiKit.text_scale <= 1.0):
			var top := UiKit.hbox(UiKit.Space.PAD)
			top.name = "SideTop"
			tabs.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			page.remove_child(tabs)
			top.add_child(tabs)
			if _wide:
				# Beside a wide oval the bar is a meter, not a rule across the page.
				meter.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
				meter.custom_minimum_size.x = 360
			top.add_child(meter)
			page.add_child(top)
		else:
			page.add_child(meter)
		page.add_child(builder)
		builder.setup(GameState.current_side(), _wide)
	builder.inspect.connect(_open_profile)
	builder.changed.connect(func(note: String):
		_notice = note
		_memory = [note, builder.memory_note]
		builder.start_note = note
		_undo = {}
		var hint: Label = builder.find_child("BuilderHint", true, false)
		if hint != null:
			hint.text = note
			hint.add_theme_color_override("font_color", UiKit.GOOD)
		_refresh_facts())
	return page


## Save as my Best 23 and Undo, beside the interchange they act on.
func _fill_actions(actions: HBoxContainer) -> void:
	var save := UiKit.text_action("Save as my Best 23", UiKit.SECONDARY)
	save.name = "SaveBest23"
	save.pressed.connect(func():
		GameState.set_best23(GameState.current_side())
		_say("Saved as your Best 23. Choose it any week from Auto-pick."))
	actions.add_child(save)
	if not _undo.is_empty():
		var undo := UiKit.text_action("Undo", UiKit.SECONDARY)
		undo.name = "UndoPick"
		undo.pressed.connect(func():
			GameState.set_selection(_undo)
			_undo = {}
			_notice = "Back to our side from before Auto-pick."
			_build())
		actions.add_child(undo)
	var confirm := _confirm_button(not _undo.is_empty())
	if confirm != null:
		var gap := Control.new()
		gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		actions.add_child(gap)
		actions.add_child(confirm)


## Opens the Team Chemistry sheet.
func _open_chemistry() -> void:
	_close_chemistry()
	_chemistry = ChemistryMeter.open(self, func(): _chemistry = null)


## Closes the Team Chemistry sheet; true when it was open.
func _close_chemistry() -> bool:
	var was := _chemistry != null and is_instance_valid(_chemistry)
	if was:
		_chemistry.queue_free()
	_chemistry = null
	return was


## Save as my Best 23 and Confirm side change the line under the interchange,
## the actions beside it and the week, never the oval or the list: only those
## are built again (bug bash 2026-11-25, M-2: building the page again froze
## each tap 250-565 ms).
func _say(note: String) -> void:
	_notice = note
	var builder: TeamBuilder = _root.find_child("TeamBuilder", true, false)
	if builder == null:
		_build()
		return
	builder.show_note(note)
	_refresh_facts()


## The Our team / opponent switch: the side (the oval, the interchange and the
## list) is built again for the club it shows; the top bar and the week stay
## (bug bash 2026-11-25, M-2).
func _switch_view(k: String) -> void:
	if k == _view:
		return
	_view = k
	var sc: ScrollContainer = _root.find_child("SelectionScroll", true, false)
	if sc == null:
		_build()
		return
	var places := UiKit.scroll_places(_root)
	var page := _side_page(GameState.my_selection().is_empty())
	if _wide and _bench_host != null:
		page.custom_minimum_size.x = ACROSS_OVAL_W
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiKit.clear(sc)
	sc.add_child(page)
	_name_stages()
	UiKit.restore_places(_root, places)


## The switch between the two stages, Our side | Not picked (Their side while
## the oval shows the opponent's).
func _stage_bar(node_name: String) -> HBoxContainer:
	var bar := UiKit.segmented(node_name, [["side", _side_word()], ["rest", "Not picked"]], _stage, _show_stage)
	_stage_bars.append(bar)
	return bar


## "Their side" or "Our side", by whose side shows.
func _side_word() -> String:
	return "Their side" if _view == "opp" else "Our side"


## Renames each stage bar's side button for whose side shows.
func _name_stages() -> void:
	for bar in _stage_bars:
		if is_instance_valid(bar):
			(bar.get_node("%s_side" % bar.name) as Button).text = _side_word()


## One stage shows, the other waits: nothing is built again, so the player
## held from the list is still held on the oval.
func _show_stage(k: String) -> void:
	_stage = k
	if is_instance_valid(_side_cols):
		_side_cols.visible = k == "side"
	if is_instance_valid(_rest_page):
		_rest_page.visible = k == "rest"
	for bar in _stage_bars:
		if is_instance_valid(bar):
			for key in ["side", "rest"]:
				UiKit.paint_tab(bar.get_node("%s_%s" % [bar.name, key]) as Button, key == k)
	var builder: TeamBuilder = _root.find_child("TeamBuilder", true, false)
	if builder != null and _note_host != null:
		builder.note_lift_host = _note_host if k == "side" else null
		if k != "side":
			_note_host.visible = false
		builder.refill_note()


## After a move: the week and the actions beside the interchange, without
## rebuilding the builder (or losing your place in it).
func _refresh_facts() -> void:
	var v: VBoxContainer = _root.find_child("WeekPage", true, false)
	if v != null:
		UiKit.clear(v)
		_week.fill(v)
	var actions: HBoxContainer = _root.find_child("SideActions", true, false)
	if actions != null:
		UiKit.clear(actions)
		_fill_actions(actions)
	var meter: Button = _root.find_child("ChemistryMeter", true, false)
	if meter != null:
		ChemistryMeter.refresh(meter)


## Their player's profile: who he is and how he plays, nothing to change.
func _open_opponent(id: String, list: Array) -> void:
	for p in list:
		if str(p["id"]) == id:
			_close_profile()
			_sheet = PlayerSheet.open(self, p, func(): _sheet = null, [])
			return


## Auto-picks the side by strategy key and keeps the old side for Undo; shows its note.
func _apply_strategy(key: String) -> void:
	var r: Dictionary = GameState.auto_pick(key)
	if (r["side"] as Dictionary).is_empty():
		_notice = str(r["note"])
		_build()
		return
	_undo = GameState.my_selection()
	GameState.set_selection(r["side"])
	_notice = str(r["note"])
	_build()


## A player's profile over the list; closing it leaves the list untouched. A
## player with few senior games can be backed from here (Backing).
func _open_profile(id: String) -> void:
	var p := GameState.list_player(id)
	if p.is_empty():
		return
	_close_profile()
	var actions := []
	if GameState.can_back(p):
		var run := MatchNotes.count_word(Backing.RUN_GAMES)
		# Already in the side: the promise keeps him there, it gives him nothing he has.
		var picked := GameState.in_current_side(p)
		actions.append({"name": "BackRun", "label": ("Keep in for %s games" if picked else "Back for %s games") % run,
				"detail": ("His place is safe for the next %s games, whatever his form." if picked
						else "A run of %s senior games, starting with the next.") % run
						+ " Leave the player out while he is fit and the promise breaks. It stings.",
				"run": _back.bind(id)})
	_sheet = PlayerSheet.open(self, p, func(): _sheet = null, actions, drop_preview(p))


## What leaving a fit man in the side out this week would cost, before you
## move him (relationship overhaul, Phase 1): his opinion of you, any word it
## breaks, how his mates and rivals take it, and your Respect and Authority.
## Read-only, and the same numbers the round applies. null when he is not in
## the side, not fit, or there is no match to pick for.
static func drop_preview(p: Dictionary) -> Control:
	if GameState.season == null or GameState.my_next_opponent().is_empty() \
			or not GameState.in_current_side(p) or int(p.get("injury_weeks", 0)) > 0:
		return null
	var cost := RelationsView.drop_preview(GameState, p, GameState.relations, not GameState.season.finals.is_empty())
	var box := UiKit.vbox(UiKit.Space.SLIM)
	box.name = "DropPreview"
	box.add_child(UiKit.spacer(UiKit.Space.TIGHT))
	box.add_child(UiKit.subhead("If we leave him out this week"))
	var lines := []
	if int(cost["opinion"]) != 0:
		lines.append(["DropOpinion", "Being left out: opinion of you %+d." % int(cost["opinion"])])
	if int(cost["promise"]) != 0 or not (cost["broken"] as Array).is_empty():
		lines.append(["DropPromise", "Breaking your word: opinion of you %+d." % int(cost["promise"])])
		for i in range((cost["broken"] as Array).size()):
			var b = cost["broken"][i]
			lines.append(["DropBroken_%d" % i, "It breaks: %s" % str(b).trim_suffix(".") + "."])
	for f in cost["fallout"]:
		var tie := ", his " + str(f["what"]) if str(f.get("what", "")) != "" else ""
		lines.append(["DropFallout_" + str(f["id"]), "%s%s: opinion of you %+d." % [str(f["name"]), tie, int(f["opinion"])]])
	var st: Dictionary = cost["standing"]
	for pair in [["respect", "Respect"], ["authority", "Authority"]]:
		var d := int(cost[pair[0]])
		if d != 0 and st.has(pair[0]):
			var now := int(st[pair[0]])
			lines.append(["Drop" + str(pair[1]), "%s: %d to %d." % [pair[1], now, clampi(now + d, 0, 100)]])
	if lines.is_empty():
		lines.append(["DropNothing", "No one takes it to heart."])
	for l in lines:
		var lb := UiKit.lbl(str(l[1]), UiKit.SMALL, UiKit.TEXT)
		lb.name = str(l[0])
		lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(lb)
	return box


## Promise a player a run: the profile closes and the screen says what changed.
func _back(id: String) -> void:
	var out := GameState.back_player(id)
	_close_profile()
	if out != "":
		_notice = out
	_build()


## Closes the open profile.
func _close_profile() -> void:
	if _sheet != null and is_instance_valid(_sheet):
		_sheet.queue_free()
	_sheet = null


## Android Back closes a profile, then the report or the synergy guide, then
## goes from the players not picked back to the oval, then leaves.
func handle_back() -> bool:
	if FirstVisitIntro.close_open(self):
		return true
	if _sheet != null and is_instance_valid(_sheet):
		_close_profile()
		return true
	if _close_chemistry():
		return true
	if _week != null and _week.close_overlay():
		return true
	if _stage == "rest" and is_instance_valid(_rest_page):
		# Back from the players not picked goes to the oval, not off the screen.
		_show_stage("side")
		return true
	return false


## The club's readable ink on the dark page (4.5:1 or better, UiKit.club_ink):
## the heading text must always read, and the guernsey beside it carries
## whose side it is (director, 2026-10-14).
func _side_ink(code: String) -> Color:
	return UiKit.club_name_colour(UiKit.club_ink(code))


## A club's guernsey and name in its ink.
func _side_name(code: String, fs: int, marker := 18.0) -> Control:
	var h := UiKit.hbox(UiKit.Space.CLOSE)
	h.add_child(UiKit.club_marker(code, marker))
	h.add_child(UiKit.line(GameDB.club_name(code), fs, _side_ink(code), true))
	return h


