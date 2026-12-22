class_name Conditioning
extends RefCounted
## Season conditioning (season fitness spec, director 2026-10-11). Each club
## runs a season plan; it shapes one club-level curve over the season, from
## -1 (building hard: heavier legs, more soft-tissue risk) to +1 (at its
## peak: fresher legs, fewer soft-tissue injuries). Steady is 0 every week,
## exactly the game as it was before this existed.
##
## The curve reaches a match only through the stamps GameState writes on each
## player for the week (Workload.cond_cap / drain_mult, Injuries.chance), so
## the finals edge of a well-timed peak is the side's legs and injury list,
## nothing else.
##
## Weeks: 0..23 are the home-and-away rounds (Season.round_index before the
## round is played), 24..28 the finals weeks (wildcard to Grand Final).
##
## The high-performance department (ClubBudget "high_performance") sets how
## high the peak goes and how precisely it lands: each season the real peak
## sits a seeded number of weeks early or late, wider for a cheaper
## department. The planned curve is what the club aims at; the actual curve
## is what it gets.

## The season plans a club may run: peak, steady, fast and develop.
const PLANS := ["peak", "steady", "fast", "develop"]
## The plan a season starts on when none (or an unknown one) is given: steady.
const DEFAULT_PLAN := "steady"
## Each plan's name as the plan screens show it.
const PLAN_LABEL := {
	"peak": "Peak for September",
	"steady": "Steady all year",
	"fast": "Fast start",
	"develop": "Develop and manage",
}

## The first finals week (week 24, the wildcard week).
const FINALS_FIRST := 24
## The last week of the season (week 28, the Grand Final).
const LAST_WEEK := 28
## Where each plan aims its peak (week), and how wide the top is either side.
const PEAK_WEEK := {"peak": 26, "fast": 3}
## How many weeks either side of the aimed week the plan stays at its top (see the comment above PEAK_WEEK).
const PLATEAU := 2
## Fall per week away from the plateau, and the floor while building.
const SLOPE := 0.12
## The lowest the curve falls while building, -0.5 (see the comment above SLOPE).
const BUILD_FLOOR := -0.5
## Develop and manage: a steady small deficit (managed game time).
const DEVELOP_LEVEL := -0.3

## By high-performance level (Minimal, Standard, Strong, Elite): how much of
## the full peak height the department reaches, and the spread (weeks) of
## where it actually lands.
const PEAK_HEIGHT := [0.6, 0.8, 0.9, 1.0]
## The spread, in weeks, of where the real peak lands, by department level (see the comment above PEAK_HEIGHT).
const TIMING_SD := [4.0, 3.0, 2.0, 1.0]

## Revising the plan late costs part of the build: the new peak's height is
## scaled by the weeks left before it over this many (a pre-season choice
## gets all of it).
const BUILD_LEAD := 20.0

## How the curve reaches a match, sized from the Step 0 sensitivity audit
## (tools/audit/conditioning_impl.gd sens; paired matches, every home player
## stamped, n=1500 an arm): tiring x1.15 cost 2.30 +- 0.96 points a match,
## 4 legs off the cap 3.13 +- 0.99, 12 off 5.00 +- 1.06; injury risk x1.25
## added 0.18 +- 0.03 injuries a match. At the peak (c = 1) a side tires 15%
## slower; building hard (c = -0.5) it tires 7.5% faster with 2 legs off the
## cap. See docs/research/SEASON_FITNESS_AUDIT.md.
const DRAIN_K := 0.15        # tiring rate x(1 - DRAIN_K * c)
## Legs taken off the energy cap at a curve of -1, scaled down for a shallower build (see the comment above DRAIN_K).
const CAP_K := 4.0           # legs off the energy cap at c = -1
## At a peak (c > 0) the cap gets back up to RESTORE_K legs that the season's
## workload took off it (Workload.energy_cap never goes above 100), so the
## upside shows where it matters: in loaded legs late in the season.
const RESTORE_K := 8.0
## How much the curve moves soft-tissue risk: the risk is scaled by 1 minus INJURY_K times the curve (reversed for develop).
const INJURY_K := 0.25       # soft-tissue risk x(1 - INJURY_K * c)
## Develop and manage: extra development XP for players 22 and under (no
## extra room: there is no season ceiling now, director 2026-11-17).
const DEVELOP_XP := 0.15


