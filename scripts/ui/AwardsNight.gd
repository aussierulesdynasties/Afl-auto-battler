class_name AwardsNight
extends Control
## AFL Awards night (awards season spec 4.1 and 4.3; director 2026-12-05,
## "Three nights, as real"; 2026-12-06 on the Rising Star: "deserves its own
## hero moment, like all the awards"). The week after the last home-and-away
## round, the league's awards are presented one short beat at a time (AwardBeat):
## Coach of the Year, the Coaches Award, the Golden Fist, the Rising Star and
## the Coleman, then the All-Australian team as the finale. An award with no
## winner that year is left out. Skip the night, from any beat's first frame,
## goes to the results sheet: every winner and the team on one page, so a skip
## loses nothing. Android Back leaves and keeps the place; the hub's "AFL
## Awards night" picks it up there. A replay (the season review) starts at the
## first beat and writes nothing. Presentation only: nothing here is read by a
## match or the season.

## Sent when the night is left: Back, or Done on the results sheet.
signal closed

## The results sheet's column on a wide screen: the season pages' own.
const PAGE_W := 1190.0
## A window this wide stands the team beside the winners.
const SPLIT_W := 700.0
## A trophy on the results sheet: a phone's, and the least and the most a wide screen's is.
const ART := [64.0, 52.0, 96.0]
## What the results sheet's title, headings and Done take of a wide window's height.
const FRAME_H := 176.0
## The winners' share of a wide screen's results page; the All-Australian team has the rest.
const WON_SHARE := 0.45
## Done's width on a wide screen.
const DONE_W := 240.0
## The four lines of the All-Australian team, each with the slots it holds.
const TEAM_LINES := [["Defence", ["DEF"]], ["Midfield and ruck", ["RUCK", "MID"]],
		["Forwards", ["FWD"]], ["Interchange", ["BENCH"]]]

## True for a replay: it starts at the first beat and saves nothing.
var replay := false
## The season the night is for.
var year := 0
## Every beat of the night, in order (beats()).
var beats_list: Array = []
## The beat on screen now.
var index := 0
## The beat on screen, or null on the results sheet.
var beat: AwardBeat
## The results sheet once it is up, else null, and what is laid out on it.
var results: Control
var _sheet: BoxContainer
var _foot: HBoxContainer
## Player profiles opened from the results sheet, the last on top.
var _sheets: Array = []


# --- When the night is on ----------------------------------------------------
## The night is waiting for the coach: offered this season, not yet seen or
## skipped, and the finals not begun. A final made ready but not played does
## not end it (getting a final ready marks the phase "finals" before a ball is
## kicked); the first finals week played does: the night then counts as
## skipped, and its winners stay in the season's awards.
static func due() -> bool:
	var s: Season = GameState.season
	var n: Dictionary = GameState.awards_nights
	if s == null or int(n.get("year", 0)) != GameState.season_year or str(n.get("afl", "")) == "done":
		return false
	return s.is_regular_done() and not s.is_season_over() \
			and (s.finals.get("weeks", []) as Array).is_empty()


## The night opens by itself on the hub's first arrival in its week: due and
## never opened.
static func opens_itself() -> bool:
	return due() and str(GameState.awards_nights.get("afl", "")) == "due"


## Whether season `y` had an AFL Awards night. A season already in the finals
## when the night arrived in the game never did, and its Brownlow night keeps
## every award.
static func held(y: int) -> bool:
	return int(GameState.awards_nights.get("year", 0)) == y


## The home-and-away awards of season `y`: settled after its last round (and
## copied into the season's awards when it closes). {} when there are none.
static func awards_for(y: int) -> Dictionary:
	if int(GameState.ha_awards.get("year", 0)) == y:
		return GameState.ha_awards
	if int(GameState.season_awards.get("year", 0)) == y:
		return GameState.season_awards
	return {}


