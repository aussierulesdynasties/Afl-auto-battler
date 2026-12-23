extends SceneTree
## Scratch: the ball-ups where a back came out from in front at the man with it, sure of him: a tenth of a second at a time, what
## he and that man did next. Not committed. godot --headless --path . --script tests/_scratch_sure.gd

const ALL := [["COL", "BRL", 42101, 4.45, "Jack Crisp"], ["COL", "BRL", 42201, 5.18, "Darragh Joyce"], ["COL", "BRL", 42289, 6.15, "Dan Houston"],
	["GEE", "HAW", 40000, 6.90, "Tom Stewart"], ["GEE", "HAW", 40049, 2.45, "Conor Nash"], ["GEE", "HAW", 40058, 2.70, "Conor Nash"],
	["GEE", "HAW", 40107, 1.78, "Lloyd Meek"], ["GEE", "HAW", 40202, 5.20, "Jai Newcombe"], ["GEE", "HAW", 40243, 2.20, "Max Holmes"],
	["GEE", "HAW", 40273, 1.72, "Tom Atkins"], ["SYD", "MEL", 47215, 5.75, "Brodie Grundy"]]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var gdb = root.get_node("GameDB")
	root.get_node("GameState").autosave_enabled = false
	var squad = load("res://scripts/sim/Squad.gd")
	var fv = load("res://scripts/ui/FormationView.gd")
	var d = load("res://scripts/sim/brain/BrainData.gd").load_shipped()
	var bp = load("res://scripts/sim/brain/BrainPlayer.gd")
	var bw = load("res://scripts/sim/brain/BrainWorld.gd")
	var g = load("res://scripts/sim/brain/BrainGround.gd").named("MCG", d)
	for one in ALL:
		var sides: Array = []
		for n in 2:
			var sq = squad.new(gdb.club_name(one[n]), gdb.club_list(one[n]), n == 0, one[n])
			sides.append(fv.assign(sq.ground, sq.bench))
		var ms: Array = bp.both_sides(d, sides[0], sides[1], {})
		var w = bw.make(d, g, sides[0], sides[1], int(one[2]), ms, null, true)
		var names: Array = w.men.map(func(m): return str(m["player"].get("real_name", m["player"].get("name", ""))))
		var me: int = names.find(str(one[4]))
		var h := -1
		var told := 0
		var st := 0
		print("GO %s v %s %d %s" % [one[0], one[1], one[2], one[4]])
		while w.ok() and w.over == "" and st < 1200:
			w.step()
			st += 1
			var t: float = w.now() - w.throw_step * 0.025
			var near := t > float(one[3]) - 0.3 and t < float(one[3]) + 2.2
			if h < 0 and t >= float(one[3]) - 0.011:
				h = w._holder
				print("  starts at %s, %.1f m off" % [names[h] if h >= 0 else "nobody", w._pos(me).distance_to(w._pos(h)) if h >= 0 else NAN])
			while told < w.happenings.size():
				var e: Dictionary = w.happenings[told]
				told += 1
				if near:
					print("  %.2f EVENT %s %s" % [t, str(e["kind"]), names[int(e["i"])] if int(e.get("i", -1)) >= 0 else ""])
			if near and st % 4 == 0:
				var k: int = h if h >= 0 else (w._holder if w.ball.mode == 4 else -1)
				if k >= 0:
					print("  %.2f gap %.2f he %.1f m/s %s (%s) | %s %.1f m/s %s has it %s" % [t, w._pos(me).distance_to(w._pos(k)), w.men[me]["move"].vel.length(),
							str(ms[me].job), str(ms[me].why).left(70), names[k], w.men[k]["move"].vel.length(), str(ms[k].job), str(w.ball.mode == 4 and w._holder == k)])
		print("END %d %s %.2f %s" % [one[2], w.over, w.now() - w.throw_step * 0.025, str(w.problems)])
	quit()
