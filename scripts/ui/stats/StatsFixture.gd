class_name StatsFixture
extends RefCounted
## Season stats > fixture: your season as a run of rounds (who, home or away, how it
## went) over every match of the round on show, the home-and-away rounds and then the
## finals weeks. It opens on the round to play (or the last one played); a card of the
## run, the arrows and a round picker move about. A played match opens its box score,
## an upcoming one a preview (STATS patch, ROADMAP §1.11). Facts only: what the save
## kept, nothing invented.

## The finals weeks' names when the season plays the "wildcard10" finals.
const FINALS_WEEKS := ["Wildcard finals", "Qualifying and elimination finals", "Semi finals",
		"Preliminary finals", "Grand Final"]
## What the hub's always-kept scroll bar takes from a phone's content_width.
const BAR_GUTTER := 20.0
## A card of the run: the least it is wide where every round fits side by side, and
## what it is in a strip that scrolls.
const CARD_LEAST := 44.0
const CARD_W := 58.0
## From this width two matches stand side by side on a screen that isn't a wide one.
const ABREAST_W := 700.0
## From this many rows of matches a wide screen's rows share the height the page has left, up
## to what a window this tall leaves them.
const SHARE_ROWS := 4
const SHARE_VIEW := 760.0
## In a window less tall than this for its text size those rows are packed, so a round of nine
## needs no scroll.
const LOW_VIEW := 640.0
## The page on show (an index into pages()); -1 is the current round. Kept
## across a rebuild, and dropped when the season has moved on.
static var _page := -1
static var _stamp := ""


## Back to the current round (a new visit).
static func reset() -> void:
	_page = -1


## The fixture page: your run of rounds, the round on show with its status, the Sir
## Doug Nicholls Round lines when they apply, then the round's matches.
static func build(host: Control) -> Control:
	var season: Season = GameState.season
	var v := UiKit.vbox(UiKit.Space.ROOM)
	v.name = "StatsFixture"
	var pgs := pages(season)
	if pgs.is_empty():
		v.add_child(UiKit.lbl("No fixture yet.", UiKit.BODY))
		return v
	var stamp := "%d/%d/%d" % [season.round_index, int(season.finals.get("week", 0)),
			(season.finals.get("weeks", []) as Array).size()]
	if stamp != _stamp:
		_stamp = stamp
		_page = -1
	if _page < 0 or _page >= pgs.size():
		_page = current_page(pgs)
	var page: Dictionary = pgs[_page]
	var wide := bool(host.call("wide"))
	var width := float(host.call("content_width")) - (0.0 if wide else BAR_GUTTER)
	v.add_child(_run(host, pgs, width))
	var status := UiKit.lbl(_status(season, page), UiKit.BODY)
	status.name = "RoundStatus"
	var nav := _nav(host, pgs, wide)
	if wide:
		# The round, what it is, and at the far end who rests.
		var line := UiKit.hbox(UiKit.Space.SPREAD)
		status.autowrap_mode = TextServer.AUTOWRAP_OFF
		status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		line.add_child(nav)
		line.add_child(status)
		v.add_child(line)
	else:
		var head := UiKit.vbox(UiKit.Space.CLOSE)
		head.add_child(nav)
		head.add_child(status)
		v.add_child(head)
	_sir_doug(v, page)

	var matches: Array = page["matches"]
	if bool(page["finals"]) and not matches.is_empty():
		_finals(host, v, season, matches, width)
		return v
	# "Upcoming" only where played and unplayed matches share a round.
	var done_n := 0
	for m in matches:
		if not (m["res"] as Dictionary).is_empty():
			done_n += 1
	# Two across on a wide screen, and where each still has a phone's width.
	var across := 2 if wide or (width >= ABREAST_W and matches.size() > 1) else 1
	var shares := wide and ceili(float(matches.size()) / across) >= SHARE_ROWS
	var packs := shares and UiKit.view_height(host) / UiKit.text_scale < LOW_VIEW
	if packs:
		v.add_theme_constant_override("separation", UiKit.Space.CLOSE)
	# A wide screen measures every club of the season, so nothing shifts from round to round.
	var clubs: Array = season.clubs if across > 1 else []
	if across == 1:
		for m in matches:
			clubs.append_array([str(m["home"]), str(m["away"])])
	var look := _look(clubs, (width - UiKit.Space.SPREAD) / 2.0 if across > 1 else width, wide, packs)
	look["mixed"] = done_n > 0 and done_n < matches.size()
	if done_n < matches.size():
		look["places"] = _places(season)
	var list := GridContainer.new()
	list.name = "FixtureRows"
	list.columns = across
	list.add_theme_constant_override("h_separation", UiKit.Space.SPREAD)
	list.add_theme_constant_override("v_separation", UiKit.Space.THIN)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(list)
	for i in range(matches.size()):
		@warning_ignore("integer_division")
		var row := _row(host, season, matches[i], i, (i / across) % 2 == 0, look)
		if shares:
			row.size_flags_vertical = Control.SIZE_EXPAND_FILL
		list.add_child(row)
	if matches.is_empty():
		var none := UiKit.lbl("The matches are set once the earlier finals are played.", UiKit.BODY)
		none.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_child(none)
	var byes: Array = page.get("byes", [])
	if not byes.is_empty():
		v.add_child(_byes(byes))
	if shares:
		v.size_flags_vertical = Control.SIZE_EXPAND_FILL
		list.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var over := UiKit.view_height(host) - SHARE_VIEW
		if over > 0.0:
			var rest := Control.new()
			rest.custom_minimum_size.y = over
			v.add_child(rest)
	return v


## Shows a page and refreshes.
static func _go(host: Control, page: int) -> void:
	_page = page
	host.call("refresh")


