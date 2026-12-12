extends Control
## The State Hub (TODO row 128): a state coach's home, in the hub's template
## (docs/VISUAL_STYLE_GUIDE.md 4.1). His week leads: the match as a poster, or a
## bye; then the board and his last result, his place on the ladder, and the
## one decision pinned above the foot (Sim the week). The foot opens his
## league's ladder, his list, the news and his club's record.
##
## Off the season the decision changes with his career (StateWeek.phase): his
## season over while the AFL's runs on, the off-season, an AFL board's letter,
## the jobs open after a sacking, a joining club's first National Draft, and
## his career's end. Every step is StateJob.step under the loading cover, then
## an autosave. Once he coaches an AFL club the game's own screens take over
## (GameState.resume_screen).

## The page's column, rebuilt by _build.
var _root: VBoxContainer
## The view sheet open over the hub (Ladder, List, News, Club), or null.
var _sheet: Control
## The club whose colours this hub set (UiKit.club_override).
var _club := ""


## Builds the hub, or hands over when there is no state career to show.
func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if GameState.season == null or not (StateJob.on(GameState) or StateJob.over(GameState)):
		Router.replace(GameState.resume_screen() if GameState.season != null else "main")
		return
	var code := StateJob.club(GameState)
	_club = code
	UiKit.club_override = code
	add_child(ClubBackdrop.new().setup(code).live())
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	UiKit.apply_insets(margin, 12)
	add_child(margin)
	_root = UiKit.vbox(UiKit.Space.ROOM)
	margin.add_child(_root)
	get_viewport().size_changed.connect(func():
		if is_inside_tree() and not UiKit.keyboard_resize(self):
			_build())
	_build()


## His club's colours are the hub's alone: leaving for any other screen drops
## them (Back to the title, Main menu, an AFL job).
func _exit_tree() -> void:
	if Router.current() != "state_hub" and UiKit.club_override == _club:
		UiKit.club_override = ""


## Android Back and Escape: a view sheet closes first; otherwise Router's own
## arm goes to the main menu.
func handle_back() -> bool:
	if _sheet != null and is_instance_valid(_sheet):
		_sheet.queue_free()
		_sheet = null
		return true
	return false


## The page's usable width, at least 240 px.
func _content_width() -> float:
	return maxf(240.0, UiKit.view_width(self) - 28.0)


## True when the page is narrower than 680 px.
func _narrow() -> bool:
	return _content_width() < 680.0


## The page: the top bar, the week (or the off-season), the standing, the
## decision and the foot.
func _build() -> void:
	UiKit.clear(_root)
	var phase := StateWeek.phase(GameState)
	var wk := StateWeek.next(GameState)
	_root.add_child(UiKit.top_bar(_title(phase, wk), false))
	var page := UiKit.vbox(UiKit.SECTION)
	var scroll := UiKit.scroll(page)
	scroll.name = "StateHubScroll"
	_root.add_child(scroll)
	var left := page
	if not _narrow() and StateJob.season_of(GameState) != null:
		var cols := UiKit.hbox(UiKit.Space.SPREAD)
		cols.name = "StateHubColumns"
		page.add_child(cols)
		left = UiKit.vbox(UiKit.SECTION)
		left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cols.add_child(left)
		# The ladder ends at its last column (UiKit.ladder_table); the week's
		# poster takes the rest of the width.
		var right := UiKit.vbox(UiKit.Space.CLOSE)
		right.size_flags_horizontal = Control.SIZE_SHRINK_END
		cols.add_child(right)
		right.add_child(_ladder((_content_width() - 28.0) * 0.5))
	match phase:
		StateWeek.SEASON:
			left.add_child(_week(wk))
			left.add_child(UiKit.rule())
			left.add_child(_standing())
		StateWeek.WAIT:
			left.add_child(_season_over())
			left.add_child(UiKit.rule())
			left.add_child(_standing())
		StateWeek.LETTER:
			left.add_child(_season_over())
			left.add_child(UiKit.rule())
			left.add_child(_letter_card())
		StateWeek.OFFERS:
			left.add_child(_season_over())
			left.add_child(UiKit.rule())
			left.add_child(_offers_card())
		StateWeek.OVER:
			left.add_child(_career_over())
		_:
			left.add_child(_season_over())
	if _narrow() and StateJob.season_of(GameState) != null and phase != StateWeek.OVER:
		page.add_child(_ladder(_content_width()))
	var action := _action(phase, wk)
	if action != null:
		_root.add_child(action)
	_root.add_child(_foot())


