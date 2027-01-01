class_name HallNight
extends RefCounted
## The night a man you coached goes into the Australian Football Hall of Fame (HallOfFame.gd), in a sheet
## over the Hub: who went in and what each of them did, what the ones you coached said about you, and who
## missed out. The one who rates you highest asks you to give a speech about him, with a card for each thing
## you can talk about. The Hub opens it once by itself and keeps a button for it until it is answered.

const SHEET := "HallNight"


## Whether the Hub opens it by itself: it has come and has never been opened.
static func opens_itself() -> bool:
	return HallOfFame.waiting(GameState) and str(HallOfFame.book(GameState)["night"]["state"]) == "due"


## Opens it over `host`; `done` runs once it is closed.
static func open(host: Control, done: Callable) -> Control:
	if not HallOfFame.waiting(GameState):
		return null
	var n: Dictionary = HallOfFame.book(GameState)["night"]
	if str(n["state"]) == "due":
		n["state"] = "opened"
		GameState.mark_dirty()
	var box := UiKit.modal_box(host, 680.0, 0.0)
	var overlay: Control = box["overlay"]
	overlay.name = SHEET
	_fill(box, done, "")
	return overlay


static func _fill(box: Dictionary, done: Callable, said: String) -> void:
	var v: VBoxContainer = box["body"]
	var footer: VBoxContainer = box["footer"]
	UiKit.clear(v)
	UiKit.clear(footer)
	v.add_theme_constant_override("separation", UiKit.Space.PAD)
	var n: Dictionary = HallOfFame.book(GameState)["night"]
	v.add_child(UiKit.sheet_title("The %s night" % HallOfFame.CALLED))
	var rows: Array = n["in"].map(func(id): return HallOfFame.member(GameState, str(id)))
	# The man who asked you to speak comes last: the question is about him.
	rows.sort_custom(func(a, b): return str(a["id"]) != str(n["asks"]) and str(b["id"]) == str(n["asks"]))
	for r in rows:
		v.add_child(_man(r, str(r["id"]) != str(n["asks"]) and HallOfFame.is_yours(GameState, r)))
	if str(n["missed"]) != "":
		v.add_child(_snub(HallOfFame.member(GameState, str(n["missed"]))))
	var asks := str(n["asks"])
	if said != "":
		var l := UiKit.lbl(said, UiKit.BODY, UiKit.TEXT, true)
		l.name = "HallSaid"
		v.add_child(l)
	elif asks != "":
		var row := HallOfFame.member(GameState, asks)
		var ask := UiKit.lbl(HallOfFame.ask_line(GameState, row), UiKit.BODY, UiKit.TEXT, true)
		ask.name = "HallAsks"
		v.add_child(ask)
		for i in (n["options"] as Array).size():
			v.add_child(_answer(row, n["options"][i], i, box, done))
	var end := asks == "" or said != ""
	var b := UiKit.btn("Done", UiKit.NAME, true) if end else UiKit.text_action("Decide later")
	b.name = "HallDone" if end else "HallLater"
	b.custom_minimum_size = Vector2(0, 48)
	b.pressed.connect(func():
		if end:
			HallOfFame.finish(GameState)
			GameState.mark_dirty()
		_close(box["overlay"], done))
	footer.add_child(b)


static func _close(overlay: Control, done: Callable) -> void:
	overlay.name = SHEET + "Gone"
	overlay.queue_free()
	if done.is_valid():
		done.call()


## One who went in: his club's crest, his name, what he did and, for a man of yours, what he said.
static func _man(row: Dictionary, speaks: bool) -> Control:
	var v := UiKit.vbox(UiKit.GAP)
	v.name = "HallMan_%s" % row["id"]
	var club := str(row["club"])
	var h := UiKit.hbox(UiKit.Space.ROOM)
	h.add_child(UiKit.club_marker(club, 34.0))
	var name := UiKit.lbl(str(row["name"]), UiKit.HEADING, UiKit.club_name_colour(UiKit.club_ink(club)), true)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(name)
	v.add_child(h)
	v.add_child(UiKit.lbl(HallOfFame.about(row), UiKit.BODY))
	var said := HallOfFame.thanks(GameState, row) if speaks else ""
	if said != "":
		var l := UiKit.lbl(said, UiKit.BODY)
		l.name = "HallThanks"
		v.add_child(l)
	return v


static func _snub(row: Dictionary) -> Control:
	var v := UiKit.vbox(UiKit.Space.THIN)
	v.name = "HallMissed"
	v.add_child(UiKit.subhead("Who missed out"))
	v.add_child(UiKit.lbl("%s \"%s\" %s wrote in %s." % [HallOfFame.missed_line(row), HallOfFame.snub_quote(row).trim_suffix(".") \
			+ ("," if HallOfFame.snub_quote(row).ends_with(".") else ""), MediaConference.JOURNALISTS["muckraker"]["name"],
			MediaConference.JOURNALISTS["muckraker"]["outlet"]], UiKit.BODY))
	return v


