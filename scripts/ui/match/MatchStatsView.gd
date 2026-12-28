class_name MatchStatsView
extends VBoxContainer
## The match in numbers, one design for every break and full time (director's
## PC playtest, 2026-10-07: the old page spread three columns across the whole
## screen and made you scroll through the team totals to reach the players).
## Team stats and player stats are a tab apart; the team numbers sit in small
## groups, each number a duel between the two sides, as many columns of groups across as
## the width holds. A scope picks the match so far or any single quarter played.
## Reads a match result (finished or at a break); changes nothing.

## Team comparison groups: [title, [[stat key, label], ...]].
const GROUPS := [
	["Possession", [["disposals", "Disposals"], ["kicks", "Kicks"], ["handballs", "Handballs"],
			["marks", "Marks"], ["chains", "Possession chains"]]],
	["Stoppages", [["clearances", "Clearances"], ["hitouts", "Hit-outs"],
			["hitouts_adv", "Hit-outs to advantage"]]],
	["Territory", [["inside50", "Inside 50s"], ["rebounds", "Rebound 50s"]]],
	["Pressure", [["pressure_acts", "Pressure acts"], ["pressure_rating", "Pressure rating"],
			["tackles", "Tackles"], ["one_percenters", "One percenters"]]],
	["Discipline", [["frees_for", "Frees for"], ["frees_against", "Frees against"],
			["clangers", "Clangers"]]],
]
## The least room that holds the tabs and the quarters side by side.
const ONE_ROW_W := 620.0
## The least width of a column of groups on a full screen.
const GROUP_W := 300.0

## The match result being shown.
var _res: Dictionary
## Your side (0 home, 1 away): its players come first.
var _me := 0
## The tab open: "team" or "players".
var _view := "team"
## The scope picked: "all" or a quarter's number as a string.
var _scope := "all"      # "all" or the quarter number as a string
## True at a break, when the result is the match so far.
var _live := false        # at a break: the match so far
## Opens on the player table (the break's "All player stats"), not the team's.
var players_first := false
## Beside the score on a PC page: as many columns of groups as the width the page gives the
## team numbers (`room`) holds, their rows low.
var compact := false
## The width in px the page gives the team numbers when compact.
var room := 500.0


## Shows result res for my_side; live marks a break. Opens on the players tab when players_first is set.
## Builds now when on screen, else once it enters the tree. Gives itself.
func setup(res: Dictionary, my_side: int, live := false) -> MatchStatsView:
	_res = res
	_me = my_side
	_live = live
	if players_first:
		_view = "players"
	add_theme_constant_override("separation", UiKit.GAP)
	# The layout reads the screen's width, which a view not yet on screen
	# can't know (it took a PC's and opened a phone in landscape columns
	# until a quarter was tapped), so it builds once it is.
	if is_inside_tree():
		_build()
	return self


## Builds the view once it is on screen, when setup has given it a result.
func _ready() -> void:
	if not _res.is_empty():
		_build()


## Each quarter's numbers at its end, from the result's "quarter_teams".
func _quarters() -> Array:
	return _res.get("quarter_teams", [])


## Rebuilds the view: the scope buttons (once two quarters exist), the Team and Player tabs, then the open
## tab's numbers for the scope picked.
func _build() -> void:
	UiKit.clear(self)
	# Scope: the match so far, or one quarter on its own. Offered once a
	# second quarter exists to tell apart.
	var qs := _quarters()
	var tabs := UiKit.hbox(UiKit.Space.SLIM)
	tabs.name = "StatsViews"
	# Beside the score on a PC the two choices share a row: a third row of them pushed the numbers down.
	var host: Container = self
	if compact and qs.size() >= 2 and room >= ONE_ROW_W * UiKit.text_scale:
		host = UiKit.hbox(UiKit.Space.WIDE)
		tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		host.add_child(tabs)
		add_child(host)
	if qs.size() >= 2:
		var opts := [["all", "So far" if _live else "Whole match"]]
		for i in range(qs.size()):
			opts.append([str(i + 1), "Q%d" % (i + 1) if i < 4 else "ET"])
		var scope := UiKit.choice_grid("StatsScope", opts, _scope, opts.size(), func(k):
			_scope = str(k)
			_build.call_deferred())
		# The first says two words, so it takes a little more of the row.
		(scope.get_child(0) as Control).size_flags_stretch_ratio = 1.6
		scope.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scope.size_flags_stretch_ratio = 1.5
		host.add_child(scope)
	if host == self:
		add_child(tabs)
	for t in [["team", "Team stats"], ["players", "Player stats"]]:
		var key := str(t[0])
		var b := UiKit.tab(str(t[1]), key == _view)
		b.name = "StatsView_" + key
		b.custom_minimum_size.y = 44
		b.pressed.connect(func():
			_view = key
			_build.call_deferred())
		tabs.add_child(b)
	var res := scoped(_res, _scope)
	if _view == "team":
		add_child(_team(res))
	else:
		add_child(PlayerStatsTable.new().setup(res, _me, ScreenLayout.wide_view(UiKit.view_width(self), 0.0, 900.0, false)))


