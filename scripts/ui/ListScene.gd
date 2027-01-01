extends Control
## Your list: how the side stacks up, the best 23 on the ground, and every
## player in one line each - who he is, whether he is available, how good.
## Tap a player for his profile: role, state, development, strengths,
## season and the attributes behind his rating.

## The page's column.
var _root: VBoxContainer
## The pane on show on a phone ("shape" or "list").
var _pane := "shape"
## The open profile or captaincy sheet.
var _profile: Control
## A phone's built panes by key ("shape", "list"): a tab tap shows the other
## pane, building it the first time, and never rebuilds.
var _panes := {}
## A phone's two tabs by pane key, repainted as the panes change.
var _pane_tabs := {}
## Whether the page was last built for a phone.
var _built_narrow := false
## The view width the page was last built for.
var _built_width := 0.0
## The view height the page was last built for.
var _built_height := 0.0
## A PC's stage on show: "best" (Best 23) or "full" (Full list).
var _stage := "best"


## Back to the main menu with no club or list; otherwise builds the page over your club's
## backdrop, rebuilds only when a resize changes the layout, and shows the first-visit intro.
func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if GameState.my_club == "" or GameState.my_list.is_empty():
		Router.replace("main")
		return

	# Your club's colour behind the page, as on the hub and match day
	# (director, 2026-10-10: every screen in the gameday style).
	add_child(ClubBackdrop.new().setup(GameState.my_club))
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	UiKit.apply_insets(margin, 12)
	add_child(margin)

	_root = UiKit.vbox(UiKit.Space.EASY)
	margin.add_child(_root)
	get_viewport().size_changed.connect(func():
		if is_inside_tree() and not UiKit.keyboard_resize(self):
			# A phone's system bars showing or hiding change the height only:
			# the page is the same, so it is not rebuilt (a rebuild is a stall
			# on a phone). Width matters across the phone/PC line; on PC both do,
			# as the page fits its window without scrolling.
			if _narrow() == _built_narrow and (_narrow() or (UiKit.view_width(self) == _built_width
					and UiKit.view_height(self) == _built_height)):
				return
			var places := UiKit.scroll_places(_root)
			_build()
			UiKit.restore_places(_root, places))
	_build()
	FirstVisitIntro.show_if_due.call_deferred(self, "list")


## True under 760 px wide (a phone's layout).
func _narrow() -> bool:
	return UiKit.view_width(self) < 760.0


## Rebuild the page from the career (after a change to the list): the panes
## built so far are dropped and only the one on show is built again.
func _build() -> void:
	UiKit.clear(_root)
	_panes = {}
	_pane_tabs = {}
	_built_narrow = _narrow()
	_built_width = UiKit.view_width(self)
	_built_height = UiKit.view_height(self)
	var train := UiKit.btn("Train", UiKit.SECONDARY)
	train.custom_minimum_size = Vector2(72, 44)
	train.pressed.connect(func(): Router.go("training"))
	_root.add_child(UiKit.top_bar("My list", true, train))
	if not _narrow():
		_pc_stages()
		return
	var tabs := UiKit.hbox(0)
	tabs.name = "ListTabs"
	_root.add_child(tabs)
	for one in [["shape", "ListTabShape", "Best 23"], ["list", "ListTabFull", "Full list"]]:
		var b := UiKit.tab(str(one[2]), _pane == str(one[0]))
		b.name = str(one[1])
		b.pressed.connect(func():
			_pane = str(one[0])
			_show_pane())
		tabs.add_child(b)
		_pane_tabs[str(one[0])] = b
	var links := UiKit.hbox(UiKit.Space.CLOSE)
	links.name = "ListLinks"
	links.add_child(_captaincy_link(true))
	links.add_child(_scouting_link())
	_root.add_child(links)
	_show_pane()


