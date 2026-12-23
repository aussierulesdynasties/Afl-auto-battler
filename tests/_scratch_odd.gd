extends SceneTree
## Scratch: whole ball-ups, and every stretch of play that would look wrong to a man watching. Not committed.
## godot --headless --path . --script tests/_scratch_odd.gd -- SYD MEL MCG 47000 40
const HIST := 20   # half a second of steps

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
		sides.append(fv.assign(sq.ground, sq.bench))
	var tally := {}
	var from: int = int(OS.get_environment("SEED0")) if OS.get_environment("SEED0") != "" else int(args[3])
	var many: int = int(OS.get_environment("SEEDS")) if OS.get_environment("SEEDS") != "" else int(args[4])
	for k in many:
		var seed_at := from + k
		var ms: Array = bp.both_sides(d, sides[0], sides[1], {})
		var w = bw.make(d, g, sides[0], sides[1], seed_at, ms, null, true)
		var names: Array = w.men.map(func(m): return str(m["player"].get("real_name", m["player"].get("name", ""))).replace(" ", "_"))
		var open := {}      # kind|man -> [start, worst, text]
		var past: Array = []   # the last half second: each man's velocity
		var turns := {}
		var near_ball := {}
		var near_man := {}
		var heard := 0
		var hit_at := -1.0
		var tackled := {}
		var held_since := -1.0
		var holder := -1
		var st := 0
		while w.ok() and w.over == "" and st < 1200:
			w.step()
			st += 1
			while heard < w.happenings.size():
				var h: Dictionary = w.happenings[heard]
				heard += 1
				if str(h["kind"]) in ["hitout", "no_hitout"]:
					hit_at = float(h["t"])
				if str(h["kind"]) in ["tackle", "broken_tackle"]:
					tackled[int(h["i"])] = true
				if str(h["kind"]) in ["gather", "handball", "spill"]:
					tackled.clear()
					near_ball.clear()
					near_man.clear()
			var t: float = w.now()
			var pos: Array = w.men.map(func(m): return m["move"].pos)
			var vel: Array = w.men.map(func(m): return m["move"].vel)
			past.append(vel)
			if past.size() > HIST:
				past.pop_front()
			if hit_at < 0.0:
				continue
			if w._holder != holder:
				holder = w._holder
				held_since = t
			var ball := Vector2(w.ball.pos.x, w.ball.pos.y)
			var ball_v := Vector2(w.ball.vel.x, w.ball.vel.y).length()
			var loose: bool = holder < 0 and w.ball.pos.z < 0.6
			var first := [-1, -1]
			for i in 36:
				var s := 0 if i < 18 else 1
				if first[s] < 0 or pos[i].distance_to(ball) < pos[first[s]].distance_to(ball):
					first[s] = i
			for i in 36:
				if w.is_caught(holder) if holder >= 0 else false:
					break
				var s := 0 if i < 18 else 1
				var job: String = w.job_of(i)
				var pace: float = vel[i].length()
				var was: Vector2 = past[0][i]
				var why: String = str(w._minds[i].why)
				var odd := {}
				if holder >= 0 and i != holder and (i < 18) != (holder < 18):
					var gap: float = pos[i].distance_to(pos[holder])
					var his: float = vel[holder].length()
					if job in ["press", "tag"] and his > 5.5 and pace < minf(his - 2.5, 5.0) and gap > 2.0 and pace - was.length() < 0.25 and t - held_since > 1.0 \
							and (pace < 0.5 or was.length() < 0.5 or (absf(was.angle_to(pos[holder] - pos[i])) < deg_to_rad(35.0) and absf(vel[i].angle_to(was)) < deg_to_rad(35.0))):
						var way: Vector2 = pos[holder] - pos[i]
						odd["jogs after him"] = [his - pace, "%.1f m/s, him %.1f, %.1f m off; his line %.0f deg off the way to him, half a second before %.1f m/s and %.0f deg" % [
								pace, his, gap, rad_to_deg(absf(vel[i].angle_to(way))), was.length(), rad_to_deg(absf(was.angle_to(way)))]]
					if not (job in ["press", "tag"]) and gap < 2.0 and t - held_since > 1.2 and not tackled.has(i) and not w._minds[i]._had_go.has(i):
						odd["ignores the man with it beside him"] = [2.0 - gap, "%.1f m off" % gap]
					if job == "press":
						near_man[i] = minf(float(near_man.get(i, INF)), gap)
						if float(near_man[i]) < 1.2 and gap > 3.0 and not tackled.has(i):
							odd["runs past the man with it"] = [gap, "was %.1f, now %.1f m off, him %.1f m/s" % [near_man[i], gap, his]]
				if loose and ball_v < 2.5:
					var off: float = pos[i].distance_to(ball)
					if i == first[s] and off < 2.5 and pace < 1.0:
						odd["stands by a loose ball"] = [2.5 - off, "%.1f m off" % off]
					if i == first[s] and off < 6.0 and off > 1.0 and vel[i].dot((pos[i] - ball).normalized()) > 2.0:
						odd["runs away from a loose ball"] = [vel[i].dot((pos[i] - ball).normalized()), "%.1f m off, going away at %.1f" % [off, vel[i].dot((pos[i] - ball).normalized())]]
					if job == "contest":
						near_ball[i] = minf(float(near_ball.get(i, INF)), off)
						if float(near_ball[i]) < 1.0 and off > 2.5:
							odd["runs past the ball"] = [off, "was %.1f, now %.1f m off" % [near_ball[i], off]]
				if holder < 0 and job == "contest" and pos[i].distance_to(ball) > 15.0:
					odd["goes for a ball far off"] = [pos[i].distance_to(ball), "%.1f m off" % pos[i].distance_to(ball)]
				if job == "man":
					var him: int = w._minds[i]._opposite
					var gap2: float = pos[i].distance_to(pos[him])
					var there: Vector2 = w.men[i]["move"].target
					if gap2 > 4.0 and pace < 5.0 and pace - was.length() < 0.25 and pos[i].distance_to(there) > 4.0 and (pace < 0.5 or absf(vel[i].angle_to(there - pos[i])) < deg_to_rad(60.0)) \
							and (vel[i] - vel[him]).dot((pos[i] - pos[him]).normalized()) > 1.0:
						odd["loses his own man"] = [gap2, "%.1f m off %s at t %.2f, he %.1f m/s (was %.1f), his man %.1f m/s, his line %.0f deg off the way to his place, %.1f m to it" % [
								gap2, names[him], t, pace, was.length(), vel[him].length(), rad_to_deg(absf(vel[i].angle_to(there - pos[i]))), pos[i].distance_to(there)]]
				if pace > 2.5 and was.length() > 2.5 and absf(was.angle_to(vel[i])) > deg_to_rad(100.0):
					var tl: Array = turns.get(i, [])
					if tl.is_empty() or t - float(tl[-1]) > 0.6:
						tl.append(t)
						turns[i] = tl
						if tl.size() >= 3 and t - float(tl[-3]) < 3.0:
							print("ODD %d %.2f 0.00 doubles back again and again | %s %s | %s | %s" % [seed_at, t, names[i], job, "turns at %s" % str(tl.map(func(x): return snappedf(x, 0.01))), why])
							tally["doubles back again and again"] = int(tally.get("doubles back again and again", 0)) + 1
				for kind in ["jogs after him", "ignores the man with it beside him", "runs past the man with it", "stands by a loose ball", "runs away from a loose ball", "runs past the ball", "goes for a ball far off", "loses his own man"]:
					var key := "%s|%d" % [kind, i]
					if odd.has(kind):
						if not open.has(key):
							open[key] = [t, odd[kind][0], odd[kind][1], job, why]
						elif float(odd[kind][0]) > float(open[key][1]):
							open[key][1] = odd[kind][0]
							open[key][2] = odd[kind][1]
					elif open.has(key):
						_close(tally, seed_at, kind, names[i], open[key], t)
						open.erase(key)
		for key in open:
			_close(tally, seed_at, str(key).get_slice("|", 0), names[int(str(key).get_slice("|", 1))], open[key], w.now())
		if not w.ok():
			print("BAD %d %s" % [seed_at, str(w.problems)])
		print("END %d %s %.2f" % [seed_at, w.over, w.now()])
	print("TALLY %s" % str(tally))
	quit(0)


func _close(tally: Dictionary, seed_at: int, kind: String, who: String, o: Array, t: float) -> void:
	var least: float = {"jogs after him": 0.4, "ignores the man with it beside him": 0.5, "runs past the man with it": 0.3, "stands by a loose ball": 0.9,
			"runs away from a loose ball": 0.4, "runs past the ball": 0.2, "goes for a ball far off": 0.3, "loses his own man": 1.0}[kind]
	if t - float(o[0]) < least:
		return
	tally[kind] = int(tally.get(kind, 0)) + 1
	print("ODD %d %.2f %.2f %s | %s %s | %s | %s" % [seed_at, o[0], t - float(o[0]), kind, who, o[3], o[2], o[4]])
