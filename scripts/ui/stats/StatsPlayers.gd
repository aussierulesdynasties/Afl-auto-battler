class_name StatsPlayers
extends RefCounted
## Season stats > Players: every player's season across the whole competition
## (StatBook), not his ratings. A phone shows one stat at a time as a
## leaderboard: the leader large in his own guernsey, then rank, club, full name
## and one big figure, each with its bar against the leader's. A wide screen adds
## the table, its columns in football groups with words in the headings; tap a
## heading to sort (again to reverse). Totals or per game; filters in a sheet
## (club, position, age, role, trait, games). Tap a player for his season and career.

## Column groups: [key, label, [[stat, heading, full name], ...]]. A stat is
## a StatBook key, a StatBook rate ("accuracy", ...) or "kh" (kicks to each
## handball).
const GROUPS := [
	["overall", "Overall", [["rating", "PR", "player rating"]]],
	["disposals", "Disposals", [["disposals", "D", "disposals"], ["kicks", "K", "kicks"],
			["handballs", "H", "handballs"], ["efficiency", "DE%", "disposal efficiency"]]],
	["ground", "Ground gained", [["metres_gained", "MG", "metres gained"],
			["running_bounces", "RB", "running bounces"], ["inside50", "I50", "inside 50s"],
			["rebounds", "R50", "rebound 50s"]]],
	["contest", "Contested ball", [["contested_possessions", "CP", "contested possessions"],
			["uncontested_possessions", "UP", "uncontested possessions"],
			["cp_rate", "CP%", "contested possession rate"], ["ground_ball_gets", "GBG", "ground-ball gets"],
			["clearances", "CL", "clearances"], ["cba", "CBA", "centre bounce attendances"],
			["dont_argues", "DA", "don't argues"], ["evaded_tackles", "ET", "evaded tackles"]]],
	["marking", "Marking", [["marks", "M", "marks"], ["contested_marks", "CM", "contested marks"],
			["intercept_marks", "IM", "intercept marks"]]],
	["goals", "Goals", [["goals", "G", "goals"], ["behinds", "B", "behinds"],
			["shots", "SH", "shots at goal"], ["accuracy", "ACC%", "goalkicking accuracy"],
			["goal_assists", "GA", "goal assists"]]],
	["setshots", "Set shots and open play", [["set_shots", "SS", "set shots"], ["set_goals", "SG", "set-shot goals"],
			["set_accuracy", "SS%", "set-shot accuracy"], ["open_accuracy", "OP%", "open-play accuracy"],
			["score_involvements", "SI", "score involvements"]]],
	["ruck", "Ruck", [["hitouts", "HO", "hit-outs"], ["ruck_contests", "RC", "ruck contests"],
			["hitout_win", "HO%", "hit-out win rate"], ["hitouts_adv", "HA", "hit-outs to advantage"]]],
	["defence", "Defence", [["intercepts", "INT", "intercepts"], ["tackles", "T", "tackles"],
			["one_percenters", "1%", "one percenters"], ["spoils", "SP", "spoils"],
			["pressure_acts", "PA", "pressure acts"]]],
	["discipline", "Discipline", [["frees_for", "FF", "frees for"], ["frees_against", "FA", "frees against"],
			["clangers", "CG", "clangers"], ["fines", "$", "tribunal fines"]]],
]
## A rate ranks only players with enough under it, scaled to the rounds
## played: so many a round (shots, ruck contests...), at least one.
const QUALIFY := {
	"accuracy": ["shots", 1.0, "shots"], "set_accuracy": ["set_shots", 0.5, "set shots"],
	"open_accuracy": ["open_shots", 0.5, "open-play shots"],
	"hitout_win": ["ruck_contests", 6.0, "ruck contests"], "cp_rate": ["possessions", 6.0, "possessions"],
	"efficiency": ["disposals", 6.0, "disposals"], "kh": ["handballs", 2.0, "handballs"],
}
## How many players a page shows.
const PAGE := 50
## The position filter's options.
const POSITIONS := [["", "All positions"], ["DEF", "Defenders"], ["MID", "Midfielders"],
		["RUCK", "Rucks"], ["FWD", "Forwards"]]
## The age filter's options.
const AGES := [["", "All ages"], ["u21", "21 and under"], ["22_25", "22 to 25"],
		["26_29", "26 to 29"], ["30", "30 and over"]]
## The games filter's options.
const GAMES := [["1", "Played a game"], ["5", "5 games or more"], ["10", "10 games or more"],
		["0", "Every listed player"]]

static var _group := "disposals"
static var _per_game := false
static var _sort := "disposals"
static var _desc := true
static var _shown := PAGE
static var _filters := {"club": "", "pos": "", "age": "", "role": "", "trait": "", "games": "1"}


## The Players page: what it ranks by, then the table on a wide screen or the
## leaderboard on a phone, and who a rate ranks.
static func build(host: Control) -> Control:
	var v := UiKit.vbox(UiKit.GAP)
	v.name = "StatsPlayers"
	var wide: bool = host.call("wide")
	if not GameState.season_stats.is_empty() and int(GameState.season_stats_from) > 0:
		v.add_child(UiKit.lbl("Counted from round %d. This career's earlier rounds came before season records were kept."
				% (int(GameState.season_stats_from) + 1), UiKit.BODY))
	var controls := _controls(host, wide)
	v.add_child(controls)
	var rows := _rows()
	if rows.is_empty():
		if not wide:
			v.add_child(_mode(host, wide))
		var none := UiKit.lbl("No one has played a game yet." if GameState.season_stats.is_empty()
				else "No players match these filters.", UiKit.NAME, UiKit.TEXT, true)
		none.name = "PlayersEmpty"
		v.add_child(none)
		return v
	_sort_rows(rows)
	if wide:
		var table := _table(host, rows)
		v.add_child(table)
		# The controls start where the table starts.
		controls.custom_minimum_size.x = table.custom_minimum_size.x
		controls.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	else:
		v.add_child(_board(host, rows))
	_qualify_note(v)
	return v


# ---------------------------------------------------------------------------
# Controls: the stat, totals or per game, filters
# ---------------------------------------------------------------------------
## The controls: the stat the players are ranked by (the page's heading, and the way
## to another), the Filters button and, with any set, what is on show. A wide screen
## has totals or per game on the same line; a phone's list wears them as its tabs.
static func _controls(host: Control, wide: bool) -> Control:
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	var row: Container = UiKit.hbox(UiKit.GAP) if wide else HFlowContainer.new()
	row.name = "PlayersControls"
	row.add_theme_constant_override("h_separation", UiKit.GAP)
	row.add_theme_constant_override("v_separation", UiKit.Space.CLOSE)
	v.add_child(row)
	# The stat, chosen by its name. The list is a sheet, not a pop-up menu:
	# forty stats are taller than a phone, and a pop-up menu does not follow
	# a finger (director's phone playtest, 2026-10-10).
	var pick := StatsSide.drop(_cap(_name_of(_sort)), UiKit.NAME)
	pick.name = "StatPick"
	pick.custom_minimum_size = Vector2(300 if wide else 0, 44)
	pick.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN if wide else Control.SIZE_EXPAND_FILL
	pick.pressed.connect(func(): open_stats(host))
	row.add_child(pick)
	var active := _active_text()
	if wide:
		row.add_child(_mode(host, wide))
		var gap := Control.new()
		gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(gap)
		if active != "":
			row.add_child(_showing(host, active, wide))
	var fb := UiKit.btn("Filters" if active == "" else "Filters (%d)" % _active_count(), UiKit.BODY)
	fb.name = "FiltersToggle"
	fb.custom_minimum_size = Vector2(96, 44)
	fb.pressed.connect(func(): open_filters(host))
	row.add_child(fb)
	if active != "" and not wide:
		v.add_child(_showing(host, active, wide))
	return v


