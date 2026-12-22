extends SceneTree
## Scratch: where a body changes its speed or way faster than a man can. Not committed.
func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	await process_frame
	var gdb = root.get_node("GameDB")
	var gs = root.get_node("GameState")
	gs.autosave_enabled = false
	var squad = load("res://scripts/sim/Squad.gd")
	var fv = load("res://scripts/ui/FormationView.gd")
	var d = load("res://scripts/sim/brain/BrainData.gd").load_shipped()
	if OS.get_environment("BEND") != "":
		d.rules["body"]["bend_push_mps2"]["value"] = float(OS.get_environment("BEND"))
	var bp = load("res://scripts/sim/brain/BrainPlayer.gd")
	var bw = load("res://scripts/sim/brain/BrainWorld.gd")
	var g = load("res://scripts/sim/brain/BrainGround.gd").named("MCG", d)
	var sides: Array = []
	for n in 2:
		var code: String = ["COL", "BRL"][n]
		var sq = squad.new(gdb.club_name(code), gdb.club_list(code), n == 0, code)
		sides.append(fv.assign(sq.ground, sq.bench).map(func(e):
			var c: Dictionary = (e as Dictionary).duplicate()
			c["player"] = (c["player"] as Dictionary).duplicate(true)
			return c))
	var first := int(OS.get_environment("SEED0"))
	var count := {}
	var worst := {}
	var steps := 0
	var moving := 0
	for k in int(OS.get_environment("SEEDS")):
		var ms: Array = bp.both_sides(d, sides[0], sides[1])
		var w = bw.make(d, g, sides[0], sides[1], first + k, ms, null, true)
		var prev: Array = []
		for i in 36:
			prev.append(w.men[i]["move"].vel)
		var st := 0
		while w.ok() and w.over == "" and st < 1200:
			w.step()
			st += 1
			for i in 36:
				var mv = w.men[i]["move"]
				var v: Vector2 = mv.vel
				var was: Vector2 = prev[i]
				prev[i] = v
				if v == Vector2.ZERO and was == Vector2.ZERO:
					continue
				moving += 1
				var a := (v - was).length() / 0.025
				var on: float = (mv.top - was.length()) / mv.tau
				if a > maxf(6.0, on) * 1.1 + 0.05:
					var kind := "%s %s" % [w.job_of(i) if w.job_of(i) != "" else "none", "stops" if v == Vector2.ZERO else ("slows" if v.length() < was.length() - 0.01 else "turns")]
					if w.ball.holder == i:
						kind = "HAS BALL " + kind
					if i == 11 or i == 29:
						kind = "RUCK " + kind
					var near := INF
					for o in 36:
						if o != i:
							near = minf(near, (w.men[o]["move"].pos as Vector2).distance_to(mv.pos))
					kind += " (shoulder to shoulder)" if near < 0.46 else ""
					count[kind] = int(count.get(kind, 0)) + 1
					if a > float(worst.get(kind, 0.0)):
						worst[kind] = a
		steps += st
		if not w.ok():
			print("FAILED %d %s" % [first + k, str(w.problems)])
	print("STEPS %d man-steps moving %d" % [steps, moving])
	var keys := count.keys()
	keys.sort_custom(func(a, b): return count[a] > count[b])
	for kind in keys:
		print("JUMP %-52s %5d  hardest %.0f m/s2" % [kind, count[kind], worst[kind]])
	quit(0)
