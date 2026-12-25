extends RefCounted
## One kick at a time staged through the real match director and 3D view from hand-written events, with no match played:
## it works while MatchSim.ENGINE_ON is off. The film of the ball's flight, bounce and roll (film_ball_flight.gd) and its
## tests (tests/run_ball_flight_tests.gd) share it.
## Load it once the autoloads are up (it needs GameDB): never preload it in a --script file.

const FPS := 60.0
const DT := 1.0 / FPS
## The kicker (A) has the ball at `from` and it goes to `to`, side 0 attacking +x. `next` is the event after his kick, `by`
## the man it is of: R his own, F the other side's. `men` are put where they stand as he takes it, M men who make a pack
## (theirs) and N (ours). `clear`: how far (m) everybody else is kept from the ball's way, so that nobody with no part in
## the kick runs over it. `under`: who else runs in to where it comes down. `leg`: the longest kick in the side's midfield, or the shortest.
const KICKS := {
	"lead": {"from": Vector2(-22, 6), "to": Vector2(10, 0), "next": "mark", "by": "R", "men": {"R": Vector2(28, -6), "F": Vector2(33, -7)}},
	"bullet": {"from": Vector2(-22, 6), "to": Vector2(18, 0), "next": "mark", "by": "R", "men": {"R": Vector2(27, -4), "F": Vector2(32, -5)}},
	"over": {"from": Vector2(-22, 6), "to": Vector2(8, 2), "next": "mark", "by": "R", "men": {"R": Vector2(12, 1.5), "F": Vector2(-15, 5)}},
	"pack": {"from": Vector2(-8, 4), "to": Vector2(38, 0), "next": "inside50", "by": "R", "leg": "long",
			"men": {"R": Vector2(41, 3), "F": Vector2(43, -2.5), "M": Vector2(34.5, 4), "N": Vector2(34, -4)}, "under": "FMN"},
	"drive": {"from": Vector2(-3, 4), "to": Vector2(38, 0), "next": "inside50", "by": "F", "leg": "long",
			"men": {"R": Vector2(43, 4), "F": Vector2(41, -2), "M": Vector2(36, 3), "N": Vector2(37, -4)}},
	"scrub": {"from": Vector2(-22, 6), "to": Vector2(2, 0), "next": "kick", "by": "F", "men": {"F": Vector2(16, -7), "T": Vector2(-24, 7.5)}},
	"rolls": {"from": Vector2(-22, -24), "to": Vector2(8, -28), "next": "kick", "by": "F", "clear": 20.0, "men": {"F": Vector2(52, 8), "T": Vector2(-24, -22.5)}},
	"missed": {"from": Vector2(-22, 6), "to": Vector2(28.3, -4), "next": "kick", "by": "F", "clear": 14.0, "men": {"F": Vector2(-50, -42)}},
	"behind": {"from": Vector2(39, 10), "to": Vector2(82.5, 5), "next": "behind", "by": "A", "men": {}},
	"goal": {"from": Vector2(39, 12), "to": Vector2(82.5, 0), "next": "goal", "by": "A", "men": {}},
}

var director: MatchDirector
var oval: Oval3D
## Each man in it by his letter in KICKS, as his place in the director's men.
var men := {}
var kick := ""
var _put := false


func stage(which: String, side := 0) -> void:
	kick = which
	var it: Dictionary = KICKS[which]
	var res: Dictionary = MatchSim.new(Squad.new("SYD", GameDB.club_list("SYD"), true, "SYD"),
			Squad.new("PAD", GameDB.club_list("PAD"), false, "PAD"), 7).result()
	res.merge({"home": "SYD", "away": "PAD", "label": "Ball flight", "weather": "perfect"}, true)
	var ours := _line(res, side, "MID")
	var theirs := _line(res, 1 - side, "MID")
	ours.sort_custom(func(a, b): return _reach(a) > _reach(b))
	if str(it.get("leg", "long")) != "long":
		ours.reverse()
	var who := {"A": ours[0], "R": _line(res, side, "FWD")[0], "N": ours[1],
			"F": _line(res, 1 - side, "DEF")[0], "M": theirs[0], "T": theirs[1]}
	var way := 1.0 if side == 0 else -1.0
	var by: Dictionary = who[it["by"]]
	var his := side if str(it["by"]) != "F" else 1 - side
	var events := [_event("kick", side, who["A"], (it["from"] as Vector2).x * way)]
	match str(it["next"]):
		"inside50":
			events += [_event("inside50", side, who["A"], (it["to"] as Vector2).x * way),
					_event("mark" if his == side else "rebound", his, by, (it["to"] as Vector2).x * way)]
		"behind", "goal":
			events = [_event("kick", side, who["N"], 0.0), _event("mark", side, who["A"], (it["from"] as Vector2).x * way),
					_event(str(it["next"]), side, who["A"], 70.0 * way, {"set_shot": true})]
		_:
			events.append(_event(str(it["next"]), his, by, (it["to"] as Vector2).x * way))
	events.append(_event("kick", side, who["N"], 0.0))
	director = MatchDirector.new()
	director.setup(res, events)
	for k in who:
		men[k] = director._token_by_pid(str(who[k]["id"]))
	var at := shot_at()
	director._locs[at] = (it["from"] as Vector2) * way
	for k in range(at + 1, events.size() - 1):
		if not str(it["next"]) in ["goal", "behind"]:
			director._locs[k] = (it["to"] as Vector2) * way


