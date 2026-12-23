extends SceneTree
## Scratch: every time a man sets out to put his body in the way for a team-mate at a loose ball, what comes of it.
## Not committed. godot --headless --path . --script tests/_scratch_blocks.gd -- SYD MEL MCG 47000 15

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
	var from: int = int(OS.get_environment("SEED0")) if OS.get_environment("SEED0") != "" else int(args[3])
	var many: int = int(OS.get_environment("SEEDS")) if OS.get_environment("SEEDS") != "" else int(args[4])
	var sides: Array = []
	for n in 2:
		var sq = squad.new(gdb.club_name(args[n]), gdb.club_list(args[n]), n == 0, args[n])
		sides.append(fv.assign(sq.ground, sq.bench))
	for k in many:
		var seed_at := from + k
		var ms: Array = bp.both_sides(d, sides[0], sides[1], {})
		var w = bw.make(d, g, sides[0], sides[1], seed_at, ms, null, true)
		var st := 0
		# man -> his block: what he set out to do and what came of it
		var on := {}
		while w.ok() and w.over == "" and st < 1200:
			var was: Array = []
			for i in 36:
				was.append(w.men[i]["move"].vel)
			w.step()
			st += 1
			var held: bool = w.ball.mode == 4
			for b in 36:
				if ms[b]._blocking and not held and not on.has(b):
					var side := 1 if b < 18 else -1
					var view = w.view(b)
					var o: int = ms[b]._gets_there_first(view, -side)
					var m: int = ms[b]._gets_there_first(view, side)
					if o < 0 or m < 0:
						continue
					var to: Dictionary = ms[b]._gets_to(view, o)
					var tm: Dictionary = ms[b]._gets_to(view, m)
					var chance := -1.0
					var then := -1.0
					if ms[b].has_method("_ways_to_block"):
						var near := INF
						for q in ms[b]._ways_to_block(view, o, to, INF):
							var gap: float = (q["at"] as Vector2).distance_to(ms[b]._stands_at)
							if gap < near:
								near = gap
								chance = q["chance"]
								then = q["t"]
					elif ms[b].has_method("_in_the_way_of"):
						chance = float(ms[b]._in_the_way_of(view, o, to["at"])["chance"])
					var bpos: Vector2 = w.men[b]["move"].pos
					var opos: Vector2 = w.men[o]["move"].pos
					on[b] = {"t": w.now(), "o": o, "m": m, "to": float(to["t"]), "tm": float(tm["t"]), "chance": chance, "then": then,
							"apart": bpos.distance_to(opos), "obal": opos.distance_to(to["at"]), "bbal": bpos.distance_to(to["at"]),
							"near": INF, "touch": 0, "lost": 0.0, "looks": 0, "two": ms[b]._holds("Two Way Runner"), "got": -1.0, "by": -1, "gap0": -1.0, "gap7": -1.0}
			for b in on.keys():
				var r: Dictionary = on[b]
				var o: int = r["o"]
				var mo = w.men[o]["move"]
				var apart: float = (mo.pos as Vector2).distance_to(w.men[b]["move"].pos)
				if held and float(r["got"]) < 0.0:
					r["got"] = w.now()
					r["by"] = w.ball.holder
					r["gap0"] = (mo.pos as Vector2).distance_to(w.men[w.ball.holder]["move"].pos)
				r["near"] = minf(r["near"], apart)
				r["looks"] += 1 if ms[b]._blocking and not held else 0
				if apart < 0.46:
					r["touch"] += 1
					r["lost"] += maxf((was[o] as Vector2).length() - (mo.vel as Vector2).length(), 0.0)
				var since: float = w.now() - float(r["got"]) if float(r["got"]) >= 0.0 else -1.0
				if since >= 0.7 and float(r["gap7"]) < 0.0:
					r["gap7"] = (mo.pos as Vector2).distance_to(w.men[r["by"]]["move"].pos)
				if since >= 0.7 or w.over != "" or w.now() - float(r["t"]) > 4.0:
					var h: int = r["by"]
					var got := "nobody" if h < 0 else "mate" if h == int(r["m"]) else "the blocked man" if h == o else "the blocker" if h == b else "his side" if (h < 18) == (b < 18) else "their side"
					print("BL %d t %.2f %d on %d for %d two %d | chance %.2f then %.2f they %.2f mate %.2f | apart %.1f, %.1f and %.1f m from it | nearest %.2f touching %d looks %d lost %.1f | %s after %.2f, blocked man off him %.1f then %.1f" % [
							seed_at, r["t"], b, o, r["m"], 1 if r["two"] else 0, r["chance"], r["then"], r["to"], r["tm"], r["apart"], r["obal"], r["bbal"],
							r["near"], r["touch"], r["looks"], r["lost"], got, float(r["got"]) - float(r["t"]) if h >= 0 else -1.0, r["gap0"], r["gap7"]])
					on.erase(b)
		print("END %d %s %.2f %s" % [seed_at, w.over, w.now(), "" if w.ok() else str(w.problems)])
	quit()
