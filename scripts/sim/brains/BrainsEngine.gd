class_name BrainsEngine
extends RefCounted
## A match engine where the players play (spec: docs/specs/todo/discovery/player-brains/match-engine.md,
## milestone 1: one passage, a centre ball-up to a score or a turnover).
##
## Every STEP each player reads the play, decides and moves (Brains), the ball moves by its own
## flight, and each event (kick, mark, tackle, goal...) is written at the moment it happens. Nothing
## is rolled ahead of the play that causes it. One seeded generator drives every chance, drawn in a
## fixed order, so the same seed plays the same passage (FR-004).
##
## Ground frame: metres, the centre at (0, 0), x along the ground. Side 0 attacks the goal at
## +GOAL_X, side 1 the goal at -GOAL_X. A side's "attacking frame" turns the ground half a turn for
## side 1, so x always runs toward the goal that side attacks.

const STEP := 0.1
## Metres up the ruckmen tap the ball-up as it comes down: where a ruckman's palm is at the top of
## his leap as the 3D picture draws him (ruck_jump_01, measured on the figure: 3.07 m), so the
## ball meets his hand.
const TAP_H := 3.07
## Metres up the ball leaves the umpire's hand as he throws it up (2026 laws: no bounce): his
## right hand beside his head as he lets go (the 3D umpire's ball_up clip).
const THROW_H := 2.2
## Metres the umpire stands from the spot the ball comes down on, so the rucks meet in front of
## him and never on him (2025 grand final ball-ups: the contest 0.7 to 2 m in front of the umpire,
## who stays on his spot). He stands on the TV camera's wing (+y) with his back to it, as in every
## one of those broadcasts. The ball leaves his hand straight over his head and rises forward to it.
const UP_BACK := 1.5
## Metres up a ball-up goes at its highest: "throw the football up (6m high)" (AFL Umpire Skills).
const UP_H := 6.0
## m/s/s the ball falls at, as for every kick (_kick's apex: 9.8 x dur x dur / 8).
const GRAVITY := 9.8
## The standard oval (MatchMotion.STD_*): the engine plays on it; the 3D maps it onto each ground.
const HALF_LEN := 86.3
const HALF_WID := 67.4
const GOAL_X := 85.0
## Goal posts 6.4 m apart; the behind posts 6.4 m outside them.
const GOAL_HALF := 3.2
const POST_HALF := 9.6
## Speeding up and slowing down, m/s^2. BRAKE copies the real stop clips (director 2026-12-05,
## "Real distance"): from 5 m/s a man starts slowing about 2.5 m out and stops on his spot.
const ACCEL := 5.0
const BRAKE := 5.0
## Two players stand no closer than this (m).
const BODY := 0.9
## A man this close to where a kick comes down contests it (m).
const REACH := 1.6
## A man this close to a loose ball can take it (m).
const GATHER := 1.0
## A man this close to the man with the ball can tackle him (m).
const TACKLE_AT := 1.1
## A kick must travel this far to be a mark (the laws: 15 m).
const MARK_MIN := 15.0
## After this long with the ball he has had prior opportunity (s).
const PRIOR := 1.2
## A passage running this long without a score or turnover is a fault (error table).
const LONGEST := 150.0
## A set shot's routine, from the mark to the kick (s): the laws allow 30.
const SET_SHOT := 20.0
## On the ground after a tackle (s), both men: back on their feet 1.5 s after it (director,
## 2026-11-17: "1.5 would probably be the sweet spot"; the live game's MatchDirector.TAKE_UP).
const DOWN_TACKLED := 1.5
const DOWN_TACKLER := 1.5
## How far (m) and over how long (s) the two men of a tackle keep going after contact, copied
## from five real tackles measured on the broadcast (2021 Grand Final highlights, 2026 Grand
## Final last quarter; director 2026-12-05 picked "Measure real tackles"). A tackle is matched
## to the real one it is like: the ball carrier nearly still (Fremantle #21 dives on a man bent
## over the ball), a man close in front of him (Voss catches Gallop running into a pack), or
## the tackler's line against the carrier's: the same way (Spargo on Hunter, from behind),
## across him (Cordy on McDonald, side-on) or into him (Voss meets a man head-on).
const REAL_TACKLES := {
	"still": {"m": 1.75, "s": 1.0},
	"pack": {"m": 1.8, "s": 0.5},
	"behind": {"m": 3.75, "s": 1.15},
	"side": {"m": 4.0, "s": 1.75},
	"head_on": {"m": 0.6, "s": 0.8},
}
## A ball knocked loose in a tackle stays in the tackled man's hands this long (s) after contact,
## then pops up out of the pile to about SPILL_UP (m): real tackle 4 (Fremantle #21, 2026 Grand
## Final), where it is still under him at +0.24 s, in the air above the pile at +0.40 s and
## still up, about head high, at +0.80 s (director 2026-12-05: "Fix all as real").
const SPILL_AFTER := 0.4
const SPILL_UP := 2.0
## A carrier slower than this (m/s) is nearly still (#21's man was bent over the ball).
const STILL_BELOW := 1.0
## A man this close (m) in front of the carrier is a pack he runs into (Gallop's was ~1.5 m).
const PACK_IN := 2.0
## Off the ground and still making up his mind about the next effort (s).
const EFFORT_FOR := 4.0