## The event the kick is made from: his possession, or for a shot his mark.
func shot_at() -> int:
	return 1 if str(KICKS[kick]["next"]) in ["goal", "behind"] else 0


## The 3D view of it, in `parent`, at `ground` (VignetteGround's name for it; "" the game's own oval).
func build(parent: Node, ground := "") -> void:
	oval = Oval3D.new()
	oval.ground = ground
	parent.add_child(oval)
	oval.build(director, "SYD", "PAD")


## One picture frame, as PitchView plays it (waits go by PAUSE_PLAY times as fast).
func step(dt := DT) -> void:
	var h := dt * (MatchDirector.PAUSE_PLAY if director.pausing() else 1.0)
	director.advance(h)
	if not _put and beat() == shot_at() and int(director.ball["holder"]) == int(men["A"]):
		_put = true
		var way := 1.0 if int(director.tokens[men["A"]]["side"]) == 0 else -1.0
		for k: String in KICKS[kick]["men"]:
			var t: Dictionary = director.tokens[men[k]]
			t["pos"] = (KICKS[kick]["men"][k] as Vector2) * way
			t["vel"] = Vector2.ZERO
	if _put and KICKS[kick].has("clear"):
		_keep_clear(float(KICKS[kick]["clear"]))
	if _put and KICKS[kick].has("under") and (has_it() or str(director.ball["mode"]) == "flight"):
		_run_under(str(KICKS[kick]["under"]))
	if _put and (KICKS[kick]["men"] as Dictionary).has("T") and str(director.ball["mode"]) == "held":
		MatchMotion.set_goal(director.tokens[men["T"]], at(men["A"]), 1.0, true)
		director._busy[int(men["T"])] = true
	if oval != null:
		oval.sync(h)


## Brings each of `who` in under the ball while it is up, to be a stride off it as it comes down, round the man it is for.
func _run_under(who: String) -> void:
	var way := 1.0 if int(director.tokens[men["A"]]["side"]) == 0 else -1.0
	for i in who.length():
		var t: Dictionary = director.tokens[men[who[i]]]
		var spot := (KICKS[kick]["to"] as Vector2) * way + Vector2.from_angle(TAU * i / who.length()) * 1.1
		var left := 3.0 if has_it() else maxf(float(director.ball["dur"]) - float(director.ball["t"]), 0.1)
		MatchMotion.set_goal(t, spot, clampf((t["pos"] as Vector2).distance_to(spot) / left / float(t["top"]), 0.05, 1.0), true)
		director._busy[int(t["id"])] = true


## Sends everybody with no part in it to a spot `off` m from the ball's way, or leaves him where he was going.
func _keep_clear(off: float) -> void:
	var way := 1.0 if int(director.tokens[men["A"]]["side"]) == 0 else -1.0
	var a := (KICKS[kick]["from"] as Vector2) * way
	var b := a + ((KICKS[kick]["to"] as Vector2) * way - a) * 1.5
	var part := [int(men["A"])]
	for k: String in KICKS[kick]["men"]:
		part.append(int(men[k]))
	for t: Dictionary in director.tokens:
		if int(t["id"]) in part:
			continue
		var spot: Vector2 = t["pending"]
		var on := Geometry2D.get_closest_point_to_segment(spot, a, b)
		if spot.distance_to(on) < off:
			spot = on + (Vector2(0.1, 0.1) + (t["pos"] as Vector2) - on).normalized() * off
			director._busy[int(t["id"])] = true
			MatchMotion.set_goal(t, MatchMotion.clamp_to_oval(spot, 2.0), 0.6, true)


## The event on now (its place in events) and the phase of it.
func beat() -> int:
	return int(director._beat.get("k", -1))


func phase() -> String:
	return str((director._phases[director._pi] as Dictionary).get("t", "")) if director._pi < director._phases.size() else ""


## True from when he has it until he kicks it.
func has_it() -> bool:
	return _put and str(director.ball["mode"]) == "held" and int(director.ball["holder"]) == int(men["A"])


func at(i: int) -> Vector2:
	return director.tokens[i]["pos"]


func _reach(m: Dictionary) -> float:
	return MatchSim.kick_range(GameDB.player_by_id(str(m["id"])))


func _line(res: Dictionary, s: int, line: String) -> Array:
	return ((res["roster"] as Array)[s] as Array).slice(0, 18).filter(func(m): return str(m["role"]) == line)


func _event(kind: String, s: int, m: Dictionary, x: float, more := {}) -> Dictionary:
	var e := {"kind": kind, "side": s, "num": int(m["num"]), "player_id": str(m["id"]), "fp": x,
			"q": 1, "minute": 1, "text": ""}
	e.merge(more)
	return e
