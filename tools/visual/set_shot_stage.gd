extends RefCounted
## A set shot staged through the real match view from hand-written events (a kick, the inside 50, the mark and
## the goal), with no match played: it works while MatchSim.ENGINE_ON is off. The snap's film
## (film_set_shot_snap.gd) and its tests (tests/test_set_shot_snap.gd) share it.
## Load it once the autoloads are up (it needs GameDB): never preload it in a --script file.

const FPS := 30.0
const DT := 1.0 / FPS
## The mark's event in events, and the shot's.
const MARK := 2
const SHOT := 3

var director: MatchDirector
var oval: Oval3D
var shooter: Dictionary = {}
var who := -1
var side := 0
## The kicking foot to give the shooter, "R" or "L" (set before stage; "" leaves his own). give_back undoes it.
var foot := ""
var _had = null


## The shot: `p_side` kicks it (0 home, attacking +x) from a mark in `band`, on the ground's `right` or left as
## he faces the goal. `marked` false gives him a free kick there instead. `spot` moves the mark: metres out from
## the goal line, metres across from the middle of the goals.
func stage(p_side := 0, right := false, band := "pocket", marked := true, spot := Vector2.INF) -> void:
	side = p_side
	var res: Dictionary = MatchSim.new(Squad.new("COL", GameDB.club_list("COL"), true, "COL"),
			Squad.new("RIC", GameDB.club_list("RIC"), false, "RIC"), 7).result()
	res.merge({"home": "COL", "away": "RIC", "label": "Set shot", "weather": "perfect"}, true)
	var feeder: Dictionary = {}
	shooter = {}
	for m in ((res["roster"] as Array)[side] as Array).slice(0, 18):
		if str(m["role"]) == "FWD" and shooter.is_empty():
			shooter = m
		elif str(m["role"]) == "MID":
			feeder = m
	if foot != "":
		var pl: Dictionary = GameDB.player_by_id(str(shooter["id"]))
		_had = pl.get("foot")
		pl["foot"] = foot
	var way := 1.0 if side == 0 else -1.0
	director = MatchDirector.new()
	director.setup(res, [_event("kick", feeder, 10.0 * way), _event("inside50", feeder, 30.0 * way),
			_event("mark" if marked else "free", shooter, 60.0 * way, {"band": band}),
			_event("goal", shooter, 70.0 * way, {"set_shot": true}), _event("kick", feeder, 0.0)])
	who = director._token_by_pid(str(shooter["id"]))
	# The entry comes down on the shot's side of the ground, and he has led for it.
	var out := (1.0 if right else -1.0) * way
	director._locs[1] = Vector2(MatchMotion.gx(60.0) * way, 14.0 * out)
	director.tokens[who]["pos"] = Vector2(MatchMotion.gx(60.0) * way, 20.0 * out)
	if spot != Vector2.INF:
		# The log's band would place it instead.
		(director.events[MARK] as Dictionary).erase("band")
		director._locs[MARK] = Vector2((MatchMotion.GOAL_X - spot.x) * way, spot.y * out)


## Puts his own kicking foot back on his record.
func give_back() -> void:
	var pl: Dictionary = GameDB.player_by_id(str(shooter["id"]))
	if foot == "":
		return
	if _had == null:
		pl.erase("foot")
	else:
		pl["foot"] = _had


## The 3D view of it, in `parent`.
func build(parent: Node) -> void:
	oval = Oval3D.new()
	parent.add_child(oval)
	oval.build(director, "COL", "RIC")


## One picture frame, as PitchView plays it (waits go by PAUSE_PLAY times as fast).
func step() -> void:
	var h := DT * (MatchDirector.PAUSE_PLAY if director.pausing() else 1.0)
	director.advance(h)
	if oval != null:
		oval.sync(h)


## The beat on now ("mark", "goal"...) and its phase ("hold", "flight"...).
func beat() -> String:
	return str(director._beat.get("kind", ""))


func phase() -> Dictionary:
	return director._phases[director._pi] if director._pi < director._phases.size() else {}


## Bone `b` of the shooter's drawn figure, in the world.
func bone(b: String) -> Vector3:
	var skel: Skeleton3D = oval.players[who]["skel"]
	return skel.global_transform * skel.get_bone_global_pose(skel.find_bone(b)).origin


## The way he is drawn facing (radians), the clip he is in ("" for his run or stand) and its clip seconds.
func yaw() -> float:
	return (oval.players[who]["node"] as Node3D).rotation.y


func clip() -> String:
	return str((oval.anim._once[who] as Dictionary).get("anim", ""))


func clip_t() -> float:
	return float((oval.anim._once[who] as Dictionary).get("t", -1.0))


func _event(kind: String, m: Dictionary, fp: float, more := {}) -> Dictionary:
	var e := {"kind": kind, "side": side, "num": int(m["num"]), "player_id": str(m["id"]), "fp": fp,
			"q": 1, "minute": 1, "text": ""}
	e.merge(more)
	return e