## Where each slot stands (attacking frame), as MatchDirector.SLOTS has them.
const BASE := {
	"R": Vector2(-2, 3), "C": Vector2(3, -5), "RR": Vector2(-6, 9), "RV": Vector2(-9, -9),
	"WL": Vector2(0, -40), "WR": Vector2(0, 40),
	"FB": Vector2(-68, 0), "HBL": Vector2(-40, -30), "HBR": Vector2(-40, 30),
	"BPL": Vector2(-62, -20), "BPR": Vector2(-62, 20), "CHB": Vector2(-44, 0),
	"FF": Vector2(66, 0), "HFL": Vector2(38, -30), "HFR": Vector2(38, 30),
	"FPL": Vector2(60, -20), "FPR": Vector2(60, 20), "CHF": Vector2(42, 0),
}
## The centre ball-up set-up (attacking frame), as MatchDirector.CENTRE has it: four a side in the
## square, the wings outside it, six in each arc. The ruckman stands as the laws place him: on his
## own side of the centre, outside the 3 m circle and inside the 10 m one; he runs in as the
## umpire throws it up. He stands RUCK_OUT from the centre (director 2026-12-05, "Yes, build that":
## 3.1 m out on opposite sides, for the ruck_win run-in).
const CENTRE := {
	"R": Vector2(-3.1, 0), "C": Vector2(-5, -5), "RR": Vector2(-5, 5), "RV": Vector2(-9, 0),
	"WL": Vector2(-1, -36), "WR": Vector2(-1, 36),
	"FB": Vector2(-72, 0), "BPL": Vector2(-68, -15), "BPR": Vector2(-68, 15),
	"CHB": Vector2(-47, 0), "HBL": Vector2(-51, -22), "HBR": Vector2(-51, 22),
	"FF": Vector2(70, 0), "FPL": Vector2(66, -15), "FPR": Vector2(66, 15),
	"CHF": Vector2(45, 0), "HFL": Vector2(49, -22), "HFR": Vector2(49, 22),
}
## Each slot's direct opponent at the bounce.
const OPPOSITE := {"FB": "FF", "BPL": "FPL", "BPR": "FPR", "CHB": "CHF", "HBL": "HFL",
		"HBR": "HFR", "FF": "FB", "FPL": "BPL", "FPR": "BPR", "CHF": "CHB", "HFL": "HBL",
		"HFR": "HBR", "C": "C", "RR": "RR", "RV": "RV", "WL": "WR", "WR": "WL", "R": "R"}
## The line each slot plays in.
const LINE := {"R": "RUCK", "C": "MID", "RR": "MID", "RV": "MID", "WL": "MID", "WR": "MID",
		"FB": "DEF", "HBL": "DEF", "HBR": "DEF", "BPL": "DEF", "BPR": "DEF", "CHB": "DEF",
		"FF": "FWD", "HFL": "FWD", "HFR": "FWD", "FPL": "FWD", "FPR": "FWD", "CHF": "FWD"}
const SLOT_ORDER := ["R", "C", "RR", "RV", "WL", "WR", "FB", "BPL", "BPR", "CHB", "HBL", "HBR",
		"FF", "FPL", "FPR", "CHF", "HFL", "HFR"]

var rng := RandomNumberGenerator.new()
## The ruck contest's clips, as MatchMotion.moves() reads them (name -> {fps, len, pts (ahead, right,
## yaw), tap}): both ruckmen run in on ruck_win at a centre bounce and the one beaten at the tap
## carries on into ruck_loss (director 2026-12-05). Their men run the clip's own ground path, so the
## picture and the engine are the same data. Empty (the private clips missing): they run in as before.
var moves := {}
var time := 0.0
## Every player on the ground; a player's id indexes this array.
var players: Array = []
## pos, h, mode (dead, up, flight, held, loose), holder, and a flight's from, to, t, dur, apex, h0,
## h1, kind (bounce, tap, kick, shot, handball), by, target, dist; a loose ball's vel.
var ball := {}
## Bumped every time the ball changes hands or is played: a player re-reads the play then.
var ball_seq := 0
## The log, written as it happens: {t, kind, side, id, pid, name, at, other, how}.
var events: Array = []
## What players did off the ball that the log doesn't carry (lead, block, decoy, drift, press,
## chase, walk, intercept): {t, kind, id, other}. For the tests and the film's captions.
var actions: Array = []
## Body contacts for the 3D's clips: {t, who, kind, at, other}.
var contacts: Array = []
var done := false
## How the passage ended: {kind: goal | behind | turnover | fault, side, how, t}.
var end := {}
## The side that won the first clean possession; the other side winning it is a turnover.
var side_ball := -1
## The carrier's plan: decide_at, after_mark, set_shot, run_until, run_dir, run_from, bounces.
var plan := {}
var holder_t0 := 0.0
## A stoppage waiting for the umpire: {at, up_at, centre}.
var stop := {}
## Per possession: the team-mate running to take the handball, and each forward's lead.
var support_id := -1
var leads := {}
## The opponent most likely to be kicked to, re-read each step while a side holds the ball.
var danger_id := -1
## The defenders closing on the man with the ball this step (FR-022), nearest first.
var pressers: Array = []


## A club's 18 on the ground, each with the slot he starts in: the selection the game makes
## (Ratings.select_side, Roles.mark_wings), rucks in the ruck, wings on the wings, the other
## midfielders at the bounce, backs and forwards in their lines; anyone left over fills a gap.
static func line_up(list_players: Array) -> Array:
	var ground: Array = Ratings.select_side(list_players)["ground"]
	Roles.mark_wings(ground)
	var want := {"RUCK": ["R"], "WING": ["WL", "WR"], "MID": ["C", "RR", "RV"],
		"DEF": ["FB", "CHB", "BPL", "BPR", "HBL", "HBR"], "FWD": ["FF", "CHF", "FPL", "FPR", "HFL", "HFR"]}
	var free := SLOT_ORDER.duplicate()
	var out: Array = []
	var left: Array = []
	for p in ground:
		var key := "WING" if str(p.get("line", "")) == "WING" else str(p.get("role", "MID"))
		var put := ""
		for slot in want.get(key, []):
			if free.has(slot):
				put = slot
				break
		if put == "":
			left.append(p)
			continue
		free.erase(put)
		out.append({"p": p, "slot": put})
	for p in left:
		out.append({"p": p, "slot": free.pop_front()})
	return out


## A passage between two sides, each 18 {"p": player dict, "slot": slot} in any order.
func setup(sides: Array, rng_seed: int) -> void:
	rng.seed = rng_seed
	players = []
	for side in range(2):
		for slot in SLOT_ORDER:
			for e in sides[side]:
				if str(e["slot"]) == slot:
					players.append(_player(e["p"], side, slot))
					break
	for p in players:
		p["man"] = -1
		var want := str(OPPOSITE.get(p["slot"], ""))
		for o in players:
			if int(o["side"]) != int(p["side"]) and str(o["slot"]) == want:
				p["man"] = int(o["id"])
	ball = {"pos": Vector2.ZERO, "h": 1.0, "mode": "dead", "holder": -1}
	stop = {"at": Vector2.ZERO, "up_at": 1.0, "centre": true}


