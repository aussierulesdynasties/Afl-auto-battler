extends Control
## Season hub: your next match, the ladder snapshot, and the round controls.

const Deal := preload("res://scripts/ui/DealParts.gd")
const Parts := preload("res://scripts/ui/DraftParts.gd")

## The names that get club ink in text, built when first needed.
var _name_index := {}
## The clubs alone by name, built when first needed.
var _club_index := {}
## True once the hub has shown this visit, so entrances do not play again.
var _settled := false   # the hub has shown once this visit; no more entrances
## Where your club sat the last time the hub showed it (this run of the game
## only; presentation, never saved): {"key": season instance, "pos": n}.
static var _ladder_seen := {}
## The finals bracket sheet while it is open.
var _finals_overlay: Control = null
## The settings sheet while it is open.
var _settings: Control
## The page's column.
var _root: VBoxContainer
## The round's results sheet while it is open.
var _results_overlay: Control
## A simmed Grand Final's ceremony, shown before the results.
var _ceremony: PremiershipCeremony   # a simmed Grand Final's, before the results
var _norm: AwardBeat                 # its Norm Smith on the dais, before the cup
## The press conference laid over a hub built by hand.
var _media_overlay: Control
## The backing talk sheet while it is open.
var _talk_overlay: Control
## The mid-season draft or carnival sheet while it is open.
var _midseason_overlay: Control
## The off-season wrap while it is open.
var _wrap_overlay: Control      # the off-season wrap (SeasonWrap)
## The league news sheet while it is open.
var _news_overlay: Control
## The rule sheet while it is open.
var _rule_overlay: Control
## A question's sheet while it is open: a hearing, its verdict, an offer to one of our coaches, a
## rival board's letter.
var _ask_overlay: Control
## The event card sheet while it is open.
var _event_overlay: Control
## The card whose sheet is open over the hub (-1 when none) and its copy on the
## hub: the hub leaves that card out while its sheet shows it, so one story is
## never shown twice, the second through the dim behind the first.
var _sheet_index := -1
## The hub's copy of the card whose sheet is open.
var _sheet_under: Control
## What stands under this week's opposition when the page is seen in one view: what the coach's
## answers led to, and the milestones (_week_section fills it, _build places it).
var _beside: Array[Control] = []
## Whether a poster on the page says how the two clubs stand (its board): our season then needs no
## second table of the same (_standing_card).
var _said_on_poster := false
## The Sim the week confirm while it is open.
var _sim_confirm: Control
## The skip survey or confirm while it is open.
var _skip_confirm: Control
## The first hub's orientation while it is open.
var _onboarding_overlay: Control
## The club backdrop behind the page.
var _backdrop: Control
## The page margin.
var _margin: MarginContainer


## Sends the coach to the interview, the merger cut or the pre-season when one is due; else
## builds the hub over the club backdrop and opens the wrap, the orientation or the week's ask.
func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if GameState.season == null:
		Router.replace("main")
		return
	# A new coach faces the press interview (it sets the coaching style) before anything else (row 119),
	# a pre-season included: a career that starts on one (a club taken after
	# seasons played without you) still opens with it.
	if GameState.interview_due and GameState.my_club != "":
		Router.replace("interview")
		return
	# Your list is over the season's spots (the Fitzroy merger, or a Legacy
	# season with fewer spots): you pick who goes (director 2026-11-15: "I
	# pick, delist screen"; 2026-11-25: "You pick") before anything else.
	if GameState.merger_cut_left() > 0:
		Router.replace("merger_cut")
		return
	# A pre-season is running: it has its own screen until Round 1 is next.
	# The off-season wrap is read here first.
	if GameState.preseason_active() and not GameState.needs_season_wrap():
		Router.replace("preseason")
		return
	MatchKickoff.reset()
	_warm_pre_match.call_deferred()

	_backdrop = ClubBackdrop.new().setup(GameState.my_club).live()
	add_child(_backdrop)
	var margin := MarginContainer.new()
	_margin = margin
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	UiKit.apply_insets(margin, 12)
	add_child(margin)
	# The club's stripes sweep in first (ClubBackdrop.live, 0.6 s); the screen's
	# own content fades up 0.2 s later, so the slide is what you see.
	if UiKit.motion_on():
		margin.modulate.a = 0.0
		var fade := create_tween()
		fade.tween_interval(0.2)
		fade.tween_property(margin, "modulate:a", 1.0, 0.3)

	_root = UiKit.vbox(UiKit.Space.ROOM)
	margin.add_child(_root)
	get_viewport().size_changed.connect(_on_resize)
	# A draft pick with nobody left to take is no choice: it passes here,
	# before the news is built, instead of opening a card with only Pass.
	MidseasonDraft.pass_if_nobody_left(GameState)
	RookieList.pass_if_nobody_left(GameState)
	_build()
	# The first visit's orientation comes before anything else waiting here;
	# a pending press conference follows when it closes.
	if GameState.needs_season_wrap():
		_show_season_wrap()
	elif GameState.intro_due("weekly_loop"):
		_show_weekly_loop_intro()
	else:
		_show_week_ask()


## The week's one optional ask, if any (director, 2026-10-09: one a week): a
## sit-down with a player whose promised run just ended, or the press.
func _show_week_ask() -> void:
	# AFL Awards night opens by itself once, the first time the hub opens in its
	# week (awards season spec 4.1); a sacked coach sees the league's night too.
	# The press conference after the match is its own screen and comes first.
	if AwardsNight.opens_itself() and not GameState.media_conference_pending() and not _popup_open():
		_open_awards_night.call_deferred()
		return
	# Brownlow night opens the same way, once, in Grand Final week (spec 4.4).
	if BrownlowNight.opens_itself() and not GameState.media_conference_pending() and not _popup_open():
		_open_brownlow_night.call_deferred()
		return
	# Your club's best-and-fairest night, after the match that ends your
	# season, once the league's nights of that week are seen (spec 4.5).
	if ClubNight.opens_itself() and not GameState.media_conference_pending() and not _popup_open():
		_open_club_night.call_deferred()
		return
	# Sacked, the week's asks (carnival, mid-season pick, press) are the club's,
	# not his: the card is the only thing on the hub.
	if GameState.is_sacked():
		return
	if _show_postseason_intro():
		return
	# A man you coached goes into the Australian Football Hall of Fame (HallNight), once by itself.
	if HallNight.opens_itself() and not GameState.media_conference_pending() and not _popup_open():
		HallNight.open(self, _after_hall)
		return
	# A new club card opens over the hub first, once (director, 2026-11-08:
	# "it feels bad to think youve missed event cards"); closing it brings
	# the next new one, then the rest of the week's asks. The press
	# conference after a match is its own screen and comes first: the card
	# opens when the hub comes back.
	if not GameState.media_conference_pending() and _show_new_event():
		return
	if YearEvents.top_up_waiting(GameState):
		TopUpSheet.open(self, _after_ask)
	elif not MidseasonDraft.carnival_lines(GameState).is_empty():
		_show_carnival()
	elif MidseasonDraft.waiting(GameState):
		_show_midseason_pick()
	elif RookieList.waiting(GameState):
		RookieDraftSheet.open(self, _after_ask, RookieDraftSheet.PASS_HUB)
	elif GameState.backing_talk_pending():
		_show_backing_talk()
	elif GameState.media_conference_pending():
		_show_media_conference()
	else:
		_show_training_report()


## Opens AFL Awards night, if the hub is still the screen and nothing has
## opened over it since (it was called deferred: never twice, never over a sheet).
func _open_awards_night() -> void:
	if is_inside_tree() and get_tree().current_scene == self and Router.current() == "hub" 			and AwardsNight.opens_itself() and not _popup_open():
		Router.go("awards_night")


## Opens Brownlow night on the same terms as AFL Awards night above.
func _open_brownlow_night() -> void:
	if is_inside_tree() and get_tree().current_scene == self and Router.current() == "hub" 			and BrownlowNight.opens_itself() and not _popup_open():
		Router.go("brownlow_night")


## Opens your club's night on the same terms as AFL Awards night above.
func _open_club_night() -> void:
	if is_inside_tree() and get_tree().current_scene == self and Router.current() == "hub" \
			and ClubNight.opens_itself() and not _popup_open():
		Router.go("club_night")


## While AFL Awards night, Brownlow night or your club's night waits (seen or
## skipped neither), it is the week's first action: a full-width button above
## the week's row, one night at a time, the league's first.
func _with_night(row: Control) -> Control:
	var night := ""
	if AwardsNight.due():
		night = "awards_night"
	elif BrownlowNight.due():
		night = "brownlow_night"
	elif ClubNight.due():
		night = "club_night"
	if night == "" and HallOfFame.waiting(GameState):
		var hall := UiKit.vbox(UiKit.Space.SLIM)
		hall.size_flags_horizontal = row.size_flags_horizontal
		hall.size_flags_vertical = row.size_flags_vertical
		hall.size_flags_stretch_ratio = row.size_flags_stretch_ratio
		hall.add_child(HallNight.button(self, _after_hall))
		hall.add_child(row)
		return hall
	if night == "":
		return row
	var box := UiKit.vbox(UiKit.Space.SLIM)
	box.name = "AwardsNightBox"
	box.size_flags_horizontal = row.size_flags_horizontal
	box.size_flags_vertical = row.size_flags_vertical
	box.size_flags_stretch_ratio = row.size_flags_stretch_ratio
	var words: String = {"awards_night": "AFL Awards night", "brownlow_night": "Brownlow night",
			"club_night": BestAndFairest.award_name(GameState.my_club)}[night]
	var b := _nav_button(words, func(): Router.go(night), true)
	b.name = {"awards_night": "AwardsNightButton", "brownlow_night": "BrownlowNightButton",
			"club_night": "ClubNightButton"}[night]
	box.add_child(b)
	box.add_child(row)
	return box


## The first postseason, once the finals are over (T3.Q18, ruling 56): the order
## of what's ahead, before his first decision in it. The week's asks follow when
## it closes. A press conference after the Grand Final is its own screen and goes
## first; a draft already under way is past the point of telling him.
func _show_postseason_intro() -> bool:
	if GameState.season == null or not GameState.season.is_season_over() \
			or GameState.media_conference_pending() or _popup_open() \
			or (GameState.draft != null and GameState.draft.intake_mode):
		return false
	var sheet := FirstVisitIntro.show_if_due(self, "postseason")
	if sheet == null:
		return false
	sheet.tree_exited.connect(_after_postseason_intro, CONNECT_DEFERRED)
	return true


## Moves on to the week's ask once the postseason intro closes.
func _after_postseason_intro() -> void:
	if is_inside_tree() and not is_queued_for_deletion():
		_show_week_ask()


## A short first-hub orientation, shown where the weekly loop actually lives
## instead of front-loading a tutorial on the main menu.
func _show_weekly_loop_intro() -> void:
	if bool(GameState.get_setting("seen_weekly_loop_intro", false)):
		return
	if _onboarding_overlay != null and is_instance_valid(_onboarding_overlay):
		return
	var box := UiKit.modal_box(self, 520.0, 0.0)
	_onboarding_overlay = box["overlay"]
	_onboarding_overlay.name = "WeeklyLoopIntro"
	var v: VBoxContainer = box["body"]
	v.add_child(UiKit.heading("Our week", UiKit.TITLE))
	for line in [
		"This is home base. Who we play next is up top.",
		"Pick the side in Team. Set how we play in Coaching.",
		"The week's open jobs sit here. %s one to go to it; it ticks when done." % ScreenLayout.tap_word(),
		"The list is a guide, never a gate. Play match or Sim the week, jobs left or not.",
	]:
		v.add_child(UiKit.lbl(line, UiKit.BODY, UiKit.TEXT))
	var skip := UiKit.btn("Skip", UiKit.BODY)
	skip.name = "SkipOnboarding"
	skip.flat = true
	skip.pressed.connect(_close_weekly_loop_intro)
	(box["footer"] as VBoxContainer).add_child(skip)
	var ok := UiKit.btn("Got it", UiKit.NAME, true)
	ok.name = "FinishOnboarding"
	ok.pressed.connect(_close_weekly_loop_intro)
	(box["footer"] as VBoxContainer).add_child(ok)


## Marks the orientation read, closes it and moves on to the week's ask.
func _close_weekly_loop_intro() -> void:
	GameState.set_setting("seen_weekly_loop_intro", true)
	if _onboarding_overlay != null and is_instance_valid(_onboarding_overlay):
		_onboarding_overlay.queue_free()
	_onboarding_overlay = null
	_show_week_ask()


## How wide the off-season wrap is: on a phone, and on a wide screen.
const WRAP_W := [560.0, 1080.0]
## The least a trade's card is wide before another stands beside it.
const TRADE_W := 300.0


## The off-season, wrapped up before Round 1 (ARD-M6-007): what the board expects, over two
## pages. Our club: who came, who went, the free agents who chose a rival, our coaches. The
## league: every trade and every new senior coach. Then begin the season.
func _show_season_wrap() -> void:
	var w: Dictionary = GameState.season_wrap
	var wide := not _narrow()
	var max_w: float = WRAP_W[1 if wide else 0]
	var box := UiKit.modal_box(self, max_w, 0.0)
	var overlay: Control = box["overlay"]
	overlay.name = "SeasonWrap"
	_wrap_overlay = overlay
	var v: VBoxContainer = box["body"]
	var top: BoxContainer = UiKit.hbox(UiKit.Space.GUTTER) if wide else UiKit.vbox(UiKit.Space.ROOM)
	v.add_child(top)
	# The turn of the year, painted large.
	var head := UiParts.moment(GameState.my_club, str(int(w.get("year", GameState.season_year))),
			["Off-season complete", "Our list is set"], true, "WrapMoment")
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(head)
	if str(w.get("goal", "")) != "":
		var target := UiKit.card(UiKit.club_ink(GameState.my_club, UiKit.PANEL_ALT), UiKit.Space.ROOM)
		target.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		target.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		top.add_child(target)
		var tv := UiKit.vbox(0)
		target.add_child(tv)
		tv.add_child(_large_fact("The board expects", str(w["goal"]), "WrapGoal"))
		if str(w.get("reason", "")) != "":
			tv.add_child(UiKit.lbl(str(w["reason"]), UiKit.SECONDARY, UiKit.TEXT))
	# A great who has finished gets his goodbye before the comings and goings (Farewell).
	var gone := Almanac.goodbyes(GameState.almanac, int(w.get("year", GameState.season_year)), GameState.my_club)
	if not gone.is_empty():
		v.add_child(_wrap_goodbyes(gone, wide))
	# The once-in-a-lifetime kid, named at the draft just held (LifetimeKid).
	var kid := LifetimeKid.named(GameState, int(w.get("year", GameState.season_year)))
	if not kid.is_empty():
		v.add_child(_wrap_kid(kid))
	# The words' width: the sheet's, less its own sides and a phone's scroll bar.
	var room := minf(max_w, UiKit.view_width(self) - UiKit.Space.GUTTER) - UiKit.Space.BROAD - (0.0 if wide else SCROLL_LANE)
	var ours := _wrap_ours(w, wide)
	var league := _wrap_league(w, room)
	if ours.get_child_count() > 0 and league.get_child_count() > 0:
		league.visible = false
		var tabs := UiKit.segmented("WrapTabs", [["ours", "Our club"], ["league", "The league"]], "ours", func(key: String) -> void:
			ours.visible = key == "ours"
			league.visible = key == "league"
			(v.get_parent() as ScrollContainer).scroll_vertical = 0)
		if not wide:
			for b: Button in tabs.get_children():
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(tabs)
		UiKit.under_tabs(ours)
		UiKit.under_tabs(league)
	v.add_child(ours)
	v.add_child(league)
	# With a pre-season to come, the wrap leads into it; a career saved at the
	# wrap before pre-seasons existed begins its season as it always did.
	# Last season's page in the club almanac.
	var page: Dictionary = GameState.almanac.back() if not GameState.almanac.is_empty() else {}
	var first := Almanac.first_sentence(str(page.get(Almanac.STORY_KEY, "")))
	var story: Label = null
	if first != "":
		story = UiKit.lbl(first, UiKit.SECONDARY, UiKit.TEXT)
		story.name = "WrapAlmanacStory"
	var alm := UiKit.btn("Club almanac", UiKit.NAME)
	alm.name = "WrapAlmanac"
	alm.pressed.connect(func(): Router.go("almanac"))
	var go := UiKit.btn("Start the pre-season" if GameState.preseason_active() else "Start the season", UiKit.NAME, true)
	go.name = "BeginSeason"
	go.pressed.connect(_begin_from_wrap)
	UiParts.foot(box["footer"], story, [alm, go], wide)


## The goodbyes to our greats, a card each: side by side on a wide screen when two or more
## finished together.
func _wrap_goodbyes(gone: Array, wide: bool) -> Container:
	var row: BoxContainer = UiKit.hbox(UiKit.GAP) if wide else UiKit.vbox(UiKit.GAP)
	row.name = "WrapGoodbyes"
	for lg in gone:
		var card := UiKit.card(UiKit.club_ink(GameState.my_club, UiKit.PANEL_ALT), UiKit.Space.ROOM)
		card.name = "Goodbye_" + str(lg.get("id", ""))
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_child(UiParts.goodbye(lg))
		row.add_child(card)
	return row


## The kid the papers wouldn't name, now that they have: on his club's colour, his name in it.
func _wrap_kid(m: Dictionary) -> Control:
	var club := str(m["club"])
	var card := UiKit.card(UiKit.club_ink(club, UiKit.PANEL_ALT) if club != "" else Color.TRANSPARENT, UiKit.Space.ROOM)
	card.name = "WrapKid"
	var lines := UiKit.vbox(UiKit.Space.CLOSE)
	card.add_child(lines)
	var names := {str(m["name"]): club, "#" + str(m["name"]): str(m["id"]), GameDB.club_name(club): club} if club != "" else {}
	lines.add_child(NameInk.label(str(m["headline"]), names, UiKit.NAME, UiKit.TEXT, true))
	lines.add_child(NameInk.label(str(m["line"]), names, UiKit.BODY, UiKit.TEXT))
	return card


## A fact said large under the words for it ("The board's goal" over "Make the finals"). The
## large line is named `node_name`.
func _large_fact(caption: String, words: String, node_name := "") -> Control:
	var v := UiKit.vbox(UiKit.Space.TIGHT)
	v.add_child(UiKit.lbl(caption, UiKit.SECONDARY, UiKit.HEAD, true))
	var l := UiKit.lbl(_opened(words), UiKit.NAME, UiKit.TEXT, true)
	if node_name != "":
		l.name = node_name
	v.add_child(l)
	return v


## `words` with a capital first letter, for a line that stands on its own.
static func _opened(words: String) -> String:
	return words.left(1).to_upper() + words.substr(1)


## The wrap's page on our club: a list of who came, one of who went, and the free agents and
## coaches under a third heading, side by side on a wide screen. Empty when nothing changed.
func _wrap_ours(w: Dictionary, wide: bool) -> Container:
	var page: BoxContainer = UiKit.hbox(UiKit.Space.SPREAD) if wide else UiKit.vbox(UiKit.SECTION)
	page.name = "WrapOurs"
	for part in [["In", "ins", "WrapIn"], ["Out", "outs", "WrapOut"]]:
		var rows: Array = w.get(part[1], [])
		if not rows.is_empty():
			page.add_child(_wrap_men(str(part[0]), rows, str(part[2])))
	var rest := UiKit.vbox(UiKit.SECTION)
	rest.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Free agents you were after who chose a rival, and why (P-18): the
	# rival's name in its ink. This session's market only (not saved).
	var lost: Array = GameState.fa_lost_lines()
	if not lost.is_empty():
		var told := _wrap_told(rest, "Free agency" if EraRules.on("free_agency") else "Delisted players")
		for i in range(lost.size()):
			var club := str(lost[i]["club"])
			var l := NameInk.label(str(lost[i]["text"]), {GameDB.club_name(club): club}, UiKit.BODY, UiKit.TEXT)
			l.name = "WrapFreeAgent_%d" % i
			told.add_child(UiParts.point(l, UiKit.club_ink(club)))
	var staff: Array = w.get("staff", [])
	if not staff.is_empty():
		var told := _wrap_told(rest, "Coaching")
		for line in staff:
			told.add_child(UiParts.point(UiKit.lbl(str(line), UiKit.BODY, UiKit.TEXT)))
	if rest.get_child_count() > 0:
		page.add_child(rest)
	else:
		rest.queue_free()
	return page


## The heading `title` in `column`, and under it the box its lines go in.
func _wrap_told(column: Control, title: String) -> VBoxContainer:
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.add_child(UiKit.section(title))
	column.add_child(v)
	return v


## The least a man's row is tall on the wrap: as tall as one whose name opens his profile.
const WRAP_ROW := 26


## The men who came or went (`title` "In" or "Out"): each one's name in the colours of the club
## he is at now, a tap opening his profile, and how beside it. Rows are named `prefix` and
## their place in `rows`.
func _wrap_men(title: String, rows: Array, prefix: String) -> Control:
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(UiKit.section_row(title, "%d player%s" % [rows.size(), "" if rows.size() == 1 else "s"]))
	var ids := {}
	var widest := 0.0
	for r in rows:
		ids[str(r.get("id", ""))] = ""
		widest = maxf(widest, UiKit.mark_w(str(r["name"]), UiKit.BODY) + UiKit.Space.THIN)
	if GameState.season != null:
		for code in GameState.season.lists:
			for p in GameState.season.lists[code]:
				if ids.has(str(p.get("id", ""))):
					ids[str(p["id"])] = str(code)
	for i in range(rows.size()):
		var r: Dictionary = rows[i]
		var id := str(r.get("id", ""))
		var name := str(r["name"])
		var row := UiKit.hbox(UiKit.Space.PAD)
		row.name = "%s_%d" % [prefix, i]
		row.custom_minimum_size.y = UiKit.px(WRAP_ROW)
		# He is known by his id, so a name two players share wears the right club (row 235).
		var who := NameInk.label(name, {name: ids[id], "#" + name: id} if str(ids[id]) != "" else {}, UiKit.BODY, UiKit.TEXT, true)
		who.custom_minimum_size.x = widest
		who.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(who)
		var how := str(r["how"])
		var said := NameInk.label(_opened(how), _club_names(), UiKit.BODY, UiKit.TEXT)
		said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		said.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(said)
		v.add_child(row)
	return v


## Every club by its name, for a line that names clubs and no one else (NameInk).
func _club_names() -> Dictionary:
	if _club_index.is_empty():
		for code in GameDB.clubs:
			_club_index[GameDB.club_name(str(code))] = str(code)
	return _club_index


