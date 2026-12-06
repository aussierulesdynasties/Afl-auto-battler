extends Control
## End-of-season wrap-up: who won the flag, how your list went, and the final
## ladder.

## The page's column.
var _root: VBoxContainer
## Awards night's overlay, while it is open.
var _awards_overlay: Control
## The open Awards program sheet.
var _awards_program: Control = null   # the Awards program sheet, while it is open
# The page has been seen once this visit: a resize rebuilds it without its
# arrival. While awards night is up the arrival waits for it to close.
## True once the page has arrived this visit.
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

	_root = UiKit.vbox(UiKit.Space.EASY)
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


## Back: closes the intro, the spots sheet, the Awards program or awards night (skipping the
## older reveal) in turn; true when it closed something.
func handle_back() -> bool:
	if FirstVisitIntro.close_open(self):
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


## The first build of this visit, with awards night out of the way: its
## figures count up and its results fade in (Reduced motion: all at once).
func arriving() -> bool:
	return not _settled and not _awards_up


## The page's width inside its margins, at least 240.
func _content_width() -> float:
	return maxf(240.0, UiKit.view_width(self) - 28.0)


## Builds the review: the premiership, your season, the final ladder, the board, awards,
## history, club achievements and the actions.
func _build() -> void:
	UiKit.clear(_root)
	var season: Season = GameState.season
	_root.add_child(UiKit.top_bar("Season Review", true))
	# Everything under the top bar scrolls: on a phone the review runs well
	# past one screen, and its actions sit at the bottom.
	var page := UiKit.vbox(UiKit.Space.EASY)
	page.name = "ReviewPage"
	_root.add_child(UiKit.scroll(page))

	# --- premiership --------------------------------------------------------
	var champ := UiKit.panel(UiKit.PANEL_ALT, UiKit.SECTION, 12)
	page.add_child(champ)
	var cv := UiKit.vbox(UiKit.Space.TIGHT)
	champ.add_child(cv)
	var premier := str(season.finals.get("premier", ""))
	var runner := str(season.finals.get("runner_up", ""))
	cv.add_child(UiKit.lbl("%d Premiers" % GameState.season_year, 14, UiKit.TEXT, true))
	var champ_row := UiKit.hbox(UiKit.Space.ROOM)
	champ_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cv.add_child(champ_row)
	if premier != "":
		var champ_badge := UiKit.club_badge(premier, 22, false, true)
		StatsSide.badge(champ_badge, premier, true)   # the premiers in their own colour, bold
		champ_row.add_child(champ_badge)
	var mine_won: bool = premier == GameState.my_club
	cv.add_child(UiKit.lbl("Grand Final: %s" % _gf_line(season), UiKit.BODY, UiKit.TEXT, true))
	cv.add_child(UiKit.lbl(summary_text(premier, mine_won, _ordinal(GameState.my_position())),
			UiKit.SMALL, UiKit.GOOD if mine_won else UiKit.TEXT))
	if arriving():
		UiKit.reveal(champ)

	# --- your season --------------------------------------------------------
	var narrow := _content_width() < 720.0
	var body: BoxContainer
	if narrow:
		body = UiKit.vbox(UiKit.Space.ROOM)
	else:
		body = UiKit.hbox(UiKit.Space.ROOM)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(body)

	var mine := _my_results()
	var stats := _season_stats(mine)

	var left := UiKit.panel(UiKit.PANEL, UiKit.Space.LOOSE)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(left)
	# Your season leads the review: your colour as a rule down its left (the
	# ladder's "mine" mark), your club bold beside its guernsey, and the one
	# headline fact, where you finished, big, bold and in your colour.
	var lsb := (left.get_theme_stylebox("panel") as StyleBoxFlat).duplicate() as StyleBoxFlat
	lsb.border_width_left = 4
	lsb.border_color = UiKit.club_vivid(GameState.my_club)
	lsb.corner_radius_top_left = 0
	lsb.corner_radius_bottom_left = 0
	left.add_theme_stylebox_override("panel", lsb)
	var lv := UiKit.vbox(UiKit.Space.SNUG)
	left.add_child(lv)
	var mine_badge := UiKit.club_badge(GameState.my_club, 20)
	StatsSide.badge(mine_badge, GameState.my_club, true)
	lv.add_child(mine_badge)
	var finish := UiKit.lbl("Finished %s" % _ordinal(GameState.my_position()),
			24, StatsSide.mine_ink(), true)
	finish.name = "SeasonFinish"
	lv.add_child(finish)
	var record := GameState.my_record()
	var pts := int(GameState.my_ladder_row().get("pts", 0))
	var rec := UiKit.lbl("%s   -   %d pts" % [record, pts], 14, UiKit.TEXT)
	rec.name = "SeasonRecord"
	lv.add_child(rec)
	if arriving():
		# Coming in, your finish climbs from the foot of the ladder and your
		# points count up, as the hub's and the ladder's do.
		UiKit.count_up(finish, GameState.my_position(), func(n): return "Finished %s" % _ordinal(n),
				UiKit.Motion.DUR_COUNT, season.ladder.size())
		UiKit.count_up(rec, pts, func(n): return "%s   -   %d pts" % [record, n])
	lv.add_child(UiKit.spacer(UiKit.Space.TIGHT))
	# Every fact below is the ladder's season, finals left out (bug-bash 4,
	# 2026-11-10): said once, as the game-by-game strip's label is.
	var ha := UiKit.lbl("Home and away", 12, UiKit.MUTED, true)
	ha.name = "SeasonFactsLabel"
	lv.add_child(ha)
	# Each fact beside its figure, not a panel apart (director, 2026-10-14).
	var facts := GridContainer.new()
	facts.name = "SeasonFacts"
	facts.columns = 2
	facts.add_theme_constant_override("h_separation", UiKit.Space.WIDE)
	facts.add_theme_constant_override("v_separation", UiKit.Space.SNUG)
	facts.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	lv.add_child(facts)
	for row in [
			["Points for", str(stats["pf"]), int(stats["pf"]), func(n): return str(n)],
			["Points against", str(stats["pa"]), int(stats["pa"]), func(n): return str(n)],
			["Percentage", "%.1f%%" % stats["pct"], roundi(float(stats["pct"]) * 10.0),
					func(n): return "%.1f%%" % (n / 10.0)],
			["Best win", "No wins" if str(stats["best_opp"]) == "-" else "%d pt%s (%s)" % [stats["best_margin"], "" if int(stats["best_margin"]) == 1 else "s", stats["best_opp"]]],
			["Worst loss", "No losses" if str(stats["worst_opp"]) == "-" else "%d pt%s (%s)" % [stats["worst_margin"], "" if int(stats["worst_margin"]) == 1 else "s", stats["worst_opp"]]],
			["Longest win streak", "%d %s" % [stats["streak"], "game" if int(stats["streak"]) == 1 else "games"]],
			["Goals kicked", str(stats["goals"]), int(stats["goals"]), func(n): return str(n)],
	]:
		facts.add_child(UiKit.line(row[0], 12, UiKit.MUTED))
		var fig := UiKit.line(row[1], UiKit.SECONDARY, UiKit.TEXT, true)
		facts.add_child(fig)
		if arriving() and row.size() > 2:
			# The season's totals count up (a margin or a streak is simply there).
			UiKit.count_up(fig, int(row[2]), row[3])
	var fl := finals_line(stats)
	if fl != "":
		lv.add_child(UiKit.spacer(UiKit.Space.SLIM))
		var fin_lbl := UiKit.lbl(fl, 12, UiKit.TEXT)
		fin_lbl.name = "SeasonFinalsLine"
		lv.add_child(fin_lbl)

	lv.add_child(UiKit.spacer(UiKit.Space.CLOSE))
	lv.add_child(UiKit.lbl("Game by game", 12, UiKit.MUTED, true))
	lv.add_child(_form_strip(mine))

	# --- final ladder -------------------------------------------------------
	var right := UiKit.panel(UiKit.PANEL, UiKit.Space.LOOSE)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(right)
	var rv := UiKit.vbox(UiKit.Space.TIGHT)
	right.add_child(rv)
	rv.add_child(UiKit.lbl("Final Ladder", UiKit.NAME, StatsSide.mine_ink(), true))
	var ladder_w := _content_width() - 24.0 if narrow else (_content_width() * 0.5)
	# At full height: the page scrolls, not the ladder inside it.
	rv.add_child(UiKit.ladder_table(season.ladder_sorted(), GameState.my_club, ladder_w, 0, true,
			season.finalists()))

	# --- the board -----------------------------------------------------------
	var verdict := str(GameState.board.get("verdict", ""))
	if verdict != "" and season.is_season_over():
		var bp := UiKit.panel(UiKit.PANEL, UiKit.Space.ROOM, 8)
		bp.name = "BoardVerdict"
		var bv := UiKit.vbox(UiKit.Space.THIN)
		bp.add_child(bv)
		var hist: Array = GameState.board.get("history", [])
		var last: Dictionary = hist[hist.size() - 1] if not hist.is_empty() else {}
		bv.add_child(UiKit.lbl("The board: %s" % verdict, UiKit.NAME,
				UiKit.GOOD if bool(last.get("met", false)) else UiKit.BAD, true))
		bv.add_child(UiKit.lbl("Goal: %s  -  %s  -  the board is %s" % [str(last.get("goal", "")),
				"met" if bool(last.get("met", false)) else "missed", GameState.board_state().to_lower()], 13, UiKit.MUTED))
		page.add_child(bp)
		if arriving():
			UiKit.reveal(bp)

	# --- awards -------------------------------------------------------------
	if not GameState.season_awards.is_empty():
		page.add_child(_awards_panel())


	# --- history -------------------------------------------------------------
	var history_lines := GameState.history_record_lines()
	var honours := GameState.recent_honours(5)
	if not history_lines.is_empty() or not honours.is_empty():
		var hp := UiKit.panel(UiKit.PANEL, UiKit.Space.LOOSE)
		hp.name = "HistoryRecords"
		page.add_child(hp)
		var hv := UiKit.vbox(UiKit.Space.SNUG)
		hp.add_child(hv)
		hv.add_child(UiKit.lbl("History & records", UiKit.NAME, StatsSide.mine_ink(), true))
		for line in history_lines:
			hv.add_child(UiKit.lbl(str(line), UiKit.SECONDARY, UiKit.TEXT))
		if not honours.is_empty():
			hv.add_child(UiKit.spacer(UiKit.Space.TIGHT))
			hv.add_child(UiKit.lbl("Recent premiers", 12, UiKit.TEXT, true))
			for h in honours:
				var premier_code := str((h as Dictionary).get("premier", ""))
				if premier_code != "":
					hv.add_child(UiKit.lbl("%d  %s" % [int((h as Dictionary).get("year", 0)),
							GameDB.club_name(premier_code)], 13, StatsSide.ink(premier_code),
							premier_code == GameState.my_club))

	# --- club achievements ----------------------------------------------------
	page.add_child(_achievements_panel())

	# --- actions ------------------------------------------------------------
	var ctrl: BoxContainer
	if _content_width() < 460.0:
		ctrl = UiKit.vbox(UiKit.GAP)
	else:
		ctrl = UiKit.hbox(UiKit.GAP)
	page.add_child(ctrl)

	# The season ends the way the real AFL year does: with the national draft.
	# Sacked: the next move is made on the Hub (a job, or retirement), so the
	# draft waits there.
	# A rival board's letter waits on the Hub too: it is answered before the off-season opens.
	var letter := ClubMoves.letter(GameState) if ClubMoves.letter_open(GameState) else {}
	var draft_text := "%d National Draft" % GameState.season_year
	if GameState.is_sacked():
		draft_text = "Back"
	elif not letter.is_empty():
		draft_text = "Read the letter from %s" % GameDB.club_short(str(letter["code"]))
	var draft_btn := UiKit.btn(draft_text, UiKit.HEADING, true)
	draft_btn.name = "NationalDraft"
	draft_btn.custom_minimum_size = Vector2(0, 48)
	draft_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	draft_btn.pressed.connect(_on_intake_draft)
	ctrl.add_child(draft_btn)

	# No New Career here (director, 2026-11-25: "Remove the button"): it
	# started a 2026 career on the spot and replaced the save without asking.
	# A new career starts from the main menu or Options, which ask first.
	var menu := UiKit.btn("Main Menu", UiKit.NAME)
	menu.name = "MainMenu"
	menu.custom_minimum_size = Vector2(0, 48)
	menu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu.pressed.connect(func(): Router.to_main_menu())
	ctrl.add_child(menu)


