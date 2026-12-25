extends RefCounted
## A short passage written by hand for the mark, turn and handball in one take (Oval3DAnim.TURN_CLIP),
## while no match is played (row 233): a centre clearance to a man on his own, who marks it, turns and
## handballs to a teammate behind him, who kicks on. The match's own director stages it. Used by
## film_mark_turn.gd and tests/run_mark_turn_tests.gd.

const HOME := "COL"
const AWAY := "CAR"
## The man who marks it, by his surname, and where it comes down.
const MARKER := "Perryman"
const LAND := Vector2(26.0, 6.0)
const FROM := Vector2(0.0, 3.5)
## His lead: how far off the ball's line he runs onto it (deg, negative: across to his right), as the man in the
## footage did, from how far (m), and the pace (m/s) he is already going at as the clearing man gets the ball, the
## footage's own. From a standing start he was at 6 m/s 1.5 m short of the ball with time in hand, and braked to
## 2.7 in the air; the distance is the one that has him meet the ball on the take's foot.
const LEAD := -32.0
const LEAD_FROM := 9.75
const LEAD_RUN := 4.1
const LEAD_PACE := 0.6
## The teammate runs past him for it, towards goal: `MATE_WAY` (deg) off the handball's own way, so that it comes to
## him from in front and to his right; at a jog (m/s) until it is marked, then at the pace that has him where the ball
## comes down `MATE_MEETS` picture seconds after the mark, as it does.
const MATE_WAY := -122.0
const MATE_FROM := 20.0
const MATE_JOG := 3.4
## Then he swings round this far (deg) towards goal and runs on with it, at this (m/s), for this long (s): the film is
## over by then.
const MATE_SWINGS := 35.0
const MATE_ON := 6.5
const MATE_HOLDS := 4.0
const MATE_MEETS := 1.5
## He is this far (m) short of it as it comes down and this far to the right of its line: where his hands are.
const MATE_SHORT := 0.34
const MATE_WIDE := 0.18
## The clearing man jogs on after his kick, this way, at this (m/s): still going when the film ends.
const FOLLOW := Vector2(34.0, -2.0)
const FOLLOW_ON := 3.4
## Once his handball is away the marker jogs on, getting going at this many m/s each second (the director's own).
const RUN_OFF := 3.0
## Men who would run past him, close behind him or across a close camera: "side number" -> where each starts.
const ASIDE := {"1 18": Vector2(-24.0, -29.0), "0 41": Vector2(44.0, -12.0), "1 26": Vector2(58.0, -36.0),
		"1 24": Vector2(62.0, 30.0), "1 9": Vector2(-19.0, -12.0), "1 29": Vector2(-16.0, -20.0), "1 27": Vector2(-20.0, -5.0),
		"0 25": Vector2(-19.0, 8.0), "0 14": Vector2(-14.0, -4.0), "1 7": Vector2(-16.0, 38.0), "1 42": Vector2(54.0, -30.0)}
## The field umpire who follows the ball starts here, back from it: on his own spot he ran up against a close camera.
const UMPIRE := Vector2(-24.0, -4.0)
## Everybody else is on his way with the play as the clearing man gets the ball: the passage opens on the centre bounce's
## set-up, and they stood in it like statues while he kicked. Each runs to his spot in the game's own shape for where the
## kick is going so as to be there in this long (s, just past the film's end: got there early he stood waiting, in picture),
## no slower and no faster than these (m/s), from at least this far off (m).
const PLAY_IN := 6.2
const PLAY_ON := Vector2(2.2, 6.0)
const PLAY_FROM := 15.0

var d                        # MatchDirector
var oval                     # Oval3D, null when only the director is wanted
var ids: Array = []          # tokens: kicker, marker, teammate, the next man
var to := Vector2.ZERO       # where the teammate takes the handball
var off := Vector2.ZERO      # where the marker is as it leaves his fist
var lead := LEAD             # deg: the line he runs onto the ball on
var lead_from := LEAD_FROM   # m: from how far
var lead_pace := LEAD_PACE   # how hard he goes at first
var lead_run := LEAD_RUN     # m/s he is already leading at as the clearing man gets it (0: from a stand)
var mate_way := MATE_WAY     # deg
var mate_from := MATE_FROM   # m
var _mate_pace := 0.0        # m/s
var _others: Array = []      # everybody outside the passage
var _play_left := PLAY_IN    # s until they are to be on their spots
var _marked := -1.0          # picture s since the mark (-1: not yet)
var early := false           # he is moving straight away, gets there first and is pulling up as the ball comes
var _back := Vector2.ZERO
var _placed := false
var _in_take := false        # the marker is in the take, or has been
var _away := 0.0             # s since he came out of it


