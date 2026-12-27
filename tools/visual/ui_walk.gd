extends SceneTree
## Walks any screens through any states at any size. Every `shot` is checked (past the window's
## sides, a page with no right margin, one-line words cut short, targets under 44 px on a phone)
## and, in a windowed run, saved as a picture.
##   godot --path . --script tools/visual/ui_walk.gd -- --out PREFIX --size 390x844 --club GEE \
##       --walk open:training,shot:top,press:Trainee_@3,shot:player+open:list,shot:best
## Walks are joined by "+", steps by ",". Steps:
##   club:FRE        a new career with that club (else every walk goes on in the first one)
##   weeks:3         play that many weeks on (before open)
##   event:<tid>     this week's card is that story card
##   text:largest    the text size setting
##   prep:<state>    --prep SCRIPT's `static func run(walk: SceneTree, state: String)` sets the game up
##   hurt:3          my_list[3] is out for three weeks
##   open:<key>      a Router.SCENES screen
##   press:<node>    press the button of that name; "@3" is my_list[3]'s id, "@best", "@young",
##                   "@dual" (two positions), "@learn" (could learn one), "@learning" (is learning one)
##   nth:<start>=<n> press the n-th button whose name starts so (0 = the first)
##   say:<words>     press the first button that reads exactly that ("_" for a space)
##   scroll:<node>   that node to the top of its page
##   foot            the page scrolled to its foot
##   call:<method>   call it on the screen (call:_go=2 passes a whole number, call:_pick=@MID1 the second midfielder's id)
##   shot:<name>     check, and photograph to PREFIX_<name>.png
var gs; var db; var out := "walk"; var club := "GEE"; var W := 390; var H := 844
var scene: Control
var faults := 0
var prep := ""
var lint = null


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	gs = root.get_node("GameState"); db = root.get_node("GameDB")
	gs.autosave_enabled = false
	gs.save_path = "user://ui_walk.save"
	gs.settings_path = "user://ui_walk.cfg"
	var walks := ""
	var cli := OS.get_cmdline_user_args()
	for i in range(cli.size() - 1):
		match str(cli[i]):
			"--out": out = str(cli[i + 1])
			"--club": club = str(cli[i + 1])
			"--walk": walks = str(cli[i + 1])
			"--prep": prep = str(cli[i + 1])
			"--lint": lint = load(str(cli[i + 1])).new()
			"--size":
				W = int(str(cli[i + 1]).get_slice("x", 0)); H = int(str(cli[i + 1]).get_slice("x", 1))
	root.size = Vector2i(W, H)
	DisplayServer.window_set_size(Vector2i(W, H))
	await _wait(6)
	_fresh(club)
	for walk in walks.split("+", false):
		gs.week_events = []
		for step in walk.split(",", false):
			await _step(step.get_slice(":", 0), step.substr(step.find(":") + 1) if step.contains(":") else "")
		if scene != null and is_instance_valid(scene):
			scene.queue_free()
			scene = null
			await _wait(2)
	print("WALK DONE faults ", faults)
	quit(0)


func _fresh(code: String) -> void:
	gs.reset()
	gs.career_seed = 4402
	gs.replay_seed = 4402
	for key in load("res://scripts/ui/FirstVisitIntro.gd").TEXT.keys():
		gs.set_setting("seen_%s_intro" % key, true)
	gs.start_season(code, db.club_list(code))
	gs.tutorials = false
	gs.week_events = []
	for i in 6:
		gs.season_tally[str(gs.my_list[i]["id"])] = {"club": code, "games": 3, "goals": 4, "goals_ha": 4, "disposals": 48, "distance_run": 39600.0, "influence": 120.0, "votes": 0, "bf": 0, "polled": 0, "coaches": 0}


