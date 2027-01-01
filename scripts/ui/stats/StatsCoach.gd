class_name StatsCoach
extends RefCounted
## Season stats > Coach: your own record (P-39, director "Yes" 2026-10-18).
## Your seasons in charge as figures on a board, your story so far (CoachStory), the flags you have won, the players you
## drafted who won your best and fairest or made the All-Australian team, and the board's
## verdict on each season, with that season's results as a bar, down a line of years.
## Everything is read from what the career recorded (CoachLedger, Almanac); nothing is
## estimated, and an empty part says so plainly. In a first season all of it is still to
## come: the page shows what will stand in each part.

## A drafted player's guernsey, and the honours drawn beside him.
const CREST := 40.0
const ART := 34.0
## A premiership flag, on a phone and on a wide screen.
const FLAG := [92.0, 148.0]
## The year's column down the board's verdicts, before its text size.
const YEAR_W := 72.0
## A season's row in the verdicts on a wide screen: they share the height the page has,
## between these two.
const SEASON_ROW := [84.0, 140.0]
## What each part says while there is nothing in it.
const RECORD_YET := "Your record starts when your first season ends."
const DRAFTEES_YET := "No one yet. A player you draft shows here once he wins our best and fairest. Making the All-Australian team counts too."
const VERDICTS_YET := "The board gives its first verdict when your first season ends."
## A first season's pictures: the least and the most they are high on a wide screen, and a
## phone's.
const YET_TALL := [96.0, 320.0]
const YET_PHONE := 124.0


