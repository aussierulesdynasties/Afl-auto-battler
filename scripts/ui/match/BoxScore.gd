class_name BoxScore
extends VBoxContainer
## The box score, one design for a played match wherever it opens: at the
## breaks, at full time and on Season stats > Fixture (director, 2026-10-08:
## not a table of text). Both scores; the worm - the margin across the match
## with each club's goals and behinds marked on the clock under it, or from break
## to break where the match kept no scoring shots; a quarter
## or a goal tapped says what happened; the goalkickers and the best rated,
## each a tap from his line; and, where no team stats sit beside it, the key
## team numbers head to head. Reads a match result; changes nothing.

## Head to head: [stat key, label].
const BARS := [
	["disposals", "Disposals"], ["inside50", "Inside 50s"], ["clearances", "Clearances"],
	["marks", "Marks"], ["tackles", "Tackles"], ["hitouts", "Hit-outs"],
]
## How many best-rated players each side lists after its goalkickers (2 when compact).
const MOST_INVOLVED := 3
## How many goalkickers each side lists (3 when compact).
const KICKERS := 6
## The box score reads in a column about this wide on a big screen; the two clubs'
## players sit side by side in it (director, 2026-10-14: a figure far from its
## name "divorces the number from the source").
const READ_W := 900.0

## The match result being shown.
var _res: Dictionary
## True when the match is still being played (a break), so only the quarters played so far count.
var _live := false
## True to add the head-to-head team numbers under the players.
var _bars := false
## The home and away club codes.
var _codes := ["", ""]
## The match's scores in order, as scoring() lists them.
var _scores: Array = []       # [{q, min, side, goal, id, name, set}] in match order
## How many quarters the worm and the quarter strip cover.
var _periods := 4
## What is picked: a quarter or a score.
var _pick := {}               # {"q": n} or {"i": event index}; empty = nothing picked
## The worm chart, or null for a match that kept neither its scoring shots nor its quarters.
var _worm: Control
## The line under the strip that says what the picked quarter or score was.
var _says: Label
## The players' section.
var _players: VBoxContainer
## The column every part of the box score sits in.
var _col: VBoxContainer
## A PC page that also holds the team numbers: everything a little tighter, the two
## clubs' players side by side, so the score and the team numbers fit one screen.
var compact := false
## False where the scoreboard is in view beside this page: the score is said once.
var show_score := true


## `live`: at a break, the quarters played so far. `bars`: the team numbers
## head to head, for a sheet with no team stats of its own.
func setup(res: Dictionary, live := false, bars := false) -> BoxScore:
	_res = res
	_live = live
	_bars = bars
	name = "BoxScore"
	add_theme_constant_override("separation", UiKit.GAP)
	_codes = [str(res.get("home", "")), str(res.get("away", ""))]
	_scores = scoring(res)
	var qg: Array = res.get("q_goals", [])
	_periods = qg.size() if not live else mini(qg.size(), maxi(1, (res.get("quarter_teams", []) as Array).size()))
	if is_inside_tree():
		_build()
	return self


## Builds the box score on entering the tree, when it has a result and is still empty.
func _ready() -> void:
	if not _res.is_empty() and get_child_count() == 0:
		_build()


## Every goal and behind in the order kicked, from the match's own record:
## the result's compact scoring log (kept in a saved season), else its
## events (a match just played). [] when neither was kept.
static func scoring(res: Dictionary) -> Array:
	var out := []
	var names := {}
	for side_roster in res.get("roster", []):
		for p in side_roster:
			names[str(p.get("id", ""))] = str(p.get("name", ""))
	if res.has("scoring"):
		for s in res["scoring"]:
			var id := str(s[4])
			out.append({"q": int(s[0]), "min": int(s[1]), "side": int(s[2]), "goal": int(s[3]) == 1,
					"id": id, "name": GameDB.player_display_name_by_id(id, str(names.get(id, "Player"))),
					"set": int(s[5]) == 1})
		return out
	for e in res.get("events", []):
		var kind := str(e.get("kind", ""))
		if kind != "goal" and kind != "behind":
			continue
		out.append({"q": int(e.get("q", 1)), "min": int(e.get("min", 0)), "side": int(e.get("side", 0)),
				"goal": kind == "goal", "id": str(e.get("player_id", "")), "name": str(e.get("name", "")),
				"set": bool(e.get("setshot", false)) or bool(e.get("set", false))})
	return out


