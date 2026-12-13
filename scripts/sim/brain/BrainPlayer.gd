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
##   or is past both rucks, his role says what he does (below). One with no ruck
##   role goes at it like a mid (a stand-in, gap S-ruck-next);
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
## - lead: where and when a forward with no role of his own leads is not sourced (gap
##   F11), so he holds his place and has no job;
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
##   nobody open.
## Where he kicks it (body.json kick_goes, DIR-2026-12-13-KICK) goes by the same one look,
## taken now if he has not had it, with the nearest man on him; with nobody within 3 m he
## sees it. He looks between 15 m, the shortest kick that can be marked, and as far as he can
## kick (MatchSim.kick_range, the one function for it). If he sees it: the open man level with
## him or ahead (a stand-in, gap S-good-position), or with two the one nearest goal; with
## none, the forward ahead of him with the best edge, his
## Contested marking less the One-on-one of the man nearest him; with no forward in range, as
## far as he can at the nearest. If he misses it: as far as he can, straight at goal. A man who
## is running he kicks it to where that man will be as it comes down, if he keeps his line (as a
## tap and a handball go), and how far off that is says whether he is in range.
## Which way he runs is a stand-in too (gap S-carry-way): away from his man and at goal in
## equal parts on his legs, else straight at goal.
## A man with no live job stands where he is: his place in the team's shape is
## step D's.
##
## The three mids, and a wing whose first role is Wing or Playmaker, play the part their role
## gives them (BrainRoles, DIR-2026-12-13-ROLES17, DIR-2026-12-13-MIDROLES) instead of the
## jobs above, judged afresh at every think (_take_part):
## - Inside mid: goes in for the ball (contest); with a team-mate first to it he shepherds
##   for him (support); with it and a man on him he feeds his playmaker before anyone nearer;
## - Playmaker: holds off until the throw is coming down, then is on the run before the hit;
##   goes at a loose ball when he is the first of his side to it; else holds off the pack, or
##   with it his side's is off at goal for the handball (support); with it he bursts out any
##   way nobody can shut;
## - Defensive mid: head to head with the other side's best mid, his body between him and the
##   ball once it is near (tag, DIR-2026-12-13-BLOCKS); at the ball only when he is the first
##   of everybody; at his man when he has it;
## - Wing: holds his width with the ball on the other side (wing_hold), else as a Playmaker,
##   holding off wider.
## Each goes to the first place on the ball's way he can get a hand to it, and gets there with
## it (_meet, DIR-2026-12-13-ONTHERUN), reading it exactly (gap N3-READ).
##
## While the ball is up a ruck says whom he means to tap it to (_taps_to,
## DIR-2026-12-13-TAPWHO). Once it has been hit (DIR-2026-12-13-RUCKTYPES):
## - Tap ruck: his body in front of the nearest opponent; at the ball only when he is the
##   first of everybody;
## - Mobile ruck: in after it, as an Inside mid; with it and a man on him he handballs it out,
##   to his playmaker or else whichever of his mids is nearest in the clear;
## - Power ruck: his body between the other ruck and the ball, as a Defensive mid with his
##   man (tag); at the ball only when he is the first of everybody; and once the other side
##   has it he goes at the man with it, whoever is nearer (press).
## Until somebody has had the ball nobody counts on a ruck to be first to it: he may still be
## in the air, or standing where he came down (_first_there).
##
## The forwards and the backs play the part their role gives them too (_take_line), from the
## hit until the first kick; until the hit a forward holds his place and a back minds his man.
## Forwards, once the ball is hit and while the other side has not got it
## (DIR-2026-12-13-FWDROLES):
## - Key forward: once his side has it, or is first to it, he leads flat out at the ball (lead).
##   With an opponent in front of him, nearer it than he is and within 2 m, or no more than the
##   shortest kick that can be marked left to run, he turns back for one over the top, and
##   keeps going;
## - General forward: goes when the Key forward goes, to where the Key forward nearest him was
##   standing at the hit; with no Key forward in the side he leads as one;
## - High half forward: at once, up the ground to where the shortest kick that can be marked
##   would find him in the clear;
## - Pressure forward: at whoever is about to get it for them, the opponent who would be first
##   to the loose ball, or the nearest to his side's man with it (press);
## - Goal sneak: no further from goal than he was, he gets in front of it, on the ball's line
##   (crumb). The front of the pack is for when the ball is kicked in, which is not played yet.
## Backs (DIR-2026-12-13-DEFROLES):
## - Key defender: goal side of his man at an arm's reach, whoever has it (man);
## - Lockdown small defender: the same, with his body on him, shoulder to shoulder when his man
##   runs his way and never in his path (a block off the ball is a free kick, LAWS26);
## - Interceptor: once they have it, the nearest place to him on the line from the man with it
##   to the goal he defends, no nearer than a kick can be marked and no further than that man
##   can kick (intercept). Their own handball to one another does not move him off it;
## - Dashing half back: once his side has it, up to within a handball of the man with it, then
##   off at goal past him (support); with it he runs as a Playmaker does;
## - Distributor: once his side has it, in the clear a handball behind the ball (support); with
##   it and nobody near him he kicks it as soon as there is somebody to kick it to.
## Each of them goes at a loose ball when he gets there first, a forward of his side and a back
## of everybody; the nearest of a side still goes at an opponent who has it, and the rest mind
## their men. With two Pressure forwards, Interceptors, Dashing half backs or Distributors in a
## side the one nearest goes and the others stay on their men (the builder's reading: one man
## leaves, not a swarm).
##
## He answers a happening (0.7 s of his old line, BrainMovement.react) only when
## it changes where he runs (DIR-2026-12-11-REACT): the hit, the ball landing
## and a gather, for a man going at the ball (unless he still meets it within an
## arm's reach of where he meant to) or given another job by it; a handball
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
## How many times over he works out where a running man meets a kick: another setting of the
## arithmetic.
const KICK_PASSES := 6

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
## The part he plays (BrainRoles), "" for none; his side's three mids, and its playmakers
## and those who are not Defensive mids among them, as men; whether any of them has a part;
## and every man's top speed and sprint curve.
var _part := ""
var _mids: Array = []
var _feeds: Array = []
var _winners: Array = []
var _has_parts := false
## Where he means to get a hand to the loose ball, and whether that is within an arm's reach of
## where he meant to when he last thought: then nothing has changed his run.
var _meets_at := Vector2.INF
var _same_run := false
## The two rucks, as men; and whether anybody has had the ball since the throw.
var _rucks: Array = []
var _had := false
var _tops: Array = []
var _taus: Array = []
## How high each man reaches standing, and he himself.
var _highs: Array = []
var _high := NAN
## How long between his thinks, and the fastest he picks a ball off the grass clean.
var _think_s := NAN
var _clean := NAN
## Half a man's width, how near the ball must be for a shepherd, how far off the ball a
## release man stands, and how far a handball can go, in m.
var _half := NAN
var _shepherd := NAN
var _release: Array = []
var _far_hand := NAN
## The way a man with a part is running for the handball or the tap, ZERO before he starts.
var _away := Vector2.ZERO
## A forward's or a back's part: whether his is one, the others of his side with the same part,
## and his side's Key forwards, as men.
var _in_line := false
var _same: Array = []
var _keys: Array = []
## Where the Key forward nearest him was standing at the hit, and how far from goal he was
## himself (INF before it); and whether he has turned back from his lead.
var _space := Vector2.INF
var _keeps := INF
var _turned := false
## How far each man can kick, what the boot adds to a kick and how hard the air holds it back.
var _ranges: Array = []
var _boot: Array = []
var _kick_air := NAN
## What all 36 work out the same, kept so it is worked out once: who gets to the loose ball
## first at the time "t", by side (0 for both), and how long a kick is in the air.
var _shared := {}


