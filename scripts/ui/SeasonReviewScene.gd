extends Control
## The season review: who won the flag, your season game by game, the board's verdict and
## the final ladder, then the season's awards and the records, a page each. Awards night
## plays over it when one is due, and the way on to the National Draft stays at its foot.

## The pages, as key and tab title. The ladder is a page of its own only where it has no
## room beside your season; the awards are one once there are any, and the season's poster once
## its almanac page is written.
const PAGES := [["season", "Season"], ["poster", "Poster"], ["ladder", "Ladder"], ["awards", "Awards"], ["records", "Records"]]
## The column every page stands in on a wide screen, and what the scroll bar takes at its
## right: the season stats pages' own.
const PAGE_W := 1190.0
const BAR_GUTTER := 20.0
## The least the window is, before its text size, for a third column: the ladder beside your
## season, the awards and the records in three.
const THIRD := Vector2(1100, 690)
## The least and the most a ladder row is tall, before the text size: the rows share the
## height the page has.
const LADDER_ROW := [23.0, 36.0]
## The cup over the premiers: a phone's, a wide screen's at its least and at its most.
const CUP := [64.0, 72.0, 150.0]
## The Grand Final's board beside the premiers.
const BOARD_W := 330.0
## The trophies on the awards page: the two that lead it and the rest, on a phone and on a
## wide screen.
const TROPHY := [[104.0, 64.0], [130.0, 68.0]]
## The board's moods in order (ClubLife.board_state).
const MOODS := ["In trouble", "Under pressure", "Stable", "Secure", "Very secure"]
## The height a phone's screen needs for your season to fit it without scrolling, at the
## standard text size.
const SEASON_FITS := 820.0
## A record's row, and a year's on the honour roll, where three columns share the page.
const RECORD_ROW := 72.0

## The page's column: top bar, tabs, the page and its actions.
var _root: VBoxContainer
## The page on show.
var _view := "season"
## Awards night's overlay, while it is open.
var _awards_overlay: Control
## The open Awards program sheet, and the page of it on show.
var _awards_program: Control = null
var _program_view := "brownlow"
## Player profiles opened from the review, the last on top.
var _sheets: Array = []
## True once the page has arrived this visit: a tab or a resize rebuilds it without its
## arrival. While awards night is up the arrival waits for it to close.
var _settled := false
## True while awards night is up.
var _awards_up := false


## Back to the main menu with no season; otherwise builds the review over your club's backdrop,
## then opens awards night when it is due, or the first-visit intro.
func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if GameState.season == null:
		Router.replace("main")
		return

	# Your club's colour behind the page, as on the hub and match day
	# (director, 2026-10-10: every screen in the gameday style).
	add_child(ClubBackdrop.new().setup(GameState.my_club))
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	UiKit.apply_insets(margin, 12)
	add_child(margin)

	_root = UiKit.vbox(UiKit.GAP)
	margin.add_child(_root)
	get_viewport().size_changed.connect(func():
		if is_inside_tree() and GameState.season != null and not UiKit.keyboard_resize(self):
			var places := UiKit.scroll_places(_root)
			_build()
			UiKit.restore_places(_root, places))
	var awards_due := not GameState.season_awards.is_empty() and GameState.season.is_season_over() \
			and not bool(GameState.season_awards.get("presentation_seen", false))
	if awards_due and not SeasonAwards.has_night():
		# Nothing left to present after the season's nights (each came during
		# the season, or a sacked coach): the review is seen at once, and its
		# figures count up as they do once a night closes.
		GameState.season_awards["presentation_seen"] = true
		GameState.mark_dirty()
		awards_due = false
	_awards_up = awards_due
	_build()
	_settled = not awards_due
	if awards_due:
		_awards_overlay = SeasonAwards.open(self)
	if awards_due and _awards_overlay != null:
		# Awards night meets him first; the screen's tip follows once the night
		# is done (left mid-count, it waits for the next visit).
		_awards_overlay.tree_exited.connect(_after_awards, CONNECT_DEFERRED)
	else:
		FirstVisitIntro.show_if_due.call_deferred(self, "season_review")


## AFL Awards night again over the review, from its first beat; it writes
## nothing. Back or Done closes it.
func _replay_awards_night(year: int) -> void:
	var night := AwardsNight.open(self, true, year)
	night.set_meta("keeps_place", true)
	night.closed.connect(night.queue_free)
	_awards_overlay = night


## Brownlow night again over the review, from Round 1; it writes nothing.
## Back closes it, as Done does.
func _replay_brownlow_night() -> void:
	var night := SeasonAwards.open(self, "brownlow", true)
	if night != null:
		night.set_meta("keeps_place", true)
	_awards_overlay = night


## Your club's night again over the review, from its first game; it writes
## nothing. Back closes it, as Done does.
func _replay_club_night() -> void:
	var night := SeasonAwards.open(self, "club", true)
	if night != null:
		night.set_meta("keeps_place", true)
	_awards_overlay = night


## When awards night closes: the review arrives now, in place, and the first-visit intro follows.
func _after_awards() -> void:
	if not is_inside_tree() or is_queued_for_deletion():
		return
	_awards_up = false
	if not _settled:
		# Awards night closed: the review arrives now, where it is seen.
		var places := UiKit.scroll_places(_root)
		_build()
		UiKit.restore_places(_root, places)
		_settled = true
	if bool(GameState.season_awards.get("presentation_seen", false)):
		FirstVisitIntro.show_if_due(self, "season_review")


## Back: closes the intro, a player's profile, the spots sheet, the Awards program or awards
## night (skipping the older reveal) in turn; true when it closed something.
func handle_back() -> bool:
	if FirstVisitIntro.close_open(self):
		return true
	while not _sheets.is_empty():
		var top = _sheets.pop_back()  # untyped: a freed sheet must not error here
		if is_instance_valid(top) and not top.is_queued_for_deletion():
			top.queue_free()
			return true
	if DraftSpotsSheet.close_open(self):
		return true
	# The awards program closes before the screen is left (Escape, the mouse's
	# back button and Android Back all land here).
	if is_instance_valid(_awards_program):
		_awards_program.queue_free()
		_awards_program = null
		return true
	if is_instance_valid(_awards_overlay):
		# A counted night closes and keeps its place, as a tap outside it
		# does (Replay awards picks it up); the older reveal is skipped.
		if bool(_awards_overlay.get_meta("keeps_place", false)):
			_awards_overlay.queue_free()
			_awards_overlay = null
			return true
		var skip = _awards_overlay.find_child("AwardsSkip", true, false)
		if skip != null:
			skip.emit_signal("pressed")
		return true
	return false


## A player's profile opened over the review: Back closes it first.
func open_sheet(sheet: Control) -> void:
	_sheets.append(sheet)


## The first build of this visit, with awards night out of the way: its
## figures count up and its results fade in (Reduced motion: all at once).
func arriving() -> bool:
	return not _settled and not _awards_up


# ---------------------------------------------------------------------------
# The page
# ---------------------------------------------------------------------------
## The page's width inside its margins, at least 240.
func _full_width() -> float:
	return maxf(240.0, UiKit.view_width(self) - 28.0)


## The width a page has to lay itself out in: beside its scroll bar where it has one, and
## held to one column on a wide screen.
func content_width() -> float:
	return minf(_full_width() - (BAR_GUTTER if _lane() else 0.0), PAGE_W)


## Whether the page on show stands beside a scroll bar: on a wide screen always, so every
## page keeps the one column; on a phone only a page that runs past its room, so your season
## and the ladder, which fit, have the phone's whole width.
func _lane() -> bool:
	match _view:
		"poster":
			return false
		"season":
			return wide() or UiKit.text_scale > 1.0 or UiKit.view_height(self) < SEASON_FITS
		"ladder":
			# Its clubs, its heads and the finals line.
			return wide() or (GameState.season.ladder.size() + 2) * LADDER_ROW[0] * UiKit.text_scale > content_height()
	return true


## A wide screen (a PC).
func wide() -> bool:
	return ScreenLayout.wide_view(_full_width(), 0.0, 900.0, false)


## The height a page has before it scrolls: the window, less the margins, the tabs and the
## actions (all built before the page is).
func content_height() -> float:
	var margin := _root.get_parent() as MarginContainer
	var h := UiKit.view_height(self) - margin.get_theme_constant("margin_top") - margin.get_theme_constant("margin_bottom")
	for c in _root.get_children():
		if not c is ScrollContainer:
			h -= (c as Control).get_combined_minimum_size().y + UiKit.GAP
	return h