## Builds the whole box score: the scores, the worm, the quarter strip, the line under it, the players and (with
## bars on) the head to head and every player's numbers.
func _build() -> void:
	UiKit.clear(self)
	_col = UiKit.vbox(UiKit.GAP)
	_col.name = "BoxColumn"
	if compact:
		add_child(_col)
	else:
		add_child(UiKit.reading_column(_col, READ_W))
	# A PC page writes each club's name and points at the head of its row of quarters; a page of its own gives
	# the score a line a club over the worm.
	var joined := compact and show_score
	if show_score and not joined:
		_col.add_child(_header())
	if joined:
		_col.add_child(_quarter_strip(true))
	_worm = null
	if not _scores.is_empty() or not (_res.get("q_goals", []) as Array).is_empty():
		_worm = Worm.new()
		_worm.name = "Worm"
		_worm.call("setup", self)
		_col.add_child(_worm)
	if not joined:
		_col.add_child(_quarter_strip(false))
	_says = UiKit.lbl("", UiKit.SECONDARY, UiKit.MUTED)
	_says.name = "WormSays"
	_says.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_col.add_child(_says)
	_say()
	_players = UiKit.vbox(UiKit.Space.PAD)
	_players.name = "BoxPlayers"
	_col.add_child(_players)
	_fill_players()
	if _bars:
		var team: Array = _res.get("team", [])
		if team.size() == 2 and not (team[0] as Dictionary).is_empty():
			_col.add_child(UiKit.section("Head to head"))
			_col.add_child(_head_to_head(team))
		if not (_res.get("players", {}) as Dictionary).is_empty():
			_col.add_child(UiKit.section("Player stats"))
			_col.add_child(PlayerStatsTable.new().setup(_res, 0,
					ScreenLayout.wide_view(UiKit.view_width(self), 0.0, READ_W, false)))


## The two clubs' inks, told apart when they look alike.
func _inks() -> Array:
	# Both clubs on one screen: the second gets its other ink when the two look alike.
	return UiKit.club_ink_pair(_codes[0], _codes[1])


## The score, a line a side: the guernsey, the club's name and its points in its ink, its goals and
## behinds after them.
func _header() -> Control:
	var v := UiKit.vbox(UiKit.Space.TIGHT)
	v.name = "BoxHeader"
	var names := 0.0
	for code in _codes:
		names = maxf(names, UiKit.DISPLAY.get_string_size(GameDB.club_short(code), HORIZONTAL_ALIGNMENT_LEFT, -1,
				UiKit.px(UiKit.SECTION_HEAD)).x)
	for side in [0, 1]:
		var h := UiKit.hbox(UiKit.Space.ROOM)
		h.name = "BoxHeader_%d" % side
		h.add_child(UiKit.club_marker(_codes[side], 30.0))
		var nm := UiKit.figure(GameDB.club_short(_codes[side]), UiKit.SECTION_HEAD, UiKit.club_name_colour(_inks()[side]))
		nm.custom_minimum_size.x = ceilf(names) + 1.0
		nm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		h.add_child(nm)
		h.add_child(_points(side, UiKit.RATING))
		var gb := UiKit.figure("%d.%d" % [int(_res["goals"][side]), int(_res["behinds"][side])], UiKit.HEADING)
		gb.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		h.add_child(gb)
		v.add_child(h)
	return v


## A side's points at `fs`, in its club's ink, the same ink as the name beside it, for both clubs (director A1,
## 2026-10-14): the guernsey colour for a club like Melbourne is white. Room for three figures.
func _points(side: int, fs: int) -> Label:
	var fig := UiKit.figure(str(int(_res["goals"][side]) * 6 + int(_res["behinds"][side])), fs, _inks()[side])
	fig.name = "BoxScore_%d" % side
	fig.custom_minimum_size.x = UiKit.DISPLAY.get_string_size("000", HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(fs)).x
	fig.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return fig