## A PC: the page in two stages, neither scrolling (director's pick B, 2026-11-26).
## Best 23: the board, how we stack up, captaincy and scouting. Full list: every
## man ranked best first, down then across in three columns.
func _pc_stages() -> void:
	var tabs := UiKit.hbox(UiKit.Space.TIGHT)
	tabs.name = "ListStages"
	_root.add_child(tabs)
	for s in [["best", "Best 23"], ["full", "Full list"]]:
		var t := UiKit.tab(str(s[1]), _stage == str(s[0]))
		t.name = "Stage_" + str(s[0])
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.pressed.connect(func():
			_stage = str(s[0])
			_build())
		tabs.add_child(t)
	if _stage == "full":
		_root.add_child(_full_stage())
		return
	var row := UiKit.hbox(UiKit.Space.GUTTER)
	row.name = "BestStage"
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root.add_child(row)
	# The board fills the height there is; where even its least is too tall (the largest
	# text in a small window) it scrolls.
	var sc := UiKit.scroll(_shape_panel())
	sc.name = "BestScroll"
	sc.size_flags_stretch_ratio = 1.9
	row.add_child(sc)
	var facts := _facts_column()
	if UiKit.view_height(self) >= 540.0 * UiKit.text_scale:
		row.add_child(facts)
		return
	# So do the facts, or the links at their foot would be out of reach.
	var beside := UiKit.scroll(facts)
	beside.name = "FactsScroll"
	row.add_child(beside)


## Beside the board: how the side stacks up, a line each, the count, captaincy and
## scouting, then, on a window with the height for them, the best of the men outside the 23.
func _facts_column() -> Control:
	# A window as low as a TV's gives the gaps' room to the links at the foot.
	var col := UiKit.vbox(UiKit.Space.ROOM if UiKit.view_height(self) >= 540.0 * UiKit.text_scale else UiKit.Space.CLOSE)
	col.name = "ListFacts"
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(UiKit.section("How we stack up"))
	col.add_child(_stack_up())
	col.add_child(UiKit.section("Our list"))
	col.add_child(UiKit.lbl(_count_line(), UiKit.BODY, UiKit.TEXT))
	col.add_child(_captaincy_link(false))
	col.add_child(_scouting_link())
	var out := _outside() if UiKit.view_height(self) >= 640.0 * UiKit.text_scale else []
	if not out.is_empty():
		var head := UiKit.section_row("Outside the 23", "")
		head.name = "OutsideHead"
		col.add_child(head)
		var line := head.get_child(-1) as Control
		line.add_theme_constant_override("separation", UiKit.Space.CLOSE)
		for l in _number_labels():
			line.add_child(l)
		var rows := UiParts.FitRows.new()
		rows.name = "OutsideRows"
		for p in out:
			rows.add_child(_compact_row(p))
		# How many there was no room for: a way to the page that has them.
		var more := UiKit.text_action("", UiKit.SECONDARY)
		more.name = "OutsideMore"
		more.alignment = HORIZONTAL_ALIGNMENT_LEFT
		more.pressed.connect(func():
			_stage = "full"
			_build())
		rows.closing(more, func(n: int) -> void:
			var said := "%d more in Full list ›" % n
			if more.text != said:
				more.text = said)
		col.add_child(rows)
	return col


## Everyone on our list the Best 23 on the board leaves out, best first.
func _outside() -> Array:
	var ids := {}
	for group: Array in GameState.current_side().values():
		for id in group:
			ids[str(id)] = true
	var out: Array = GameState.my_list.filter(func(p): return not ids.has(str(p["id"])))
	out.sort_custom(func(a, b): return int(Rating.ovr(a)) > int(Rating.ovr(b)))
	return out


## The least room the words for a line's place take, and the shortest bar that leaves them more:
## with less than that the longest ("The best in the competition") goes on to a second line.
const STAND_W := 130
const STAND_BAR := 84


