extends SceneTree
## Scratch: who leaves his man for the kick (with the Interceptor DNA or only a good reader), and who comes out from in front at the man
## with it (sure of him, or as he can kick the goal), and what came of it.
## Not committed. godot --headless --path . --script tests/_scratch_asks.gd -- SYD MEL MCG 47000 15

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
		sides.append(fv.assign(sq.ground, sq.bench))
	for k in many:
		var ms: Array = bp.both_sides(d, sides[0], sides[1], {})
		var w = bw.make(d, g, sides[0], sides[1], from + k, ms, null, true)
		var names: Array = w.men.map(func(m): return str(m["player"].get("real_name", m["player"].get("name", ""))))
		var was: Array = []
		var on: Array = []
		for i in 36:
			was.append("")
			on.append(-1)
		var out: Array = []   # [kind, i, h, t, gap, what came of it]
		var told := 0
		var st := 0
		while w.ok() and w.over == "" and st < 1200:
			w.step()
			st += 1
			var h: int = w._holder if w.ball.mode == 4 else -1
			for i in 36:
				var m = ms[i]
				var now := str(m.job)
				if now != str(was[i]) and h >= 0:
					var goal: Vector2 = g.goal_centre(-1 if i < 18 else 1)
					var his: Vector2 = w._pos(i)
					var at: Vector2 = w._pos(h)
					if now == "press" and (i < 18) != (h < 18) and int(m._whom[i]) != h and int(on[i]) != h \
							and his.distance_to(at) > 3.0 and his.distance_to(goal) < at.distance_to(goal):
						out.append(["RANGE" if "can kick the goal" in str(m.why) else ("BACKUP" if "backing up" in str(m.why) else "SURE"), i, h, w.now(), his.distance_to(at), "nothing"])
					elif now == "intercept":
						out.append(["ICPT", i, h, w.now(), his.distance_to(at), "dna" if m._dna.holds(m._id, "Interceptor") else "reader"])
				was[i] = now
				on[i] = int((m._shared["on"] as Dictionary).get(i, -1))
			while told < w.happenings.size():
				var e: Dictionary = w.happenings[told]
				told += 1
				if str(e["kind"]) in ["tackle", "broken_tackle"]:
					for o in out:
						if o[0] != "ICPT" and int(o[1]) == int(e["i"]) and str(o[5]) == "nothing" and float(e["t"]) - float(o[3]) < 2.0:
							o[5] = "held him" if str(e["kind"]) == "tackle" else "broken"
		for o in out:
			print("%s %d at %.2f %s (%.0f) %s %.1f m: %s" % [o[0], from + k, float(o[3]) - w.throw_step * 0.025, names[int(o[1])],
					float(w._roster[int(o[1])]["reading_play"]), names[int(o[2])], o[4], o[5]])
		print("END %d %s" % [from + k, w.over if w.ok() else str(w.problems)])
	quit()
