class_name TrainingReportSheet
extends RefCounted
## The monthly training report (TrainingReport.gd). A new one opens over the
## hub once (HubScene._show_training_report); after that it is one tap from the line on
## Training. A sheet on a phone; on a PC who moved stands beside who can learn a
## position, or over them in a small window. A player's row opens his profile;
## beside someone who can learn a position, a "Learn key forward" button per position
## goes to that choice on his Training page (director, 2026-11-12: "i cant find the
## button to retrain them"). Facts only: nothing here says what to do.

## From this screen width the sheet is wide.
const WIDE := 760.0
## From this one, who can learn a position stands beside who moved.
const BESIDE := 1160.0
## The width of the Learn buttons' column, so they line up down the sheet.
const LEARN_W := 172.0


## The Training screen's one-line link.
static func link(host: Control, on_retrain: Callable) -> Control:
	var r := TrainingReport.current(GameState)
	if r.is_empty():
		return null
	var b := UiParts.link_row(TrainingReport.link_text(r))
	b.name = "TrainingReportLink"
	b.pressed.connect(func(): open(host, on_retrain))
	return b


## Back / Close: the profile over the report first, then the report. True when
## something closed.
static func close_top(host: Node) -> bool:
	for nm in ["PlayerProfile", "TrainingReportSheet"]:
		var n := host.get_node_or_null(nm)
		if n != null and is_instance_valid(n) and not n.is_queued_for_deletion():
			n.queue_free()
			return true
	return false


## Opens the current training report over host and returns its overlay; null when there is none.
static func open(host: Control, on_retrain: Callable) -> Control:
	var r := TrainingReport.current(GameState)
	if r.is_empty():
		return null
	var wide := UiKit.view_width(host) >= WIDE
	var beside := UiKit.view_width(host) >= BESIDE
	var box := UiKit.modal_box(host, 1180.0 if wide else 560.0, 0.0)
	var overlay: Control = box["overlay"]
	overlay.name = "TrainingReportSheet"
	UiKit.close_on_outside_tap(box)
	var body: VBoxContainer = box["body"]
	var head := UiKit.vbox(0)
	head.add_child(UiKit.sheet_title("Training report"))
	head.add_child(UiKit.lbl(str(r.get("label", "")), UiKit.NAME, UiKit.TEXT, true))
	body.add_child(head)

	# A PC: who moved on the left, who can learn a position in two columns on the right.
	var left: VBoxContainer = body
	var right: VBoxContainer = body
	if beside:
		var halves := _side_by_side(body, 2, UiKit.Space.GUTTER, UiKit.GAP)
		left = halves[0]
		right = halves[1]
		left.size_flags_stretch_ratio = 0.72
	var risers: Array = r.get("risers", [])
	var fallers: Array = r.get("fallers", [])
	# A small PC window: who improved beside who went backwards, the learners under both.
	var parts: Array = [left, left]
	if wide and not beside and not risers.is_empty() and not fallers.is_empty():
		parts = _side_by_side(body, 2, UiKit.Space.GUTTER, UiKit.GAP)
	if risers.is_empty() and fallers.is_empty():
		var none := UiKit.lbl("Nobody's ratings changed this month.", UiKit.BODY, UiKit.TEXT)
		none.name = "ReportNothing"
		left.add_child(none)
	for part in [["Most improved", risers, parts[0]], ["Went backwards", fallers, parts[1]]]:
		if (part[1] as Array).is_empty():
			continue
		(part[2] as VBoxContainer).add_child(UiKit.section(str(part[0])))
		var rows := UiKit.vbox(UiKit.Space.CLOSE)
		(part[2] as VBoxContainer).add_child(rows)
		for e in part[1]:
			_player_row(host, rows, e)
	var res: Dictionary = r.get("reserves", {})
	if not res.is_empty():
		var n := int(res["count"])
		var rl := UiKit.lbl("In the reserves, %d %s kept developing." % [
				n, "player" if n == 1 else "players"], UiKit.BODY, UiKit.TEXT)
		rl.name = "ReportReserves"
		left.add_child(rl)
	_learners(host, right, r, on_retrain, overlay, 2 if wide else 1)

	var close := UiKit.btn("Close", UiKit.NAME)
	close.name = "TrainingReportClose"
	close.pressed.connect(func(): overlay.queue_free())
	UiParts.foot(box["footer"], null, [close], wide)
	return overlay


## `count` equal columns in `into`, `between` apart, each `gap` between its own rows.
static func _side_by_side(into: VBoxContainer, count: int, between: int, gap: int) -> Array[VBoxContainer]:
	var out: Array[VBoxContainer] = []
	var h := UiKit.hbox(between)
	into.add_child(h)
	for i in count:
		var v := UiKit.vbox(gap)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(v)
		out.append(v)
	return out


## Who can learn a new position, those who became able to this month first, down `columns`
## columns, and why nobody can start one now when two are already learning.
static func _learners(host: Control, into: VBoxContainer, r: Dictionary, on_retrain: Callable, overlay: Control, columns: int) -> void:
	var rt := TrainingReport.retrain_list(GameState, r)
	var entries: Array = rt["entries"]
	if entries.is_empty():
		return
	into.add_child(UiKit.section("Can learn a new position"))
	if bool(rt["full"]):
		var full := UiKit.lbl("Two players are already learning a position. A new one can start when one of them finishes.",
				UiKit.BODY, UiKit.TEXT)
		full.name = "ReportRetrainFull"
		into.add_child(full)
	var fresh := entries.filter(func(e): return bool(e["new"]))
	var before := entries.filter(func(e): return not bool(e["new"]))
	for group in [["Became available this month", fresh], ["Available before", before]]:
		var men: Array = group[1]
		if men.is_empty():
			continue
		if not fresh.is_empty():
			into.add_child(UiKit.subhead(str(group[0])))
		var cols := _side_by_side(into, columns, UiKit.GAP, UiKit.Space.CLOSE)
		# Down the first column, then the next: each takes its share of the buttons.
		var buttons := func(some: Array) -> int:
			return some.reduce(func(n: int, e: Dictionary) -> int: return n + (e["jobs"] as Array).size(), 0)
		var share := ceilf(float(buttons.call(men)) / columns)
		var at := 0
		var held := 0
		for e in men:
			if held >= share and at < columns - 1:
				at += 1
				held = 0
			held += (e["jobs"] as Array).size()
			_retrain_row(host, cols[at], e, on_retrain, overlay)