## Where each line of the side stands in the league: its name, a bar (full for the best
## of them) and the words for it.
func _stack_up() -> Control:
	var v := UiKit.vbox(UiKit.Space.SLIM)
	v.name = "LineStanding"
	# The words' column is as wide as the longest of them, so the bars get the rest and
	# still end in one place.
	var wide := 0.0
	for r in GameState.my_line_standing():
		wide = maxf(wide, UiKit.FONT.get_string_size(str(r[1]).left(1).to_upper() + str(r[1]).substr(1),
				HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(UiKit.BODY)).x + 1.0)
	wide = ceilf(wide)
	var all_words: Array[Control] = []
	for r in GameState.my_line_standing():
		var place := int(r[2])
		var clubs := maxi(2, int(r[3]))
		var said := str(r[1])
		var row := UiParts.bar_row(str(r[0]), said.left(1).to_upper() + said.substr(1),
				float(clubs - place + 1) / float(clubs), UiKit.AUTO_COLOUR, 76.0)
		(row.find_child("Name", true, false) as Label).add_theme_font_override("font", UiKit.BOLD)
		var words := row.find_child("Value", true, false) as Label
		words.add_theme_font_override("font", UiKit.FONT)
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.custom_minimum_size.x = minf(wide, float(UiKit.px(STAND_W)))
		all_words.append(words)
		v.add_child(row)
	v.resized.connect(func() -> void:
		var left := v.size.x - UiKit.px(76 + STAND_BAR) - UiKit.Space.ROOM * 2.0
		for words in all_words:
			words.custom_minimum_size.x = minf(wide, maxf(left, float(UiKit.px(STAND_W)))))
	return v


## Captaincy, a row that opens its sheet and says who leads.
func _captaincy_link(surnames: bool) -> Control:
	var b := _link("Captaincy", _captains(surnames), "CaptaincyOpen")
	b.pressed.connect(_open_captaincy)
	return b


## A link row whose second line, a fact, reads at full strength and wraps rather than
## cutting a name.
func _link(title: String, detail: String, node_name: String) -> UiParts.RowButton:
	var b := UiParts.link_row(title, detail)
	b.name = node_name
	(b.find_child("Detail", true, false) as Label).add_theme_color_override("font_color", UiKit.TEXT)
	return b


## "30 senior  ·  7 rookie  ·  2 injured"; before the rookie list (1997), and where the
## lists' own headings say the split (`split` off), "37 on our list".
func _count_line(split := true) -> String:
	var injured := 0
	for p in GameState.my_list:
		if int(p.get("injury_weeks", 0)) > 0:
			injured += 1
	# Before the rookie list (1997) a club has one list.
	var count := "%d on our list" % GameState.my_list.size()
	if split and (RookieList.in_force() or RookieList.rookie_count(GameState.my_list) > 0):
		count = "%d senior  ·  %d rookie" % [RookieList.senior_count(GameState.my_list),
				RookieList.rookie_count(GameState.my_list)]
	if injured > 0:
		count += "  ·  %d injured" % injured
	return count


## The captain and his deputies by name (a phone row, by surname so all three fit).
func _captains(surnames: bool) -> String:
	var named := PackedStringArray()
	for id in Captaincy.ids(GameState.captaincy_record(GameState.my_club)):
		for q in GameState.my_list:
			if str(q.get("id", "")) == str(id):
				named.append(GameDB.card_surname(q) if surnames else GameDB.player_display_name(q))
	return ", ".join(named) if not named.is_empty() else "No captain named"


