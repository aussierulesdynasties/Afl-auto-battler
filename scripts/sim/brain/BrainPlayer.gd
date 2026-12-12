class_name BrainPlayer
extends RefCounted
## One man's mind (footballing-brain N3 step C3, TODO row 232): the job he has,
## why, and where it sends him. BrainWorld asks it every quarter second
## (think), with a view of where everyone and the ball are now and what has
## happened since he last thought. It decides nothing about who wins the ball.
##
## His jobs are his position's own duties at a centre ball-up (slots.json P1),
## and a job ends only when one of the ends on its own list in jobs.json has
## come (FR-6): nothing else that happens changes it. An end is either one he
## can tell now (SEEN) or waits for a later step (LATER); one that is neither is
## refused by name. A throw-up starts a new ball-up, and hands every man his
## position's duties afresh.
##
## Where each job sends him:
## - ruck: his contest moves him (BrainRuckContest). Once the ball has been hit,
##   or is past both rucks, he goes at it like a mid (a stand-in: no source says
##   where a ruck goes next, gap S-ruck-next);
## - contest (the mids): at the throw he runs in to the 10 m circle's edge (a
##   stand-in: the laws let him in, no source says how far, gap S-mid-run-in), and
##   once the ball has been hit he goes at it: to where it will come down, and
##   when it is rolling to the first place on its way he can meet it. He reads it
##   exactly, as every man does until there is a real figure for how far off a
##   first guess is (gap N3-READ);
## - wing_join, wing_hold: he holds his place until the hit. The wing on the side
##   of the ground where the ball will come down goes at it, the other holds
##   where he is (WINGART, REPO-FR12);
## - man: goal side of his man, on the line to the middle of the goal he defends,
##   going with him as he runs (YC24, DIR-2026-12-11-MANFIRST), at the arm's reach
##   a back stands off him at the throw (DIR-2026-12-11-BACKS);
## - lead: where and when a forward leads is not sourced (gap F11), so he holds
##   his place and has no job yet;
## - press: once the other side has the ball, one man goes straight at the man
##   with it (ABC15): the nearest of his side, each man judging it afresh as he
##   thinks, a stand-in, as no source says which man goes (gap S-press-who). Once
##   that man no longer has it his job is over, and he takes the one his position
##   gives him with the ball loose, or with the next man who has it;
## - once the ball is won, each other man of the side without it minds his opposite
##   (FR-5a), so the carrier's own man goes to him too. A man who is not a back stands
##   as a back does: a stand-in, no source says how he should (gap S-mind-stance).
## A man with no live job stands where he is: his place in the team's shape is
## step D's.
##
## He answers a happening (0.7 s of his old line, BrainMovement.react) only when
## it changes where he runs (DIR-2026-12-11-REACT): the hit, the ball landing
## and a gather, for a man going at the ball or given another job by it; a handball
## or a spill out of a tackle, for a man given another job by it; and his
## own job changing with nothing else new. A back re-reckoning a man who is
## running never does.
##
## One per man and per match, no statics: matches played side by side share
## nothing.

## The ends he can tell now.
const SEEN := ["hitout", "ball_past_reach", "ball_in_hand", "beaten_to_it", "team_has_ball", "team_wins_it",
		"ball_won_back", "ball_past_wrong_way", "carrier_disposes"]
## The ends that wait for a later step (marks, kicks, leads, spoils, the
## help behind a back), so never come yet.
const LATER := ["ball_marked", "cover_behind", "ball_turned_over", "ball_kicked",
		"ball_kicked_past", "beaten_to_lead", "turnover", "switch_to_him", "not_gaining", "man_lost", "ball_on_ground",
		"mark_held", "defender_wins_it", "team_well_behind"]
const PHASE := "P1"
## How finely he looks along a rolling ball's way for where to meet it, in s: a
## setting of the arithmetic, not football.
const LOOK_S := 0.025

## His job now ("" for none) and why he has it, or why he has none.
var job := ""
var why := ""
## Why he cannot think (missing sourced numbers, an end nobody knows), [] when
## he can.
var problems: Array = []

var _me := -1
var _side := 1
## The man in the position opposite his.
var _opposite := -1
## Job -> "near", "far" or "", from his position's duties.
var _duties := {}
## Job -> the ids of its ends.
var _ends := {}
var _top := NAN
var _tau := NAN
var _reach := NAN
var _decel := NAN
## How far from the middle a man stands with his toes on the 10 m circle.
var _edge := NAN
## Where the ball will come down is the ball's own sum (BrainBall.landing).
var _ball: BrainBall = null
## What he has heard: the throw, the hit (or that nobody hit it).
var _thrown := false
var _hit := false
## The man he is going at with the ball, -1 for none.
var _going_at := -1


