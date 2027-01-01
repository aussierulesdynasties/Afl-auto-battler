class_name CaptaincySheet
extends RefCounted
## Your captain and up to two vice-captains (Captaincy.gd), over My list, and
## under them the club's culture (CultureSection: the old Culture sheet moved
## here, TODO row 100). Each spot is its role, the man in it with his Leadership on
## a plate, and a way to swap the role: under each other on a phone, side by side on
## a wide screen. What your pick would cost comes up at the foot, beside Confirm, as
## soon as you change a spot. The general rules are one tap away ("How captaincy
## works"). The picker lists the whole list by name with Leadership shown plainly:
## nothing is recommended. Close or Back returns to My list.

## From this screen width the spots and the culture's strands stand side by side.
const WIDE := 760.0
## The widest the sheet is: on a phone it takes the screen.
const SHEET_W := [560.0, 1040.0]
## The room one man takes on the picker, which sets how many stand side by side.
const PICK_W := 400.0


## Opens the captaincy sheet over host and returns its overlay; on_close runs when it shuts.
static func open(host: Control, on_close: Callable = Callable()) -> Control:
	var box := UiKit.modal_box(host, SHEET_W[1 if UiKit.view_width(host) >= WIDE else 0])
	var overlay: Control = box["overlay"]
	overlay.name = "CaptaincySheet"
	var state := {"draft": _current_slots(), "wide": UiKit.view_width(host) >= WIDE}
	var done := func():
		overlay.queue_free()
		if on_close.is_valid():
			on_close.call()
	UiKit.close_on_outside_tap(box, done)
	_build(host, box, state, done)
	return overlay


## Copies of your club's captaincy slots as they stand.
static func _current_slots() -> Array:
	var rec := GameState.captaincy_record(GameState.my_club)
	var out := []
	for s in Captaincy.slots(rec):
		out.append((s as Dictionary).duplicate())
	return out


## The player on your list with this id; empty when none.
static func _player(id: String) -> Dictionary:
	for p in GameState.my_list:
		if str((p as Dictionary).get("id", "")) == id:
			return p
	return {}


## Fills the sheet from state (the draft slots and whether it is wide): the spots, the culture,
## what the pick would cost, Confirm and Close.
static func _build(host: Control, box: Dictionary, state: Dictionary, done: Callable) -> void:
	var body: VBoxContainer = box["body"]
	var footer: VBoxContainer = box["footer"]
	UiKit.clear(body)
	UiKit.clear(footer)
	var wide: bool = state["wide"]
	var draft: Array = state["draft"]
	var rec := GameState.captaincy_record(GameState.my_club)
	var pv := GameState.captaincy_preview(draft)
	var changed := JSON.stringify(draft) != JSON.stringify(Captaincy.slots(rec))

	var head := UiKit.hbox(UiKit.GAP)
	var title := UiKit.sheet_title("Captaincy")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(title)
	var how := UiKit.text_action("How captaincy works", UiKit.SECONDARY)
	how.name = "CaptaincyHow"
	how.pressed.connect(func(): _open_rules(host))
	head.add_child(how)
	body.add_child(head)

	# The captaincy you signed a recruit on, while he waits for it (RecruitPromises).
	var due := RecruitPromises.captain_due(GameState, GameState.my_club)
	if not due.is_empty():
		var owed := UiKit.lbl("You promised %s the captaincy when he signed. If he isn't captain for Round 1, you break that promise." % GameDB.player_display_name(due), UiKit.BODY, UiKit.TEXT, true)
		owed.name = "CaptaincyPromised"
		body.add_child(owed)

	var spots: BoxContainer = UiKit.hbox(UiKit.Space.COLUMN) if wide else UiKit.vbox(UiKit.Space.TIGHT)
	spots.name = "CaptaincySpots"
	for i in range(Captaincy.MAX_LEADERS):
		spots.add_child(_slot_row(host, box, state, done, i))
	body.add_child(spots)
	# The culture the leaders set, under them.
	body.add_child(CultureSection.build(wide))

	var confirm := UiKit.btn("Confirm", UiKit.NAME, true)
	confirm.name = "CaptaincyConfirm"
	confirm.disabled = not changed or not bool(pv["ok"])
	confirm.pressed.connect(func():
		var res := GameState.set_captaincy((state["draft"] as Array).duplicate(true))
		if bool(res.get("ok", false)):
			_build(host, box, state, done))
	var close := UiKit.text_action("Close", UiKit.NAME)
	close.name = "CaptaincyClose"
	close.pressed.connect(done)
	UiParts.foot(footer, _says(pv, draft, changed, confirm.disabled), [close, confirm], wide)