## The wrap's page on the league: every trade, ours first, and every club with a new senior
## coach, as cards side by side where `room` allows. Empty when there were none.
func _wrap_league(w: Dictionary, room: float) -> Container:
	var page := UiKit.vbox(UiKit.GAP)
	page.name = "WrapLeague"
	var across := clampi(int((room + UiKit.GAP) / (TRADE_W * UiKit.text_scale + UiKit.GAP)), 1, 3)
	var trades: Array = w.get("trades", [])
	if not trades.is_empty():
		page.add_child(UiKit.section("Trade period"))
		page.add_child(UiKit.lbl("Each club, and what it got.", UiKit.BODY, UiKit.TEXT))
		# Every club and every player in the club's colours, red clubs too
		# (director 2026-11-12, row 176). The lists are read after the trade
		# period, so a traded player wears the club he moved to. Each line's players
		# are known by id ("trade_ids"), so a name two players share is still
		# coloured (row 235); a wrap saved before the ids has the names alone.
		var trade_ids: Array = w.get("trade_ids", [])
		var cards := []
		var said := []
		for text in trades:
			said.append(trade_sides(str(text)))
		var club_w := _widest_club(said.reduce(func(all: Array, sides: Array): return all + sides.map(func(s): return s[0]), []))
		for i in range(trades.size()):
			var names := _league_names()
			if i < trade_ids.size() and trade_ids[i] is Array and GameState.season != null:
				names = NameInk.naming(names, trade_ids[i], GameState.season.lists)
			var ours: bool = (said[i] as Array).is_empty() or (said[i] as Array).any(func(s): return s[0] == GameState.my_club)
			var card := _wrap_card("WrapTrade_%d" % i, str(trades[i]), ours)
			var lines: VBoxContainer = card.get_child(0)
			for s in said[i]:
				lines.add_child(_club_line(str(s[0]), str(s[1]), names, club_w))
			if (said[i] as Array).is_empty():
				lines.add_child(NameInk.label(str(trades[i]), names, UiKit.BODY, UiKit.TEXT, false, true))
			if ours:
				cards.insert(cards.filter(func(c): return c.get_meta("ours")).size(), card)
			else:
				cards.append(card)
		page.add_child(_card_grid(cards, across))
	var league: Array = w.get("league_coaches", [])
	if not league.is_empty():
		page.add_child(UiKit.section("New senior coaches"))
		var cards := []
		var by_name := _club_names()
		var club_w := _widest_club(league.map(func(l): return by_name.get(str(l).get_slice(": ", 0), "")))
		for i in range(league.size()):
			var text := str(league[i])
			var club := str(by_name.get(text.get_slice(": ", 0), ""))
			var card := _wrap_card("WrapLeagueCoach_%d" % i, text, club == GameState.my_club)
			card.get_child(0).add_child(UiKit.lbl(text, UiKit.BODY, UiKit.TEXT) if club == ""
					else _club_line(club, text.substr(text.find(": ") + 2), {}, club_w))
			cards.append(card)
		page.add_child(_card_grid(cards, across))
	return page


