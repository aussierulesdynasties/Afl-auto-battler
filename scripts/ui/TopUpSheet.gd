class_name TopUpSheet
extends RefCounted
## Essendon's 2016 top-up players, when you coach them (director, 2026-11-13:
## "You pick them"; the Supplements saga, TODO row 142). With players banned
## for the season, you sign up to one for each, ten at most, from the players
## no club has signed. Shown over the pre-season screen or the hub. Back closes
## the sheet and leaves the spots open; playing the next round without
## finishing passes the spots left (YearEvents.settle_top_up). A rival
## Essendon signs its own (YearEvents.top_up).

const Parts := preload("res://scripts/ui/DraftParts.gd")
## The sheet's node name.
const NAME := "TopUpSheet"


## Open the sheet over `host` if your top-up picks wait on you. `on_done` runs
## once the sheet closes for good (all signed, or Done).
static func open(host: Control, on_done: Callable) -> Control:
	if not YearEvents.top_up_waiting(GameState):
		return null
	var old := host.get_node_or_null(NAME)
	if old != null and is_instance_valid(old) and not old.is_queued_for_deletion():
		return old
	var t := YearEvents.top_up_pending(GameState)
	var year := GameState.season_year
	var most := int(t["most"])
	var left := int(t["left"])
	var box := UiKit.modal_box(host, Parts.men_width(host), 0.0)
	var overlay: Control = box["overlay"]
	overlay.name = NAME
	var v: VBoxContainer = box["body"]
	Parts.men_head(v, "Top-up players", "Your banned players are out for %d. Sign up to %d from those no club has signed: each plays %d only, then is out of contract." % [year, most, year],
			_figures((t.get("signed", []) as Array).size(), most, year))
	Parts.men_left(v, MidseasonDraft.pool(GameState), "Sign", "TopUpSign_",
			func(id: String) -> void: _sign(host, overlay, id, on_done), false)
	var done := UiKit.btn("Done: leave %d spot%s empty" % [left, "" if left == 1 else "s"], UiKit.NAME)
	done.name = "TopUpDone"
	done.pressed.connect(_done.bind(overlay, on_done))
	var said := UiKit.lbl("Playing round 1 before you finish leaves the spots you have not filled empty.", UiKit.BODY, UiKit.TEXT)
	Parts.hold(said, [Parts.tail(said.text)])
	UiParts.foot(box["footer"], said, [done], ScreenLayout.roomy(UiKit.view_width(host), UiKit.view_height(host)))
	return overlay


## How many we have signed, a place drawn for each we may, and what each is paid.
static func _figures(signed: int, most: int, year: int) -> PanelContainer:
	var strip := UiParts.stat_strip([[Contracts.money(RookieList.senior_wage(year)), "senior minimum each"]])
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var count := UiKit.lbl("Signed %d of %d" % [signed, most], UiKit.NAME, UiKit.TEXT, true)
	count.name = "TopUpCount"
	v.add_child(count)
	v.add_child(Parts.Places.new(signed, most, UiKit.club_vivid(GameState.my_club, UiKit.INK), true))
	var row := strip.get_child(0)
	row.add_child(v)
	row.move_child(v, 0)
	return strip


## Back: close the sheet, the spots stay open.
static func close_open(host: Control) -> bool:
	var s := host.get_node_or_null(NAME)
	if s == null or not is_instance_valid(s) or s.is_queued_for_deletion():
		return false
	s.queue_free()
	return true


## Renames and frees the overlay.
static func _close(overlay: Control) -> void:
	if is_instance_valid(overlay):
		overlay.name = NAME + "Closed"
		overlay.queue_free()


## Signs player_id, saves, closes the sheet, and opens it again while spots are left; else runs on_done.
static func _sign(host: Control, overlay: Control, player_id: String, on_done: Callable) -> void:
	YearEvents.sign_top_up(GameState, player_id)
	GameState.autosave()
	_close(overlay)
	# Spots left: the sheet opens again with the next best.
	if YearEvents.top_up_waiting(GameState) and is_instance_valid(host):
		open(host, on_done)
	else:
		if not YearEvents.top_up_pending(GameState).is_empty():
			YearEvents.finish_top_up(GameState)   # nobody left to sign
			GameState.autosave()
		if on_done.is_valid():
			on_done.call()


## Finishes the top-up, saves, closes the sheet and runs on_done.
static func _done(overlay: Control, on_done: Callable) -> void:
	YearEvents.finish_top_up(GameState)
	GameState.autosave()
	_close(overlay)
	if on_done.is_valid():
		on_done.call()