## The Grand Final in words, or "not played".
func _gf_line(season: Season) -> String:
	var weeks: Array = season.finals.get("weeks", [])
	if weeks.is_empty():
		return "not played"
	var last: Array = weeks[weeks.size() - 1]
	if last.is_empty():
		return "not played"
	var gf: Dictionary = last[0]
	var winner := str((season.finals.get("slots", {}) as Dictionary).get("W_GF", ""))
	return gf_text(gf, winner)


## The line under the Grand Final. With no premiers (the finals were not played)
## it gives only your finish: the club name once came out blank, leaving
## " take the flag. You finished 7th." under "Grand Final: not played".
static func summary_text(premier: String, mine_won: bool, finish: String) -> String:
	if premier == "":
		return "You finished %s." % finish
	if mine_won:
		return "PREMIERSHIP!"
	return "%s take the flag. You finished %s." % [GameDB.club_name(premier), finish]


## "Fremantle 19.12 (126)  d.  Brisbane 8.13 (61)": the premiers first,
## whichever end they were at (the line once always put the home side first).
## Level after extra time, the side that advances on ladder position is named.
static func gf_text(gf: Dictionary, winner: String) -> String:
	var sides := [0, 1]
	var codes := [str(gf["home"]), str(gf["away"])]
	var sc: Array = gf["score"]
	var won := 0 if int(sc[0]) >= int(sc[1]) else 1
	if winner == codes[1] or (winner == "" and int(sc[1]) > int(sc[0])):
		won = 1
	elif winner == codes[0]:
		won = 0
	sides = [won, 1 - won]
	var extra := "  (level - %s advance on ladder position)" % GameDB.club_short(codes[won]) 			if bool(gf.get("decided_on_ladder", false)) else ""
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
## games), as the panel labels them: points for and against and percentage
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
	var best_opp := "-"
	var worst_opp := "-"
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
			best_opp = GameDB.club_short(opp)
		if margin < worst:
			worst = margin
			worst_opp = GameDB.club_short(opp)
		if margin > 0:
			run += 1
			streak = maxi(streak, run)
		else:
			run = 0
	return {
		"pf": int(lr.get("pf", 0)), "pa": int(lr.get("pa", 0)),
		"pct": float(lr.get("pct", 0.0)), "best_margin": best,
		"worst_margin": absi(worst), "best_opp": best_opp, "worst_opp": worst_opp,
		"streak": streak, "goals": goals, "finals": fin,
	}


