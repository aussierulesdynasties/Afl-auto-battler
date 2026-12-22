extends SceneTree
## TEMP: each side's call as the throw goes up, and what its mids do about it. HOME AWAY GROUND SEED COUNT

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var gdb = root.get_node("GameDB")
	var gs = root.get_node("GameState")
	gs.autosave_enabled = false
	var squad = load("res://scripts/sim/Squad.gd")
	var fv = load("res://scripts/ui/FormationView.gd")
	var d = load("res://scripts/sim/brain/BrainData.gd").load_shipped()
	var bp = load("res://scripts/sim/brain/BrainPlayer.gd")
	var bw = load("res://scripts/sim/brain/BrainWorld.gd")
	var g = load("res://scripts/sim/brain/BrainGround.gd").named(args[2], d)
	var sides: Array = []
	for n in 2:
		var code := args[n]
		var sq = squad.new(gdb.club_name(code), gdb.club_list(code), n == 0, code)
		sides.append(fv.assign(sq.ground, sq.bench).map(func(e):
			var c: Dictionary = (e as Dictionary).duplicate()
			c["player"] = (c["player"] as Dictionary).duplicate(true)
			return c))
	for k in int(args[4]):
		var ms: Array = bp.both_sides(d, sides[0], sides[1])
		var w = bw.make(d, g, sides[0], sides[1], int(args[3]) + k, ms, null, true)
		var names: Array = w.men.map(func(m): return str(m["player"].get("real_name", m["player"].get("name", ""))).get_slice(" ", 1))
		print("SEED %d" % (int(args[3]) + k))
		var said := {}
		var hit := -1
		var st := 0
		var heard := 0
		while w.ok() and w.over == "" and st < 160:
			w.step()
			st += 1
			var calls: Dictionary = ms[0]._shared.get("tap", {})
			for q in calls:
				var c: Dictionary = calls[q]
				var line := "%s %s way %s missed %s" % ["home" if int(q) == 1 else "away", names[int(c["man"])] if int(c["man"]) >= 0 else "nobody",
						"%.0f" % rad_to_deg((c["way"] as Vector2).angle_to(Vector2(float(q), 0.0))) if c["way"] != Vector2.ZERO else "-", c["missed"]]
				if said.get(q, "") != line:
					said[q] = line
					print("  %.3f CALL %s | hit in %.2f" % [w.now() - w.throw_step * 0.025, line, ms[11]._hit_in(w.view(11))])
			while heard < w.happenings.size():
				var h: Dictionary = w.happenings[heard]
				heard += 1
				print("  %.3f %s %s" % [w.now() - w.throw_step * 0.025, h["kind"], names[int(h["i"])] if int(h["i"]) >= 0 else ""])
				if str(h["kind"]) == "hitout":
					hit = st
					print("     aim %s from %s" % [w.last_tap["aim"], w.last_tap["from"]])
			if st % 4 == 0 and (hit < 0 or st < hit + 40):
				var out: Array = []
				for i in [6, 7, 8, 24, 25, 26]:
					var mv = w.men[i]["move"]
					out.append("%s (%.1f,%.1f) %.1fm/s %s%s%s to %.1f" % [names[i], mv.pos.x, mv.pos.y, mv.vel.length(), w.job_of(i), "*" if ms[i]._on_way else "",
							" due%d" % mv._due.size() if not mv._due.is_empty() else "", mv.pos.distance_to(mv.target)])
				print("  %.2f  b(%.1f,%.1f,%.1f) %s" % [w.now() - w.throw_step * 0.025, w.ball.pos.x, w.ball.pos.y, w.ball.pos.z, " | ".join(out)])
		if not w.ok():
			print("BAD %s" % str(w.problems))
	quit()
