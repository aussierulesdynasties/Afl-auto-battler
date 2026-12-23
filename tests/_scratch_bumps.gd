extends SceneTree
## Scratch: how often a man loses his pace against another man's body, and who that is. Not committed.
## godot --headless --path . --script tests/_scratch_bumps.gd -- SYD MEL MCG 47000 15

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
		var st := 0
		# a man leaning on another: pair -> [t it began, steps, the man held up, his pace then, the other's pace then, words]
		var on := {}
		while w.ok() and w.over == "" and st < 1200:
			var was: Array = []
			for i in 36:
				was.append(w.men[i]["move"].vel)
			w.step()
			st += 1
			if w.ruck_contest != null:
				continue
			for a in 36:
				var ma = w.men[a]["move"]
				var lost: float = (was[a] as Vector2).length() - (ma.vel as Vector2).length()
				if lost < 0.2 or w.in_tackle(a):
					continue
				var b := -1
				var near := 0.50
				for i in 36:
					var off: float = (w.men[i]["move"].pos as Vector2).distance_to(ma.pos)
					if i != a and off < near:
						near = off
						b = i
				if b < 0:
					continue
				var key := a * 36 + b
				if on.has(key) and w.now() - float(on[key][7]) < 0.3:
					on[key][1] += 1
					on[key][6] += lost
					on[key][7] = w.now()
					continue
				if on.has(key):
					_say(seed_at, on[key])
				var way: Vector2 = ((ma.target as Vector2) - (ma.pos as Vector2)).normalized()
				var to_b: Vector2 = ((w.men[b]["move"].pos as Vector2) - (ma.pos as Vector2)).normalized()
				on[key] = [w.now(), 1, a, (was[a] as Vector2).length(), (was[b] as Vector2).length(),
						"%s | %s | %s" % [w.job_of(a), w.job_of(b), str(w._minds[b].why).left(50)], lost, w.now(), b,
						rad_to_deg(absf(way.angle_to(to_b))), 1 if w._holder == a else 0, 1 if w._holder == b else 0, 1 if w._minds[b]._blocking else 0,
						1 if w._holder >= 0 else 0, 1 if w._minds[a]._opposite == b else 0]
		for key in on:
			_say(seed_at, on[key])
		if not w.ok():
			print("BAD %d %s" % [seed_at, str(w.problems)])
		print("END %d %s %.2f" % [seed_at, w.over, w.now()])
	quit(0)


func _say(seed_at: int, e: Array) -> void:
	print("B %d %.2f held %d at %.1f by %d at %.1f lost %.1f in %d steps over %.2f s ahead %.0f a_has %d b_has %d b_blocks %d ball_held %d own_man %d | %s" % [
			seed_at, e[0], e[2], e[3], e[8], e[4], e[6], e[1], e[7] - e[0], e[9], e[10], e[11], e[12], e[13], e[14], e[5]])