## The 36 minds for `home` v `away` (FormationView.assign lists; the bench is
## skipped), in BrainWorld's man order.
static func both_sides(data: BrainData, home: Array, away: Array) -> Array:
	var out: Array = []
	var opposite := opposites()
	var sheets := [{}, {}]
	for s in 2:
		for e in (home if s == 0 else away):
			if not bool((e as Dictionary).get("bench", false)):
				sheets[s][str((e["slot"] as Dictionary)["key"])] = e["player"]
	for s in 2:
		var by: Dictionary = sheets[s]
		for k in BrainRules.SLOT_KEYS.size():
			var slot := str(BrainRules.SLOT_KEYS[k])
			out.append(BrainPlayer.new(data, s * BrainRules.SLOT_KEYS.size() + k, slot, by.get(slot, {}),
					(1 - s) * BrainRules.SLOT_KEYS.size() + BrainRules.SLOT_KEYS.find(opposite[slot])))
	_give_parts(out, sheets, opposite)
	return out


## Tell each man the part he plays (BrainRoles), whom he goes head to head with, who his side's
## playmakers, mids and Key forwards are, and how fast everyone is and how far he kicks.
static func _give_parts(minds: Array, sheets: Array, opposite: Dictionary) -> void:
	var n := BrainRules.SLOT_KEYS.size()
	var tops: Array = minds.map(func(m): return m._top)
	var taus: Array = minds.map(func(m): return m._tau)
	var highs: Array = minds.map(func(m): return m._high)
	var ranges: Array = minds.map(func(m): return m._range)
	var shared := {"t": -1.0, "first": {}, "air": {}}
	for s in 2:
		var parts := BrainRoles.parts_of(sheets[s])
		var lines := BrainRoles.line_parts_of(sheets[s])
		parts.merge(lines)
		var minded := BrainRoles.minded(sheets[s], sheets[1 - s], opposite)
		for slot in ["WL", "WR"]:
			var roles := BrainRoles.roles_of(sheets[s].get(slot, {}))
			parts[slot] = roles[0] if not roles.is_empty() and roles[0] in [BrainRoles.WING, BrainRoles.PLAYMAKER] else ""
		parts["RUCK"] = BrainRoles.ruck_part_of(sheets[s].get("RUCK", {}))
		var of := func(slot: String) -> int: return s * n + BrainRules.SLOT_KEYS.find(slot)
		for k in n:
			var mind: BrainPlayer = minds[s * n + k]
			var slot := str(BrainRules.SLOT_KEYS[k])
			mind._part = parts.get(slot, "")
			if minded.has(slot):
				mind._opposite = (1 - s) * n + BrainRules.SLOT_KEYS.find(minded[slot])
			mind._mids = BrainRoles.MIDS.map(of)
			mind._feeds = BrainRoles.MIDS.filter(func(m): return parts[m] == BrainRoles.PLAYMAKER).map(of)
			mind._winners = BrainRoles.MIDS.filter(func(m): return parts[m] != BrainRoles.DEFENSIVE).map(of)
			mind._rucks = [BrainRules.SLOT_KEYS.find("RUCK"), n + BrainRules.SLOT_KEYS.find("RUCK")]
			mind._has_parts = BrainRoles.MIDS.any(func(m): return parts[m] != "")
			mind._tops = tops
			mind._taus = taus
			mind._highs = highs
			mind._ranges = ranges
			mind._shared = shared
			mind._in_line = lines.get(slot, "") != ""
			mind._same = lines.keys().filter(func(m): return m != slot and lines[m] == lines.get(slot, "")).map(of)
			mind._keys = lines.keys().filter(func(m): return lines[m] == BrainRoles.KEY_FORWARD).map(of)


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
	_boot = BrainBall.kick_boot(data)
	_kick_air = BrainBall.kick_air(data)
	if _boot.any(is_nan) or is_nan(_kick_air):
		problems.append("mind %d: no sourced kick_adds_short_mps, kick_adds_short_m, kick_adds_long_mps, kick_adds_long_m, kick_drag or air_density_kgm3" % me)
	_half = data.need("radius_m")
	_think_s = data.need("think_s")
	_clean = data.need("gather_speed_limit")
	_high = data.need("ruck_standing_reach_ratio") * float(player.get("height_cm", 0.0)) / 100.0
	if is_nan(_think_s) or is_nan(_clean) or is_nan(_high):
		problems.append("mind %d: no sourced think_s, gather_speed_limit or ruck_standing_reach_ratio" % me)
	_shepherd = data.need("shepherd_ball_within_m")
	_release = data.need_range("release_man_m")
	_far_hand = data.need("handball_most_at_m")
	if is_nan(_half) or is_nan(_shepherd) or _release.is_empty() or is_nan(_far_hand):
		problems.append("mind %d: no sourced radius_m, shepherd_ball_within_m, release_man_m or handball_most_at_m" % me)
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
	var went_at := _going_at
	# The latest thing he has not answered that could change where he runs.
	var at := -1.0
	# When the ball last left a man's hands.
	var out_at := -1.0
	for h in view.news:
		match str(h["kind"]):
			"throwup":
				_thrown = true
				_hit = false
				_had = false
				_look = -1
				_away = Vector2.ZERO
				_space = Vector2.INF
				_keeps = INF
				_turned = false
				job = ""
				why = "a new throw-up"
				at = float(h["t"])
			"hitout", "no_hitout":
				_hit = true
				at = float(h["t"])
			"landing", "gather":
				at = float(h["t"])
				_had = _had or h["kind"] == "gather"
				if h["kind"] == "gather" and int(h["i"]) == _me:
					_got_at = at
					_run_up = INF
					_look = -1
			"handball", "spill":
				out_at = float(h["t"])
	if _in_line:
		_take_line(view, ground, here)
	elif _part != "":
		_take_part(view, here)
	elif job != "":
		for id in _ends[job]:
			if _has_come(str(id), view, ground):
				why = "his %s is over: %s" % [job, str(id).replace("_", " ")]
				job = ""
				break
	if _part == "" and job != "" and job != "press" and _holding(view) == -_side and _is_nearest_to(view, view.ball_holder):
		job = "press"
		why = "their ball: he is nearest now, he goes at the man with it"
	if _part == "" and job == "":
		_take_job(view, here)
	if job == "press" and was != "press" and not _in_line:
		_going_at = view.ball_holder
	var out := {"target": here, "job": job, "why": why}
	match job:
		"contest" when _part != "" and _hit:
			_meet(view, here, out)
		"support" when _in_line:
			_join_in(view, ground, here, out)
		"support":
			_support(view, ground, here, out)
		"lead":
			_lead(view, ground, here, out)
		"crumb":
			var goal := ground.goal_centre(_side)
			out["target"] = goal + (_where_it_is(view) - goal).normalized() * _keeps
		"intercept":
			out["target"] = _in_the_line(view, ground, here)
		"tag":
			_tag(view, ground, out)
		"contest", "wing_join":
			out["target"] = _at_the_ball(view, here) if _hit else _to_the_circle(here)
		"man":
			var his := view.pos_of(_opposite)
			out["target"] = his + (ground.goal_centre(-_side) - his).normalized() * _reach
			out["going"] = view.vel_of(_opposite)
			if _part == BrainRoles.LOCKDOWN and _hit and here != his:
				var by := here - his
				var runs := view.vel_of(_opposite)
				if by.dot(runs) > 0.0:
					by = runs.orthogonal() * (1.0 if by.dot(runs.orthogonal()) >= 0.0 else -1.0)
				out["target"] = his + by.normalized() * 2.0 * _half
		"press" when _in_line:
			out["target"] = view.pos_of(_going_at)
			out["going"] = view.vel_of(_going_at)
			if _holding(view) == 0:
				out["target"] = _gets_to(view, _going_at)["at"]
				out["going"] = Vector2.ZERO
		"press":
			if view.ball_holder >= 0:
				out["target"] = view.pos_of(view.ball_holder)
				out["going"] = view.vel_of(view.ball_holder)
	if _in_line and ["lead", "crumb", "support", "intercept"].has(job):
		_go_round(view, here, out)
	if view.ball_mode == BrainBall.Mode.HELD and view.ball_holder == _me:
		_with_the_ball(view, ground, dice, out)
	if _duties.has("ruck") and _has_parts and _thrown and not _hit:
		out["tap"] = _taps_to(view, dice)
	if at >= 0.0 and job == was and job == "contest" and _part != "" and _same_run:
		pass
	elif at >= 0.0 and (job != was or job == "contest" or job == "wing_join" or job == "support"
			or (_in_line and job == "press" and _going_at != went_at)):
		out["react_at"] = at
	elif (job != was or (_part != "" and not _in_line)) and out_at >= 0.0 and _holding(view) == 0:
		out["react_at"] = out_at
	elif job != was and (was != "" or (_in_line and _hit)):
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
	var out_of_it := _way_out(view, here, goal) if _part != "" else {}
	if _part != "":
		# He keeps going while he makes up his mind and gets rid of it: nobody stands still with it.
		out["target"] = here + out_of_it["way"] * here.distance_to(goal)
	if _part == BrainRoles.DISTRIBUTOR and near.is_empty() \
			and (_open_for_a_kick(view, here, goal) >= 0 or _best_contest(view, here, goal) >= 0):
		_kick_it(view, goal, near, dice, out)
		return
	if [BrainRoles.PLAYMAKER, BrainRoles.WING, BrainRoles.DASHING].has(_part) and out_of_it["room"] > 0.0 and view.t < _run_up:
		if is_inf(_run_up):
			_run_up = maxf(view.t, _got_at + _react) + dice.randf_range(float(_carry[0]), float(_carry[1]))
		out["ball"] = "run"
		out["why"] = "there is a way out that nobody can shut: he bursts through it"
		return
	if _part == BrainRoles.INSIDE and not near.is_empty() and not blind:
		var feed := _mate_in_the_clear(view, here, Vector2.INF, _feeds)
		if feed >= 0:
			out["ball"] = "handball"
			out["to"] = feed
			out["why"] = "he has won it: he feeds his playmaker on the run"
			return
		if _duties.has("ruck"):
			feed = _mate_in_the_clear(view, here, Vector2.INF, _mids)
			if feed >= 0:
				out["ball"] = "handball"
				out["to"] = feed
				out["why"] = "he has won it for his mids: he handballs it out to one in the clear"
				return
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
		to = _nearest_of(view, here, _forwards_ahead(view, here, goal).filter(func(f): return _will_be(view, here, f).distance_to(here) >= _mark_m))
		out["why"] = "he kicks it: nobody is in range, so as far as he can at the nearest forward"
	if to < 0:
		out["why"] = "he kicks it: no forward is ahead of him, so at goal"
		return
	out["to"] = to
	out["at"] = here + (_will_be(view, here, to) - here).limit_length(_range)


