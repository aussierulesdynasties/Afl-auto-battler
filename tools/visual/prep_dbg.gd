extends RefCounted
static func run(walk: SceneTree, state: String) -> void:
	var tb: Node = null
	for n in walk.root.find_children("*", "", true, false):
		if n.has_method("set_raised"): tb = n
	if state == "hit":
		tb.call("_tap", str(tb.side()["FWD"][0]), "FWD:0")
		for i in 8: await walk.process_frame
		tb.set_raised(true, false)
		for i in 8: await walk.process_frame
		var n := 0
		print("HIT slot %s sheet %s lift %s full %s" % [tb._slot.get_global_rect(), tb._sheet.get_global_rect(), tb._lift, tb.lift_full()])
		for k in tb._sheet.find_children("*", "Control", true, false):
			if k.is_visible_in_tree() and not str(k.get_path()).contains("Card_"): print("HIT kid %s %s %s" % [k.name, k.get_class(), k.get_global_rect()])
		for c: Control in tb.find_children("Card_*", "Button", true, false):
			if not c.is_visible_in_tree(): continue
			var at := c.get_global_rect().get_center()
			var m := InputEventMouseMotion.new(); m.position = at; m.global_position = at
			walk.root.push_input(m); await walk.process_frame
			var h := walk.root.gui_get_hovered_control()
			var up := ""; var k: Node = h
			for i in 7:
				if k == null: break
				up += "%s(%s) < " % [k.name, k.get_class()]; k = k.get_parent()
			print("HIT %s %s -> %s" % [c.name, c.get_global_rect(), up]); n += 1
			if n >= 5: break
	else:
		for b: Control in tb.find_children("*", "Button", true, false):
			if not b.is_visible_in_tree(): continue
			var box := b.get_global_rect()
			for l: Label in b.find_children("*", "Label", true, false):
				if l.is_visible_in_tree() and not box.grow(0.5).encloses(l.get_global_rect()):
					print("OUT %s %s '%s' %s in %s" % [b.name, l.name, l.text, l.get_global_rect(), box])
		for b: Control in walk.root.find_children("Card_*", "Button", true, false).slice(0, 4):
			for l: Label in b.find_children("*", "Label", true, false):
				print("ROW %s h%.0f %s '%s' y%.1f h%.1f" % [b.name, b.size.y, l.name, l.text, l.global_position.y - b.global_position.y, l.size.y])