## The finals on their own short line under the home-and-away facts (director
## 2026-11-10); "" when you played none.
static func finals_line(stats: Dictionary) -> String:
	var fin: Dictionary = stats.get("finals", {})
	if int(fin.get("n", 0)) == 0:
		return ""
	# Wins-losses as the record above it says them ("14-9"), a draw only when there was one.
	var drawn := "-%d" % int(fin["d"]) if int(fin["d"]) > 0 else ""
	return "Finals: %d-%d%s (%d for, %d against)" % [int(fin["w"]), int(fin["l"]), drawn,
			int(fin["pf"]), int(fin["pa"])]


## W/L/D chips for every game you played. Up to 28 of them, so they wrap.
func _form_strip(mine: Array) -> Control:
	var grid := GridContainer.new()
	grid.columns = 8 if _content_width() < 420.0 else 12
	grid.add_theme_constant_override("h_separation", UiKit.Space.THIN)
	grid.add_theme_constant_override("v_separation", UiKit.Space.THIN)
	for res in mine:
		var home_is_me: bool = str(res["home"]) == GameState.my_club
		var s: Array = res["score"]
		var mine_score: int = int(s[0]) if home_is_me else int(s[1])
		var theirs: int = int(s[1]) if home_is_me else int(s[0])
		var letter := "D"
		var col := UiKit.MUTED
		if mine_score > theirs:
			letter = "W"
			col = UiKit.GOOD
		elif theirs > mine_score:
			letter = "L"
			col = UiKit.BAD
		var c := UiKit.chip(letter, col)
		c.custom_minimum_size = Vector2(24, 20)
		grid.add_child(c)
	return grid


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