## Where man `i` will be as a kick to him from `here` comes down, if he keeps his line. The
## further off he is the longer it is in the air, so it is worked out a few times over.
func _will_be(view: BrainView, here: Vector2, i: int) -> Vector2:
	var at := view.pos_of(i)
	if view.vel_of(i) == Vector2.ZERO:
		return at
	for n in KICK_PASSES:
		var off := at - here
		at = view.pos_of(i) + view.vel_of(i) * _in_the_air(off.length(), view.vel_of(_me).dot(off.normalized()))
	return at


## How long a kick of `far` m is in the air from a man running at `along` m/s down its line, to
## the nearest metre and metre a second.
func _in_the_air(far: float, along: float) -> float:
	var key := Vector2i(maxi(roundi(far), 1), roundi(along))
	var known: Dictionary = _shared["air"]
	if not known.has(key):
		known[key] = BrainBall.kick_secs(float(key.x), float(key.y), BrainBall.kick_adds(float(key.x), _boot), _kick_air, _g)
	return known[key]


## True when no opponent gets within 2 m of `at` as a kick there from `here` comes down, each
## keeping his line.
func _clear_there(view: BrainView, here: Vector2, at: Vector2) -> bool:
	var off := at - here
	var secs := _in_the_air(off.length(), view.vel_of(_me).dot(off.normalized()))
	for i in view.roster.size():
		if int(view.roster[i]["side"]) != _side and (view.pos_of(i) + view.vel_of(i) * secs).distance_to(at) <= _clear:
			return false
	return true


