class_name BrainsDirector
extends MatchDirector
## A passage of the match engine with player brains (scripts/sim/brains, milestone 1) on the 3D
## oval: the engine plays the passage first, every step recorded, and the oval then draws the
## engine's own positions, ball and touches (FR-051). The picture runs at the engine's clock
## (one picture second is one second of football); MatchDirector's TEMPO is kept on the token
## speeds and `time` only because the oval's clips read them that way.
##
## Everything the oval asks a director about the phases of a MatchSim beat (a free, a shot, a
## chase) answers "none" here, except what the recorded passage already knows: the man with the
## ball's next kick or handball (dispose_due), a mark coming to a man (catch_due), a tackle about
## to land (tackle_ahead), the umpire's centre throw-up (stoppage_now) and both ruckmen's leap at
## it (ruck_due).

## Picture seconds before the engine's clock starts, while the umpire walks in to throw it up.
const PRE := 2.0
## Engine seconds the men ease up for after the passage ends (the film's tail).
const TAIL := 3.0
## The engine carries the two men of a tackle on after the contact (BrainsEngine.REAL_TACKLES):
## the oval draws the pile where the engine has them, never moves them to where it is drawn.
var engine_carries := true
## How far ahead (engine seconds) a tackle is told to the oval, for its clip to start early.
const TACKLE_AHEAD := 1.2
## Metres to his left of the ball the beaten ruckman's hand goes up: the two leap shoulder to
## shoulder, the winner's hand on the ball.
const RUCK_BESIDE := 0.45
## Metres from the ball the other side's ruckman must be at the tap to go up with the winner.
const RUCK_NEAR := 3.0

var engine: BrainsEngine
## The state after each engine step, from the start (frames[0], time 0): {t, pos, vel, ball}.
var frames: Array = []
## Engine seconds when the passage ended (the tail plays on after it).
var end_t := 0.0
## Picture seconds since setup.
var _clock := 0.0
## The engine's clock now (engine seconds).
var et := 0.0
var _next_contact := 0


## Plays the passage between `sides` (each BrainsEngine.line_up of a club's list) from seed
## `rng_seed`, records it, and builds the 36 tokens the oval draws.
func setup_brains(sides: Array, rng_seed: int) -> void:
	engine = BrainsEngine.new()
	# The ruck contest's clips (private; none and the rucks run in as before).
	for name in [BrainsEngine.RUCK_WIN, BrainsEngine.RUCK_LOSS]:
		if MatchMotion.moves().has(name):
			engine.moves[name] = MatchMotion.moves()[name]
	# The pack's starts and turns, which a man's own decision picks (BrainsMoves).
	for name in MatchMotion.moves():
		if str(name).begins_with("start_") or str(name).begins_with("turn_"):
			engine.moves[name] = MatchMotion.moves()[name]
	engine.setup(sides, rng_seed)
	frames = [_snap()]
	var most := int(BrainsEngine.LONGEST / BrainsEngine.STEP) + 10
	while not engine.done and frames.size() <= most:
		engine.step()
		frames.append(_snap())
	end_t = engine.time
	var tail := int(TAIL / BrainsEngine.STEP)
	for i in range(tail):
		engine.coast()
		frames.append(_snap())
	_into_hands()
	events = engine.events
	cursor = events.size()
	emitted = 0
	time = 0.0
	_clock = 0.0
	et = 0.0
	_next_contact = 0
	contacts = []
	mode = "centre"
	# One beat with no phases: the TV camera reads that as open play, never a centre set-up or a
	# set shot (the recorded passage has neither).
	_beat = {"k": 0}
	_phases = []
	_pi = 0
	hurt = {}
	bench = [[], []]
	lying_spots = PackedVector2Array()
	# The engine plays on the standard ground; the oval is drawn at that size.
	GroundModels.play_at("")
	gate = Vector2(0.0, -(MatchMotion.HALF_WID + 3.0))
	tokens = []
	for p in engine.players:
		var line := str(p["line"])
		var src: Dictionary = p["src"]
		var t := _make_token(src, int(p["side"]), line, str(p["slot"]), p["pos"])
		t["id"] = int(p["id"])
		t["pos"] = p["pos"]
		t["vel"] = Vector2.ZERO
		t["match"] = int(p["man"])
		tokens.append(t)
	ball = {"pos": Vector2.ZERO, "h": 0.0, "mode": "dead", "holder": -1,
			"from": Vector2.ZERO, "to": Vector2.ZERO, "h0": 0.0, "h1": 0.0,
			"apex": 0.0, "dur": 1.0, "t": 0.0, "vel": Vector2.ZERO, "kind": ""}
	_show(0.0)


