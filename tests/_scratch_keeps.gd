extends SceneTree
## Scratch: how long the man with the ball keeps it, against when the first and the second man going at him would get a hand on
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
		var rows: Array = []
		var heard := 0
		var got_at := -1.0
		var st := 0
		var seen := -1.0
		while w.ok() and w.over == "" and st < 1200:
			var now: float = w.now()
			w.step()
			st += 1
			for s in 2:
				var known: Dictionary = w._minds[s * 18]._shared["goes"]
				if w._holder >= 0 and int(known.get("k", -1)) == w._holder and absf(float(known.get("t", -1.0)) - now) < 0.001 and now > seen + 0.0001:
					seen = now
					var two: Array = known["two"]
					rows.append([now, now - got_at, w._holder, two[0], two[1], two[2], two[3], (w.gone_at as Array).size()])
			while heard < w.happenings.size():
				var h: Dictionary = w.happenings[heard]
				heard += 1
				var kind := str(h["kind"])
				if kind == "gather":
					got_at = float(h["t"])
				if kind in ["handball", "kick", "tackle", "spill", "ball_up", "free"]:
					for r in rows:
						print("K %d %.3f %.3f %d %d %.3f %d %.3f %d %s %.3f %d" % [seed_at, r[0], r[1], r[2], r[3], r[4], r[5], r[6], r[7], kind, float(h["t"]) - float(r[0]), int(h["i"])])
					rows.clear()
				if kind in ["tackle", "broken_tackle"]:
					var near := [0, 0, 0]
					for i in 36:
						if (i < 18) != (int(w._holder) < 18):
							var off: float = (w.men[i]["move"].pos as Vector2).distance_to(w.men[w._holder]["move"].pos)
							for q in 3:
								if off <= [1.0, 2.0, 4.0][q]:
									near[q] += 1
					print("T %d %.3f %s %d %d %d %d" % [seed_at, float(h["t"]), kind, int(h["i"]), near[0], near[1], near[2]])
		if not w.ok():
			print("BAD %d %s" % [seed_at, str(w.problems)])
		print("END %d %s %.2f" % [seed_at, w.over, w.now()])
	quit(0)