## The Full list stage: the lists' spots, then every man ranked best first, down then across.
func _full_stage() -> Control:
	var page := UiKit.vbox(UiKit.Space.CLOSE)
	page.name = "FullStage"
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var top := UiKit.hbox(UiKit.GAP)
	page.add_child(top)
	_spots(top, page)
	var hint := UiKit.lbl("%s a name for his profile" % ScreenLayout.tap_word(), UiKit.SMALL, UiKit.MUTED)
	hint.autowrap_mode = TextServer.AUTOWRAP_OFF
	top.add_child(hint)
	var ranked: Array = GameState.my_list.duplicate()
	ranked.sort_custom(func(a, b): return int(Rating.ovr(a)) > int(Rating.ovr(b)))
	var per := ceili(ranked.size() / 3.0)
	var grid := UiKit.hbox(UiKit.Space.COLUMN)
	grid.name = "FullColumns"
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(grid)
	for c in range(3):
		var v := VBoxContainer.new()
		v.name = "FullColumn_%d" % c
		v.add_theme_constant_override("separation", 0)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.size_flags_vertical = Control.SIZE_EXPAND_FILL
		grid.add_child(v)
		v.add_child(_numbers_head())
		var men := ranked.slice(c * per, mini(ranked.size(), (c + 1) * per))
		for q in men:
			v.add_child(_compact_row(q))
		# Every column has as many slots as the first, so rows line up across.
		for i in range(per - men.size()):
			var pad := Control.new()
			pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
			pad.custom_minimum_size = Vector2(0, 22)
			pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
			v.add_child(pad)
	return page


## Why a club has `n` Category B rookies outside the rule: its real list did.
static func _cat_b_over_words(n: int) -> String:
	var words := "The club's real list had %d. A club usually has %d spots for them." % [n, RookieList.cat_b_spots()]
	if EraRules.first_nations_spots() > 0:
		words += " With all %d filled, one must be a First Nations player." % RookieList.cat_b_spots()
	return words + " They take no rookie list spot and don't count in the 44."


## The lists' spots on one line, in the phone's words; a club over its Category B
## spots says why under it, never "3 / 2" with no reason.
func _spots(top: Control, page: Control) -> void:
	var seniors := RookieList.seniors(GameState.my_list)
	var rookies := RookieList.rookies(GameState.my_list).filter(func(q): return not RookieList.is_cat_b(q))
	var cat_b := RookieList.rookies(GameState.my_list).filter(func(q): return RookieList.is_cat_b(q))
	var heads := [["SeniorListHead", "Senior list  %d / %d" % [seniors.size(), RookieList.senior_spots()]],
			["RookieListHead", "Rookie list  %d / %d" % [rookies.size(), RookieList.cat_a_spots()]]]
	var over_b: bool = not RookieList.cat_b_fits(GameState.my_list)
	if not cat_b.is_empty():
		heads.append(["CatBListHead", "Category B rookies  %d" % cat_b.size() if over_b
				else "Category B rookies  %d / %d" % [cat_b.size(), RookieList.cat_b_spots()]])
	var spots := UiKit.hbox(UiKit.Space.WIDER)
	spots.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spots)
	for h in heads:
		var l := UiKit.lbl(str(h[1]), UiKit.BODY, UiKit.HEAD, true)
		l.name = str(h[0])
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		spots.add_child(l)
	if over_b:
		var why := UiKit.lbl(_cat_b_over_words(cat_b.size()), UiKit.SMALL, UiKit.MUTED)
		why.name = "CatBListWhy"
		why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		page.add_child(why)


## A column's head: OVR and POT over the rows' numbers.
func _numbers_head() -> Control:
	var hc := UiKit.hbox(UiKit.Space.CLOSE)
	hc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hc.custom_minimum_size = Vector2(0, 22)
	var push := Control.new()
	push.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hc.add_child(push)
	for th in _number_labels():
		hc.add_child(th)
	return hc


## "OVR" and "POT", each as wide as the figures under it (_compact_row).
func _number_labels() -> Array[Label]:
	var out: Array[Label] = []
	for t in ["OVR", "POT"]:
		var th := UiKit.line(t, UiKit.SMALL, UiKit.MUTED, true)
		th.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		th.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		th.custom_minimum_size = Vector2(28, 0)
		th.size_flags_vertical = Control.SIZE_SHRINK_END
		out.append(th)
	return out


