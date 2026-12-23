class_name RookieDraftSheet
extends RefCounted
## The Rookie Draft, your turn (row 88): the best eight left, Pick or Pass.
## Shown over the pre-season screen (or the hub when there is no pre-season).
## Starting the pre-season week (over the hub: the next round) without picking
## passes it; the host names that action in `pass_line`. Back closes the sheet
## and leaves the pick open. The men stand as DraftParts.men_left draws them.

const Parts := preload("res://scripts/ui/DraftParts.gd")
## The sheet's node name.
const NAME := "RookieDraft"
## The pass line when the sheet opens in the pre-season.
const PASS_PRESEASON := "Starting the pre-season week without picking passes it."
## The pass line when the sheet opens from the hub.
const PASS_HUB := "Starting the next round without picking passes it."


## Open the sheet over `host` if the Rookie Draft waits on you. `on_done`
## runs once the sheet closes for good (your draft over, or Back).
static func open(host: Control, on_done: Callable, pass_line := PASS_PRESEASON) -> Control:
	# Nobody left to take is no choice: the pick passes and the news says so.
	if not RookieList.waiting(GameState) or RookieList.pass_if_nobody_left(GameState):
		return null
	var old := host.get_node_or_null(NAME)
	if old != null and is_instance_valid(old) and not old.is_queued_for_deletion():
		return old
	var box := UiKit.modal_box(host, Parts.men_width(host), 0.0)
	var overlay: Control = box["overlay"]
	overlay.name = NAME
	var v: VBoxContainer = box["body"]
	Parts.men_head(v, "Rookie Draft",
			"Round %d, your pick. A player under 21 signs for two seasons, anyone older for one." % RookieList.round_now(GameState),
			UiParts.stat_strip([["%d of %d" % [RookieList.cat_a_count(GameState.my_list), RookieList.cat_a_spots()], "on the rookie list"],
			[Contracts.money(RookieList.wage(GameState.season_year)), "rookie wage a season"]]))
	Parts.men_left(v, MidseasonDraft.pool(GameState), "Pick", "RookiePick_",
			func(id: String) -> void: _choose(host, overlay, id, on_done, pass_line))
	var pass_btn := UiKit.btn("Pass", UiKit.NAME)
	pass_btn.name = "RookiePass"
	pass_btn.pressed.connect(_choose.bind(host, overlay, "", on_done, pass_line))
	var said := UiKit.lbl("Pass and your Rookie Draft is over. %s" % pass_line, UiKit.BODY, UiKit.TEXT)
	Parts.hold(said, [Parts.tail(pass_line)])
	UiParts.foot(box["footer"], said, [pass_btn],
			ScreenLayout.roomy(UiKit.view_width(host), UiKit.view_height(host)))
	return overlay


## Back: close the sheet, the pick stays open.
static func close_open(host: Control) -> bool:
	var s := host.get_node_or_null(NAME)
	if s == null or not is_instance_valid(s) or s.is_queued_for_deletion():
		return false
	s.queue_free()
	return true


## Picks player_id, marks the career to save, closes the sheet, and opens it again for your next
## pick when one is waiting.
static func _choose(host: Control, overlay: Control, player_id: String, on_done: Callable, pass_line: String) -> void:
	RookieList.choose(GameState, player_id)
	# Saved on the way out (the next screen change, or the app closing or going
	# to the background), so the pick answers at once (director, 2026-11-25,
	# bug bash batch F).
	GameState.mark_dirty()
	if is_instance_valid(overlay):
		overlay.name = NAME + "Closed"
		overlay.queue_free()
	# Your next pick in a later round opens straight away.
	if RookieList.waiting(GameState) and is_instance_valid(host):
		open(host, on_done, pass_line)
	elif on_done.is_valid():
		on_done.call()
