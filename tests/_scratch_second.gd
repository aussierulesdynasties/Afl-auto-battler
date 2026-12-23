extends SceneTree
## Scratch (second man at a tackle), from: how long the man with the ball keeps it, against when the first and the second man going at him would get a hand on
## him (the minds' own reckoning, _goers). Not committed.
## godot --headless --path . --script tests/_scratch_keeps.gd -- SYD MEL MCG 47000 15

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
		var seed_at := from + k
		var ms: Array = bp.both_sides(d, sides[0], sides[1], {})
		var w = bw.make(d, g, sides[0], sides[1], seed_at, ms, null, true)
		var names: Array = w.men.map(func(m): return str(m["player"].get("real_name", m["player"].get("name", ""))))
		var open := {}     # man backing up -> [from, holder, far then, nearest since, what came of it, last seen backing up]
		var out: Array = []
		var heard := 0
		var st := 0
		while w.ok() and w.over == "" and st < 1200:
			w.step()
			st += 1
			var h: int = w._holder
			for i in 36:
				var backs: bool = "backing up" in str(ms[i].why) and str(ms[i].job) == "press"
				if backs and not open.has(i) and h >= 0:
					open[i] = [w.now(), h, w._pos(i).distance_to(w._pos(h)), INF, "", w.now()]
				if open.has(i):
					var r: Array = open[i]
					if backs:
						r[5] = w.now()
					r[3] = minf(r[3], w._pos(i).distance_to(w._pos(int(r[1]))))
					if w.now() - float(r[5]) > 1.5:
						out.append([i] + r)
						open.erase(i)
			while heard < w.happenings.size():
				var e: Dictionary = w.happenings[heard]
				heard += 1
				for i in open:
					if str(e["kind"]) in ["tackle", "broken_tackle", "handball", "kick", "spill", "free", "ball_up", "gather"]:
						open[i][4] += " %s:%s@%.2f(%.1f)" % [e["kind"], names[int(e["i"])].get_slice(" ", names[int(e["i"])].get_slice_count(" ") - 1) if int(e["i"]) >= 0 else "-", float(e["t"]) - 0.43,
								w._pos(i).distance_to(w._pos(int(open[i][1])))]
		if not w.ok():
			print("BAD %d %s" % [seed_at, str(w.problems)])
		for i in open:
			out.append([i] + open[i])
		for r in out:
			print("SECOND %d %s (%s) backs up on %s from %.2f, %.1f m off, nearest %.1f |%s | ends %s %.2f" % [seed_at, names[int(r[0])],
					"TWR" if ms[int(r[0])]._dna.holds(ms[int(r[0])]._id, "Two Way Runner") else "-", names[int(r[2])], float(r[1]) - 0.43, r[3], r[4], r[5], w.over, w.now() - 0.43])
		print("END %d %s %.2f" % [seed_at, w.over, w.now()])
	quit(0)
