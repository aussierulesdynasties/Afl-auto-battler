extends SceneTree
## Scratch: every hold, how far he ran, who got to him, who was going at him. Not committed.
func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	await process_frame
	var gdb = root.get_node("GameDB")
	var gs = root.get_node("GameState")
	gs.autosave_enabled = false
	var squad = load("res://scripts/sim/Squad.gd")
	var fv = load("res://scripts/ui/FormationView.gd")
	var d = load("res://scripts/sim/brain/BrainData.gd").load_shipped()
	if OS.get_environment("BEND") != "":
		d.rules["body"]["bend_push_mps2"]["value"] = float(OS.get_environment("BEND"))
		print("BEND ", d.number("bend_push_mps2"))
	var bp = load("res://scripts/sim/brain/BrainPlayer.gd")
	var bw = load("res://scripts/sim/brain/BrainWorld.gd")
	var bb = load("res://scripts/sim/brain/BrainBall.gd")
	var g = load("res://scripts/sim/brain/BrainGround.gd").named("MCG", d)
	var sides: Array = []
	for n in 2:
		var code: String = ["COL", "BRL"][n]
		var sq = squad.new(gdb.club_name(code), gdb.club_list(code), n == 0, code)
		sides.append(fv.assign(sq.ground, sq.bench).map(func(e):
			var c: Dictionary = (e as Dictionary).duplicate()
			c["player"] = (c["player"] as Dictionary).duplicate(true)
			return c))
	var seed0 := int(OS.get_environment("SEED0"))
	for sd in range(seed0, seed0 + int(OS.get_environment("SEEDS"))):
		var ms: Array = bp.both_sides(d, sides[0], sides[1])
		var w = bw.make(d, g, sides[0], sides[1], sd, ms, null, true)
		var st := 0
		var cur := -1
		var h := {}
		var far := {}
		var moved := 0.0
		var held_s := 0.0
		var backs := 0
		var lost := 0
		var usec := 0
		var line := PackedFloat64Array()
		line.resize(36)
		var read := {}
		var turns := 0
		var off_s := {}
		var idle := 0
		var asked := 0
		while w.ok() and w.over == "" and st < 1200:
			var held: bool = int(w.ball.mode) == bb.Mode.HELD
			var who := int(w.ball.holder) if held else -1
			if who != cur:
				if not h.is_empty():
					_out(sd, h, w)
				h = {}
				cur = who
				if who >= 0:
					h = {"who": who, "t": w.now(), "from": w.men[who]["move"].pos, "goes": 0, "min": {}, "none": 0, "behind": 0, "front": 0, "steps": 0, "close": 0}
			if who >= 0:
				var mv = w.men[who]["move"]
				h["at"] = mv.pos
				h["last"] = w.now()
				h["goes"] = maxi(int(h["goes"]), (w.gone_at as Array).size())
				h["steps"] += 1
				var goal: Vector2 = g.goal_centre(1 if who < 18 else -1)
				var any := false
				var front := false
				for i in 36:
					if (i < 18) == (who < 18):
						continue
					var dd: float = (w.men[i]["move"].pos as Vector2).distance_to(mv.pos)
					if not (w.gone_at as Array).has(i):
						h["min"][i] = minf(float(h["min"].get(i, INF)), dd)
					if w.job_of(i) == "press" and not (w.gone_at as Array).has(i):
						any = true
						if (w.men[i]["move"].pos as Vector2).distance_to(goal) < (mv.pos as Vector2).distance_to(goal):
							front = true
				if not any:
					h["none"] += 1
				elif front:
					h["front"] += 1
				else:
					h["behind"] += 1
			var was_caught: int = w.caught_by
			var was_out: int = w.ball.holder if w.ball.bouncing else -1
			var t0 := Time.get_ticks_usec()
			w.step()
			usec += Time.get_ticks_usec() - t0
			st += 1
			var now_read: Dictionary = ms[0]._shared.get("read", {}) if "_whom" in ms[0] else {}
			if not now_read.is_empty() and int(w.ball.mode) == bb.Mode.HELD and int(now_read["k"]) == int(w.ball.holder):
				if now_read != read:
					asked += 1
					var a := int(now_read["who"])
					if int(read.get("k", -1)) == int(now_read["k"]) and int(read.get("who", -1)) != a:
						turns += 1
					if a >= 0 and (int(read.get("who", -1)) != a or int(read.get("to", -9)) != int(now_read["to"])):
						print("READ %d at %.2f k %d who %d reads %d to %d off %.1f his %d" % [sd, w.now(), now_read["k"], a, w.view(a).roster[a]["reading_play"], now_read["to"],
								(now_read["place"] as Vector2).distance_to((w.men[int(ms[0]._whom[a])]["move"] as Object).pos), int(ms[0]._whom[a])])
					if OS.get_environment("COUNTER") != "" and asked % 20 == 1:
						_counter(sd, w, ms, now_read)
					read = now_read
				for i in 36:
					if w.job_of(i) == "intercept":
						off_s[i] = float(off_s.get(i, 0.0)) + 0.025
						var m: Vector2 = w.men[int(ms[0]._whom[i])]["move"].pos
						off_s[100 + i] = maxf(float(off_s.get(100 + i, 0.0)), m.distance_to(w.men[i]["move"].pos))
				if int(now_read["who"]) >= 0 and w.job_of(int(now_read["who"])) != "intercept" and w.now() - float(now_read["t"]) > 0.2:
					idle += 1
			if w.caught_by >= 0 and was_caught < 0:
				print("CAUGHT %d at %.2f man %d by %d had it %.2f s ran on %s" % [sd, w.now(), w._holder, w.caught_by, (w.steps - w._held_from) * 0.025,
						"no" if not ("_had_chance_at" in w) or w._had_chance_at < 0 else "%.2f s before" % ((w._caught_from - w._had_chance_at) * 0.025)])
			if was_out >= 0 and not w.ball.bouncing:
				if int(w.ball.mode) == bb.Mode.HELD:
					backs += 1
				elif w.over == "":
					lost += 1
					print("LOST %d at %.2f by %d off %.2f m, %.1f m/s apart" % [sd, w.now(), was_out, (w.men[was_out]["move"].pos as Vector2).distance_to(Vector2(w.ball.pos.x, w.ball.pos.y)),
							Vector2(w.ball.vel.x, w.ball.vel.y).distance_to(w.men[was_out]["move"].vel)])
			if w.ball.bouncing and was_out < 0:
				print("LETGO %d at %.2f by %d ran %.1f at %.1f m/s near %.1f" % [sd, w.now(), w._holder, w._ran, w.men[w._holder]["move"].vel.length(), _nearest(w, w._holder)])
			for i in 36:
				var m = w.men[i]["move"]
				var still: float = m.held_line if "held_line" in m else (line[i] + 0.025 if m.carry_left() > 0.0 else 0.0)
				if still <= 0.0 and line[i] > 0.0:
					print("HOLD %.3f" % line[i])
				line[i] = still
				if m.vel.length() > 1.0:
					moved += 0.025
					held_s += 0.025 if still > 0.0 else 0.0
				var p: Vector2 = m.pos
				if not g.on_ground(p):
					var past: float = maxf(p.length() - g.boundary_at(p.angle()), 0.0)
					if past > float(far.get(i, [-1.0])[0]):
						far[i] = [past, w.now(), w.job_of(i), p, i == int(w.ball.holder)]
		if not h.is_empty():
			_out(sd, h, w)
		for i in far:
			print("PAST %d %d %.1f at %.1f %s (%.0f, %.0f) %s" % [sd, i, far[i][0], far[i][1], far[i][2] if far[i][2] != "" else "-", far[i][3].x, far[i][3].y, "with it" if far[i][4] else ""])
		print("MOVED %d %.2f %.2f" % [sd, moved, held_s])
		var kinds := {}
		var thrown := 0.0
		for e in w.happenings:
			kinds[e["kind"]] = int(kinds.get(e["kind"], 0)) + 1
			if str(e["kind"]) == "throwup":
				thrown = float(e["t"])
		print("BOUNCES %d down %d back %d lost %d steps %d ms %.1f" % [sd, int(kinds.get("run_bounce", 0)), backs, lost, st, usec / 1000.0])
		if w.over == "free":
			print("FREE %d %s to %d by %d at %.2f" % [sd, w.freed["why"], w.freed["to"], w.freed["by"], w.now() - thrown])
		var by := -1
		for i in off_s:
			if i < 100:
				print("OFF %d man %d reads %d for %.2f s, %.1f m from his man" % [sd, i, w.view(i).roster[i]["reading_play"], off_s[i], off_s[100 + i]])
		print("TURNS %d %d idle %d" % [sd, turns, idle])
		if w.over == "kick":
			by = int(w.kicked["by"])
			var to := int(w.kicked["to"])
			var near_to := INF
			for i in range(18, 36) if by < 18 else range(18):
				if to >= 0:
					near_to = minf(near_to, (w.men[i]["move"].pos as Vector2).distance_to(w.men[to]["move"].pos))
			print("KICK %d by %d to %d %.0f m read %d who %d his %d nearest to him %.1f" % [sd, by, to, (w.kicked["from"] as Vector2).distance_to(w.kicked["at"]), int(read.get("to", -9)), int(read.get("who", -9)),
					-1 if int(read.get("who", -1)) < 0 or not "_whom" in ms[0] else int(ms[0]._whom[int(read["who"])]), near_to])
		print("END %d %s at %.2f by %d tackles %d broken %d handballs %d spills %d gathers %d" % [sd, w.over if w.over != "" else "none", w.now() - thrown, by,
				int(kinds.get("tackle", 0)), int(kinds.get("broken_tackle", 0)), int(kinds.get("handball", 0)), int(kinds.get("spill", 0)), int(kinds.get("gather", 0))])
	print("PART DONE")
	quit(0)