# ---------------------------------------------------------------------------
# Your run of rounds
# ---------------------------------------------------------------------------
## Your season round by round, a card each: every card at once where they fit side by
## side, else a strip you slide, opened on the round on show.
static func _run(host: Control, pgs: Array, width: float) -> Control:
	var row := UiKit.hbox(UiKit.Space.THIN)
	row.name = "OurRun"
	var next := current_page(pgs)
	# The round on show, or our last one before it in a finals week we are not in.
	var near: Control = null
	for i in range(pgs.size()):
		var game := _ours(pgs[i])
		# A finals week you are not in is not part of your run.
		if game.is_empty() and bool(pgs[i]["finals"]):
			continue
		var card := _card(pgs[i], game, i == _page, i == next and not bool(pgs[i]["played"]))
		card.name = "Run_%d" % i
		card.pressed.connect(func(): _go(host, i))
		row.add_child(card)
		if i <= _page:
			near = card
	var n := row.get_child_count()
	if n * (CARD_LEAST * UiKit.text_scale + UiKit.Space.THIN) - UiKit.Space.THIN <= width:
		for card in row.get_children():
			(card as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			(card as Control).custom_minimum_size.x = CARD_LEAST * UiKit.text_scale
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		return row
	for card in row.get_children():
		(card as Control).custom_minimum_size.x = CARD_W * UiKit.text_scale
	var strip := UiKit.strip(row, 0.0)
	strip.name = "OurRunStrip"
	if near != null:
		_centre.call_deferred(strip, near)
	return strip


## Slides a strip so `on` stands in its middle, once both have their places.
static func _centre(strip: ScrollContainer, on: Control) -> void:
	if not strip.is_inside_tree():
		return
	await strip.get_tree().process_frame
	if is_instance_valid(strip) and is_instance_valid(on):
		strip.scroll_horizontal = int(on.position.x + on.size.x / 2.0 - strip.size.x / 2.0)


## Your match in a page: {opp, home, res, tag}, or {} when you have none in it.
static func _ours(page: Dictionary) -> Dictionary:
	var me := GameState.my_club
	for m in page["matches"]:
		if str(m["home"]) == me or str(m["away"]) == me:
			var home: bool = str(m["home"]) == me
			return {"opp": str(m["away"] if home else m["home"]), "home": home, "res": m["res"], "label": str(m["label"])}
	return {}


## A round of your run: its number, the other club's guernsey, home or away, and the
## score, yours first, on the result's colour, pointing up for a win and down for a loss.
## The round on show stands on a lighter face over a rule in your ink; the next one to
## play says so.
static func _card(page: Dictionary, game: Dictionary, on: bool, next: bool) -> Button:
	var b := UiParts.RowButton.new()
	b.size_flags_horizontal = Control.SIZE_FILL
	b.dress(Color.TRANSPARENT, UiKit.SURFACE if on else UiKit.PANEL_ALT, UiKit.Space.SLIM)
	b.inset(UiKit.Space.HAIR, UiKit.Space.HAIR, UiKit.Space.CLOSE)
	if on:
		for state in ["normal", "hover", "pressed", "hover_pressed"]:
			var sb := (b.get_theme_stylebox(state) as StyleBoxFlat).duplicate() as StyleBoxFlat
			sb.border_width_bottom = 4
			sb.border_color = UiKit.label_ink()
			b.add_theme_stylebox_override(state, sb)
	b.tooltip_text = str(page["title"])
	var v := UiKit.vbox(UiKit.Space.THIN)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	b.row.add_child(v)
	var when := str(page["title"]).replace("Round ", "Rd ")
	if bool(page["finals"]):
		when = str(FINAL_SHORT.get(str(game["label"]).get_slice(" ", 0), "Final"))
	v.add_child(_mid(when, UiKit.FINE, UiKit.TEXT, on or next))
	if game.is_empty():
		var rest := Control.new()
		rest.custom_minimum_size.y = CARD_CREST
		v.add_child(rest)
		v.add_child(_mid("Bye", UiKit.FINE, UiKit.TEXT, true))
		v.add_child(_pill("", UiKit.MUTED))
	else:
		var crest := UiKit.club_marker(str(game["opp"]), CARD_CREST)
		crest.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(crest)
		v.add_child(_mid("Home" if bool(game["home"]) else "Away", UiKit.FINE, UiKit.TEXT))
		var res: Dictionary = game["res"]
		if res.is_empty():
			v.add_child(_pill("Next" if next else "", UiKit.label_ink()))
		else:
			var s: Array = res["score"]
			var mine := int(s[0 if bool(game["home"]) else 1])
			var theirs := int(s[1 if bool(game["home"]) else 0])
			var p := _pill("%d-%d" % [mine, theirs], UiKit.MUTED if mine == theirs else UiKit.margin_colour(mine > theirs),
					signi(mine - theirs))
			p.name = "Result_%s" % ("D" if mine == theirs else ("W" if mine > theirs else "L"))
			v.add_child(p)
			b.tooltip_text += ": " + ("drew" if mine == theirs else "%s by %d" % ["won" if mine > theirs else "lost", absi(mine - theirs)])
	_ignore(v)
	return b


## The guernsey on a card: from here its club's letters are on its chest.
const CARD_CREST := 36.0
## A final's first word on a card of the run.
const FINAL_SHORT := {"Wildcard": "Wild", "Qualifying": "Qual", "Elimination": "Elim", "Semi": "Semi",
		"Preliminary": "Prelim", "Grand": "Grand"}


## A line of text in the middle of a card.
static func _mid(text: String, fs: int, ink: Color, bold := false) -> Label:
	var l := UiKit.line(text, fs, ink, bold)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## The arrow on a result's pill: how wide and how tall.
const ARROW := Vector2(10, 4)


## A result's painted strip (the same face as a run of results' squares); with no words it
## only keeps the place. `way` points it: up (1) for a win, down (-1) for a loss, so the
## result does not rest on its colour alone.
static func _pill(text: String, ink: Color, way := 0) -> PanelContainer:
	var p := PanelContainer.new()
	p.name = "Result"
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color.TRANSPARENT if text == "" else UiKit.INK.lerp(ink, 0.42)
	sb.set_corner_radius_all(3)
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	p.add_theme_stylebox_override("panel", sb)
	p.add_child(_mid(text, UiKit.FINE, ink.lerp(UiKit.TEXT, 0.78), true))
	if way != 0:
		p.draw.connect(func() -> void:
			var y := 0.0 if way > 0 else p.size.y
			var c := p.size.x / 2.0
			p.draw_colored_polygon(PackedVector2Array([Vector2(c - ARROW.x / 2.0, y), Vector2(c, y - ARROW.y * way),
					Vector2(c + ARROW.x / 2.0, y)]), ink))
	return p


# ---------------------------------------------------------------------------
# The round on show
# ---------------------------------------------------------------------------
## The round on show between the way back and the way on; a tap on it opens the picker.
static func _nav(host: Control, pgs: Array, wide: bool) -> Control:
	var nav := UiKit.hbox(UiKit.Space.CLOSE)
	nav.name = "RoundNav"
	nav.add_child(_step(host, "PrevRound", -1, _page == 0))
	var pick := StatsSide.drop(str(pgs[_page]["title"]), UiKit.NAME)
	pick.name = "RoundPicker"
	pick.alignment = HORIZONTAL_ALIGNMENT_CENTER
	pick.custom_minimum_size = Vector2(0, 48)
	# Its words sit in the middle of the button, clear of the arrow at its end.
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		(pick.get_theme_stylebox(state) as StyleBoxFlat).content_margin_left = StatsSide.DROP_ROOM
	if wide:
		# A compact group on a wide screen, not a bar across the window: as wide as
		# the longest round's name, so the arrows stay put.
		var w := 220.0
		for p in pgs:
			w = maxf(w, StatsSide.wide(str(p["title"]), UiKit.NAME) + StatsSide.DROP_ROOM * 2.0)
		pick.custom_minimum_size.x = w
	else:
		pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pick.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pick.pressed.connect(func(): _round_sheet(host, pgs))
	nav.add_child(pick)
	nav.add_child(_step(host, "NextRound", 1, _page >= pgs.size() - 1))
	return nav


## An arrow that shows the round before (`by` -1) or after (1); `off` at the season's end.
static func _step(host: Control, node_name: String, by: int, off: bool) -> Button:
	var b := UiKit.btn("", UiKit.BODY)
	b.name = node_name
	b.tooltip_text = "Previous round" if by < 0 else "Next round"
	b.custom_minimum_size = Vector2(52, 48)
	b.disabled = off
	b.draw.connect(func() -> void:
		var c := b.size / 2.0
		var ink := UiKit.TEXT if not b.disabled else Color(UiKit.TEXT, 0.3)
		b.draw_polyline(PackedVector2Array([c + Vector2(-4.0 * by, -8.0), c + Vector2(4.0 * by, 0.0),
				c + Vector2(-4.0 * by, 8.0)]), ink, 2.6, true))
	b.pressed.connect(func(): _go(host, _page + by))
	return b


## Sir Doug Nicholls Round (row 75): the round's name and one factual line; the round
## after it names the clubs marking it after their bye (2.73). Nothing about the
## matches changes.
static func _sir_doug(v: Control, page: Dictionary) -> void:
	if bool(page["finals"]):
		return
	var sd_round := SirDougRound.round_of(GameState)
	if sd_round >= 0 and _page == sd_round:
		var words := UiKit.vbox(UiKit.Space.SLIM)
		var title := UiKit.lbl(SirDougRound.name_for(GameState.season_year), UiKit.NAME, UiKit.HEAD, true)
		title.name = "SirDougRoundName"
		words.add_child(title)
		var blurb := UiKit.lbl(SirDougRound.blurb_for(GameState.season_year), UiKit.BODY)
		blurb.name = "SirDougRoundBlurb"
		StatsSide.keep_company(blurb, UiKit.BODY)
		words.add_child(blurb)
		v.add_child(words)
	var late := SirDougRound.after_bye(GameState, _page)
	if not late.is_empty():
		var names := PackedStringArray()
		for c in late:
			names.append(GameDB.club_short(str(c)))
		var who := names[0] if names.size() == 1 else "%s and %s" % [", ".join(names.slice(0, names.size() - 1)), names[names.size() - 1]]
		var after := UiKit.lbl("%s after the bye: %s" % [SirDougRound.name_for(GameState.season_year), who],
				UiKit.SECONDARY, UiKit.HEAD, true)
		after.name = "SirDougAfterBye"
		StatsSide.keep_company(after, UiKit.SECONDARY)
		v.add_child(after)


## The clubs with the round off, a guernsey and a name each; yours lit in your ink.
static func _byes(byes: Array) -> Control:
	var f := HFlowContainer.new()
	f.name = "ByeLine"
	f.add_theme_constant_override("h_separation", UiKit.Space.LOOSE)
	f.add_theme_constant_override("v_separation", UiKit.Space.CLOSE)
	f.add_child(UiKit.line("Bye: ", UiKit.BODY, UiKit.TEXT, true))
	for c in byes:
		var chip := UiKit.hbox(UiKit.Space.CLOSE)
		var crest := UiKit.club_marker(str(c))
		crest.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		chip.add_child(crest)
		var yours: bool = str(c) == GameState.my_club
		chip.add_child(UiKit.line(GameDB.club_short(str(c)), UiKit.BODY,
				StatsSide.mine_ink() if yours else UiKit.TEXT, yours))
		f.add_child(chip)
	return f


## Every round of the season as pages: {title, matches, played, byes,
## finals}. A match is {home, away, res, venue, tag, label}; res is empty
## until it is played. The finals weeks are there once the finals have
## started: those played, and the week now to play.
static func pages(season: Season) -> Array:
	var out := []
	for i in range(season.fixture.size()):
		var played: Array = season.results[i] if i < season.results.size() else []
		var matches := []
		var playing := {}
		for m in season.fixture[i]:
			var res := {}
			for r in played:
				if str(r.get("home", "")) == str(m["home"]) and str(r.get("away", "")) == str(m["away"]):
					res = r
			matches.append({"home": str(m["home"]), "away": str(m["away"]), "res": res,
					"venue": GameDB.ground_shown(season.round_venue(i, str(m["home"]), str(m["away"])), season.year), "tag": "",
					"label": season.round_label(i)})
			playing[str(m["home"])] = true
			playing[str(m["away"])] = true
		var byes := []
		for c in season.clubs:
			if not playing.has(str(c)):
				byes.append(str(c))
		# The round picker keeps "Round N" (it fits a phone); Gather Round is named
		# in the status line under it.
		out.append({"title": season.round_name(i), "matches": matches, "played": i < season.results.size(),
				"byes": byes, "finals": false, "event": GatherRound.NAME if i == season.gather_round() else ""})
	if not season.finals.is_empty():
		var weeks: Array = season.finals.get("weeks", [])
		var last := weeks.size() + (0 if bool(season.finals.get("done", false)) else 1)
		var names := week_titles(season)
		for w in range(mini(last, names.size())):
			var matches := []
			if w < weeks.size():
				for r in weeks[w]:
					matches.append({"home": str(r["home"]), "away": str(r["away"]), "res": r,
							"venue": GameDB.ground_shown(str(r.get("venue", "")), season.year), "tag": str(r.get("tag", "")),
							"label": str(r.get("label", ""))})
			else:
				for m in season.finals_week_matches():
					if str(m["home"]) == "" or str(m["away"]) == "":
						continue
					matches.append({"home": str(m["home"]), "away": str(m["away"]), "res": {},
							"venue": GameDB.ground_shown(season.finals_venue(m), season.year), "tag": str(m["tag"]), "label": str(m["label"])})
			out.append({"title": str(names[w]), "matches": matches, "played": w < weeks.size(),
					"byes": [], "finals": true})
	return out


## Each finals week's page title, in order: the game league's five weeks, or
## a past year's series ("Semi finals"), with a drawn final's replay week
## named for the final it replays ("Grand Final Replay").
static func week_titles(season: Season) -> Array:
	if season.finals_format() == "wildcard10":
		return FINALS_WEEKS
	var out := []
	var step := 0
	var weeks: Array = season.finals.get("weeks", [])
	var done := bool(season.finals.get("done", false))
	for w in range(weeks.size() + (0 if done or season.finals.is_empty() else 1)):
		var ms: Array = weeks[w] if w < weeks.size() else season.finals_week_matches()
		var label := str((ms[0] as Dictionary).get("label", "")) if not ms.is_empty() else ""
		if label.ends_with(" Replay"):
			out.append(label)
			continue
		step += 1
		var n := SeasonRules.week_name(season.finals_format(), step)
		if n == "":
			break
		out.append(n if n == "Grand Final" else n.substr(0, 1) + n.substr(1).to_lower())
	# The weeks still to come, so the picker shows the whole series.
	while true:
		var n := SeasonRules.week_name(season.finals_format(), step + 1)
		if n == "" or done:
			break
		step += 1
		out.append(n if n == "Grand Final" else n.substr(0, 1) + n.substr(1).to_lower())
	return out


## The round to open on: the next one to play, or the last played once
## the home-and-away season (and the finals) are through.
static func current_page(pgs: Array) -> int:
	for i in range(pgs.size()):
		if not bool(pgs[i]["played"]) and not (pgs[i]["matches"] as Array).is_empty():
			return i
	return pgs.size() - 1


## The page's status line: played or to play, with the round's progress.
static func _status(season: Season, page: Dictionary) -> String:
	if bool(page["finals"]):
		return "Played" if bool(page["played"]) else "To play"
	var idx := _page + 1
	var event := str(page.get("event", ""))
	var tail := "" if event == "" else " · " + event
	if bool(page["played"]):
		return "Played · %s%s" % [season.round_progress(idx - 1), tail]
	var what := "Next round" if idx == season.round_index + 1 else "To play"
	return "%s · %s%s" % [what, season.round_progress(idx - 1), tail]


## Every club's place on the ladder now, by code; {} before a game is played.
static func _places(season: Season) -> Dictionary:
	var out := {}
	var rows: Array = season.ladder_sorted()
	for i in range(rows.size()):
		if int(rows[i]["p"]) > 0:
			out[str(rows[i]["code"])] = i + 1
	return out


## How a round's rows are set for `width`: type sizes, the guernsey, whether `clubs` go by
## nickname or by their letters, and the score's column, one for every row so the scores
## stand under each other. The largest set every club's name has room in; a full round in a low
## window (`packs`) keeps to the smallest wide set. A wide row draws its match in from both ends
## (`aside`), so each name stays beside its score (director, 2026-10-14: a number sits next to the
## name it belongs to).
static func _look(clubs: Array, width: float, wide: bool, packs := false) -> Dictionary:
	var room := width / 2.0 - StatsSide.EDGE - UiKit.Space.CLOSE
	var look := {"tall": 68.0 if wide else 54.0, "form": "code", "small": UiKit.BODY if wide else UiKit.SECONDARY,
			"air": UiKit.Space.SNUG, "aside": 0.0}
	var sets := [[34.0, UiKit.BODY, UiKit.HEADING]]
	if packs:
		sets = [[40.0, UiKit.NAME, UiKit.SCORE]]
		look.merge({"tall": 46.0, "small": UiKit.SECONDARY, "air": UiKit.Space.THIN}, true)
	elif wide:
		sets = [[60.0, UiKit.HEADING, UiKit.RATING], [60.0, UiKit.NAME, UiKit.RATING], [46.0, UiKit.NAME, UiKit.SCORE]]
	for s in sets:
		look["crest"] = s[0]
		look["name"] = s[1]
		look["total"] = s[2]
		look["score_w"] = ceili(StatsSide.wide("188", s[2]))
		# One side of a match: the guernsey, the longest name, clear space, the score.
		var half := float(s[0]) + UiKit.GAP + UiKit.Space.COLUMN + float(look["score_w"])
		var name_w := 0.0
		for c in clubs:
			name_w = maxf(name_w, StatsSide.wide(GameDB.club_short(str(c)), s[1]))
		if half + name_w <= room:
			look["form"] = "short"
			look["aside"] = maxf(0.0, floorf(room - half - name_w - UiKit.Space.LOOSE)) if wide else 0.0
			break
	return look


## One match as a tappable row, home on the left and away on the right as on the
## scoreboard: each club's edge and guernsey at its own end, the totals side by side in
## the middle (or "v", and "Upcoming" where others are played), goals and behinds (or
## the clubs' ladder places) and the ground under them. The winner is set in bold; your
## own match is washed in your ink.
static func _row(host: Control, season: Season, m: Dictionary, index: int, band: bool, look: Dictionary) -> Control:
	var res: Dictionary = m["res"]
	var done := not res.is_empty()
	var home := str(m["home"])
	var away := str(m["away"])
	var yours: bool = home == GameState.my_club or away == GameState.my_club
	var b := UiParts.RowButton.new()
	b.name = "Match_%d" % index
	b.set_meta("done", done)
	StatsSide.dress(b, home, band)
	if yours:
		StatsSide.wash(b, GameState.my_club)
	var ends := StatsSide.EDGE + UiKit.Space.CLOSE + int(look["aside"])
	b.inset(ends, ends, int(look["air"]))
	b.least = float(look["tall"])
	b.row.add_theme_constant_override("separation", UiKit.GAP)
	b.draw.connect(func() -> void:
		b.draw_rect(Rect2(b.size.x - StatsSide.EDGE, 0.0, StatsSide.EDGE, b.size.y), UiKit.club_ink(away)))
	UiKit.feel(b, "soft")
	var middle := UiKit.vbox(0)
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.alignment = BoxContainer.ALIGNMENT_CENTER
	b.row.add_child(_crest(home, float(look["crest"])))
	b.row.add_child(middle)
	b.row.add_child(_crest(away, float(look["crest"])))
	middle.add_child(_versus(m, look))
	middle.add_child(_under(m, look))
	_ignore(b.row)
	_opens(b, host, season, m)
	return b


## A press on a match opens it: a played one its box score, one to come its preview.
static func _opens(b: Button, host: Control, season: Season, m: Dictionary) -> void:
	b.pressed.connect(func():
		if (m["res"] as Dictionary).is_empty():
			_preview_sheet(host, season, m)
		else:
			_match_sheet(host, m))


## A club's guernsey at its end of a match.
static func _crest(code: String, side: float) -> Control:
	var c := UiKit.club_marker(code, side)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return c


## A match's first line: the two clubs' names either side of their totals.
static func _versus(m: Dictionary, look: Dictionary) -> Control:
	var res: Dictionary = m["res"]
	var done := not res.is_empty()
	var line := UiKit.hbox(UiKit.Space.CLOSE)
	var fs := int(look["name"])
	var names := []
	for s in range(2):
		var code := str(m["home"] if s == 0 else m["away"])
		var text := GameDB.club_short(code) if str(look["form"]) == "short" else code
		var n := UiKit.line(text, fs, UiKit.TEXT, not done or not _won(res, 1 - s))
		n.name = "Home" if s == 0 else "Away"
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if s == 0 else HORIZONTAL_ALIGNMENT_RIGHT
		names.append(n)
	line.add_child(names[0])
	if done:
		for s in range(2):
			var total := UiKit.line(str(int((res["score"] as Array)[s])), int(look["total"]), UiKit.TEXT, not _won(res, 1 - s))
			total.name = "Total_%d" % s
			total.custom_minimum_size.x = int(look["score_w"])
			total.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if s == 0 else HORIZONTAL_ALIGNMENT_LEFT
			total.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			line.add_child(total)
			if s == 0:
				var dash := UiKit.line("–", fs, UiKit.MUTED)
				dash.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				line.add_child(dash)
	else:
		var v := UiKit.line("Upcoming" if bool(look["mixed"]) else "v", fs, UiKit.MUTED)
		v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(v)
	line.add_child(names[1])
	return line


## A match's second line: goals and behinds under each name (or the clubs' ladder places
## before it is played), the ground between them.
static func _under(m: Dictionary, look: Dictionary) -> Control:
	var line := UiKit.hbox(UiKit.Space.CLOSE)
	var bits := []
	for s in range(2):
		var l := UiKit.line(_said_under(m, s, look.get("places", {})), int(look["small"]))
		l.name = "Under_%d" % s
		l.custom_minimum_size.x = ceili(StatsSide.wide("22.22", int(look["small"])))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if s == 0 else HORIZONTAL_ALIGNMENT_RIGHT
		bits.append(l)
	line.add_child(bits[0])
	var where := UiKit.lbl(str(m["venue"]), int(look["small"]), UiKit.MUTED)
	where.name = "Ground"
	where.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	where.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.add_child(where)
	line.add_child(bits[1])
	return line


# ---------------------------------------------------------------------------
# A week of finals
# ---------------------------------------------------------------------------
## The frame in your ink round your own final, and what stands clear round the words of each.
const FRAME := 3
const POSTER_CLEAR := Vector2(FRAME + UiKit.GAP, FRAME + UiKit.Space.CLOSE)
## The most a final stands tall for its width: one under another, two abreast, the grand final.
const POSTER_TALL := [0.78, 0.72, 1.55]
## The least it does, each guernsey over its club's name, or beside it from BESIDE_W wide.
const POSTER_LEAST := [104.0, 78.0]
const BESIDE_W := 330.0
## The grand final is this wide at most.
const GRAND_W := 940.0
## How a final is set from each height up (before the text's own size): what it is, the clubs' names,
## what stands under them, the totals. From OWN_LINE the ground has a line to itself.
const POSTER_TYPE := [[300.0, UiKit.HEADING_MAX, UiKit.SECTION_HEAD, UiKit.NAME, UiKit.HERO],
		[190.0, UiKit.SECTION_HEAD, UiKit.HEADING, UiKit.BODY, UiKit.HERO],
		[140.0, UiKit.BODY, UiKit.NAME, UiKit.BODY, UiKit.RATING],
		[0.0, UiKit.SECONDARY, UiKit.BODY, UiKit.SECONDARY, UiKit.SCORE]]
const OWN_LINE := 190.0
## A guernsey over its club's name: the least and the most it is. Beside the name, the same: there it stands
## only when it is BESIDE_GAIN times as big as over it. Then the share of its square it is drawn across.
const CREST_OVER := [42.0, 170.0]
const CREST_BESIDE := [34.0, 84.0]
const BESIDE_GAIN := 1.25
const SHIRT_WIDE := 0.66
## The most that stands clear between a club and what is between the two.
const SIDE_AIR := 64.0
## The cup between the two grand finalists, or over them: the least and the most it is tall.
const CUP := [64.0, 200.0]
## The match ball between two clubs yet to play: the share of a guernsey it is tall, how wide it is for
## that, the least it is, and what stands clear on each side of it.
const BALL_SHARE := 0.5
const BALL_WIDE := 1.6
const BALL_LEAST := 22.0
const BALL_CLEAR := 12.0
## A final under a pointer.
const LIT := Color(1.12, 1.12, 1.12)


## The week's finals, each a poster in its two clubs' colours, all set alike: two abreast where they
## fit, the grand final on its own, as tall as what the page has left lets them be.
static func _finals(host: Control, v: Control, season: Season, matches: Array, width: float) -> void:
	var grand := _grand(matches[0])
	var across := 2 if width >= ABREAST_W and matches.size() > 1 else 1
	var down := ceili(float(matches.size()) / across)
	var places := _places(season)
	var list := GridContainer.new()
	list.name = "FixtureRows"
	list.columns = across
	list.add_theme_constant_override("h_separation", UiKit.Space.SPREAD)
	list.add_theme_constant_override("v_separation", UiKit.GAP)
	list.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(list)
	# The page's width, and what stands over the list says how much is left under it, once the page has
	# put it in its place.
	var stood := [Vector2.ZERO]
	var fill := func() -> void:
		var w := minf(v.size.x, GRAND_W) if across == 1 else floorf((v.size.x - UiKit.Space.SPREAD) / 2.0)
		var room := float(host.call("content_height")) - list.position.y - UiKit.GAP * (down - 1)
		var least := float(POSTER_LEAST[1 if w >= BESIDE_W * UiKit.text_scale else 0]) * UiKit.text_scale
		var area := Vector2(w, clampf(floorf(room / down), least, floorf(w * float(POSTER_TALL[2 if grand else across - 1]))))
		if area.is_equal_approx(stood[0]):
			return
		stood[0] = area
		UiKit.clear(list)
		var look := _set_out(matches, area - 2.0 * POSTER_CLEAR, area.y / UiKit.text_scale)
		for i in range(matches.size()):
			list.add_child(_final(host, season, matches[i], i, area, look, places))
	list.item_rect_changed.connect(fill, CONNECT_DEFERRED)


## How a week's finals are set, with `room` for what each says and `high` before the text's own size:
## `type` (a row of POSTER_TYPE), whether the ground has a line to itself (`apart`), the height its head
## leaves (`left`), whether the cup stands between the clubs (`cup`), and what _set_clubs() adds. A guernsey
## stands over its club's name, as on the home page, unless it is too small there.
static func _set_out(matches: Array, room: Vector2, high: float) -> Dictionary:
	var type: Array = POSTER_TYPE.filter(func(t: Array) -> bool: return high >= float(t[0]))[0]
	var apart := float(type[0]) >= OWN_LINE or matches.any(func(m: Dictionary) -> bool:
		return StatsSide.wide(_what_where(m), type[1]) > room.x)
	var head := 0.0
	for m: Dictionary in matches:
		head = maxf(head, _head_tall(m, type, apart, room.x))
	var look := {"type": type, "apart": apart, "left": room.y - head, "cup": _grand(matches[0]) and room.x >= room.y}
	var over := _set_clubs(look, matches, room, true)
	var beside := _set_clubs(look, matches, room, false)
	var least := float(CREST_OVER[0])
	# Names before letters: beside its guernsey a name has less room.
	if bool(beside["letters"]) == bool(over["letters"]):
		least = maxf(least, float(beside["crest"]) / BESIDE_GAIN)
	return over if float(over["crest"]) >= least else beside


## `look` with its clubs set, each guernsey `over` its club's name or beside it: the sizes of the names and
## the totals (`name_fs`, `total_fs`), the clubs' letters where no names fit (`letters`), the widest of
## them (`name_w`), what is between the clubs (`middle` px wide), and the guernseys (`crest` px tall).
static func _set_clubs(look: Dictionary, matches: Array, room: Vector2, over: bool) -> Dictionary:
	var out := look.duplicate()
	var type: Array = look["type"]
	var middle := func(total: int) -> float:
		return matches.reduce(func(most: float, m: Dictionary) -> float: return maxf(most, _middle_wide(m, total, look["cup"])), 0.0)
	var side := func(total: int) -> float:
		return floorf((room.x - float(middle.call(total))) / 2.0) - UiKit.Space.CLOSE
	# The largest names and totals that stand side by side in every one; the letters where no names do.
	var beside := 0.0 if over else ceilf(float(CREST_BESIDE[0]) * SHIRT_WIDE) + UiKit.Space.CLOSE
	var fits := func(t: Array) -> bool:
		if int(t[0]) > int(type[2]) or int(t[1]) > int(type[4]):
			return false
		return _names_wide(matches, int(t[0]), false) + beside <= float(side.call(int(t[1])))
	var tried := [[type[2], type[4]], [type[2], UiKit.RATING], [UiKit.NAME, UiKit.RATING], [UiKit.NAME, UiKit.SCORE],
			[UiKit.BODY, UiKit.SCORE]].filter(fits)
	out["over"] = over
	out["letters"] = tried.is_empty()
	out["name_fs"] = int(type[2] if tried.is_empty() else tried[0][0])
	out["total_fs"] = int(UiKit.SCORE if tried.is_empty() else tried[0][1])
	out["name_w"] = _names_wide(matches, out["name_fs"], out["letters"])
	out["middle"] = float(middle.call(out["total_fs"]))
	# Each guernsey as big as its side's width and the poster's height let it be. A cup over them has half
	# of what the words leave.
	var side_w := float(side.call(out["total_fs"]))
	var most := float(look["left"])
	if over:
		most -= _said_tall(out)
		if _grand(matches[0]) and not look["cup"]:
			most = (most - UiKit.Space.CLOSE) * 0.5
		out["crest"] = floorf(minf(minf(most, side_w / SHIRT_WIDE), CREST_OVER[1]))
	else:
		out["crest"] = floorf(clampf(minf(most, (side_w - float(out["name_w"]) - UiKit.Space.CLOSE) / SHIRT_WIDE),
				CREST_BESIDE[0], CREST_BESIDE[1]))
	return out


## One final `area` big, the whole of it the way into the match. Yours is framed in your ink.
static func _final(host: Control, season: Season, m: Dictionary, index: int, area: Vector2, look: Dictionary,
		places: Dictionary) -> Control:
	var b := UiParts.RowButton.new()
	b.name = "Match_%d" % index
	b.set_meta("done", not (m["res"] as Dictionary).is_empty())
	b.dress(Color.TRANSPARENT, Color.TRANSPARENT)
	var ours := [str(m["home"]), str(m["away"])].has(GameState.my_club)
	if ours:
		for state in ["normal", "hover", "pressed", "hover_pressed"]:
			var sb := (b.get_theme_stylebox(state) as StyleBoxFlat).duplicate() as StyleBoxFlat
			sb.set_border_width_all(FRAME)
			sb.border_color = UiKit.label_ink()
			b.add_theme_stylebox_override(state, sb)
	b.inset(int(POSTER_CLEAR.x), int(POSTER_CLEAR.x), int(POSTER_CLEAR.y))
	b.custom_minimum_size.x = area.x
	b.least = area.y / UiKit.text_scale
	var colours := ClubDuel.new().setup(str(m["home"]), str(m["away"]), 0.45)
	b.add_child(colours)
	b.move_child(colours, 0)
	colours.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, FRAME if ours else 0)
	b.mouse_entered.connect(func() -> void: colours.modulate = LIT)
	b.mouse_exited.connect(func() -> void: colours.modulate = Color.WHITE)
	UiKit.feel(b, "soft")
	b.row.add_child(_poster(m, area - 2.0 * POSTER_CLEAR, look, places))
	_ignore(b.row)
	_opens(b, host, season, m)
	return b


