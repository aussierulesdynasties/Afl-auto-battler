class_name DocumentarySheet
extends RefCounted
## The TV show about our season (Documentary), over the off-season page the first time it opens: what
## was in it, a scene a line, then what came of it, and Done.


## Opens it over `host`; `done` runs once it is closed. Null when there is no show to read about.
static func open(host: Control, done: Callable) -> Control:
	var show := Documentary.unseen(GameState)
	if show.is_empty():
		return null
	var box := UiKit.modal_box(host, 680.0, 0.0)
	var overlay: Control = box["overlay"]
	overlay.name = "DocumentaryShow"
	var v: VBoxContainer = box["body"]
	v.add_child(UiKit.club_heading(GameState.my_club, null, UiKit.SECONDARY, 18.0))
	var title := UiKit.lbl("%s went on TV last night" % Documentary.show_name(GameState.my_club), UiKit.TITLE, UiKit.TEXT, true)
	title.name = "ShowTitle"
	title.add_theme_font_override("font", UiKit.DISPLAY)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(title)
	var names := NameInk.from_lists(GameState.season.lists)
	var scenes: Array = (show["scenes"] as Array).map(func(s): return Documentary.line(s, true))
	_part(v, "ShowScenes", "What was in the show", scenes if not scenes.is_empty() else [Documentary.QUIET], names)
	var came := Documentary.came_of_it(GameState)
	if not came.is_empty():
		_part(v, "ShowAfter", "What came of it", came, names)
	var ok := UiKit.btn("Done", UiKit.NAME, true)
	ok.name = "ShowDone"
	ok.custom_minimum_size = Vector2(0, 48)
	ok.pressed.connect(func() -> void:
		show["seen"] = true
		GameState.mark_dirty()
		overlay.name = "DocumentaryShowGone"
		overlay.queue_free()
		done.call())
	(box["footer"] as VBoxContainer).add_child(ok)
	return overlay


static func _part(v: VBoxContainer, called: String, head: String, lines: Array, names: Dictionary) -> void:
	var part := UiKit.vbox(UiKit.Space.TIGHT)
	part.name = called
	part.add_child(UiKit.lbl(head, UiKit.NAME, UiKit.label_ink(), true))
	for one in lines:
		var words := NameInk.label(str(one), names, UiKit.BODY, UiKit.TEXT)
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		part.add_child(UiParts.point(words))
	v.add_child(part)


## Is it open over `host`?
static func is_open(host: Control) -> bool:
	return host.get_node_or_null("DocumentaryShow") != null


## Back closes it. True when it was open.
static func back(host: Control) -> bool:
	var o := host.get_node_or_null("DocumentaryShow")
	if o == null:
		return false
	(o.find_child("ShowDone", true, false) as Button).pressed.emit()
	return true