# --- What each beat shows -------------------------------------------------------
## Every beat of season `y`'s night, in order. An award beat: {kind "award",
## award, art, club, name, num (-1 for none), post (after the number), unit,
## line, ours}. The finale: {kind "team", award, art, lines [[heading, rows]], ours_line}
## (a row says who captains the team: captain, vice).
static func beats(y: int) -> Array:
	var aw := awards_for(y)
	var out: Array = []
	var coach := _coach_beat(y)
	if not coach.is_empty():
		out.append(coach)
	var ca := _first(aw.get("coaches_award", []))
	if not ca.is_empty():
		var v := int(ca.get("coaches", 0))
		out.append(_player_beat("Coaches Award", "coaches_award", ca, v, "coaches' vote" if v == 1 else "coaches' votes",
				_games_line(ca)))
	var gf := _first(aw.get("golden_fist", []))
	if not gf.is_empty():
		var k := _fist_key(gf)
		var n := int((gf.get("counts", {}) as Dictionary).get(k, 0)) if k != "" else -1
		var unit := "" if k == "" else str(Awards.FIST_WORDS[k][0 if n == 1 else 1])
		var how := Awards.golden_fist_line(gf)
		var kind := Awards.golden_fist_path(gf).to_lower()
		var line := "" if how == "" else "%s %s defender: %s." % ["An" if kind.left(1) in "aeiou" else "A", kind, how]
		out.append(_player_beat(Awards.golden_fist_name(y), "golden_fist", gf, n, unit, line))
	var rs := _first(aw.get("rising_star", []))
	if not rs.is_empty():
		out.append(_player_beat("Rising Star", "rising_star", rs, roundi(float(rs.get("avg", 0.0))), "rating a game",
				_rising_line(rs)))
	var co := _first(aw.get("coleman", []))
	if not co.is_empty():
		var g := int(co.get("goals", 0))
		out.append(_player_beat("Coleman Medal", "leading_goalkicker_medal", co, g, "goal" if g == 1 else "goals",
				_games_line(co)))
	var team: Array = aw.get("all_australian", [])
	if not team.is_empty():
		out.append(_team_beat(team))
	return out


## Coach of the Year (coach_of_year, settled the week the home-and-away season
## ends): his record that season, counted up, and the line already written for
## why he won it. {} in a season that has none.
static func _coach_beat(y: int) -> Dictionary:
	var e := {}
	for c in GameState.coach_of_year:
		if int((c as Dictionary).get("year", 0)) == y:
			e = c
	if e.is_empty():
		return {}
	var club := str(e.get("club", ""))
	var num := -1
	var post := ""
	var s: Season = GameState.season
	if s != null and GameState.season_year == y and s.ladder.has(club):
		var row: Dictionary = s.ladder[club]
		num = int(row.get("w", 0))
		post = "-%d" % int(row.get("l", 0))
		if int(row.get("d", 0)) > 0:
			post += "-%d" % int(row["d"])
	# One without a name of his own is "the Geelong coach": a capital where it stands as a name.
	var who := str(e.get("name", ""))
	return {"kind": "award", "award": "Coach of the Year", "art": "coach_of_the_year", "club": club,
			"name": who.left(1).to_upper() + who.substr(1), "num": num, "post": post,
			"unit": "" if num < 0 else "home-and-away record", "unit_short": "" if num < 0 else "home and away",
			"line": str(e.get("line", "")),
			"ours": false, "you": bool(e.get("you", false))}


## A player's beat: `row` is his award row; `num` his headline number (-1 for
## none). A player of yours ends the line with "One of ours."
static func _player_beat(award: String, art: String, row: Dictionary, num: int, unit: String, line: String) -> Dictionary:
	var club := str(row.get("club", ""))
	var ours := club != "" and club == GameState.my_club
	if ours:
		line = "One of ours." if line == "" else line + " One of ours."
	return {"kind": "award", "award": award, "art": art, "club": club, "id": str(row.get("id", "")),
			"name": GameState.award_name(row), "num": num, "post": "", "unit": unit if num >= 0 else "",
			"line": line, "ours": ours}


## The All-Australian finale: the team in its four lines, and how many of ours were picked.
static func _team_beat(team: Array) -> Dictionary:
	var lines: Array = []
	for tl in TEAM_LINES:
		var rows: Array = team.filter(func(r: Variant) -> bool: return (tl[1] as Array).has(str((r as Dictionary).get("slot", ""))))
		if not rows.is_empty():
			lines.append([tl[0], rows])
	var ours_line := ""
	if GameState.my_club != "":
		var n := team.filter(func(r: Variant) -> bool: return str((r as Dictionary).get("club", "")) == GameState.my_club).size()
		ours_line = "None of ours selected." if n == 0 else "%d of ours selected." % n
	return {"kind": "team", "award": "All-Australian team", "art": "all_australian", "lines": lines,
			"ours_line": ours_line}