## `way` deg round to his left the teammate is from the way he faces the ball, `gap` m off; `then` is the
## mark's own word in the log ("handball", or "" for a mark he kicks from). `ground` "" stages it with no
## 3D view, "plain" in the stands every ground without a model has (quick to build).
func _init(root: Node, way: float, gap: float, ground := "", then := "handball") -> void:
	var D = load("res://scripts/ui/match/MatchDirector.gd")
	var gdb = root.get_node("GameDB")
	var Squad_ = load("res://scripts/sim/Squad.gd")
	var res: Dictionary = load("res://scripts/sim/MatchSim.gd").new(Squad_.new(HOME, gdb.club_list(HOME), true, HOME),
			Squad_.new(AWAY, gdb.club_list(AWAY), false, AWAY), 31).result()
	var on: Array = ((res["roster"] as Array)[0] as Array).slice(0, 18)
	var him: Array = on.filter(func(p): return str(p["name"]).contains(MARKER))
	var others := on.filter(func(p): return not str(p["name"]).contains(MARKER))
	var mids := others.filter(func(p): return str(p["role"]) == "MID")
	if him.is_empty():
		# Named on the bench: he starts in the last midfielder's place.
		var p: Dictionary = gdb.club_list(HOME).filter(func(q): return gdb.player_display_name(q).contains(MARKER))[0]
		him = [mids.pop_back()]
		him[0]["id"] = str(p["id"])
		him[0]["num"] = int(p["num"])
		him[0]["name"] = gdb.player_display_name(p)
	var men := [mids[0], him[0], mids[1], others.filter(func(p): return str(p["role"]) == "FWD")[0]]
	var log: Array = []
	for e in [["kick", 0, 0.0], ["mark", 1, 25.0], ["kick", 2, 30.0], ["mark", 3, 60.0]]:
		var p: Dictionary = men[int(e[1])]
		log.append({"kind": e[0], "side": 0, "num": int(p["num"]), "name": str(p["name"]), "id": str(p["id"]),
				"fp": e[2], "q": 1, "min": 0, "text": ""})
	if then != "":
		log[1]["then"] = then
	res["events"] = log
	d = D.new()
	d.setup(res, log)
	if ground != "":
		oval = load("res://scripts/ui/match/Oval3D.gd").new()
		oval.ground = ground if ground != "plain" else ""
		root.add_child(oval)
		oval.build(d, HOME, AWAY)
		oval.set_process(false)
		oval.turf.apply("", "day")
	for p in men:
		ids.append(d._actor_id({"side": 0, "num": int(p["num"])}))
	_back = (FROM - LAND).normalized()
	off = LAND + _back * D.TURN_RUN.x + Vector2(_back.y, -_back.x) * D.TURN_RUN.y
	var yaw := atan2(_back.x, _back.y) + deg_to_rad(way)
	to = off + Vector2(sin(yaw), cos(yaw)) * gap
	# The passage's spots, as the players' brain would have them.
	d._locs[0] = FROM
	d._locs[1] = LAND
	d._locs[2] = to
	d._locs[3] = LAND + Vector2(34.0, -4.0)


## The way (ground x, across) the ball comes to the marker from.
func back() -> Vector2:
	return _back


## One step of `dt` picture seconds. True once the passage proper has begun (the clearing man has it).
func step(dt: float) -> bool:
	if not _placed and str(d._beat.get("kind", "")) == "kick" and str(d.ball["mode"]) == "held":
		# The marker leads at the ball from further on (LEAD) with nobody near him, and the teammate is on the
		# spot behind. He and the clearing man kick with the drop punt captured off film, not the older kick.
		_placed = true
		var on := _back * cos(deg_to_rad(lead)) + Vector2(_back.y, -_back.x) * sin(deg_to_rad(lead))
		_put(ids[1], LAND - on * lead_from)
		if early:
			d.tokens[ids[1]]["move_rest"] = 1.0
		elif lead_run > 0.0:
			d.tokens[ids[1]]["vel"] = on * lead_run
		_put(ids[2], _mate_line() - _mate_on() * mate_from)
		d.tokens[ids[2]]["vel"] = _mate_on() * MATE_JOG
		if oval != null and not oval.umpires.is_empty():
			var ump: Node3D = oval.umpires[0]["node"]
			ump.position = Vector3(UMPIRE.x, ump.position.y, UMPIRE.y)
		for id in range(d.tokens.size()):
			var tag := "%d %d" % [int(d.tokens[id]["side"]), int(d.tokens[id]["num"])]
			if ASIDE.has(tag) and not id in ids:
				_put(id, ASIDE[tag])
			var q: Vector2 = d.tokens[id]["pos"]
			if not id in ids.slice(0, 3) and (q.distance_to(LAND) < 14.0 or q.distance_to(to) < 9.0):
				_put(id, LAND + (q - LAND + Vector2(0.1, 0.1)).normalized() * 17.0)
		_play_on()
	var motion = load("res://scripts/ui/match/MatchMotion.gd")
	var him: Dictionary = d.tokens[ids[1]]
	var taking: bool = str((him.get("move", {}) as Dictionary).get("name", "")) == d.TURN_MOVE
	if _placed and int(d._beat.get("k", -1)) >= 1:
		motion.set_goal(d.tokens[ids[0]], FOLLOW, 1.0, true)
		d.tokens[ids[0]]["cap"] = FOLLOW_ON
	if _in_take and not taking:
		_away += dt * d.TEMPO
		motion.set_goal(him, (him["pos"] as Vector2) + (him["vel"] as Vector2).normalized() * 12.0, 0.3, true)
		him["cap"] = 4.0 + RUN_OFF * _away
	_in_take = _in_take or taking
	if _placed and str(d.ball["mode"]) == "held" and int(d._beat.get("k", -1)) == 0:
		# He is on his lead before the ball is kicked to him.
		motion.set_goal(him, LAND, lead_pace, true)
		if lead_run > 0.0 and not early:
			him["cap"] = lead_run
	if _placed:
		_mate(dt)
		if _marked < 0.0:
			d._struct_ball = LAND   # the game's own shape, for where the kick is going
		_play_left = maxf(_play_left - dt * d.TEMPO, 0.5)
		for t in _others:
			t["cap"] = clampf((t["pos"] as Vector2).distance_to(t["pending"]) / _play_left, PLAY_ON.x, PLAY_ON.y)
	d.advance(dt)
	if oval != null:
		if _placed:
			for id in [ids[0], ids[2]]:
				if not str(oval.anim._run_kick(id, "R")).begins_with("drop_punt_run"):
					oval.anim._kicks[id] += 1
		oval.sync(dt)
	return _placed


