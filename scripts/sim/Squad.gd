class_name Squad
extends RefCounted
## A match-day side: the best 18 of a drafted list plus five on the bench,
## rolled up into the handful of team strengths the match engine actually uses.
##
## Port of tools/sim_harness.py::Squad. The aggregate weights below were tuned
## there against real 2026 team totals - change them in both places.

## The club's name.
var name := ""
## The club's code ("" when none was given).
var code := ""
## The club's whole list the side was picked from.
var list: Array = []
## Whether this is the home side.
var home := false
## The players picked to start on the ground (Ratings.select_side).
var ground: Array = []
## The players picked on the bench (Ratings.select_side).
var bench: Array = []
## The substitute (Legacy seasons that had one, EraRules: 2011-15 and the
## medical substitute of 2021-25): [] or one player, named beside the bench
## and outside the rotation until MatchSim brings him on. [] in the game's
## league, so a 2026 match is as before.
var sub: Array = []
## Team form, -1..1, from recent results (Season.club_form). Set by whoever
## builds the match; 0 is neutral.
var form := 0.0
## The club's Togetherness on match day (row 84, director 2026-11-06): the
## stoppage-win chance it adds (Culture "match_contest": a tight group goes in
## for each other, cliques don't). Set by CoachEffects.apply; 0 is neutral.
var together := 0.0
## From the club's coaches (CoachEffects), set before a match: how well its
## game plan is executed (1.0 = as written), how sharply it reads the match
## (-0.75 .. 1), and whether it picks its own plan each quarter (AI clubs).
var tactics_exec := 1.0
## How sharply the side reads the match, -0.75 to 1 (see the comment above tactics_exec).
var tactics_read := 0.0
## The senior coach's archetype levers (Archetypes.levers, row 119); {} = none.
var arch := {}
## Quarter-break talks (BreakTalks): the club's man-management (your senior
## assistant's, a rival's senior coach's; 70 = Good, no edge), its senior
## coach's Philosophical archetype ("" for none), and whether the trust your
## players hold in you counts (your club only). Set by CoachEffects.apply_row.
var talk_manage := 70.0
## The senior coach's Philosophical archetype for quarter-break talks, "" for none (see the comment above talk_manage).
var talk_arch := ""
## Whether the trust the players hold in you counts in quarter-break talks: true for your club only (see the comment above talk_manage).
var talk_trust := false
## How much of each plan's upside the side keeps for how well it knows the plan
## (plan familiarity, from the pre-season): plan -> 0..1. Empty = every
## plan as written. Worked out before the match starts (CoachEffects.apply).
var plan_know := {}
## True for an AI club: it picks its own plan each quarter (the last item in the comment above tactics_exec, set by CoachEffects).
var ai_plans := false
## An AI club's usual game this season (GameState.rival_plans "usual"): the
## plan its coach settled on at his first match of the year, kept all year.
## "" outside a career or before that match: worked out from the side
## (PlanFit.standing_plan). Set by CoachEffects.apply_row.
var usual_plan := ""
## Your club: the assistant takes the routine match-day calls you leave to
## him - the loose defender and the key defenders' match-ups (MatchSim).
var assistant := false
## An AI club's senior coach's match-day tendency (Coaches.STYLES): when and
## how hard he reacts to the scoreboard. "balanced" for your club, always.
var coach_style := "balanced"

## Role-group strengths
var ruck := 45.0
## The ruck's full rating as a ruck (Rating.at), which selection picks him on
## (Ratings.by_ruck): what `contest` weighs, so a club is never marked down for
## playing its better ruck.
var ruck_rating := 45.0
## The centre midfielders' contested ball (wingers left out): the stoppage-win strength.
var mid_contest := 45.0
## All the midfielders' disposal.
var mid_disposal := 45.0
## All the midfielders' work rate: the running game.
var mid_carry := 45.0
## The defenders' pressure.
var def_pressure := 45.0
## The defenders' reading of the play.
var def_intercept := 45.0
## The forwards' forward craft.
var fwd_goal := 45.0
## The forwards' contested marking.
var fwd_mark := 45.0
## The forwards' vision.
var fwd_create := 45.0

## Whole-team strengths
var team_discipline := 45.0
## The pressure of everyone on the ground.
var team_pressure := 45.0
## The disposal of everyone on the ground.
var team_disposal := 45.0
## The reading of the play of everyone on the ground.
var team_intercept := 45.0

## The three numbers the engine actually rolls against.
var contest := 45.0
## Forward craft, midfield running, forward vision and forward marking, weighted together.
var attack := 45.0
## Defensive pressure, defensive reading of the play and the whole side's discipline, weighted together.
var defence := 45.0


## Builds the side from a club's list: picks the ground and bench (injured players sit out; the club's chosen side is used when it has one), names a substitute when the season has one, then works out the strengths.
func _init(p_name: String, p_list: Array, p_home := false, p_code := "",
		p_selection: Dictionary = {}) -> void:
	name = p_name
	code = p_code
	list = p_list
	home = p_home
	# Injured players sit out; a club's chosen side is used when it has one.
	var sel := Ratings.select_side(p_list, p_selection)
	ground = sel["ground"]
	bench = sel["bench"]
	if Ratings.subs() > 0:
		sub = pick_sub(p_list, ground + bench)
	_aggregate()


