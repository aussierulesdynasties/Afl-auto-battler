extends SceneTree
## Scratch: how fast each man is going as he takes a tap or a handball, and after. Not committed.
## godot --headless --path . --script tests/_scratch_onrun.gd -- COL BRL MCG 42000 40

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
	var sides: Array = []
	for n in 2:
		var sq = squad.new(gdb.club_name(args[n]), gdb.club_list(args[n]), n == 0, args[n])
		sides.append(fv.assign(sq.ground, sq.bench))
	for k in int(args[4]):
		var began := Time.get_ticks_msec()
		var worst := 0
		var ms: Array = bp.both_sides(d, sides[0], sides[1], {})
		var table = ms[0].dna_table()
		var w = bw.make(d, g, sides[0], sides[1], int(args[3]) + k, ms, null, true)
		var names: Array = w.men.map(func(m): return str(m["player"].get("real_name", m["player"].get("name", ""))).get_slice(" ", 1))
		var pace: Array = []   # every step, every man's speed
		var gathers: Array = []
		var heard := 0
		var meant := -1
		var by := ""
		var hit := -1
		var hitter := -1
		var st := 0
		var has := -1
		var had_at := 0
		var ran := 0.0
		var last := Vector2.ZERO
		var next_to := INF
		while w.ok() and w.over == "" and st < 1200:
			var at := Time.get_ticks_msec()
			w.step()
			worst = maxi(worst, Time.get_ticks_msec() - at)
			st += 1
			var now: Array = []
			for i in 36:
				now.append((w.men[i]["move"]).vel.length())
			pace.append(now)
			if has >= 0:
				var p: Vector2 = w.men[has]["move"].pos
				ran += p.distance_to(last)
				last = p
				next_to = range(36).filter(func(j): return (j < 18) != (has < 18)).map(func(j): return w.men[j]["move"].pos.distance_to(p)).min()
			while heard < w.happenings.size():
				var h: Dictionary = w.happenings[heard]
				heard += 1
				match str(h["kind"]):
					"hitout":
						by = "tap"
						hit = st - 1
						hitter = int(h["i"])
						print("RUCK %d %s %s counts %.0f" % [int(args[3]) + k, args[0] if hitter < 18 else args[1], names[hitter], float(w._ruck_of(hitter, w.men[hitter]["player"]["attr"]))])
						meant = int(w._tap_to[0 if int(h["i"]) == w.HOME_RUCK else 1])
						var aim: Vector2 = w.last_tap["aim"]
						var him = w.men[meant]["move"] if meant >= 0 else null
						if him != null:
							print("TAP %d for %s at %.1f m/s, aimed %.1f m from him, down in %.2f s, comes down %.1f m from the aim" % [int(args[3]) + k, names[meant], him.vel.length(),
									aim.distance_to(him.pos), float(w.ball.landing(w.ball.pos, w.ball.vel).get("t", 0.0)),
									Vector2(w.ball.landing(w.ball.pos, w.ball.vel)["at"].x, w.ball.landing(w.ball.pos, w.ball.vel)["at"].y).distance_to(aim)])
						var off_palm: Vector3 = w.last_tap["vel"]
						var down: Dictionary = w.ball.landing(w.ball.pos, w.ball.vel)
						var went := Vector2(down["at"].x, down["at"].y) - Vector2(w.last_tap["from"].x, w.last_tap["from"].y)
						print("PALM %d %.1f m/s off the palm, arm %.1f, lands %.2f m from the hit, %.0f off straight ahead" % [int(args[3]) + k, off_palm.length(), float(w.last_tap["arm"]),
								went.length(), absf(rad_to_deg(went.angle_to(Vector2(1.0 if hitter < 18 else -1.0, 0.0))))])
					"handball":
						by = "handball"
						meant = int(w._meant_for)
					"spill":
						by = "spill"
						meant = -1
					"landing":
						by += "+ground" if not by.ends_with("ground") else ""
					"gather":
						gathers.append([st - 1, int(h["i"]), by, meant, hit])
						has = int(h["i"])
						had_at = st - 1
						ran = 0.0
						last = w.men[has]["move"].pos
						if gathers.size() == 1:
							var there: Vector2 = w.men[int(h["i"])]["move"].pos
							print("NEAR %d %d within 5 m, %d within 10 m" % [int(args[3]) + k, range(36).filter(func(j): return w.men[j]["move"].pos.distance_to(there) <= 5.0).size(),
									range(36).filter(func(j): return w.men[j]["move"].pos.distance_to(there) <= 10.0).size()])
							print("FIRST %d %s %s hit-to-holder %.2f at %.1f m from the middle, pace %.1f, nearest of theirs %.1f m" % [int(args[3]) + k,
									"nohit" if hitter < 0 else ("own" if (hitter < 18) == (int(h["i"]) < 18) else "other"), "meant" if meant == int(h["i"]) else "-",
									(st - 1 - hit) * 0.025 if hit >= 0 else -1.0, w.men[int(h["i"])]["move"].pos.length(), w.men[int(h["i"])]["move"].vel.length(),
									range(36).filter(func(j): return (j < 18) != (int(h["i"]) < 18)).map(func(j): return w.men[j]["move"].pos.distance_to(w.men[int(h["i"])]["move"].pos)).min()])
		pace.append(pace[pace.size() - 1])
		for e in gathers:
			var n: int = e[0]
			var i: int = e[1]
			var slow := 0
			var least := INF
			for q in range(maxi(n - 40, 0), n):
				if float(pace[q][i]) < 1.0:
					slow += 1
				least = minf(least, float(pace[q][i]))
			print("GOT %d %.2f %s %s %s %s pace %.1f | the second before: least %.1f, under 1 m/s for %.2f s | then 0.2: %.1f 0.4: %.1f 0.6: %.1f 1.0: %.1f | at the hit %.1f, 0.3 after it %.1f" % ([int(args[3]) + k, (n + 1 - w.throw_step) * 0.025, names[i], e[2],
					"meant" if int(e[3]) == i else ("other" if int(e[3]) >= 0 else "nobody"), "Playmaker" if table.holds(str(w.men[i]["player"]["id"]), "Playmaker") else "-",
					float(pace[n][i]), least, slow * 0.025] + [8, 16, 24, 40].map(func(a): return float(pace[mini(n + a, pace.size() - 1)][i])) + [float(pace[int(e[4])][i]) if int(e[4]) >= 0 else -1.0, float(pace[mini(int(e[4]) + 12, pace.size() - 1)][i]) if int(e[4]) >= 0 else -1.0]))
		var calls: Dictionary = ms[0]._shared.get("tap", {})
		print("LAST %d %s by %s held %.2f s ran %.1f m, nearest of theirs %.1f m, %d gathers | looks missed: %s" % [int(args[3]) + k, w.over, names[has] if has >= 0 else "-",
				(st - 1 - had_at) * 0.025, ran, next_to, gathers.size(), " ".join(calls.keys().map(func(q): return "%s:%s:%s" % [q, calls[q].get("missed"), names[int(calls[q]["man"])] if int(calls[q]["man"]) >= 0 else "-"]))])
		if w.over == "kick":
			var goal: Vector2 = g.goal_centre(1 if int(w.kicked["by"]) < 18 else -1)
			var to_goal: float = (w.kicked["from"] as Vector2).distance_to(goal)
			print("KICKED %d by %s from %.1f m out, %.1f m from the middle, %.1f m long, to %s" % [int(args[3]) + k, names[int(w.kicked["by"])], to_goal, (w.kicked["from"] as Vector2).length(),
					(w.kicked["from"] as Vector2).distance_to(w.kicked["at"]), "goal" if (w.kicked["at"] as Vector2).distance_to(goal) < 6.0 else ("man" if int(w.kicked["to"]) >= 0 else "space")])
		if not w.ok():
			print("BAD %d %s" % [int(args[3]) + k, str(w.problems)])
		print("END %d %s %.2f in %d ms, slowest step %d ms" % [int(args[3]) + k, w.over, w.now() - w.throw_step * 0.025, Time.get_ticks_msec() - began, worst])
	quit(0)
