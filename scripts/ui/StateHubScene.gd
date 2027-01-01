extends Control
## The State Hub (TODO row 128): a state coach's home, laid out as the main hub
## is. His week leads: the match as a poster, or a card for a bye; then our
## season (our place, the record, the board and the last result), the league's
## news and the whole ladder, with the one decision pinned at the foot (Sim the
## week) over the ways in: the ladder, his list, the news and his record.
##
## Off the season the decision changes with his career (StateWeek.phase): his
## season over while the AFL's runs on, the off-season, an AFL board's letter,
## the jobs open after a sacking, a joining club's first National Draft, and
## his career's end. Every step is StateJob.step under the loading cover, then
## an autosave. Once he coaches an AFL club the game's own screens take over
## (GameState.resume_screen).

## Under this height a PC window is low: the poster gives the rest its room.
const LOW_WINDOW := 640.0
## The clear lane a scrolling page keeps on its right for the scroll bar.
const SCROLL_LANE := 18.0
## Our guernsey beside a week with no match on a phone, and a club's beside its name.
const CREST := 72.0
const CREST_SMALL := 34.0
## The least height our stripes stand beside such a week on a wide screen, where they take what the rest leaves.
const STAGE_LEAST := 124.0
## The widest a lone button gets on a wide screen.
const BUTTON_W := 260.0
## The page a career ends on, on a wide screen: the most room it takes, the room round its words
## (a short window's is the first), and how much of it the stripes have against the words.
const END_W := 1280.0
const END_PAD := [24, 40]
const END_STAGE := 0.62
## The least height the stripes keep over the words on a phone.
const END_LEAST := 168.0
## How many of the last results show as squares.
const FORM := 5
## The most of the window's height a sheet takes, and what of it is the sheet's own: its title, its
## button and the air round them.
const SHEET_TALL := 0.86
const SHEET_REST := 156.0

## The icons of the foot's words the AFL hub has no icon for: a ladder's rows with the first marked, a
## newspaper, and the cup its season review wears (NavIcons), on the same 24-unit grid.
const NAV_SHAPES := {
	"Ladder": '<path d="M10 5h11" /> <path d="M10 12h11" /> <path d="M10 19h11" /> <path d="M4 7V3L3 4" /> <path d="M3 12h2" /> <path d="M3 19h2" />',
	"News": '<rect x="3" y="4" width="18" height="16" rx="1.5" /> <path d="M7 8h10" /> <path d="M7 12h4v4H7z" /> <path d="M14.5 12H17" /> <path d="M14.5 16H17" />',
	"Record": NavIcons.SHAPES["trophy"],
}

## The page's column, rebuilt by _build.
var _root: VBoxContainer
## The view sheet open over the hub (Ladder, List, News, Record), or null.
var _sheet: Control
## The club whose colours this hub set (UiKit.club_override).
var _club := ""
## True once the page has shown: its entrances play once a visit.
var _settled := false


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


## True on a wide screen with the height for the poster to set the two sides against each other.
func _one_view() -> bool:
	return not _narrow() and UiKit.view_height(self) >= LOW_WINDOW


## The page: the top bar, the week (or the off-season), our season, the news and the ladder, with
## the decision and the foot pinned under them.
func _build() -> void:
	UiKit.clear(_root)
	var phase := StateWeek.phase(GameState)
	var wk := StateWeek.next(GameState)
	# As tall as a bar with a back arrow, so the page starts under the stripes.
	var bar := UiKit.top_bar(_title(phase, wk), false)
	bar.custom_minimum_size.y = 44
	_root.add_child(bar)
	var page := UiKit.vbox(UiKit.SECTION)
	var scroll := UiKit.scroll(page)
	scroll.name = "StateHubScroll"
	_root.add_child(scroll)
	if phase == StateWeek.OVER:
		# A finished career has one thing to show: the record.
		page.size_flags_vertical = Control.SIZE_EXPAND_FILL
		if _heirs_open and Heirs.choosing(GameState):
			page.add_child(HeirPage.build(_narrow(), _offer, _build, func():
				_heirs_open = false
				_build(), _become))
			return
		page.add_child(_career_over())
		_root.add_child(_last_ways())
		return
	var lead := _lead(phase, wk)
	# While he chooses a job the choice has the page: the news keeps to its own view.
	var choosing := phase == StateWeek.LETTER or phase == StateWeek.OFFERS
	var news := not choosing and not GameState.news.is_empty()
	var table := StateJob.season_of(GameState) != null
	if _narrow():
		for part: Control in lead:
			page.add_child(part)
		if news:
			page.add_child(_news_card())
		if table:
			page.add_child(_ladder(_content_width() - SCROLL_LANE))
		var decision := _action(phase, wk)
		if decision != null:
			_root.add_child(decision)
		_root.add_child(_foot())
	else:
		page.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_root.add_child(_wide(page, lead, news, table, choosing, _action(phase, wk)))
		_fit_page(scroll)
	_settled = true