## What a final says in `room`, set as _set_out() has it: what it is and its ground, over each club at
## its own end and the totals between them (the match ball before it is played). A club is its guernsey
## over its name and what stands under that, or in a low poster the three side by side. The grand final's
## cup stands between the clubs, or over them where the poster is taller than wide.
static func _poster(m: Dictionary, room: Vector2, look: Dictionary, places: Dictionary) -> Control:
	var over := bool(look["over"])
	var cup := bool(look["cup"])
	var crest := float(look["crest"])
	var v := UiKit.vbox(UiKit.Space.SLIM)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	_poster_head(v, m, look)
	if _grand(m) and not cup:
		v.add_child(_cup(m, minf(float(look["left"]) - _said_tall(look) - crest - UiKit.Space.CLOSE, room.x)))
	var row := UiKit.hbox(UiKit.Space.CLOSE)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	# What the two clubs leave is the middle's; the clubs stand near it, however wide the poster is.
	var shirt_w := ceilf(crest * SHIRT_WIDE)
	var end_w := maxf(look["name_w"], shirt_w) if over else float(look["name_w"]) + UiKit.Space.CLOSE + shirt_w
	var middle := _between(m, look, Vector2(room.x - 2.0 * (end_w + UiKit.Space.CLOSE), look["left"]))
	var side_w := minf(floorf((room.x - middle.custom_minimum_size.x) / 2.0) - UiKit.Space.CLOSE, end_w + 2.0 * SIDE_AIR)
	if over and not cup:
		# Level with the guernseys, not with the names under them.
		middle.custom_minimum_size.y = crest
		middle.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	for s in range(2):
		var code := str(m["home"] if s == 0 else m["away"])
		var badge := _shirt(code, crest)
		var words := UiKit.vbox(0)
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		for l: Label in [_on_poster("Home" if s == 0 else "Away", code if look["letters"] else GameDB.club_short(code), look["name_fs"], true),
				_on_poster("Under_%d" % s, _said_under(m, s, places), look["type"][3])]:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if over else (HORIZONTAL_ALIGNMENT_RIGHT if s == 0 else HORIZONTAL_ALIGNMENT_LEFT)
			words.add_child(l)
		var side: BoxContainer = UiKit.vbox(UiKit.Space.TIGHT) if over else UiKit.hbox(UiKit.Space.CLOSE)
		side.custom_minimum_size.x = side_w
		side.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		side.alignment = BoxContainer.ALIGNMENT_CENTER if over else (BoxContainer.ALIGNMENT_END if s == 0 else BoxContainer.ALIGNMENT_BEGIN)
		for part in ([badge, words] if over or s == 0 else [words, badge]):
			side.add_child(part)
		row.add_child(side)
		if s == 0:
			row.add_child(middle)
	return v