## The head of the quarter table's rows: each club's guernsey, or with the score (`joined`) its guernsey, its name
## and its points.
func _strip_heads(joined: bool, row_h: float) -> Control:
	var heads := UiKit.vbox(0)
	heads.name = "BoxHeader" if joined else "StripClubs"
	heads.alignment = BoxContainer.ALIGNMENT_CENTER
	heads.add_child(_strip_cell("", false, CELL_H))
	for side in [0, 1]:
		var h := UiKit.hbox(UiKit.GAP)
		h.custom_minimum_size = Vector2(30, row_h * UiKit.text_scale)
		h.alignment = BoxContainer.ALIGNMENT_BEGIN if joined else BoxContainer.ALIGNMENT_CENTER
		var kit := UiKit.club_marker(_codes[side], 26.0 if joined else 22.0)
		kit.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(kit)
		if joined:
			h.name = "BoxHeader_%d" % side
			# Without the room for its name a club has its letters, or else its guernsey and its ink.
			var nm := UiKit.fit_line(PackedStringArray([GameDB.club_short(_codes[side]), _codes[side], ""]), UiKit.HEADING,
					UiKit.club_name_colour(_inks()[side]), true)
			nm.name = "StripClub"
			nm.size_flags_horizontal = Control.SIZE_FILL
			nm.add_theme_font_override("font", UiKit.DISPLAY)
			UiKit.shade(nm, UiKit.HEADING)
			h.add_child(nm)
			h.add_child(_points(side, UiKit.TITLE))
		heads.add_child(h)
	return heads


## A club's points stand right beside its name (director, 2026-10-14): both get the room the longer name
## needs, or both only their letters' where the quarters, each at least `least` px wide, leave less.
func _fit_heads(strip: Control, heads: Control, least: float) -> void:
	var clubs: Array = heads.find_children("StripClub", "Label", true, false)
	var beside := 0.0
	for nm: Control in clubs:
		beside = maxf(beside, nm.get_parent_control().get_combined_minimum_size().x - nm.custom_minimum_size.x)
	var room := strip.size.x - beside - maxi(4, _periods) * (least + UiKit.Space.TIGHT)
	var names := _head_wide(_codes.map(GameDB.club_short))
	for nm: Control in clubs:
		nm.custom_minimum_size.x = names if names <= room else clampf(room, 0.0, _head_wide(_codes))


## The widest of `words` at the head of the strip's rows.
static func _head_wide(words: Array) -> float:
	var w := 0.0
	for word: String in words:
		w = maxf(w, UiKit.DISPLAY.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(UiKit.HEADING)).x)
	return ceilf(w) + 1.0


## The quarter-by-quarter scoreboard, the AFL way: each club's goals and
## behinds at every break, running. Each quarter's column is one button;
## tapping it says that quarter's scores and goalkickers, again clears it. Its four columns
## stand from the first bounce, those still to come as plain words with a dash a side, no box. `joined`: the score at the head of
## each row.
func _quarter_strip(joined: bool) -> Control:
	var h := UiKit.hbox(UiKit.Space.TIGHT)
	h.name = "QuarterStrip"
	var row_h := JOINED_H if joined else CELL_H
	var tall := (CELL_H + row_h * 2.0) * UiKit.text_scale + UiKit.GAP
	var heads := _strip_heads(joined, row_h)
	h.add_child(heads)
	var said := _by_quarter()
	var least := 0.0
	for quarter: PackedStringArray in said:
		for score in quarter:
			least = maxf(least, UiKit.DISPLAY.get_string_size(score, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(UiKit.HEADING)).x)
	least += 2.0 * UiKit.Space.SLIM
	if joined:
		h.resized.connect(_fit_heads.bind(h, heads, least))
	for i in range(maxi(4, _periods)):
		var col := UiKit.vbox(0)
		col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var name_l := _strip_cell(_period(i), false, CELL_H)
		col.add_child(name_l)
		if i >= _periods:
			# Still to be played: its place on the board, and nothing to press.
			name_l.add_theme_color_override("font_color", UiKit.FAINT)
			for side in [0, 1]:
				var dash := _strip_cell("-", false, row_h)
				dash.add_theme_color_override("font_color", UiKit.FAINT)
				col.add_child(dash)
			var blank := Control.new()
			blank.name = "QuarterToCome_%d" % (i + 1)
			blank.mouse_filter = Control.MOUSE_FILTER_IGNORE
			blank.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			blank.custom_minimum_size = Vector2(least, tall)
			blank.add_child(col)
			h.add_child(blank)
			continue
		var pts := [_points_in(said[i][0]), _points_in(said[i][1])]
		var b := Button.new()
		b.name = "BoxQuarter_%d" % (i + 1)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(least, tall)
		UiKit.set_selected(b, int(_pick.get("q", 0)) == i + 1)
		UiKit.feel(b, "tick")
		for side in [0, 1]:
			# The side ahead at the break at full strength, as a scoreboard would.
			col.add_child(_strip_cell(said[i][side], int(pts[side]) >= int(pts[1 - side]), row_h))
		b.add_child(col)
		var q := i + 1
		b.pressed.connect(func(): pick_quarter(q))
		h.add_child(b)
	return h


