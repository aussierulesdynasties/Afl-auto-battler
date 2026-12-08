extends RefCounted
## The scorer of the behaviour harness (tools/balance.sh behaviour,
## footballing-brain N2).
##
## Reads one position log (poslog.gd: the 36 men and the ball ten times a second,
## and what happened) and returns totals only. The report (behaviour_report.py)
## divides them, stretches the references to the log's ground and marks. It reads
## the log and never changes it; the same log always gives the same totals.
##
## measure(log) -> {
##   teams: [side 0, side 1], each
##     disposals     kicks and handballs
##     tip           time on the ball: the disposals in each band (0-1 s, 1-2 s,
##                   2-3 s, over 3 s) from the man's own take to his disposal:
##                   "gen" after a gather (general play), "stop" after a mark or a
##                   free kick. A disposal with no logged take is in no band.
##     pressure      disposals with 0, 1, 2, 3 and more than 3 opponents within 3 m
##     marked_kicks  {n, len, len2}: kicks by a man who marked the ball that a
##                   teammate marks (afl_behaviour_rates.json marked_kick), from
##                   the kicker at the kick to the receiver at the mark
##     move          {n, speed, speed2, hist}: the carrier's speed over the 0.1 s
##                   to his disposal, m/s; hist counts each 1 m/s band (10 and over last)
##     events        the count of each event by the side's men (section D)
##   buckets: {name: [side 0 sums, side 1 sums]} of shape_probe.side_shape, named
##     as the shape harness names them: att_/def_/con_<zone> open play every
##     0.5 s, "centre" a centre bounce, "stoppage" and stp_50 or stp_mid a throw-up
##   top_speed: each player's fastest 0.1 s step, m/s (a step across a set-up is
##     no run and is skipped)
##   frames, secs }

const SHAPE_PATH := "res://tools/balance/shape_probe.gd"
const HZ := 10.0
## Open play is sampled every fifth frame: 0.5 s, as shape_probe.SAMPLE.
const SAMPLE_EVERY := 5
## Time on the ball: the top of each band but the last, in ms (Woods et al. 2019,
## Table 2: 0-1, 1-2, 2-3 and over 3 s). A disposal exactly on a top is in that band.
const BANDS_MS := [1000, 2000, 3000]
## An opponent this close to the carrier at his disposal is pressure (Woods et
## al. 2019: within 3 m).
const NEAR_M := 3.0
## The 50 m arc: this far in from the goal line.
const ARC_M := 50.0
## How a man came by the ball: general play, or a stoppage possession (the
## paper's "mark or free kick").
const TAKES := {"gather": "gen", "mark": "stop", "free": "stop"}
const DISPOSALS := ["kick", "handball"]
const SPEED_BANDS := 11


## The totals of one position log (one poslog.check passes).
static func measure(log: Dictionary) -> Dictionary:
	var shape = load(SHAPE_PATH)
	var head: Dictionary = log["header"]
	var sides := []
	for p in head["players"]:
		sides.append(int((p as Dictionary)["side"]))
	var attack: Array = head["attack"]
	var arc_x := float(head["goal_x"]) - ARC_M
	var out := {"teams": [_team(), _team()], "buckets": {}, "top_speed": [], "frames": 0, "secs": 0.0}
	var top := []
	var step := []      # each man's speed over the latest step, m/s; -1 where it is no run
	for i in range(sides.size()):
		top.append(0.0)
		step.append(-1.0)
	var frame := {}     # the latest frame
	var placed := false # a set-up since the latest frame: the step across it is no run
	var take := {}      # the latest take: {i, ms, kind, mark}
	var kick := {}      # the kick in the air: {i, x, y, after_mark}
	var frames := 0
	for r in log["rows"]:
		var row: Dictionary = r
		if not row.has("e"):
			_step_speeds(frame, row, placed, step, top)
			placed = false
			frame = row
			if frames % SAMPLE_EVERY == 0 and str(row["bs"]) != "dead":
				_sample_open(shape, out, row, sides, attack, arc_x)
			frames += 1
			continue
		var kind := str(row["e"])
		if kind == "setup":
			placed = true
		elif kind == "bounce":
			for side in range(2):
				_add(shape, out, "centre", side, _side_shape(shape, frame, side, sides, attack, arc_x))
		elif kind == "throwup":
			var where := "stp_50" if absf(float(frame["b"][0])) >= arc_x else "stp_mid"
			for side in range(2):
				var m := _side_shape(shape, frame, side, sides, attack, arc_x)
				_add(shape, out, "stoppage", side, m)
				_add(shape, out, where, side, m)
		if not row.has("i"):
			continue
		var i := int(row["i"])
		var team: Dictionary = out["teams"][int(sides[i])]
		var events: Dictionary = team["events"]
		events[kind] = int(events.get(kind, 0)) + 1
		var ms := roundi(float(row["t"]) * 1000.0)
		if TAKES.has(kind):
			# A marked kick: the kick of a man who had marked the ball, marked in turn
			# by a teammate.
			if kind == "mark" and not kick.is_empty() and bool(kick["after_mark"]) and int(kick["i"]) != i \
					and int(sides[int(kick["i"])]) == int(sides[i]):
				var dx := _x(frame, i) - float(kick["x"])
				var dy := _y(frame, i) - float(kick["y"])
				var mk: Dictionary = team["marked_kicks"]
				mk["n"] += 1
				mk["len"] += sqrt(dx * dx + dy * dy)
				mk["len2"] += dx * dx + dy * dy
			kick = {}
			take = {"i": i, "ms": ms, "kind": str(TAKES[kind]), "mark": kind == "mark"}
		elif DISPOSALS.has(kind):
			team["disposals"] += 1
			var after_mark := false
			if not take.is_empty() and int(take["i"]) == i:
				var held := ms - int(take["ms"])
				var band := BANDS_MS.size()
				for k in range(BANDS_MS.size()):
					if held <= int(BANDS_MS[k]):
						band = k
						break
				team["tip"][take["kind"]][band] += 1
				after_mark = bool(take["mark"])
			take = {}
			team["pressure"][mini(_opponents_near(frame, i, sides), 4)] += 1
			var v := float(step[i])
			if v >= 0.0:
				var mv: Dictionary = team["move"]
				mv["n"] += 1
				mv["speed"] += v
				mv["speed2"] += v * v
				mv["hist"][mini(int(v), SPEED_BANDS - 1)] += 1
			kick = {"i": i, "x": _x(frame, i), "y": _y(frame, i), "after_mark": after_mark} if kind == "kick" else {}
	out["top_speed"] = top
	out["frames"] = frames
	out["secs"] = frames / HZ
	return out


