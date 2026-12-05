extends SceneTree
## Kept as the record of the stopped BrainsMoves work (docs/HANDOFF_brains_moves.md): plays the brains passage (GEE v HAW, seed FILM_SEED or 16) and logs every
## start and turn clip a man's own decision began: time, id, clip, rate, where, how fast, and turn angle.

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var db = root.get_node("GameDB")
	db.reload()
	var E = load("res://scripts/sim/brains/BrainsEngine.gd")
	var BD = load("res://scripts/ui/match/BrainsDirector.gd")
	var seed := 16
	if OS.get_environment("FILM_SEED") != "":
		seed = int(OS.get_environment("FILM_SEED"))
	var d = BD.new()
	d.setup_brains([E.line_up(db.club_list("GEE")), E.line_up(db.club_list("HAW"))], seed)
	print("moves in engine: ", d.engine.moves.size(), " end_t ", d.end_t, " frames ", d.frames.size())
	var seen := {}
	var counts := {}
	for i in range(d.frames.size()):
		var f: Dictionary = d.frames[i]
		for k in f["clips"]:
			var c: Dictionary = f["clips"][k]
			var key := "%d@%.2f" % [k, float(c["t0"])]
			if seen.has(key):
				continue
			seen[key] = true
			var n := str(c["name"])
			counts[n] = int(counts.get(n, 0)) + 1
			var prev: Dictionary = d.frames[maxi(i - 1, 0)]
			print("t=%.2f id=%d %s rate=%.2f pos=%s speed=%.2f h=%s" % [float(c["t0"]), k, n,
					float(c.get("rate", 1.0)), str(prev["pos"][k]), (prev["vel"][k] as Vector2).length(), str(c["h"])])
	print("counts ", counts)
	quit(0)
