class_name StatsAwards
extends RefCounted
## Season stats > Awards: the races as they stand, the Rising Star nominations, round
## by round, and the All-Australian team if it were picked today; a page each.
## Nothing here is awarded until the season's awards are presented; from then
## the honours lead, each with its trophy. Brownlow votes stay sealed
## until the count. Tap any player for his profile and history.

## Ranks a race shows; a tie across the cut is summed up in one line.
const RACE_ROWS := 10
## The places a phone shows at once; the rest open under them.
const PHONE_ROWS := 5
## The picture over a race, and the ones on the honours: the Brownlow's and the rest.
const RACE_ART := 44.0
const HONOUR_ART := [112.0, 76.0]
## The honours' pictures on a wide screen, at their largest: they give way together where
## the page has less height (_wide_art).
const WIDE_ART := [180.0, 130.0]
## A row of a race on a wide screen, at its least and its most: ten places and the head in
## the height the page has.
const RACE_ROW := [36.0, 44.0]
## The Brownlow's seal beside the races, and how wide the page has to be for it.
const SEAL_W := 250.0
const SEAL_BESIDE := 1100.0
## The least a column of the Rising Star nominations is wide, before its text size, and a
## nomination's row on a wide screen at its least and its most.
const RISING_W := 290.0
const RISING_ROW := [44.0, 72.0]
## The pages, as key and label. Once the awards are presented the first is the honours.
const VIEWS := [["races", "Races"], ["rising", "Rising Star"], ["aa", "All-Australian"]]
## The All-Australian slots on the oval (Awards.AA_SLOTS): the five
## midfielders fill the centre square first, then the wings.
const AA_SPOTS := {"RUCK": ["RUCK"], "MID": ["MID", "MID", "MID", "WING", "WING"],
		"DEF": ["DEF"], "FWD": ["FWD"], "BENCH": ["BENCH"]}

## The page on show, and the races opened to their last place, kept for the visit.
static var _view := "races"
static var _open := {}


## Back to the opening page: the races (or the honours), their leaders.
static func reset() -> void:
	_view = "races"
	_open = {}


## The Awards page: the races (or, presented, the honours), the Rising Star
## nominations or the All-Australian team.
static func build(host: Control) -> Control:
	var v := UiKit.vbox(UiKit.Space.ROOM)
	v.name = "StatsAwards"
	var won := _presented()
	var views := VIEWS.duplicate(true)
	if not won.is_empty():
		views[0][1] = "Honours"
	var tabs := UiKit.segmented("AwardsView", views, _view, func(key: String):
		_view = key
		host.call("refresh"))
	tabs.name = "AwardsViews"
	if bool(host.call("wide")):
		var bar := UiKit.hbox(UiKit.Space.BROAD)
		bar.name = "AwardsBar"
		bar.add_child(tabs)
		v.add_child(bar)
	else:
		StatsSide.tighten(tabs, float(host.call("content_width")))
		v.add_child(tabs)
	match _view:
		"rising", "aa":
			var page := _rising(host) if _view == "rising" else _aa_page(host, won)
			v.size_flags_vertical = page.size_flags_vertical
			v.add_child(page)
		_:
			if won.is_empty():
				_races(host, v)
			else:
				_won(host, v, won)
	return v


## A line about the page's awards: beside the tabs on a wide screen, under them on a phone.
static func _say(v: Control, words: String, node_name: String) -> void:
	var said := UiKit.lbl(words, UiKit.BODY)
	said.name = node_name
	var bar := v.get_node_or_null("AwardsBar")
	if bar == null:
		StatsSide.keep_company(said, UiKit.BODY)
		v.add_child(said)
		return
	said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	said.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	said.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	bar.add_child(said)


## The height a wide screen's page has under its tabs.
static func _room(host: Control) -> float:
	if not host.has_method("content_height"):
		return INF
	return float(host.call("content_height")) - 44.0 - UiKit.Space.ROOM


## The season's awards once they are settled: {} until then, else the winners ("aw"),
## what is said of them ("note") and whether the Brownlow is still to be counted
## ("sealed"). After AFL Awards night (seen, skipped or passed by) its winners are
## settled; the Brownlow stays sealed until its own night in Grand Final week is seen,
## or passed by (spec 4.1, 4.4, FR-06).
static func _presented() -> Dictionary:
	var aw: Dictionary = GameState.season_awards
	if not aw.is_empty() and int(aw.get("year", 0)) == GameState.season_year:
		return {"aw": aw, "note": "Awarded. The full placings are in the season review.", "sealed": false}
	var ha: Dictionary = GameState.ha_awards
	if not _night_held() or AwardsNight.due():
		return {}
	var out := BrownlowNight.result_out()
	var shown := ha.duplicate()
	if not out:
		for k in ["brownlow", "brownlow_winner", "brownlow_winners"]:
			shown.erase(k)
	return {"aw": shown, "sealed": not out, "note": "Presented on AFL Awards night and Brownlow night." if out
			else "Presented on AFL Awards night. The Brownlow is counted in Grand Final week."}


