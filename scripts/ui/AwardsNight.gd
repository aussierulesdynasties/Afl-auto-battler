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

## The results sheet's column on a wide screen.
const MAX_W := 520.0
## The margin round the sheet.
const PAD := 16.0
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
## The results sheet once it is up, else null.
var results: Control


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
## line, ours}. The finale: {kind "team", award, art, lines [[heading, rows]],
## captains, ours_line}.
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
		var line := "" if how == "" else "A %s defender: %s." % [Awards.golden_fist_path(gf).to_lower(), how]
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
	return {"kind": "award", "award": "Coach of the Year", "art": "coach_of_the_year", "club": club,
			"name": str(e.get("name", "")), "num": num, "post": post,
			"unit": "" if num < 0 else "home-and-away record", "line": str(e.get("line", "")),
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


## The All-Australian finale: the team in its four lines, the captain and
## vice-captain (a line each), and how many of ours were picked.
static func _team_beat(team: Array) -> Dictionary:
	var lines: Array = []
	for tl in TEAM_LINES:
		var rows: Array = team.filter(func(r: Variant) -> bool: return (tl[1] as Array).has(str((r as Dictionary).get("slot", ""))))
		if not rows.is_empty():
			lines.append([tl[0], rows])
	var parts: Array = []
	for pair in [["captain", "Captain"], ["vice", "Vice-captain"]]:
		for r in team:
			if bool((r as Dictionary).get(pair[0], false)):
				parts.append("%s: %s, %s" % [pair[1], GameState.award_name(r), GameDB.club_name(str(r.get("club", "")))])
				break
	var ours_line := ""
	if GameState.my_club != "":
		var n := team.filter(func(r: Variant) -> bool: return str((r as Dictionary).get("club", "")) == GameState.my_club).size()
		ours_line = "None of ours selected." if n == 0 else "%d of ours selected." % n
	return {"kind": "team", "award": "All-Australian team", "art": "all_australian", "lines": lines,
			"captains": "\n".join(parts), "ours_line": ours_line}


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
	beat = AwardBeat.make(beats_list[i], year)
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


## Back: the night is left where it is; true, it was handled.
func handle_back() -> bool:
	leave()
	return true


## Leaves the night (Back, Done).
func leave() -> void:
	if is_queued_for_deletion():
		return
	closed.emit()


# --- The results sheet ------------------------------------------------------------
## One page, scrolling if it must: the year's heading, each award with its
## winner and number, the team in its four lines with the captains, and Done.
func _results_sheet() -> Control:
	var page := Control.new()
	page.name = "AwardsNightResults"
	page.mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = UiKit.BG
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var col := UiKit.vbox(UiKit.Space.LOOSE)
	col.name = "ResultsColumn"
	var head := UiKit.heading("%d AFL Awards" % year, UiKit.H1)
	head.name = "ResultsTitle"
	col.add_child(head)
	var any := false
	for b in beats_list:
		var d: Dictionary = b
		any = true
		if str(d.get("kind", "")) == "team":
			col.add_child(_team_block(d))
		else:
			col.add_child(_award_row(d))
	if not any:
		col.add_child(UiKit.lbl("No awards were presented this season.", UiKit.BODY, UiKit.MUTED))
	var sc := UiKit.scroll(col)
	sc.name = "ResultsScroll"
	page.add_child(sc)
	var done := UiKit.btn("Done", UiKit.NAME, true)
	done.name = "AwardsNightDone"
	done.custom_minimum_size.y = 48
	UiKit.feel(done, "main")
	done.pressed.connect(leave)
	page.add_child(done)
	var place := func() -> void:
		# Left the night the frame the sheet opened (Back after Skip): nothing to place.
		if not is_instance_valid(page) or page.is_queued_for_deletion():
			return
		var w := page.size.x
		var cw := minf(w, MAX_W) - 2.0 * PAD
		var x := (w - cw) / 2.0
		done.position = Vector2(x, page.size.y - PAD - 48.0)
		done.size = Vector2(cw, 48.0)
		sc.position = Vector2(x, PAD)
		sc.size = Vector2(cw, maxf(0.0, page.size.y - 3.0 * PAD - 48.0))
		col.custom_minimum_size.x = cw - float(UiKit.SCROLL_RAIL)
	page.resized.connect(place)
	place.call_deferred()
	return page


## One award on the results sheet: the award's name, then the winner in his
## club's ink with his club and number.
func _award_row(d: Dictionary) -> Control:
	var v := UiKit.vbox(UiKit.Space.TIGHT)
	v.name = "Result_" + str(d.get("art", ""))
	v.add_child(UiKit.lbl(str(d.get("award", "")), UiKit.SECONDARY, UiKit.MUTED))
	var club := str(d.get("club", ""))
	var name := UiKit.lbl(str(d.get("name", "")), UiKit.NAME, UiKit.club_name_colour(UiKit.club_ink(club)), true)
	name.name = "Winner"
	v.add_child(name)
	var facts: Array = [GameDB.club_name(club)]
	if int(d.get("num", -1)) >= 0:
		var fig := "%d%s" % [int(d["num"]), str(d.get("post", ""))]
		facts.append(fig if str(d.get("unit", "")) == "" else "%s %s" % [fig, str(d["unit"])])
	v.add_child(UiKit.lbl(" · ".join(facts), UiKit.SECONDARY, UiKit.TEXT))
	return v


## The All-Australian team on the results sheet: each line with its names in
## their clubs' ink, ours bold, then the captains and how many are ours.
func _team_block(d: Dictionary) -> Control:
	var v := UiKit.vbox(UiKit.Space.TIGHT)
	v.name = "Result_all_australian"
	v.add_child(UiKit.lbl(str(d.get("award", "")), UiKit.SECONDARY, UiKit.MUTED))
	for ln in d.get("lines", []):
		v.add_child(AwardBeat.team_line(str(ln[0]), ln[1], false))
	if str(d.get("captains", "")) != "":
		v.add_child(UiKit.lbl(str(d["captains"]), UiKit.SECONDARY, UiKit.TEXT))
	if str(d.get("ours_line", "")) != "":
		v.add_child(UiKit.lbl(str(d["ours_line"]), UiKit.SECONDARY, UiKit.TEXT, true))
	return v
