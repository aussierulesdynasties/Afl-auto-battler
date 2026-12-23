extends RefCounted
## A run-down tackle staged through the real match director and 3D view from hand-written events (he takes
## the ball in space, he is run down from behind, the ball is picked up), with no match played: it works while
## MatchSim.ENGINE_ON is off. The tackle's film (film_run_down.gd) and its tests (tests/test_run_down.gd) share it.
## Load it once the autoloads are up (it needs GameDB): never preload it in a --script file.

const FPS := 60.0
const DT := 1.0 / FPS
## The tackle's event in events, and the pick-up's.
const TACKLE := 2
const PICKUP := 3
## Metres the two of them go on from where he is caught, in the film.
const SLIDE := 6.0

var director: MatchDirector
var oval: Oval3D
var who := -1            # the tackler
var victim := -1         # the man run down
var side := 0            # the tackler's side
var _off := Vector2.ZERO
## From the contact on the take plays this many times as fast as it was filmed (1.0 as filmed, MatchDirector.TEMPO as fast
## as the match plays everything else), the two men down until they are up in it: longer than the match's own 1.5 s
## (MatchDirector.TAKE_UP, which 0.0 leaves as it is), and waits are not hurried: the one after the next mark would have
## them get up twice as fast. To show the director the difference; no match plays so.
var pace_of_film := 0.0
var _up := 0.0
## Metres every other man is kept from the strip the two of them run, fall and get up on, 0.0 for as the match has them: it
## leaves the other 34 on the ground, and one of them ran into the carrier at 10 m/s just before he was caught.
var clear := 0.0
## The share of the way left to the strip's edge a man may still cover in a second: he slows up to it and goes round.
const CLEAR_SLOWS := 4.0
## The furthest up the ground they are when they get up, m.
var _ends_x := 0.0
var _others_at := {}


## The tackle: a man of `p_side` (0 home) runs the other side's man down after `run` metres
## up the ground. `spills` has the ball come loose and roll `rolls` metres on; without it the tackle is held and
## the umpire balls it up. In the film it is 7.5 m past the knock 1.3 s after it and still rolling at 4 m/s, the two men
## sliding to 5.6 m: so it stops about 9.5 m on, clear of them, with the default `rolls` and loose_s. `off` moves the tackler as the chase starts: metres behind the man he chases, metres to his side. `across`: metres
## across the ground the ball stops at (the tackle is at 3).
func stage(p_side := 0, spills := true, run := 14.0, rolls := 12.0, off := Vector2.ZERO, across := 1.0) -> void:
	side = p_side
	var res: Dictionary = MatchSim.new(Squad.new("SYD", GameDB.club_list("SYD"), true, "SYD"),
			Squad.new("PAD", GameDB.club_list("PAD"), false, "PAD"), 7).result()
	res.merge({"home": "SYD", "away": "PAD", "label": "Run-down", "weather": "perfect"}, true)
	var tackler := _mid(res, side, 0)
	var carrier := _mid(res, 1 - side, 0)
	var feeder := _mid(res, 1 - side, 1)
	var crumb := _mid(res, side, 1)
	var mate := _mid(res, side, 2)
	var on := -1.0 if side == 0 else 1.0      # the way the carrier's side kicks
	var from := -on * run * 0.5
	var fp := on * run * 0.5
	var caught := {"run_down": 3.0}           # and this far across it
	if spills:
		caught.merge({"loose_how": "tackle", "loose_to": fp + rolls * on,
				"loose_across": across, "loose_s": 1.8, "loose_touches": 0})
	var rest := float(caught.get("loose_to", fp))
	var after := [_event("kick", side, crumb, rest), _event("mark", side, mate, rest - on * 30.0)] if spills \
			else [_event("ballup", side, crumb, fp), _event("kick", side, crumb, fp)]
	director = MatchDirector.new()
	director.setup(res, [_event("kick", 1 - side, feeder, from - on * 25.0), _event("handball", 1 - side, carrier, from),
			_event("tackle", side, tackler, fp, caught)] + after)
	who = director._token_by_pid(str(tackler["id"]))
	victim = director._token_by_pid(str(carrier["id"]))
	_off = off
	_ends_x = MatchMotion.gx(fp) + on * SLIDE


## The 3D view of it, in `parent`.
func build(parent: Node) -> void:
	oval = Oval3D.new()
	parent.add_child(oval)
	oval.build(director, "SYD", "PAD")


## A start, stop or turn (MatchMotion's name for it) both men are drawn half way through until the take begins, "" for none.
## Only drawn: the match never has them in it, so the same take begins at the same moment.
var drawn_move := ""
## The men whose figures were in it when the take began.
var half_way := {}
var _drawn := {}
var _taken := false