func _snap() -> Dictionary:
	var pos := PackedVector2Array()
	var vel := PackedVector2Array()
	# The men on a clip (the ruck contest): id -> {name, t0, h}.
	var clips := {}
	for p in engine.players:
		pos.append(p["pos"])
		vel.append(p["vel"])
		if p.has("clip"):
			var m: Dictionary = p["clip"]
			clips[int(p["id"])] = {"name": m["name"], "t0": m["t0"], "h": m["h"], "rate": float(m.get("rate", 1.0))}
	return {"t": engine.time, "pos": pos, "vel": vel, "ball": engine.ball.duplicate(), "clips": clips}


## `dt` picture seconds on: the engine's clock moves with it (after PRE), the tokens and ball are
## put where the recorded passage has them, and its touches go to the oval's clips.
func advance(dt: float) -> Array:
	_clock += dt
	time += dt * TEMPO
	et = clampf(_clock - PRE, 0.0, (frames.size() - 1) * BrainsEngine.STEP)
	_show(et)
	var out: Array = []
	while emitted < events.size() and float((events[emitted] as Dictionary)["t"]) <= et:
		out.append(events[emitted])
		emitted += 1
	while _next_contact < engine.contacts.size() \
			and float((engine.contacts[_next_contact] as Dictionary)["t"]) <= et:
		var c: Dictionary = engine.contacts[_next_contact]
		_next_contact += 1
		var kind := str(c["kind"])
		# A man's bounce on the run has no clip of its own in the oval: he runs on.
		if kind == "bounce":
			continue
		if kind == "tackle":
			for id in [int(c["who"]), int(c["other"])]:
				if id >= 0:
					tokens[id]["tackle_t"] = time
		if want_contacts:
			contacts.append({"who": int(c["who"]), "kind": StringName(kind), "at": c["at"],
					"other": int(c["other"])})
	return out


## The passage, tail and all, has played out.
func idle() -> bool:
	return et >= (frames.size() - 1) * BrainsEngine.STEP


func pausing() -> bool:
	return false


## A ball in the air goes into the hands that take it: a flight the engine recorded running past
## the catch (it checks the catch once a step, so a fast ball can be up to a step beyond the man)
## is redrawn on a straight line from its last sample short of the hands into them, so the
## picture never shows the ball going past a man and coming back.
func _into_hands() -> void:
	for g in range(1, frames.size()):
		var bg: Dictionary = frames[g]["ball"]
		var bp: Dictionary = frames[g - 1]["ball"]
		if str(bg["mode"]) != "held" or str(bp["mode"]) != "flight" or not bp.has("from"):
			continue
		var from: Vector2 = bp["from"]
		var hold: Vector2 = bg["pos"]
		var reach := from.distance_to(hold)
		var k0 := g - 1
		while k0 > 0 and str(frames[k0]["ball"]["mode"]) == "flight" \
				and from.distance_to(frames[k0]["ball"]["pos"]) > reach:
			k0 -= 1
		if k0 == g - 1:
			continue
		var b0: Dictionary = frames[k0]["ball"]
		for k in range(k0 + 1, g):
			var u := float(k - k0) / float(g - k0)
			var bk: Dictionary = frames[k]["ball"]
			bk["pos"] = (b0["pos"] as Vector2).lerp(hold, u)
			bk["h"] = lerpf(float(b0.get("h", 0.0)), float(bg.get("h", 1.0)), u)