## "VFL · Round 5", or "VFL · 2027 off-season" once his season is done.
func _title(phase: String, wk: Dictionary) -> String:
	if phase == StateWeek.OVER:
		return "Your coaching career"
	var id := StateJob.league(GameState)
	if phase == StateWeek.SEASON and str(wk.get("label", "")) != "":
		return "%s · %s" % [id, str(wk["label"])]
	if phase == StateWeek.SEASON or phase == StateWeek.WAIT:
		return "%s · %d" % [id, int(GameState.season_year)]
	return "%s · %d off-season" % [id, int(GameState.season_year)]


## This week: the match as a poster, a bye, or his finals over; then the board
## and his last result.
func _week(wk: Dictionary) -> Control:
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.name = "StateWeek"
	var code := StateJob.club(GameState)
	var kind := str(wk.get("kind", ""))
	if kind == "match":
		var home := str(wk["home"]) == code
		var opp := str(wk["away"]) if home else str(wk["home"])
		var line := "%s · %s · %s" % [str(wk["label"]), "Home" if home else "Away", str(wk["ground"])]
		var poster := MatchPoster.new().setup(code, opp, home, line, _narrow())
		UiKit.reveal(poster)
		v.add_child(poster)
	elif kind == "out":
		v.add_child(_hero("Our finals are over", _out_line()))
	else:
		var next := str(wk.get("next", ""))
		var head := "Bye this week"
		var s := StateJob.season_of(GameState)
		if s != null and s.round_index == 0 and not s.weeks.is_empty():
			# His league's round 1 is still weeks off: no bye, the season has not begun.
			var n := int(s.weeks[0]) - StateWeek.afl_week(GameState)
			if n >= 1:
				head = "Our season starts next week" if n == 1 else "Our season starts in %d weeks" % n
		v.add_child(_hero(head, "Next: %s." % next if next != "" else ""))
	v.add_child(_facts())
	return v


## A big line and a quiet one, for a week with no poster.
func _hero(head: String, sub: String) -> Control:
	var v := UiKit.vbox(UiKit.Space.TIGHT)
	v.name = "StateHero"
	var h := UiKit.lbl(head, UiKit.H1, UiKit.TEXT, true)
	h.name = "StateHeroHead"
	h.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(h)
	if sub != "":
		var s := UiKit.lbl(sub, UiKit.BODY, UiKit.TEXT)
		s.name = "StateHeroLine"
		s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(s)
	return v


## "9th, missed the finals" while the finals run on without us.
func _out_line() -> String:
	var s := StateJob.season_of(GameState)
	var pos := StateWeek.position(GameState)
	if s == null or pos <= 0:
		return ""
	if not (s.finals.get("top", []) as Array).has(StateJob.club(GameState)) and not s.finals.is_empty():
		return "%s, missed the finals." % GameState.ordinal(pos)
	if s.finals.is_empty():
		return "%s, missed the finals." % GameState.ordinal(pos)
	return "%s on the ladder, out of the finals." % GameState.ordinal(pos)


## The board's mood and goal, and his last result.
func _facts() -> Control:
	var v := UiKit.vbox(UiKit.Space.TIGHT)
	v.name = "StateFacts"
	var goal := str((GameState.state_job.get("board", {}) as Dictionary).get("goal", {}).get("text", ""))
	if goal != "":
		var b := UiKit.lbl("Board: %s  ·  %s" % [StateWeek.board_state(GameState), goal], UiKit.SECONDARY, UiKit.TEXT)
		b.name = "StateBoardLine"
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(b)
	var last := StateWeek.last(GameState)
	if not last.is_empty():
		var label := str(last.get("label", ""))
		var res := StateWeek.result_line(StateJob.club(GameState), last)
		var l := UiKit.lbl("%s: %s" % [label, res] if label != "" else res, UiKit.SECONDARY, UiKit.TEXT)
		l.name = "StateLastResult"
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(l)
	return v


