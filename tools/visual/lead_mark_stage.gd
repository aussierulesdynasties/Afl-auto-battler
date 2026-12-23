extends RefCounted
## A short passage written by hand for the key forward's mark on the lead (Oval3DAnim.LEAD_CLIP), while no
## match is played (row 233): a man up the ground kicks to a key forward leading at him, who marks it over
## his head on the run and kicks on. The match's own director stages it. Used by film_lead_mark.gd and
## tests/run_lead_mark_tests.gd.

const HOME := "FRE"
const AWAY := "COL"
## The man who marks it, by his surname: the man in the footage.
const MARKER := "Treacy"
## Where it comes down and where it is kicked from (x up the ground, y across): a lead up at the ball from
## the goal square, met 48 m out.
const LAND := Vector2(32.0, 6.0)
const FROM := Vector2(-14.0, 2.0)
## His lead: how far off the ball's line he runs onto it (deg, positive: from his left), from how far (m), and the
## pace (m/s) he is already going at as the kicker gets the ball.
const LEAD := 0.0
const LEAD_FROM := 26.0
const LEAD_RUN := 6.0

var d                        # MatchDirector
var oval                     # Oval3D, null when only the director is wanted
var ids: Array = []          # tokens: kicker, marker, the next man
var land := LAND             # where it comes down
var from := FROM             # where it is kicked from
var lead := LEAD             # deg: the line he runs onto the ball on
var lead_from := LEAD_FROM   # m: from how far
var lead_run := LEAD_RUN     # m/s: how fast he is going as the kicker gets it
var _placed := false


## `who` marks it (a surname of the home side's). `ground` "" stages it with no 3D view, "plain" in the stands
## every ground without a model has (quick to build). `dist` m is how long the kick is. `at` is where it comes down.
func _init(root: Node, who := MARKER, ground := "", dist := FROM.distance_to(LAND), at := LAND) -> void:
	var D = load("res://scripts/ui/match/MatchDirector.gd")
	var gdb = root.get_node("GameDB")
	var Squad_ = load("res://scripts/sim/Squad.gd")
	var res: Dictionary = load("res://scripts/sim/MatchSim.gd").new(Squad_.new(HOME, gdb.club_list(HOME), true, HOME),
			Squad_.new(AWAY, gdb.club_list(AWAY), false, AWAY), 31).result()
	var on: Array = ((res["roster"] as Array)[0] as Array).slice(0, 18)
	var him: Array = on.filter(func(p): return str(p["name"]).contains(who))
	var others := on.filter(func(p): return not str(p["name"]).contains(who))
	var mids := others.filter(func(p): return str(p["role"]) == "MID")
	if him.is_empty():
		# Named on the bench: he starts in another forward's place.
		var p: Dictionary = gdb.club_list(HOME).filter(func(q): return gdb.player_display_name(q).contains(who))[0]
		him = [others.filter(func(q): return str(q["role"]) == "FWD")[-1]]
		him[0]["id"] = str(p["id"])
		him[0]["num"] = int(p["num"])
		him[0]["name"] = gdb.player_display_name(p)
	var men := [mids[0], him[0], others.filter(func(p): return str(p["role"]) == "FWD" and p != him[0])[0]]
	var log: Array = []
	for e in [["kick", 0, 0.0], ["mark", 1, 30.0], ["mark", 2, 60.0]]:
		var p: Dictionary = men[int(e[1])]
		log.append({"kind": e[0], "side": 0, "num": int(p["num"]), "name": str(p["name"]), "id": str(p["id"]),
				"fp": e[2], "q": 1, "min": 0, "text": ""})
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
	land = at
	from = land + (FROM - LAND).normalized() * dist
	# The passage's spots, as the players' brain would have them.
	d._locs[0] = from
	d._locs[1] = land
	d._locs[2] = land + Vector2(34.0, -10.0)


## The way (ground x, across) the ball comes to the marker from.
func back() -> Vector2:
	return (from - land).normalized()


## One step of `dt` picture seconds. True once the passage proper has begun (the kicker has it).
func step(dt: float) -> bool:
	var motion = load("res://scripts/ui/match/MatchMotion.gd")
	if not _placed and str(d._beat.get("kind", "")) == "kick" and str(d.ball["mode"]) == "held":
		_placed = true
		var on := back().rotated(deg_to_rad(lead))
		_put(ids[1], land - on * lead_from)
		d.tokens[ids[1]]["vel"] = on * lead_run
		for id in range(d.tokens.size()):
			var q: Vector2 = d.tokens[id]["pos"]
			if not id in ids.slice(0, 2) and q.distance_to(land) < 16.0:
				_put(id, land + (q - land + Vector2(0.1, 0.1)).normalized() * 20.0)
	if _placed and str(d.ball["mode"]) == "held" and int(d._beat.get("k", -1)) == 0:
		# He is on his lead before the ball is kicked to him.
		motion.set_goal(d.tokens[ids[1]], land, 1.0, true)
		d.tokens[ids[1]]["cap"] = lead_run
	elif _placed and int(d._beat.get("k", -1)) == 1:
		d.tokens[ids[1]].erase("cap")
	d.advance(dt)
	if oval != null:
		oval.sync(dt)
	return _placed


## Stand token `id` at `at`, still, whatever he was at done with.
func _put(id: int, at: Vector2) -> void:
	var t: Dictionary = d.tokens[id]
	t["pos"] = at
	t["vel"] = Vector2.ZERO
	t.erase("move")
	t.erase("move_rest")
	load("res://scripts/ui/match/MatchMotion.gd").set_goal(t, at, 0.0, true)