## One thing to talk about: its button over the fact behind it and what it does.
static func _answer(row: Dictionary, o: Dictionary, i: int, box: Dictionary, done: Callable) -> Control:
	var b := UiParts.answer_button(str(o["words"]))
	b.name = "HallSpeak_%d" % i
	b.pressed.connect(func():
		var said := HallOfFame.speak(GameState, i)
		if said == "":
			return
		GameState.mark_dirty()
		GameState.autosave()
		_fill.call_deferred(box, done, said))
	var under := []
	if str(o["about"]) != "":
		under.append(UiKit.lbl(str(o["about"]), UiKit.BODY))
	var does := HallOfFame.does(GameState, row, str(o["kind"]))
	# With nothing to lose there is no second column to stand empty.
	if (does["cost"] as Array).is_empty():
		for g in does["gain"]:
			under.append(UiParts.stake(g[0], g[1], g[2], UiKit.stake_ink("Gain")))
	else:
		under.append(UiParts.stakes(does["gain"], does["cost"], true))
	return UiParts.answer_box(b, under)


## The Hub's button for it while it waits.
static func button(host: Control, done: Callable) -> Button:
	var b := UiKit.btn("%s night" % HallOfFame.CALLED, UiKit.NAME, true)
	b.name = "HallNightButton"
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.custom_minimum_size = Vector2(0, 48)
	b.pressed.connect(func(): open(host, done))
	return b


## Back closes it, as Decide later or Done does. True when it was open.
static func back(host: Control) -> bool:
	var o := host.get_node_or_null(SHEET)
	if o == null:
		return false
	for called in ["HallLater", "HallDone"]:
		var b := o.find_child(called, true, false) as Button
		if b != null:
			b.pressed.emit()
			return true
	return true


# ---------------------------------------------------------------------------
# In the Club Almanac
# ---------------------------------------------------------------------------

## Everyone in it, a year to a row, newest first: a tap opens what each of them did. Null while it is empty.
## `opened` keeps which years stand open (year -> bool).
static func all(opened: Dictionary) -> Control:
	var rows := HallOfFame.members(GameState)
	if rows.is_empty():
		return null
	var v := UiKit.vbox(UiKit.GAP)
	v.name = "HallOfFame"
	v.add_child(UiKit.section(HallOfFame.CALLED))
	var list := UiKit.vbox(UiKit.Space.SLIM)
	v.add_child(list)
	var years := {}
	for r in rows:
		var y := int(r["inducted"])
		if not years.has(y):
			years[y] = []
		years[y].push_front(r)
	for y in years:
		if not opened.has(y):
			opened[y] = y == years.keys()[0]
		list.add_child(_year(y, years[y], list.get_child_count() % 2 == 0, opened))
	return v


static func _year(year: int, rows: Array, band: bool, opened: Dictionary) -> Control:
	var card := PanelContainer.new()
	card.name = "HallYear_%d" % year
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	card.add_theme_stylebox_override("panel", StatsSide.row_style("", band))
	var v := UiKit.vbox(0)
	card.add_child(v)
	var fold := UiParts.Fold.new()
	var head := UiParts.RowButton.new()
	head.name = "HallHead_%d" % year
	head.dress(Color.TRANSPARENT, Color.TRANSPARENT, UiKit.Space.ROOM)
	head.inset(UiKit.Space.ROOM, UiKit.GAP, UiKit.Space.ROOM)
	UiKit.feel(head, "soft")
	var when := UiKit.figure(str(year), UiKit.NUMBER)
	when.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.row.add_child(when)
	var who := UiKit.lbl(HallOfFame.names(rows), UiKit.BODY, UiKit.TEXT, true)
	who.name = "HallNames"
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.row.add_child(who)
	head.row.add_child(fold)
	for c in head.row.find_children("*", "Control", true, false):
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(head)
	var page := MarginContainer.new()
	page.name = "HallPage"
	for side in [["left", UiKit.Space.ROOM], ["right", UiKit.Space.ROOM], ["bottom", UiKit.Space.PAD]]:
		page.add_theme_constant_override("margin_" + str(side[0]), int(side[1]))
	var men := UiKit.vbox(UiKit.Space.PAD)
	for r in rows:
		men.add_child(_man(r, false))
	page.add_child(men)
	v.add_child(page)
	var show := func(open: bool) -> void:
		opened[year] = open
		fold.open = open
		page.visible = open
	show.call(bool(opened[year]))
	head.pressed.connect(func(): show.call(not page.visible))
	return card