## Sends every man outside the passage to his spot in the game's own shape for a ball where the kick is going, already running.
func _play_on() -> void:
	d._struct_ball = LAND
	for id in range(d.tokens.size()):
		if not id in ids.slice(0, 3):
			d._busy.erase(id)   # the bounce's set-up is over
	d._refresh_structure()
	var motion = load("res://scripts/ui/match/MatchMotion.gd")
	for t in d.tokens:
		if int(t["id"]) in ids.slice(0, 3):
			continue
		var spot: Vector2 = t["pending"]
		var way := spot - (t["pos"] as Vector2)
		if way.length() < PLAY_FROM:   # from further back the way he was coming, or up at the ball if he was there already
			way = (way if way.length() > 3.0 else LAND - spot).normalized() * PLAY_FROM
			t["pos"] = motion.clamp_to_oval(spot - way, 2.0)
			way = spot - (t["pos"] as Vector2)
		motion.set_goal(t, spot, t["pending_urgency"], true)
		t["vel"] = (way / PLAY_IN).limit_length(PLAY_ON.y)
		_others.append(t)


## The way the teammate runs.
func _mate_on() -> Vector2:
	return (to - off).normalized().rotated(deg_to_rad(mate_way))


## The spot on his line beside where it comes down.
func _mate_line() -> Vector2:
	var on := _mate_on()
	return to + Vector2(-on.y, on.x) * MATE_WIDE


## The teammate's run, until the ball is his.
func _mate(dt: float) -> void:
	var t: Dictionary = d.tokens[ids[2]]
	if _marked >= 0.0 or int(d.ball["holder"]) == ids[1]:
		_marked = maxf(_marked, 0.0) + dt
	if _marked >= 0.0 and int(d.ball["holder"]) == ids[2]:
		t["cap"] = MATE_ON
		return
	if int(d._beat.get("k", -1)) > 2:
		return
	for p in d._phases:
		if str(p.get("t", "")) == "hold" and int(p.get("who", -1)) == ids[2]:
			p["dur"] = MATE_HOLDS
			p["carry"] = to + _mate_on().rotated(deg_to_rad(MATE_SWINGS)) * 30.0
	var on := _mate_on()
	load("res://scripts/ui/match/MatchMotion.gd").set_goal(t, _mate_line() + on * 6.0, 1.0, true)
	if _marked < 0.0:
		_mate_pace = MATE_JOG
	else:
		var left: float = (MATE_MEETS - _marked) * d.TEMPO
		var p: Dictionary = d._phases[d._pi] if d._pi < d._phases.size() else {}
		if int(d.ball.get("hand_to", -1)) == ids[2] and str(p.get("t", "")) == "flight":
			left = float(p["dur"]) - d._pt   # it is on its way: the ball's own time
		if left > 0.3 * d.TEMPO:
			_mate_pace = ((to - (t["pos"] as Vector2)).dot(on) - MATE_SHORT) / left
	t["cap"] = _mate_pace   # and through it at that


## Stand token `id` at `at`, still, whatever he was at done with (a stop he had just ended kept the marker from
## setting off as he does, and he jogged there early and stood waiting for the ball).
func _put(id: int, at: Vector2) -> void:
	var t: Dictionary = d.tokens[id]
	t["pos"] = at
	t["vel"] = Vector2.ZERO
	t.erase("move")
	t.erase("move_rest")
	load("res://scripts/ui/match/MatchMotion.gd").set_goal(t, at, 0.0, true)
