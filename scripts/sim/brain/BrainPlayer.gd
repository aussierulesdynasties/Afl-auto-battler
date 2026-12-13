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
## With the ball in his hands he has no job: he chooses (on_ball.json choices), afresh each
## time he thinks, by who is within 3 m of him (WOODS19):
## - two or more: he handballs to the nearest team-mate in the clear, nobody within 2 m of
##   him (SPEN19), or kicks if there is none he can reach;
## - nobody: he runs, and kicks once he has run 2 to 4 s;
## - one (DIR-2026-12-13-HOLDER): a better option first, a team-mate in the clear and in a
##   good position (nearer the goal they kick to than he is, a stand-in, gap
##   S-good-position), whom he handballs it to; with none he takes the man on, with his
##   legs if he is the quicker, or else through him if he is the stronger; if he is neither,
##   or has run his 2 to 4 s, he gets rid of it as in a crowd. He can miss the open man
##   (body.json miss_open, DIR-2026-12-13-MISSED): one look each time he wins the ball, by
##   his Vision and the Pressure of the man on him, and then he does what he would with
##   nobody open. Seeing a forward on a lead waits for leads (gap F11).
## Where he kicks it (body.json kick_goes, DIR-2026-12-13-KICK) goes by the same one look,
## taken now if he has not had it, with the nearest man on him; with nobody within 3 m he
## sees it. He looks between 15 m, the shortest kick that can be marked, and as far as he can
## kick (MatchSim.kick_range, the one function for it). If he sees it: the open man level with
## him or ahead (a stand-in, gap S-good-position), or with two the one nearest goal; with
## none, the forward ahead of him with the best edge, his
## Contested marking less the One-on-one of the man nearest him; with no forward in range, as
## far as he can at the nearest. If he misses it: as far as he can, straight at goal.
## Which way he runs is a stand-in too (gap S-carry-way): away from his man and at goal in
## equal parts on his legs, else straight at goal.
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
## With the ball: how near an opponent crowds him and how near one takes a team-mate out of
## the clear, in m; how long he runs with it, [low, high] in s; his reaction, in s; the
## hardest he can handball, in m/s; and gravity.
var _crowd := NAN
var _clear := NAN
var _carry: Array = []
var _react := NAN
var _most := NAN
var _g := NAN
## When he gathered it, and when his run with it is up (INF before it starts).
var _got_at := 0.0
var _run_up := INF
## Missing the open man (body.json miss_open): [low, high] of how often, the two Vision
## ratings those are for, high share first, and a usual presser; and how his one look since
## he gathered it went: 1 he missed, 0 he did not, -1 before he has taken it.
var _miss: Array = []
var _miss_vision: Array = []
var _usual := NAN
var _look := -1
## The shortest kick that can be marked, and how far he can kick, in m.
var _mark_m := NAN
var _range := NAN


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
	_crowd = data.need("pressure_radius_m")
	_clear = data.need("clear_of_m")
	_carry = data.need_range("carry_s")
	_react = data.need("reaction_s")
	_most = data.need("handball_most_mps")
	_g = data.need("gravity_mps2")
	if is_nan(_crowd) or is_nan(_clear) or _carry.is_empty() or is_nan(_react) or is_nan(_most) or is_nan(_g):
		problems.append("mind %d: no sourced pressure_radius_m, clear_of_m, carry_s, reaction_s, handball_most_mps or gravity_mps2" % me)
	_miss = data.need_range("miss_open_share")
	_miss_vision = data.need_range("miss_open_vision")
	_usual = data.need("usual_pressure")
	if _miss.is_empty() or _miss_vision.is_empty() or is_nan(_usual):
		problems.append("mind %d: no sourced miss_open_share, miss_open_vision or usual_pressure" % me)
	_mark_m = data.need("kick_mark_least_m")
	if is_nan(_mark_m):
		problems.append("mind %d: no sourced kick_mark_least_m" % me)
	_range = MatchSim.kick_range(player)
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
## itself moves at, his job and why, what he does with the ball if he has it, and the
## happening he answers.
func think(_i: int, view: BrainView, ground: BrainGround, dice) -> Dictionary:
	var here := view.pos_of(_me)
	if not problems.is_empty():
		return {"target": here, "job": "", "why": str(problems[0])}
	var was := job
	# The latest thing he has not answered that could change where he runs.
	var at := -1.0
	# When the ball last left a man's hands.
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
				if h["kind"] == "gather" and int(h["i"]) == _me:
					_got_at = at
					_run_up = INF
					_look = -1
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
	if view.ball_mode == BrainBall.Mode.HELD and view.ball_holder == _me:
		_with_the_ball(view, ground, dice, out)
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