## The first of an award's rows, or {} when nobody won it.
static func _first(rows: Variant) -> Dictionary:
	if rows is Array and not (rows as Array).is_empty() and (rows as Array)[0] is Dictionary:
		return (rows as Array)[0]
	return {}


## "In 22 games." from an award row, or "" without games.
static func _games_line(row: Dictionary) -> String:
	var g := int(row.get("games", 0))
	if g <= 0:
		return ""
	return "In %d %s." % [g, "game" if g == 1 else "games"]


## The Golden Fist's headline count: the first count on his path that he has.
static func _fist_key(row: Dictionary) -> String:
	var keys: Array = (Awards.FIST_INTERCEPT if str(row.get("path", "")) == "intercept" else Awards.FIST_LOCKDOWN).keys()
	for k in keys:
		if int((row.get("counts", {}) as Dictionary).get(k, 0)) > 0:
			return str(k)
	return ""


## The Rising Star's line: the round he was nominated and his age, from the
## season's nominations ("Nominated in Round 7, aged 19.").
static func _rising_line(row: Dictionary) -> String:
	var id := str(row.get("id", ""))
	var age := -1
	var s: Season = GameState.season
	if s != null:
		for p in s.lists.get(str(row.get("club", "")), []):
			if str(p.get("id", "")) == id:
				age = int(float(p.get("age", -1.0)))
	# Moved clubs or retired since (a replay in the off-season): his age that season.
	if age < 0:
		age = int(float(row.get("age", -1.0)))
	var rnd := 0
	for n in GameState.rising_star_noms.get("rounds", []):
		if str((n as Dictionary).get("id", "")) == id:
			rnd = int(n.get("round", 0))
	# The nomination keeps the rounds played when it was made: Round 7 is the
	# seventh round played, the Opening Round's season included.
	var when := s.round_name(rnd - 1) if s != null and rnd > 0 else ""
	if when != "" and age > 0:
		return "Nominated in %s, aged %d." % [when, age]
	if when != "":
		return "Nominated in %s." % when
	return "Aged %d." % age if age > 0 else ""


# --- The night ----------------------------------------------------------------
## Open season `y`'s night over `host` (full rect). Not a replay: it resumes
## at the saved beat and marks the night opened.
static func open(host: Control, is_replay := false, y := -1) -> AwardsNight:
	var n := AwardsNight.new()
	n.name = "AwardsNight"
	n.replay = is_replay
	n.year = GameState.season_year if y < 0 else y
	n.beats_list = beats(n.year)
	n.mouse_filter = Control.MOUSE_FILTER_STOP
	host.add_child(n)
	n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var start := 0
	if not is_replay:
		var nights: Dictionary = GameState.awards_nights
		if str(nights.get("afl", "")) == "due":
			nights["afl"] = "opened"
			GameState.mark_dirty()
		start = int(nights.get("afl_beat", 0))
	if n.beats_list.is_empty() or start >= n.beats_list.size():
		n._results()
	else:
		n._show(maxi(0, start))
	return n


## Puts beat `i` on screen.
func _show(i: int) -> void:
	index = i
	if is_instance_valid(beat):
		beat.queue_free()
	beat = AwardBeat.make(beats_list[i], year, i + 1, beats_list.size())
	beat.next.connect(_next)
	beat.skip.connect(_results)
	add_child(beat)
	beat.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	beat.start()


## Continue: the next beat, or the results sheet after the finale. The place
## is kept for the save (the next screen change writes it).
func _next() -> void:
	var i := index + 1
	if i >= beats_list.size():
		_results()
		return
	if not replay:
		GameState.awards_nights["afl_beat"] = i
		GameState.mark_dirty()
	_show(i)


## The results sheet: every winner and the team, still. Reaching it marks
## the night seen (a skip counts the same).
func _results() -> void:
	if not replay:
		GameState.awards_nights["afl"] = "done"
		GameState.awards_nights["afl_beat"] = 0
		GameState.mark_dirty()
	if is_instance_valid(beat):
		beat.queue_free()
	beat = null
	if is_instance_valid(results):
		return
	results = _results_sheet()
	add_child(results)
	results.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_lay_out()
	results.resized.connect(_lay_out, CONNECT_DEFERRED)


## Back: a player's profile over the results sheet closes; else the night is left where it
## is. True, it was handled.
func handle_back() -> bool:
	while not _sheets.is_empty():
		var top = _sheets.pop_back()  # untyped: a freed sheet must not error here
		if is_instance_valid(top) and not top.is_queued_for_deletion():
			top.queue_free()
			return true
	leave()
	return true