## What a final is and where, on one line.
static func _what_where(m: Dictionary) -> String:
	return str(m["label"]) + ("" if str(m["venue"]) == "" else " · " + str(m["venue"]))


## Puts what a final is and its ground at the head of its poster, on a line each or on one.
static func _poster_head(v: Control, m: Dictionary, look: Dictionary) -> void:
	var type: Array = look["type"]
	var apart := bool(look["apart"])
	var what := str(m["label"]) if apart else _what_where(m)
	var lines := [UiKit.heading(what, type[1]) if float(type[0]) >= OWN_LINE else UiKit.lbl(what, type[1], Color.WHITE, true)]
	if apart and str(m["venue"]) != "":
		lines.append(UiKit.lbl(str(m["venue"]), type[3], Color.WHITE))
	(lines[-1] as Label).name = "Ground"
	for l: Label in lines:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ClubDuel.on_colour(l)
		v.add_child(l)


## How much of its poster's height that head takes, `w` px wide.
static func _head_tall(m: Dictionary, type: Array, apart: bool, w: float) -> float:
	var face: Font = UiKit.DISPLAY if float(type[0]) >= OWN_LINE else UiKit.BOLD
	var tall := face.get_multiline_string_size(str(m["label"]) if apart else _what_where(m), HORIZONTAL_ALIGNMENT_CENTER, w,
			UiKit.px(type[1])).y + UiKit.Space.SLIM
	if apart and str(m["venue"]) != "":
		tall += UiKit.FONT.get_multiline_string_size(str(m["venue"]), HORIZONTAL_ALIGNMENT_CENTER, w, UiKit.px(type[3])).y + UiKit.Space.SLIM
	return ceilf(tall)


