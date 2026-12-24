extends SceneTree
## Scratch: each knock on, what he expected and what came of it. Not committed. Needs the BP_dbg copy of BrainPlayer.gd.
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
	var g = load("res://scripts/sim/brain/BrainGround.gd").named(args[2], d)
	var sides: Array = []
	for n in 2:
		var sq = squad.new(gdb.club_name(args[n]), gdb.club_list(args[n]), n == 0, args[n])
		sides.append(fv.assign(sq.ground, sq.bench))
	for k in int(args[4]):
		var w = bw.make(d, g, sides[0], sides[1], int(args[3]) + k, bp.both_sides(d, sides[0], sides[1], {}), null, true)
		var st := 0
		var told := 0
		var rows: Array = []
		var last := {}
		var landed := 0
		var fores: Array = []
		while w.ok() and w.over == "" and st < 1600:
			var was_vel: Vector3 = w.ball.vel
			var was_pos: Vector3 = w.ball.pos
			var hopped: bool = w.ball.has_bounced
			var mode: int = w.ball.mode
			w.step()
			st += 1
			for f in fores:
				if not f.has("real") and w.now() >= float(f["till"]) - 0.0125:
					f["real"] = range(36).map(func(j): return [snappedf(w._pos(j).x, 0.01), snappedf(w._pos(j).y, 0.01)])
			if not last.is_empty() and w.ball.landings > landed and not last.has("down"):
				var i: int = last["by"]
				var to: int = last["to"]
				last["down"] = w.now() - float(last["t"])
				last["down_him"] = w._pos(to).distance_to(Vector2(w.ball.pos.x, w.ball.pos.y))
				var nd := INF
				for j in 36:
					if (j < 18) != (i < 18) and w._pos(j).distance_to(Vector2(w.ball.pos.x, w.ball.pos.y)) < nd:
						nd = w._pos(j).distance_to(Vector2(w.ball.pos.x, w.ball.pos.y))
						last["down_who"] = j
				last["down_them"] = nd
				last["hop"] = [w.ball.vel.x, w.ball.vel.y, w.ball.vel.z]
			while told < w.happenings.size():
				var h: Dictionary = w.happenings[told]
				told += 1
				var kind := str(h["kind"])
				if kind in ["gather", "knock_on"] and not last.is_empty():
					last["got"] = int(h["i"])
					last["in"] = w.now() - float(last["t"])
					last["how"] = kind
					last = {}
				if kind == "knock_on":
					var i := int(h["i"])
					var e: Dictionary = (w._minds[i].dbg as Dictionary).duplicate()
					var down: Dictionary = w.ball.landing(w.ball.pos, w.ball.vel)
					var at: Vector3 = down.get("at", w.ball.pos)
					last = {"seed": int(args[3]) + k, "t": w.now(), "by": i, "to": w._meant_for, "got": -1, "in": -1.0, "saw": e.get("t", -1.0), "mode": mode, "hopped": hopped,
							"h": was_pos.z, "came": [was_vel.x, was_vel.y, was_vel.z], "him": [w.men[i]["move"].vel.x, w.men[i]["move"].vel.y], "out": [w.ball.vel.x, w.ball.vel.y, w.ball.vel.z],
							"off_aim": (e.get("at", Vector2.ZERO) as Vector2).distance_to(Vector2(at.x, at.y)), "lands_in": float(down.get("t", 0.0)), "side": 1 if i < 18 else -1}
					for q in ["mid", "due", "lands", "gone", "stuck", "slides", "them", "who", "first", "p", "got", "worth", "takes", "hold", "sure", "t_take", "near"]:
						last["x_" + q] = e.get(q)
					landed = w.ball.landings
					fores.append({"seed": last["seed"], "t": last["t"], "by": i, "first": e.get("first"), "gone": e.get("gone"), "till": float(e["t"]) + float(e["gone"]) + 0.7,
							"ball": [e["ball"].x, e["ball"].y],
							"all": (e["all"] as Array).map(func(a): return [a[0].x, a[0].y, a[1].x, a[1].y]), "jobs": range(36).map(func(j): return w.job_of(j))})
					rows.append(last)
		for r in rows:
			print("KD " + JSON.stringify(r))
		for f in fores:
			print("KF " + JSON.stringify(f))
		print("KE ", w.over)
	print("END")
	quit()