## His place on the ladder, big in his colour, with his record beside it.
func _standing() -> Control:
	var code := StateJob.club(GameState)
	var s := StateJob.season_of(GameState)
	var v := UiKit.vbox(UiKit.Space.THIN)
	v.name = "StateStanding"
	var badge := UiKit.club_badge(code, 16, false, true)
	badge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(badge)
	if s == null:
		return v
	var row: Dictionary = s.ladder.get(code, {})
	if int(row.get("w", 0)) + int(row.get("l", 0)) + int(row.get("d", 0)) == 0:
		# No games yet: a ladder place would only be alphabetical.
		var about := UiKit.lbl("%d clubs in the %s. The top %d play finals." % [s.ladder.size(),
				StateJob.league(GameState), s.finalists()], UiKit.BODY, UiKit.TEXT)
		about.name = "StateNoGames"
		about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(about)
		return v
	var line := UiKit.hbox(UiKit.Space.ROOM)
	var pos := UiKit.figure(GameState.ordinal(StateWeek.position(GameState)), UiKit.HERO, UiKit.club_vivid(code))
	pos.name = "StateLadderPosition"
	line.add_child(pos)
	var rec := UiKit.ellipsis("of %d in the %s  ·  %d-%d-%d  ·  %d pts" % [s.ladder.size(), StateJob.league(GameState),
			int(row.get("w", 0)), int(row.get("l", 0)), int(row.get("d", 0)), int(row.get("pts", 0))],
			UiKit.H2, UiKit.TEXT, true)
	rec.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(rec)
	v.add_child(line)
	return v


## His season done: how it ended and the board's verdict, or, early in the
## off-season, the season just gone.
func _season_over() -> Control:
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.name = "StateSeasonOver"
	var hist: Array = GameState.state_job.get("history", [])
	var h: Dictionary = hist[-1] if not hist.is_empty() else {}
	# Taken a new job this off-season: the season gone was his old club's, read
	# from his record, not the new club's season.
	var moved := not h.is_empty() and int(h.get("year", 0)) == int(GameState.season_year) 			and str(h.get("club", "")) != StateJob.club(GameState)
	var head := "" if moved else StateWeek.season_line(GameState)
	if head == "" and not h.is_empty() and int(h.get("year", 0)) == int(GameState.season_year):
		head = "%s of %d" % [GameState.ordinal(int(h["position"])), int(h["clubs"])]
	var title := "Our %d season" % int(GameState.season_year)
	if moved:
		title = "Your %d season at %s" % [int(GameState.season_year), GameDB.club_short(str(h["club"]))]
	v.add_child(_hero(title, head + "." if head != "" else ""))
	if moved and StateJob.on(GameState):
		v.add_child(_line("You coach %s from %d." % [GameDB.club_name(StateJob.club(GameState)),
				int(GameState.state_job.get("since", int(GameState.season_year) + 1))], "StateNewJob"))
	if not h.is_empty() and int(h.get("year", 0)) == int(GameState.season_year):
		var verdict := UiKit.lbl("%s %s" % [str(h["verdict"]),
				"Goal met." if bool(h["met"]) else "Goal missed: %s." % str(h["goal"]).to_lower()],
				UiKit.SECONDARY, UiKit.GOOD if bool(h["met"]) else UiKit.BAD)
		verdict.name = "StateVerdict"
		verdict.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(verdict)
	var answered := _answered_line()
	if answered != "":
		var a := UiKit.lbl(answered, UiKit.SECONDARY, UiKit.MUTED)
		a.name = "StateLetterAnswered"
		a.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(a)
	elif StateWeek.phase(GameState) == StateWeek.WAIT:
		var w := UiKit.lbl("The AFL season runs on. The off-season starts when it ends.", UiKit.SECONDARY, UiKit.MUTED)
		w.name = "StateWaitLine"
		w.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(w)
	return v


## The letter he answered this off-season, said back to him.
func _answered_line() -> String:
	var l := StateJob.letter(GameState)
	match str(l.get("answer", "")):
		"declined":
			return "You turned %s down. You stay at %s." % [str(l["name"]), GameDB.club_name(StateJob.club(GameState))]
		"taken":
			return "You have signed with %s and take over at the %d National Draft." % [str(l["name"]), int(l["year"])]
	return ""


