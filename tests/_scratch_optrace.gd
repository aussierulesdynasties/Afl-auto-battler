extends SceneTree
## Scratch: what each man with the ball weighs each time he thinks, from the hit to the first kick. HOME AWAY GROUND SEED COUNT. Not committed.
class Watch:
	var inner
	var names: Array = []
	var zero := 0.0
	func dna_table():
		return inner.dna_table()
	func think(k: int, view, ground, dice) -> Dictionary:
		var out: Dictionary = inner.think(k, view, ground, dice)
		if view.ball_mode == 4 and view.ball_holder == k:
			var here: Vector2 = view.pos_of(k)
			var near: Array = inner._theirs_within(view, here, inner._crowd)
			var on := -1
			for i in near:
				if on < 0 or view.pos_of(i).distance_to(here) < view.pos_of(on).distance_to(here):
					on = i
			var pr: float = inner._pressure_of(view, on) if on >= 0 else 0.0
			var os: Array = inner.options(view, ground, pr, inner._blind, false, inner._on_way)
			os.sort_custom(func(a, b): return float(a["worth"]) > float(b["worth"]))
			var txt := ""
			var seen := {}
			for o in os:
				if int(seen.get(o["ball"], 0)) >= 2:
					continue
				seen[o["ball"]] = int(seen.get(o["ball"], 0)) + 1
				var to := int(o.get("to", -1))
				txt += " | %s%s %.2f" % [o["ball"], (" " + names[to] + " %.0fm" % view.pos_of(to).distance_to(here)) if to >= 0 else (" bounce" if o.get("bounce", false) else ""), o["worth"]]
			print("  OPT %.2f %s (%.0f, %.0f) going %.1f, nearest of theirs %s %.1f m%s%s: %s %s%s" % [view.t - zero, names[k], here.x, here.y, view.vel_of(k).length(),
					names[on] if on >= 0 else "-", view.pos_of(on).distance_to(here) if on >= 0 else INF, " BLIND" if inner._blind else "",
					" can act in %.2f" % maxf(inner._got_at + inner._react - view.t, 0.0) if inner._got_at + inner._react > view.t else "",
					out.get("ball", "-"), names[int(out["to"])] if int(out.get("to", -1)) >= 0 else "", txt])
		return out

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
		var ms: Array = bp.both_sides(d, sides[0], sides[1], {})
		var minds: Array = []
		for m in ms:
			var x := Watch.new()
			x.inner = m
			minds.append(x)
		var w = bw.make(d, g, sides[0], sides[1], int(args[3]) + k, minds, null, true)
		var names: Array = w.men.map(func(m): return str(m["player"].get("real_name", m["player"].get("name", ""))).get_slice(" ", 1))
		for x in minds:
			x.names = names
			x.zero = w.throw_step * 0.025
		print("SEED %d" % (int(args[3]) + k))
		var st := 0
		var heard := 0
		while w.ok() and w.over == "" and st < 1200:
			w.step()
			st += 1
			while heard < w.happenings.size():
				var h: Dictionary = w.happenings[heard]
				heard += 1
				print("  %.2f %s %s" % [w.now() - w.throw_step * 0.025, h["kind"], names[int(h["i"])] if int(h["i"]) >= 0 else ""])
		if not w.ok():
			print("BAD %s" % str(w.problems))
		print("END %s" % w.over)
	quit()