func _out(sd: int, h: Dictionary, w) -> void:
	var near: Array = []
	for i in h["min"]:
		near.append([float(h["min"][i]), i])
	near.sort()
	var txt := ""
	for n in mini(3, near.size()):
		txt += " %d:%.1f" % [near[n][1], near[n][0]]
	var s := float(h["steps"])
	print("LONG %d who %d held %.2f ran %.1f goes %d nopress %.2f front %.2f behind %.2f near%s" % [sd, h["who"], float(h["last"]) - float(h["t"]), (h["from"] as Vector2).distance_to(h["at"]), h["goes"], h["none"] / s, h["front"] / s, h["behind"] / s, txt])

func _nearest(w, k: int) -> float:
	var near := INF
	for i in range(18, 36) if k < 18 else range(18):
		near = minf(near, (w.men[i]["move"].pos as Vector2).distance_to(w.men[k]["move"].pos))
	return near

## For each back who could go, whether he would be the one off his man were his Reading the play 30, 50, 68 or 90.
func _counter(sd: int, w, ms: Array, now_read: Dictionary) -> void:
	var k := int(now_read["k"])
	var from := 18 if k < 18 else 0
	var shared: Dictionary = ms[0]._shared
	var kept: Dictionary = shared["read"]
	for i in range(from, from + 18):
		if int(ms[0]._whom[i]) == k or int(ms[0]._whom[i]) == int(now_read["to"]) or i == int(shared["goes"].get("two", [-1])[0]) or ms[i]._bound(w.view(i), i):
			continue
		var says := ""
		for r in [30, 50, 68, 90]:
			var v = w.view(i)
			var ros: Array = v.roster.duplicate()
			var one: Dictionary = (ros[i] as Dictionary).duplicate()
			one["reading_play"] = r
			ros[i] = one
			v.roster = ros
			shared["read"] = {}
			var g = w.ground
			ms[i]._attack = g.goal_centre(1 if i < 18 else -1)
			ms[i]._defend = g.goal_centre(-1 if i < 18 else 1)
			var got: Dictionary = ms[i]._read(v)
			says += " %.1f" % ((got["place"] as Vector2).distance_to(w.men[int(ms[0]._whom[i])]["move"].pos) if int(got["who"]) == i else 0.0)
		print("WOULD %d %d%s" % [sd, i, says])
	shared["read"] = kept
