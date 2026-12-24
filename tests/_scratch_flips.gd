extends SceneTree
## Scratch: how often a supporting man turns his run round, and why. Not committed.
## -- CLUBA CLUBB GROUND SEED0 MANY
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
	var bb = load("res://scripts/sim/brain/BrainBall.gd")
	var g = load("res://scripts/sim/brain/BrainGround.gd").named(args[2], d)
	var sides: Array = []
	for n in 2:
		var sq = squad.new(gdb.club_name(args[n]), gdb.club_list(args[n]), n == 0, args[n])
		sides.append(fv.assign(sq.ground, sq.bench))
	var sup := {"loose": 0.0, "held": 0.0}
	var slow := {"loose": 0.0, "held": 0.0}
	var why := {}
	var turns := {"loose": 0, "held": 0}
	var loose_s := 0.0
	var got: Array = []
	for k in int(args[4]):
		var w = bw.make(d, g, sides[0], sides[1], int(args[3]) + k, bp.both_sides(d, sides[0], sides[1], {}), null, true)
		var was := {}
		var hit := -1.0
		var first := false
		var st := 0
		while w.ok() and w.over == "" and st < 1200:
			w.step()
			st += 1
			if hit < 0.0:
				if not w.last_tap.is_empty():
					hit = w.now()
				else:
					continue
			var mode := "held" if int(w.ball.mode) == bb.Mode.HELD else "loose"
			if mode == "held" and not first:
				first = true
				got.append(w.now() - hit)
			if mode == "loose":
				loose_s += w.step_s
			for i in 36:
				var mind = w._minds[i]
				if not mind._square() or w.job_of(i) != "support" or mind._blocking or w.ball.holder == i:
					was.erase(i)
					continue
				sup[mode] += w.step_s
				if (w.men[i]["move"].vel as Vector2).length() < 2.5:
					slow[mode] += w.step_s
				var way: Vector2 = mind._away
				if was.has(i) and way != Vector2.ZERO and was[i][0] != Vector2.ZERO and way != was[i][0] and absf(way.angle_to(was[i][0])) > deg_to_rad(60.0):
					turns[mode] += 1
					var here: Vector2 = w._pos(i)
					var old: float = mind._room_on(w.view(i), g, here, was[i][0])
					var new: float = mind._room_on(w.view(i), g, here, way)
					var id := "%s back %s>%s old %s new %s inhb %s taken %s" % [mode, str(was[i][1]), str(mind._comes_back), "open" if old > 0.0 else ("off" if old == -INF else "shut"),
							"open" if new > 0.0 else "shut", str(mind._in_a_handball(w.view(i), here, was[i][0])), str(mind._is_taken(w.view(i), here, was[i][0], true))]
					why[id] = int(why.get(id, 0)) + 1
				was[i] = [way, mind._comes_back]
		if not w.ok():
			print("PROBLEM %s" % str(w.problems))
	got.sort()
	print("ball-ups %s, loose %.1f s, first hands middle %.2f s" % [args[4], loose_s, got[got.size() / 2]])
	print("support man-seconds %s, of it under 2.5 m/s %s" % [str(sup), str(slow)])
	print("turned round (over 60 degrees) %s" % str(turns))
	var ks := why.keys()
	ks.sort_custom(func(a, b): return why[a] > why[b])
	for id in ks:
		print("  %4d %s" % [why[id], id])
	print("END")
	quit()