## Whether `plan` is one of the four season plans.
static func valid_plan(plan: String) -> bool:
	return PLANS.has(plan)


## A fresh season's record for one club: the plan chosen at week 0 and this
## season's timing offset (seeded, so a reload replays it).
static func new_season(plan: String, year: int, club: String, hp_level: int, seed: int) -> Dictionary:
	return {"year": year, "changes": [[0, plan if valid_plan(plan) else DEFAULT_PLAN]],
		"offset": timing_offset(year, club, hp_level, seed)}


## This season's seeded timing offset in weeks for a club: a normal roll with the department's spread, held within two spreads either side.
static func timing_offset(year: int, club: String, hp_level: int, seed: int) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["conditioning", seed, year, club])
	var sd := float(TIMING_SD[ClubBudget.clamp_level(hp_level)])
	return clampi(roundi(rng.randfn(0.0, sd)), -roundi(2.0 * sd), roundi(2.0 * sd))


## The plan in force at week `w`.
static func plan_at(rec: Dictionary, w: int) -> String:
	var plan := DEFAULT_PLAN
	for ch in rec.get("changes", []):
		if int(ch[0]) <= w:
			plan = str(ch[1])
	return plan


## The week the plan in force at `w` was chosen.
static func chosen_at(rec: Dictionary, w: int) -> int:
	var at := 0
	for ch in rec.get("changes", []):
		if int(ch[0]) <= w:
			at = int(ch[0])
	return at


## Record a plan change from week `w` on. Returns the updated record.
static func revise(rec: Dictionary, w: int, plan: String) -> Dictionary:
	if not valid_plan(plan):
		return rec
	var out := rec.duplicate(true)
	var changes: Array = out.get("changes", [])
	changes = changes.filter(func(ch): return int(ch[0]) < w)
	# Keeping the plan already in force restarts nothing: only a real change
	# costs part of the build.
	if changes.is_empty() or str(changes[changes.size() - 1][1]) != plan:
		changes.append([w, plan])
	out["changes"] = changes
	return out


## A plan's shape on its own: what the club aims at, before the department's
## height and timing.
static func shape(plan: String, w: int, peak_w: int) -> float:
	if plan == "develop":
		return DEVELOP_LEVEL
	if not PEAK_WEEK.has(plan):
		return 0.0
	var away := maxi(0, absi(w - peak_w) - PLATEAU)
	return maxf(BUILD_FLOOR, 1.0 - SLOPE * float(away))


## The planned curve at week `w`: the plan in force, at full height, on time,
## scaled for a late change.
static func planned(rec: Dictionary, w: int) -> float:
	return _value(rec, w, 0, 1.0)


## The actual curve at week `w`: the department's height and this season's
## timing offset.
static func actual(rec: Dictionary, w: int, hp_level: int) -> float:
	return _value(rec, w, int(rec.get("offset", 0)), float(PEAK_HEIGHT[ClubBudget.clamp_level(hp_level)]))


## The curve at week `w` for the plan in force: a plan with no peak gives its flat shape; a peak plan is shifted by `offset`, and its positive part is scaled by `height` and by the share of the build left when the plan was chosen.
static func _value(rec: Dictionary, w: int, offset: int, height: float) -> float:
	var plan := plan_at(rec, w)
	if not PEAK_WEEK.has(plan):
		return shape(plan, w, 0)
	var peak_w := int(PEAK_WEEK[plan])
	var c := shape(plan, w, peak_w + offset)
	if c > 0.0:
		c *= height * build_share(peak_w, chosen_at(rec, w))
	return c


## The share of a peak's height a plan chosen at week `from` can still build.
static func build_share(peak_w: int, from: int) -> float:
	if from <= 0:
		return 1.0
	return clampf(float(peak_w - from) / BUILD_LEAD, 0.0, 1.0)


## What the curve does to one player this week. Empty for a neutral week, so
## an unstamped player is exactly the pre-conditioning game.
## Develop and manage holds players short of their best legs, but managed
## loads are the point of it: its soft-tissue risk goes down, not up.
static func stamps(c: float, plan := "") -> Dictionary:
	if is_zero_approx(c):
		return {}
	var injury := 1.0 - INJURY_K * c
	if plan == "develop":
		injury = 1.0 + INJURY_K * c
	return {
		"cond_drain": 1.0 - DRAIN_K * c,
		"cond_cap": CAP_K * maxf(0.0, -c) - RESTORE_K * maxf(0.0, c),
		"cond_injury": injury,
	}


