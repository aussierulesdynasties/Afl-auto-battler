extends Control
## The match preview: this week's facts on a page of their own, between Play
## match and the match-day setup (director, 2026-11-07: "This is really good
## info inside there but no one will click it. It deserves its own place in the
## pre game flow"; he chose "Own step before setup"). The page is WeekPreview,
## the same builder as Team selection's week column. Continue starts the match
## (MatchKickoff): the pre-match scene, then the setup (game plan, matchups) and
## Start. Back, or Android Back, returns to the hub with nothing started.

## The preview with its guernseys at match day's size.
const DayPreview := preload("res://scripts/ui/match/DayPreview.gd")
## The page's widest measure on a wide window.
const MEASURE := 600.0      # the page keeps a readable measure on a wide window
## The least Continue is wide on a PC, as the last button of any sheet there.
const WAY_ON_W := 240.0

## The week preview that fills the page.
var _week: WeekPreview
## The page's column.
var _page: VBoxContainer
## What the page scrolls in.
var _scroll: ScrollContainer
## The Continue button.
var _continue: Button
## True while the page is laid out for a PC window.
var _wide := false          # laid out for a PC window (Preview B)
## The window the page was laid out for.
var _laid_for := Vector2.ZERO


## Builds the preview over the club's backdrop; with no match to play it goes back to the hub.
func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	MatchKickoff.reset()
	if GameState.season == null or MatchKickoff.upcoming_match().is_empty():
		Router.replace("hub")
		return
	add_child(ClubBackdrop.new().setup(GameState.my_club))
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	UiKit.apply_insets(margin, 12)
	add_child(margin)
	# One column, centred, never wider than a readable measure (_fit).
	var root := UiKit.vbox(UiKit.GAP)
	root.name = "PreviewColumn"
	margin.add_child(root)
	_wide = _is_wide()
	_week = DayPreview.new(self)
	root.add_child(UiKit.top_bar("Match preview", true))
	_page = _week.page()
	_scroll = UiKit.scroll(_page)
	_scroll.name = "PreviewScroll"
	_scroll.vertical_scroll_mode = _bar_mode()
	root.add_child(_scroll)
	_continue = UiKit.btn("Continue", UiKit.HEADING, true)
	_continue.name = "PreviewContinue"
	_continue.custom_minimum_size = Vector2(0, 56)
	_continue.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_continue.pressed.connect(_on_continue)
	root.add_child(_continue)
	_fit(margin)
	get_viewport().size_changed.connect(func():
		if is_inside_tree():
			_fit(margin))


## True when the window is roomy enough for the PC layout.
func _is_wide() -> bool:
	return ScreenLayout.roomy(UiKit.view_width(self), UiKit.view_height(self))


## A phone, or a window too narrow for the PC layout: the column stays at the
## measure, centred, the club's colour either side, Continue across it. A PC
## window (director, 2026-11-27, Preview B): the page across the window, 32 from
## each edge, Continue at the right, no wider than a button needs. A window that
## crosses between the two, or changes its size on a PC, lays the page out again.
func _fit(margin: MarginContainer) -> void:
	var wide := _is_wide()
	var spare := maxf(0.0, UiKit.view_width(self) - 24.0 - MEASURE)
	var side := 20 if wide else int(spare / 2.0)
	UiKit.apply_insets(margin, 12)
	if side > 0:
		margin.add_theme_constant_override("margin_left", margin.get_theme_constant("margin_left") + side)
		margin.add_theme_constant_override("margin_right", margin.get_theme_constant("margin_right") + side)
	_continue.size_flags_horizontal = Control.SIZE_SHRINK_END if wide else Control.SIZE_EXPAND_FILL
	_continue.custom_minimum_size = Vector2(WAY_ON_W if wide else 0.0, (44.0 if UiKit.view_height(self) < WeekPreview.LOW else 52.0) if wide else 56.0)
	var view := Vector2(UiKit.view_width(self), UiKit.view_height(self))
	if wide != _wide or (wide and _laid_for != Vector2.ZERO and view != _laid_for):
		_wide = wide
		_refill()
	_laid_for = view


## Lays the page out again (the window changed size).
func _refill() -> void:
	_scroll.vertical_scroll_mode = _bar_mode()
	UiKit.clear(_page)
	_week.fill(_page)


## A phone's page scrolls in most weeks: its bar has its own lane, so nothing moves when it comes. A PC's
## is one page, as wide as Continue under it, and has a bar only where larger text needs one.
func _bar_mode() -> ScrollContainer.ScrollMode:
	return ScrollContainer.SCROLL_MODE_AUTO if _wide else ScrollContainer.SCROLL_MODE_RESERVE


## Starts the match (MatchKickoff.start); when there is nothing to play live it goes to the hub.
func _on_continue() -> void:
	if MatchKickoff.busy:
		return
	_continue.disabled = true
	if not await MatchKickoff.start(get_tree(), true):
		# Nothing to play live after all (the week moved on): the hub says what is next.
		Router.replace("hub")


## Android Back closes the report first, waits while the side
## is on its way out, and otherwise leaves for the hub (Router's own back).
func handle_back() -> bool:
	if FirstVisitIntro.close_open(self):
		return true
	if _week != null and _week.close_overlay():
		return true
	return MatchKickoff.busy