## The Coach page: your record, your honours and the players you drafted, and the board's
## verdicts (beside them on a wide screen).
static func build(host: Control) -> Control:
	var wide := bool(host.call("wide"))
	var v: BoxContainer = UiKit.hbox(UiKit.Space.WIDE) if wide else UiKit.vbox(UiKit.Space.LOOSE)
	v.name = "StatsCoach"
	# What an earlier coach of yours did is his own (Heirs), below.
	var since := Heirs.since(GameState)
	var seasons := Almanac.rows(GameState.almanac, GameState.honour_roll).filter(func(e): return int(e.get("year", 0)) >= since)
	if since == 0 and seasons.is_empty() and _verdicts().is_empty() and _drafted().is_empty() and GameState.my_coach_of_year_years().is_empty():
		_first_season(host, v, wide)
		return v
	var you := UiKit.vbox(UiKit.GAP)
	_record(you, seasons, wide)
	CoachStory.latest(host, you)
	CoachStory.before(host, you)
	_honours(you, seasons, wide)
	_draftees(host, you)
	var board := UiKit.vbox(UiKit.GAP)
	var room := 0.0
	if wide and host.has_method("content_height"):
		room = float(host.call("content_height")) - UiKit.px(UiKit.SECTION_HEAD) * 1.5 - UiKit.GAP
	_board(board, seasons, room)
	for c in [you, board]:
		(c as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(c)
	return v


## A first season's three parts in `v`, each a picture of what will stand there and its words:
## your guernsey, the two honours that put a man you drafted here, in outline, and the season
## under way in the ring its verdict will fill. A wide screen has them side by side, as tall as
## its page holds; a phone has each beside its words.
static func _first_season(host: Control, v: BoxContainer, wide: bool) -> void:
	var club := GameState.my_club
	var w := YET_PHONE
	var tall := YET_PHONE
	var fs := UiKit.BODY
	if wide:
		v.add_theme_constant_override("separation", UiKit.Space.BROAD)
		w = floorf((float(host.call("content_width")) - 2.0 * UiKit.Space.BROAD) / 3.0)
		var room := float(host.call("content_height")) - UiKit.section_height() - UiKit.GAP - UiKit.Space.PAD - UiKit.Space.CLOSE
		fs = UiKit.HEADING if room > 480.0 else UiKit.NAME
		tall = clampf(floorf(room - StatsSide.wrapped_tall(DRAFTEES_YET, w, fs)), YET_TALL[0], YET_TALL[1])
	var year := CenterContainer.new()
	year.add_child(GoalMark.new(false, false, false, minf(tall * 0.84, w), true))
	year.add_child(UiKit.figure(str(GameState.season_year), UiKit.HERO if wide else UiKit.SCORE))
	for part in [["Your record", StatsSide.guernsey(club, 0, minf(tall, w)), RECORD_YET, "CoachRecordEmpty"],
			["Players you drafted", _outlines(club, Vector2(w, tall), wide), DRAFTEES_YET, "DrafteesEmpty"],
			["The board's verdict", year, VERDICTS_YET, "VerdictsEmpty"]]:
		var head := UiKit.section(str(part[0]))
		var stand := CenterContainer.new()
		stand.custom_minimum_size = Vector2(w, tall)
		stand.add_child(part[1])
		var words := _para(str(part[2]), str(part[3]), fs)
		var at: BoxContainer = v
		var beside: BoxContainer = UiKit.hbox(UiKit.Space.PAD)
		if wide:
			at = UiKit.vbox(UiKit.GAP)
			at.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			v.add_child(at)
			beside = UiKit.vbox(UiKit.Space.PAD)
			for l: Label in [head, words]:
				l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		StatsSide.balance(words, w if wide else float(host.call("content_width")) - StatsLadder.BAR_GUTTER - w - UiKit.Space.PAD, fs,
				Control.SIZE_SHRINK_CENTER if wide else Control.SIZE_SHRINK_BEGIN)
		at.add_child(head)
		at.add_child(beside)
		beside.add_child(stand)
		beside.add_child(words)


## The honours a man you drafted is listed for, side by side in outline in `room`, with their
## names under them (`named`).
static func _outlines(club: String, room: Vector2, named: bool) -> Control:
	var both := UiKit.hbox(UiKit.Space.CLOSE)
	var half := floorf((room.x - UiKit.Space.CLOSE) / 2.0)
	var medal := BestAndFairest.award_name(club)
	var high := room.y - (StatsSide.wrapped_tall(medal, half, UiKit.BODY, true) + UiKit.Space.CLOSE if named else 0.0)
	high = floorf(minf(high, half / float(ClubTrophies.SHARE["club_bnf"])))
	for h in [["club_bnf", medal], ["all_australian", "All-Australian"]]:
		var id := str(h[0])
		var art := ClubTrophies.shown(id, minf(high, floorf(half / float(ClubTrophies.SHARE[id]))), club, 0, str(h[1]))
		for t in art.find_children("Art_*", "TextureRect", true, false):
			(t as TextureRect).material = ClubTrophies.outline(UiKit.BG)
		var stand := CenterContainer.new()
		stand.custom_minimum_size = Vector2(half, high)
		stand.add_child(art)
		var one := UiKit.vbox(UiKit.Space.CLOSE)
		one.add_child(stand)
		if named:
			var what := UiKit.lbl(str(h[1]), UiKit.BODY, UiKit.TEXT, true)
			what.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			one.add_child(what)
		both.add_child(one)
	return both


## Your seasons, won, lost and drawn, finals and premierships (Almanac.coach_record): the
## record large over a bar of what you won, the rest beneath it.
static func _record(v: Control, seasons: Array, wide: bool) -> void:
	v.add_child(UiKit.section("Your record"))
	var t := Almanac.coach_record(seasons)
	var n := int(t["seasons"])
	if n == 0:
		var start := UiKit.hbox(UiKit.Space.PAD)
		start.add_child(StatsSide.guernsey(GameState.my_club, 0, 88.0 if wide else 56.0))
		start.add_child(_para(RECORD_YET, "CoachRecordEmpty"))
		v.add_child(start)
		return
	var box := UiKit.vbox(UiKit.Space.CLOSE)
	box.name = "CoachRecord"
	v.add_child(box)
	var top := UiKit.hbox(UiKit.Space.PAD)
	box.add_child(top)
	top.add_child(StatsSide.guernsey(GameState.my_club, 0, 88.0 if wide else 56.0))
	var figs := UiKit.vbox(0)
	figs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	figs.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(figs)
	var rec := UiKit.figure(_won_lost(t), UiKit.HERO if wide else UiKit.RATING, UiKit.club_ink(GameState.my_club))
	rec.name = "CoachWonLost"
	figs.add_child(rec)
	figs.add_child(UiKit.line("Won, lost, drawn", UiKit.BODY if wide else UiKit.SECONDARY, UiKit.TEXT))
	if _games(t) > 0:
		var bar := WonBar.new(t, 20.0 if wide else 12.0)
		bar.name = "CoachWonBar"
		box.add_child(bar)
	var finals := int(t["finals_years"])
	var flags := int(t["flags"])
	var strip := UiParts.stat_strip([[str(n), "Season" if n == 1 else "Seasons"],
			[str(finals), "Year in finals" if finals == 1 else "Years in finals"],
			[str(flags), "Premiership" if flags == 1 else "Premierships"]])
	strip.name = "CoachRecordStrip"
	box.add_child(strip)


## The flags you have won, each in the colours of the club you won it with over its year,
## and the seasons you were Coach of the Year. Nothing where there are none.
static func _honours(v: Control, seasons: Array, wide: bool) -> void:
	var flags := seasons.filter(func(e): return bool(e.get("flag", false)))
	var years := GameState.my_coach_of_year_years()
	if flags.is_empty() and years.is_empty():
		return
	v.add_child(UiKit.section("Your honours"))
	var row := HFlowContainer.new()
	row.name = "CoachFlags"
	row.add_theme_constant_override("h_separation", UiKit.Space.LOOSE)
	row.add_theme_constant_override("v_separation", UiKit.GAP)
	for e in flags:
		var one := UiKit.vbox(0)
		one.name = "CoachFlag_%d" % int(e["year"])
		one.tooltip_text = "%s, %d premiers" % [GameDB.club_name(str(e["club"])), int(e["year"])]
		one.add_child(HonoursArt.view("premiership_flag", FLAG[1 if wide else 0], str(e["club"]), 0, "Premiership"))
		var when := UiKit.figure(str(int(e["year"])), UiKit.NUMBER)
		when.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		one.add_child(when)
		row.add_child(one)
	if row.get_child_count() > 0:
		v.add_child(row)
	# Coach of the Year (CoachOfYear.gd): the seasons you won it.
	if not years.is_empty():
		var reasons := GameState.coach_of_year_reasons("")
		for i in range(years.size()):
			if i > 0:
				v.add_child(UiKit.rule())
			v.add_child(_coty(int(years[i]), str(reasons.get(int(years[i]), ""))))


## One season you were Coach of the Year: the year large, the honour's name and why you won it.
static func _coty(year: int, why: String) -> HBoxContainer:
	var row := UiKit.hbox(UiKit.Space.ROOM)
	var when := UiKit.figure(str(year), UiKit.TITLE)
	when.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(when)
	var words := UiKit.vbox(0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var won := UiKit.lbl("Coach of the Year", UiKit.NAME, UiKit.TEXT, true)
	won.name = "CoachOfYear%d" % year
	words.add_child(won)
	if why != "":
		var said := UiKit.lbl(why, UiKit.BODY, UiKit.TEXT)
		said.name = "CoachOfYearWhy%d" % year
		words.add_child(said)
	row.add_child(words)
	return row


## A record as it is written, "13-10-0": won, lost, drawn.
static func _won_lost(t: Dictionary) -> String:
	return "%d-%d-%d" % [int(t.get("w", 0)), int(t.get("l", 0)), int(t.get("d", 0))]


## How many games a record holds.
static func _games(t: Dictionary) -> int:
	return int(t.get("w", 0)) + int(t.get("l", 0)) + int(t.get("d", 0))


## A record's games as one bar: won, then drawn, then lost.
class WonBar extends Control:
	var _won := 0.0
	var _drawn := 0.0

	func _init(t: Dictionary, tall: float) -> void:
		var games := maxf(1.0, StatsCoach._games(t))
		_won = int(t.get("w", 0)) / games
		_drawn = int(t.get("d", 0)) / games
		custom_minimum_size.y = tall
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w := size.x * _won
		var d := size.x * _drawn
		draw_rect(Rect2(0, 0, size.x, size.y), UiKit.BAD)
		draw_rect(Rect2(0, 0, w + d, size.y), UiKit.MUTED)
		draw_rect(Rect2(0, 0, w, size.y), UiKit.GOOD)


## The players you drafted and what they won (CoachLedger).
static func _drafted() -> Array:
	var since := Heirs.since(GameState)
	return CoachLedger.draftees(GameState.honour_roll.filter(func(e): return int(e.get("year", 0)) >= since), StatsAwards._find, GameState.my_club,
			GameState.season_year, GameState.my_first_season, GameState.start_mode)


## The board's verdicts, the newest first (CoachLedger).
static func _verdicts() -> Array:
	return CoachLedger.verdicts(GameState.board, GameState.honour_roll, GameState.my_club, GameState.season_year)


## The players you drafted who won the best and fairest or made the
## All-Australian team, or a line saying there are none yet.
static func _draftees(host: Control, v: Control) -> void:
	v.add_child(UiKit.section("Players you drafted"))
	var rows := _drafted()
	if rows.is_empty():
		var said := _para(DRAFTEES_YET, "DrafteesEmpty")
		StatsSide.keep_company(said, UiKit.BODY)
		v.add_child(said)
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
## and club, whether its goal was met, what it said and the goal it set, and what you won
## and lost that year; or a line saying the first comes at season's end. `room` is the
## height a wide screen has for them (0: as tall as they need).
static func _board(v: Control, seasons: Array, room: float) -> void:
	v.add_child(UiKit.section("The board's verdict"))
	var rows := _verdicts()
	if rows.is_empty():
		# The line of years starts with the season under way.
		var first := UiKit.hbox(UiKit.Space.ROOM)
		first.custom_minimum_size.y = 72.0
		var now := UiKit.figure(str(GameState.season_year), UiKit.NUMBER)
		now.custom_minimum_size.x = YEAR_W * UiKit.text_scale
		now.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		first.add_child(now)
		first.add_child(GoalMark.new(false, false, false, 28.0, true))
		first.add_child(_para(VERDICTS_YET, "VerdictsEmpty"))
		v.add_child(first)
		return
	var list := UiKit.vbox(0)
	list.name = "Verdicts"
	var tall := clampf(floorf(room / rows.size()), SEASON_ROW[0], SEASON_ROW[1]) if room > 0.0 else 0.0
	var big := tall >= 104.0
	for i in range(rows.size()):
		var r: Dictionary = rows[i]
		var club := str(r["club"])
		var row := UiKit.hbox(UiKit.Space.LOOSE if tall > 0.0 else UiKit.Space.ROOM)
		row.name = "Verdict_%d" % int(r["year"])
		row.custom_minimum_size.y = tall
		list.add_child(row)
		var when := UiKit.vbox(0)
		when.custom_minimum_size.x = YEAR_W * UiKit.text_scale
		when.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(when)
		var year := UiKit.figure(str(int(r["year"])), UiKit.RATING if big else UiKit.NUMBER)
		year.name = "Year"
		when.add_child(year)
		when.add_child(StatsSide.club_line(club))
		var mark := GoalMark.new(bool(r["met"]), i > 0, i < rows.size() - 1, 40.0 if big else 28.0)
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
		var said := UiKit.lbl(str(r["verdict"]), UiKit.HEADING if big else UiKit.NAME, UiKit.TEXT, true)
		said.name = "Said"
		col.add_child(said)
		var goal := UiKit.lbl(CoachLedger.goal_line(r), UiKit.BODY)
		goal.name = "Goal"
		col.add_child(goal)
		for e in seasons:
			if int(e["year"]) == int(r["year"]) and _games(e) > 0:
				col.add_child(_season_bar(e, 16.0 if tall > 0.0 else 9.0))
	v.add_child(list)


## A season's results: its bar (`tall` px) and the record it stands for.
static func _season_bar(e: Dictionary, tall: float) -> Control:
	var h := UiKit.hbox(UiKit.Space.ROOM)
	h.name = "SeasonBar"
	var bar := WonBar.new(e, tall)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(bar)
	var rec := UiKit.figure(_won_lost(e), UiKit.HEADING)
	rec.name = "SeasonRecord"
	h.add_child(rec)
	return h


## A season's mark on the line of years, `side` px across: a tick on green where the
## board's goal was met, a cross on red where it was missed, an open ring where it is still
## to be judged (`open`), the line running on to the seasons either side.
class GoalMark extends Control:
	var _open := false
	var _met := false
	var _over := false
	var _under := false
	var _side := 28.0

	func _init(met: bool, over: bool, under: bool, side := 28.0, open := false) -> void:
		_open = open
		_met = met
		_over = over
		_under = under
		_side = side
		custom_minimum_size = Vector2(side, side)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size / 2.0
		if _over:
			draw_line(Vector2(c.x, 0), c, UiKit.LINE, 3.0)
		if _under:
			draw_line(c, Vector2(c.x, size.y), UiKit.LINE, 3.0)
		if _open:
			var thick := maxf(3.0, roundf(_side / 36.0))
			draw_circle(c, _side / 2.0 - thick, UiKit.MUTED, false, thick, true)
			return
		draw_circle(c, _side / 2.0 - 1.0, UiKit.GOOD if _met else UiKit.BAD, true, -1.0, true)
		var ink := UiKit.readable_on(UiKit.GOOD if _met else UiKit.BAD)
		var k := _side / 28.0
		if _met:
			draw_polyline(PackedVector2Array([c + Vector2(-6, 0.5) * k, c + Vector2(-1.5, 5) * k, c + Vector2(6.5, -4.5) * k]),
					ink, 3.0 * k, true)
		else:
			draw_line(c + Vector2(-5, -5) * k, c + Vector2(5, 5) * k, ink, 3.0 * k, true)
			draw_line(c + Vector2(5, -5) * k, c + Vector2(-5, 5) * k, ink, 3.0 * k, true)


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
static func _para(text: String, node_name: String, fs := UiKit.BODY) -> Label:
	var l := UiKit.lbl(text, fs)
	l.name = node_name
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l