## Tokens and ball at engine time `at`, between the two recorded steps either side of it.
func _show(at: float) -> void:
	var f := at / BrainsEngine.STEP
	var i := clampi(int(floor(f)), 0, frames.size() - 1)
	var j := mini(i + 1, frames.size() - 1)
	var u := clampf(f - float(i), 0.0, 1.0)
	var a: Dictionary = frames[i]
	var b: Dictionary = frames[j]
	for k in range(tokens.size()):
		var t: Dictionary = tokens[k]
		t["pos"] = (a["pos"][k] as Vector2).lerp(b["pos"][k], u)
		# The oval reads a token's speed in director units (picture speed / TEMPO).
		t["vel"] = (a["vel"][k] as Vector2).lerp(b["vel"][k], u) / TEMPO
		# On a clip the engine is running him along (the ruck contest), the oval plays that clip
		# at the engine's own clip second (MatchMotion's move); from the step the clip has started.
		var cl: Dictionary = (b["clips"] as Dictionary).get(k, {})
		if not cl.is_empty() and at > float(cl["t0"]):
			var mv: Dictionary = t.get("move", {})
			# The same dictionary on as the clip changes (ruck_win into ruck_loss): the oval carries
			# the move on into the other clip instead of starting it afresh.
			if float(mv.get("t0", -1.0)) != float(cl["t0"]):
				mv = {"h": cl["h"], "rate": float(cl.get("rate", 1.0)), "t0": cl["t0"]}
				t["move"] = mv
			mv["name"] = str(cl["name"])
			mv["c"] = minf((at - float(cl["t0"])) * float(cl.get("rate", 1.0)),
					float((engine.moves[str(cl["name"])] as Dictionary)["len"]))
		else:
			t.erase("move")
	var ba: Dictionary = a["ball"]
	var bb: Dictionary = b["ball"]
	var m := str(ba["mode"])
	var same := m == str(bb["mode"]) and int(ba.get("holder", -1)) == int(bb.get("holder", -1))
	# The ball-up coming down into the ruckman's tap, and a ball in the air coming into a man's
	# hands, are one line through the air: never left hanging for a step before it gets there.
	var tap := (m == "up" and str(bb["mode"]) == "flight") or (m == "flight" and str(bb["mode"]) == "held")
	ball["pos"] = (ba["pos"] as Vector2).lerp(bb["pos"], u) if same or tap else ba["pos"]
	ball["h"] = lerpf(float(ba.get("h", 0.0)), float(bb.get("h", 0.0)), u) if same or tap else float(ba.get("h", 0.0))
	# The engine's bounce or ball-up going up is a flight to the oval.
	ball["mode"] = "flight" if m == "up" else m
	ball["holder"] = int(ba.get("holder", -1)) if m == "held" else -1
	ball["down"] = false
	for key in ["from", "to", "apex", "dur", "kind"]:
		if ba.has(key):
			ball[key] = ba[key]
	ball["vel"] = ba.get("vel", Vector2.ZERO)
	# The camera hint: the centre bounce until a ruckman taps it, then open play.
	mode = "centre" if emitted < 2 else "open"


## The next touch of kind in `kinds` by `who` from now, with the ball's flight just after it:
## {t, to, apex}; {} when none comes.
func _next_touch(who: int, kinds: Array) -> Dictionary:
	for q in range(_next_contact, engine.contacts.size()):
		var c: Dictionary = engine.contacts[q]
		if int(c["who"]) != who:
			continue
		if not str(c["kind"]) in kinds:
			return {}
		var tc := float(c["t"])
		var k := clampi(int(round(tc / BrainsEngine.STEP)) + 1, 0, frames.size() - 1)
		var bl: Dictionary = frames[k]["ball"]
		return {"t": tc, "kind": str(c["kind"]), "to": bl.get("to", c["at"]),
				"apex": float(bl.get("apex", 0.0))}
	return {}