## The result as one quarter saw it: the team and player numbers between the
## end of the quarter before and the end of this one. "all" is the result.
static func scoped(res: Dictionary, scope: String) -> Dictionary:
	var qs: Array = res.get("quarter_teams", [])
	if scope == "all" or not scope.is_valid_int():
		return res
	var i := int(scope) - 1
	if i < 0 or i >= qs.size():
		return res
	var cur: Dictionary = qs[i]
	var prev: Dictionary = qs[i - 1] if i > 0 else {}
	var out := res.duplicate(false)
	var team := []
	for side in [0, 1]:
		team.append(_minus((cur["team"] as Array)[side],
				(prev["team"] as Array)[side] if not prev.is_empty() else {}))
	out["team"] = team
	var players := {}
	var before: Dictionary = prev.get("players", {})
	for id in cur.get("players", {}):
		players[id] = _minus(cur["players"][id], before.get(id, {}))
	out["players"] = players
	return out


## now less was, number by number; a value that is not a number is kept from now.
static func _minus(now: Dictionary, was: Dictionary) -> Dictionary:
	var out := {}
	for k in now:
		var v = now[k]
		if v is float or v is int:
			out[k] = float(v) - float(was.get(k, 0.0))
		else:
			out[k] = v
	return out


## The team groups in as many columns as the width holds (compact: the room given), each number a duel:
## the home side at the left and the away side at the right, as on the scoreboard. The groups fill the
## columns in order, so all stand about as tall; the names of the two sides head each column.
func _team(res: Dictionary) -> Control:
	var codes := [str(res["home"]), str(res["away"])]
	var inks := UiKit.club_ink_pair(codes[0], codes[1])
	var t: Array = res["team"]
	var cols := clampi(int(room / 230.0), 1, 3) if compact else clampi(int(UiKit.view_width(self) / (GROUP_W + 40.0)), 1, GROUPS.size())
	var grid := GridContainer.new()
	grid.name = "TeamStats"
	grid.columns = cols
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", UiKit.Space.GUTTER)
	var rows := 0
	for g in GROUPS:
		rows += (g[1] as Array).size() + 1
	var each := ceili(float(rows) / float(cols))
	var column: VBoxContainer = null
	var filled := 0
	for g in GROUPS:
		var size_g := (g[1] as Array).size() + 1
		# The next column starts where this one has had its share.
		if column == null or (grid.get_child_count() < cols and filled + size_g / 2 >= each):
			column = UiKit.vbox(UiKit.Space.LOOSE)
			column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			column.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			column.add_child(duel_names(codes[0], codes[1], inks))
			grid.add_child(column)
			filled = 0
		filled += size_g
		var box := UiKit.vbox(UiKit.Space.CLOSE if compact else UiKit.GAP)
		box.name = "Group_" + str(g[0])
		var title := UiKit.subhead(str(g[0]))
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(title)
		for row in g[1]:
			var key := str(row[0])
			var n := [0, 0]
			for side in [0, 1]:
				n[side] = MatchSim.pressure_rating(t[side], t[1 - side]) if key == "pressure_rating" \
						else int(round(float(t[side].get(key, 0.0))))
			# More is not always better (clangers, frees against), so no good or bad colour.
			box.add_child(duel("TeamRow_" + key, str(row[1]), str(n[0]), str(n[1]), n[0], n[1], inks, not compact))
		column.add_child(box)
	return grid


## The names of the two sides over a column of duels, each at its own end in its club's ink.
static func duel_names(home: String, away: String, inks: Array) -> HBoxContainer:
	var h := UiKit.hbox(UiKit.GAP)
	h.name = "DuelNames"
	for side in [0, 1]:
		var n := UiKit.line(GameDB.club_short([home, away][side]), UiKit.BODY, UiKit.club_name_colour(inks[side]), true)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if side == 1 else HORIZONTAL_ALIGNMENT_LEFT
		h.add_child(n)
	return h