# ---------------------------------------------------------------------------
# Awards night
# ---------------------------------------------------------------------------
## The awards panel: the night's winners, your best and fairest, the All-Australian team, league
## records and the honour roll.
func _awards_panel() -> Control:
	var aw: Dictionary = GameState.season_awards
	var panel := UiKit.panel(UiKit.PANEL, UiKit.Space.LOOSE)
	panel.name = "AwardsPanel"
	var v := UiKit.vbox(UiKit.Space.SNUG)
	panel.add_child(v)
	var awards_head := UiKit.heading("%d awards" % int(aw.get("year", GameState.season_year)), 22)
	awards_head.add_theme_color_override("font_color", StatsSide.mine_ink())
	v.add_child(awards_head)
	var replay := UiKit.btn("Replay awards", UiKit.BODY)
	replay.name = "ReplayAwards"
	replay.custom_minimum_size.y = 44
	replay.pressed.connect(func(): _awards_overlay = SeasonAwards.open(self))
	# A season with AFL Awards night replays both nights, each from its start
	# (awards season spec 4.1).
	# Brownlow night, in Grand Final week, replays on its own; the night after
	# the Grand Final then holds your club's awards alone.
	var year := int(aw.get("year", GameState.season_year))
	if AwardsNight.held(year):
		replay.text = "Replay Brownlow night"
		var night := UiKit.btn("Replay AFL Awards night", UiKit.BODY)
		night.name = "ReplayAwardsNight"
		night.custom_minimum_size.y = 44
		night.pressed.connect(_replay_awards_night.bind(year))
		v.add_child(night)
		if BrownlowNight.came(year):
			replay.text = "Replay " + BestAndFairest.award_name(GameState.my_club)
			var brownlow_night := UiKit.btn("Replay Brownlow night", UiKit.BODY)
			brownlow_night.name = "ReplayBrownlowNight"
			brownlow_night.custom_minimum_size.y = 44
			brownlow_night.pressed.connect(_replay_brownlow_night)
			v.add_child(brownlow_night)
	# Your club's night, after the match that ended your season, replays on
	# its own too (spec 4.5); then the night after the Grand Final has nothing
	# left, and Replay awards goes.
	if ClubNight.came(year) and SeasonAwards.has_night("club"):
		var club_night := UiKit.btn("Replay %s night" % BestAndFairest.award_name(GameState.my_club), UiKit.BODY)
		club_night.name = "ReplayClubNight"
		club_night.custom_minimum_size.y = 44
		club_night.pressed.connect(_replay_club_night)
		v.add_child(club_night)
	if SeasonAwards.has_night("season"):
		v.add_child(replay)
	var intro := UiKit.lbl("Awards night", UiKit.SECONDARY, UiKit.MUTED)
	v.add_child(intro)
	var brownlow: Array = aw.get("brownlow", [])
	var medallists := Awards.brownlow_medallists(aw)
	for m in medallists:
		v.add_child(_award_line("Brownlow Medal" if medallists.size() == 1 else "Brownlow Medal (joint)", m,
				"%d votes" % int(m["votes"]), true))
	if not brownlow.is_empty():
		var rest := []
		for r in brownlow.slice(0, 5):
			var tag := " (ineligible)" if not bool(r.get("brownlow_eligible", true)) else ""
			rest.append("%s %d%s" % [GameState.award_name(r), int(r["votes"]), tag])
		v.add_child(_small("Vote count: " + ", ".join(rest)))
	var coaches: Array = aw.get("coaches_award", [])
	if not coaches.is_empty():
		v.add_child(_award_line("Coaches Award", coaches[0], "%d votes" % int(coaches[0]["coaches"]), true))
		var crest := []
		for r in coaches.slice(1, 5): crest.append("%s %d" % [GameState.award_name(r), int(r["coaches"])])
		v.add_child(_small("Then: " + ", ".join(crest)))
	var coleman: Array = aw.get("coleman", [])
	if not coleman.is_empty():
		v.add_child(_award_line("Coleman Medal", coleman[0], "%d goals" % int(coleman[0]["goals"]), true))
		var rest2 := []
		for r in coleman.slice(1, 3):
			rest2.append("%s %d" % [GameState.award_name(r), int(r["goals"])])
		v.add_child(_small("Then: " + ", ".join(rest2)))
	var rising: Array = aw.get("rising_star", [])
	if not rising.is_empty():
		v.add_child(_award_line("Rising Star", rising[0], "age %d" % int(rising[0]["age"]), false))
	var fist: Array = aw.get("golden_fist", [])
	if not fist.is_empty():
		var gf := _award_line(Awards.golden_fist_name(int(aw.get("year", GameState.season_year))), fist[0], Awards.golden_fist_line(fist[0]), true)
		gf.name = "GoldenFist"
		v.add_child(gf)
		var frest := []
		for r in fist.slice(1, 3):
			frest.append("%s (%s)" % [GameState.award_name(r), Awards.golden_fist_line(r)])
		if not frest.is_empty():
			v.add_child(_small("Then: " + ", ".join(frest)))
	var norm_smith: Dictionary = aw.get("norm_smith", {})
	if not norm_smith.is_empty():
		var ns := _award_line("Norm Smith Medal", norm_smith, str(norm_smith.get("line", "")), true)
		ns.name = "NormSmithMedal"
		v.add_child(ns)
	var mine: Array = (aw.get("best_and_fairest", {}) as Dictionary).get(GameState.my_club, [])
	if not mine.is_empty():
		var bf := []
		for r in mine:
			bf.append("%s (%d)" % [GameState.award_name(r), int(r["bf"])])
		v.add_child(UiKit.lbl(BestAndFairest.heading(GameState.my_club, GameDB.club_name(GameState.my_club)), UiKit.BODY, StatsSide.mine_ink(), true))
		v.add_child(_small(", ".join(bf)))
	var aa: Array = aw.get("all_australian", [])
	if not aa.is_empty():
		v.add_child(UiKit.lbl("All-Australian team", UiKit.BODY, StatsSide.mine_ink(), true))
		for slot in [["RUCK", "Ruck"], ["MID", "Midfield"], ["DEF", "Defence"], ["FWD", "Forwards"], ["BENCH", "Interchange"]]:
			var names := []
			for r in aa:
				if str(r["slot"]) == str(slot[0]):
					var mine_tag := "*" if str(r["club"]) == GameState.my_club else ""
					names.append("%s%s (%s)" % [GameState.award_name(r), mine_tag, GameDB.club_short(str(r["club"]))])
			v.add_child(_small("%s: %s" % [str(slot[1]), ", ".join(names)]))
	var rec := GameState.records
	if not rec.is_empty():
		v.add_child(UiKit.lbl("League records", UiKit.BODY, StatsSide.mine_ink(), true))
		for row in [["most_goals", "Most goals in a season", "goals"],
				["most_votes", "Most Brownlow votes", "votes"],
				["highest_score", "Highest score", "pts"],
				["biggest_win", "Biggest win", "pts"]]:
			var r: Dictionary = rec.get(str(row[0]), {})
			if r.is_empty():
				continue
			var who := GameState.award_name(r) + " (%s)" % GameDB.club_short(str(r["club"])) if r.has("id") \
					else "%s v %s" % [GameDB.club_short(str(r["club"])), GameDB.club_short(str(r.get("opp", "")))]
			v.add_child(_small("%s: %d %s - %s, %d" % [str(row[1]), int(r["value"]), str(row[2]), who, int(r["year"])]))
	if GameState.honour_roll.size() > 1:
		v.add_child(UiKit.lbl("Honour roll", UiKit.BODY, StatsSide.mine_ink(), true))
		for h in GameState.honour_roll:
			var b: Array = h.get("brownlow", [])
			var ns_rows: Array = h.get("norm_smith", [])
			var ns_part := "  ·  Norm Smith %s" % GameState.award_name(ns_rows[0]) if not ns_rows.is_empty() else ""
			v.add_child(_small("%d  Premiers %s  ·  Brownlow %s%s  ·  you finished %s" % [int(h["year"]),
					GameDB.club_short(str(h["premier"])),
					GameState.award_name(b[0]) if not b.is_empty() else "-", ns_part,
					_ordinal(int(h.get("my_position", 0)))]))
	var ceremony := UiKit.btn("Open awards program", UiKit.BODY, false)
	ceremony.name = "AwardsProgram"
	ceremony.custom_minimum_size.y = 44
	ceremony.pressed.connect(_open_awards_program)
	v.add_child(ceremony)
	return panel