## The team-mate he can kick to who is nearest `goal`, in the clear now and where he takes it,
## -1 for none. One further behind him than a man near him can be is no good to him.
func _open_for_a_kick(view: BrainView, here: Vector2, goal: Vector2) -> int:
	var best := -1
	var best_d := INF
	for i in view.roster.size():
		var at := view.pos_of(i)
		if i == _me or int(view.roster[i]["side"]) != _side or (here.x - at.x) * float(_side) > _crowd \
				or not _theirs_within(view, at, _clear).is_empty():
			continue
		var takes_it := _will_be(view, here, i)
		if not _in_kicking_range(here, takes_it) or takes_it.distance_to(goal) >= best_d \
				or not _clear_there(view, here, takes_it):
			continue
		best = i
		best_d = takes_it.distance_to(goal)
	return best


## The forward ahead of him and in range with the best edge on the man nearest him, -1 for
## none (the first listed of two level).
func _best_contest(view: BrainView, here: Vector2, goal: Vector2) -> int:
	var best := -1
	var best_edge := -INF
	for f in _forwards_ahead(view, here, goal):
		var at := view.pos_of(f)
		if not _in_kicking_range(here, _will_be(view, here, f)):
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
## with a `goal`, only one nearer to it than he is; with `among`, only one of those men.
func _mate_in_the_clear(view: BrainView, here: Vector2, goal := Vector2.INF, among: Array = []) -> int:
	var best := -1
	var best_d := INF
	for i in view.roster.size():
		if (not among.is_empty() and not among.has(i)) or i == _me or int(view.roster[i]["side"]) != _side:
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


