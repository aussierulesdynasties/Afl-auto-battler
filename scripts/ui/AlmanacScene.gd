extends Control
## The club almanac (plan step 1c; Almanac.gd): the coach's career, one page per season, as a
## line of years, newest first. A year says at a glance where you finished, what you won and
## lost, how the finals went, the premiers and your best and fairest; a tap opens its page in
## place: the story of the season, its awards, records and farewells. The years are
## the seasons' posters (SeasonPosterWall), and each opens with its page beside it; a build with no
## footballers to draw them has the line of years. With the years stand your
## own record under the flags you won, every club's records and your club's legends: beside them
## on a wide screen, behind tabs on a phone. Until a first season is written the page is a
## cabinet waiting to be filled. Read-only: everything here was written at a season's end from
## what the sim really did.

## From this width the page stands in two columns; the page's widest, and the side column's.
const WIDE := 900.0
const PAGE_W := 1190.0
const SIDE_W := 400.0
## The clear lane a page's scroll bar takes.
const BAR := 20.0
## From this width (at the standard text size) a season's row has everything on one line.
const ROW_WIDE := 680.0
## How tall a flag stands over your record: two or fewer, and more than that.
const FLAG_TALL := [96.0, 64.0]
## The width of the picture before a row of a season's page.
const PICTURE := 36.0
## The league's records in the order GameState.history_record_lines tells them: the key each is
## kept under, what it is, and who and how under it.
const LEAGUE_RECORDS := [["highest_score", "Highest score", "{club} v {opp}"], ["biggest_win", "Biggest win", "{club} v {opp}"],
		["biggest_comeback", "Greatest comeback", "{club}, down at {at}, beat {opp}"],
		["biggest_blown", "Biggest lead lost", "{club}, up at {at}, lost to {opp}"],
		["most_goals", "Most goals in a season", "{who}"], ["most_votes", "Most Brownlow votes", "{who}"]]

## The page's column, rebuilt by _build.
var _root: VBoxContainer
## The club whose records the records card shows: your club unless picked.
var _records_club := ""
## The part of the almanac a phone shows: "seasons", "eras" (your club's named eras), "drafts" (the draft
## classes), "families" (FamilyPage) or "records" (the club records and legends).
var _view := "seasons"
## The seasons whose pages you opened or closed (year -> open); the newest starts open.
var _opened := {}
## The draft classes you opened or closed (year -> open); the newest with a story starts open.
var _classes_opened := {}
## The years of the Australian Football Hall of Fame (HallNight) whose men you opened or closed.
var _hall_opened := {}


## Builds the screen over the club's backdrop, and rebuilds it (keeping scroll places) when the
## window is resized; with no season it goes to the main menu.
func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if GameState.season == null:
		Router.replace("hub" if GameState.season != null else "main")
		return
	add_child(ClubBackdrop.new().setup(GameState.my_club))
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	UiKit.apply_insets(margin, 12)
	add_child(margin)
	_root = UiKit.vbox(UiKit.Space.EASY)
	margin.add_child(_root)
	get_viewport().size_changed.connect(func():
		if is_inside_tree() and not UiKit.keyboard_resize(self):
			_again())
	_build()


## Builds the page again with every scroll where it was, and an open poster at its new size.
func _again() -> void:
	var places := UiKit.scroll_places(_root)
	_build()
	UiKit.restore_places(_root, places)
	var at := SeasonPosterWall.at(self)
	if at >= 0:
		SeasonPosterWall.open(self, Almanac.rows(GameState.almanac, GameState.honour_roll), at, _about)


## Back closes an open poster first.
func handle_back() -> bool:
	return SeasonPosterWall.close(self)


## Fills the page: the seasons and your record, the club's eras, its records, the legends.
func _build() -> void:
	UiKit.clear(_root)
	_root.add_child(UiKit.top_bar("Club Almanac", true))
	var wide := UiKit.view_width(self) >= WIDE
	var room := UiKit.view_width(self) - 24.0 - BAR
	var seasons := Almanac.rows(GameState.almanac, GameState.honour_roll)
	var legends := _all_legends(seasons)
	# A phone's tab says what stands under it, unless both do.
	var records := _records(wide or not legends.is_empty() or not HallOfFame.members(GameState).is_empty()) if not GameState.club_records.is_empty() else null
	var gone := _legends(legends, wide or records != null or not HallOfFame.members(GameState).is_empty()) if not legends.is_empty() else null
	var classes := _classes(wide) if not GameState.draft_classes.is_empty() else null
	var families := FamilyPage.families(self, FamilyTree.all(GameState), wide)
	var eras := EraCards.build(GameState.my_club, wide)
	var hall := HallNight.all(_hall_opened)
	if wide:
		_wide_page(minf(room, PAGE_W), seasons, eras, hall, records, gone, classes, families)
	else:
		_phone_page(room, seasons, eras, hall, records, gone, classes, families)


## A wide page: the years lead, and your record, the club's eras, the Australian Football Hall of
## Fame, its records, the legends, the draft
## classes and the families stand beside them. With nothing to stand there the years take the middle.
func _wide_page(room: float, seasons: Array, eras: Control, hall: Control, records: Control, gone: Control, classes: Control,
		families: Control) -> void:
	var page := UiKit.hbox(UiKit.Space.SPREAD)
	page.name = "AlmanacPage"
	var coach := _coach(seasons, true)
	var beside := [coach, eras, hall, records, gone, classes, families].filter(func(c): return c != null)
	var side_w := minf(SIDE_W, room * 0.36) if not beside.is_empty() else 0.0
	var lead_w := room - side_w - UiKit.Space.SPREAD if not beside.is_empty() else minf(room, WIDE)
	var lead := _history(seasons, lead_w) if not seasons.is_empty() else _waiting(lead_w, true)
	lead.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_child(lead)
	if not beside.is_empty():
		var side := UiKit.vbox(UiKit.Space.COLUMN)
		side.custom_minimum_size.x = side_w
		for c in beside:
			side.add_child(c)
		page.add_child(side)
	_root.add_child(UiKit.scroll(UiKit.reading_column(page, PAGE_W if not beside.is_empty() else WIDE)))


