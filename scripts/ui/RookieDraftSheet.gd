class_name RookieDraftSheet
extends RefCounted
## The Rookie Draft, your turn (row 88): the best eight left, Pick or Pass.
## Shown over the pre-season screen (or the hub when there is no pre-season).
## Starting the pre-season week (over the hub: the next round) without picking
## passes it; the host names that action in `pass_line`. Back closes the sheet
## and leaves the pick open. A card for each man on a phone, a line each on a PC.

const Parts := preload("res://scripts/ui/DraftParts.gd")
## The sheet's node name.
const NAME := "RookieDraft"
## How many of the pool are shown.
const SHOWN := 8
## The pass line when the sheet opens in the pre-season.
const PASS_PRESEASON := "Starting the pre-season week without picking passes it."
## The pass line when the sheet opens from the hub.
const PASS_HUB := "Starting the next round without picking passes it."
## The least the sheet is wide inside for a line each, at normal text.
const LINES_W := 868.0
## A PC line's columns: name, position, age (where he is from and who he plays like share the rest).
const COLUMNS := [166.0, 112.0, 42.0]
## A PC line's height.
const LINE_H := 40.0


## Open the sheet over `host` if the Rookie Draft waits on you. `on_done`
## runs once the sheet closes for good (your draft over, or Back).
static func open(host: Control, on_done: Callable, pass_line := PASS_PRESEASON) -> Control:
	# Nobody left to take is no choice: the pick passes and the news says so.
	if not RookieList.waiting(GameState) or RookieList.pass_if_nobody_left(GameState):
		return null
	var old := host.get_node_or_null(NAME)
	if old != null and is_instance_valid(old) and not old.is_queued_for_deletion():
		return old
	var wide := ScreenLayout.roomy(UiKit.view_width(host), UiKit.view_height(host))
	var box := UiKit.modal_box(host, 1080.0 if wide else 560.0, 0.0)
	var overlay: Control = box["overlay"]
	overlay.name = NAME
	var v: VBoxContainer = box["body"]
	v.add_child(_head(wide))
	var lines := wide and minf(1080.0, UiKit.view_width(host) - 24.0) - 32.0 >= LINES_W * UiKit.text_scale
	var men: Container = v
	if wide:
		var grid := GridContainer.new()
		grid.columns = 1 if lines else 2
		grid.add_theme_constant_override("h_separation", UiKit.GAP)
		grid.add_theme_constant_override("v_separation", UiKit.Space.TIGHT if lines else UiKit.GAP)
		v.add_child(grid)
		men = grid
	for p in MidseasonDraft.pool(GameState).slice(0, SHOWN):
		var pick := UiKit.btn("Pick", UiKit.BODY)
		pick.name = "RookiePick_%s" % str(p["id"])
		pick.custom_minimum_size = Vector2(UiKit.px(68), LINE_H - UiKit.GAP if lines else 44.0)
		pick.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		# Your challenge bars him: said on the button and in a line under
		# him, never only on hover (a phone has none).
		var barred := Challenge.block_reason(GameState, p)
		if barred != "":
			pick.text = Challenge.short_tag(GameState, p)
			pick.disabled = true
		pick.pressed.connect(_choose.bind(host, overlay, str(p["id"]), on_done, pass_line))
		men.add_child(_line(p, pick, barred) if lines else _card(p, pick, barred))
	var pass_btn := UiKit.btn("Pass", UiKit.NAME)
	pass_btn.name = "RookiePass"
	pass_btn.pressed.connect(_choose.bind(host, overlay, "", on_done, pass_line))
	UiParts.foot(box["footer"], UiKit.lbl("Pass and your Rookie Draft is over. %s" % pass_line, UiKit.BODY, UiKit.TEXT), [pass_btn], wide)
	return overlay


## Which round it is, how full our rookie list is and what a rookie is paid, and for how long.
static func _head(wide: bool) -> BoxContainer:
	var head: BoxContainer = UiKit.hbox(UiKit.Space.GUTTER) if wide else UiKit.vbox(UiKit.GAP)
	var words := UiKit.vbox(UiKit.Space.SLIM)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(words)
	words.add_child(UiKit.sheet_title("Rookie Draft"))
	words.add_child(UiKit.lbl("Round %d, your pick. A player under 21 signs for two seasons, anyone older for one." % RookieList.round_now(GameState),
			UiKit.BODY, UiKit.TEXT))
	var facts := UiParts.stat_strip([["%d of %d" % [RookieList.cat_a_count(GameState.my_list), RookieList.cat_a_spots()], "on the rookie list"],
			[Contracts.money(RookieList.wage(GameState.season_year)), "rookie wage a season"]])
	if wide:
		facts.custom_minimum_size.x = UiKit.px(320)
	head.add_child(facts)
	return head