## The 36 minds for `home` v `away` (FormationView.assign lists; the bench is
## skipped), in BrainWorld's man order.
static func both_sides(data: BrainData, home: Array, away: Array) -> Array:
	var out: Array = []
	var opposite := opposites()
	for s in 2:
		var by := {}
		for e in (home if s == 0 else away):
			if not bool((e as Dictionary).get("bench", false)):
				by[str((e["slot"] as Dictionary)["key"])] = e["player"]
		for k in BrainRules.SLOT_KEYS.size():
			var slot := str(BrainRules.SLOT_KEYS[k])
			out.append(BrainPlayer.new(data, s * BrainRules.SLOT_KEYS.size() + k, slot, by.get(slot, {}),
					(1 - s) * BrainRules.SLOT_KEYS.size() + BrainRules.SLOT_KEYS.find(opposite[slot])))
	return out


## Position -> the position directly opposite it (FR-5a), from the game's own team
## sheet: a back and the forward he lines up on (BrainCentreSetup), and for the
## rest the man in the same line straight across: centre on centre, ruck on
## ruck, and each wing and on-baller on the other side's man on his side of the
## ground.
static func opposites() -> Dictionary:
	var out := {}
	var backs := BrainCentreSetup._mirror_pairs()
	for b in backs:
		out[b] = backs[b]
		out[backs[b]] = b
	var at := {}
	for slot in FormationView.SLOTS:
		if not out.has(str(slot["key"])):
			at[str(slot["key"])] = slot["at"]
	for a in at:
		var best_d := INF
		for b in at:
			var d: float = ((at[a] as Vector2) * Vector2(1.0, -1.0)).distance_to(at[b] as Vector2)
			if d < best_d:
				best_d = d
				out[a] = b
	return out


func _init(data: BrainData, me: int, slot: String, player: Dictionary, opposite: int) -> void:
	_me = me
	_side = 1 if me < BrainRules.SLOT_KEYS.size() else -1
	_opposite = opposite
	var body := data.body_lines()
	var speed := BrainMovement.speed_of(player)
	_top = BrainRules.top_speed_in(body, speed)
	_tau = BrainRules.sprint_tau_in(body, speed)
	if is_nan(_top) or _top <= 0.0 or is_nan(_tau) or _tau <= 0.0:
		problems.append("mind %d: no sourced top speed for Speed %s" % [me, str(speed)])
	_reach = data.need("gather_reach")
	_decel = data.need("roll_decel_mps2")
	_edge = data.need("mid_nearest_m") + data.need("ruck_half_width_m")
	if is_nan(_reach) or is_nan(_decel) or is_nan(_edge):
		problems.append("mind %d: no sourced gather_reach, roll_decel_mps2, mid_nearest_m or ruck_half_width_m" % me)
	_ball = BrainBall.new(data)
	problems.append_array(_ball.problems)
	var duties = ((data.rules["slots"] as Dictionary)[slot] as Dictionary)["phases"][PHASE].get("duty", [])
	for line in duties:
		if (line as Dictionary).has("job"):
			_duties[str(line["job"])] = str(line.get("side", ""))
	for name in data.rules["jobs"]:
		var ids: Array = []
		for e in (data.rules["jobs"][name] as Dictionary).get("ends", []):
			var id := str(e["id"])
			if SEEN.has(id) == LATER.has(id):
				problems.append("mind %d: the job %s ends at %s, which nobody can tell" % [me, name, id])
			ids.append(id)
		_ends[str(name)] = ids


## What he does now (BrainWorld's mind): his target, the speed that target
## itself moves at, his job and why, and the happening he answers.
func think(_i: int, view: BrainView, ground: BrainGround, _dice) -> Dictionary:
	var here := view.pos_of(_me)
	if not problems.is_empty():
		return {"target": here, "job": "", "why": str(problems[0])}
	var was := job
	# The latest thing he has not answered that could change where he runs.
	var at := -1.0
	# When the ball last left a tackled man's hands.
	var out_at := -1.0
	for h in view.news:
		match str(h["kind"]):
			"throwup":
				_thrown = true
				_hit = false
				job = ""
				why = "a new throw-up"
				at = float(h["t"])
			"hitout", "no_hitout":
				_hit = true
				at = float(h["t"])
			"landing", "gather":
				at = float(h["t"])
			"handball", "spill":
				out_at = float(h["t"])
	if job != "":
		for id in _ends[job]:
			if _has_come(str(id), view, ground):
				why = "his %s is over: %s" % [job, str(id).replace("_", " ")]
				job = ""
				break
	if job != "" and job != "press" and _holding(view) == -_side and _is_nearest_to(view, view.ball_holder):
		job = "press"
		why = "their ball: he is nearest now, he goes at the man with it"
	if job == "":
		_take_job(view, here)
	if job == "press" and was != "press":
		_going_at = view.ball_holder
	var out := {"target": here, "job": job, "why": why}
	match job:
		"contest", "wing_join":
			out["target"] = _at_the_ball(view, here) if _hit else _to_the_circle(here)
		"man":
			var his := view.pos_of(_opposite)
			out["target"] = his + (ground.goal_centre(-_side) - his).normalized() * _reach
			out["going"] = view.vel_of(_opposite)
		"press":
			if view.ball_holder >= 0:
				out["target"] = view.pos_of(view.ball_holder)
				out["going"] = view.vel_of(view.ball_holder)
	if at >= 0.0 and (job != was or job == "contest" or job == "wing_join"):
		out["react_at"] = at
	elif job != was and out_at >= 0.0 and _holding(view) == 0:
		out["react_at"] = out_at
	elif job != was and was != "":
		out["react_at"] = view.t
	return out


