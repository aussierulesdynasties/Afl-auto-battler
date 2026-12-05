class_name Brains
extends RefCounted
## What each player reads and decides, every step of BrainsEngine (spec FR-010 to FR-024).
##
## A player only acts on what he has read: each time the ball changes hands or is played, he
## takes a moment to react (Reading the play), and until then he keeps doing what he was doing.
## The ratings decide the choices: Vision what the man with the ball sees, Reading where and when
## a man goes, Forward craft when a forward leads and whether he blocks or decoys, Pressure how
## hard a man closes, Work rate whether a man who is tackled gets up and chases.

## Pace, as a share of a man's top speed.
const JOG := 0.45
const RUN := 0.8
const FLAT_OUT := 1.0
## A forward's lead: this far toward the ball, over this long.
const LEAD_LEN := 15.0
const LEAD_FOR := 2.0
## The man getting the handball stands this far from the man with the ball.
const SUPPORT_AT := 6.0


# ---------------------------------------------------------------------------
# Once a step, for everyone
# ---------------------------------------------------------------------------
static func prepare(e: BrainsEngine) -> void:
	e.danger_id = danger(e)
	e.pressers = []
	var h := e.holder()
	if h < 0:
		return
	var c: Dictionary = e.players[h]
	var by: Array = []
	for o in e.players:
		if int(o["side"]) != int(c["side"]) and e.up(o):
			by.append([(o["pos"] as Vector2).distance_to(c["pos"]), int(o["id"])])
	by.sort()
	var protected := bool(e.plan.get("after_mark", false)) and not bool(e.plan.get("played_on", false))
	# After a mark one man stands it; otherwise the nearest two close him down.
	for k in range(mini(1 if protected else 2, by.size())):
		e.pressers.append(int(by[k][1]))


## The man the side with the ball is most likely to look for: the most space, the furthest
## forward, within the kick.
static func danger(e: BrainsEngine) -> int:
	var h := e.holder()
	if h < 0:
		return -1
	var c: Dictionary = e.players[h]
	var side := int(c["side"])
	var reach: float = MatchSim.kick_range(c["src"])
	var best := -1
	var best_v := -INF
	for p in e.players:
		if int(p["side"]) != side or int(p["id"]) == h or not e.up(p):
			continue
		var d := (p["pos"] as Vector2).distance_to(c["pos"])
		if d > reach or d < 10.0:
			continue
		var v := _space(e, p, p["pos"]) + BrainsEngine.to_atk(side, p["pos"]).x / 10.0
		if v > best_v:
			best_v = v
			best = int(p["id"])
	return best


## A tackled man gets up: chase or walk (FR-024).
static func get_up(e: BrainsEngine, p: Dictionary) -> void:
	var chase := e.rng.randf() < float(p["a"]["work_rate"]) / 100.0
	p["effort"] = "chase" if chase else "walk"
	p["effort_until"] = e.time + BrainsEngine.EFFORT_FOR
	e.act("chase" if chase else "walk", int(p["id"]))


# ---------------------------------------------------------------------------
# Each player
# ---------------------------------------------------------------------------
static func think(e: BrainsEngine, p: Dictionary) -> void:
	if not e.up(p):
		return
	var a: Dictionary = p["a"]
	if int(p["seen"]) != e.ball_seq:
		# The play changed: he takes a moment to read it.
		p["seen"] = e.ball_seq
		p["read_at"] = e.time + 0.45 - 0.35 * float(a["reading_play"]) / 100.0
		var sig := 6.0 * (1.0 - float(a["reading_play"]) / 100.0)
		p["read_err"] = Vector2(e.rng.randfn(0.0, sig), e.rng.randfn(0.0, sig))
	var id := int(p["id"])
	var h := e.holder()
	if id == h:
		_carry(e, p)
		return
	# The two closing on the man with the ball go on their own clock (FR-022).
	if h >= 0 and e.pressers.has(id):
		var ready := e.holder_t0 + 0.4 - 0.3 * float(a["pressure"]) / 100.0
		if e.time >= ready:
			_press(e, p, e.players[h])
			_effort(e, p)
			return
	if e.time < float(p["read_at"]):
		_effort(e, p)
		return
	match str(e.ball["mode"]):
		"dead", "up":
			_stoppage(e, p)
		"flight":
			_flight(e, p)
		"loose":
			_loose(e, p)
		"held":
			if int(e.players[h]["side"]) == int(p["side"]):
				_attack(e, p, e.players[h])
			else:
				_defend(e, p, e.players[h])
	_effort(e, p)


