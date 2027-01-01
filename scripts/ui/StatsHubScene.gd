extends Control
## Season stats (director, 2026-10-07: the Stats patch, ROADMAP §1.11): the
## hub's way into the whole season - the full ladder, every player's numbers,
## the awards races, the fixture and results, and your own record as coach
## (P-39). One tab
## row, one section at a time; each section is its own builder
## (scripts/ui/stats/), handed this scene as its host.

## The sections as [key, tab title], in tab order.
const SECTIONS := [
	["ladder", "Ladder"], ["players", "Players"], ["ratings", "Ratings"], ["awards", "Awards"],
	["fixture", "Fixture"], ["coach", "Coach"],
]
## The section you were on, kept for the visit after a drill-down (a player's
## bio, a team's field view) brings you back.
static var current := "ladder"

## The page's column: top bar, hero, tabs and the section.
var _root: VBoxContainer
## The scrolled column the current section sits in.
var _body: VBoxContainer
## The sheets over a section (a match's box score, a club's side and a player
## opened from it), the last on top.
var _sheets: Array = []
## The page has been built once this visit: a tab, a sort or a filter rebuilds
## it without its arrival (the numbers count up only as you come in).
var _settled := false


## Back to the main menu with no season; otherwise builds the page over your club's backdrop
## and shows the first-visit intro when due.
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
	get_viewport().size_changed.connect(_on_resize)
	_build()
	_settled = true
	if GameState.intro_due("season_stats"):
		_show_intro.call_deferred()


## Rebuilds the page for the new size, keeping the scroll places (not for a keyboard resize).
func _on_resize() -> void:
	if is_inside_tree() and GameState.season != null and not UiKit.keyboard_resize(self):
		var places := UiKit.scroll_places(_root)
		_build()
		UiKit.restore_places(_root, places)


## On a wide screen every section stands in this one column, centred (director,
## 2026-10-07: "centre the content mid screen rather than anchored left"), with where you
## stand at its left edge and the last tab at its right: a change of tab moves nothing.
const PAGE_W := 1190.0
## What the section's always-kept scroll bar takes at its right.
const BAR_GUTTER := 20.0


## The page's width inside its margins, at least 240.
func _full_width() -> float:
	return maxf(240.0, UiKit.view_width(self) - 28.0)


## The width a section has to lay itself out in: the page's column on a wide
## screen, the whole width on a phone.
func content_width() -> float:
	var w := _full_width()
	return minf(w - BAR_GUTTER, PAGE_W) if wide() else w


## A wide screen (a PC), whatever the section's column.
func wide() -> bool:
	return ScreenLayout.wide_view(_full_width(), 0.0, 900.0, false)


## The height a section has before the page scrolls: the window, less the page's
## margins and what stands over the section.
func content_height() -> float:
	var margin := _root.get_parent() as MarginContainer
	var h := UiKit.view_height(self) - margin.get_theme_constant("margin_top") - margin.get_theme_constant("margin_bottom")
	for c: Control in _root.get_children():
		if c.name != &"StatsScroll" and c.visible:
			h -= c.get_combined_minimum_size().y + UiKit.GAP
	return h