## Each club's goals and behinds at every break played, running ("12.10"): [home, away] a quarter.
func _by_quarter() -> Array:
	var out := []
	var g := [0, 0]
	var bh := [0, 0]
	var qg: Array = _res.get("q_goals", [])
	var qb: Array = _res.get("q_behinds", [])
	for i in range(_periods):
		for side in [0, 1]:
			g[side] += int(qg[i][side])
			bh[side] += int(qb[i][side])
		out.append(PackedStringArray(["%d.%d" % [int(g[0]), int(bh[0])], "%d.%d" % [int(g[1]), int(bh[1])]]))
	return out


## The points in a score of goals and behinds ("12.10" is 82).
static func _points_in(score: String) -> int:
	return int(score.get_slice(".", 0)) * 6 + int(score.get_slice(".", 1))


## The height of one cell in the quarter strip, and of a club's row where its score stands at the head of it.
const CELL_H := 24.0
const JOINED_H := 30.0


## One centred quarter-strip label that takes no taps: a score (with a ".") in the scoreboard's
## face, bright when that side is `ahead`; a quarter's name small.
func _strip_cell(text: String, ahead: bool, tall: float) -> Label:
	var score := text.contains(".")
	var l := UiKit.figure(text, UiKit.HEADING, UiKit.TEXT if ahead else UiKit.MUTED) if score \
			else UiKit.line(text, UiKit.SECONDARY, UiKit.MUTED)
	l.custom_minimum_size.y = tall * UiKit.text_scale
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Picks quarter q, or unpicks it when it is already picked.
func pick_quarter(q: int) -> void:
	_pick = {} if int(_pick.get("q", 0)) == q else {"q": q}
	_refresh()


## Picks score i (its index in the match's scores), or unpicks it when it is already picked.
func pick_score(i: int) -> void:
	_pick = {} if int(_pick.get("i", -1)) == i else {"i": i}
	_refresh()


## Shows the pick: marks the picked quarter's button, redraws the worm and rewrites the line under it.
func _refresh() -> void:
	var strip := find_child("QuarterStrip", true, false)
	if strip != null:
		for b in strip.get_children():
			if b is Button:
				UiKit.set_selected(b, str(b.name) == "BoxQuarter_%d" % int(_pick.get("q", 0)))
	if _worm != null:
		_worm.queue_redraw()
	_say()


## What the pick says, in a commentator's words.
func _say() -> void:
	if _pick.has("i"):
		var s: Dictionary = _scores[int(_pick["i"])]
		var run := _running(int(_pick["i"]))
		var lead := int(run[0]) - int(run[1])
		var where := "Scores level" if lead == 0 \
				else "%s lead by %d" % [GameDB.club_short(_codes[0 if lead > 0 else 1]), absi(lead)]
		_says.text = "%s, %s: %s %s%s. %s." % [_period(int(s["q"]) - 1), _minute_words(s),
				str(s["name"]), "goal" if bool(s["goal"]) else "behind",
				" from a set shot" if bool(s["set"]) else "", where]
		_says.add_theme_color_override("font_color", UiKit.TEXT)
	elif _pick.has("q"):
		var q := int(_pick["q"])
		var qg: Array = _res["q_goals"]
		var qb: Array = _res["q_behinds"]
		var bits: PackedStringArray = []
		for side in [0, 1]:
			bits.append("%s %d.%d" % [GameDB.club_short(_codes[side]), int(qg[q - 1][side]), int(qb[q - 1][side])])
		var kick := {}
		for s in _scores:
			if int(s["q"]) == q and bool(s["goal"]):
				kick[str(s["name"])] = int(kick.get(str(s["name"]), 0)) + 1
		var who: PackedStringArray = []
		for n in kick:
			who.append(n if int(kick[n]) == 1 else "%s %d" % [n, int(kick[n])])
		_says.text = "%s: %s. %s" % [_period(q - 1), ", ".join(bits),
				("Goals: %s." % ", ".join(who)) if not who.is_empty() else "No goals."]
		_says.add_theme_color_override("font_color", UiKit.TEXT)
	else:
		_says.text = "Tap a quarter, or a goal under the worm." if not _scores.is_empty() else ""
		_says.add_theme_color_override("font_color", UiKit.MUTED)


## When score s came, in words: "N minutes in" to its quarter on the era's clock, or "extra time" past the
## fourth.
func _minute_words(s: Dictionary) -> String:
	var into := int(s["min"]) - (int(s["q"]) - 1) * 30
	into = maxi(1, EraFootball.clock_minutes(into, GameState.season_year))
	return "%d minute%s in" % [into, "" if into == 1 else "s"] if int(s["q"]) <= 4 else "extra time"


