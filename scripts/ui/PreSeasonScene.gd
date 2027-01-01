extends Control
## The pre-season (PreSeason.gd, rule 69a), between the off-season wrap and Round 1.
## One job per stop:
##   the number     a club great's old number, when one is on the peg: which kid gets it
##                  (GreatNumberPage);
##   the meetings   each player's stat focus for the season, and any position
##                  he sets out to learn;
##   the plan       the season fitness plan, which books its weeks of running;
##   the week       one action: Running, Game plan drilling or Team bonding;
##   the time trial who ran well and who did not;
##   the match       the club you play, the side and plan you take and which
##                   prospects you trial, then what the match showed;
##   the papers     their ladder, and the story to answer.
## Every choice says what it gains and what it costs in words. Nothing is
## recommended. The hub sends the coach here while a pre-season is running and
## takes him back when Round 1 is next.

const Deal := preload("res://scripts/ui/DealParts.gd")
## The view width (px) from which the PC layout shows.
const WIDE := 900.0
## A PC lower than this (960x540) shows one line of players at a time, as a phone does.
const LOW := 640.0
## On a PC, how much wider the stop's own work is than our summer beside it.
const LEAD_SHARE := 1.7
## The same in a low window while the plans to drill are beside the week: they need the more room.
const LOW_LEAD := 1.3

## The page's column.
var _root: VBoxContainer
## The settings sheet while it is open.
var _settings: Control
## The stop shown at the last build.
var _last_stop := ""
# The results already shown this visit (the practice match, the time trial,
# the papers' ladder): each fades in the first time it is built, not on a
# rebuild after a tap.
## Each result already shown this visit.
var _shown := {}


## Leaves for the menu or the hub when no pre-season runs; else builds the page over the club
## backdrop and opens a waiting Rookie Draft pick or top-up sheet.
func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if GameState.season == null:
		Router.replace("main")
		return
	if not GameState.preseason_active():
		Router.replace("hub")
		return
	add_child(ClubBackdrop.new().setup(GameState.my_club).live())
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	UiKit.apply_insets(margin, 12)
	add_child(margin)
	_root = UiKit.vbox(UiKit.Space.ROOM)
	margin.add_child(_root)
	get_viewport().size_changed.connect(_on_resize)
	_build()
	# The Rookie Draft follows the National Draft: your pick waits here.
	if RookieList.waiting(GameState):
		RookieDraftSheet.open.call_deferred(self, _build)
	# Essendon's 2016 top-up players, when you coach them (Supplements saga).
	elif YearEvents.top_up_waiting(GameState):
		TopUpSheet.open.call_deferred(self, _build)
	FirstVisitIntro.show_if_due.call_deferred(self, "preseason")


## Rebuilds on a resize, unless only a phone keyboard changed the height.
func _on_resize() -> void:
	if is_inside_tree() and GameState.preseason_active() and not UiKit.keyboard_resize(self):
		_build()


## True on a wide view.
func _wide() -> bool:
	return UiKit.view_width(self) >= WIDE


## Builds the page for the current stop: the header, the stop's section and the actions, keeping
## the scroll place on a rebuild of the same stop.
func _build() -> void:
	var stop: String = GameState.preseason_stop()
	# A rebuild after a tap keeps the page where the thumb left it; a new stop
	# starts at the top, with nothing picked.
	var places: Array = UiKit.scroll_places(_root) if stop == _last_stop else []
	if stop != _last_stop or stop == "number":
		places = []
		_meet_open = ""
		_meet_sel = {}
		_focus_draft = {}
		_plan_draft = ""
		_drill_group_sel = ""
		_papers_from = 0
	_last_stop = stop
	UiKit.clear(_root)
	var settings := UiKit.btn("Settings", UiKit.SECONDARY)
	settings.name = "PreSeasonSettings"
	settings.flat = true
	settings.custom_minimum_size = Vector2(64, 44)
	settings.add_theme_color_override("font_color", UiKit.MUTED)
	settings.pressed.connect(func(): _settings = OptionsSheet.open(self, true))
	var tools := UiKit.hbox(UiKit.Space.TIGHT)
	var phone := PhoneKit.entry()
	if phone != null:
		tools.add_child(phone)
	tools.add_child(settings)
	_root.add_child(UiKit.top_bar("Pre-season", false, tools))

	var page := UiKit.vbox(UiKit.Space.PAD)
	page.name = "PreSeasonPage"
	_root.add_child(UiKit.scroll(page))
	page.add_child(_header(stop))
	match stop:
		"number":
			page.add_child(GreatNumberPage.build(self, GreatNumbers.waiting(GameState), _wide(), _build))
		"meetings":
			page.add_child(_meetings_section())
		"plan":
			page.add_child(_plan_section())
		"week":
			if _wide():
				_beside(page, _week_section(), _summer_side(), LOW_LEAD if _low() and _drilling() else LEAD_SHARE, true)
			else:
				var jobs := _week_section()
				jobs.size_flags_vertical = Control.SIZE_EXPAND_FILL
				page.size_flags_vertical = Control.SIZE_EXPAND_FILL
				page.add_child(_summer())
				page.add_child(jobs)
		"story":
			# A card still to answer has a low window's whole width: its answers stand side by side.
			if _wide() and not (_low() and _story_open()):
				_beside(page, _story_cards(), _summer_side(), LEAD_SHARE, _tall() or not _story_open())
			elif _wide():
				var both := UiKit.vbox(0)
				both.size_flags_vertical = Control.SIZE_EXPAND_FILL
				page.size_flags_vertical = Control.SIZE_EXPAND_FILL
				page.add_child(both)
				both.add_child(_story_cards())
				both.add_child(_known_strip())
			else:
				page.add_child(_story_cards())
				page.add_child(_weeks_strip())
				if not _story_open():
					page.add_child(_summer_side())
		"practice":
			if GameState.practice_played():
				var report := _match_report(GameState.preseason_practice().get("report", {}), "Practice", GameState.draftee_pool)
				page.add_child(report)
				_arrive(report, "practice")
			else:
				page.add_child(_practice_setup())
		"trial":
			var trial := _trial_section()
			if _wide():
				page.size_flags_vertical = Control.SIZE_EXPAND_FILL
				trial.size_flags_vertical = Control.SIZE_EXPAND_FILL
			page.add_child(trial)
			_arrive(trial, "trial")
			if not _wide():
				page.add_child(_weeks_strip())
		"papers":
			if _wide() and _low():
				page.size_flags_vertical = Control.SIZE_EXPAND_FILL
				page.add_child(_papers_stages())
			else:
				var ladder := _papers_ladder()
				if _wide():
					_beside(page, _papers_story(), ladder, 1.0 / PAPERS_LADDER_SHARE, not _papers_open())
				else:
					page.add_child(_papers_story())
					page.add_child(ladder)
				_arrive(ladder, "papers")
	if not _wide() and stop in ["plan", "papers"]:
		# Air under the last row of a page longer than the screen.
		page.add_child(UiKit.spacer(UiKit.Space.TIGHT))
	_root.add_child(UiKit.rule())
	_sync_meeting_sheet()
	_sync_drill_sheet()
	_root.add_child(_actions(stop))
	if not places.is_empty():
		UiKit.restore_places(_root, places)


## Two parts of a page side by side on a PC, the first `share` times as wide as the second; with
## `fill` both reach the foot of the page.
func _beside(page: Control, lead: Control, side: Control, share: float, fill := false) -> void:
	var h := UiKit.hbox(UiKit.Space.COLUMN)
	h.name = "PreSeasonColumns"
	page.add_child(h)
	if fill:
		page.size_flags_vertical = Control.SIZE_EXPAND_FILL
		h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for one in [[lead, share], [side, 1.0]]:
		var c: Control = one[0]
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.size_flags_vertical = Control.SIZE_FILL if fill else Control.SIZE_SHRINK_BEGIN
		c.size_flags_stretch_ratio = float(one[1])
		h.add_child(c)


## True on a PC window too low for the whole list at once (960x540).
func _low() -> bool:
	return UiKit.view_height(self) < LOW


## True on a PC window tall enough to fill with a page (1280x720 and up).
func _tall() -> bool:
	return _wide() and not _low()


## What stands in a part, a size up for a PC window with the room: names as headings, facts as
## body text and the small print under them as facts are elsewhere.
static func _roomy(part: Control) -> void:
	var up := {UiKit.px(UiKit.NAME): UiKit.HEADING, UiKit.px(UiKit.SECONDARY): UiKit.BODY, UiKit.px(UiKit.FINE): UiKit.SECONDARY}
	for l: Label in part.find_children("*", "Label", true, false):
		var fs := l.get_theme_font_size("font_size")
		if up.has(fs):
			UiKit.set_font_size(l, int(up[fs]))
		if l.name == "Holds":
			l.custom_minimum_size.x *= float(UiKit.BODY) / UiKit.SECONDARY


## A result fades in the first time it is on the page this visit (Reduced
## motion: it is simply there).
func _arrive(c: Control, key: String) -> void:
	if _shown.has(key):
		return
	_shown[key] = true
	UiKit.reveal(c)


## What this stop is, painted, with whose pre-season it is under it, and one line on what to
## do. A PC has the weeks of the summer beside it once training has begun.
func _header(stop: String) -> Control:
	var wide := _wide()
	var summer := wide and stop in ["week", "story", "trial", "papers"]
	var v := UiKit.vbox(UiKit.GAP)
	v.name = "PreSeasonHeader"
	var who := UiKit.hbox(UiKit.Space.GUTTER if wide else UiKit.Space.PAD)
	v.add_child(who)
	var club := UiKit.hbox(UiKit.Space.PAD)
	who.add_child(club)
	var mark := UiKit.club_marker(GameState.my_club, 44.0)
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	club.add_child(mark)
	var names := UiKit.vbox(0)
	names.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	club.add_child(names)
	var hero := UiKit.heading(_hero(stop), UiKit.TITLE)
	hero.name = "PreSeasonHero"
	names.add_child(hero)
	# Large type beside the papers' weeks in a low window: the year goes under the club.
	var tight := stop == "papers" and _low() and UiKit.text_scale > 1.2
	var whose: Container = UiKit.hbox(UiKit.GAP) if wide and not tight else HFlowContainer.new()
	whose.add_theme_constant_override("h_separation", UiKit.GAP)
	whose.add_theme_constant_override("v_separation", UiKit.Space.SLIM)
	names.add_child(whose)
	var ours := UiKit.line(GameDB.club_name(GameState.my_club), UiKit.SECONDARY,
			UiKit.club_name_colour(UiKit.club_ink(GameState.my_club)), true)
	ours.name = "PreSeasonClub"
	whose.add_child(ours)
	whose.add_child(UiKit.line("Before the %d season" % GameState.season_year, UiKit.SECONDARY, UiKit.TEXT))
	if wide:
		hero.autowrap_mode = TextServer.AUTOWRAP_OFF
	else:
		club.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if stop == "trial":
		_hang_watch(who)
	if not wide and stop in ["trial", "story"]:
		# Beside the stopwatch or our guernsey, or under them in the largest text.
		(v if UiKit.text_scale > 1.2 else whose).add_child(_running_line(UiKit.SECONDARY))
	var sub := UiKit.lbl(PAPERS_WEEK if stop == "papers" and wide else _hero_sub(stop), UiKit.BODY, UiKit.TEXT)
	sub.name = "PreSeasonSub"
	sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var beside_weeks := stop == "papers" and wide
	if beside_weeks:
		# The papers' ladder needs the height: both lines on the summer stand in the heading's row.
		sub.autowrap_mode = TextServer.AUTOWRAP_OFF
		var so_far := UiKit.vbox(UiKit.Space.SLIM)
		so_far.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		so_far.add_child(sub)
		so_far.add_child(_running_line())
		who.add_child(so_far)
	if summer:
		var weeks := _weeks_strip()
		weeks.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		who.add_child(weeks)
	# On a phone the bonding card says what to do by itself.
	if beside_weeks or (stop == "story" and not wide):
		if not beside_weeks:
			sub.free()
		return v
	var line := who
	if summer or not wide:
		line = UiKit.hbox(UiKit.Space.ROOM)
		v.add_child(line)
	line.add_child(sub)
	if summer:
		line.add_child(_running_line())
	if stop == "meetings":
		# Every line ticked at once.
		var every := UiKit.btn("Select every line", UiKit.SECONDARY)
		every.name = "MeetAllLines"
		every.custom_minimum_size = Vector2(0, 44)
		every.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		every.pressed.connect(func():
			var ids := []
			for p in GameState.my_list:
				ids.append(str(p["id"]))
			_tick_many(ids, true))
		# Large type on a phone: the line of words has the row, the button the next.
		(v if not wide and UiKit.text_scale > 1.2 else line).add_child(every)
	return v


## The stopwatch at the time trial, beside the heading (director, 2026-10-14: "Bigger, in real
## colours"). Steel and white, never tinted; no tap.
func _hang_watch(who: HBoxContainer) -> void:
	var watch := UiArt.view("stopwatch", WATCH)
	if watch == null:
		return
	watch.name = "TrialStopwatch"
	watch.size_flags_horizontal = Control.SIZE_SHRINK_END
	who.add_child(watch)


## How tall the stopwatch stands: the header's own row, so nothing under it moves.
const WATCH := 56.0


## The stop's heading.
func _hero(stop: String) -> String:
	match stop:
		"number":
			return GreatNumberPage.hero(GreatNumbers.waiting(GameState))
		"meetings":
			return "Player meetings"
		"plan":
			return "The season fitness plan"
		"trial":
			return "The time trial"
		"practice":
			return "The practice match"
		"papers":
			return "The papers"
		"story":
			if GameState.preseason_week() == 0:
				return "Before pre-season starts"
			# Your promised captain comes up in any week (RecruitPromises), and so does a star who stayed
			# home over his pay (Standoffs); the rest are the bonding week's.
			var first := "" if GameState.week_events.is_empty() else str((GameState.week_events[0] as Dictionary).get("tid", ""))
			var called := "Team bonding, week %d"
			if first == "contracts_promised_captain":
				called = "Choose a captain, week %d"
			elif first.begins_with(Standoffs.TID):
				called = "Training, week %d"
			return called % GameState.preseason_week()
	return "Week %d of %d" % [mini(PreSeason.weeks(), GameState.preseason_week() + 1), PreSeason.weeks()]


## The line under the stop's heading.
func _hero_sub(stop: String) -> String:
	match stop:
		"number":
			return GreatNumberPage.sub(GreatNumbers.waiting(GameState))
		"meetings":
			# No practice match with no match engine (row 233), so no start for a position change.
			return "%s a name to meet him, or tick several to give them one stat focus." % ScreenLayout.tap_word() + (
					" A position change starts at the practice match." if MatchSim.ENGINE_ON else "")
		"plan":
			return "It runs through summer and the season. Each plan books its own weeks of running. The other weeks are ours to fill."
		"trial":
			return "Two kilometres at the end of week 3, in the order they finished. No rating or fitness moved."
		"practice":
			var opp := GameDB.club_name(GameState.practice_opponent())
			if GameState.practice_played():
				return "End of week 7, against %s. It counts for nothing on the ladder. What it showed is below. Week 8 is quiet: no training, and the papers come out." % opp
			return "End of week 7: one match against %s. It counts for nothing on the ladder." % opp
		"papers":
			return PAPERS_WEEK + " The papers have printed their ladder. This is what they want to know."
		"story":
			if GameState.preseason_week() == 0:
				return "You have something to deal with before the player meetings."
			return "This week's card. Pick how it goes." if _story_open() else "This week's card, and how it went."
	var w := GameState.preseason_week() + 1
	if w <= 3:
		return "One job this week. The time trial follows week 3."
	return "One job this week. The practice match follows week 7." if MatchSim.ENGINE_ON else "One job this week."