## An award's line: title, winner, club and detail, in his club's ink (bold for yours).
func _award_line(title: String, row: Dictionary, detail: String, big: bool) -> Control:
	var mine := str(row["club"]) == GameState.my_club
	var l := UiKit.lbl("%s: %s (%s), %s" % [title, GameState.award_name(row),
			GameDB.club_name(str(row["club"])), detail], 16 if big else 14,
			StatsSide.ink(str(row["club"])), mine)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


# ---------------------------------------------------------------------------
# Club achievements
# ---------------------------------------------------------------------------
## The achievements this season unlocked (yours and every club's), then your
## club's two that are still to come.
func _achievements_panel() -> Control:
	var unlocked: Dictionary = GameState.achievements
	var panel := UiKit.panel(UiKit.PANEL, UiKit.Space.LOOSE)
	panel.name = "AchievementsPanel"
	var v := UiKit.vbox(UiKit.Space.SNUG)
	panel.add_child(v)
	var ach_head := UiKit.heading("Achievements", 22)
	ach_head.add_theme_color_override("font_color", StatsSide.mine_ink())
	v.add_child(ach_head)
	var shown := 0
	for d in Achievements.DEFINITIONS:
		var id := str(d["id"])
		var got: Dictionary = unlocked.get(id, {})
		if got.is_empty() or int(got.get("year", 0)) != GameState.season_year:
			continue
		shown += 1
		var club := str(got.get("club", GameState.my_club))
		var mine := club == GameState.my_club
		var who := "You" if Achievements.is_coach(d) else GameDB.club_name(club)
		var l := UiKit.lbl("%s - %s" % [who, str(d["name"])], 15, StatsSide.ink(club), mine)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(l)
		v.add_child(_small(str(d["desc"])))
	if shown == 0:
		v.add_child(_small("None unlocked this season."))
	var forge: Array = []
	if bool((GameDB.clubs.get(GameState.my_club, {}) as Dictionary).get("custom", false)):
		forge = [GameState.my_club]
	for d in Achievements.for_code(GameState.my_club, forge):
		if not unlocked.has(str(d["id"])):
			v.add_child(_small("Still to come - %s: %s" % [str(d["name"]), str(d["desc"])]))
	return panel