## The keys stamps writes on a player, cleared before each new stamp.
const STAMP_KEYS := ["cond_drain", "cond_cap", "cond_injury"]


## Stamps every player in `list` for the week: clears the old stamp keys, then writes this curve's stamps (none for a neutral week).
static func stamp_list(list: Array, c: float, plan := "") -> void:
	var st := stamps(c, plan)
	for p in list:
		for k in STAMP_KEYS:
			p.erase(k)
		for k in st:
			p[k] = st[k]


## Development XP multiplier for a player under a plan.
static func xp_mult(plan: String, p: Dictionary) -> float:
	if plan == "develop" and float(p.get("age", 25.0)) <= ClubBudget.YOUNG_AGE:
		return 1.0 + DEVELOP_XP
	return 1.0


## What an AI club runs, from where it is in its cycle (TradeValue.phase):
## contenders peak for September, rebuilders develop, the rest stay steady.
static func ai_plan(phase: String) -> String:
	if phase == "contending":
		return "peak"
	if phase == "rebuilding":
		return "develop"
	return "steady"


## The weeks a coach may revise the plan: the pre-season (week 0), the club's
## bye, round 14 (week 13) and the last month (week 20).
const ROUND_14 := 13
## The last-month revision week (week 20; see the comment above ROUND_14).
const LAST_MONTH := 20


## The weeks a coach may revise the plan, in order: week 0, round 14, the last month and the club's bye when it falls on another week.
static func revision_weeks(bye_w: int) -> Array:
	var out := [0, ROUND_14, LAST_MONTH]
	if bye_w > 0 and not out.has(bye_w):
		out.append(bye_w)
	out.sort()
	return out


# ---------------------------------------------------------------------------
# In words (the plan screens): the season line in football words; each plan
# and the department with their sizes and odds as percentages (plan_effect).
# ---------------------------------------------------------------------------
## Where each month starts, in weeks (the first rounds are March; the finals
## are September).
const MONTH_STARTS := [[0, "March"], [3, "April"], [7, "May"], [11, "June"],
		[15, "July"], [19, "August"], [24, "September"]]


## The month a week falls in, by MONTH_STARTS.
static func month_of_week(w: int) -> String:
	var name := "March"
	for m in MONTH_STARTS:
		if w >= int(m[0]):
			name = str(m[1])
	return name


## The week the plan in force at `w` really peaks (its aim and this season's
## timing), or -1 for a plan with no peak.
static func peak_week(rec: Dictionary, w: int) -> int:
	var plan := plan_at(rec, w)
	if not PEAK_WEEK.has(plan):
		return -1
	return int(PEAK_WEEK[plan]) + int(rec.get("offset", 0))


## Where the club stands, in a line: "Building, peak due in August".
static func status_words(rec: Dictionary, w: int) -> String:
	var plan := plan_at(rec, w)
	if plan == "develop":
		return "Managing loads, developing the young players"
	var pw := peak_week(rec, w)
	if pw < 0:
		return "Steady, no peak planned"
	if w > pw + PLATEAU:
		return "Peak is behind you"
	if w >= pw - PLATEAU:
		return "Peaking now"
	var c := shape(plan, w, pw)
	var when := "peak due in %s" % month_of_week(pw)
	return ("Building, " if c <= 0.0 else "Coming into form, ") + when


## The plan's line on the fitness screens (status_words). The pre-season's
## fitness base went with the rework (director, 2026-11-17: the running weeks
## a plan needs are booked in, so it cannot fall short).
static func status_line(rec: Dictionary, w: int) -> String:
	return status_words(rec, w)


## What a coach may do at a revision week, said as when it is.
static func revision_name(w: int, bye_w: int) -> String:
	if w == 0:
		return "the pre-season"
	if w == bye_w:
		return "the bye"
	if w == ROUND_14:
		return "round 14"
	return "the last month"


## When the plan can next be changed after week `w` ("" when there is no
## chance left): "round 14", "the last month".
static func next_revision_name(w: int, bye_w: int) -> String:
	for rw in revision_weeks(bye_w):
		if int(rw) > w:
			return revision_name(int(rw), bye_w)
	return ""


