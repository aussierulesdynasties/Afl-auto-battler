extends RefCounted
## One-off: `mine` states, plus "spill": prints every wrapped label whose lines don't fit its box, and the chain of parents.
static var log_on := false
static var ev: Array = []
static var ids := {}


static func _hear(c: Control) -> void:
	if ids.has(c.get_instance_id()):
		return
	ids[c.get_instance_id()] = ids.size()
	var say := func(what: String) -> void:
		if log_on and is_instance_valid(c) and ev.size() < 60000:
			var bar := ""
			if c is ScrollContainer:
				bar = " bar %s mode %d" % [str((c as ScrollContainer).get_v_scroll_bar().visible), (c as ScrollContainer).vertical_scroll_mode]
			var lines := " lines %d" % (c as Label).get_line_count() if c is Label and what != "min" else ""
			ev.append([c.get_instance_id(), "f%d %s size %.1fx%.1f%s%s" % [Engine.get_process_frames(), what, c.size.x, c.size.y, bar, lines]])
	c.resized.connect(say.bind("resized"))
	c.minimum_size_changed.connect(say.bind("min"))
	c.draw.connect(say.bind("draw"))
	if c is Container:
		(c as Container).sort_children.connect(say.bind("sorted"))
		(c as Container).pre_sort_children.connect(say.bind("sorting"))


static func _dump(walk: SceneTree) -> void:
	var bad: Array = []
	for l: Label in walk.root.find_children("*", "Label", true, false):
		if l.is_visible_in_tree() and l.text != "" and l.autowrap_mode != TextServer.AUTOWRAP_OFF and l.get_line_count() * l.get_line_height() > l.size.y + 3.0:
			bad.append(l)
	print("DUMP bad ", bad.size(), " events ", ev.size(), " frame ", Engine.get_process_frames(), " motion ", load("res://scripts/ui/Feel.gd").motion_on() if load("res://scripts/ui/Feel.gd").has_method("motion_on") else "?")
	for l: Label in bad.slice(0, 2):
		print("BADLABEL '%s' size %s min %s lines %d" % [l.text, l.size, l.get_combined_minimum_size(), l.get_line_count()])
		var p: Node = l
		var depth := 0
		while p is Control and depth < 26:
			var c := p as Control
			print("CHAIN %d %s %s pos %s size %s min %s flags %d/%d" % [depth, c.get_class(), c.name, c.position, c.size, c.get_combined_minimum_size(), c.size_flags_horizontal, c.size_flags_vertical])
			if depth < 6 and c.get_parent() is Container:
				for k in c.get_parent().get_children():
					if k is Control and k != c:
						print("      beside %s %s pos %s size %s min %s vis %s" % [k.get_class(), k.name, k.position, k.size, k.get_combined_minimum_size(), k.visible])
			for e in ev:
				if e[0] == c.get_instance_id():
					print("   E%d %s" % [depth, e[1]])
			p = p.get_parent()
			depth += 1


static func run(walk: SceneTree, state: String) -> void:
	if state == "trace":
		ev.clear(); ids.clear(); log_on = true
		if not walk.has_meta("hears"):
			walk.set_meta("hears", true)
			walk.node_added.connect(func(n: Node) -> void:
				if log_on and n is Control:
					_hear(n))
		return
	if state == "dump":
		_dump(walk)
		log_on = false
		return
	if state == "motion":
		load("res://scripts/ui/Feel.gd").set("test_motion", true)
		return
	if state == "stack":
		var n := 0
		for b: Container in walk.root.find_children("*", "BoxContainer", true, false):
			if not b.is_visible_in_tree():
				continue
			var up: bool = b.vertical
			var end := -INF
			var last: Control = null
			for k in b.get_children():
				var c := k as Control
				if c == null or not c.visible or c.top_level:
					continue
				var at := c.position.y if up else c.position.x
				if at < end - 0.6:
					n += 1
					if n <= 12:
						print("STACK %s: %s ends %.1f, %s starts %.1f | box h %.1f min %.1f | first h %.1f min %.1f" % [walk.root.get_path_to(b), last.name, end, c.name, at, b.size.y, b.get_combined_minimum_size().y, last.size.y, last.get_combined_minimum_size().y])
				end = at + (c.size.y if up else c.size.x)
				last = c
		print("STACKS ", n)
		return
	if state == "boxes":
		var out := 0
		for c: Control in walk.root.find_children("*", "Control", true, false):
			var up := c.get_parent() as Control
			if up == null or not c.is_visible_in_tree() or c.top_level or up is ScrollContainer or c is ScrollBar:
				continue
			if c.position.y + c.size.y > up.size.y + 1.0 and (up is Container or up is Button):
				out += 1
				if out <= 16:
					print("BOX %s in %s: ends %.1f of %.1f | child h %.1f min %.1f | up min %.1f custom %.1f" % [walk.root.get_path_to(c), up.get_class(), c.position.y + c.size.y, up.size.y, c.size.y, c.get_combined_minimum_size().y, up.get_combined_minimum_size().y, up.custom_minimum_size.y])
		print("BOXES ", out)
		return
	if state == "lowoff":
		OS.low_processor_usage_mode = false
		return
	if state == "still":
		load("res://scripts/ui/Feel.gd").set("reduced", true)
		return
	if state.begins_with("pics="):
		var nm := state.get_slice("=", 1)
		if DisplayServer.get_name() == "headless":
			return
		var snap := func(tag: String) -> void:
			walk.root.get_viewport().get_texture().get_image().save_png("%s_%s_%s.png" % [walk.out, nm, tag])
		print("PICS drawn ", Engine.get_frames_drawn(), " frame ", Engine.get_process_frames())
		snap.call("a")
		RenderingServer.force_draw()
		snap.call("b_forced")
		for c: CanvasItem in walk.root.find_children("*", "CanvasItem", true, false):
			c.queue_redraw()
		for i in 4:
			await walk.process_frame
		snap.call("c_redrawn")
		for c: Container in walk.root.find_children("*", "Container", true, false):
			c.queue_sort()
		for i in 8:
			await walk.process_frame
		snap.call("d_resorted")
		return
	if state == "words":
		for l: Label in walk.root.find_children("Words", "Label", true, false):
			if l.is_visible_in_tree():
				var f := l.get_theme_font("font")
				print("WORDS '%s' x %.2f w %.2f text %.2f lines %d h %.1f need %d scale %.3f" % [l.text, l.global_position.x, l.size.x, f.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x, l.get_line_count(), l.size.y, l.get_line_count() * l.get_line_height(), l.get_global_transform().get_scale().x])
		return
	if state != "spill":
		var mine := "res://tools/visual/prep_mine.gd"
		await load(mine if FileAccess.file_exists(mine) else "D:/Temp/claude/s/306454430378/scratchpad/capbranch/prep/mine.gd").run(walk, state)
		return
	for l: Label in walk.root.find_children("*", "Label", true, false):
		if not l.is_visible_in_tree() or l.text == "" or l.autowrap_mode == TextServer.AUTOWRAP_OFF:
			continue
		var need := l.get_line_count() * l.get_line_height()
		if need > l.size.y + 3.0:
			print("SPILL '%s' w %.1f lines %d need %d has %.1f cached %.1f" % [l.text.left(40), l.size.x, l.get_line_count(), need, l.size.y, l.get_combined_minimum_size().y])
			var p: Node = l
			for i in 6:
				p = p.get_parent()
				print("     %s %s size %.1f min %.1f" % [p.get_class(), p.name, (p as Control).size.y, (p as Control).get_combined_minimum_size().y])