## Fills a wide `page` as the main hub's: the week and our season, then the ladder, then the news,
## each in a column of its own; returns the foot that goes under it, the decision (`decision`, null
## for none) under the week and the ways in under the rest.
func _wide(page: VBoxContainer, lead: Array, news: bool, table: bool, choosing: bool, decision: Control) -> Control:
	var cols := UiKit.hbox(UiKit.Space.SPREAD)
	cols.name = "StateHubColumns"
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(cols)
	var left := UiKit.vbox(UiKit.SECTION)
	left.name = "StateHubLead"
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	for part: Control in lead:
		left.add_child(part)
	if _one_view():
		# What leads takes the height the rest leaves.
		(lead[0] as Control).size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_child(left)
	var rest := UiKit.hbox(UiKit.Space.WIDE)
	rest.size_flags_horizontal = Control.SIZE_EXPAND_FILL if news else Control.SIZE_SHRINK_END
	rest.size_flags_stretch_ratio = 1.25
	cols.add_child(rest)
	if table:
		var ladder := _ladder((_content_width() - UiKit.Space.SPREAD) * (0.56 * 0.46 if news else (0.36 if choosing else 0.5)))
		ladder.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		rest.add_child(ladder)
	if news:
		var third := _news_card(_one_view())
		third.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if not _one_view():
			third.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		rest.add_child(third)
	var foot := UiKit.hbox(UiKit.Space.SPREAD)
	foot.name = "StateHubFootWide"
	if decision != null:
		decision.size_flags_vertical = Control.SIZE_SHRINK_END
		foot.add_child(decision)
	var ways := _foot()
	ways.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ways.size_flags_stretch_ratio = 1.25
	foot.add_child(ways)
	return foot


## Fits a wide page to the window, as the main hub's: the lead's column is as tall as what the bar over
## the page (`scroll`) and the buttons under it leave, and the ladder's rows share the same room out, so
## every club is in view where a line of type each lets it.
func _fit_page(scroll: Control) -> void:
	var safe := ScreenLayout.safe_insets()
	var room := UiKit.view_height(self) - 24.0 - safe.y - safe.w
	for part: Control in _root.get_children():
		if part != scroll:
			room -= part.get_combined_minimum_size().y + _root.get_theme_constant("separation")
	if _one_view():
		(scroll.find_child("StateHubLead", true, false) as Control).custom_minimum_size.y = floorf(room)
	var ladder := scroll.find_child("StateLadder", true, false) as Control
	if ladder == null:
		return
	# The heading over it is one line; asked before it has its width, it would say one for each word.
	UiKit.fit_ladder(ladder.find_child("ClubLadder", true, false),
			room - UiKit.section_height() - ladder.get_theme_constant("separation"))


## What the page leads with: this week and our season, or where his career stands off the season.
func _lead(phase: String, wk: Dictionary) -> Array:
	match phase:
		StateWeek.SEASON:
			# The poster's board already says where we stand.
			return [_week(wk), _standing(not (_one_view() and str(wk.get("kind", "")) == "match"))]
		StateWeek.WAIT:
			return [_season_over(), _standing()]
		StateWeek.LETTER:
			return [_season_over(), _letter_card()]
		StateWeek.OFFERS:
			return [_season_over(), _offers_card()]
	return [_season_over()]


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


## This week: the match as a poster, or a card for a bye or for finals that are over. The round is
## the page's own title.
func _week(wk: Dictionary) -> Control:
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.name = "StateWeek"
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var code := StateJob.club(GameState)
	var kind := str(wk.get("kind", ""))
	if kind == "match":
		var home := str(wk["home"]) == code
		var opp := str(wk["away"]) if home else str(wk["home"])
		var poster := MatchPoster.new().setup(code, opp, home, "%s · %s" % ["Home" if home else "Away", str(wk["ground"])],
				_narrow(), UiKit.view_height(self) < LOW_WINDOW, _board_rows(opp) if _one_view() else [])
		if not _settled:
			UiKit.reveal(poster)
		v.add_child(poster)
	elif kind == "out":
		v.add_child(_band("Our finals are over", _out_line()))
	else:
		var next := str(wk.get("next", ""))
		var head := "Bye this week"
		var s := StateJob.season_of(GameState)
		if s != null and s.round_index == 0 and not s.weeks.is_empty():
			# His league's round 1 is still weeks off: no bye, the season has not begun.
			var n := int(s.weeks[0]) - StateWeek.afl_week(GameState)
			if n >= 1:
				head = "Our season starts next week" if n == 1 else "Our season starts in %d weeks" % n
		v.add_child(_band(head, "Next: %s." % next if next != "" else ""))
	return v


## What the poster's board sets side by side (MatchPoster._board), ours first: where the two clubs
## stand, what each has won and lost, and their last results; before the first game, where they
## finished last year. A line neither club has anything for is left out.
func _board_rows(opp: String) -> Array:
	var s := StateJob.season_of(GameState)
	if s == null:
		return []
	var codes := [StateJob.club(GameState), opp]
	var order: Array = s.ladder_sorted().map(func(row): return str(row["code"]))
	var played := codes.any(func(c): return _form(str(c)) != "")
	var spots := codes.map(func(c): return order.find(str(c)) + 1 if played else _last_finish(str(c)))
	var rows := []
	if int(spots[0]) + int(spots[1]) > 0:
		var cells := []
		for i in codes.size():
			var place := UiKit.figure(GameState.ordinal(int(spots[i])) if int(spots[i]) > 0 else "–", UiKit.SCORE,
					UiKit.club_ink(str(codes[i]), UiKit.PANEL_ALT))
			place.name = ("StateLadderPosition" if i == 0 else "OppPlace") if played else "LastFinish"
			cells.append(place)
		rows.append([cells[0], "Ladder" if played else "Last year", cells[1]])
	if played:
		var records := codes.map(func(c) -> Label:
			var row: Dictionary = s.ladder.get(str(c), {})
			var said := "%d-%d" % [int(row.get("w", 0)), int(row.get("l", 0))]
			if int(row.get("d", 0)) > 0:
				said += "-%d" % int(row["d"])
			var l := UiKit.figure(said, UiKit.H2)
			l.name = "Record"
			return l)
		var drawn := codes.any(func(c): return int((s.ladder.get(str(c), {}) as Dictionary).get("d", 0)) > 0)
		rows.append([records[0], "Won, lost, drawn" if drawn else "Won, lost", records[1]])
		var streaks := codes.map(func(c) -> Control:
			var pills := UiParts.form_pills(_form(str(c)))
			pills.name = "FormStreak"
			return pills)
		rows.append([streaks[0], "Form", streaks[1]])
	return rows