## How tall a club's name and what stands under it are together, under its guernsey.
static func _said_tall(look: Dictionary) -> float:
	return _line_tall(look["name_fs"]) + _line_tall(look["type"][3]) + UiKit.Space.TIGHT


## A club's guernsey `tall` px tall, in a place as wide as is drawn of it: its marker is a square with
## clear sides, which are left out.
static func _shirt(code: String, tall: float) -> Control:
	var place := Control.new()
	place.clip_contents = true
	place.custom_minimum_size = Vector2(ceilf(tall * SHIRT_WIDE), tall)
	place.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	place.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var badge := UiKit.club_marker(code, tall)
	place.add_child(badge)
	badge.size = badge.custom_minimum_size
	badge.position = ((place.custom_minimum_size - badge.size) / 2.0).round()
	return place


## The match ball `tall` px tall with its shadow under it, as on the home page's poster ("v" without its
## picture).
static func _ball(tall: float) -> Control:
	var art := UiArt.view("match_ball", tall)
	if art == null:
		var versus := UiKit.figure("v", UiKit.RATING, Color.WHITE)
		ClubDuel.on_colour(versus)
		versus.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		return versus
	var area := art.custom_minimum_size
	var place := Control.new()
	place.name = "MatchBall"
	place.custom_minimum_size = area
	place.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var shade := TextureRect.new()
	shade.texture = MatchPoster._shadow()
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	place.add_child(shade)
	shade.size = Vector2(area.x * 0.96, area.y * 0.36)
	shade.position = Vector2(area.x * 0.04, area.y * 0.83).round()
	place.add_child(art)
	art.size = area
	return place