## What stands beside Confirm: what your pick would cost, in football words, or, while
## Confirm is off, why it is off and what to do.
static func _says(pv: Dictionary, draft: Array, changed: bool, off: bool) -> Control:
	if off:
		var why := "Change a spot to continue"
		if changed:
			why = str(pv["why_not"])
		elif draft.is_empty():
			why = "Pick a captain to continue"
		elif draft.size() < Captaincy.MAX_LEADERS:
			why = "Pick a vice-captain to continue"
		var l := UiKit.lbl(why, UiKit.BODY, UiKit.BAD if changed else UiKit.MUTED)
		l.name = "CaptaincyWhyNot" if changed else "CaptaincyConfirmWhy"
		return l
	var costs := UiKit.vbox(UiKit.Space.THIN)
	costs.name = "CaptaincyCosts"
	if (pv["lines"] as Array).is_empty():
		var free := UiKit.lbl("No consequence.", UiKit.BODY, UiKit.TEXT)
		free.name = "CaptaincyNoCost"
		costs.add_child(free)
		return costs
	costs.add_child(UiKit.lbl("Consequence", UiKit.BODY, UiKit.stake_ink("Consequence"), true))
	for line in pv["lines"]:
		var cl := UiKit.lbl(str(line), UiKit.BODY, UiKit.TEXT)
		cl.name = "CaptaincyCost"
		costs.add_child(UiParts.point(cl, UiKit.stake_ink("Consequence")))
	return costs