## One picture frame, as PitchView plays it (waits go by PAUSE_PLAY times as fast).
func step(dt := DT) -> void:
	var h := dt * (MatchDirector.PAUSE_PLAY if director.pausing() and pace_of_film == 0.0 else 1.0)
	director.advance(h)
	if clear > 0.0 and oval != null and beat() >= TACKLE:
		_keep_clear(dt)
	if _off != Vector2.ZERO and beat() == TACKLE and phase() == "chase":
		var way := ((director._phases[director._pi]["to"] as Vector2) - at(victim)).normalized()
		director.tokens[who]["pos"] = at(victim) - way * _off.x + way.orthogonal() * _off.y
		_off = Vector2.ZERO
	if oval != null:
		if pace_of_film > 0.0:
			_at_pace_of_film()
		var put := _put_move()
		oval.sync(h)
		for i in put:
			(director.tokens[i] as Dictionary).erase("move")
			if take(i) == "":
				half_way[i] = str(oval.players[i]["anim"].current_animation) == drawn_move


func _keep_clear(dt: float) -> void:
	var strips := []
	for m in [who, victim]:
		var hips := bone(m, "pelvis")
		var to := maxf(hips.x, _ends_x) if _ends_x > 0.0 else minf(hips.x, _ends_x)
		strips.append([Vector2(hips.x, hips.z), Vector2(to, hips.z)])
	for i in director.tokens.size():
		if i == who or i == victim:
			continue
		var t: Dictionary = director.tokens[i]
		var p: Vector2 = t["pos"]
		for w in strips:
			var on := Geometry2D.get_closest_point_to_segment(p, w[0], w[1])
			var was: Vector2 = _others_at.get(i, p)
			var least := was.distance_to(Geometry2D.get_closest_point_to_segment(was, w[0], w[1])) - clear
			least = clear + (least * exp(-CLEAR_SLOWS * dt) if least > 0.0 else minf(least + CLEAR_SLOWS * dt, 0.0))
			if p.distance_to(on) < least:
				p = on + (p - on).normalized() * least
		t["pos"] = p
		_others_at[i] = p


func _put_move() -> Array:
	var put := []
	_taken = _taken or take(who) != "" or take(victim) != ""
	if drawn_move == "" or beat() < TACKLE - 1 or _taken:
		return put
	for i in [who, victim]:
		var t: Dictionary = director.tokens[i]
		if t.has("move"):
			continue
		if not _drawn.has(i):
			_drawn[i] = {"name": drawn_move, "c": 0.4 * float((MatchMotion.moves()[drawn_move] as Dictionary)["len"]),
					"h": (t["vel"] as Vector2).normalized(), "rate": 1.0}
		t["move"] = _drawn[i]
		put.append(i)
	return put


func _at_pace_of_film() -> void:
	var pr: Dictionary = oval.anim._in[victim]
	if not pr.has("film"):
		return
	if _up == 0.0:
		_up = float(pr["up"])
		pr["up"] = float(pr["cs"]) + Oval3DAnim.UP_IN * pace_of_film
	var c := float(pr["c"])
	if c >= float(pr["cs"]):
		# The take's rate is what is left to "up" over UP_IN: kept that far ahead of him, it holds this pace to the end.
		pr["cs"] = c
		pr["up"] = c + (Oval3DAnim.UP_IN * pace_of_film if c < _up else 0.0)
	for i in [who, victim]:
		if director.tokens[i].has("tackle_t") and c >= float(pr["cs"]):
			director.tokens[i]["tackle_t"] = director.time - (0.0 if c < _up else MatchDirector.TAKE_UP)


## The event on now (its place in events) and the phase of it ("chase", "down"...).
func beat() -> int:
	return int(director._beat.get("k", -1))


func phase() -> String:
	return str((director._phases[director._pi] as Dictionary).get("t", "")) if director._pi < director._phases.size() else ""


func at(i: int) -> Vector2:
	return director.tokens[i]["pos"]


func pace(i: int) -> Vector2:
	return (director.tokens[i]["vel"] as Vector2) * MatchDirector.TEMPO


## Bone `b` of man i's drawn figure, in the world.
func bone(i: int, b: String) -> Vector3:
	var skel: Skeleton3D = oval.players[i]["skel"]
	return skel.global_transform * skel.get_bone_global_pose(skel.find_bone(b)).origin


## The take man i is in ("" for none) and its clip second.
func take(i: int) -> String:
	return str((oval.anim._in[i] as Dictionary).get("name", ""))


func take_t(i: int) -> float:
	return float((oval.anim._in[i] as Dictionary).get("c", -1.0))


func _mid(res: Dictionary, s: int, n: int) -> Dictionary:
	var mids := ((res["roster"] as Array)[s] as Array).slice(0, 18).filter(func(m): return str(m["role"]) == "MID")
	return mids[n]


func _event(kind: String, s: int, m: Dictionary, fp: float, more := {}) -> Dictionary:
	var e := {"kind": kind, "side": s, "num": int(m["num"]), "player_id": str(m["id"]), "fp": fp,
			"q": 1, "minute": 1, "text": ""}
	e.merge(more)
	return e