## The man with the ball's next kick or handball: {how, left (picture seconds), aim}.
func dispose_due(who: int) -> Dictionary:
	if str(ball.get("mode", "")) != "held" or int(ball.get("holder", -1)) != who:
		return {}
	var n := _next_touch(who, ["kick", "handball"])
	if n.is_empty():
		return {}
	return {"how": str(n["kind"]), "left": maxf(0.0, float(n["t"]) - et), "aim": n["to"]}


## A mark coming to `who`: {how, left (picture seconds), aim, from, h}.
func catch_due(who: int) -> Dictionary:
	if str(ball.get("mode", "")) != "flight":
		return {}
	var n := _next_touch(who, ["mark"])
	if n.is_empty():
		return {}
	var high := float(ball.get("apex", 0.0)) >= MARK_HIGH_APEX
	return {"how": "mark", "left": maxf(0.0, float(n["t"]) - et), "aim": ball.get("to", ball["pos"]),
			"from": ball["pos"], "h": 2.4 if high else 1.3}


## A tackle about to land: {who, victim, left (director seconds)}.
func tackle_ahead() -> Dictionary:
	for q in range(_next_contact, engine.contacts.size()):
		var c: Dictionary = engine.contacts[q]
		var tc := float(c["t"])
		if tc - et > TACKLE_AHEAD:
			return {}
		if str(c["kind"]) == "tackle":
			return {"who": int(c["who"]), "victim": int(c["other"]), "left": (tc - et) * TEMPO}
	return {}


## The centre throw-up, from while the umpire has the ball until the ruck tap: {kind, at, in (director seconds), sure}.
func stoppage_now() -> Dictionary:
	var b: Dictionary = frames[mini(int(et / BrainsEngine.STEP), frames.size() - 1)]["ball"]
	if et > 0.0 and str(b["mode"]) != "dead" and str(b["mode"]) != "up":
		return {}
	var up_at := _bounce_t()
	# Held until the ruck tap, as MatchDirector keeps its throw-up phase while the ball is up.
	if up_at < 0.0 or (et > up_at + BrainsEngine.STEP and str(b["mode"]) != "up"):
		return {}
	return {"kind": "throwup", "at": Vector2.ZERO, "ump": Vector2(0.0, BrainsEngine.UP_BACK), "in": maxf(0.0, up_at - et + maxf(0.0, PRE - _clock)) * TEMPO,
			"sure": true}


## Engine seconds of the centre bounce (the first event), or -1.
func _bounce_t() -> float:
	for e in events:
		if str(e["kind"]) == "bounce":
			return float(e["t"])
	return -1.0


## Both ruckmen's leap at the ball-up: the winner's hand goes to the ball where he taps it, the
## other side's ruckman (if he is within RUCK_NEAR of it) goes up beside him, his hand RUCK_BESIDE
## to his own left of the ball. {left (picture seconds to the tap), at}; {} for anyone else.
func ruck_due(who: int) -> Dictionary:
	for e in events:
		if str(e["kind"]) != "hitout":
			continue
		var t := float(e["t"])
		if t < et:
			return {}
		var left := t - et + maxf(0.0, PRE - _clock)
		var at: Vector2 = e["at"]
		var win := int(e["id"])
		if who == win:
			return {"left": left, "at": at}
		var k := clampi(int(round(t / BrainsEngine.STEP)), 0, frames.size() - 1)
		var p: Dictionary = engine.players[who]
		if str(p["line"]) != "RUCK" or int(p["side"]) == int(engine.players[win]["side"]):
			return {}
		var mine: Vector2 = frames[k]["pos"][who]
		if mine.distance_to(at) > RUCK_NEAR:
			return {}
		# His left, facing the ball (Oval3DAnim's "his right" for facing fw is (-fw.y, fw.x)).
		var to := (at - mine).normalized()
		return {"left": left, "at": at + Vector2(to.y, -to.x) * RUCK_BESIDE}
	return {}


func chasing_down() -> bool:
	return false


func run_down_due() -> float:
	return INF


func free_now() -> Dictionary:
	return {}


func shot_now() -> Dictionary:
	return {}


func ballup_now() -> Dictionary:
	return {}


func deciding_behind(_k: int) -> bool:
	return false


func bounce_next() -> bool:
	return et <= 0.0