## Totals or per game: one line of words, the current one underlined.
static func _mode(host: Control, wide: bool) -> HBoxContainer:
	var m := UiKit.segmented("StatMode", [["total", "Totals"], ["per_game", "Per game"]],
			"per_game" if _per_game else "total", func(key: String):
				_per_game = key == "per_game"
				host.call("refresh"))
	if not wide:
		StatsSide.head_board(m)
		for b in m.get_children():
			(b as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return m


## The filters in force, in words, and the way back to everyone.
static func _showing(host: Control, active: String, wide: bool) -> Control:
	var h := UiKit.hbox(UiKit.Space.ROOM)
	var said := "Showing " + active
	var t := UiKit.line(said, UiKit.BODY) if wide else UiKit.lbl(said, UiKit.BODY)
	t.name = "ActiveFilters"
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(t)
	var reset := UiKit.btn("Reset", UiKit.BODY)
	reset.name = "FiltersReset"
	reset.custom_minimum_size = Vector2(80, 44)
	reset.pressed.connect(func():
		reset_filters()
		host.call("refresh"))
	h.add_child(reset)
	return h


## Where the stat sheet's next column of groups starts on a wide screen.
const STAT_STACKS := [0, 4, 7]


## Every stat as a sheet over the list, two to a line under its group's name; a wide
## screen stands the groups in three columns. A tap on a stat ranks by it.
static func open_stats(host: Control) -> void:
	var wide: bool = host.call("wide")
	var box := UiKit.modal_box(host, 1080.0 if wide else 520.0, 0.0)
	var overlay: Control = box["overlay"]
	overlay.name = "StatSheet"
	UiKit.close_on_outside_tap(box)
	host.call("open_sheet", overlay)
	var v: VBoxContainer = box["body"]
	v.add_child(UiKit.sheet_title("Rank players by"))
	var side := UiKit.hbox(UiKit.Space.SPREAD)
	v.add_child(side)
	var stack: VBoxContainer = null
	for i in range(GROUPS.size()):
		var g: Array = GROUPS[i]
		if stack == null or (wide and STAT_STACKS.has(i)):
			stack = UiKit.vbox(UiKit.Space.CLOSE)
			stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			side.add_child(stack)
		if stack.get_child_count() > 0:
			stack.add_child(UiKit.spacer(UiKit.Space.SLIM))
		var head := UiKit.subhead(str(g[1]))
		head.name = "StatGroup_" + str(g[0])
		stack.add_child(head)
		var options := []
		for c in g[2]:
			options.append([str(c[0]), _cap(str(c[2]))])
		var grid := UiKit.choice_grid("Stat", options, _sort, mini(2, options.size()), func(key: String):
			pick_stat(key)
			host.call("close_sheet")
			host.call("refresh"))
		grid.name = "StatChoices_" + str(g[0])
		if wide:
			for b in grid.get_children():
				(b as Control).custom_minimum_size.y = 36
		stack.add_child(grid)
	var done := UiKit.btn("Close", UiKit.NAME)
	done.name = "StatSheetClose"
	UiParts.foot(box["footer"], null, [done], wide)
	done.pressed.connect(func(): host.call("close_sheet"))


## The filters as a sheet over the list, which follows each choice as it is made.
static func open_filters(host: Control) -> void:
	var wide: bool = host.call("wide")
	var box := UiKit.modal_box(host, 760.0 if wide else 520.0, 0.0)
	var overlay: Control = box["overlay"]
	overlay.name = "FiltersSheet"
	UiKit.close_on_outside_tap(box)
	host.call("open_sheet", overlay)
	var v: VBoxContainer = box["body"]
	v.add_child(UiKit.sheet_title("Filters"))
	v.add_child(_filter_row(host, wide))
	var reset := UiKit.btn("Reset", UiKit.NAME)
	reset.name = "FiltersSheetReset"
	reset.pressed.connect(func():
		reset_filters()
		host.call("close_sheet")
		host.call("refresh"))
	var done := UiKit.btn("Done", UiKit.NAME, true)
	done.name = "FiltersDone"
	done.pressed.connect(func(): host.call("close_sheet"))
	UiParts.foot(box["footer"], null, [reset, done], wide)


## Rank by a stat: it leads, most first, and its group is the table's.
## Player rating opens on Per game, as the game ranks it (director, 2026-10-11);
## leaving it goes back to Totals.
static func pick_stat(key: String) -> void:
	if key == "rating":
		_per_game = true
	elif _sort == "rating":
		_per_game = false
	for g in GROUPS:
		for c in g[2]:
			if str(c[0]) == key:
				_group = str(g[0])
				_sort = key
				_desc = true
				_shown = PAGE


# ---------------------------------------------------------------------------
# The leaderboard (a phone): one stat, ranked
# ---------------------------------------------------------------------------
## The leader's guernsey, and everyone else's.
const LEAD_CREST := 54.0
## A guernsey in a row of the list.
const ROW_CREST := 26.0
## The bar under a player: the leader's and everyone else's.
const BAR_H := [8.0, 5.0]


## The phone leaderboard: totals or per game as its tabs, a row per player up to the
## page, every bar on the leader's scale, then Show more.
static func _board(host: Control, list: Array) -> Control:
	var v := UiKit.vbox(0)
	v.name = "PlayersBoard"
	v.add_child(_mode(host, false))
	var n := mini(_shown, list.size())
	var most := _most(list)
	var rank_w := ceilf(StatsSide.wide(str(n), UiKit.BODY))
	for i in range(n):
		v.add_child(_board_row(host, list[i], i + 1, most, rank_w))
	_show_more(host, v, list)
	return v


## The way to the next page of players, under the rows on show.
static func _show_more(host: Control, v: Control, list: Array) -> void:
	if list.size() <= _shown:
		return
	var more := UiKit.btn("Show %d more of %d" % [mini(PAGE, list.size() - _shown), list.size()], UiKit.BODY)
	more.name = "PlayersMore"
	more.custom_minimum_size = Vector2(0, 48)
	more.pressed.connect(func():
		_shown += PAGE
		# The rows on show stay where they are; the next page comes in under them.
		host.call("refresh", true))
	v.add_child(UiKit.spacer(UiKit.GAP))
	v.add_child(more)


## The best figure of those the list ranks: every bar's full length.
static func _most(list: Array) -> float:
	var top := 0.0
	for r in list:
		if qualifies(r, _sort):
			top = maxf(top, value(r, _sort, _per_game))
	return top


## How far along the leader's bar a figure is (0 where it isn't ranked).
static func _share(row: Dictionary, most: float) -> float:
	var x := value(row, _sort, _per_game)
	return clampf(x / most, 0.0, 1.0) if most > 0.0 and x > 0.0 and qualifies(row, _sort) else 0.0


## One man: his rank, his club's guernsey, his full name with his club and games under
## it, the stat big at the right with the other way of counting it beneath, and its bar
## along the foot. The leader stands taller, his own number on the guernsey.
static func _board_row(host: Control, row: Dictionary, rank: int, most: float, rank_w: float) -> Control:
	var club := str(row["club"])
	var share := _share(row, most)
	var first := rank == 1 and share > 0.0
	var b := UiParts.RowButton.new()
	b.name = "PlayerRow_" + str(row["id"])
	StatsSide.dress(b, club, rank % 2 == 1, club == GameState.my_club)
	b.inset(StatsSide.EDGE + UiKit.Space.CLOSE, UiKit.Space.ROOM, UiKit.Space.ROOM if first else UiKit.Space.CLOSE)
	b.least = 56.0
	b.row.add_theme_constant_override("separation", UiKit.GAP)
	b.pressed.connect(func(): open_player(host, str(row["id"])))
	UiKit.feel(b, "soft")
	var pos := UiKit.figure(str(rank), UiKit.NUMBER) if first else UiKit.line(str(rank), UiKit.BODY, UiKit.TEXT, true)
	pos.name = "Rank"
	pos.custom_minimum_size.x = rank_w
	pos.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pos.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.row.add_child(pos)
	if club != "":
		b.row.add_child(StatsSide.guernsey(club, int((row["p"] as Dictionary).get("num", 0)) if first else 0,
				LEAD_CREST if first else ROW_CREST))
	var who := UiKit.vbox(0)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.row.add_child(who)
	who.add_child(UiKit.name_label(str(row["name"]), UiKit.HEADING if first else UiKit.NAME, UiKit.TEXT, true))
	var games := int(row["games"])
	var meta := "%s · %d %s" % [GameDB.club_short(club) if club != "" else "No club", games, "game" if games == 1 else "games"]
	if bool(row["moved"]):
		meta += " · two clubs"
	# His club in its strongest real colour that reads (2026-11-06).
	var sub := UiKit.lbl(meta, UiKit.SECONDARY, StatsSide.code_ink(club))
	sub.name = "Meta"
	who.add_child(sub)
	var figs := UiKit.vbox(0)
	figs.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.row.add_child(figs)
	var fig := UiKit.figure(_shown_text(row, _sort), UiKit.RATING if first else UiKit.NUMBER,
			UiKit.MUTED if share <= 0.0 else UiKit.TEXT)
	fig.name = "Cell_" + _sort
	fig.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	figs.add_child(fig)
	var under := _under(row, _sort)
	if under != "":
		var u := UiKit.line(under, UiKit.SECONDARY, UiKit.MUTED)
		u.name = "Under"
		u.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		figs.add_child(u)
	var bar := UiKit.meter(share, UiKit.club_ink(club) if club != "" else UiKit.TEXT, BAR_H[0] if first else BAR_H[1])
	bar.name = "Bar"
	bar.set_meta("share", share)
	b.under(bar)
	for n in b.find_children("*", "Control", true, false):
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


## A row's figure for a stat as shown, a rate with its sign.
static func _shown_text(row: Dictionary, key: String) -> String:
	var v := value(row, key, _per_game)
	return fmt(v, key, _per_game) + ("%" if StatBook.RATES.has(key) and v >= 0.0 else "")


## The small figure under the big one: a count the other way (a game, or in
## all), a rate what it is out of ("of 41 shots"); nothing for kicks to handballs.
static func _under(row: Dictionary, key: String) -> String:
	if key == "kh" or key == "games":
		return ""
	if key == "fines":
		var n := int((row["s"] as Dictionary).get("fine_count", 0.0))
		return "%d %s" % [n, "fine" if n == 1 else "fines"] if n > 0 else ""
	if StatBook.RATES.has(key):
		if not QUALIFY.has(key):
			return ""
		var n := int((row["s"] as Dictionary).get(str(QUALIFY[key][0]), 0.0))
		return "of %d %s" % [n, qualify_noun(key, n)] if n > 0 else ""
	var other := value(row, key, not _per_game)
	if other < 0.0:
		return ""
	return ("%s in all" % fmt(other, key, false)) if _per_game else ("%s a game" % fmt(other, key, true))


## How a rate ranks, under the list.
static func _qualify_note(v: Control) -> void:
	if QUALIFY.has(_sort):
		var q := UiKit.lbl("Ranked by %s among players with at least %d %s so far." % [_name_of(_sort),
				int(qualify_min(_sort)), qualify_noun(_sort, int(qualify_min(_sort)))], UiKit.BODY)
		q.name = "PlayersQualify"
		v.add_child(q)


## Show a group: it leads the columns and sorts by its first stat.
static func pick_group(key: String) -> void:
	for g in GROUPS:
		if str(g[0]) == key:
			_group = key
			_sort = str(g[2][0][0])
			_desc = true
			_shown = PAGE


## The filters, each under its name: a picker for the long lists (club, role, Football
## DNA), every option on show for the short ones (position, age, games).
static func _filter_row(host: Control, wide := false) -> Control:
	var out := UiKit.vbox(UiKit.Space.ROOM)
	out.name = "FilterRow"
	var clubs := [["", "All clubs"]]
	for code in GameState.season.lists:
		clubs.append([str(code), GameDB.club_name(str(code))])
	var roles := [["", "All roles"]]
	var traits := [["", "All Football DNA"]]
	var seen_roles := {}
	var seen_traits := {}
	for p in _index().values():
		var r := Roles.label(p)
		if r != "" and not seen_roles.has(r):
			seen_roles[r] = true
			roles.append([r, r])
		for d in PlayerDNA.of(p):
			if not seen_traits.has(PlayerDNA.name_of(d)):
				seen_traits[PlayerDNA.name_of(d)] = true
				traits.append([PlayerDNA.name_of(d), PlayerDNA.name_of(d)])
	var by_label := func(a, b):
		if str(a[0]) == "" or str(b[0]) == "":
			return str(a[0]) == "" and str(b[0]) != ""
		return str(a[1]) < str(b[1])
	roles.sort_custom(by_label)
	traits.sort_custom(by_label)
	var pickers := {"club": ["Club", clubs], "role": ["Role", roles], "trait": ["Football DNA", traits]}
	var row := UiKit.hbox(UiKit.Space.COLUMN)
	if wide:
		out.add_child(row)
	for key in ["club", "pos", "age", "games", "role", "trait"]:
		var part := UiKit.vbox(UiKit.Space.THIN)
		part.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var into: Container = row if wide and pickers.has(key) else out
		into.add_child(part)
		if pickers.has(key):
			part.add_child(UiKit.subhead(str(pickers[key][0])))
			part.add_child(_dropdown(host, key, pickers[key][1]))
			continue
		var short: Array = {"pos": ["Position", POSITIONS, 5], "age": ["Age", AGES, 5], "games": ["Games", GAMES, 4]}[key]
		part.add_child(UiKit.subhead(str(short[0])))
		part.add_child(_choices(host, key, short[1], int(short[2]) if wide else (2 if key == "games" else 3)))
	return out


## The key a filter's "everyone" option has in the choices' names.
const ANY := "any"


## A filter whose options are few enough to all be on show.
static func _choices(host: Control, key: String, options: Array, columns: int) -> Control:
	var shown := []
	for o in options:
		shown.append([ANY if str(o[0]) == "" else str(o[0]), str(o[1])])
	return UiKit.choice_grid("Filter_" + key, shown, ANY if str(_filters[key]) == "" else str(_filters[key]), columns,
			func(k: String):
				set_filter(key, "" if k == ANY else k)
				host.call("refresh"))


## A filter picker that sets its filter and refreshes.
static func _dropdown(host: Control, key: String, options: Array) -> OptionButton:
	# The game's picker: its list is sized with the text-size setting.
	# Sized by the row, not by its longest option (Greater Western Sydney).
	var o := UiKit.option()
	o.name = "Filter_" + key
	o.custom_minimum_size = Vector2(150, 44)
	o.clip_text = true
	for i in range(options.size()):
		o.add_item(str(options[i][1]), i)
		if str(options[i][0]) == str(_filters[key]):
			o.select(i)
	o.item_selected.connect(func(i: int):
		set_filter(key, str(options[i][0]))
		host.call("refresh"))
	return o


## Sets one filter and goes back to the first page.
static func set_filter(key: String, value: String) -> void:
	_filters[key] = value
	_shown = PAGE


## Clears the filters (games back to one or more) and goes back to the first page.
static func reset_filters() -> void:
	_filters = {"club": "", "pos": "", "age": "", "role": "", "trait": "", "games": "1"}
	_shown = PAGE


## Back to the opening view: Disposals, totals, sorted by disposals, no
## filters (a new visit, a test).
static func reset_view() -> void:
	pick_group("disposals")
	_per_game = false
	reset_filters()


## The filters in force, in words ("Magpies · Midfielders · 21 and under"),
## or "" with none beyond the default.
static func _active_text() -> String:
	var bits: PackedStringArray = []
	if _filters["club"] != "":
		bits.append(GameDB.club_short(str(_filters["club"])))
	for f in [["pos", POSITIONS], ["age", AGES]]:
		for o in f[1]:
			if str(o[0]) != "" and str(o[0]) == str(_filters[f[0]]):
				bits.append(str(o[1]))
	if _filters["role"] != "":
		bits.append(str(_filters["role"]))
	if _filters["trait"] != "":
		bits.append(str(_filters["trait"]))
	if _filters["games"] != "1":
		for o in GAMES:
			if str(o[0]) == str(_filters["games"]):
				bits.append(str(o[1]).to_lower())
	return " · ".join(bits)


## How many filters are set away from their default.
static func _active_count() -> int:
	var n := 0
	for k in _filters:
		if str(_filters[k]) != ("1" if k == "games" else ""):
			n += 1
	return n


# ---------------------------------------------------------------------------
# The rows
# ---------------------------------------------------------------------------
## Every listed player (and free agents), by id.
static func _index() -> Dictionary:
	var out := {}
	if GameState.season != null:
		for code in GameState.season.lists:
			for p in GameState.season.lists[code]:
				out[str(p["id"])] = p
	for p in GameState.free_agents:
		if p is Dictionary and not out.has(str(p.get("id", ""))):
			out[str(p["id"])] = p
	return out


## The players on show, filtered: everyone in the season book (and, with
## "Every listed player", the listed ones yet to play).
static func rows() -> Array:
	return _rows()


## The players who pass the filters, each with his season's numbers.
static func _rows() -> Array:
	var index := _index()
	var book: Dictionary = GameState.season_stats
	var min_games := int(_filters["games"])
	var ids := {}
	for id in book:
		ids[id] = true
	if min_games == 0 and GameState.season != null:
		for code in GameState.season.lists:
			for p in GameState.season.lists[code]:
				ids[str(p["id"])] = true
	var out := []
	for id in ids:
		var row: Dictionary = book.get(id, {})
		var p: Dictionary = index.get(id, {})
		var games := int(row.get("games", 0))
		if games < min_games:
			continue
		var club := str(p.get("club", ""))
		if club == "":
			club = str(row.get("club", ""))
		if _filters["club"] != "" and club != str(_filters["club"]):
			continue
		if _filters["pos"] != "" and str(p.get("role", "")) != str(_filters["pos"]):
			continue
		if _filters["age"] != "" and (p.is_empty() or not _age_ok(float(p.get("age", 0.0)), str(_filters["age"]))):
			continue
		if _filters["role"] != "" and (p.is_empty() or Roles.label(p) != str(_filters["role"])):
			continue
		if _filters["trait"] != "" and (p.is_empty() or not _holds_dna(p, str(_filters["trait"]))):
			continue
		var name := GameDB.player_display_name(p) if not p.is_empty() \
				else GameDB.player_display_name_by_id(str(id), "Player")
		var s: Dictionary = (row.get("s", {}) as Dictionary).duplicate()
		s["possessions"] = float(s.get("contested_possessions", 0.0)) + float(s.get("uncontested_possessions", 0.0))
		s["open_shots"] = float(s.get("shots", 0.0)) - float(s.get("set_shots", 0.0))
		s["rating"] = season_rating(s)
		_add_fines(s, p)
		out.append({"id": str(id), "p": p, "name": name, "club": club, "games": games, "s": s,
				"moved": (row.get("clubs", {}) as Dictionary).size() > 1})
	return out


## His MRO fines this season (TribunalFines): dollars, and how many.
static func _add_fines(s: Dictionary, p: Dictionary) -> void:
	s["fines"] = float(TribunalFines.season_total(p, GameState.season_year))
	s["fine_count"] = float(TribunalFines.count(p, GameState.season_year))


## Whether an age falls in an age band.
static func _age_ok(age: float, band: String) -> bool:
	var a := int(age)
	match band:
		"u21":
			return a <= 21
		"22_25":
			return a >= 22 and a <= 25
		"26_29":
			return a >= 26 and a <= 29
		"30":
			return a >= 30
	return true


## A season of Player Rating: the match rating's own points (MatchNotes)
## over his season's stats. In all it is his rating points for the year; a
## game, his average rating.
static func season_rating(s: Dictionary) -> float:
	var total := 0.0
	for k in MatchNotes.RATING_POINTS:
		total += float(MatchNotes.RATING_POINTS[k]) * float(s.get(k, 0.0))
	return maxf(0.0, total)


## A row's value for a stat: a count (total or per game), a rate, or -1 for
## nothing to show (no games; nothing under the rate).
static func value(row: Dictionary, key: String, per_game: bool) -> float:
	var s: Dictionary = row["s"]
	if key == "games":
		return float(row["games"])
	if StatBook.RATES.has(key):
		return StatBook.rate(s, key)
	if key == "kh":
		return StatBook.kick_ratio(s)
	var t := float(s.get(key, 0.0))
	# Fines are dollars paid, never a figure a game.
	if per_game and key != "fines":
		var g := int(row["games"])
		return t / float(g) if g > 0 else -1.0
	return t


## Whether a row has enough under a rate to be ranked by it.
static func qualifies(row: Dictionary, key: String) -> bool:
	if not QUALIFY.has(key):
		return true
	var q: Array = QUALIFY[key]
	return float((row["s"] as Dictionary).get(q[0], 0.0)) >= qualify_min(key)


## "shots", or "shot" for one: every QUALIFY noun is a plain plural.
static func qualify_noun(key: String, n: int) -> String:
	var noun := str(QUALIFY[key][2])
	return noun.trim_suffix("s") if n == 1 else noun


## The least a player needs under a rate to be ranked, scaled to the rounds played.
static func qualify_min(key: String) -> float:
	var rounds := 1
	if GameState.season != null:
		rounds = maxi(1, GameState.season.round_index - int(GameState.season_stats_from))
	return maxf(1.0, ceilf(float(QUALIFY[key][1]) * float(rounds)))


## Sorts the rows: those who qualify first, then by the stat, games and name.
static func _sort_rows(list: Array) -> void:
	var key := _sort
	var per := _per_game
	var desc := _desc
	list.sort_custom(func(a, b):
		var qa := qualifies(a, key)
		var qb := qualifies(b, key)
		if qa != qb:
			return qa
		var x := value(a, key, per)
		var y := value(b, key, per)
		if x != y:
			return x > y if desc else x < y
		if int(a["games"]) != int(b["games"]):
			return int(a["games"]) > int(b["games"])
		return str(a["name"]) < str(b["name"]))


## The rows as sorted now (for tests).
static func sorted_rows() -> Array:
	var list := _rows()
	_sort_rows(list)
	return list


# ---------------------------------------------------------------------------
# The table
# ---------------------------------------------------------------------------
## A table row with a pointer: a figure over its bar in the ranked column.
const TABLE_ROW_H := 36.0
## The gap before each group of columns, and before the figures.
const GROUP_GAP := 14.0
## The clear space after a figure in its column.
const FIG_PAD := 6
## The narrowest a stat's column gets.
const STAT_W := 52.0
## A position as the table says it.
const POS_WORD := {"DEF": "Def", "MID": "Mid", "RUCK": "Ruck", "FWD": "Fwd"}


## The columns that say who he is, each as wide as what it holds: {rank, name, club,
## pos, age, games}. `tight` writes his club as its three letters.
static func _who_widths(list: Array, tight: bool) -> Dictionary:
	var name_w := 120.0
	var club_w := StatsSide.wide("Club", UiKit.FINE)
	for r in list:
		name_w = maxf(name_w, StatsSide.wide(str(r["name"]), UiKit.BODY))
		club_w = maxf(club_w, StatsSide.wide(_club_text(r, tight), UiKit.BODY))
	return {"rank": StatsSide.EDGE + UiKit.Space.CLOSE + ceilf(StatsSide.wide(str(maxi(10, list.size())), UiKit.BODY)),
			"name": UiKit.GAP + StatsLadder.NAME_INSET + ceilf(name_w) + UiKit.Space.LOOSE,
			"club": ceilf(club_w) + UiKit.Space.LOOSE, "pos": ceilf(StatsSide.wide("Ruck", UiKit.BODY)) + UiKit.GAP,
			"age": ceilf(StatsSide.wide("Age", UiKit.BODY)) + FIG_PAD,
			"games": ceilf(StatsSide.wide("Games ↓", UiKit.FINE)) + UiKit.GAP}


## His club in the table, starred when he has played for two this season.
static func _club_text(row: Dictionary, tight: bool) -> String:
	var club := str(row["club"])
	return (club if tight else GameDB.club_short(club)) + ("*" if bool(row["moved"]) else "")


## A stat's column: as wide as the longest word of its heading and its widest figure.
static func _stat_w(list: Array, key: String, full: String) -> float:
	var w := STAT_W
	for word in full.split(" ", false):
		w = maxf(w, StatsSide.wide(_cap(word) + (" ↓" if key == _sort else ""), UiKit.FINE) + FIG_PAD + UiKit.Space.THIN)
	for r in list:
		w = maxf(w, StatsSide.wide(fmt(value(r, key, _per_game), key, _per_game), UiKit.BODY) + FIG_PAD + UiKit.Space.THIN)
	return ceilf(w)


## A group's columns, [stat, full name, group, width] each.
static func _group_columns(list: Array, g: Array) -> Array:
	var out := []
	for c in g[2]:
		out.append([str(c[0]), str(c[2]), str(g[1]), _stat_w(list, str(c[0]), str(c[2]))])
	return out


## How wide columns of _group_columns are together.
static func _columns_w(cols: Array) -> float:
	var w := GROUP_GAP
	for c in cols:
		w += float(c[3])
	return w


## Where the chosen group is in GROUPS.
static func _group_at() -> int:
	for i in range(GROUPS.size()):
		if str(GROUPS[i][0]) == _group:
			return i
	return 0


## The columns on show: the chosen group, then as many whole groups after it as the
## room holds. A group wider than the room gives up its last stats, then its first,
## never the ranked one: ranking by a stat brings it back.
static func _columns(list: Array, room: float) -> Array:
	var cols := _group_columns(list, GROUPS[_group_at()])
	while cols.size() > 1 and _columns_w(cols) > room:
		cols.remove_at(0 if str(cols[-1][0]) == _sort else cols.size() - 1)
	room -= _columns_w(cols)
	for j in range(1, GROUPS.size()):
		var part := _group_columns(list, GROUPS[(_group_at() + j) % GROUPS.size()])
		if _columns_w(part) > room:
			break
		cols.append_array(part)
		room -= _columns_w(part)
	return cols


## The wide table: group names over their columns, sortable headings, then
## a row per player up to the page, with Show more.
static func _table(host: Control, list: Array) -> Control:
	var v := UiKit.vbox(0)
	v.name = "PlayersTable"
	var shown := list.slice(0, mini(_shown, list.size()))
	var room := float(host.call("content_width")) - UiKit.GAP
	var need := _columns_w(_group_columns(shown, GROUPS[_group_at()]))
	var who := {}
	var lead := 0.0
	var tight := false
	for t in [false, true]:
		tight = t
		who = _who_widths(shown, tight)
		lead = 0.0
		for k in who:
			lead += float(who[k])
		if lead + need <= room:
			break
	var cols := _columns(shown, room - lead)
	var total := lead + UiKit.GAP
	var seen := ""
	for c in cols:
		if str(c[2]) != seen:
			total += GROUP_GAP
			seen = str(c[2])
		total += float(c[3])
	v.custom_minimum_size.x = total
	v.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(_table_head(host, who, lead, cols))
	var most := _most(list)
	for i in range(shown.size()):
		v.add_child(_row(host, shown[i], i + 1, cols, who, most, tight))
	_show_more(host, v, list)
	for r in shown:
		if bool(r["moved"]):
			v.add_child(UiKit.spacer(UiKit.GAP))
			v.add_child(UiKit.lbl("* Has played for two clubs this season.", UiKit.BODY))
			break
	return v


## The table's heads on their board: each group's name over its columns, a rule under
## it spanning just them (alone, centred, "Disposals" sat over Kicks), then the
## headings, in words, that sort.
static func _table_head(host: Control, who: Dictionary, lead: float, cols: Array) -> Control:
	var v := UiKit.vbox(0)
	StatsSide.head_board(v)
	var groups := UiKit.hbox(0)
	groups.name = "PlayersGroups"
	v.add_child(UiKit.spacer(UiKit.Space.TIGHT))
	v.add_child(groups)
	groups.add_child(_fixed(lead))
	var at := 0
	while at < cols.size():
		var g := str(cols[at][2])
		var w := 0.0
		while at < cols.size() and str(cols[at][2]) == g:
			w += float(cols[at][3])
			at += 1
		groups.add_child(_fixed(GROUP_GAP))
		var span := UiKit.vbox(UiKit.Space.HAIR)
		span.name = "PlayersGroup_" + g
		span.custom_minimum_size.x = w
		# A group of one says it all in its heading.
		var gl := UiKit.fit_line(PackedStringArray([g]), UiKit.SECONDARY, UiKit.HEAD, true)
		gl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		span.add_child(gl)
		span.add_child(UiKit.rule())
		groups.add_child(span)
	var head := UiKit.hbox(0)
	head.name = "PlayersHeader"
	v.add_child(head)
	head.add_child(_head_word("#", float(who["rank"]), HORIZONTAL_ALIGNMENT_RIGHT))
	head.add_child(_head_word("Player", float(who["name"]), HORIZONTAL_ALIGNMENT_LEFT, UiKit.GAP + StatsLadder.NAME_INSET))
	head.add_child(_head_word("Club", float(who["club"]), HORIZONTAL_ALIGNMENT_LEFT))
	head.add_child(_head_word("Pos", float(who["pos"]), HORIZONTAL_ALIGNMENT_LEFT))
	head.add_child(_head_word("Age", float(who["age"]), HORIZONTAL_ALIGNMENT_RIGHT, 0, FIG_PAD))
	head.add_child(_sort_button(host, "games", "Games", "games played", float(who["games"])))
	var last_group := ""
	for c in cols:
		if str(c[2]) != last_group:
			head.add_child(_fixed(GROUP_GAP))
			last_group = str(c[2])
		head.add_child(_sort_button(host, str(c[0]), _cap(str(c[1])), str(c[1]), float(c[3])))
	return v


## A heading that doesn't sort, on the same line as those that do.
static func _head_word(text: String, w: float, align: int, left := 0, right := 0) -> Label:
	var l := UiKit.line(text, UiKit.FINE, UiKit.MUTED, true)
	l.custom_minimum_size.x = w
	l.horizontal_alignment = align as HorizontalAlignment
	l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	l.size_flags_vertical = Control.SIZE_FILL
	var sb := StyleBoxEmpty.new()
	sb.content_margin_left = left
	sb.content_margin_right = right
	sb.content_margin_bottom = UiKit.Space.CLOSE
	l.add_theme_stylebox_override("normal", sb)
	return l


## An empty spacer of a fixed width.
static func _fixed(w: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size.x = w
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## A stat's full name by key.
static func _name_of(key: String) -> String:
	for g in GROUPS:
		for c in g[2]:
			if str(c[0]) == key:
				return str(c[2])
	return key


## A column heading that sorts by its stat, with an arrow when it is the sort.
static func _sort_button(host: Control, key: String, text: String, full: String, w: float) -> Button:
	var b := Button.new()
	b.name = "Sort_" + key
	var on := key == _sort
	b.text = text + ("" if not on else ("\u00a0↓" if _desc else "\u00a0↑"))
	b.custom_minimum_size = Vector2(w, StatsLadder.HEAD_TAP_H)
	b.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	# A heading in words wraps to a second line rather than being cut.
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiKit.set_font_size(b, UiKit.FINE)
	b.add_theme_font_override("font", UiKit.BOLD)
	StatsLadder.paint_head(b, on, on, 0, FIG_PAD)
	b.tooltip_text = "Sort by %s" % full
	b.pressed.connect(func():
		sort_by(key)
		host.call("refresh"))
	return b


## Sort by a stat: most first; the same stat again reverses it.
static func sort_by(key: String) -> void:
	if _sort == key:
		_desc = not _desc
	else:
		_sort = key
		_desc = true


## A leaderboard row is editorial (guide 3, 4.2): no surface of its own, a
## rule between rows; your club's row in your colour; a pointer lifts it a shade.
static func _editorial(b: Button, mine: bool) -> void:
	var base := StyleBoxFlat.new()
	base.bg_color = Color(0, 0, 0, 0)
	if mine:
		UiKit.mark_your_row(base, GameState.my_club)
	var over := UiKit.row_hover()
	for sb in [base, over]:
		(sb as StyleBoxFlat).set_content_margin_all(0)
	b.add_theme_stylebox_override("normal", base)
	b.add_theme_stylebox_override("hover", over)
	b.add_theme_stylebox_override("pressed", over)
	b.add_theme_stylebox_override("hover_pressed", over)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())


## A player's table row: rank, his club's guernsey and his name, club, the figures; the
## ranked one is bold over its bar. A tap opens his season.
static func _row(host: Control, row: Dictionary, rank: int, cols: Array, who: Dictionary, most: float,
		tight: bool) -> Control:
	var club := str(row["club"])
	var p: Dictionary = row["p"]
	var b := Button.new()
	b.name = "PlayerRow_" + str(row["id"])
	b.custom_minimum_size.y = TABLE_ROW_H * maxf(1.0, UiKit.text_scale)
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	StatsSide.dress(b, club, rank % 2 == 1, club == GameState.my_club)
	b.pressed.connect(func(): open_player(host, str(row["id"])))
	var h := UiKit.hbox(0)
	b.add_child(h)
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.add_child(_cell(str(rank), float(who["rank"]), true))
	var man := UiKit.hbox(UiKit.Space.CLOSE)
	man.custom_minimum_size.x = float(who["name"])
	h.add_child(man)
	man.add_child(_fixed(UiKit.Space.SLIM))
	man.add_child(StatsSide.guernsey(club, 0, 22.0) if club != "" else _fixed(20))
	var name := UiKit.line(str(row["name"]), UiKit.BODY, UiKit.TEXT, true)
	name.name = "Name"
	name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	man.add_child(name)
	h.add_child(_cell(_club_text(row, tight), float(who["club"]), false, HORIZONTAL_ALIGNMENT_LEFT))
	h.add_child(_cell(str(POS_WORD.get(str(p.get("role", "")), str(p.get("role", "")))), float(who["pos"]), false,
			HORIZONTAL_ALIGNMENT_LEFT))
	h.add_child(_cell(str(int(float(p.get("age", 0.0)))) if not p.is_empty() else "", float(who["age"]), false,
			HORIZONTAL_ALIGNMENT_RIGHT, FIG_PAD))
	var games := _cell(str(int(row["games"])), float(who["games"]), _sort == "games", HORIZONTAL_ALIGNMENT_RIGHT, FIG_PAD)
	games.name = "Cell_games"
	h.add_child(games)
	var last_group := ""
	for c in cols:
		if str(c[2]) != last_group:
			h.add_child(_fixed(GROUP_GAP))
			last_group = str(c[2])
		var key := str(c[0])
		var v := value(row, key, _per_game)
		var cell := _cell(fmt(v, key, _per_game), float(c[3]), key == _sort, HORIZONTAL_ALIGNMENT_RIGHT, FIG_PAD)
		cell.name = "Cell_" + key
		# What he did stands out: zeros, nothing to show and rates without
		# enough under them are muted.
		if v <= 0.0 or not qualifies(row, key):
			cell.add_theme_color_override("font_color", UiKit.MUTED)
		h.add_child(_ranked(cell, club, _share(row, most)) if key == _sort else cell)
	for n in h.find_children("*", "Control", true, false):
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


## The ranked column's cell: its figure over its bar, on the column's shade.
static func _ranked(cell: Label, club: String, share: float) -> Control:
	var p := PanelContainer.new()
	p.custom_minimum_size.x = cell.custom_minimum_size.x
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(UiKit.TEXT, StatsSide.RANKED)
	sb.content_margin_left = FIG_PAD
	sb.content_margin_right = FIG_PAD
	p.add_theme_stylebox_override("panel", sb)
	var v := UiKit.vbox(0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	p.add_child(v)
	cell.custom_minimum_size.x = 0
	cell.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cell.remove_theme_stylebox_override("normal")
	v.add_child(cell)
	var bar := UiKit.meter(share, UiKit.club_ink(club) if club != "" else UiKit.TEXT, 4.0)
	bar.name = "Bar"
	bar.set_meta("share", share)
	v.add_child(bar)
	return p


## A value as shown: a rate as a whole percentage, kicks to handballs to one
## place, a per-game count to one place, a total whole; "–" for nothing.
static func fmt(v: float, key: String, per_game: bool) -> String:
	if v < 0.0:
		return "–"
	if key == "fines":
		return TribunalFines.money(int(v))
	if StatBook.RATES.has(key):
		return "%d" % int(round(v * 100.0))
	if key == "kh" or (per_game and key != "games"):
		return "%.1f" % v
	return str(int(round(v)))


## A table cell of a fixed width, `right` clear after its figure.
static func _cell(text: String, w: float, bold := false, align := HORIZONTAL_ALIGNMENT_RIGHT, right := 0) -> Label:
	var l := UiKit.line(text, UiKit.BODY, UiKit.TEXT, bold)
	l.custom_minimum_size = Vector2(w, 0)
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size_flags_vertical = Control.SIZE_FILL
	if right > 0:
		var sb := StyleBoxEmpty.new()
		sb.content_margin_right = right
		l.add_theme_stylebox_override("normal", sb)
	return l


# ---------------------------------------------------------------------------
# A player's season and career
# ---------------------------------------------------------------------------
## How wide his sheet is on a wide screen, and on a phone at the most.
const SHEET_W := [920.0, 560.0]
## A stat's name before its bar.
const STAT_NAME_W := 132.0
## The totals' and the per-game figures' columns.
const FIG_W := 46.0


## His season so far and his career, by season: the numbers he has put up.
## His profile (ratings, traits) is a tap from here.
static func open_player(host: Control, id: String) -> void:
	var p: Dictionary = _index().get(id, {})
	var row: Dictionary = GameState.season_stats.get(id, {})
	var wide: bool = host.call("wide")
	var club := str(p.get("club", ""))
	if club == "":
		club = str(row.get("club", ""))
	var known := club != "" and GameDB.clubs.has(club)
	var most := float(SHEET_W[0 if wide else 1])
	var box := UiKit.modal_box(host, most, 0.0, UiKit.club_wash(club) if known else UiKit.AUTO_COLOUR)
	var overlay: Control = box["overlay"]
	overlay.name = "PlayerStatsSheet"
	UiKit.close_on_outside_tap(box)
	host.call("open_sheet", overlay)
	var v: VBoxContainer = box["body"]
	v.add_child(_man_head(p, id, club if known else ""))
	# This season.
	v.add_child(UiKit.spacer(UiKit.Space.TIGHT))
	var games := int(row.get("games", 0))
	v.add_child(UiKit.section_row("This season", "%d %s" % [games, "game" if games == 1 else "games"] if games > 0 else ""))
	if games <= 0:
		v.add_child(UiKit.lbl("Yet to play a game this season.", UiKit.BODY))
	else:
		var clubs: Dictionary = row.get("clubs", {})
		if clubs.size() > 1:
			var parts: PackedStringArray = []
			for c in clubs:
				parts.append("%d for %s" % [int(clubs[c]), GameDB.club_short(str(c))])
			v.add_child(UiKit.lbl(", ".join(parts).left(1).to_upper() + ", ".join(parts).substr(1), UiKit.BODY))
		v.add_child(_season_grid(row, wide, p, UiKit.club_ink(club, UiKit.PANEL) if known else UiKit.TEXT))
	# His career, season by season.
	v.add_child(UiKit.spacer(UiKit.Space.TIGHT))
	v.add_child(UiKit.section("Career"))
	v.add_child(_career(p, minf(most, UiKit.view_width(host) - 24.0) - UiKit.Space.COLUMN * 2 - UiKit.Space.LOOSE))
	var buttons := []
	if not p.is_empty():
		var prof := UiKit.btn("Profile", UiKit.NAME)
		prof.name = "PlayerStatsProfile"
		prof.pressed.connect(func():
			host.call("close_sheet")
			var sheet := PlayerSheet.open(host, p, Callable(), [])
			host.call("open_sheet", sheet))
		buttons.append(prof)
	var close := UiKit.btn("Close", UiKit.NAME, true)
	close.name = "PlayerStatsClose"
	close.pressed.connect(func(): host.call("close_sheet"))
	buttons.append(close)
	UiParts.foot(box["footer"], null, buttons, wide)


## Whose sheet it is: his number on his club's guernsey, his name, his club, what he
## plays and his age.
static func _man_head(p: Dictionary, id: String, club: String) -> Control:
	var h := UiKit.hbox(UiKit.Space.PAD)
	if club != "":
		h.add_child(StatsSide.guernsey(club, int(p.get("num", 0)), 64.0))
	var v := UiKit.vbox(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(v)
	var title := UiKit.person_title(GameDB.player_display_name(p) if not p.is_empty()
			else GameDB.player_display_name_by_id(id, "Player"))
	title.name = "StatsPlayerName"
	v.add_child(NameLink.tappable(title, id) if not p.is_empty() else title)
	if not p.is_empty():
		var who: PackedStringArray = [GameDB.club_name(club)] if club != "" else []
		var r := Roles.label(p)
		if r != "":
			who.append(r)
		if float(p.get("age", 0.0)) > 0.0:
			who.append("%d years old" % int(p["age"]))
		v.add_child(UiKit.lbl(" · ".join(who), UiKit.BODY))
	return h


## The most anyone has of each stat this season: what his bars are measured against.
static func _bests() -> Dictionary:
	var out := {}
	for id in GameState.season_stats:
		var s: Dictionary = (GameState.season_stats[id] as Dictionary).get("s", {})
		for k in s:
			if float(s[k]) > float(out.get(k, 0.0)):
				out[k] = float(s[k])
		out["rating"] = maxf(float(out.get("rating", 0.0)), season_rating(s))
	return out


## Every recorded number he has this season, by group: its bar against the most anyone
## has (a rate against the whole), the total, and a game. Two columns on a wide screen.
static func _season_grid(row: Dictionary, wide: bool, p := {}, ink := UiKit.TEXT) -> Control:
	var s: Dictionary = (row.get("s", {}) as Dictionary).duplicate()
	s["possessions"] = float(s.get("contested_possessions", 0.0)) + float(s.get("uncontested_possessions", 0.0))
	s["open_shots"] = float(s.get("shots", 0.0)) - float(s.get("set_shots", 0.0))
	s["rating"] = season_rating(s)
	_add_fines(s, p)
	var r := {"id": "", "games": int(row.get("games", 0)), "s": s}
	var best := _bests()
	var out := UiKit.vbox(UiKit.Space.CLOSE)
	out.add_child(UiKit.lbl("A bar is his total against the most anyone has.", UiKit.BODY))
	var grid := UiKit.hbox(UiKit.Space.BROAD)
	grid.name = "PlayerSeasonGrid"
	out.add_child(grid)
	var stacks := []
	var tall := []
	for i in range(2 if wide else 1):
		var stack := UiKit.vbox(UiKit.Space.THIN)
		stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(stack)
		stack.add_child(_stat_heads())
		stacks.append(stack)
		tall.append(0)
	for g in GROUPS:
		var lines := []
		for c in g[2]:
			var key := str(c[0])
			var t := value(r, key, false)
			# A count he has none of, or a rate with nothing under it, is left out.
			if t < 0.0 or (t == 0.0 and not StatBook.RATES.has(key) and key != "kh"):
				continue
			var rate := StatBook.RATES.has(key)
			var share := -1.0
			if rate:
				share = t
			elif key != "kh" and key != "fines" and float(best.get(key, 0.0)) > 0.0:
				share = t / float(best[key])
			lines.append(_stat_line(_cap(str(c[2])), fmt(t, key, false) + ("%" if rate else ""),
					"" if rate or key == "kh" or key == "fines" else fmt(value(r, key, true), key, true), share, ink))
		if lines.is_empty():
			continue
		# The next group goes under the shorter column.
		var at := 1 if stacks.size() > 1 and int(tall[1]) < int(tall[0]) else 0
		if int(tall[at]) > 0:
			(stacks[at] as Control).add_child(UiKit.spacer(UiKit.Space.THIN))
		(stacks[at] as Control).add_child(UiKit.subhead(str(g[1])))
		for l in lines:
			(stacks[at] as Control).add_child(l)
		tall[at] = int(tall[at]) + lines.size() + 1
	return out


## The heads over his figures, on their board.
static func _stat_heads() -> Control:
	var h := UiKit.hbox(UiKit.GAP)
	StatsSide.head_board(h)
	h.custom_minimum_size.y = float(UiKit.px(24))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(gap)
	for t in ["Total", "A game"]:
		var l := UiKit.line(t, UiKit.FINE, UiKit.MUTED, true)
		l.custom_minimum_size.x = float(UiKit.px(FIG_W))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.size_flags_vertical = Control.SIZE_FILL
		h.add_child(l)
	return h


## One stat of his season: its name, its bar (`share` 0 to 1, none below 0), his total
## and a game. At the larger text sizes a phone's bar goes under its name.
static func _stat_line(what: String, total: String, per: String, share: float, ink: Color) -> Control:
	var h := UiKit.hbox(UiKit.GAP)
	h.custom_minimum_size.y = float(UiKit.px(26))
	var who: Control = UiKit.lbl(what, UiKit.BODY)
	who.name = "Name"
	who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var bar: Control = UiKit.meter(share, ink, 8.0) if share >= 0.0 else Control.new()
	bar.name = "Meter"
	bar.set_meta("share", share)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if UiKit.text_scale > 1.0:
		var both := UiKit.vbox(0)
		both.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		both.add_child(who)
		both.add_child(bar)
		h.add_child(both)
	else:
		who.custom_minimum_size.x = STAT_NAME_W
		h.add_child(who)
		h.add_child(bar)
	for f in [[total, true], [per, false]]:
		var l := UiKit.line(str(f[0]), UiKit.BODY, UiKit.TEXT, bool(f[1]))
		l.custom_minimum_size.x = float(UiKit.px(FIG_W))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(l)
	return h


## The text with its first letter in capitals.
static func _cap(t: String) -> String:
	return t.substr(0, 1).to_upper() + t.substr(1)


## Season by season: the seasons with full records (Career "lines") as a table, then his
## years, games and goals at each club, which reach back before records were kept.
static func _career(p: Dictionary, room: float) -> Control:
	var v := UiKit.vbox(UiKit.GAP)
	v.name = "PlayerCareer"
	if p.is_empty():
		v.add_child(UiKit.lbl("No career record.", UiKit.BODY))
		return v
	var lines: Array = Career.of(p).get("lines", [])
	if not lines.is_empty():
		v.add_child(_career_table(lines, room))
	var stints: Array = Career.of(p).get("stints", [])
	var by_club := Career.club_lines(p, func(code): return GameDB.club_short(str(code)))
	if not by_club.is_empty() and not lines.is_empty():
		v.add_child(UiKit.subhead("At each club"))
	for i in range(by_club.size()):
		var h := UiKit.hbox(UiKit.GAP)
		var code := str(stints[i][0]) if i < stints.size() else ""
		if GameDB.clubs.has(code):
			h.add_child(StatsSide.guernsey(code, 0, 22.0))
		var said := UiKit.lbl(str(by_club[i]), UiKit.BODY)
		said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(said)
		v.add_child(h)
	if lines.is_empty() and by_club.is_empty():
		v.add_child(UiKit.lbl("No senior games before this season.", UiKit.BODY))
	var paid := TribunalFines.career_total(p)
	if paid > 0:
		var n := TribunalFines.career_count(p)
		var f := UiKit.lbl("Tribunal fines: %s (%d %s)" % [TribunalFines.money(paid), n,
				"fine" if n == 1 else "fines"], UiKit.BODY)
		f.name = "CareerFines"
		v.add_child(f)
	if not Career.complete(p):
		v.add_child(UiKit.lbl("Part of his career was played before records were kept.", UiKit.BODY))
	return v


## His career's columns after the year and the club: [StatBook key, heading, short heading].
const CAREER_COLS := [["games", "Games", "GM"], ["goals", "Goals", "G"], ["disposals", "Disposals", "D"],
		["contested_possessions", "Contested", "CP"], ["marks", "Marks", "M"], ["tackles", "Tackles", "T"]]


## A row a season: the year, the club he played it for, then his figures. Where the
## headings don't fit as words (a phone at a larger text size) they are initials, and a
## line under the table says what each is.
static func _career_table(lines: Array, room: float) -> Control:
	var v := UiKit.vbox(0)
	v.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var gap := UiKit.Space.TIGHT
	var year_w := StatsSide.EDGE + UiKit.Space.CLOSE + ceilf(StatsSide.wide("2026", UiKit.BODY))
	var name_w := 0.0
	for line in lines:
		name_w = maxf(name_w, StatsSide.wide(GameDB.club_short(str(line[1])), UiKit.BODY))
	var words := 1
	var widths := []
	var club_w := 0.0
	for form in [[1, true], [1, false], [2, false]]:
		words = int(form[0])
		club_w = 22.0 + (UiKit.Space.CLOSE + ceilf(name_w) + UiKit.GAP if bool(form[1]) else 0.0)
		widths = []
		var total := year_w + club_w + gap * (CAREER_COLS.size() + 1) + UiKit.Space.CLOSE
		for i in range(CAREER_COLS.size()):
			var w := StatsSide.wide(str(CAREER_COLS[i][words]), UiKit.FINE)
			for line in lines:
				w = maxf(w, StatsSide.wide(_career_text(line, i), UiKit.BODY))
			# With the room to spare the figures stand well apart.
			widths.append(ceilf(maxf(w, 64.0 if bool(form[1]) and room > 600.0 else 0.0)))
			total += float(widths[i])
		if total <= room:
			break
	var head := UiKit.hbox(gap)
	head.custom_minimum_size.y = float(UiKit.px(26))
	StatsSide.head_board(head)
	v.add_child(head)
	head.add_child(_career_head("Year", year_w, HORIZONTAL_ALIGNMENT_RIGHT))
	head.add_child(_career_head("Club" if club_w > 30.0 else "", club_w, HORIZONTAL_ALIGNMENT_LEFT))
	for i in range(CAREER_COLS.size()):
		head.add_child(_career_head(str(CAREER_COLS[i][words]), float(widths[i]), HORIZONTAL_ALIGNMENT_RIGHT))
	head.add_child(_fixed(UiKit.Space.CLOSE - gap))
	for at in range(lines.size()):
		var line: Array = lines[at]
		var club := str(line[1])
		var p := PanelContainer.new()
		p.name = "CareerLine_%d" % int(line[0])
		p.custom_minimum_size.y = float(UiKit.px(30))
		p.add_theme_stylebox_override("panel", StatsSide.row_style(club, at % 2 == 0))
		p.tooltip_text = GameDB.club_name(club) if GameDB.clubs.has(club) else club
		var h := UiKit.hbox(gap)
		p.add_child(h)
		h.add_child(_cell(str(line[0]), year_w - StatsSide.EDGE, true))
		var who := UiKit.hbox(UiKit.Space.CLOSE)
		who.custom_minimum_size.x = club_w
		h.add_child(who)
		if GameDB.clubs.has(club):
			who.add_child(StatsSide.guernsey(club, 0, 22.0))
		if club_w > 30.0 or not GameDB.clubs.has(club):
			var n := UiKit.line(GameDB.club_short(club) if GameDB.clubs.has(club) else club, UiKit.BODY)
			n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			who.add_child(n)
		for i in range(CAREER_COLS.size()):
			h.add_child(_cell(_career_text(line, i), float(widths[i])))
		v.add_child(p)
	if words == 2:
		var said: PackedStringArray = []
		for c in CAREER_COLS:
			said.append("%s %s" % [c[2], _name_of(str(c[0]))])
		v.add_child(UiKit.lbl(", ".join(said) + ".", UiKit.SECONDARY))
	return v


## One figure of a career line: his games, or a stat ("–" from before it was kept).
static func _career_text(line: Array, i: int) -> String:
	if i == 0:
		return str(int(line[2]))
	var a: PackedInt32Array = line[3]
	var at := StatBook.KEYS.find(str(CAREER_COLS[i][0]))
	return str(a[at]) if at >= 0 and at < a.size() else "–"


## A heading of the career table.
static func _career_head(text: String, w: float, align: HorizontalAlignment) -> Label:
	var l := UiKit.line(text, UiKit.FINE, UiKit.MUTED, true)
	l.custom_minimum_size.x = w
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size_flags_vertical = Control.SIZE_FILL
	return l


## True when he holds DNA `name`, active or dormant (the DNA filter).
static func _holds_dna(p: Dictionary, name: String) -> bool:
	for d in PlayerDNA.of(p):
		if PlayerDNA.name_of(d) == name:
			return true
	return false
