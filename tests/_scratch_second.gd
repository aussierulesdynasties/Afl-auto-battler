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
		var last := {}      # who last meant to back up a tackle, and when
		var got := {}       # "tackle:man" -> [when, tackler, nearest he gets]
		var heard := 0
		var st := 0
		var caught := -1
		while w.ok() and w.over == "" and st < 1200:
			w.step()
			st += 1
			for i in 36:
				if "backing up" in str(ms[i].why) and str(ms[i].job) == "press":
					last[i] = w.now()
			for key in got:
				var r: Array = got[key]
				if w.now() - float(r[0]) <= 1.0:
					r[2] = minf(r[2], (w.men[int(r[3])]["move"].pos as Vector2).distance_to(w.men[int(r[4])]["move"].pos))
			while heard < w.happenings.size():
				var h: Dictionary = w.happenings[heard]
				heard += 1
				if str(h["kind"]) != "tackle":
					continue
				var by := int(h["i"])
				var him: int = w._holder
				for i in last:
					if i != by and (i < 18) != (him < 18) and w.now() - float(last[i]) < 1.5:
						got["%.2f:%d" % [w.now(), i]] = [w.now(), by, (w.men[i]["move"].pos as Vector2).distance_to(w.men[him]["move"].pos), i, him,
								(w.men[i]["move"].pos as Vector2).distance_to(w.men[him]["move"].pos), last[i]]
		if not w.ok():
			print("BAD %d %s" % [seed_at, str(w.problems)])
		for key in got:
			var r: Array = got[key]
			print("SECOND %d %.2f %s tackles %s; %s (%s) meant to back it up from %.2f, %.1f m off then, nearest %.1f m; ends %s %.2f" % [seed_at, float(r[0]) - 0.43, names[r[1]], names[r[4]],
					names[r[3]], "Two Way Runner" if ms[int(r[3])]._dna.holds(ms[int(r[3])]._id, "Two Way Runner") else "-", float(r[6]) - 0.43, r[5], r[2], w.over, w.now() - 0.43])
		print("END %d %s %.2f" % [seed_at, w.over, w.now()])
	quit(0)