func _player(p: Dictionary, side: int, slot: String) -> Dictionary:
	var src: Dictionary = p.get("attr", {})
	var a := {}
	for k in Attributes.KEYS:
		a[k] = float(src.get(k, 50.0))
	var top := 8.0 + 1.2 * clampf((a["speed"] - 50.0) / 40.0, -1.0, 1.0)
	if LINE[slot] == "RUCK":
		top *= 0.92
	var spot := to_world(side, CENTRE[slot])
	return {"id": players.size(), "side": side, "slot": slot, "line": LINE[slot],
		"pid": str(p.get("id", "")), "name": str(p.get("name", p.get("last", "Player"))),
		"src": p, "a": a, "top": top, "height": float(p.get("height_cm", 188.0)),
		"pos": spot, "vel": Vector2.ZERO, "face": to_world(side, Vector2.RIGHT),
		"want": spot, "pace": 0.0, "job": "", "down": 0.0, "tackled": false,
		"effort": "", "effort_until": 0.0, "seen": -1, "read_at": -1.0, "read_err": Vector2.ZERO,
		"try_at": 0.0, "tackle_at": 0.0}


## A side's attacking frame to the ground, and back: half a turn for side 1.
static func to_world(side: int, v: Vector2) -> Vector2:
	return v if side == 0 else -v


static func to_atk(side: int, w: Vector2) -> Vector2:
	return w if side == 0 else -w


## The goal a side attacks, on the ground.
static func goal_of(side: int) -> Vector2:
	return Vector2(GOAL_X if side == 0 else -GOAL_X, 0.0)


static func inside(p: Vector2, margin := 0.0) -> bool:
	var ax := HALF_LEN - margin
	var ay := HALF_WID - margin
	return (p.x * p.x) / (ax * ax) + (p.y * p.y) / (ay * ay) <= 1.0


static func clamp_in(p: Vector2, margin := 0.0) -> Vector2:
	if inside(p, margin):
		return p
	var ax := HALF_LEN - margin
	var ay := HALF_WID - margin
	var k := 1.0 / sqrt((p.x * p.x) / (ax * ax) + (p.y * p.y) / (ay * ay))
	return p * k


## The flight of a kick of `d` metres (s), and its peak (m): a punt hangs.
static func kick_dur(d: float) -> float:
	return 0.7 + 0.04 * d


static func hand_dur(d: float) -> float:
	return 0.3 + 0.03 * d


func holder() -> int:
	return int(ball["holder"]) if str(ball["mode"]) == "held" else -1


func up(p: Dictionary) -> bool:
	return float(p["down"]) <= 0.0


# ---------------------------------------------------------------------------
# The loop
# ---------------------------------------------------------------------------
func step() -> void:
	if done:
		return
	time += STEP
	for p in players:
		if p.has("carry"):
			_carry_step(p)
		if float(p["down"]) > 0.0:
			p["down"] = maxf(float(p["down"]) - STEP, 0.0)
			if float(p["down"]) <= 0.0 and bool(p["tackled"]):
				p["tackled"] = false
				Brains.get_up(self, p)
	_ball_step()
	# A man held in a tackle can do nothing with it until he is up.
	if not done and holder() >= 0 and up(players[holder()]):
		_carrier_step()
	if done:
		return
	Brains.prepare(self)
	for p in players:
		Brains.think(self, p)
	# His decision may call for one of the pack's starts or turns (BrainsMoves): it begins here and
	# _clip_step runs it.
	for p in players:
		BrainsMoves.begin(self, p)
	_move()
	if time >= LONGEST:
		_finish("fault", -1, "no score or turnover in %d s" % int(LONGEST))


## After the end: everyone eases up where he is (the film's tail).
func coast() -> void:
	time += STEP
	for p in players:
		p["want"] = p["pos"]
		p["pace"] = 0.0
		if p.has("carry"):
			_carry_step(p)
		p["down"] = maxf(float(p["down"]) - STEP, 0.0)
	_move()


## Runs to the end; returns the steps taken.
func run() -> int:
	var n := 0
	var most := int(LONGEST / STEP) + 10
	while not done and n < most:
		step()
		n += 1
	if not done:
		# A step that broke before its end-of-passage check: a fault, never a hang.
		_finish("fault", -1, "the step loop broke at %.1f s" % time)
	return n


func _move() -> void:
	var start: Array = []
	for p in players:
		start.append(p["pos"])
	for p in players:
		if not up(p):
			p["vel"] = Vector2.ZERO
			p.erase("clip")
			continue
		if p.has("clip"):
			_clip_step(p)
			continue
		var pos: Vector2 = p["pos"]
		var to: Vector2 = clamp_in(p["want"], -3.0)
		var gap := to - pos
		var d := gap.length()
		var top := float(p["top"]) * clampf(float(p["pace"]), 0.0, 1.0)
		# Slows into his spot rather than overrunning it.
		top = minf(top, sqrt(2.0 * BRAKE * maxf(d - 0.2, 0.0)))
		var want_v := gap / d * top if d > 0.05 else Vector2.ZERO
		# A man standing in his path holds him up (a block is one).
		for o in players:
			if int(o["side"]) == int(p["side"]) or o == p:
				continue
			var og: Vector2 = (o["pos"] as Vector2) - pos
			if og.length() < BODY + 0.35 and (o["vel"] as Vector2).length() < 1.5 \
					and want_v.length() > 0.1 and og.normalized().dot(want_v.normalized()) > 0.5:
				want_v *= 0.45
		var v: Vector2 = p["vel"]
		var dv := want_v - v
		var lim := (ACCEL if want_v.length() >= v.length() else BRAKE) * STEP
		if dv.length() > lim:
			dv = dv / dv.length() * lim
		v += dv
		if v.length() > float(p["top"]):
			v = v.normalized() * float(p["top"])
		p["vel"] = v
		p["pos"] = clamp_in(pos + v * STEP, -3.0)
		if v.length() > 0.5:
			p["face"] = v.normalized()
	# Bodies apart (a man on the ground doesn't move; the other steps round him).
	for i in range(players.size()):
		var a: Dictionary = players[i]
		for j in range(i + 1, players.size()):
			var b: Dictionary = players[j]
			var g: Vector2 = (b["pos"] as Vector2) - (a["pos"] as Vector2)
			var d := g.length()
			if d >= BODY:
				continue
			var n := g / d if d > 0.001 else Vector2.RIGHT
			var push := BODY - d
			if not up(a):
				b["pos"] = (b["pos"] as Vector2) + n * push
			elif not up(b):
				a["pos"] = (a["pos"] as Vector2) - n * push
			else:
				a["pos"] = (a["pos"] as Vector2) - n * push * 0.5
				b["pos"] = (b["pos"] as Vector2) + n * push * 0.5
	# A bump never carries a man faster than he can run: what's left over waits for the next step.
	for i in range(players.size()):
		var p: Dictionary = players[i]
		var moved: Vector2 = (p["pos"] as Vector2) - (start[i] as Vector2)
		var most := float(p["top"]) * STEP
		if moved.length() > most:
			p["pos"] = (start[i] as Vector2) + moved.normalized() * most


