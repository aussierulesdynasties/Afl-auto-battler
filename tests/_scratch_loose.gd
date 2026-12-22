extends SceneTree
## TEMP: every loose ball left alone for LONG s or more, and (STAND=1) every man made to stand with it that nobody gets
## to in 3 s: what the nearest men are doing about it. HOME AWAY GROUND SEED COUNT; NODNA=1 strips the DNA and sets
## every pull at 1, as the test suites do.

class Stand extends RefCounted:
	func think(i: int, view, _ground, _dice) -> Dictionary:
		return {"target": view.pos_of(i)}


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
	var bare := OS.get_environment("NODNA") == "1"
	var stand := OS.get_environment("STAND") == "1"
	var long := float(OS.get_environment("LONG")) if OS.get_environment("LONG") != "" else 1.6
	var sides: Array = []
	for n in 2:
		var sq = squad.new(gdb.club_name(args[n]), gdb.club_list(args[n]), n == 0, args[n])
		sides.append(fv.assign(sq.ground, sq.bench).map(func(e):
			var c: Dictionary = (e as Dictionary).duplicate()
			c["player"] = (c["player"] as Dictionary).duplicate(true)
			if bare:
				(c["player"] as Dictionary).erase("roles")
				(c["player"] as Dictionary).erase("dna")
			return c))
	var spells := 0
	var longs := 0
	for k in int(args[4]):
		var ms: Array = bp.both_sides(d, sides[0], sides[1])
		if bare:
			var t = ms[0].dna_table()
			for th in t.pulls:
				t.pulls[th] = 1.0
		var w = bw.make(d, g, sides[0], sides[1], int(args[3]) + k, ms, null, true)
		var names: Array = w.men.map(func(m): return str(m["player"].get("real_name", m["player"].get("name", ""))).get_slice(" ", 1))
		var lines: Array = []
		var since := -1
		var st := 0
		var heard := 0
		var by := ""
		var stood := -1
		while w.ok() and w.over == "" and st < (2400 if not stand else 900):
			w.step()
			st += 1
			while heard < w.happenings.size():
				var h: Dictionary = w.happenings[heard]
				heard += 1
				var kind := str(h["kind"])
				lines.append("  %.3f == %s %s" % [w.now() - w.throw_step * 0.025, kind, names[int(h["i"])] if int(h["i"]) >= 0 else ""])
				if kind == "hitout":
					lines.append("     aim %s from %s to %s" % [w.last_tap["aim"], w.last_tap["from"], names[int(w._tap_to[0 if int(h["i"]) == w.HOME_RUCK else 1])] if int(w._tap_to[0 if int(h["i"]) == w.HOME_RUCK else 1]) >= 0 else "nobody"])
				if kind in ["hitout", "no_hitout", "handball", "spill"]:
					since = st
					by = kind
				if kind == "gather":
					var took := (st - since) * 0.025
					spells += 1
					if took >= long and not stand:
						longs += 1
						print("LONG %d %s %.2f s, %s has it" % [int(args[3]) + k, by, took, names[int(h["i"])]])
						print("\n".join(PackedStringArray(lines)))
					since = -1
					if not stand:
						lines = []
					elif stood < 0:
						stood = int(h["i"])
						ms[stood] = Stand.new()
						w._minds[stood] = ms[stood]
						lines = ["  %.3f %s has it at %s going %.1f" % [w.now() - w.throw_step * 0.025, names[stood], w.men[stood]["move"].pos, w.men[stood]["move"].vel.length()]]
						since = st
			if stand and stood >= 0:
				var there := -1.0 if (w.gone_at as Array).is_empty() else (st - since) * 0.025
				if there >= 0.0 or int(w.ball.holder) != stood or (st - since) * 0.025 >= 3.0:
					if there < 0.0 and int(w.ball.holder) == stood:
						longs += 1
						print("NOBODY %d gets to %s" % [int(args[3]) + k, names[stood]])
						print("\n".join(PackedStringArray(lines)))
					break
			if st % 4 == 0 and since >= 0:
				var b := Vector2(w.ball.pos.x, w.ball.pos.y)
				var near: Array = range(36).filter(func(i): return not stand or stood < 0 or (i < 18) != (stood < 18))
				near.sort_custom(func(a, c): return w.men[a]["move"].pos.distance_to(b) < w.men[c]["move"].pos.distance_to(b))
				var out: Array = []
				for i in near.slice(0, 5):
					var mv = w.men[i]["move"]
					out.append("%s%s %.1fm %.1fm/s %s%s to(%.1f,%.1f) %s" % ["" if i < 18 else "'", names[i], mv.pos.distance_to(b), mv.vel.length(), w.job_of(i),
							" due%d" % mv._due.size() if not mv._due.is_empty() else "", mv.target.x, mv.target.y, ("[%s]" % str(ms[i].why).left(46)) if "why" in ms[i] else ""])
				lines.append("  %.2f b(%.1f,%.1f,%.1f) %.1fm/s mode%d | %s" % [w.now() - w.throw_step * 0.025, b.x, b.y, w.ball.pos.z, Vector2(w.ball.vel.x, w.ball.vel.y).length(), int(w.ball.mode), " | ".join(out)])
		if since >= 0 and not stand:
			print("LEFT %d %s over '%s' after %d steps" % [int(args[3]) + k, by, w.over, st])
			print("\n".join(PackedStringArray(lines.slice(-60))))
		if not w.ok():
			print("BAD %d %s" % [int(args[3]) + k, str(w.problems)])
	print("SPELLS %d of them long %d" % [spells, longs])
	quit()