## The job a man with a part has now (BrainRoles), judged afresh each time he thinks: nobody
## but an Inside mid goes at a loose ball because it is loose. The rest go when they are the
## first of their side to it.
func _take_part(view: BrainView, here: Vector2) -> void:
	var held := _holding(view)
	var ruck := _duties.has("ruck")
	var wing := not _mids.has(_me) and not ruck
	var power := _part == BrainRoles.POWER
	var tagger := _part == BrainRoles.DEFENSIVE or power
	var taps := _part == BrainRoles.TAP
	if held == -_side:
		job = "press" if power or (tagger and view.ball_holder == _opposite) or _is_nearest_to(view, view.ball_holder) else "man"
		why = "their ball: he goes at the man with it" if job == "press" else "their ball: he minds his man"
	elif held == _side:
		job = "tag" if tagger else "support"
		why = "our ball: he keeps his man off it" if tagger else "our ball: he runs to help"
	elif ruck and not _hit:
		job = "ruck"
		why = "his side's ruck"
	elif not _thrown:
		job = "tag" if tagger else ""
		why = "head to head with their best mid" if tagger else ""
	elif not _hit:
		job = "tag" if tagger else ("contest" if _part == BrainRoles.INSIDE else ("" if wing else "support"))
		why = "the ball is thrown up"
	elif wing and _comes_down(view).y * here.y <= 0.0:
		job = "wing_hold"
		why = "the ball is on the other side: he holds his width"
	elif _part == BrainRoles.INSIDE:
		var first := _first_there(view, 0)
		var ours := first != _me and int(view.roster[first]["side"]) == _side
		job = "support" if ours else "contest"
		why = "a team-mate has it covered: he shepherds for him" if ours else "he goes in for the ball"
	elif _first_there(view, 0 if tagger or taps else _side) == _me:
		job = "contest"
		why = "he is the first to it" if tagger or taps else "he is the first of his side to it"
	else:
		job = "tag" if tagger else "support"
		why = "his ball winners go in: he keeps his man off them" if tagger else "his ball winners go in: he holds off for it"


## Where he goes to take the ball on the run, into `out`: at the first place on its way he can
## get a hand to it. Flat out when it takes him all his pace to be there; with time to spare,
## so that he and the ball are there together; and with it on the grass, no faster at the last
## than he can pick it up clean.
func _meet(view: BrainView, here: Vector2, out: Dictionary) -> void:
	var first := _gets_to(view, _me)
	var soon := float(first["t"])
	_same_run = (first["at"] as Vector2).distance_to(_meets_at) <= _reach
	_meets_at = first["at"]
	out["target"] = first["at"]
	if soon <= 0.0:
		return
	var way: Vector2 = (first["at"] as Vector2) - here
	var run := way / soon
	if _covers(view.vel_of(_me).length(), soon) + _reach - way.length() <= _top * LOOK_S:
		run = way.normalized() * _top
	if view.ball_mode == BrainBall.Mode.LOOSE and soon <= _think_s:
		var rolls := Vector2(view.ball_vel.x, view.ball_vel.y)
		run = rolls + (run - rolls).limit_length(_clean)
	out["target"] = here
	out["going"] = run


## The first place on the ball's way where man `i` can get a hand to it, and how long from
## now: {at, t}. In the air it must have come down to as high as he reaches; once it has come
## down he meets it where it lands, and rolling, along its roll or where it stops. `t` is INF
## when that is no sooner than `before`.
func _gets_to(view: BrainView, i: int, before := INF) -> Dictionary:
	var from := view.pos_of(i)
	var flies := view.ball_mode != BrainBall.Mode.LOOSE
	var ball := Vector2(view.ball_pos.x, view.ball_pos.y)
	var pace := Vector2(view.ball_vel.x, view.ball_vel.y)
	var over := float(_ball.landing(view.ball_pos, view.ball_vel).get("t", 0.0)) if flies else pace.length() / _decel
	var t := 0.0
	while t < over:
		if t >= before:
			return {"at": from, "t": INF}
		var at := ball + (pace * t if flies else pace.normalized() * (pace.length() * t - 0.5 * _decel * t * t))
		var high := view.ball_pos.z + view.ball_vel.z * t - 0.5 * _g * t * t if flies else 0.0
		if high <= float(_highs[i]):
			var off := at - from
			if _covers_of(i, maxf(view.vel_of(i).dot(off.normalized()), 0.0), t) + _reach >= off.length():
				return {"at": at, "t": t}
		t += LOOK_S
	var ends := ball + (pace * over if flies else pace * 0.5 * over)
	var last := ends - from
	return {"at": ends, "t": maxf(over, _secs_to(i, maxf(last.length() - _reach, 0.0), maxf(view.vel_of(i).dot(last.normalized()), 0.0)))}