## Room for a third column.
func _third() -> bool:
	return wide() and content_width() >= THIRD.x * UiKit.text_scale and UiKit.view_height(self) >= THIRD.y * UiKit.text_scale


## Builds the review: the top bar, the tabs (beside your finish on a wide screen), the page
## on show and the actions under it.
func _build() -> void:
	UiKit.clear(_root)
	var pages := PAGES.filter(func(p: Array) -> bool:
		match str(p[0]):
			"ladder":
				return not _third()
			"poster":
				return SeasonPoster.can() and not _poster_page().is_empty()
			"awards":
				return not GameState.season_awards.is_empty()
		return true)
	if not pages.any(func(p: Array) -> bool: return str(p[0]) == _view):
		_view = "season"
	_root.add_child(UiKit.top_bar("Season review", true))
	_root.add_child(_head(pages))
	var foot := UiKit.vbox(UiKit.Space.CLOSE)
	_actions(foot)
	# On a wide screen the buttons end where the page does, beside its scroll bar's lane.
	var seat := MarginContainer.new()
	if wide():
		seat.add_theme_constant_override("margin_right", int(BAR_GUTTER))
		foot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		foot.custom_minimum_size.x = content_width()
	seat.add_child(foot)
	_root.add_child(seat)
	var page := UiKit.vbox(0)
	page.name = "ReviewPage"
	var sc := UiKit.scroll(page)
	sc.name = "ReviewScroll"
	_root.add_child(sc)
	_root.move_child(sc, seat.get_index())
	if _lane():
		StatsSide.quiet_bar(sc)
	var part: Control
	match _view:
		"poster":
			part = _poster()
		"ladder":
			part = _ladder(content_width(), content_height())
		"awards":
			part = _awards()
		"records":
			part = _records()
		_:
			part = _season()
	if wide():
		part.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		part.custom_minimum_size.x = content_width()
	page.add_child(part)


