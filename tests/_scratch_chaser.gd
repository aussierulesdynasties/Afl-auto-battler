extends SceneTree
## TEMP: one man's run in fine steps: HOME AWAY GROUND SEED NAME FROM TO (seconds from the throw); NODNA=1, STAND=1 as in _scratch_loose.gd.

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
	var tags := {}
	var pair := OS.get_environment("TAG").replace("_", " ").replace("+", ">")
	if pair != "":
		var ids := ["", ""]
		for q in 2:
			for sd in sides:
				for e in sd:
					if str(e["player"].get("real_name", e["player"].get("name", ""))) == pair.get_slice("@", 0).get_slice(">", q):
						ids[q] = str(e["player"]["id"])
		tags[ids[0]] = ids[1]
		for sd in sides:
			var mine = null
			var there = null
			for e in sd:
				if str(e["player"]["id"]) == ids[0]:
					mine = e
				if not bool(e.get("bench", false)) and str(e["slot"]["key"]) == pair.get_slice("@", 1):
					there = e
			if mine != null and mine != there:
				var p = mine["player"]
				mine["player"] = there["player"]
				there["player"] = p
	var ms: Array = bp.both_sides(d, sides[0], sides[1], tags)
	if bare:
		var t = ms[0].dna_table()
		for th in t.pulls:
			t.pulls[th] = 1.0
	var w = bw.make(d, g, sides[0], sides[1], int(args[3]), ms, null, true)
	var names: Array = w.men.map(func(m): return str(m["player"].get("real_name", m["player"].get("name", ""))).get_slice(" ", 1))
	var who: Array = [6, 7, 8, 24, 25, 26] if args[4] == "mids" else Array(args[4].split(":")).map(func(n): return range(36).filter(func(i): return str(names[i]).contains(n))[0])
	var stood := -1
	var heard := 0
	var was := {}
	while w.ok() and w.over == "" and w.now() - w.throw_step * 0.025 < float(args[6]):
		w.step()
		while heard < w.happenings.size():
			var h: Dictionary = w.happenings[heard]
			heard += 1
			print("%.3f == %s %s" % [w.now() - w.throw_step * 0.025, h["kind"], names[int(h["i"])] if int(h["i"]) >= 0 else ""])
			if stand and stood < 0 and str(h["kind"]) == "gather":
				stood = int(h["i"])
				ms[stood] = Stand.new()
				w._minds[stood] = ms[stood]
		var t: float = w.now() - w.throw_step * 0.025
		if t < float(args[5]):
			continue
		for i in who:
			var mv = w.men[i]["move"]
			var why := str(ms[i].why) if "why" in ms[i] else ""
			var now := "%s|%s|%d" % [w.job_of(i), why, mv._due.size()]
			var to: Vector2 = mv.target - mv.pos
			if int(w.steps) % 2 == 0 or was.get(i, "") != now:
				print("%.3f %s [%.3f m out] at (%.3f,%.3f) %.2f m/s heading %.0f | to (%.1f,%.1f) %.1f m off, %.0f off his line | going (%.1f,%.1f) changing (%.1f,%.1f) near %.2f pace %.1f holds %s due %d top %.2f | %s: %s" % [t, names[i], mv.pos.length(), mv.pos.x, mv.pos.y, mv.vel.length(),
						rad_to_deg(mv.vel.angle()), mv.target.x, mv.target.y, to.length(), rad_to_deg(mv.vel.angle_to(to)) if mv.vel != Vector2.ZERO else 0.0, mv.going.x, mv.going.y, mv.changing.x, mv.changing.y, mv.near, mv.pace, mv._holds, mv._due.size(), mv.top, w.job_of(i), why.left(60)])
			was[i] = now
	print("OVER ", w.over, " ", w.problems)
	quit()