## Cards in rows of `across`, each row's cards as tall as its tallest.
func _card_grid(cards: Array, across: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = mini(across, maxi(1, cards.size()))
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", UiKit.GAP)
	grid.add_theme_constant_override("v_separation", UiKit.GAP)
	for c in cards:
		(c as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(c)
	return grid


## One item of the wrap's league page: a card with a column for its lines, on our colour's edge
## when it is `ours`. `text` is what it says, for anything that reads the words.
func _wrap_card(node_name: String, text: String, ours: bool) -> PanelContainer:
	var card := UiKit.card(UiKit.club_ink(GameState.my_club, UiKit.PANEL_ALT) if ours else Color.TRANSPARENT, UiKit.GAP)
	card.name = node_name
	card.set_meta("plain", text)
	card.set_meta("ours", ours)
	card.add_child(UiKit.vbox(UiKit.Space.CLOSE))
	return card


## A club and what is said of it: its guernsey, its name in its colours in a column `club_w`
## wide (a tap opens its page), then the words, each name in them in its club's colours. At
## the largest text on a phone the words stand under the club, so no name breaks in two.
func _club_line(code: String, words: String, names: Dictionary, club_w: float) -> Control:
	var row := UiKit.hbox(UiKit.Space.CLOSE)
	var crest := UiKit.club_marker(code, 28.0)
	crest.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(crest)
	var club := UiKit.line(GameDB.club_short(code), UiKit.BODY, ClubLink.colour(code), true)
	club.name = "Club"
	club.custom_minimum_size.x = club_w
	club.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(ClubLink.tappable(club, code))
	var got := NameInk.label(_opened(words), names, UiKit.BODY, UiKit.TEXT, false, true)
	got.name = "Got"
	got.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not UiParts.one_column():
		row.add_child(got)
		return row
	var v := UiKit.vbox(0)
	v.add_child(row)
	v.add_child(got)
	return v


## How wide a column of these clubs' short names is.
func _widest_club(codes: Array) -> float:
	var widest := 0.0
	for code in codes:
		if str(code) != "":
			widest = maxf(widest, UiKit.mark_w(GameDB.club_short(str(code)), UiKit.BODY))
	return widest + UiKit.Space.CLOSE


## A trade's sentence as its two sides, [[club, what it got], [club, what it got]]; [] for any
## other line (an offer turned down). The two ways the game says one: "A get X from B for Y."
## and "A trade pick 4 to B for Y."
static func trade_sides(text: String) -> Array:
	var said := text.trim_suffix(".")
	for way in [[" get ", " from "], [" trade ", " to "]]:
		for a in GameDB.clubs:
			var opens := GameDB.club_name(str(a)) + str(way[0])
			if not said.begins_with(opens):
				continue
			var rest := said.substr(opens.length())
			for b in GameDB.clubs:
				var turn := "%s%s for " % [way[1], GameDB.club_name(str(b))]
				var cut := rest.find(turn)
				if cut > 0:
					var first := rest.left(cut)
					var second := rest.substr(cut + turn.length())
					return [[str(a), first], [str(b), second]] if way[0] == " get " else [[str(a), second], [str(b), first]]
	return []


## Out of the off-season wrap into the pre-season (or the season): its button,
## and Back.
func _begin_from_wrap() -> void:
	var to_preseason: bool = GameState.preseason_active()
	GameState.begin_season_from_wrap()
	if is_instance_valid(_wrap_overlay):
		_wrap_overlay.queue_free()
	_wrap_overlay = null
	if to_preseason:
		Router.replace("preseason")


## Rebuilds on a resize, unless only a phone keyboard changed the height.
func _on_resize() -> void:
	if not is_inside_tree() or GameState.season == null or UiKit.keyboard_resize(self):
		return
	_build()


## The page's usable width, at least 240 px.
func _content_width() -> float:
	return maxf(240.0, UiKit.view_width(self) - 28.0)


## Under this height a PC window is low: the poster gives the week's jobs its room.
const LOW_WINDOW := 640.0


## True when the page is narrower than 680 px.
func _narrow() -> bool:
	return _content_width() < 680.0


## On a PC, how wide the ladder's side of the page is for every 1 of the week's.
const RIGHT_SHARE := 1.25


## True when the whole week fits one view: a PC window with the height for it. The poster then
## takes the height the week's jobs leave and sets the two sides against each other, and our
## season, its plan and the last match stand beside the ladder. A week without a match shows the
## next one, or the week's finals, in the same place.
func _one_view() -> bool:
	return not _narrow() and UiKit.view_height(self) >= LOW_WINDOW


## The career is over and he is choosing who to carry on as (HeirPage).
var _heirs_open := false


## You carry on as `id` at `club`: the off-season opens there behind the cover, and the press meet you first.
func _become(id: String, club: String) -> void:
	ScreenTransition.run(_offseason_line(), func():
		if Heirs.take(GameState, id, club):
			GameState.autosave()
			Router.replace(GameState.resume_screen())
			return
		_build())


## This week's opponent (_week_section), null in a week without a match.
var _opposition: Control = null


## Builds the hub: the top bar with Search and Settings, the week, the ladder and the round controls.
func _build() -> void:
	UiKit.clear(_root)
	_name_index = {}
	GameState.ensure_finals()
	var season: Season = GameState.season
	var settings := UiKit.btn("Settings", UiKit.SECONDARY)
	settings.name = "HubSettings"
	settings.flat = true
	settings.custom_minimum_size = Vector2(64, 44)
	settings.add_theme_color_override("font_color", UiKit.MUTED)
	settings.pressed.connect(func(): _settings = OptionsSheet.open(self, true))
	# Any player or club by name, and the shortlist (row T3.R43, P-65).
	var search := UiKit.btn("Search", UiKit.SECONDARY)
	search.name = "HubSearchOpen"
	search.flat = true
	search.custom_minimum_size = Vector2(64, 44)
	search.add_theme_color_override("font_color", UiKit.MUTED)
	search.pressed.connect(func(): HubSearch.open(self))
	# The phone shares this bar now. Where the words don't all fit, a picture stands in for Search.
	if PhoneKit.tight():
		search.text = ""
		search.tooltip_text = "Search"
		search.custom_minimum_size.x = 44
		PhoneKit.pictured(search, "search", UiKit.MUTED)
	var bar_tools := UiKit.hbox(UiKit.Space.TIGHT)
	var phone := PhoneKit.entry()
	if phone != null:
		bar_tools.add_child(phone)
	bar_tools.add_child(search)
	bar_tools.add_child(settings)
	var bar := UiKit.top_bar(_week_title(season), false, bar_tools)
	if PhoneKit.tight() and UiKit.text_scale > 1.0:
		UiKit.set_font_size(bar.get_child(0), UiKit.SECTION_HEAD)
	_root.add_child(bar)
	if GameState.is_sacked():
		# The jobs on offer and the record run past a phone's height: it scrolls.
		var sp := UiKit.vbox(UiKit.SECTION)
		_root.add_child(UiKit.scroll(sp))
		sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
		# What happened comes first. The league's night still runs without a club
		# (spec 4.1): its button too.
		# A finished career (retired, or no second chance left) has one job:
		# the record. The club's standing, pick and board mean nothing now.
		if _heirs_open and Heirs.choosing(GameState):
			sp.add_child(HeirPage.build(_narrow(), _job_card, _build, func():
				_heirs_open = false
				_build(), _become))
			return
		if ClubMoves.career_over(GameState):
			sp.add_child(_with_night(_career_end()))
			return
		sp.add_child(_with_night(_sacked_card()))
		sp.add_child(_standing_card())
		return

	# One page that scrolls: this week first, then your season, the news and
	# the whole ladder at its natural height. Nothing is squeezed to fit.
	var page := UiKit.vbox(UiKit.SECTION)
	var page_scroll := UiKit.scroll(page)
	_root.add_child(page_scroll)
	_opposition = null
	_beside = []
	_said_on_poster = false
	var week := _week_section(season)
	# PC: the ladder stands beside this week's opposition and the league's front page,
	# all in view without scrolling (director, 2026-10-14).
	var one_view := _one_view()
	var right_w := (_content_width() - UiKit.Space.SPREAD) * RIGHT_SHARE / (1.0 + RIGHT_SHARE)
	# With nothing to stand beside it the ladder has the column to itself: its table is
	# laid out for that width, so the record stays beside its club (row-gap rule).
	var beside := one_view or not _narrow() and (_opposition != null or not GameState.news.is_empty())
	var ladder_w := right_w * (0.42 if beside else 1.0)
	var ladder := _ladder_section(season, -1.0 if _narrow() else ladder_w)
	var ladder_hugs := false
	var waiting := _waiting_events()
	if _narrow():
		if waiting != null:
			page.add_child(waiting)
		page.add_child(week)
		page.add_child(_standing_card())
		if not GameState.news.is_empty():
			page.add_child(_news_card())
		page.add_child(ladder)
	else:
		var cols := UiKit.hbox(UiKit.Space.SPREAD)
		cols.name = "HubColumns"
		page.add_child(cols)
		var left := UiKit.vbox(UiKit.SECTION)
		left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cols.add_child(left)
		if waiting != null:
			left.add_child(waiting)
		left.add_child(week)
		if one_view:
			for part: Control in [page, cols, week]:
				part.size_flags_vertical = Control.SIZE_EXPAND_FILL
		else:
			left.add_child(_standing_card())
		var right := UiKit.hbox(UiKit.Space.WIDE)
		right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		right.size_flags_stretch_ratio = RIGHT_SHARE
		left.size_flags_stretch_ratio = 1.0
		cols.add_child(right)
		# A table whose club column stops at the names ends at its last column:
		# the column hugs it and the front page (or, with no news, the week)
		# takes the rest, so no dead space opens right of the ladder on a wide
		# screen (6.Q18).
		ladder_hugs = _ladder_hugs(ladder)
		ladder.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN if ladder_hugs \
				else Control.SIZE_EXPAND_FILL
		ladder.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		right.add_child(ladder)
		if ladder_hugs and not beside:
			right.size_flags_horizontal = Control.SIZE_SHRINK_END
		if beside:
			var third := UiKit.vbox(UiKit.SECTION if not one_view or UiKit.text_scale <= 1.2 else UiKit.GAP)
			third.name = "HubThird"
			third.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			third.size_flags_stretch_ratio = 1.2
			if not one_view:
				third.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			if _opposition != null:
				third.add_child(_opposition)
			if one_view:
				for part in _beside:
					third.add_child(part)
				third.add_child(_standing_card())
			if not GameState.news.is_empty():
				third.add_child(_news_card(one_view))
			right.add_child(third)
	if _narrow():
		# The decision stays in view whatever the week has to say above it: the
		# poster leads, the facts follow and Play match never drops off the phone.
		var actions := _week_actions(season)
		# A night waiting keeps its button even in a week with nothing else to
		# do (after the Grand Final, a rival board's letter open).
		if actions.get_child_count() > 0 or AwardsNight.due() or BrownlowNight.due() or ClubNight.due():
			_root.add_child(_with_night(actions))
		_root.add_child(_footer(season))
		_clear_titles.call_deferred(page, page_scroll)
	else:
		# On a wide screen the rest of the club stays pinned, but only under
		# the ladder column, not stretched across the page (director: no
		# full-width bars on PC).
		var foot := UiKit.hbox(UiKit.Space.SPREAD)
		foot.name = "HubFooterWide"
		_root.add_child(foot)
		# Under the week column, the week's own decisions (Pick the side, Play
		# match): pinned, so the live coaching option is always in view beside
		# the quick Play round (director, web's pass 2026-10-12).
		# Play round sits with the match choices (Pick the side | Play match |
		# Play round), so the bar reads as one group of match actions on the
		# left and the club's screens on the right.
		var week_row := _week_actions(season)
		week_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		week_row.size_flags_vertical = Control.SIZE_SHRINK_END
		if not season.is_season_over() and not _upcoming_match().is_empty():
			week_row.add_child(_sim_round_button())
		_keep_whole(week_row, (_content_width() - UiKit.Space.SPREAD) / (1.0 + RIGHT_SHARE))
		# The same split as the columns above, so the club buttons stand under the ladder.
		week_row.size_flags_stretch_ratio = 1.0
		foot.add_child(_with_night(week_row))
		var row := _footer(season, false)
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.size_flags_stretch_ratio = RIGHT_SHARE
		if ladder_hugs and not beside:
			# The ladder's column hugs its table: the club buttons keep under it.
			row.size_flags_horizontal = Control.SIZE_SHRINK_END
			row.custom_minimum_size.x = ladder.get_combined_minimum_size().x
		foot.add_child(row)
		# Every club in view at once (director, 2026-10-14): the rows share out what is left of
		# the window between the bar over the page and the buttons under it.
		var room := UiKit.view_height(self)
		for edge in ["margin_top", "margin_bottom"]:
			room -= _margin.get_theme_constant(edge)
		for part: Control in _root.get_children():
			if part != page_scroll:
				room -= part.get_combined_minimum_size().y + _root.get_theme_constant("separation")
		var table := ladder.find_child("ClubLadder", true, false) as Control
		UiKit.fit_ladder(table, room - ladder.get_combined_minimum_size().y + table.get_combined_minimum_size().y)
	# Motion plays once per visit, not on every rebuild after an answer.
	_settled = true


## A new training report opens over the hub once, behind the week's asks and
## never over another popup (director, 2026-11-08: "should be dismissable popups
## rather than an unheralded line in the UI"). A card or press conference still
## to come goes first: the report then opens from _show_week_ask on the way back.
func _show_training_report() -> void:
	if not TrainingReport.hub_due(GameState) or GameState.is_sacked() or _popup_open():
		return
	if GameState.media_conference_pending():
		return
	if GameState.event_sheets:
		for card in GameState.week_events:
			if not bool(card.get("resolved", false)) and not bool(card.get("popped", false)):
				return
	TrainingReport.dismiss(GameState)
	TrainingReportSheet.open(self, _go_retrain)


## An ask closed that does not lead on to the next: the hub, then the report.
func _after_ask() -> void:
	_build()
	_show_training_report()


## Something already sits over the hub, or the hub is handing over.
func _popup_open() -> bool:
	if MatchKickoff.busy or Router.current() != "hub" and get_tree().current_scene == self:
		return true
	if _media_overlay != null and is_instance_valid(_media_overlay):
		return true
	for c in get_children():
		if c == _backdrop or c == _margin or not (c is Control):
			continue
		if (c as Control).visible and not c.is_queued_for_deletion():
			return true
	return false


## The Hall of Fame night is closed: the page again, then the rest of the week's asks.
func _after_hall() -> void:
	_build()
	if not HallNight.opens_itself():
		_show_week_ask.call_deferred()


## From the training report: Training, at that player's choice.
func _go_retrain(id: String) -> void:
	TrainingScene.open_player_id = id
	Router.go("training")


## "Round 4", a finals week, or the season.
func _week_title(season: Season) -> String:
	if season.is_season_over():
		return "%d season" % GameState.season_year
	if not season.is_regular_done():
		return season.round_progress(season.round_index)
	return _finals_label()


## The ladder: its heading as the way into the whole season, the finals series in September, and
## the table.
func _ladder_section(season: Season, table_width := -1.0) -> Control:
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.name = "LadderSection"
	var head := UiKit.hbox(UiKit.GAP)
	v.add_child(head)
	# The heading is the way in: the whole season (ladder, every player's
	# numbers, awards, fixture; director, 2026-10-07) sits
	# behind "Ladder". One nav idiom on the hub (audit §8 Phase 1.1): the
	# footer row and this heading, no third kind of button.
	var full := UiKit.section_link("Ladder", "Season stats ›", "SeasonStats")
	if not _narrow():
		# As deep as the heading of the column beside it, so the two stand level.
		full.custom_minimum_size.y = maxf(UiKit.section_height(), 24.0)
	full.pressed.connect(func(): Router.go("stats"))
	head.add_child(full)
	# September: the series on a row of its own over the ladder it came from.
	if not season.finals.is_empty():
		# (In one view the page's title already says which week it is.)
		var series := UiParts.link_row("Finals series", "" if _one_view() else _finals_label(), "", UiKit.HEAD)
		if _one_view():
			series.least = _row_least()
		series.name = "FinalsOpen"
		series.pressed.connect(_show_finals)
		v.add_child(series)
	# A phone's page keeps SCROLL_LANE clear for its scroll bar: a table as wide as the
	# window pushed the whole page past its right margin.
	var width := _content_width() - SCROLL_LANE if _narrow() else _content_width() * 0.45
	if table_width > 0.0:
		width = table_width
	v.add_child(UiKit.ladder_table(season.ladder_sorted(), GameState.my_club, width, 0, false,
			season.finalists()))
	return v


## The clear lane a scrolling page keeps on its right for the scroll bar.
const SCROLL_LANE := 18.0


## True when the ladder table ends at its last column (its club column stops
## at the names) rather than stretching to the width it was given.
static func _ladder_hugs(section: Control) -> bool:
	for c in section.get_children():
		if c is VBoxContainer and (c as Control).size_flags_horizontal == Control.SIZE_SHRINK_BEGIN:
			return true
	return false


## Your season in a few lines: where you sit, your form, the board. Where the week's poster says how
## we stand (_said_on_poster), only its plan, the last match and the rest.
func _standing_card() -> Control:
	var cv := UiKit.vbox(UiKit.GAP)
	cv.name = "SeasonBlock"
	cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# The club almanac: your career, season by season.
	var alm := UiKit.section_link("Our season", "Club almanac ›", "HubAlmanac")
	alm.pressed.connect(func(): Router.go("almanac"))
	cv.add_child(alm)
	var plan: Control = null
	var last := _last_match_button()
	if _one_view():
		cv.add_theme_constant_override("separation", UiKit.Space.CLOSE)
		alm.custom_minimum_size.y = UiKit.section_height()
		if not GameState.season.is_season_over():
			plan = SeasonPlanSheet.line(self, func(): _build())
		for row in [plan, last]:
			if row is UiParts.RowButton:
				(row as UiParts.RowButton).least = _row_least()
	if _said_on_poster:
		for part: Control in [_board_at_risk(), plan, last, _pick_line()]:
			if part != null:
				cv.add_child(part)
		return cv
	var lr := GameState.my_ladder_row()
	var board := UiKit.panel(UiKit.PANEL_ALT, UiKit.Space.PAD)
	cv.add_child(board)
	var bv := UiKit.vbox(UiKit.GAP)
	board.add_child(bv)
	# Where you sit, big, in your colour; the record and the last results beside it,
	# the percentage on its plate.
	var pos_row := UiKit.hbox(UiKit.Space.LOOSE)
	pos_row.add_child(_my_spot(UiKit.HERO))
	var form := GameState.club_form_info(GameState.my_club)
	var beside := UiKit.vbox(UiKit.Space.TIGHT)
	beside.alignment = BoxContainer.ALIGNMENT_CENTER
	beside.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var title := UiKit.lbl(_record_words(lr), UiKit.NAME, UiKit.TEXT, true)
	title.name = "SeasonRecord"
	beside.add_child(title)
	# At the largest text the five squares need the card's whole width.
	var played := int(lr.get("w", 0)) + int(lr.get("l", 0)) + int(lr.get("d", 0)) > 0
	# A record with no results to show squares for says nothing more.
	var form_row := _form_row(form) if str(form["last"]) != "" or not played else null
	var form_under := UiKit.text_scale > 1.2
	if form_row != null and not form_under:
		beside.add_child(form_row)
	pos_row.add_child(beside)
	if played:
		pos_row.add_child(UiKit.plate("%.0f" % float(lr.get("pct", 0.0)), "%"))
	bv.add_child(pos_row)
	if form_row != null and form_under:
		bv.add_child(form_row)
	# Your list as one number and where the club is in its cycle (TeamRating).
	var outlook := GameState.team_outlook(GameState.my_club)
	if not outlook.is_empty():
		bv.add_child(_outlook_row(outlook, "MyTeamOutlook"))
	var pick := _pick_line()
	if pick != null:
		bv.add_child(pick)
	for part: Control in [_board_at_risk(), plan, last]:
		if part != null:
			cv.add_child(part)
	return cv


## Where you sit on the ladder, in your club's ink. Arriving at the hub, your spot climbs (or
## slides) into place from where you were last time you looked (the first look of a season counts
## from the foot of the ladder). It lands with weight at full time, where the move is on screen
## (MatchScene), not here, below the fold on a phone.
func _my_spot(fs: int) -> Label:
	var now := GameState.my_position()
	# A club yet to join the league has no spot on the ladder.
	var pos := UiKit.figure(GameState.ordinal(now) if now > 0 else "–", fs, UiKit.club_ink(GameState.my_club, UiKit.PANEL_ALT))
	pos.name = "LadderPosition"
	if not _settled and now > 0:
		var key := GameState.season.get_instance_id()
		var was := int(_ladder_seen.get("pos", 0)) if int(_ladder_seen.get("key", 0)) == key else 0
		_ladder_seen = {"key": key, "pos": now}
		UiKit.count_up(pos, now, func(n): return GameState.ordinal(n), 0.8,
				was if was > 0 else GameState.season.ladder.size())
	return pos


## The last rounds on: where your first pick falls if the season ended today, or null. Sacked,
## the pick belongs to the club he is leaving.
func _pick_line() -> Control:
	var says := "" if GameState.is_sacked() else GameState.pick_order_line()
	if says == "":
		return null
	var pl := UiKit.lbl(says, UiKit.BODY, UiKit.TEXT)
	pl.name = "DraftPickLine"
	return UiParts.point(pl)


## The board, only when your job is at risk (it lives in Coaching), or null: how it stands and what
## it wants, its warning, and what a sacking would mean, plainly (rule 60).
func _board_at_risk() -> Control:
	if GameState.board_goal_text() == "" or GameState.is_sacked():
		return null
	var warned := bool(GameState.board.get("warned", false))
	# The warning fires under ClubLife.POOR_LINE on every board type.
	var warning := GameState.board_warning()
	# A president who has turned can sack him with the goal met, so that says so too.
	var turned := Presidents.warning(GameState)
	if not warned and warning == "" and turned == "":
		return null
	var card := UiKit.card(UiKit.BAD, UiKit.Space.PAD)
	var v := UiKit.vbox(UiKit.Space.TIGHT)
	card.add_child(v)
	for says in [["BoardLine", "Board: %s  ·  %s%s" % [GameState.board_state(), GameState.board_goal_text(),
			"  (final warning)" if warned else ""]], ["BoardWarning", warning],
			["PresidentWarning", turned], ["ReprieveLine", ClubMoves.reprieve_line(GameState)]]:
		if str(says[1]) == "":
			continue
		var l := UiKit.lbl(str(says[1]), UiKit.BODY, UiKit.BAD if v.get_child_count() == 0 else UiKit.TEXT,
				v.get_child_count() == 0)
		l.name = str(says[0])
		v.add_child(l)
	return card


## "Last match: lost to Fremantle by 12": a tap reopens it at full time.
func _last_match_button() -> Control:
	var res: Dictionary = GameState.last_match
	if res.is_empty() or not GameState.is_my_match(res) or not res.has("players"):
		return null
	var s: Array = res["score"]
	var me := 0 if str(res["home"]) == GameState.my_club else 1
	var opp := GameDB.club_name(str(res["away"] if me == 0 else res["home"]))
	var margin := absi(int(s[0]) - int(s[1]))
	var what := "drew with %s" % opp
	if int(s[me]) > int(s[1 - me]):
		what = "beat %s by %d" % [opp, margin]
	elif int(s[me]) < int(s[1 - me]):
		what = "lost to %s by %d" % [opp, margin]
	var b := UiParts.link_row("Last match", what.left(1).to_upper() + what.substr(1))
	b.name = "ReviewLastMatch"
	b.pressed.connect(_review_match)
	return b


## Your season's record in words: "5 wins, 2 losses", a draw only when there is one,
## and before a game has been played how many clubs you are up against.
func _record_words(row: Dictionary) -> String:
	var said := []
	for k in [["w", "win", "wins"], ["l", "loss", "losses"], ["d", "draw", "draws"]]:
		var n := int(row.get(k[0], 0))
		if n > 0 or (k[0] != "d" and int(row.get("w", 0)) + int(row.get("l", 0)) > 0):
			said.append("%d %s" % [n, k[1] if n == 1 else k[2]])
	return ", ".join(said) if not said.is_empty() else "of %d clubs" % GameState.season.ladder.size()


## A club's list as its phase and two ratings: now, and in three years on this list
## (TeamRating). The whole sentence stays as the row's tooltip.
func _outlook_row(outlook: Dictionary, node_name: String) -> Control:
	# A flow: in a narrow column the two ratings go under the word, which is never broken up.
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", UiKit.Space.ROOM)
	row.add_theme_constant_override("v_separation", UiKit.Space.SLIM)
	row.name = node_name
	row.tooltip_text = str(outlook["line"])
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	var phase := UiKit.line(str(outlook["category"]), UiKit.BODY, UiKit.TEXT, true)
	phase.name = "Phase"
	# What the word is a word for, under it as the two ratings beside it have theirs.
	var list := UiKit.vbox(UiKit.Space.SLIM)
	list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.size_flags_vertical = Control.SIZE_SHRINK_END
	list.add_child(phase)
	list.add_child(UiKit.line("List", UiKit.FINE, UiKit.MUTED))
	row.add_child(list)
	var pair := UiKit.hbox(UiKit.Space.ROOM)
	pair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pair.add_child(UiParts.fact_pair("Team rating", "%.1f" % float(outlook["rating"]), UiKit.TEXT))
	pair.add_child(UiParts.fact_pair("In three years", "%.1f" % float(outlook["forecast"]), _later_ink(outlook)))
	row.add_child(pair)
	return row


## A list's rating in three years: good when it rises by half a point or more on today's, bad when it
## falls by as much.
func _later_ink(outlook: Dictionary) -> Color:
	var now := float(outlook["rating"])
	var later := float(outlook["forecast"])
	return UiKit.GOOD if later >= now + 0.5 else (UiKit.BAD if later <= now - 0.5 else UiKit.TEXT)


## What the poster's board sets side by side (MatchPoster._board), ours first: where the two clubs sit
## (before a game, where they finished), their last results, their team ratings now and in three
## years, and where each list is in its cycle. A line neither club has anything for is left out.
func _board_rows(opp: String) -> Array:
	var codes := [GameState.my_club, opp]
	var forms := codes.map(func(c): return str(GameState.club_form_info(c)["last"]))
	var played := str(forms[0]) + str(forms[1]) != ""
	var rows := []
	var spot := []
	for code: String in codes:
		var at := GameState.club_position(code) if played else GameState.last_finish_of(code)
		var l := _my_spot(UiKit.SCORE) if played and code == GameState.my_club \
				else UiKit.figure(GameState.ordinal(at) if at > 0 else "–", UiKit.SCORE, UiKit.club_ink(code, UiKit.PANEL_ALT))
		if code == opp:
			l.name = "OppPlace"
		spot.append([_with_percentage(l, code) if played else l, at])
	if int(spot[0][1]) + int(spot[1][1]) > 0:
		rows.append([spot[0][0], "Ladder" if played else "Last year", spot[1][0]])
	if played:
		var streaks := forms.map(func(last):
			var pills := UiParts.form_pills(str(last))
			pills.name = "FormStreak"
			pills.mouse_filter = Control.MOUSE_FILTER_PASS
			return pills)
		for i in codes.size():
			(streaks[i] as Control).tooltip_text = str(GameState.club_form_info(codes[i])["label"])
		rows.append([streaks[0], "Form", streaks[1]])
	var lists := codes.map(func(c): return GameState.team_outlook(c))
	if (lists[0] as Dictionary).is_empty() or (lists[1] as Dictionary).is_empty():
		return rows
	for what in ["Team rating", "In three years", "List"]:
		var cells := lists.map(func(o: Dictionary) -> Label:
			var l := UiKit.line(str(o["category"]), UiKit.BODY, UiKit.TEXT, true) if what == "List" \
					else UiKit.figure("%.1f" % float(o["rating" if what == "Team rating" else "forecast"]), UiKit.H2,
							UiKit.TEXT if what == "Team rating" else _later_ink(o))
			l.name = {"Team rating": "Rating", "In three years": "Forecast", "List": "Phase"}[what]
			l.tooltip_text = str(o["line"])
			l.mouse_filter = Control.MOUSE_FILTER_PASS
			return l)
		rows.append([cells[0], what, cells[1]])
	return rows


## A place on the ladder, and beside it the percentage that parts clubs level on points.
func _with_percentage(place: Label, code: String) -> Control:
	var row := UiKit.hbox(UiKit.GAP)
	row.add_child(place)
	var pct := UiKit.line("%.0f%%" % float((GameState.season.ladder[code] as Dictionary)["pct"]), UiKit.BODY,
			UiKit.TEXT, true)
	pct.name = "Percentage"
	pct.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(pct)
	return row


## One of this week's decisions (usually one, two in a big week). Answer it
## here; unanswered when the round is played, it changes nothing - or costs
## what its hint says (data/stories, StoryEngine).
func _event_card(index: int) -> Control:
	return EventCardView.build(index, _narrow(), func(): _build(), _show_rule, _league_names())


## The cards still waiting on the coach, first on the hub above everything
## else until he answers them (director, 2026-11-08), or null. On a wide screen one he has put
## off waits as a line that opens its sheet again, so the week under it stays in view.
func _waiting_events() -> Control:
	var box: VBoxContainer = null
	var as_lines := not _narrow()
	for i in range(GameState.week_events.size()):
		if bool((GameState.week_events[i] as Dictionary).get("resolved", false)) or _on_sheet(i):
			continue
		if box == null:
			box = UiKit.vbox(UiKit.Space.TIGHT if as_lines else UiKit.SECTION)
			box.name = "WaitingEvents"
		var ev := _event_line(i) if as_lines else _event_card(i)
		box.add_child(ev)
		# A question still waiting on the coach: it brightens twice, once.
		if not _settled:
			UiKit.attention(ev)
	return box


## A card he has put off, as a line: what it asks, and the way back to its sheet.
func _event_line(index: int) -> Control:
	return _ask_line("WaitingEvent_%d" % index, str((GameState.week_events[index] as Dictionary).get("title", "")),
			UiKit.label_ink(), func(): _open_event_sheet(index))


## A question still waiting on the coach, as a line with an `edge`: what it asks, and the way to
## its sheet.
func _ask_line(node_name: String, asks: String, edge: Color, opens: Callable) -> Button:
	var b := UiParts.RowButton.new()
	b.name = node_name
	b.dress(edge)
	b.least = 44.0
	var title := NameInk.label(asks, _league_names(), UiKit.NAME, UiKit.TEXT, true)
	title.name = "Title"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.row.add_child(title)
	b.row.add_child(UiKit.line("Answer", UiKit.SECONDARY, UiKit.TEXT, true))
	b.row.add_child(UiKit.chevron())
	for part: Control in b.row.get_children():
		part.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.feel(b, "soft")
	b.pressed.connect(opens)
	return b


## The first card that has not opened over the hub yet: it opens now, once
## ("popped" is kept with the card, so it opens on arrival, not every visit).
## Answer it there, or Later leaves it first on the hub. True if one opened.
func _show_new_event() -> bool:
	if _event_overlay != null and is_instance_valid(_event_overlay):
		return true
	if not GameState.event_sheets:
		return false
	for i in range(GameState.week_events.size()):
		var card: Dictionary = GameState.week_events[i]
		if bool(card.get("resolved", false)) or bool(card.get("popped", false)):
			continue
		card["popped"] = true
		GameState.mark_dirty()
		_open_event_sheet(i)
		return true
	return false


## True while card `i` is open in its sheet over the hub.
func _on_sheet(i: int) -> bool:
	return i == _sheet_index and _event_overlay != null and is_instance_valid(_event_overlay)


## Opens an event card's sheet under the club's heading, with the hub's copy of it hidden.
func _open_event_sheet(index: int, why := "") -> void:
	# The hub's copy of this card steps out while the sheet shows it.
	_sheet_index = index
	_sheet_under = find_child("WeekEvent" if index == 0 else "WeekEvent_%d" % index, true, false) as Control
	if _sheet_under != null:
		_sheet_under.visible = false
	# A finals card's sheet is wider, Grand Final week's widest (row 167: they look big).
	var box := UiKit.modal_box(self, [680.0, 760.0, 840.0][EventCardView.size_of(GameState.week_events[index])], 0.0)
	_event_overlay = box["overlay"]
	_event_overlay.name = "EventSheet"
	var v: VBoxContainer = box["body"]
	# Whose question it is: your club's colour and crest over the card.
	# In a finals week, the week's name stands at its other end.
	var event: Dictionary = GameState.week_events[index]
	var week: Label = null
	if EventCardView.names_week(event):
		week = UiKit.line(EventCardView.stage_name(event), UiKit.BODY, UiKit.HEAD, true)
		week.name = "EventSheetWeek"
	var club := UiKit.club_heading(GameState.my_club, week, UiKit.SECONDARY, 18.0)
	club.name = "EventSheetClub"
	v.add_child(club)
	if why != "":
		var stop := UiKit.lbl(why, UiKit.SMALL, UiKit.MUTED)
		stop.name = "SimStopped"
		stop.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(stop)
	var footer: VBoxContainer = box["footer"]
	var later := UiKit.text_action("Later")
	later.name = "EventLater"
	later.custom_minimum_size = Vector2(0, 48)
	later.pressed.connect(_close_event_sheet)
	var put_card := func(answered: Callable) -> void:
		var old := v.get_node_or_null("SheetEvent")
		if old != null:
			# Its button is still sending the tap: hide it and let it go.
			old.name = "SheetEventGone"
			(old as Control).visible = false
			old.queue_free()
		var c := EventCardView.build(index, _narrow(), answered, _show_rule, _league_names(), true)
		c.name = "SheetEvent"
		v.add_child(c)
	# Answered here, the card shows what happened in the sheet; Done closes it.
	var answered := func() -> void:
		put_card.call(func(): pass)
		if is_instance_valid(later):
			later.queue_free()
		var done := UiKit.btn("Done", UiKit.NAME, true)
		done.name = "EventDone"
		done.custom_minimum_size = Vector2(0, 48)
		done.pressed.connect(_close_event_sheet)
		footer.add_child(done)
		_build()
	put_card.call(answered)
	footer.add_child(later)


## Close an open card sheet without moving on to the week's next ask. The card
## comes back on the hub.
func _close_event_sheet_quiet() -> void:
	if _event_overlay != null and is_instance_valid(_event_overlay):
		_event_overlay.name = "EventSheetGone"
		_event_overlay.queue_free()
	_event_overlay = null
	if _sheet_index >= 0:
		_sheet_index = -1
		if _sheet_under != null and is_instance_valid(_sheet_under):
			_sheet_under.visible = true
		else:
			# The hub was redrawn while the sheet was open (an answer): draw it again.
			_build()
	_sheet_under = null


## Closes the event sheet, rebuilds and moves on to the week's ask.
func _close_event_sheet() -> void:
	if _event_overlay != null and is_instance_valid(_event_overlay):
		# Freed at the frame's end; the next new card's sheet takes the name now.
		_event_overlay.name = "EventSheetGone"
		_event_overlay.queue_free()
	_event_overlay = null
	_sheet_index = -1
	_sheet_under = null
	_build()
	_show_week_ask()


## The exact rule behind a choice's line, looked up on purpose.
func _show_rule(text: String) -> void:
	if _rule_overlay != null and is_instance_valid(_rule_overlay):
		return
	var box := UiKit.modal_box(self, 460.0)
	_rule_overlay = box["overlay"]
	_rule_overlay.name = "RuleSheet"
	var v: VBoxContainer = box["body"]
	var l := UiKit.lbl(text, UiKit.BODY, UiKit.TEXT)
	l.name = "RuleText"
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(l)
	var ok := UiKit.btn("Close", UiKit.NAME)
	ok.name = "RuleClose"
	ok.custom_minimum_size = Vector2(0, 48)
	ok.pressed.connect(_close_rule)
	(box["footer"] as VBoxContainer).add_child(ok)


## Closes the rule sheet.
func _close_rule() -> void:
	if _rule_overlay != null and is_instance_valid(_rule_overlay):
		_rule_overlay.queue_free()
	_rule_overlay = null


## Why the board sacked you, from its own count of the poor seasons that led to
## it (board.poor_seasons, the count ClubLife.season_end sacked on): "Three poor
## seasons and the board ran out of patience." (F-049; it said two whatever the
## count.) A save with no count gives the reason without one.
static func _sack_reason() -> String:
	if bool(GameState.board.get("crisis_sack", false)):
		return "You lost the players, and the board acted."
	if str(GameState.board.get("president_sack", "")) != "" and str(GameState.board.get("verdict", "")) == Presidents.sack_verdict(GameState):
		return str(GameState.board["president_sack"])
	var n := int(GameState.board.get("poor_seasons", 0))
	if ClubStories.RUN_WORDS.has(n):
		return "%s poor seasons and the board ran out of patience." % str(ClubStories.RUN_WORDS[n])
	if n > 1:
		return "%d poor seasons and the board ran out of patience." % n
	return "The board ran out of patience."


## The page a career ends on, on a wide screen: the most room it takes, the room round its words
## (a short window's is the first), and how much of it the stripes have against the words.
const END_W := 1280.0
const END_PAD := [24, 40]
const END_STAGE := 0.62
## The least height the stripes keep over the words on a phone.
const END_LEAST := 168.0


## The page a coaching career ends on (retired, or sacked with no second chance left): your club's
## stripes and guernsey, what happened, the record and the two ways on. It fills the page: side by
## side on a wide screen, the stripes over the words on a phone.
func _career_end() -> Control:
	var wide := not _narrow()
	var retired := ClubMoves.retired(GameState)
	var board := UiKit.panel(UiKit.PANEL, 0, 0)
	board.name = "SackedCard"
	board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if wide:
		board.custom_minimum_size.x = minf(END_W, _content_width() - SCROLL_LANE)
		board.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var halves := BoxContainer.new()
	halves.vertical = not wide
	halves.mouse_filter = Control.MOUSE_FILTER_IGNORE
	halves.add_theme_constant_override("separation", 0)
	board.add_child(halves)
	var stage := UiParts.ClubStage.new(GameState.my_club, wide)
	stage.size_flags_stretch_ratio = END_STAGE if wide else 1.0
	stage.custom_minimum_size.y = END_LEAST
	halves.add_child(stage)
	var room := MarginContainer.new()
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var pad: int = END_PAD[0 if UiKit.view_height(self) < 640.0 else 1] if wide else UiKit.Space.COLUMN
	for side in ["left", "right", "top", "bottom"]:
		room.add_theme_constant_override("margin_" + side, pad)
	halves.add_child(room)
	var v := UiKit.vbox(UiKit.Space.LOOSE)
	room.add_child(v)
	var head := UiKit.vbox(UiKit.Space.CLOSE)
	v.add_child(head)
	var fs := UiKit.HERO if wide else UiKit.RATING
	var told := UiKit.lbl("You have retired" if retired else "You have been sacked", fs, UiKit.TEXT if retired else UiKit.BAD, true)
	told.add_theme_font_override("font", UiKit.DISPLAY)
	UiKit.shade(told, fs)
	head.add_child(told)
	var club := GameDB.club_name(GameState.my_club)
	var why := "%s Your time at %s is over. You had used your second chance. That's the end of your coaching career." % [
			_sack_reason(), club]
	if int(ClubArcs._st(GameState)["coach"]["climbed"]) > 0:
		why = "%s Your time at %s is over. %s" % [_sack_reason(), club, LastClimb.spent_line()]
	if retired:
		why = "Sacked by %s, you chose to retire from coaching." % club
		if str((ClubArcs._st(GameState)["sack"] as Dictionary).get("why", "")) == "retired":
			why = "You retired as %s coach after the %d season, aged %d." % [CopyRules.possessive(club), GameState.season_year, Heirs.age(GameState)]
	head.add_child(UiKit.lbl(why, UiKit.NAME if wide else UiKit.BODY, UiKit.TEXT))
	_record(v, true)
	CoachStory.whole(v)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL if wide else Control.SIZE_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(gap)
	v.add_child(_sacked_ways(true))
	return board


## The buttons under a sacking: the season's review and the main menu, which is the main move only
## once there is no job to choose (`over`).
func _sacked_ways(over: bool) -> BoxContainer:
	var ways: BoxContainer = UiKit.vbox(UiKit.GAP) if UiParts.one_column() else UiKit.hbox(UiKit.GAP)
	var review := _nav_button("Season review", func(): Router.go("season_review"))
	review.name = "SackedSeasonReview"
	ways.add_child(review)
	# On his last go he can leave the state league jobs and carry on as the next coach (LastClimb).
	var heirs := Heirs.choosing(GameState)
	var menu := _nav_button("Main menu", func(): Router.to_main_menu(), over and not heirs)
	menu.name = "SackedMainMenu"
	ways.add_child(menu)
	if not heirs:
		return ways
	# The way on has the row to itself, over the other two.
	var rows := UiKit.vbox(UiKit.GAP)
	var on := _nav_button("Carry on as someone else", func():
		_heirs_open = true
		_build(), over)
	on.name = "CarryOn"
	rows.add_child(on)
	rows.add_child(ways)
	return rows


## The card when you are sacked with jobs to choose from: why, the clubs with a job open and the
## ways on. While he is choosing, the jobs are the main move, not the way out.
func _sacked_card() -> Control:
	var wide := not _narrow()
	var card := UiKit.panel(UiKit.PANEL)
	card.name = "SackedCard"
	var v := UiKit.vbox(UiKit.Space.LOOSE)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_child(v)
	var head := UiKit.vbox(UiKit.GAP)
	v.add_child(head)
	head.add_child(UiParts.moment(GameState.my_club, "Sacked", [GameDB.club_name(GameState.my_club)], false))
	var why := "%s Your time at %s is over." % [_sack_reason(), GameDB.club_name(GameState.my_club)]
	if LastClimb.choosing(GameState):
		why = "%s %s" % [_sack_reason(), LastClimb.sacked_line(GameDB.club_name(GameState.my_club), ClubMoves.state_offers(GameState).size())]
	head.add_child(UiKit.lbl(why, UiKit.BODY, UiKit.TEXT))
	_job_offers(v, ClubMoves.offers(GameState), wide)
	var ways := _sacked_ways(false)
	var retire := _nav_button("Retire from coaching", _confirm_retire)
	retire.name = "RetireCoach"
	if wide:
		ways.add_child(retire)
		ways.move_child(retire, 1)
	else:
		v.add_child(retire)
	v.add_child(ways)
	return card


## The clubs with a job open after a sacking: facts only (_job_facts), each with its own
## button, in ladder order; side by side on a wide screen. Then the state league jobs, one a
## league, with the way back from them (TODO row 128), and what the next sacking would mean.
## With no second chance left there are only the state league jobs (LastClimb).
func _job_offers(v: VBoxContainer, jobs: Array, wide: bool) -> void:
	var last := LastClimb.choosing(GameState)
	if not last:
		var head := UiKit.section("Clubs with a job open")
		head.name = "JobOffersHead"
		v.add_child(head)
	var cards := []
	for o in jobs:
		var code := str(o["code"])
		cards.append(_job_card(o, func():
			_move_clubs(code, func(): return ClubMoves.take_job(GameState, code))))
	if not last:
		v.add_child(_card_grid(cards, 3 if wide else 1))
	var state_jobs := ClubMoves.state_offers(GameState)
	if not state_jobs.is_empty():
		var state_head := UiKit.section("State league jobs")
		state_head.name = "StateJobOffersHead"
		v.add_child(state_head)
		var way := UiKit.lbl(LastClimb.terms() if last
				else "The way back: meet the board's goal and play finals there, and an AFL board offers you its senior job.",
				UiKit.BODY, UiKit.TEXT)
		way.name = "StateJobWayBack"
		v.add_child(way)
		var state_cards := []
		for o in state_jobs:
			state_cards.append(_job_card(o, _take_state_job.bind(str(o["code"]))))
		v.add_child(_card_grid(state_cards, 3 if wide else 1))
	if last:
		return
	var left := ClubMoves.reprieves(GameState) - 1
	var line := "Take a job and it is your last chance: sacked again and your coaching career is over. A premiership earns you another." \
			if left <= 0 else "Take a job and you still have a second chance left after it."
	if left <= 0 and LastClimb.possible(GameState):
		line = LastClimb.second_chance_line()
	var rl := UiKit.lbl(line, UiKit.BODY, UiKit.TEXT)
	rl.name = "ReprieveLine"
	v.add_child(UiParts.point(rl, UiKit.BAD))


## One club with a job open: its marker and name, the facts and Take the job (`take`).
func _job_card(o: Dictionary, take: Callable) -> Control:
	var code := str(o["code"])
	var offer := UiKit.card(UiKit.club_ink(code, UiKit.PANEL_ALT), UiKit.Space.PAD)
	offer.name = "JobOffer_%s" % code
	var col := UiKit.vbox(UiKit.Space.ROOM)
	offer.add_child(col)
	var who := UiKit.hbox(UiKit.Space.ROOM)
	who.add_child(UiKit.club_marker(code, 56.0))
	var nm := UiKit.fit_line(PackedStringArray([str(o["name"]), GameDB.club_short(code)]), UiKit.HEADING,
			UiKit.club_name_colour(UiKit.club_ink(code, UiKit.PANEL_ALT)), true)
	nm.name = "JobOfferName_%s" % code
	nm.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	who.add_child(nm)
	col.add_child(who)
	_job_facts(col, o, "The board's goal", "JobOfferFrom_%s" % code)
	# The buttons of a row of cards stand on one line, whatever each club's facts run to.
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(gap)
	var b := _nav_button("Take the job", take)
	b.name = "TakeJob_%s" % code
	col.add_child(UiKit.edged(b))
	return offer


## He takes the state league job at `code`: the off-season plays out behind the cover, the
## career is saved, and the State Hub is his from here (ClubMoves.take_state_job).
func _take_state_job(code: String) -> void:
	ScreenTransition.run(_offseason_line(), func():
		if ClubMoves.take_state_job(GameState, code):
			GameState.autosave()
			Router.replace(GameState.resume_screen())
			return
		_build())


## What there is to know of a job: why it is open (named `node_name`), where the club finished
## and how its list rates now and in three years as figures, and its board's goal under `goal`.
func _job_facts(v: VBoxContainer, o: Dictionary, goal: String, node_name := "") -> void:
	# A state league job says its league and where the club finished in it, no more.
	if str(o.get("why_open", "")) != "":
		var why := UiKit.lbl(str(o["why_open"]), UiKit.BODY, UiKit.TEXT)
		if node_name != "":
			why.name = node_name
		v.add_child(why)
	var figures := []
	# A club yet to play has no ladder finish.
	if int(o.get("joins", 0)) <= 0:
		figures.append([GameState.ordinal(int(o["finish"])), "%s, of\u00a0%d" % [
				"%s ladder" % str(o["league"]) if o.has("league") else "Ladder", int(o["clubs"])]])
	var said := str(o.get("list", ""))
	var rates := RegEx.create_from_string("^Team rating ([0-9.]+)\\. On this list, ([0-9.]+) in three years\\.$").search(said)
	if rates != null:
		figures.append([rates.get_string(1), "Team rating"])
		figures.append([rates.get_string(2), "In three years"])
	if not figures.is_empty():
		v.add_child(UiParts.stat_strip(figures))
	if said != "" and rates == null:
		v.add_child(UiKit.lbl(said, UiKit.BODY, UiKit.TEXT))
	v.add_child(UiKit.spacer(UiKit.Space.HAIR))
	v.add_child(_large_fact(goal, str(o["goal"])))
	# Who he would work for (Presidents). A state league club has none.
	if not o.has("league"):
		var him := UiKit.lbl(Presidents.offer_line(GameState, str(o["code"])), UiKit.BODY, UiKit.TEXT)
		him.name = "JobPresident"
		v.add_child(him)


## Your coaching record: the seasons and games as figures, the flags and finals in words, then
## each club with its years and how you left it (ClubMoves.record_lines). `large` on the page a
## career ends on, where it is what there is to read.
func _record(v: VBoxContainer, large := false) -> void:
	var rec := UiKit.vbox(UiKit.Space.ROOM)
	rec.name = "CoachRecord"
	v.add_child(rec)
	rec.add_child(UiKit.section("Your record"))
	var r := ClubMoves.record(GameState)
	var lines := ClubMoves.record_lines(GameState)
	var figures := [[r["seasons"], "Season" if int(r["seasons"]) == 1 else "Seasons"], [r["w"], "Won"], [r["l"], "Lost"]]
	if int(r["d"]) > 0:
		figures.append([r["d"], "Drawn"])
	rec.add_child(UiParts.stat_strip(figures, UiKit.RATING if large else UiKit.NUMBER))
	rec.add_child(UiKit.lbl(lines[1], UiKit.NAME if large else UiKit.BODY, UiKit.TEXT, true))
	for i in range((r["clubs"] as Array).size()):
		var club: Dictionary = r["clubs"][i]
		var row := UiKit.hbox(UiKit.Space.ROOM)
		row.add_child(UiKit.club_marker(str(club["code"]), 40.0 if large else 28.0))
		var said := UiKit.vbox(0)
		said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		said.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		said.add_child(UiKit.lbl(str(club["name"]), UiKit.NAME if large else UiKit.BODY,
				UiKit.club_name_colour(UiKit.club_ink(str(club["code"]))), true))
		said.add_child(UiKit.lbl(lines[2 + i].trim_prefix("%s, " % club["name"]), UiKit.BODY if large else UiKit.SECONDARY, UiKit.TEXT))
		row.add_child(said)
		rec.add_child(row)


## Retiring ends the career for good: the record is read out before he says so.
func _confirm_retire() -> void:
	var box := UiKit.modal_box(self, 560.0)
	var overlay: Control = box["overlay"]
	overlay.name = "RetireSheet"
	var body: VBoxContainer = box["body"]
	body.add_child(UiKit.sheet_title("Retire from coaching?"))
	body.add_child(UiKit.lbl("Your coaching career ends here. You can still look back over it.", UiKit.BODY, UiKit.TEXT))
	_record(body)
	var no := UiKit.btn("Not yet", UiKit.NAME)
	no.name = "RetireNotYet"
	no.pressed.connect(func(): overlay.queue_free())
	var yes := UiKit.danger_btn("Retire", UiKit.NAME)
	yes.name = "RetireConfirm"
	yes.pressed.connect(func():
		ClubMoves.retire_coach(GameState)
		overlay.queue_free()
		_build())
	UiParts.foot(box["footer"], null, [no, yes], not _narrow())


## Every club's players by name, from the season's lists (they follow trades),
## so a name in a sentence wears his club's colour (NameInk). Built once per
## build of the hub; a name two clubs share is left plain.
func _league_names() -> Dictionary:
	if _name_index.is_empty() and GameState.season != null:
		_name_index = NameInk.from_lists(GameState.season.lists)
	return _name_index


## The league's front page in small: the lead story and a few headlines; a
## tap opens the whole page. `fits`: only the stories there is room for (NewsFront.mini).
func _news_card(fits := false) -> Control:
	return NewsFront.mini(GameState.news, GameState.my_club, _show_news, _league_names(), _news_now(), fits)


## The news is dated by the week the coach is in, as the hub's title is
## (director 2026-11-13, "Header should say Round 1": round 1's page read
## "1990 Pre-season"). Off-season and pre-season keep the stories' own date.
func _news_now() -> String:
	var season: Season = GameState.season
	if season == null or GameState.preseason_active() or season.is_season_over():
		return ""
	var week := season.round_name(season.round_index) if not season.is_regular_done() else _finals_label()
	return "%d  %s" % [GameState.season_year, week]


## Opens the league news, wide on a roomy screen.
func _show_news() -> void:
	var wide := ScreenLayout.roomy(UiKit.view_width(self), UiKit.view_height(self))
	var box := UiKit.modal_box(self, 1080.0 if wide else 620.0, 0.0 if wide else 560.0)
	_news_overlay = box["overlay"]
	_news_overlay.name = "NewsFeed"
	NewsFront.fill(box["body"], GameState.news, GameState.my_club, wide, _league_names(), _news_now())
	var ok := UiKit.btn("Close", UiKit.NAME)
	ok.custom_minimum_size = Vector2(0, 44)
	ok.pressed.connect(func(): _news_overlay.queue_free())
	box["footer"].add_child(ok)


## How tall the premiers' guernsey is when the season is over, then the runners-up's.
const HONOUR_SIDES := [60.0, 40.0]


## A club by its guernsey, with what it won over its name ("Premiers", "Adelaide"), the winner's
## bigger. Both stand in a column of one width, so the words under each other share an edge.
func _season_honour(what: String, code: String, winner: bool) -> Control:
	var row := UiKit.hbox(UiKit.Space.PAD)
	if not GameDB.clubs.has(code):
		return row
	var crest := CenterContainer.new()
	crest.custom_minimum_size.x = HONOUR_SIDES[0]
	crest.add_child(UiKit.club_marker(code, HONOUR_SIDES[0] if winner else HONOUR_SIDES[1]))
	row.add_child(crest)
	var words := UiKit.vbox(0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_child(UiKit.line(what, UiKit.SECONDARY, UiKit.TEXT))
	words.add_child(UiKit.fit_line([GameDB.club_name(code), GameDB.club_short(code)], UiKit.SECTION_HEAD if winner else UiKit.NAME,
			UiKit.club_name_colour(UiKit.club_ink(code)), true))
	row.add_child(words)
	return row


## The premiers on the finals' own banner, their name and the cup in their ribbons, as tall as the
## week's column leaves it.
func _premiers_banner(prem: String) -> Control:
	var room := (_content_width() - UiKit.Space.SPREAD) / (1.0 + RIGHT_SHARE)
	var hero := FinalsBracket.premiers(prem, "Premiers", room, PREMIERS_CUP[1 if UiKit.text_scale > 1.2 else 0])
	hero.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return hero


## How tall the cup stands on the premiers' banner, and with the largest text under it.
const PREMIERS_CUP := [190.0, 160.0]


## This week: who you play, the two or three things worth knowing about
## them, anything on your side that matters, and the way into the match.
func _week_section(season: Season) -> Control:
	var nv := UiKit.vbox(UiKit.Space.CLOSE)
	nv.name = "ThisWeek"
	nv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var one_view := _one_view()
	# The week's headline leads (the poster, on a week with a match: the hub's one
	# hero, 6.Q2); what else the week asks sits straight under it. A card still
	# waiting on the coach stands above the whole week (_build, _waiting_events). Seen in one
	# view, a coach who has left, an offer to one of ours and a hearing to decide are jobs of the
	# week's list (_week_jobs_card), and a rival's letter a line: each opens its own sheet.
	var jobs := _week_jobs_card()
	var listed := one_view and jobs != null
	var hearing := not GameState.pending_mro_challenges().is_empty() and not listed
	var offers: Control = null if one_view else _approach_cards()
	if one_view:
		var settled := _offers_settled()
		if settled != null:
			_beside.append(settled)
	var asks: Array[Control] = []
	for ask: Control in [null if listed else _staff_notice(), offers, _letter_line() if one_view else _letter_card(),
			_tribunal_card() if hearing else null, jobs]:
		if ask != null:
			asks.append(ask)
	var asks_at := -1
	var ms_card := _milestone_card() if not season.is_season_over() else null
	if season.is_season_over():
		var prem := GameState.premier()
		if one_view and GameDB.clubs.has(prem):
			# Seen in one view the premiers' banner takes the height the week leaves; what is still
			# asked of the coach stands over it.
			asks_at = 0
			nv.add_child(_premiers_banner(prem))
		else:
			nv.add_child(UiKit.lbl("Season complete", UiKit.H1, UiKit.TEXT, true))
			nv.add_child(UiParts.moment(prem, "Premiers", [GameDB.club_name(prem)]) if GameDB.clubs.has(prem)
					else _season_honour("Premiers", prem, true))
		nv.add_child(_season_honour("Runners-up", str(season.finals.get("runner_up", "")), false))
		var medal: Array = GameState.season_awards.get("brownlow", [])
		var medallist: Dictionary = GameState.season_awards.get("brownlow_winner", {})
		if medallist.is_empty() and not medal.is_empty():
			medallist = medal[0]
		if not medallist.is_empty():
			nv.add_child(NameInk.label("Brownlow: %s (%d votes)" % [GameState.award_name(medallist), int(medallist["votes"])],
					_league_names(), UiKit.BODY, UiKit.TEXT))
	elif _regular_bye(season):
		var next := _next_match()
		var facts := []
		if not next.is_empty():
			var home := str(next["home"]) == GameState.my_club
			facts.append("Next: %s %s" % ["v" if home else "at", GameDB.club_short(str(next["away" if home else "home"]))])
		_turn(nv, "Bye", facts, "No game for us in %s. The rest of the league plays on." % season.round_name(season.round_index))
	elif _upcoming_match().is_empty():
		match GameState.my_finals_status():
			"bye":
				_turn(nv, "Week off", [_place_words()], "We have a week off while the rest of the series plays on.")
			"eliminated":
				_turn(nv, "Knocked out", [_place_words(), _record_words(GameState.my_ladder_row())],
						"Our finals campaign is over. Play out the series to see who lifts the cup.", false)
			_:
				_turn(nv, "Season over", [_place_words(), _record_words(GameState.my_ladder_row())],
						"We missed the top %d. Play out the finals to see who lifts the cup." % GameState.season.finalists(), false)
	else:
		var mine: Dictionary = _upcoming_match()
		var opp: String = mine["away"] if mine["home"] == GameState.my_club else mine["home"]
		var is_home: bool = mine["home"] == GameState.my_club
		# The week's hero: the match as a poster (director, 2026-10-08).
		var poster := MatchPoster.new().setup(GameState.my_club, opp, is_home, _where(mine), _narrow(),
				UiKit.view_height(self) < LOW_WINDOW, _board_rows(opp) if one_view else [])
		if not _settled:
			UiKit.reveal(poster)
		nv.add_child(poster)
		_said_on_poster = one_view
		# What the match is, when it is more than a round: straight under its poster, or in one
		# view at the head of what stands about it (`story`).
		var story: Array[Control] = []
		var marquee := GameState.marquee_for(str(mine["home"]), str(mine["away"]))
		if not marquee.is_empty():
			var marquee_line := UiKit.subhead(str(marquee["title"]))
			marquee_line.name = "MarqueeContext"
			story.append(marquee_line)
		# Sir Doug Nicholls Round (row 75): the name only,
		# in the round your club marks it (the factual line lives on the fixture
		# page, so the week's decision stays in view). A tribute, not a factor.
		if not GameState.season.is_regular_done() and SirDougRound.round_for(GameState,
				GameState.my_club) == GameState.season.round_index:
			var sd_name := UiKit.subhead(SirDougRound.name_for(GameState.season_year))
			sd_name.name = "SirDougContext"
			story.append(sd_name)
		var rivalry := GameState.rivalry_context(GameState.my_club, opp)
		if not rivalry.is_empty():
			var rivalry_line := UiKit.subhead(str(rivalry["title"]))
			rivalry_line.name = "RivalryContext"
			story.append(rivalry_line)
			if str(rivalry.get("detail", "")) != "":
				var rivalry_detail := UiKit.lbl(str(rivalry["detail"]), UiKit.SECONDARY, UiKit.MUTED)
				rivalry_detail.name = "RivalryDetail"
				story.append(rivalry_detail)
		if not one_view:
			for part in story:
				nv.add_child(part)
		nv.add_child(_match_way())
		asks_at = nv.get_child_count()
		var their := GameState.club_form_info(opp)
		# Named: under the poster an unnamed "4th on the ladder" read as yours.
		# "Form:" like your own line below, so the two read as parallel facts.
		# Before the opponent's first game the ladder and form say nothing yet:
		# last year's finish instead (nothing at all in a first season).
		var standing_text := ""
		if str(their["last"]) == "":
			var fin := GameState.last_finish_of(opp)
			if fin > 0:
				standing_text = "finished %s last year" % GameState.ordinal(fin)
		else:
			standing_text = "%s on the ladder" % GameState.ordinal(GameState.club_position(opp))
		# Their side on one card with their edge, so whose it is reads before a word
		# does (T3.R9): who they are and where they sit, their last results, their
		# list, then the facts to plan for. On a phone it closes the week; a wide
		# screen stands it over the league's news (_build).
		var ov := UiKit.vbox(UiKit.Space.CLOSE)
		ov.name = "Opposition"
		ov.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_opposition = ov
		if _narrow():
			nv.add_child(ov)
		ov.add_child(UiKit.section("The opposition"))
		if one_view:
			for part in story:
				ov.add_child(part)
		var their_side := UiKit.card(UiKit.club_ink(opp, UiKit.PANEL_ALT), UiKit.Space.PAD)
		their_side.name = "OppSide"
		var their_block := UiKit.vbox(UiKit.GAP)
		their_block.name = "OppBlock"
		their_side.add_child(their_block)
		ov.add_child(their_side)
		# In one view the poster's board says who they are and how the two sides stand; this card is
		# the football.
		if not one_view:
			var who := HFlowContainer.new()
			who.add_theme_constant_override("h_separation", UiKit.GAP)
			who.add_child(UiKit.club_marker(opp, 24.0))
			var called := UiKit.line(GameDB.club_short(opp), UiKit.NAME,
					UiKit.club_name_colour(UiKit.club_ink(opp, UiKit.PANEL_ALT)), true)
			called.name = "OppName"
			who.add_child(called)
			if standing_text != "":
				var standing := UiKit.line(standing_text, UiKit.SECONDARY, UiKit.TEXT, true)
				standing.name = "OppFormLine"
				standing.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				who.add_child(standing)
			their_block.add_child(who)
			if str(their["last"]) != "":
				their_block.add_child(_form_row(their))
			var their_list := GameState.team_outlook(opp)
			if not their_list.is_empty():
				their_block.add_child(_outlook_row(their_list, "OppTeamOutlook"))
		# The football: two or three facts, then anything on our side.
		var facts := GameState.opponent_facts(opp)
		var notes := GameState.my_week_notes()
		# The one who got away (P-16): a player who left you and lines up for
		# them, from what the club kept. Nothing when there is no one.
		var former := GameState.former_players(opp).slice(0, FormerPlayers.SHOWN)
		# Storylines before the bounce (T5.Q9): a man meeting a club he played
		# 100+ games for, after the one who got away, three lines at most.
		var told := {}
		for row in former:
			told[str(row["id"])] = true
		var old_club := GameState.old_club_lines(opp, told).slice(0, maxi(0, OldClubLines.MATCH_CAP - former.size()))
		# The first fact leads (the danger man, the thing to plan for), bold; the
		# rest follow in body copy, so three lines are not three equals. Facts
		# only: the calls that answer them (tag, defensive set-up, game plan)
		# live on the pre-bounce setup (director, 2026-11-08, P-13 cut).
		var their_ink := UiKit.club_ink(opp, UiKit.PANEL_ALT)
		for i in range(facts.size()):
			var f: Dictionary = facts[i]
			var fl := NameInk.label(str(f["text"]), _league_names(), UiKit.BODY, UiKit.TEXT, i == 0)
			fl.name = "Fact_%d" % i
			their_block.add_child(UiParts.point(fl, their_ink))
		for i in range(former.size()):
			var row: Dictionary = former[i]
			var gl := NameInk.label(FormerPlayers.poster_line(row, GameDB.player_display_name(row["p"]),
					GameDB.club_name(opp)), _league_names(), UiKit.BODY, UiKit.TEXT)
			gl.name = "FormerPlayer_%d" % i
			their_block.add_child(UiParts.point(gl, their_ink))
		# What touches your own people, apart from their card: with their milestones, where one view
		# has some to tell.
		var ours: VBoxContainer = ms_card if one_view and ms_card != null else ov
		if ours == ms_card and old_club.size() + notes.size() > 0:
			(ms_card.get_child(0) as Label).text = "Our side this week"
		for i in range(old_club.size()):
			var row: Dictionary = old_club[i]
			var oc := NameInk.label(OldClubLines.line(row, GameDB.player_display_name(row["p"]),
					GameDB.club_name(str(row["old"]))), _league_names(), UiKit.BODY, UiKit.TEXT)
			oc.name = "OldClub_%d" % i
			ours.add_child(UiParts.point(oc))
		for i in range(notes.size()):
			var hurt := str(notes[i].get("key", "")) == "own_injury"
			var nl := NameInk.label(str(notes[i]["text"]), _league_names(), UiKit.BODY,
					UiKit.BAD if hurt else UiKit.TEXT)
			nl.name = "OwnNote_%d" % i
			ours.add_child(UiParts.point(nl, UiKit.BAD if hurt else UiKit.AUTO_COLOUR))
		# A side with nothing to plan for: no empty card, and no heading over nothing.
		their_side.visible = their_block.get_child_count() > 0
		ov.visible = their_side.visible or ov.get_child_count() > 2
	if asks_at < 0:
		asks_at = nv.get_child_count()
	for ask in asks:
		nv.add_child(ask)
		nv.move_child(ask, asks_at)
		asks_at += 1
	if not season.is_season_over():
		# Where the legs are at, one tap from the season line and the plan (in one view, with
		# our season: _standing_card).
		var plan_line := SeasonPlanSheet.line(self, func(): _build()) if not one_view else null
		if plan_line != null:
			nv.add_child(UiKit.spacer(UiKit.Space.TIGHT))
			nv.add_child(plan_line)
		if ms_card != null and one_view:
			_beside.append(ms_card)
		elif ms_card != null:
			nv.add_child(UiKit.spacer(UiKit.Space.TIGHT))
			nv.add_child(ms_card)
	# The week your season ends has its card, the Grand Final played or not.
	# An answered card shows what happened here; one still waiting leads the
	# page (_waiting_events).
	for i in range(GameState.week_events.size()):
		if not bool((GameState.week_events[i] as Dictionary).get("resolved", false)) or _on_sheet(i):
			continue
		if one_view:
			_beside.push_front(_event_card(i))
			continue
		nv.add_child(UiKit.spacer(UiKit.Space.TIGHT))
		nv.add_child(_event_card(i))
	if one_view and _upcoming_match().is_empty():
		var without := _week_without_us(season)
		if without != null:
			nv.add_child(without)
	return nv


## A week with no match of ours, said large on our own painted board (`lit` when it didn't go
## against us) with `facts` on it, then what it means in a plain line.
func _turn(v: VBoxContainer, words: String, facts: Array, line: String, lit := true) -> void:
	var board := UiParts.moment(GameState.my_club, words, facts, lit)
	if not _settled:
		UiKit.reveal(board)
	v.add_child(board)
	v.add_child(UiKit.lbl(line, UiKit.BODY, UiKit.TEXT))


## Where we finished on the ladder: "6th of 18".
func _place_words() -> String:
	return "%s of %d" % [GameState.ordinal(GameState.my_position()), GameState.season.ladder.size()]


## The season skips live on a long press of the week's main button (director,
## 2026-11-12: "skip home and away and skip to end of finals both dont belong
## embedded in the hub, they should be long presses of the SKIP button in the
## bottom right"). A tap still plays the week; a hold opens the survey for the
## rest of the home and away, or in the finals for the rest of the finals.
func _with_bulk_skip(b: Button, season: Season) -> Button:
	if season.is_season_over() or GameState.is_sacked():
		return b
	# In the finals only the season is left to skip, so the hold goes straight to
	# it. In the home and away a hold asks how far: to the finals, or the season.
	var to := "season" if season.is_regular_done() else "choice"
	b.set_meta("bulk_skip", to)
	if to == "season":
		# The hold says the words of the sheet's own button.
		HoldPress.attach(b, "Skip the season", func() -> void: _open_skip_confirm("season"))
	else:
		HoldPress.attach(b, "Skip ahead", _open_skip_choice)
	return b


## A home-and-away hold: how far to skip. Each answer goes on to the survey for
## that skip; Cancel or Android Back closes it.
func _open_skip_choice() -> void:
	if not MatchSim.ENGINE_ON:   # no match engine (row 233): the note, nothing changed
		UiKit.no_match_engine(self)
		return
	var season: Season = GameState.season
	if season == null or season.is_season_over() or GameState.is_sacked() or season.is_regular_done():
		return
	_close_skip_confirm()
	_skip_step = 0
	var n := season.fixture.size() - season.round_index
	var rounds := "%d round%s" % [n, "" if n == 1 else "s"]
	var box := UiKit.modal_box(self, 460.0, 0.0, UiKit.AUTO_COLOUR, true)
	_skip_confirm = box["overlay"]
	_skip_confirm.name = "SkipChoice"
	var v: VBoxContainer = box["body"]
	var footer: VBoxContainer = box["footer"]
	v.add_child(UiKit.heading("Skip ahead", UiKit.H1))
	var opts := UiKit.vbox(UiKit.GAP)
	opts.name = "SkipChoices"
	v.add_child(opts)
	opts.add_child(_skip_choice_button("SkipChoiceHomeAway", "Skip the home and away",
			"%s played out. If you make the finals, you coach them." % rounds, "home_away"))
	opts.add_child(_skip_choice_button("SkipChoiceSeason", "Skip the season",
			"%s and the finals played out. Trades and the draft stay yours." % rounds, "season"))
	var cancel := UiKit.btn("Cancel", UiKit.NAME)
	cancel.name = "SkipChoiceCancel"
	cancel.custom_minimum_size = Vector2(0, 48)
	cancel.pressed.connect(_close_skip_confirm)
	footer.add_child(cancel)


## One answer on the skip choice: its name in bold, what it covers under it.
func _skip_choice_button(id: String, title: String, line: String, to: String) -> Control:
	var wrap := MarginContainer.new()
	wrap.name = id + "Wrap"
	wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var b := UiKit.btn("", UiKit.SECONDARY)
	b.name = id
	b.custom_minimum_size.y = 64
	wrap.add_child(b)
	var pad := MarginContainer.new()
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right"]:
		pad.add_theme_constant_override("margin_" + side, 14)
	for side in ["top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 10)
	wrap.add_child(pad)
	var col := UiKit.vbox(UiKit.Space.SLIM)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(col)
	var name_l := UiKit.lbl(title, UiKit.NAME, UiKit.TEXT, true)
	name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(name_l)
	var words := UiKit.lbl(line, UiKit.SECONDARY, UiKit.MUTED)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(words)
	b.pressed.connect(func() -> void: _open_skip_confirm(to))
	return wrap


## The survey before the skip (row 70, T5.Q20; director, 2026-11-07: "I do
## want the survey"): one question a step, each option with what it does for
## you and what it costs (SkipOrders), opened on the club's current answers;
## then the sheet that says what is left and asks. Back steps back a question.
var _skip_answers := {}
## The survey's current question.
var _skip_step := 0
## How far the skip goes: "season" or "home_away".
var _skip_to := "season"	# How far this skip goes: "season" or "home_away".


## The confirm sheet's lines: what is left, your answers, and where it
## stops. [node name, text, bold].
static func skip_lines(season: Season, year: int, answers: Dictionary, to := "season") -> Array:
	var home_away := to == "home_away"
	var left := "the rest of the finals"
	if not season.is_regular_done():
		var n := season.fixture.size() - season.round_index
		left = "%d round%s" % [n, "" if n == 1 else "s"]
		if not home_away:
			left += " and the finals"
	var qs := GameState.skip_questions(to)
	var out := [["SkipLeft", "The rest of the %d %s is played out without you: %s." % [
			year, "home and away season" if home_away else "season", left], true]]
	for q in qs:
		var k := str(q["key"])
		out.append(["SkipAnswer_" + k, "%s: %s" % [str(SkipOrders.SHORT[k]),
				SkipOrders.label(qs, k, str(answers.get(k, "")))], false])
	# Free agency from 2012 (EraRules); before it, the off-season has none.
	var yours := "re-signings, trades, free agency and the national draft stay yours" if EraRules.on("free_agency") \
			else "re-signings, trades and the national draft stay yours"
	var stop := "It stops after the last match of the season: %s. If the board sacks you, it stops there." % yours
	if home_away:
		stop = "It stops after the last home and away round: if you make the finals, you coach them. %s." % (yours.left(1).to_upper() + yours.substr(1))
	# A pick left unmade passes when the next round is played (MidseasonDraft, RookieList).
	if season.round_index < MidseasonDraft.DRAFT_AFTER or MidseasonDraft.waiting(GameState) or RookieList.waiting(GameState):
		stop += " Any rookie pick that comes up along the way is passed."
	if YearEvents.top_up_waiting(GameState):
		stop += " The top-up spots you have not filled stay empty."
	out.append(["SkipStop", stop, false])
	return out


## Opens the skip survey on the club's current answers, when there is something left to skip.
func _open_skip_confirm(to := "season") -> void:
	if not MatchSim.ENGINE_ON:   # no match engine (row 233): the note, nothing changed
		UiKit.no_match_engine(self)
		return
	var season: Season = GameState.season
	if season == null or season.is_season_over() or GameState.is_sacked():
		return
	if to == "home_away" and season.is_regular_done():
		return
	_skip_to = to
	_skip_answers = SkipOrders.defaults(GameState.club_plan)
	_skip_show(0)


## How wide the skip's sheets are: a question on a phone, a question on a wide screen with its
## answers side by side, and the last sheet, which asks.
const SKIP_W := [460.0, 1040.0, 560.0]


## Shows the survey at a step, or the confirm sheet after the last question.
func _skip_show(step: int) -> void:
	_close_skip_confirm()
	_skip_step = step
	var qs := GameState.skip_questions(_skip_to)
	var year := GameState.season_year
	var home_away := _skip_to == "home_away"
	var wide := not _narrow()
	var asks := step >= qs.size()
	var box := UiKit.modal_box(self, SKIP_W[2 if asks else (1 if wide else 0)], 0.0)
	_skip_confirm = box["overlay"]
	var v: VBoxContainer = box["body"]
	var back := UiKit.btn("Cancel" if step == 0 else "Back", UiKit.NAME)
	back.name = "SkipSeasonCancel" if step == 0 else "SkipBack"
	back.pressed.connect(_skip_back)
	if asks:
		_skip_confirm.name = "SkipSeasonConfirm"
		v.add_child(UiKit.sheet_title("Skip the rest of the home and away?" if home_away
				else "Skip to the end of the %d season?" % year))
		var lines := skip_lines(GameState.season, year, _skip_answers, _skip_to)
		# On a wide sheet the answers stand in a column of their own beside the questions.
		var asked_w := 0.0
		for line in lines:
			if wide and str(line[0]).begins_with("SkipAnswer_"):
				asked_w = maxf(asked_w, UiKit.FONT.get_string_size(str(line[1]).get_slice(": ", 0),
						HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(UiKit.BODY)).x)
		for line in lines:
			if str(line[0]).begins_with("SkipAnswer_"):
				v.add_child(_skip_call(str(line[0]), str(line[1]), ceilf(asked_w)))
				continue
			if str(line[0]) == "SkipStop":
				v.add_child(UiKit.spacer(UiKit.Space.TIGHT))
				v.add_child(_skip_points(str(line[1])))
				continue
			var l := UiKit.lbl(str(line[1]), UiKit.BODY, UiKit.TEXT, bool(line[2]))
			l.name = str(line[0])
			v.add_child(l)
			if bool(line[2]):
				v.add_child(UiKit.subhead("Your calls"))
		var go := UiKit.btn("Skip the home and away" if home_away else "Skip the season", UiKit.NAME, true)
		go.name = "SkipSeasonGo"
		go.pressed.connect(_on_skip_season)
		UiParts.foot(box["footer"], null, [back, go], wide)
		return
	_skip_confirm.name = "SkipSeasonSurvey"
	var q: Dictionary = qs[step]
	var key := str(q["key"])
	var at := UiKit.hbox(UiKit.Space.ROOM)
	var count := UiKit.line("Before you skip · %d of %d" % [step + 1, qs.size()], UiKit.SECONDARY, UiKit.TEXT)
	count.name = "SkipStepCount"
	at.add_child(count)
	at.add_child(_step_bars(step, qs.size()))
	v.add_child(at)
	var head := UiKit.sheet_title(str(q["title"]))
	head.name = "SkipQuestion"
	v.add_child(head)
	var lead := UiKit.lbl(str(q["lead"]), UiKit.BODY, UiKit.TEXT)
	lead.name = "SkipLead"
	v.add_child(lead)
	var options: Array = q["options"]
	var opts := _card_grid([], 1)
	opts.columns = clampi(options.size(), 1, 3) if wide else 1
	opts.name = "SkipOptions_" + key
	v.add_child(opts)
	for o in options:
		opts.add_child(_skip_option(key, o as Dictionary, opts))
	var next := UiKit.btn("Next", UiKit.NAME, true)
	next.name = "SkipNext"
	next.pressed.connect(func(): _skip_show(_skip_step + 1))
	UiParts.foot(box["footer"], null, [back, next], wide)


## Where the skip stops and what stays yours (`said`, a few sentences), a point for each.
func _skip_points(said: String) -> Control:
	var v := UiKit.vbox(UiKit.Space.TIGHT)
	v.name = "SkipStop"
	v.set_meta("plain", said)
	for one in said.trim_suffix(".").split(". "):
		v.add_child(UiParts.point(UiKit.lbl(one + ".", UiKit.BODY, UiKit.TEXT)))
	return v


## One of your calls read back before the skip: what was asked, and your answer in bold,
## beside it or, at the largest text on a phone, under it. `asked_w` is how wide the questions
## stand (0 on a phone, where the answer closes the line).
func _skip_call(node_name: String, said: String, asked_w := 0.0) -> Control:
	var under := UiParts.one_column()
	var row: BoxContainer = UiKit.vbox(0) if under else UiKit.hbox(UiKit.Space.PAD if asked_w == 0.0 else UiKit.Space.GUTTER)
	row.name = node_name
	row.set_meta("plain", said)
	var cut := said.find(": ")
	var asked := UiKit.lbl(said.left(cut), UiKit.BODY, UiKit.TEXT)
	if asked_w == 0.0:
		asked.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	asked.custom_minimum_size.x = asked_w
	row.add_child(asked)
	var answer := said.substr(cut + 2)
	row.add_child(UiKit.lbl(answer, UiKit.BODY, UiKit.TEXT, true) if under else UiKit.line(answer, UiKit.BODY, UiKit.TEXT, true))
	return row


## How far a run of questions has got: a short bar for each, lit up to the one asked now.
func _step_bars(at: int, of: int) -> Control:
	var row := UiKit.hbox(UiKit.Space.TIGHT)
	row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for i in of:
		var bar := ColorRect.new()
		bar.color = UiKit.label_ink() if i <= at else UiKit.LINE
		bar.custom_minimum_size = Vector2(26, 5)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(bar)
	return row


## One answer: its name, then what it does for you and what it costs; a tap
## chooses it (outlined and ticked) and moves nothing on.
func _skip_option(q: String, o: Dictionary, group: Control) -> Control:
	var key := str(o["key"])
	var wrap := MarginContainer.new()
	wrap.name = "SkipOptionWrap_%s_%s" % [q, key]
	wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var b := UiKit.btn("", UiKit.SECONDARY)
	b.name = "SkipOption_%s_%s" % [q, key]
	b.custom_minimum_size.y = 48
	b.set_meta("key", key)
	wrap.add_child(b)
	var pad := MarginContainer.new()
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right"]:
		pad.add_theme_constant_override("margin_" + side, UiKit.Space.PAD)
	for side in ["top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, UiKit.GAP)
	wrap.add_child(pad)
	var col := UiKit.vbox(UiKit.Space.SLIM)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(col)
	var name_l := UiKit.lbl(str(o["label"]), UiKit.NAME, UiKit.TEXT, true)
	name_l.name = "OptionName"
	col.add_child(name_l)
	for part in [["Gain", "gain", "Gain"], ["Cost", "cost", "Consequence"]]:
		var row := UiKit.hbox(UiKit.Space.CLOSE)
		row.name = "Option" + str(part[0])
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tag := UiKit.line(str(part[2]), UiKit.SECONDARY, UiKit.stake_ink(str(part[2])), true)
		tag.custom_minimum_size.x = UiKit.mark_w("Consequence")
		tag.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		var words := UiKit.lbl(str(o[part[1]]), UiKit.SECONDARY, UiKit.TEXT)
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for l in [tag, words]:
			(l as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(l)
		col.add_child(row)
	b.pressed.connect(func():
		_skip_answers[q] = key
		_skip_paint(group, q))
	UiKit.set_selected(b, str(_skip_answers.get(q, "")) == key)
	return wrap


## Marks the answer picked for question q.
func _skip_paint(group: Control, q: String) -> void:
	for n in group.find_children("SkipOption_*", "Button", true, false):
		UiKit.set_selected(n as Button, str((n as Button).get_meta("key", "")) == str(_skip_answers.get(q, "")))


## Back (the button or Android Back): the question before, or out from the first.
func _skip_back() -> void:
	if _skip_step <= 0:
		_close_skip_confirm()
	else:
		_skip_show(_skip_step - 1)


## Closes the skip sheet.
func _close_skip_confirm() -> void:
	if _skip_confirm != null and is_instance_valid(_skip_confirm):
		_skip_confirm.queue_free()
	_skip_confirm = null


## Under the round on the cover during a skip (director, 2026-11-10: "most
## players will assume the game has crashed ... a 'dont panic' message").
const SKIP_CALM := "This takes a minute. The game hasn't frozen."


## Plays the skip out under the loading cover with the answers given.
func _on_skip_season() -> void:
	var orders := _skip_answers.duplicate()
	_close_skip_confirm()
	var what := "home and away season" if _skip_to == "home_away" else "season"
	ScreenTransition.run("Playing out the %d %s..." % [GameState.season_year, what], _skip_season.bind(orders, _skip_to))


## Plays the skip a week at a time, a frame drawn between weeks with the round's line, then
## rebuilds and moves on to the week's ask.
func _skip_season(orders := {}, to := "season") -> void:
	# A week at a time, with a frame drawn between weeks: the set shot keeps
	# playing (in a browser too) and the line says which round is on, so a long
	# skip never looks frozen (director, 2026-11-10).
	var job := GameState.skip_begin(orders, to)
	while true:
		ScreenTransition.show_line("%s\n%s" % [GameState.skip_progress(), SKIP_CALM])
		await ScreenTransition.drawn()
		# A browser draws only between JavaScript tasks, so there the week's
		# matches run on threads under drawn frames; PC and Android keep the
		# ball moving through Season.wait_hook.
		var more := false
		if OS.has_feature("web"):
			more = await GameState.skip_step_async(job)
		else:
			more = GameState.skip_step(job)
		if not more:
			break
	GameState.skip_finish(job)
	_build()
	if not MatchSim.ENGINE_ON:   # no match engine (row 233)
		UiKit.no_match_engine(self)
		return
	# The last week's card and asks come up as after Sim the week.
	_show_week_ask()


## The week's milestones (Milestones.gd), always shown:
## a small card in the event-card style, or nothing. The note lines above
## keep their "plays his 100th" lines; the card leaves those out.
func _milestone_card() -> VBoxContainer:
	if not Milestones.shown():
		return null
	var items := Milestones.card_items(GameState)
	if items.is_empty():
		return null
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.name = "MilestoneCard"
	v.add_child(UiKit.section("Milestones this week"))
	for i in range(items.size()):
		var l := NameInk.label(str(items[i]["text"]), _league_names(), UiKit.BODY, UiKit.TEXT)
		l.name = "Milestone_%d" % i
		v.add_child(UiParts.point(l, UiKit.HEAD))
	return v


## The week's jobs (WeekChecklist): the big call's slot first, then the
## routine jobs, each one tap from its screen and ticked when done. null with
## no jobs (the season is over).
func _week_jobs_card() -> Control:
	var one_view := _one_view()
	# A season that is over has no week's list; seen in one view, what it still asks is told the
	# same way.
	var closing := one_view and GameState.season.is_season_over()
	var items := _still_asked() if closing else WeekChecklist.items(GameState)
	var call := WeekChecklist.big_call(GameState)
	# Seen in one view the offers to our coaches are one job: the big call when that is what it is,
	# else a row of its own.
	var offers := _offers_open() if one_view else []
	if items.is_empty() and call.is_empty() and offers.is_empty():
		return null
	var panel := UiKit.vbox(UiKit.Space.TIGHT)
	panel.name = "WeekJobs"
	var left := WeekChecklist.left(GameState) + (items.size() if closing else 0)
	var led := not offers.is_empty() and str(call.get("kind", "")) == "approach" and not bool(call.get("done", false))
	if not offers.is_empty() and not led:
		left += 1
	var head := UiKit.section("This week" if left == 0 else "Still to do" if closing else "This week  ·  %d to do" % left)
	head.name = "WeekJobsHead"
	panel.add_child(head)
	var v := UiKit.vbox(UiKit.Space.TIGHT)
	panel.add_child(v)
	# The big call's slot (WeekChecklist.big_call). Nothing shows without one.
	if not call.is_empty():
		var bc := _week_job_row(_offers_said(offers) if led else str(call.get("text", "")), bool(call.get("done", false)),
				str(call.get("route", "")), true, _open_offer_sheet.bind(offers[0]) if led else Callable())
		bc.name = "BigCall"
		v.add_child(bc)
	if not offers.is_empty() and not led:
		var about := _week_job_row(_offers_said(offers), false, "", false, _open_offer_sheet.bind(offers[0]))
		about.name = "WeekJob_approach"
		v.add_child(about)
	# Seen in one view, a full week's short jobs stand two to a row, so its poster keeps its size.
	var down := JOBS_DOWN if UiKit.text_scale <= 1.2 else JOBS_DOWN - 1
	var paired := one_view and items.size() + v.get_child_count() > down
	var pair: HBoxContainer = null
	for it in items:
		var row := _week_job_row(str(it["text"]), bool(it["done"]), str(it["route"]), false,
				_opens_here(str(it["key"])) if one_view else Callable(), _job_note(str(it["key"])) if one_view else "")
		row.name = "WeekJob_%s" % str(it["key"])
		if not paired or _job_note(str(it["key"])) != "" or not _half_a_row(str(it["text"])):
			v.add_child(row)
			continue
		if pair == null:
			pair = UiKit.hbox(UiKit.Space.TIGHT)
			v.add_child(pair)
			pair.add_child(row)
			continue
		pair.add_child(row)
		pair = null
	return panel


## What a season that is over still asks of the coach, as the week's jobs are ([{key, text, done,
## route}], WeekChecklist.items): a place on his staff to fill, and a hearing to decide.
func _still_asked() -> Array:
	var out := []
	if _job_note("coaching") != "":
		out.append({"key": "coaching", "text": WeekChecklist.coaching_words(GameState.staff_vacancies.size()), "done": false,
				"route": "staff"})
	if not GameState.pending_mro_challenges().is_empty():
		out.append({"key": "tribunal", "text": WeekChecklist.TRIBUNAL, "done": false, "route": ""})
	return out


## The least a row that opens something is tall in one view, where a mouse picks it. At the bigger
## texts its words set its height.
static func _row_least() -> float:
	return 44.0 if UiKit.text_scale <= 1.0 else 36.0


## The most jobs that stand one under the other in one view (one fewer at the largest text).
const JOBS_DOWN := 3
## What a job's row takes besides its words: the ring, the chevron and the air round them.
const JOB_FURNITURE := 84.0


## Whether a job's words stand whole on half a row of the week's column.
func _half_a_row(text: String) -> bool:
	var half := ((_content_width() - UiKit.Space.SPREAD) / (1.0 + RIGHT_SHARE) - UiKit.Space.TIGHT) / 2.0
	return UiKit.BOLD.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(UiKit.BODY)).x \
			+ UiKit.px(JOB_FURNITURE) <= half


## What a job opens over this page when that is where it is answered, or nothing: the hearing's
## sheet, or the first card still waiting.
func _opens_here(key: String) -> Callable:
	if key == "tribunal" and not GameState.pending_mro_challenges().is_empty():
		return _open_tribunal_sheet
	if key == "club" and (GameState.event_sheets or not _narrow()):
		for i in range(GameState.week_events.size()):
			if not bool((GameState.week_events[i] as Dictionary).get("resolved", false)):
				return _open_event_sheet.bind(i)
	return Callable()


## Why a job came up, under it: which coach left (the phone's own card says it, _staff_notice).
func _job_note(key: String) -> String:
	if key != "coaching":
		return ""
	return " ".join(GameState.staff_vacancies.map(func(vac): return str(vac.get("reason", ""))).filter(func(r): return r != ""))


## One job on its own row: a ring to fill, the job in bold, and a chevron to its
## screen; done, the ring is ticked in GOOD and the row drops back. The big call has
## your club's edge. A job answered on this page itself has no chevron and no face, unless it
## `opens` a sheet over it. `note`: why it came up, under it.
func _week_job_row(text: String, done: bool, route: String, big := false, opens := Callable(), note := "") -> Button:
	var b := UiParts.RowButton.new()
	var leads := route != "" or opens.is_valid()
	b.dress(UiKit.label_ink() if big and not done else Color.TRANSPARENT,
			UiKit.PANEL_ALT if leads and not done else Color(UiKit.PANEL, 0.6), UiKit.Space.ROOM)
	b.least = (44.0 if done else 48.0) if not _one_view() else _row_least()
	b.row.add_child(UiParts.Tick.new(done))
	# A long job (a big call names a player) takes a second line rather than losing
	# its end; the row grows to hold it.
	var t := UiKit.lbl(text, UiKit.NAME if big else UiKit.BODY, UiKit.MUTED if done else UiKit.TEXT, not done)
	t.name = "Text"
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if note == "" or done:
		b.row.add_child(t)
	else:
		var said := UiKit.vbox(0)
		said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		said.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		said.mouse_filter = Control.MOUSE_FILTER_IGNORE
		said.add_child(t)
		var why := UiKit.lbl(note, UiKit.SECONDARY, UiKit.TEXT)
		why.name = "Note"
		why.mouse_filter = Control.MOUSE_FILTER_IGNORE
		said.add_child(why)
		b.row.add_child(said)
	var mark := UiKit.line("Done" if done else "To do", UiKit.SECONDARY, UiKit.GOOD if done else UiKit.MUTED, true)
	mark.name = "Mark"
	mark.visible = done
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.row.add_child(mark)
	if leads and not done:
		b.row.add_child(UiKit.chevron())
	UiKit.feel(b, "soft")
	b.tooltip_text = text
	if opens.is_valid():
		b.pressed.connect(opens)
	elif route == WeekChecklist.PLAN_SHEET:
		# The fitness plan opens over the Hub, at its change step.
		b.pressed.connect(func(): SeasonPlanSheet.open(self, func(): _build()))
	elif route != "":
		# A call answered here (press, approach) reloads the Hub in place so the
		# conference reopens, without stacking the Hub twice.
		b.pressed.connect(func():
			if route == Router.current():
				Router.replace(route)
			else:
				Router.go(route))
	else:
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


## A live MRO sanction can be challenged once before the next round. Keep it
## on the weekly hub rather than hiding the decision in the result popup.
func _tribunal_card() -> Control:
	var panel := UiParts.ask_card("Tribunal")
	panel.name = "TribunalCard"
	_hearings(panel.get_node("Words") as VBoxContainer)
	return panel


## The same on a sheet over the page, from the week's jobs when the page is seen in one view.
func _open_tribunal_sheet() -> void:
	var box := UiKit.modal_box(self, 560.0)
	_ask_overlay = box["overlay"]
	_ask_overlay.name = "TribunalSheet"
	var v: VBoxContainer = box["body"]
	v.add_child(UiKit.club_heading(GameState.my_club, null, UiKit.SECONDARY, 18.0))
	v.add_child(UiKit.sheet_title("Tribunal"))
	_hearings(v)
	var later := UiKit.text_action("Later")
	later.name = "TribunalLater"
	later.pressed.connect(_close_ask)
	UiParts.foot(box["footer"], null, [later], true)


## Each hearing still to decide, into `v`: the player, his penalty, and what a challenge can win and
## cost.
func _hearings(v: VBoxContainer) -> void:
	for row in GameState.pending_mro_challenges():
		var id := str(row.get("id", ""))
		var p := GameState.list_player(id)
		var name := str(row.get("name", "")) if p.is_empty() else GameDB.player_display_name(p)
		var sanction := "MRO fine" if EraRules.on("match_review", GameState.season_year) else "Fine"
		if str(row.get("outcome", "")) == "suspension":
			sanction = "%d-match suspension" % int(row.get("weeks", 0))
		var appeal := str(row.get("stage", "tribunal")) == "appeal"
		var who := UiKit.vbox(UiKit.Space.SLIM)
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		v.add_child(EventCardView.beside_man(who, p, 48.0))
		var line := NameInk.label(name, _league_names(), UiKit.NAME, UiKit.TEXT, true)
		line.name = "TribunalLine"
		who.add_child(line)
		who.add_child(UiParts.fact_line([["Penalty", sanction],
				["Appeals Board case" if appeal else "Tribunal case", str(row.get("case", "Difficult"))],
				["Brownlow", "Ineligible"]], UiKit.BODY))
		var gate: Array = GameState.tribunal_gate(row)
		var b := UiParts.answer_button("Appeal to Appeals Board" if appeal else "Challenge at Tribunal")
		b.pressed.connect(func():
			var verdict: Dictionary = GameState.appeal_mro(id) if appeal else GameState.challenge_mro(id)
			_build.call_deferred()
			if bool(verdict.get("ok", false)):
				_show_tribunal_verdict(verdict))
		v.add_child(UiParts.answer_box(b, [Deal.stakes([[str(gate[0]), "TribunalGain"]], [[str(gate[1]), "TribunalCost"]])]))


## The hearing's verdict, over the hub the moment it is decided (director,
## 2026-11-10: "tribunal challenge results need a popup, too difficult to tell
## currently"): won or lost, the penalty before and now on a board, the odds we took
## it on at, and what it cost. Our club's colour and the player's name in it
## say whose player it is.
func _show_tribunal_verdict(verdict: Dictionary) -> void:
	if _ask_overlay != null and is_instance_valid(_ask_overlay):
		_ask_overlay.queue_free()
	var won := bool(verdict.get("success", false))
	var appeal := str(verdict.get("stage", "")) == "appeal"
	var fine := str(verdict.get("outcome", "")) == "fine"
	var box := UiKit.modal_box(self, 460.0, 0.0)
	_ask_overlay = box["overlay"]
	_ask_overlay.name = "TribunalVerdict"
	var v: VBoxContainer = box["body"]
	var where := UiKit.line("Appeals Board" if appeal else "Tribunal", UiKit.BODY, UiKit.TEXT)
	where.name = "VerdictHearing"
	v.add_child(UiKit.club_heading(str(verdict.get("club", GameState.my_club)), where, UiKit.NAME, 22.0))
	var said := UiKit.vbox(0)
	v.add_child(said)
	var head := UiKit.lbl("%s %s" % ["Appeal" if appeal else "Challenge", "won" if won else "lost"], UiKit.RATING,
			UiKit.GOOD if won else UiKit.BAD, true)
	head.name = "VerdictHead"
	said.add_child(head)
	if won:
		UiKit.land(head, 0.12)
	var who := NameInk.label(str(verdict.get("name", "")), _league_names(), UiKit.NAME, UiKit.TEXT, true)
	who.name = "VerdictPlayer"
	said.add_child(who)
	# The penalty, before and now, as the two figures the sheet is about.
	var weeks := int(verdict.get("weeks_before", 0))
	var before := "Fine" if fine else "%d match%s" % [weeks, "" if weeks == 1 else "es"]
	var board := PanelContainer.new()
	board.name = "VerdictPenalty"
	board.add_theme_stylebox_override("panel", UiKit.style(UiKit.INK, UiKit.Space.ROOM, 4, UiKit.INK))
	v.add_child(board)
	var pen := UiKit.hbox(UiKit.Space.COLUMN)
	board.add_child(pen)
	for col in [["Before", before, UiKit.TEXT, "VerdictBefore"],
			["Now", "Cleared" if won else before, UiKit.GOOD if won else UiKit.BAD, "VerdictAfter"]]:
		if pen.get_child_count() > 0:
			var turn := UiKit.figure("→", UiKit.SCORE, UiKit.MUTED)
			turn.size_flags_vertical = Control.SIZE_SHRINK_END
			pen.add_child(turn)
		var c := UiKit.vbox(0)
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.add_child(UiKit.line(str(col[0]), UiKit.SECONDARY, UiKit.MUTED, true))
		var f := UiKit.figure(str(col[1]), UiKit.SCORE, col[2])
		f.name = str(col[3])
		c.add_child(f)
		pen.add_child(c)
	var facts := []
	if won:
		facts.append(["VerdictBrownlow", "Brownlow: eligible again." if bool(verdict.get("brownlow_ok", false))
				else "Brownlow: still ineligible from an earlier sanction."])
	else:
		facts.append(["VerdictBrownlow", "Brownlow: ineligible this season."])
	facts.append(["VerdictOdds", "We went in at %d%% to win." % roundi(float(verdict.get("odds", 0.0)) * 100.0)])
	if not won:
		var next := float(verdict.get("next_odds", -1.0))
		if next >= 0.0:
			facts.append(["VerdictNext", "We can still appeal: %d%% to win." % roundi(next * 100.0)])
		elif appeal:
			facts.append(["VerdictNext", "The Appeals Board is final."])
		else:
			facts.append(["VerdictNext", "A fine can't go to the Appeals Board."])
	_points(v, facts)
	v.add_child(UiKit.subhead("What it cost"))
	_points(v, [["VerdictRisked", "Risked: %s." % str(verdict.get("risked", ""))],
			["VerdictPaid", "Paid: %s." % str(verdict.get("paid", ""))]])
	var ok := UiKit.btn("Done", UiKit.NAME, true)
	ok.name = "TribunalVerdictDone"
	ok.pressed.connect(_close_ask)
	UiParts.foot(box["footer"], null, [ok], not _narrow())


## A short list of facts, one point a line. `facts` is [[node name, words], ...].
func _points(v: VBoxContainer, facts: Array) -> void:
	var list := UiKit.vbox(UiKit.Space.TIGHT)
	v.add_child(list)
	for fact in facts:
		var l := UiKit.lbl(str(fact[1]), UiKit.BODY, UiKit.TEXT)
		l.name = str(fact[0])
		list.add_child(UiParts.point(l))


## Closes the question's sheet (_ask_overlay).
func _close_ask() -> void:
	if _ask_overlay != null and is_instance_valid(_ask_overlay):
		# It goes at the end of the frame: until then the sheet after it can't take its name.
		_ask_overlay.name = "ClosedSheet"
		_ask_overlay.queue_free()
	_ask_overlay = null


## The last results as painted squares, oldest first, then the form they add up to in
## a word: green when good, red when poor, muted when steady. The letters stay on the
## squares, so colour is never the only signal.
func _form_row(form: Dictionary) -> Control:
	# A flow: in a narrow column the word goes under the squares, whole.
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", UiKit.GAP)
	row.add_theme_constant_override("v_separation", UiKit.Space.SLIM)
	var last := str(form.get("last", ""))
	if last != "":
		var streak := UiParts.form_pills(last)
		streak.name = "FormStreak"
		row.add_child(streak)
	var head := UiKit.line(str(form["label"]) if last != "" else "No games yet", UiKit.SECONDARY,
			_form_colour(float(form["value"])) if last != "" else UiKit.MUTED, last != "")
	head.name = "FormLine"
	head.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(head)
	return row


## Good, bad or muted for a form value.
func _form_colour(f: float) -> Color:
	if f >= 0.25:
		return UiKit.GOOD
	if f <= -0.25:
		return UiKit.BAD
	return UiKit.MUTED


## How you take the match (director, 2026-10-18, P-14): Watch it or Skip
## straight to full time (Key moments cut, director 2026-11-08). The last one
## chosen comes up chosen; the main button takes the match that way and says
## so (_play_label).
func _match_way() -> Control:
	# The largest text in a small window has no room for the longer words.
	var short := UiKit.text_scale > 1.2 and not _narrow() and UiKit.view_width(self) < 900.0
	var ways := [["watch", "Watch" if short else "Watch the match"], ["skip", "Skip" if short else "Skip to full time"]]
	var pick := func(key: String) -> void:
		GameState.set_match_way(key)
		for b in find_children("PlayMatch", "Button", true, false):
			(b as Button).text = _play_label()
	if _narrow():
		return UiKit.choice_grid("MatchWay", ways, GameState.match_way(), 2, pick)
	# On a PC a switch at the poster's foot: as two cards they read as a second pair of the
	# buttons under them.
	var row := UiKit.segmented("MatchWay", ways, GameState.match_way(), pick)
	for b: Control in row.get_children():
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_stretch_ratio = 1.0
		b.custom_minimum_size.x = 1.0
		(b as Button).clip_text = true
	return row


## The main button's words: Skip chosen says what the match screen's own
## control says; Watch plays the match.
func _play_label() -> String:
	return "Skip to full time" if GameState.match_way() == "skip" else "Play match"


## The week's decision buttons: the primary action last, where the thumb is.
## In a match week the season-skip hold is on Sim the week, the bottom-right
## button in every layout; in a bye or a finals week without a match of our own,
## on the week's sim button here.
func _week_actions(season: Season) -> Control:
	var buttons: Array = []
	if season.is_season_over():
		var resume := GameState.draft != null and GameState.draft.intake_mode
		# A rival's letter is answered before the off-season opens: its two
		# buttons are the week's move until then.
		if not ClubMoves.letter_open(GameState):
			if not resume:
				buttons.append(_nav_button("Off-season" if UiParts.one_column() else "Trades & Contracts", func(): Router.go("offseason")))
			buttons.append(_nav_button("Resume national draft" if resume
					else ("National Draft" if UiParts.one_column() else "%d National Draft" % GameState.season_year), _on_intake_draft, true))
	elif _regular_bye(season):
		# A home-and-away bye: the season goes on, one round at a time.
		buttons.append(_nav_button("Team", func(): Router.go("selection")))
		var bye := _nav_button("Play " + season.round_name(season.round_index), _on_sim_round_pressed, true)
		bye.name = "SimByeRound"
		buttons.append(_with_bulk_skip(bye, season))
	elif _upcoming_match().is_empty() and GameState.my_finals_status() == "bye":
		# Still alive: sim only this week, never past your own final.
		buttons.append(_nav_button("Team", func(): Router.go("selection")))
		var off := _nav_button(_finals_play_label(), _on_sim_round_pressed, true)
		off.name = "SimFinalsWeekOff"
		buttons.append(_with_bulk_skip(off, season))
	elif _upcoming_match().is_empty():
		# Out of the finals, the league still plays them week by week: each
		# week's results come up before the next.
		var week := _nav_button(_finals_play_label(), _on_sim_round_pressed, true)
		week.name = "SimFinalsWeek"
		buttons.append(_with_bulk_skip(week, season))
	else:
		buttons.append(_nav_button("Pick the side", func(): Router.go("selection")))
		var play := _nav_button(_play_label(), _on_play_pressed, true)
		play.name = "PlayMatch"
		buttons.append(play)
	var row := UiKit.hbox(UiKit.GAP)
	row.name = "WeekActions"
	for b in buttons:
		row.add_child(b)
	return row


## In a window too narrow for the week's buttons side by side (a TV's), their words go on to a second
## line, all of them alike, rather than being cut short. `wide`: the room the row has.
func _keep_whole(row: Control, wide: float) -> void:
	var buttons := row.get_children().filter(func(c): return c is Button)
	var each := (wide - UiKit.GAP * (buttons.size() - 1)) / maxf(1.0, buttons.size())
	var whole := true
	for b: Button in buttons:
		var box := b.get_theme_stylebox("normal")
		var words := b.get_theme_font("font").get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size("font_size"))
		whole = whole and words.x + box.get_margin(SIDE_LEFT) + box.get_margin(SIDE_RIGHT) + 1.0 <= each
	if whole:
		return
	for b: Button in buttons:
		b.clip_text = false
		b.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


## Sim the week: the one quick sim, a single round. It sits at the bottom
## right on a phone and a PC alike, so it carries the season skips' hold.
func _sim_round_button() -> Button:
	var sim := _nav_button("Sim the week", _on_sim_round_pressed)
	sim.name = "SimRound"
	return _with_bulk_skip(sim, GameState.season)


## At rest on a phone the foot of the page never cuts a title (director, 2026-11-09, "peek with
## fade"): a card there shows its whole title line clear of the fade, or starts under the edge.
## Only the page as it opens is fitted: a player's own scroll is never moved. The page settles
## over its first frames, so it is fitted again whenever its height changes.
func _clear_titles(page: Control, sc: ScrollContainer) -> void:
	if is_instance_valid(sc) and is_instance_valid(page):
		sc.resized.connect(_fit_titles.bind(page, sc))
		_fit_titles(page, sc)


## Counts the fits, so only the latest one acts.
var _title_fits := 0


## Some frames after a layout: a card whose title the page's foot would cut goes under the edge.
func _fit_titles(page: Control, sc: ScrollContainer) -> void:
	_title_fits += 1
	var fit := _title_fits
	for wait in 3:
		# The hub can leave the tree during a wait (a screen change).
		if not is_inside_tree():
			return
		await get_tree().process_frame
		if fit != _title_fits or not is_instance_valid(page) or not is_instance_valid(sc) or not sc.is_inside_tree():
			return
		if wait == 0:
			for gap in page.find_children("EdgeGap", "", true, false):
				gap.get_parent().remove_child(gap)
				gap.free()
	_under_the_edge(page, sc.get_global_rect().end.y - float(sc.scroll_vertical))


## Puts a gap over the first card in `box` that the page's `edge` cuts through its title. True once
## the edge is dealt with. Columns are walked into, so the gap falls between two cards. The poster
## is a picture: its colours running under the fade say the week goes on.
func _under_the_edge(box: Control, edge: float) -> bool:
	var clear := edge - UiKit.SOFT_FOOT
	for c: Node in box.get_children():
		var card := c as Control
		if card == null or not card.visible or card is MatchPoster:
			continue
		var at := card.get_global_rect()
		if at.end.y <= clear:
			continue
		# A heading keeps to the card under it: both show, or both start under the edge.
		var head := box.get_child(card.get_index() - 1) as Control if card.get_index() > 0 else null
		var led := head != null and _is_heading(head)
		if at.position.y >= edge and not led:
			return true
		if card is VBoxContainer and not _is_heading(card):
			if _under_the_edge(card, edge):
				return true
			continue
		if _title_end(card) > clear or at.position.y >= edge:
			var first := head if led else card
			var gap := UiKit.spacer(maxf(0.0, ceilf(edge - first.get_global_rect().position.y) - float(box.get_theme_constant("separation"))))
			gap.name = "EdgeGap"
			box.add_child(gap)
			box.move_child(gap, first.get_index())
		return true
	return false


## True for a section's heading, alone or with something at its right.
func _is_heading(c: Control) -> bool:
	return c is UiKit.SectionLabel or (c is VBoxContainer and c.get_child_count() > 0 and c.get_child(0) is UiKit.SectionRule)


## Where a card's first line of words ends; a card without any never needs moving.
func _title_end(card: Control) -> float:
	if card is Label:
		return card.get_global_rect().end.y
	for n in card.find_children("*", "Control", true, false):
		if (n is Label or n is RichTextLabel) and (n as Control).is_visible_in_tree():
			return (n as Control).get_global_rect().end.y
	return 0.0


## Everything else, one quiet row pinned under the page.
func _footer(season: Season, with_sim := true) -> Control:
	var buttons: Array = []
	if season.is_season_over():
		buttons.append(_nav_button("Season review", func(): Router.go("season_review")))
		buttons.append(_nav_button("Training", func(): Router.go("training")))
		buttons.append(_coaching_button())
		buttons.append(_circle_button())
		buttons.append(_nav_button("Main menu", func(): Router.to_main_menu()))
	else:
		buttons.append(_nav_button("Training", func(): Router.go("training")))
		buttons.append(_nav_button("My list", func(): Router.go("list")))
		buttons.append(_coaching_button())
		buttons.append(_circle_button())
		if with_sim and not _upcoming_match().is_empty():
			buttons.append(_sim_round_button())
	# Four across a 360 px phone: tighter type and padding there, so no
	# label is cut short.
	var tight := _content_width() < 380.0 and buttons.size() >= 4
	var row := UiKit.hbox(UiKit.Space.TIGHT if tight else UiKit.Space.CLOSE)
	row.name = "HubFooter"
	for b in buttons:
		UiKit.set_font_size(b, UiKit.FINE if tight else UiKit.BODY)
		b.custom_minimum_size = Vector2(0, 44)
		if tight:
			for state in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
				var sb: StyleBox = b.get_theme_stylebox(state)
				if sb != null:
					sb = sb.duplicate()
					sb.content_margin_left = UiKit.Space.TIGHT
					sb.content_margin_right = UiKit.Space.TIGHT
					b.add_theme_stylebox_override(state, sb)
		# Each button is at least as wide as its own label, so the row's spare
		# width is shared out beyond that and none is cut short ("Sim the we...").
		var sb_n: StyleBox = b.get_theme_stylebox("normal")
		var pad := sb_n.get_margin(SIDE_LEFT) + sb_n.get_margin(SIDE_RIGHT) if sb_n != null else 16.0
		var font: Font = b.get_theme_font("font")
		var fs: int = b.get_theme_font_size("font_size")
		b.custom_minimum_size.x = ceilf(font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + pad) + 1.0
		row.add_child(b)
	if _narrow():
		_foot_in_two(row, UiKit.view_width(self) - 24.0)
	return UiKit.nav_bar(row)


## The foot's words on two lines where a phone's larger text leaves no room for five side by side:
## each button then asks only for the wider of its two lines.
func _foot_in_two(row: HBoxContainer, wide: float) -> void:
	var need := -float(row.get_theme_constant("separation"))
	for b: Button in row.get_children():
		need += b.custom_minimum_size.x + row.get_theme_constant("separation")
	if need <= wide:
		return
	for b: Button in row.get_children():
		var font := b.get_theme_font("font")
		var fs := b.get_theme_font_size("font_size")
		var whole := font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var words := b.text.split(" ")
		var least := whole
		for i in range(1, words.size()):
			least = minf(least, maxf(font.get_string_size(" ".join(words.slice(0, i)), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x,
					font.get_string_size(" ".join(words.slice(i)), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x))
		b.custom_minimum_size.x -= whole - ceilf(least) - 1.0
		b.clip_text = false
		b.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		b.autowrap_mode = TextServer.AUTOWRAP_WORD


## A coach has left your staff (retired, or taken a job elsewhere): say who
## and where, and lead to the appointment. Until the job is filled it waits
## here, not only as a badge on the Coaching tab.
func _staff_notice() -> Control:
	var reasons := []
	for vac in GameState.staff_vacancies:
		if str(vac.get("reason", "")) != "":
			reasons.append(str(vac["reason"]))
	if reasons.is_empty():
		return null
	var card := UiParts.ask_card("A job to fill" if reasons.size() == 1 else "Jobs to fill")
	card.name = "StaffNotice"
	var v := card.get_node("Words") as VBoxContainer
	for r in reasons:
		v.add_child(UiParts.point(UiKit.lbl(r, UiKit.BODY, UiKit.TEXT)))
	var go := UiKit.btn("Appoint a replacement" if reasons.size() == 1 else "Appoint replacements", UiKit.NAME)
	go.name = "StaffNoticeGo"
	go.custom_minimum_size = Vector2(0, 48)
	go.pressed.connect(func(): Router.go("staff"))
	v.add_child(go)
	return card


## Rival clubs after your coaches (found when the home-and-away season
## ends): who, for what job, and your answer - the senior assistant's job, a
## request to stay, or your blessing. Answered ones stay as a line until the
## off-season settles them.
func _approach_cards() -> Control:
	if GameState.coach_approaches.is_empty():
		return null
	var v := UiKit.vbox(UiKit.Space.PAD)
	v.name = "CoachApproaches"
	for i in range(GameState.coach_approaches.size()):
		var a: Dictionary = GameState.coach_approaches[i]
		if str(a.get("choice", "")) != "":
			v.add_child(UiParts.point(UiKit.lbl(str(a["text"]), UiKit.BODY, UiKit.TEXT)))
			continue
		var box := UiParts.ask_card(_offer_title(a), str(a["club"]))
		box.name = "Approach_%d" % i
		var card := box.get_node("Words") as VBoxContainer
		for part in _offer_facts(i) + _offer_answers(i, _build):
			card.add_child(part)
		v.add_child(box)
	return v


## "Hawthorn want Sam Mitchell".
func _offer_title(a: Dictionary) -> String:
	var c: Dictionary = GameState.coaches.get(str(a["cid"]), {})
	return "%s want %s" % [GameDB.club_name(str(a["club"])), CoachMarket._name(c) if not c.is_empty() else "Our coach"]


## Offer `i` in facts: his job with us, the one he is offered and what it pays.
func _offer_facts(i: int) -> Array[Control]:
	var a: Dictionary = GameState.coach_approaches[i]
	var c: Dictionary = GameState.coaches.get(str(a["cid"]), {})
	var why := UiKit.lbl(Coaches.said("Our %s. They have offered him the %s job.", c) % [
			CoachMarket._job_word(str(a["from_job"])), CoachMarket._job_word(str(a["job"]))], UiKit.BODY, UiKit.TEXT)
	# What they pay him, and what paying over his ask does to his weighing.
	var ask := ClubMoney.coach_ask(c, str(a["job"]))
	var over := float(a.get("over", 0.0))
	var year := GameState.season_year + 1
	var pay := UiKit.lbl("They offer %s a season." % ClubMoney.text(ClubMoney.offer(ask, over), year) if over <= 0.0
			else Coaches.said("They offer %s a season, %d%% over his ask. That takes %d points off staying.", c) % [
			ClubMoney.text(ClubMoney.offer(ask, over), year), int(round(over * 100.0)),
			ClubMoney.over_ask_points(over)], UiKit.BODY, UiKit.TEXT)
	pay.name = "Approach_%d_wage" % i
	return [why, pay]


## Each answer to offer `i`: what it gives, what it costs, and how he weighs it (he stays at 50 or
## more; no roll). None is marked the better one. `after` runs once he has his answer.
func _offer_answers(i: int, after: Callable) -> Array[Control]:
	var a: Dictionary = GameState.coach_approaches[i]
	var c: Dictionary = GameState.coaches.get(str(a["cid"]), {})
	var job_word := CoachMarket._job_word(str(a["from_job"]))
	var year := GameState.season_year + 1
	var by := GameState.season_year + CoachMarket.PROMISE_SEASONS
	var out: Array[Control] = []
	if GameState.approach_promote_block(i) == "":
		out.append(_approach_option(i, "promote", "Senior assistant now",
				Coaches.said("The job is his next season on %s a season. He's on %s now. His %s job opens for you to fill.", c) % [
					ClubMoney.text(ClubMoney.coach_ask(c, "SA"), year), ClubMoney.text(int(c.get("wage", 0)), year), job_word], after))
	elif not Coaches.staff(GameState.coaches, GameState.my_club).has("SA") and str(a["from_job"]) != "SA" \
			and not Coaches.OFFICE_JOBS.has(str(a["from_job"])):
		var cannot := UiKit.lbl(GameState.approach_promote_block(i), UiKit.BODY, UiKit.TEXT, true)
		cannot.name = "Approach_%d_short" % i
		out.append(cannot)
	if GameState.approach_promise_block(i) == "":
		out.append(_approach_option(i, "promise", "Promise the job",
				Coaches.said("Senior assistant by %d. Give the job to anyone else or miss the date, and every later offer to him weighs %d less.", c) % [
					by, int(round(CoachMarket.BROKEN_TRUST * 100.0))], after))
	out.append(_approach_option(i, "stay", Coaches.said("Ask him to stay", c), "Nothing promised, nothing owed.", after))
	out.append(_approach_option(i, "go", Coaches.said("Let him go", c), Coaches.said("He leaves after the season and his %s job opens.", c) % job_word, after))
	return out


## The offers to our coaches still to answer, by their place in GameState.coach_approaches.
func _offers_open() -> Array:
	return range(GameState.coach_approaches.size()).filter(
			func(i): return str((GameState.coach_approaches[i] as Dictionary).get("choice", "")) == "")


## Those offers as one job of the week.
func _offers_said(open: Array) -> String:
	if open.size() > 1:
		return "Answer %d approaches for our coaches" % open.size()
	var a: Dictionary = GameState.coach_approaches[open[0]]
	return "Answer %s's approach for our %s" % [GameDB.club_name(str(a["club"])), CoachMarket._job_word(str(a["from_job"]))]


## What came of the offers already answered, or null.
func _offers_settled() -> Control:
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.name = "CoachApproaches"
	v.add_child(UiKit.section("Our coaches"))
	for a: Dictionary in GameState.coach_approaches:
		if str(a.get("choice", "")) != "":
			v.add_child(UiParts.point(UiKit.lbl(str(a["text"]), UiKit.BODY, UiKit.TEXT)))
	if v.get_child_count() > 1:
		return v
	v.free()
	return null


## Offer `i` on a sheet over the page: who wants him and what they pay, then the answers two to a
## row. Answered, the sheet says what came of it and leads to the next offer still open.
func _open_offer_sheet(i: int) -> void:
	_close_ask()
	var a: Dictionary = GameState.coach_approaches[i]
	var box := UiKit.modal_box(self, 760.0)
	_ask_overlay = box["overlay"]
	_ask_overlay.name = "OfferSheet"
	var v: VBoxContainer = box["body"]
	var many := GameState.coach_approaches.size()
	v.add_child(UiKit.club_heading(str(a["club"]), UiKit.line("Offer %d of %d" % [i + 1, many], UiKit.SECONDARY, UiKit.TEXT)
			if many > 1 else null, UiKit.SECONDARY, 18.0))
	v.add_child(UiKit.sheet_title(_offer_title(a)))
	for part in _offer_facts(i):
		v.add_child(part)
	if str(a.get("choice", "")) == "":
		var pair: HBoxContainer = null
		for part in _offer_answers(i, func(): _open_offer_sheet(i)):
			if not part is PanelContainer:
				v.add_child(part)
				continue
			if pair == null or pair.get_child_count() == 2:
				pair = UiKit.hbox(UiKit.GAP)
				v.add_child(pair)
			pair.add_child(part)
		var later := UiKit.btn("Later", UiKit.NAME)
		later.name = "OfferLater"
		later.pressed.connect(_close_ask)
		UiParts.foot(box["footer"], null, [later], true)
		return
	var said := UiParts.point(UiKit.lbl(str(a["text"]), UiKit.NAME, UiKit.TEXT, true))
	said.name = "OfferSettled"
	v.add_child(said)
	_build()
	var open := _offers_open()
	var done := UiKit.btn("Done", UiKit.NAME, open.is_empty())
	done.name = "OfferDone"
	done.pressed.connect(_close_ask)
	var buttons := [done]
	if not open.is_empty():
		var next := UiKit.btn("Next offer", UiKit.NAME, true)
		next.name = "OfferNext"
		next.pressed.connect(_open_offer_sheet.bind(open[0]))
		buttons.append(next)
	UiParts.foot(box["footer"], null, buttons, true)


## A rival board's letter after a strong season (T5.r23): who they are, where
## they finished, why the job is open, their list, their board's goal and the
## risk, then his answer. Facts only; neither button is the suggested one.
## Answered, one line says where he stands until the season rolls on.
func _letter_card() -> Control:
	var l := ClubMoves.letter(GameState)
	if l.is_empty() or not GameState.season.is_season_over():
		return null
	var code := str(l["code"])
	var mine := GameDB.club_name(GameState.my_club)
	var answer := str(l.get("answer", ""))
	if answer != "":
		var v := UiKit.vbox(UiKit.Space.TIGHT)
		v.name = "RivalLetter"
		var old := GameDB.club_name(str(l["from"]))
		# Who took the job he left, with both clubs named (ClubMoves.successor_line).
		var after := str(l.get("after", ""))
		if after == "":
			after = ("%s have appointed %s to replace you." % [old, str(l["successor"])]) if str(l.get("successor", "")) != "" \
					else "%s have yet to name your replacement." % old
		var done := "You are %s's senior coach now: their contracts, trades and draft are yours this off-season. %s" % [
				str(l["name"]), after] if answer == "taken" \
				else "You turned %s down. You stay at %s." % [str(l["name"]), mine]
		# A club yet to play: signed, he takes over at its first National Draft.
		if answer == "taken" and int(l.get("joins", 0)) > 0 and GameState.my_club == str(l["from"]):
			done = "You have signed with %s and take over at the %d National Draft. Until then %s's contracts and trades are yours." % [
					str(l["name"]), int(l["year"]), old]
		var dl := UiKit.lbl(done, UiKit.BODY, UiKit.TEXT)
		dl.name = "RivalLetterAnswered"
		v.add_child(UiParts.point(dl))
		return v
	var card := UiParts.ask_card("A letter from %s" % str(l["name"]), code)
	card.name = "RivalLetter"
	var v := card.get_node("Words") as VBoxContainer
	# Whose letter it is, painted large in their colour: it stands for the card's own title.
	(card.find_child("AskTitle", true, false).get_parent() as Control).visible = false
	v.add_child(_letter_head(l))
	_letter_words(v, l)
	var row: BoxContainer = UiKit.vbox(UiKit.GAP) if UiParts.one_column() else UiKit.hbox(UiKit.GAP)
	for b in _letter_answers(l):
		row.add_child(b)
	v.add_child(row)
	return card


## The same letter as a line that opens its sheet, for a page seen in one view; answered, where he
## stands. Null without one.
func _letter_line() -> Control:
	var l := ClubMoves.letter(GameState)
	if l.is_empty() or not GameState.season.is_season_over() or str(l.get("answer", "")) != "":
		return _letter_card()
	var edge := UiKit.club_ink(str(l["code"]), UiKit.PANEL_ALT)
	var line := _ask_line("LetterLine", "A letter from %s" % str(l["name"]), edge, _open_letter_sheet)
	if not _settled:
		UiKit.attention(line)
	return line


## The letter on a sheet over the page, with his two answers at its foot.
func _open_letter_sheet() -> void:
	_close_ask()
	var l := ClubMoves.letter(GameState)
	var box := UiKit.modal_box(self, 640.0)
	_ask_overlay = box["overlay"]
	_ask_overlay.name = "LetterSheet"
	var v: VBoxContainer = box["body"]
	v.add_child(_letter_head(l))
	_letter_words(v, l)
	var later := UiKit.text_action("Later")
	later.name = "LetterLater"
	later.pressed.connect(_close_ask)
	var answers := _letter_answers(l)
	for b in answers:
		b.pressed.connect(_close_ask)
	UiParts.foot(box["footer"], null, [later] + answers, true)


## The top of a rival's letter: the job on offer, on a board in that club's colour.
func _letter_head(l: Dictionary) -> Control:
	var head := UiParts.moment(str(l["code"]), "Senior job", ["A letter from %s" % str(l["name"])])
	head.name = "RivalLetterHead"
	return head


## What the letter says, into `v`: the offer, their list, their board's goal and the risk.
func _letter_words(v: VBoxContainer, l: Dictionary) -> void:
	var mine := GameDB.club_name(GameState.my_club)
	var start := "You would start now, with their contracts, trades and draft."
	if int(l.get("joins", 0)) > 0:
		start = "You would take over at the %d National Draft and make their picks. This off-season's contracts and trades stay yours at %s." % [
				int(l["year"]), mine]
	v.add_child(UiKit.lbl("%s, their president, offers you the senior job." % str(l["president"]), UiKit.BODY, UiKit.TEXT, true))
	var offer := UiKit.lbl(start, UiKit.BODY, UiKit.TEXT)
	offer.name = "RivalLetterStart"
	v.add_child(offer)
	_job_facts(v, l, "Their board's goal")
	v.add_child(UiKit.spacer(UiKit.Space.HAIR))
	var risk_head := UiKit.subhead("The risk")
	risk_head.name = "RivalLetterRisk"
	v.add_child(risk_head)
	for line in ClubMoves.letter_risk(GameState):
		v.add_child(UiParts.point(UiKit.lbl(line, UiKit.BODY, UiKit.TEXT), UiKit.BAD))


## His two answers to the letter. Neither is the suggested one.
func _letter_answers(l: Dictionary) -> Array[Button]:
	var code := str(l["code"])
	# His answer opens the off-season (12 s on the hub, bug bash 2026-11-25):
	# the cover and its line go up first (director, batch F).
	var stay := _nav_button("Stay put", func():
		ScreenTransition.run(_offseason_line(), func():
			if ClubMoves.decline_letter(GameState):
				_build()))
	stay.name = "RivalLetterStay"
	var take := _nav_button("Take the job", func():
		_move_clubs(code, func(): return ClubMoves.accept_letter(GameState)))
	take.name = "RivalLetterTake"
	return [UiKit.edged(stay), UiKit.edged(take)]


## He takes a job (`sign` makes the move). Either way the off-season opens, so
## the cover goes up first (director, 2026-11-25, batch F). A club yet to play
## is his from its first National Draft, which opens at once: the club he
## leaves plays out its off-season under its own staff
## (GameState.offseason_without_you, row 189), and the draft screen follows.
func _move_clubs(code: String, sign: Callable) -> void:
	var joining := ClubMoves.is_joining(GameState, code)
	ScreenTransition.run(_offseason_line(), func():
		if bool(sign.call()) and joining and GameState.club_yet_to_play():
			Router.go("draft")
			return
		_build())


## The cover's line while the off-season opens.
func _offseason_line() -> String:
	return "Playing out the %d off-season..." % int(GameState.season_year)


## One answer to an approach: the button, then what it gives and costs and
## how he weighs it. `after` runs once he has it.
func _approach_option(i: int, choice: String, text: String, what: String, after: Callable) -> Control:
	var b := UiParts.answer_button(text)
	b.name = "Approach_%d_%s" % [i, choice]
	b.pressed.connect(func():
		GameState.answer_approach(i, choice)
		after.call())
	var says := []
	var c: Dictionary = GameState.coaches.get(str(GameState.coach_approaches[i]["cid"]), {})
	if choice != "go":
		# How he weighs it as a bar, with the mark he has to reach to stay.
		var w := GameState.approach_weight(i, choice)
		var weighs := UiKit.vbox(UiKit.Space.TIGHT)
		var bar := int(CoachMarket.STAY_BAR * 100.0)
		var odds := UiKit.lbl(Coaches.said("He weighs it %d out of 100: %s", c) % [w, "stays" if w >= bar else "goes"],
				UiKit.BODY, UiKit.TEXT, true)
		odds.name = "Approach_%d_%s_weight" % [i, choice]
		weighs.add_child(odds)
		weighs.add_child(UiKit.meter(w / 100.0, UiKit.label_ink(), 8.0, CoachMarket.STAY_BAR))
		weighs.add_child(UiKit.lbl(Coaches.said("The mark is %d. Under it, he leaves.", c) % bar, UiKit.SECONDARY, UiKit.TEXT))
		says.append(weighs)
	says.append(UiKit.lbl(what, UiKit.BODY, UiKit.TEXT))
	return UiParts.answer_box(b, says)


## Coaching: staff, how we play, form, the list and the board. An open job
## on your staff shows on the tab until it is filled.
func _coaching_button() -> Button:
	var jobs := GameState.staff_vacancies.size()
	var b := _nav_button("Coaching" if jobs == 0 else "Coaching · %d" % jobs, func(): Router.go("coaching"))
	b.name = "HubCoaching"
	return b


## The Inner Circle: the Council, the groups and the players' ambitions on one screen (the
## director's pick, 8 Dec 2026: its own button here, one tap).
func _circle_button() -> Button:
	var b := _nav_button("Inner Circle", func(): Router.go("inner_circle"))
	b.name = "HubInnerCircle"
	return b


## A full-width 48 px button.
func _nav_button(text: String, cb: Callable, primary := false) -> Button:
	var b := UiKit.btn(text, UiKit.NAME, primary)
	b.custom_minimum_size = Vector2(0, 48)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.pressed.connect(cb)
	return b


## Each kind of finals week as the hub says it: [button, heading, cover line].
## Keyed by the week's name in the season's own finals system (SeasonRules),
## so a past year plays its real series (no wildcard round before 2026).
const FINALS_WORDS := {
	"Wildcard Round": ["Play the wildcard", "Wildcard Round", "Playing the wildcard round..."],
	"Qualifying and Elimination Finals": ["Play the finals", "Qualifying & Elimination", "Playing the first week of the finals..."],
	"Qualifying Finals": ["Play the finals", "Qualifying Finals", "Playing the qualifying finals..."],
	"Semi Finals": ["Play the semi-finals", "Semi Finals", "Playing the semi-finals..."],
	"Preliminary Finals": ["Play the preliminary finals", "Preliminary Finals", "Playing the preliminary finals..."],
	"Preliminary Final": ["Play the preliminary final", "Preliminary Final", "Playing the preliminary final..."],
	"Grand Final": ["Play the Grand Final", "Grand Final", "Playing the Grand Final..."],
}


## This finals week's words (FINALS_WORDS): a week replaying a drawn final
## is named for the final it replays.
static func finals_words(season: Season) -> Array:
	var w := int(season.finals.get("week", 1))
	var name := SeasonRules.week_name(season.finals_format(), w)
	if not (season.finals.get("replay", []) as Array).is_empty():
		var ms := season.finals_week_matches()
		var label := str((ms[0] as Dictionary).get("label", "Replay")) if not ms.is_empty() else "Replay"
		return ["Play the replay", label, "Playing the replay..."]
	return FINALS_WORDS.get(name, ["Play the finals", name if name != "" else "Finals", "Playing the finals..."])


## The play button's words for this finals week: short enough for half a phone's
## width beside Team ("Play Wildcard Round" ran off the edge at 390).
func _finals_play_label() -> String:
	return str(finals_words(GameState.season)[0])


## The heading for this finals week.
func _finals_label() -> String:
	return str(finals_words(GameState.season)[1])


## A home-and-away round your club sits out: an odd club count (expansion)
## rotates a bye. Not the end of your season - that is only once the
## home-and-away rounds are done.
func _regular_bye(season: Season) -> bool:
	return season != null and not season.is_season_over() \
			and not season.is_regular_done() and _upcoming_match().is_empty()


## While the hub sits idle, paint what the banner scene will need on its first frame
## (the crowd), so Play match doesn't freeze for it. Looks the same; nothing is drawn.
func _warm_pre_match() -> void:
	await get_tree().create_timer(1.2).timeout
	if not is_inside_tree() or not GameState.vignettes_on():
		return
	var m := _upcoming_match()
	if m.is_empty():
		return
	var mine := GameState.my_club
	PreMatchVignette.warm(mine, str(m["away"]) if str(m["home"]) == mine else str(m["home"]))


## Where a match of ours is played, under its poster: "Away · Marvel Stadium". Who leads and where
## follows (the director's PC playtest, 2026-10-07: "Marvel Stadium / at Essendon" read as if
## Essendon were the ground), then this week's forecast when it is known (ARD-M4-016): a fact
## beside the ground, not advice.
func _where(m: Dictionary) -> String:
	var ground := str(m.get("venue", ""))
	if ground == "":
		ground = str(GameDB.club(str(m["home"])).get("ground", ""))
	ground = GameDB.ground_shown(ground)
	var said := "%s · %s" % ["Home" if m["home"] == GameState.my_club else "Away", ground]
	# Gather Round: neither club is at home; the round's name stands in.
	if str(m.get("label", "")).ends_with(GatherRound.NAME):
		said = "%s · %s" % [GatherRound.NAME, ground]
	var wx := str(m.get("weather", ""))
	return said if wx == "" else said + " · " + Weather.label(wx)


## Our first match after this round of the home and away season, or {} when there is none left.
func _next_match() -> Dictionary:
	var season: Season = GameState.season
	if season.is_regular_done():
		return {}
	for r in range(season.round_index + 1, season.fixture.size()):
		for m in season.fixture[r]:
			if m["home"] == GameState.my_club or m["away"] == GameState.my_club:
				var next := {"home": m["home"], "away": m["away"], "label": season.round_label(r)}
				if r == season.gather_round():
					next["venue"] = season.round_venue(r, str(m["home"]), str(m["away"]))
				return next
	return {}


## How many lines of the two clubs' standing the next match's poster keeps in a week off.
const NEXT_ROWS := 3


## A week without a match of ours, seen in one view: in the home and away season the next one we
## play, as the week's poster would show it; in September the finals played while we watch. Null
## when neither is known.
func _week_without_us(season: Season) -> Control:
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.name = "WithoutUs"
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(UiKit.spacer(UiKit.Space.TIGHT))
	var next := _next_match()
	if not next.is_empty():
		var opp := str(next["away"] if next["home"] == GameState.my_club else next["home"])
		v.add_child(UiKit.section_row("Next match", str(next["label"])))
		v.add_child(MatchPoster.new().setup(GameState.my_club, opp, next["home"] == GameState.my_club,
				_where(next), false, false, _board_rows(opp).slice(0, NEXT_ROWS)))
		_said_on_poster = true
		return v
	# A season that is over has no week of finals to show (its finals may keep nothing but that).
	var played := [] if season.is_season_over() else season.finals_week_matches().filter(
			func(m): return m["home"] != "" and m["away"] != "")
	if played.is_empty():
		v.free()
		return null
	v.add_child(UiKit.section_row("This week's finals", ""))
	var rows := UiParts.FitRows.new(UiKit.Space.CLOSE)
	rows.name = "WeekFinals"
	v.add_child(rows)
	for m in played:
		var ground := GameDB.ground_shown(season.finals_venue(m))
		rows.add_child(FinalsBracket.board(str(m["label"]) + ("  ·  " + ground if ground != "" else ""),
				{"home": m["home"], "away": m["away"], "res": {}}, FinalsBracket.Look.LINE, true))
	return v


## The match you are about to play, or {} if you have none coming up
## (missed the finals, or already eliminated). Unified across the home and
## away season and the finals so the hub card and the buttons can share it.
func _upcoming_match() -> Dictionary:
	return MatchKickoff.upcoming_match()


## The ladder table, eight rows. The limit is not used.
func _ladder_grid(_limit: int) -> Control:
	return UiKit.ladder_table(GameState.season.ladder_sorted(), GameState.my_club,
			_content_width() - 24.0, 8, false, GameState.season.finalists())


# ---------------------------------------------------------------------------
# Round control
# ---------------------------------------------------------------------------
## Play match: the match preview first, its own step before the setup (director,
## 2026-11-07: "It deserves its own place in the pre game flow"); its Continue
## starts the match. Skip to full time has no setup to read for, so it starts here.
func _on_play_pressed() -> void:
	if not MatchSim.ENGINE_ON:   # no match engine (row 233)
		UiKit.no_match_engine(self)
		return
	if MatchKickoff.busy or _upcoming_match().is_empty() or GameState.match_way() == "skip":
		_on_play_match()
		return
	Router.go("preview")


## Start the match now (MatchKickoff): the pre-match scene, then the match-day setup.
func _on_play_match() -> void:
	if not await MatchKickoff.start(get_tree()):
		_on_sim_round()


## Every button that sims the week comes here. "Ask before simming" asks only
## when the sim would play a match you could have played yourself: your
## home-and-away round or your final (row 102). A bye, a finals week off, a
## finals week you are out of and the off-season sim nothing of yours, so they
## go straight ahead. The pre-season's Sim to Round 1 (PreSeasonScene) asks
## too, because it plays the practice match, and follows the same setting.
## Settings turns the question back on after Don't ask again.
func _sim_asks_first() -> bool:
	return GameState.confirm_sim_round() and not _upcoming_match().is_empty()


## Sim the week: a card your orders say to ask about opens first; else the confirm, or the sim.
func _on_sim_round_pressed() -> void:
	if not MatchSim.ENGINE_ON:   # no match engine (row 233): the note, nothing changed
		UiKit.no_match_engine(self)
		return
	# Your standing orders say ask you (P-66): the week waits for the card.
	var stops := GameState.sim_week_stops()
	if not stops.is_empty():
		_close_event_sheet_quiet()
		_open_event_sheet(int(stops[0]), "Sim the week waits for this card: your standing orders say ask you.")
		return
	var m := _upcoming_match()
	if not _sim_asks_first():
		_on_sim_round()
		return
	var box := UiKit.modal_box(self, 420.0, 0.0)
	_sim_confirm = box["overlay"]
	_sim_confirm.name = "SimConfirm"
	var v: VBoxContainer = box["body"]
	v.add_child(UiKit.heading("Sim %s?" % str(m["label"]), UiKit.H1))
	var why := UiKit.lbl("Our match is played out without you.", UiKit.BODY, UiKit.TEXT)
	why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(why)
	# What the assistant does while you are away, and the way to change it (P-66).
	for line in SimOrdersSheet.summary():
		var ol := UiKit.lbl(str(line), UiKit.SMALL, UiKit.MUTED)
		ol.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(ol)
	var orders := UiKit.text_action("When I sim the week ›", UiKit.BODY)
	orders.name = "SimConfirmOrders"
	orders.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	orders.pressed.connect(func():
		_close_sim_confirm()
		SimOrdersSheet.open(self))
	v.add_child(orders)
	var go := UiKit.btn("Sim the week", UiKit.NAME, true)
	go.name = "SimConfirmGo"
	go.custom_minimum_size = Vector2(0, 48)
	go.pressed.connect(func():
		_close_sim_confirm()
		_on_sim_round())
	box["footer"].add_child(go)
	var cancel := UiKit.btn("Cancel", UiKit.NAME)
	cancel.name = "SimConfirmCancel"
	cancel.custom_minimum_size = Vector2(0, 44)
	cancel.pressed.connect(_close_sim_confirm)
	box["footer"].add_child(cancel)
	var never := UiKit.btn("Don't ask again", UiKit.NAME)
	never.name = "SimConfirmNever"
	never.custom_minimum_size = Vector2(0, 44)
	never.pressed.connect(func():
		GameState.set_confirm_sim_round(false)
		_close_sim_confirm()
		_on_sim_round())
	box["footer"].add_child(never)


## Closes the Sim the week confirm.
func _close_sim_confirm() -> void:
	if _sim_confirm != null and is_instance_valid(_sim_confirm):
		_sim_confirm.queue_free()
	_sim_confirm = null


## Sims the week under the loading cover.
func _on_sim_round() -> void:
	# The week's sim takes seconds on a phone: the cover and its line are on
	# screen first, and a second tap meanwhile is ignored (ScreenTransition).
	ScreenTransition.run(_sim_line(), _sim_week)


## Sims the week, rebuilds and shows what came of it.
func _sim_week() -> void:
	if OS.has_feature("web"):
		await GameState.sim_week_async()
		await get_tree().process_frame   # the save and this rebuild, a frame apart
	else:
		GameState.sim_week()
	_build()
	_after_sim()


## The simmed week's results; a simmed Grand Final opens its ceremony first.
func _after_sim() -> void:
	if GameState.last_phase == "no_engine":
		UiKit.no_match_engine(self)
		return
	if GameState.last_results.is_empty():
		_show_week_ask()
		return
	# A simmed Grand Final still lands on the ceremony (design bible 161),
	# before the week's results: the Norm Smith on the dais first, with the
	# siren, then the cup (awards season spec 4.6).
	var flag := {}
	var gf := {}
	for r in GameState.last_results:
		if flag.is_empty():
			flag = PremiershipCeremony.facts(r)
			gf = r
	if not flag.is_empty():
		var cup := func(siren: bool) -> void:
			_ceremony = PremiershipCeremony.open(self, flag, {"siren": siren})
			_ceremony.done.connect(func() -> void:
				_ceremony = null
				_show_results(GameState.last_results), CONNECT_ONE_SHOT)
		_norm = NormSmithBeat.open(self, gf, true)
		if _norm == null:
			cup.call(true)
			return
		_norm.next.connect(func() -> void:
			var was := _norm
			_norm = null
			cup.call(false)
			NormSmithBeat.hand_over(was, _ceremony), CONNECT_ONE_SHOT)
		return
	_show_results(GameState.last_results)


## What the cover says while the week is simmed.
func _sim_line() -> String:
	var season: Season = GameState.season
	if season == null or season.is_season_over():
		return "Sim the week..."
	if not season.is_regular_done():
		return "Playing %s..." % season.round_label(season.round_index)
	return str(finals_words(season)[2])


## Router back hook: close the results popup before leaving the hub.
## The finals series, the first week to the Grand Final (FinalsBracket).
func _show_finals() -> void:
	if _finals_overlay != null and is_instance_valid(_finals_overlay):
		return
	var box := UiKit.modal_box(self, 1100.0, 0.0)
	_finals_overlay = box["overlay"]
	_finals_overlay.name = "FinalsSheet"
	var v: VBoxContainer = box["body"]
	v.add_child(UiKit.heading("Finals series", UiKit.TITLE))
	v.add_child(FinalsBracket.new().setup(GameState.season, GameState.my_club))
	var done := UiKit.btn("Done", UiKit.NAME)
	done.name = "FinalsDone"
	done.pressed.connect(_close_finals)
	(box["footer"] as VBoxContainer).add_child(done)
	# The flag is decided: streamers in the premiers' colours, once per opening.
	var f: Dictionary = GameState.season.finals
	if bool(f.get("done", false)):
		PremiershipStreamers.play_over(_finals_overlay, str(f.get("premier", "")), done)


## Closes the finals bracket.
func _close_finals() -> void:
	if _finals_overlay != null and is_instance_valid(_finals_overlay):
		_finals_overlay.queue_free()
	_finals_overlay = null


## Android Back: finishes the ceremony or closes the top sheet; false when nothing is open.
func handle_back() -> bool:
	if MatchKickoff.busy:
		return true     # the side is on its way out
	if _norm != null and is_instance_valid(_norm):
		_norm.go_on()              # Back leaves the Norm Smith, as Continue does
		return true
	if _ceremony != null and is_instance_valid(_ceremony):
		_ceremony.finish_now()     # Back leaves the ceremony, as Continue does
		return true
	if FirstVisitIntro.close_open(self):
		return true
	if HallNight.back(self):
		return true
	if TrainingReportSheet.close_top(self):
		return true
	var plan_sheet := get_node_or_null("SeasonPlanSheet")
	if plan_sheet != null and is_instance_valid(plan_sheet) and not plan_sheet.is_queued_for_deletion():
		plan_sheet.queue_free()
		_build()
		return true
	if _finals_overlay != null and is_instance_valid(_finals_overlay):
		_close_finals()
		return true
	if _skip_confirm != null and is_instance_valid(_skip_confirm):
		_skip_back()
		return true
	if _onboarding_overlay != null and is_instance_valid(_onboarding_overlay):
		_close_weekly_loop_intro()
		return true
	if _settings != null and is_instance_valid(_settings):
		_settings.queue_free()
		_settings = null
		return true
	if _sim_confirm != null and is_instance_valid(_sim_confirm):
		_close_sim_confirm()
		return true
	if _ask_overlay != null and is_instance_valid(_ask_overlay):
		_close_ask()
		return true
	if _rule_overlay != null and is_instance_valid(_rule_overlay):
		_close_rule()
		return true
	# Back on a new card is Later: it stays first on the hub.
	if _event_overlay != null and is_instance_valid(_event_overlay):
		_close_event_sheet()
		return true
	if _news_overlay != null and is_instance_valid(_news_overlay):
		_news_overlay.queue_free()
		_news_overlay = null
		return true
	if _results_overlay != null and is_instance_valid(_results_overlay):
		_results_overlay.queue_free()
		_results_overlay = null
		# Back is Continue here: the new card and the week's asks come next. A
		# press conference is its own screen, so Back stays on the hub and it waits.
		_build()
		if not GameState.media_conference_pending():
			_show_week_ask()
		return true
	if _talk_overlay != null and is_instance_valid(_talk_overlay):
		_close_backing_talk()
		return true
	if _midseason_overlay != null and is_instance_valid(_midseason_overlay):
		_close_midseason(true)
		return true
	if RookieDraftSheet.close_open(self):
		return true
	if TopUpSheet.close_open(self):
		return true
	if DraftSpotsSheet.close_open(self):
		return true
	# Back on the off-season wrap is its Start button, as Back is Continue on
	# the results: the wrap has nothing behind it but the new season.
	if _wrap_overlay != null and is_instance_valid(_wrap_overlay):
		_begin_from_wrap()
		return true
	# Back skips the press conference, as its Skip button does (natural
	# Android Back); an overlay opened over it closes first.
	if _media_overlay != null and is_instance_valid(_media_overlay) and _media_overlay is PressScene:
		return (_media_overlay as PressScene).handle_back()
	return false



## The sit-down when a run you promised ends (Backing.talk): who he is, what he did with
## it and how he took it, reported. Nothing to decide; Done closes it.
func _show_backing_talk() -> void:
	if not GameState.backing_talk_pending():
		return
	if _talk_overlay != null and is_instance_valid(_talk_overlay):
		return
	var t: Dictionary = GameState.backing_talk
	var box := UiKit.modal_box(self, 520.0, 0.0)
	_talk_overlay = box["overlay"]
	_talk_overlay.name = "BackingTalk"
	var v: VBoxContainer = box["body"]
	var p := GameState.list_player(str(t.get("player_id", "")))
	var title := UiKit.sheet_title(str(t.get("title", "")))
	v.add_child(EventCardView.beside_man(title, p))
	if not p.is_empty():
		var him := UiParts.player_row(p, GameState.my_club, "%s · %d years old" % [Roles.label(p), int(p.get("age", 0))])
		him.name = "BackingTalkPlayer"
		him.pressed.connect(func(): PlayerSheet.open(self, p))
		v.add_child(him)
	var lines: Array = t.get("lines", [])
	for i in range(lines.size()):
		# What he did first and bold, when there is a line for it; then how he took it.
		var l := UiKit.lbl(str(lines[i]), UiKit.BODY, UiKit.TEXT, i == 0 and lines.size() > 1)
		l.name = "BackingTalkLine_%d" % i
		v.add_child(l)
	var ok := UiKit.btn("Done", UiKit.NAME, true)
	ok.name = "BackingTalkDone"
	ok.pressed.connect(_close_backing_talk)
	UiParts.foot(box["footer"], null, [ok], not _narrow())


## Under-18 carnival week (row 54): three who starred, by position and
## state, no grades. Words only; Done closes it for the season.
func _show_carnival() -> void:
	if _midseason_overlay != null and is_instance_valid(_midseason_overlay):
		return
	var box := UiKit.modal_box(self, 520.0, 0.0)
	_midseason_overlay = box["overlay"]
	_midseason_overlay.name = "CarnivalWeek"
	var v: VBoxContainer = box["body"]
	v.add_child(UiKit.sheet_title("Under-18 championships"))
	v.add_child(UiKit.lbl("Three from this year's draft class who starred at the carnival:", UiKit.BODY, UiKit.TEXT))
	var lines := MidseasonDraft.carnival_lines(GameState)
	for i in range(lines.size()):
		var said := str(lines[i])
		var man := UiKit.card(Color.TRANSPARENT, UiKit.Space.ROOM)
		man.name = "CarnivalLine_%d" % i
		man.set_meta("plain", said)
		var col := UiKit.vbox(0)
		man.add_child(col)
		var cut := said.find(": ")
		col.add_child(UiKit.lbl(said.left(cut), UiKit.NAME, UiKit.TEXT, true))
		var what := said.substr(cut + 2).trim_suffix(".").replace(", ", " · ")
		col.add_child(UiKit.lbl(what.left(1).to_upper() + what.substr(1), UiKit.BODY, UiKit.TEXT))
		v.add_child(man)
	var ok := UiKit.btn("Done", UiKit.NAME, true)
	ok.name = "CarnivalDone"
	ok.pressed.connect(_close_midseason.bind(true))
	UiParts.foot(box["footer"], null, [ok], not _narrow())


## Mid-season rookie draft, your turn: the best eight left (DraftParts.men_left), each with
## Pick, and Pass. Sim the week passes an unmade pick.
func _show_midseason_pick() -> void:
	if _midseason_overlay != null and is_instance_valid(_midseason_overlay):
		return
	var box := UiKit.modal_box(self, Parts.men_width(self), 0.0)
	_midseason_overlay = box["overlay"]
	_midseason_overlay.name = "MidseasonDraft"
	var v: VBoxContainer = box["body"]
	Parts.men_head(v, "Mid-season rookie draft", "Our pick. Whoever we take signs a rookie deal to the end of next season.")
	Parts.men_left(v, MidseasonDraft.pool(GameState), "Pick", "MidseasonPick_", _midseason_choose)
	var pass_btn := UiKit.btn("Pass", UiKit.NAME)
	pass_btn.name = "MidseasonPass"
	pass_btn.pressed.connect(_midseason_choose.bind(""))
	UiParts.foot(box["footer"], UiKit.lbl("Sim the week without picking and we pass.", UiKit.BODY, UiKit.TEXT), [pass_btn],
			ScreenLayout.roomy(UiKit.view_width(self), UiKit.view_height(self)))


## Makes the pick (or passes), saves and closes the sheet.
func _midseason_choose(player_id: String) -> void:
	MidseasonDraft.choose(GameState, player_id)
	GameState.autosave()
	_close_midseason(false)


## Closing the carnival marks it seen; closing the draft sheet with Back
## leaves the pick open (Sim the week passes it).
func _close_midseason(_back: bool) -> void:
	if _midseason_overlay != null and is_instance_valid(_midseason_overlay):
		if _midseason_overlay.name == "CarnivalWeek":
			MidseasonDraft.close_carnival(GameState)
		_midseason_overlay.queue_free()
	_midseason_overlay = null
	_after_ask()


## Ends the backing talk, closes it and moves on.
func _close_backing_talk() -> void:
	GameState.close_backing_talk()
	if _talk_overlay != null and is_instance_valid(_talk_overlay):
		_talk_overlay.queue_free()
	_talk_overlay = null
	_after_ask()


## The press conference is its own full screen (ruling 3.52; director
## 2026-11-06, Q4): the hub hands over to PressScene, which shows the result in
## the room and comes back here. A hub built by hand (not the running scene)
## lays the same screen over itself.
func _show_media_conference() -> void:
	if not GameState.media_conference_pending():
		return
	if _media_overlay != null and is_instance_valid(_media_overlay):
		return
	if is_inside_tree() and get_tree().current_scene == self:
		_media_overlay = self
		Router.go.call_deferred("press")
		return
	var press := PressScene.embed(self)
	_media_overlay = press
	press.closed.connect(func():
		_media_overlay = null
		_build())

## How wide the round's results sheet is: on a phone, and on a wide screen.
const RESULTS_W := [560.0, 1080.0]
## How wide your own match is beside the rest of the round on a wide screen.
const MY_RESULT_W := 392.0


## The round's results: your match first and biggest, then the rest of the round, under it
## on a phone and beside it on a wide screen.
func _show_results(results: Array) -> void:
	if _results_overlay != null and is_instance_valid(_results_overlay):
		_results_overlay.queue_free()

	var wide := not _narrow()
	var res: Dictionary = GameState.last_match
	var played := not res.is_empty() and GameState.is_my_match(res)
	# Our match when it is only a score in the round (no full time to go back to).
	var score := {}
	for r in results:
		if not played and GameState.is_my_match(r):
			score = r
	var ours := played or not score.is_empty()
	var others := results.filter(func(r): return not GameState.is_my_match(r))
	var max_w: float = RESULTS_W[1 if wide else 0]
	var box := UiKit.modal_box(self, max_w)
	var overlay: Control = box["overlay"]
	overlay.name = "RoundResults"
	_results_overlay = overlay
	var v: VBoxContainer = box["body"]
	# The words' width: the sheet's, less its own sides and a phone's scroll bar.
	var room := minf(max_w, UiKit.view_width(self) - UiKit.Space.GUTTER) - UiKit.Space.BROAD - (0.0 if wide else SCROLL_LANE)
	var mine: VBoxContainer = v
	var rest: VBoxContainer = v
	if wide and ours and not others.is_empty():
		var cols := UiKit.hbox(UiKit.Space.GUTTER)
		v.add_child(cols)
		mine = UiKit.vbox(UiKit.GAP)
		mine.custom_minimum_size.x = MY_RESULT_W
		cols.add_child(mine)
		rest = UiKit.vbox(UiKit.GAP)
		rest.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cols.add_child(rest)
		room -= MY_RESULT_W + UiKit.Space.GUTTER
	var foot: Array = []
	if played:
		_my_result(mine, res)
		var review := UiKit.btn("Review match", UiKit.NAME)
		review.name = "ReviewMatch"
		review.pressed.connect(_review_match)
		foot.append(review)
	elif ours:
		_my_scoreboard(mine, score)
	else:
		v.add_child(UiKit.sheet_title(GameState.last_label))
	var outlook := GameState.finals_outcome_line(res)
	if outlook != "":
		mine.add_child(UiKit.lbl(outlook, UiKit.BODY, UiKit.EMPH, true))
	if GameState.season.is_season_over():
		var flag := UiKit.hbox(UiKit.GAP)
		flag.add_child(UiKit.club_marker(GameState.premier(), 30.0))
		flag.add_child(UiKit.fit_line(PackedStringArray(["Premiers: %s" % GameDB.club_name(GameState.premier())]),
				UiKit.NAME, UiKit.TEXT, true))
		mine.add_child(flag)
	var medal := {}
	for r in results:
		if medal.is_empty():
			medal = GameState.norm_smith_for(r)
	if not medal.is_empty():
		var ml := UiKit.lbl(str(medal["text"]), UiKit.BODY, UiKit.TEXT, true)
		ml.name = "NormSmithMedal"
		ml.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		mine.add_child(ml)
	if not others.is_empty():
		if ours:
			rest.add_child(UiKit.subhead("Other results"))
		rest.add_child(_results_list(others, room))

	var ok := UiKit.btn("Continue", UiKit.NAME, true)
	ok.name = "ResultsContinue"
	ok.pressed.connect(func():
		overlay.queue_free()
		_results_overlay = null
		_build()
		_show_week_ask())
	foot.append(ok)
	UiParts.foot(box["footer"], null, foot, wide)


## Our match at the head of the round: how it went, large on a dark board with our guernsey, then
## both clubs' scores.
func _my_scoreboard(v: VBoxContainer, res: Dictionary) -> void:
	var s: Array = res["score"]
	var me := 0 if str(res["home"]) == GameState.my_club else 1
	var margin := absi(int(s[0]) - int(s[1]))
	var won := int(s[me]) > int(s[1 - me])
	var drew := int(s[0]) == int(s[1])
	var band := UiParts.moment(GameState.my_club, "Draw" if drew else ("Won by %d" if won else "Lost by %d") % margin,
			[GameState.last_label], false, "MyResult")
	v.add_child(band)
	var verdict := band.find_child("MomentWords", true, false) as Label
	verdict.name = "MyVerdict"
	verdict.add_theme_color_override("font_color", UiKit.TEXT if drew else UiKit.margin_colour(won))
	# A win lands by scale alone (all text is solid from frame 0, the
	# scores are true at once); a loss and a draw are only shown, sober.
	if won and not drew:
		UiKit.land(verdict, 0.12)
	var board := PanelContainer.new()
	board.name = "MyBoard"
	board.add_theme_stylebox_override("panel", UiKit.style(UiKit.INK, UiKit.Space.ROOM, 4, UiKit.INK))
	v.add_child(board)
	var rows := UiKit.vbox(UiKit.GAP)
	board.add_child(rows)
	for side in [0, 1]:
		var code := str(res["home"] if side == 0 else res["away"])
		var lost_side := not drew and int(s[side]) < int(s[1 - side])
		var row := UiKit.hbox(UiKit.Space.ROOM)
		row.name = "MyScore_%d" % side
		row.add_child(UiKit.club_marker(code, 40.0))
		row.add_child(UiKit.fit_line(PackedStringArray([GameDB.club_name(code), GameDB.club_short(code)]), UiKit.NAME,
				UiKit.MUTED if lost_side else UiKit.club_name_colour(UiKit.club_ink(code, UiKit.INK)), not lost_side))
		row.add_child(UiKit.figure(UiKit.scoreline(int(res["goals"][side]), int(res["behinds"][side])),
				UiKit.SCORE, UiKit.MUTED if lost_side else UiKit.TEXT))
		rows.add_child(row)


## Your match in the round popup: its scoreboard (_my_scoreboard), what turned it, your best
## player, who is hurt or suspended, and what it did to the ladder.
func _my_result(v: VBoxContainer, res: Dictionary) -> void:
	_my_scoreboard(v, res)
	var me := 0 if str(res["home"]) == GameState.my_club else 1
	# FL-006: editorial flavour, only when the match's facts support it - quiet
	# text under the facts, never coloured like a result.
	var line := Headlines.for_match(res, me)
	var turned := ComebackTelling.turn_line(res, me)
	# The turn sentence says the comeback or the lost lead in full, so the headline that states
	# the same ("From 29 points down at quarter time.", "Led by 37 at half-time.") is dropped.
	if turned != "" and (line.begins_with("From ") or line.begins_with("Led by ")):
		line = ""
	if line != "":
		var hl := UiKit.lbl(line, UiKit.BODY, UiKit.TEXT, true)
		hl.name = "MyHeadline"
		hl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(hl)
	# The quarter that turned a comeback win or a lost lead, and who did it.
	if turned != "":
		var tl := UiKit.lbl(turned, UiKit.BODY, UiKit.TEXT)
		tl.name = "MyTurn"
		tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(tl)
	var best := MatchNotes.standouts(res, me, 1)
	if not best.is_empty():
		v.add_child(UiKit.subhead("Best for %s" % GameDB.club_short(GameState.my_club)))
		v.add_child(_my_best(best[0]))
	# Then the week's facts, each under its own word.
	var hurt := GameState.my_new_injuries()
	if not hurt.is_empty():
		v.add_child(_result_fact("Injured", "\n".join(hurt), "MyInjured", UiKit.BAD))
	# One line per sitting, the first headed "Medical panel:". A cleared player
	# is good news: body ink; a career ended is the injury red.
	var panel := GameState.my_medical_rows()
	for i in range(panel.size()):
		var ok := bool(panel[i]["cleared"])
		var md := UiKit.lbl(("Medical panel: " if i == 0 else "") + str(panel[i]["text"]),
				UiKit.SMALL, UiKit.TEXT if ok else UiKit.BAD, not ok)
		md.name = "MyMedical_%d" % i
		md.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(md)
	var mro := GameState.my_mro_lines()
	if not mro.is_empty():
		v.add_child(_result_fact("MRO" if EraRules.on("match_review", GameState.season_year) else "Tribunal",
				"\n".join(mro), "MyMRO", UiKit.BAD))
	if GameState.last_phase == "regular":
		var moved := GameState.ladder_move_line(GameState.last_pos_before)
		if moved != "":
			v.add_child(_result_fact("Ladder", moved.trim_suffix(" on the ladder."), "LadderMove"))
		var nxt := GameState.next_fixture_line()
		if nxt != "":
			v.add_child(_result_fact("Next", nxt.trim_prefix("Next: ").trim_suffix("."), "NextFixture"))


## Your best player on the day (one of MatchNotes.standouts): his row with what he did and
## his rating for the match. It opens his profile.
func _my_best(best: Dictionary) -> Control:
	var p := GameState.list_player(str(best["id"]))
	if p.is_empty():
		var gone := UiKit.lbl("%s: %s" % [str(best["name"]), str(best["line"])], UiKit.SECONDARY, UiKit.TEXT)
		gone.name = "MyBest"
		return gone
	var b := UiParts.player_row(p, GameState.my_club, str(best["line"]).replace(", ", " · "))
	b.name = "MyBest"
	b.row.add_child(UiKit.plate(MatchNotes.rating_text(float(best["rating"])), "Rating"))
	b.pressed.connect(func(): PlayerSheet.open(self, p))
	return b


## One fact of the round about your club: the word it goes under in bold (in `ink`), then
## what it is, one thing a line.
func _result_fact(word: String, words: String, node_name: String, ink := UiKit.HEAD) -> Control:
	var h := UiKit.hbox(UiKit.GAP)
	var lead := UiKit.line(word, UiKit.SECONDARY, ink, true)
	lead.custom_minimum_size.x = float(UiKit.px(58))
	lead.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(lead)
	var l := UiKit.lbl(words, UiKit.SECONDARY, UiKit.TEXT)
	l.name = node_name
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	return h


## Open your last match at full time: the same summary and stats as after
## watching it. Nothing is played or applied again.
func _review_match() -> void:
	if GameState.last_match.is_empty():
		return
	if _results_overlay != null and is_instance_valid(_results_overlay):
		_results_overlay.queue_free()
		_results_overlay = null
	GameState.review_requested = true
	Router.go("match")


## The rest of the round (director, 2026-11-07: "really hard to read and know which game
## they belong to"). Each game is a card of its own holding its two clubs; the winner's
## name and score in full ink, the loser's muted, a draw both alike. Your game comes
## first, edged in your club's colour. As many cards go side by side as `room` takes, with
## the clubs' names where they fit and their codes where they don't.
func _results_list(results: Array, room: float) -> Control:
	var ordered: Array = []
	for res in results:
		if GameState.is_my_match(res):
			ordered.append(res)
	for res in results:
		if not GameState.is_my_match(res):
			ordered.append(res)
	var widest := [0.0, 0.0, 0.0]
	for res in ordered:
		for side in [0, 1]:
			var code := str(res["home"] if side == 0 else res["away"])
			var said := [code, GameDB.club_short(code), UiKit.scoreline(int(res["goals"][side]), int(res["behinds"][side]))]
			for i in 3:
				widest[i] = maxf(widest[i], UiKit.BOLD.get_string_size(said[i], HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(UiKit.BODY)).x)
	# A card is its sides, the guernsey, the club, the score and the air between them.
	var around: float = 2.0 * UiKit.Space.CLOSE + 22.0 + 2.0 * UiKit.Space.CLOSE + widest[2]
	var by_code := int((room + UiKit.GAP) / (around + widest[0] + UiKit.GAP))
	var by_name := int((room + UiKit.GAP) / (around + widest[1] + UiKit.GAP))
	var named := by_name >= 2 or by_code < 2 and by_name >= 1
	var grid := GridContainer.new()
	grid.name = "ResultsList"
	grid.columns = clampi(by_name if named else by_code, 1, 3)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", UiKit.GAP)
	grid.add_theme_constant_override("v_separation", UiKit.GAP)
	for i in range(ordered.size()):
		var res: Dictionary = ordered[i]
		var mine: bool = GameState.is_my_match(res)
		var s: Array = res["score"]
		var drew: bool = int(s[0]) == int(s[1])
		var game := PanelContainer.new()
		game.name = "ResultGame_%d" % i
		game.set_meta("mine", mine)
		game.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		game.add_theme_stylebox_override("panel", UiKit.card_box(UiKit.club_ink(GameState.my_club) if mine else Color.TRANSPARENT,
				UiKit.Space.CLOSE))
		var sides := UiKit.vbox(UiKit.Space.SLIM)
		sides.name = "Sides"
		game.add_child(sides)
		for side in [0, 1]:
			var code := str(res["home"] if side == 0 else res["away"])
			var role := "draw" if drew else ("win" if int(s[side]) > int(s[1 - side]) else "lose")
			sides.add_child(_result_side(code, int(res["goals"][side]), int(res["behinds"][side]), role, named))
		if mine:
			var me := 0 if str(res["home"]) == GameState.my_club else 1
			var won: bool = int(s[me]) > int(s[1 - me])
			var tag := UiKit.line("Draw" if drew else ("Won" if won else "Lost"), UiKit.SECONDARY,
					UiKit.MUTED if drew else UiKit.margin_colour(won), true)
			tag.name = "Verdict"
			sides.add_child(tag)
		grid.add_child(game)
	return grid


## One club's line of a result: guernsey, club (its short name when `named`, else its
## code) and score. `role` is win, lose or draw: the winner in full ink and bold, the
## loser muted, a draw both in full ink and neither bold.
func _result_side(code: String, goals: int, behinds: int, role: String, named: bool) -> Control:
	var ink := UiKit.MUTED if role == "lose" else UiKit.TEXT
	var h := UiKit.hbox(UiKit.Space.CLOSE)
	h.name = "ResultRow_%s" % code
	h.set_meta("result", role)
	h.add_child(UiKit.club_marker(code))
	var who := UiKit.line(GameDB.club_short(code) if named else code, UiKit.BODY, ink, role == "win")
	who.name = "Code"
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(who)
	var score := UiKit.line(UiKit.scoreline(goals, behinds), UiKit.BODY, ink, role == "win")
	score.name = "Score"
	score.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(score)
	return h


## The draft button: when a pick of yours has no senior list spot, the sheet
## says so first (DraftSpotsSheet); otherwise the draft starts.
func _on_intake_draft() -> void:
	if GameState.is_sacked():
		_build()
		return
	if DraftSpotsSheet.needed():
		# One sheet at a time: a new card's sheet steps aside (it stays on the hub).
		_close_event_sheet_quiet()
		DraftSpotsSheet.open(self, _start_intake_draft)
		return
	_start_intake_draft()


## Rolls the season over under the cover: the intake draft, or the new season when there is none.
func _start_intake_draft() -> void:
	# The rollover takes a couple of seconds on a phone: the cover and its
	# line go up first. The draft screen, when there is one, joins the cover.
	ScreenTransition.run("Starting the new season...", func():
		# The draft screen opens next: a rival's bid on our son before our
		# first pick waits for our answer there (row 214 part C).
		Draft.ask_bids = true
		if GameState.begin_intake_draft():
			Router.go("draft")
			return
		Draft.ask_bids = false
		if GameState.start_next_season():
			_build())