func _who(s: String) -> String:
	if not s.contains("@"):
		return s
	var tag := s.get_slice("@", 1)
	var Rate = load("res://scripts/sim/Rating.gd")
	var pick: Dictionary = gs.my_list[int(tag)] if tag.is_valid_int() else gs.my_list[0]
	for role in ["RUCK", "MID", "DEF", "FWD"]:
		if tag.begins_with(role):
			return s.get_slice("@", 0) + str(gs.my_list.filter(func(q): return str(q.get("role", "")) == role)[int(tag.trim_prefix(role))]["id"])
	for p in gs.my_list:
		if tag == "best" and Rate.ovr(p) > Rate.ovr(pick):
			pick = p
		if tag == "young" and float(p.get("age", 99)) < float(pick.get("age", 99)):
			pick = p
		if (tag == "dual" and str(p.get("role2", "")) not in ["", str(p.get("role", ""))] and gs.open_jobs(p).is_empty()) \
				or (tag == "learn" and not gs.open_jobs(p).is_empty()) or (tag == "learning" and gs.project_job(p) != ""):
			return s.get_slice("@", 0) + str(p["id"])
	return s.get_slice("@", 0) + str(pick["id"])


func _step(verb: String, arg: String) -> void:
	match verb:
		"club":
			club = arg
			_fresh(arg)
		"weeks":
			for i in int(arg):
				gs.advance()
			gs.week_events = []
		"event":
			var who: Dictionary = gs.my_list[4]
			gs.week_events = [gs.story_card(arg, who)]
		"prep":
			await load(prep).run(self, arg)
		"text":
			gs.set_text_size(arg)
		"hurt":
			gs.my_list[int(arg)]["injury_weeks"] = 3
			gs.my_list[int(arg)]["injury_kind"] = "hamstring"
		"open":
			if scene != null and is_instance_valid(scene):
				scene.queue_free()
				await _wait(2)
			scene = load(root.get_node("Router").SCENES.get(arg, arg)).instantiate()
			root.add_child(scene)
			current_scene = scene
			await _wait(70 if DisplayServer.get_name() != "headless" else 10)
		"press", "say", "nth":
			var b := _button(verb, arg)
			if b == null:
				faults += 1
				print("MISSING %s %s" % [verb, arg])
				return
			if b.toggle_mode:
				b.button_pressed = not b.button_pressed
			b.button_down.emit()
			if is_instance_valid(b):
				b.pressed.emit()
			if is_instance_valid(b):
				b.button_up.emit()
			await _wait(24 if DisplayServer.get_name() != "headless" else 6)
		"scroll":
			var t := root.find_child(_who(arg), true, false) as Control
			var sc: Node = t
			while sc != null and not (sc is ScrollContainer):
				sc = sc.get_parent()
			if sc == null:
				print("MISSING scroll ", arg)
				return
			(sc as ScrollContainer).scroll_vertical += int(t.global_position.y - (sc as Control).global_position.y - 8.0)
			await _wait(8)
		"foot":
			for s in root.find_children("*", "ScrollContainer", true, false):
				if (s as Control).is_visible_in_tree():
					(s as ScrollContainer).scroll_vertical = 100000
			await _wait(8)
		"call":
			if arg.contains("=") and arg.contains("@"):
				scene.call(arg.get_slice("=", 0), _who(arg.get_slice("=", 1)))
			elif arg.contains("="):
				scene.call(arg.get_slice("=", 0), int(arg.get_slice("=", 1)))
			else:
				scene.call(arg)
			await _wait(24)
		"wait":
			await _wait(int(arg))
		"shot":
			await _wait(4)
			_look(arg)
			if DisplayServer.get_name() != "headless":
				root.get_viewport().get_texture().get_image().save_png("%s_%s.png" % [out, arg])


func _button(verb: String, arg: String) -> Button:
	if verb == "press":
		var want := _who(arg)
		for b in root.find_children(want, "Button", true, false):
			if (b as Button).is_visible_in_tree():
				return b
		return null
	if verb == "nth":
		var seen := 0
		for b in root.find_children(arg.get_slice("=", 0) + "*", "Button", true, false):
			if (b as Button).is_visible_in_tree():
				if seen == int(arg.get_slice("=", 1)):
					return b
				seen += 1
		return null
	for b in root.find_children("*", "Button", true, false):
		if (b as Button).is_visible_in_tree() and (b as Button).text == arg.replace("_", " "):
			return b
	return null