## What choosing `plan` at week `w` costs, if it costs anything, in a line.
static func late_cost(plan: String, w: int, _bye_w: int) -> String:
	if w <= 0:
		return ""
	if PEAK_WEEK.has(plan):
		var share := build_share(int(PEAK_WEEK[plan]), w)
		if share <= 0.0:
			return "Too late to build a peak this year."
		return "Changing now leaves less time to build, so the peak comes lower."
	return ""


## What each plan does, for the picker (bible §4, director 2026-10-18: every
## option says what it does for you and what it costs, with the size and the
## odds, as percentages, never which is better). Every figure is worked out
## here from the constants the curve and the stamps use, at the club's
## high-performance level, so the words cannot drift from the rules. The
## templates carry no figure of their own (tests/test_fitness.gd checks).
const PLAN_UP_PEAK := "Gain: at its best in %s the side tires %s slower, has %s fewer soft-tissue injuries and up to %s more in the legs."
## Peak for September's cost line: the month it is still building hardest, and how much faster it tires, legs lost and extra soft-tissue risk.
const PLAN_DOWN_PEAK := "Consequence: building through to %s it tires %s faster, has %s less in the legs and %s more soft-tissue injuries."
## Fast start's gain line: the months it is at its best, how much slower it tires and the soft-tissue injuries saved.
const PLAN_UP_FAST := "Gain: at its best in %s the side tires %s slower and has %s fewer soft-tissue injuries."
## Fast start's cost line: the month it turns heavier than steady, and how much faster it tires, legs lost and extra soft-tissue risk from then on.
const PLAN_DOWN_FAST := "Consequence: from %s on, and through September, it tires up to %s faster, has up to %s less in the legs and up to %s more soft-tissue injuries."
## The timing odds line: the plateau in weeks and the share of seasons the peak lands within it.
const PLAN_ODDS := "The peak lands within %d weeks of plan about %s of the time; otherwise it comes early or late."
## The timing odds line for a department whose peak always lands on time.
const PLAN_ODDS_SURE := "The peak lands within %d weeks of plan every season."
## Steady all year's gain line.
const PLAN_UP_STEADY := "Gain: the same legs every week, with no heavy weeks and no extra soft-tissue risk."
## Steady all year's cost line.
const PLAN_DOWN_STEADY := "Consequence: no peak, so the side is no fresher in September than in March."
## Develop and manage's gain line: the age cut, the extra development and the soft-tissue injuries saved.
const PLAN_UP_DEVELOP := "Gain: players %d and under earn %s more development. %s fewer soft-tissue injuries all year."
## Develop and manage's cost line: how much faster the side tires and the legs it loses all year.
const PLAN_DOWN_DEVELOP := "Consequence: all year the side tires %s faster and has %s less in the legs."
## Develop and manage also sets the match-day rotations (MatchSim.auto_rotation
## puts the club on "hard", every other plan on "normal"): the legs each
## player rests at, from MatchSim.ROTATION_POLICIES, and the two days the
## plan does not decide them (T1.R26 M4; the rotation call itself was cut,
## director 2026-11-03, so this plan is where the coach still sets them).
const PLAN_ROTATE_GAIN := "Gain: in a match our players rest once their legs drop to %s, not %s, so the side on the ground is fresher."
## The rotation cost line: the star cut-off and the legs the best players rest at under this plan and under the others.
const PLAN_ROTATE_COST := "Consequence: our best players (OVR %d and up) rest at %s, not %s, so they play less of the match."
## The line for the days the plan does not decide: a hot day, and a close last quarter where the best stay on longer.
const PLAN_ROTATE_DAYS := "A hot day rests every plan at these marks. A last quarter within %d points keeps every plan's best on down to %s."


## What Develop and manage does to the rotations, against every other plan:
## a gain line, a cost line and the days the plan does not decide.
static func rotation_lines() -> PackedStringArray:
	var managed: Dictionary = MatchSim.ROTATION_POLICIES["hard"]
	var usual: Dictionary = MatchSim.ROTATION_POLICIES["normal"]
	var ridden: Dictionary = MatchSim.ROTATION_POLICIES["stars"]
	return PackedStringArray([
		PLAN_ROTATE_GAIN % [legs_pct(float(managed["role"])), legs_pct(float(usual["role"]))],
		PLAN_ROTATE_COST % [MatchSim.STAR_OVR, legs_pct(float(managed["star"])), legs_pct(float(usual["star"]))],
		PLAN_ROTATE_DAYS % [MatchSim.AUTO_RIDE_MARGIN, legs_pct(float(ridden["star"]))],
	])


