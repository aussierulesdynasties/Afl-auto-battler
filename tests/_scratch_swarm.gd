extends SceneTree
## Scratch: how many men are going at the man with the ball at once, each quarter second he has it. Not committed.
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
	var sides: Array = []
	for n in 2:
		var code: String = ["COL", "BRL"][n]
		var sq = squad.new(gdb.club_name(code), gdb.club_list(code), n == 0, code)
		sides.append(fv.assign(sq.ground, sq.bench).map(func(e):
			var c: Dictionary = (e as Dictionary).duplicate()
			c["player"] = (c["player"] as Dictionary).duplicate(true)
			return c))
	var from := int(OS.get_environment("SEED0"))
	for s in range(from, from + int(OS.get_environment("SEEDS"))):
		var ms: Array = bp.both_sides(d, sides[0], sides[1])
		var w = bw.make(d, g, sides[0], sides[1], s, ms, null, true)
		var st := 0
		var n := {}       # how many go at him -> quarter seconds
		var lag := {}     # the same, only those 10 m or more behind him
		var most := 0
		var at := 0.0
		var starts := 0   # how often a man of theirs starts going at him, and how soon the same man starts again
		var again := 0
		var was := {}
		var last := {}
		while w.ok() and w.over == "" and st < 1200:
			w.step()
			st += 1
			if st % 10 != 0 or int(w.ball.mode) != 4:
				continue
			var h: int = w._holder
			var goal: Vector2 = g.goal_centre(1 if h < 18 else -1)
			var here: Vector2 = w.men[h]["move"].pos
			var c := 0
			var far := 0
			for i in 36:
				var p: bool = str(w.job_of(i)) == "press"
				if p and not bool(was.get(i, false)):
					starts += 1
					if last.has(i) and w.now() - float(last[i]) < 1.0:
						again += 1
				if not p and bool(was.get(i, false)):
					last[i] = w.now()
				was[i] = p
			for i in 36:
				if (i < 18) != (h < 18) and w.job_of(i) == "press":
					c += 1
					var p: Vector2 = w.men[i]["move"].pos
					if p.distance_to(here) >= 10.0 and p.distance_to(goal) > here.distance_to(goal):
						far += 1
			n[c] = int(n.get(c, 0)) + 1
			lag[far] = int(lag.get(far, 0)) + 1
			if c > most:
				most = c
				at = w.now()
		print("SWARM %d most %d at %.2f all %s behind %s starts %d again %d" % [s, most, at, JSON.stringify(n), JSON.stringify(lag), starts, again])
	quit(0)
