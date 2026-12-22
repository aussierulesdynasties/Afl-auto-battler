extends SceneTree
## Scratch: a man on the heels of a bouncing ball, how late against the soonest anybody could, over many balls of four
## kinds; the worst traced. Not committed.
const KINDS := [["high skip", Vector3(0.0, -7.0, -8.0)], ["flat skip", Vector3(0.0, -10.0, -4.0)], ["tap", Vector3(0.0, -6.0, -8.0)], ["spill", Vector3(0.0, -3.0, -4.0)]]

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	await process_frame
	root.get_node("GameState").autosave_enabled = false
	var suite = load("res://tests/test_brain_without_ball.gd").new()
	suite._data = load("res://scripts/sim/brain/BrainData.gd").load_shipped()
	var d = suite._d()
	var c: int = suite._slot_index("C")
	var w = suite._after_the_hit([[c, Vector2(0.0, 1.0)]])
	var many := int(OS.get_environment("BALLS")) if OS.get_environment("BALLS") != "" else 120
	for kind in KINDS:
		var dice := RandomNumberGenerator.new()
		dice.seed = 5
		var all: Array = []
		var never := 0
		for s in many:
			var mv = w.men[c]["move"]
			mv.pos = Vector2(0.6 * float(s % 3) - 0.6, 1.0 + 0.5 * float(s % 4))
			mv.set_velocity(Vector2(0.0, -6.0))
			w.steps += 400
			w.ball.point(Vector3(dice.randfn(), dice.randfn(), dice.randfn()).normalized())
			var v: Vector3 = kind[1]
			w.ball.launch(Vector3.ZERO, v, false, Vector3(absf(v.y) / 0.11, 0.0, 0.0))
			w.ball.step(0.001)
			var from: Vector2 = mv.pos
			var soonest := -1.0
			var tr: Array = []
			var got := false
			for n in 320:
				if n % 10 == 0:
					var out: Dictionary = w._minds[c].think(c, w.view(c), w.ground, dice)
					mv.set_target(out["target"], out.get("going", Vector2.ZERO), out.get("changing", Vector2.ZERO), out.get("near", 0.0), out.get("pace", 0.0))
					tr.append("%.2f ball (%.1f,%.1f,%.1f) %.1f m/s up %.1f | he (%.1f,%.1f) %.1f m/s, means to meet it (%.1f,%.1f) %.1f m off" % [n * 0.025, w.ball.pos.x, w.ball.pos.y, w.ball.pos.z,
							Vector2(w.ball.vel.x, w.ball.vel.y).length(), w.ball.vel.z, mv.pos.x, mv.pos.y, mv.vel.length(), w._minds[c]._meets_at.x, w._minds[c]._meets_at.y, mv.pos.distance_to(Vector2(w.ball.pos.x, w.ball.pos.y))])
				mv.step(0.025)
				w.ball.step(0.025)
				w.steps += 1
				var t := float(n + 1) * 0.025
				var off := Vector2(w.ball.pos.x, w.ball.pos.y).distance_to(from) - float(d.need("gather_reach"))
				if soonest < 0.0 and mv.covers_on(6.0, t, mv.top, mv.tau) >= off:
					soonest = t
				if w.ball.can_take(mv.pos, mv.vel, float(w._reach_top[c])):
					all.append([t - soonest, t, mv.vel.length(), s, tr])
					got = true
					break
			never += 0 if got else 1
		all.sort_custom(func(a, b): return a[0] < b[0])
		var n_all := all.size()
		print("LATE %s, %d balls: mean %.2f, middle %.2f, ninetieth %.2f, worst %.2f; over 0.5 s %d, over 1 s %d; never %d; has it at %.2f, going %.1f" % [kind[0], n_all,
				all.reduce(func(x, a): return x + a[0], 0.0) / n_all, all[n_all / 2][0], all[int(n_all * 0.9)][0], all[-1][0],
				all.filter(func(a): return a[0] > 0.5).size(), all.filter(func(a): return a[0] > 1.0).size(), never,
				all.reduce(func(x, a): return x + a[1], 0.0) / n_all, all.reduce(func(x, a): return x + a[2], 0.0) / n_all])
		for a in all.slice(-1):
			print("WORST %s %d: %.2f late" % [kind[0], a[3], a[0]])
			for l in a[4]:
				print("   ", l)
	quit()
