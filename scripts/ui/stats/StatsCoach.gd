class_name StatsCoach
extends RefCounted
## Season stats > Coach: your own record (P-39, director "Yes" 2026-10-18).
## Your seasons in charge as figures on a board, the players you drafted who won your
## best and fairest or made the All-Australian team, and the board's verdict
## on each season down a line of years. Everything is read from what the career recorded
## (CoachLedger); nothing is estimated, and an empty part says so plainly.

## A drafted player's guernsey, and the honours drawn beside him.
const CREST := 40.0
const ART := 34.0
## The year's column down the board's verdicts, before its text size.
const YEAR_W := 72.0


## The Coach page: your record and the players you drafted, and the board's verdicts
## (beside them on a wide screen).
static func build(host: Control) -> Control:
	var wide := bool(host.call("wide"))
	var v: BoxContainer = UiKit.hbox(UiKit.Space.BROAD) if wide else UiKit.vbox(UiKit.Space.LOOSE)
	v.name = "StatsCoach"
	var you := UiKit.vbox(UiKit.GAP)
	_record(you)
	_draftees(host, you)
	var board := UiKit.vbox(UiKit.GAP)
	_board(board)
	for c in [you, board]:
		(c as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(c)
	return v


## Your seasons, won, lost and drawn, finals and premierships (Almanac.coach_record): the
## record large over a bar of what you won, the rest beneath it.
static func _record(v: Control) -> void:
	v.add_child(UiKit.section("Your record"))
	var t := Almanac.coach_record(Almanac.rows(GameState.almanac, GameState.honour_roll))
	var n := int(t["seasons"])
	if n == 0:
		v.add_child(_para("Your record starts when your first season ends.", "CoachRecordEmpty"))
		return
	var box := UiKit.vbox(UiKit.Space.CLOSE)
	box.name = "CoachRecord"
	v.add_child(box)
	var top := UiKit.hbox(UiKit.Space.PAD)
	box.add_child(top)
	top.add_child(StatsSide.guernsey(GameState.my_club, 0, 56.0))
	var figs := UiKit.vbox(0)
	figs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(figs)
	var rec := UiKit.figure("%d-%d-%d" % [int(t["w"]), int(t["l"]), int(t["d"])], UiKit.RATING, UiKit.club_vivid(GameState.my_club))
	rec.name = "CoachWonLost"
	figs.add_child(rec)
	figs.add_child(UiKit.line("Won, lost, drawn", UiKit.SECONDARY, UiKit.TEXT))
	var games := int(t["w"]) + int(t["l"]) + int(t["d"])
	if games > 0:
		var bar := WonBar.new(float(t["w"]) / games, float(t["d"]) / games)
		bar.name = "CoachWonBar"
		box.add_child(bar)
	var finals := int(t["finals_years"])
	var flags := int(t["flags"])
	var strip := UiParts.stat_strip([[str(n), "Season" if n == 1 else "Seasons"],
			[str(finals), "Year in finals" if finals == 1 else "Years in finals"],
			[str(flags), "Premiership" if flags == 1 else "Premierships"]])
	strip.name = "CoachRecordStrip"
	box.add_child(strip)
	# Coach of the Year (CoachOfYear.gd): the seasons you won it.
	var years := GameState.my_coach_of_year_years()
	if not years.is_empty():
		var won := UiKit.card(UiKit.label_ink(), UiKit.Space.PAD)
		var lines := UiKit.vbox(UiKit.Space.SLIM)
		won.add_child(lines)
		CoachSheet.add_coty(lines, years, GameState.coach_of_year_reasons(""))
		v.add_child(won)


## Every game you have coached as one bar: won, then drawn, then lost.
class WonBar extends Control:
	var _won := 0.0
	var _drawn := 0.0

	func _init(won: float, drawn: float) -> void:
		_won = won
		_drawn = drawn
		custom_minimum_size.y = 12.0
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w := size.x * _won
		var d := size.x * _drawn
		draw_rect(Rect2(0, 0, size.x, size.y), UiKit.BAD)
		draw_rect(Rect2(0, 0, w + d, size.y), UiKit.MUTED)
		draw_rect(Rect2(0, 0, w, size.y), UiKit.GOOD)


## The players you drafted who won the best and fairest or made the
## All-Australian team, or a line saying there are none yet.
static func _draftees(host: Control, v: Control) -> void:
	v.add_child(UiKit.section("Players you drafted"))
	var rows := CoachLedger.draftees(GameState.honour_roll, StatsAwards._find, GameState.my_club,
			GameState.season_year, GameState.my_first_season, GameState.start_mode)
	if rows.is_empty():
		v.add_child(_para("No one yet. A player you draft shows here once he wins our best and fairest. Making the All-Australian team counts too.",
				"DrafteesEmpty"))
		return
	var list := UiKit.vbox(0)
	list.name = "Draftees"
	for i in range(rows.size()):
		list.add_child(_draftee_row(host, rows[i], i % 2 == 0))
	v.add_child(list)


## His guernsey and name, what he won, how you drafted him, and the honours drawn at the
## right. Tap: his profile, while he is in the game.
static func _draftee_row(host: Control, r: Dictionary, band: bool) -> Control:
	var id := str(r["id"])
	var club := str(r["club"])
	var p := StatsAwards._find(id)
	var lines := PackedStringArray()
	var bf: Array = r["bf"]
	if not bf.is_empty():
		lines.append("%s %s" % [BestAndFairest.award_name(club), _years(bf)])
	var aa: Array = r["aa"]
	if not aa.is_empty():
		lines.append("All-Australian %s" % _years(aa))
	var row := UiKit.hbox(UiKit.Space.ROOM)
	row.add_child(StatsSide.guernsey(club, int(p.get("num", 0)), CREST))
	var col := UiKit.vbox(0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(col)
	col.add_child(UiKit.name_label(GameState.award_name({"id": id}), UiKit.NAME, UiKit.TEXT, true))
	var won := UiKit.lbl("  ·  ".join(lines), UiKit.BODY, UiKit.TEXT)
	won.name = "Honours"
	col.add_child(won)
	var how := UiKit.lbl(CoachLedger.draft_words(r["draft"]) + ".", UiKit.SECONDARY, UiKit.MUTED)
	how.name = "Drafted"
	col.add_child(how)
	for art in [["club_bnf", bf], ["all_australian", aa]]:
		if not (art[1] as Array).is_empty() and HonoursArt.has_art(str(art[0])):
			row.add_child(StatsAwards._art(str(art[0]), ART, club))
	var box: Control
	if p.is_empty():
		# He has left the game: his row stays, with no profile to open.
		var panel := PanelContainer.new()
		var face := StatsSide.row_style(club, band, club == GameState.my_club)
		face.content_margin_left = StatsSide.EDGE + UiKit.Space.CLOSE
		face.content_margin_right = UiKit.Space.ROOM
		face.content_margin_top = UiKit.GAP
		face.content_margin_bottom = UiKit.GAP
		panel.add_theme_stylebox_override("panel", face)
		panel.add_child(row)
		box = panel
	else:
		var b := UiParts.RowButton.new()
		StatsSide.dress(b, club, band, club == GameState.my_club)
		b.inset(StatsSide.EDGE + UiKit.Space.CLOSE, UiKit.Space.ROOM, UiKit.GAP)
		UiKit.feel(b, "soft")
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.row.add_child(row)
		for c in b.find_children("*", "Control", true, false):
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.pressed.connect(func(): StatsAwards.open_player(host, id))
		box = b
	box.name = "Draftee_" + id
	return box


## The board's verdict on each season down a line of years, the newest first: the year
## and club, whether its goal was met, what it said and the goal it set; or a line saying
## the first comes at season's end.
static func _board(v: Control) -> void:
	v.add_child(UiKit.section("The board's verdict"))
	var rows := CoachLedger.verdicts(GameState.board, GameState.honour_roll, GameState.my_club,
			GameState.season_year)
	if rows.is_empty():
		v.add_child(_para("The board gives its first verdict when your first season ends.", "VerdictsEmpty"))
		return
	var list := UiKit.vbox(0)
	list.name = "Verdicts"
	for i in range(rows.size()):
		var r: Dictionary = rows[i]
		var club := str(r["club"])
		var row := UiKit.hbox(UiKit.Space.ROOM)
		row.name = "Verdict_%d" % int(r["year"])
		list.add_child(row)
		var when := UiKit.vbox(0)
		when.custom_minimum_size.x = YEAR_W * UiKit.text_scale
		when.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(when)
		var year := UiKit.figure(str(int(r["year"])), UiKit.NUMBER)
		year.name = "Year"
		when.add_child(year)
		when.add_child(StatsSide.club_line(club))
		var mark := GoalMark.new(bool(r["met"]), i > 0, i < rows.size() - 1)
		mark.name = "Met" if bool(r["met"]) else "Missed"
		row.add_child(mark)
		var air := MarginContainer.new()
		air.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for side in ["top", "bottom"]:
			air.add_theme_constant_override("margin_" + side, UiKit.Space.ROOM)
		row.add_child(air)
		var col := UiKit.vbox(UiKit.Space.SLIM)
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		air.add_child(col)
		var said := UiKit.lbl(str(r["verdict"]), UiKit.NAME, UiKit.TEXT, true)
		said.name = "Said"
		col.add_child(said)
		var goal := UiKit.lbl(CoachLedger.goal_line(r), UiKit.BODY)
		goal.name = "Goal"
		col.add_child(goal)
	v.add_child(list)


## A season's mark on the line of years: a tick on green where the board's goal was met,
## a cross on red where it was missed, the line running on to the seasons either side.
class GoalMark extends Control:
	const SIDE := 28.0
	var _met := false
	var _over := false
	var _under := false

	func _init(met: bool, over: bool, under: bool) -> void:
		_met = met
		_over = over
		_under = under
		custom_minimum_size = Vector2(SIDE, SIDE)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size / 2.0
		if _over:
			draw_line(Vector2(c.x, 0), c, UiKit.LINE, 3.0)
		if _under:
			draw_line(c, Vector2(c.x, size.y), UiKit.LINE, 3.0)
		draw_circle(c, SIDE / 2.0 - 1.0, UiKit.GOOD if _met else UiKit.BAD, true, -1.0, true)
		var ink := UiKit.readable_on(UiKit.GOOD if _met else UiKit.BAD)
		if _met:
			draw_polyline(PackedVector2Array([c + Vector2(-6, 0.5), c + Vector2(-1.5, 5), c + Vector2(6.5, -4.5)]), ink, 3.0, true)
		else:
			draw_line(c + Vector2(-5, -5), c + Vector2(5, 5), ink, 3.0, true)
			draw_line(c + Vector2(5, -5), c + Vector2(-5, 5), ink, 3.0, true)


## "2029", "2029, 2031", "2029-2031".
static func _years(ys: Array) -> String:
	var s := ys.duplicate()
	s.sort()
	var runs := PackedStringArray()
	var i := 0
	while i < s.size():
		var j := i
		while j + 1 < s.size() and int(s[j + 1]) == int(s[j]) + 1:
			j += 1
		runs.append(str(int(s[i])) if j == i else ("%d, %d" % [int(s[i]), int(s[j])] if j == i + 1
				else "%d-%d" % [int(s[i]), int(s[j])]))
		i = j + 1
	return ", ".join(runs)


## A line of a part with nothing in it yet, under its node name.
static func _para(text: String, node_name: String) -> Label:
	var l := UiKit.lbl(text, UiKit.BODY)
	l.name = node_name
	return l