## A player's row on the report, one button to his profile: his number and name, each stat
## that moved with where it stands now and by how much, and his rating (what it was, then
## what it is) on its plate.
static func _player_row(host: Control, rows: VBoxContainer, e: Dictionary) -> void:
	var p := GameState.list_player(str(e["id"]))
	if p.is_empty():
		return
	var id := str(e["id"])
	var row := MarginContainer.new()
	row.name = "Row_" + id
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_child(row)
	var b := UiParts.player_row(p, GameState.my_club, "")
	b.name = "Name_" + id
	b.pressed.connect(func(): PlayerSheet.open(host, GameState.list_player(id)))
	row.add_child(b)
	var stats := HFlowContainer.new()
	stats.name = "Stats"
	stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stats.add_theme_constant_override("h_separation", UiKit.Space.PAD)
	stats.add_theme_constant_override("v_separation", 0)
	for s in e["stats"]:
		stats.add_child(_moved(str(s[0]), int(s[1]), int(s[2])))
	var was := int(e["ovr0"])
	var now := int(e["ovr1"])
	if was != now:
		# At the largest text it goes under his name with what moved: beside the plate it
		# leaves a phone too little room for his name.
		var under := UiKit.text_scale > 1.2
		var from := UiKit.line(("was %d" if under else "%d →") % was, UiKit.SECONDARY, UiKit.MUTED)
		from.name = "RowWas"
		from.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		from.mouse_filter = Control.MOUSE_FILTER_IGNORE
		(stats if under else b.row as Container).add_child(from)
	if stats.get_child_count() > 0:
		b.find_child("Who", true, false).add_child(stats)
	else:
		stats.free()
	var plate := UiParts.rating_plates(now, 0)
	if now > was:
		UiKit.set_plate(plate.get_child(0), str(now), UiKit.lit_rating(now), UiKit.GOOD)
	elif now < was:
		UiKit.set_plate(plate.get_child(0), "▼%d" % now, false, UiKit.BAD)
	b.row.add_child(plate)


## One stat that moved: its name, where it stands now in bold, and the change with its sign.
static func _moved(what: String, was: int, now: int) -> HBoxContainer:
	var h := UiKit.hbox(UiKit.Space.TIGHT)
	h.name = "Moved"
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(UiKit.line(what, UiKit.SECONDARY, UiKit.TEXT))
	h.add_child(UiKit.line(str(now), UiKit.SECONDARY, UiKit.TEXT, true))
	h.add_child(UiKit.line("%+d" % (now - was), UiKit.SECONDARY, UiKit.GOOD if now > was else UiKit.BAD, true))
	return h


## A player who can learn a new position: his name (to his profile), then one Learn button
## per position, down a column that lines up, which runs on_retrain. At the largest text
## the buttons go under his name, so both read whole.
static func _retrain_row(host: Control, rows: VBoxContainer, e: Dictionary, on_retrain: Callable, overlay: Control) -> void:
	var p := GameState.list_player(str(e["id"]))
	if p.is_empty():
		return
	var id := str(e["id"])
	var row := PanelContainer.new()
	row.name = "Retrain_" + id
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	# Plain: the club's wash is the colour of the buttons on it.
	row.add_theme_stylebox_override("panel", UiKit.card_box(Color.TRANSPARENT, UiKit.Space.TIGHT))
	rows.add_child(row)
	var under := UiKit.text_scale > 1.2
	var h: BoxContainer = UiKit.vbox(UiKit.Space.TIGHT) if under else UiKit.hbox(UiKit.GAP)
	row.add_child(h)
	var b := UiParts.RowButton.new()
	b.name = "Name_" + id
	b.dress(Color.TRANSPARENT, Color.TRANSPARENT, UiKit.Space.TIGHT)
	var n := UiKit.person_line(GameDB.player_display_name(p))
	n.name = "PlayerName"
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.row.add_child(n)
	b.pressed.connect(func(): PlayerSheet.open(host, GameState.list_player(id)))
	h.add_child(b)
	var go := UiKit.vbox(UiKit.Space.TIGHT)
	go.name = "Jobs"
	go.custom_minimum_size.x = 0.0 if under else float(UiKit.px(int(LEARN_W)))
	h.add_child(go)
	var words: Array = e["jobs"]
	var keys: Array = e.get("keys", [])
	for i in range(words.size()):
		# Beside a wide sheet's whole list they are quiet; a phone keeps them as buttons.
		var says := "Learn %s  ›" % str(words[i])
		var learn := UiKit.text_action(says, UiKit.SECONDARY) if UiKit.view_width(host) >= 900.0 else UiKit.btn(says, UiKit.SECONDARY)
		learn.name = "LearnGo_" + (str(keys[i]) if i < keys.size() else str(i))
		learn.custom_minimum_size = Vector2(0, 44)
		learn.pressed.connect(func():
			overlay.queue_free()
			on_retrain.call(id))
		go.add_child(learn)