## What he does with the ball (see the class notes), into `out`.
func _with_the_ball(view: BrainView, ground: BrainGround, dice, out: Dictionary) -> void:
	var here := view.pos_of(_me)
	var goal := ground.goal_centre(_side)
	var near := _theirs_within(view, here, _crowd)
	var blind := near.size() == 1 and _misses(view, near[0], dice)
	if near.size() < 2 and view.t < _run_up:
		var runs := near.is_empty()
		var way := (goal - here).normalized()
		if runs:
			out["why"] = "nobody is near him: he runs"
		else:
			var better := _mate_in_the_clear(view, here, goal)
			if better >= 0 and not blind:
				out["ball"] = "handball"
				out["to"] = better
				out["why"] = "a team-mate in the clear is nearer goal: he gives it to him"
				return
			var me: Dictionary = view.roster[_me]
			var his: Dictionary = view.roster[near[0]]
			if float(me["speed"]) > float(his["speed"]):
				runs = true
				way = ((here - view.pos_of(near[0])).normalized() + way).normalized()
				out["why"] = "one man near and he is the quicker: he backs his legs"
			elif float(me["strength"]) > float(his["strength"]):
				runs = true
				out["why"] = "one man near and he is the stronger: he takes him on"
			if runs and better >= 0:
				out["why"] += " (he misses the open man)"
		if runs:
			if is_inf(_run_up):
				_run_up = maxf(view.t, _got_at + _react) + dice.randf_range(float(_carry[0]), float(_carry[1]))
			out["ball"] = "run"
			out["target"] = here + way * here.distance_to(goal)
			return
	var to := -1 if near.is_empty() or blind else _mate_in_the_clear(view, here)
	if to >= 0:
		out["ball"] = "handball"
		out["to"] = to
		out["why"] = "he gets rid of it: to a team-mate in the clear"
	else:
		_kick_it(view, goal, near, dice, out)


## Where he kicks it (see the class notes), into `out`: at the place `at`, to man `to`, -1
## when he blazes away. `near` is who is within 3 m of him.
func _kick_it(view: BrainView, goal: Vector2, near: Array, dice, out: Dictionary) -> void:
	var here := view.pos_of(_me)
	out["ball"] = "kick"
	out["to"] = -1
	out["at"] = here + (goal - here).limit_length(_range)
	out["why"] = "he kicks it: he blazes away at goal"
	if not near.is_empty() and _misses(view, _nearest_of(view, here, near), dice):
		return
	var to := _open_for_a_kick(view, here, goal)
	out["why"] = "he kicks it: to the open man"
	if to < 0:
		to = _best_contest(view, here, goal)
		out["why"] = "he kicks it: to the forward with the best edge on his man"
	if to < 0:
		to = _nearest_of(view, here, _forwards_ahead(view, here, goal).filter(func(f): return view.pos_of(f).distance_to(here) >= _mark_m))
		out["why"] = "he kicks it: nobody is in range, so as far as he can at the nearest forward"
	if to < 0:
		out["why"] = "he kicks it: no forward is ahead of him, so at goal"
		return
	out["to"] = to
	out["at"] = here + (view.pos_of(to) - here).limit_length(_range)