## An AFL board's letter: who writes, where the club stands, and the answer.
func _letter_card() -> Control:
	var l := StateJob.letter(GameState)
	var code := str(l["code"])
	var v := UiKit.vbox(UiKit.Space.TIGHT)
	v.name = "StateLetter"
	var name_row := UiKit.hbox(UiKit.GAP)
	name_row.add_child(UiKit.club_marker(code))
	var nm := UiKit.lbl("A letter from %s" % str(l["name"]), UiKit.NAME, UiKit.club_vivid(code), true)
	nm.name = "StateLetterHead"
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_row.add_child(nm)
	v.add_child(name_row)
	var start := "You would start now, with their contracts, trades and draft."
	if int(l.get("joins", 0)) > 0:
		start = "You would take over at the %d National Draft and make their picks." % int(l["year"])
	v.add_child(_line("%s, their president, offers you the senior job. %s" % [str(l["president"]), start], "StateLetterOffer"))
	if int(l.get("joins", 0)) > 0:
		v.add_child(_line(str(l.get("why_open", "")), "StateLetterWhy"))
	else:
		v.add_child(_line("Finished %s of %d. %s" % [GameState.ordinal(int(l["finish"])), int(l["clubs"]),
				str(l.get("why_open", ""))], "StateLetterWhere"))
	if str(l.get("list", "")) != "":
		v.add_child(_line("Their list: " + str(l["list"]), "StateLetterList"))
	if str(l.get("goal", "")) != "":
		v.add_child(_line("Their board's goal: " + str(l["goal"]), "StateLetterGoal"))
	var row := UiKit.hbox(UiKit.GAP)
	var stay := _button("Stay at %s" % GameDB.club_short(StateJob.club(GameState)), "StateLetterStay", func():
		ScreenTransition.run(_offseason_line(), func():
			StateJob.decline_letter(GameState)
			_saved_then_next()))
	var take := _button("Take the %s job" % GameDB.club_short(code), "StateLetterTake", func():
		ScreenTransition.run(_offseason_line(), func():
			StateJob.accept_letter(GameState)
			_saved_then_next()))
	row.add_child(stay)
	row.add_child(take)
	v.add_child(row)
	return v


## Sacked: the clubs with a job open, each with its finish and its board's
## goal, and the choice to retire.
func _offers_card() -> Control:
	var v := UiKit.vbox(UiKit.Space.TIGHT)
	v.name = "StateOffers"
	var head := UiKit.lbl("Sacked. Clubs with a job open", UiKit.H2, UiKit.TEXT, true)
	head.name = "StateOffersHead"
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(head)
	for o in StateJob.offers(GameState):
		var code := str(o["code"])
		v.add_child(UiKit.rule())
		var name_row := UiKit.hbox(UiKit.GAP)
		name_row.add_child(UiKit.club_marker(code))
		var nm := UiKit.lbl(str(o["name"]), UiKit.NAME, UiKit.club_vivid(code), true)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_row.add_child(nm)
		v.add_child(name_row)
		v.add_child(_line("Finished %s of %d." % [GameState.ordinal(int(o["finish"])), int(o["clubs"])], "StateOfferFinish_" + code))
		v.add_child(_line("The board's goal: " + str(o["goal"]), "StateOfferGoal_" + code))
		v.add_child(_button("Take the job", "StateTakeOffer_" + code, func():
			ScreenTransition.run(_offseason_line(), func():
				StateJob.take_offer(GameState, code)
				_saved_then_next())))
	v.add_child(UiKit.rule())
	var left := int(GameState.state_job.get("reprieves", 0)) - 1
	var warn := UiKit.lbl("Take a job and it is your last chance: sacked again and your coaching career is over. A premiership earns you another."
			if left <= 0 else "Take a job and you still have a second chance left after it.", UiKit.SECONDARY, UiKit.BAD)
	warn.name = "StateReprieveLine"
	warn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(warn)
	v.add_child(_button("Retire from coaching", "StateRetire", func():
		StateJob.retire(GameState)
		GameState.autosave()
		_build()))
	return v


## His coaching career is over: his record, season by season.
func _career_over() -> Control:
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.name = "StateCareerOver"
	v.add_child(_hero("Your coaching career is over", ""))
	_history(v)
	return v


