extends SceneTree
## Scratch: every ball spilled in a tackle, how long and how far it goes before a man has it.
## Not committed. godot --headless --path . --script tests/_scratch_spills.gd -- SYD MEL MCG 47000 15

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
		var ms: Array = bp.both_sides(d, sides[0], sides[1], {})
		var w = bw.make(d, g, sides[0], sides[1], from + k, ms, null, true)
		var st := 0
		var told := 0
		var at := -1.0
		var place := Vector2.ZERO
		while w.ok() and w.over == "" and st < 1200:
			w.step()
			st += 1
			while told < w.happenings.size():
				var h: Dictionary = w.happenings[told]
				told += 1
				var ball := Vector2(w.ball.pos.x, w.ball.pos.y)
				if str(h["kind"]) == "spill":
					at = float(h["t"])
					place = ball
				elif str(h["kind"]) == "gather" and at >= 0.0:
					print("SPILL %d at %.2f lies %.2f s, %.2f m" % [from + k, at, float(h["t"]) - at, place.distance_to(ball)])
					at = -1.0
		if at >= 0.0:
			print("SPILL %d at %.2f nobody has it by the end (%s)" % [from + k, at, w.over])
		print("END %d %s" % [from + k, w.over if w.ok() else str(w.problems)])
	quit()