## A share as a percentage, as the plan screens say it: "12%", "7.5%".
static func pct(share: float) -> String:
	var v := share * 100.0
	if absf(v - roundf(v)) < 0.05:
		return "%d%%" % roundi(v)
	return "%.1f%%" % v


## Legs, which run 0 to 100: "6%".
static func legs_pct(legs: float) -> String:
	return "%d%%" % roundi(legs)


## The share of seasons the peak lands within the plateau (PLATEAU weeks
## either side of the plan), for a department level: from the very draw
## timing_offset makes (a normal spread of TIMING_SD weeks, rounded to a week
## and held within two spreads). Certain when the hold is inside the plateau.
static func on_time_share(hp_level: int) -> float:
	var sd := float(TIMING_SD[ClubBudget.clamp_level(hp_level)])
	if PLATEAU >= roundi(2.0 * sd):
		return 1.0
	# A draw x rounds to within PLATEAU weeks when |x| < PLATEAU + 0.5.
	return _erf((float(PLATEAU) + 0.5) / (sd * sqrt(2.0)))


## The error function (Abramowitz and Stegun 7.1.26, good to 1.5e-7).
static func _erf(x: float) -> float:
	var sgn := 1.0 if x >= 0.0 else -1.0
	var a := absf(x)
	var t := 1.0 / (1.0 + 0.3275911 * a)
	var poly := ((((1.061405429 * t - 1.453152027) * t + 1.421413741) * t - 0.284496736) * t + 0.254829592) * t
	return sgn * (1.0 - poly * exp(-a * a))


## The timing odds as a percentage, or "" when the peak always lands on time.
static func on_time_pct(hp_level: int) -> String:
	var share := on_time_share(hp_level)
	return "" if share >= 1.0 else "%d%%" % roundi(share * 100.0)


## The timing odds in a line, for a department level.
static func odds_words(hp_level: int) -> String:
	var p := on_time_pct(hp_level)
	if p == "":
		return PLAN_ODDS_SURE % PLATEAU
	return PLAN_ODDS % [PLATEAU, p]


## The months a peak aimed at `peak_w` sits at its best: "September",
## "March and April".
static func _best_months(peak_w: int) -> String:
	var a := month_of_week(maxi(0, peak_w - PLATEAU))
	var b := month_of_week(mini(LAST_WEEK, peak_w + PLATEAU))
	return a if a == b else "%s and %s" % [a, b]


## The last week Peak for September is still building at full depth.
static func _deep_week() -> int:
	var pw := int(PEAK_WEEK["peak"])
	var deep := 0
	for w in range(pw + 1):
		if shape("peak", w, pw) <= BUILD_FLOOR:
			deep = w
	return deep


## The first week after Fast start's early peak that the side is heavier than steady.
static func _heavy_week() -> int:
	var fw := int(PEAK_WEEK["fast"])
	var heavy := LAST_WEEK
	for w in range(LAST_WEEK, fw, -1):
		if shape("fast", w, fw) < 0.0:
			heavy = w
	return heavy


## What `plan` does at a department level: its gain and its cost, one line
## each (director 2026-11-10: "Gain / Cost everywhere", odds inside the line),
## the odds a peak lands on time inside the gain line.
static func plan_effect(plan: String, hp_level: int) -> String:
	var h := float(PEAK_HEIGHT[ClubBudget.clamp_level(hp_level)])
	var b := -BUILD_FLOOR
	var lines: PackedStringArray = []
	match plan:
		"peak":
			lines.append(PLAN_UP_PEAK % [_best_months(int(PEAK_WEEK["peak"])), pct(DRAIN_K * h), pct(INJURY_K * h), legs_pct(RESTORE_K * h)] + " " + odds_words(hp_level))
			lines.append(PLAN_DOWN_PEAK % [month_of_week(_deep_week()), pct(DRAIN_K * b), legs_pct(CAP_K * b), pct(INJURY_K * b)])
		"fast":
			lines.append(PLAN_UP_FAST % [_best_months(int(PEAK_WEEK["fast"])), pct(DRAIN_K * h), pct(INJURY_K * h)] + " " + odds_words(hp_level))
			lines.append(PLAN_DOWN_FAST % [month_of_week(_heavy_week()), pct(DRAIN_K * b), legs_pct(CAP_K * b), pct(INJURY_K * b)])
		"steady":
			lines.append(PLAN_UP_STEADY)
			lines.append(PLAN_DOWN_STEADY)
		"develop":
			var d := -DEVELOP_LEVEL
			# The age cut is the one xp_mult uses (ClubBudget.YOUNG_AGE).
			lines.append(PLAN_UP_DEVELOP % [int(ClubBudget.YOUNG_AGE), pct(DEVELOP_XP),
					pct(INJURY_K * d)])
			lines.append(PLAN_DOWN_DEVELOP % [pct(DRAIN_K * d), legs_pct(CAP_K * d)])
			lines.append_array(rotation_lines())
	return "\n".join(lines)