## What a man with a part does to help, into `out`:
## - an Inside mid whose team-mate has it covered puts his body in front of the nearest
##   opponent to it;
## - before the hit a playmaker holds off until the throw is coming down, then starts his run
##   the way that has most room, so his ruck can hit him on the move;
## - with the ball loose and a team-mate first to it, or once his side has it, he is off: the
##   way at goal that is open, so the handball meets him on the run;
## - with the other side first to it he holds off it, 4 to 6 m behind it where there is most
##   room; a wing as far as a handball goes, on his own side.
func _support(view: BrainView, ground: BrainGround, here: Vector2, out: Dictionary) -> void:
	var goal := ground.goal_centre(_side)
	var ball := Vector2(view.ball_pos.x, view.ball_pos.y)
	if (_part == BrainRoles.INSIDE or _part == BrainRoles.TAP) and _hit:
		var at := ball if _holding(view) != 0 else _at_the_ball(view, here)
		_in_front_of(view, ground, _nearest_of(view, at, _theirs_within(view, at, INF)), at, out)
		return
	if not _hit:
		if _away == Vector2.ZERO and view.ball_mode == BrainBall.Mode.UP and view.ball_vel.z <= 0.0:
			_away = _way_out(view, here, goal)["way"]
		if _away != Vector2.ZERO:
			out["target"] = here + _away * here.distance_to(goal)
		return
	if _holding(view) == _side or int(view.roster[_first_there(view, 0)]["side"]) == _side:
		# One run: he changes it only when somebody shuts it.
		if _away == Vector2.ZERO or _room_on(view, here, _away) <= 0.0:
			_away = _way_out(view, here, goal)["way"]
		out["target"] = here + _away * here.distance_to(goal)
		return
	_away = Vector2.ZERO
	var from := _comes_down(view) if view.ball_mode != BrainBall.Mode.LOOSE else ball
	var off := _far_hand if not _mids.has(_me) else 0.5 * (float(_release[0]) + float(_release[1]))
	var back := Vector2(-float(_side), 0.0) if _mids.has(_me) else (here - from).normalized()
	out["target"] = _clear_place(view, here, from, back, off)


## The place `off` m from `from`, anywhere from `way` out to square either side of it, that is
## in the clear and nearest him; with none, the one with most room.
func _clear_place(view: BrainView, here: Vector2, from: Vector2, way: Vector2, off: float) -> Vector2:
	var best := here
	var best_worth := -INF
	for k in range(-6, 7):
		var at := from + way.rotated(deg_to_rad(15.0 * k)) * off
		# In the clear is in the clear: then the nearest such place to him.
		var worth := minf(_room(view, at), _clear) - 0.01 * here.distance_to(at)
		if worth > best_worth:
			best_worth = worth
			best = at
	return best


## The job a forward or a back has by his role (BrainRoles, see the class notes), judged
## afresh each time he thinks.
func _take_line(view: BrainView, ground: BrainGround, here: Vector2) -> void:
	var held := _holding(view)
	var back := BrainRoles.BACK_PARTS.has(_part)
	if not _hit:
		job = "man" if back else ""
		why = "at a ball-up a back minds his man" if back else "he holds his place until the ball is hit"
		return
	if is_inf(_keeps):
		_keeps = here.distance_to(ground.goal_centre(_side))
		_space = view.pos_of(_nearest_of(view, here, _keys)) if not _keys.is_empty() else Vector2.INF
	if held == -_side:
		_turned = false
	if not _still_with(view, _side):
		_away = Vector2.ZERO
	if held == -_side and _is_nearest_to(view, view.ball_holder):
		job = "press"
		why = "their ball: he is nearest, he goes at the man with it"
		_going_at = view.ball_holder
		return
	if held == 0 and _gets_there_first(view, 0 if back else _side) == _me:
		job = "contest"
		why = "he is the first to it" if back else "he is the first of his side to it"
		return
	if _part == BrainRoles.PRESSURE:
		_going_at = _about_to_get_it(view)
		if _is_the_one(view, func(i): return view.pos_of(i).distance_to(view.pos_of(_going_at))):
			job = "press"
			why = "he goes at whoever is about to get it for them" if held != -_side else "their ball: he goes at the man with it"
			return
	elif not back and held != -_side:
		if _part == BrainRoles.SNEAK:
			job = "crumb"
			why = "he stays near goal, in front of it"
		elif _part == BrainRoles.HIGH_HALF:
			job = "lead"
			why = "the ball is hit: he runs up the ground to be the short kick"
		elif job == "lead" or held == _side or int(view.roster[_gets_there_first(view, 0)]["side"]) == _side:
			job = "lead"
		else:
			job = ""
			why = "nobody on his side is getting it yet: he holds his place"
		return
	elif _part == BrainRoles.INTERCEPTOR and _still_with(view, -_side) \
			and _is_the_one(view, func(i): return view.pos_of(i).distance_to(_in_the_line(view, ground, view.pos_of(i)))):
		job = "intercept"
		why = "their ball: he drops off his man into the line of the kick"
		return
	elif [BrainRoles.DASHING, BrainRoles.DISTRIBUTOR].has(_part) and _still_with(view, _side) and view.ball_holder != _me \
			and _is_the_one(view, func(i): return view.pos_of(i).distance_to(view.pos_of(_man_with_it(view, _side)))):
		job = "support"
		why = "our ball: he runs forward for the handball" if _part == BrainRoles.DASHING \
				else "our ball: he finds space behind it to take a short one"
		return
	job = "man"
	why = "he stays goal side of his man" if back else "he minds his man"


## True when `side` has it; for a man already joining in or in the line of the kick, their own
## handball on its way to one of them is still theirs, so he does not turn back for it.
func _still_with(view: BrainView, side: int) -> bool:
	var held := _holding(view)
	return held == side or (held == 0 and (job == "support" or job == "intercept")
			and int(view.roster[_gets_there_first(view, 0)]["side"]) == side)