## The score after the `i`th scoring shot.
func _running(i: int) -> Array:
	var run := [0, 0]
	for j in range(i + 1):
		var s: Dictionary = _scores[j]
		run[int(s["side"])] += 6 if bool(s["goal"]) else 1
	return run


## A period's short name: "Q1" to "Q4", then "ET".
func _period(i: int) -> String:
	return "ET" if i >= 4 else "Q%d" % (i + 1)


# ---------------------------------------------------------------------------
# Players: the goalkickers, then the best rated; a tap opens his profile
# ---------------------------------------------------------------------------
## Fills the players' section: for each side its goalkickers (goals, then fewest behinds), then its best by
## match rating who did not kick a goal. Side by side where the view has the width for two names abreast,
## otherwise one above the other. Every bar is a share of the most anybody kicked, or of the best rating.
func _fill_players() -> void:
	UiKit.clear(_players)
	var players: Dictionary = _res.get("players", {})
	if players.is_empty():
		return
	var wide := UiKit.view_width(self) >= 760.0
	if compact:
		# Half of a PC page's column holds a long surname whole, but not at a larger text size on a small window.
		wide = UiKit.view_width(self) / UiKit.text_scale >= 860.0
	var cols := UiKit.hbox(UiKit.Space.WIDE)
	cols.name = "BoxPlayerColumns"
	var top := 1.0
	for id in players:
		top = maxf(top, MatchNotes.rating(players[id]))
	for side in [0, 1]:
		var rated := MatchNotes.rated_players(_res, side).filter(func(r): return not (r["stats"] as Dictionary).is_empty())
		var col := UiKit.vbox(UiKit.Space.TIGHT)
		col.name = "BoxPlayers_%d" % side
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		# Its first heading needs no rule: the club's own line opens the column.
		var head := UiKit.club_heading(_codes[side], null, UiKit.NAME, 24.0, _inks()[side], false, false)
		var club := UiKit.fit_line(PackedStringArray([GameDB.club_name(_codes[side]), GameDB.club_short(_codes[side])]),
				UiKit.NAME, UiKit.club_name_colour(_inks()[side]), true)
		club.name = "ClubName"
		head.add_child(club)
		col.add_child(head)
		col.add_child(UiKit.subhead("Goalkickers"))
		var kickers := rated.filter(func(r): return int(r["stats"].get("goals", 0.0)) > 0)
		kickers.sort_custom(func(a, b):
			var x: Dictionary = a["stats"]
			var y: Dictionary = b["stats"]
			if int(x["goals"]) != int(y["goals"]):
				return int(x["goals"]) > int(y["goals"])
			return int(x.get("behinds", 0.0)) < int(y.get("behinds", 0.0)))
		var shown := {}
		for r in kickers.slice(0, 3 if compact else KICKERS):
			var st: Dictionary = r["stats"]
			col.add_child(_player_row(r, "%d.%d" % [int(st["goals"]), int(st.get("behinds", 0.0))],
					-1.0, _inks()[side]))
			shown[str(r["id"])] = true
		if kickers.is_empty():
			col.add_child(UiKit.lbl("No goals yet." if _live else "No goalkickers.", UiKit.SECONDARY, UiKit.MUTED))
		# The best of the rest by match rating (director, 2026-10-08), the
		# same figure as the player stats' Rating column.
		var rest := rated.filter(func(r): return not shown.has(str(r["id"])))
		if not rest.is_empty():
			col.add_child(UiKit.spacer(UiKit.Space.HAIR))
			col.add_child(UiKit.subhead("Best by rating"))
		for r in rest.slice(0, 2 if compact else MOST_INVOLVED):
			col.add_child(_player_row(r, MatchNotes.rating_text(r["rating"]), float(r["rating"]) / top, _inks()[side]))
		if wide:
			cols.add_child(col)
		else:
			_players.add_child(col)
	if wide:
		_players.add_child(cols)