## plan_effect set out for the eye: the same sizes and odds from the same constants, one
## thing a line. {"gain": [[what, words, when], ...], "cost": [...], "gain_when": "In
## September", "cost_when": "Building through to June", "note"}; `what` is what the line is about
## (StakeIcons.OF) and `note` the days the plan does not decide ("" for most).
static func plan_facts(plan: String, hp_level: int) -> Dictionary:
	var h := float(PEAK_HEIGHT[ClubBudget.clamp_level(hp_level)])
	var b := -BUILD_FLOOR
	match plan:
		"peak":
			return {
				"gain_when": "In %s" % _best_months(int(PEAK_WEEK["peak"])),
				"gain": [["slow~", "Tires %s slower" % pct(DRAIN_K * h), ""],
						["injury", "%s fewer soft-tissue injuries" % pct(INJURY_K * h), ""],
						["legs", "Up to %s more in the legs" % legs_pct(RESTORE_K * h), ""], _odds_fact(hp_level)],
				"cost_when": "Building through to %s" % month_of_week(_deep_week()),
				"cost": [["slow~", "Tires %s faster" % pct(DRAIN_K * b), ""],
						["injury", "%s more soft-tissue injuries" % pct(INJURY_K * b), ""],
						["legs", "%s less in the legs" % legs_pct(CAP_K * b), ""]],
				"note": "",
			}
		"fast":
			return {
				"gain_when": "In %s" % _best_months(int(PEAK_WEEK["fast"])),
				"gain": [["slow~", "Tires %s slower" % pct(DRAIN_K * h), ""],
						["injury", "%s fewer soft-tissue injuries" % pct(INJURY_K * h), ""], _odds_fact(hp_level)],
				"cost_when": "From %s through September" % month_of_week(_heavy_week()),
				"cost": [["slow~", "Tires up to %s faster" % pct(DRAIN_K * b), ""],
						["injury", "Up to %s more soft-tissue injuries" % pct(INJURY_K * b), ""],
						["legs", "Up to %s less in the legs" % legs_pct(CAP_K * b), ""]],
				"note": "",
			}
		"develop":
			var d := -DEVELOP_LEVEL
			var managed: Dictionary = MatchSim.ROTATION_POLICIES["hard"]
			var usual: Dictionary = MatchSim.ROTATION_POLICIES["normal"]
			return {
				"gain_when": "All year",
				"gain": [["development", "%s more development" % pct(DEVELOP_XP), "Players %d and under" % int(ClubBudget.YOUNG_AGE)],
						["injury", "%s fewer soft-tissue injuries" % pct(INJURY_K * d), ""],
						["role", "Players rest at %s legs, not %s" % [legs_pct(float(managed["role"])), legs_pct(float(usual["role"]))],
								"So the side on the ground is fresher"]],
				"cost_when": "All year",
				"cost": [["slow~", "Tires %s faster" % pct(DRAIN_K * d), ""],
						["legs", "%s less in the legs" % legs_pct(CAP_K * d), ""],
						["role", "Our best rest at %s, not %s" % [legs_pct(float(managed["star"])), legs_pct(float(usual["star"]))],
								"OVR %d and up: they play less of the match" % MatchSim.STAR_OVR]],
				"note": rotation_lines()[2],
			}
	return {
		"gain_when": "All year",
		"gain": [["legs", "The same legs every week", "No heavy weeks, no extra soft-tissue risk"]],
		"cost_when": "All year",
		"cost": [["development-", "No peak", "No fresher in September than in March"]],
		"note": "",
	}


