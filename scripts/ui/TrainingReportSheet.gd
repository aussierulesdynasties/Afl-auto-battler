class_name TrainingReportSheet
extends RefCounted
## The monthly training report (TrainingReport.gd). A new one opens over the
## hub once (HubScene._show_training_report); after that it is one tap from the line on
## Training. A sheet on a phone, a narrower pane on a PC. Tap a
## name for his profile; under someone who can learn a position, a "Learn key
## forward" button per position goes to that choice on his Training page
## (director, 2026-11-12: "i cant find the button to retrain them"). Facts
## only: nothing here says what to do.

## From this screen width the sheet is wide.
const WIDE := 760.0


## The Training screen's one-line link.
static func link(host: Control, on_retrain: Callable) -> Control:
	var r := TrainingReport.current(GameState)
	if r.is_empty():
		return null
	var b := UiKit.text_action(TrainingReport.link_text(r), UiKit.SECONDARY)
	b.name = "TrainingReportLink"
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var flat := UiKit.style(Color.TRANSPARENT, 0, 0)
	flat.set_border_width_all(0)
	for st in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		b.add_theme_stylebox_override(st, flat)
	b.add_theme_color_override("font_color", UiKit.readable_ink(UiKit.team_colour()))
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
	var box := UiKit.modal_box(host, 980.0 if wide else 560.0, 0.0)
	var overlay: Control = box["overlay"]
	overlay.name = "TrainingReportSheet"
	UiKit.close_on_outside_tap(box)
	var body: VBoxContainer = box["body"]
	var ink := UiKit.readable_ink(UiKit.team_colour())
	body.add_child(UiKit.lbl("Training report", 22, UiKit.TEXT, true))
	body.add_child(UiKit.lbl(str(r.get("label", "")), UiKit.NAME, ink, true))

	# A PC: who moved on the left, who can learn a position on the right.
	var left: VBoxContainer = body
	var right: VBoxContainer = body
	if wide:
		var cols := UiKit.hbox(UiKit.Space.BROAD)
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
	if not risers.is_empty():
		left.add_child(UiKit.section("Most improved"))
		for e in risers:
			_player_row(host, left, e, true)
	if not fallers.is_empty():
		left.add_child(UiKit.section("Went backwards"))
		for e in fallers:
			_player_row(host, left, e, false)
	var res: Dictionary = r.get("reserves", {})
	if not res.is_empty():
		var n := int(res["count"])
		var rl := UiKit.lbl("In the reserves, %d %s kept developing." % [
				n, "player" if n == 1 else "players"], UiKit.BODY, UiKit.TEXT)
		rl.name = "ReportReserves"
		left.add_child(UiKit.spacer(UiKit.GAP))
		left.add_child(rl)

	var rt := TrainingReport.retrain_list(GameState, r)
	var entries: Array = rt["entries"]
	if not entries.is_empty():
		right.add_child(UiKit.section("Can learn a new position"))
		if bool(rt["full"]):
			var full := UiKit.lbl("Two players are already learning a position. A new one can start when one of them finishes.",
					UiKit.SECONDARY, UiKit.TEXT)
			full.name = "ReportRetrainFull"
			right.add_child(full)
		var any_new := false
		for e in entries:
			any_new = any_new or bool(e["new"])
		var shown := ""
		for e in entries:
			var group := "new" if bool(e["new"]) else "old"
			if any_new and group != shown:
				right.add_child(UiKit.lbl("Became available this month" if group == "new" else "Available before",
						UiKit.SECONDARY, UiKit.TEXT, true))
			shown = group
			_retrain_row(host, right, e, on_retrain, overlay)

	var close := UiKit.btn("Close", UiKit.NAME, true)
	close.name = "TrainingReportClose"
	close.custom_minimum_size = Vector2(0, 44)
	close.pressed.connect(func(): overlay.queue_free())
	box["footer"].add_child(close)
	return overlay


## A flat left-aligned button with a player's name that runs tap.
static func _name_button(host: Control, id: String, text: String, tap: Callable) -> Button:
	var b := UiKit.text_action(text, UiKit.NAME)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var flat := UiKit.style(Color.TRANSPARENT, 0, 0)
	flat.set_border_width_all(0)
	for st in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		b.add_theme_stylebox_override(st, flat)
	b.name = "Name_" + id
	b.add_theme_color_override("font_color", UiKit.readable_ink(UiKit.team_colour()))
	b.add_theme_color_override("font_hover_color", UiKit.readable_ink(UiKit.team_colour()))
	b.pressed.connect(tap)
	return b


## A player's row on the report: his name (and overall change) opening his profile, and his rating changes.
static func _player_row(host: Control, body: VBoxContainer, e: Dictionary, rose: bool) -> void:
	var p := GameState.list_player(str(e["id"]))
	if p.is_empty():
		return
	var v := UiKit.vbox(0)
	v.name = "Row_" + str(e["id"])
	body.add_child(v)
	var o0 := int(e["ovr0"])
	var o1 := int(e["ovr1"])
	var head := GameDB.player_display_name(p)
	if Rating.shown(o0) != Rating.shown(o1):
		head += "  OVR %d to %d" % [Rating.shown(o0), Rating.shown(o1)]
	v.add_child(_name_button(host, str(e["id"]), head, func():
		PlayerSheet.open(host, GameState.list_player(str(e["id"])))))
	var parts := []
	for s in e["stats"]:
		parts.append("%s %d to %d" % [str(s[0]), int(s[1]), int(s[2])])
	if not parts.is_empty():
		var l := UiKit.lbl(", ".join(parts), UiKit.SECONDARY, UiKit.TEXT)
		l.name = "Stats"
		v.add_child(l)


## A row offering a player a new position: his name, then one Learn button per job, which runs on_retrain.
static func _retrain_row(host: Control, body: VBoxContainer, e: Dictionary, on_retrain: Callable, overlay: Control) -> void:
	var p := GameState.list_player(str(e["id"]))
	if p.is_empty():
		return
	var v := UiKit.vbox(UiKit.Space.TIGHT)
	v.name = "Retrain_" + str(e["id"])
	body.add_child(v)
	var id := str(e["id"])
	# His name opens his profile, as every name on the report does.
	v.add_child(_name_button(host, id, GameDB.player_display_name(p), func():
		PlayerSheet.open(host, GameState.list_player(id))))
	# The way in: one button per position, worded as the choice it leads to.
	var go := HFlowContainer.new()
	go.name = "Jobs"
	go.add_theme_constant_override("h_separation", UiKit.GAP)
	go.add_theme_constant_override("v_separation", UiKit.Space.CLOSE)
	v.add_child(go)
	var words: Array = e["jobs"]
	var keys: Array = e.get("keys", [])
	for i in range(words.size()):
		var b := UiKit.btn("Learn %s  ›" % str(words[i]), UiKit.SECONDARY)
		b.name = "LearnGo_" + (str(keys[i]) if i < keys.size() else str(i))
		b.custom_minimum_size = Vector2(0, 44)
		b.add_theme_color_override("font_color", UiKit.readable_ink(UiKit.team_colour()))
		b.pressed.connect(func():
			overlay.queue_free()
			on_retrain.call(id))
		go.add_child(b)