## The team-mate in the clear he can kick to who is nearest `goal`, -1 for none. One further
## behind him than a man near him can be is no good to him.
func _open_for_a_kick(view: BrainView, here: Vector2, goal: Vector2) -> int:
	var best := -1
	var best_d := INF
	for i in view.roster.size():
		var at := view.pos_of(i)
		if i == _me or int(view.roster[i]["side"]) != _side or not _in_kicking_range(here, at) \
				or (here.x - at.x) * float(_side) > _crowd or at.distance_to(goal) >= best_d or not _theirs_within(view, at, _clear).is_empty():
			continue
		best = i
		best_d = at.distance_to(goal)
	return best


## The forward ahead of him and in range with the best edge on the man nearest him, -1 for
## none (the first listed of two level).
func _best_contest(view: BrainView, here: Vector2, goal: Vector2) -> int:
	var best := -1
	var best_edge := -INF
	for f in _forwards_ahead(view, here, goal):
		var at := view.pos_of(f)
		if not _in_kicking_range(here, at):
			continue
		var his_man := _nearest_of(view, at, _theirs_within(view, at, INF))
		var edge := float(view.roster[f]["contested_marking"]) - float(view.roster[his_man]["one_on_one"])
		if edge > best_edge:
			best = f
			best_edge = edge
	return best


## His side's forwards nearer `goal` than `here`.
func _forwards_ahead(view: BrainView, here: Vector2, goal: Vector2) -> Array:
	var out: Array = []
	for i in view.roster.size():
		if i != _me and int(view.roster[i]["side"]) == _side \
				and BrainCentreSetup.FORWARDS.has(str(view.roster[i]["slot"])) \
				and view.pos_of(i).distance_to(goal) < here.distance_to(goal):
			out.append(i)
	return out


## True when a kick from `here` to `at` can be marked and is no further than he can kick.
func _in_kicking_range(here: Vector2, at: Vector2) -> bool:
	var d := here.distance_to(at)
	return d >= _mark_m and d <= _range


## The man of `men` nearest `from`, -1 for none (the first listed of two as near).
func _nearest_of(view: BrainView, from: Vector2, men: Array) -> int:
	var best := -1
	var best_d := INF
	for i in men:
		var d := view.pos_of(i).distance_to(from)
		if d < best_d:
			best = i
			best_d = d
	return best


## True when he misses the open man (body.json miss_open): one look each time he wins the
## ball, taken the first time it matters with man `k` on him, and it stands whoever comes next.
func _misses(view: BrainView, k: int, dice) -> bool:
	if _look < 0:
		_look = 1 if dice.randf() < miss_chance(float(view.roster[_me]["vision"]), float(view.roster[k]["pressure"])) else 0
	return _look == 1


## How often a man of `vision` misses the open man with one of `pressure` on him.
func miss_chance(vision: float, pressure: float) -> float:
	var along := (vision - float(_miss_vision[0])) / (float(_miss_vision[1]) - float(_miss_vision[0]))
	return minf(float(_miss[1]) * pow(float(_miss[0]) / float(_miss[1]), along) * pressure / _usual, 1.0)


## The other side's men within `m` metres of `from`.
func _theirs_within(view: BrainView, from: Vector2, m: float) -> Array:
	var out: Array = []
	for i in view.roster.size():
		if int(view.roster[i]["side"]) != _side and view.pos_of(i).distance_to(from) <= m:
			out.append(i)
	return out


## His nearest team-mate in the clear whom a handball from `here` can reach, -1 for none;
## with a `goal`, only one nearer to it than he is.
func _mate_in_the_clear(view: BrainView, here: Vector2, goal := Vector2.INF) -> int:
	var best := -1
	var best_d := INF
	for i in view.roster.size():
		if i == _me or int(view.roster[i]["side"]) != _side:
			continue
		var at := view.pos_of(i)
		var d := at.distance_to(here)
		if d >= best_d or (goal.is_finite() and at.distance_to(goal) >= here.distance_to(goal)):
			continue
		if not _theirs_within(view, at, _clear).is_empty() \
				or BrainBall.handball_velocity(here, at, view.vel_of(i), 0.0, _most, _g) == Vector3.ZERO:
			continue
		best = i
		best_d = d
	return best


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