## AFL Awards night has come this season, with its winners worked out.
static func _night_held() -> bool:
	return AwardsNight.held(GameState.season_year) and int(GameState.ha_awards.get("year", 0)) == GameState.season_year


# ---------------------------------------------------------------------------
# The races
# ---------------------------------------------------------------------------
## The Coleman and Coaches Award races and the sealed Brownlow, side by side on a wide
## screen.
static func _races(host: Control, v: Control) -> void:
	var season: Season = GameState.season
	var night := _night_held()
	var played := mini(season.round_index, season.regular_rounds())
	var info := "After %s. Nothing here is awarded until the season's end." % season.round_name(played - 1)
	if night:
		info = "Home and away complete. The awards are presented on AFL Awards night."
	elif season.is_regular_done():
		info = "Home and away complete. The awards are presented after the Grand Final."
	elif played == 0:
		info = "The races start with %s. Nothing here is awarded until the season's end." % season.round_name(0)
	_say(v, info, "AwardsProvisional")
	var wide := bool(host.call("wide"))
	var pair: BoxContainer = UiKit.hbox(UiKit.Space.BROAD) if wide else UiKit.vbox(UiKit.Space.LOOSE)
	pair.name = "Races"
	v.add_child(pair)
	var across := float(host.call("content_width"))
	var beside := wide and across >= SEAL_BESIDE * UiKit.text_scale
	if beside:
		across -= SEAL_W + UiKit.Space.BROAD
	for r in [["Coleman Medal", "Coleman", "goals_ha", "Goals", "No goals kicked yet.", "leading_goalkicker_medal"],
			["Coaches Award", "CoachesAward", "coaches", "Votes", "No votes yet.", "coaches_award"]]:
		var one := race(host, str(r[0]), str(r[1]), str(r[2]), str(r[3]), str(r[4]), str(r[5]), (across - UiKit.Space.BROAD) / 2.0)
		one.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		one.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		pair.add_child(one)
	# A season not yet through its home and away will hold Brownlow night; one
	# already in the finals when the night came to the game counts after the Grand Final.
	var gf_week := night or not season.is_regular_done()
	if beside:
		var seal := _sealed(gf_week, 190.0, true)
		seal.custom_minimum_size.x = SEAL_W
		seal.size_flags_horizontal = Control.SIZE_SHRINK_END
		pair.add_child(seal)
	else:
		v.add_child(_sealed(gf_week, 64.0))