# ---------------------------------------------------------------------------
# The ball
# ---------------------------------------------------------------------------
func _ball_step() -> void:
	match str(ball["mode"]):
		"dead":
			var h := holder_of_dead()
			if h >= 0:
				ball["pos"] = (players[h]["pos"] as Vector2)
			if not stop.is_empty() and time >= float(stop["up_at"]):
				_throw_up()
		"up":
			var u0 := float(ball["t"]) / float(ball["dur"])
			_fly()
			var u := float(ball["t"]) / float(ball["dur"])
			if u > 0.5 and float(ball["h"]) <= TAP_H:
				_at_tap_height(maxf(u0, 0.5), u)
				_hitout()
		"flight":
			var was: Vector2 = ball["pos"]
			_fly()
			if _crossed(was, ball["pos"]):
				return
			if float(ball["t"]) >= float(ball["dur"]) - 0.001:
				_arrive()
		"held":
			var c: Dictionary = players[int(ball["holder"])]
			ball["pos"] = (c["pos"] as Vector2) + (c["face"] as Vector2) * 0.3
			ball["h"] = 1.0
			if ball.has("spill_at") and time >= float(ball["spill_at"]) - 0.001:
				_pop(c)
				return
			# Held in a tackle that ends in a ball-up: it is dead where he comes to rest.
			if not stop.is_empty() and not c.has("carry"):
				ball = {"mode": "dead", "pos": c["pos"], "h": 1.0, "holder": -1}
				ball_seq += 1
				stop["at"] = c["pos"]
		"loose":
			var was: Vector2 = ball["pos"]
			var v: Vector2 = ball["vel"]
			ball["pos"] = was + v * STEP
			var sp := maxf(v.length() - 3.0 * STEP, 0.0)
			ball["vel"] = v.normalized() * sp if sp > 0.0 else Vector2.ZERO
			ball["h"] = 0.15
			if _crossed(was, ball["pos"]):
				return
			if not inside(ball["pos"]):
				_throw_in(ball["pos"])
				return
			_gather_step()


## The man standing over a dead ball (a mark or a free being taken), or -1.
func holder_of_dead() -> int:
	return int(ball.get("marker", -1))


func _fly() -> void:
	ball["t"] = minf(float(ball["t"]) + STEP, float(ball["dur"]))
	var u := float(ball["t"]) / float(ball["dur"])
	ball["pos"] = (ball["from"] as Vector2).lerp(ball["to"], u)
	ball["h"] = lerpf(float(ball["h0"]), float(ball["h1"]), u) + 4.0 * float(ball["apex"]) * u * (1.0 - u)


func _launch(kind: String, by: int, from: Vector2, to: Vector2, dur: float, apex: float,
		h0: float, h1: float, target := -1) -> void:
	ball = {"mode": "flight", "pos": from, "h": h0, "holder": -1, "from": from, "to": to,
		"t": 0.0, "dur": dur, "apex": apex, "h0": h0, "h1": h1, "kind": kind, "by": by,
		"target": target, "dist": from.distance_to(to)}
	ball_seq += 1


## The ball coming down from a ball-up, put back to the moment in this step it fell to TAP_H
## (between flight fractions `lo` and `hi`), so the tap is at that height whatever the step.
func _at_tap_height(lo: float, hi: float) -> void:
	for k in range(20):
		var mid := (lo + hi) * 0.5
		var h := lerpf(float(ball["h0"]), float(ball["h1"]), mid) + 4.0 * float(ball["apex"]) * mid * (1.0 - mid)
		if h > TAP_H:
			lo = mid
		else:
			hi = mid
	ball["t"] = hi * float(ball["dur"])
	ball["pos"] = (ball["from"] as Vector2).lerp(ball["to"], hi)
	ball["h"] = TAP_H


## The umpire's ball-up: from his hand at THROW_H, straight over his head UP_BACK from the spot,
## up to UP_H and forward onto the spot, where the rucks meet it coming down.
## Thrown at v = sqrt(2 g (UP_H - THROW_H)) (8.6 m/s), it lands t = (v + sqrt(v v + 2 g THROW_H)) / g
## later (2.0 s); _launch's apex is the kicks' g t t / 8.
func _throw_up() -> void:
	var at: Vector2 = stop["at"]
	var drift := Vector2(rng.randfn(0.0, 0.5), rng.randfn(0.0, 0.5))
	var v := sqrt(2.0 * GRAVITY * (UP_H - THROW_H))
	var dur := (v + sqrt(v * v + 2.0 * GRAVITY * THROW_H)) / GRAVITY
	_launch("bounce", -1, at + Vector2(0.0, UP_BACK), at + drift, dur, GRAVITY * dur * dur / 8.0, THROW_H, 0.0)
	ball["mode"] = "up"
	ball["centre"] = bool(stop["centre"])
	if bool(stop["centre"]):
		_ruck_run_in()
	_event("bounce" if bool(stop["centre"]) else "ballup", -1, at)
	stop = {}