# ---------------------------------------------------------------------------
# The papers: the story to answer, and the ladder they printed
# ---------------------------------------------------------------------------
## The papers in a low PC window, a stage at a time under its tab: their question, then their
## ladder in parts.
func _papers_stages() -> Control:
	var v := UiKit.vbox(UiKit.GAP)
	v.name = "PapersStages"
	var clubs := (GameState.papers_record().get("order", []) as Array).size()
	var stages := [[0, "What they ask"]]
	for from in range(0, clubs, PAPERS_STAGE):
		stages.append([from + 1, "%d to %d on their ladder" % [from + 1, mini(clubs, from + PAPERS_STAGE)]])
	var tabs := UiKit.hbox(0)
	tabs.name = "PapersTabs"
	for stage in stages:
		var at := int(stage[0])
		var t := UiKit.tab(str(stage[1]), at == _papers_from)
		t.name = "PapersTab_%d" % at
		t.custom_minimum_size.y = 40
		t.pressed.connect(func():
			_papers_from = at
			_build())
		tabs.add_child(t)
	v.add_child(tabs)
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_papers_story(true) if _papers_from == 0 else _papers_ladder(_papers_from - 1, PAPERS_STAGE))
	return v


## The one story, with the three answers (back it, deflect, talk it up), each with what it
## gains and what it costs, side by side when `across`; or, once answered, what you said.
func _papers_story(across := false) -> Control:
	var rec: Dictionary = GameState.papers_record()
	var card: Dictionary = GameState.papers_card()
	var answered := bool(rec.get("answered", false))
	var v := UiKit.vbox(UiKit.GAP)
	var box: PanelContainer = _said_board(v, across) if _wide() and not _papers_open() else EventCardView._panel(_papers_open())
	box.name = "PapersStory"
	if v.get_parent() == null:
		box.add_child(v)
	if card.is_empty():
		var none := UiKit.lbl("The papers have no question for you this year.", UiKit.BODY, UiKit.TEXT)
		none.name = "PapersNothing"
		v.add_child(none)
		return box
	# Every name in the story wears his club's colour (NameInk).
	var names := NameInk.from_lists(GameState.season.lists)
	var title := NameInk.label(str(card.get("title", "")), names, UiKit.SHEET_TITLE, UiKit.TEXT, true)
	title.name = "PapersTitle"
	for face in (["font"] if title is Label else ["normal_font", "bold_font"]):
		title.add_theme_font_override(face, UiKit.DISPLAY)
	v.add_child(title)
	var text := NameInk.label(str(card.get("text", "")), names, UiKit.BODY, UiKit.TEXT)
	text.name = "PapersText"
	v.add_child(text)
	if answered:
		var said := NameInk.label(str(rec.get("result", "")), names, UiKit.BODY, UiKit.TEXT, true)
		said.name = "PapersResult"
		v.add_child(said)
		return box
	v.add_child(UiKit.spacer(UiKit.Space.HAIR))
	var opts: Array = card.get("options", [])
	var answers: BoxContainer = UiKit.hbox(UiKit.GAP) if across else UiKit.vbox(UiKit.Space.CLOSE if _wide() else UiKit.GAP)
	answers.name = "PapersAnswers"
	v.add_child(answers)
	for i in range(opts.size()):
		var o: Dictionary = opts[i]
		var b := UiParts.answer_button(str(o.get("label", "")))
		b.name = "Papers_%d" % i
		if _wide():
			b.custom_minimum_size.y = 40.0
		var index := i
		b.pressed.connect(func():
			GameState.papers_answer(index)
			GameState.autosave()
			_build())
		var does := EventCardView._stakes_block(0, i, o, card, names, Callable(), box)
		if does == null:
			answers.add_child(b)
			continue
		for kind in ["Gain", "Cost", "Note"]:
			var part := does.find_child("Event%s_0_%d" % [kind, i], true, false)
			if part != null:
				part.name = "Papers%s_%d" % [kind, i]
		answers.add_child(UiParts.answer_box(b, [does]))
	# What saying nothing does comes last, as the last way it can go.
	var silence := str((card.get("unanswered", {}) as Dictionary).get("hint", ""))
	if silence != "":
		var sl := NameInk.label(silence, names, UiKit.SECONDARY, UiKit.TEXT)
		sl.name = "PapersSilence"
		v.add_child(sl)
	return box


## True while the papers' question waits for an answer.
func _papers_open() -> bool:
	return not GameState.papers_card().is_empty() and not bool(GameState.papers_record().get("answered", false))


## How wide our stripes are beside what was said, against the words' 1.
const SAID_STAGE := 0.62


## With nothing left to answer, on a PC: our stripes and guernsey, and beside them (`across`) or
## under them the words on what came of it, down all the room the page has. Larger words, on a page
## that may go on past the window, stand first.
func _said_board(words: Control, across: bool) -> PanelContainer:
	var board := UiKit.panel(UiKit.PANEL, 0, 0)
	board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var halves := BoxContainer.new()
	halves.vertical = not across
	halves.mouse_filter = Control.MOUSE_FILTER_IGNORE
	halves.add_theme_constant_override("separation", 0)
	board.add_child(halves)
	var stage := UiParts.ClubStage.new(GameState.my_club, across)
	stage.size_flags_stretch_ratio = SAID_STAGE if across else 1.0
	stage.custom_minimum_size.y = UiParts.ClubStage.CREST_LEAST
	halves.add_child(stage)
	var room := MarginContainer.new()
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "top", "right", "bottom"]:
		room.add_theme_constant_override("margin_" + side, UiKit.Space.GUTTER if across else UiKit.Space.COLUMN)
	halves.add_child(room)
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	room.add_child(words)
	if not across and UiKit.text_scale > 1.0:
		halves.move_child(stage, -1)
	return board


## The papers' week, in a sentence.
const PAPERS_WEEK := "Week 8. Training is done."
## How many clubs of the papers' ladder a low PC window shows at a time.
const PAPERS_STAGE := 9
## What a low PC window shows of the papers: 0 for their question, or the place of the first
## club of the part of their ladder on the page.
var _papers_from := 0
## A PC prints the papers' ladder in this many columns, so every club and its
## whole blurb is in view at once.
const PAPERS_COLUMNS := 3
## The ladder's width on a PC, against the story's 1.
const PAPERS_LADDER_SHARE := 2.4
## What of a PC window's height stands over and under the ladder.
const PAPERS_FRAME := 204.0
## The ladder the papers printed, best first: the place, the club's guernsey and its name in its
## own colour (ours on a wash of it), and under them its power-ranking blurb (its practice move
## the last sentence), every player in it in his club's colour. A PC runs it down side-by-side
## columns, so all of it is in view: the heading is the first column's own, as in a paper, and
## words that run past the window stand a little closer. A phone lists the places, our words
## open and another club's a tap away. `from` and `count` pick a part of it (count 0 = all).
func _papers_ladder(from := 0, count := 0) -> Control:
	var wide := _wide()
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.name = "PapersLadder"
	var order: Array = GameState.papers_record().get("order", [])
	var last := order.size() if count == 0 else mini(order.size(), from + count)
	var blurbs: Dictionary = GameState.papers_blurbs()
	var names := NameInk.from_lists(GameState.season.lists)
	var gap: int = UiKit.Space.HAIR if wide and count == 0 else UiKit.Space.CLOSE
	var cols: Array = [v]
	if wide:
		var columns := UiKit.hbox(UiKit.Space.WIDE)
		columns.name = "PapersLadderColumns"
		cols = []
		for c in range(PAPERS_COLUMNS):
			var col := UiKit.vbox(gap)
			col.name = "PapersLadderColumn_%d" % c
			col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			columns.add_child(col)
			cols.append(col)
		v.add_child(columns)
	if count == 0:
		(cols[0] as Control).add_child(UiKit.section("The papers' ladder"))
		if wide:
			(cols[0] as Control).add_child(UiKit.spacer(UiKit.Space.TIGHT))
	var rows := []
	var notes := []
	var whys := []
	for i in range(from, last):
		var code := str(order[i])
		var why := str(blurbs.get(code, GameState.papers_move_line(code)))
		rows.append(_papers_row(i, code, why, names) if wide or code == GameState.my_club or why == ""
				else _papers_opens(i, code, why, names))
		var said := (rows[-1] as Control).find_child("PapersBlurb_%d" % i, true, false) as Control
		# As it is set: a name is never broken over two lines.
		whys.append("" if said == null else ((said as RichTextLabel).get_parsed_text() if said is RichTextLabel else NameInk.plain(said)))
		if said != null:
			notes.append(said)
	var cut := _papers_split(whys, cols.size(), count > 0, UiKit.LINE_AIR)
	if wide and count == 0 and float(cut[1]) > UiKit.view_height(self) - PAPERS_FRAME:
		cut = _papers_split(whys, cols.size(), false, UiKit.Space.SLIM)
		for said: Control in notes:
			said.add_theme_constant_override("line_separation" if said is RichTextLabel else "line_spacing", UiKit.Space.SLIM)
	var ends: Array = cut[0]
	for i in range(from, last):
		var code := str(order[i])
		var at := 0
		while i - from >= int(ends[at]):
			at += 1
		var into := cols[at] as Control
		var row: Control = rows[i - from]
		if code != GameState.my_club:
			var opens := i == from or (at > 0 and i - from == int(ends[at - 1]))
			if not opens and str(order[i - 1]) != GameState.my_club:
				into.add_child(UiKit.rule())
			into.add_child(row)
			continue
		# Our place is found without reading the names. On a PC the wash stands out into the gap
		# between the columns, so our words start level with every other club's.
		var ours := PanelContainer.new()
		ours.name = "PapersOurs"
		var sb := UiKit.style(UiKit.PANEL, 0, 4)
		sb.set_border_width_all(0)
		UiKit.mark_your_row(sb, code)
		if wide:
			sb.expand_margin_left = UiKit.Space.ROOM
			sb.expand_margin_right = UiKit.Space.CLOSE
		else:
			sb.content_margin_right = UiKit.Space.CLOSE
		sb.content_margin_top = UiKit.Space.SLIM
		sb.content_margin_bottom = UiKit.Space.THIN
		ours.add_theme_stylebox_override("panel", sb)
		ours.add_child(row)
		into.add_child(ours)
	return v


## How many of the clubs whose words are `whys` stand by the foot of each of the ladder's columns
## (in order, the last all of them), so that the columns come out near one height, and how tall
## the tallest is: [[clubs, ...], height]. `alone` when the ladder has the page to itself, without
## its heading; `air` is the room between two lines of words.
func _papers_split(whys: Array, columns: int, alone: bool, air: float) -> Array:
	var n := whys.size()
	if columns == 1 or n <= columns:
		return [range(1, columns).map(func(c): return mini(c, n)) + [n], 0.0]
	var room := UiKit.view_width(self) - UiKit.Space.GUTTER - UiKit.SCROLL_RAIL
	if not alone:
		room = (room - UiKit.Space.COLUMN) * PAPERS_LADDER_SHARE / (1.0 + PAPERS_LADDER_SHARE)
	var wide := (room - UiKit.Space.WIDE * (columns - 1)) / columns
	var fs := UiKit.px(UiKit.SECONDARY)
	var line := UiKit.FONT.get_height(fs)
	# How far down each club's words end in one long column.
	var down := [0.0]
	for why in whys:
		var lines := roundf(UiKit.FONT.get_multiline_string_size(str(why), HORIZONTAL_ALIGNMENT_LEFT, wide, fs).y / line)
		down.append(float(down[-1]) + PAPERS_MARK + UiKit.Space.THIN + (lines * (line + air) if str(why) != "" else 0.0))
	var over := 0.0 if alone else UiKit.section_height() + UiKit.Space.CLOSE
	var best := []
	var least := INF
	for a in range(1, n - 1):
		for b in range(a + 1, n):
			var tallest := maxf(maxf(over + down[a], down[b] - down[a]), down[n] - down[b])
			if tallest < least:
				least = tallest
				best = [a, b, n]
	return [best, least]


## The size of a club's guernsey on the ladder on a PC: a line of it is no taller.
const PAPERS_MARK := 20.0


## Another club on a phone: its place, guernsey and name on one line, its words opened and shut
## under them by a tap.
func _papers_opens(i: int, code: String, why: String, names: Dictionary) -> UiParts.RowButton:
	var b := UiParts.RowButton.new()
	b.name = "PapersOpen_%d" % i
	b.dress(Color.TRANSPARENT, Color.TRANSPARENT, 0)
	b.row.name = "PapersRow_%d" % i
	b.row.add_theme_constant_override("separation", UiKit.GAP)
	var pos := UiKit.figure(str(i + 1), UiKit.NUMBER)
	pos.custom_minimum_size.x = UiKit.px(28)
	pos.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pos.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.row.add_child(pos)
	var mark := UiKit.club_marker(code, 28.0)
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.row.add_child(mark)
	var nm := UiKit.lbl(GameDB.club_name(code), UiKit.NAME, UiKit.club_name_colour(UiKit.club_ink(code)), true)
	nm.name = "PapersClub_%d" % i
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nm.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.row.add_child(nm)
	var turn := UiKit.chevron()
	b.row.add_child(turn)
	var note := NameInk.label(why, names, UiKit.SECONDARY, UiKit.TEXT)
	note.name = "PapersBlurb_%d" % i
	note.visible = false
	b.under(note)
	b.pressed.connect(func():
		note.visible = not note.visible
		turn.pivot_offset = turn.size / 2.0
		turn.rotation = PI / 2.0 if note.visible else 0.0)
	UiKit.feel(b, "tick")
	return b


