extends SceneTree
## TEMP: the reads and bets of some ball-ups as they are made (READTRACE=1), and each job change of a man of the side without it:
## HOME AWAY GROUND SEED COUNT.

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
	var sides: Array = []
	for n in 2:
		var sq = squad.new(gdb.club_name(args[n]), gdb.club_list(args[n]), n == 0, args[n])
		sides.append(fv.assign(sq.ground, sq.bench))
	for s in int(args[4]):
		var ms: Array = bp.both_sides(d, sides[0], sides[1])
		var w = bw.make(d, g, sides[0], sides[1], int(args[3]) + s, ms, null, true)
		print("SEED %d" % (int(args[3]) + s))
		var jobs := {}
		var heard := 0
		while w.ok() and w.over == "" and w.now() < 15.0:
			w.step()
			while heard < w.happenings.size():
				print("NEWS %.2f %s" % [w.now(), str(w.happenings[heard])])
				heard += 1
			var k := int(w.ball.holder) if int(w.ball.mode) == bb.Mode.HELD else -1
			for i in 36:
				var j: String = w.job_of(i)
				var was: String = jobs.get(i, "")
				jobs[i] = j
				if k < 0 or (i < 18) == (k < 18) or j == was:
					continue
				print("JOB %.2f i%d %s > %s (%s)" % [w.now(), i, was, j, ms[i].why])
	quit()