## The premiership cup `tall` px tall, no more than CUP lets it be, in the premiers' ribbons once it is
## won.
static func _cup(m: Dictionary, tall: float) -> Control:
	var res: Dictionary = m["res"]
	var prem := ""
	if not res.is_empty() and _won(res, 0) != _won(res, 1):
		prem = str(m["home"] if _won(res, 0) else m["away"])
	var cup := FinalsBracket.won_cup(prem, floorf(minf(tall, CUP[1])))
	cup.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return cup


## Whether a match is the grand final.
static func _grand(m: Dictionary) -> bool:
	return str(m["label"]).begins_with("Grand Final")


## What stands between a final's two clubs, in `room` at most: its totals with a line under the
## winner's, or before it is played the match ball, as tall for the guernseys as on the home page. The
## grand final's cup, where it stands here, is over the totals, and alone before it is played.
static func _between(m: Dictionary, look: Dictionary, room: Vector2) -> Control:
	var res: Dictionary = m["res"]
	var fs := int(look["total_fs"])
	var v := UiKit.vbox(UiKit.Space.TIGHT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var w := float(look["middle"])
	if look["cup"]:
		var under := 0.0 if res.is_empty() else ceilf(UiKit.DISPLAY.get_height(UiKit.px(fs))) + FRAME + UiKit.Space.TIGHT
		var tall := floorf(minf(minf(room.x, CUP[1]), room.y - under))
		if tall >= float(CUP[0]):
			v.add_child(_cup(m, tall))
			w = maxf(w, tall)
	elif res.is_empty():
		var clear := 2.0 * (BALL_CLEAR - UiKit.Space.CLOSE)
		var ball := _ball(floorf(clampf(float(look["crest"]) * BALL_SHARE, BALL_LEAST, maxf(BALL_LEAST, (room.x - clear) / BALL_WIDE))))
		v.add_child(ball)
		w = maxf(w, ball.custom_minimum_size.x + clear)
	if not res.is_empty():
		var line := UiKit.hbox(UiKit.Space.CLOSE)
		line.alignment = BoxContainer.ALIGNMENT_CENTER
		for s in range(2):
			var total := UiKit.figure(str(int((res["score"] as Array)[s])), fs, Color.WHITE)
			total.name = "Total_%d" % s
			ClubDuel.on_colour(total)
			var under := StyleBoxFlat.new()
			under.bg_color = Color.TRANSPARENT
			under.border_color = Color.WHITE if _won(res, s) else Color.TRANSPARENT
			under.border_width_bottom = FRAME
			under.content_margin_bottom = FRAME
			total.add_theme_stylebox_override("normal", under)
			line.add_child(total)
			if s == 0:
				var dash := _on_poster("Dash", "–", UiKit.NAME)
				dash.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				line.add_child(dash)
		v.add_child(line)
	v.custom_minimum_size.x = ceilf(w)
	return v


## The least that stands between a final's clubs across it: its totals at size `fs` with the dash
## between them, the smallest ball before it is played, or the smallest `cup`.
static func _middle_wide(m: Dictionary, fs: int, cup: bool) -> float:
	var res: Dictionary = m["res"]
	if not res.is_empty():
		var total := 0.0
		for score in res["score"]:
			total = maxf(total, StatsSide.figure_wide(str(int(score)), fs))
		return 2.0 * total + StatsSide.wide("–", UiKit.NAME) + 2.0 * UiKit.Space.CLOSE
	return float(CUP[0]) if cup else BALL_LEAST * BALL_WIDE + 2.0 * (BALL_CLEAR - UiKit.Space.CLOSE)


## The widest name (or `letters`) of all the clubs in `matches`, in bold at size `fs`.
static func _names_wide(matches: Array, fs: int, letters: bool) -> float:
	var w := 0.0
	for m: Dictionary in matches:
		for code in [str(m["home"]), str(m["away"])]:
			w = maxf(w, StatsSide.wide(code if letters else GameDB.club_short(code), fs))
	return ceilf(w)


## A line's own height at size `fs`.
static func _line_tall(fs: int) -> float:
	return ceilf(UiKit.BOLD.get_height(UiKit.px(fs))) + UiKit.LINE_AIR


## White words on a final's colours.
static func _on_poster(node_name: String, text: String, fs: int, bold := false) -> Label:
	var l := UiKit.line(text, fs, Color.WHITE, bold)
	l.name = node_name
	ClubDuel.on_colour(l)
	return l


## What stands under club `s`'s name in a match: its goals and behinds, or before it is played its place
## on the ladder.
static func _said_under(m: Dictionary, s: int, places: Dictionary) -> String:
	var res: Dictionary = m["res"]
	if not res.is_empty():
		return "%d.%d" % [int(res["goals"][s]), int(res["behinds"][s])]
	var at := int(places.get(str(m["home"] if s == 0 else m["away"]), 0))
	return "" if at == 0 else _ordinal(at)


## Whether side `s` (0 home, 1 away) won the match: the winner is set in bold.
static func _won(res: Dictionary, s: int) -> bool:
	var sc: Array = res.get("score", [0, 0])
	return int(sc[s]) > int(sc[1 - s])


## Everything inside a tappable row hands the tap to the row.
static func _ignore(n: Node) -> void:
	if n is Control:
		(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in n.get_children():
		_ignore(c)


# ---------------------------------------------------------------------------
# Sheets
# ---------------------------------------------------------------------------
## A sheet with a title, a line under it and a Close button; closes on a tap outside.
static func _sheet(host: Control, title: String, sub: String, max_w := 560.0) -> Dictionary:
	var box := UiKit.modal_box(host, max_w, 0.0)
	var overlay: Control = box["overlay"]
	overlay.name = "FixtureSheet"
	UiKit.close_on_outside_tap(box)
	host.call("open_sheet", overlay)
	var body: VBoxContainer = box["body"]
	var head := UiKit.vbox(UiKit.Space.SLIM)
	head.add_child(UiKit.sheet_title(title))
	if sub != "":
		head.add_child(UiKit.lbl(sub, UiKit.BODY))
	body.add_child(head)
	var close := UiKit.btn("Close", UiKit.NAME)
	close.name = "CloseSheet"
	close.custom_minimum_size = Vector2(0, 48)
	close.pressed.connect(func(): host.call("close_sheet"))
	(box["footer"] as Control).add_child(close)
	return box


## The round picker: every round in a grid with how you went in it, the finals weeks
## under it.
static func _round_sheet(host: Control, pgs: Array) -> void:
	var box := _sheet(host, "Go to round", "")
	var body: VBoxContainer = box["body"]
	var grid := GridContainer.new()
	grid.name = "RoundGrid"
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", UiKit.Space.CLOSE)
	grid.add_theme_constant_override("v_separation", UiKit.Space.CLOSE)
	body.add_child(grid)
	var finals: VBoxContainer = null
	var next := current_page(pgs)
	for i in range(pgs.size()):
		var p: Dictionary = pgs[i]
		var b: Button
		if bool(p["finals"]):
			if finals == null:
				body.add_child(UiKit.section("Finals"))
				finals = UiKit.vbox(UiKit.Space.CLOSE)
				body.add_child(finals)
			b = UiKit.btn(str(p["title"]), UiKit.BODY)
			b.custom_minimum_size.y = 44
			UiKit.paint_choice(b, i == _page, true)
			finals.add_child(b)
		else:
			b = _round_pick(p, i, i == next and not bool(p["played"]))
			grid.add_child(b)
		b.name = "RoundPick_%d" % i
		b.pressed.connect(func():
			host.call("close_sheet")
			_go(host, i))


## A round on the picker: its number over your result in it ("Won", "Lost", "Drew",
## "Bye"), "Next" for the one to play.
static func _round_pick(page: Dictionary, i: int, next: bool) -> Button:
	var b := UiParts.RowButton.new()
	UiKit.paint_choice(b, i == _page, true)
	b.tooltip_text = str(page["title"])
	b.inset(UiKit.Space.HAIR, UiKit.Space.HAIR, UiKit.Space.TIGHT)
	b.least = 48.0
	var v := UiKit.vbox(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	b.row.add_child(v)
	v.add_child(_mid(str(i + 1), UiKit.NAME, UiKit.TEXT, true))
	var game := _ours(page)
	var word := "Next" if next else ""
	var ink := UiKit.TEXT
	if game.is_empty():
		word = "Bye"
	elif not (game["res"] as Dictionary).is_empty():
		var s: Array = game["res"]["score"]
		var by := (int(s[0]) - int(s[1])) * (1 if bool(game["home"]) else -1)
		word = "Drew" if by == 0 else ("Won" if by > 0 else "Lost")
		ink = UiKit.TEXT if by == 0 else UiKit.margin_colour(by > 0)
	v.add_child(_mid(word, UiKit.FINE, ink, true))
	_ignore(v)
	return b


## A played match: how it ended, then the score quarter by quarter and what was kept of it.
static func _match_sheet(host: Control, m: Dictionary) -> void:
	# A match from a saved season keeps its stat lines packed (StatBook):
	# unpack them, so every game of the season opens with its players.
	var res: Dictionary = StatBook.full(m["res"])
	# The box score sets the two clubs side by side where it can, and reads READ_W wide.
	var box := _sheet(host, _result_line(res), _when_where(m), BoxScore.READ_W + 2.0 * UiKit.Space.COLUMN)
	var body: VBoxContainer = box["body"]
	body.name = "MatchBox"
	body.add_child(BoxScore.new().setup(res, false, true))
	if (res.get("players", {}) as Dictionary).is_empty():
		var gone := UiKit.lbl("Player and team stats were not kept for this match.", UiKit.BODY)
		gone.name = "NotKept"
		body.add_child(gone)


## A match's round (or final) and its ground: "Round 12 · Optus Stadium".
static func _when_where(m: Dictionary) -> String:
	return str(m["label"]) + (" · " + str(m["venue"]) if str(m["venue"]) != "" else "")


## "<club> won by <margin>" for the winner, or "A draw".
static func _result_line(res: Dictionary) -> String:
	var s: Array = res["score"]
	if int(s[0]) == int(s[1]):
		return "A draw"
	var win := 0 if int(s[0]) > int(s[1]) else 1
	var code := str(res["home"] if win == 0 else res["away"])
	return "%s won by %d" % [GameDB.club_short(code), absi(int(s[0]) - int(s[1]))]


## A match to come: both clubs side by side on a wide screen (one over the other on a
## phone), where they sit, where it is played and how each has gone lately.
static func _preview_sheet(host: Control, season: Season, m: Dictionary) -> void:
	var home := str(m["home"])
	var away := str(m["away"])
	var wide := bool(host.call("wide"))
	var most := 860.0 if wide else 560.0
	var box := _sheet(host, "%s v %s" % [GameDB.club_short(home), GameDB.club_short(away)], _when_where(m), most)
	var body: VBoxContainer = box["body"]
	body.name = "PreviewBox"
	var sides: BoxContainer = UiKit.hbox(UiKit.Space.SPREAD) if wide else UiKit.vbox(UiKit.Space.LOOSE)
	body.add_child(sides)
	var places := _places(season)
	var room := minf(most, UiKit.view_width(host) - 24.0) - 2.0 * UiKit.Space.COLUMN
	for code in [home, away]:
		sides.add_child(_preview(season, str(code), places, (room - UiKit.Space.SPREAD) * 0.5 if wide else room))


## One club before a match, `w` px wide: its guernsey and name, beside it its place and its wins and
## losses, and its last three results, newest first, each with its round close after it.
static func _preview(season: Season, code: String, places: Dictionary, w: float) -> Control:
	var v := UiKit.vbox(UiKit.Space.THIN)
	v.name = "Preview_" + code
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var head := PanelContainer.new()
	var face := StatsSide.row_style(code, false, true)
	face.content_margin_left = StatsSide.EDGE + UiKit.GAP
	face.content_margin_right = UiKit.Space.ROOM
	face.content_margin_top = UiKit.Space.CLOSE
	face.content_margin_bottom = UiKit.Space.CLOSE
	head.add_theme_stylebox_override("panel", face)
	var line := UiKit.hbox(UiKit.Space.LOOSE)
	line.add_child(_crest(code, 48.0))
	var who := UiKit.line(GameDB.club_short(code), UiKit.HEADING, UiKit.TEXT, true)
	who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(who)
	var row: Dictionary = season.ladder.get(code, {})
	var stand := UiKit.line("%s · %d-%d" % [_ordinal(int(places[code])), int(row.get("w", 0)), int(row.get("l", 0))]
			if places.has(code) else "No games yet", UiKit.NAME, UiKit.TEXT, places.has(code))
	stand.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(stand)
	head.add_child(line)
	v.add_child(head)
	var last := _last(season, code, 3)
	if last.is_empty():
		v.add_child(UiKit.lbl("No results yet.", UiKit.BODY))
	# As wide as the longest of them, or as the pill and the longest round leave.
	var longest := 0.0
	var left := w
	for r in last:
		longest = maxf(longest, ceilf(StatsSide.wide(str(r["said"]), UiKit.BODY)) + 1.0)
		left = minf(left, w - UiKit.px(24) - 2.0 * UiKit.Space.ROOM - ceilf(StatsSide.wide(str(r["label"]), UiKit.SECONDARY)))
	for r in last:
		var l := UiKit.hbox(UiKit.Space.ROOM)
		var square := UiParts.form_pills(str(r["result"]))
		square.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		l.add_child(square)
		var said := UiKit.lbl(str(r["said"]), UiKit.BODY)
		said.custom_minimum_size.x = minf(longest, left)
		said.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		l.add_child(said)
		var when := UiKit.line(str(r["label"]), UiKit.SECONDARY)
		when.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		l.add_child(when)
		v.add_child(l)
	return v


## A club's last few results this season, newest first: {result ("W", "L" or "D"), said
## ("Won by 15 v Magpies"), label ("Round 4")}.
static func _last(season: Season, code: String, n: int) -> Array:
	var rounds: Array = season.results.duplicate()
	rounds.append_array(season.finals.get("weeks", []))
	var out := []
	for rnd in rounds:
		for res in rnd:
			var side := -1
			if str(res.get("home", "")) == code:
				side = 0
			elif str(res.get("away", "")) == code:
				side = 1
			if side < 0:
				continue
			var s: Array = res["score"]
			var diff := int(s[side]) - int(s[1 - side])
			var opp := GameDB.club_short(str(res["away"] if side == 0 else res["home"]))
			var word := "Drew with"
			if diff > 0:
				word = "Won by %d v" % diff
			elif diff < 0:
				word = "Lost by %d to" % -diff
			out.append({"result": "D" if diff == 0 else ("W" if diff > 0 else "L"), "said": "%s %s" % [word, opp],
					"label": str(res.get("label", "Round %d" % int(res.get("round", 0))))})
	out.reverse()
	return out.slice(0, n)


## 1st, 2nd, 3rd, 11th..., or "-" for none.
static func _ordinal(n: int) -> String:
	if n <= 0:
		return "-"
	var tail := n % 100
	var suffix := "th"
	if tail < 11 or tail > 13:
		match n % 10:
			1:
				suffix = "st"
			2:
				suffix = "nd"
			3:
				suffix = "rd"
	return "%d%s" % [n, suffix]
