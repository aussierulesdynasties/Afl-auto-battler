class_name TrainingReportSheet
extends RefCounted
## The monthly training report (TrainingReport.gd). A new one opens over the
## hub once (HubScene._show_training_report); after that it is one tap from the line on
## Training. A sheet on a phone, two columns on a PC. A player's row opens his profile;
## beside someone who can learn a position, a "Learn key forward" button per position
## goes to that choice on his Training page (director, 2026-11-12: "i cant find the
## button to retrain them"). Facts only: nothing here says what to do.

## From this screen width the sheet is wide.
const WIDE := 760.0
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
	var box := UiKit.modal_box(host, 1040.0 if wide else 560.0, 0.0)
	var overlay: Control = box["overlay"]
	overlay.name = "TrainingReportSheet"
	UiKit.close_on_outside_tap(box)
	var body: VBoxContainer = box["body"]
	var head := UiKit.vbox(0)
	head.add_child(UiKit.sheet_title("Training report"))
	head.add_child(UiKit.lbl(str(r.get("label", "")), UiKit.NAME, UiKit.TEXT, true))
	body.add_child(head)

	# A PC: who moved on the left, who can learn a position on the right.
	var left: VBoxContainer = body
	var right: VBoxContainer = body
	if wide:
		var cols := UiKit.hbox(UiKit.Space.GUTTER)
		body.add_child(cols)
		left = UiKit.vbox(UiKit.GAP)
		left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		right = UiKit.vbox(UiKit.GAP)
		right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cols.add_child(left)
		cols.add_child(right)
	var risers: Array = r.get("risers", [])
	var fallers: Array = r.get("fallers", [])
	if risers.is_empty() and fallers.is_empty():
		var none := UiKit.lbl("Nobody's ratings changed this month.", UiKit.BODY, UiKit.TEXT)
		none.name = "ReportNothing"
		left.add_child(none)
	for part in [["Most improved", risers], ["Went backwards", fallers]]:
		if (part[1] as Array).is_empty():
			continue
		left.add_child(UiKit.section(str(part[0])))
		var rows := UiKit.vbox(UiKit.Space.CLOSE)
		left.add_child(rows)
		for e in part[1]:
			_player_row(host, rows, e)
	var res: Dictionary = r.get("reserves", {})
	if not res.is_empty():
		var n := int(res["count"])
		var rl := UiKit.lbl("In the reserves, %d %s kept developing." % [
				n, "player" if n == 1 else "players"], UiKit.BODY, UiKit.TEXT)
		rl.name = "ReportReserves"
		left.add_child(rl)
	_learners(host, right, r, on_retrain, overlay)

	var close := UiKit.btn("Close", UiKit.NAME, true)
	close.name = "TrainingReportClose"
	close.pressed.connect(func(): overlay.queue_free())
	UiParts.foot(box["footer"], null, [close], wide)
	return overlay


## Who can learn a new position, those who became able to this month first, and why nobody
## can start one now when two are already learning.
static func _learners(host: Control, into: VBoxContainer, r: Dictionary, on_retrain: Callable, overlay: Control) -> void:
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
	var any_new := entries.any(func(e): return bool(e["new"]))
	var shown := ""
	var rows: VBoxContainer = null
	for e in entries:
		var group := "new" if bool(e["new"]) else "old"
		if group != shown:
			if any_new:
				into.add_child(UiKit.subhead("Became available this month" if group == "new" else "Available before"))
			rows = UiKit.vbox(UiKit.Space.CLOSE)
			into.add_child(rows)
		shown = group
		_retrain_row(host, rows, e, on_retrain, overlay)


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
	if stats.get_child_count() > 0:
		b.find_child("Who", true, false).add_child(stats)
	var was := int(e["ovr0"])
	var now := int(e["ovr1"])
	if was != now:
		var from := UiKit.line("%d to" % was, UiKit.SECONDARY, UiKit.MUTED)
		from.name = "RowWas"
		from.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		from.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.row.add_child(from)
	var plate := UiParts.rating_plates(now, 0, now > was)
	if now < was:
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
	row.add_theme_stylebox_override("panel", UiKit.card_box(UiKit.club_ink(GameState.my_club, UiKit.PANEL_ALT), UiKit.Space.TIGHT))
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
		var learn := UiKit.btn("Learn %s  ›" % str(words[i]), UiKit.SECONDARY)
		learn.name = "LearnGo_" + (str(keys[i]) if i < keys.size() else str(i))
		learn.custom_minimum_size = Vector2(0, 44)
		learn.pressed.connect(func():
			overlay.queue_free()
			on_retrain.call(id))
		go.add_child(learn)
