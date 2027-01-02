class_name CoachEffects
extends RefCounted
## What the coaching staff does on the field (Coaching Phase 5). Three small,
## capped modifiers, all read straight from the coach records - nothing is
## stored, so older saves need nothing:
##
##   Teaching        -> match XP (the one place XP is paid, GameState._grant_xp)
##   Tactics         -> how well a game plan is executed, and how sharply an
##                      AI club reads the match when it picks its plan
##   Man-management  -> how much being left out hurts a player's morale
##
## And two from the office (director, 2026-12-30, "Set them up this way"):
##
##   List manager              -> what the club's own players ask to re-sign
##   Head of high performance  -> how fast its players recover between games
##
## Each works from the coaches in the jobs that fit it, not one staff total:
## the forwards coach teaches the forwards, the development coach the kids
## and the reserves. A coach's skill is centred on 70 (a Good coach adds
## nothing); a vacant job counts as a weak one.

## Skill -> -0.75 .. +1.0 around a Good (70) coach.
static func level(v: float) -> float:
	return clampf((v - 70.0) / 20.0, -0.75, 1.0)


## The skill and fit a vacant job counts as.
const VACANT := 58.0


## The skill key of the coach in job; VACANT when the job is empty.
static func _skill(staff: Dictionary, job: String, key: String) -> float:
	var c: Dictionary = staff.get(job, {})
	return float((c.get("skills", {}) as Dictionary).get(key, VACANT)) if not c.is_empty() else VACANT


## The fit of the coach in job; VACANT when the job is empty.
static func _fit(staff: Dictionary, job: String) -> float:
	var c: Dictionary = staff.get(job, {})
	return Coaches.role_fit(c, job) if not c.is_empty() else VACANT


## The line coach for a player: midfield & ruck for mids and rucks.
static func line_job(p: Dictionary) -> String:
	match str(p.get("role", "")):
		"FWD":
			return "FWD"
		"DEF":
			return "DEF"
	return "MID"


# ---------------------------------------------------------------------------
# Teaching
# ---------------------------------------------------------------------------
## Development from his line coach at full level.
const TEACH_LINE := 0.06     # his line coach, by fit for the job
## Development from the development coach for kids and reserves at full level.
const TEACH_DEV := 0.05      # the development coach, for kids and the reserves
## Development from the development coach for older players at full level.
const TEACH_DEV_OTHER := 0.02
## Development from the senior assistant at full level.
const TEACH_SA := 0.02       # the senior assistant, a little for everyone
## The lowest total development change.
const TEACH_MIN := -0.05
## The highest total development change.
const TEACH_MAX := 0.10
## The oldest a player counts as a kid.
const YOUNG := 22.0
## The grade words' cut-offs (Coaches.GRADES); a test holds them equal.
const GOOD_CUT := 68.0
## Where Strong starts.
const STRONG_CUT := 78.0

## A teacher's XP level follows his grade word (4.Q1): Fair (under 68) takes
## XP away, Good (68-77) leaves it as it was, Strong (78+) adds. Outside the
## Good band the curve is the usual level().
static func teach_level(v: float) -> float:
	if v >= GOOD_CUT and v < STRONG_CUT:
		return 0.0
	return level(v)

## Multiplier on one player's match XP: 0.95 .. 1.10.
static func xp_mult(staff: Dictionary, p: Dictionary, on_ground: bool) -> float:
	var young := float(p.get("age", 25.0)) <= YOUNG or not on_ground
	var b := TEACH_LINE * teach_level(_fit(staff, line_job(p)))
	b += (TEACH_DEV if young else TEACH_DEV_OTHER) * teach_level(_fit(staff, "DEV"))
	b += TEACH_SA * teach_level(_skill(staff, "SA", "teach"))
	return 1.0 + clampf(b, TEACH_MIN, TEACH_MAX)


## Teaching no longer moves a player's season training ceiling (director,
## 4.Q1, 2026-11-04): "Teaching is XP scaling, not the season-ceiling point."
## Kept as a neutral step (there is no season ceiling now, director 2026-11-17).
static func teach_step(_staff: Dictionary, _p: Dictionary) -> int:
	return 0


# ---------------------------------------------------------------------------
# Tactics
# ---------------------------------------------------------------------------
## Game-plan execution at full tactics level.
const EXEC_RANGE := 0.25     # a plan's upside scaled 0.81 .. 1.25