## Keeps a player's profile opened from the results sheet, so Back closes it first.
func open_sheet(sheet: Control) -> void:
	_sheets.append(sheet)


## Leaves the night (Back, Done).
func leave() -> void:
	if is_queued_for_deletion():
		return
	closed.emit()


# --- The results sheet ------------------------------------------------------------
## One page, scrolling if it must: the year's heading, each award's trophy with its winner
## and his number, the team in its four lines, and Done.
func _results_sheet() -> Control:
	var page := Control.new()
	page.name = "AwardsNightResults"
	page.mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = UiKit.BG
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if GameDB.clubs.has(GameState.my_club):
		page.add_child(ClubBackdrop.new().setup(GameState.my_club))
	var margin := MarginContainer.new()
	page.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiKit.apply_insets(margin, UiKit.Space.PAD)
	var col := UiKit.vbox(UiKit.Space.PAD)
	col.name = "ResultsColumn"
	margin.add_child(col)
	var bar := UiKit.top_bar("%d AFL Awards" % year, false)
	bar.custom_minimum_size.y = 44
	(bar.find_children("*", "Label", true, false)[0] as Label).name = "ResultsTitle"
	col.add_child(bar)
	_sheet = BoxContainer.new()
	_sheet.name = "Results"
	_sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sc := UiKit.scroll(_sheet)
	sc.name = "ResultsScroll"
	col.add_child(sc)
	var done := UiKit.btn("Done", UiKit.NAME, true)
	done.name = "AwardsNightDone"
	done.custom_minimum_size.y = 48
	UiKit.feel(done, "main")
	done.pressed.connect(leave)
	_foot = UiKit.hbox(0)
	_foot.name = "ResultsFoot"
	_foot.alignment = BoxContainer.ALIGNMENT_END
	_foot.add_child(done)
	col.add_child(_foot)
	return page


## Whether the window has room for the team beside the winners.
func wide() -> bool:
	return UiKit.view_width(self) >= SPLIT_W


## The width the results sheet has to lay itself out in, beside its scroll bar.
func content_width() -> float:
	var safe := ScreenLayout.safe_insets()
	return minf(UiKit.view_width(self) - safe.x - safe.z - UiKit.Space.PAD * 2.0 - StatsLadder.BAR_GUTTER, PAGE_W)


## The winners and the team laid out for the window: side by side on a wide screen, the team
## under the winners on a phone.
func _lay_out() -> void:
	if not is_instance_valid(_sheet) or _sheet.is_queued_for_deletion():
		return
	UiKit.clear(_sheet)
	# Done across a phone, at the right end of a wide screen's page.
	var done := _foot.get_child(0) as Control
	_foot.custom_minimum_size.x = content_width() if wide() else 0.0
	_foot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER if wide() else Control.SIZE_FILL
	done.custom_minimum_size.x = DONE_W if wide() else 0.0
	done.size_flags_horizontal = Control.SIZE_SHRINK_END if wide() else Control.SIZE_EXPAND_FILL
	_sheet.vertical = not wide()
	_sheet.alignment = BoxContainer.ALIGNMENT_CENTER if wide() else BoxContainer.ALIGNMENT_BEGIN
	_sheet.add_theme_constant_override("separation", UiKit.Space.GUTTER if wide() else UiKit.Space.LOOSE)
	var won := beats_list.filter(func(d: Dictionary) -> bool: return str(d.get("kind", "")) != "team")
	var team := beats_list.filter(func(d: Dictionary) -> bool: return str(d.get("kind", "")) == "team")
	if beats_list.is_empty():
		_sheet.add_child(UiParts.nothing_yet("Awards night", "No awards were presented this season.",
				UiKit.view_height(self) - FRAME_H * UiKit.text_scale, "AwardsEmpty"))
		return
	var w := content_width()
	var team_w := w
	if wide() and not won.is_empty() and not team.is_empty():
		var both := w - UiKit.Space.GUTTER
		w = floorf(both * WON_SHARE)
		team_w = both - w
	var side: float = ART[0]
	if wide():
		var each := (UiKit.view_height(self) - FRAME_H * UiKit.text_scale) / maxi(1, won.size())
		side = clampf(floorf(each - UiKit.GAP - UiKit.Space.PAD * 2.0), ART[1], ART[2])
	if not won.is_empty():
		var v := _column("Winners" if wide() else "", w)
		for d in won:
			v.add_child(_award_card(d, w, side))
		_sheet.add_child(v)
	for d in team:
		_sheet.add_child(_team_block(d, team_w))


