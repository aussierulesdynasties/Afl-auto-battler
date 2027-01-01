class_name FamilyPage
extends RefCounted
## The families page (director, 2026-12-31: "Build it"): every footy family in the league on the
## Club Almanac's Families tab, ours first, each a row that opens its tree in place; and one family
## over any screen, from a player's own page (open). A father stands over his sons, joined by a line,
## with what each man played under his name. A man still in the game is a tap from his profile.
## The families and their words are FamilyTree's. Read-only.

## Families shown at first, and how many more each press of the button adds.
const PAGE := 30
## How far each generation steps in, where a man's dot stands in his step, and its size.
const STEP := 24.0
const DOT_X := 8.0
const DOT := 5.0


## The families as a list under their headings (and one over them all when `headed`), or null with
## none. `host` is where a player's profile opens.
static func families(host: Control, all: Array, headed: bool) -> Control:
	if all.is_empty():
		return null
	var v := UiKit.vbox(UiKit.GAP)
	v.name = "Families"
	var ours := all.filter(func(f): return bool(f["ours"]))
	var rest := all.filter(func(f): return not bool(f["ours"]))
	for part in [["Our families", "OurFamilies", ours], ["Other families", "OtherFamilies", rest]]:
		if (part[2] as Array).is_empty():
			continue
		v.add_child(UiKit.section(str(part[0])) if not headed or ours.is_empty() or part[0] == "Our families" else UiKit.subhead(str(part[0])))
		var list := UiKit.vbox(UiKit.Space.SLIM)
		list.name = str(part[1])
		v.add_child(list)
		_fill(host, v, list, part[2])
	return v


## Adds the next PAGE of `rows` to `list`, and the button for the ones after under it.
static func _fill(host: Control, under: VBoxContainer, list: VBoxContainer, rows: Array) -> void:
	var from := list.get_child_count()
	for i in range(from, mini(from + PAGE, rows.size())):
		list.add_child(_row(host, rows[i], i % 2 == 0))
	if list.get_child_count() >= rows.size():
		return
	var more := UiKit.btn("Show more families", UiKit.BODY)
	more.name = str(list.name) + "More"
	more.custom_minimum_size.y = 44.0
	under.add_child(more)
	under.move_child(more, list.get_index() + 1)
	more.pressed.connect(func():
		more.queue_free()
		under.remove_child(more)
		_fill(host, under, list, rows))