## The club's tactical brain: the senior coach and his assistant. At your
## club you are the senior coach, so it is your assistant's.
static func tactics_skill(staff: Dictionary, mine: bool) -> float:
	if mine:
		return _skill(staff, "SA", "tactics")
	return 0.6 * _skill(staff, "SC", "tactics") + 0.4 * _skill(staff, "SA", "tactics")


## {exec, read}: exec scales how much a plan's upside gives (its costs are
## the plan's own);
## read (-0.75 .. 1) is how sharply an AI club reads the match.
static func tactics(staff: Dictionary, mine: bool) -> Dictionary:
	var l := level(tactics_skill(staff, mine))
	return {"exec": 1.0 + EXEC_RANGE * l, "read": l}


## Every club's tactics for the round's matches, derived fresh from the
## records (never saved). Empty outside a career: matches play as before.
static var table := {}


## Builds every club's coaching effects row from its staff; an AI club's senior coach's style is fixed on his record, and the Philosophical archetype is kept for your club and any club with a senior coach.
static func set_table(coaches: Dictionary, clubs: Array, my_club: String) -> void:
	table = {}
	var by := staffs(coaches)
	for club in clubs:
		var staff: Dictionary = by.get(club, {})
		# An AI club's senior coach's tendency, kept on his record from now.
		var sc: Dictionary = staff.get("SC", {})
		if club != my_club and not sc.is_empty():
			Coaches.style(sc)
		table[club] = row(staff, club == my_club)
		if club == my_club or not sc.is_empty():
			table[club]["arch_p"] = philosophical(staff, club == my_club)


## The senior coach's Philosophical archetype (row 119) from a club's staff
## (staffs): yours is held in your record; a rival's comes from his own (it
## moves with him). "" for none. Off match day (pre-season training, practice
## matches) read this, not the table: the table is the round's, and a career
## loaded since has none until its next round.
static func philosophical(staff: Dictionary, mine: bool) -> String:
	if mine:
		return str((my_arch.get("held", {}) as Dictionary).get("p", ""))
	var sc: Dictionary = staff.get("SC", {})
	if sc.is_empty():
		return ""
	return Archetypes.rival_philosophical(Coaches.style_of(sc), sc.get("skills", {}))


## One club's row of the table from its staff (staffs), writing nothing on
## the records: {exec, read, ai, assistant, style}. An AI club's senior
## coach's tendency; yours is you.
static func row(staff: Dictionary, mine: bool) -> Dictionary:
	var t := tactics(staff, mine)
	t["ai"] = not mine
	t["assistant"] = mine
	var sc: Dictionary = staff.get("SC", {})
	t["style"] = Coaches.style_of(sc) if not mine and not sc.is_empty() else "balanced"
	# The man-manager at a quarter-break talk (BreakTalks): you have no grades of
	# your own, so at your club it is your senior assistant's, as with tactics.
	t["manage"] = _skill(staff, "SA" if mine else "SC", "manage")
	return t


## How well each club knows each plan (GameState.plan_known, the same
## dictionary): club -> {plan: fluency}.
static var known := {}

## Each AI club's usual game this season (GameState.rival_plans "usual", the
## same dictionary): club -> plan. Read into the squad (Squad.usual_plan).
static var usual := {}


## Your coach's archetype record (GameState.coach_arch, the same dictionary).
static var my_arch := {}


## A club's senior coach's two archetypes this round: [Strategic, Philosophical]
## ("" for none). A rival's Strategic is the plan his club usually plays.
static func arch_of(code: String) -> Array:
	var t: Dictionary = for_club(code)
	if t.is_empty():
		return ["", ""]
	var s := str(usual.get(code, "")) if bool(t.get("ai", true)) else ""
	var strat := Archetypes.strategic_for_plan(s) if bool(t.get("ai", true)) 			else str((my_arch.get("held", {}) as Dictionary).get("s", ""))
	return [strat, str(t.get("arch_p", ""))]


## The club's effects row, or empty.
static func for_club(code: String) -> Dictionary:
	return table.get(code, {})


## The career's relations (GameState.relations, the same dictionary), for each
## club's culture on match day; empty outside a career, and while the culture
## effects are off (an audit's off arm).
static var relations := {}