## Where a club finished last season, 0 when it is not known: from his own record of it, or in the
## first year from the ladder the lists come with.
func _last_finish(code: String) -> int:
	var at := int((GameState.state_job.get("finish", {}) as Dictionary).get(code, 0))
	if at <= 0 and int(GameState.season_year) == GameDB.DATA_SEASON + 1:
		at = int((GameDB.state_ladder.get(code, {}) as Dictionary).get("pos", 0))
	return at


## A week with no match on its poster, or a season gone: a big line (`ink`) and a quieter one beside a
## club's guernsey (ours, or `code`'s). A wide screen with the height for it gives the guernsey the
## club's stripes, as tall as the column lets them be, over the words as on a match's poster, or with
## the words `beside` them where the column is the wide one.
func _band(head: String, sub: String, code := "", ink := UiKit.AUTO_COLOUR, beside := false) -> PanelContainer:
	var club := StateJob.club(GameState) if code == "" else code
	var tall := _one_view()
	var v := UiKit.vbox(UiKit.Space.SLIM)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var said := UiKit.heading(head, UiKit.TITLE)
	said.name = "StateHeroHead"
	if ink != UiKit.AUTO_COLOUR:
		said.add_theme_color_override("font_color", ink)
	v.add_child(said)
	if sub != "":
		var under := UiKit.lbl(sub, UiKit.NAME, UiKit.TEXT, true)
		under.name = "StateHeroLine"
		v.add_child(under)
	if tall and not beside:
		for l: Label in v.get_children():
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var halves := BoxContainer.new()
	halves.vertical = tall and not beside
	halves.mouse_filter = Control.MOUSE_FILTER_IGNORE
	halves.add_theme_constant_override("separation", 0 if tall else UiKit.Space.LOOSE)
	var card: PanelContainer
	if tall:
		card = UiKit.panel(UiKit.PANEL_ALT, 0)
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var stage := UiParts.ClubStage.new(club, beside)
		stage.custom_minimum_size.y = STAGE_LEAST
		halves.add_child(stage)
		var room := MarginContainer.new()
		room.mouse_filter = Control.MOUSE_FILTER_IGNORE
		room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for side in ["left", "right"]:
			room.add_theme_constant_override("margin_" + side, UiKit.Space.COLUMN)
		for side in ["top", "bottom"]:
			room.add_theme_constant_override("margin_" + side, UiKit.Space.PAD)
		room.add_child(v)
		halves.add_child(room)
	else:
		card = UiKit.card(UiKit.club_ink(club, UiKit.PANEL_ALT), UiKit.Space.PAD)
		halves.add_child(UiKit.club_marker(club, CREST))
		halves.add_child(v)
	card.name = "StateHero"
	card.add_child(halves)
	return card


## "9th, missed the finals" while the finals run on without us.
func _out_line() -> String:
	var s := StateJob.season_of(GameState)
	var pos := StateWeek.position(GameState)
	if s == null or pos <= 0:
		return ""
	if s.finals.is_empty() or not (s.finals.get("top", []) as Array).has(StateJob.club(GameState)):
		return "%s, missed the finals." % GameState.ordinal(pos)
	return "%s on the ladder, out of the finals." % GameState.ordinal(pos)


## Our season on one card: our place big in our colour with the record and the last results beside
## it (`with_place`; the poster's board says it where there is one), then the board's mood and goal,
## and the last match.
func _standing(with_place := true) -> Control:
	var code := StateJob.club(GameState)
	var s := StateJob.season_of(GameState)
	var v := UiKit.vbox(UiKit.GAP)
	v.name = "StateStanding"
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(UiKit.section("Our season"))
	var card := UiKit.panel(UiKit.PANEL_ALT, UiKit.Space.PAD)
	v.add_child(card)
	var said := UiKit.vbox(UiKit.GAP)
	card.add_child(said)
	if s != null:
		var row: Dictionary = s.ladder.get(code, {})
		if int(row.get("w", 0)) + int(row.get("l", 0)) + int(row.get("d", 0)) == 0:
			# No games yet: a ladder place would only be alphabetical.
			var about := UiKit.lbl("%d clubs in the %s. The top %d play finals." % [s.ladder.size(),
					StateJob.league(GameState), s.finalists()], UiKit.NAME, UiKit.TEXT, true)
			about.name = "StateNoGames"
			said.add_child(about)
		elif with_place:
			said.add_child(_place(code, row, s.ladder.size()))
	if LastClimb.on(GameState) and s != null and not s.is_season_over():
		said.add_child(UiParts.point(_line(LastClimb.aim(GameState), "StateLastClimb")))
	var goal := str((GameState.state_job.get("board", {}) as Dictionary).get("goal", {}).get("text", ""))
	if goal != "":
		var b := UiKit.lbl("Board: %s  ·  %s" % [StateWeek.board_state(GameState), goal], UiKit.BODY, UiKit.TEXT)
		b.name = "StateBoardLine"
		said.add_child(UiParts.point(b))
	var last := StateWeek.last(GameState)
	if not last.is_empty():
		var label := str(last.get("label", ""))
		var res := StateWeek.result_line(code, last)
		var l := UiKit.lbl("%s: %s" % [label, res] if label != "" else res, UiKit.BODY, UiKit.TEXT)
		l.name = "StateLastResult"
		said.add_child(UiParts.point(l))
	return v


