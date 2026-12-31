class_name OffseasonCardSheet
extends RefCounted
## One of the off-season's event cards (OffseasonCards) in its sheet over the page, as a week's
## card opens over the hub: the club's name, the card with its answers, then how it went and Done.


## Opens card `tid` over `host`. `done` runs once it is answered and closed, or, for an answer the
## page acts on itself (the first pick), with the answer's key. `later`: the words of a button that
## closes it unanswered, "" when it has to be answered.
static func open(host: Control, tid: String, narrow: bool, done: Callable, later := "") -> Control:
	var card := OffseasonCards.waiting(GameState, tid)
	if card.is_empty():
		return null
	var box := UiKit.modal_box(host, 680.0, 0.0)
	var overlay: Control = box["overlay"]
	overlay.name = "OffseasonCard"
	var v: VBoxContainer = box["body"]
	v.add_child(UiKit.club_heading(GameState.my_club, null, UiKit.SECONDARY, 18.0))
	var footer: VBoxContainer = box["footer"]
	var names := NameInk.from_lists(GameState.season.lists)
	# A coach or list manager who shares a surname with a player is nobody's player.
	for m in Council.members(GameState, str(GameState.my_club)):
		names[str(m["name"])] = ""
	var rule := func(_t: String) -> void: pass
	var answered := func(i: int) -> void:
		var out := OffseasonCards.answer(GameState, tid, i)
		if not bool(card.get("resolved", false)):
			# The page takes it from here.
			overlay.name = "OffseasonCardGone"
			overlay.queue_free()
			done.call(out)
			return
		var old := v.get_node("SheetEvent") as Control
		# Its button is still sending the tap: hide it and let it go.
		old.name = "SheetEventGone"
		old.visible = false
		old.queue_free()
		var after := EventCardView.build(0, narrow, func() -> void: pass, rule, names, true, card)
		after.name = "SheetEvent"
		v.add_child(after)
		for c in footer.get_children():
			c.queue_free()
		var ok := UiKit.btn("Done", UiKit.NAME, true)
		ok.name = "OffseasonCardDone"
		ok.custom_minimum_size = Vector2(0, 48)
		ok.pressed.connect(func() -> void:
			overlay.name = "OffseasonCardGone"
			overlay.queue_free()
			done.call(""))
		footer.add_child(ok)
	var shown := EventCardView.build(0, narrow, func() -> void: pass, rule, names, true, card, answered)
	shown.name = "SheetEvent"
	v.add_child(shown)
	if later != "":
		var b := UiKit.text_action(later)
		b.name = "OffseasonCardLater"
		b.custom_minimum_size = Vector2(0, 48)
		b.pressed.connect(func() -> void:
			overlay.name = "OffseasonCardGone"
			overlay.queue_free())
		footer.add_child(b)
	return overlay


## Is one open over `host`?
static func is_open(host: Control) -> bool:
	return host.get_node_or_null("OffseasonCard") != null


## Closes one that can be left for later (Back). True when there was one, answered or not.
static func back(host: Control) -> bool:
	var o := host.get_node_or_null("OffseasonCard")
	if o == null:
		return false
	var b := o.find_child("OffseasonCardLater", true, false) as Button
	if b == null:
		b = o.find_child("OffseasonCardDone", true, false) as Button
	if b != null:
		b.pressed.emit()
	return true