## After a tackle he either chases the ball flat out or walks for a few seconds (FR-024).
static func _effort(e: BrainsEngine, p: Dictionary) -> void:
	if e.time >= float(p["effort_until"]):
		return
	if str(p["effort"]) == "walk":
		p["pace"] = minf(float(p["pace"]), 0.35)
	elif str(p["effort"]) == "chase":
		p["want"] = _ball_target(e, p)
		p["pace"] = FLAT_OUT


static func _go(p: Dictionary, to: Vector2, pace: float, job: String) -> void:
	p["want"] = BrainsEngine.clamp_in(to, -2.0)
	p["pace"] = pace
	p["job"] = job


## Where the ball will be for him to get to it.
static func _ball_target(e: BrainsEngine, p: Dictionary) -> Vector2:
	match str(e.ball["mode"]):
		"flight", "up":
			return _estimate(e, p)
		"loose":
			var v: Vector2 = e.ball["vel"]
			var t := minf((p["pos"] as Vector2).distance_to(e.ball["pos"]) / float(p["top"]), 1.2)
			return (e.ball["pos"] as Vector2) + v * t
		"held":
			var c: Dictionary = e.players[e.holder()]
			return (c["pos"] as Vector2) + (c["vel"] as Vector2) * 0.3
	return e.ball["pos"]


## Where he reckons a ball in the air will come down: the better he reads it, the closer; the
## nearer it gets to landing, the clearer it is (FR-020).
static func _estimate(e: BrainsEngine, p: Dictionary) -> Vector2:
	var u := float(e.ball["t"]) / maxf(float(e.ball["dur"]), 0.01)
	return (e.ball["to"] as Vector2) + (p["read_err"] as Vector2) * (1.0 - u)


## Where his line puts him when the play is elsewhere: his spot, pulled along with the ball,
## pushed up when his side has it.
static func shape(e: BrainsEngine, p: Dictionary) -> Vector2:
	var side := int(p["side"])
	var base: Vector2 = BrainsEngine.BASE[p["slot"]]
	var b := BrainsEngine.to_atk(side, e.ball["pos"])
	var pull := 0.35 if str(p["line"]) == "FWD" else 0.6
	var ours := e.side_ball == side
	var push := 0.0 if e.side_ball < 0 else (8.0 if ours else -8.0)
	var x := clampf(base.x + pull * b.x + push, -80.0, 78.0)
	var y := 0.65 * base.y + 0.35 * b.y
	return BrainsEngine.to_world(side, Vector2(x, y))


# ---------------------------------------------------------------------------
# Stoppages
# ---------------------------------------------------------------------------
static func _stoppage(e: BrainsEngine, p: Dictionary) -> void:
	var side := int(p["side"])
	var slot := str(p["slot"])
	var centre := bool(e.stop.get("centre", false)) if str(e.ball["mode"]) == "dead" \
			else bool(e.ball.get("centre", false))
	var spot: Vector2 = e.stop.get("at", e.ball["pos"])
	var thrown := str(e.ball["mode"]) == "up"
	var home := BrainsEngine.to_world(side, Vector2.LEFT)
	if centre:
		if not thrown:
			_go(p, BrainsEngine.to_world(side, BrainsEngine.CENTRE[slot]), JOG, "set up")
			return
		if slot == "R":
			_go(p, _estimate(e, p), FLAT_OUT, "ruck")
		elif slot in ["C", "RR", "RV"]:
			var off: Vector2 = BrainsEngine.to_world(side, BrainsEngine.CENTRE[slot])
			_go(p, (e.ball["to"] as Vector2) + off.normalized() * 3.5, RUN, "at the drop")
		else:
			_go(p, shape(e, p), JOG, "shape")
		return
	var rank := _rank_to(e, p, spot)
	if slot == "R" or (str(p["line"]) != "RUCK" and rank < 3):
		if slot == "R" or str(p["line"]) == "RUCK":
			var at: Vector2 = _estimate(e, p) if thrown else spot + home * 1.0
			_go(p, at, FLAT_OUT if thrown else RUN, "ruck")
		else:
			var ang := deg_to_rad(-50.0 + 50.0 * rank)
			_go(p, spot + home.rotated(ang) * 3.5, RUN, "at the drop")
		return
	_go(p, shape(e, p), JOG, "shape")