## One club on the papers' ladder ("PapersRow_<i>"): its place, guernsey and name, and `why`.
## On a PC the words run the column's full width under them; on a phone they stand beside.
func _papers_row(i: int, code: String, why: String, names: Dictionary) -> BoxContainer:
	var wide := _wide()
	var head := UiKit.hbox(UiKit.GAP)
	var pos := UiKit.figure(str(i + 1), UiKit.HEADING if wide else UiKit.NUMBER)
	pos.custom_minimum_size.x = UiKit.px(24 if wide else 28)
	pos.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_child(pos)
	var mark := UiKit.club_marker(code, PAPERS_MARK if wide else 28.0)
	head.add_child(mark)
	var nm := UiKit.lbl(GameDB.club_name(code), UiKit.NAME, UiKit.club_name_colour(UiKit.club_ink(code)), true)
	nm.name = "PapersClub_%d" % i
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var note: Control = null
	if why != "":
		note = NameInk.label(why, names, UiKit.SECONDARY, UiKit.TEXT)
		note.name = "PapersBlurb_%d" % i
	var row: BoxContainer = head
	if wide:
		for c in [pos, mark, nm]:
			(c as Control).size_flags_vertical = Control.SIZE_SHRINK_CENTER
		head.add_child(nm)
		if note != null:
			row = UiKit.vbox(0)
			row.add_child(head)
			row.add_child(note)
	else:
		for c in [pos, mark]:
			(c as Control).size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		var stack := UiKit.vbox(UiKit.Space.HAIR)
		stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stack.add_child(nm)
		if note != null:
			stack.add_child(note)
		head.add_child(stack)
	row.name = "PapersRow_%d" % i
	return row


# ---------------------------------------------------------------------------
# The prospects on offer to a pre-season match
# ---------------------------------------------------------------------------


## This year's class in your recruiters' order, and their read of each:
## [prospects, reads by id] (GameState.prospect_reads).
func _prospects_by_rank() -> Array:
	var list: Array = GameState.preseason_prospects()
	var reads: Dictionary = GameState.prospect_reads(list)
	list = list.duplicate()
	list.sort_custom(func(a, b): return int(reads[str(a["id"])]["rank"]) < int(reads[str(b["id"])]["rank"]))
	return [list, reads]


## A prospect's button: who he is, then where your recruiters rank him and
## their read of his OVR and POT, as the draft board shows them.
func _prospect_text(p: Dictionary, reads: Dictionary) -> String:
	var r: Dictionary = reads.get(str(p["id"]), {})
	return "%s  ·  %s, age %d\nRanked %s  ·  %s OVR  ·  %s POT" % [GameDB.player_display_name(p),
			str(UiKit.ROLE_LABEL.get(str(p.get("role", "")), str(p.get("role", "")))), int(float(p.get("age", 18.0))),
			PreSeason.ordinal(int(r.get("rank", 0))), DraftScouting.range_text(r.get("overall", [0, 0])),
			DraftScouting.range_text(r.get("potential", [0, 0]))]


## A played pre-season match, in either kind: node names start with `prefix`.
func _match_report(rep: Dictionary, prefix: String, pool: Array) -> Control:
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.name = prefix + "Report"
	var names: Array = rep.get("names", ["", ""])
	var goals: Array = rep.get("goals", [0, 0])
	var behinds: Array = rep.get("behinds", [0, 0])
	for side in range(2):
		var row := UiKit.hbox(UiKit.GAP)
		# A practice match: each club's name in its own ink, the score right after it.
		var ink: Color = UiKit.TEXT
		if prefix == "Practice":
			ink = UiKit.club_name_colour(UiKit.club_ink(GameState.my_club if side == 0 else str(rep.get("opponent", ""))))
		var nm := UiKit.lbl(str(names[side]), UiKit.NAME, ink, true)
		nm.name = prefix + "Side_%d" % side
		nm.autowrap_mode = TextServer.AUTOWRAP_OFF
		nm.custom_minimum_size = Vector2(150, 0)
		row.add_child(nm)
		var fig := UiKit.figure(UiKit.scoreline(int(goals[side]), int(behinds[side])), UiKit.NUMBER)
		fig.name = prefix + "Score_%d" % side
		row.add_child(fig)
		v.add_child(row)
	# On a PC the sections sit in two columns, so the whole report is in view.
	var cols: BoxContainer = UiKit.hbox(UiKit.Space.SPREAD) if _wide() else UiKit.vbox(UiKit.Space.CLOSE)
	var left := UiKit.vbox(UiKit.Space.CLOSE)
	var right := UiKit.vbox(UiKit.Space.CLOSE)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(left)
	cols.add_child(right)
	v.add_child(cols)
	for part in [["Stood out", "stood", prefix + "Stood"], ["Struggled", "struggled", prefix + "Struggled"]]:
		var ids: Array = rep.get(str(part[1]), [])
		if ids.is_empty():
			continue
		left.add_child(UiKit.spacer(UiKit.GAP))
		left.add_child(UiKit.section(str(part[0])))
		for i in range(ids.size()):
			left.add_child(_runner(str(ids[i]), "", "%s_%d" % [str(part[2]), i]))
	var hurt: Array = rep.get("hurt", [])
	if not hurt.is_empty():
		left.add_child(UiKit.spacer(UiKit.GAP))
		left.add_child(UiKit.section("Hurt in the match"))
		for i in range(hurt.size()):
			var l := UiKit.lbl(str(hurt[i]), UiKit.BODY, UiKit.BAD)
			l.name = prefix + "Hurt_%d" % i
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			left.add_child(l)
	# The medical panel sat on one of yours after a concussion in this match.
	# A cleared player is good news: body ink, not the injury red.
	var medical: Array = rep.get("medical", [])
	var cleared: Array = rep.get("medical_cleared", [])
	if not medical.is_empty():
		left.add_child(UiKit.spacer(UiKit.GAP))
		left.add_child(UiKit.section("Medical panel"))
		for i in range(medical.size()):
			var ok := i < cleared.size() and bool(cleared[i])
			var l := UiKit.lbl(str(medical[i]), UiKit.BODY, UiKit.TEXT if ok else UiKit.BAD)
			l.name = prefix + "Medical_%d" % i
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			left.add_child(l)
	var seen: Array = rep.get("prospects", [])
	if not seen.is_empty():
		var names_by_id := {}
		for p in pool:
			names_by_id[str(p["id"])] = GameDB.player_display_name(p)
		right.add_child(UiKit.spacer(UiKit.GAP))
		right.add_child(UiKit.section("Prospects seen"))
		var note := UiKit.lbl("Each line is on his draft card from now on.", UiKit.SECONDARY, UiKit.TEXT)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		right.add_child(note)
		for i in range(seen.size()):
			var row: Dictionary = seen[i]
			var box := UiKit.vbox(0)
			var n := UiKit.name_label(str(names_by_id.get(str(row["id"]), "A prospect")))
			n.name = prefix + "Seen_%d" % i
			box.add_child(n)
			var line := UiKit.lbl(str(row.get("line", "")), UiKit.SECONDARY, UiKit.TEXT)
			line.name = prefix + "SeenLine_%d" % i
			line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			box.add_child(line)
			box.add_child(UiKit.rule())
			right.add_child(box)
	return v


# ---------------------------------------------------------------------------
# The practice match: the club you play, your side and plan, who to trial
# ---------------------------------------------------------------------------
## The line that counts the prospects trialled.
var _trial_count: Label
## The line that says what the trials cost.
var _trial_cost: Label
## Each prospect's trial button by id.
var _trial_rows := {}       # prospect id -> Button


## Before it is played. Nothing is chosen for him: the side is the one he has
## named, the plan the one he has set, and the trial is his to fill or leave.
func _practice_setup() -> Control:
	var v := UiKit.vbox(UiKit.SECTION)
	v.name = "PracticeSetup"
	var opp := GameState.practice_opponent()
	var fixture := UiKit.vbox(UiKit.Space.CLOSE)
	fixture.add_child(_practice_duel(opp))
	var at_home := UiKit.lbl("Both clubs trial prospects of their own. Our listed players carry %d%% of a normal match's injury risk. A trialled prospect cannot be hurt." % roundi(float(PreSeason.tune("practice_injury_rate")) * 100.0),
			UiKit.SECONDARY, UiKit.TEXT)
	at_home.name = "PracticeRisk"
	at_home.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fixture.add_child(at_home)
	v.add_child(fixture)

	var mine := UiKit.vbox(UiKit.Space.CLOSE)
	mine.add_child(UiKit.section("Our side and plan"))
	var side := UiKit.lbl("Our side as named in Selection, or our best available. Injured players sit out.",
			UiKit.BODY, UiKit.TEXT)
	side.name = "PracticeSide"
	side.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mine.add_child(side)
	var plan := UiKit.lbl("Game plan: %s" % CoachReport.plan_label(GameState.club_plan), UiKit.BODY, UiKit.TEXT, true)
	plan.name = "PracticePlan"
	mine.add_child(plan)
	var ways := UiKit.hbox(UiKit.Space.CLOSE)
	for nav in [["Selection", "selection", "PracticeSelection"], ["Game plan", "coaching", "PracticePlanGo"]]:
		var b := UiKit.btn(str(nav[0]), UiKit.BODY)
		b.name = str(nav[2])
		b.custom_minimum_size = Vector2(0, 44)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL if not _wide() else Control.SIZE_SHRINK_BEGIN
		var key := str(nav[1])
		b.pressed.connect(func(): Router.go(key))
		ways.add_child(b)
	mine.add_child(ways)
	v.add_child(mine)

	var guests := UiKit.vbox(UiKit.Space.CLOSE)
	guests.name = "PracticeInvites"
	guests.add_child(UiKit.section("Prospects to trial"))
	var sides := _sides([["pick", "His draft card gets a line on how he went against a senior side. Our recruiters' read of his rating gets %d%% tighter. He cannot be hurt." % roundi((1.0 - float(PreSeason.tune("seen_uncertainty"))) * 100.0), ""]],
			[["other", _trial_cost_text(GameState.practice_invites()), ""]], ["PracticeGain", "PracticeCost"], _wide())
	guests.add_child(sides)
	_trial_cost = sides.find_child("PracticeCost", true, false)
	_trial_count = UiKit.lbl("", UiKit.BODY, UiKit.TEXT, true)
	_trial_count.name = "PracticeCount"
	# The spots you leave empty your recruiters fill when the match is played;
	# this fills them now, so you can see who they would take.
	var head := UiKit.hbox(UiKit.GAP)
	_trial_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_trial_count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_trial_count)
	var fill := UiKit.btn("Recruiters fill the rest", UiKit.BODY)
	fill.name = "PracticeFill"
	fill.custom_minimum_size = Vector2(0, 44)
	fill.pressed.connect(func():
		GameState.practice_fill_invites()
		_refresh_trial())
	head.add_child(fill)
	guests.add_child(head)
	_trial_rows = {}
	var grid := GridContainer.new()
	grid.name = "PracticeProspects"
	grid.columns = 3 if _wide() else 1
	grid.add_theme_constant_override("h_separation", UiKit.GAP)
	grid.add_theme_constant_override("v_separation", UiKit.Space.CLOSE)
	var reads := _prospects_by_rank()
	for p in reads[0]:
		var id := str(p["id"])
		var b := UiKit.btn("", UiKit.BODY)
		b.name = "Trial_" + id
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		# The row is as wide as the column, never its words: long lines wrap.
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(0, 52)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.text = _prospect_text(p, reads[1])
		b.pressed.connect(func():
			GameState.toggle_practice_invite(id)
			_refresh_trial())
		_trial_rows[id] = b
		grid.add_child(b)
	guests.add_child(grid)
	v.add_child(guests)
	_refresh_trial()
	return v


## The two clubs of the practice match, each on its own colours in its guernsey: ours at the
## left at home, `opp` at the right.
func _practice_duel(opp: String) -> Control:
	var low := _wide() and _low()
	var board := PanelContainer.new()
	board.name = "PracticeDuel"
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.clip_contents = true
	board.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	board.add_child(ClubDuel.new().setup(GameState.my_club, opp))
	var sides := UiKit.hbox(UiKit.Space.APART)
	board.add_child(sides)
	for side in [[GameState.my_club, "PracticeHome", "Home"], [opp, "PracticeAway", "Away"]]:
		var one := UiKit.vbox(0)
		one.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		one.add_child(UiKit.spacer(UiKit.GAP))
		var worn := UiParts.worn(str(side[0]), 0, 56.0 if low else 88.0)
		worn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		one.add_child(worn)
		var nm := UiKit.fit_line(PackedStringArray([GameDB.club_name(str(side[0])), GameDB.club_short(str(side[0]))]), UiKit.H1, Color.WHITE, true)
		nm.name = str(side[1])
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		one.add_child(nm)
		var where := UiKit.line(str(side[2]), UiKit.SECONDARY, Color.WHITE)
		where.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		one.add_child(where)
		one.add_child(UiKit.spacer(UiKit.GAP))
		sides.add_child(one)
	return board


## Repaints the trial buttons, the count and the cost line.
func _refresh_trial() -> void:
	var invites: Array = GameState.practice_invites()
	for id in _trial_rows:
		_paint_choice(_trial_rows[id], invites.has(str(id)))
	if _trial_count != null and is_instance_valid(_trial_count):
		_trial_count.text = "%d of %d trialled" % [invites.size(), PreSeason.practice_guests()]
	if _trial_cost != null and is_instance_valid(_trial_cost):
		_trial_cost.text = _trial_cost_text(invites)


## The trial's cost, sized: how far below the players they replace the chosen
## prospects rate (every prospect on offer, before any is chosen).
func _trial_cost_text(invites: Array) -> String:
	var gap := GameState.practice_trial_gap_pct(invites)
	match invites.size():
		0:
			if gap <= 0:
				return "A prospect takes the place of our weakest player in his line. The prospects here rate no lower than the players they would replace."
			return "A prospect takes the place of our weakest player in his line. On average the prospects here rate about %d%% below the player they would replace. Our side is weaker on the day." % gap
		1:
			if gap <= 0:
				return "He takes the place of our weakest player in his line. He rates no lower than that player."
			return "He takes the place of our weakest player in his line. He rates about %d%% below that player. Our side is weaker on the day." % gap
	if gap <= 0:
		return "Each takes the place of our weakest player in his line. They rate no lower than the players they replace."
	return "Each takes the place of our weakest player in his line. On average they rate about %d%% below the players they replace. Our side is weaker on the day." % gap


## The bonding week's card, answered here as on the hub. On a PC the one answered has the page's
## room, with what came of it in larger words; over one still to answer our stripes take what a
## tall window has left.
func _story_cards() -> Control:
	var v := UiKit.vbox(UiKit.Space.ROOM)
	v.name = "PreSeasonCards"
	var names := NameInk.from_lists(GameState.season.lists)
	var said := _wide() and not _story_open()
	if _tall() and not said:
		v.add_theme_constant_override("separation", 0)
		v.add_child(_spare_stage(v))
	for i in range(GameState.week_events.size()):
		var card := EventCardView.build(i, not _wide(), func(): _build(),
				func(t: String): EventCardView.rule_sheet(self, t), names, said)
		if said:
			UiKit.set_font_size(card.find_child("EventOutcome_%d" % i, true, false), UiKit.NAME)
			card = _said_board(card, true)
		v.add_child(card)
	return v


## The least height our stripes and guernsey are drawn in.
const STAGE_LEAST := 112.0


## Our stripes and guernsey for the head of `column`, in the height the cards under them leave:
## away where that is too little. They ask for no height themselves, so their coming and going
## changes nothing they are measured by.
static func _spare_stage(column: VBoxContainer) -> Control:
	var stage := UiParts.ClubStage.new(GameState.my_club, false)
	_quieten(stage)
	var fit := func() -> void:
		var left := column.size.y
		for c: Control in column.get_children():
			if c != stage:
				left -= c.get_combined_minimum_size().y
		stage.visible = left >= STAGE_LEAST
	column.resized.connect(fit)
	column.minimum_size_changed.connect(fit)
	return stage