## Our place on the ladder of `clubs` with the record in words, the last results and the points.
func _place(code: String, row: Dictionary, clubs: int) -> Control:
	var v := UiKit.vbox(UiKit.GAP)
	var h := UiKit.hbox(UiKit.Space.LOOSE)
	v.add_child(h)
	var pos := UiKit.figure(GameState.ordinal(StateWeek.position(GameState)), UiKit.HERO,
			UiKit.club_ink(code, UiKit.PANEL_ALT))
	pos.name = "StateLadderPosition"
	h.add_child(pos)
	var beside := UiKit.vbox(UiKit.Space.SLIM)
	beside.alignment = BoxContainer.ALIGNMENT_CENTER
	beside.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var record := UiKit.lbl(_record_words(row), UiKit.NAME, UiKit.TEXT, true)
	record.name = "StateRecord"
	beside.add_child(record)
	beside.add_child(UiKit.lbl("of %d in the %s" % [clubs, StateJob.league(GameState)], UiKit.SECONDARY, UiKit.TEXT))
	var form := UiParts.form_pills(_form(code))
	form.name = "FormStreak"
	# At a larger text the five squares need the card's whole width.
	if UiKit.text_scale > 1.0:
		v.add_child(form)
	else:
		beside.add_child(form)
	h.add_child(beside)
	h.add_child(UiKit.plate(str(int(row.get("pts", 0))), "pts"))
	return v


## A record in words: "9 wins, 4 losses", a draw only when there is one.
func _record_words(row: Dictionary) -> String:
	var said := PackedStringArray()
	for k in [["w", "win", "wins"], ["l", "loss", "losses"], ["d", "draw", "draws"]]:
		var n := int(row.get(k[0], 0))
		if n > 0 or k[0] != "d":
			said.append("%d %s" % [n, k[1] if n == 1 else k[2]])
	return ", ".join(said)


## `code`'s last results this season, oldest first, a letter each ("WLW").
func _form(code: String) -> String:
	var s := StateJob.season_of(GameState)
	var out := ""
	var rounds: Array = s.results.duplicate()
	rounds.append_array(s.finals.get("weeks", []))
	for played in rounds:
		for res: Dictionary in played:
			if str(res.get("home", "")) != code and str(res.get("away", "")) != code:
				continue
			var side := 0 if str(res["home"]) == code else 1
			var margin := int(res["score"][side]) - int(res["score"][1 - side])
			out += "W" if margin > 0 else ("L" if margin < 0 else "D")
	return out.right(FORM)


## His season done: how it ended and the board's verdict, or, early in the
## off-season, the season just gone.
func _season_over() -> Control:
	var v := UiKit.vbox(UiKit.GAP)
	v.name = "StateSeasonOver"
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var hist: Array = GameState.state_job.get("history", [])
	var h: Dictionary = hist[-1] if not hist.is_empty() else {}
	# Taken a new job this off-season: the season gone was his old club's, read
	# from his record, not the new club's season.
	var moved := not h.is_empty() and int(h.get("year", 0)) == int(GameState.season_year) \
			and str(h.get("club", "")) != StateJob.club(GameState)
	var head := "" if moved else StateWeek.season_line(GameState)
	if head == "" and not h.is_empty() and int(h.get("year", 0)) == int(GameState.season_year):
		head = "%s of %d" % [GameState.ordinal(int(h["position"])), int(h["clubs"])]
	var title := "Our %d season" % int(GameState.season_year)
	# Come from an AFL sacking this off-season (ClubMoves.take_state_job): the
	# season gone was at the club that sacked him.
	var from_afl: Dictionary = GameState.state_job.get("from_afl", {})
	var sacked_now := int(from_afl.get("year", 0)) == int(GameState.season_year) and not moved
	if sacked_now:
		moved = true
		h = {"club": str(from_afl["club"])}
		head = "%s of %d in the AFL, then sacked" % [GameState.ordinal(int(from_afl["position"])), int(from_afl["clubs"])]
	if moved:
		# An AFL club's short name is its nickname ("Dockers"), so it goes by its own name.
		title = "Your %d season at %s" % [int(GameState.season_year),
				GameDB.club_name(str(h["club"])) if sacked_now else GameDB.club_short(str(h["club"]))]
	var phase := StateWeek.phase(GameState)
	if phase == StateWeek.OFFERS:
		# What matters most of a season that cost him his job.
		v.add_child(_band("You have been sacked", "%s: %s." % [title, head] if head != "" else "", "", UiKit.BAD, true))
	else:
		v.add_child(_band(title, head + "." if head != "" else "", str(h["club"]) if moved else "",
				UiKit.AUTO_COLOUR, phase == StateWeek.LETTER))
	if moved and StateJob.on(GameState):
		v.add_child(_said("You coach %s from %d." % [GameDB.club_name(StateJob.club(GameState)),
				int(GameState.state_job.get("since", int(GameState.season_year) + 1))], "StateNewJob"))
		if LastClimb.on(GameState):
			v.add_child(_said(LastClimb.aim(GameState), "StateLastClimb"))
	if not h.is_empty() and int(h.get("year", 0)) == int(GameState.season_year):
		var ink := UiKit.GOOD if bool(h["met"]) else UiKit.BAD
		v.add_child(_said("%s %s" % [str(h["verdict"]),
				"Goal met." if bool(h["met"]) else "Goal missed: %s." % str(h["goal"]).to_lower()], "StateVerdict", ink))
	var answered := _answered_line()
	if answered != "":
		v.add_child(_said(answered, "StateLetterAnswered"))
	elif phase == StateWeek.WAIT:
		v.add_child(_said("The AFL season runs on. The off-season starts when it ends.", "StateWaitLine"))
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
	var joins := int(l.get("joins", 0)) > 0
	var card := UiParts.ask_card("A letter from %s" % str(l["name"]), code)
	card.name = "StateLetter"
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	(card.find_child("AskTitle", true, false) as Control).name = "StateLetterHead"
	var v := card.get_node("Words") as VBoxContainer
	var start := "You would start now, with their contracts, trades and draft."
	if joins:
		start = "You would take over at the %d National Draft and make their picks." % int(l["year"])
	if LastClimb.on(GameState):
		v.add_child(_line(LastClimb.won_line(GameState), "StateLetterWon"))
	# Under a line about his own club, "their" would be that club's: the AFL club goes by its name.
	v.add_child(_line(LastClimb.offer_line(l) if LastClimb.on(GameState)
			else "%s, their president, offers you the senior job. %s" % [str(l["president"]), start], "StateLetterOffer"))
	_job(v, l, "The %s board's goal" % str(l["name"]) if LastClimb.on(GameState) else "Their board's goal")
	if LastClimb.on(GameState):
		v.add_child(_said(LastClimb.letter_risk(GameState, str(l["name"])), "StateLetterRisk", UiKit.BAD))
	# Side by side, or one over the other where two long names would push a phone's page past its edge.
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", UiKit.GAP)
	row.add_theme_constant_override("v_separation", UiKit.GAP)
	row.add_child(_button("Stay at %s" % GameDB.club_short(StateJob.club(GameState)), "StateLetterStay", func():
		ScreenTransition.run(_offseason_line(), func():
			StateJob.decline_letter(GameState)
			_saved_then_next())))
	row.add_child(_button("Take the %s job" % GameDB.club_short(code), "StateLetterTake", func():
		ScreenTransition.run(_offseason_line(), func():
			StateJob.accept_letter(GameState)
			_saved_then_next())))
	for b: Button in row.get_children():
		UiKit.edged(b)
	v.add_child(row)
	return card


