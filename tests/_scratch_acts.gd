extends SceneTree
## Scratch: each time a man makes up his mind to join in where he need not (goes in too, blocks, backs up the tackle):
## how far from the ball he is and his chance of getting there. Not committed.
## godot --headless --path . --script tests/_scratch_acts.gd -- SYD MEL MCG 47000 40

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
		sides.append(fv.assign(sq.ground, sq.bench).map(func(e):
			var c: Dictionary = (e as Dictionary).duplicate()
			c["player"] = (c["player"] as Dictionary).duplicate(true)
			return c))
	var from := int(OS.get_environment("SEED0")) if OS.get_environment("SEED0") != "" else int(args[3])
	for k in int(OS.get_environment("SEEDS")) if OS.get_environment("SEEDS") != "" else int(args[4]):
		Seen.seed_now = from + k
		var ms: Array = bp.both_sides(d, sides[0], sides[1])
		var seen: Array = []
		for m in ms:
			seen.append(Seen.new(m))
		var w = bw.make(d, g, sides[0], sides[1], Seen.seed_now, seen, null, true)
		var st := 0
		while w.ok() and w.over == "" and st < 1200:
			w.step()
			st += 1
		if not w.ok():
			print("BAD %d %s" % [Seen.seed_now, str(w.problems)])
	print("DONE from %d" % from)
	quit(0)


class Seen extends RefCounted:
	static var seed_now := 0
	var inner
	var last := ""
	func _init(mind) -> void:
		inner = mind
	func dna_table():
		return inner.dna_table()
	func think(k: int, view, ground, dice) -> Dictionary:
		var out: Dictionary = inner.think(k, view, ground, dice)
		var w := str(out.get("why", ""))
		var kind := "in" if w.contains("going in too") else "block" if w.contains("body in the way") else "back" if w.contains("backing up") else ""
		if kind != "":
			var p := NAN
			var gain := NAN
			var outlet := NAN
			if kind == "back":
				var left := maxf(inner._any_got_at + inner._react - view.t, 0.0)
				p = inner._beats(float(inner._goers(view)[3]), left)
			else:
				var mate: int = inner._gets_there_first(view, inner._side)
				var opp: int = inner._gets_there_first(view, -inner._side)
				if mate >= 0 and opp >= 0:
					var at: Vector2 = inner._gets_to(view, mate)["at"]
					var t_opp := float(inner._gets_to(view, opp)["t"])
					var t_mate := float(inner._gets_to(view, mate)["t"])
					var t_next := INF
					for i in 36:
						if int(view.roster[i]["side"]) != inner._side and i != opp and (inner._had or not inner._rucks.has(i)):
							t_next = minf(t_next, float(inner._gets_to(view, i, t_next)["t"]))
					t_opp = minf(t_opp, t_next)
					var p0: float = inner._beats(t_mate, t_opp)
					var won := "hard" if t_opp - t_mate < inner._react else "loose"
					outlet = p0 * maxf(inner._ours("directed", view.pos_of(inner._me)) - inner._ours(won, at), 0.0)
					if kind == "in":
						var mine := float(inner._gets_to(view, inner._me)["t"])
						p = inner._beats(mine, t_opp)
						gain = inner._beats(inner._together(t_mate, mine), t_opp) - p0
					else:
						var cut: Vector2 = view.pos_of(opp).lerp(at, 0.5)
						p = inner._beats(inner._secs_turn(inner._me, view.vel_of(inner._me), cut - view.pos_of(inner._me), 0.0), inner._secs_turn(opp, view.vel_of(opp), cut - view.pos_of(opp), 0.0))
						gain = p * (inner._beats(t_mate, t_next) - p0)
			var off: float = view.pos_of(k).distance_to(Vector2(view.ball_pos.x, view.ball_pos.y))
			print("ACT %s %s %d %.3f %d %.1f %.4f %.4f %.3f" % [kind, "new" if last != kind else "on", seed_now, view.t, k, off, p, gain, outlet])
		last = kind
		return out