## Our stripes as two shades of our own colour, so the guernsey is the bright thing on them.
static func _quieten(stage: UiParts.ClubStage) -> void:
	var fill := UiKit.plate_fill(UiKit.club_ink(GameState.my_club))
	var cloth := (stage.get_node("Stripes") as CanvasItem).material as ShaderMaterial
	cloth.set_shader_parameter("col_a", UiKit.PANEL.lerp(fill, 0.5))
	cloth.set_shader_parameter("col_b", UiKit.PANEL.lerp(fill, 0.3))


## How well we know each game plan, side by side, under a low window's card where the card
## leaves it room: a taller window has it beside the card.
func _known_strip() -> UiParts.FitRows:
	var fit := UiParts.FitRows.new()
	var v := UiKit.vbox(UiKit.Space.TIGHT)
	v.name = "KnownStrip"
	v.add_child(UiKit.spacer(UiKit.GAP))
	v.add_child(UiKit.subhead("How well we know each game plan"))
	var row := UiKit.hbox(UiKit.Space.GUTTER)
	v.add_child(row)
	for g in PreSeason.DRILL_PLANS:
		var one := UiKit.vbox(0)
		one.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var now: float = GameState.plan_fluency(GameState.my_club, str(g))
		var over := UiKit.hbox(UiKit.GAP)
		over.add_child(UiKit.line(CoachReport.plan_label(str(g)), UiKit.BODY, UiKit.TEXT, true))
		over.add_child(UiKit.line(PreSeason.fluency_short(now), UiKit.SECONDARY, UiKit.TEXT))
		one.add_child(over)
		one.add_child(Known.new(now, now))
		row.add_child(one)
	fit.add_child(v)
	return fit


## True while a bonding card waits for an answer.
func _story_open() -> bool:
	for e in GameState.week_events:
		if not bool((e as Dictionary).get("resolved", false)):
			return true
	return false


# ---------------------------------------------------------------------------
# The player meetings (director, 2026-11-17, rule 69a): each player's stat
# focus for the season, and any position he sets out to learn. A position
# change starts at the practice match. The focus picks are locked in together
# at "Meetings done"; a position change is set at its tap, as on Training.
# ---------------------------------------------------------------------------
## The line on the page where there is room for one at a time (PreSeason.GROUPS).
var _meet_line := ""
## The player whose meeting is open, or "".
var _meet_open := ""        # the player whose meeting is open, or ""
## Each player's stat focus picked this meeting, set at Meetings done.
var _focus_draft := {}      # player id -> the stat focus picked this meeting
## The players ticked for one stat focus together.
var _meet_sel := {}         # player id -> true: ticked for one stat focus together
## Each player's own plan before a position change was set here.
var _plan_before := {}      # player id -> his own plan before a position change was set here


## The meetings: the list by line, best first (director, 2026-11-24: "it should be grouped
## together to fit on 1 page"). A PC has the four lines side by side; a phone and a low PC
## window have a tab for each, so a player is a tile a thumb can hit.
func _meetings_section() -> Control:
	var v := UiKit.vbox(UiKit.GAP)
	v.name = "PreSeasonMeetings"
	var lines := {}
	var longest := 1
	for g in PreSeason.GROUPS:
		var line := []
		for p in GameState.my_list:
			if PreSeason.group_of(p) == g:
				line.append(p)
		if line.is_empty():
			continue
		line.sort_custom(func(a, b): return int(Rating.ovr(a, 0)) > int(Rating.ovr(b, 0)))
		lines[str(g)] = line
		longest = maxi(longest, line.size())
	if not _wide() or _low():
		if not lines.has(_meet_line):
			_meet_line = str(lines.keys()[0]) if not lines.is_empty() else ""
		v.add_child(_meet_tabs(lines))
		for g in lines:
			var one := _meet_column(g, lines[g], 0.0)
			one.visible = g == _meet_line
			v.add_child(one)
		return v
	# Every row as tall as the window has room for, all of them in view (director,
	# 2026-11-25: "too small on pc too, too much empty space"): what stands round them takes 255 px,
	# and 45 for each doubling of the type.
	var room := UiKit.view_height(self) - 255.0 - 45.0 * (UiKit.text_scale - 1.0)
	var row_h := floorf((room + 1.0) / float(longest)) - 1.0
	if row_h >= 44.0:
		row_h = maxf(43.0, floorf((room + UiKit.Space.THIN) / float(longest)) - UiKit.Space.THIN)
	row_h = clampf(row_h, 26.0, 58.0)
	var cols := UiKit.hbox(UiKit.Space.COLUMN)
	v.add_child(cols)
	for g in lines:
		cols.add_child(_meet_column(g, lines[g], row_h))
	return v


## A tab for each line, with how many are in it; the words alone at the larger text.
func _meet_tabs(lines: Dictionary) -> HBoxContainer:
	var h := UiKit.hbox(0)
	h.name = "MeetTabs"
	for g in lines:
		var key := str(g)
		var words := str(PreSeason.GROUP_LABEL[key])
		var t := UiKit.tab("%s %d" % [words, (lines[key] as Array).size()] if UiKit.text_scale < 1.1 else words, false)
		t.name = "MeetTab_" + key
		t.custom_minimum_size = Vector2(36, 44)
		UiKit.set_font_size(t, UiKit.SECONDARY)
		t.add_theme_font_override("font", UiKit.BOLD)
		t.size_flags_stretch_ratio = UiKit.BOLD.get_string_size(t.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
				UiKit.px(UiKit.SECONDARY)).x + 8.0
		_paint_group_tab(t, key == _meet_line)
		t.pressed.connect(func():
			_meet_line = key
			_build())
		h.add_child(t)
	return h


## A line's players under how many of them have a stat focus, with a tick for all of them.
## `row_h` is a row's height on a PC; 0 stands them as tiles, two across on a phone.
func _meet_column(g: String, line: Array, row_h: float) -> VBoxContainer:
	var col := UiKit.vbox(UiKit.Space.CLOSE)
	col.name = "MeetLine_" + g
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var ids := []
	var done := 0
	for p in line:
		ids.append(str(p["id"]))
		done += 1 if _has_meeting_set(p) else 0
	var head := UiKit.hbox(UiKit.Space.CLOSE)
	var says := UiKit.vbox(0)
	says.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	says.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if row_h > 0.0:
		says.add_child(UiKit.section(str(PreSeason.GROUP_LABEL[g])))
	var how := UiKit.lbl("%d of %d have a stat focus" % [done, line.size()], UiKit.BODY if row_h == 0.0 else UiKit.SECONDARY, UiKit.TEXT, row_h == 0.0)
	how.name = "MeetCount_" + g
	says.add_child(how)
	head.add_child(says)
	head.add_child(_tick_button("MeetAll_" + g, "All", _all_ticked(ids), func():
		_tick_many(ids, not _all_ticked(ids))))
	col.add_child(head)
	if row_h > 0.0:
		var rows := UiKit.vbox(0 if row_h < 44.0 else UiKit.Space.THIN)
		for i in line.size():
			if i > 0 and row_h < 44.0:
				rows.add_child(Deal.hairline())
			rows.add_child(_meeting_tile(line[i], row_h))
		col.add_child(rows)
		return col
	var grid := GridContainer.new()
	grid.columns = 4 if _wide() else (2 if UiKit.text_scale < 1.2 else 1)
	grid.add_theme_constant_override("h_separation", UiKit.Space.CLOSE)
	grid.add_theme_constant_override("v_separation", UiKit.Space.CLOSE)
	for p in line:
		grid.add_child(_meeting_tile(p, 50.0))
	col.add_child(grid)
	return col


## The widest a man's name and rating spread on his tile: a wide one leaves the rest clear.
const TILE_MOST := 240.0


## One player: a tick to take him along with others, then his name and rating over the stat he
## works on this season, or what kind of player he is while he has none. A tap on him opens
## his meeting. Under 44 px tall it is one line of a PC's column.
func _meeting_tile(p: Dictionary, row_h: float) -> Control:
	var pid := str(p["id"])
	var ticked := _meet_sel.has(pid)
	var lit := ticked or _meet_open == pid
	var ink := UiKit.club_name_colour(UiKit.club_ink(GameState.my_club, UiKit.SURFACE if lit else UiKit.PANEL_ALT))
	var word := _meeting_word(p)
	var line := row_h < 44.0
	var box := PanelContainer.new()
	box.name = "Meet_" + pid
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var face := UiKit.SURFACE if lit else (Color.TRANSPARENT if line else UiKit.PANEL_ALT)
	var sb := UiKit.card_box(UiKit.label_ink() if word != "" else Color.TRANSPARENT, 0, face)
	sb.content_margin_left = 4
	box.add_theme_stylebox_override("panel", sb)
	var h := UiKit.hbox(0)
	box.add_child(h)
	var tick := _tick_button("MeetTick_" + pid, "", ticked, func():
		_tick_many([pid], not _meet_sel.has(pid)))
	tick.custom_minimum_size = Vector2(44, row_h)
	h.add_child(tick)
	var tap := UiParts.RowButton.new()
	tap.name = "MeetTap_" + pid
	tap.dress(Color.TRANSPARENT, Color.TRANSPARENT, 0)
	tap.inset(0, UiKit.GAP, 0 if line else UiKit.Space.TIGHT)
	tap.least = row_h / UiKit.text_scale
	tap.pressed.connect(func():
		_meet_open = pid
		_build())
	h.add_child(tap)
	# His whole name where the row has room for it, then his initial, then his surname alone.
	var full := GameDB.player_display_name(p)
	var forms := UiKit.name_forms(full)
	forms[-1] = GameDB.card_surname(p)
	var n := UiKit.fit_line(forms, UiKit.BODY, ink, true)
	n.name = "MeetName_" + pid
	n.tooltip_text = full
	var ovr := UiKit.line(str(int(Rating.ovr(p, 0))), UiKit.BODY, UiKit.TEXT, true)
	ovr.name = "MeetRating_" + pid
	# What he works on reads as set: its arrow and full ink. Without one, who he is, quietly.
	var said := UiKit.line(word if word != "" else Roles.label(p), UiKit.SECONDARY, UiKit.TEXT if word != "" else UiKit.MUTED)
	said.name = "MeetSaid_" + pid
	said.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var second := UiKit.hbox(UiKit.Space.TIGHT)
	second.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if word != "" and GameState.project_job(p) == "":
		var up := Deal.icon("development", 16, UiKit.label_ink())
		up.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		second.add_child(up)
	second.add_child(said)
	if line:
		tap.row.add_theme_constant_override("separation", UiKit.GAP)
		tap.row.add_child(n)
		tap.row.add_child(second)
		ovr.custom_minimum_size.x = UiKit.px(22)
		ovr.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		tap.row.add_child(ovr)
	else:
		var v := UiKit.vbox(0)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		tap.row.add_child(v)
		var top := UiKit.hbox(UiKit.Space.CLOSE)
		top.add_child(n)
		top.add_child(ovr)
		v.add_child(Deal.Capped.new(top, UiKit.px(TILE_MOST)))
		v.add_child(second)
	NewsFront._ignore_mouse(tap.row)
	return box


## A tick box (with a word beside it, or none) that a finger can hit: the
## whole button takes the tap, the box is drawn inside it.
func _tick_button(node_name: String, word: String, on: bool, on_press: Callable) -> Button:
	var b := Button.new()
	b.name = node_name
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var none := StyleBoxEmpty.new()
	for st in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(st, none)
	b.set_meta("ticked", on)
	UiKit.feel(b, "tick")
	var h := UiKit.hbox(UiKit.Space.CLOSE)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var tick := TickBox.new()
	tick.on = on
	tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tick.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(tick)
	var w := 0.0
	if word != "":
		var l := UiKit.line(word, UiKit.BODY, UiKit.TEXT, true)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(l)
		w = UiKit.BOLD.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(UiKit.BODY)).x + UiKit.Space.CLOSE
	b.add_child(h)
	b.custom_minimum_size = Vector2(ceilf(TickBox.SIDE + w) + UiKit.Space.LOOSE, 44.0)
	b.pressed.connect(on_press)
	return b


## The box itself: an outline, filled in the club's ink with a tick when on.
class TickBox extends Control:
	## How wide and how tall it is.
	const SIDE := 22.0
	## True when ticked.
	var on := false

	## Sets the box's size.
	func _init() -> void:
		custom_minimum_size = Vector2(SIDE, SIDE)

	## Draws the outline, or the filled box and its tick.
	func _draw() -> void:
		var r := Rect2(Vector2(1, 1), size - Vector2(2, 2))
		if on:
			var fill := UiKit.primary_fill(UiKit.club_ink(GameState.my_club, UiKit.PANEL))
			draw_rect(r, fill, true)
			var at := func(x: float, y: float) -> Vector2: return Vector2(size.x * x, size.y * y)
			draw_polyline(PackedVector2Array([at.call(0.24, 0.52), at.call(0.43, 0.71), at.call(0.77, 0.29)]),
					UiKit.primary_label(fill), 2.8, true)
		else:
			draw_rect(r, UiKit.MUTED, false, 2.0)


## True when every id is ticked, and there is one.
func _all_ticked(ids: Array) -> bool:
	for id in ids:
		if not _meet_sel.has(str(id)):
			return false
	return not ids.is_empty()


## Ticks or unticks every id and rebuilds.
func _tick_many(ids: Array, on: bool) -> void:
	for id in ids:
		if on:
			_meet_sel[str(id)] = true
		else:
			_meet_sel.erase(str(id))
	_build()


# ---------------------------------------------------------------------------
# One stat focus for every ticked player (director, 2026-11-25: "multi click
# players and set stat focus for multiple at once"; he picked tick boxes, and
# for mixed lines "All stats, skip some": a player who can't train the stat
# keeps his own, and the panel names him first).
# ---------------------------------------------------------------------------
## The group focus sheet's parts while it is open.
var _group_box := {}
## The stat picked on the group sheet, or "".
var _group_pick := ""


## True while the group focus sheet is open.
func _group_sheet_open() -> bool:
	return not _group_box.is_empty() and is_instance_valid(_group_box["overlay"]) \
			and not (_group_box["overlay"] as Control).is_queued_for_deletion()


## Closes the group focus sheet and clears its pick.
func _close_group() -> void:
	if _group_sheet_open():
		(_group_box["overlay"] as Control).queue_free()
	_group_box = {}
	_group_pick = ""


## Whether this stat can be set for him now: his role trains it, nothing is
## locked in for the season and he is not learning a position.
func _can_take(p: Dictionary, key: String) -> bool:
	return not GameState.focus_locked(p) and GameState.project_job(p) == "" \
			and GameState.focus_options(p).has(key)


## The ticked players, in list order.
func _selected_players() -> Array:
	var out := []
	for p in GameState.my_list:
		if _meet_sel.has(str(p["id"])):
			out.append(p)
	return out