## Builds the page: top bar, the section tabs (tightened or scrolling on a phone) and
## the current section. On a wide screen where you stand and the tabs share a line; a
## phone says where you stand on the Ladder page alone, so every other section gets
## the height.
func _build() -> void:
	UiKit.clear(_root)
	if not low():
		_root.add_child(UiKit.top_bar("Season stats", true))
	# One row of six short tabs (visual audit, Phase 1.2): at 390 px they
	# share the width and nothing is cut (StatsSide.tighten). Only if they still
	# cannot fit does the row scroll sideways.
	var tabs := HBoxContainer.new()
	tabs.name = "StatsSections"
	tabs.add_theme_constant_override("separation", UiKit.Space.SLIM)
	for s in SECTIONS:
		var key := str(s[0])
		var t := UiKit.tab(str(s[1]), key == current)
		t.name = "Section_" + key
		t.custom_minimum_size = Vector2(0, 44)
		if wide():
			# As wide as their words, with room for a finger either side.
			t.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			for state in ["normal", "hover", "pressed", "hover_pressed"]:
				var sb := t.get_theme_stylebox(state) as StyleBoxFlat
				sb.content_margin_left = UiKit.Space.COLUMN
				sb.content_margin_right = UiKit.Space.COLUMN
		t.pressed.connect(func():
			current = key
			_build.call_deferred())
		tabs.add_child(t)
	if wide():
		var head := StatsSide.page_head(hero(), tabs, content_width(), BAR_GUTTER)
		head.name = "StatsHead"
		_root.add_child(head)
	elif low():
		_root.add_child(_low_head(tabs))
	elif StatsSide.tighten(tabs, _full_width()):
		_root.add_child(tabs)
	else:
		var strip := ScrollContainer.new()
		strip.name = "SectionStrip"
		strip.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		strip.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
		strip.custom_minimum_size.y = 46
		strip.add_child(tabs)
		_root.add_child(strip)
	_body = UiKit.vbox(UiKit.Space.ROOM)
	_body.name = "SectionBody"
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var sc := UiKit.scroll(_body)
	sc.name = "StatsScroll"
	StatsSide.quiet_bar(sc)
	_root.add_child(sc)
	var section := _section(current)
	if wide():
		section.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		section.custom_minimum_size.x = content_width()
	_body.add_child(section)


## A small PC window or a phone on its side: too wide for a phone's page and too low for it.
func low() -> bool:
	return not wide() and _full_width() >= StatsLadder.LEVEL_W and UiKit.view_height(self) < LOW_H


## Under this height the page's title, where you stand and the sections share one line.
const LOW_H := 600.0


## The one line over a low window's page: back, your ladder spot and record, and the sections.
func _low_head(tabs: BoxContainer) -> Control:
	var h := UiKit.hbox(UiKit.Space.ROOM)
	h.name = "StatsHeadLow"
	var back := UiKit.btn("‹", UiKit.TITLE)
	back.name = "TopBarBack"
	back.flat = true
	back.custom_minimum_size = Vector2(44, 44)
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		back.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	back.pressed.connect(func() -> void: Router.back())
	h.add_child(back)
	var pos := UiKit.figure(GameState.ordinal(GameState.my_position()), UiKit.H1, UiKit.club_ink(GameState.my_club))
	pos.name = "StatsHeroPosition"
	pos.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(pos)
	var stand := UiKit.line("%s  ·  %d pts" % [GameState.my_record(), int(GameState.my_ladder_row().get("pts", 0))],
			UiKit.BODY, UiKit.TEXT, true)
	stand.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(stand)
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(tabs)
	var fit := func() -> void:
		var room := _full_width() - 44.0 - pos.get_combined_minimum_size().x - 3.0 * UiKit.Space.ROOM
		var said := stand.get_combined_minimum_size().x + UiKit.Space.ROOM
		stand.visible = StatsSide.tighten(tabs, room - said)
		if not stand.visible:
			StatsSide.tighten(tabs, room)
	StatsSide.measured(h, fit)
	# A dark band under it: the quiet tabs' words have to read over the club's stripes.
	var band := PanelContainer.new()
	band.name = "LowBand"
	band.add_theme_stylebox_override("panel", UiKit.style(Color(UiKit.BG, 0.8), 0, 0, Color.TRANSPARENT))
	band.add_child(h)
	return band


