class_name FeudSheet
extends RefCounted
## The card of two teammates who can't stand each other (Feuds), in its sheet over the off-season
## page, as a week's card opens over the hub: the club's name, the card with its answers, then how
## it went and Done.


## Opens it over `host`; `done` runs once it is answered and closed. Null when no card waits.
static func open(host: Control, narrow: bool, done: Callable) -> Control:
	var card := Feuds.waiting(GameState)
	if card.is_empty():
		return null
	var box := UiKit.modal_box(host, 680.0, 0.0)
	var overlay: Control = box["overlay"]
	overlay.name = "FeudCard"
	var v: VBoxContainer = box["body"]
	v.add_child(UiKit.club_heading(GameState.my_club, null, UiKit.SECONDARY, 18.0))
	var footer: VBoxContainer = box["footer"]
	var men := [str(card["player_id"]), str(card["player_b_id"])]
	var names := NameInk.naming(NameInk.from_lists(GameState.season.lists), men, GameState.season.lists)
	# After the title the card calls them by surname: here each surname is his, whoever else has it.
	for i in 2:
		var called := Feuds.surname(GameState.list_player(men[i]), GameState.list_player(men[1 - i]))
		names[called] = GameState.my_club
		names["#" + called] = men[i]
	var rule := func(_t: String) -> void: pass
	var close := func(after: Callable) -> void:
		overlay.name = "FeudCardGone"
		overlay.queue_free()
		if after.is_valid():
			after.call()
	var answered := func(i: int) -> void:
		Feuds.answer(GameState, i)
		var old := v.get_node("SheetEvent") as Control
		# Its button is still sending the tap: hide it and let it go.
		old.name = "SheetEventGone"
		old.visible = false
		old.queue_free()
		var after := EventCardView.build(0, narrow, func() -> void: pass, rule, names, true, card)
		after.name = "SheetEvent"
		v.add_child(after)
		UiKit.clear(footer)
		footer.add_child(_button("Done", "FeudDone", true, close.bind(done)))
	var shown := EventCardView.build(0, narrow, func() -> void: pass, rule, names, true, card, answered)
	shown.name = "SheetEvent"
	v.add_child(shown)
	footer.add_child(_button("Decide later", "FeudLater", false, close.bind(Callable())))
	return overlay


static func _button(words: String, called: String, main: bool, pressed: Callable) -> Button:
	var b := UiKit.btn(words, UiKit.NAME, true) if main else UiKit.text_action(words)
	b.name = called
	b.custom_minimum_size = Vector2(0, 48)
	b.pressed.connect(pressed)
	return b


## Is it open over `host`?
static func is_open(host: Control) -> bool:
	return host.get_node_or_null("FeudCard") != null


## Back closes it. True when it was open.
static func back(host: Control) -> bool:
	var o := host.get_node_or_null("FeudCard")
	if o == null:
		return false
	for called in ["FeudLater", "FeudDone"]:
		var b := o.find_child(called, true, false) as Button
		if b != null:
			b.pressed.emit()
			return true
	return true