func _hitout() -> void:
	var at: Vector2 = ball["pos"]
	var best := [-1, -1]
	var best_s := [-INF, -INF]
	for p in players:
		if not up(p):
			continue
		var d := (p["pos"] as Vector2).distance_to(at)
		if d > 2.2:
			continue
		var a: Dictionary = p["a"]
		var s: float = a["ruck"] * 0.55 + (float(p["height"]) - 190.0) + a["strength"] * 0.2 \
				- 6.0 * d + rng.randfn(0.0, 14.0)
		var side := int(p["side"])
		if s > best_s[side]:
			best_s[side] = s
			best[side] = int(p["id"])
	var win := -1
	if best[0] >= 0 or best[1] >= 0:
		win = best[0] if best_s[0] >= best_s[1] else best[1]
	if win < 0:
		_loose(at, Vector2.ZERO)
		return
	var r: Dictionary = players[win]
	var aim := Brains.tap_aim(self, r, at)
	# Beaten at the tap: a ruckman still on ruck_win carries on into ruck_loss (the swat; the two
	# clips are the same frames up to the tap).
	for p in players:
		if int(p["id"]) != win and p.has("clip") and str(p["clip"]["name"]) == RUCK_WIN \
				and moves.has(RUCK_LOSS):
			p["clip"]["name"] = RUCK_LOSS
	_event("hitout", win, at)
	_launch("tap", win, at, aim, 0.45, 0.4, TAP_H, 1.0)


## The ruck contest's clips (moves).
const RUCK_WIN := "ruck_win"
const RUCK_LOSS := "ruck_loss"
## Metres from the throw-up's spot within which a ruckman runs in on ruck_win.
const RUCK_RUN_IN := 10.0


## At a centre bounce, each ruckman sets off on ruck_win at the spot the ball will come down to
## TAP_H, timed so the clip's tap (the tapping palm at its highest) comes on the step the engine
## takes the hit-out: the ball's flight is stepped ahead exactly as _ball_step will step it.
func _ruck_run_in() -> void:
	if not moves.has(RUCK_WIN):
		return
	var tap := float((moves[RUCK_WIN] as Dictionary).get("tap", -1.0))
	if tap < 0.0:
		return
	var dur := float(ball["dur"])
	var u0 := 0.0
	var k := 0
	var hi := -1.0
	while k < 100:
		k += 1
		var u := minf(k * STEP, dur) / dur
		var h := lerpf(float(ball["h0"]), float(ball["h1"]), u) + 4.0 * float(ball["apex"]) * u * (1.0 - u)
		if u > 0.5 and h <= TAP_H:
			var lo := maxf(u0, 0.5)
			hi = u
			for n in range(20):
				var mid := (lo + hi) * 0.5
				var hm := lerpf(float(ball["h0"]), float(ball["h1"]), mid) + 4.0 * float(ball["apex"]) * mid * (1.0 - mid)
				if hm > TAP_H:
					lo = mid
				else:
					hi = mid
			break
		u0 = u
	if hi < 0.0:
		return
	var spot: Vector2 = (ball["from"] as Vector2).lerp(ball["to"], hi)
	var t0 := time + k * STEP - tap
	for p in players:
		var to := spot - (p["pos"] as Vector2)
		if str(p["slot"]) != "R" or not up(p) or to.length() > RUCK_RUN_IN:
			continue
		var h := to.normalized() if to.length() > 0.01 else to_world(int(p["side"]), Vector2.RIGHT)
		p["clip"] = {"name": RUCK_WIN, "t0": t0, "c": 0.0, "h": h}


## A man on a clip (the ruck contest): he waits on his mark until it starts, then runs its own ground
## path from where he is (what the bodies-apart pass moved him by stays with him); at its end he is
## off it and his brain has him again.
func _clip_step(p: Dictionary) -> void:
	var m: Dictionary = p["clip"]
	var name := str(m["name"])
	var mv: Dictionary = moves[name]
	# A turn plays sped up or slowed to his pace (BrainsMoves, "Same steps, quicker"); the ruck
	# contest's clips have no rate and play as filmed.
	var c1 := clampf((time - float(m["t0"])) * float(m.get("rate", 1.0)), 0.0, float(mv["len"]))
	var h: Vector2 = m["h"]
	var moved := clip_off(name, h, c1) - clip_off(name, h, float(m["c"]))
	m["c"] = c1
	p["pos"] = clamp_in((p["pos"] as Vector2) + moved, -3.0)
	p["vel"] = moved / STEP
	# He faces where the clip's body faces: its start heading turned by the clip's own yaw, as the
	# oval draws him (Oval3DAnim: atan2(h.x, h.y) + yaw), so a 90 turn leaves him facing his new run.
	var yaw := atan2(h.x, h.y) + clip_yaw(name, c1)
	p["face"] = Vector2(sin(yaw), cos(yaw))
	if c1 >= float(mv["len"]):
		p.erase("clip")


## Clip `name`'s yaw (rad, to his left) at clip second c, from where it began (between frames).
func clip_yaw(name: String, c: float) -> float:
	var mv: Dictionary = moves[name]
	var pts: PackedVector3Array = mv["pts"]
	var f := clampf(c, 0.0, float(mv["len"])) * float(mv["fps"])
	var k := mini(int(f), pts.size() - 2)
	return lerpf(pts[k].z, pts[k + 1].z, f - k)


## Where clip `name` has taken a man facing `h` by clip second c, from where it began (its path's
## ahead and right, between frames; MatchMotion.move_off).
func clip_off(name: String, h: Vector2, c: float) -> Vector2:
	var mv: Dictionary = moves[name]
	var pts: PackedVector3Array = mv["pts"]
	var f := clampf(c, 0.0, float(mv["len"])) * float(mv["fps"])
	var k := mini(int(f), pts.size() - 2)
	var q := pts[k].lerp(pts[k + 1], f - k)
	return h * q.x + Vector2(-h.y, h.x) * q.y


func _arrive() -> void:
	var kind := str(ball["kind"])
	var at: Vector2 = ball["to"]
	if not inside(at):
		# Out on the full: a free to the other side where it crossed. A tap or knock goes to a
		# throw-in.
		if kind == "kick" or kind == "shot":
			_free_out_on_full(int(ball["by"]), at)
		else:
			_throw_in(at)
		return
	var near: Array = []
	for p in players:
		if up(p) and (p["pos"] as Vector2).distance_to(at) <= REACH:
			near.append(p)
	if near.is_empty():
		var dir: Vector2 = ((ball["to"] as Vector2) - (ball["from"] as Vector2)).normalized()
		var on := 4.0 if kind == "kick" or kind == "shot" else 1.5
		_loose(at, dir * on + Vector2(rng.randfn(0.0, 1.0), rng.randfn(0.0, 1.0)))
		return
	if kind == "tap" or kind == "handball" or kind == "spill":
		_catch_short(near, at)
		return
	_contest(near, at)