## The man of `side` who has it, or who is first of them to it while it is loose.
func _man_with_it(view: BrainView, side: int) -> int:
	return view.ball_holder if _holding(view) == side else _gets_there_first(view, side)


## True when `far` (man -> how far) is no greater for any other man of his side with his part
## than it is for him (the first listed of two exactly as near).
func _is_the_one(view: BrainView, far: Callable) -> bool:
	var mine: float = far.call(_me)
	for i in _same:
		var his: float = far.call(i)
		if i != view.ball_holder and (his < mine or (his == mine and i < _me)):
			return false
	return true


## The man of `side`, or with 0 of everybody, who gets a hand to the loose ball first, not
## counting a ruck until somebody has had it since the throw.
func _gets_there_first(view: BrainView, side: int) -> int:
	if _shared["t"] != view.t:
		_shared["t"] = view.t
		(_shared["first"] as Dictionary).clear()
	var known: Dictionary = _shared["first"]
	if not known.has(side):
		var best := -1
		var best_t := INF
		for i in view.roster.size():
			if (side != 0 and int(view.roster[i]["side"]) != side) or (not _had and _rucks.has(i)):
				continue
			var t := float(_gets_to(view, i, best_t)["t"])
			if best < 0 or t < best_t:
				best = i
				best_t = t
		known[side] = best
	return known[side]


## The opponent who is about to get it: the man who has it, the first of them to it while it is
## loose, or with his own side's man holding it whoever of them is nearest that man.
func _about_to_get_it(view: BrainView) -> int:
	if _holding(view) == _side:
		return _nearest_of(view, view.pos_of(view.ball_holder), _theirs_within(view, view.pos_of(view.ball_holder), INF))
	return _man_with_it(view, -_side)


## Where the ball is to a man leading at it: the man with it, where it comes down, or where it
## is along the ground.
func _where_it_is(view: BrainView) -> Vector2:
	if view.ball_mode == BrainBall.Mode.HELD:
		return view.pos_of(view.ball_holder)
	return _comes_down(view) if view.ball_mode != BrainBall.Mode.LOOSE else Vector2(view.ball_pos.x, view.ball_pos.y)


## Where a forward who is leading goes, into `out` (see the class notes).
func _lead(view: BrainView, ground: BrainGround, here: Vector2, out: Dictionary) -> void:
	var from := _where_it_is(view)
	if _part == BrainRoles.HIGH_HALF:
		# An arm further off than the shortest mark, so it has come far enough when he takes it
		# out in front of himself.
		out["target"] = _clear_place(view, here, from, (here - from).normalized(), _mark_m + _reach)
		return
	if _part == BrainRoles.GENERAL and _space.is_finite():
		out["target"] = _space
		why = "he leads into the space his Key forward left"
	else:
		var left := here.distance_to(from)
		var shut := _theirs_within(view, here, _clear).any(func(i): return view.pos_of(i).distance_to(from) < left)
		_turned = _turned or shut or left <= _mark_m
		out["target"] = ground.goal_centre(_side) if _turned else from
		why = "he is beaten to it, or out of room: he turns back for one over the top" if _turned else "he leads hard at the ball"
	out["why"] = why


## Where a back who is joining in goes, his side having the ball, into `out` (see the class
## notes).
func _join_in(view: BrainView, ground: BrainGround, here: Vector2, out: Dictionary) -> void:
	var him := _man_with_it(view, _side)
	var from := view.pos_of(him)
	if _part == BrainRoles.DISTRIBUTOR:
		out["target"] = _clear_place(view, here, from, (ground.goal_centre(-_side) - from).normalized(), _far_hand)
		return
	if _away == Vector2.ZERO and here.distance_to(from) > _far_hand:
		out["target"] = from
		out["going"] = view.vel_of(him)
		return
	var goal := ground.goal_centre(_side)
	if _away == Vector2.ZERO or _room_on(view, here, _away) <= 0.0:
		_away = _way_out(view, here, goal)["way"]
	out["target"] = here + _away * here.distance_to(goal)


## Round a man in his way and not through him, into `out`: with somebody within 2 m of him ahead
## and nearer his line than two men can pass, he runs at that man's shoulder, on the side he is
## nearer already, and looks again next time he thinks (a stand-in, gap S-avoidance).
func _go_round(view: BrainView, here: Vector2, out: Dictionary) -> void:
	var to: Vector2 = out["target"]
	var on := (to - here).normalized()
	var left := here.distance_to(to)
	var nearest := _clear
	for i in view.roster.size():
		var off := view.pos_of(i) - here
		var ahead := off.dot(on)
		if i == _me or ahead <= 0.0 or ahead > minf(nearest, left) or absf(on.cross(off)) >= 2.0 * _half:
			continue
		nearest = ahead
		var shoulder := on.orthogonal() * (2.0 * _half if on.cross(off) > 0.0 else -2.0 * _half)
		out["target"] = here + (off + shoulder).normalized() * left
		out["going"] = Vector2.ZERO


## The nearest place to `here` in the line of the kick: from the opponent with the ball to the
## goal he defends, no nearer than a kick can be marked, no further than that man can kick and
## not past the goal.
func _in_the_line(view: BrainView, ground: BrainGround, here: Vector2) -> Vector2:
	var him := _man_with_it(view, -_side)
	var from := view.pos_of(him)
	var goal := ground.goal_centre(-_side) - from
	var most := minf(float(_ranges[him]), goal.length())
	return from + goal.normalized() * clampf((here - from).dot(goal.normalized()), minf(_mark_m, most), most)