## A player as a row that opens his profile: his number and name in his club's ink, the rest of what he
## did under it, then `figure` after a bar as long as its `share` of the best on the ground (none under 0:
## a goalkicker's figure says it all). A PC page's
## row is one low line, the bar along its foot; on a phone at the largest text the bar runs under the
## words too, so his surname has the room it needs.
func _player_row(r: Dictionary, figure: String, share: float, ink: Color) -> Control:
	var id := str(r["id"])
	var b := UiParts.RowButton.new()
	b.name = "BoxPlayer_" + id
	b.least = 34.0 if compact else 50.0
	b.dress(Color.TRANSPARENT, UiKit.AUTO_COLOUR, UiKit.Space.CLOSE)
	b.inset(UiKit.Space.TIGHT, UiKit.GAP, UiKit.Space.TIGHT)
	b.row.add_theme_constant_override("separation", UiKit.Space.CLOSE if compact else UiKit.GAP)
	b.row.add_child(UiParts.guernsey(int(r.get("num", 0)), UiKit.readable_ink(ink, UiKit.PANEL_ALT),
			UiKit.NAME if compact else UiKit.HEADING))
	var words := UiKit.vbox(0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# His name in his club's ink, both clubs alike (director A1, 2026-10-14).
	var who := UiKit.person_line(str(r["name"]), UiKit.SECONDARY if compact else UiKit.BODY, UiKit.club_name_colour(ink))
	who.name = "BoxPlayerName_" + id
	words.add_child(who)
	b.row.add_child(words)
	var bar := UiKit.meter(share, ink, 5.0 if compact else 8.0)
	bar.name = "BoxPlayerBar"
	var fig := UiKit.figure(figure, UiKit.NAME if compact else UiKit.SECTION_HEAD)
	fig.name = "BoxPlayerFigure_" + id
	fig.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	fig.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if compact:
		words.add_child(bar)
	else:
		var did := UiKit.facts_line(MatchNotes.other_deeds(r["stats"], 3), UiKit.SECONDARY, UiKit.TEXT)
		did.name = "BoxPlayerDid"
		words.add_child(did)
		if UiParts.one_column():
			words.add_child(bar)
		else:
			bar.size_flags_horizontal = Control.SIZE_SHRINK_END
			bar.custom_minimum_size.x = 48.0 if UiKit.view_width(self) < 380.0 else 72.0
			b.row.add_child(bar)
		fig.custom_minimum_size.x = float(UiKit.px(38))
	if share < 0.0:
		bar.free()
	b.row.add_child(fig)
	for n in b.find_children("*", "Control", true, false):
		(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.pressed.connect(func(): NameLink.open(b, id))
	UiKit.feel(b, "soft")
	return b


## "disposals" -> "disposal", "inside 50s" -> "inside 50", "don't argues" ->
## "don't argue".
static func _one(words: String) -> String:
	return words.trim_suffix("s") if words.ends_with("s") else words


# ---------------------------------------------------------------------------
# Head to head
# ---------------------------------------------------------------------------
## The key team numbers head to head: each BARS stat both clubs have, as a duel under the two names.
func _head_to_head(team: Array) -> Control:
	var v := UiKit.vbox(UiKit.GAP)
	v.name = "HeadToHead"
	v.add_child(MatchStatsView.duel_names(_codes[0], _codes[1], _inks()))
	for row in BARS:
		var key := str(row[0])
		if not (team[0] as Dictionary).has(key):
			continue
		var a := int(round(float(team[0].get(key, 0.0))))
		var b := int(round(float(team[1].get(key, 0.0))))
		v.add_child(MatchStatsView.duel("H2H_" + key, str(row[1]), str(a), str(b), a, b, _inks(), true))
	return v


# ---------------------------------------------------------------------------
# The worm
# ---------------------------------------------------------------------------
## The margin across the match (home above the line, away below), the
## quarter breaks, and under it each club's goals (ticks) and behinds (dots)
## on the same clock. A tap on a mark picks that score; anywhere else on the
## chart picks the quarter.
class Worm extends Control:
	## The margin chart's height (76 when compact).
	var CHART_H := 112.0
	## The height of each club's lane of marks under the chart.
	const LANE_H := 18.0
	## The padding round the chart.
	const PAD := 6.0
	## A quarter's length in match minutes.
	const QUARTER := 30.0
	## The box score this worm belongs to.
	var _box: BoxScore
	## The height of the two lanes of marks together.
	var _lanes := 2.0 * LANE_H
	# Emulated touch/mouse deliver one tap twice in a frame; take it once.
	## The process frame of the last tap taken.
	var _tap_frame := -1

	## Ties the worm to box, sizes it and lets it take taps.
	func setup(box: BoxScore) -> void:
		_box = box
		if box.compact:
			CHART_H = 68.0
		elif not box.show_score and box._periods >= 4:
			# A phone's sheet with the whole match on it.
			CHART_H = 150.0
		# No lanes of marks where the match kept none.
		_lanes = 0.0 if box._scores.is_empty() else 2.0 * LANE_H
		custom_minimum_size = Vector2(0, CHART_H + _lanes + PAD * 2.0)
		mouse_filter = Control.MOUSE_FILTER_STOP

	## The minutes the chart covers: every period, or longer when a score came later.
	func _span() -> float:
		var last := float(_box._periods) * QUARTER
		for s in _box._scores:
			last = maxf(last, float(s["min"]))
		return maxf(QUARTER, last)

	## The x of a match minute.
	func _x(minute: float) -> float:
		return PAD + (size.x - 2.0 * PAD) * clampf(minute / _span(), 0.0, 1.0)

	## The margin the chart's top and bottom stand for: the biggest lead in the match (at least 12 points), plus 15%.
	func _reach() -> float:
		var most := 12.0
		var run := [0, 0]
		for s in _box._scores:
			run[int(s["side"])] += 6 if bool(s["goal"]) else 1
			most = maxf(most, absf(float(run[0] - run[1])))
		if _box._scores.is_empty():
			for m in _breaks():
				most = maxf(most, absf(float(m)))
		return most * 1.15

	## The home side's margin at the start and at each break: what the line runs through where the match
	## kept no scoring shot.
	func _breaks() -> Array:
		var out := [0]
		var qg: Array = _box._res.get("q_goals", [])
		var qb: Array = _box._res.get("q_behinds", [])
		for i in range(mini(_box._periods, mini(qg.size(), qb.size()))):
			out.append(int(out[-1]) + (int(qg[i][0]) - int(qg[i][1])) * 6 + int(qb[i][0]) - int(qb[i][1]))
		return out

	## The line from one break's margin to the next, in the ink of whoever leads, the ground between it
	## and level painted in the same ink, thinner.
	func _from_breaks(col: Array) -> void:
		var at := _breaks()
		var mid := _y(0.0)
		for i in range(1, at.size()):
			var a := float(at[i - 1])
			var b := float(at[i])
			# Where the lead changes hands inside the quarter the line changes ink.
			var cuts := [0.0, 1.0] if a * b >= 0.0 else [0.0, a / (a - b), 1.0]
			for k in range(1, cuts.size()):
				var p0 := Vector2(_x((i - 1 + float(cuts[k - 1])) * QUARTER), _y(lerpf(a, b, float(cuts[k - 1]))))
				var p1 := Vector2(_x((i - 1 + float(cuts[k])) * QUARTER), _y(lerpf(a, b, float(cuts[k]))))
				var lead := lerpf(a, b, (float(cuts[k - 1]) + float(cuts[k])) / 2.0)
				var c: Color = UiKit.MUTED if is_zero_approx(lead) else (col[0] if lead > 0.0 else col[1])
				if not is_zero_approx(lead):
					var ground := PackedVector2Array([p0, p1])
					for foot in [Vector2(p1.x, mid), Vector2(p0.x, mid)]:
						if not foot.is_equal_approx(p1) and not foot.is_equal_approx(p0):
							ground.append(foot)
					if ground.size() > 2:
						draw_colored_polygon(ground, UiKit.row_wash(c, 0.3))
				draw_line(p0, p1, c, 2.0, true)

	## The y of a margin: the home lead up, the away lead down.
	func _y(margin: float) -> float:
		var mid := PAD + CHART_H / 2.0
		return mid - (CHART_H / 2.0 - 4.0) * clampf(margin / _reach(), -1.0, 1.0)

	## The middle y of a side's lane of marks.
	func _lane_y(side: int) -> float:
		return PAD + CHART_H + LANE_H * (float(side) + 0.5)

	## Draws the worm: the picked quarter shaded, the quarter lines, the level line, the margin stepping at each
	## score in the leader's colour, then each score's mark in its lane (a goal a tick, a behind a dot) with the
	## picked one ringed.
	func _draw() -> void:
		var top := PAD
		var bottom := PAD + CHART_H
		var q_pick := int(_box._pick.get("q", 0))
		var periods := maxi(1, int(ceil(_span() / QUARTER)))
		if q_pick > 0:
			var x0 := _x(float(q_pick - 1) * QUARTER)
			var x1 := _x(float(q_pick) * QUARTER)
			draw_rect(Rect2(x0, top, x1 - x0, CHART_H + _lanes), UiKit.PANEL_ALT)
		for i in range(1, periods):
			var x := _x(float(i) * QUARTER)
			draw_line(Vector2(x, top), Vector2(x, bottom + _lanes), UiKit.LINE, 1.0)
		var mid := _y(0.0)
		draw_line(Vector2(PAD, mid), Vector2(size.x - PAD, mid), UiKit.LINE, 1.0)
		if _box._scores.is_empty():
			_from_breaks(_box._inks())
			_sides(top, bottom, _box._inks())
			return
		for side in [0, 1]:
			draw_line(Vector2(PAD, _lane_y(side) + LANE_H / 2.0), Vector2(size.x - PAD, _lane_y(side) + LANE_H / 2.0),
					Color(UiKit.LINE, 0.5), 1.0)
		# The margin, scoring shot by scoring shot, coloured by who leads.
		var col := _box._inks()
		var prev := Vector2(_x(0.0), mid)
		var margin := 0
		for s in _box._scores:
			var at := Vector2(_x(float(s["min"])), _y(float(margin)))
			_seg(prev, at, margin, col)
			margin += (6 if bool(s["goal"]) else 1) * (1 if int(s["side"]) == 0 else -1)
			var to := Vector2(at.x, _y(float(margin)))
			_seg(at, to, margin, col)
			prev = to
		_seg(prev, Vector2(_x(_span()), prev.y), margin, col)
		_sides(top, bottom, col)
		# The marks: goals as ticks, behinds as dots, the picked one ringed.
		var pick := int(_box._pick.get("i", -1))
		for i in range(_box._scores.size()):
			var s: Dictionary = _box._scores[i]
			var side := int(s["side"])
			var c: Color = col[side]
			var p := Vector2(_x(float(s["min"])), _lane_y(side))
			if bool(s["goal"]):
				draw_line(p - Vector2(0, 6), p + Vector2(0, 6), c, 3.0)
			else:
				draw_circle(p, 2.0, Color(c, 0.75))
			if i == pick:
				draw_arc(p, 9.0, 0.0, TAU, 24, UiKit.TEXT, 1.5)
				draw_line(Vector2(p.x, top), Vector2(p.x, bottom), Color(UiKit.TEXT, 0.35), 1.0)

	## One piece of the margin line, in the colour of the club ahead (muted when level), the ground
	## between it and level painted in the same colour, thinner.
	func _seg(a: Vector2, b: Vector2, margin: int, col: Array) -> void:
		var c: Color = UiKit.MUTED if margin == 0 else (col[0] if margin > 0 else col[1])
		if margin != 0 and b.x > a.x:
			var mid := _y(0.0)
			draw_rect(Rect2(a.x, minf(a.y, mid), b.x - a.x, absf(a.y - mid)), UiKit.row_wash(c, 0.3))
		draw_line(a, b, c, 2.0, true)

	## Whose half is whose, written in the chart's two left corners in each club's ink, on a dark edge
	## that keeps the words clear of a line running behind them.
	func _sides(top: float, bottom: float, col: Array) -> void:
		var fs := UiKit.px(UiKit.FINE)
		for side in [0, 1]:
			var at := Vector2(PAD, top + UiKit.FONT.get_ascent(fs)) if side == 0 \
					else Vector2(PAD, bottom - UiKit.FONT.get_descent(fs))
			var said := "%s ahead" % GameDB.club_short(_box._codes[side])
			draw_string_outline(UiKit.FONT, at, said, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 8, UiKit.BG)
			draw_string(UiKit.FONT, at, said, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiKit.club_name_colour(col[side]))

	## A tap, taken once a frame: in a lane, picks that side's nearest score within 22 px; anywhere else, the
	## quarter under it.
	func _gui_input(event: InputEvent) -> void:
		var at := Vector2.ZERO
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			at = event.position
		elif event is InputEventScreenTouch and event.pressed:
			at = event.position
		else:
			return
		accept_event()
		if _tap_frame == Engine.get_process_frames():
			return
		_tap_frame = Engine.get_process_frames()
		# Near the lanes, the closest mark on that side (a fingertip wide).
		if _lanes > 0.0 and at.y >= PAD + CHART_H - 4.0:
			var side := 0 if at.y < PAD + CHART_H + LANE_H else 1
			var best := -1
			var best_d := 22.0
			for i in range(_box._scores.size()):
				var s: Dictionary = _box._scores[i]
				if int(s["side"]) != side:
					continue
				var d := absf(_x(float(s["min"])) - at.x)
				if d < best_d:
					best_d = d
					best = i
			if best >= 0:
				_box.pick_score(best)
				return
		var q := clampi(int((at.x - PAD) / maxf(1.0, size.x - 2.0 * PAD) * _span() / QUARTER) + 1, 1, _box._periods)
		_box.pick_quarter(q)