## A handball or a tap: the nearest takes it, or it spills.
func _catch_short(near: Array, at: Vector2) -> void:
	near.sort_custom(func(a, b): return (a["pos"] as Vector2).distance_to(at) < (b["pos"] as Vector2).distance_to(at))
	var p: Dictionary = near[0]
	var skill := float(p["a"]["handballing"]) if str(ball["kind"]) == "handball" else float(p["a"]["contested_ball"])
	var pressed := _opp_within(p, 1.5)
	var chance := 0.80 + 0.17 * skill / 100.0 - (0.15 if pressed else 0.0)
	if rng.randf() < chance:
		_take(p, "handball_receive" if str(ball["kind"]) == "handball" else "gather")
	else:
		_loose(at, Vector2(rng.randfn(0.0, 2.0), rng.randfn(0.0, 2.0)))


## A kick comes down among players: marked, spoiled or spilled, from where they are and what
## they can do (FR-030).
func _contest(near: Array, at: Vector2) -> void:
	var markable := float(ball["dist"]) >= MARK_MIN
	var sides := {}
	for p in near:
		sides[int(p["side"])] = true
	if sides.size() == 1:
		near.sort_custom(func(a, b): return (a["pos"] as Vector2).distance_to(at) < (b["pos"] as Vector2).distance_to(at))
		var p: Dictionary = near[0]
		var chance := 0.72 + 0.25 * float(p["a"]["marking"]) / 100.0
		if rng.randf() < chance:
			_take(p, "mark" if markable else "gather")
		else:
			_loose(at, Vector2(rng.randfn(0.0, 1.5), rng.randfn(0.0, 1.5)))
		return
	var best: Dictionary = {}
	var best_s := -INF
	var second_s := -INF
	for p in near:
		var a: Dictionary = p["a"]
		var s: float = a["contested_marking"] * 0.5 + (float(p["height"]) - 188.0) * 0.8 \
				+ a["strength"] * 0.15 - 8.0 * (p["pos"] as Vector2).distance_to(at) + rng.randfn(0.0, 12.0)
		if s > best_s:
			second_s = best_s
			best_s = s
			best = p
		elif s > second_s:
			second_s = s
	var margin := best_s - second_s
	if margin >= 6.0 and rng.randf() < 0.55 + 0.35 * float(best["a"]["contested_marking"]) / 100.0:
		_take(best, "mark" if markable else "gather")
		return
	# Not held: a defender punches it clear, else it spills off the pack.
	var dir := Vector2(rng.randfn(0.0, 1.0), rng.randfn(0.0, 1.0)).normalized()
	var spoil := false
	if int(best["side"]) != int(players[int(ball["by"])]["side"]):
		spoil = true
		dir = (to_world(int(best["side"]), Vector2.RIGHT) + dir * 0.8).normalized()
		_event("spoil", int(best["id"]), at)
	_loose(at, dir * (6.0 if spoil else 2.5))


func _loose(at: Vector2, vel: Vector2) -> void:
	ball = {"mode": "loose", "pos": at, "h": 0.15, "holder": -1, "vel": vel}
	ball_seq += 1


func _gather_step() -> void:
	var at: Vector2 = ball["pos"]
	var near: Array = []
	for p in players:
		if up(p) and time >= float(p["try_at"]) and (p["pos"] as Vector2).distance_to(at) <= GATHER:
			near.append(p)
	if near.is_empty():
		return
	near.sort_custom(func(a, b): return (a["pos"] as Vector2).distance_to(at) < (b["pos"] as Vector2).distance_to(at))
	var p: Dictionary = near[0]
	p["try_at"] = time + 0.6
	var chance := 0.55 + 0.35 * float(p["a"]["contested_ball"]) / 100.0
	chance += -0.12 if _opp_within(p, 2.0) else 0.08
	if (p["vel"] as Vector2).length() > 6.0:
		chance -= 0.08
	_contact(int(p["id"]), "ground_ball", at)
	if rng.randf() < chance:
		_take(p, "gather")
	else:
		var v: Vector2 = ball["vel"]
		ball["vel"] = v * 0.3 + Vector2(rng.randfn(0.0, 1.0), rng.randfn(0.0, 1.0)).normalized() * rng.randf_range(1.5, 3.5)
		ball_seq += 1


func _opp_within(p: Dictionary, r: float) -> bool:
	for o in players:
		if int(o["side"]) != int(p["side"]) and up(o) and (o["pos"] as Vector2).distance_to(p["pos"]) <= r:
			return true
	return false


## He has it: a mark, a gather, a handball taken. A change of side is the turnover that ends the
## passage.
func _take(p: Dictionary, how: String) -> void:
	var id := int(p["id"])
	ball = {"mode": "held", "pos": p["pos"], "h": 1.0, "holder": id}
	ball_seq += 1
	holder_t0 = time
	_event(how, id, p["pos"])
	_contact(id, "mark" if how == "mark" else ("handball_receive" if how == "handball_receive" else "gather"), p["pos"])
	if side_ball < 0:
		side_ball = int(p["side"])
	elif int(p["side"]) != side_ball:
		_finish("turnover", int(p["side"]), how)
		return
	plan = {"after_mark": how == "mark", "decide_at": time + Brains.think_time(self, p, how)}
	if how == "mark":
		plan["mark_at"] = p["pos"]
	support_id = Brains.pick_support(self, p)
	leads = Brains.plan_leads(self, p)