## One of the three spots: what it is with a way to swap it (Captain or
## Vice-captain), then who is in it with his Leadership, one tap to change him.
static func _slot_row(host: Control, box: Dictionary, state: Dictionary, done: Callable, i: int) -> Control:
	var draft: Array = state["draft"]
	var named: Dictionary = draft[i] if i < draft.size() else {}
	var p: Dictionary = _player(str(named.get("id", ""))) if not named.is_empty() else {}
	var has_captain := false
	for s in draft:
		if str((s as Dictionary)["role"]) == "captain":
			has_captain = true
	var is_cap := str(named.get("role", "")) == "captain" if not p.is_empty() else not has_captain
	var v := UiKit.vbox(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var head := UiKit.hbox(UiKit.GAP)
	head.custom_minimum_size.y = 44.0
	var what := UiKit.subhead("Captain" if is_cap else "Vice-captain")
	what.name = "SlotRole"
	what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	what.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(what)
	v.add_child(head)
	var pick: UiParts.RowButton
	if p.is_empty():
		pick = UiParts.link_row("Choose a captain" if is_cap else "Choose a vice-captain")
		pick.least = 58.0
	else:
		var role := UiKit.text_action("Make vice-captain" if is_cap else "Make captain", UiKit.SECONDARY)
		role.name = "CaptaincyRole_%d" % i
		role.pressed.connect(func():
			(state["draft"] as Array)[i]["role"] = "vice" if is_cap else "captain"
			_build(host, box, state, done))
		head.add_child(role)
		pick = _leader_row(p)
		pick.row.add_child(UiKit.chevron())
	pick.name = "CaptaincySlot_%d" % i
	pick.pressed.connect(func(): _open_picker(host, box, state, done, i))
	v.add_child(pick)
	return v


## A man you could name, or have: who he is, how long he has played and his
## Leadership on a plate, over the spot he already holds (`holds`) when he has one.
static func _leader_row(p: Dictionary, holds := "") -> UiParts.RowButton:
	var games := Leadership.games(p)
	var row := UiParts.player_row(p, GameState.my_club,
			"%d yo  ·  %d game%s" % [int(p.get("age", 0)), games, "" if games == 1 else "s"])
	if holds != "":
		var spot := UiKit.line(holds, UiKit.SECONDARY, UiKit.label_ink(), true)
		spot.name = "Holds"
		spot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.find_child("Who", true, false).add_child(spot)
	var lead := UiKit.plate(str(Leadership.of(p)), "Leadership")
	lead.name = "SlotLeadership"
	row.row.add_child(lead)
	return row


## The general rules, one tap away.
static func _open_rules(host: Control) -> void:
	var box := UiKit.modal_box(host, 560.0, 0.0)
	var overlay: Control = box["overlay"]
	overlay.name = "CaptaincyRules"
	UiKit.close_on_outside_tap(box, func(): overlay.queue_free())
	var b: VBoxContainer = box["body"]
	b.add_child(UiKit.sheet_title("How captaincy works"))
	for line in Captaincy.rules_text():
		b.add_child(UiParts.point(UiKit.lbl(str(line), UiKit.BODY, UiKit.TEXT)))
	var ok := UiKit.btn("Close", UiKit.NAME)
	ok.name = "RulesClose"
	ok.pressed.connect(func(): overlay.queue_free())
	UiParts.foot(box["footer"], null, [ok], UiKit.view_width(host) >= WIDE)


## Everyone on the list, by surname, each with his Leadership: two or three to a
## row on a wide screen. A tap names him to this spot (and takes him out of
## another), or clears the spot.
static func _open_picker(host: Control, sheet: Dictionary, state: Dictionary, done: Callable, i: int) -> void:
	var wide := UiKit.view_width(host) >= WIDE
	var box := UiKit.modal_box(host, 1160.0 if wide else SHEET_W[0])
	var overlay: Control = box["overlay"]
	overlay.name = "CaptaincyPicker"
	var close := func(): overlay.queue_free()
	UiKit.close_on_outside_tap(box, close)
	var pb: VBoxContainer = box["body"]
	var want_captain := (state["draft"] as Array).is_empty()
	if i < (state["draft"] as Array).size():
		want_captain = str((state["draft"] as Array)[i]["role"]) == "captain"
	else:
		want_captain = true
		for s in (state["draft"] as Array):
			if str((s as Dictionary)["role"]) == "captain":
				want_captain = false
	pb.add_child(UiKit.sheet_title("Choose a captain" if want_captain else "Choose a vice-captain"))
	var people := GameState.my_list.duplicate()
	var by_name := func(p: Dictionary) -> String:
		var whole := GameDB.player_display_name(p)
		return "%s %s" % [UiKit.name_forms(whole)[-1], whole]
	people.sort_custom(func(a, b): return str(by_name.call(a)) < str(by_name.call(b)))
	var draft: Array = state["draft"]
	var here := {}
	for s in draft:
		here[str((s as Dictionary)["id"])] = str((s as Dictionary)["role"])
	var grid := GridContainer.new()
	grid.name = "PickerGrid"
	grid.columns = clampi(int(UiKit.view_width(host) / PICK_W), 1, 3)
	grid.add_theme_constant_override("h_separation", UiKit.GAP)
	grid.add_theme_constant_override("v_separation", UiKit.Space.CLOSE)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pb.add_child(grid)
	for p in people:
		var id := str(p["id"])
		var row := _leader_row(p, str(Captaincy.ROLE_WORDS[here[id]]) if here.has(id) else "")
		row.name = "Pick_" + id
		row.inset(UiKit.Space.ROOM, int(NameLink.PROFILE_W), UiKit.GAP)
		NameLink.profile_tap(row, id)
		row.pressed.connect(func():
			if NameLink.on_profile_tap(row):
				return
			var d: Array = state["draft"]
			# Into this spot, keeping its role (the first is the captain); out
			# of any other spot he held.
			var role := "captain" if d.is_empty() else "vice"
			if i < d.size():
				role = str(d[i]["role"])
			var next := d.duplicate(true)
			var target := mini(i, next.size())
			if i < next.size():
				next[i] = {"id": id, "role": role}
			else:
				next.append({"id": id, "role": role})
			var kept := []
			for k in range(next.size()):
				if str(next[k]["id"]) != id or k == target:
					kept.append(next[k])
			var has_captain := false
			for s in kept:
				if str((s as Dictionary)["role"]) == "captain":
					has_captain = true
			if not has_captain and not kept.is_empty():
				kept[0]["role"] = "captain"
			state["draft"] = kept
			overlay.queue_free()
			_build(host, sheet, state, done))
		grid.add_child(row)
	var back := UiKit.btn("Back", UiKit.NAME)
	back.name = "PickerBack"
	back.pressed.connect(close)
	var feet: Array = [back]
	if i < draft.size():
		var clear := UiKit.btn("Leave this spot empty", UiKit.NAME)
		clear.name = "PickerClear"
		clear.pressed.connect(func():
			var d: Array = state["draft"]
			d.remove_at(i)
			var has_captain := false
			for s in d:
				if str((s as Dictionary)["role"]) == "captain":
					has_captain = true
			if not has_captain and not d.is_empty():
				d[0]["role"] = "captain"
			overlay.queue_free()
			_build(host, sheet, state, done))
		feet.append(clear)
	UiParts.foot(box["footer"], null, feet, wide)