## One number for each side as a duel, the way every two-sided number on match day is drawn: the
## home side's figure at the left and the away side's at the right, as on the scoreboard, and
## between them what it counts over two bars that grow from the middle, each in its club's ink.
## The longer bar is the bigger number; more is not always better, so nothing is green or red.
## `left` and `right` are the figures as shown ("52", "5th"), `a` and `b` their worth for the bars.
## The figures are the Labels "Home" and "Away". `big` is for a page of its own; without it a row
## is as low as a column beside the oval needs.
static func duel(node_name: String, what: String, left: String, right: String, a: float, b: float,
		inks: Array, big := false) -> HBoxContainer:
	var fs := UiKit.NUMBER if big else UiKit.HEADING
	var h := UiKit.hbox(UiKit.Space.ROOM if big else UiKit.GAP)
	h.name = node_name
	var home := UiKit.figure(left, fs)
	home.name = "Home"
	var away := UiKit.figure(right, fs)
	away.name = "Away"
	away.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for l: Label in [home, away]:
		l.custom_minimum_size.x = UiKit.px(DUEL_FIGURE_W if big else DUEL_FIGURE_W - 8)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var mid := UiKit.vbox(UiKit.Space.THIN if big else UiKit.Space.SLIM)
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# On a page of its own the longest ("Hit-outs to advantage") is set a little smaller where a narrow
	# phone's largest text has no room for it.
	var lab: Label = UiKit.fit_line(PackedStringArray([what]), UiKit.BODY) if big else UiKit.line(what, UiKit.SECONDARY)
	lab.name = "What"
	lab.tooltip_text = ""
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid.add_child(lab)
	var bar := DuelBar.new()
	bar.name = "Bar"
	bar.set_duel(a, b, inks)
	bar.custom_minimum_size.y = 8.0 if big else 6.0
	mid.add_child(bar)
	h.add_child(home)
	h.add_child(mid)
	h.add_child(away)
	return h


## Puts a name at each end of a duel()'s caption, over his own half of the bar; at the largest text on a phone,
## where the three have no room beside each other, the names stand on a line of their own under it.
static func name_ends(row: HBoxContainer, left: Label, right: Label) -> void:
	var what: Control = row.find_child("What", true, false)
	var mid := what.get_parent()
	var line := UiKit.hbox(UiKit.GAP)
	line.name = "Ends"
	right.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for n: Label in [left, right]:
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(left)
	if not UiParts.one_column():
		mid.remove_child(what)
		line.add_child(what)
	line.add_child(right)
	mid.add_child(line)
	mid.move_child(line, mid.get_child_count() - 2)


## The room a duel's figure is given at each end, so a page of duels lines up.
const DUEL_FIGURE_W := 44


## duel()'s two bars. Each half of the track is full for the bigger of the two numbers and in
## proportion for the other, so the gap between the clubs is the gap between the bars.
class DuelBar extends Control:
	## How full each half is, 0 to 1, the home side's first.
	var shares := [0.0, 0.0]
	## Each side's ink, the home side's first.
	var inks := [Color.WHITE, Color.WHITE]
	## How far the bars have grown, 0 to 1 (grow()).
	var grown := 1.0:
		set(v):
			grown = v
			queue_redraw()

	## Sets both numbers and both inks.
	func set_duel(a: float, b: float, pair: Array) -> void:
		var most := maxf(maxf(a, b), 0.0001)
		shares = [clampf(a / most, 0.0, 1.0), clampf(b / most, 0.0, 1.0)]
		inks = pair
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		queue_redraw()

	## Sets how full each half is by itself (0 to 1) and both inks: for places in a league, where each
	## side is measured against the same whole instead of against the other.
	func set_shares(left: float, right: float, pair: Array) -> void:
		set_duel(1.0, 1.0, pair)
		shares = [clampf(left, 0.0, 1.0), clampf(right, 0.0, 1.0)]

	## Grows the bars out from the middle, once, after `delay` seconds.
	func grow(delay := 0.0) -> void:
		if not UiKit.motion_on():
			return
		grown = 0.0
		var tw := create_tween()
		tw.tween_interval(maxf(delay, 0.01))
		tw.tween_property(self, "grown", 1.0, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	## The two dark halves of the track with a gap in the middle, and each side's bar in its half.
	func _draw() -> void:
		var half := (size.x - 2.0) / 2.0
		draw_rect(Rect2(0, 0, half, size.y), UiKit.INK)
		draw_rect(Rect2(half + 2.0, 0, half, size.y), UiKit.INK)
		var l := half * float(shares[0]) * grown
		var r := half * float(shares[1]) * grown
		if l >= 1.0:
			draw_rect(Rect2(half - l, 0, l, size.y), inks[0])
		if r >= 1.0:
			draw_rect(Rect2(half + 2.0, 0, r, size.y), inks[1])