## What there is to know of a job: why it is open, where the club finished and how its list rates
## now and in three years as figures (a lone one stands on a plate beside the goal), and its board's
## goal under `goal`.
func _job(v: VBoxContainer, o: Dictionary, goal: String) -> void:
	if str(o.get("why_open", "")) != "":
		v.add_child(_line(str(o["why_open"]), "JobWhy"))
	var figures := []
	# A club yet to play has no ladder finish.
	if int(o.get("joins", 0)) <= 0:
		figures.append([GameState.ordinal(int(o["finish"])), "Ladder, of %d" % int(o["clubs"])])
	var said := str(o.get("list", ""))
	var rates := RegEx.create_from_string("^Team rating ([0-9.]+)\\. On this list, ([0-9.]+) in three years\\.$").search(said)
	if rates != null:
		figures.append([rates.get_string(1), "Team rating"])
		figures.append([rates.get_string(2), "In three years"])
	if figures.size() > 1:
		var strip := UiParts.stat_strip(figures)
		strip.name = "JobFigures"
		v.add_child(strip)
	if said != "" and rates == null:
		v.add_child(_line("Their list: " + said, "JobList"))
	if str(o.get("goal", "")) != "":
		# The goal stands beside the plate, or under it where the card is too narrow for its heading.
		var row := HFlowContainer.new()
		row.add_theme_constant_override("h_separation", UiKit.Space.PAD)
		row.add_theme_constant_override("v_separation", UiKit.Space.ROOM)
		if figures.size() == 1:
			var place := UiKit.plate(str(figures[0][0]), "of %d" % int(o["clubs"]))
			place.name = "JobFinish"
			row.add_child(place)
		var g := UiKit.vbox(0)
		g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		g.custom_minimum_size.x = ceilf(UiKit.BOLD.get_string_size(goal, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(UiKit.SECONDARY)).x) + 2.0
		g.add_child(UiKit.lbl(goal, UiKit.SECONDARY, UiKit.HEAD, true))
		var words := str(o["goal"])
		var big := UiKit.lbl(words.left(1).to_upper() + words.substr(1), UiKit.NAME, UiKit.TEXT, true)
		big.name = "JobGoal"
		g.add_child(big)
		row.add_child(g)
		v.add_child(row)
	# Who he would work for, at an AFL club (Presidents).
	if GameState.season != null and not o.has("league") and (GameState.season.clubs.has(str(o["code"])) or int(o.get("joins", 0)) > 0):
		v.add_child(_line(Presidents.offer_line(GameState, str(o["code"])), "JobPresident"))


## Sacked: the clubs with a job open, each on a card with its finish, its
## board's goal and its own button, what the next sacking would mean, and the
## choice to retire.
func _offers_card() -> Control:
	var v := UiKit.vbox(UiKit.Space.PAD)
	v.name = "StateOffers"
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var head := UiKit.section("Clubs with a job open")
	head.name = "StateOffersHead"
	v.add_child(head)
	var grid := GridContainer.new()
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", UiKit.GAP)
	grid.add_theme_constant_override("v_separation", UiKit.GAP)
	var jobs: Array = StateJob.offers(GameState)
	grid.columns = 1 if _narrow() else clampi(jobs.size(), 1, 3)
	for o: Dictionary in jobs:
		grid.add_child(_offer(o))
	v.add_child(grid)
	var left := int(GameState.state_job.get("reprieves", 0)) - 1
	v.add_child(_said("Take a job and it is your last chance: sacked again and your coaching career is over. A premiership earns you another."
			if left <= 0 else "Take a job and you still have a second chance left after it.", "StateReprieveLine", UiKit.BAD))
	var stop := _button("Retire from coaching", "StateRetire", func():
		StateJob.retire(GameState)
		GameState.autosave()
		_build())
	if not _narrow():
		stop.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		stop.custom_minimum_size.x = BUTTON_W
	v.add_child(stop)
	return v


## His career is over and he is choosing who to carry on as (HeirPage).
var _heirs_open := false