## A Defensive mid's place, into `out`: between his man and the ball once it is near enough to
## shepherd; head to head until then, an arm's reach goal side of him.
func _tag(view: BrainView, ground: BrainGround, out: Dictionary) -> void:
	_in_front_of(view, ground, _opposite, Vector2(view.ball_pos.x, view.ball_pos.y), out)


## In the way of man `him` as he goes for `at`, going with him, into `out`: shoulder to
## shoulder when the ball is near enough to him to shepherd, else goal side of him.
func _in_front_of(view: BrainView, ground: BrainGround, him: int, at: Vector2, out: Dictionary) -> void:
	var his := view.pos_of(him)
	var ball := Vector2(view.ball_pos.x, view.ball_pos.y)
	if _hit and ball.distance_to(his) <= _shepherd and at != his:
		out["target"] = his + (at - his).normalized() * minf(2.0 * _half, at.distance_to(his))
	else:
		out["target"] = his + (ground.goal_centre(-_side) - his).normalized() * _reach
	out["going"] = view.vel_of(him)


## Whom a ruck means to tap it to, -1 for his usual place, the level mid over his hitting
## shoulder (DIR-2026-12-13-TAPWHO): his playmaker when nobody is within 2 m of him. With a man
## on him, or no playmaker, whichever of his other mids has most room, if he sees it, leaving
## out his Defensive mids, who have a man to mind. He misses it as a man with the ball misses
## the open man, by his Vision and the Pressure of the ruck against him, and taps it to his
## playmaker, or with none to his usual place, regardless.
func _taps_to(view: BrainView, dice) -> int:
	var feed := _most_room(view, _feeds)
	var others := _winners.filter(func(m): return not _feeds.has(m))
	if feed >= 0 and (others.is_empty() or _room(view, view.pos_of(feed)) > _clear):
		return feed
	return feed if _misses(view, _opposite, dice) else _most_room(view, others)


## Whichever of `men` has most room, -1 for none.
func _most_room(view: BrainView, men: Array) -> int:
	var best := -1
	for m in men:
		if best < 0 or _room(view, view.pos_of(m)) > _room(view, view.pos_of(best)):
			best = m
	return best


## How far the nearest opponent is from `at`, in m.
func _room(view: BrainView, at: Vector2) -> float:
	var best := INF
	for i in view.roster.size():
		if int(view.roster[i]["side"]) != _side:
			best = minf(best, view.pos_of(i).distance_to(at))
	return best


## His way out from `here`: {way, room}. He looks every 15 degrees, from straight at `goal` out
## to square across, and takes the first that is open (_room_on). With every way shut he takes
## the one with most room, and `room` is nothing or less.
func _way_out(view: BrainView, here: Vector2, goal: Vector2) -> Dictionary:
	var best := {"way": (goal - here).normalized(), "room": -INF}
	for k in 7:
		for turn in ([0.0] if k == 0 else [1.0, -1.0]):
			var way: Vector2 = (goal - here).normalized().rotated(deg_to_rad(15.0 * k * turn))
			var room := _room_on(view, here, way)
			if room > float(best["room"]):
				best = {"way": way, "room": room}
		if float(best["room"]) > 0.0:
			return best
	return best


## How far the nearest opponent would still be from getting an arm to him if he ran `way` from
## `here` for as long as it takes to react twice, each man at his own speed: nothing or less
## and somebody can shut it.
func _room_on(view: BrainView, here: Vector2, way: Vector2) -> float:
	var mine := view.vel_of(_me).length()
	var room := INF
	for q in range(1, 5):
		var t := 0.5 * _react * q
		var at := here + way * _covers(mine, t)
		for i in view.roster.size():
			if int(view.roster[i]["side"]) == _side:
				continue
			var off := at - view.pos_of(i)
			var his := maxf(view.vel_of(i).dot(off.normalized()), 0.0)
			room = minf(room, off.length() - _covers_of(i, his, t) - _reach)
	return room


## The man of `side`, or with 0 of everybody, who gets a hand to the loose ball first; not a
## ruck (but himself) until somebody has had it since the throw.
func _first_there(view: BrainView, side: int) -> int:
	var best := _me
	var best_t := float(_gets_to(view, _me)["t"])
	for i in view.roster.size():
		if i == _me or (side != 0 and int(view.roster[i]["side"]) != side) or (not _had and _rucks.has(i)):
			continue
		var t := float(_gets_to(view, i, best_t)["t"])
		if t < best_t:
			best = i
			best_t = t
	return best


## How long man `i` takes to run `far` m from `speed`, in s.
func _secs_to(i: int, far: float, speed: float) -> float:
	var lo := 0.0
	var hi := far / float(_tops[i]) + float(_taus[i])
	for n in 20:
		var mid := 0.5 * (lo + hi)
		if _covers_of(i, speed, mid) < far:
			lo = mid
		else:
			hi = mid
	return hi


## How far man `i` runs in `t` s from `speed` on his own sprint curve.
func _covers_of(i: int, speed: float, t: float) -> float:
	var left := 1.0 - minf(speed / float(_tops[i]), 1.0)
	return float(_tops[i]) * t - float(_tops[i]) * float(_taus[i]) * left * (1.0 - exp(-t / float(_taus[i])))