## A fine line. With a club, in its colour where it reads (the quiet grey where
## it does not), and bold when it is yours.
func _small(text: String, club := "") -> Label:
	var ink := StatsSide.ink(club) if club != "" else UiKit.MUTED
	var l := UiKit.lbl(text, 12, UiKit.MUTED if ink == UiKit.TEXT else ink, club != "" and club == GameState.my_club)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## Opens the Awards program: the Brownlow top ten, the Rising Star, the Golden Fist, the Coaches
## Award and the rest of the season's honours.
func _open_awards_program() -> void:
	var aw: Dictionary = GameState.season_awards
	if aw.is_empty(): return
	var modal := UiKit.modal_box(self, 560.0)
	var overlay: Control = modal["overlay"]
	overlay.name = "AwardsProgramModal"
	_awards_program = overlay
	var body: VBoxContainer = modal["body"]
	var footer: VBoxContainer = modal["footer"]
	body.add_child(UiKit.heading("%d Awards program" % int(aw.get("year", GameState.season_year)), 22))
	body.add_child(UiKit.lbl("Season honours — settled from the matches already played.", UiKit.SECONDARY, UiKit.MUTED, true))
	var brownlow: Array = aw.get("brownlow", [])
	if not brownlow.is_empty():
		body.add_child(StatsSide.heading("Brownlow Medal"))
		for i in range(mini(10, brownlow.size())):
			var r: Dictionary = brownlow[i]
			var status := " — ineligible" if not bool(r.get("brownlow_eligible", true)) else ""
			body.add_child(_small("%d. %s (%s) — %d votes%s" % [
					i + 1, GameState.award_name(r), GameDB.club_short(str(r["club"])),
					int(r["votes"]), status], str(r["club"])))
	var rising: Array = aw.get("rising_star", [])
	if not rising.is_empty():
		body.add_child(StatsSide.heading("Rising Star"))
		body.add_child(_award_line("Winner", rising[0], "age %d" % int(rising[0]["age"]), true))
	var fist: Array = aw.get("golden_fist", [])
	if not fist.is_empty():
		body.add_child(StatsSide.heading(Awards.golden_fist_name(int(aw.get("year", GameState.season_year)))))
		for i in range(mini(3, fist.size())):
			var r: Dictionary = fist[i]
			body.add_child(_small("%d. %s (%s) — %s" % [i + 1, GameState.award_name(r),
					GameDB.club_short(str(r["club"])), Awards.golden_fist_line(r)], str(r["club"])))
	var coaches: Array = aw.get("coaches_award", [])
	if not coaches.is_empty():
		body.add_child(StatsSide.heading("Coaches Award"))
		for i in range(mini(5, coaches.size())):
			var r: Dictionary = coaches[i]
			body.add_child(_small("%d. %s (%s) — %d votes" % [i + 1, GameState.award_name(r), GameDB.club_short(str(r["club"])), int(r["coaches"])], str(r["club"])))
	var mine: Array = (aw.get("best_and_fairest", {}) as Dictionary).get(GameState.my_club, [])
	if not mine.is_empty():
		body.add_child(StatsSide.heading(BestAndFairest.heading(GameState.my_club, GameDB.club_name(GameState.my_club))))
		for i in range(mine.size()):
			var r: Dictionary = mine[i]
			body.add_child(_small("%d. %s — %d votes" % [i + 1, GameState.award_name(r), int(r["bf"])]))
	var aa: Array = aw.get("all_australian", [])
	if not aa.is_empty():
		body.add_child(StatsSide.heading("All-Australian team"))
		for slot in [["DEF","Defence"],["MID","Midfield"],["RUCK","Ruck"],["FWD","Forwards"],["BENCH","Interchange"]]:
			var names := []
			for r in aa:
				if str(r["slot"]) == str(slot[0]): names.append("%s (%s)" % [GameState.award_name(r), GameDB.club_short(str(r["club"]))])
			body.add_child(_small("%s: %s" % [str(slot[1]), ", ".join(names)]))
	var close := UiKit.btn("Done", UiKit.NAME, true)
	close.custom_minimum_size.y = 48
	close.pressed.connect(func(): overlay.queue_free())
	footer.add_child(close)
