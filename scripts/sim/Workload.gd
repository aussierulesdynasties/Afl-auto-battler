class_name Workload
extends RefCounted
## Load carried between weeks. MatchSim records actual on-ground effort;
## the career applies it once per completed week, then everyone recovers.
## No random rolls and no changes to injuries or permanent player ratings.

## The highest load.
const MAX_LOAD := 100.0
## The load from which he is "Carrying a load".
const CARRYING := 20.0
## The load from which he "Needs a break".
const NEEDS_BREAK := 45.0
## The share of his load carried into the next week.
const WEEK_CARRY := 0.75
## Load added per point of match effort.
const EFFORT_LOAD := 0.16


## His load, within 0 and MAX_LOAD.
static func value(p: Dictionary) -> float:
	return clampf(float(p.get("workload", 0.0)), 0.0, MAX_LOAD)


## A loaded player cannot recover to fresh legs on the bench or at a break.
## With no load this is exactly the existing match behaviour.
static func energy_cap(p: Dictionary) -> float:
	return maxf(70.0, minf(100.0, 100.0 - value(p) * 0.4 - cond_cap(p)))


## The club's season conditioning (Conditioning.gd), stamped on each player
## for the week. Absent stamps are neutral, so a Steady club plays exactly
## the match it did before conditioning existed.
## Legs taken off the cap while a club is building hard; negative at a peak,
## when a fit side carries the season's load better (never above fresh).
static func cond_cap(p: Dictionary) -> float:
	return float(p.get("cond_cap", 0.0))


## How fast he tires on the ground: below 1.0 at a peak, above while building.
static func drain_mult(p: Dictionary) -> float:
	return float(p.get("cond_drain", 1.0)) * ListStings.legs(p)


## Automatic selection weighs freshness alongside ability. Manual selections
## remain the coach's choice; workload never makes a fit player unavailable.
static func selection_factor(p: Dictionary) -> float:
	return 0.75 + 0.25 * energy_cap(p) / 100.0


## His load in words: "Needs a break", "Carrying a load" or "Fresh".
static func label(p: Dictionary) -> String:
	if value(p) >= NEEDS_BREAK:
		return "Needs a break"
	if value(p) >= CARRYING:
		return "Carrying a load"
	return "Fresh"


## His load as a short explanation of what it means and what helps.
static func description(p: Dictionary) -> String:
	if value(p) >= NEEDS_BREAK:
		return "Needs a break. Recent games are still in his legs, even after a spell on the bench. A week out of seniors helps him recover."
	if value(p) >= CARRYING:
		return "Carrying a load. He starts with less in his legs. Lighter game time or a week out of seniors eases the load."
	return "Fresh. Ready for his usual game time."


## Load he sheds each week: more with higher endurance, less for each year past 29 (up to 8).
static func recovery(p: Dictionary) -> float:
	# Endurance: how fast he recovers his legs (RATING_REBUILD §2). 10.0 when this
	# read the old Durability, which averaged 20 points higher (2026 lists); 12.0
	# before the 40/30/30 blend (director 2026-11-27) lifted a side's 18 from 54.5
	# to 57.5, so an average side recovers as before.
	var endurance := clampf(float((p.get("attr", {}) as Dictionary).get("endurance", 70.0)), 0.0, 100.0)
	var veteran := clampf(float(p.get("age", 25.0)) - 29.0, 0.0, 8.0)
	return 11.7 + endurance * 0.10 - veteran * 0.5


## Byes, omitted players and injured players all get the same week's
## recovery. Omitted players still have their existing reserves development;
## this models the extra load of senior football, not a second reserves sim.
static func advance_week(lists: Dictionary, results: Array, week: String,
		recovery_mults: Dictionary = {}) -> void:
	var effort := {}
	for res in results:
		for id in res.get("exertion", {}):
			effort[str(id)] = float(effort.get(str(id), 0.0)) + float(res["exertion"][id])
	for code in lists:
		var recovery_mult := float(recovery_mults.get(code, 1.0))
		for p in lists[code]:
			if str(p.get("workload_week", "")) == week:
				continue
			var training := 6.0 if bool(p.get("heavy_legs", false)) else 0.0
			# High-performance funding changes ordinary week-to-week recovery;
			# an explicit fresh/rest week keeps its existing extra recovery.
			var recover := recovery(p) * recovery_mult \
					+ (8.0 if bool(p.get("fresh", false)) else 0.0)
			p["workload"] = clampf(value(p) * WEEK_CARRY
					+ maxf(0.0, float(effort.get(str(p["id"]), 0.0))) * EFFORT_LOAD
					+ training - recover, 0.0, MAX_LOAD)
			p["workload_week"] = week


## Clears every player's load on every list.
static func reset(lists: Dictionary) -> void:
	for code in lists:
		for p in lists[code]:
			p.erase("workload")
			p.erase("workload_week")