## His seasons, newest first: club, finish, record and the board's verdict.
func _history(v: VBoxContainer) -> void:
	var hist: Array = GameState.state_job.get("history", [])
	if hist.is_empty():
		v.add_child(_line("No seasons coached yet.", "StateNoHistory"))
		return
	for i in range(hist.size() - 1, -1, -1):
		var h: Dictionary = hist[i]
		var code := str(h["club"])
		var row := UiKit.vbox(UiKit.Space.SLIM)
		row.name = "StateSeason_%d" % int(h["year"])
		var top := UiKit.lbl("%d  ·  %s" % [int(h["year"]), GameDB.club_name(code)], UiKit.NAME, UiKit.club_vivid(code), true)
		row.add_child(top)
		var finish := "Premiers" if bool(h["premier"]) else "%s of %d" % [GameState.ordinal(int(h["position"])), int(h["clubs"])]
		row.add_child(_line("%s  ·  %s  ·  %s" % [finish, str(h["record"]), "finals" if bool(h["finals"]) else "no finals"], ""))
		row.add_child(_line("%s %s" % [str(h["verdict"]), "Goal met." if bool(h["met"]) else "Goal missed."], ""))
		v.add_child(row)


## The one decision of the moment, pinned above the foot.
func _action(phase: String, wk: Dictionary) -> Control:
	var b: Button = null
	match phase:
		StateWeek.SEASON:
			if str(wk.get("kind", "")) == "out":
				b = _button("On to the off-season", "StateHubOffseason", _run.bind("off"), true)
			else:
				b = _button("Sim the week", "StateHubSim", _run.bind("week"), true)
		StateWeek.WAIT:
			b = _button("On to the off-season", "StateHubOffseason", _run.bind("off"), true)
		StateWeek.NEW_SEASON:
			b = _button("Start the %d season" % (int(GameState.season_year) + 1), "StateHubNewSeason", _run.bind("step"), true)
		StateWeek.JOINS:
			b = _button("On to the %d National Draft" % int(GameState.season_year), "StateHubDraft", _run.bind("step"), true)
		StateWeek.OVER:
			b = _button("Main menu", "StateHubMenu", func(): Router.to_main_menu(false), true)
	if b == null:
		return null
	b.custom_minimum_size = Vector2(0, 52)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b


## A step of the career under the loading cover: "week" plays one AFL week (his
## matches with it), "off" plays on to the AFL season's end, "step" runs the
## off-season into the next season or the draft. Then it saves and moves on.
func _run(kind: String) -> void:
	# No match engine (row 233): a week or the rest of the season shows the note and
	# changes nothing; the off-season step plays no match, so it still runs.
	if kind != "step" and not MatchSim.ENGINE_ON:
		UiKit.no_match_engine(self)
		return
	var text := "Playing the week..."
	if kind == "off":
		text = "Playing out the %d season..." % int(GameState.season_year)
	elif kind == "step":
		text = _offseason_line()
	ScreenTransition.run(text, func():
		if kind == "off":
			for i in range(60):
				if not StateJob.on(GameState) or GameState.season.is_season_over() or StateJob.waiting(GameState):
					break
				StateJob.step(GameState)
		else:
			StateJob.step(GameState)
		_saved_then_next())


## Saves, then shows what comes next: the hub again, the draft he takes a
## joining club into, or the AFL career's own screens.
func _saved_then_next() -> void:
	GameState.autosave()
	if StateJob.on(GameState) and StateJob.club(GameState) != _club:
		# A new job: the hub opens again in his new club's colours.
		Router.replace("state_hub")
		return
	if StateJob.on(GameState) or StateJob.over(GameState):
		_build()
		return
	UiKit.club_override = ""
	if GameState.draft != null and GameState.draft.intake_mode:
		Router.replace("draft")
	else:
		Router.replace(GameState.resume_screen())


## The cover's line while the off-season runs.
func _offseason_line() -> String:
	return "Playing out the %d off-season..." % int(GameState.season_year)


## The foot: his league's ladder, his list, the news and his club's record.
func _foot() -> Control:
	var row := UiKit.hbox(UiKit.Space.CLOSE)
	row.name = "StateHubFooter"
	var views := [["News", "StateHubNews", _open_news], ["Club", "StateHubClub", _open_club]]
	if StateJob.club(GameState) != "":
		# His career over, he has no club: no ladder or list to open.
		views = [["Ladder", "StateHubLadder", _open_ladder], ["List", "StateHubList", _open_list]] + views
	for spec in views:
		var b := UiKit.btn(str(spec[0]), 15)
		b.name = str(spec[1])
		b.custom_minimum_size = Vector2(0, 44)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(spec[2])
		row.add_child(b)
	return UiKit.nav_bar(row)


