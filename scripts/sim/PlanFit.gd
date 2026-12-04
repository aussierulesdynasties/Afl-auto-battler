class_name PlanFit
extends RefCounted
## How well a side's players suit each game plan. Every plan leans on a kind
## of player: a press on its pressure players, corridor footy on its runners,
## winning the contest on its ball-winners and ruck. A plan's upside grows
## with them; its costs do not (MatchSim._pv), so a plan the list does not suit
## is a real risk. Controlled Tempo leans on ball users right across the
## ground: its upside, and how much of a press it holds off
## (MatchSim._press_on), grow with them like any plan's.
##
## The same rules pick an AI club's usual plan (standing_plan) and name, for
## the player, who in the side makes each plan work (carriers). Pure rules on
## the match-day ground, no state: deterministic for the same side.

## plan -> the attributes that carry it (weights), which lines can carry it,
## how many players count, and what a coach calls them.
const NEEDS := {
	"attacking": {"attr": {"work_rate": 0.6, "disposal": 0.4}, "lines": ["MID", "FWD", "DEF"],
			"n": 6, "word": "runners"},
	"defensive": {"attr": {"pressure": 1.0}, "lines": ["MID", "FWD"], "n": 8,
			"word": "pressure players"},
	"contest": {"attr": {"contested_ball": 1.0}, "lines": ["MID"], "n": 4, "ruck": true,
			"word": "ball-winners"},
	# Controlled Tempo holds the ball against a press: it needs ball users
	# right across the ground - disposal under pressure, and the discipline
	# not to cough it up.
	"controlled": {"attr": {"disposal": 0.65, "discipline": 0.35}, "lines": ["DEF", "MID", "FWD"],
			"n": 10, "word": "ball users"},
}

## Where the league sits on each plan's score (mean, spread), from the 18
## clubs' match-day sides on today's lists (bug bash 5, G15: the 2027 anchors
## had every plan's average fit at 1.13-1.22): 1.0 fit is an average list for
## that plan. tests/test_plan_know.gd holds the league's mean fit near 1.0.
## Re-measured on the rebuilt attributes with Endurance's ratings of 2026-11-27
## (#2240 moved endurance, so OVR, so who makes each side). Re-measured on the
## step 6.2 attributes (2026-12-01, #2344): the old anchors put every plan's
## average fit at 0.60-0.83. Re-measured on the 3-season ratings (2026-12-04,
## #2521): the old anchors put defensive at 1.22 and contest at 1.19.
## Mean and spread (population) of the 18 sides.
const LEAGUE := {
	"attacking": [57.1, 5.1],
	"defensive": [66.9, 3.2],
	"contest": [67.8, 4.8],
	"controlled": [53.7, 2.1],
}
## How far one spread from the league moves a plan's upside, and its limits:
## the best-suited list gets about half as much again, the worst about half.
const PER_SPREAD := 0.32
## The lowest plan upside multiplier.
const FIT_MIN := 0.45
## The highest plan upside multiplier.
const FIT_MAX := 1.55
## An AI club runs a plan as its usual game only when its list clearly suits
## it (this many spreads above the league); otherwise it plays it straight.
const STANDING_EDGE := 0.4


## The weighted sum of his attributes by weights.
static func _value(p: Dictionary, weights: Dictionary) -> float:
	var a: Dictionary = p.get("attr", {})
	var v := 0.0
	for k in weights:
		v += float(weights[k]) * Attributes.value(a, k, 0.0)
	return v


## The players who carry `plan` in this side, best first ([] for Balanced).
static func carriers(ground: Array, plan: String) -> Array:
	if not NEEDS.has(plan):
		return []
	var need: Dictionary = NEEDS[plan]
	var pool := []
	for p in ground:
		if (need["lines"] as Array).has(str(p.get("role", ""))):
			pool.append(p)
	pool.sort_custom(func(a, b):
		var va := _value(a, need["attr"])
		var vb := _value(b, need["attr"])
		if not is_equal_approx(va, vb):
			return va > vb
		return str(a.get("id", "")) < str(b.get("id", "")))
	var out: Array = pool.slice(0, int(need["n"]))
	if bool(need.get("ruck", false)):
		for p in ground:
			if str(p.get("role", "")) == "RUCK":
				out.append(p)
				break
	return out


## The side's raw score for `plan`: its carriers' average on what the plan
## needs (the ruck's tap work counts for a quarter of a contest).
static func score(ground: Array, plan: String) -> float:
	if not NEEDS.has(plan):
		return 0.0
	var need: Dictionary = NEEDS[plan]
	var tot := 0.0
	var n := 0
	var ruck := -1.0
	for p in carriers(ground, plan):
		if bool(need.get("ruck", false)) and str(p.get("role", "")) == "RUCK":
			ruck = float((p.get("attr", {}) as Dictionary).get("ruck", 0.0))
			continue
		tot += _value(p, need["attr"])
		n += 1
	var v := tot / float(maxi(1, n))
	if ruck >= 0.0:
		v = 0.75 * v + 0.25 * ruck
	return v


## How far above (+) or below (-) the league the side is for `plan`, in spreads.
static func edge(ground: Array, plan: String) -> float:
	if not LEAGUE.has(plan):
		return 0.0
	var l: Array = LEAGUE[plan]
	return (score(ground, plan) - float(l[0])) / maxf(0.001, float(l[1]))


## The multiplier on `plan`'s upside for this side: 1.0 for an average list.
## Balanced has no needs and is always 1.0.
static func fit(ground: Array, plan: String) -> float:
	if not LEAGUE.has(plan):
		return 1.0
	return clampf(1.0 + PER_SPREAD * edge(ground, plan), FIT_MIN, FIT_MAX)


## The plan a club plays as its usual game: the one its list suits best,
## weighted by how well the club knows it (`know`: Squad.plan_know, plan ->
## multiplier; empty = all known), if it clearly suits one; otherwise
## Balanced. Controlled Tempo counts like any other plan.
static func standing_plan(ground: Array, know := {}) -> String:
	var best := "balanced"
	var best_score := STANDING_EDGE
	for plan in NEEDS:
		var sc := plan_score(ground, plan, know)
		if sc > best_score:
			best_score = sc
			best = plan
	return best


## A plan's worth to a club as a coach weighs it: its list's edge for the plan
## times how well the club knows it. Balanced: 0.
static func plan_score(ground: Array, plan: String, know := {}) -> float:
	if not LEAGUE.has(plan):
		return 0.0
	return edge(ground, plan) * float(know.get(plan, 1.0))


## How the side's carriers for `plan` compare with the league, in words.
static func fit_word(ground: Array, plan: String) -> String:
	var e := edge(ground, plan)
	if e >= 1.2:
		return "among the best"
	if e >= 0.4:
		return "strong"
	if e > -0.4:
		return "about average"
	if e > -1.2:
		return "below par"
	return "among the weakest"