## Opens the stat focus sheet for the ticked players, with Cancel and Set.
func _open_group_focus() -> void:
	_close_group()
	if _selected_players().is_empty():
		return
	_group_box = UiKit.modal_box(self, 760.0 if _wide() else 560.0)
	var overlay: Control = _group_box["overlay"]
	overlay.name = "MeetGroupSheet"
	UiKit.close_on_outside_tap(_group_box, func():
		_group_box = {}
		_group_pick = "")
	var cancel := UiKit.btn("Cancel", UiKit.NAME)
	cancel.name = "MeetGroupCancel"
	cancel.pressed.connect(_close_group)
	var set_it := UiKit.btn("Set", UiKit.NAME, true)
	set_it.name = "MeetGroupSet"
	set_it.pressed.connect(_on_group_set)
	UiParts.foot(_group_box["footer"], null, [cancel, set_it], _wide())
	_fill_group_sheet()


## Fills the group sheet: each stat, with how many of them can take it where some can't, Set for
## the takers, and who keeps his own focus.
func _fill_group_sheet() -> void:
	var picked := _selected_players()
	var body: VBoxContainer = _group_box["body"]
	UiKit.clear(body)
	body.add_child(UiKit.sheet_title("Stat focus for %d players" % picked.size()))
	body.add_child(UiKit.lbl("About a third of each one's training goes into it. Locked in at Meetings done.",
			UiKit.BODY, UiKit.TEXT))
	var options := []
	for row in GameState.TRAIN_STATS:
		var key := str(row[0])
		var n := 0
		for p in picked:
			if _can_take(p, key):
				n += 1
		if n > 0:
			options.append([key, str(row[1]), "%d of %d" % [n, picked.size()] if n < picked.size() else "",
					float(n) / float(picked.size())])
	body.add_child(_focus_grid("MeetGroupFocus", options, _group_pick, 3 if _wide() else 2, func(key: String):
		_group_pick = key
		_fill_group_sheet(), UiKit.CHOICE))
	var set_it := _group_box["footer"].find_child("MeetGroupSet", true, false) as Button
	if _group_pick == "":
		set_it.text = "Set"
		set_it.disabled = true
		return
	var takers := 0
	var skipped := []
	for p in picked:
		if _can_take(p, _group_pick):
			takers += 1
		else:
			skipped.append(GameDB.card_surname(p))
	set_it.disabled = takers == 0
	set_it.text = "Set for %d" % takers
	if not skipped.is_empty():
		var who := ", ".join(skipped.slice(0, skipped.size() - 1)) + " and " + str(skipped[-1]) \
				if skipped.size() > 1 else str(skipped[0])
		var skip := UiKit.lbl("%s can't train %s and %s their own focus." % [who,
				GameState.train_stat_label(_group_pick).to_lower(), "keep" if skipped.size() > 1 else "keeps"],
				UiKit.BODY, UiKit.TEXT)
		skip.name = "MeetGroupSkip"
		body.add_child(skip)