## You carry on as `id` at `club`, behind the cover.
func _become(id: String, club: String) -> void:
	ScreenTransition.run(_offseason_line(), func():
		if Heirs.take(GameState, id, club):
			GameState.autosave()
			Router.replace(GameState.resume_screen())
			return
		_build())


## One club with a job open: its guernsey and name in its ink, what there is to know, and Take (`taken`, or his own move).
func _offer(o: Dictionary, taken := Callable()) -> Control:
	var code := str(o["code"])
	var ink := UiKit.club_ink(code, UiKit.PANEL_ALT)
	var card := UiKit.card(ink, UiKit.Space.PAD)
	card.name = "StateOffer_" + code
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var col := UiKit.vbox(UiKit.Space.ROOM)
	card.add_child(col)
	var who := UiKit.hbox(UiKit.Space.ROOM)
	who.add_child(UiKit.club_marker(code, CREST_SMALL))
	var nm := UiKit.fit_line(PackedStringArray([str(o["name"]), GameDB.club_short(code)]), UiKit.HEADING,
			UiKit.club_name_colour(ink), true)
	nm.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	who.add_child(nm)
	col.add_child(who)
	_job(col, o, "The board's goal")
	# The buttons of a row of cards stand on one line, whatever each club's facts run to.
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(gap)
	var take := _button("Take the job", "StateTakeOffer_" + code, func():
		if taken.is_valid():
			taken.call()
			return
		ScreenTransition.run(_offseason_line(), func():
			StateJob.take_offer(GameState, code)
			_saved_then_next()))
	col.add_child(UiKit.edged(take))
	return card


## His coaching career is over: his last club's stripes and guernsey, and his record season by
## season. It fills the page, side by side on a wide screen, the stripes over the words on a phone.
func _career_over() -> Control:
	var wide := not _narrow()
	var board := UiKit.panel(UiKit.PANEL, 0, 0)
	board.name = "StateCareerOver"
	board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if wide:
		board.custom_minimum_size.x = minf(END_W, _content_width() - SCROLL_LANE)
		board.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var halves: BoxContainer = UiKit.hbox(0) if wide else UiKit.vbox(0)
	halves.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.add_child(halves)
	var hist: Array = GameState.state_job.get("history", [])
	if not hist.is_empty():
		var stage := UiParts.ClubStage.new(str((hist[-1] as Dictionary)["club"]), wide)
		stage.size_flags_stretch_ratio = END_STAGE if wide else 1.0
		stage.custom_minimum_size.y = END_LEAST
		halves.add_child(stage)
	var room := MarginContainer.new()
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var pad: int = END_PAD[0 if UiKit.view_height(self) < LOW_WINDOW else 1] if wide else UiKit.Space.COLUMN
	for side in ["left", "right", "top", "bottom"]:
		room.add_theme_constant_override("margin_" + side, pad)
	halves.add_child(room)
	var v := UiKit.vbox(UiKit.Space.LOOSE)
	room.add_child(v)
	var fs := UiKit.HERO if wide else UiKit.RATING
	var told := UiKit.lbl("Your coaching career is over", fs, UiKit.TEXT, true)
	told.name = "StateHeroHead"
	told.add_theme_font_override("font", UiKit.DISPLAY)
	UiKit.shade(told, fs)
	v.add_child(told)
	v.add_child(UiKit.section("Your record"))
	_history(v)
	return board


## The two ways on from a finished career: the news, and the main menu.
func _last_ways() -> Control:
	var row := UiKit.hbox(UiKit.GAP)
	row.name = "StateHubFooter"
	row.add_child(_button("News", "StateHubNews", _open_news))
	if Heirs.choosing(GameState):
		row.add_child(_button("Carry on as someone else", "CarryOn", func():
			_heirs_open = true
			_build(), true))
	row.add_child(_action(StateWeek.OVER, {}))
	if not _narrow():
		# Under a page that stops short of a very wide window, the buttons stop with it.
		row.custom_minimum_size.x = minf(END_W, _content_width() - SCROLL_LANE)
		row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return row


## His seasons, newest first: the club, where it finished and the record, whether it played
## finals, and the board's verdict; then his AFL seasons.
func _history(v: VBoxContainer) -> void:
	var hist: Array = GameState.state_job.get("history", [])
	var afl := _afl_seasons()
	if hist.is_empty() and afl == null:
		v.add_child(_line("No seasons coached yet.", "StateNoHistory"))
		return
	for i in range(hist.size() - 1, -1, -1):
		v.add_child(_season_row(hist[i]))
	if afl != null:
		v.add_child(afl)


## His AFL seasons, for a coach who has had an AFL club (ClubMoves.record_lines):
## the games, the flags and finals, and each club with how he left it. Null for none.
func _afl_seasons() -> Control:
	if int(ClubMoves.record(GameState)["seasons"]) == 0:
		return null
	var v := UiKit.vbox(UiKit.Space.ROOM)
	v.name = "StateAflRecord"
	v.add_child(UiKit.section("In the AFL"))
	for text in ClubMoves.record_lines(GameState):
		v.add_child(_line(text, ""))
	return v