## The odds a peak lands on time (odds_words) as one of plan_facts' lines.
static func _odds_fact(hp_level: int) -> Array:
	var p := on_time_pct(hp_level)
	if p == "":
		return ["other", "Peaks on time every season", "Within %d weeks of plan" % PLATEAU]
	return ["other", "%s chance it peaks on time" % p, "Within %d weeks of plan, or else early or late" % PLATEAU]


## What the high-performance department does at a level (the Club budget):
## how fast legs recover, how high a planned peak goes and how often it lands
## on time, how much of a game plan's edge the players carry out (the old
## Football department line, row 99), and what the level costs against Standard.
const HP_RECOVERY_UP := "Legs recover %s faster each week than at Standard."
## The recovery line for a department below Standard.
const HP_RECOVERY_DOWN := "Legs recover %s slower each week than at Standard."
## The recovery line at Standard.
const HP_RECOVERY_EVEN := "Legs recover at the normal rate."
## The peak line: the share of full height reached, the plateau in weeks and the timing odds words.
const HP_PEAK := "A planned peak reaches %s of its full height and lands within %d weeks of plan %s."
## The timing odds words when the peak can miss.
const HP_ODDS := "about %s of the time"
## The timing odds words when the peak always lands on time.
const HP_ODDS_SURE := "every season"
## The game plan line for a department above Standard.
const HP_PLAN_UP := "Any game plan but Balanced gives %s more of what it is built for than at Standard."
## The game plan line for a department below Standard.
const HP_PLAN_DOWN := "Any game plan but Balanced gives %s less of what it is built for than at Standard."
## The game plan line at Standard.
const HP_PLAN_EVEN := "Game plans give what they are built for."
## The cost line for a department dearer than Standard.
const HP_COST_MORE := "%s more than Standard, taken from the other departments."
## The cost line for a department cheaper than Standard.
const HP_COST_LESS := "Frees %s for the other departments."
## The cost line at Standard: the level's own cost.
const HP_COST_EVEN := "%s, an even share of the budget."


## The high-performance department at a level as a gain line and a cost line: recovery, the peak and the game plan edge are the gain and the money the cost; below Standard the two swap.
static func department_words(hp_level: int) -> String:
	var level := ClubBudget.clamp_level(hp_level)
	var r := ClubBudget.recovery_mult(level) - 1.0
	var recovery := HP_RECOVERY_EVEN
	if r > 0.0001:
		recovery = HP_RECOVERY_UP % pct(r)
	elif r < -0.0001:
		recovery = HP_RECOVERY_DOWN % pct(-r)
	var p := on_time_pct(level)
	var odds := HP_ODDS_SURE if p == "" else HP_ODDS % p
	var peak := HP_PEAK % [pct(float(PEAK_HEIGHT[level])), PLATEAU, odds]
	var t := ClubBudget.tactics_mult(level) - 1.0
	var plan := HP_PLAN_EVEN
	if t > 0.0001:
		plan = HP_PLAN_UP % pct(t)
	elif t < -0.0001:
		plan = HP_PLAN_DOWN % pct(-t)
	var diff := ClubBudget.cost_m(level) - ClubBudget.cost_m(ClubBudget.STANDARD)
	var cost := HP_COST_EVEN % ClubBudget.money_m(ClubBudget.cost_m(level))
	if diff > 0.001:
		cost = HP_COST_MORE % ClubBudget.money_m(diff)
	elif diff < -0.001:
		cost = HP_COST_LESS % ClubBudget.money_m(-diff)
	# Gain / Cost (director 2026-11-10): what the level buys is its gain and
	# what it gives up, money or legs, its cost. Below Standard the money it
	# frees is the gain and the weaker department the cost.
	var gains: PackedStringArray = [recovery, peak, plan]
	var costs: PackedStringArray = [cost]
	if level < ClubBudget.STANDARD:
		gains = [cost]
		costs = [recovery, peak, plan]
	return "%s\n%s" % [GateOdds.gain(" ".join(gains)), GateOdds.cost(" ".join(costs))]


## The plan sheet's department line: whose level the sizes and odds above are for.
const PLAN_DEPARTMENT := "Sizes and odds are for your %s high-performance department: a planned peak reaches %s of its full height."


## The plan sheet's department line for a level: its name and the share of full peak height it reaches.
static func department_line(hp_level: int) -> String:
	var level := ClubBudget.clamp_level(hp_level)
	return PLAN_DEPARTMENT % [ClubBudget.level_label(level), pct(float(PEAK_HEIGHT[level]))]