## How many team-mates (rucks aside) are nearer to `at` than he is.
static func _rank_to(e: BrainsEngine, p: Dictionary, at: Vector2) -> int:
	var mine := (p["pos"] as Vector2).distance_to(at)
	var n := 0
	for o in e.players:
		if o == p or int(o["side"]) != int(p["side"]) or str(o["line"]) == "RUCK" or not e.up(o):
			continue
		var d := (o["pos"] as Vector2).distance_to(at)
		if d < mine or (d == mine and int(o["id"]) < int(p["id"])):
			n += 1
	return n


## The ruck's tap: to the team-mate with the most room near the drop.
static func tap_aim(e: BrainsEngine, r: Dictionary, at: Vector2) -> Vector2:
	var best := at + BrainsEngine.to_world(int(r["side"]), Vector2(4.0, 0.0))
	var best_v := -INF
	for p in e.players:
		if int(p["side"]) != int(r["side"]) or p == r or not e.up(p):
			continue
		var d := (p["pos"] as Vector2).distance_to(at)
		if d < 2.5 or d > 8.0:
			continue
		var v := _space(e, p, p["pos"]) + e.rng.randfn(0.0, 1.0)
		if v > best_v:
			best_v = v
			best = at + ((p["pos"] as Vector2) - at).normalized() * minf(d, 7.0)
	return best


# ---------------------------------------------------------------------------
# The ball in the air
# ---------------------------------------------------------------------------
static func _flight(e: BrainsEngine, p: Dictionary) -> void:
	var id := int(p["id"])
	var est := _estimate(e, p)
	var left := float(e.ball["dur"]) - float(e.ball["t"])
	var by := int(e.ball.get("by", -1))
	var kick_side := int(e.players[by]["side"]) if by >= 0 else -1
	if id == int(e.ball.get("target", -1)):
		_go(p, est, FLAT_OUT, "to the ball")
		return
	var d := (p["pos"] as Vector2).distance_to(est)
	var arrive := d / float(p["top"]) + float(p["top"]) / (2.0 * BrainsEngine.ACCEL)
	var slack := 0.6 * float(p["a"]["reading_play"]) / 100.0
	if d <= 30.0 and arrive <= left + slack and _rank_for(e, p, est, left + slack) < 2:
		if int(p["side"]) != kick_side and str(p["job"]) != "intercept":
			e.act("intercept", id)
		_go(p, est, FLAT_OUT, "intercept" if int(p["side"]) != kick_side else "to the ball")
		return
	if str(p["line"]) == "MID" and d <= 20.0:
		# Crumbs: front and square of the drop.
		var back := ((e.ball["from"] as Vector2) - est).normalized()
		var ang := deg_to_rad(45.0 if int(p["id"]) % 2 == 0 else -45.0)
		_go(p, est + back.rotated(ang) * 4.0, RUN, "crumb")
		return
	if int(p["side"]) != kick_side and str(p["line"]) == "DEF" and int(p["man"]) >= 0:
		_go(p, _goal_side(e, p, e.players[int(p["man"])], 2.0), RUN, "on his man")
		return
	_go(p, shape(e, p), JOG, "shape")