## His league's ladder, the finals line drawn, his row in his colours.
func _ladder(width: float) -> Control:
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.name = "StateLadder"
	var s := StateJob.season_of(GameState)
	v.add_child(UiKit.lbl("%s ladder" % StateJob.league(GameState), UiKit.H2, UiKit.TEXT, true))
	v.add_child(UiKit.ladder_table(s.ladder_sorted(), StateJob.club(GameState), width, 0, false, s.finalists()))
	return v


## A view over the hub with its title and a Close; returns its body.
func _open_sheet(title: String, node_name: String) -> VBoxContainer:
	if _sheet != null and is_instance_valid(_sheet):
		_sheet.queue_free()
	var box := UiKit.modal_box(self, 620.0, get_viewport_rect().size.y * 0.86)
	var overlay: Control = box["overlay"]
	overlay.name = node_name
	_sheet = overlay
	UiKit.close_on_outside_tap(box)
	var body: VBoxContainer = box["body"]
	body.add_child(UiKit.lbl(title, UiKit.H2, UiKit.TEXT, true))
	var close := UiKit.btn("Close", UiKit.NAME)
	close.name = node_name + "Close"
	close.custom_minimum_size = Vector2(0, 48)
	close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close.pressed.connect(func():
		overlay.queue_free()
		_sheet = null)
	box["footer"].add_child(close)
	return body


## The whole ladder, every column.
func _open_ladder() -> void:
	var s := StateJob.season_of(GameState)
	var body := _open_sheet("%s %d ladder" % [StateJob.league(GameState), int(GameState.season_year)], "StateLadderSheet")
	if s != null:
		body.add_child(UiKit.ladder_table(s.ladder_sorted(), StateJob.club(GameState), minf(580.0, _content_width() - 24.0),
				0, true, s.finalists()))


## His men, best first: name, position, age and rating.
func _open_list() -> void:
	var code := StateJob.club(GameState)
	var body := _open_sheet("%s list" % GameDB.club_name(code), "StateListSheet")
	var men: Array = (StateLists.men(GameState, code) as Array).duplicate()
	men.sort_custom(func(a, b): return int(Rating.ovr(a, 0)) > int(Rating.ovr(b, 0)))
	body.add_child(_list_row("Player", "Position", "Age", "Rating", true))
	for p in men:
		body.add_child(_list_row(GameDB.player_display_name(p), str(UiKit.ROLE_LABEL.get(str(p.get("role", "")), "")),
				str(int(p.get("age", 0))), str(Rating.shown(Rating.ovr(p, 0))), false))


## One row of the list view.
func _list_row(nm: String, role: String, age: String, ovr: String, head: bool) -> Control:
	var row := UiKit.hbox(UiKit.Space.CLOSE)
	var colour := UiKit.MUTED if head else UiKit.TEXT
	var n := UiKit.ellipsis(nm, UiKit.SECONDARY, colour, head)
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(n)
	for spec in [[role, 86.0], [age, 40.0], [ovr, 56.0]]:
		var l := UiKit.lbl(str(spec[0]), UiKit.SECONDARY, colour, head)
		l.custom_minimum_size = Vector2(float(spec[1]), 0)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(l)
	return row


## The news, newest first.
func _open_news() -> void:
	var body := _open_sheet("News", "StateNewsSheet")
	if GameState.news.is_empty():
		body.add_child(_line("No news yet.", ""))
	for i in range(mini(40, GameState.news.size())):
		var item: Dictionary = GameState.news[i]
		var when := UiKit.lbl("%d  ·  %s" % [int(item.get("year", 0)), str(item.get("when", ""))], UiKit.SMALL, UiKit.MUTED)
		body.add_child(when)
		body.add_child(_line(str(item.get("text", "")), ""))


## His record, season by season.
func _open_club() -> void:
	var body := _open_sheet("Your record", "StateClubSheet")
	_history(body)


## A wrapping line of body text.
func _line(text: String, node_name: String) -> Label:
	var l := UiKit.lbl(text, UiKit.SECONDARY, UiKit.TEXT)
	if node_name != "":
		l.name = node_name
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## A thumb-sized button.
func _button(text: String, node_name: String, cb: Callable, primary := false) -> Button:
	var b := UiKit.btn(text, UiKit.NAME, primary)
	b.name = node_name
	b.custom_minimum_size = Vector2(0, 48)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(cb)
	return b