## Where your season stands, as the hub says it: your guernsey, your ladder spot big
## in your colour, your record and the round beside it.
func hero() -> Control:
	var season: Season = GameState.season
	var row := UiKit.hbox(UiKit.Space.PAD)
	row.name = "StatsHero"
	var crest := UiKit.club_marker(GameState.my_club, HERO_CREST)
	crest.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(crest)
	var pos := UiKit.figure(GameState.ordinal(GameState.my_position()), UiKit.HERO, UiKit.club_ink(GameState.my_club))
	pos.name = "StatsHeroPosition"
	if arriving():
		# Coming in, your spot climbs from the foot of the ladder, as the hub's does.
		UiKit.count_up(pos, GameState.my_position(), func(n): return GameState.ordinal(n),
				UiKit.Motion.DUR_COUNT, season.ladder.size())
	pos.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(pos)
	var when := "Home and away complete" if season.is_regular_done() \
			else ("Before " + season.round_name(0) if season.round_index == 0 \
			else "After " + season.round_progress(season.round_index - 1))
	var lr := GameState.my_ladder_row()
	var txt := UiKit.vbox(0)
	txt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var facts := "%s  ·  %d pts" % [GameState.my_record(), int(lr.get("pts", 0))]
	if wide():
		facts = "%s  ·  %s" % [GameDB.club_short(GameState.my_club), facts]
	txt.add_child(UiKit.line(facts, UiKit.NAME, UiKit.TEXT, true))
	txt.add_child(UiKit.line(when, UiKit.SECONDARY, UiKit.MUTED))
	row.add_child(txt)
	return row


## Your guernsey beside your ladder spot: large enough for the club's code on its chest.
const HERO_CREST := 44.0


## The first build of this visit, when the page's numbers count up.
func arriving() -> bool:
	return not _settled


## The section key's builder output, handed this scene (an empty control for an unknown key).
func _section(key: String) -> Control:
	match key:
		"ladder":
			return StatsLadder.build(self)
		"players":
			return StatsPlayers.build(self)
		"ratings":
			return StatsRatings.build(self)
		"awards":
			return StatsAwards.build(self)
		"fixture":
			return StatsFixture.build(self)
		"coach":
			return StatsCoach.build(self)
	return Control.new()


## Rebuild the current section (a filter or sort changed). keep_place: the
## page stays where the player had it (Show more adds rows under the ones on
## show; a rebuild alone would put him back at the top).
func refresh(keep_place := false) -> void:
	if keep_place:
		_rebuild_in_place.call_deferred(UiKit.scroll_places(_root))
	else:
		_build.call_deferred()


## Rebuilds the page and puts back the scroll places.
func _rebuild_in_place(places: Array) -> void:
	_build()
	UiKit.restore_places(_root, places)


## First visit only: what is here and how it works, in two lines. "Got it"
## (or Back) closes it for good.
func _show_intro() -> void:
	var box := UiKit.modal_box(self, 520.0, 0.0)
	var overlay: Control = box["overlay"]
	overlay.name = "SeasonStatsIntro"
	UiKit.close_on_outside_tap(box)
	open_sheet(overlay)
	var v: VBoxContainer = box["body"]
	v.add_theme_constant_override("separation", UiKit.Space.PAD)
	var head := UiKit.hbox(UiKit.Space.PAD)
	head.add_child(UiKit.club_marker(GameState.my_club, 44.0))
	var title := UiKit.sheet_title("Season stats")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(title)
	v.add_child(head)
	for line in [
		"Our season in one place. The ladder, every player's numbers, the award races and every match.",
		"Pick a stat to rank the players or the clubs by it. %s a player, a club or a match to open it." % ScreenLayout.tap_word(),
	]:
		var l := UiKit.lbl(line, UiKit.BODY)
		v.add_child(UiParts.point(l))
		StatsSide.company(l, minf(520.0, UiKit.view_width(self) - 24.0) - 2.0 * UiKit.Space.COLUMN - UiKit.Space.PAD, UiKit.BODY)
	GameState.set_setting("seen_season_stats_intro", true)
	var ok := UiKit.btn("Got it", UiKit.NAME, true)
	ok.name = "SeasonStatsIntroOk"
	ok.pressed.connect(func(): close_sheet())
	UiParts.foot(box["footer"], null, [ok], wide())


## A section's sheet goes over the hub, over any already open; Back closes the
## top one first.
func open_sheet(sheet: Control) -> void:
	_sheets.append(sheet)


## Closes the top open sheet; false when none was open.
func close_sheet() -> bool:
	while not _sheets.is_empty():
		var top = _sheets.pop_back()  # untyped: a freed sheet must not error here
		if is_instance_valid(top) and not top.is_queued_for_deletion():
			top.queue_free()
			return true
	return false


## Back closes a sheet first, then leaves.
func handle_back() -> bool:
	return close_sheet()