## How many of his own side get to `at` sooner than he does, among those who can make it.
static func _rank_for(e: BrainsEngine, p: Dictionary, at: Vector2, window: float) -> int:
	var mine := (p["pos"] as Vector2).distance_to(at) / float(p["top"])
	var n := 0
	for o in e.players:
		if o == p or int(o["side"]) != int(p["side"]) or not e.up(o):
			continue
		var t := (o["pos"] as Vector2).distance_to(at) / float(o["top"])
		if t <= window and (t < mine or (t == mine and int(o["id"]) < int(p["id"]))):
			n += 1
	return n


# ---------------------------------------------------------------------------
# The ball on the ground
# ---------------------------------------------------------------------------
static func _loose(e: BrainsEngine, p: Dictionary) -> void:
	var at := _ball_target(e, p)
	var rank := _rank_for(e, p, at, INF)
	if rank < 2:
		_go(p, at, FLAT_OUT, "to the ball")
	elif rank == 2:
		var home := BrainsEngine.to_world(int(p["side"]), Vector2.LEFT)
		_go(p, at + home * 5.0, RUN, "support")
	else:
		_go(p, shape(e, p), JOG, "shape")


# ---------------------------------------------------------------------------
# The man with the ball
# ---------------------------------------------------------------------------
static func _carry(e: BrainsEngine, p: Dictionary) -> void:
	var side := int(p["side"])
	var pos: Vector2 = p["pos"]
	if e.plan.has("set_shot") or (bool(e.plan.get("after_mark", false)) and not bool(e.plan.get("played_on", false))):
		# Back from the mark, lining up.
		var mark: Vector2 = e.plan.get("mark_at", pos)
		var away := (mark - BrainsEngine.goal_of(side)).normalized()
		_go(p, mark + away * 3.0, 0.3, "taking his kick")
		p["want"] = BrainsEngine.clamp_in(p["want"], 1.0)
		return
	if e.plan.has("run_dir") and e.time < float(e.plan.get("run_until", 0.0)):
		_go(p, pos + (e.plan["run_dir"] as Vector2) * 10.0, FLAT_OUT, "running")
		p["want"] = BrainsEngine.clamp_in(p["want"], 1.0)
		return
	# Steadies and goes forward while he looks up, away from the nearest man.
	var fwd := BrainsEngine.to_world(side, Vector2.RIGHT)
	var near := _nearest_opp(e, p)
	if near >= 0:
		var o: Dictionary = e.players[near]
		var g := pos - (o["pos"] as Vector2)
		if g.length() < 6.0:
			fwd = (fwd + g.normalized() * 1.2).normalized()
	_go(p, pos + fwd * 6.0, 0.6, "with the ball")
	p["want"] = BrainsEngine.clamp_in(p["want"], 1.0)


static func _nearest_opp(e: BrainsEngine, p: Dictionary) -> int:
	var best := -1
	var best_d := INF
	for o in e.players:
		if int(o["side"]) == int(p["side"]) or not e.up(o):
			continue
		var d := (o["pos"] as Vector2).distance_to(p["pos"])
		if d < best_d:
			best_d = d
			best = int(o["id"])
	return best


static func nearest_mate(e: BrainsEngine, p: Dictionary, within: float) -> int:
	var best := -1
	var best_d := within
	for o in e.players:
		if int(o["side"]) != int(p["side"]) or o == p or not e.up(o):
			continue
		var d := (o["pos"] as Vector2).distance_to(p["pos"])
		if d < best_d:
			best_d = d
			best = int(o["id"])
	return best


## How hard he's being pressed, 0 to 1: the nearest men closing on him, the harder they press,
## the more (FR-014).
static func pressure_on(e: BrainsEngine, c: Dictionary) -> float:
	var pl := 0.0
	for o in e.players:
		if int(o["side"]) == int(c["side"]) or not e.up(o):
			continue
		var g := (c["pos"] as Vector2) - (o["pos"] as Vector2)
		var d := g.length()
		if d > 8.0:
			continue
		var closing := d > 0.01 and (o["vel"] as Vector2).dot(g / d) > 1.0
		var v := clampf((7.0 - d) / 6.0, 0.0, 1.0) * (0.55 + 0.45 * float(o["a"]["pressure"]) / 100.0) \
				* (1.0 if closing else 0.7)
		pl = maxf(pl, v)
	return pl