## A side's strength from its named 22 alone ({"ground", "bench"}, as
## Ratings.select_22 gives it): no selection is made, so nobody is left out
## for an injury, suspension or rest. Where a club stands in its cycle ranks
## lists this way (GameState._standings; director 2026-12-02: injured,
## suspended and rested men count as fit).
static func strength_of_side(side: Dictionary) -> float:
	var sq := Squad.new("", [])
	sq.ground = side.get("ground", [])
	sq.bench = side.get("bench", [])
	sq._aggregate()
	return sq.strength()


## The substitute: the best available player not already named, rated as
## selection rates him (overall and his workload), then id; [] when none.
static func pick_sub(list_players: Array, named: Array) -> Array:
	var taken := {}
	for p in named:
		taken[str(p["id"])] = true
	var best: Dictionary = {}
	var best_v := -INF
	for p in list_players:
		if taken.has(str(p["id"])) or not Ratings.available(p):
			continue
		var v := (float(Rating.ovr(p)) - Rating.SCALE_ZERO) * Workload.selection_factor(p)
		if v > best_v or (v == best_v and str(p["id"]) < str(best["id"])):
			best = p
			best_v = v
	return [] if best.is_empty() else [best]


## Splits the players on the ground by line and works out every role-group strength, the whole-team strengths and the three numbers the engine rolls against. Wingers count for disposal and running but not for winning the ball at the stoppage.
func _aggregate() -> void:
	var by_role := {"RUCK": [], "MID": [], "DEF": [], "FWD": []}
	for p in ground:
		by_role[p["role"]].append(p)

	var mids: Array = by_role["MID"]
	# The centre square wins the ball at the stoppage; the wings do not
	# (Roles). Every midfielder still counts for disposal and running.
	var centre := []
	for p in mids:
		if not Roles.on_wing(p):
			centre.append(p)
	if centre.is_empty():
		centre = mids
	var defs: Array = by_role["DEF"]
	var fwds: Array = by_role["FWD"]
	var rucks: Array = by_role["RUCK"]

	# The ruck contest reads Ruck and Strength (MatchSim._ruck_of).
	ruck = ((1.0 - Attributes.STRENGTH_SHARE) * _mean(rucks, "ruck")
			+ Attributes.STRENGTH_SHARE * _mean(rucks, "strength"))
	ruck_rating = 45.0 if rucks.is_empty() else float(Rating.at(rucks[0], "Ruck"))
	mid_contest = _mean(centre, "contested_ball")
	mid_disposal = _mean(mids, "disposal")
	mid_carry = _mean(mids, "work_rate")   # the running game
	def_pressure = _mean(defs, "pressure")
	def_intercept = _mean(defs, "reading_play")
	fwd_goal = _mean(fwds, "forward_craft")
	fwd_mark = _mean(fwds, "contested_marking")
	fwd_create = _mean(fwds, "vision")

	team_discipline = _mean(ground, "discipline")
	team_pressure = _mean(ground, "pressure")
	team_disposal = _mean(ground, "disposal")
	team_intercept = _mean(ground, "reading_play")

	# Star power is gone (OVR's job): the other three keep their proportions
	# (RATING_REBUILD §2).
	contest = 0.48 * mid_contest + 0.27 * ruck_rating + 0.25 * mid_disposal
	attack = (0.40 * fwd_goal + 0.26 * mid_carry + 0.20 * fwd_create
			+ 0.14 * fwd_mark)
	defence = (0.50 * def_pressure + 0.32 * def_intercept
			+ 0.18 * team_discipline)


## Average attribute across a role group, each player's Technical and Footy
## IQ attributes at (1 - his out-of-position cut) in the line he is in (his
## "role"), as the match reads them (MatchSim._a_fresh; director 2026-11-28,
## plan step 1: "Wire Rating.line_cut into Squad._mean()"). Falls back to 45
## (league-average) when a list has nobody in that group, so a malformed list
## still fields a side.
static func _mean(group: Array, key: String, fallback := 45.0) -> float:
	if group.is_empty():
		return fallback
	var cut := Attributes.CUT_BY_POSITION.has(key)
	var total := 0.0
	for p in group:
		var v := Attributes.value(p.get("attr", {}), key)
		if cut:
			v *= 1.0 - Rating.line_cut(p, str(p.get("role", "MID")))
		total += v
	return total / float(group.size())


## Mean of the top n - used for "star power", where a handful of elite players
## matter more than the group average.
static func _top(group: Array, key: String, n: int, fallback := 45.0) -> float:
	if group.is_empty():
		return fallback
	var vals := []
	for p in group:
		vals.append(Attributes.value(p.get("attr", {}), key))
	vals.sort()
	vals.reverse()
	var take := mini(n, vals.size())
	var total := 0.0
	for i in range(take):
		total += vals[i]
	return total / float(take)


## Estimated list strength, 0-100, for AI difficulty scaling and ladder seeding.
func strength() -> float:
	return clampf(0.45 * contest + 0.30 * attack + 0.25 * defence, 0.0, 100.0)