## One season of his record.
func _season_row(h: Dictionary) -> Control:
	var code := str(h["club"])
	var ink := UiKit.club_ink(code, UiKit.PANEL_ALT)
	var card := UiKit.card(ink, UiKit.Space.PAD)
	card.name = "StateSeason_%d" % int(h["year"])
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	card.add_child(v)
	var top := UiKit.hbox(UiKit.Space.ROOM)
	v.add_child(top)
	top.add_child(UiKit.club_marker(code, CREST_SMALL))
	var who := UiKit.vbox(0)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	who.add_child(UiKit.fit_line(PackedStringArray(["%d  ·  %s" % [int(h["year"]), GameDB.club_name(code)],
			"%d  ·  %s" % [int(h["year"]), GameDB.club_short(code)]]), UiKit.NAME, UiKit.club_name_colour(ink), true))
	who.add_child(UiKit.lbl("%s  ·  %s" % [str(h["record"]), "finals" if bool(h["finals"]) else "no finals"],
			UiKit.SECONDARY, UiKit.TEXT))
	top.add_child(who)
	var premier := bool(h["premier"])
	var place := UiKit.vbox(0)
	place.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var pos := UiKit.figure("Premiers" if premier else GameState.ordinal(int(h["position"])), UiKit.NUMBER,
			UiKit.HEAD if premier else UiKit.TEXT)
	pos.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	place.add_child(pos)
	if not premier:
		var of := UiKit.line("of %d" % int(h["clubs"]), UiKit.FINE, UiKit.MUTED)
		of.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		place.add_child(of)
	top.add_child(place)
	v.add_child(_line("%s %s" % [str(h["verdict"]), "Goal met." if bool(h["met"]) else "Goal missed."], ""))
	return card


## The one decision of the moment, pinned above the foot; null when the page itself holds it.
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
	if b != null:
		b.custom_minimum_size = Vector2(0, 52)
		_in_our_colour(b)
	return b


## The page's main button in his club's own colour, as an AFL club's hub has it: the kit knows the AFL
## clubs' colours for one, a state club's comes from here.
func _in_our_colour(b: Button) -> void:
	var fill := UiKit.primary_fill(_our_colour())
	for state in {"normal": 0.0, "hover": 0.08, "pressed": -0.12, "hover_pressed": -0.12}:
		var face := UiKit.style(fill, UiKit.GAP, UiKit.RADIUS)
		face.set_border_width_all(0)
		if state != "normal":
			face.bg_color = fill.lightened(0.08) if state == "hover" else fill.darkened(0.12)
		b.add_theme_stylebox_override(state, face)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(k, UiKit.primary_label(fill))


## His club's ink on the page.
func _our_colour() -> Color:
	return UiKit.club_ink(StateJob.club(GameState))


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


## The foot: his league's ladder, his list, the news and his record.
func _foot() -> Control:
	var row := UiKit.hbox(UiKit.Space.CLOSE)
	row.name = "StateHubFooter"
	for spec in [["Ladder", "StateHubLadder", _open_ladder], ["My list", "StateHubList", _open_list],
			["News", "StateHubNews", _open_news], ["Record", "StateHubClub", _open_club]]:
		var b := UiKit.btn(str(spec[0]), UiKit.BODY)
		b.name = str(spec[1])
		b.custom_minimum_size = Vector2(0, 44)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(spec[2])
		row.add_child(b)
	var bar := UiKit.nav_bar(row)
	for b: Button in row.get_children():
		if NAV_SHAPES.has(b.text):
			_nav_icon(b)
	var face := bar.get_theme_stylebox("panel") as StyleBoxFlat
	face.border_color = _our_colour()
	return bar


## The icon over a word the AFL hub's foot does not have, as big as and set like the ones it does.
func _nav_icon(b: Button) -> void:
	var tall := UiKit.px(UiKit.NAV_ICON)
	b.icon = StakeIcons.draw("nav:state " + b.text, str(NAV_SHAPES[b.text]), tall, UiKit.TEXT)
	b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.add_theme_constant_override("icon_max_width", tall)
	b.add_theme_constant_override("h_separation", UiKit.Space.SLIM)
	for state in ["normal", "hover", "disabled", "pressed", "hover_pressed"]:
		var sb := b.get_theme_stylebox(state).duplicate() as StyleBox
		sb.content_margin_top += roundi(3.0 * UiKit.text_scale)
		b.add_theme_stylebox_override(state, sb)
	for s in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color", "icon_hover_pressed_color"]:
		b.add_theme_color_override(s, Color.WHITE)


## His league's ladder, the finals line drawn, his row in his colours.
func _ladder(width: float) -> Control:
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.name = "StateLadder"
	var s := StateJob.season_of(GameState)
	v.add_child(UiKit.section("%s ladder" % StateJob.league(GameState)))
	var table := UiKit.ladder_table(s.ladder_sorted(), StateJob.club(GameState), width, 0, false, s.finalists())
	if s.ladder.values().all(func(r: Dictionary) -> bool: return int(r.get("w", 0)) + int(r.get("l", 0)) + int(r.get("d", 0)) == 0):
		_no_percentage(table)
	v.add_child(table)
	return v


## Takes the percentage column off a ladder nobody has played on yet: it would be 0 for every club.
## Its room goes to the row's clear end, so the ladder keeps its width.
func _no_percentage(table: Control) -> void:
	var rows := table.get_children().filter(func(c: Node) -> bool: return c is HBoxContainer)
	for i in rows.size():
		# From the row's end: the clear end, the points, the percentage.
		var cell := (rows[i] as Node).get_child(-3) as Label
		if i == 0 and (cell == null or cell.text != "%"):
			return
		cell.visible = false
		var end := (rows[i] as Node).get_child(-1) as Control
		end.custom_minimum_size.x += cell.get_combined_minimum_size().x \
				+ (rows[i] as Control).get_theme_constant("separation")


## Every AFL club's players by name, so a name in the news wears his club's colour (NameInk).
func _names() -> Dictionary:
	return NameInk.from_lists(GameState.season.lists)