## Give a match squad its club's tactics and its Togetherness on match day
## (no-op outside a career).
static func apply(sq: Squad) -> void:
	sq.together = Culture.club_effect(relations, sq.code, "match_contest", "together") 			if not relations.is_empty() else 0.0
	apply_row(sq, for_club(sq.code))


## Give a squad one row of tactics (row): apply's, or a screen's own.
static func apply_row(sq: Squad, t: Dictionary) -> void:
	if t.is_empty():
		return
	sq.usual_plan = str(usual.get(sq.code, "")) if bool(t["ai"]) else ""
	sq.plan_know = {}
	var levels: Dictionary = known.get(sq.code, {})
	for plan in levels:
		sq.plan_know[str(plan)] = PreSeason.familiar_mult(float(levels[plan]))
	sq.tactics_exec = float(t["exec"])
	sq.tactics_read = float(t["read"])
	sq.ai_plans = bool(t["ai"])
	sq.assistant = bool(t.get("assistant", false))
	sq.coach_style = str(t.get("style", "balanced"))
	# A row of a screen's own: your Strategic archetype is in your record; a
	# rival's goes with his usual game, which only the round's table settles.
	var ids := arch_of(sq.code) if for_club(sq.code) == t else [
			"" if bool(t["ai"]) else str((my_arch.get("held", {}) as Dictionary).get("s", "")),
			str(t.get("arch_p", ""))]
	sq.arch = Archetypes.levers(str(ids[0]), str(ids[1]))
	sq.talk_manage = float(t.get("manage", AVERAGE))
	sq.talk_arch = str(ids[1])
	sq.talk_trust = not bool(t["ai"])
	sq.tactics_exec *= float(sq.arch.get("exec", 1.0))


## club -> {job: record}, in one pass over the records.
static func staffs(coaches: Dictionary) -> Dictionary:
	var out := {}
	for cid in coaches:
		var c: Dictionary = coaches[cid]
		if str(c.get("status", "")) != "club":
			continue
		var club := str(c.get("club", ""))
		if not out.has(club):
			out[club] = {}
		out[club][str(c.get("job", ""))] = c
	return out


# ---------------------------------------------------------------------------
# Man-management
# ---------------------------------------------------------------------------
## The most a manager softens a left-out player's morale loss.
const SOFTEN_MAX := 0.40

## How much of the morale a left-out player loses is spared: 0 .. 0.40. A
## poor man-manager spares nothing; he never makes anyone unhappier.
static func soften(staff: Dictionary, p: Dictionary) -> float:
	var m := 0.6 * _skill(staff, "SA", "manage") + 0.4 * _skill(staff, line_job(p), "manage")
	return SOFTEN_MAX * clampf((m - 65.0) / 25.0, 0.0, 1.0)


## A morale loss after the man-management softening (never below 0 lost).
static func softened(loss: int, s: float) -> int:
	return int(round(float(loss) * (1.0 - s)))


# ---------------------------------------------------------------------------
# The office: the list manager and the head of high performance
# ---------------------------------------------------------------------------
## The share an Elite list manager takes off what our players ask to re-sign; a poor
## one adds as much.
const LIST_OFF := 0.03
## How much faster players recover under an Elite head of high performance, and slower
## under a poor one.
const FITNESS_UP := 0.05


## An office skill as -1 .. 1 around an average one (70): 1 where Elite starts (86).
static func office_level(v: float) -> float:
	return clampf((v - AVERAGE) / 16.0, -1.0, 1.0)


## The share off a re-signing at a club with this staff; below 0, it adds.
static func list_off(staff: Dictionary) -> float:
	return LIST_OFF * office_level(_skill(staff, "LM", "list"))


## The multiplier on a week's recovery at a club with this staff.
static func fitness_mult(staff: Dictionary) -> float:
	return 1.0 + FITNESS_UP * office_level(_skill(staff, "HP", "fitness"))


# ---------------------------------------------------------------------------
# A hire's gate: what he would do in the job, against an average coach
# ---------------------------------------------------------------------------
## The skill an average coach has: Good, adding nothing (level 0).
const AVERAGE := 70.0
## Who each line coach teaches.
const LINE_GROUP := {"MID": "midfielders and rucks", "FWD": "forwards", "DEF": "defenders"}