## One man in one line of the Full list stage: guernsey, name, then what stops him
## playing if anything (else his marks and who he is), his rating and potential.
func _compact_row(p: Dictionary) -> Control:
	var row := Button.new()
	row.name = "Row_" + str(p["id"])
	row.custom_minimum_size = Vector2(0, 22)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.focus_mode = Control.FOCUS_NONE
	# A window with the height for it reads a size up.
	var roomy := UiKit.view_height(self) >= 640.0
	var small := UiKit.BODY if roomy else UiKit.SMALL
	for state in ["normal", "hover", "pressed", "focus"]:
		row.add_theme_stylebox_override(state, UiKit.line_row(state == "hover" or state == "pressed"))
	row.pressed.connect(_open_profile.bind(str(p["id"])))
	UiKit.feel(row, "soft")
	var h := UiKit.hbox(UiKit.Space.CLOSE if roomy else UiKit.Space.THIN)
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(h)
	var num := UiKit.figure(str(p["num"]), UiKit.NAME, UiKit.club_ink(GameState.my_club))
	num.name = "Guernsey"
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	num.custom_minimum_size = Vector2(24, 0)
	h.add_child(num)
	var name_l := UiKit.ellipsis(GameDB.player_display_name(p), small, UiKit.TEXT, true)
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# His name is never what gives way.
	name_l.custom_minimum_size.x = ceilf(UiKit.mark_w(name_l.text, small)) + 2.0
	h.add_child(name_l)
	var info := UiKit.hbox(0)
	info.name = "RowInfo"
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_stretch_ratio = 3.0
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(info)
	_info_bits(info, p, UiKit.SECONDARY if roomy else UiKit.FINE)
	var ov := UiKit.figure(str(int(Rating.ovr(p))), UiKit.NAME if roomy else UiKit.BODY)
	ov.name = "RowOvr"
	ov.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ov.custom_minimum_size = Vector2(28, 0)
	ov.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(ov)
	var pot := UiKit.figure("%d" % int(p.get("potential", Rating.ovr(p))), UiKit.NAME if roomy else UiKit.BODY, UiKit.MUTED)
	pot.name = "RowPot"
	pot.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pot.custom_minimum_size = Vector2(28, 0)
	pot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(pot)
	for n in h.find_children("*", "Control", true, false):
		(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	return row


## The compact row's middle: what keeps him out when anything does, else who he is.
## His marks (untouchable, chemistry, past concussions) are on his profile only
## (director's pick, 2026-11-26), so a PC row is never cut for them.
func _info_bits(info: Control, p: Dictionary, fs: int) -> void:
	var status := _status(p)
	var l: Label
	if str(status[0]) != "":
		# "Out 3 weeks", and in a narrow column the weeks alone, in the same red.
		var out := PackedStringArray([str(status[0])])
		if out[0].begins_with("Out "):
			out.append(out[0].trim_prefix("Out "))
		l = UiKit.fit_line(out, fs, status[1], true)
		l.name = "RowStatus"
		# A cut always ends in "…": Godot drops it when under six letters stay,
		# and "Conc" then reads as a word.
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS_FORCE
	else:
		var who := PackedStringArray()
		if RookieList.is_cat_b(p):
			who.append("Cat B")
		elif RookieList.is_rookie(p):
			who.append("Rookie")
		var type := Roles.label(p)
		var says := PackedStringArray()
		if who.is_empty():
			# With no room for his type, his line: "Defender" for "Small defender", or its code.
			var line := type.get_slice(" ", type.get_slice_count(" ") - 1)
			says.append(str(p.get("role", "")))
			says.append(line.left(1).to_upper() + line.substr(1))
		who.append(type)
		if float(p.get("age", 0.0)) > 0.0:
			who.append("%d" % int(p["age"]))
		for n in range(1, who.size() + 1):
			says.append(" · ".join(who.slice(0, n)))
		says.reverse()
		l = UiKit.fit_line(says, fs, UiKit.MUTED)
		l.name = "RowIdentity"
	info.add_child(l)


## A phone: show the pane the tabs ask for, building it the first time it is shown.
func _show_pane() -> void:
	var key := _pane
	if not _panes.has(key):
		_panes[key] = _build_pane()
		_root.add_child(_panes[key])
	for k in _panes:
		(_panes[k] as Control).visible = k == key
	for k in _pane_tabs:
		UiKit.paint_tab(_pane_tabs[k], k == key)


## A phone's pane: the Best 23 with how it stacks up under it, or the full list; one
## scroll each. A swipe that starts on a guernsey or a row still scrolls it: the kit
## lets drags through every button inside a scroll.
func _build_pane() -> Control:
	var page := UiKit.vbox(UiKit.Space.ROOM)
	var sc := UiKit.scroll(page)
	if _pane == "shape":
		page.name = "ShapePage"
		sc.name = "ShapeScroll"
		page.add_child(_shape_panel())
		page.add_child(UiKit.section("How we stack up"))
		page.add_child(_stack_up())
		return sc
	page.name = "ListPage"
	page.add_child(UiKit.lbl(_count_line(false), UiKit.BODY, UiKit.TEXT, true))
	page.add_child(_full_list_panel())
	return sc


## The Best 23 on the selection board, only to look at: every name on his card, on a phone
## (guide §4.3: one board grammar) and on a PC, where the ground runs across with the
## interchange under it and takes the height the window has. A tap opens his profile.
func _shape_panel() -> TeamBuilder:
	var board := TeamBuilder.new()
	board.name = "Best22Board"
	board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board.inspect.connect(_open_profile)
	if not _narrow():
		board.field_only = true
		board.stacked = true
		board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	board.setup(GameState.current_side(), not _narrow(), [], true)
	return board


## The full list: the senior list, the rookie list and Category B rookies, by role, each
## list under a heading with its spots.
func _full_list_panel() -> Control:
	var lbox := UiKit.vbox(UiKit.Space.CLOSE)
	lbox.name = "ListRows"

	# Two lists (row 88): the senior list, then the rookie list, each with its spots.
	var seniors := RookieList.seniors(GameState.my_list)
	var rookies := RookieList.rookies(GameState.my_list).filter(func(q): return not RookieList.is_cat_b(q))
	var cat_b := RookieList.rookies(GameState.my_list).filter(func(q): return RookieList.is_cat_b(q))
	# Before the rookie list (1997, EraRules) a club has one list, not a senior one.
	var one_list := not RookieList.in_force() and rookies.is_empty() and cat_b.is_empty()
	lbox.add_child(_list_head("SeniorListHead", "Our list" if one_list else "Senior list", seniors.size(), RookieList.senior_spots()))
	_role_groups(lbox, seniors, false)
	# The rookie list from 1997 (EraRules); before it there is none to show.
	if not one_list:
		lbox.add_child(UiKit.spacer(UiKit.GAP))
		lbox.add_child(_list_head("RookieListHead", "Rookie list", rookies.size(), RookieList.cat_a_spots()))
	if rookies.is_empty() and RookieList.in_force():
		# The mid-season rookie draft runs from 2019 (EraRules).
		var none := UiKit.lbl("No rookies yet. The Rookie Draft and the mid-season rookie draft fill these spots."
				if EraRules.on("midseason_draft", EraRules.list_year()) else "No rookies yet. The Rookie Draft fills these spots.",
				UiKit.BODY, UiKit.MUTED)
		none.name = "RookieListNone"
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbox.add_child(none)
	elif not rookies.is_empty():
		_role_groups(lbox, rookies, true)
	# Category B rookies have their own spots, outside the 44 (real lists).
	if not cat_b.is_empty():
		lbox.add_child(UiKit.spacer(UiKit.GAP))
		# A club that started outside the rule, as its real list was, shows the
		# count alone and says why: "3 / 2" is no rule.
		var over_b: bool = not RookieList.cat_b_fits(GameState.my_list)
		lbox.add_child(_list_head("CatBListHead", "Category B rookies", cat_b.size(), 0 if over_b else RookieList.cat_b_spots()))
		var why_words := "They have their own spots. They take no rookie list spot and don't count in the 44."
		if over_b:
			why_words = _cat_b_over_words(cat_b.size())
		var why := UiKit.lbl(why_words,
				UiKit.SECONDARY, UiKit.MUTED)
		why.name = "CatBListWhy"
		why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbox.add_child(why)
		_role_groups(lbox, cat_b, true)
	return lbox


## A list's heading: its name, with how many are on it (of how many spots, when it has a
## count to say) at the other end.
func _list_head(node_name: String, title: String, count: int, spots: int) -> Control:
	var h := UiKit.section_row(title, "%d of %d spots" % [count, spots] if spots > 0 else "%d players" % count)
	h.name = node_name
	return h


## Players under a heading per position, best first. A rookie list skips an
## empty position.
func _role_groups(lbox: Control, players: Array, skip_empty: bool) -> void:
	var grouped := {}
	for r in ["RUCK", "MID", "DEF", "FWD"]:
		grouped[r] = []
	for p in players:
		grouped[str(p["role"])].append(p)
	for r in ["RUCK", "MID", "DEF", "FWD"]:
		var g: Array = grouped[r]
		if skip_empty and g.is_empty():
			continue
		g.sort_custom(func(a, b): return int(Rating.ovr(a)) > int(Rating.ovr(b)))
		lbox.add_child(UiKit.spacer(UiKit.Space.THIN))
		# STYLE-05: each position heads its group in its role colour at name
		# weight (role colours are ink only, style guide 2.1), not small grey.
		var gh := UiKit.lbl("%s  ·  %d" % [UiKit.ROLE_LABEL[r], g.size()],
				UiKit.NAME, UiKit.ROLE_COLOUR[r], true)
		gh.name = "RoleHead_" + r
		lbox.add_child(gh)
		for p in g:
			lbox.add_child(_list_row(p))


## One player in one row (UiParts.player_row): his number and name, who he is (type,
## age, height) with anything that stops him playing before it, and how good he is.
## Everyone on this list plays for you, whatever club he came from (p["club"] can be
## his source club after a league re-draft). Tap for his profile.
func _list_row(p: Dictionary) -> Control:
	var bits := PackedStringArray([Roles.label(p)])
	if float(p.get("age", 0.0)) > 0.0:
		bits.append("%d" % int(p["age"]))
	if float(p.get("height_cm", 0.0)) > 0.0:
		bits.append("%d cm" % int(p["height_cm"]))
	var status := _status(p)
	var row := UiParts.player_row(p, GameState.my_club, " · ".join(bits), str(status[0]), status[1])
	row.name = "Row_" + str(p["id"])
	row.focus_mode = Control.FOCUS_NONE
	row.pressed.connect(_open_profile.bind(str(p["id"])))
	# What else is on his card, each on a line of its own, so his name and his details
	# are never cut for it: the untouchable mark, his familiarity (row 125), and his
	# concussions in five years once they matter (MedicalPanel).
	var who := row.find_child("Who", true, false)
	var more := []
	if GameState.is_untouchable(str(p["id"])):
		more.append(["RowUntouchable", "Untouchable", UiKit.TEXT, true])
	if TeamFamiliarity.tag(p) != "":
		more.append(["RowFamiliarity", TeamFamiliarity.tag(p), UiKit.TEXT, false])
	var knocks := GameState.concussions_in_window(p)
	if knocks >= MedicalPanel.SHOWN_FROM:
		more.append(["RowConcussions", MedicalPanel.count_text(knocks), UiKit.BAD, true])
	for m in more:
		var l := UiKit.ellipsis(str(m[1]), UiKit.SECONDARY, m[2], bool(m[3]))
		l.name = str(m[0])
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		who.add_child(l)
	row.row.add_child(UiParts.rating_plates(int(Rating.ovr(p)), int(p.get("potential", Rating.ovr(p)))))
	return row


## The one thing that matters most about his availability: [text, colour].
func _status(p: Dictionary) -> Array:
	var weeks := int(p.get("injury_weeks", 0))
	if Injuries.concussion_text(p) != "":
		return [Injuries.concussion_text(p), UiKit.BAD]
	if weeks > 0:
		return ["Out %s" % ("1 week" if weeks == 1 else "%d weeks" % weeks), UiKit.BAD]
	if bool(p.get("rested", false)):
		return ["Rested", UiKit.MUTED]
	if ClubLife.morale(p) < 40:
		return ["Unhappy", UiKit.BAD]
	return ["", UiKit.TEXT]


## His profile (PlayerSheet): who he is, his state, how good and how much
## room, what he is picked for, his season and his attributes.
func _open_profile(id: String) -> void:
	var p := GameState.list_player(id)
	if p.is_empty():
		return
	_close_profile()
	# One toggle: rivals stop asking for him in trade talks. Nothing about his rating.
	var on := GameState.is_untouchable(id)
	var actions := [{"name": "Untouchable",
			"label": "Remove untouchable mark" if on else "Mark untouchable",
			"detail": "Rivals are not asking for him in trade talks." if on else "Rivals stop asking for him in trade talks.",
			"run": func():
				GameState.set_untouchable(id, not on)
				_build()
				_open_profile(id)}]
	if RookieList.is_rookie(p):
		var block := RookieList.upgrade_block(GameState, GameState.my_club, id)
		var used := RookieList.senior_count(GameState.my_list)
		actions.append({"name": "Upgrade", "label": "Upgrade to the senior list",
				"disabled": block != "",
				"detail": block if block != "" else "He takes a senior spot: %d of %d used. His wage rises to the senior minimum, %s a season." % [
						used, RookieList.senior_spots(), Contracts.money(RookieList.senior_wage(GameState.season_year))],
				"run": func():
					if RookieList.upgrade(GameState, GameState.my_club, id):
						GameState.autosave()
					_build()
					_open_profile(id)})
	_profile = PlayerSheet.open(self, p, func(): _profile = null, actions)


## Opens the captaincy sheet, marks it done for the week and rebuilds when it closes.
func _open_captaincy() -> void:
	_close_profile()
	WeekChecklist.mark(GameState, "captaincy")
	_profile = CaptaincySheet.open(self, func():
		_profile = null
		_build())


## Closes the open sheet, if any.
func _close_profile() -> void:
	if _profile != null and is_instance_valid(_profile):
		_profile.queue_free()
	_profile = null


## Android Back closes a profile before leaving the list.
func handle_back() -> bool:
	if FirstVisitIntro.close_open(self):
		return true
	if _profile != null and is_instance_valid(_profile):
		if _profile.has_meta("back") and bool((_profile.get_meta("back") as Callable).call()):
			return true
		_close_profile()
		return true
	return false


## How many attribute columns fit: 1 under 520 px, 2 under 1000, else 3.
func _attr_columns() -> int:
	var w := UiKit.view_width(self)
	if w < 520.0:
		return 1
	return 2 if w < 1000.0 else 3


## The scouting list (row 130, ScoutingScene): a row like Captaincy's, saying
## how many prospects are on it.
func _scouting_link() -> Control:
	var n := ScoutingList.rows(GameState).size()
	var b := _link("Scouting list", "%d of %d prospects" % [n, ScoutingList.LIMIT], "ScoutingOpen")
	b.pressed.connect(func(): Router.go("scouting"))
	return b