## The news in small, as on the main hub: the lead story and a few headlines, or as many as the
## window has room for (`fits`); a tap opens it all.
func _news_card(fits := false) -> Control:
	var card := NewsFront.mini(GameState.news, StateJob.club(GameState), _open_news, _names(), "", fits)
	# A headline, not a banner: his news is a sentence, and at the front page's size it filled the column.
	for l: Control in card.find_children("Headline", "", true, false):
		UiKit.set_font_size(l, UiKit.NAME, "normal_font_size" if l is RichTextLabel else "font_size")
	return card


## A view over the hub with its title ("" when what it holds has its own) and a Close, `max_w`
## wide; returns its body.
func _open_sheet(title: String, node_name: String, max_w := 620.0) -> VBoxContainer:
	if _sheet != null and is_instance_valid(_sheet):
		_sheet.queue_free()
	var box := UiKit.modal_box(self, max_w, UiKit.view_height(self) * SHEET_TALL, _our_colour())
	var overlay: Control = box["overlay"]
	overlay.name = node_name
	_sheet = overlay
	UiKit.close_on_outside_tap(box)
	var body: VBoxContainer = box["body"]
	if title != "":
		body.add_child(UiKit.sheet_title(title))
	var close := UiKit.btn("Close", UiKit.NAME)
	close.name = node_name + "Close"
	close.custom_minimum_size = Vector2(0, 48)
	close.pressed.connect(func():
		overlay.queue_free()
		_sheet = null)
	box["footer"].add_child(close)
	return body


## The whole ladder, every column; on a wide screen in a sheet as wide as its table, every club in
## view where the window has a line of type for each.
func _open_ladder() -> void:
	var s := StateJob.season_of(GameState)
	var title := "%s %d ladder" % [StateJob.league(GameState), int(GameState.season_year)]
	if s == null:
		_open_sheet(title, "StateLadderSheet")
		return
	var table := UiKit.ladder_table(s.ladder_sorted(), StateJob.club(GameState), minf(580.0, _content_width() - 24.0),
			0, true, s.finalists())
	var wide := not _narrow()
	var body := _open_sheet(title, "StateLadderSheet", table.get_combined_minimum_size().x + 3.0 * UiKit.Space.COLUMN if wide else 620.0)
	body.add_child(table)
	if wide:
		UiKit.fit_ladder(table, UiKit.view_height(self) * SHEET_TALL - SHEET_REST * UiKit.text_scale)


## His men, best first, two across on a wide screen: number, name, position, age and rating.
func _open_list() -> void:
	var code := StateJob.club(GameState)
	var wide := not _narrow()
	var men: Array = (StateLists.men(GameState, code) as Array).duplicate()
	men.sort_custom(func(a, b): return int(Rating.ovr(a, 0)) > int(Rating.ovr(b, 0)))
	var body := _open_sheet("%s list" % GameDB.club_name(code), "StateListSheet", 760.0 if wide else 620.0)
	var grid := GridContainer.new()
	grid.columns = 2 if wide else 1
	grid.add_theme_constant_override("h_separation", UiKit.GAP)
	grid.add_theme_constant_override("v_separation", UiKit.Space.TIGHT)
	for p: Dictionary in men:
		grid.add_child(_man(p, code))
	body.add_child(grid)


## One of his men: his number, his name over his position and age, and his rating on its plate.
func _man(p: Dictionary, code: String) -> Control:
	var card := UiKit.panel(UiKit.PANEL_ALT, UiKit.Space.CLOSE)
	card.name = "StateMan_" + str(p.get("id", ""))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := UiKit.hbox(UiKit.Space.ROOM)
	card.add_child(row)
	row.add_child(UiParts.guernsey(int(p.get("num", 0)), UiKit.club_ink(code, UiKit.PANEL_ALT)))
	var who := UiKit.vbox(0)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	who.add_child(UiKit.person_line(GameDB.player_display_name(p), UiKit.BODY))
	var facts := PackedStringArray()
	var role := str(UiKit.ROLE_LABEL.get(str(p.get("role", "")), ""))
	if role != "":
		facts.append(role)
	if int(p.get("age", 0)) > 0:
		facts.append("%d yo" % int(p["age"]))
	who.add_child(UiKit.facts_line(facts, UiKit.SECONDARY, UiKit.TEXT))
	row.add_child(who)
	row.add_child(UiParts.rating_plates(int(Rating.ovr(p, 0))))
	return card


## The news as the league's front page, the newest round first.
func _open_news() -> void:
	var wide := not _narrow()
	var body := _open_sheet("", "StateNewsSheet", 1080.0 if wide else 620.0)
	if GameState.news.is_empty():
		body.add_child(UiParts.nothing_yet("League news", "No news yet.", 300.0))
		return
	NewsFront.fill(body, GameState.news, StateJob.club(GameState), wide, _names())


## His record, season by season.
func _open_club() -> void:
	var body := _open_sheet("Your record", "StateClubSheet")
	_history(body)
	CoachStory.before(self, body)
	if StateJob.on(GameState):
		body.add_child(HeirPage.retiring(_open_club, _narrow()))


## A wrapping line of body text.
func _line(text: String, node_name: String) -> Label:
	var l := UiKit.lbl(text, UiKit.BODY, UiKit.TEXT)
	if node_name != "":
		l.name = node_name
	return l


## A fact on a line of its own behind a small square; `ink` colours both when it is good or bad.
func _said(text: String, node_name: String, ink := UiKit.AUTO_COLOUR) -> Control:
	var l := _line(text, node_name)
	if ink != UiKit.AUTO_COLOUR:
		l.add_theme_color_override("font_color", ink)
	return UiParts.point(l, ink)


## A thumb-sized button.
func _button(text: String, node_name: String, cb: Callable, primary := false) -> Button:
	var b := UiKit.btn(text, UiKit.NAME, primary)
	b.name = node_name
	b.custom_minimum_size = Vector2(0, 48)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(cb)
	return b
