extends SceneTree
## Scratch: the moves men make at a ball-up, for the animation note. Not committed.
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
	if OS.get_environment("BEND") != "":
		d.rules["body"]["bend_push_mps2"]["value"] = float(OS.get_environment("BEND"))
		print("BEND ", d.number("bend_push_mps2"))
	var bp = load("res://scripts/sim/brain/BrainPlayer.gd")
	var bw = load("res://scripts/sim/brain/BrainWorld.gd")
	var bb = load("res://scripts/sim/brain/BrainBall.gd")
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
	for sd in range(seed0, seed0 + int(OS.get_environment("SEEDS"))):
		var ms: Array = bp.both_sides(d, sides[0], sides[1])
		var w = bw.make(d, g, sides[0], sides[1], sd, ms, null, true)
		var st := 0
		var seen := 0
		var was: Array = []
		var turn: Array = []
		var slow: Array = []
		for i in 36:
			was.append(Vector2.ZERO)
			turn.append(null)
			slow.append(null)
		var side_by := {}
		var drops := {}   # men playing off their own for a kick: [secs, metres, top pace, angle from his way to the ball x secs]
		var v0: Array = []
		for i in 36:
			v0.append(0.0)
		while w.ok() and w.over == "" and st < 1200:
			var ball_v := Vector2(w.ball.vel.x, w.ball.vel.y)
			var ball_z: float = w.ball.pos.z
			var mode: int = int(w.ball.mode)
			w.step()
			st += 1
			var holder: int = int(w.ball.holder) if int(w.ball.mode) == bb.Mode.HELD else -1
			var before := was.duplicate()
			for i in 36:
				if v0[i] == 0.0 and (w.men[i]["move"].vel as Vector2).length() >= 1.5:
					v0[i] = st * 0.025
				var v: Vector2 = w.men[i]["move"].vel
				var u: Vector2 = was[i]
				var side := 0.0
				var back := 0.0
				if u.length() > 0.5 and v.length() > 0.5:
					side = absf(u.angle_to(v)) / 0.025 * v.length()
				back = (u.length() - v.length()) / 0.025
				if v.length() >= 3.0 and side >= 3.0:
					if turn[i] == null:
						turn[i] = [0.0, 0.0, 0.0, i == holder]
					turn[i][0] += u.angle_to(v)
					turn[i][1] += 0.025
					turn[i][2] += v.length() * 0.025
				elif turn[i] != null:
					if turn[i][1] >= 0.2:
						print("MV bend %s angle %.0f secs %.2f pace %.1f" % ["ball" if turn[i][3] else "no", absf(rad_to_deg(turn[i][0])), turn[i][1], turn[i][2] / turn[i][1]])
					turn[i] = null
				if back >= 4.0:
					if slow[i] == null:
						slow[i] = [u.length(), 0.0, u]
					slow[i][1] += 0.025
				elif slow[i] != null:
					if slow[i][1] >= 0.2:
						var to: Vector2 = (w.men[i]["move"].target as Vector2) - (w.men[i]["move"].pos as Vector2)
						print("MV brake from %.1f to %.1f secs %.2f next %.0f" % [slow[i][0], v.length(), slow[i][1], absf(rad_to_deg((slow[i][2] as Vector2).angle_to(to))) if to.length() > 0.5 else -1.0])
					slow[i] = null
				was[i] = v
			for i in 18:
				for k in range(18, 36):
					if (w.men[i]["move"].pos as Vector2).distance_to(w.men[k]["move"].pos) <= 1.2 and minf(w.men[i]["move"].vel.length(), w.men[k]["move"].vel.length()) >= 4.0:
						side_by[[i, k]] = float(side_by.get([i, k], 0.0)) + 0.025
			while seen < w.happenings.size():
				var e = w.happenings[seen]
				seen += 1
				var i := int(e["i"])
				var kind := str(e["kind"])
				if kind in ["tackle", "broken_tackle"]:
					var h: int = int(w._holder)
					if h < 0:
						continue
					var hv: Vector2 = before[h]
					var off: Vector2 = (w.men[i]["move"].pos as Vector2) - (w.men[h]["move"].pos as Vector2)
					print("MV %s runner %.1f tackler %.1f where %.0f closing %.1f" % [kind, hv.length(), (before[i] as Vector2).length(), absf(rad_to_deg(hv.angle_to(off))) if hv.length() > 0.5 else -1.0, (hv - (before[i] as Vector2)).dot(off.normalized())])
				elif kind == "gather":
					var near := 0
					for k in 36:
						if (k < 18) != (i < 18) and (w.men[k]["move"].pos as Vector2).distance_to(w.men[i]["move"].pos) <= 1.5:
							near += 1
					var last := ""
					for q in range(seen - 2, -1, -1):
						if str(w.happenings[q]["kind"]) in ["hitout", "handball", "spill", "bounce", "gather", "kick"]:
							last = "%s by %s" % [str(w.happenings[q]["kind"]), "his side" if int(w.happenings[q]["i"]) >= 0 and (int(w.happenings[q]["i"]) < 18) == (i < 18) else "theirs"]
							break
					print("MV gather pace %.1f ball %.1f height %.1f mode %d near %d after %s" % [w.men[i]["move"].vel.length(), ball_v.length(), ball_z, mode, near, last])
				elif kind == "handball":
					var to: int = int(w._meant_for)
					var hv: Vector2 = w.men[i]["move"].vel
					if to >= 0:
						var off: Vector2 = (w.men[to]["move"].pos as Vector2) - (w.men[i]["move"].pos as Vector2)
						print("MV handball pace %.1f far %.1f way %.0f caught %d his_pace %.1f" % [hv.length(), off.length(), absf(rad_to_deg(hv.angle_to(off))) if hv.length() > 0.5 else -1.0, 1 if w.caught_by >= 0 else 0, w.men[to]["move"].vel.length()])
				elif kind == "kick":
					var kv: Vector2 = before[i]
					var bv := Vector2(w.ball.vel.x, w.ball.vel.y)
					var near := INF
					var to_him := 0.0
					for k in 36:
						if (k < 18) != (i < 18):
							var gap: Vector2 = (w.men[k]["move"].pos as Vector2) - (w.men[i]["move"].pos as Vector2)
							if gap.length() < near:
								near = gap.length()
								to_him = absf(rad_to_deg(kv.angle_to(gap)))
					print("MV kick pace %.1f way %.0f near %.1f from %.0f speed %.1f" % [kv.length(), absf(rad_to_deg(kv.angle_to(bv))) if kv.length() > 0.5 else -1.0, near, to_him, bv.length()])
				elif kind in ["spill", "ball_up", "hitout", "free_kick"]:
					print("MV %s" % kind)
				elif kind == "run_bounce":
					print("MV run_bounce pace %.1f ran %.1f" % [w.men[i]["move"].vel.length(), w._ran])
			for i in 36:
				var pace: float = (w.men[i]["move"].vel as Vector2).length()
				if str(w.job_of(i)) == "intercept" and w.over == "":
					var o: Array = drops.get(i, [0.0, 0.0, 0.0, 0.0, w.men[i]["move"].pos])
					o[0] += 0.025
					o[1] += pace * 0.025
					o[2] = maxf(o[2], pace)
					var ball_at := Vector2(w.ball.pos.x, w.ball.pos.y) - (w.men[i]["move"].pos as Vector2)
					if pace >= 1.0:
						o[3] += absf(rad_to_deg((w.men[i]["move"].vel as Vector2).angle_to(ball_at))) * 0.025
						if o.size() < 6:
							o.append(0.0)
						o[5] += 0.025
					drops[i] = o
				if w._blocks[i] == 1:
					side_by["block%d" % i] = float(side_by.get("block%d" % i, 0.0)) + 0.025
		for k in side_by:
			if k is String:
				print("MV block secs %.2f" % side_by[k])
			elif side_by[k] >= 0.5:
				print("MV beside secs %.2f" % side_by[k])
		for i in drops:
			var o: Array = drops[i]
			if o.size() >= 6 and o[1] >= 1.0:
				print("MV dropoff secs %.2f metres %.1f pace %.1f ball %.0f" % [o[0], o[1], o[2], o[3] / o[5]])
		var tap := 0.0
		for e in w.happenings:
			if str(e["kind"]) == "hitout" and tap == 0.0:
				tap = float(e["t"]) if (e as Dictionary).has("t") else 0.0
		for i in [3, 4, 5, 6, 7, 8, 21, 22, 23, 24, 25, 26]:
			print("MV firststep %.2f tap %.2f" % [v0[i], tap])
		print("MV end %s" % w.over)
	print("PART DONE")
	quit(0)

