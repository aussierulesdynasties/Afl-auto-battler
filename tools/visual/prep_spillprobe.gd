extends RefCounted
## One-off: `mine` states, plus "spill": prints every wrapped label whose lines don't fit its box, and the chain of parents.
static func run(walk: SceneTree, state: String) -> void:
	if state == "motion":
		load("res://scripts/ui/Feel.gd").set("test_motion", true)
		return
	if state == "words":
		for l: Label in walk.root.find_children("Words", "Label", true, false):
			if l.is_visible_in_tree():
				var f := l.get_theme_font("font")
				print("WORDS '%s' x %.2f w %.2f text %.2f lines %d h %.1f need %d scale %.3f" % [l.text, l.global_position.x, l.size.x, f.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x, l.get_line_count(), l.size.y, l.get_line_count() * l.get_line_height(), l.get_global_transform().get_scale().x])
		return
	if state != "spill":
		await load("D:/Temp/claude/s/306454430378/scratchpad/capbranch/prep/mine.gd").run(walk, state)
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