## A column of the results sheet `w` px wide under its heading ("": none).
func _column(head: String, w: float) -> VBoxContainer:
	var v := UiKit.vbox(UiKit.GAP)
	v.custom_minimum_size.x = w if wide() else 0.0
	if head != "":
		v.add_child(UiKit.section(head))
	return v


## One award on the results sheet: its trophy, the award, the winner and his club, and his
## number over what it counts. A tap opens his profile.
func _award_card(d: Dictionary, w: float, side: float) -> Control:
	var num := int(d.get("num", -1))
	var b := StatsAwards._honour(self, str(d.get("award", "")), d, "" if num < 0 else "%d%s" % [num, str(d.get("post", ""))],
			str(d.get("unit_short", d.get("unit", ""))), str(d.get("art", "")), false, side, "", w)
	b.name = "Result_" + str(d.get("art", ""))
	b.find_child("Name", true, false).name = "Winner"
	return b


## The All-Australian team on the results sheet: each line with its men in their clubs'
## colours, as large as a wide screen has the height for, and how many are ours.
func _team_block(d: Dictionary, w: float) -> Control:
	var v := _column(str(d.get("award", "")), w)
	v.name = "Result_all_australian"
	v.add_theme_constant_override("separation", UiKit.Space.PAD)
	var lines: Array = d.get("lines", [])
	var ours := str(d.get("ours_line", ""))
	var tall := INF
	if wide():
		tall = UiKit.view_height(self) - FRAME_H * UiKit.text_scale
		if ours != "":
			tall -= ceilf(UiKit.BOLD.get_height(UiKit.px(UiKit.NAME))) + UiKit.Space.PAD
	var fs := _pair_size(lines, w, tall)
	for ln in lines:
		v.add_child(_pair_line(str(ln[0]), ln[1], w, fs))
	if ours != "":
		v.add_child(UiKit.lbl(ours, UiKit.NAME, StatsSide.mine_ink(), true))
	return v


## The sizes the results sheet's team is set at, the largest first.
const PAIR_FS := [UiKit.HEADING, UiKit.NAME, UiKit.BODY, UiKit.SECONDARY]


## The largest size at which every man of `lines` stands in half of `w` px and the team in `tall`.
func _pair_size(lines: Array, w: float, tall: float) -> int:
	var half := (w - UiKit.Space.PAD) / 2.0
	for fs: int in PAIR_FS:
		if fs > UiKit.NAME and not wide():
			continue
		var row := maxf(ceilf(UiKit.BOLD.get_height(UiKit.px(fs))), float(UiKit.px(fs + 4)))
		var used := UiKit.Space.PAD * float(lines.size() - 1)
		var fits := true
		for ln in lines:
			used += (row + UiKit.Space.SLIM) * (1.0 + ceilf((ln[1] as Array).size() / 2.0))
			for r in ln[1]:
				fits = fits and AwardBeat._man_wide(r, false, fs, AwardBeat._role(r, false, fs, half)) <= half
		if fits and used <= tall:
			return fs
	return PAIR_FS[-1]


## One line of the team under its name, its men two across in columns that stand in the same place on
## every line; one under the other where the text is too big for two.
func _pair_line(heading: String, men: Array, w: float, fs: int) -> Control:
	var v := UiKit.vbox(UiKit.Space.SLIM)
	v.name = "TeamLine_" + heading.replace(" ", "")
	v.add_child(UiKit.lbl(heading, fs, UiKit.HEAD, true))
	var half := floorf((w - UiKit.Space.PAD) / 2.0)
	var pairs := men.all(func(r: Dictionary) -> bool:
		return AwardBeat._man_wide(r, false, fs, AwardBeat._role(r, false, fs, half)) <= half)
	var grid := GridContainer.new()
	grid.name = "Names"
	grid.columns = 2 if pairs else 1
	grid.add_theme_constant_override("h_separation", UiKit.Space.PAD)
	grid.add_theme_constant_override("v_separation", UiKit.Space.SLIM)
	for r in men:
		var place := UiKit.hbox(0)
		place.custom_minimum_size.x = half if pairs else 0.0
		place.add_child(AwardBeat._team_man(r, false, fs, half if pairs else w))
		grid.add_child(place)
	v.add_child(grid)
	return v