## How long he takes to look up before he disposes of it.
static func think_time(e: BrainsEngine, p: Dictionary, how: String) -> float:
	if how == "mark":
		return e.rng.randf_range(1.5, 3.5)
	if pressure_on(e, p) > 0.6:
		return 0.15
	return e.rng.randf_range(0.25, 0.65)


## His options, each worth something; Vision decides which he sees and how well he judges them
## (FR-010, FR-014). Returns {kind: kick | handball | shot | run | blaze, aim, target, why, dir}.
static func choose(e: BrainsEngine, c: Dictionary, pl: float) -> Dictionary:
	var side := int(c["side"])
	var pos: Vector2 = c["pos"]
	var reach: float = MatchSim.kick_range(c["src"])
	var vis := float(c["a"]["vision"]) / 100.0 * (1.0 - 0.45 * pl)
	var after_mark := bool(e.plan.get("after_mark", false)) or e.plan.has("set_shot")
	var opts: Array = []
	for m in e.players:
		if int(m["side"]) != side or m == c or not e.up(m):
			continue
		for kind in ["handball", "kick"]:
			var o := _pass_option(e, c, m, kind, reach)
			if not o.is_empty():
				opts.append(o)
	var goal := BrainsEngine.goal_of(side)
	var gd := pos.distance_to(goal)
	if gd <= reach + 2.0:
		var ch := shot_chance(c, pos, goal)
		opts.append({"kind": "shot", "aim": goal, "target": -1, "value": 0.5 + 2.5 * ch, "why": "shot", "d": gd})
	if int(e.plan.get("bounces", 0)) < 2 and not after_mark:
		var near := _nearest_opp(e, c)
		var free := near < 0 or (e.players[near]["pos"] as Vector2).distance_to(pos) > 7.0
		if free:
			var dir := (goal - pos).normalized()
			opts.append({"kind": "run", "aim": pos + dir * 15.0, "dir": dir, "target": -1, "value": 0.8, "why": "run", "d": 0.0})
	# Blaze: long toward goal, to whoever is there. Always seen.
	var long_aim := BrainsEngine.clamp_in(pos + (goal - pos).normalized() * reach, 4.0)
	var blaze := {"kind": "kick", "aim": long_aim, "target": -1, "value": 0.35, "why": "long to a contest", "d": reach, "always": true}
	opts.append(blaze)
	var see := clampf(0.2 + 0.78 * vis, 0.0, 1.0)
	var noise := 0.25 * (1.0 - vis)
	var face: Vector2 = c["face"]
	var best: Dictionary = blaze
	var best_v := -INF
	for o in opts:
		var aim: Vector2 = o["aim"]
		var seen := bool(o.get("always", false))
		if not seen:
			var ch := see
			var to := aim - pos
			# Behind him he's less likely to see it (after a mark he turns to look).
			if not after_mark and to.length() > 0.5 and absf(rad_to_deg(face.angle_to(to))) > 110.0:
				ch *= 0.5
			if float(o["d"]) > 45.0:
				ch *= 0.85
			seen = e.rng.randf() < ch
		if not seen:
			continue
		var v := float(o["value"]) + e.rng.randfn(0.0, noise)
		if v > best_v:
			best_v = v
			best = o
	return best