static func _team() -> Dictionary:
	var hist := []
	for k in range(SPEED_BANDS):
		hist.append(0)
	return {"disposals": 0, "tip": {"gen": [0, 0, 0, 0], "stop": [0, 0, 0, 0]}, "pressure": [0, 0, 0, 0, 0],
			"marked_kicks": {"n": 0, "len": 0.0, "len2": 0.0},
			"move": {"n": 0, "speed": 0.0, "speed2": 0.0, "hist": hist}, "events": {}}


static func _x(frame: Dictionary, i: int) -> float:
	return float(frame["p"][2 * i])


static func _y(frame: Dictionary, i: int) -> float:
	return float(frame["p"][2 * i + 1])


## Each man's speed over the step from `prev` to `row`, and his fastest so far.
## The first frame has no step; the step across a set-up is no run.
static func _step_speeds(prev: Dictionary, row: Dictionary, placed: bool, step: Array, top: Array) -> void:
	for i in range(step.size()):
		if prev.is_empty() or placed:
			step[i] = -1.0
			continue
		var dx := _x(row, i) - _x(prev, i)
		var dy := _y(row, i) - _y(prev, i)
		var v := sqrt(dx * dx + dy * dy) * HZ
		step[i] = v
		top[i] = maxf(float(top[i]), v)


## The opponents within NEAR_M of man `i` in `frame`.
static func _opponents_near(frame: Dictionary, i: int, sides: Array) -> int:
	var n := 0
	for j in range(sides.size()):
		if int(sides[j]) == int(sides[i]):
			continue
		var dx := _x(frame, j) - _x(frame, i)
		var dy := _y(frame, j) - _y(frame, i)
		n += 1 if sqrt(dx * dx + dy * dy) <= NEAR_M else 0
	return n


## An open-play frame, filed for each side by who has the ball and where it is
## in that side's frame, as the shape harness files its samples.
static func _sample_open(shape, out: Dictionary, frame: Dictionary, sides: Array, attack: Array, arc_x: float) -> void:
	var loose := str(frame["bs"]) == "loose" or int(frame["poss"]) < 0
	for side in range(2):
		var bx := float(frame["b"][0]) * float(attack[side])
		var zone := "d50" if bx < -arc_x else ("dmid" if bx < 0.0 else ("amid" if bx < arc_x else "f50"))
		var phase := "con_" if loose else ("att_" if int(frame["poss"]) == side else "def_")
		_add(shape, out, phase + zone, side, _side_shape(shape, frame, side, sides, attack, arc_x))


## One side's shape in `frame`, in its attacking frame (shape_probe.side_shape).
static func _side_shape(shape, frame: Dictionary, side: int, sides: Array, attack: Array, arc_x: float) -> Dictionary:
	var dirv := float(attack[side])
	var own := PackedVector2Array()
	var opp := PackedVector2Array()
	for i in range(sides.size()):
		var v := Vector2(_x(frame, i) * dirv, _y(frame, i))
		if int(sides[i]) == side:
			own.append(v)
		else:
			opp.append(v)
	var carrier := Vector2.INF
	var h := int(frame["h"])
	if str(frame["bs"]) == "held" and h >= 0 and int(sides[h]) == side:
		carrier = Vector2(_x(frame, h) * dirv, _y(frame, h))
	var b: Array = frame["b"]
	var m: Dictionary = shape.side_shape(own, opp, Vector2(float(b[0]) * dirv, float(b[1])), arc_x, carrier)
	return m


## Add one side's snapshot to its bucket (the sums shape_probe keeps).
static func _add(shape, out: Dictionary, name: String, side: int, m: Dictionary) -> void:
	var b: Dictionary = out["buckets"]
	if not b.has(name):
		var pair := []
		for s in range(2):
			var z := {"n": 0}
			for key in shape.KEYS:
				z[key] = 0.0
			pair.append(z)
		b[name] = pair
	var sums: Dictionary = (b[name] as Array)[side]
	sums["n"] += 1
	for key in m:
		sums[key] += float(m[key])