# ---------------------------------------------------------------------------
# The man with the ball
# ---------------------------------------------------------------------------
func _carrier_step() -> void:
	var c: Dictionary = players[holder()]
	var protected := bool(plan.get("after_mark", false)) and not bool(plan.get("played_on", false))
	if not protected:
		for o in players:
			if int(o["side"]) == int(c["side"]) or not up(o) or time < float(o["tackle_at"]):
				continue
			if (o["pos"] as Vector2).distance_to(c["pos"]) <= TACKLE_AT:
				_tackle(o, c)
				if done or holder() != int(c["id"]):
					return
	if plan.has("run_until"):
		var run_from: Vector2 = plan["run_from"]
		if (c["pos"] as Vector2).distance_to(run_from) >= 14.0 and int(plan.get("bounces", 0)) < 2:
			# Fifteen metres: he bounces it and runs on.
			plan["bounces"] = int(plan.get("bounces", 0)) + 1
			plan["run_from"] = c["pos"]
			_contact(int(c["id"]), "bounce", c["pos"])
			_event("bounce_run", int(c["id"]), c["pos"])
	var pl := Brains.pressure_on(self, c)
	var forced := pl >= 0.8 and not protected
	if time < float(plan.get("decide_at", 0.0)) and not forced:
		return
	var choice := Brains.choose(self, c, pl if not protected else 0.0)
	_act(c, choice, pl if not protected else 0.0)


func _act(c: Dictionary, choice: Dictionary, pl: float) -> void:
	var kind := str(choice["kind"])
	var id := int(c["id"])
	if kind == "shot" and bool(plan.get("after_mark", false)) and not plan.has("set_shot"):
		# Back for the set shot: the routine, then the kick.
		plan["set_shot"] = true
		plan["decide_at"] = time + SET_SHOT
		plan["mark_at"] = c["pos"]
		return
	if kind == "run":
		plan.erase("after_mark")
		plan["played_on"] = true
		plan["run_until"] = time + 1.6
		plan["run_dir"] = choice["dir"]
		if not plan.has("run_from"):
			plan["run_from"] = c["pos"]
		plan["decide_at"] = time + 0.6
		return
	var from: Vector2 = c["pos"]
	var aim: Vector2 = choice["aim"]
	var target := int(choice.get("target", -1))
	if kind == "handball":
		var d := minf(from.distance_to(aim), 15.0)
		var sk := float(c["a"]["handballing"])
		var sigma := d * (0.04 + 0.08 * (1.0 - sk / 100.0) + 0.04 * pl)
		var to := from + (aim - from).normalized() * d + Vector2(rng.randfn(0.0, sigma), rng.randfn(0.0, sigma))
		_event("handball", id, from, target, str(choice.get("why", "")))
		_contact(id, "handball", from, target)
		_launch("handball", id, from, to, hand_dur(d), 0.8, 1.0, 1.2, target)
	else:
		var reach: float = MatchSim.kick_range(c["src"])
		var d := minf(from.distance_to(aim), reach)
		var sk := float(c["a"]["goalkicking"] if kind == "shot" else c["a"]["kicking"])
		var sigma := d * (0.025 + 0.10 * (1.0 - sk / 100.0) + 0.07 * pl)
		var dir := (aim - from).normalized()
		var to := from + dir * (d + rng.randfn(0.0, sigma * 0.7)) + dir.orthogonal() * rng.randfn(0.0, sigma)
		if kind == "shot":
			# A shot carries on past the goal line if it has the legs.
			var past := (to - from).length()
			to = from + (to - from) / past * maxf(past, minf(reach, from.distance_to(aim) + 8.0))
		var dur := kick_dur(d)
		_event(kind, id, from, target, str(choice.get("why", "")))
		_contact(id, "kick", from, target)
		_launch(kind, id, from, to, dur, 9.8 * dur * dur / 8.0, 1.0, 3.0 if kind == "shot" else 1.8, target)
		ball["by_side"] = int(c["side"])
	plan = {}


func _tackle(o: Dictionary, c: Dictionary) -> void:
	o["tackle_at"] = time + 0.8
	var a: Dictionary = o["a"]
	var chance: float = 0.50 + 0.30 * a["pressure"] / 100.0 + 0.10 * (a["strength"] - float(c["a"]["strength"])) / 100.0
	var at: Vector2 = c["pos"]
	if rng.randf() >= chance:
		# Broken: the tackler goes to ground, the man runs on.
		o["down"] = 0.5
		_event("broken_tackle", int(c["id"]), at, int(o["id"]))
		return
	var prior := time - holder_t0 >= PRIOR or bool(plan.get("played_on", false))
	_event("tackle", int(o["id"]), at, int(c["id"]), _real_tackle(o, c))
	_contact(int(o["id"]), "tackle", at, int(c["id"]))
	_carry(o, c)
	o["down"] = DOWN_TACKLER
	c["down"] = DOWN_TACKLED
	c["tackled"] = true
	var mate := Brains.nearest_mate(self, c, 6.0)
	var r := rng.randf()
	if prior:
		if r < 0.30 and mate >= 0:
			_handball_out(c, mate)
		else:
			# Holding the ball, paid to the tackler (FR-031).
			_event("free", int(o["id"]), at, int(c["id"]), "holding the ball")
			_take_free(o)
		return
	if r < 0.40 and mate >= 0:
		_handball_out(c, mate)
	elif r < 0.75:
		# Held to him as the two go on; the ball-up is where they come to rest (_ball_step).
		_ball_up(at)
		ball = {"mode": "held", "pos": at, "h": 1.0, "holder": int(c["id"])}
	else:
		# Knocked loose: still in his hands as they go on, then it pops up out of the pile
		# (real tackle 4, _pop).
		ball = {"mode": "held", "pos": at, "h": 1.0, "holder": int(c["id"]), "spill_at": time + SPILL_AFTER,
			"spill": (c["vel"] as Vector2) * 0.4 + Vector2(rng.randfn(0.0, 1.5), rng.randfn(0.0, 1.5))}


## Which of the five real tackles this one is like (REAL_TACKLES).
func _real_tackle(o: Dictionary, c: Dictionary) -> String:
	var cv: Vector2 = c["vel"]
	if cv.length() < STILL_BELOW:
		return "still"
	var ahead := cv.normalized()
	for p in players:
		if p == o or p == c:
			continue
		var g: Vector2 = (p["pos"] as Vector2) - (c["pos"] as Vector2)
		if g.length() <= PACK_IN and g.dot(ahead) > 0.0:
			return "pack"
	var ov: Vector2 = o["vel"]
	var line := ov.normalized() if ov.length() > 0.5 else ((c["pos"] as Vector2) - (o["pos"] as Vector2)).normalized()
	var cosa := line.dot(ahead)
	if cosa > 0.5:
		return "behind"
	if cosa < -0.5:
		return "head_on"
	return "side"