## A kick or handball to a team-mate, aimed where he'll be; {} when it's not on.
static func _pass_option(e: BrainsEngine, c: Dictionary, m: Dictionary, kind: String, reach: float) -> Dictionary:
	var side := int(c["side"])
	var pos: Vector2 = c["pos"]
	var mpos: Vector2 = m["pos"]
	var d := pos.distance_to(mpos)
	var t := BrainsEngine.hand_dur(d) if kind == "handball" else BrainsEngine.kick_dur(d)
	var aim := mpos + (m["vel"] as Vector2) * t
	d = pos.distance_to(aim)
	t = BrainsEngine.hand_dur(d) if kind == "handball" else BrainsEngine.kick_dur(d)
	if kind == "handball" and d > 12.0:
		return {}
	if kind == "kick" and (d < BrainsEngine.MARK_MIN or d > reach):
		return {}
	if not BrainsEngine.inside(aim, 2.0):
		return {}
	var sep := INF
	var dir := (aim - pos).normalized()
	for o in e.players:
		if int(o["side"]) == side or not e.up(o):
			continue
		var opos: Vector2 = o["pos"]
		var react := 0.45 - 0.35 * float(o["a"]["reading_play"]) / 100.0
		var s := opos.distance_to(aim) - run_in(o, aim, t - react)
		# A man behind the one he's kicking to has to come round him.
		if (opos - pos).dot(dir) > (aim - pos).dot(dir) + 1.0:
			s += 1.5
		sep = minf(sep, s)
		# A man in the line of a flat kick can cut it off (kick lanes).
		if kind == "kick" and d < 35.0:
			var along := (opos - pos).dot(dir)
			if along > 3.0 and along < d - 3.0 and absf((opos - pos).cross(dir)) < 3.0:
				sep -= 3.0
	var prog := BrainsEngine.to_atk(side, aim).x - BrainsEngine.to_atk(side, pos).x
	var value := clampf(sep / 4.0, -1.5, 1.5) + prog / 25.0
	if aim.distance_to(BrainsEngine.goal_of(side)) < 50.0:
		value += 0.6
	if kind == "handball" and prog < 0.0:
		value -= 0.3
	return {"kind": kind, "aim": aim, "target": int(m["id"]), "value": value, "d": d,
		"why": "to a free man" if sep > 3.0 else "to a man under pressure"}


## How far a man gets toward a spot in the time given, speeding up from how fast he is already
## going that way to his top speed (the engine's own ACCEL): a man standing still covers about
## 6 m in his first 1.6 s, not 13.
static func run_in(o: Dictionary, to: Vector2, tau: float) -> float:
	if tau <= 0.0:
		return 0.0
	var top := float(o["top"])
	var way := to - (o["pos"] as Vector2)
	var v0 := 0.0
	if way.length() > 0.01:
		v0 = clampf((o["vel"] as Vector2).dot(way.normalized()), 0.0, top)
	var t1 := (top - v0) / BrainsEngine.ACCEL
	if tau <= t1:
		return v0 * tau + 0.5 * BrainsEngine.ACCEL * tau * tau
	return v0 * t1 + 0.5 * BrainsEngine.ACCEL * t1 * t1 + top * (tau - t1)


## His chance of a goal from here: closer and straighter is better, a good kick for goal better
## again.
static func shot_chance(c: Dictionary, pos: Vector2, goal: Vector2) -> float:
	var d := pos.distance_to(goal)
	var ang := absf(atan2(absf(pos.y - goal.y), absf(goal.x - pos.x)))
	var straight := clampf(1.0 - ang / 1.2, 0.1, 1.0)
	var skill := 0.75 + 0.5 * float(c["a"]["goalkicking"]) / 100.0
	return clampf((1.15 - d / 50.0) * skill * straight, 0.02, 0.95)


## The team-mate who runs to take the handball: the nearest midfielder.
static func pick_support(e: BrainsEngine, c: Dictionary) -> int:
	var best := -1
	var best_d := 25.0
	for m in e.players:
		if int(m["side"]) != int(c["side"]) or m == c or not e.up(m):
			continue
		if not (str(m["line"]) in ["MID", "RUCK"]):
			continue
		var d := (m["pos"] as Vector2).distance_to(c["pos"])
		if d < best_d:
			best_d = d
			best = int(m["id"])
	return best