## The Brownlow, sealed until its count: on Brownlow night, in Grand Final
## week, or after the Grand Final in a season that has no such night. Its medal at `side`
## px, with the words beside it, or under it (`tall`).
static func _sealed(gf_week: bool, side: float, tall := false) -> Control:
	var box := UiKit.card(UiKit.label_ink(), UiKit.Space.PAD)
	box.name = "BrownlowSealed"
	var h: BoxContainer = UiKit.vbox(UiKit.Space.PAD) if tall else UiKit.hbox(UiKit.Space.PAD)
	h.alignment = BoxContainer.ALIGNMENT_CENTER if tall else BoxContainer.ALIGNMENT_BEGIN
	box.add_child(h)
	var medal := _art("league_bnf_medal", side, "")
	medal.size_flags_horizontal = Control.SIZE_SHRINK_CENTER if tall else Control.SIZE_FILL
	h.add_child(medal)
	var words := UiKit.vbox(UiKit.Space.CLOSE if tall else UiKit.Space.SLIM)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(words)
	var t := UiKit.heading("Brownlow Medal", UiKit.SECTION_HEAD if side > 64.0 else UiKit.HEADING)
	t.name = "Title"
	words.add_child(t)
	var said := UiKit.lbl("The umpires' votes stay sealed until Brownlow night, in Grand Final week." if gf_week
			else "The umpires' votes stay sealed until the count after the Grand Final.", UiKit.BODY)
	words.add_child(said)
	if tall:
		for l in [t, said]:
			(l as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	else:
		StatsSide.keep_company(said, UiKit.BODY)
	return box


## One race from the season tally, `room` px wide under its medal: the leader large with his
## own number and the men behind him, every bar on his scale. Level counts share a rank; a tie
## across the cut is summed up rather than listed.
static func race(host: Control, title: String, node: String, key: String, head: String,
		empty: String, art: String, room: float) -> Control:
	var v := UiKit.vbox(0)
	v.name = node + "Leaders"
	v.add_child(_race_head(title, art))
	var rows := []
	for id in GameState.season_tally:
		var n := int((GameState.season_tally[id] as Dictionary).get(key, 0))
		if n > 0:
			rows.append({"id": str(id), "club": str(GameState.season_tally[id]["club"]), "n": n})
	if rows.is_empty():
		var none := UiKit.lbl(empty, UiKit.BODY)
		none.name = node + "Empty"
		v.add_child(none)
		return v
	rows.sort_custom(func(a, b):
		if int(a["n"]) != int(b["n"]):
			return int(a["n"]) > int(b["n"])
		return str(a["id"]) < str(b["id"]))
	var shown := mini(RACE_ROWS, rows.size())
	# Never split a tie at the cut: the whole level group goes below the line
	# (unless it is the leaders themselves).
	while shown < rows.size() and int(rows[shown]["n"]) == int(rows[shown - 1]["n"]) \
			and int(rows[shown - 1]["n"]) != int(rows[0]["n"]):
		shown -= 1
	# A wide screen's rows share the height under the race's head and its leader (the line
	# that sums up a tie keeps its own).
	var tall := 0.0
	if bool(host.call("wide")):
		var high := _room(host) - RACE_ART - UiKit.Space.CLOSE - float(UiKit.px(UiKit.BODY)) * 1.4
		tall = clampf(floorf((high - LEAD_ROW * UiKit.text_scale) / (RACE_ROWS - 1)),
				RACE_ROW[0] * UiKit.text_scale, RACE_ROW[1] * UiKit.text_scale)
	# A phone shows the first few; the places after them open under a button.
	var rest: VBoxContainer = null
	var rank := 0
	var alone := rows.size() < 2 or int(rows[1]["n"]) < int(rows[0]["n"])
	for i in range(shown):
		var r: Dictionary = rows[i]
		if i == 0 or int(r["n"]) != int(rows[i - 1]["n"]):
			rank = i + 1
		var b := _race_row(host, r, rank, i == 0 and alone, i % 2 == 0, float(r["n"]) / float(rows[0]["n"]),
				_counted(head, int(r["n"])) if i == 0 else "")
		b.name = "%s_%d" % [node, i + 1]
		if tall > 0.0 and not (i == 0 and alone):
			StatsSide.squeeze(b, tall)
		if i == PHONE_ROWS and not bool(host.call("wide")) and shown > PHONE_ROWS:
			rest = UiKit.vbox(0)
			rest.name = node + "Rest"
			v.add_child(rest)
		(rest if rest != null else v).add_child(b)
	if bool(host.call("wide")):
		StatsSide.line_up(v, room)
	if shown < rows.size():
		var next := int(rows[shown]["n"])
		var level := 0
		for r in rows.slice(shown):
			if int(r["n"]) == next:
				level += 1
		if shown + level > RACE_ROWS:
			var more := UiKit.lbl("%d more on %d %s." % [level, next, _counted(head, next)], UiKit.BODY)
			more.name = node + "More"
			var air := Control.new()
			air.custom_minimum_size.y = UiKit.Space.SNUG
			for c in [air, more]:
				(rest if rest != null else v).add_child(c)
	if rest != null and not bool(_open.get(node, false)):
		rest.hide()
		var all := UiKit.btn("Show the top %d" % shown, UiKit.BODY)
		all.name = node + "All"
		all.custom_minimum_size.y = 44
		all.pressed.connect(func():
			_open[node] = true
			rest.show()
			all.get_parent().hide())
		var m := MarginContainer.new()
		m.add_theme_constant_override("margin_top", UiKit.Space.CLOSE)
		m.add_child(all)
		v.add_child(m)
	return v


## About how tall a race's leader stands, before its text size.
const LEAD_ROW := 84.0


## What `n` of a race's figures are ("goals", "1 vote").
static func _counted(what: String, n: int) -> String:
	var unit := what.to_lower()
	return unit.trim_suffix("s") if n == 1 else unit


## A race's head: its medal and its name.
static func _race_head(title: String, art: String) -> Control:
	var h := UiKit.hbox(UiKit.Space.ROOM)
	if art != "":
		h.add_child(_art(art, RACE_ART, ""))
	var t := UiKit.heading(title, UiKit.SECTION_HEAD)
	t.name = "Title"
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(t)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_right", UiKit.Space.ROOM)
	m.add_theme_constant_override("margin_bottom", UiKit.Space.CLOSE)
	m.add_child(h)
	return m


## A man in a race: a full row for a leader on his own, a short one for the rest. The first
## man's figure says what it counts (`unit`).
static func _race_row(host: Control, r: Dictionary, rank: int, first: bool, band: bool, share: float, unit := "") -> Button:
	var id := str(r["id"])
	var club := str(r["club"])
	var b := StatsSide.man_row({"club": club, "num": int(_find(id).get("num", 0)), "name": GameState.award_name({"id": id}),
			"place": rank, "place_w": ceilf(StatsSide.wide("10", UiKit.BODY)) + 2.0, "first": first, "band": band,
			"beside": StatsSide.club_line(club), "figure": str(int(r["n"])), "under": unit, "share": share})
	b.pressed.connect(func(): open_player(host, id))
	return b


## An honour's picture at `side` px; nothing where it has none.
static func _art(id: String, side: float, club: String) -> Control:
	var c := HonoursArt.view(id, side, club, 0, "") if HonoursArt.has_art(id) else Control.new()
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return c


# ---------------------------------------------------------------------------
# The honours
# ---------------------------------------------------------------------------
## The season's honours, then the Brownlow's seal while its count is still to come.
static func _won(host: Control, v: Control, won: Dictionary) -> void:
	var sealed := bool(won["sealed"])
	_say(v, str(won["note"]), "AwardsAwarded")
	v.add_child(_honours(host, won["aw"], sealed))
	if sealed:
		v.add_child(_sealed(true, _wide_art(host, 0, 3)[1] if bool(host.call("wide")) else 64.0))


## The honours' pictures on a wide screen, [the Brownlow's, the rest's]: as large as lets
## `leads` cards of the first and `rows` of the others stand in the height the page has.
static func _wide_art(host: Control, leads: int, rows: int) -> Array:
	var cards := leads + rows
	var room := _room(host) - cards * (UiKit.Space.PAD * 2 + UiKit.Space.ROOM)
	var k := clampf(room / maxf(1.0, leads * WIDE_ART[0] + rows * WIDE_ART[1]), 0.6, 1.0)
	return [floorf(WIDE_ART[0] * k), floorf(WIDE_ART[1] * k)]


## The honours once the season's awards are presented: each with its trophy, its
## winner's name large, his guernsey and his count. The Brownlow has the first and
## largest place (`sealed`: its count is still to come, and its seal stands under these).
static func _honours(host: Control, aw: Dictionary, sealed: bool) -> Control:
	var v := UiKit.vbox(UiKit.Space.ROOM)
	v.name = "AwardsHonours"
	var medallists := Awards.brownlow_medallists(aw)
	if medallists.is_empty() and not aw.has("brownlow_winner") and aw.has("brownlow"):
		medallists = [_first(aw.get("brownlow", []))]  # a save from before the winner was kept
	# Every count carries its unit ("56 votes"). The Rising Star has none. Joint
	# medallists take a card each.
	var winners := []
	for m in medallists:
		winners.append(["Brownlow Medal" if medallists.size() == 1 else "Brownlow Medal (joint)", m, "votes", "vote",
				"league_bnf_medal"])
	winners.append_array([
		["Coleman Medal", _first(aw.get("coleman", [])), "goals", "goal", "leading_goalkicker_medal"],
		["Coaches Award", _first(aw.get("coaches_award", [])), "coaches", "vote", "coaches_award"],
		["Rising Star", _first(aw.get("rising_star", [])), "", "", "rising_star"],
		# The best defender: his counts are in the season review, too long for a card.
		[Awards.GOLDEN_FIST_SHORT, _first(aw.get("golden_fist", [])), "", "", ""],
	])
	winners = winners.filter(func(w): return not (w[1] as Dictionary).is_empty())
	var wide := bool(host.call("wide"))
	var leads := winners.filter(func(w): return str(w[4]) == "league_bnf_medal").size()
	var art: Array = HONOUR_ART
	if wide:
		art = _wide_art(host, leads, ceili((winners.size() - leads) / 2.0) + (1 if sealed else 0))
	var grid := GridContainer.new()
	grid.columns = 2 if wide else 1
	grid.add_theme_constant_override("h_separation", UiKit.Space.PAD)
	grid.add_theme_constant_override("v_separation", UiKit.Space.ROOM if wide else UiKit.GAP)
	var room := float(host.call("content_width")) - (0.0 if wide else StatsLadder.BAR_GUTTER)
	for w in winners:
		var r: Dictionary = w[1]
		var n := int(r.get(str(w[2]), 0))
		var lead := str(w[4]) == "league_bnf_medal"
		var b := _honour(host, str(w[0]), r, str(n) if str(w[2]) != "" else "", str(w[3]) if n == 1 else str(w[3]) + "s", str(w[4]),
				lead, float(art[0 if lead else 1]), "", room if lead or not wide else (room - UiKit.Space.PAD) / 2.0)
		var key := "Honour_" + str(w[0]).replace(" (joint)", "").replace(" ", "")
		b.name = key if not v.has_node(key) else "%s_%d" % [key, v.get_child_count()]  # a joint medallist
		(v if lead else grid).add_child(b)
	v.add_child(grid)
	return v


## A trophy card at least this wide (at the standard text size) has his count in a column of
## its own; in a narrower one it stands on his club's line, and his name has the whole width.
const FIGURE_BESIDE := 460.0


## One honour: its trophy at `side` px, what it is, its winner with his guernsey and club,
## his `figure` over its `unit` ("": none is shown) and what is said of him (`said`), on a
## card `room` px wide. A large trophy's words are a size up, and his name is as large as two
## lines have room for; where even the smallest has none beside his figure, the figure goes
## under him. On a wide card the figure stands right after his words, on a wide screen the whole of
## a leading card in its middle. A tap opens his profile; a coach (no id, his `r` gives his name) has none.
static func _honour(host: Control, award: String, r: Dictionary, figure: String, unit: String, art: String, lead: bool,
		side: float, said: String, room: float) -> Button:
	var id := str(r.get("id", ""))
	var club := str(r.get("club", ""))
	var known := GameDB.clubs.has(club)
	# What it is, his name, his club and its guernsey.
	var fs: Array = [UiKit.NAME, UiKit.TITLE, UiKit.SECONDARY, 36.0] if lead else [UiKit.BODY, UiKit.SECTION_HEAD, UiKit.SECONDARY, 24.0]
	var wide := bool(host.call("wide"))
	if wide and side >= float(WIDE_ART[0 if lead else 1]) * 0.8:
		fs = [UiKit.SECTION_HEAD, UiKit.HEADING_MAX, UiKit.NAME, 44.0] if lead else [UiKit.NAME, UiKit.TITLE, UiKit.BODY, 30.0]
	var b := UiParts.RowButton.new()
	b.dress(UiKit.club_ink(club) if known else UiKit.LINE, UiKit.AUTO_COLOUR, UiKit.Space.PAD)
	UiKit.feel(b, "soft")
	var narrow := room < FIGURE_BESIDE * UiKit.text_scale
	var gap := UiKit.Space.PAD if narrow else UiKit.Space.BROAD
	b.row.add_theme_constant_override("separation", gap)
	var stand := CenterContainer.new()
	stand.custom_minimum_size.x = side
	var pictured := art != "" and HonoursArt.has_art(art)
	if pictured:
		stand.add_child(_art(art, side, club))
	elif known:
		# An honour with no picture stands behind its winner's guernsey.
		stand.add_child(StatsSide.guernsey(club, int(_find(id).get("num", 0)), side))
	b.row.add_child(stand)
	var words := UiKit.vbox(UiKit.Space.SLIM)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.row.add_child(words)
	var what := UiKit.lbl(award, int(fs[0]), UiKit.HEAD, true)
	what.name = "Award"
	words.add_child(what)
	var name := GameState.award_name(r) if id != "" else str(r.get("name", ""))
	var left := room - StatsSide.EDGE - 2.0 * UiKit.Space.PAD - side - gap
	# "intercept marks": two short lines under the number, no wider than they need.
	var unit_w := StatsSide.two_lines(unit, UiKit.SECONDARY) + UiKit.Space.TIGHT
	var figure_w := maxf(unit_w, StatsSide.figure_wide(figure, UiKit.HERO if lead else UiKit.RATING)) + gap
	var under := figure != "" and ((lead and narrow) or StatsSide.two_lines(name, UiKit.NAME) > left - figure_w)
	if figure != "" and not under:
		left -= figure_w
	var size := int(fs[1])
	for smaller in [UiKit.TITLE, UiKit.SECTION_HEAD, UiKit.NAME]:
		if StatsSide.two_lines(name, size) > left:
			size = mini(size, int(smaller))
	words.add_child(UiKit.name_label(name, size, UiKit.TEXT, true))
	if (wide or not narrow) and figure != "" and not under:
		var his_w := StatsSide.wide(name, size)
		words.size_flags_horizontal = Control.SIZE_FILL
		words.custom_minimum_size.x = minf(left, ceilf(maxf(StatsSide.wide(award, int(fs[0])),
				his_w if his_w <= left else StatsSide.two_lines(name, size))) + 2.0)
		if lead and wide:
			b.row.alignment = BoxContainer.ALIGNMENT_CENTER
	var his := UiKit.hbox(UiKit.Space.CLOSE)
	# Where his guernsey stands for the trophy it is not drawn again.
	if known and pictured:
		var mark := StatsSide.guernsey(club, int(_find(id).get("num", 0)) if lead else 0, float(fs[3]))
		mark.name = "ClubMark"
		his.add_child(mark)
	var side_name := StatsSide.club_line(club)
	UiKit.set_font_size(side_name, int(fs[2]))
	his.add_child(side_name)
	words.add_child(his)
	if said != "":
		var how := UiKit.lbl(said, UiKit.BODY)
		how.name = "Said"
		StatsSide.keep_company(how, UiKit.BODY)
		words.add_child(how)
	if figure != "":
		var figs: BoxContainer = UiKit.hbox(UiKit.Space.CLOSE) if under else UiKit.vbox(0)
		figs.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var fig := UiKit.figure(figure, UiKit.HERO if lead and not under else UiKit.RATING)
		fig.name = "Figure"
		fig.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		figs.add_child(fig)
		var u := UiKit.line(unit, UiKit.SECONDARY, UiKit.TEXT)
		u.name = "Unit"
		figs.add_child(u)
		if not under:
			u.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			if unit.contains(" "):
				u.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				u.custom_minimum_size.x = unit_w
			b.row.add_child(figs)
		elif float(fs[3]) + StatsSide.wide(side_name.text, int(fs[2])) + StatsSide.figure_wide(figure, UiKit.RATING) \
				+ StatsSide.wide(unit, UiKit.SECONDARY) + 3.0 * UiKit.Space.CLOSE <= left:
			side_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			his.add_child(figs)
		else:
			# No room on his club's line either: the figure has the next.
			u.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			u.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			u.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			words.add_child(figs)
	for c in b.find_children("*", "Control", true, false):
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if id == "":
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.focus_mode = Control.FOCUS_NONE
	else:
		b.pressed.connect(func(): open_player(host, id))
	return b


# ---------------------------------------------------------------------------
# The All-Australian team
# ---------------------------------------------------------------------------
## The All-Australian page: the team named, or the one that would be picked today.
static func _aa_page(host: Control, won: Dictionary) -> Control:
	if not won.is_empty():
		return _aa(host, (won["aw"] as Dictionary).get("all_australian", []), true, 0)
	var season: Season = GameState.season
	var played := mini(season.round_index, season.regular_rounds())
	if played <= 0:
		return _aa(host, [], false, 1)
	var min_games := Awards.aa_min_games(played, season.regular_rounds())
	return _aa(host, Awards.projected_all_australian(GameState.season_tally, _players(), min_games), false, min_games)


## The All-Australian team on the oval: the one named at season's end, or the
## one that would be picked today.
static func _aa(host: Control, team: Array, awarded: bool, min_games: int) -> Control:
	var v := UiKit.vbox(UiKit.GAP)
	v.name = "AllAustralian"
	var head := UiKit.hbox(UiKit.Space.PAD)
	v.add_child(head)
	head.add_child(_art("all_australian", 64.0, ""))
	var words := UiKit.vbox(UiKit.Space.SLIM)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(words)
	var t := UiKit.heading("All-Australian team" if awarded else "Projected All-Australian team", UiKit.HEADING)
	t.name = "Title"
	words.add_child(t)
	var said := UiKit.lbl("Named at season's end.", UiKit.BODY)
	said.name = "AANamed"
	if not awarded:
		said.name = "AAProjected"
		said.text = "Projected: picked today, from players with %d or more %s. The real team is named at season's end." \
				% [min_games, "game" if min_games == 1 else "games"]
	StatsSide.keep_company(said, UiKit.BODY)
	words.add_child(said)
	if team.is_empty():
		var says := "Nobody has played enough games yet."
		if GameState.season.round_index <= 0:
			says += " The first team stands here after %s." % GameState.season.round_name(0)
		StatsSide.waiting(v, "No team yet", says, "AAEmpty")
		return v
	var side := {"RUCK": [], "MID": [], "WING": [], "DEF": [], "FWD": [], "BENCH": []}
	var used := {}
	var list := []
	var notes := {}
	for r in team:
		var id := str(r.get("id", ""))
		var p := _find(id)
		if p.is_empty():
			# Someone the lists no longer hold: the names, without the oval.
			return _aa_names(host, v, team)
		var slot := str(r.get("slot", "BENCH"))
		var spots: Array = AA_SPOTS.get(slot, ["BENCH"])
		var n := int(used.get(slot, 0))
		used[slot] = n + 1
		(side[str(spots[mini(n, spots.size() - 1)])] as Array).append(id)
		list.append(p)
		notes[id] = GameDB.club_short(str(r.get("club", "")))
	var wide := bool(host.call("wide"))
	var builder := TeamBuilder.new()
	builder.name = "AATeam"
	builder.field_only = true
	builder.notes = notes
	builder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	builder.setup(side, wide, list, true)
	builder.inspect.connect(func(id: String): open_player(host, id))
	_own_colours(builder, team, wide)
	fit_oval(builder, wide)
	v.add_child(builder)
	return v


## The least height the All-Australian oval keeps its cards clear of each other at: a phone's,
## and a wide screen's. It grows with the text, as the cards do.
const OVAL_LEAST := [430, 280]


## Each man of the All-Australian team on the oval under his own club's colour, its captains
## marked, and his name a size larger on a wide screen: the side is the whole league's, and
## TeamBuilder's cards are drawn for one club's.
static func _own_colours(builder: TeamBuilder, team: Array, wide: bool) -> void:
	var by := {}
	for r in team:
		by[str((r as Dictionary).get("id", ""))] = r
	for card: Button in builder.find_children("*", "Button", true, false):
		var id := str(card.get_meta("id", ""))
		if not by.has(id):
			continue
		var r: Dictionary = by[id]
		var club := str(r.get("club", ""))
		for state in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
			var face := (card.get_theme_stylebox(state) as StyleBoxFlat).duplicate() as StyleBoxFlat
			face.set_border_width_all(0)
			face.border_width_top = 3
			face.border_color = UiKit.club_ink(club)
			card.add_theme_stylebox_override(state, face)
		var fit := card.find_child("NameFit", true, false)
		var said := card.find_child("Sub_*", true, false) as Label
		if fit == null or said == null:
			continue
		var who := fit.get_child(0) as Label
		who.text += " (c)" if bool(r.get("captain", false)) else " (vc)" if bool(r.get("vice", false)) else ""
		said.add_theme_color_override("font_color", StatsSide.code_ink(club))
		var fs := UiKit.BODY if wide else UiKit.FINE
		if wide:
			UiKit.set_font_size(who, UiKit.BODY)
			UiKit.set_font_size(said, UiKit.SECONDARY)
			card.custom_minimum_size.y = maxf(card.custom_minimum_size.y,
					ceilf(UiKit.BOLD.get_height(UiKit.px(UiKit.BODY)) + UiKit.FONT.get_height(UiKit.px(UiKit.SECONDARY))) + UiKit.Space.CLOSE)
		card.set_meta("name_w", ceilf(StatsSide.wide(who.text, fs)) + UiKit.Space.LOOSE)


## Fits a side's oval to the page it is on (`wide`: a wide screen's cards).
static func fit_oval(builder: TeamBuilder, wide: bool) -> void:
	StatsSide.measured(builder, _fit_oval.bind(builder, float(UiKit.px(OVAL_LEAST[1 if wide else 0]))))


## Gives the oval the height its page has left, up to its own, so the whole side shows without
## a scroll. Where even `least` px does not fit (large text), it keeps its own height and the
## page scrolls. It has none until the page is measured, so its cards are laid out once.
static func _fit_oval(builder: Control, least: float) -> void:
	var pitch := builder.find_child("Pitch", true, false) as Control
	var page: Node = builder.get_parent()
	while page != null and not page is ScrollContainer:
		page = page.get_parent()
	if pitch == null or page == null:
		return
	var full := pitch.custom_minimum_size.y
	var sc := page as ScrollContainer
	var fit := func() -> void:
		if not is_instance_valid(pitch) or not is_instance_valid(sc):
			return
		var rest := (sc.get_child(0) as Control).get_combined_minimum_size().y - pitch.custom_minimum_size.y
		var has := floorf(sc.size.y - rest)
		pitch.custom_minimum_size.y = clampf(has, least, full) if has >= least else full
	pitch.custom_minimum_size.y = 0.0
	sc.get_v_scroll_bar().changed.connect(fit, CONNECT_DEFERRED)
	# A page no taller than the one it replaced changes nothing on the bar.
	var tree := builder.get_tree()
	var late := func() -> void:
		if pitch.custom_minimum_size.y <= 0.0:
			fit.call()
	tree.process_frame.connect(late, CONNECT_ONE_SHOT)
	builder.tree_exited.connect(func() -> void:
		if tree.process_frame.is_connected(late):
			tree.process_frame.disconnect(late)
		if is_instance_valid(sc) and sc.get_v_scroll_bar().changed.is_connected(fit):
			sc.get_v_scroll_bar().changed.disconnect(fit))


## The All-Australian team as a list of names, line by line, when it cannot be
## placed on the oval.
static func _aa_names(host: Control, v: Control, team: Array) -> Control:
	var lines := {"RUCK": "Ruck", "MID": "Midfield", "DEF": "Defence", "FWD": "Forward", "BENCH": "Interchange"}
	var last := ""
	for i in range(team.size()):
		var r: Dictionary = team[i]
		var where := str(lines.get(str(r.get("slot", "")), ""))
		if where != last:
			last = where
			v.add_child(UiKit.subhead(where))
		v.add_child(_man(host, str(r.get("id", "")), str(r.get("club", "")), "", 0.0, i % 2 == 0))
	return v


# ---------------------------------------------------------------------------
# The Rising Star
# ---------------------------------------------------------------------------
## The Rising Star nominations, newest first, down three columns on a wide screen. Rounds
## this save didn't record are said plainly, never filled in.
static func _rising(host: Control) -> Control:
	var v := UiKit.vbox(UiKit.GAP)
	v.name = "RisingStar"
	var rec: Dictionary = GameState.rising_star_noms
	var from := int(rec.get("from", 1))
	var noms: Array = (rec.get("rounds", []) as Array).duplicate()
	noms.sort_custom(func(a, b): return int(a["round"]) > int(b["round"]))
	v.add_child(_race_head("Rising Star nominations", "rising_star"))
	if noms.is_empty() and from <= 1:
		StatsSide.waiting(v, "No nominations yet", "The first nomination comes after %s." % GameState.season.round_name(0), "RisingEmpty")
		return v
	var across := clampi(int(float(host.call("content_width")) / (RISING_W * UiKit.text_scale)), 1, 3)
	var down := maxi(1, ceili(noms.size() / float(across)))
	# A wide screen's rows share the height it has.
	var tall := 0.0
	if bool(host.call("wide")):
		var room := _room(host) - RACE_ART - UiKit.Space.CLOSE - UiKit.GAP
		if from > 1:
			room -= float(UiKit.px(UiKit.BODY)) * 1.4 + UiKit.GAP
		tall = clampf(floorf(room / down), RISING_ROW[0] * UiKit.text_scale, RISING_ROW[1] * UiKit.text_scale)
	var columns := UiKit.hbox(UiKit.Space.PAD)
	columns.name = "RisingStars"
	v.add_child(columns)
	var lead_w := 0.0
	for n in noms:
		lead_w = maxf(lead_w, StatsSide.wide(GameState.season.round_name(int(n["round"]) - 1), UiKit.BODY))
	var column: VBoxContainer = null
	for i in range(noms.size()):
		if i % down == 0:
			column = UiKit.vbox(0)
			column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			columns.add_child(column)
		var n: Dictionary = noms[i]
		var b := _man(host, str(n["id"]), str(n["club"]), GameState.season.round_name(int(n["round"]) - 1), lead_w,
				(i % down) % 2 == 0, tall)
		b.name = "RisingStar_%d" % int(n["round"])
		column.add_child(b)
	# A short last column keeps its place.
	while columns.get_child_count() < across and not noms.is_empty():
		var rest := UiKit.vbox(0)
		rest.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		columns.add_child(rest)
	if from > 1:
		var gap := UiKit.lbl("Round 1's nomination wasn't recorded in this save." if from == 2
				else "Nominations from Rounds 1 to %d weren't recorded in this save." % mini(from - 1, GameState.season.regular_rounds()), UiKit.BODY)
		gap.name = "RisingStarUnrecorded"
		v.add_child(gap)
	return v


## A man on a list with nothing counted: what he is there for (`lead`, a round), his
## guernsey, his name and his club. A row given the height (`tall`) has his number on a
## larger guernsey and his club under his name. A tap opens his profile.
static func _man(host: Control, id: String, club: String, lead: String, lead_w: float, band: bool, tall := 0.0) -> Button:
	var m := {"club": club, "name": GameState.award_name({"id": id}), "band": band, "place_w": lead_w}
	var roomy := tall >= 54.0 * UiKit.text_scale
	m["line" if roomy else "beside"] = StatsSide.club_line(club)
	if roomy:
		m["num"] = int(_find(id).get("num", 0))
		m["crest"] = minf(tall - UiKit.Space.PAD * 2, 44.0)
	if lead != "":
		m["lead"] = lead
	var b := StatsSide.man_row(m)
	b.least = maxf(b.least, tall / UiKit.text_scale)
	b.pressed.connect(func(): open_player(host, id))
	return b


## A player's profile and history over the hub; Back closes it first.
static func open_player(host: Control, id: String) -> void:
	var p := _find(id)
	if p.is_empty():
		return
	var sheet := PlayerSheet.open(host, p, Callable(), [])
	if host.has_method("open_sheet"):
		host.call("open_sheet", sheet)


## A player by id: on a list this season, or released since.
static func _find(id: String) -> Dictionary:
	var season: Season = GameState.season
	if season != null:
		for code in season.lists:
			for p in season.lists[code]:
				if str(p["id"]) == id:
					return p
	for p in GameState.free_agents:
		if str(p.get("id", "")) == id:
			return p
	return {}


## Every listed player by id, for position and age (Awards).
static func _players() -> Dictionary:
	var out := {}
	for code in GameState.season.lists:
		for p in GameState.season.lists[code]:
			out[str(p["id"])] = p
	return out


## The first row, or {} when there are none.
static func _first(rows: Array) -> Dictionary:
	return rows[0] if not rows.is_empty() else {}
