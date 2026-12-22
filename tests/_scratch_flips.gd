extends SceneTree
## TEMP: how often a man of the side without the ball changes, of his own accord (nothing happened), between going at the man with it and
## minding his own: HOME AWAY GROUND SEED COUNT.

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
	var kinds := {}
	var own := {}
	var held := 0
	var holds := 0
	var with_flips := 0
	var flips := 0
	var costly := 0
	var own_n := 0
	var own_not := 0
	var own_not_near := 0
	var passed := 0
	var paths := {}   # man in a hold -> the jobs he had
	var routes := {}
	var why := {}
	var own_had := 0
	var lasted: Array = []
	for s in int(args[4]):
		var ms: Array = bp.both_sides(d, sides[0], sides[1])
		var w = bw.make(d, g, sides[0], sides[1], int(args[3]) + s, ms, null, true)
		var jobs := {}
		var last_news := -99
		var heard := 0
		var hold := -1
		var here := 0
		var near := INF
		var read := {}
		var since := {}
		var went := {}
		while w.ok() and w.over == "" and w.now() < 15.0:
			w.step()
			while heard < w.happenings.size():
				heard += 1
				last_news = int(w.steps)
			var k := int(w.ball.holder) if int(w.ball.mode) == bb.Mode.HELD else -1
			var now_read: Dictionary = (ms[18 if k >= 0 and k < 18 else 0]._shared["read"] as Dictionary).duplicate() if k >= 0 else {}
			if k != hold:
				if hold >= 0:
					holds += 1
					with_flips += 1 if here > 0 else 0
				for i in paths:
					if paths[i].size() > 2:
						var r := ">".join(paths[i])
						routes[r] = int(routes.get(r, 0)) + 1
				paths = {}
				hold = k
				here = 0
			for i in 36:
				var j: String = w.job_of(i)
				var was: String = jobs.get(i, "")
				jobs[i] = j
				if k < 0 or (i < 18) == (k < 18):
					continue
				var mine: bool = int(ms[i]._opposite) == k
				var off: float = w.men[i]["move"].pos.distance_to(w.men[k]["move"].pos)
				if mine and int(w.steps) % 10 == 0:
					own_n += 1
					if j != "press" and int(w.steps) - last_news > 10:
						own_not += 1
						own_not_near += 1 if off < 6.0 else 0
						own_had += 1 if ms[i]._had_go.has(i) else 0
				if j == "intercept":
					# The kick he went for at his last think.
					if was != "intercept":
						since[i] = int(w.steps)
					if int(now_read.get("who", -1)) == i:
						went[i] = int(now_read.get("to", -9))
				if was == "intercept" and j != "intercept" and int(w.steps) - last_news > 10:
					lasted.append(0.025 * float(int(w.steps) - int(since.get(i, int(w.steps)))))
					var r := "another man of his side goes for it" if int(now_read.get("who", -1)) >= 0 else "nobody goes"
					if int(now_read.get("to", -9)) != int(went.get(i, -9)):
						var a := int(went.get(i, -9))
						var b := int(now_read.get("to", -9))
						r += ", the read changed (%s to %s)" % ["space" if a == -1 else "a man", "a shot" if b == -1 and now_read.get("who", -1) == -1 else ("space" if b == -1 else "a man")]
					else:
						r += ", the same kick read"
					if j == "press":
						r += " (he presses)"
					why[r] = int(why.get(r, 0)) + 1
				if j != was and int(w.steps) - last_news > 10:
					var far := "<3" if off < 3.0 else ("3-6" if off < 6.0 else ("6-12" if off < 12.0 else ">12"))
					var key := "%s>%s %s%s" % [was, j, far, " (his own man has it)" if mine else ""]
					var mv = w.men[i]["move"]
					var cost: bool = bool(mv._holds) or not mv._due.is_empty()
					var e: Array = kinds.get(key, [0, 0])
					e[0] += 1
					e[1] += 1 if cost else 0
					kinds[key] = e
					if not paths.has(i):
						paths[i] = [was]
					paths[i].append(j)
					flips += 1
					costly += 1 if cost else 0
					here += 1
			read = now_read
		if hold >= 0:
			holds += 1
			with_flips += 1 if here > 0 else 0
	print("FLIPS %s-%s: %d ball-ups, %d holds, %d with a change nobody caused; %d changes, %d of them cost him his 0.7 s" % [args[0], args[1], int(args[4]), holds, with_flips, flips, costly])
	print("OWN the man with it's own man: %d quarter seconds, %d not going at him, %d of those within 6 m" % [own_n, own_not, own_not_near])
	var keys: Array = kinds.keys()
	keys.sort_custom(func(a, b): return kinds[a][0] > kinds[b][0])
	for key in keys:
		print("KIND %4d %4d %s" % [kinds[key][0], kinds[key][1], key])
	var rs: Array = routes.keys()
	rs.sort_custom(func(a, b): return routes[a] > routes[b])
	var again := 0
	for r in rs:
		again += int(routes[r])
	print("AGAIN %d men changed their minds more than once in a hold" % again)
	for r in rs.slice(0, 16):
		print("ROUTE %4d %s" % [routes[r], r])
	print("OWN of those not going at him, %d had had their go" % own_had)
	lasted.sort()
	if not lasted.is_empty():
		print("INTERCEPT lasted %.2f s in the middle, %.2f-%.2f (10th to 90th) of %d" % [lasted[lasted.size() / 2], lasted[lasted.size() / 10], lasted[lasted.size() * 9 / 10], lasted.size()])
	for r in why:
		print("WHY %4d %s" % [why[r], r])
	quit()
