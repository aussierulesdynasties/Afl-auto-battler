class_name RookieDraftSheet
extends RefCounted
## The Rookie Draft, your turn (row 88): the best eight left, Pick or Pass.
## Shown over the pre-season screen (or the hub when there is no pre-season).
## Starting the pre-season week (over the hub: the next round) without picking
## passes it; the host names that action in `pass_line`. Back closes the sheet
## and leaves the pick open.

## The sheet's node name.
const NAME := "RookieDraft"
## How many of the pool are shown.
const SHOWN := 8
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
	var box := UiKit.modal_box(host, 560.0, 0.0)
	var overlay: Control = box["overlay"]
	overlay.name = NAME
	var v: VBoxContainer = box["body"]
	v.add_child(UiKit.heading("Rookie Draft", UiKit.TITLE))
	var list: Array = GameState.my_list
	var year := GameState.season_year
	var note := UiKit.lbl(("Round %d, your pick. Rookie list %d / %d. A rookie is paid the rookie wage, %s a season: " +
			"two seasons for a player under 21, one for anyone older. " +
			"Pass and your Rookie Draft is over. %s") % [
			RookieList.round_now(GameState), RookieList.cat_a_count(list), RookieList.cat_a_spots(),
			Contracts.money(RookieList.wage(year)), pass_line], UiKit.BODY, UiKit.TEXT)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(note)
	var shown := MidseasonDraft.pool(GameState).slice(0, SHOWN)
	for p in shown:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", UiKit.Space.PAD)
		var txt := UiKit.lbl("%s  %d\n%s, %d, %s" % [GameDB.player_display_name(p), int(Rating.ovr(p, 0)),
				DraftNight.position_words(p), int(p.get("age", 0)), MidseasonDraft.from_word(GameState, p)], UiKit.SECONDARY, UiKit.TEXT)
		txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(PlaysLikeLine.under(txt, p))
		var pick := UiKit.btn("Pick", UiKit.NAME)
		pick.name = "RookiePick_%s" % str(p["id"])
		pick.custom_minimum_size = Vector2(88, 48)
		# Your challenge bars him: said on the button and in a line under
		# him, never only on hover (a phone has none).
		var barred := Challenge.block_reason(GameState, p)
		if barred != "":
			pick.text = Challenge.short_tag(GameState, p)
			pick.disabled = true
		pick.pressed.connect(_choose.bind(host, overlay, str(p["id"]), on_done, pass_line))
		row.add_child(pick)
		v.add_child(row)
		if barred != "":
			var why := UiKit.lbl(barred, UiKit.SMALL, UiKit.MUTED)
			why.name = "ChallengeWhy_%s" % str(p["id"])
			why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			v.add_child(why)
	var pass_btn := UiKit.btn("Pass", UiKit.NAME, true)
	pass_btn.name = "RookiePass"
	pass_btn.custom_minimum_size = Vector2(0, 48)
	pass_btn.pressed.connect(_choose.bind(host, overlay, "", on_done, pass_line))
	(box["footer"] as VBoxContainer).add_child(pass_btn)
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