## What `c` would do as your `job` coach, against an average coach in the same
## job with an average staff around both, in the coach's words:
## {"gain": [line, ...], "cost": [line, ...]}, each line one effect and one
## number. Costs include what the market rules hold for him: a well-regarded
## assistant can be offered a step up, and coaches retire from 64. Never empty:
## a side with nothing on it says so.
static func hire_lines(c: Dictionary, job: String, year: int) -> Dictionary:
	var gain := []
	var cost := []
	var add := func(pct: int, up: String, down: String):
		if pct > 0:
			gain.append(up % pct)
		elif pct < 0:
			cost.append(down % -pct)
	match job:
		"MID", "FWD", "DEF":
			var who := str(LINE_GROUP[job])
			add.call(_pct(TEACH_LINE * teach_level(Coaches.role_fit(c, job))),
					"Our %s develop %%d%%%% more each game." % who,
					"Our %s develop %%d%%%% less each game." % who)
			add.call(_pct(_soften_delta(0.4, Coaches.skill(c, "manage"))),
					"Dropped %s lose %%d%%%% less morale." % who,
					"Dropped %s lose %%d%%%% more morale." % who)
		"DEV":
			var l := teach_level(Coaches.role_fit(c, "DEV"))
			add.call(_pct(TEACH_DEV * l), "Our kids and reserves develop %d%% more each game.",
					"Our kids and reserves develop %d%% less each game.")
			add.call(_pct(TEACH_DEV_OTHER * l), "Our older players develop %d%% more each game.",
					"Our older players develop %d%% less each game.")
		"SA":
			add.call(_pct(EXEC_RANGE * level(Coaches.skill(c, "tactics"))),
					"Our game plan's upside is %d%% bigger.", "Our game plan's upside is %d%% smaller.")
			add.call(_pct(_soften_delta(0.6, Coaches.skill(c, "manage"))),
					"Dropped players lose %d%% less morale.", "Dropped players lose %d%% more morale.")
			add.call(_pct(TEACH_SA * teach_level(Coaches.skill(c, "teach"))),
					"The whole list develops %d%% more each game.", "The whole list develops %d%% less each game.")
		"LM":
			add.call(_pct(LIST_OFF * office_level(Coaches.skill(c, "list"))),
					"Our players re-sign for %d%% less.", "Our players re-sign for %d%% more.")
		"HP":
			add.call(_pct(FITNESS_UP * office_level(Coaches.skill(c, "fitness"))),
					"Our players recover %d%% faster between games.", "Our players recover %d%% slower between games.")
	# The market's rules about him.
	var bar := poach_rep(job)
	if bar > 0 and int(c.get("rep", 0)) >= bar:
		cost.append(Coaches.said("Well regarded: rivals may offer him a step up after %d seasons.", c) % CoachMarket.MIN_TENURE)
	var age := CoachMarket.age(c, year + 1)
	if age >= CoachMarket.RETIRE_FROM - 2:
		cost.append(Coaches.said("He is %d: coaches retire from %d.", c) % [age, CoachMarket.RETIRE_FROM])
	if gain.is_empty():
		gain.append("Nothing beyond an average %s." % (Coaches.job_name(job) if Coaches.office(c) != "" else "coach"))
	if cost.is_empty():
		cost.append(Coaches.said("Nothing against him.", c))
	return {"gain": gain, "cost": cost}


## The reputation at which a rival's step up appeals to a coach in your `job`
## (CoachMarket.would_take): a line coach to senior assistant, a development
## coach to a line job, a senior assistant to senior coach (sc_eligible).
static func poach_rep(job: String) -> int:
	match job:
		"SA":
			return 55
		"MID", "FWD", "DEF":
			return CoachMarket.keen_bar("SA")
		"DEV":
			return CoachMarket.keen_bar("MID")
	return 0


## How much more of a dropped player's morale loss he spares than an average
## coach, with `share` his weight in the blend (soften: 0.6 the senior
## assistant, 0.4 the line coach) and an average coach in the other part.
static func _soften_delta(share: float, manage: int) -> float:
	var mine := share * float(manage) + (1.0 - share) * AVERAGE
	var avg := AVERAGE
	return SOFTEN_MAX * (clampf((mine - 65.0) / 25.0, 0.0, 1.0) - clampf((avg - 65.0) / 25.0, 0.0, 1.0))


## v as a whole percentage.
static func _pct(v: float) -> int:
	return int(round(v * 100.0))