## One family: its name, who is in it and how many, and its tree once opened.
static func _row(host: Control, f: Dictionary, band: bool) -> Control:
	var card := PanelContainer.new()
	card.name = "Family_" + str(f["key"]).validate_node_name()
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	card.add_theme_stylebox_override("panel", StatsSide.row_style("", band))
	var v := UiKit.vbox(0)
	card.add_child(v)
	var head := UiParts.RowButton.new()
	head.name = "FamilyHead"
	head.dress(Color.TRANSPARENT, Color.TRANSPARENT, UiKit.Space.ROOM)
	head.inset(UiKit.Space.ROOM, UiKit.GAP, UiKit.Space.ROOM)
	UiKit.feel(head, "soft")
	var words := UiKit.vbox(0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var name := UiKit.lbl(str(f["name"]), UiKit.NAME, UiKit.TEXT, true)
	name.name = "FamilyName"
	words.add_child(name)
	words.add_child(UiKit.lbl(FamilyTree.first_names(f), UiKit.SECONDARY, UiKit.MUTED))
	head.row.add_child(words)
	var count := UiKit.line("%d players" % (f["men"] as Array).size(), UiKit.SECONDARY, UiKit.MUTED)
	count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.row.add_child(count)
	var fold := UiParts.Fold.new()
	head.row.add_child(fold)
	for c in head.row.find_children("*", "Control", true, false):
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(head)
	var page := MarginContainer.new()
	page.name = "FamilyTree"
	page.visible = false
	for side in [["left", UiKit.Space.ROOM], ["right", UiKit.Space.ROOM], ["bottom", UiKit.Space.PAD]]:
		page.add_theme_constant_override("margin_" + str(side[0]), int(side[1]))
	v.add_child(page)
	head.pressed.connect(func():
		page.visible = not page.visible
		fold.open = page.visible
		if page.visible and page.get_child_count() == 0:
			page.add_child(tree(host, f)))
	return card


## A family's tree: a line a man, each father over his sons.
static func tree(host: Control, f: Dictionary) -> VBoxContainer:
	var v := UiKit.vbox(0)
	v.name = "Tree"
	var men: Array = f["men"]
	for i in range(men.size()):
		var depth := int(men[i][1])
		var h := UiKit.hbox(UiKit.GAP)
		h.name = "Man_%d" % i
		h.add_child(Branch.new(depth, _runs(men, i), i > 0 and depth == 0, i + 1 < men.size() and int(men[i + 1][1]) > depth))
		h.add_child(_man(host, men[i][0]))
		v.add_child(h)
	return v


## For each generation down to man `i`'s own, whether a line in it runs on below him: another man of
## that generation follows before the one over it ends.
static func _runs(men: Array, i: int) -> Array:
	var out := []
	for level in range(int(men[i][1]) + 1):
		var on := false
		for j in range(i + 1, men.size()):
			var d := int(men[j][1])
			if d < level:
				break
			if d == level:
				on = true
				break
		out.append(on)
	return out


## His name (a tap from his profile while he is in the game), what he is to the man over him, and
## what he played.
static func _man(host: Control, m: Dictionary) -> Control:
	# His name's line is a thumb tall: what he played closes up under it.
	var v := UiKit.vbox(-UiKit.GAP)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var top := HFlowContainer.new()
	top.add_theme_constant_override("h_separation", UiKit.Space.ROOM)
	top.add_theme_constant_override("v_separation", 0)
	top.custom_minimum_size.y = Branch.NAME_H
	v.add_child(top)
	var p: Dictionary = m["p"]
	if p.is_empty():
		var name := UiKit.line(str(m["name"]), UiKit.BODY, UiKit.TEXT, true)
		name.name = "ManName"
		name.custom_minimum_size.y = Branch.NAME_H
		name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		top.add_child(name)
	else:
		var b := UiKit.text_action(str(m["name"]), UiKit.BODY)
		b.name = "ManName"
		b.custom_minimum_size = Vector2(0, Branch.NAME_H)
		for state in ["normal", "hover", "pressed", "hover_pressed"]:
			var sb := b.get_theme_stylebox(state) as StyleBoxFlat
			if sb != null:
				sb.content_margin_left = 0.0
				sb.content_margin_right = 0.0
		b.pressed.connect(func(): PlayerSheet.open(host, p, Callable(), []))
		top.add_child(b)
	if str(m["is"]) != "":
		var tie := UiKit.line(str(m["is"]), UiKit.SECONDARY, UiKit.HEAD)
		tie.name = "ManTie"
		tie.custom_minimum_size.y = Branch.NAME_H
		tie.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		top.add_child(tie)
	var told := UiKit.lbl(FamilyTree.told(m), UiKit.SECONDARY)
	told.name = "ManTold"
	v.add_child(told)
	v.add_child(UiKit.spacer(UiKit.Space.CLOSE + UiKit.GAP))
	return v


## `p`'s family over `host`: its tree on a sheet. Returns the sheet's overlay, or null for a man with
## no family in the game.
static func open(host: Control, p: Dictionary) -> Control:
	var f := FamilyTree.of(GameState, p)
	if f.is_empty():
		return null
	var box := UiKit.modal_box(host, 520.0, 0.0)
	var overlay: Control = box["overlay"]
	overlay.name = "FamilySheet"
	UiKit.close_on_outside_tap(box)
	var v: VBoxContainer = box["body"]
	v.add_child(UiKit.sheet_title("The %s family" % f["name"]))
	v.add_child(tree(host, f))
	var close := UiKit.btn("Close", UiKit.NAME)
	close.name = "FamilyClose"
	close.pressed.connect(func(): overlay.queue_free())
	UiParts.foot(box["footer"], null, [close], ScreenLayout.roomy(UiKit.view_width(host), UiKit.view_height(host)))
	return overlay


## The lines of the tree beside one man: his dot, the line in from his father, the ones running past
## him to men further down, and the one down to his sons.
class Branch extends Control:
	## How tall his name's line is: the dot stands in the middle of it.
	const NAME_H := 44.0
	var _depth := 0
	var _on := []
	var _brother := false
	var _sons := false

	func _init(depth: int, on: Array, brother: bool, sons: bool) -> void:
		_depth = depth
		_on = on
		_brother = brother
		_sons = sons
		name = "Branch"
		custom_minimum_size.x = DOT_X + DOT + STEP * depth
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var y := NAME_H * 0.5
		var me := DOT_X + STEP * _depth
		for level in range(_depth):
			if bool(_on[level]):
				_line(Vector2(_x(level), 0.0), Vector2(_x(level), size.y))
		var x := _x(_depth)
		if _depth > 0:
			_line(Vector2(x, y), Vector2(me, y))
		if _depth > 0 or _brother:
			_line(Vector2(x, 0.0), Vector2(x, y))
		if bool(_on[_depth]):
			_line(Vector2(x, y), Vector2(x, size.y))
		if _sons:
			_line(Vector2(me, y), Vector2(me, size.y))
		draw_circle(Vector2(me, y), DOT, UiKit.TEXT, true, -1.0, true)

	## Where the line joining the men of a generation runs: under their father's dot, or through the
	## first generation's own.
	func _x(level: int) -> float:
		return DOT_X + STEP * maxi(level - 1, 0)

	func _line(a: Vector2, b: Vector2) -> void:
		draw_line(a, b, UiKit.OUTLINE, 2.0)