## The tabs: across a phone; on a wide screen at the right of where you finished, which then
## stands over every page.
func _head(pages: Array) -> Control:
	var tabs := UiKit.segmented("ReviewView", pages, _view, func(key: String) -> void:
		_view = key
		_build.call_deferred())
	if not wide():
		for t in tabs.get_children():
			(t as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		return tabs if StatsSide.tighten(tabs, _full_width()) else UiKit.strip(tabs)
	var room := content_width()
	var seat := StatsSide.page_head(_finish(room - StatsSide.tabs_wide(tabs) - UiKit.Space.SPREAD), tabs, room, BAR_GUTTER)
	seat.name = "ReviewHead"
	return seat


## What to do next, under every page. The season ends the way the real AFL year does: with
## the national draft. Sacked: the next move is made on the Hub (a job, or retirement), so
## the draft waits there. A rival board's letter waits on the Hub too: it is answered before
## the off-season opens. There is no New Career here (director, 2026-11-25: "Remove the
## button"): it started a 2026 career on the spot and replaced the save without asking. A
## new career starts from the main menu or Options, which ask first.
func _actions(foot: Container) -> void:
	var letter := ClubMoves.letter(GameState) if ClubMoves.letter_open(GameState) else {}
	var draft_text := "%d National Draft" % GameState.season_year
	if GameState.is_sacked():
		draft_text = "Back"
	elif not letter.is_empty():
		# Where it takes two lines (a phone) it breaks before "from".
		draft_text = "Read the letter from\u00a0the\u00a0%s" % GameDB.club_short(str(letter["code"]))
	var draft_btn := UiKit.btn(draft_text, UiKit.NAME, true)
	draft_btn.name = "NationalDraft"
	draft_btn.pressed.connect(_on_intake_draft)
	var menu := UiKit.btn("Main menu", UiKit.NAME)
	menu.name = "MainMenu"
	menu.pressed.connect(func(): Router.to_main_menu())
	UiParts.foot(foot, null, [menu, draft_btn], wide())
	# A long letter's words take two lines of its button rather than push the other out.
	if not letter.is_empty() and not wide():
		draft_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UiKit.set_font_size(draft_btn, UiKit.BODY)


# ---------------------------------------------------------------------------
# The poster
# ---------------------------------------------------------------------------
## The almanac's page for the season just closed, {} before it is written.
func _poster_page() -> Dictionary:
	if GameState.almanac.is_empty():
		return {}
	var e: Dictionary = GameState.almanac.back()
	return e if int(e.get("year", 0)) == GameState.season_year and str(e.get("club", "")) == GameState.my_club else {}


## The season's poster, whole, as large as the page's room.
func _poster() -> Control:
	var mid := CenterContainer.new()
	var size := SeasonPosterFrame.fit(Vector2(content_width(), maxf(300.0, content_height())))
	var frame := SeasonPosterFrame.new(_poster_page(), floorf(size.x))
	frame.name = "SeasonPoster"
	mid.add_child(frame)
	return mid


# ---------------------------------------------------------------------------
# Your season
# ---------------------------------------------------------------------------
## The season's page: the premiers and the Grand Final, your season game by game with its
## figures, and the board's verdict; with the final ladder beside them where it has room.
func _season() -> Control:
	var mine := _my_results()
	var stats := _season_stats(mine)
	var w := content_width()
	var run := _run(mine, stats, w)
	var facts := _facts(stats)
	var board := _board()
	if not wide():
		var v := UiKit.vbox(UiKit.Space.ROOM)
		for c in [_flag(w, CUP[0], false), _finish(w), run, facts, board]:
			if c != null:
				v.add_child(c)
		return v
	# A wide screen's page is as tall as its room, the games taking what the rest leaves.
	var tall := content_height()
	var out := UiKit.hbox(UiKit.Space.GUTTER)
	out.custom_minimum_size.y = tall
	if run != null:
		run.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if not _third():
		var half := (w - UiKit.Space.GUTTER) / 2.0
		var under := board.get_combined_minimum_size().y + UiKit.Space.PAD if board != null else 0.0
		var cup := clampf(tall - under - 104.0 * UiKit.text_scale, CUP[1], CUP[2])
		for part in [[_flag(half, cup, false), board], [run, facts]]:
			out.add_child(_column(part, UiKit.Space.PAD))
		return out
	var ladder := _ladder(520.0 * UiKit.text_scale, tall)
	var left := w - ladder.get_combined_minimum_size().x - UiKit.Space.GUTTER
	var foot := UiKit.hbox(UiKit.Space.WIDE)
	for c in [facts, board]:
		if c != null:
			(c as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			foot.add_child(c)
	out.add_child(_column([_flag(left, FinalsBracket.HERO_CUP, true), run, foot], UiKit.Space.LOOSE))
	ladder.size_flags_horizontal = Control.SIZE_SHRINK_END
	out.add_child(ladder)
	return out


## `parts` down a column that shares its row's width, those there are.
func _column(parts: Array, gap: int) -> VBoxContainer:
	var v := UiKit.vbox(gap)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for p in parts:
		if p != null:
			v.add_child(p)
	return v


## The premiers under the cup in their own colours, and the Grand Final's board, its winner
## first, under them (or beside them, `across`). With the finals not played it says so and
## gives your finish.
func _flag(w: float, cup: float, across: bool) -> Control:
	var season: Season = GameState.season
	var premier := str(season.finals.get("premier", ""))
	var words := "%d Premiers" % GameState.season_year
	var mine_won := premier == GameState.my_club
	var said := summary_text(premier, mine_won, _ordinal(GameState.my_position()))
	var gf := _grand_final(season)
	var out: Control
	if premier == "":
		var none := UiKit.card(UiKit.LINE, UiKit.Space.PAD)
		var lines := UiKit.vbox(UiKit.Space.SLIM)
		none.add_child(lines)
		lines.add_child(UiKit.heading(words, UiKit.SECTION_HEAD))
		lines.add_child(UiKit.lbl("Grand Final: not played", UiKit.BODY))
		lines.add_child(UiKit.lbl(said, UiKit.BODY, UiKit.TEXT, true))
		out = none
	else:
		var box: BoxContainer = UiKit.hbox(UiKit.GAP) if across else UiKit.vbox(UiKit.Space.TIGHT)
		var beside := across and not gf.is_empty()
		var hero := FinalsBracket.premiers(premier, words, w - (BOARD_W + UiKit.GAP if beside else 0.0), cup,
				said if mine_won else "")
		hero.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_child(hero)
		if not gf.is_empty():
			var winner := str((season.finals.get("slots", {}) as Dictionary).get("W_GF", premier))
			var board := FinalsBracket.board("Grand Final", _winner_first(gf, winner),
					FinalsBracket.Look.STAND if across else FinalsBracket.Look.LINE, across or w >= FinalsBracket.CLUBS_IN)
			box.tooltip_text = gf_text(gf, winner)
			if across:
				board.custom_minimum_size.x = BOARD_W
				board.size_flags_vertical = Control.SIZE_FILL
			box.add_child(board)
			if bool(gf.get("decided_on_ladder", false)):
				box.add_child(UiKit.lbl("Level: %s advance on ladder position." % GameDB.club_short(winner), UiKit.BODY))
		out = box
	out.name = "SeasonFlag"
	if arriving():
		UiKit.reveal(out)
	return out


## The Grand Final's result, or {} when it was not played.
func _grand_final(season: Season) -> Dictionary:
	var weeks: Array = season.finals.get("weeks", [])
	if weeks.is_empty() or (weeks[-1] as Array).is_empty():
		return {}
	return weeks[-1][0]


## A final with its winner first, whichever end it was at, as FinalsBracket.board takes it.
static func _winner_first(gf: Dictionary, winner: String) -> Dictionary:
	var sides := [0, 1] if str(gf["home"]) == winner else [1, 0]
	var codes := [str(gf["home"]), str(gf["away"])]
	var res := {}
	for k in ["score", "goals", "behinds"]:
		res[k] = [int(gf[k][sides[0]]), int(gf[k][sides[1]])]
	return {"home": codes[sides[0]], "away": codes[sides[1]], "res": res}


## Where you finished: your guernsey, your place on the ladder as large as `room` lets it be,
## in your colour, and your record under it (beside it on a wide screen).
func _finish(room: float) -> Control:
	var season: Season = GameState.season
	var across := wide()
	var crest := 44.0 if across else 56.0
	var row := UiKit.hbox(UiKit.Space.PAD)
	row.name = "ReviewFinish"
	row.add_child(StatsSide.guernsey(GameState.my_club, 0, crest))
	var record := GameState.my_record()
	var pts := int(GameState.my_ladder_row().get("pts", 0))
	var say := func(n: int) -> String: return "%s  ·  %d pts" % [record, n]
	var rec := UiKit.line(say.call(pts), UiKit.NAME, UiKit.TEXT, true)
	rec.name = "SeasonRecord"
	var left := room - crest - UiKit.Space.PAD
	if across:
		left -= StatsSide.wide(say.call(pts), UiKit.NAME) + UiKit.Space.PAD
	var pos := GameState.my_position()
	var words := func(n: int) -> String: return "Finished %s" % _ordinal(n)
	var fs := UiKit.HEADING_MAX
	for big in [UiKit.HERO, 46, 40]:
		if (across or int(big) < UiKit.HERO) and StatsSide.wide(words.call(pos), int(big)) <= left:
			fs = int(big)
			break
	var finish := UiKit.figure(words.call(pos), fs, UiKit.club_ink(GameState.my_club))
	finish.name = "SeasonFinish"
	if arriving():
		# Coming in, your finish climbs from the foot of the ladder and your
		# points count up, as the hub's and the ladder's do.
		UiKit.count_up(finish, pos, words, UiKit.Motion.DUR_COUNT, season.ladder.size())
		UiKit.count_up(rec, pts, say)
	if across:
		finish.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		rec.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(finish)
		row.add_child(rec)
		return row
	var lines := UiKit.vbox(0)
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lines.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lines.add_child(finish)
	lines.add_child(rec)
	row.add_child(lines)
	return row


## Your season game by game: the home-and-away games as bars, your best win over them and
## your worst loss under them, and the finals set apart at the end with their own line.
## Null when no game was played.
func _run(mine: Array, stats: Dictionary, w: float) -> Control:
	if mine.is_empty():
		return null
	var ha := mini(mine.size(), int(GameState.my_ladder_row().get("p", mine.size())))
	var games := []
	for i in range(mine.size()):
		var res: Dictionary = mine[i]
		var at := 0 if str(res["home"]) == GameState.my_club else 1
		games.append({"margin": int(res["score"][at]) - int(res["score"][1 - at]), "final": i >= ha,
				"opp": str(res["away"] if at == 0 else res["home"]), "label": str(res.get("label", ""))})
	var v := UiKit.vbox(UiKit.Space.TIGHT)
	v.name = "SeasonGames"
	# Every figure below is the ladder's season, finals left out (bug-bash 4,
	# 2026-11-10): said once, over its games.
	var what := UiKit.line("Home and away", UiKit.BODY, UiKit.HEAD, true)
	what.name = "SeasonFactsLabel"
	var head := BoxContainer.new()
	head.add_theme_constant_override("separation", UiKit.GAP)
	head.add_child(what)
	var fl := finals_line(stats)
	if fl != "":
		var fin := UiKit.line(fl, UiKit.SECONDARY, UiKit.TEXT, true)
		fin.name = "SeasonFinalsLine"
		fin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fin.size_flags_vertical = Control.SIZE_SHRINK_END
		head.add_child(fin)
		if StatsSide.wide(what.text, UiKit.BODY) + UiKit.GAP + StatsSide.wide(fl, UiKit.SECONDARY) > w:
			head.vertical = true
			head.add_theme_constant_override("separation", 0)
			fin.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		else:
			fin.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(head)
	v.add_child(_margin_line("Best win", int(stats["best_margin"]), str(stats["best_code"]), "No wins"))
	var chart := Run.new(games, wide())
	v.add_child(chart)
	v.add_child(_margin_line("Worst loss", int(stats["worst_margin"]), str(stats["worst_code"]), "No losses"))
	if arriving():
		UiKit.drift(chart, func(t: float) -> void: chart.grown = t, UiKit.Motion.DUR_COUNT)
	return v


## Your best win or your worst loss: what it is, the club it was against and by how much;
## `none` when there was none.
func _margin_line(what: String, points: int, code: String, none: String) -> Control:
	var h := UiKit.hbox(UiKit.GAP)
	h.name = what.replace(" ", "")
	if code == "":
		h.add_child(UiKit.line(none, UiKit.BODY, UiKit.TEXT))
		return h
	h.add_child(UiKit.line(what, UiKit.BODY, UiKit.TEXT))
	h.add_child(StatsSide.guernsey(code, 0, 22.0))
	h.add_child(UiKit.line(GameDB.club_short(code), UiKit.BODY, StatsSide.code_ink(code), true))
	var by := UiKit.figure("%d pt%s" % [points, "" if points == 1 else "s"], UiKit.HEADING)
	by.name = "Margin"
	h.add_child(by)
	return h


## Your home-and-away season in figures: points for and against on one scale, then the
## percentage, the longest winning streak and the goals.
func _facts(stats: Dictionary) -> Control:
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.name = "SeasonFacts"
	var most := maxf(1.0, maxf(float(stats["pf"]), float(stats["pa"])))
	for r in [["Points for", int(stats["pf"]), UiKit.club_ink(GameState.my_club)], ["Points against", int(stats["pa"]), UiKit.MUTED]]:
		var n := int(r[1])
		var bar := UiParts.bar_row(str(r[0]), str(n), n / most, r[2], 108.0)
		v.add_child(bar)
		if arriving():
			UiKit.count_up(bar.get_node("Value"), n, func(x: int) -> String: return str(x))
	var strip := UiParts.stat_strip([["%.1f%%" % float(stats["pct"]), "Percentage"],
			[str(int(stats["streak"])), "Longest win streak"], [str(int(stats["goals"])), "Goals kicked"]])
	v.add_child(strip)
	if arriving():
		# The season's totals count up (a streak is simply there).
		var figs := strip.find_children("Value", "Label", true, false)
		UiKit.count_up(figs[0], roundi(float(stats["pct"]) * 10.0), func(x: int) -> String: return "%.1f%%" % (x / 10.0))
		UiKit.count_up(figs[2], int(stats["goals"]), func(x: int) -> String: return str(x))
	return v


## The board's verdict on the season: whether its goal was met, what it said, and how it
## stands with you now. Null until it has given one.
func _board() -> Control:
	var verdict := str(GameState.board.get("verdict", ""))
	if verdict == "" or not GameState.season.is_season_over():
		return null
	var hist: Array = GameState.board.get("history", [])
	var last: Dictionary = hist[-1] if not hist.is_empty() else {}
	var met := bool(last.get("met", false))
	var card := UiKit.card(UiKit.LINE if last.is_empty() else (UiKit.GOOD if met else UiKit.BAD), UiKit.Space.ROOM)
	card.name = "BoardVerdict"
	var h := UiKit.hbox(UiKit.Space.PAD)
	card.add_child(h)
	if not last.is_empty():
		h.add_child(StatsCoach.GoalMark.new(met, false, false, 36.0))
	var v := UiKit.vbox(UiKit.Space.SLIM)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(v)
	v.add_child(UiKit.lbl(verdict, UiKit.NAME, UiKit.TEXT, true))
	if not last.is_empty():
		v.add_child(UiKit.lbl("Goal %s: %s" % ["met" if met else "missed", str(last.get("goal", ""))], UiKit.BODY))
	# What the president made of it (Presidents), beside his board's own verdict.
	var said := Presidents.last_word(GameState)
	if said != "":
		var him := UiKit.lbl(said, UiKit.BODY)
		him.name = "PresidentVerdict"
		v.add_child(him)
	var mood := GameState.board_state()
	var state := UiKit.hbox(UiKit.Space.ROOM)
	state.add_child(UiKit.line("Board: " + mood, UiKit.BODY, UiKit.TEXT, true))
	state.add_child(Mood.new(MOODS.find(mood)))
	v.add_child(state)
	if arriving():
		UiKit.reveal(card)
	return card


# ---------------------------------------------------------------------------
# The final ladder
# ---------------------------------------------------------------------------
## The final ladder for a column `w` px wide, its rows sharing `tall` px as far as they can.
## Beside your season it carries its name; on a page of its own the tab does.
func _ladder(w: float, tall: float) -> Control:
	var season: Season = GameState.season
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.name = "FinalLadder"
	var rest := 0.0
	if _third():
		var head := UiKit.heading("Final ladder", UiKit.SECTION_HEAD)
		v.add_child(head)
		rest = head.get_combined_minimum_size().y + UiKit.Space.CLOSE
	var table := UiKit.ladder_table(season.ladder_sorted(), GameState.my_club, w, 0, true, season.finalists())
	if wide() and not _third():
		table.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(table)
	# The heads are its first row; the finals line stands between the clubs.
	var clubs := table.get_children().filter(func(c: Node) -> bool: return c is HBoxContainer and c.get_index() > 0)
	for c in table.get_children():
		if not c in clubs:
			rest += (c as Control).get_combined_minimum_size().y
	var each := clampf(floorf((tall - rest) / maxf(1.0, clubs.size())), LADDER_ROW[0] * UiKit.text_scale,
			LADDER_ROW[1] * UiKit.text_scale)
	for c in clubs:
		(c as Control).custom_minimum_size.y = each
	return v


# ---------------------------------------------------------------------------
# The awards
# ---------------------------------------------------------------------------
## The season's awards, each with its trophy: the Brownlow and your own best and fairest
## lead, then the rest, the All-Australian team, the program and the nights to watch again.
## Where the page has three columns the men behind the two leaders stand under them; the
## program has every count.
func _awards() -> Control:
	var aw: Dictionary = GameState.season_awards
	var year := int(aw.get("year", GameState.season_year))
	var third := _third()
	var count := UiKit.vbox(UiKit.GAP)
	var medallists := Awards.brownlow_medallists(aw)
	for m in medallists:
		count.add_child(_award("Brownlow Medal" if medallists.size() == 1 else "Brownlow Medal (joint)", "BrownlowMedal",
				m, int(m["votes"]), "vote", "league_bnf_medal", true))
	var ours := UiKit.vbox(UiKit.GAP)
	var bf: Array = (aw.get("best_and_fairest", {}) as Dictionary).get(GameState.my_club, [])
	if not bf.is_empty():
		ours.add_child(_award(BestAndFairest.award_name(GameState.my_club), "BestAndFairest", bf[0],
				int(bf[0]["bf"]), "vote", "club_bnf", true))
	if third:
		var brownlow: Array = aw.get("brownlow", [])
		var won := medallists.map(func(m: Dictionary) -> String: return str(m["id"]))
		_placings(count, brownlow.slice(0, 5), "votes", won)
		_placings(ours, bf, "bf", [str(bf[0]["id"])] if not bf.is_empty() else [])
	var others := UiKit.vbox(UiKit.GAP)
	for c in _other_awards(aw, year):
		others.add_child(c)
	var more := UiKit.vbox(UiKit.GAP)
	var aa: Array = aw.get("all_australian", [])
	if not aa.is_empty():
		more.add_child(_aa_row(aa))
	var program := UiKit.btn("Open awards program", UiKit.BODY)
	program.name = "AwardsProgram"
	program.custom_minimum_size.y = 44
	program.pressed.connect(_open_awards_program)
	more.add_child(program)
	var again := UiKit.vbox(UiKit.GAP)
	for b in _replays(year):
		again.add_child(b)
	var columns := [[count, ours, others, more, again]]
	if third:
		columns = [[count, more], [ours, again], [others]]
	elif wide():
		columns = [[count, ours, more], [others, again]]
	var out := UiKit.hbox(UiKit.Space.WIDE)
	for c in columns:
		out.add_child(_column((c as Array).filter(func(b: Node) -> bool: return b.get_child_count() > 0),
				UiKit.Space.LOOSE if wide() else UiKit.GAP))
	out.name = "AwardsPanel"
	return out


## One award: its trophy (or its winner's guernsey), its winner and his count (`n`; below
## 0, none is shown), with `said` about him. A tap opens his profile.
func _award(title: String, node: String, r: Dictionary, n: int, unit: String, art: String, lead: bool, said := "") -> Control:
	var row := r.duplicate()
	if not row.has("club"):
		row["club"] = GameState.my_club   # your own best and fairest's rows carry no club
	var side: float = TROPHY[1 if wide() else 0][0 if lead else 1]
	var b := StatsAwards._honour(self, title, row, str(n) if n >= 0 else "", unit if n == 1 else unit + "s", art, lead, side, said,
			_column_w())
	b.name = node
	return b


## The awards after the two that lead: the Coaches Award, the Coleman, the Rising Star, the
## best defender's and the Norm Smith, those that were won.
func _other_awards(aw: Dictionary, year: int) -> Array:
	var out := []
	var coaches := StatsAwards._first(aw.get("coaches_award", []))
	if not coaches.is_empty():
		out.append(_award("Coaches Award", "CoachesAward", coaches, int(coaches["coaches"]), "vote", "coaches_award", false))
	var coleman := StatsAwards._first(aw.get("coleman", []))
	if not coleman.is_empty():
		out.append(_award("Coleman Medal", "ColemanMedal", coleman, int(coleman["goals"]), "goal", "leading_goalkicker_medal", false))
	var rising := StatsAwards._first(aw.get("rising_star", []))
	if not rising.is_empty():
		out.append(_award("Rising Star", "RisingStar", rising, -1, "", "rising_star", false, "Age %d" % int(rising["age"])))
	var fist := StatsAwards._first(aw.get("golden_fist", []))
	if not fist.is_empty():
		out.append(_award(Awards.golden_fist_name(year), "GoldenFist", fist, -1, "", "", false, Awards.golden_fist_line(fist)))
	var norm_smith: Dictionary = aw.get("norm_smith", {})
	if not norm_smith.is_empty():
		out.append(_award("Norm Smith Medal", "NormSmithMedal", norm_smith, -1, "", "", false, str(norm_smith.get("line", ""))))
	return out


## The men of a count (`rows`, the most first) who did not win it (`won`: the winners' ids),
## each at his place with his bar on the leader's scale.
func _placings(v: Container, rows: Array, key: String, won: Array) -> void:
	var list := UiKit.vbox(0)
	for i in range(rows.size()):
		var r: Dictionary = rows[i]
		if not str(r["id"]) in won:
			list.add_child(_placing(r, i + 1, int(r[key]), maxi(1, int(rows[0][key])), list.get_child_count() % 2 == 0,
					"" if bool(r.get("brownlow_eligible", true)) else "ineligible"))
	if list.get_child_count() == 0:
		list.free()
		return
	if wide():
		StatsSide.line_up(list, _column_w())
	v.add_child(list)


## The width of one of the awards' columns.
func _column_w() -> float:
	var columns := 3 if _third() else (2 if wide() else 1)
	return (content_width() - UiKit.Space.WIDE * (columns - 1)) / columns


## A man in a count: his place, his club's guernsey, his name, his club (and `note` after
## it), his count (over its `unit`) and its bar out of `top`; the leader of a list on his own
## (`first`) large, and with `large` the rest a size up too. A tap opens his profile.
func _placing(r: Dictionary, place: int, n: int, top: int, band: bool, note := "", first := false, unit := "", large := false) -> Button:
	var id := str(r["id"])
	var club := str(r.get("club", GameState.my_club))
	var about := StatsSide.club_line(club)
	if note != "":
		about.text += "  ·  " + note
	var b := StatsSide.man_row({"club": club, "num": int(StatsAwards._find(id).get("num", 0)), "name": GameState.award_name(r),
			"place": place, "place_w": ceilf(StatsSide.wide("10", UiKit.BODY)) + 2.0, "first": first, "band": band,
			"beside": about, "large": large, "figure": str(n), "under": unit, "share": n / float(top)})
	b.name = "Placing_%d" % place
	b.pressed.connect(func(): StatsAwards.open_player(self, id))
	return b


## The All-Australian team in a row, with the men of yours in it; the program has the side.
func _aa_row(aa: Array) -> Control:
	var ours := PackedStringArray()
	for r in aa:
		if str(r["club"]) == GameState.my_club:
			# A line never ends inside a name.
			ours.append(GameState.award_name(r).replace(" ", " "))
	var b := UiParts.RowButton.new()
	b.name = "AllAustralianTeam"
	b.dress(UiKit.label_ink(), UiKit.AUTO_COLOUR, UiKit.Space.ROOM)
	UiKit.feel(b, "soft")
	b.row.add_theme_constant_override("separation", UiKit.Space.PAD)
	b.row.add_child(StatsAwards._art("all_australian", 44.0, ""))
	var words := UiKit.vbox(0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_child(UiKit.lbl("All-Australian team", UiKit.NAME, UiKit.TEXT, true))
	words.add_child(UiKit.lbl("Ours: " + ", ".join(ours) if not ours.is_empty() else "None of ours this season", UiKit.BODY))
	b.row.add_child(words)
	b.row.add_child(UiKit.chevron())
	for c in b.find_children("*", "Control", true, false):
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.pressed.connect(func():
		_program_view = "aa"
		_open_awards_program())
	return b


## The season's nights to watch again, each from its start (awards season spec 4.1), the ones
## it held. Brownlow night, in Grand Final week, replays on its own; the night after the
## Grand Final then holds your club's awards alone. Your club's night, after the match that
## ended your season, replays on its own too (spec 4.5); then the night after the Grand
## Final has nothing left, and its button goes.
func _replays(year: int) -> Array:
	var out := []
	var bnf := BestAndFairest.award_name(GameState.my_club)
	var last := "Replay awards"
	if AwardsNight.held(year):
		last = "Replay Brownlow night"
		out.append(["Replay AFL Awards night", "ReplayAwardsNight", _replay_awards_night.bind(year)])
		if BrownlowNight.came(year):
			last = "Replay " + bnf
			out.append(["Replay Brownlow night", "ReplayBrownlowNight", _replay_brownlow_night])
	if ClubNight.came(year) and SeasonAwards.has_night("club"):
		out.append(["Replay %s night" % bnf, "ReplayClubNight", _replay_club_night])
	if SeasonAwards.has_night("season"):
		out.append([last, "ReplayAwards", func(): _awards_overlay = SeasonAwards.open(self)])
	return out.map(func(r: Array) -> Button:
		var b := UiKit.btn(str(r[0]), UiKit.BODY)
		b.name = str(r[1])
		b.custom_minimum_size.y = 44
		b.pressed.connect(r[2])
		return b)


## A place getter's row in the program on a wide screen, and how wide a list has to be for
## its names to go a size up.
const PLACING_ROW := 36.0
const BOARD_FROM := 700.0
## The program's pages, as key and tab title.
const PROGRAM := [["brownlow", "Brownlow"], ["others", "Other awards"], ["aa", "All-Australian"]]


## Opens the Awards program: the Brownlow's top ten, the other counts and the All-Australian
## team, a page each.
func _open_awards_program() -> void:
	var aw: Dictionary = GameState.season_awards
	if aw.is_empty():
		return
	var modal := UiKit.modal_box(self, PAGE_W if wide() else 560.0)
	var overlay: Control = modal["overlay"]
	overlay.name = "AwardsProgramModal"
	UiKit.close_on_outside_tap(modal)
	_awards_program = overlay
	var body: VBoxContainer = modal["body"]
	body.add_child(UiKit.sheet_title("%d Awards program" % int(aw.get("year", GameState.season_year))))
	var page := UiKit.vbox(UiKit.Space.ROOM)
	page.name = "ProgramPage"
	var tabs := UiKit.segmented("ProgramView", PROGRAM, _program_view, func(key: String) -> void:
		_program_view = key
		_fill_program(page, aw))
	for t in tabs.get_children():
		(t as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	StatsSide.tighten(tabs, _full_width() - 28.0)
	body.add_child(tabs)
	body.add_child(page)
	_fill_program(page, aw)
	overlay.tree_exited.connect(func(): _program_view = "brownlow")
	var close := UiKit.btn("Done", UiKit.NAME, true)
	close.name = "ProgramDone"
	close.custom_minimum_size.y = 48
	close.pressed.connect(func(): overlay.queue_free())
	(modal["footer"] as VBoxContainer).add_child(close)


## The program's page on show.
func _fill_program(page: Container, aw: Dictionary) -> void:
	UiKit.clear(page)
	match _program_view:
		"aa":
			page.add_child(StatsAwards._aa(self, aw.get("all_australian", []), true, 0))
		"others":
			var columns := (3 if UiKit.text_scale < 1.2 else 2) if wide() else 1
			var counts := _counts(aw, (_program_w() - UiKit.Space.GUTTER * (columns - 1)) / columns)
			var row := UiKit.hbox(UiKit.Space.GUTTER)
			page.add_child(row)
			for c in range(columns):
				var v := UiKit.vbox(UiKit.Space.LOOSE)
				v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row.add_child(v)
				for i in range(c, counts.size(), columns):
					v.add_child(counts[i])
		_:
			page.add_child(_count_list("Brownlow Medal", "Votes", "league_bnf_medal", (aw.get("brownlow", []) as Array).slice(0, 10), "votes",
					_program_w()))


## The width of the program's page on a wide screen.
func _program_w() -> float:
	return minf(PAGE_W, UiKit.view_width(self) - 24.0) - 32.0


## The counts after the Brownlow's, a list each `room` px wide: your best and fairest, the
## Coaches Award, the Coleman, the best defender's and the Rising Star.
func _counts(aw: Dictionary, room: float) -> Array:
	var out := []
	var bf: Array = (aw.get("best_and_fairest", {}) as Dictionary).get(GameState.my_club, [])
	for r in [[BestAndFairest.award_name(GameState.my_club), "Votes", "club_bnf", bf, "bf"],
			["Coaches Award", "Votes", "coaches_award", (aw.get("coaches_award", []) as Array).slice(0, 5), "coaches"],
			["Coleman Medal", "Goals", "leading_goalkicker_medal", (aw.get("coleman", []) as Array).slice(0, 3), "goals"]]:
		if not (r[3] as Array).is_empty():
			out.append(_count_list(str(r[0]), str(r[1]), str(r[2]), r[3], str(r[4]), room))
	var year := int(aw.get("year", GameState.season_year))
	var fist: Array = (aw.get("golden_fist", []) as Array).slice(0, 3)
	if not fist.is_empty():
		var v := UiKit.vbox(0)
		v.add_child(StatsAwards._race_head(Awards.golden_fist_name(year), ""))
		for i in range(fist.size()):
			v.add_child(_man(fist[i], i + 1, i % 2 == 0, Awards.golden_fist_line(fist[i])))
		out.append(v)
	var rising := StatsAwards._first(aw.get("rising_star", []))
	if not rising.is_empty():
		var v := UiKit.vbox(0)
		v.add_child(StatsAwards._race_head("Rising Star", "rising_star"))
		v.add_child(_man(rising, 0, true, "Age %d" % int(rising["age"])))
		out.append(v)
	return out


## One count as a list `room` px wide under its trophy: its leader large with what is counted
## under his figure (`what`: "Votes"), the rest behind him.
func _count_list(title: String, what: String, art: String, rows: Array, key: String, room: float) -> Control:
	var v := UiKit.vbox(0)
	v.add_child(StatsAwards._race_head(title, art))
	var large := wide() and room >= BOARD_FROM * UiKit.text_scale
	for i in range(rows.size()):
		var r: Dictionary = rows[i]
		var b := _placing(r, i + 1, int(r[key]), maxi(1, int(rows[0][key])), i % 2 == 0,
				"" if bool(r.get("brownlow_eligible", true)) else "ineligible", i == 0,
				StatsAwards._counted(what, int(r[key])) if i == 0 else "", large)
		if wide() and i > 0:
			StatsSide.squeeze(b, PLACING_ROW * UiKit.text_scale)
		v.add_child(b)
	if wide():
		StatsSide.line_up(v, room)
	return v


## A man on a list with words for his figures (`said`): his place (0: none), his guernsey,
## his name and club, and the words under them. A tap opens his profile.
func _man(r: Dictionary, place: int, band: bool, said: String) -> Button:
	var id := str(r["id"])
	var about := UiKit.vbox(0)
	about.add_child(StatsSide.club_line(str(r["club"])))
	var how := UiKit.lbl(said, UiKit.BODY)
	StatsSide.keep_company(how, UiKit.BODY)
	about.add_child(how)
	var b := StatsSide.man_row({"club": str(r["club"]), "num": int(StatsAwards._find(id).get("num", 0)), "crest": 40.0,
			"name": GameState.award_name(r), "place": place, "place_w": ceilf(StatsSide.wide("10", UiKit.BODY)) + 2.0 if place > 0 else 0.0,
			"band": band, "line": about})
	b.pressed.connect(func(): StatsAwards.open_player(self, id))
	return b


# ---------------------------------------------------------------------------
# The records
# ---------------------------------------------------------------------------
## The achievements of the season, the league's records and the honour roll.
func _records() -> Control:
	var goals := _achievements()
	var history: BoxContainer = UiKit.hbox(UiKit.Space.GUTTER) if _third() else UiKit.vbox(UiKit.Space.WIDE)
	history.name = "HistoryRecords"
	for c in [_league_records(), _honour_roll()]:
		if c != null:
			(c as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			history.add_child(c)
	var out: BoxContainer = UiKit.hbox(UiKit.Space.GUTTER) if wide() else UiKit.vbox(UiKit.Space.WIDE)
	goals.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	history.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	history.size_flags_stretch_ratio = 2.0 if _third() else 1.0
	out.add_child(goals)
	if history.get_child_count() > 0:
		out.add_child(history)
	else:
		history.free()
	return out


## The achievements this season unlocked (yours and every club's), then your club's own that
## are still to come.
func _achievements() -> Control:
	var unlocked: Dictionary = GameState.achievements
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.name = "AchievementsPanel"
	v.add_child(UiKit.section("Achievements this season"))
	var shown := 0
	for d in Achievements.DEFINITIONS:
		var got: Dictionary = unlocked.get(str(d["id"]), {})
		if got.is_empty() or int(got.get("year", 0)) != GameState.season_year:
			continue
		var club := str(got.get("club", GameState.my_club))
		v.add_child(_achievement(d, club, "You" if Achievements.is_coach(d) else GameDB.club_name(club)))
		shown += 1
	if shown == 0:
		v.add_child(UiKit.lbl("None unlocked this season.", UiKit.BODY))
	var forge: Array = []
	if bool((GameDB.clubs.get(GameState.my_club, {}) as Dictionary).get("custom", false)):
		forge = [GameState.my_club]
	var to_come := Achievements.for_code(GameState.my_club, forge).filter(func(d: Dictionary) -> bool:
		return not unlocked.has(str(d["id"])))
	if not to_come.is_empty():
		v.add_child(UiKit.section("Still to come"))
		for d in to_come:
			v.add_child(_achievement(d, "", ""))
	return v


## One achievement: ticked behind the guernsey of the club that earned it (`club`), with who
## it was (`who`), or an open ring while it is still to come; its name and what it takes.
func _achievement(d: Dictionary, club: String, who: String) -> Control:
	var card := UiKit.card(UiKit.club_ink(club) if club != "" else UiKit.LINE, UiKit.Space.ROOM)
	var h := UiKit.hbox(UiKit.Space.PAD)
	card.add_child(h)
	h.add_child(StatsSide.guernsey(club, 0, 34.0) if club != "" else UiParts.Tick.new(false))
	var words := UiKit.vbox(0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(words)
	words.add_child(UiKit.lbl(str(d["name"]), UiKit.NAME, UiKit.TEXT, true))
	if who != "":
		words.add_child(UiKit.lbl(who, UiKit.SECONDARY, StatsSide.code_ink(club), true))
	var takes := UiKit.lbl(str(d["desc"]), UiKit.BODY)
	StatsSide.keep_company(takes, UiKit.BODY)
	words.add_child(takes)
	if club != "":
		h.add_child(UiParts.Tick.new(true))
	return card


## The league's records so far, each with its figure, who holds it and when; null while there
## are none.
func _league_records() -> Control:
	var rec: Dictionary = GameState.records
	var v := UiKit.vbox(0)
	v.name = "LeagueRecords"
	v.add_child(UiKit.section("League records"))
	var figs_w := 0.0
	var figures := []
	for r in [["highest_score", "Highest score", "points", "v %s"], ["biggest_win", "Biggest win", "points", "v %s"],
			["biggest_comeback", "Greatest comeback", "points down", "%s, beat %s"],
			["biggest_blown", "Biggest lead lost", "points up", "%s, lost to %s"],
			["most_goals", "Most goals in a season", "goals", ""], ["most_votes", "Most Brownlow votes", "votes", ""]]:
		var it: Dictionary = rec.get(str(r[0]), {})
		if it.is_empty():
			continue
		figs_w = maxf(figs_w, ceilf(StatsSide.wide(str(r[2]), UiKit.SECONDARY)))
		var how := str(r[3])
		var opp := GameDB.club_short(str(it.get("opp", "")))
		if how.count("%s") == 2:
			var when := GameState._break_name(int(it.get("at", 1)))
			how = how % ["At " + when, opp]
		elif how != "":
			how = how % opp
		var row := _record(str(r[1]), it, str(r[2]), how, v.get_child_count() % 2 == 1)
		figures.append(row.find_child("Figs", true, false))
		v.add_child(row)
	if v.get_child_count() == 1:
		v.free()
		return null
	# One column of figures down the list.
	for figs: Control in figures:
		figs.custom_minimum_size.x = figs_w
	return v


## One record: its figure over what it counts, then what it is and who holds it, with how and
## when under his name. A player's opens his profile.
func _record(title: String, it: Dictionary, unit: String, how: String, band: bool) -> Control:
	var club := str(it.get("club", ""))
	var id := str(it.get("id", ""))
	var b := UiParts.RowButton.new()
	StatsSide.dress(b, club, band, club == GameState.my_club)
	b.inset(StatsSide.EDGE + UiKit.GAP, UiKit.Space.ROOM, UiKit.Space.CLOSE)
	b.least = RECORD_ROW if _third() else 0.0
	b.row.add_theme_constant_override("separation", UiKit.Space.ROOM)
	var figs := UiKit.vbox(0)
	figs.name = "Figs"
	figs.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.row.add_child(figs)
	for l in [UiKit.figure(str(int(it.get("value", 0))), UiKit.SCORE), UiKit.line(unit, UiKit.SECONDARY, UiKit.TEXT)]:
		(l as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		figs.add_child(l)
	if club != "":
		b.row.add_child(StatsSide.guernsey(club, int(StatsAwards._find(id).get("num", 0)) if id != "" else 0, 36.0))
	var words := UiKit.vbox(0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.row.add_child(words)
	words.add_child(UiKit.lbl(title, UiKit.SECONDARY, UiKit.TEXT))
	words.add_child(UiKit.lbl(GameState.award_name(it) if id != "" else GameDB.club_short(club), UiKit.NAME, UiKit.TEXT, true))
	var when := str(int(it.get("year", 0)))
	# The year keeps the word before it.
	words.add_child(UiKit.lbl(how + ",\u00a0" + when if how != "" else when, UiKit.SECONDARY, UiKit.MUTED))
	for c in b.find_children("*", "Control", true, false):
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	if id != "" and not StatsAwards._find(id).is_empty():
		UiKit.feel(b, "soft")
		b.pressed.connect(func(): StatsAwards.open_player(self, id))
	else:
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.focus_mode = Control.FOCUS_NONE
	return b


## The honour roll, the newest season first: its premiers, its Brownlow and Norm Smith
## winners and where the coach's club of that season finished; null while it is empty.
func _honour_roll() -> Control:
	if GameState.honour_roll.is_empty():
		return null
	var v := UiKit.vbox(0)
	v.name = "HonourRoll"
	var head := UiKit.section_row("Honour roll", "Finished")
	# These words head the column at the right.
	var side := head.find_child("Side", true, false) as Label
	side.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var rows := []
	# First in its column it has no rule over it, nor the rule's room.
	(head.get_child(0) as Control).visible = not _third()
	v.add_child(head)
	for i in range(GameState.honour_roll.size() - 1, -1, -1):
		var h: Dictionary = GameState.honour_roll[i]
		var premier := str(h.get("premier", ""))
		var row := PanelContainer.new()
		row.name = "HonourYear_%d" % int(h["year"])
		row.custom_minimum_size.y = RECORD_ROW * UiKit.text_scale if _third() else 0.0
		var face := StatsSide.row_style(premier, v.get_child_count() % 2 == 1, premier == GameState.my_club)
		face.content_margin_left = StatsSide.EDGE + UiKit.GAP
		face.content_margin_right = UiKit.Space.ROOM
		face.content_margin_top = UiKit.Space.CLOSE
		face.content_margin_bottom = UiKit.Space.CLOSE
		row.add_theme_stylebox_override("panel", face)
		v.add_child(row)
		var line := UiKit.hbox(UiKit.Space.ROOM)
		row.add_child(line)
		var year := UiKit.figure(str(int(h["year"])), UiKit.HEADING)
		year.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(year)
		if premier != "":
			line.add_child(StatsSide.guernsey(premier, 0, 30.0))
		var words := UiKit.vbox(0)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(words)
		words.add_child(UiKit.lbl("Premiers: " + GameDB.club_short(premier) if premier != "" else "No premiers", UiKit.BODY, UiKit.TEXT, true))
		for medal in [["Brownlow", h.get("brownlow", [])], ["Norm Smith", h.get("norm_smith", [])]]:
			if not (medal[1] as Array).is_empty():
				words.add_child(UiKit.lbl("%s: %s" % [medal[0], GameState.award_name(medal[1][0])], UiKit.SECONDARY, UiKit.TEXT))
		var mine := UiKit.figure(_ordinal(int(h.get("my_position", 0))), UiKit.HEADING, UiKit.club_ink(str(h.get("my_club", GameState.my_club))))
		mine.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(mine)
		rows.append([words, mine])
	if wide():
		var room := (content_width() - UiKit.Space.GUTTER) / 2.0
		if _third():
			room = ((content_width() - UiKit.Space.GUTTER) * 2.0 / 3.0 - UiKit.Space.GUTTER) / 2.0
		StatsSide.measured(v, _finish_near.bind(side, rows, room))
	return v


## Brings an honour roll's column of finishes (`side` its head; `rows` each [its words, its
## finish]) in from the edge of a list `room` px wide, until none stands further than
## StatsSide.NEAR from the words of its row.
func _finish_near(side: Label, rows: Array, room: float) -> void:
	var over := 0.0
	for r in rows:
		var words: Control = r[0]
		var x := float(StatsSide.EDGE + UiKit.GAP)
		for c in words.get_parent().get_children():
			if c == words:
				break
			x += (c as Control).get_combined_minimum_size().x + UiKit.Space.ROOM
		var w := 0.0
		for l: Label in words.get_children():
			w = maxf(w, l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
					l.get_theme_font_size("font_size")).x)
		over = maxf(over, room - UiKit.Space.ROOM - (r[1] as Control).get_combined_minimum_size().x - x - w - StatsSide.NEAR)
	if over <= 0.0:
		return
	for end: Control in rows.map(func(r: Array) -> Control: return r[1]) + [side]:
		var row := end.get_parent() as HBoxContainer
		var clear := Control.new()
		clear.custom_minimum_size.x = maxf(0.0, ceilf(over) - row.get_theme_constant("separation"))
		row.add_child(clear)


# ---------------------------------------------------------------------------
# What it draws
# ---------------------------------------------------------------------------
## A season game by game: a bar up for a win and down for a loss, each as long as its margin,
## the finals set apart past a line at the end. Every bar has its margin at its end where
## the bars are wide enough for all of them; a wide
## screen has the other club's guernsey under each.
class Run extends Control:
	## The clear space before the finals.
	const APART := 14.0
	## A game's column at its widest.
	const WIDEST := 46.0
	## The other club's guernsey under a bar.
	const CREST := 20.0
	## The margin the scale runs to, up and down, at the least: a season of close games does
	## not draw as a season of thrashings.
	const LEAST := 24.0
	## How tall it is at its least, on a phone and on a wide screen.
	const TALL := [96.0, 120.0]

	## [{margin, final, opp, label}], in the order they were played.
	var _games: Array = []
	var _crests: Array = []
	## How far the bars have grown, 0 to 1.
	var grown := 1.0:
		set(v):
			grown = v
			queue_redraw()

	func _init(games: Array, across: bool) -> void:
		name = "SeasonRun"
		_games = games
		custom_minimum_size.y = TALL[1 if across else 0] * UiKit.text_scale
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_PASS
		if across:
			for g in games:
				var c := UiKit.club_marker(str(g["opp"]), CREST)
				c.mouse_filter = Control.MOUSE_FILTER_IGNORE
				_crests.append(c)
				add_child(c)
		resized.connect(_place)

	## Game i's column: where it starts and how wide it is.
	func _column(i: int) -> Vector2:
		var finals := _games.filter(func(g: Dictionary) -> bool: return bool(g["final"])).size()
		var apart := APART if finals > 0 and finals < _games.size() else 0.0
		var each := minf((size.x - apart) / _games.size(), WIDEST)
		return Vector2(floorf(i * each) + (apart if bool(_games[i]["final"]) else 0.0), floorf(each))

	## Stands each guernsey under its bar.
	func _place() -> void:
		for i in range(_crests.size()):
			var at := _column(i)
			(_crests[i] as Control).size = Vector2(CREST, CREST)
			(_crests[i] as Control).position = Vector2(at.x + (at.y - CREST) / 2.0, size.y - CREST).round()

	## The game under the pointer in words.
	func _get_tooltip(at: Vector2) -> String:
		for i in range(_games.size()):
			var c := _column(i)
			if at.x >= c.x and at.x < c.x + c.y:
				var g: Dictionary = _games[i]
				var m := int(g["margin"])
				var how := "a draw" if m == 0 else ("won by %d" % m if m > 0 else "lost by %d" % -m)
				return "%s v %s, %s" % [str(g["label"]), GameDB.club_short(str(g["opp"])), how]
		return ""

	## How wide a game's margin is written.
	func _wide(g: Dictionary, fs: int) -> float:
		return UiKit.BOLD.get_string_size(str(absi(int(g["margin"]))), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x

	func _draw() -> void:
		if _games.is_empty():
			return
		var fs := UiKit.px(UiKit.FINE)
		var line := UiKit.BOLD.get_ascent(fs) + 3.0
		var up := LEAST
		var down := LEAST
		for g in _games:
			up = maxf(up, float(g["margin"]))
			down = maxf(down, -float(g["margin"]))
		var foot := CREST + UiKit.Space.TIGHT if not _crests.is_empty() else 0.0
		var k := (size.y - foot - line * 2.0) / (up + down)
		var middle := roundf(line + up * k)
		var said := true
		for g in _games:
			said = said and _wide(g, fs) <= _column(0).y - 1.0
		# Too many games for a number on each: the best win and the worst loss named over and under the
		# chart say theirs, finals left out as they are there.
		var best := 0
		var worst := 0
		for g in _games:
			if not bool(g["final"]):
				best = maxi(best, int(g["margin"]))
				worst = mini(worst, int(g["margin"]))
		for i in range(_games.size()):
			var at := _column(i)
			if i > 0 and bool(_games[i]["final"]) and not bool(_games[i - 1]["final"]):
				draw_rect(Rect2(at.x - roundf(APART / 2.0), 0, 1.0, size.y), UiKit.OUTLINE)
			var m := float(_games[i]["margin"])
			var wide := maxf(3.0, at.y - (4.0 if at.y >= 20.0 else 2.0))
			var tall := roundf(absf(m) * k * grown)
			if m == 0.0:
				draw_rect(Rect2(at.x, middle - 2.0, wide, 5.0), UiKit.MUTED)
				continue
			draw_rect(Rect2(at.x, middle - tall if m > 0.0 else middle + 1.0, wide, tall), UiKit.GOOD if m > 0.0 else UiKit.BAD)
			var named := not bool(_games[i]["final"]) and (int(m) == best or int(m) == worst)
			if said or named:
				var y := middle - tall - 3.0 if m > 0.0 else middle + tall + line
				var across := _wide(_games[i], fs)
				var x := clampf(at.x + (wide - across) / 2.0, 0.0, maxf(0.0, size.x - across))
				draw_string(UiKit.BOLD, Vector2(roundf(x), y), str(int(absf(m))),
						HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiKit.TEXT)
		var last := _column(_games.size() - 1)
		draw_rect(Rect2(0, middle, last.x + last.y, 1.0), UiKit.TEXT)


## The board's mood on its five steps, from trouble to very secure, filled up to where it
## stands.
class Mood extends Control:
	var _step := 0

	func _init(step: int) -> void:
		name = "BoardMood"
		_step = step
		custom_minimum_size = Vector2(60, 10)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var n := MOODS.size()
		var ink := UiKit.GOOD if _step >= 3 else (UiKit.TEXT if _step == 2 else UiKit.BAD)
		var each := (size.x + UiKit.Space.THIN) / n
		for i in range(n):
			draw_rect(Rect2(floorf(i * each), 0, floorf(each) - UiKit.Space.THIN, size.y), ink if i <= _step else UiKit.INK)


# ---------------------------------------------------------------------------
# What it says
# ---------------------------------------------------------------------------
## The line under the premiers. With no premiers (the finals were not played)
## it gives only your finish: the club name once came out blank, leaving
## " take the flag. We finished 7th." under "Grand Final: not played".
static func summary_text(premier: String, mine_won: bool, finish: String) -> String:
	if premier == "":
		return "We finished %s." % finish
	if mine_won:
		return "Premiership!"
	return "%s take the flag. We finished %s." % [GameDB.club_name(premier), finish]


## "Fremantle 19.12 (126)  d.  Brisbane 8.13 (61)": the premiers first,
## whichever end they were at (the line once always put the home side first).
## Level after extra time, the side that advances on ladder position is named.
static func gf_text(gf: Dictionary, winner: String) -> String:
	var codes := [str(gf["home"]), str(gf["away"])]
	var sc: Array = gf["score"]
	var won := 0 if int(sc[0]) >= int(sc[1]) else 1
	if winner == codes[1] or (winner == "" and int(sc[1]) > int(sc[0])):
		won = 1
	elif winner == codes[0]:
		won = 0
	var sides := [won, 1 - won]
	var extra := "  (level - %s advance on ladder position)" % GameDB.club_short(codes[won]) \
			if bool(gf.get("decided_on_ladder", false)) else ""
	return "%s %s  d.  %s %s%s" % [
			GameDB.club_name(codes[sides[0]]),
			UiKit.scoreline(int(gf["goals"][sides[0]]), int(gf["behinds"][sides[0]])),
			GameDB.club_name(codes[sides[1]]),
			UiKit.scoreline(int(gf["goals"][sides[1]]), int(gf["behinds"][sides[1]])), extra]


## Your club's results this season.
func _my_results() -> Array:
	var out := []
	for res in GameState.season_log:
		if GameState.is_my_match(res):
			out.append(res)
	return out


## Your season's figures from your results and ladder row.
func _season_stats(mine: Array) -> Dictionary:
	return season_stats(mine, GameState.my_ladder_row(), GameState.my_club)


## The season's facts, every one over the home-and-away season (the ladder's
## games), as the page labels them: points for and against and percentage
## are the ladder's, so the margins, the streak and the goals leave the finals
## out too. `mine` is your results in order, finals last.
static func season_stats(mine: Array, lr: Dictionary, me: String) -> Dictionary:
	var ha_games := mini(mine.size(), int(lr.get("p", mine.size())))
	var fin := {"n": 0, "w": 0, "l": 0, "d": 0, "pf": 0, "pa": 0}
	for res in mine.slice(ha_games):
		var at_home: bool = str(res["home"]) == me
		var us := int(res["score"][0 if at_home else 1])
		var them := int(res["score"][1 if at_home else 0])
		fin["n"] += 1
		fin["pf"] += us
		fin["pa"] += them
		fin["w" if us > them else ("l" if us < them else "d")] += 1
	mine = mine.slice(0, ha_games)
	var best := 0
	var worst := 0
	var best_code := ""
	var worst_code := ""
	var streak := 0
	var run := 0
	var goals := 0
	for res in mine:
		var home_is_me: bool = str(res["home"]) == me
		var s: Array = res["score"]
		var mine_score: int = int(s[0]) if home_is_me else int(s[1])
		var theirs: int = int(s[1]) if home_is_me else int(s[0])
		var margin := mine_score - theirs
		var opp: String = str(res["away"]) if home_is_me else str(res["home"])
		goals += int(res["goals"][0]) if home_is_me else int(res["goals"][1])
		if margin > best:
			best = margin
			best_code = opp
		if margin < worst:
			worst = margin
			worst_code = opp
		if margin > 0:
			run += 1
			streak = maxi(streak, run)
		else:
			run = 0
	return {
		"pf": int(lr.get("pf", 0)), "pa": int(lr.get("pa", 0)),
		"pct": float(lr.get("pct", 0.0)), "best_margin": best, "worst_margin": absi(worst),
		"best_code": best_code, "worst_code": worst_code,
		"best_opp": GameDB.club_short(best_code) if best_code != "" else "-",
		"worst_opp": GameDB.club_short(worst_code) if worst_code != "" else "-",
		"streak": streak, "goals": goals, "finals": fin,
	}


## The finals on their own short line over the games (director
## 2026-11-10); "" when you played none.
static func finals_line(stats: Dictionary) -> String:
	var fin: Dictionary = stats.get("finals", {})
	if int(fin.get("n", 0)) == 0:
		return ""
	# Wins-losses as the record above it says them ("14-9"), a draw only when there was one.
	var drawn := "-%d" % int(fin["d"]) if int(fin["d"]) > 0 else ""
	return "Finals: %d-%d%s (%d for, %d against)" % [int(fin["w"]), int(fin["l"]), drawn,
			int(fin["pf"]), int(fin["pa"])]


## n with its ordinal suffix (11th to 13th included), or "unranked" for 0 and below.
func _ordinal(n: int) -> String:
	if n <= 0:
		return "unranked"
	var suffix := "th"
	match n % 10:
		1: suffix = "st"
		2: suffix = "nd"
		3: suffix = "rd"
	if n % 100 in [11, 12, 13]:
		suffix = "th"
	return "%d%s" % [n, suffix]


# ---------------------------------------------------------------------------
# On to the draft
# ---------------------------------------------------------------------------
## The draft button: when a pick of yours has no senior list spot, the sheet
## says so first (DraftSpotsSheet); otherwise the draft starts.
func _on_intake_draft() -> void:
	if GameState.is_sacked() or ClubMoves.letter_open(GameState):
		Router.replace("hub")
		return
	if DraftSpotsSheet.needed():
		DraftSpotsSheet.open(self, _start_intake_draft)
		return
	_start_intake_draft()


## Continue the career under a loading cover: run the intake draft, or roll on
## directly to the next season when the prospect pool is empty.
func _start_intake_draft() -> void:
	# The rollover takes a couple of seconds on a phone: the cover and its
	# line go up first (ScreenTransition), and the next screen joins it.
	ScreenTransition.run("Starting the new season...", func():
		# The draft screen opens next: a rival's bid on our son before our
		# first pick waits for our answer there (row 214 part C).
		Draft.ask_bids = true
		if GameState.begin_intake_draft():
			Router.go("draft")
			return
		Draft.ask_bids = false
		if GameState.start_next_season():
			Router.replace("hub"))
