extends SceneTree
## Scratch: one man running at goal with the ball, one of theirs in front of him. Not committed.
class Still:
	func think(i, view, _g, _d) -> Dictionary:
		return {"target": view.pos_of(i), "job": "", "why": "still"}

class Runner:
	var inner
	var only := -1
	var begun := false
	var to := Vector2.INF
	func think(i, view, ground, dice) -> Dictionary:
		if not begun:
			begun = true
			inner.think(i, view, ground, dice)
			for k in 36:
				if k != only:
					inner._had_go[k] = true
		var here: Vector2 = view.pos_of(i)
		var goal: Vector2 = ground.goal_centre(inner._side)
		if view.ball_back_t >= 0.0 and to.is_finite():
			return {"target": to, "ball": "run", "job": "", "why": "he is bouncing it"}
		var run: Dictionary = inner._best_run(view, ground, here, goal)
		to = here + (run["way"] as Vector2) * inner._run_far(here, inner._top, goal)
		return {"target": to, "ball": "run", "bounce": run["bounce"], "job": "", "why": "he runs"}

class Comer:
	var inner
	var him := -1
	var how := ""
	var body = null
	var bm = null
	var force := false
	func think(i, view, ground, dice) -> Dictionary:
		if force:
			# He goes at him whatever he makes of his chances, and he alone.
			inner._sure_by = INF
			for k in 36:
				if k != i:
					inner._had_go[k] = true
		var out: Dictionary = inner.think(i, view, ground, dice)
		if how == "" or str(out.get("job", "")) != "press":
			return out
		out.erase("going")
		out.erase("changing")
		if how == "old":
			# As he did before: at where that man will be when he gets to him, going as he goes.
			out["target"] = view.pos_of(him) + view.vel_of(him) * minf(inner._time_to_man(view, i, him), 8.0)
			out["going"] = view.vel_of(him)
			out["near"] = 0.0
			out["pace"] = 0.0
			return out
		out["near"] = inner._reach
		out["pace"] = INF
		if how.begins_with("set"):
			var p := float(how.substr(3))
			var m = _meet(view, ground, view.pos_of(him), view.vel_of(him), _line(view), view.pos_of(i), view.vel_of(i), p)
			if m[1]:
				out["target"] = m[0]
				out["pace"] = p
			else:
				m = _meet(view, ground, view.pos_of(him), view.vel_of(him), _line(view), view.pos_of(i), view.vel_of(i), INF)
				out["target"] = m[0]
		elif how.begins_with("goal"):
			# Set in his way to goal: the first place on his run at goal he can be stood at in time.
			var p := float(how.substr(4))
			var to: Vector2 = (ground.goal_centre(-inner._side) - view.pos_of(him)).normalized()
			var m = _meet(view, ground, view.pos_of(him), view.vel_of(him), to, view.pos_of(i), view.vel_of(i), p)
			if m[1]:
				out["target"] = m[0]
				out["pace"] = p
			else:
				m = _meet(view, ground, view.pos_of(him), view.vel_of(him), to, view.pos_of(i), view.vel_of(i), INF)
				out["target"] = m[0]
		elif how.begins_with("mini"):
			_mini(view, ground, i, out)
		return out

	func _line(view) -> Vector2:
		var v: Vector2 = view.vel_of(him)
		return v.normalized() if v != Vector2.ZERO else Vector2.RIGHT

	# The first place on his run `way` that a man at `from` going `mine` can be a hand from, at no
	# more than `pace`: [place, whether there is one, when].
	func _meet(view, ground, at: Vector2, v: Vector2, way: Vector2, from: Vector2, mine: Vector2, pace: float) -> Array:
		var s := v.length()
		var top := float(inner._tops[him])
		var tau := float(inner._taus[him])
		var plan: PackedFloat64Array = bm.turn_plan(s, v / s if s > 0.0 else way, way * top * 4.0, 0.0, top, tau, inner._bend, inner._brake)
		var meets := at
		for q in 21:
			var t := 0.25 * q
			var there: Vector2 = inner._run_at(at, v, way, plan, t, top, tau)
			if q > 0 and not ground.on_ground(there):
				return [meets, false, t]
			meets = there
			if inner._can_reach(inner._me, mine, meets - from, inner._reach, t, pace):
				return [meets, true, t]
		return [meets, false, 5.0]

	func _mini(view, ground, i: int, out: Dictionary) -> void:
		var at: Vector2 = view.pos_of(him)
		var v: Vector2 = view.vel_of(him)
		var from: Vector2 = view.pos_of(i)
		var mine: Vector2 = view.vel_of(i)
		var goal: Vector2 = ground.goal_centre(-inner._side)
		var straight := (goal - at).normalized()
		var ways: Array = []
		for k in 7:
			for turn in ([0.0] if k == 0 else [1.0, -1.0]):
				ways.append(straight.rotated(deg_to_rad(15.0 * k * turn)))
		# Where he will be, and going, a look on, on each way.
		var s := v.length()
		var top := float(inner._tops[him])
		var tau := float(inner._taus[him])
		var next: Array = []
		var aims: Array = [[from + mine * mine.length() / (2.0 * inner._brake), 0.0, 0.0]]
		for way in ways:
			var plan: PackedFloat64Array = bm.turn_plan(s, v / s if s > 0.0 else way, way * top * 4.0, 0.0, top, tau, inner._bend, inner._brake)
			var a: Vector2 = inner._run_at(at, v, way, plan, 0.25, top, tau)
			var b: Vector2 = inner._run_at(at, v, way, plan, 0.30, top, tau)
			next.append([a, (b - a) / 0.05, way])
			var m = _meet(view, ground, at, v, way, from, mine, INF)
			aims.append([m[0], INF, inner._reach])
			var m2 = _meet(view, ground, at, v, way, from, mine, 1.0)
			if m2[1]:
				aims.append([m2[0], 1.0, inner._reach])
		var best := INF
		var pick: Array = aims[0]
		for a in aims:
			body.pos = from
			body.vel = mine
			body.set_target(a[0], Vector2.ZERO, Vector2.ZERO, a[2], a[1])
			for n in 10:
				body.step(0.025)
			var most := -INF
			var sum := 0.0
			for n in next:
				var m = _meet(view, ground, n[0], n[1], n[2], body.pos, body.vel, INF)
				var worth: float = inner._theirs("directed", m[0])
				if (n[0] as Vector2).distance_to(body.pos) <= 1.0:
					worth = -1.0
				most = maxf(most, worth)
				sum += worth
			most += 0.02 * sum / next.size()
			if most < best:
				best = most
				pick = a
		out["target"] = pick[0]
		out["pace"] = pick[1]
		out["near"] = pick[2]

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
	var seed0 := int(OS.get_environment("SEED0"))
	var show := OS.get_environment("SHOW") != ""
	var many := int(OS.get_environment("SEEDS"))
	var secs := 5.0
	var got := 0
	var made := 0.0
	var early := 0
	var grid := OS.get_environment("GRID") != ""
	var behind := OS.get_environment("BEHIND") != ""
	var gaps := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	var slows := 0
	for sd in range(seed0, seed0 + many):
		var rng := RandomNumberGenerator.new()
		rng.seed = sd
		var c: int = [24, 25, 26][rng.randi_range(0, 2)]
		var m: int = [0, 1, 2, 3, 4, 5][rng.randi_range(0, 5)]
		var t0 := Time.get_ticks_usec()
		var ms: Array = bp.both_sides(d, sides[0], sides[1])
		var t1 := Time.get_ticks_usec()
		var minds: Array = []
		for k in 36:
			minds.append(Still.new())
		var cr := Comer.new()
		cr.inner = ms[m]
		cr.him = c
		cr.how = OS.get_environment("HOW")
		cr.force = OS.get_environment("FORCE") != ""
		cr.bm = load("res://scripts/sim/brain/BrainMovement.gd")
		minds[m] = cr
		var r := Runner.new()
		r.inner = ms[c]
		r.only = m
		minds[c] = r
		var w = bw.make(d, g, sides[0], sides[1], sd, minds)
		var t2 := Time.get_ticks_usec()
		for k in 36:
			w.men[k]["move"].pos = Vector2(70.0, -36.0 + 2.0 * k)
			w.men[k]["move"].vel = Vector2.ZERO
		cr.body = cr.bm.new(cr.bm.speed_of(sides[0][m]["player"]), d, Vector2.ZERO)
		var cm = w.men[c]["move"]
		var dm = w.men[m]["move"]
		cm.pos = Vector2(-10.0, rng.randf_range(-15.0, 15.0))
		var goal: Vector2 = g.goal_centre(-1)
		var line: Vector2 = (goal - cm.pos).normalized()
		cm.vel = line.rotated(rng.randf_range(-0.35, 0.35)) * rng.randf_range(3.0, 0.98 * float(cm.top))
		var ahead := rng.randf_range(6.0, 25.0)
		dm.pos = cm.pos + line * ahead + line.orthogonal() * rng.randf_range(-10.0, 10.0)
		if grid:
			# Each distance in front and to the side in turn, that man running at goal, the back standing.
			ahead = [6.0, 9.0, 12.0, 16.0, 20.0, 25.0][sd % 6]
			var wide: float = [0.0, 3.0, 6.0, 10.0][(sd / 6) % 4]
			cm.vel = line.rotated(rng.randf_range(-0.1, 0.1)) * rng.randf_range(5.0, 0.95 * float(cm.top))
			dm.pos = cm.pos + line * ahead + line.orthogonal() * wide * (1.0 if rng.randf() < 0.5 else -1.0)
		dm.vel = Vector2.ZERO if grid or rng.randf() < 0.5 else Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(1.0, 7.0)
		if behind:
			# On his heels or beside him, both on the run.
			var on: Vector2 = cm.vel.normalized()
			dm.pos = cm.pos - on * rng.randf_range(1.2, 8.0) + on.orthogonal() * rng.randf_range(-4.0, 4.0)
			dm.vel = on.rotated(rng.randf_range(-0.35, 0.35)) * rng.randf_range(0.3, 0.98) * float(dm.top)
			ahead = -cm.pos.distance_to(dm.pos)
		w.ball.hold(c, Vector3(cm.pos.x, cm.pos.y, 1.0))
		w._holder = c
		w.happen("gather", c)
		w.steps = 80
		var from: Vector2 = cm.pos
		var est := _odds(ms[c], w.view(c), g, goal, m)
		var hit := -1.0
		var least := INF
		var start: Vector2 = dm.pos
		var run0: float = cm.vel.length()
		var past := -1.0
		var row := ""
		var jogs := INF
		var last := 0.0
		var said := 0
		while w.ok() and w.over == "" and w.now() < 2.0 + secs:
			var dd: float = (cm.pos as Vector2).distance_to(dm.pos)
			least = minf(least, dd)
			last = dd
			if (w.steps - 80) % 40 == 0:
				gaps[(w.steps - 80) / 40] += dd
				said = (w.steps - 80) / 40 + 1
				row += " %.1f/%.1f/%.1f" % [dd, dm.vel.length(), cm.vel.length()]
			if w.now() > 3.5:
				jogs = minf(jogs, dm.vel.length() - cm.vel.length())
			if show and w.steps % 10 == 0:
				print("%4.2f him (%.1f,%.1f) %.1f (%.1f,%.1f) | man %s (%.1f,%.1f) %.1f (%.1f,%.1f) aim (%.1f,%.1f) | %.1f m" % [w.now() - 2.0, cm.pos.x, cm.pos.y, cm.vel.length(), cm.vel.x, cm.vel.y, w.job_of(m), dm.pos.x, dm.pos.y, dm.vel.length(), dm.vel.x, dm.vel.y, dm.target.x, dm.target.y, dd])
			if past < 0.0 and (cm.pos as Vector2).distance_to(goal) < start.distance_to(goal):
				past = w.now() - 2.0
			if dd <= 1.0:
				hit = w.now() - 2.0
				break
			w.step()
		if OS.get_environment("CLOCK") != "":
			print("CLOCK minds %.0f ms, world %.0f ms, play %.0f ms for %d steps" % [(t1 - t0) / 1000.0, (t2 - t1) / 1000.0, (Time.get_ticks_usec() - t2) / 1000.0, w.steps - 80])
		if not w.ok():
			print("BAD %d %s" % [sd, str(w.problems)])
		for q in range(said, 6):
			gaps[q] += last
		if jogs < -2.0:
			slows += 1
		if behind and OS.get_environment("EACH") != "":
			print("ROW %d man %d on %d:%s | gap/his/runner each second" % [sd, m, c, row])
		var gain := from.distance_to(goal) - (cm.pos as Vector2).distance_to(goal)
		if hit >= 0.0:
			got += 1
		made += gain
		if w.over != "":
			print("OVER %d %s %s at %.2f" % [sd, w.over, str(w.freed), w.now() - 2.0])
		if show or OS.get_environment("EACH") != "":
			print("GRID %d man %d on %d ahead %.1f wide %.1f pace %.1f hit %.2f past %.2f est %.2f %.2f" % [sd, m, c, ahead, absf((start - from).dot(line.orthogonal())), run0, hit, past, est[0], est[1]])
			print("DUEL %d man %d on %d ahead %.1f: %s least %.1f m, he made %.1f m" % [sd, m, c, ahead, ("got to him at %.2f" % hit) if hit >= 0.0 else "never", least, gain])
	print("SUM %d got %d made %.1f gaps %s, 2 m/s slower than him %d" % [many, got, made, str(gaps.map(func(x): return snappedf(x / many, 0.01))), slows])
	quit(0)


# What the man with it makes of the other's chance of getting to him on the way he likes best and on
# the way straight at goal, out to 4 s.
func _odds(mind, view, g, goal: Vector2, m: int) -> Array:
	mind.think(int(mind._me) if int(mind._me) >= 0 else int(view.ball_holder), view, g, RandomNumberGenerator.new())
	for k in 36:
		if k != m:
			mind._had_go[k] = true
	mind._attack = goal
	mind._defend = -goal
	var here: Vector2 = view.pos_of(mind._me)
	var strong := float(view.roster[mind._me]["strength"])
	var out := []
	var best: Dictionary = mind._best_run(view, g, here, goal)
	for way in [best["way"], (goal - here).normalized()]:
		var theirs = mind._chasers(view, 0.0)
		mind._run_on(view, g, here, way, strong, 0.0, theirs, theirs.duplicate(), -INF, -1)
		var got := 0.0
		for c in theirs:
			if c.goes:
				got = maxf(got, c.chance)
		out.append(got)
	return out