## The two men go on together as the real tackle did: its distance over its time, slowing
## evenly to a stop, the way the two of them were heading between them (their speeds added),
## or the tackler's way into him when that comes to nothing. Cut off when they are back up.
func _carry(o: Dictionary, c: Dictionary) -> void:
	var r: Dictionary = REAL_TACKLES[_real_tackle(o, c)]
	var way: Vector2 = (o["vel"] as Vector2) + (c["vel"] as Vector2)
	if way.length() < 0.5:
		way = (c["pos"] as Vector2) - (o["pos"] as Vector2)
	way = way.normalized() if way.length() > 0.001 else Vector2.ZERO
	for p in [o, c]:
		p["carry"] = {"from": p["pos"], "way": way, "m": float(r["m"]), "s": float(r["s"]),
			"t0": time, "until": time + minf(float(r["s"]), minf(DOWN_TACKLED, DOWN_TACKLER))}
		p["vel"] = Vector2.ZERO


## A man going on in a tackle (_carry): where he is at this step.
func _carry_step(p: Dictionary) -> void:
	var k: Dictionary = p["carry"]
	var tt := minf(time, float(k["until"])) - float(k["t0"])
	var u := clampf(tt / float(k["s"]), 0.0, 1.0)
	var to: Vector2 = (k["from"] as Vector2) + (k["way"] as Vector2) * float(k["m"]) * (1.0 - (1.0 - u) * (1.0 - u))
	p["pos"] = clamp_in(to, -3.0)
	if time >= float(k["until"]):
		p.erase("carry")


## The ball knocked out of a tackled man's hands pops up out of the pile, as in real tackle 4: from
## his hands (1 m) up to about SPILL_UP, landing where the tackle sent it (_tackle's "spill",
## metres a second, over the flight). Thrown up at v = sqrt(2 g (SPILL_UP - 1)) (4.4 m/s), it
## lands t = (v + sqrt(v v + 2 g (SPILL_UP - 0.15))) / g later (1.06 s).
func _pop(c: Dictionary) -> void:
	var from: Vector2 = ball["pos"]
	var v := sqrt(2.0 * GRAVITY * (SPILL_UP - 1.0))
	var dur := (v + sqrt(v * v + 2.0 * GRAVITY * (SPILL_UP - 0.15))) / GRAVITY
	var to := from + (ball["spill"] as Vector2) * dur
	_event("spill", int(c["id"]), from)
	_launch("spill", int(c["id"]), from, to, dur, GRAVITY * dur * dur / 8.0, 1.0, 0.15)


func _handball_out(c: Dictionary, mate: int) -> void:
	var from: Vector2 = c["pos"]
	var to: Vector2 = players[mate]["pos"]
	_event("handball", int(c["id"]), from, mate, "in the tackle")
	_contact(int(c["id"]), "handball", from, mate)
	_launch("handball", int(c["id"]), from, to, hand_dur(from.distance_to(to)), 0.6, 0.8, 1.2, mate)
	plan = {}


func _take_free(p: Dictionary) -> void:
	var id := int(p["id"])
	ball = {"mode": "held", "pos": p["pos"], "h": 1.0, "holder": id}
	ball_seq += 1
	if int(p["side"]) != side_ball:
		_finish("turnover", int(p["side"]), "free")


func _free_out_on_full(by: int, at: Vector2) -> void:
	var side := 1 - int(players[by]["side"])
	_event("free", -1, clamp_in(at, 1.0), by, "out on the full")
	if side != side_ball:
		_finish("turnover", side, "out on the full")
	else:
		_throw_in(at)


func _ball_up(at: Vector2) -> void:
	ball = {"mode": "dead", "pos": at, "h": 1.0, "holder": -1}
	ball_seq += 1
	stop = {"at": at, "up_at": time + 3.0, "centre": false}
	plan = {}


func _throw_in(at: Vector2) -> void:
	var spot := clamp_in(at, 5.0)
	_event("throw_in", -1, spot)
	ball = {"mode": "dead", "pos": spot, "h": 1.0, "holder": -1}
	ball_seq += 1
	stop = {"at": spot, "up_at": time + 4.0, "centre": false}
	plan = {}


## The ball crossed a goal line between `was` and `now`: a goal, a behind or out of bounds.
## Returns true when it did.
func _crossed(was: Vector2, now: Vector2) -> bool:
	for gx in [GOAL_X, -GOAL_X]:
		if signf(was.x - gx) == signf(now.x - gx) or absf(was.x) > absf(gx) + 0.01:
			continue
		var u: float = (gx - was.x) / (now.x - was.x)
		var y := lerpf(was.y, now.y, u)
		var scorer := 0 if gx > 0.0 else 1
		var kicked := str(ball["mode"]) == "flight" and str(ball.get("kind", "")) in ["kick", "shot"]
		var by := int(ball.get("by", -1))
		var own := by >= 0 and int(players[by]["side"]) != scorer
		var at := Vector2(gx, y)
		if absf(y) <= GOAL_HALF and kicked and not own:
			_event("goal", by, at)
			_finish("goal", scorer, str(ball["kind"]))
		elif absf(y) <= POST_HALF:
			_event("behind", by, at, -1, "rushed" if own else "")
			_finish("behind", scorer, str(ball.get("kind", "")))
		elif kicked:
			_free_out_on_full(by, at)
		else:
			_throw_in(at)
		return true
	return false


func _finish(kind: String, side: int, how: String) -> void:
	done = true
	end = {"kind": kind, "side": side, "how": how, "t": time}


func _event(kind: String, id: int, at: Vector2, other := -1, how := "") -> void:
	var e := {"t": time, "kind": kind, "id": id, "at": at, "other": other, "how": how,
		"side": -1, "pid": "", "name": ""}
	if id >= 0:
		var p: Dictionary = players[id]
		e["side"] = int(p["side"])
		e["pid"] = p["pid"]
		e["name"] = p["name"]
	events.append(e)


func _contact(who: int, kind: String, at: Vector2, other := -1) -> void:
	contacts.append({"t": time, "who": who, "kind": kind, "at": at, "other": other})


func act(kind: String, id: int, other := -1) -> void:
	actions.append({"t": time, "kind": kind, "id": id, "other": other})