## On a PC: what stands under the window's foot with no scroll bar in sight to say so.
func _below(s: Node) -> void:
	if W < 680:
		return
	var foot := root.get_visible_rect().size.y; var n := 0; var first := ""
	for c in s.find_children("*", "Control", true, false):
		var k := c as Control
		if not (k is Label or k is Button) or not k.is_visible_in_tree() or k.size.y <= 0 or _first(k) == "" and not k is Button:
			continue
		if k.get_global_rect().end.y <= foot + 1.5:
			continue
		var up := k.get_parent(); var said := false
		while up != null and up is Control:
			if up is ScrollContainer and (up as ScrollContainer).get_v_scroll_bar().visible:
				said = true
				break
			up = up.get_parent()
		if not said:
			n += 1
			if first == "": first = "%s '%s' ends at %.0f of %.0f" % [k.name, _first(k), k.get_global_rect().end.y, foot]
	if n > 0:
		faults += 1
		print("BELOW %dx%d: %d past the foot with no bar: %s" % [W, H, n, first])


## What makes a control as wide as it is: from it down, the child that asks for the most width.
func _widest(k: Control, at: String) -> void:
	var says := PackedStringArray()
	var c := k
	while c != null:
		says.append("%s %.0f" % [c.name, c.get_combined_minimum_size().x])
		var best: Control = null
		for n in c.get_children():
			if n is Control and (n as Control).visible and not (n is ScrollBar) and (best == null or (n as Control).get_combined_minimum_size().x > best.get_combined_minimum_size().x):
				best = n
		c = best
	print("WIDE %s: %s" % [at, " > ".join(says.slice(maxi(0, says.size() - 9)))])


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _look(tag: String) -> void:
	var at := "%dx%d %s" % [W, H, tag]
	var s: Node = scene if scene != null else root
	var w := root.get_visible_rect().size.x
	var over := 0; var tight := 0; var cut := 0; var small := 0; var lap := 0; var nest := 0
	for c in s.find_children("*", "Control", true, false):
		var k := c as Control
		if not k.is_visible_in_tree() or k.size.x <= 0 or k is ScrollBar or _slides(k):
			continue
		var r := k.get_global_rect()
		if r.end.x > w + 1.5 or r.position.x < -1.5:
			over += 1
			if over == 1: _widest(k, at)
			if over <= 5: print("OVER %s: %s %s %.0f..%.0f of %.0f '%s'" % [at, k.get_class(), k.name, r.position.x, r.end.x, w, _said(k)])
		elif r.position.x > 3.0 and r.end.x > w - 5.0:
			tight += 1
			if tight <= 3: print("EDGE %s: %s %s %.0f..%.0f of %.0f needs %.0f '%s'" % [at, k.get_class(), k.name, r.position.x, r.end.x, w, k.get_combined_minimum_size().x, _said(k)])
		if w < 700 and k is Button and not (k as Button).disabled and k.mouse_filter != Control.MOUSE_FILTER_IGNORE and k.size.y < 43.5:
			small += 1
			if small <= 4: print("SMALL %s: %s %.0fx%.0f '%s'" % [at, k.name, k.size.x, k.size.y, _said(k)])
		# A button inside another button: a finger's tap presses both.
		if k is BaseButton and k.mouse_filter != Control.MOUSE_FILTER_IGNORE:
			var out := k.get_parent()
			while out != null and not (out is BaseButton and (out as Control).mouse_filter != Control.MOUSE_FILTER_IGNORE):
				out = out.get_parent()
			if out != null:
				nest += 1
				if nest <= 4: print("NEST %s: %s '%s' stands inside the button %s '%s'" % [at, k.name, _said(k), out.name, _first(out)])
		var l := k as Label
		if l != null and l.text != "" and l.autowrap_mode == TextServer.AUTOWRAP_OFF:
			var need := l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x
			# A label that trims does so at a whole pixel; one that doesn't may run a hair past its box.
			var trims := l.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING or l.clip_text
			if need > (floorf(l.size.x) if trims else l.size.x + 1.0):
				cut += 1
				if cut <= 6: print("CUT %s: %s '%s' needs %.0f has %.0f" % [at, l.name, l.text.left(50), need, l.size.x])
		# A button's words cut short, and a word broken up because its box is narrower than it.
		if (k is Label or k is Button) and str(k.get("text")) != "":
			var f: Font = k.get_theme_font("font"); var fs: int = k.get_theme_font_size("font_size")
			var has: float = k.size.x
			if k is Button:
				var bx: StyleBox = k.get_theme_stylebox("normal")
				has -= bx.get_margin(SIDE_LEFT) + bx.get_margin(SIDE_RIGHT)
			var wraps: bool = int(k.get("autowrap_mode")) != TextServer.AUTOWRAP_OFF
			if wraps or k is Button:
				for word in (str(k.get("text")).replace("\n", " ").split(" ", false) if wraps else str(k.get("text")).split("\n", false)):
					var ww := f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
					if ww > has + 1.0:
						cut += 1
						if cut <= 6: print("CUT %s: %s '%s' needs %.0f has %.0f" % [at, k.name, word.left(50), ww, has])
						break
		# Rows of a list printed over each other, and words that run out of their own box.
		if k is BoxContainer or k is GridContainer or k is FlowContainer:
			var kids := k.get_children().filter(func(n): return n is Control and (n as Control).visible and not (n as Control).top_level and (n as Control).size.x > 2 and (n as Control).size.y > 2)
			for i in range(kids.size() - 1):
				var a := (kids[i] as Control).get_rect(); var b := (kids[i + 1] as Control).get_rect()
				var both := a.intersection(b)
				if both.size.x > 3.0 and both.size.y > 3.0:
					lap += 1
					if lap <= 5: print("LAP %s: in %s, %s over %s by %.0fx%.0f '%s'" % [at, k.name, kids[i].name, kids[i + 1].name, both.size.x, both.size.y, _first(kids[i + 1])])
		if l != null and l.text != "" and l.is_visible_in_tree() and l.get_combined_minimum_size().y > l.size.y + 3.0 and l.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING and not l.clip_text:
			lap += 1
			if lap <= 5: print("LAP %s: %s needs %.0f tall has %.0f '%s'" % [at, l.name, l.get_combined_minimum_size().y, l.size.y, l.text.left(50)])
		# What stands taller than the row or card that holds it: printed over the next one.
		var up := k.get_parent() as Control
		if up != null and (up is Container or up is Button) and not up is ScrollContainer and not up.clip_contents and not k.top_level and k.position.y + k.size.y > up.size.y + 1.5:
			lap += 1
			if lap <= 5: print("LAP %s: %s in %s ends at %.0f of %.0f '%s'" % [at, k.name, up.name, k.position.y + k.size.y, up.size.y, _first(k)])
			if lap <= 5:
				for n in up.get_children():
					if n is Control: print("  KID %s y %.0f h %.0f min %.0f custom %.0f max %.0f" % [n.name, n.position.y, n.size.y, n.get_combined_minimum_size().y, n.custom_minimum_size.y, n.custom_maximum_size.y])
				var g := up
				while g is Control and not g is ScrollContainer:
					print("  UP %s h %.0f min %.0f" % [g.name, g.size.y, g.get_combined_minimum_size().y]); g = g.get_parent() as Control
				if g != null: print("  UP scroll h %.0f" % g.size.y)
	faults += over + tight + cut + lap + nest
	_below(s)
	if lint != null: lint.look(self, W, H, tag)
	print("LOOKED %s: over %d edge %d cut %d small %d lap %d" % [at, over, tight, cut, small, lap])


func _first(n: Node) -> String:
	if n is Label: return (n as Label).text.left(40)
	for l in n.find_children("*", "Label", true, false):
		if (l as Label).text != "": return (l as Label).text.left(40)
	return ""


func _said(k: Control) -> String:
	var t = k.get("text")
	return str(t).left(40) if t != null else ""


func _slides(c: Node) -> bool:
	var p := c.get_parent()
	while p != null:
		if p is ScrollContainer and (p as ScrollContainer).horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED: return true
		if p is Control and (p as Control).clip_contents and not (p is ScrollContainer): return true
		p = p.get_parent()
	return false