## Stats to pick from (UiParts.figure_choices), each figure in the size its words need, one
## without a figure as its words alone. The larger text takes one to a row.
func _focus_grid(called: String, options: Array, current: String, across: int, on_pick: Callable, figure_fs := UiKit.NAME) -> GridContainer:
	var grid := UiParts.figure_choices(called, options, current, across if UiKit.text_scale < 1.2 or _wide() else 1, on_pick,
			(36.0 if _wide() else 44.0) / UiKit.text_scale)
	for b in grid.get_children():
		(b as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var figure := b.find_child("Figure", true, false) as Label
		if figure_fs != UiKit.NAME:
			UiKit.set_font_size(figure, figure_fs)
		figure.visible = figure.text != ""
		(b.find_child("Meter", true, false) as Control).visible = figure.visible
	return grid


## Gives the picked stat to every ticked player who can take it, then clears the ticks.
func _on_group_set() -> void:
	if _group_pick == "":
		return
	for p in _selected_players():
		if _can_take(p, _group_pick):
			_focus_draft[str(p["id"])] = _group_pick
	_close_group()
	_meet_sel = {}
	_build()


## Whether this meeting has set him anything: a stat focus or a position.
func _has_meeting_set(p: Dictionary) -> bool:
	var pid := str(p["id"])
	return str(_focus_draft.get(pid, GameState.stat_focus(p))) != "" or GameState.project_job(p) != ""


## What he works on this season: "Kicking", "Learning key forward", or "" with neither set.
func _meeting_word(p: Dictionary) -> String:
	var job := GameState.project_job(p)
	if job != "":
		return "Learning %s" % str(GameState.LEARN_JOBS[job]["word"])
	var focus := str(_focus_draft.get(str(p["id"]), GameState.stat_focus(p)))
	return "" if focus == "" else GameState.train_stat_label(focus)


# ---------------------------------------------------------------------------
# The open meeting sits in a panel over the page; closing it (Close, a tap
# outside, Android Back) leaves the four lines as they were.
# ---------------------------------------------------------------------------
## The meeting sheet's parts while it is open.
var _meet_box := {}


## True while a meeting sheet is open.
func _meet_sheet_open() -> bool:
	return not _meet_box.is_empty() and is_instance_valid(_meet_box["overlay"]) \
			and not (_meet_box["overlay"] as Control).is_queued_for_deletion()


## Closes the meeting sheet and rebuilds the list.
func _close_meeting() -> void:
	if _meet_sheet_open():
		(_meet_box["overlay"] as Control).queue_free()
	_meet_box = {}
	if _meet_open != "":
		_meet_open = ""
		_build()


## Opens, refreshes or closes the meeting panel to match _meet_open. Runs at the
## end of every _build, so a pick inside it redraws its choices in place.
func _sync_meeting_sheet() -> void:
	var p: Dictionary = GameState.list_player(_meet_open) if _meet_open != "" else {}
	if p.is_empty() or GameState.preseason_stop() != "meetings":
		if _meet_sheet_open():
			(_meet_box["overlay"] as Control).queue_free()
		_meet_box = {}
		return
	if not _meet_sheet_open():
		_meet_box = UiKit.modal_box(self, 1220.0 if _wide() else 560.0)
		var overlay: Control = _meet_box["overlay"]
		overlay.name = "MeetSheet"
		UiKit.close_on_outside_tap(_meet_box, func():
			_meet_box = {}
			_meet_open = ""
			_build())
		var close := UiKit.btn("Close", UiKit.NAME)
		close.name = "MeetClose"
		close.pressed.connect(_close_meeting)
		UiParts.foot(_meet_box["footer"], null, [close], _wide())
	var body: VBoxContainer = _meet_box["body"]
	var places: Array = UiKit.scroll_places(body)
	UiKit.clear(body)
	if not _wide():
		# A phone has no profile beside the choices: who this is, at the top, and a tap
		# opens it.
		body.add_child(_his_row(p, "MeetProfileOpen"))
	body.add_child(_meeting(p))
	UiKit.restore_places(body, places)


## One of ours as a row: his number, name, kind and age, with his rating when `rated`; a tap
## opens his profile.
func _his_row(p: Dictionary, called: String, rated := true) -> UiParts.RowButton:
	var row := UiParts.player_row(p, GameState.my_club, "%s · %d years old" % [Roles.label(p), int(p.get("age", 0))])
	row.name = called
	if rated:
		row.row.add_child(UiParts.rating_plates(int(Rating.ovr(p, 0)), 0))
	row.row.add_child(UiKit.chevron())
	NewsFront._ignore_mouse(row.row)
	row.pressed.connect(func(): PlayerSheet.open(self, p))
	return row


## What a man of each line is called in a sentence ("his rating as a midfielder").
const LINE_NOUN := {"RUCK": "ruck", "MID": "midfielder", "DEF": "defender", "FWD": "forward"}
## Small counts as words.
const COUNT_WORD := ["none", "one", "two", "three", "four", "five", "six"]


## What of the window's height a meeting's sheet needs round what it holds: the page's edge, its
## own, and its foot.
const MEET_FRAME := 116.0


## In a low window his choices take this much of the sheet against his profile's 1: three of his
## stats to a row, so all of them are in view.
const LOW_CHOICES := 1.4


## His meeting: the stat focus for the season, then a position to learn. On a
## PC the choices take the left half and his profile the right (director,
## 2026-11-24: "shrink them to fit half the space on the left, and put the
## player's profile on the right ... on pc anyway"); a phone keeps one column.
func _meeting(p: Dictionary) -> Control:
	var pid := str(p["id"])
	var v := _meeting_choices(p)
	if not _wide():
		v.name = "Meeting_" + pid
		return v
	var cols := UiKit.hbox(UiKit.Space.SPREAD)
	cols.name = "Meeting_" + pid
	v.name = "MeetChoices"
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL if _tall() else Control.SIZE_SHRINK_BEGIN
	# His profile turns by itself, so it is read with the choices still beside it; in a low
	# window they are longer than the sheet too.
	var room := UiKit.view_height(self) - MEET_FRAME - 40.0 * (UiKit.text_scale - 1.0)
	if _low():
		var turn := UiKit.scroll(v)
		turn.custom_minimum_size.y = room
		turn.size_flags_stretch_ratio = LOW_CHOICES
		cols.add_child(turn)
	else:
		cols.add_child(v)
	var card := UiKit.panel(UiKit.PANEL)
	card.name = "MeetProfile"
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var body := UiKit.vbox(UiKit.Space.CLOSE)
	card.add_child(body)
	PlayerSheet.profile_body(body, p, self)
	if _low() or UiKit.text_scale > 1.2:
		# Half of a low window is room for one column of his ratings, not two, and so is half of a
		# full one in the largest text.
		for grid: GridContainer in body.find_children("AttrGrid_*", "GridContainer", true, false):
			grid.columns = 1
	var read := UiKit.scroll(card, UiKit.PANEL)
	read.name = "MeetRead"
	read.custom_minimum_size.y = room
	cols.add_child(read)
	return cols


## The stat focus choices for the season (or why he has none), then the position to learn. The
## stats his position is rated on come first, in bold (director, 2026-11-24: "stats that their
## position is rated on should be highlighted").
func _meeting_choices(p: Dictionary) -> VBoxContainer:
	var pid := str(p["id"])
	var v := UiKit.vbox(UiKit.GAP)
	var year := GameState.season_year
	v.add_child(UiKit.sheet_title("Stat focus for %d" % year))
	if GameState.project_job(p) != "":
		var hold := UiKit.lbl("On hold while he learns a position. All his training goes into the new role.", UiKit.BODY, UiKit.TEXT)
		hold.name = "MeetFocusHold"
		v.add_child(hold)
	elif GameState.focus_locked(p):
		var locked := UiKit.lbl("%s, locked in for %d." % [GameState.train_stat_label(GameState.stat_focus(p)), year],
				UiKit.BODY, UiKit.TEXT)
		locked.name = "MeetFocusLocked"
		v.add_child(locked)
	else:
		v.add_child(UiKit.lbl("About a third of his training goes into it. Locked in at Meetings done.", UiKit.BODY, UiKit.TEXT))
		var keys: Array = GameState.focus_options(p)
		var rated := []
		for key in PlayerProfile.rated_on(p):
			if keys.has(key):
				rated.append(key)
		var others := keys.filter(func(key): return not rated.has(key))
		var tight := _wide() and _low()
		var both := UiKit.vbox(UiKit.Space.TIGHT if tight else UiKit.Space.CLOSE)
		both.name = "MeetFocus"
		both.size_flags_vertical = Control.SIZE_EXPAND_FILL if _tall() else Control.SIZE_FILL
		v.add_child(both)
		var current := str(_focus_draft.get(pid, GameState.stat_focus(p)))
		var pick := func(key: String):
			_focus_draft[pid] = key
			_build()
		var head_fs := UiKit.BODY if _tall() else UiKit.SECONDARY
		for part in [[rated, "RatedOn"], [others, "OtherStats"]]:
			var stats: Array = part[0]
			if stats.is_empty():
				continue
			if part[1] == "RatedOn":
				var key_line := UiKit.lbl("His rating as a %s rests most on %s." % [
						str(LINE_NOUN.get(str(p.get("role", "MID")), "player")),
						"this one" if rated.size() == 1 else "these %s" % COUNT_WORD[mini(rated.size(), COUNT_WORD.size() - 1)]],
						head_fs, UiKit.TEXT, true)
				key_line.name = "MeetFocusRated"
				both.add_child(key_line)
			elif not rated.is_empty():
				both.add_child(UiKit.spacer(UiKit.Space.SLIM))
				both.add_child(UiKit.lbl("The other stats he can work on", head_fs, UiKit.TEXT, true))
			var options := []
			for key in stats:
				var now := PlayerProfile.attr_text(p, str(key))
				options.append([str(key), GameState.train_stat_label(str(key)), now, clampf(float(now) / 99.0, 0.0, 1.0)])
			var grid := _focus_grid("MeetFocus", options, current, _stats_across(), pick)
			if tight:
				grid.add_theme_constant_override("v_separation", UiKit.Space.TIGHT)
			elif _tall():
				_fill_down(grid)
			if part[1] == "OtherStats":
				for b in grid.get_children():
					(b.find_child("Words", true, false) as Label).add_theme_font_override("font", UiKit.FONT)
			grid.name = str(part[1])
			both.add_child(grid)
	var learn := _meeting_learn(p)
	if learn != null:
		v.add_child(learn)
	return v


## How many of his stats, or of the positions he could learn, stand side by side in his meeting:
## three where the sheet has its full width, so a figure stays by its name.
func _stats_across() -> int:
	return 3 if _tall() or (UiKit.view_width(self) >= 600.0 and UiKit.text_scale < 1.1) else 2


## Lets a grid of stats share the height a full window has to spare: each stat a size up (the
## larger text has its size already), its name and figure over its bar in the middle of the button.
static func _fill_down(grid: GridContainer) -> void:
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.size_flags_stretch_ratio = ceilf(float(grid.get_child_count()) / grid.columns)
	for b: UiParts.RowButton in grid.get_children():
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		b.row.size_flags_vertical = Control.SIZE_FILL
		if UiKit.text_scale < 1.1:
			UiKit.set_font_size(b.find_child("Words", true, false) as Label, UiKit.BODY)


## The positions he could learn (GameState.open_jobs), or who holds the club's
## two projects when they are taken. Null when he cannot learn one.
func _meeting_learn(p: Dictionary) -> Control:
	var pid := str(p["id"])
	var learning := GameState.project_job(p)
	var open: Array = GameState.open_jobs(p)
	if learning == "" and open.is_empty():
		return null
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.name = "MeetLearn"
	v.add_child(UiKit.subhead("Learn a new position"))
	var options := [["", "No change"]]
	for key in GameState.plans_for(p):
		if str(key).begins_with(GameState.LEARN_PREFIX):
			options.append([key, "Learn " + str(GameState.LEARN_JOBS[str(key).trim_prefix(GameState.LEARN_PREFIX)]["word"])])
	if options.size() == 1:
		var names := []
		for q in GameState.my_list:
			if GameState.project_job(q) != "":
				names.append(GameDB.player_display_name(q))
		var full := UiKit.lbl("Two of our players are learning a position already: %s." % " and ".join(names),
				UiKit.SECONDARY, UiKit.TEXT)
		full.name = "MeetLearnFull"
		v.add_child(full)
		return v
	var current := GameState.plan_for(p)
	if not current.begins_with(GameState.LEARN_PREFIX):
		current = ""
	v.add_child(UiKit.choice_grid("MeetLearnPick", options, current, _stats_across() if _low() else 2, func(key: String):
		var q := GameState.list_player(pid)
		var now := GameState.plan_for(q)
		if key == "":
			if now.begins_with(GameState.LEARN_PREFIX):
				GameState.set_player_plan(pid, str(_plan_before.get(pid, "")))
		elif key != now:
			if not now.begins_with(GameState.LEARN_PREFIX):
				_plan_before[pid] = str(q.get("train_plan", ""))
			GameState.set_player_plan(pid, key)
		_build()))
	if current != "":
		var what := UiKit.lbl(GameState.train_plan_description(current) + (" It starts at the practice match." if MatchSim.ENGINE_ON
				else " It starts once matches are played again."),
				UiKit.SECONDARY, UiKit.TEXT)
		what.name = "MeetLearnWhat"
		v.add_child(what)
	return v


## Locks in the focus picks, ends the meetings, saves and rebuilds.
func _on_meetings_done() -> void:
	for pid in _focus_draft:
		GameState.set_stat_focus(str(pid), str(_focus_draft[pid]))
	_focus_draft = {}
	_plan_before = {}
	_meet_open = ""
	GameState.preseason_meetings_done()
	GameState.autosave()
	_build()


# ---------------------------------------------------------------------------
# The season fitness plan (rule 69a): it runs through the pre-season and the
# season beyond, and books its own weeks of running (Peak 5, Fast 4, Steady 3,
# Develop 2). The weeks it leaves free are for drilling or bonding.
# ---------------------------------------------------------------------------
## The plan picked and not yet set, or "".
var _plan_draft := ""


## The plans to pick from, with a note when the flag celebrations cost a week: four across on a
## PC, two columns in a low window, one under another on a phone.
func _plan_section() -> Control:
	var v := UiKit.vbox(UiKit.GAP)
	v.name = "PreSeasonPlans"
	var level: int = GameState.fitness_hp_level(GameState.my_club)
	var draft := _plan_draft if _plan_draft != "" else GameState.fitness_plan(GameState.my_club)
	var across := 1 if not _wide() else (2 if _low() else 4)
	if across == 2:
		v.add_theme_constant_override("separation", UiKit.Space.TIGHT)
	var h := UiKit.hbox(UiKit.GAP)
	v.add_child(h)
	# Side by side they end level: a short plan's card grows to the foot of a long one's.
	for c in across:
		var col := UiKit.vbox(UiKit.GAP if across != 2 else UiKit.Space.TIGHT)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(col)
		for i in range(c, Conditioning.PLANS.size(), across):
			var key := str(Conditioning.PLANS[i])
			var card := _plan_card(key, draft == key, level, across < 4)
			if across > 1:
				card.size_flags_vertical = Control.SIZE_EXPAND_FILL
			col.add_child(card)
	# What holds under every plan, once.
	for key in Conditioning.PLANS:
		var note := str(Conditioning.plan_facts(str(key), level)["note"])
		if note != "":
			var l := UiKit.lbl(note, UiKit.BODY if _tall() else UiKit.SECONDARY, UiKit.TEXT)
			l.name = "PlanNote"
			v.add_child(l)
	if int(GameState.preseason.get("extra_run", 0)) > 0:
		var flag := UiKit.lbl("The flag celebrations cost us a week. Every plan has one more running week.",
				UiKit.SECONDARY, UiKit.TEXT)
		flag.name = "PreSeasonFlagRun"
		v.add_child(flag)
	return v


## One plan, as the season's own plan sheet shows it (SeasonPlanSheet): its name, its shape over
## the year, what it gains and what it costs; and for the summer, the weeks of running it books
## out of our seven. A tap picks it, and the one picked is outlined and ticked.
func _plan_card(key: String, on: bool, level: int, beside: bool) -> Control:
	var holder := MarginContainer.new()
	holder.name = "PlanRow_" + key
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var face := UiParts.RowButton.new()
	face.name = "Plan_" + key
	if beside and _wide():
		face.inset(UiKit.Space.ROOM, UiKit.Space.ROOM, UiKit.Space.TIGHT)
	else:
		face.inset(UiKit.Space.PAD, UiKit.Space.PAD, UiKit.Space.ROOM)
	UiKit.paint_choice(face, on)
	face.pressed.connect(func():
		_plan_draft = key
		_build())
	holder.add_child(face)
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	face.row.add_child(v)
	var runs: int = GameState.preseason_plan_runs(key)
	var free := PreSeason.train_weeks() - runs
	var called := UiKit.lbl(str(Conditioning.PLAN_LABEL[key]), UiKit.NAME, UiKit.TEXT, true)
	var blocks := Blocks.new(PreSeason.train_weeks(), runs)
	var weeks := UiKit.lbl("%d weeks of running. %d %s free for drilling or bonding." % [
			runs, free, "week" if free == 1 else "weeks"], UiKit.SECONDARY, UiKit.TEXT)
	weeks.name = "PlanRuns_" + key
	if beside and _wide():
		# A low window: the name and its weeks in two lines, the season drawn beside both.
		var top := UiKit.hbox(UiKit.Space.PAD)
		var words := UiKit.vbox(UiKit.Space.SLIM)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var first := UiKit.hbox(UiKit.Space.PAD)
		called.autowrap_mode = TextServer.AUTOWRAP_OFF
		first.add_child(called)
		first.add_child(blocks)
		words.add_child(first)
		words.add_child(weeks)
		top.add_child(words)
		top.add_child(SeasonLine.Shape.new(key))
		top.add_child(UiKit.spacer(0))
		v.add_child(top)
	elif beside:
		# A phone: the year at the card's full width, so its months and the finals can be named.
		v.add_child(called)
		v.add_child(SeasonLine.Shape.new(key, Vector2(0, UiKit.px(72))))
		v.add_child(blocks)
	else:
		v.add_child(called)
		# The year drawn takes what the window has over the words, and larger words leave it less.
		v.add_child(SeasonLine.Shape.new(key, Vector2(0,
				clampf(UiKit.view_height(self) - 562.0 - 280.0 * (UiKit.text_scale - 1.0), 64.0, 240.0))))
		v.add_child(blocks)
	if weeks.get_parent() == null:
		v.add_child(weeks)
	var does := SeasonPlanSheet.effects(key, level, beside)
	var note := does.find_child("PlanNote", true, false)
	if note != null:
		# About every plan, so it stands under them all.
		note.free()
	if beside and _wide():
		# A line of it no taller than its words, so all four plans stand in a low window.
		for icon: Control in does.find_children("Icon", "", true, false):
			icon.custom_minimum_size = Vector2.ONE * float(UiKit.px(UiKit.Space.COLUMN))
	v.add_child(does)
	if _tall():
		_roomy(v)
	NewsFront._ignore_mouse(v)
	return holder


## A number of weeks as a row of blocks, `lit` of the `total` in our colour.
class Blocks extends Control:
	## A block's width and height, and the gap to the next.
	const BLOCK := Vector2(14, 10)
	const GAP := 3.0
	## How many blocks, and how many of them are filled.
	var total := 0
	var lit := 0

	func _init(the_total := 0, the_lit := 0) -> void:
		name = "Blocks"
		total = the_total
		lit = the_lit
		custom_minimum_size = Vector2(total * (BLOCK.x + GAP) - GAP, BLOCK.y)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for i in total:
			draw_rect(Rect2(Vector2(i * (BLOCK.x + GAP), 0), BLOCK), UiKit.label_ink() if i < lit else Color(UiKit.TEXT, 0.16))


## Sets the plan picked, saves and rebuilds.
func _on_plan_set() -> void:
	var plan := _plan_draft if _plan_draft != "" else GameState.fitness_plan(GameState.my_club)
	if GameState.set_preseason_plan(plan):
		_plan_draft = ""
		GameState.autosave()
	_build()


# ---------------------------------------------------------------------------
# The week (rule 69a): one action. Running while the booked running is owed
# (the only one once the weeks left are only enough for it; never again once
# it is done), Game plan drilling, or Team bonding (one card from the deck).
# ---------------------------------------------------------------------------
## What a week was spent on, as its icon (StakeIcons.OF) and its short word.
const WEEK_LOOK := {"run": ["running", "Run"], "drill": ["drill", "Drill"], "bond": ["together", "Bond"],
		"papers": ["record", "Papers"]}
## The position group the drill picker shows, or "" for the whole side.
var _drill_group_sel := ""   # the position group the drill picker shows, or "" for the whole side


## True while this week's pick is drilling: the plans to drill are then on the page.
func _drilling() -> bool:
	return GameState.preseason_stop() == "week" and str(GameState.preseason_next().get("a", "")) == "drill"


## Our summer so far: how much of the plan's running is done, over what each week was.
func _summer() -> Control:
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.name = "PreSeasonSummer"
	v.add_child(_running_line())
	v.add_child(_week_cells())
	return v


## The weeks on their own, where how much of the running is done stands in the heading.
func _weeks_strip() -> GridContainer:
	var weeks := _week_cells()
	weeks.name = "PreSeasonSummer"
	return weeks


## "Running: 2 of 5 weeks done", with those weeks as blocks beside it.
func _running_line(fs := UiKit.BODY) -> HBoxContainer:
	var entry := GameState.preseason_entry()
	var need := int(entry.get("need", 0))
	var done := mini(int(entry.get("run", 0)), need)
	var h := UiKit.hbox(UiKit.Space.ROOM)
	# Before the first week the plan isn't set: no running is owed yet.
	h.visible = GameState.preseason_stop() != "story" or GameState.preseason_week() > 0
	var words := UiKit.line(("Running: %d of %d weeks" if UiParts.one_column() else "Running: %d of %d weeks done") % [done, need], fs, UiKit.TEXT, true)
	words.name = "PreSeasonRunDone"
	h.add_child(words)
	h.add_child(Blocks.new(need, done))
	return h


## Beside the stop's own work on a PC: the plans to drill while the week is on drilling, else
## our fitness plan drawn over the year and how well we know each game plan.
func _summer_side() -> Control:
	var tall := _tall()
	var p := UiKit.panel(UiKit.PANEL, UiKit.Space.LOOSE if tall else UiKit.GAP)
	p.name = "PreSeasonSide"
	var v := UiKit.vbox(UiKit.GAP if tall else UiKit.Space.CLOSE)
	p.add_child(v)
	if _drilling():
		if tall:
			v.add_child(UiKit.section("What we drill"))
		var pick := _drill_picker()
		pick.size_flags_vertical = Control.SIZE_EXPAND_FILL
		v.add_child(pick)
		return p
	var key := GameState.fitness_plan(GameState.my_club)
	v.add_child(UiKit.section("Our fitness plan"))
	var called := UiKit.lbl(str(Conditioning.PLAN_LABEL.get(key, "")), UiKit.NAME, UiKit.TEXT, true)
	if tall:
		v.add_child(called)
		v.add_child(SeasonLine.Shape.new(key, Vector2(0, 72)))
	else:
		var plan := UiKit.hbox(UiKit.Space.COLUMN)
		called.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		called.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		plan.add_child(called)
		plan.add_child(SeasonLine.Shape.new(key))
		v.add_child(plan)
	v.add_child(UiKit.section("How well we know each game plan"))
	v.add_child(_known_head())
	for g in PreSeason.DRILL_PLANS:
		var line := _known_line(str(g))
		line.size_flags_vertical = Control.SIZE_EXPAND_FILL
		v.add_child(line)
	return p


## The eight weeks in order: what each was spent on, the one we are in outlined ("Now" until
## its job is picked), the ones to come quiet. Running is filled in our colour. The eighth is
## the papers' week, with no training.
func _week_cells() -> GridContainer:
	var stop: String = GameState.preseason_stop()
	var acts: Array = GameState.preseason_entry().get("acts", [])
	var now := -1
	match stop:
		"week":
			now = GameState.preseason_week()
		"story":
			now = GameState.preseason_week() - 1
		"papers":
			now = PreSeason.train_weeks()
	var grid := GridContainer.new()
	grid.name = "WeekCells"
	grid.columns = PreSeason.weeks() if _wide() or UiKit.text_scale < 1.1 else ceili(PreSeason.weeks() / 2.0)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.add_theme_constant_override("h_separation", UiKit.Space.THIN)
	grid.add_theme_constant_override("v_separation", UiKit.Space.THIN)
	for i in PreSeason.weeks():
		var a := "papers" if i >= PreSeason.train_weeks() else ""
		if i < acts.size() and acts[i] is Dictionary:
			a = str(acts[i].get("a", ""))
		elif i == now and stop == "week":
			a = str(GameState.preseason_next().get("a", ""))
		grid.add_child(_week_cell(i + 1, a, i == now, i < acts.size()))
	return grid


## One week of the summer: its number and what it was spent on (WEEK_LOOK), `now` outlined.
func _week_cell(no: int, a: String, now: bool, done: bool) -> PanelContainer:
	var fill := UiKit.primary_fill(UiKit.club_ink(GameState.my_club, UiKit.PANEL))
	var run := a == "run"
	var ink := UiKit.primary_label(fill) if run else (UiKit.TEXT if now or done else UiKit.MUTED)
	var cell := PanelContainer.new()
	cell.name = "Week_%d" % no
	cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := UiKit.style(fill if run else (UiKit.SURFACE if now or done else UiKit.PANEL), UiKit.Space.THIN, 4, UiKit.TEXT)
	sb.set_border_width_all(2 if now else 0)
	cell.add_theme_stylebox_override("panel", sb)
	var v := UiKit.vbox(0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell.add_child(v)
	var top := UiKit.hbox(UiKit.Space.THIN)
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_child(UiKit.line(str(no), UiKit.SECONDARY, ink, true))
	if WEEK_LOOK.has(a):
		var icon := Deal.icon(str(WEEK_LOOK[a][0]), 18, ink)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		top.add_child(icon)
	v.add_child(top)
	var word := UiKit.line(str(WEEK_LOOK[a][1]) if WEEK_LOOK.has(a) else ("Now" if now else ""), UiKit.FINE, ink)
	word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(word)
	return cell


## The week's three jobs to pick from, down the whole page. On a phone what the week drills
## stands under drilling once it is picked; a PC has the plans beside.
func _week_section() -> Control:
	var v := UiKit.vbox(UiKit.GAP)
	v.name = "PreSeasonWeek"
	var open: Array = GameState.preseason_actions()
	var chosen := str(GameState.preseason_next().get("a", ""))
	for a in PreSeason.ACTIONS:
		var card := _action_card(str(a), chosen == str(a), open.has(a))
		if open.has(a):
			card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		if str(a) != "drill" or _wide() or not _drilling():
			v.add_child(card)
			continue
		var both := UiKit.vbox(UiKit.Space.SLIM)
		both.size_flags_vertical = Control.SIZE_EXPAND_FILL
		both.add_child(card)
		both.add_child(_drills_row())
		v.add_child(both)
	return v


## What this week drills, under the job on a phone: the plan with how well we know it, now and by
## Round 1, or who is on which plan while the groups split. A tap opens the plans to pick from.
func _drills_row() -> Control:
	var row := UiParts.RowButton.new()
	row.name = "DrillOpen"
	row.dress(Color.TRANSPARENT, UiKit.PANEL_ALT, 0)
	row.inset(UiKit.Space.PAD, UiKit.Space.PAD, UiKit.Space.TIGHT)
	row.pressed.connect(_open_drills)
	if GameState.preseason_drills_split():
		var who := _split_table()
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.row.add_child(who)
	else:
		var plans: Array = GameState.preseason_drills()
		var line := _known_line(str(plans[0]) if not plans.is_empty() else GameState.card_drill_plan(), true)
		line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.row.add_child(line)
	row.row.add_child(UiKit.chevron())
	NewsFront._ignore_mouse(row.row)
	return row


## The sheet with the plans to drill, on a phone; {} while it is shut.
var _drill_box := {}


## True while the plans to drill are open in their sheet.
func _drill_sheet_open() -> bool:
	return not _drill_box.is_empty() and is_instance_valid(_drill_box["overlay"]) \
			and not (_drill_box["overlay"] as Control).is_queued_for_deletion()


## Opens the plans to drill over the page (a phone has no room for them on it).
func _open_drills() -> void:
	if _drill_sheet_open():
		return
	_drill_box = UiKit.modal_box(self, 560.0)
	(_drill_box["overlay"] as Control).name = "DrillSheet"
	UiKit.close_on_outside_tap(_drill_box, func(): _drill_box = {})
	var done := UiKit.btn("Done", UiKit.NAME, true)
	done.name = "DrillDone"
	done.pressed.connect(_close_drills)
	UiParts.foot(_drill_box["footer"], null, [done], false)
	_sync_drill_sheet()


## Closes the plans to drill. The picks are made as they are tapped.
func _close_drills() -> void:
	if _drill_sheet_open():
		(_drill_box["overlay"] as Control).queue_free()
	_drill_box = {}


## Draws the open sheet again to match the week, or closes it when the week no longer drills or
## the window has room for the plans beside it.
func _sync_drill_sheet() -> void:
	if not _drill_sheet_open():
		return
	if _wide() or not _drilling():
		_close_drills()
		return
	var body: VBoxContainer = _drill_box["body"]
	UiKit.clear(body)
	body.add_child(UiKit.sheet_title("What we drill"))
	body.add_child(_drill_picker())


## One job for the week: its name, then what it gains and what it costs side by side (all in
## one row in a low PC window, larger words aside). A tap picks it, and the one picked is outlined
## and ticked. A job closed this week is no button, and says why.
func _action_card(a: String, on: bool, open: bool) -> Control:
	var low := _wide() and _low()
	var title := UiKit.hbox(UiKit.GAP)
	var icon := Deal.icon(str(WEEK_LOOK[a][0]), 24, UiKit.label_ink() if open else UiKit.MUTED)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title.add_child(icon)
	var called := UiKit.lbl(str(PreSeason.ACTION_LABEL[a]), UiKit.NAME, UiKit.TEXT if open else UiKit.MUTED, true)
	called.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	called.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title.add_child(called)
	var one_row := low and UiKit.text_scale < 1.2
	if one_row:
		title.custom_minimum_size.x = UiKit.px(150)
	var v: BoxContainer = UiKit.hbox(UiKit.Space.PAD) if one_row else UiKit.vbox(UiKit.Space.TIGHT if low else UiKit.Space.CLOSE)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(title)
	if not open:
		var shut := UiKit.panel(UiKit.PANEL, UiKit.Space.PAD)
		shut.name = "Action_" + a
		var why := UiKit.hbox(UiKit.Space.CLOSE)
		why.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		why.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		why.add_child(Deal.icon("locked", 19, UiKit.TEXT))
		var l := UiKit.lbl(_closed_words(a), UiKit.SECONDARY, UiKit.TEXT)
		l.name = "ActionClosed_" + a
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		why.add_child(l)
		v.add_child(why)
		shut.add_child(v)
		return shut
	var holder := MarginContainer.new()
	holder.name = "Action_" + a
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var face := UiParts.RowButton.new()
	face.name = "ActionTap_" + a
	face.inset(UiKit.Space.PAD, UiKit.Space.PAD, UiKit.GAP if low else UiKit.Space.ROOM)
	UiKit.paint_choice(face, on)
	face.pressed.connect(func():
		if GameState.set_preseason_action(a):
			_build())
	holder.add_child(face)
	var words := _action_words(a)
	var does := _sides(words[0], words[1], ["ActionGain_" + a, "ActionCost_" + a], true)
	(does.get_node("Gain") as Control).size_flags_stretch_ratio = 1.5
	v.add_child(does)
	face.row.add_child(v)
	if _tall():
		_roomy(v)
		UiKit.set_font_size(called, UiKit.SECTION_HEAD)
		icon.custom_minimum_size = Vector2(32, 32)
	NewsFront._ignore_mouse(v)
	return holder


## A choice's two sides (UiParts.stakes), the first words of each side named from `names`.
static func _sides(gain: Array, cost: Array, names: Array, beside: bool) -> BoxContainer:
	var both := UiParts.stakes(gain, cost, beside)
	for i in 2:
		both.get_node(["Gain", "Cost"][i]).find_child("Words", true, false).name = str(names[i])
	return both


## What an open job gains and what it costs, as lines for UiParts.stakes: [gain, cost].
func _action_words(a: String) -> Array:
	var entry := GameState.preseason_entry()
	var need := int(entry.get("need", 0))
	var done := int(entry.get("run", 0))
	var owed: bool = GameState.preseason_run_left() > 0
	match a:
		"run":
			return [[["running", "Running week %d of the %d in our plan." % [done + 1, need], ""]],
					[["drill", "No drilling or bonding this week.", ""]]]
		"drill":
			var plans: Array = GameState.preseason_drills()
			var plan := str(plans[0]) if not plans.is_empty() else GameState.card_drill_plan()
			var now := PreSeason.fluency_short(GameState.plan_fluency(GameState.my_club, plan))
			return [[["drill", "A week on %s, known %s now." % [CoachReport.plan_label(plan).to_lower(), now], ""],
					["development", "Two weeks lifts a plan a step.", ""]],
					[["running", "No running or bonding this week.", ""] if owed else ["together", "No bonding this week.", ""]]]
		"bond":
			return [[["together", "One card from the bonding deck.", ""],
					["other", "Each card has a small sure gain, or a bigger gain with a consequence.", ""]],
					[["running", "No running or drilling this week.", ""] if owed else ["drill", "No drilling this week.", ""]]]
	return [[], []]


## Why an action is closed this week.
func _closed_words(a: String) -> String:
	var left := GameState.preseason_run_left()
	var weeks_left := PreSeason.train_weeks() - GameState.preseason_week()
	if a == "run":
		return "Our booked running is done. No extra running."
	return "Closed. We still owe %d %s of running, and %d %s left." % [
			left, "week" if left == 1 else "weeks", weeks_left, "week is" if weeks_left == 1 else "weeks are"]


## The plan a drilling week drills: the whole side, or a position group of its
## own (director, 2026-11-06, row 101: "split it between position groups").
## Tabs pick whose drills are shown; a plan tap sets them. Each plan draws how well we know it.
func _drill_picker() -> Control:
	var low := _wide() and _low()
	var h := UiKit.vbox(UiKit.Space.TIGHT if low else UiKit.Space.CLOSE)
	h.name = "DrillPicker"
	var tabs := UiKit.hbox(0)
	tabs.name = "DrillFor"
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var keys: Array = [""]
	keys.append_array(PreSeason.GROUPS)
	for g in keys:
		var key := str(g)
		var t := UiKit.tab("All" if key == "" else str(PreSeason.GROUP_LABEL[key]), false)
		t.name = "DrillFor_%s" % ("ALL" if key == "" else key)
		t.custom_minimum_size = Vector2(36, 36 if low else 44)
		UiKit.set_font_size(t, UiKit.SECONDARY)
		t.add_theme_font_override("font", UiKit.BOLD)
		t.size_flags_stretch_ratio = UiKit.BOLD.get_string_size(t.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
				UiKit.px(UiKit.SECONDARY)).x + 4.0
		_paint_group_tab(t, key == _drill_group_sel)
		t.pressed.connect(func():
			_drill_group_sel = key
			_build())
		tabs.add_child(t)
	h.add_child(tabs)
	var split_line := UiKit.lbl(_split_words(), UiKit.SECONDARY, UiKit.TEXT)
	split_line.name = "DrillSplit"
	h.add_child(split_line)
	if _drill_group_sel == "" and GameState.preseason_drills_split():
		h.add_child(_split_table())
	var key_line := UiKit.lbl("How well we know each, now and by Round 1:", UiKit.SECONDARY, UiKit.TEXT, true)
	key_line.name = "DrillKey"
	h.add_child(key_line)
	h.add_child(_known_head(UiKit.Space.ROOM, UiKit.Space.WIDE))
	var whole_split: bool = _drill_group_sel == "" and GameState.preseason_drills_split()
	var drills: Array = GameState.preseason_drills(_drill_group_sel)
	for plan in PreSeason.DRILL_PLANS:
		var key := str(plan)
		var b := UiParts.RowButton.new()
		b.name = "Drill_" + key
		b.least = 38.0 if low else 50.0
		if _wide():
			b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		# Its line ends clear of the ticked corner.
		b.inset(UiKit.Space.ROOM, UiKit.Space.WIDE, UiKit.Space.SLIM if low else UiKit.Space.TIGHT)
		_paint_choice(b, drills.has(key) and not whole_split)
		b.pressed.connect(func():
			GameState.set_preseason_drills([key], _drill_group_sel)
			_build())
		var line := _known_line(key)
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.row.add_child(line)
		NewsFront._ignore_mouse(line)
		h.add_child(b)
	return h


## The width a game plan's name takes beside how well we know it.
const KNOWN_NAME_W := 116.0
## The width of the last column: how well we know the plan by Round 1.
const AFTER_W := 60.0


## How wide a plan's name, the three words over its line and the last column are side by side.
const KNOWN_W := 316.0
## What a phone's sheet takes from the window's width: its margins, its padding and the scroll bar's lane.
const SHEET_TAKES := 72.0


## True where a plan's name and its line do not fit side by side: the name then stands over it.
func _known_stacks() -> bool:
	if _wide():
		return UiKit.text_scale > 1.2 and not _tall()
	return UiKit.view_width(self) - SHEET_TAKES < KNOWN_W * UiKit.text_scale


## True when our drilling has any game plan better known by Round 1 than now.
func _drills_move() -> bool:
	for g in PreSeason.DRILL_PLANS:
		if GameState.plan_fluency_after_drills(str(g)) != GameState.plan_fluency(GameState.my_club, str(g)):
			return true
	return false


## The words along the top of the lines under it, set in as far as they are.
func _known_head(left := 0, right := 0) -> MarginContainer:
	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_theme_constant_override("margin_left", left)
	m.add_theme_constant_override("margin_right", right)
	var h := UiKit.hbox(UiKit.Space.ROOM)
	m.add_child(h)
	if not _known_stacks():
		var clear := Control.new()
		clear.custom_minimum_size.x = UiKit.px(KNOWN_NAME_W)
		h.add_child(clear)
	var words := UiKit.hbox(0)
	words.name = "KnownHeads"
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(words)
	for i in 3:
		var l := UiKit.line(PreSeason.fluency_short(float(i)), UiKit.FINE, UiKit.TEXT)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		# Each over its block, the outer two at the ends so the three stay apart in a narrow sheet.
		l.horizontal_alignment = [HORIZONTAL_ALIGNMENT_LEFT, HORIZONTAL_ALIGNMENT_CENTER, HORIZONTAL_ALIGNMENT_RIGHT][i]
		words.add_child(l)
	if _drills_move():
		var then := UiKit.line("By Rd 1", UiKit.FINE, UiKit.TEXT, true)
		then.custom_minimum_size.x = UiKit.px(AFTER_W)
		then.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		h.add_child(then)
	return m


## A game plan and how well the side knows it: in words under its name ("Now"), as a line from
## low to high, and as a figure where our drilling leaves it by Round 1 ("After") when that
## moves it. `alone`: with no headings over it, so it says when.
func _known_line(plan: String, alone := false) -> BoxContainer:
	var now: float = GameState.plan_fluency(GameState.my_club, plan)
	var after: float = GameState.plan_fluency_after_drills(plan)
	var called := UiKit.line(CoachReport.plan_label(plan), UiKit.BODY, UiKit.TEXT, true)
	called.name = "Plan"
	var is_now := UiKit.line(PreSeason.fluency_short(now), UiKit.SECONDARY, UiKit.TEXT)
	is_now.name = "Now"
	var stacks := _known_stacks()
	var known := Known.new(now, after)
	var line := UiKit.hbox(UiKit.Space.ROOM)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# The plan's name stands over its line in larger type, beside it otherwise.
	var left := UiKit.vbox(0)
	if stacks:
		left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		left.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(left if stacks else known)
	var then := UiKit.vbox(0)
	then.name = "After"
	then.custom_minimum_size.x = UiKit.px(AFTER_W)
	then.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	then.visible = _drills_move()
	line.add_child(then)
	if after != now:
		# "36% to high" is a figure over its word; a whole step is the word alone.
		var says := PreSeason.fluency_short(after).split("% to ")
		if says.size() == 2:
			var share := UiKit.figure(says[0] + "%", UiKit.HEADING)
			share.name = "Share"
			share.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			then.add_child(share)
		var to := UiKit.line("to " + says[1], UiKit.FINE, UiKit.TEXT) if says.size() == 2 \
				else UiKit.line(says[0], UiKit.BODY, UiKit.TEXT, true)
		to.name = "To"
		to.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		then.add_child(to)
		if alone:
			var by := UiKit.line("by Round 1", UiKit.FINE, UiKit.TEXT)
			by.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			then.add_child(by)
	if stacks:
		var over := UiKit.hbox(UiKit.Space.ROOM)
		over.add_child(called)
		over.add_child(is_now)
		left.add_child(over)
		left.add_child(known)
		return line
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	left.custom_minimum_size.x = float(UiKit.px(KNOWN_NAME_W))
	left.add_child(called)
	left.add_child(is_now)
	var both := UiKit.hbox(UiKit.Space.ROOM)
	both.add_child(left)
	both.add_child(line)
	return both


## How well the side knows a plan, as three blocks, low, medium and high (PreSeason's fluency, 0
## to 2): filled to where we are now, and on, lighter, to where the drilling set has us by Round 1.
class Known extends Control:
	## A block's height, and the gap to the next.
	const BLOCK_H := 12.0
	const GAP := 3.0
	## Where we are now, and by Round 1.
	var now := 0.0
	var after := 0.0

	func _init(the_now := 0.0, the_after := 0.0) -> void:
		name = "Known"
		now = the_now
		after = the_after
		custom_minimum_size = Vector2(60, 22)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var y := roundf((size.y - BLOCK_H) / 2.0)
		var wide := (size.x - 2.0 * GAP) / 3.0
		for i in 3:
			var x := i * (wide + GAP)
			draw_rect(Rect2(x, y, wide, BLOCK_H), Color(UiKit.TEXT, 0.16))
			# Low is one block full, medium two, high all three.
			if after > now:
				draw_rect(Rect2(x, y, wide * clampf(after + 1.0 - i, 0.0, 1.0), BLOCK_H), Color(UiKit.label_ink(), 0.5))
			draw_rect(Rect2(x, y, wide * clampf(now + 1.0 - i, 0.0, 1.0), BLOCK_H), UiKit.label_ink())


## The line under the group tabs: who the drills shown are for, and whether the groups split.
func _split_words() -> String:
	var group := _drill_group_sel
	if group != "":
		var n := 0
		for p in GameState.my_list:
			if PreSeason.group_of(p) == group:
				n += 1
		var share := 0 if GameState.my_list.is_empty() else roundi(100.0 * n / GameState.my_list.size())
		return "The %s: %d of our list, %d%% of our drilling." % [
				str(PreSeason.GROUP_LABEL[group]).to_lower(), n, share]
	return "Split. A pick here sets every group." if GameState.preseason_drills_split() \
			else "Every group drills the same. Pick one to split."


## Who drills what while the groups split: each plan with the groups on it.
func _split_table() -> GridContainer:
	var by := {}
	for g in PreSeason.GROUPS:
		var names := PackedStringArray()
		for d in GameState.preseason_drills(str(g)):
			names.append(CoachReport.plan_label(str(d)))
		var plan := " and ".join(names)
		by[plan] = by.get(plan, []) + [str(PreSeason.GROUP_LABEL[g])]
	var grid := GridContainer.new()
	grid.name = "DrillGroups"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", UiKit.Space.PAD)
	grid.add_theme_constant_override("v_separation", UiKit.Space.SLIM)
	for plan in by:
		grid.add_child(UiKit.line(str(plan), UiKit.SECONDARY, UiKit.TEXT, true))
		var who := UiKit.lbl(", ".join(PackedStringArray(by[plan])), UiKit.SECONDARY, UiKit.TEXT)
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(who)
	return grid


## The kit's tab look, narrower at the sides so the five fit a phone's width;
## the chosen one bright and underlined (every tab is in the sign face).
static func _paint_group_tab(b: Button, active: bool) -> void:
	UiKit.paint_tab(b, active)
	for st in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		var sb := b.get_theme_stylebox(st) as StyleBoxFlat
		if sb != null:
			sb.content_margin_left = UiKit.Space.SLIM
			sb.content_margin_right = UiKit.Space.SLIM
	b.set_meta("chosen", active)


## Paints a button picked or not.
func _paint_choice(b: Button, on: bool) -> void:
	UiKit.paint_choice(b, on, true)
	b.set_meta("chosen", on)


## The time trial: the order they came home, the first five with their places and the last
## three. A PC has them side by side down the whole page, a runner beside a runner, our stripes
## where the shorter list ends.
func _trial_section() -> Control:
	var trial: Dictionary = GameState.preseason_trial()
	var best: Array = trial.get("best", [])
	var worst: Array = trial.get("worst", [])
	var page := UiKit.vbox(UiKit.GAP if _wide() else UiKit.Space.ROOM)
	page.name = "TimeTrial"
	if not best.is_empty():
		page.add_child(_trial_winner(str(best[0])))
	var both: BoxContainer = UiKit.hbox(UiKit.Space.COLUMN) if _wide() else UiKit.vbox(UiKit.Space.ROOM)
	both.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(both)
	var next := best.slice(1)
	for part in [["Next four home" if next.size() == 4 else "Next home", next, "TrialBest_%d", 1.3],
			["Last three home" if worst.size() == 3 else "Last home", worst, "TrialWorst_%d", 1.0]]:
		var ids: Array = part[1]
		if ids.is_empty():   # a list too short for a tail: no heading over no names
			continue
		var p := UiKit.panel(UiKit.PANEL, UiKit.Space.ROOM if _wide() else UiKit.GAP)
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.size_flags_stretch_ratio = float(part[3])
		both.add_child(p)
		var v := UiKit.vbox(UiKit.Space.TIGHT if _wide() else UiKit.Space.SLIM)
		p.add_child(v)
		v.add_child(UiKit.section(str(part[0])))
		for i in ids.size():
			var place := i + 2 if part[1] == next else 0
			var runner := _runner(str(ids[i]), str(place) if place > 0 else "", str(part[2]) % (i + 1 if place > 0 else i))
			if _wide():
				runner.size_flags_vertical = Control.SIZE_EXPAND_FILL
			v.add_child(runner)
	return page


## The first man home: his place and his name painted large on our colour, his guernsey at the
## end. A tap opens his profile.
func _trial_winner(id: String) -> Control:
	var p: Dictionary = GameState.list_player(id)
	if p.is_empty():
		return _runner(id, "1", "TrialBest_0")
	var low := _wide() and _low()
	var row := UiParts.RowButton.new()
	row.name = "TrialBest_0"
	row.least = 56.0 if low else 96.0
	var ink := UiKit.club_ink(GameState.my_club, UiKit.PANEL_ALT)
	row.dress(ink, UiKit.PANEL_ALT.lerp(UiKit.plate_fill(ink), 0.45), UiKit.Space.COLUMN)
	var place := UiKit.figure("1", UiKit.RATING if low else UiKit.HERO)
	place.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.row.add_child(place)
	var words := UiKit.vbox(0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_child(UiKit.line("First home", UiKit.SECONDARY if low else UiKit.BODY, UiKit.TEXT, true))
	words.add_child(UiKit.person_line(GameDB.player_display_name(p), UiKit.H2 if low else UiKit.H1, UiKit.TEXT))
	if not low:
		words.add_child(UiKit.fit_line(PackedStringArray(["%s · %d years old" % [Roles.label(p), int(p.get("age", 0))], Roles.label(p)]), UiKit.BODY))
	row.row.add_child(words)
	row.row.add_child(UiParts.worn(GameState.my_club, int(p.get("num", 0)), 48.0 if low else 80.0))
	row.row.add_child(UiKit.chevron())
	NewsFront._ignore_mouse(row.row)
	row.pressed.connect(func(): PlayerSheet.open(self, p))
	return row


## One runner: his place (the first five), then him as a row that opens his profile.
func _runner(id: String, place: String, node_name: String) -> Control:
	var h := UiKit.hbox(UiKit.Space.CLOSE)
	if place != "":
		var fig := UiKit.figure(place, UiKit.RATING)
		fig.custom_minimum_size.x = UiKit.px(28)
		fig.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		fig.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(fig)
	var p: Dictionary = GameState.list_player(id)
	if p.is_empty():
		var gone := UiKit.lbl("A player who has left", UiKit.NAME, UiKit.TEXT, true)
		gone.name = node_name
		h.add_child(gone)
		return h
	var row := _his_row(p, node_name, false)
	row.least = (74.0 if _tall() else 44.0) / UiKit.text_scale
	if _tall():
		_roomy(row)
	row.inset(UiKit.Space.CLOSE, UiKit.Space.CLOSE, UiKit.Space.SLIM)
	h.add_child(row)
	return h


## The way on, pinned under the page: one primary action with the quiet
## ones beside it.
func _actions(stop: String) -> Control:
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.name = "PreSeasonActions"
	var setup := stop == "practice" and not GameState.practice_played()
	var label := "Back to training" if GameState.preseason_week() > 0 else "Go to the player meetings"
	var on_press: Callable = _on_go
	match stop:
		"meetings":
			label = "Meetings done"
			on_press = _on_meetings_done
		"plan":
			label = "Start training"
			on_press = _on_plan_set
		"week":
			label = "Train week %d" % (GameState.preseason_week() + 1)
		"papers":
			label = "On to Round 1"
		"practice":
			if setup:
				label = "Coach the match"
				on_press = _on_coach_practice
	var picking := stop == "meetings" and not _meet_sel.is_empty()
	if picking:
		label = "Set stat focus for %d" % _meet_sel.size()
		on_press = _open_group_focus
	var go := UiKit.btn(label, UiKit.NAME, true)
	go.name = "PreSeasonGo"
	go.custom_minimum_size = Vector2(0, 48)
	go.pressed.connect(on_press)
	# A week trains only once its action is picked.
	go.disabled = stop == "week" and GameState.preseason_next().is_empty()
	# Each kid's card has its own button, so nothing here gives the number.
	go.visible = stop != "number"
	var quiet := UiKit.hbox(UiKit.Space.CLOSE)
	quiet.name = "PreSeasonNav"
	if stop == "number" and GreatNumbers.can_wait(GreatNumbers.waiting(GameState)):
		var wait := UiKit.btn("Let nobody wear number %d this season" % int(GreatNumbers.waiting(GameState)["num"]), UiKit.BODY)
		wait.name = "NumberPutOff"
		wait.custom_minimum_size = Vector2(0, 44)
		wait.pressed.connect(func():
			GreatNumbers.put_off(GameState, GreatNumbers.waiting(GameState))
			GameState.mark_dirty()
			GameState.autosave()
			_build())
		quiet.add_child(wait)
	if setup:
		var sim_it := UiKit.btn("Sim the match", UiKit.BODY)
		sim_it.name = "PracticeSim"
		sim_it.custom_minimum_size = Vector2(0, 44)
		sim_it.pressed.connect(_on_sim_practice)
		quiet.add_child(sim_it)
	if picking:
		var clear := UiKit.btn("Clear", UiKit.BODY)
		clear.name = "MeetClearTicks"
		clear.custom_minimum_size = Vector2(0, 44)
		clear.pressed.connect(func():
			_meet_sel = {}
			_build())
		quiet.add_child(clear)
	elif stop in ["meetings", "plan", "week"]:
		var sim := UiKit.btn("Sim to Round 1", UiKit.BODY)
		sim.name = "PreSeasonSim"
		sim.custom_minimum_size = Vector2(0, 44)
		sim.pressed.connect(_on_sim_pressed)
		quiet.add_child(sim)
	var navs := [] if picking else [["My list", "list", "PreSeasonList"]]
	# The meetings set each player's focus, so they need no Training button
	# (director, 2026-11-25: "this screen replaces the need for that button here").
	if not stop in ["meetings", "number"]:
		navs.append(["Training", "training", "PreSeasonTraining"])
	for nav in navs:
		var b := UiKit.btn(str(nav[0]), UiKit.BODY)
		b.name = str(nav[2])
		b.custom_minimum_size = Vector2(0, 44)
		var key := str(nav[1])
		b.pressed.connect(func(): Router.go(key))
		quiet.add_child(b)
	if _wide():
		# A PC: every button together at the right with the way on last (no
		# full-width bar).
		var row := UiKit.hbox(UiKit.GAP)
		var gap := Control.new()
		gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(gap)
		quiet.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(quiet)
		go.custom_minimum_size = Vector2(240, 48)
		go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(go)
		v.add_child(row)
	else:
		for c in quiet.get_children():
			(c as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(go)
		# The quiet ones as words on the club's ink bar, like the hub's foot (STYLE-01).
		v.add_child(UiKit.nav_bar(quiet))
	return v


## Moves the pre-season on.
func _on_go() -> void:
	_after(GameState.preseason_advance())


## Opens the practice match to coach.
func _on_coach_practice() -> void:
	if GameState.prepare_practice_match():
		Router.go("match")


## Plays the practice match without you, saves and rebuilds.
func _on_sim_practice() -> void:
	GameState.sim_practice_match()
	GameState.autosave()
	_build()


## Sim to Round 1 plays the weeks, the time trial, the practice match and the
## papers without you, so it says so first, the way the hub's Sim the week does
## (and, like it, not once Settings says don't ask).
func _on_sim_pressed() -> void:
	if not GameState.confirm_sim_round():
		_on_sim()
		return
	var open := get_node_or_null("PreSeasonSimConfirm")
	if open != null and not open.is_queued_for_deletion():
		return
	var box := UiKit.modal_box(self, 420.0, 340.0)
	var sheet: Control = box["overlay"]
	sheet.name = "PreSeasonSimConfirm"
	var v: VBoxContainer = box["body"]
	v.add_child(UiKit.sheet_title("Sim to Round 1?"))
	var why_text := "The weeks, the time trial, the practice match and the papers play out without you. Our booked running comes first, then drilling our game plan, then bonding. The practice match result goes in the news."
	if not MatchSim.ENGINE_ON:   # no practice match with no match engine (row 233)
		why_text = "The weeks, the time trial and the papers play out without you. Our booked running comes first, then drilling our game plan, then bonding."
	var why := UiKit.lbl(why_text, UiKit.BODY, UiKit.TEXT)
	why.name = "PreSeasonSimWhy"
	v.add_child(why)
	var go := UiKit.btn("Sim to Round 1", UiKit.NAME, true)
	go.name = "PreSeasonSimGo"
	go.pressed.connect(func():
		sheet.queue_free()
		_on_sim())
	var cancel := UiKit.btn("Cancel", UiKit.NAME)
	cancel.name = "PreSeasonSimCancel"
	cancel.pressed.connect(sheet.queue_free)
	UiParts.foot(box["footer"], null, [cancel, go], _wide())


## Under the loading cover, like Sim the week: the set shot plays while the
## pre-season is simmed, then the hub. A browser draws nothing until the game
## hands control back, so there the weeks hand it back as they go (the
## practice matches on threads); elsewhere the matches' wait keeps the ball
## moving.
func _on_sim() -> void:
	ScreenTransition.run("Playing out the pre-season...", func():
		if OS.has_feature("web"):
			await GameState.preseason_sim_to_round1_async()
		else:
			GameState.preseason_sim_to_round1()
		_after("done"))


## Back to the hub when the pre-season is done, else rebuilds.
func _after(at: String) -> void:
	if at == "done" or not GameState.preseason_active():
		Router.replace("hub")
	else:
		_build()


## Android Back: an open sheet closes first; otherwise the router takes the
## coach to the main menu, as from the hub (the career is saved).
func handle_back() -> bool:
	if _group_sheet_open():
		_close_group()
		return true
	if _meet_sheet_open():
		_close_meeting()
		return true
	if _drill_sheet_open():
		_close_drills()
		return true
	if FirstVisitIntro.close_open(self):
		return true
	if RookieDraftSheet.close_open(self):
		return true
	if TopUpSheet.close_open(self):
		return true
	var sim_sheet := get_node_or_null("PreSeasonSimConfirm")
	if sim_sheet != null and is_instance_valid(sim_sheet) and not sim_sheet.is_queued_for_deletion():
		sim_sheet.queue_free()
		return true
	var rule := get_node_or_null("RuleSheet")
	if rule != null and is_instance_valid(rule) and not rule.is_queued_for_deletion():
		rule.queue_free()
		return true
	if _settings != null and is_instance_valid(_settings):
		_settings.queue_free()
		_settings = null
		return true
	return false