## A man left to take, on his position's edge: who he is, his rating and Pick; under them
## where he comes from, who he plays like and, when our challenge bars him, why.
static func _card(p: Dictionary, pick: Button, barred: String) -> PanelContainer:
	var card := UiKit.card(Parts.role_ink(p), UiKit.GAP)
	card.name = "Rookie_%s" % str(p["id"])
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := UiKit.vbox(UiKit.Space.THIN)
	card.add_child(v)
	var h := UiKit.hbox(UiKit.GAP)
	v.add_child(h)
	var who := UiKit.vbox(0)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(who)
	who.add_child(_name(p))
	var kind := UiKit.hbox(UiKit.Space.CLOSE)
	who.add_child(kind)
	kind.add_child(_position(p))
	kind.add_child(UiKit.line(_age(p), UiKit.SECONDARY, UiKit.TEXT))
	h.add_child(UiParts.rating_plates(int(Rating.ovr(p, 0))))
	h.add_child(pick)
	v.add_child(_from(p))
	var like := PlaysLikeLine.make(p)
	if like != null:
		v.add_child(like)
	if barred != "":
		v.add_child(_why(p, barred))
	return card


## The same man on one line of a PC's list.
static func _line(p: Dictionary, pick: Button, barred: String) -> PanelContainer:
	var card := UiKit.card(Parts.role_ink(p), UiKit.GAP)
	card.name = "Rookie_%s" % str(p["id"])
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var face := card.get_theme_stylebox("panel") as StyleBoxFlat
	face.content_margin_top = 0
	face.content_margin_bottom = 0
	var h := UiKit.hbox(UiKit.Space.PAD)
	h.custom_minimum_size.y = LINE_H
	card.add_child(h)
	var cells := [_name(p), _position(p), UiKit.line(_age(p), UiKit.SECONDARY, UiKit.TEXT)]
	for i in cells.size():
		(cells[i] as Control).custom_minimum_size.x = UiKit.px(int(COLUMNS[i]))
		(cells[i] as Control).size_flags_horizontal = Control.SIZE_FILL
		(cells[i] as Control).size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(cells[i])
	var says := UiKit.vbox(0)
	says.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	says.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(says)
	var from := UiKit.hbox(UiKit.Space.PAD)
	says.add_child(from)
	from.add_child(_from(p))
	var like := PlaysLikeLine.make(p)
	if like != null:
		from.add_child(like)
	for c in from.get_children():
		(c as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		(c as Control).size_flags_stretch_ratio = 1.4 if c.get_index() == 0 else 1.0
	if barred != "":
		says.add_child(_why(p, barred))
	h.add_child(Parts.line_plate(str(int(Rating.ovr(p, 0))), "OVR", UiKit.lit_rating(Rating.ovr(p, 0))))
	h.add_child(pick)
	return card


## His name, shortened by the club's own forms where it must be.
static func _name(p: Dictionary) -> Label:
	var n := UiKit.person_line(GameDB.player_display_name(p))
	n.name = "PlayerName"
	return n


## What he plays, in its ink ("Key defender").
static func _position(p: Dictionary) -> Label:
	var words := DraftNight.position_words(p)
	var l := UiKit.line(words.left(1).to_upper() + words.substr(1), UiKit.SECONDARY, Parts.role_ink(p), true)
	l.name = "Position"
	return l


## How old he is ("19 yo").
static func _age(p: Dictionary) -> String:
	return "%d yo" % int(p.get("age", 0))


## Where he comes from: passed over in a National Draft, or a free agent.
static func _from(p: Dictionary) -> Label:
	var words := MidseasonDraft.from_word(GameState, p)
	var l := UiKit.lbl(words.left(1).to_upper() + words.substr(1), UiKit.SECONDARY, UiKit.TEXT)
	l.name = "From"
	return l


## Why our challenge bars him.
static func _why(p: Dictionary, barred: String) -> Label:
	var why := UiKit.lbl(barred, UiKit.SECONDARY, UiKit.TEXT, true)
	why.name = "ChallengeWhy_%s" % str(p["id"])
	return why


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
