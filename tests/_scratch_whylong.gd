extends SceneTree
## Scratch: each time a man wins the ball, how the other side comes at him: who can be on him soonest as he takes it, how
## far off, how fast, how long he goes on with his old line first, and how far the man with it then runs. Not committed.
## godot --headless --path . --script tests/_scratch_whylong.gd -- COL BRL MCG 42000 15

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
	var bb = load("res://scripts/sim/brain/BrainBall.gd")
	var g = load("res://scripts/sim/brain/BrainGround.gd").named(args[2], d)
	var from: int = int(OS.get_environment("SEED0")) if OS.get_environment("SEED0") != "" else int(args[3])
	var many: int = int(OS.get_environment("SEEDS")) if OS.get_environment("SEEDS") != "" else int(args[4])
	var sides: Array = []
	for n in 2:
		var sq = squad.new(gdb.club_name(args[n]), gdb.club_list(args[n]), n == 0, args[n])
		sides.append(fv.assign(sq.ground, sq.bench))
	for k in many:
		var ms: Array = bp.both_sides(d, sides[0], sides[1], {})
		var w = bw.make(d, g, sides[0], sides[1], from + k, ms, null, true)
		var st := 0
		var told := 0
		var turn := 0
		var hold := {}
		while w.ok() and w.over == "" and st < 1200:
			w.step()
			st += 1
			var new_who := -1
			while told < w.happenings.size():
				var h: Dictionary = w.happenings[told]
				told += 1
				if str(h["kind"]) == "gather":
					new_who = int(h["i"])
			var has: int = w._holder if int(w.ball.mode) == bb.Mode.HELD else -1
			if not hold.is_empty() and (has != int(hold["who"]) or new_who >= 0):
				_say(from + k, hold)
				hold = {}
			if new_who >= 0 and has == new_who:
				turn += 1
				var mind = w._minds[18 if new_who < 18 else 0]
				var near := INF
				var who := -1
				for i in range(18 if new_who < 18 else 0, 36 if new_who < 18 else 18):
					var t: float = mind._time_to_man(w.view(i), i, new_who)
					if t < near:
						near = t
						who = i
				var five := 0
				for i in range(18 if new_who < 18 else 0, 36 if new_who < 18 else 18):
					if w._pos(i).distance_to(w._pos(new_who)) < 5.0:
						five += 1
				var to: Vector2 = (w._pos(new_who) - w._pos(who)).normalized()
				hold = {"who": new_who, "turn": turn, "t": w.now(), "at": w._pos(new_who), "ran": 0.0, "near": who, "s": near,
						"off": w._pos(who).distance_to(w._pos(new_who)), "v": w.men[who]["move"].vel.length(), "toward": w.men[who]["move"].vel.dot(to),
						"carry": 0.0, "job": w.job_of(who), "own": w._minds[new_who]._opposite, "own_off": 0.0, "own_carry": 0.0, "five": five,
						"close": INF, "on": -1.0, "steps": 0, "his_v": w.men[new_who]["move"].vel.length()}
				hold["own_off"] = w._pos(int(hold["own"])).distance_to(w._pos(new_who)) if int(hold["own"]) >= 0 else -1.0
				hold["last"] = w._pos(new_who)
			elif not hold.is_empty():
				hold["steps"] += 1
				hold["ran"] += (hold["last"] as Vector2).distance_to(w._pos(int(hold["who"])))
				hold["last"] = w._pos(int(hold["who"]))
				if int(hold["steps"]) <= 12:
					hold["carry"] = maxf(hold["carry"], w.men[int(hold["near"])]["move"].carry_left())
					if int(hold["own"]) >= 0:
						hold["own_carry"] = maxf(hold["own_carry"], w.men[int(hold["own"])]["move"].carry_left())
				if int(hold["steps"]) == 12:
					hold["then"] = w.job_of(int(hold["near"]))
				for i in range(18 if int(hold["who"]) < 18 else 0, 36 if int(hold["who"]) < 18 else 18):
					var off: float = w._pos(i).distance_to(w._pos(int(hold["who"])))
					hold["close"] = minf(hold["close"], off)
		if not hold.is_empty():
			_say(from + k, hold)
		print("ND %d %s" % [from + k, w.over if w.ok() else str(w.problems)])
	quit()


func _say(seed_of: int, h: Dictionary) -> void:
	print("WL %d %d %d %.1f %.2f %d %.2f %.2f %.2f %.2f %.2f %s>%s %d %.2f %.2f %d %.2f" % [seed_of, h["turn"], h["who"], h["ran"], int(h["steps"]) * 0.025,
			h["near"], h["s"], h["off"], h["v"], h["toward"], h["carry"], h["job"], h.get("then", "-"), h["own"], h["own_off"], h["own_carry"], h["five"], h["close"]])