## The forwards' plan for this possession (FR-021): one leads; the rest, by their craft, block for
## him, decoy away, or lead early into the same space.
static func plan_leads(e: BrainsEngine, c: Dictionary) -> Dictionary:
	var side := int(c["side"])
	var reach: float = MatchSim.kick_range(c["src"])
	var fwds: Array = []
	for p in e.players:
		if int(p["side"]) == side and str(p["line"]) == "FWD" and e.up(p) \
				and (p["pos"] as Vector2).distance_to(c["pos"]) <= reach + 25.0:
			fwds.append(p)
	if fwds.is_empty():
		return {}
	var decide := maxf(float(e.plan.get("decide_at", e.time)) - e.time, 0.0)
	# The lead man: the forward with the most room.
	var lead_man: Dictionary = fwds[0]
	var best := -INF
	for p in fwds:
		var room := _space(e, p, p["pos"])
		if room > best:
			best = room
			lead_man = p
	var out := {}
	for p in fwds:
		var craft := float(p["a"]["forward_craft"]) / 100.0
		var id := int(p["id"])
		var early := (1.0 - craft) * e.rng.randf_range(0.5, 2.5)
		var start := e.time + maxf(decide - 1.0 - early, 0.0)
		if p == lead_man:
			out[id] = {"kind": "lead", "start": start, "to": _lead_to(e, p, c)}
			continue
		var roll := e.rng.randf()
		if roll < craft * 0.7:
			var man := int(lead_man["man"])
			var md := INF if man < 0 else (e.players[man]["pos"] as Vector2).distance_to(p["pos"])
			if man >= 0 and md <= 8.0:
				out[id] = {"kind": "block", "start": e.time, "on": man, "for": int(lead_man["id"])}
			else:
				var away := ((p["pos"] as Vector2) - (c["pos"] as Vector2)).normalized()
				out[id] = {"kind": "decoy", "start": start, "to": (p["pos"] as Vector2) + away * LEAD_LEN}
		elif roll < craft * 0.7 + (1.0 - craft) * 0.5:
			# Leads early, into the lead man's space.
			out[id] = {"kind": "lead", "start": e.time + maxf(decide - 2.5, 0.0) * 0.3, "to": _lead_to(e, lead_man, c) + Vector2(e.rng.randfn(0.0, 2.0), e.rng.randfn(0.0, 2.0))}
	return out


## Fifteen metres toward the ball, angled away from his man.
static func _lead_to(e: BrainsEngine, p: Dictionary, c: Dictionary) -> Vector2:
	var pos: Vector2 = p["pos"]
	var dir := ((c["pos"] as Vector2) - pos).normalized()
	var man := int(p["man"])
	if man >= 0:
		var mpos: Vector2 = e.players[man]["pos"]
		var off := dir.cross(mpos - pos)
		dir = dir.rotated(deg_to_rad(-25.0 if off > 0.0 else 25.0))
	return BrainsEngine.clamp_in(pos + dir * LEAD_LEN, 3.0)


static func _space(e: BrainsEngine, p: Dictionary, at: Vector2) -> float:
	var s := INF
	for o in e.players:
		if int(o["side"]) != int(p["side"]) and e.up(o):
			s = minf(s, (o["pos"] as Vector2).distance_to(at))
	return minf(s, 30.0)


# ---------------------------------------------------------------------------
# His side has the ball
# ---------------------------------------------------------------------------
static func _attack(e: BrainsEngine, p: Dictionary, c: Dictionary) -> void:
	var id := int(p["id"])
	var side := int(p["side"])
	var line := str(p["line"])
	if e.leads.has(id):
		var l: Dictionary = e.leads[id]
		var kind := str(l["kind"])
		var start := float(l["start"])
		if kind == "block":
			var on: Dictionary = e.players[int(l["on"])]
			var lm: Dictionary = e.players[int(l["for"])]
			var between := (lm["pos"] as Vector2) - (on["pos"] as Vector2)
			if not l.has("logged"):
				l["logged"] = true
				e.act("block", id, int(l["on"]))
			_go(p, (on["pos"] as Vector2) + between.normalized() * 0.9, RUN, "block")
			return
		if e.time >= start and e.time < start + LEAD_FOR:
			if not l.has("logged"):
				l["logged"] = true
				e.act(kind, id)
			_go(p, l["to"], FLAT_OUT, kind)
			return
	if id == e.support_id:
		var home := BrainsEngine.to_world(side, Vector2.LEFT)
		var near := _nearest_opp(e, c)
		var lat := home.orthogonal()
		if near >= 0 and lat.dot((e.players[near]["pos"] as Vector2) - (c["pos"] as Vector2)) > 0.0:
			lat = -lat
		_go(p, (c["pos"] as Vector2) + (home * 0.6 + lat * 0.8).normalized() * SUPPORT_AT, RUN, "for the handball")
		return
	var sh := shape(e, p)
	if line == "MID" and not (str(p["slot"]) in ["WL", "WR"]):
		# Runs to space ahead of the ball.
		var ahead := BrainsEngine.to_world(side, Vector2(10.0, 0.0))
		_go(p, sh.lerp((c["pos"] as Vector2) + ahead + Vector2(0.0, sh.y - float((c["pos"] as Vector2).y)) * 0.5, 0.5), RUN, "space ahead")
		return
	if line == "DEF" and int(p["man"]) >= 0:
		var gs := _goal_side(e, p, e.players[int(p["man"])], 3.0)
		_go(p, sh.lerp(gs, 0.5), JOG, "shape")
		return
	_go(p, sh, JOG, "shape")


