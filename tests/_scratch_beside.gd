extends SceneTree
## Scratch: at each gather, how far the nearest of theirs is, and 0.35, 0.7, 1.05 and 1.4 s on; when the first of
## theirs has a go at him; and how a set tagger keeps with his man. Not committed.
## [TAG="Tom Sparrow>Chad Warner@IR"] godot --headless --path . --script tests/_scratch_beside.gd -- SYD MEL MCG 47000 40

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var gdb = root.get_node("GameDB")
	root.get_node("GameState").autosave_enabled = false
	var squad = load("res://scripts/sim/Squad.gd")
	var fv = load("res://scripts/ui/FormationView.gd")
	var d = load("res://scripts/sim/brain/BrainData.gd").load_shipped()
	var bp = load("res://scripts/sim/brain/BrainPlayer.gd")
	var bw = load("res://scripts/sim/brain/BrainWorld.gd")
	var g = load("res://scripts/sim/brain/BrainGround.gd").named(args[2], d)
	var from: int = int(OS.get_environment("SEED0")) if OS.get_environment("SEED0") != "" else int(args[3])
	var many: int = int(OS.get_environment("SEEDS")) if OS.get_environment("SEEDS") != "" else int(args[4])
	var sides: Array = []
	for n in 2:
		var sq = squad.new(gdb.club_name(args[n]), gdb.club_list(args[n]), n == 0, args[n])
		sides.append(fv.assign(sq.ground, sq.bench).map(func(e):
			var c: Dictionary = (e as Dictionary).duplicate()
			c["player"] = (c["player"] as Dictionary).duplicate(true)
			return c))
	var tags := {}
	var pair := OS.get_environment("TAG").replace("_", " ").replace("+", ">")
	if pair != "":
		var ids := ["", ""]
		for q in 2:
			for sd in sides:
				for e in sd:
					if str(e["player"].get("real_name", e["player"].get("name", ""))) == pair.get_slice("@", 0).get_slice(">", q):
						ids[q] = str(e["player"]["id"])
		tags[ids[0]] = ids[1]
		for sd in sides:
			var mine = null
			var there = null
			for e in sd:
				if str(e["player"]["id"]) == ids[0]:
					mine = e
				if not bool(e.get("bench", false)) and str(e["slot"]["key"]) == pair.get_slice("@", 1):
					there = e
			if mine != null and mine != there:
				var p = mine["player"]
				mine["player"] = there["player"]
				there["player"] = p
	var only := OS.get_environment("SEEDLIST").split(",", false)
	if not only.is_empty():
		many = only.size()
	for each in many:
		var k: int = int(only[each]) - from if not only.is_empty() else each
		var ms: Array = bp.both_sides(d, sides[0], sides[1], tags)
		var w = bw.make(d, g, sides[0], sides[1], from + k, ms, null, true)
		var names: Array = w.men.map(func(m): return str(m["player"].get("real_name", m["player"].get("name", ""))).get_slice(" ", 1))
		var ids: Array = w.men.map(func(m): return str(m["player"]["id"]))
		var tagger := -1
		var tagged := -1
		for t in tags:
			tagger = ids.find(str(t))
			tagged = ids.find(str(tags[t]))
		var heard := 0
		var got := {}      # the gather being watched
		var st := 0
		var cable: Array = []
		var worst := ""
		var did: Array = []     # [seconds from the throw, what the tagger was doing, who had it]
		var worst_at := 0.0
		var close_at := 0.0     # when he was last within 1.5 m of his man before the widest
		var close_was := 0.0
		var after_hit := false
		var by := ""
		while w.ok() and w.over == "" and st < 1200:
			w.step()
			st += 1
			var pos: Callable = func(i): return w.men[i]["move"].pos
			if tagger >= 0:
				cable.append(pos.call(tagger).distance_to(pos.call(tagged)))
				if float(cable[-1]) < 1.5:
					close_was = w.now() - w.throw_step * 0.025
				var who := int(w.ball.holder) if int(w.ball.mode) == 4 else -1
				var doing := "%s/%s" % [ms[tagger].job, "loose" if who < 0 else ("his man" if who == tagged else ("himself" if who == tagger else ("ours" if (who < 18) == (tagger < 18) else "theirs")))]
				if did.is_empty() or str(did[-1][1]) != doing:
					did.append([w.now() - w.throw_step * 0.025, doing, cable[-1]])
				if cable[-1] >= float(cable.max()):
					var has := int(w.ball.holder) if int(w.ball.mode) == 4 else -1
					worst_at = w.now() - w.throw_step * 0.025
					close_at = close_was
					worst = "at %.2f job %s ball %s: %s" % [w.now() - w.throw_step * 0.025, ms[tagger].job, "loose" if has < 0 else ("his man" if has == tagged else ("himself" if has == tagger else ("ours" if (has < 18) == (tagger < 18) else "theirs"))), str(ms[tagger].why).left(80)]
			while heard < w.happenings.size():
				var h: Dictionary = w.happenings[heard]
				heard += 1
				match str(h["kind"]):
					"hitout":
						by = "tap"
						after_hit = true
					"handball", "spill":
						by = str(h["kind"])
					"landing":
						by += "+ground" if not by.ends_with("ground") else ""
					"broken_tackle", "tackle":
						if not got.is_empty() and float(got["go"]) < 0.0:
							got["go"] = (st - int(got["st"])) * 0.025
							got["go_by"] = int(h["i"])
					"gather":
						if not got.is_empty():
							_say(got, from + k, names, "passed on")
						var i := int(h["i"])
						var near := -1
						for j in 36:
							if (j < 18) != (i < 18) and (near < 0 or pos.call(j).distance_to(pos.call(i)) < pos.call(near).distance_to(pos.call(i))):
								near = j
						got = {"st": st, "i": i, "j": near, "gaps": [pos.call(near).distance_to(pos.call(i))], "by": by, "go": -1.0, "go_by": -1,
								"tag": i == tagged, "any": []}
			if not got.is_empty() and (got["gaps"] as Array).size() < 5 and st - int(got["st"]) == 14 * (got["gaps"] as Array).size():
				if int(w.ball.mode) == 4 and int(w.ball.holder) == int(got["i"]):
					(got["gaps"] as Array).append(pos.call(int(got["j"])).distance_to(pos.call(int(got["i"]))))
					var any := INF
					for j in 36:
						if (j < 18) != (int(got["i"]) < 18):
							any = minf(any, pos.call(j).distance_to(pos.call(int(got["i"]))))
					(got["any"] as Array).append(any)
			if tagger >= 0 and st % 20 == 0 and OS.get_environment("TRACE") == "1":
				print("CABLE %d %.2f gap %.2f %s" % [from + k, w.now() - w.throw_step * 0.025, cable[-1], ms[tagger].job])
		if not got.is_empty():
			_say(got, from + k, names, w.over)
		if tagger >= 0:
			var at_most: float = cable.max()
			print("TAGGED %d worst gap %.2f %s" % [from + k, at_most, worst])
			var line := ""
			for e in did.size():
				var until: float = did[e + 1][0] if e + 1 < did.size() else INF
				if until > close_at - 0.7 and float(did[e][0]) <= worst_at:
					line += " | %.2f %s (%.1f m)" % did[e]
			print("BEFORE %d last close %.2f%s" % [from + k, close_at, line])
		if not w.ok():
			print("BAD %d %s" % [from + k, str(w.problems)])
		print("END %d %s %.2f" % [from + k, w.over, w.now() - w.throw_step * 0.025])
	quit(0)


func _say(got: Dictionary, s: int, names: Array, how: String) -> void:
	print("BESIDE %d %s %s by %s nearest %s gaps %s any %s go %.2f by %s %s" % [s, "TAGGED" if got["tag"] else "-", names[int(got["i"])], got["by"], names[int(got["j"])],
			",".join((got["gaps"] as Array).map(func(x): return "%.2f" % x)), ",".join((got["any"] as Array).map(func(x): return "%.2f" % x)) if not (got["any"] as Array).is_empty() else "-",
			float(got["go"]), names[int(got["go_by"])] if int(got["go_by"]) >= 0 else "-", how.replace(" ", "_")])
