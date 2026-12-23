extends SceneTree
## Scratch: what each of the eight men in the square does from the hit to the first man having it, how often he changes
## his mind on the way, and where the side without it stands as it is taken. Not committed.
## godot --headless --path . --script tests/_scratch_drops.gd -- COL BRL MCG 42000 15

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
		var hit := -1.0
		var got := -1.0
		var who := -1
		var told := 0
		var st := 0
		var did := {}
		var men: Array = []
		for i in 36:
			if i % 18 in [6, 7, 8, 11]:
				men.append(i)
				did[i] = []
		while w.ok() and w.over == "" and st < 1200:
			w.step()
			st += 1
			while told < w.happenings.size():
				var h: Dictionary = w.happenings[told]
				told += 1
				if str(h["kind"]) in ["hitout", "no_hitout"]:
					hit = float(h["t"])
				elif str(h["kind"]) == "gather" and got < 0.0:
					got = float(h["t"])
					who = int(h["i"])
			if hit >= 0.0 and got < 0.0:
				for i: int in men:
					var job := "block" if w._minds[i]._blocking else str(w.job_of(i))
					var row: Array = did[i]
					if row.is_empty() or str(row[-1][1]) != job:
						row.append([snappedf(w.now() - hit, 0.01), job])
			if got >= 0.0:
				break
		if got < 0.0:
			print("DR %d none" % (from + k))
			continue
		for i: int in men:
			var row: Array = did[i]
			var says := ""
			for r in row:
				says += " %s@%.2f" % [r[1], r[0]]
			print("DR %d %d %s%s" % [from + k, i, "own" if (i < 18) == (who < 18) else "other", says])
		# The side without it, as it is taken and 0.7 s on: how far off his own man each is, and how fast he goes.
		var line := ""
		var after := 0
		var rows := {}
		for turn in 2:
			for i: int in men:
				if (i < 18) == (who < 18):
					continue
				var opp: int = w._minds[i]._opposite
				var gap: float = w._pos(i).distance_to(w._pos(opp)) if opp >= 0 else -1.0
				var pack := [gap, w._pos(i).distance_to(w._pos(who)), w.men[i]["move"].vel.length()]
				if turn == 0:
					rows[i] = pack
				else:
					rows[i] += pack
			if turn == 0:
				for n in w.react_steps:
					if not w.ok() or w.over != "":
						break
					w.step()
					after += 1
		for i: int in rows:
			var r: Array = rows[i]
			print("GP %d %d %d %.2f %.2f %.2f %.2f %.2f %.2f" % [from + k, i, after, r[0], r[1], r[2], r[3], r[4], r[5]])
	quit()