# ---------------------------------------------------------------------------
# The other side has the ball
# ---------------------------------------------------------------------------
static func _press(e: BrainsEngine, p: Dictionary, c: Dictionary) -> void:
	var a: Dictionary = p["a"]
	var protected := bool(e.plan.get("after_mark", false)) and not bool(e.plan.get("played_on", false))
	if protected:
		# Stands the mark.
		var mark: Vector2 = e.plan.get("mark_at", c["pos"])
		var to_goal := (BrainsEngine.goal_of(int(c["side"])) - mark).normalized()
		_go(p, mark + to_goal * 1.0, RUN, "on the mark")
		return
	if str(p["job"]) != "press":
		e.act("press", int(p["id"]), int(c["id"]))
	_go(p, (c["pos"] as Vector2) + (c["vel"] as Vector2) * 0.3, 0.7 + 0.3 * float(a["pressure"]) / 100.0, "press")


static func _defend(e: BrainsEngine, p: Dictionary, c: Dictionary) -> void:
	var line := str(p["line"])
	var sh := shape(e, p)
	if line == "DEF" and int(p["man"]) >= 0:
		var man: Dictionary = e.players[int(p["man"])]
		var at := _goal_side(e, p, man, 2.0)
		# A good reader drifts toward the man they'll kick to (FR-020).
		if e.danger_id >= 0 and e.danger_id != int(man["id"]):
			var r := float(p["a"]["reading_play"]) / 100.0
			var dz: Vector2 = e.players[e.danger_id]["pos"]
			var shift := (dz - at) * (r * r * 0.6)
			if shift.length() > 4.0 and str(p["job"]) != "drift":
				e.act("drift", int(p["id"]), e.danger_id)
				p["job"] = "drift"
			at += shift
			if shift.length() > 4.0:
				_go(p, at, RUN, "drift")
				return
		_go(p, at, RUN, "on his man")
		return
	if line == "MID":
		var mark := _free_opponent(e, p, 25.0)
		if mark >= 0:
			_go(p, _goal_side(e, p, e.players[mark], 2.0), RUN, "zone")
			return
	_go(p, sh, JOG, "shape")


## Between his man and the goal he defends.
static func _goal_side(_e: BrainsEngine, p: Dictionary, man: Dictionary, gap: float) -> Vector2:
	var own := BrainsEngine.goal_of(1 - int(p["side"]))
	var mpos: Vector2 = man["pos"]
	return mpos + (own - mpos).normalized() * gap


## The nearest opponent no team-mate is already on.
static func _free_opponent(e: BrainsEngine, p: Dictionary, within: float) -> int:
	var taken := {}
	for m in e.players:
		if int(m["side"]) == int(p["side"]) and m != p and int(m["man"]) >= 0 and str(m["line"]) == "DEF":
			taken[int(m["man"])] = true
	var best := -1
	var best_d := within
	for o in e.players:
		if int(o["side"]) == int(p["side"]) or taken.has(int(o["id"])) or int(o["id"]) == e.holder():
			continue
		var d := (o["pos"] as Vector2).distance_to(p["pos"])
		if d < best_d:
			best_d = d
			best = int(o["id"])
	return best
