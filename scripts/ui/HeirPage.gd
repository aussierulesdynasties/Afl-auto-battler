class_name HeirPage
extends RefCounted
## The page after a coach's last one (Heirs): the people you can carry on as, then, for one with no club
## of his own, the clubs that want him. The Hub and the State Hub show it in place of the career's end.

## `job_card` draws one club's offer: Callable(offer, take) -> Control. `changed` redraws the host, `back`
## returns to the career's end, and `take` makes the move: Callable(id, club).
static func build(narrow: bool, job_card: Callable, changed: Callable, back: Callable, take: Callable) -> Control:
	var v := UiKit.vbox(UiKit.Space.LOOSE)
	v.name = "HeirPage"
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var who := Heirs.picked(GameState)
	if who.is_empty():
		_people(v, narrow, changed, back, take)
	else:
		_clubs(v, narrow, who, job_card, changed, take)
	return v


static func _people(v: Control, narrow: bool, changed: Callable, back: Callable, take: Callable) -> void:
	v.add_child(UiKit.sheet_title("Who will you carry on as?"))
	var him := Heirs._cap(Heirs.your_name(GameState))
	v.add_child(_words(LastClimb.heir_line(him, Heirs.your_record(GameState)) if LastClimb.choosing(GameState)
			else "%s has coached %s last game. You can carry on in the same league as one of these coaches." % [
			him, Coaches.pronouns(Heirs.your_record(GameState))["his"]], "HeirIntro"))
	var cards := []
	for c in Heirs.choices(GameState):
		cards.append(_person(c, changed, take))
	v.add_child(_grid(cards, 1 if narrow else 2))
	v.add_child(_button("Back", "HeirBack", back, narrow))


## One of them: his name and age, what he does now, how he knew you, and his button.
static func _person(c: Dictionary, changed: Callable, take: Callable) -> Control:
	var code := str(c["club"])
	var card := UiKit.card(UiKit.club_ink(code if code != "" else str(GameState.my_club), UiKit.PANEL_ALT), UiKit.Space.PAD)
	card.name = "Heir_%s" % str(c["id"])
	var col := UiKit.vbox(UiKit.Space.CLOSE)
	card.add_child(col)
	var name := UiKit.lbl("%s, %d" % [str(c["name"]), int(c["age"])], UiKit.HEADING, UiKit.TEXT, true)
	name.name = "HeirName"
	col.add_child(name)
	col.add_child(UiKit.lbl(str(c["job"]), UiKit.SECONDARY, UiKit.MUTED))
	col.add_child(_words(str(c["why"]), "HeirWhy"))
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(gap)
	var words := "Carry on as %s" % Heirs.called(GameState, c)
	if code != "":
		words += " and coach %s" % GameDB.club_name(code)
	var b := UiKit.btn(words, UiKit.NAME)
	b.name = "HeirPick_%s" % str(c["id"])
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.pressed.connect(func():
		if code != "":
			take.call(str(c["id"]), code)
			return
		Heirs.pick(GameState, str(c["id"]))
		changed.call())
	col.add_child(UiKit.edged(b))
	return card


static func _clubs(v: Control, narrow: bool, who: Dictionary, job_card: Callable, changed: Callable, take: Callable) -> void:
	v.add_child(UiKit.sheet_title("Which club will %s coach?" % Heirs.called(GameState, who)))
	var cards := []
	for o in Heirs.offers(GameState):
		cards.append(job_card.call(o, func(): take.call(str(who["id"]), str(o["code"]))))
	v.add_child(_grid(cards, 1 if narrow else 3))
	v.add_child(_button("Choose someone else", "HeirUnpick", func():
		Heirs.unpick(GameState)
		changed.call(), narrow))


static func _grid(cards: Array, across: int) -> Control:
	var grid := GridContainer.new()
	grid.columns = mini(across, maxi(1, cards.size()))
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", UiKit.GAP)
	grid.add_theme_constant_override("v_separation", UiKit.GAP)
	for c in cards:
		(c as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(c)
	return grid


static func _words(text: String, node_name: String) -> Label:
	var l := UiKit.lbl(text, UiKit.BODY, UiKit.TEXT)
	l.name = node_name
	return l


static func _button(text: String, node_name: String, cb: Callable, narrow: bool) -> Button:
	var b := UiKit.btn(text, UiKit.NAME)
	b.name = node_name
	b.pressed.connect(cb)
	if not narrow:
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		b.custom_minimum_size.x = 260.0
	return b


## Your age, your son and the way to retire, under the board on the Coaching page and in the State Hub's
## season. `changed` redraws the host.
static func retiring(changed: Callable, narrow: bool) -> Control:
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.name = "Retiring"
	v.add_child(UiKit.section("Your future"))
	v.add_child(_words(Heirs.future_line(GameState), "RetiringAge"))
	var year := Heirs.retire_year(GameState)
	if year >= Heirs.last_season(GameState):
		return v
	var on := Heirs.plan(GameState) >= year
	if on:
		v.add_child(UiParts.point(_words("You will retire at the end of the %d season." % Heirs.plan(GameState), "RetiringPlan")))
	var b := _button("Keep coaching" if on else "Retire after the %d season" % year, "RetireToggle", func():
		Heirs.set_plan(GameState, not on)
		GameState.mark_dirty()
		GameState.autosave()
		changed.call(), narrow)
	v.add_child(b)
	return v


## A PC's way to the same: a button for the top bar that opens it as a sheet over `host`.
static func way_in(host: Control, changed: Callable) -> Button:
	var b := UiKit.btn("Your future", UiKit.SECONDARY)
	b.name = "YourFuture"
	b.flat = true
	b.custom_minimum_size = Vector2(64, 44)
	b.add_theme_color_override("font_color", UiKit.MUTED)
	b.pressed.connect(func(): _future_sheet(host, changed))
	return b


static func _future_sheet(host: Control, changed: Callable) -> void:
	var box := UiKit.modal_box(host, 560.0)
	var overlay: Control = box["overlay"]
	overlay.name = "FutureSheet"
	(box["body"] as VBoxContainer).add_child(retiring(func():
		overlay.queue_free()
		changed.call()
		_future_sheet(host, changed), false))
	var done := UiKit.btn("Close", UiKit.NAME)
	done.name = "FutureClose"
	done.pressed.connect(func(): overlay.queue_free())
	UiParts.foot(box["footer"], null, [done], true)
