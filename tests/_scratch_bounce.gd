extends SceneTree
## Scratch: what a runner makes of bouncing it now, or each quarter second on, at each of his looks. Not committed.
##   -- HOME AWAY GROUND SEED [COUNT] [quiet]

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
	var g = load("res://scripts/sim/brain/BrainGround.gd").named(args[2].replace("_", " "), d)
	var sides: Array = []
	for n in 2:
		var sq = squad.new(gdb.club_name(args[n]), gdb.club_list(args[n]), n == 0, args[n])
		sides.append(fv.assign(sq.ground, sq.bench))
	var count := int(args[4]) if args.size() > 4 else 1
	Wrap.loud = args.size() < 6
	for k in count:
		var ms: Array = bp.both_sides(d, sides[0], sides[1], {})
		var wraps: Array = []
		for m in ms:
			wraps.append(Wrap.new(m))
		var w = bw.make(d, g, sides[0], sides[1], int(args[3]) + k, wraps, null, true)
		Wrap.names = w.men.map(func(m): return str(m["player"].get("real_name", m["player"].get("name", ""))).get_slice(" ", 1))
		Wrap.world = w
		var st := 0
		while w.ok() and w.over == "" and st < 1200:
			w.step()
			st += 1
		var last := {}
		var gaps := ""
		for h in w.happenings:
			if str(h["kind"]) == "run_bounce":
				gaps += " %s@%.2f" % [Wrap.names[int(h["i"])], float(h["t"]) - w.throw_step * 0.025]
		print("END %d %s %.2f bounces:%s %s" % [int(args[3]) + k, w.over, w.now() - w.throw_step * 0.025, gaps, "" if w.ok() else str(w.problems)])
	quit(0)


class Wrap extends RefCounted:
	static var names: Array = []
	static var world
	static var loud := true
	var inner
	func _init(mind) -> void:
		inner = mind
	func dna_table():
		return inner.dna_table()
	func think(k: int, view, ground, dice) -> Dictionary:
		var got: Dictionary = inner.think(k, view, ground, dice)
		if not loud or view.ball_holder != k or view.t < inner._got_at + inner._react or view.ball_back_t >= 0.0:
			return got
		var here: Vector2 = view.pos_of(k)
		var goal: Vector2 = ground.goal_centre(inner._side)
		var theirs = inner._chasers(view, 0.0)
		var hardest = theirs.duplicate()
		hardest.sort_custom(func(a, b) -> bool: return a.presses > b.presses)
		var best: Dictionary = inner._best_run(view, ground, here, goal)
		var strong := float(view.roster[k]["strength"])
		var late: float = inner._run_on(view, ground, here, best["way"], strong, 0.0, theirs, hardest, -INF, -1)
		var row := ""
		for q in 9:
			row += " %.4f" % inner._run_on(view, ground, here, best["way"], strong, 0.0, theirs, hardest, -INF, q)
		var after := ""
		var ahead: Vector2 = best["way"]
		for q in [-1, 0]:
			inner._run_on(view, ground, here, ahead, strong, 0.0, theirs, hardest, -INF, q)
			after += " [%s]" % ("late" if q < 0 else "now")
			for c in theirs:
				if c.chance > 0.0005 and c.goes:
					var off: Vector2 = c.at - here
					after += " (%.1f on, %.1f across, going %.1f: %.4f)" % [off.dot(ahead), absf(off.cross(ahead)), c.s, c.chance]
		print("LOOK %.2f %s going %.1f ran %.1f since it touched, %.0f m out | bounce=%s worth %.5f late %.5f | now, +0.25..: %s |%s" % [view.t - world.throw_step * 0.025,
				names[k], view.vel_of(k).length(), view.ball_ran, here.distance_to(goal), str(best["bounce"]), best["worth"], late, row, after])
		return got