## A phone's page: one part at a time, picked by the tabs over it when there is more than one.
func _phone_page(room: float, seasons: Array, eras: Control, hall: Control, records: Control, gone: Control, classes: Control,
		families: Control) -> void:
	var page := UiKit.vbox(0)
	page.name = "AlmanacPage"
	var first := UiKit.vbox(UiKit.Space.COLUMN)
	var coach := _coach(seasons, false)
	if seasons.is_empty():
		first.add_child(_waiting(room, false))
	if coach != null:
		first.add_child(coach)
	if not seasons.is_empty():
		first.add_child(_history(seasons, room))
	var parts := {"seasons": first}
	var tabs := [["seasons", "Seasons"]]
	if eras != null:
		parts["eras"] = eras
		tabs.append(["eras", "Eras"])
	if classes != null:
		parts["drafts"] = classes
		tabs.append(["drafts", "Drafts"])
	if families != null:
		parts["families"] = families
		tabs.append(["families", "Families"])
	if records != null or gone != null or hall != null:
		var kept := UiKit.vbox(UiKit.Space.COLUMN)
		for c in [hall, records, gone]:
			if c != null:
				kept.add_child(c)
		parts["records"] = kept
		tabs.append(["records", "Legends" if records == null and hall == null else ("Club records" if gone == null and eras == null and hall == null else "Records")])
	if not parts.has(_view):
		_view = "seasons"
	var sc := UiKit.scroll(page)
	for key in parts:
		(parts[key] as Control).visible = key == _view
		if parts.size() > 1:
			UiKit.under_tabs(parts[key])
		page.add_child(parts[key])
	if tabs.size() > 1:
		var row := UiKit.segmented("AlmanacView", tabs, _view, func(key: String) -> void:
			_view = key
			for k in parts:
				(parts[k] as Control).visible = k == key
			sc.scroll_vertical = 0)
		for b in row.get_children():
			(b as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_root.add_child(row)
	_root.add_child(sc)


# ---------------------------------------------------------------------------
# Your record
# ---------------------------------------------------------------------------
## Your own record over the seasons here: the flags on a shelf, what you won, lost and drew over
## its bar, the finals, and the goal you set yourself. Null while there is nothing to say.
func _coach(seasons: Array, wide: bool) -> Control:
	var goal := _goal()
	if seasons.is_empty() and goal == null:
		return null
	var v := UiKit.vbox(UiKit.GAP)
	v.name = "CoachRecord"
	if not seasons.is_empty():
		var t := Almanac.coach_record(seasons)
		var flags := int(t["flags"])
		v.add_child(UiKit.section_row("Your record", "%d premiership%s" % [flags, "" if flags == 1 else "s"]) if flags > 0
				else UiKit.section("Your record"))
		v.add_child(_flags(seasons, flags))
		v.add_child(_figures(t, wide))
	if goal != null:
		v.add_child(goal)
	return v


## Each flag you won with its cup, standing over its year; the place one will stand in while
## there is none.
func _flags(seasons: Array, flags: int) -> Control:
	var shelf := ClubTrophies.Cabinet.new(GameState.my_club)
	shelf.name = "CoachFlags"
	var tall: float = FLAG_TALL[0 if flags <= 2 else 1]
	if flags == 0:
		var none := ClubTrophies.empty_place(ClubTrophies.premiership(tall, GameState.my_club, 0), tall,
				"No premierships yet.", "CoachNoFlags")
		ClubTrophies.one_row(none.get_node("CoachNoFlags"))
		shelf.add_child(none)
		return shelf
	for i in range(seasons.size() - 1, -1, -1):
		var e: Dictionary = seasons[i]
		if bool(e.get("flag", false)):
			var year := int(e.get("year", 0))
			var one := ClubTrophies.standing(ClubTrophies.premiership(tall, str(e.get("club", GameState.my_club)), year), tall, str(year))
			one.name = "CoachFlag_%d" % year
			shelf.add_child(one)
	return shelf


## What you won, lost and drew as one figure over its bar, then your seasons and your finals.
func _figures(t: Dictionary, wide: bool) -> Control:
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.name = "CoachLine"
	var top := UiKit.hbox(UiKit.Space.ROOM)
	v.add_child(top)
	top.add_child(UiKit.figure(StatsCoach._won_lost(t), UiKit.RATING, UiKit.club_ink(GameState.my_club)))
	var words := UiKit.line("Won, lost, drawn", UiKit.SECONDARY, UiKit.TEXT)
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(words)
	if StatsCoach._games(t) > 0:
		v.add_child(StatsCoach.WonBar.new(t, 14.0 if wide else 12.0))
	var n := int(t["seasons"])
	var years := int(t["finals_years"])
	var won := int(t["finals_w"])
	v.add_child(UiParts.stat_strip([[str(n), "Season" if n == 1 else "Seasons"],
			[str(years), "Year in finals" if years == 1 else "Years in finals"],
			["%d of %d" % [won, won + int(t["finals_l"])], "Finals won"]]))
	return v


## The goal you set yourself at New career and where it stands: ticked once met, and the games
## goal with how far along it is. Null without one.
func _goal() -> Control:
	var said := Challenge.status_line(GameState)
	if said == "":
		return null
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.name = "CoachGoal"
	var met := int(GameState.challenge.get("met_year", 0)) > 0
	var h := UiKit.hbox(UiKit.Space.ROOM)
	v.add_child(h)
	h.add_child(UiParts.Tick.new(met))
	var words := UiKit.vbox(0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(words)
	words.add_child(UiKit.lbl("Your goal", UiKit.SECONDARY, UiKit.MUTED))
	words.add_child(UiKit.lbl(said, UiKit.BODY, UiKit.TEXT, true))
	if not met and str(GameState.challenge.get("goal", "")) == "coach_300":
		var games := Challenge.coach_games(GameState.almanac) + Challenge.season_games(GameState)
		v.add_child(UiKit.meter(float(games) / Challenge.COACH_GAMES, UiKit.club_ink(GameState.my_club), 10.0))
	return v


# ---------------------------------------------------------------------------
# The years
# ---------------------------------------------------------------------------
## Your seasons under "The history" (director, 2027-01-02): a poster each, which opens with what it
## doesn't say itself. A build with no footballers to put on posters lists them instead.
func _history(seasons: Array, room: float) -> Control:
	return SeasonPosterWall.build(self, seasons, room, _about) if SeasonPoster.can() else _years(seasons, room)


## What stands with a season's opened poster, in `room` px: where a finals side finished, the premiers
## when they were another club, your best and fairest, then the season's page without what the poster says.
func _about(e: Dictionary, room: float) -> Control:
	var club := str(e.get("club", GameState.my_club))
	var v := UiKit.vbox(UiKit.Space.PAD)
	v.name = "PosterAbout"
	var place := int(e.get("ladder", 0))
	var top := UiKit.vbox(UiKit.GAP)
	if str(e.get("finals_tag", "")) != "" and place > 0:
		var l := UiKit.lbl("%s finished %s on the ladder." % [GameDB.club_name(club), GameState.ordinal(place)], UiKit.BODY)
		l.name = "PosterPlace"
		top.add_child(l)
	for c in [_premiers(e), _best(e, club, room)]:
		if c != null:
			top.add_child(c)
	if top.get_child_count() > 0:
		v.add_child(top)
	else:
		top.free()
	v.add_child(_season_page(e, club, room, true))
	return v


## Your seasons, newest first, each a row that opens its page.
func _years(seasons: Array, room: float) -> Control:
	var v := UiKit.vbox(UiKit.GAP)
	v.name = "AlmanacYears"
	v.add_child(UiKit.section("The history"))
	var list := UiKit.vbox(UiKit.Space.SLIM)
	v.add_child(list)
	for i in range(seasons.size()):
		var e: Dictionary = seasons[i]
		if not _opened.has(int(e.get("year", 0))) and i == 0:
			_opened[int(e.get("year", 0))] = true
		list.add_child(_season(e, i % 2 == 0, room))
	return v


## One season: its row under its club's edge (a flag year in the club's wash), and its page,
## laid out the first time it is opened.
func _season(e: Dictionary, band: bool, room: float) -> Control:
	var year := int(e.get("year", 0))
	var club := str(e.get("club", GameState.my_club))
	var card := PanelContainer.new()
	card.name = "AlmanacSeason_%d" % year
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	card.add_theme_stylebox_override("panel", StatsSide.row_style(club, band, bool(e.get("flag", false))))
	var v := UiKit.vbox(0)
	card.add_child(v)
	var fold := UiParts.Fold.new()
	var head := _season_head(e, club, room - StatsSide.EDGE, fold)
	head.name = "SeasonHead_%d" % year
	v.add_child(head)
	var page := MarginContainer.new()
	page.name = "SeasonPage"
	for side in [["left", UiKit.Space.ROOM], ["right", UiKit.Space.ROOM], ["bottom", UiKit.Space.PAD]]:
		page.add_theme_constant_override("margin_" + str(side[0]), int(side[1]))
	v.add_child(page)
	var show := func(open: bool) -> void:
		_opened[year] = open
		fold.open = open
		page.visible = open
		if open and page.get_child_count() == 0:
			page.add_child(_season_page(e, club, room - StatsSide.EDGE))
	show.call(bool(_opened.get(year, false)))
	head.pressed.connect(func(): show.call(not page.visible))
	return card


## A season's row: the year and the club you had, where you finished, what you won and lost
## over its bar, how the finals went and who won the flag, and your best and fairest.
func _season_head(e: Dictionary, club: String, room: float, fold: Control) -> Button:
	var flat := room >= ROW_WIDE * UiKit.text_scale
	var b := UiParts.RowButton.new()
	b.dress(Color.TRANSPARENT, Color.TRANSPARENT, UiKit.Space.ROOM)
	b.inset(UiKit.Space.ROOM, UiKit.GAP, UiKit.Space.ROOM)
	UiKit.feel(b, "soft")
	b.row.add_theme_constant_override("separation", UiKit.Space.LOOSE if flat else UiKit.Space.PAD)
	var year := UiKit.figure(str(int(e.get("year", 0))), UiKit.NUMBER, UiKit.club_ink(club) if club != "" else UiKit.TEXT)
	year.name = "Year"
	var when: BoxContainer = UiKit.hbox(UiKit.Space.ROOM) if flat else UiKit.vbox(UiKit.Space.SLIM)
	when.size_flags_vertical = Control.SIZE_SHRINK_CENTER if flat else Control.SIZE_SHRINK_BEGIN
	when.add_child(year)
	if club != "":
		var crest := UiKit.club_marker(club, 30.0)
		crest.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		crest.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		when.add_child(crest)
	b.row.add_child(when)
	var said := _outcome(e, club)
	var best := _best(e, club, 190.0 if flat else room - 120.0 * UiKit.text_scale)
	if flat:
		b.row.add_child(_result(e, 210.0))
		said.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.row.add_child(said)
		if best != null:
			best.custom_minimum_size.x = 190.0 * UiKit.text_scale
			best.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			b.row.add_child(best)
	else:
		var words := UiKit.vbox(UiKit.Space.TIGHT)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.add_child(_result(e, 0.0))
		words.add_child(said)
		if best != null:
			words.add_child(best)
		b.row.add_child(words)
	b.row.add_child(fold)
	for c in b.row.find_children("*", "Control", true, false):
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


## Where you finished and what you won, lost and drew, over its bar. `w` holds the column to one
## width (0: whatever is left).
func _result(e: Dictionary, w: float) -> Control:
	var h := UiKit.hbox(UiKit.Space.ROOM)
	h.name = "SeasonLine"
	if w > 0.0:
		h.custom_minimum_size.x = w * UiKit.text_scale
	h.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var place := int(e.get("ladder", 0))
	if place > 0:
		var p := UiKit.figure(GameState.ordinal(place), UiKit.HEADING)
		p.custom_minimum_size.x = ceilf(UiKit.DISPLAY.get_string_size("18th", HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(UiKit.HEADING)).x)
		p.tooltip_text = "%s on the ladder" % GameState.ordinal(place)
		h.add_child(p)
	if e.has("w"):
		h.add_child(UiKit.figure(StatsCoach._won_lost(e), UiKit.HEADING))
		if StatsCoach._games(e) > 0:
			var bar := StatsCoach.WonBar.new(e, 9.0)
			bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(bar)
	return h


## How the finals went for you (a flag with its cup, in the club's ink), and the premiers when
## they were another club.
func _outcome(e: Dictionary, club: String) -> Control:
	var v := UiKit.vbox(UiKit.Space.SLIM)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var flag := bool(e.get("flag", false))
	var ended := str(e.get("finals_text", ""))
	if ended != "":
		var h := UiKit.hbox(UiKit.Space.CLOSE)
		if flag:
			h.add_child(ClubTrophies.small_art("premiership_cup", UiKit.px(24)))
		var l := UiKit.lbl(ended, UiKit.NAME if flag else UiKit.BODY,
				UiKit.club_name_colour(UiKit.club_ink(club)) if flag and club != "" else UiKit.TEXT, flag)
		l.name = "Finals"
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(l)
		v.add_child(h)
	var premiers := _premiers(e)
	if premiers != null:
		v.add_child(premiers)
	return v


## The season's premiers, null when that was you or nobody is known.
func _premiers(e: Dictionary) -> Control:
	var premier := str(e.get("premier", ""))
	if premier == "" or bool(e.get("flag", false)):
		return null
	var h := UiKit.hbox(UiKit.Space.CLOSE)
	h.name = "Premiers"
	h.add_child(UiKit.line("Premiers", UiKit.SECONDARY, UiKit.MUTED))
	h.add_child(UiKit.club_marker(premier, 18.0))
	h.add_child(UiKit.fit_line(PackedStringArray([GameDB.club_name(premier), GameDB.club_short(premier)]), UiKit.SECONDARY,
			UiKit.club_name_colour(UiKit.club_ink(premier)), true))
	return h


## Your best and fairest: the medal's name, and who won it beside it, or under it where the two
## are wider than `room` px. Null when it was not kept.
func _best(e: Dictionary, club: String, room: float) -> Control:
	var who := _first_name(e.get("bf", []))
	if who == "":
		return null
	var award := BestAndFairest.award_name(club)
	var beside := StatsSide.wide(award, UiKit.SECONDARY) + UiKit.GAP + StatsSide.wide(who, UiKit.BODY) <= room
	var box: BoxContainer = UiKit.hbox(UiKit.GAP) if beside else UiKit.vbox(0)
	box.name = "BestAndFairest"
	box.add_child(UiKit.line(award, UiKit.SECONDARY, UiKit.MUTED))
	box.add_child(UiKit.fit_line(UiKit.name_forms(who), UiKit.BODY, UiKit.TEXT, true))
	return box


## A season's page: the story of the season, what was won and who was farewelled, and the records
## it set. On a wide screen they stand in two columns, each part in turn under the shorter one, so
## the two end near each other; on a phone one is under the other. `beside_poster`: without what its
## poster already says.
func _season_page(e: Dictionary, club: String, room: float, beside_poster := false) -> Control:
	var flat := room >= ROW_WIDE * UiKit.text_scale
	var w := room - 2.0 * UiKit.Space.ROOM
	if flat:
		w = (w - UiKit.Space.GUTTER) * 0.5
	var story := _story(e, beside_poster)
	var facts := _facts(e, club, w)
	var parts := [story, _farewells(e), facts, _record_rows("League records", "Record", _league_set(e)),
			_record_rows("Club records", "ClubRecordBroken", _club_set(e, club))].filter(func(c): return c != null)
	if not flat:
		var v := UiKit.vbox(UiKit.Space.PAD)
		for c in parts:
			v.add_child(c)
		return v
	var page := UiKit.hbox(UiKit.Space.GUTTER)
	var columns := [UiKit.vbox(UiKit.Space.PAD), UiKit.vbox(UiKit.Space.PAD)]
	var tall := [0.0, 0.0]
	for c: Control in parts:
		var i := 0 if tall[0] <= tall[1] else 1
		(columns[i] as Control).add_child(c)
		tall[i] += UiKit.Space.PAD
		if c == story or c.name == &"Farewells":
			for l: Label in c.find_children("*", "Label", true, false):
				tall[i] += StatsSide.wrapped_tall(l.text, w, UiKit.BODY) + UiKit.GAP
		elif c == facts:
			tall[i] += c.get_child_count() * (UiKit.px(UiKit.BODY) + UiKit.px(UiKit.SECONDARY) + UiKit.Space.LOOSE)
		else:
			tall[i] += UiKit.px(UiKit.BODY) + UiKit.GAP + c.get_node("Rows").get_child_count() * (UiKit.px(UiKit.BODY)
					+ UiKit.px(UiKit.SECONDARY) + 2.0 * UiKit.GAP + UiKit.Space.TIGHT)
	for col: Control in columns:
		if col.get_child_count() == 0:
			col.free()
			continue
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		page.add_child(col)
	return page


## The story of the season, a line to each thing it tells. Null without one. `beside_poster` leaves out
## what the poster says and what stands in a row of its own under the story.
func _story(e: Dictionary, beside_poster := false) -> Control:
	var whole := str(e.get(Almanac.STORY_KEY, ""))
	if whole == "":
		return null
	var kept = e.get(Almanac.PARTS_KEY, {})
	var told := PackedStringArray()
	if kept is Dictionary:
		for key in ["result", "hero", "match", "turn", "arc", "legends"]:
			var part := str((kept as Dictionary).get(key, ""))
			if part != "" and whole.contains(part):
				told.append(part)
	# A page kept without its parts, or told another way, reads as it was written.
	if " ".join(told) != whole:
		told = PackedStringArray([whole])
	elif beside_poster:
		told = _untold(e, kept)
		if told.is_empty():
			return null
	var v := UiKit.vbox(UiKit.GAP)
	v.name = "StoryOfTheSeason"
	for part in told:
		var l := UiKit.lbl(part, UiKit.BODY)
		StatsSide.keep_company(l, UiKit.BODY)
		v.add_child(l)
	return v


## The parts of a season's story that neither its poster nor the rows of its page say.
func _untold(e: Dictionary, parts: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for key in ["match", "turn", "arc", "legends"]:
		var part := str(parts.get(key, ""))
		var said: bool = part == "" \
				or key == "match" and str(parts.get("turn", "")) == "" and part.ends_with("goals to lead the club.") \
				or key == "arc" and str(e.get("finals_tag", "")) == "" \
				or key == "legends" and not (e.get("legends", []) as Array).is_empty()
		if not said:
			out.append(part)
	return out


## Who the season's page keeps, in `room` px: your goal on the season it was met, the men who won
## something, the goalkicker's count close after his name. Null when it
## keeps none of them.
func _facts(e: Dictionary, club: String, room: float) -> Control:
	var v := UiKit.vbox(UiKit.GAP)
	v.name = "SeasonFacts"
	# The season your own goal was met (Challenge): marked once, in its year.
	if str(e.get("challenge_met", "")) != "":
		var met := UiKit.hbox(UiKit.Space.ROOM)
		met.name = "ChallengeMet"
		met.add_child(_picture(UiParts.Tick.new(true)))
		met.add_child(_words("Your goal", UiKit.lbl("Met: %s" % str(e["challenge_met"]), UiKit.BODY, UiKit.TEXT, true)))
		v.add_child(met)
	# The best man in the Grand Final, whoever's he was (director, 2027-01-02, in place of your own side's).
	var norm := _norm_smith(e)
	if not norm.is_empty():
		v.add_child(_man("NormSmith", "norm_smith_medal", "Norm Smith Medal", norm, str(norm.get("club", ""))))
	var gk: Dictionary = e.get("goalkicker", {})
	if not gk.is_empty():
		var goals := int(gk.get("goals", 0))
		v.add_child(_man("Goalkicker", "leading_goalkicker_medal", "Leading goalkicker", gk, club, str(goals), "goal" if goals == 1 else "goals"))
	var man := v.get_node_or_null("Goalkicker") as Control
	if man != null:
		# His count stands close after his name.
		var words := man.get_node("Words") as Control
		words.size_flags_horizontal = Control.SIZE_FILL
		words.custom_minimum_size.x = minf(room - PICTURE - float(man.get_meta("count_w")) - 3.0 * UiKit.Space.ROOM,
				maxf(float(man.get_meta("name_w")), float(man.get_meta("what_w"))) + UiKit.Space.ROOM)
	var bl: Array = e.get("brownlow", [])
	if not bl.is_empty():
		v.add_child(_man("Brownlow", "league_bnf_medal", "Brownlow Medal", bl[0], str(bl[0].get("club", ""))))
	var gfist: Array = e.get("golden_fist", [])
	if not gfist.is_empty():
		v.add_child(_man("GoldenFist", "", Awards.GOLDEN_FIST_SHORT, gfist[0], str(gfist[0].get("club", ""))))
	if bool(e.get("partial", false)):
		var p := UiKit.lbl("Played before the almanac was kept: the honour roll's record only.", UiKit.SECONDARY, UiKit.MUTED)
		p.name = "PartialNote"
		v.add_child(p)
	if v.get_child_count() == 0:
		v.free()
		return null
	return v


## The season's Norm Smith medallist: the page's own, else the honour roll's for its year (a page kept before
## the medal was written on it). {} when nobody is known.
func _norm_smith(e: Dictionary) -> Dictionary:
	var won: Array = e.get("norm_smith", [])
	if won.is_empty():
		for h in GameState.honour_roll:
			if int((h as Dictionary).get("year", 0)) == int(e.get("year", -1)):
				won = (h as Dictionary).get("norm_smith", [])
	return won[0] if not won.is_empty() else {}


## The legends who left after this season: each one's goodbye (Farewell), or his games and goals on a
## page kept before those were written. Null when nobody did.
func _farewells(e: Dictionary) -> Control:
	var gone: Array = e.get("legends", [])
	if gone.is_empty():
		return null
	var v := UiKit.vbox(UiKit.Space.PAD)
	v.name = "Farewells"
	v.add_child(UiKit.subhead("Farewell"))
	for lg in gone:
		var left: VBoxContainer
		if lg.has("farewell"):
			left = UiParts.goodbye(lg)
		else:
			left = UiKit.vbox(0)
			left.add_child(UiKit.lbl(str(lg.get("name", "")), UiKit.BODY, UiKit.TEXT, true))
			left.add_child(UiKit.lbl(games_goals(int(lg.get("games", 0)), int(lg.get("goals", 0))), UiKit.SECONDARY))
		left.name = "Legend"
		v.add_child(left)
	return v


## The league records the season set, a row each as _kept() takes them. One that still stands is
## told from the game's own record. All that is left of one beaten since is the sentence the page
## kept, so that stands as it was written.
func _league_set(e: Dictionary) -> Array:
	var year := int(e.get("year", 0))
	var now := GameState.history_record_lines()
	var stands := {}
	var n := 0
	for r in LEAGUE_RECORDS:
		var it: Dictionary = GameState.records.get(str(r[0]), {})
		if it.is_empty():
			continue
		# A record and its sentence go by the same opening words.
		if int(it.get("year", 0)) == year:
			var club := str(it.get("club", ""))
			var who := str(r[2]).format({"club": GameDB.club_name(club), "opp": GameDB.club_name(str(it.get("opp", ""))),
					"at": GameState._break_name(int(it.get("at", 1))), "who": GameState.award_name(it)})
			stands[_opening(str(now[n]))] = [club, str(int(it.get("value", 0))), str(r[1]), "%s,\u00a0%d" % [who, year]]
		n += 1
	return (e.get("records", []) as Array).map(func(s): return stands.get(_opening(str(s)), _from_words(str(s))))


## The club records the season set, as _league_set() has the league's.
func _club_set(e: Dictionary, club: String) -> Array:
	var stands := {}
	for row in Almanac.club_record_rows(GameState, club):
		if int(row.get("year", 0)) == int(e.get("year", 0)):
			stands[str(Almanac.CLUB_RECORD_NAMES[row["key"]])] = _club_record(club, row)
	return (e.get("club_records_broken", []) as Array).map(func(s): return stands.get(_opening(str(s)), _from_words(str(s))))


## A record kept only as its sentence, as _kept() takes it: its figure, what it is, and the rest of
## what the page says. A sentence with no figure in it stands as it was written.
func _from_words(said: String) -> Array:
	var what := _opening(said)
	var rest := said.substr(what.length() + 1).strip_edges()
	var year := ""
	if rest.ends_with(")"):
		var at := rest.rfind("(")
		year = rest.substr(at + 1).trim_suffix(")")
		rest = rest.left(at).strip_edges()
	var figure := RegEx.create_from_string("(^| — | by | from )(\\d+)( points)?").search(rest)
	if figure == null or what == said:
		return ["", "", said, ""]
	if figure.get_string(1) != " from ":
		# Said once: the figure at the side is not said again in the words.
		rest = (rest.left(figure.get_start()) + rest.substr(figure.get_end())).trim_prefix(",").strip_edges()
	var tail := PackedStringArray([rest, year]) if rest != "" else PackedStringArray([year])
	return ["", figure.get_string(2), what, ("  ·  " if year.contains(" ") else ", ").join(tail)]


## The words a record's sentence opens with, which name the record: "Biggest win".
func _opening(said: String) -> String:
	return said.get_slice(":", 0)


## A club record as _kept() takes it: whose, its figure, what it is, and who and when.
func _club_record(club: String, row: Dictionary) -> Array:
	var who := str(row.get("who", ""))
	# The year keeps the word before it.
	var when := "%s,\u00a0%d" % [str(row.get("label", "")), int(row.get("year", 0))]
	return [club, str(int(row.get("value", 0))), str(Almanac.CLUB_RECORD_NAMES[row["key"]]), who + "  ·  " + when if who != "" else when]


## Records under a small heading, a row each named `node`, on the season's own card; null without any.
func _record_rows(what: String, node: String, rows: Array) -> Control:
	if rows.is_empty():
		return null
	var v := UiKit.vbox(UiKit.Space.TIGHT)
	v.add_child(UiKit.subhead(what))
	var list := UiKit.vbox(0)
	list.name = "Rows"
	v.add_child(list)
	for r in rows:
		list.add_child(_kept(node, r, false, "188"))
	return v


## A picture in the middle of its column.
func _picture(what: Control) -> Control:
	var c := CenterContainer.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.custom_minimum_size.x = PICTURE
	c.add_child(what)
	return c


## What it is, muted and small, over `who`.
func _words(what: String, who: Control) -> Control:
	var v := UiKit.vbox(0)
	v.name = "Words"
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.add_child(UiKit.lbl(what, UiKit.SECONDARY, UiKit.MUTED))
	v.add_child(who)
	return v


## A man who won something that season: the medal (his club's guernsey for an award with no
## picture), what it is over his name, with his club when he was not yours, and his count. His
## name opens his profile while he is in the game.
func _man(node: String, art: String, what: String, r: Dictionary, club: String, count := "", unit := "") -> Control:
	var h := UiKit.hbox(UiKit.Space.ROOM)
	h.name = node
	h.add_child(_picture(ClubTrophies.small_art(art, int(PICTURE)) if HonoursArt.has_art(art) else UiKit.club_marker(club, 28.0)))
	var who := NameInk.rich(UiKit.BODY, UiKit.TEXT)
	var shown := _name_of(r).replace("[", "[lb]").replace(" ", "\u00a0")
	var id := str(r.get("id", ""))
	who.text = "[b]%s[/b]" % (NameLink.url(shown, id) if id != "" and not GameState._any_player(id).is_empty() else shown)
	var name_w := StatsSide.wide(_name_of(r), UiKit.BODY)
	if club != "" and club != GameState.my_club:
		who.text += "  " + ClubLink.ink(club, GameDB.club_name(club).replace(" ", "\u00a0"))
		name_w += StatsSide.wide("  " + GameDB.club_name(club), UiKit.BODY)
	h.set_meta("name_w", ceilf(name_w) + 2.0)
	h.set_meta("what_w", ceilf(StatsSide.wide(what, UiKit.SECONDARY)) + 2.0)
	h.add_child(_words(what, who))
	if count != "":
		var n := UiKit.figure(count, UiKit.HEADING)
		n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(n)
		var u := UiKit.line(unit, UiKit.SECONDARY, UiKit.MUTED)
		u.custom_minimum_size.x = ceilf(StatsSide.wide("goals", UiKit.SECONDARY))
		u.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(u)
		h.set_meta("count_w", ceilf(StatsSide.figure_wide(count, UiKit.HEADING)) + u.custom_minimum_size.x)
	return h


# ---------------------------------------------------------------------------
# The draft classes
# ---------------------------------------------------------------------------
## Every National Draft class by its name, newest first, each a row that opens what became of it. Under a heading
## when they are `headed`.
func _classes(headed: bool) -> Control:
	var v := UiKit.vbox(UiKit.GAP)
	v.name = "DraftClasses"
	if headed:
		v.add_child(UiKit.section("Draft classes"))
	var list := UiKit.vbox(UiKit.Space.SLIM)
	v.add_child(list)
	var players := DraftClasses.everyone(GameState)
	var won := DraftClasses.medals(GameState.honour_roll)
	var years := GameState.draft_classes.keys()
	years.sort_custom(func(a, b): return int(str(a)) > int(str(b)))
	var led := false
	for y in years:
		var cls: Dictionary = GameState.draft_classes[y]
		var rows := DraftClasses.standing(GameState, cls, players, won)
		var told := DraftClasses.story(cls, rows, int(GameState.season_year))
		if not led and not told.is_empty():
			led = true
			if not _classes_opened.has(int(cls["year"])):
				_classes_opened[int(cls["year"])] = true
		list.add_child(_class_card(cls, rows, told, list.get_child_count() % 2 == 0))
	return v


## One class: its year and name, and under them, once opened, how it got the name, what became of it and our own picks.
func _class_card(cls: Dictionary, rows: Array, told: Array, band: bool) -> Control:
	var year := int(cls["year"])
	var card := PanelContainer.new()
	card.name = "DraftClass_%d" % year
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	card.add_theme_stylebox_override("panel", StatsSide.row_style("", band))
	var v := UiKit.vbox(0)
	card.add_child(v)
	var fold := UiParts.Fold.new()
	var head := UiParts.RowButton.new()
	head.name = "ClassHead_%d" % year
	head.dress(Color.TRANSPARENT, Color.TRANSPARENT, UiKit.Space.ROOM)
	head.inset(UiKit.Space.ROOM, UiKit.GAP, UiKit.Space.ROOM)
	UiKit.feel(head, "soft")
	var when := UiKit.figure(str(year), UiKit.NUMBER)
	when.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.row.add_child(when)
	var called := UiKit.lbl(DraftClasses.shown_name(cls), UiKit.BODY, UiKit.TEXT, true)
	called.name = "ClassName"
	called.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	called.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.row.add_child(called)
	head.row.add_child(fold)
	for c in head.row.find_children("*", "Control", true, false):
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(head)
	var page := MarginContainer.new()
	page.name = "ClassPage"
	for side in [["left", UiKit.Space.ROOM], ["right", UiKit.Space.ROOM], ["bottom", UiKit.Space.PAD]]:
		page.add_theme_constant_override("margin_" + str(side[0]), int(side[1]))
	v.add_child(page)
	var show := func(open: bool) -> void:
		_classes_opened[year] = open
		fold.open = open
		page.visible = open
		if open and page.get_child_count() == 0:
			page.add_child(_class_page(cls, rows, told))
	show.call(bool(_classes_opened.get(year, false)))
	head.pressed.connect(func(): show.call(not page.visible))
	return card


## What a class's row opens: how it got its name, its story, and the men we took with their games.
func _class_page(cls: Dictionary, rows: Array, told: Array) -> Control:
	var v := UiKit.vbox(UiKit.GAP)
	var lines := PackedStringArray(DraftClasses.why_lines(cls) + told)
	if bool(cls.get("part", false)):
		lines.append("Only the men still in the game were kept from this draft.")
	for line in lines:
		var l := UiKit.lbl(line, UiKit.BODY)
		StatsSide.keep_company(l, UiKit.BODY)
		v.add_child(l)
	var ours := rows.filter(func(r): return str(r["club"]) == GameState.my_club)
	if ours.is_empty():
		return v
	v.add_child(UiKit.subhead("Our picks"))
	var widest := "88" if int(ours[-1]["pick"]) < 100 else "188"
	for r in ours:
		var h := UiKit.hbox(UiKit.Space.ROOM)
		h.name = "OurPick_%d" % int(r["pick"])
		var pick := UiKit.figure(str(int(r["pick"])), UiKit.HEADING, UiKit.club_ink(GameState.my_club))
		pick.custom_minimum_size.x = ceilf(UiKit.DISPLAY.get_string_size(widest, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(UiKit.HEADING)).x)
		pick.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		h.add_child(pick)
		var who := UiKit.lbl(str(r["name"]), UiKit.BODY, UiKit.TEXT, true)
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(who)
		h.add_child(UiKit.line("No games" if int(r["games"]) == 0 else DraftClasses.n_games(int(r["games"])), UiKit.SECONDARY))
		v.add_child(h)
	return v


# ---------------------------------------------------------------------------
# A first season
# ---------------------------------------------------------------------------
## The cabinet before a season is written: the season's annual, then the premierships, medals and
## guernseys the seasons to come will put there, each in outline over what goes in its place.
## Grown to the height the page has.
func _waiting(room: float, wide: bool) -> Control:
	var club := GameState.my_club
	var high := UiKit.view_height(self)
	# A phone's three shelves: the largest text takes some of their height for the words on them.
	var phone := [0.3, 0.175] if UiKit.text_scale < 1.2 else [0.22, 0.15]
	var top := clampf(high * (0.29 if wide else float(phone[0])), 120.0, 240.0)
	var low := clampf(high * (0.25 if wide else 0.15), 96.0, 200.0)
	var shelf := ClubTrophies.Cabinet.new(club)
	shelf.name = "AlmanacWaiting"
	var annual := ClubTrophies.empty_place(_held(Annual.new(top, GameState.season_year), top), top,
			"Your first season goes in the almanac when its Grand Final is played.", "AlmanacEmpty")
	# The one sentence of the page: a size up on the other shelves' words.
	var words := annual.get_node("AlmanacEmpty") as Label
	UiKit.set_font_size(words, UiKit.BODY)
	StatsSide.balance(words, minf(StatsSide.two_lines(words.text, UiKit.BODY) + UiKit.GAP, room - 2.0 * ClubTrophies.Cabinet.POST),
			UiKit.BODY, Control.SIZE_SHRINK_CENTER)
	shelf.add_child(annual)
	var flag_tall := top if wide else maxf(low, high * float(phone[1]))
	var flags := ClubTrophies.empty_place(ClubTrophies.premiership(flag_tall, club, 0), flag_tall, "Premierships", "WaitingFlags")
	flags.set_meta("shelf", not wide)
	shelf.add_child(flags)
	var frame_tall := low if wide else flag_tall
	var framed := ClubTrophies.empty_place(ClubTrophies.shown("", frame_tall, "", 0, ""), frame_tall, "Club legends", "WaitingLegends")
	var medals := []
	for m in [["club_bnf", BestAndFairest.award_name(club)], ["leading_goalkicker_medal", "Leading goalkicker"],
			["league_bnf_medal", "Brownlow Medal"]]:
		medals.append(ClubTrophies.empty_place(ClubTrophies.hang(ClubTrophies.shown(str(m[0]), low, club, 0, str(m[1])), str(m[0])),
				low, str(m[1]), "Waiting_" + str(m[0])))
	(medals[0] as Control).set_meta("shelf", true)
	for c in (medals + [framed] if wide else [framed] + medals):
		shelf.add_child(c)
	return shelf


## `what` in the middle of a place as high as it stands.
func _held(what: Control, tall: float) -> Control:
	return ClubTrophies._hold(what, what.custom_minimum_size.x, tall)


## A season's annual before it is written: a closed book in outline, its year on the cover.
class Annual extends Control:
	## A cover's width for its height, and how much of it the spine takes.
	const SHAPE := 0.74
	const SPINE := 0.13

	func _init(tall: float, year: int) -> void:
		custom_minimum_size = Vector2(roundf(tall * SHAPE), tall)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var l := UiKit.figure(str(year), UiKit.RATING if tall < 180.0 else UiKit.HERO,
				ClubTrophies.Cabinet.BACK[0].lerp(UiKit.HEAD, 0.75))
		l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		l.offset_left = roundf(tall * SHAPE * SPINE)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		add_child(l)

	func _draw() -> void:
		var line: Color = ClubTrophies.Cabinet.BACK[0].lerp(UiKit.HEAD, 0.45)
		var cover := StyleBoxFlat.new()
		cover.bg_color = ClubTrophies.Cabinet.BACK[0].lerp(UiKit.HEAD, 0.07)
		cover.border_color = line
		cover.set_border_width_all(2)
		cover.corner_radius_top_right = 5
		cover.corner_radius_bottom_right = 5
		draw_style_box(cover, Rect2(Vector2.ZERO, size))
		var x := roundf(size.x * SPINE)
		draw_rect(Rect2(x, 0, 2, size.y), line)
		# The bands across the spine, and a panel round the year.
		for y in [0.12, 0.2, 0.8, 0.88]:
			draw_rect(Rect2(2, roundf(size.y * y), x - 2, 1), line)
		draw_rect(Rect2(x + size.x * 0.09, size.y * 0.09, size.x - x - size.x * 0.18, size.y * 0.82), Color(line, 0.6), false, 1.0)


# ---------------------------------------------------------------------------
# Club records and legends
# ---------------------------------------------------------------------------
## Club records (kept for every club; your club first, others by the picker), under their heading
## when they are `headed`.
func _records(headed: bool) -> Control:
	if _records_club == "" or not GameState.club_records.has(_records_club):
		_records_club = GameState.my_club
	var v := UiKit.vbox(UiKit.GAP)
	v.name = "ClubRecords"
	if headed:
		v.add_child(UiKit.section("Club records"))
	var codes: Array = GameState.club_records.keys()
	codes.sort_custom(func(a, b): return GameDB.club_name(str(a)) < GameDB.club_name(str(b)))
	var pick := UiKit.option()
	pick.name = "ClubRecordsPick"
	for i in range(codes.size()):
		pick.add_item(GameDB.club_name(str(codes[i])), i)
		pick.set_item_metadata(i, str(codes[i]))
		if str(codes[i]) == _records_club:
			pick.select(i)
	pick.item_selected.connect(func(i: int):
		_records_club = str(pick.get_item_metadata(i))
		_again())
	var top := UiKit.hbox(UiKit.Space.ROOM)
	top.add_child(UiKit.club_marker(_records_club, 40.0))
	top.add_child(pick)
	v.add_child(top)
	var list := UiKit.vbox(0)
	v.add_child(list)
	for row in Almanac.club_record_rows(GameState, _records_club):
		list.add_child(_kept("ClubRecord_" + str(row["key"]), _club_record(_records_club, row), list.get_child_count() % 2 == 0, "188"))
	return v


## A row of what is kept, `row` as [club, figure, what, who and when]: behind the club's edge the
## figure in its ink (its column as wide as `widest`), what it is, and who and when under it. With
## no figure the words stand alone.
func _kept(node: String, row: Array, band: bool, widest: String) -> Control:
	var club := str(row[0])
	var p := PanelContainer.new()
	p.name = node
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var face := StatsSide.row_style(club, band)
	face.content_margin_left = StatsSide.EDGE + UiKit.Space.ROOM
	face.content_margin_right = UiKit.GAP
	face.content_margin_top = UiKit.GAP
	face.content_margin_bottom = UiKit.GAP
	p.add_theme_stylebox_override("panel", face)
	if str(row[1]) == "":
		p.add_child(UiKit.lbl(str(row[2]), UiKit.BODY))
		return p
	var h := UiKit.hbox(UiKit.Space.PAD)
	p.add_child(h)
	var n := UiKit.figure(str(row[1]), UiKit.NUMBER, UiKit.club_ink(club) if club != "" else UiKit.TEXT)
	n.custom_minimum_size.x = ceilf(UiKit.DISPLAY.get_string_size(widest, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(UiKit.NUMBER)).x)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(n)
	var words := UiKit.vbox(0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(words)
	words.add_child(UiKit.lbl(str(row[2]), UiKit.BODY, UiKit.TEXT, true))
	if str(row[3]) != "":
		words.add_child(UiKit.lbl(str(row[3]), UiKit.SECONDARY))
	return p


## Every legend on every page, newest season first.
func _all_legends(seasons: Array) -> Array:
	var out := []
	for e in seasons:
		for lg in e.get("legends", []):
			var row: Dictionary = (lg as Dictionary).duplicate()
			row["year"] = int(e.get("year", 0))
			out.append(row)
	return out


## The club's legends, a row each by the year he left, with his reasons or his games and goals,
## under their heading when they are `headed`.
func _legends(legends: Array, headed: bool) -> Control:
	var v := UiKit.vbox(UiKit.GAP)
	v.name = "LegendsCard"
	if headed:
		v.add_child(UiKit.section("Legends"))
	var list := UiKit.vbox(0)
	v.add_child(list)
	for lg in legends:
		var why: Array = lg.get("why", [])
		var tail := ", ".join(PackedStringArray(why.map(func(w): return str(w)))) if not why.is_empty() \
				else games_goals(int(lg.get("games", 0)), int(lg.get("goals", 0)))
		list.add_child(_kept("LegendRow_" + str(lg.get("id", "")), [GameState.my_club, str(int(lg.get("year", 0))),
				str(lg.get("name", "")), tail], list.get_child_count() % 2 == 0, "2028"))
	return v


## The name in the first row of rows; empty when there is none.
func _first_name(rows) -> String:
	if not (rows is Array) or (rows as Array).is_empty():
		return ""
	return _name_of(rows[0])


## A row's name, or the award name GameState gives it.
func _name_of(r: Dictionary) -> String:
	return str(r["name"]) if r.has("name") else GameState.award_name(r)


## "250 games, 1 goal": a career line, each count with its own plural.
static func games_goals(games: int, goals: int) -> String:
	return "%d game%s, %d goal%s" % [games, "" if games == 1 else "s", goals, "" if goals == 1 else "s"]