## The job his position gives him now, if any, with why.
func _take_job(view: BrainView, here: Vector2) -> void:
	var theirs := _holding(view)
	if theirs != 0:
		if theirs != _side:
			job = "press" if _is_nearest_to(view, view.ball_holder) else "man"
			why = "their ball: he is nearest, he goes at the man with it" if job == "press" \
					else "their ball: he minds his opposite"
		return
	if _duties.has("man"):
		job = "man"
		why = "at a ball-up a back minds his man"
	elif _duties.has("ruck"):
		job = "contest" if _hit else "ruck"
		why = "the ball is past him: he goes at it" if _hit else "his side's ruck"
	elif _duties.has("contest") and _thrown:
		job = "contest"
		why = "the ball is thrown up"
	elif _duties.has("wing_join") and _hit:
		var near := _comes_down(view).y * here.y > 0.0
		job = "wing_join" if near else "wing_hold"
		why = "the ball is coming down on his side" if near else "the ball is coming down on the other side"


## True when nobody on his side is nearer man `k` than he is (the first listed of
## two exactly as near).
func _is_nearest_to(view: BrainView, k: int) -> bool:
	var n := BrainRules.SLOT_KEYS.size()
	var first := 0 if _side == 1 else n
	var mine := view.pos_of(_me).distance_to(view.pos_of(k))
	for i in range(first, first + n):
		var his := view.pos_of(i).distance_to(view.pos_of(k))
		if his < mine or (his == mine and i < _me):
			return false
	return true


## The side holding the ball, 1 or -1, or 0 when nobody is.
func _holding(view: BrainView) -> int:
	if view.ball_mode != BrainBall.Mode.HELD:
		return 0
	return int(view.roster[view.ball_holder]["side"])


## True when the end `id` of a job has come. Those in LATER never do yet.
func _has_come(id: String, view: BrainView, ground: BrainGround) -> bool:
	var held := _holding(view)
	match id:
		"hitout", "ball_past_reach":
			return _hit
		"ball_in_hand":
			return held != 0
		"beaten_to_it":
			return held == -_side
		"team_has_ball", "team_wins_it", "ball_won_back":
			return held == _side
		"carrier_disposes":
			return view.ball_holder != _going_at
		"ball_past_wrong_way":
			var home := ground.goal_centre(-_side)
			return held == -_side and Vector2(view.ball_pos.x, view.ball_pos.y).distance_to(home) \
					< view.pos_of(_me).distance_to(home)
	return false


## In to the 10 m circle's edge, straight at the middle; where he is once there.
func _to_the_circle(here: Vector2) -> Vector2:
	return here.normalized() * _edge if here.length() > _edge else here


## Where the ball in the air will come down.
func _comes_down(view: BrainView) -> Vector2:
	var land := _ball.landing(view.ball_pos, view.ball_vel)
	var at: Vector3 = land.get("at", view.ball_pos)
	return Vector2(at.x, at.y)


## Where he goes to get the ball: in the air, where it will come down; rolling,
## the first place on its way he can be at as soon as it is, else where it stops.
func _at_the_ball(view: BrainView, here: Vector2) -> Vector2:
	if view.ball_mode != BrainBall.Mode.LOOSE:
		return _comes_down(view)
	var from := Vector2(view.ball_pos.x, view.ball_pos.y)
	var roll := Vector2(view.ball_vel.x, view.ball_vel.y)
	var pace := roll.length()
	if pace <= 0.0:
		return from
	var on := roll / pace
	var stops := pace / _decel
	var mine := view.vel_of(_me).length()
	var t := 0.0
	while t < stops:
		var at := from + on * (pace * t - 0.5 * _decel * t * t)
		if _covers(mine, t) >= here.distance_to(at):
			return at
		t += LOOK_S
	return from + on * pace * pace / (2.0 * _decel)


## How far he runs in `t` s from `speed` on his own sprint curve.
func _covers(speed: float, t: float) -> float:
	var left := 1.0 - minf(speed / _top, 1.0)
	return _top * t - _top * _tau * left * (1.0 - exp(-t / _tau))
