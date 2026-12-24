extends SceneTree
## Scratch: what happens round a loose ball, over many centre ball-ups. Not committed.
## -- CLUBA CLUBB GROUND SEED0 MANY [say]
func _initialize() -> void:
	_run.call_deferred()

func _mid(a: Array) -> float:
	a.sort()
	return a[a.size() / 2] if not a.is_empty() else NAN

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
	var bb = load("res://scripts/sim/brain/BrainBall.gd")
	var g = load("res://scripts/sim/brain/BrainGround.gd").named(args[2], d)
	var say := args.size() > 5
	var sides: Array = []
	for n in 2:
		var sq = squad.new(gdb.club_name(args[n]), gdb.club_list(args[n]), n == 0, args[n])
		sides.append(fv.assign(sq.ground, sq.bench))
	var turns := {"loose": 0, "held": 0}
	var slow := 0.0
	var sup := 0.0
	var loose_s := 0.0
	var firsts: Array = []
	var kicks: Array = []
	var overs := {}
	var gathers := {"air": 0, "hop up": 0, "hop top": 0, "hop down": 0, "grass": 0}
	var bouts := {}
	var knocks: Array = []
	var past := 0
	var picks: Array = []
	var clock := Time.get_ticks_msec()
	for k in int(args[4]):
		turns = {"loose": 0, "held": 0}
		slow = 0.0
		sup = 0.0
		loose_s = 0.0
		firsts = []
		kicks = []
		gathers = {"air": 0, "hop up": 0, "hop top": 0, "hop down": 0, "grass": 0}
		bouts = {}
		knocks = []
		past = 0
		picks = []
		var ms := Time.get_ticks_msec()
		var one := -1
		var tap := {}
		var w = bw.make(d, g, sides[0], sides[1], int(args[3]) + k, bp.both_sides(d, sides[0], sides[1], {}), null, true)
		var was := {}
		var hit := -1.0
		var first := false
		var st := 0
		var told := 0
		var bout := ""
		var from := 0.0
		var by := {}
		var before := [0.0, 0.0, false, 0]
		var open := -1
		while w.ok() and w.over == "" and st < 1600:
			before = [w.ball.pos.z, w.ball.vel.z, w.ball.has_bounced, int(w.ball.mode)]
			w.step()
			st += 1
			while told < w.happenings.size():
				var h: Dictionary = w.happenings[told]
				told += 1
				var kind := str(h["kind"])
				if kind == "hitout":
					tap = {"by": int(h["i"]), "to": int(w._tap_to[0 if int(h["i"]) == w.HOME_RUCK else 1])}
				if kind == "gather":
					if one < 0:
						one = int(h["i"])
					if open >= 0:
						var n: Dictionary = knocks[open]
						n["got"] = int(h["i"])
						n["in"] = w.now() - float(n["t"])
						open = -1
					var how := "air"
					if before[3] == bb.Mode.LOOSE:
						how = "grass"
					elif before[2]:
						how = "hop top" if absf(before[1]) < 0.7 else ("hop up" if before[1] > 0.0 else "hop down")
						picks.append(before[0])
					gathers[how] += 1
					if bout != "":
						var e: Array = bouts.get(bout, [])
						e.append(w.now() - from)
						bouts[bout] = e
					bout = ""
				elif kind in ["hitout", "no_hitout", "spill", "handball"]:
					bout = kind
					bouts[kind + "_n"] = int(bouts.get(kind + "_n", 0)) + 1
					from = w.now()
					open = -1
				elif kind == "knock_on":
					var n := {"seed": int(args[3]) + k, "t": w.now(), "by": int(h["i"]), "to": w._meant_for, "got": -1, "in": 0.0, "h": before[0]}
					knocks.append(n)
					open = knocks.size() - 1
			if hit < 0.0:
				if not w.last_tap.is_empty():
					hit = w.now()
				else:
					continue
			var mode := "held" if int(w.ball.mode) == bb.Mode.HELD else "loose"
			if mode == "held" and not first:
				first = true
				firsts.append(w.now() - hit)
			if mode == "loose" and w.over == "":
				loose_s += w.step_s
				for i in 36:
					var near: bool = w._pos(i).distance_to(Vector2(w.ball.pos.x, w.ball.pos.y)) <= 0.835 and w.ball.pos.z < 2.0 and w.ball.has_bounced or (int(w.ball.mode) == bb.Mode.LOOSE and w._pos(i).distance_to(Vector2(w.ball.pos.x, w.ball.pos.y)) <= 0.835)
					if near and not by.has(i):
						past += 1
					if near:
						by[i] = true
					else:
						by.erase(i)
			for i in 36:
				var mind = w._minds[i]
				if not mind._square() or w.job_of(i) != "support" or mind._blocking or w.ball.holder == i:
					was.erase(i)
					continue
				if mode == "loose":
					sup += w.step_s
					if (w.men[i]["move"].vel as Vector2).length() < 2.5:
						slow += w.step_s
				var way: Vector2 = mind._away
				if was.has(i) and way != Vector2.ZERO and was[i] != Vector2.ZERO and way != was[i] and absf(way.angle_to(was[i])) > deg_to_rad(60.0):
					turns[mode] += 1
				was[i] = way
		if not w.ok():
			print("PROBLEM seed %d %s" % [int(args[3]) + k, str(w.problems)])
		overs[w.over] = int(overs.get(w.over, 0)) + 1
		if w.over == "kick":
			kicks.append(w.now() - hit)
		print("BU " + JSON.stringify({"seed": int(args[3]) + k, "over": w.over, "first": firsts, "kick": kicks, "bouts": bouts, "taken": gathers, "picks": picks, "knocks": knocks, "past": past, "sup": sup, "slow": slow, "turns": turns, "loose": loose_s, "ms": Time.get_ticks_msec() - ms, "one": one, "tap": tap}))
	print("END")
	quit()

