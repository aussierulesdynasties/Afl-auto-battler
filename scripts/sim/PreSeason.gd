class_name PreSeason
extends RefCounted
## The pre-season (director, 2026-11-17, DIRECTOR_BIBLE 5.7 rule 69a): eight
## weeks between the off-season wrap and Round 1. It opens on the player
## meetings (each player's stat focus for the season, and any position he sets
## out to learn, which starts at the pre-season game), then the season fitness
## plan, which books the weeks of running it needs (Peak for September 5, Fast
## start 4, Steady all year 3, Develop and manage 2). Each of the seven training
## weeks is then one action: Running, Game plan drilling or Team bonding (one
## card from the bonding deck). Week 8 is the quiet week of the papers.
##
## The booked running is never missed: once the weeks left are only enough for
## it, Running is the one action open. No extra running is offered past it. The
## summer pays no skill development ("No, starts at the game"), and there are
## no loads, training injuries or fitness base.
##
## Every club runs it by these rules. A rival club (and the coach who presses
## Sim to Round 1) runs its booked weeks first, drills the plan it plays until
## the side knows it well, then bonds (ai_action).
##
## The rules only: no state of the career, no clock. Every size is in
## data/preseason.json. The time trial's dice come from their own seed
## (trial_seed), so the pre-season never moves a match or a draft.

## The pre-season settings file.
const DATA_PATH := "res://data/preseason.json"
## The same sizes, should the file be missing from a build.
const DEFAULTS := {
	"weeks": 8,
	"train_weeks": 7,
	"plan_run_weeks": {"peak": 5, "fast": 4, "steady": 3, "develop": 2},
	"trial_best": 5,
	"trial_worst": 3,
	"trial_noise": 6.0,
	"papers_claim_up": 4,
	"papers_breakout_age": 22.0,
	"papers_short_wins_pos": 14,
	"papers_after": 6,
	"papers_within": 22,
	"papers_places": 1,
	"papers_practice_one": 24,
	"papers_practice_two": 42,
	"seen_uncertainty": 0.7,
	"guest_spare_number": 60,
	"practice_week": 7,
	"practice_guests": 6,
	"practice_injury_rate": 0.5,
	"practice_xp_games": 1.0,
	"familiar_default": 1,
	"familiar_mult": {"well": 1.0, "partly": 0.95, "barely": 0.9},
	"drill_step_weeks": 2.0,
	"drill_max_plans": 1,
	"fade_rounds": 8,
}

## The three things a training week can be (director, 2026-11-17).
const ACTIONS := ["run", "drill", "bond"]
## Each action's name.
const ACTION_LABEL := {"run": "Running", "drill": "Game plan drilling", "bond": "Team bonding"}
## The weeks after which the pre-season stops for the coach: {week: stop}.
## The time trial, then the one pre-season match (director, 2026-11-03: the
## intra-club match and the practice match merged) at the end of the last
## training week; the papers in the quiet last week.
const STOPS := {3: "trial", 7: "practice", 8: "papers"}

static var _data := {}


## The pre-season settings, read once over DEFAULTS; also hands the scouting read its size.
static func data() -> Dictionary:
	if _data.is_empty():
		var parsed: Variant = null
		if FileAccess.file_exists(DATA_PATH):
			parsed = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
		_data = DEFAULTS.duplicate(true)
		if parsed is Dictionary:
			for k in parsed:
				if DEFAULTS.has(k):
					_data[k] = parsed[k]
		# The scouting read's own copy of its size (DraftScouting cannot ask us).
		DraftScouting.seen_uncertainty = float(_data.get("seen_uncertainty", 0.7))
	return _data


## Tests and audits change a size, then call this to go back to the file.
static func reload() -> void:
	_data = {}


## A setting by key.
static func tune(key: String) -> Variant:
	return data().get(key, DEFAULTS.get(key))


## The pre-season's weeks.
static func weeks() -> int:
	return int(tune("weeks"))


## The weeks that take an action (1..train_weeks); the rest are quiet.
static func train_weeks() -> int:
	return int(tune("train_weeks"))


## The weeks of running a season fitness plan books (director, 2026-11-17:
## Peak 5, Fast 4, Steady 3, Develop 2), plus `extra` (the flag celebration's
## one more week), never more than there are training weeks.
static func run_needed(plan: String, extra := 0) -> int:
	var table: Dictionary = tune("plan_run_weeks")
	var n := int(table.get(plan, table.get("steady", 3)))
	return clampi(n + maxi(0, extra), 0, train_weeks())


## A fresh pre-season for `year`: `club_need` is club code -> the running
## weeks its plan books (the coach's is booked again once he picks his plan).
static func new_state(year: int, club_need: Dictionary) -> Dictionary:
	var clubs := {}
	for code in club_need:
		clubs[str(code)] = {"need": int(club_need[code]), "run": 0, "acts": []}
	return {"year": year, "week": 0, "clubs": clubs, "trial": {}, "trial_seen": false, "done": false}


## The running weeks still owed.
static func run_left(entry: Dictionary) -> int:
	return maxi(0, int(entry.get("need", 0)) - int(entry.get("run", 0)))


## The actions open in training week `w` (1-based) with `left` running weeks
## still owed (director, 2026-11-17): once the weeks left are only enough for
## the running, Running is the one action; once it is done, Running is not
## offered ("No extra running"). [] for a quiet week.
static func actions_open(w: int, left: int) -> Array:
	var weeks_left := train_weeks() - w + 1
	if w < 1 or weeks_left <= 0:
		return []
	if left >= weeks_left:
		return ["run"]
	if left <= 0:
		return ["drill", "bond"]
	return ACTIONS.duplicate()


## What a rival club does in week `w` (director, 2026-11-17, "Drill, then
## bond"): its booked running first, then drilling the plan it plays while the
## side knows it less than well (`fluency`, drilling so far counted), then
## bonding. A side whose plan is Balanced has nothing to drill.
static func ai_action(w: int, left: int, plan: String, fluency: float) -> String:
	var open := actions_open(w, left)
	if open.is_empty():
		return ""
	if open.has("run"):
		return "run"
	if DRILL_PLANS.has(plan) and fluency < float(WELL):
		return "drill"
	return "bond"


## A week's record, cleaned: {"a": "run"} / {"a": "drill", "d": [plan], "s":
## {group: [plan]}} / {"a": "bond", "card": id}. A drilling week with no plan
## given drills `fallback`. {} for anything else.
static func clean_week(src: Variant, fallback := []) -> Dictionary:
	if not (src is Dictionary) or not ACTIONS.has(str((src as Dictionary).get("a", ""))):
		return {}
	var a := str(src["a"])
	if a != "drill":
		var out := {"a": a}
		if a == "bond" and str((src as Dictionary).get("card", "")) != "":
			out["card"] = str(src["card"])
		return out
	var d := clean_drills((src as Dictionary).get("d", []))
	if d.is_empty():
		d = clean_drills(fallback)
	var row := {"a": "drill", "d": d}
	var split := week_split(src)
	if not split.is_empty():
		row["s"] = split
	return row


# ---------------------------------------------------------------------------
# Position groups (director, 2026-11-06, row 101: "split it between position
# groups"). A drilling week can drill a different plan for the mids,
# defenders, forwards and rucks: the week holds {group: drills} under "s"; a
# group not in it drills the week's own plan. Plan fluency is the side's, so a
# split week counts each group by its share of the list.
# ---------------------------------------------------------------------------
## The training groups.
const GROUPS := ["MID", "DEF", "FWD", "RUCK"]
## Each group's name.
const GROUP_LABEL := {"MID": "Mids", "DEF": "Defenders", "FWD": "Forwards", "RUCK": "Rucks"}


## A player's position group: his listed role (a role outside the four is a mid).
static func group_of(p: Dictionary) -> String:
	var r := str(p.get("role", "MID"))
	return r if GROUPS.has(r) else "MID"


## A drilling week's drills for groups of their own, cleaned: {group: drills}
## ({} when every group drills the week's plan).
static func week_split(week: Variant) -> Dictionary:
	var out := {}
	if not (week is Dictionary) or not ((week as Dictionary).get("s") is Dictionary):
		return out
	for g in GROUPS:
		var d := clean_drills(((week as Dictionary)["s"] as Dictionary).get(g, []))
		if not d.is_empty():
			out[g] = d
	return out


## What `group` drills in a drilling week: its own plan, or the week's.
static func group_drills(week: Dictionary, group: String) -> Array:
	if str(week.get("a", "")) != "drill":
		return []
	var split := week_split(week)
	return split[group] if split.has(group) else clean_drills(week.get("d", []))


## Each group's share of a list: its players over the list's (each 0 for an
## empty list). The shares add up to 1.
static func group_shares(list: Array) -> Dictionary:
	var out := {}
	for g in GROUPS:
		out[g] = 0.0
	if list.is_empty():
		return out
	for p in list:
		var g := group_of(p)
		out[g] = float(out[g]) + 1.0
	for g in GROUPS:
		out[g] = float(out[g]) / float(list.size())
	return out

# ---------------------------------------------------------------------------
# The prospects a pre-season match trials: copies of this year's National
# Draft class, playing in a club's side for the day.
# ---------------------------------------------------------------------------
## A prospect as he plays on the day: a copy with a spare jumper number, who
## cannot be hurt. Nothing done to it reaches the draft pool.
static func guest(p: Dictionary, number: int, club: String) -> Dictionary:
	var g := p.duplicate(true)
	g["num"] = number
	g["club"] = club
	g["guest"] = true
	g["cond_injury"] = 0.0
	g.erase("injury_weeks")
	g.erase("injury_kind")
	return g


## What a recruiter would say he saw of a prospect, from what he did in the
## match: one line, the fact first.
static func prospect_line(stats: Dictionary) -> String:
	var g := int(stats.get("goals", 0))
	var d := int(stats.get("disposals", 0))
	var m := int(stats.get("marks", 0))
	var t := int(stats.get("tackles", 0))
	var h := int(stats.get("hitouts", 0))
	if g >= 3:
		return "Kicked %d goals against senior defenders." % g
	if d >= 22:
		return "Won plenty of the ball: %d disposals against senior bodies." % d
	if h >= 15:
		return "Held his own in the ruck: %d hit-outs." % h
	if m >= 7:
		return "Marked strongly: %d marks." % m
	if t >= 6:
		return "Tackled hard: %d tackles." % t
	if g >= 1:
		return "Kicked %s and had %d disposals." % ["a goal" if g == 1 else "%d goals" % g, d]
	if d >= 12:
		return "Found the ball %d times against senior bodies." % d
	if d >= 1:
		return "Had a quiet day against senior bodies: %d disposal%s." % [d, "" if d == 1 else "s"]
	return "Saw almost nothing of the ball."


## The note on a prospect's draft card, or "" if `club` has not seen him.
static func seen_line(p: Dictionary, club: String) -> String:
	var seen: Dictionary = (p.get("seen", {}) as Dictionary).get(club, {}) if p.get("seen") is Dictionary else {}
	if seen.is_empty():
		return ""
	# A note from before the one pre-season match (no "kind") was the intra-club match's.
	var where := "practice match" if str(seen.get("kind", "")) == "practice" else "intra-club match"
	return "Seen in your %d %s. %s" % [int(seen.get("year", 0)), where, str(seen.get("line", ""))]


## How much narrower `club`'s rating read on a prospect is for having seen
## him play (1.0: not seen). The rule lives
## with the scouting it changes (DraftScouting.seen_mult).
static func seen_mult(p: Dictionary, club: String) -> float:
	data()
	return DraftScouting.seen_mult(p, club)


## The seed for one player's time trial.
static func trial_seed(career_seed: int, year: int, club: String, id: String) -> int:
	return hash(["preseason", "trial", career_seed, year, club, id])


## The two-kilometre time trial: the list's running fitness (durability, the
## rating the match uses for it) and the day's form. An injured player sits
## it out. Returns {"best": [ids, fastest first], "worst": [ids, last man
## last]}; nobody is in both.
static func trial(list: Array, career_seed: int, year: int, club: String) -> Dictionary:
	var rows := []
	var rng := RandomNumberGenerator.new()
	for p in list:
		if int(p.get("injury_weeks", 0)) > 0:
			continue
		var id := str(p["id"])
		rng.seed = trial_seed(career_seed, year, club, id)
		rows.append({"id": id, "v": float((p.get("attr", {}) as Dictionary).get("durability", 0))
				+ rng.randfn(0.0, float(tune("trial_noise")))})
	rows.sort_custom(_faster)
	var ids: Array = rows.map(func(r): return str(r["id"]))
	var n := mini(int(tune("trial_best")), ids.size())
	var m := mini(int(tune("trial_worst")), ids.size() - n)
	return {"best": ids.slice(0, n), "worst": ids.slice(ids.size() - m, ids.size())}


## Ties go to the id, so the same list gives the same order.
static func _faster(a: Dictionary, b: Dictionary) -> bool:
	if float(a["v"]) != float(b["v"]):
		return float(a["v"]) > float(b["v"])
	return str(a["id"]) < str(b["id"])


# ---------------------------------------------------------------------------
# The practice match (director, 2026-10-13: "Trial players and plans, no
# ladder"): one match against another club at the end of week 7.
# ---------------------------------------------------------------------------
## Where each club plays its practice match from, so rivals meet near home: a
## derby in Western Australia, Queensland, South Australia and New South
## Wales, and an all-Victorian draw (Tasmania with it) for the rest. A club
## not named (an expansion or created club) is drawn against whoever is left.
const PRACTICE_REGION := {
	"FRE": "WA", "WCE": "WA",
	"ADE": "SA", "PAD": "SA",
	"BRL": "QLD", "GCS": "QLD",
	"SYD": "NSW", "GWS": "NSW", "CANB": "NSW",
	"CAR": "VIC", "COL": "VIC", "ESS": "VIC", "GEE": "VIC", "HAW": "VIC", "MEL": "VIC",
	"NTH": "VIC", "RIC": "VIC", "STK": "VIC", "WBD": "VIC", "TAS": "VIC",
}


## A created club (Club Forge) has no entry above: it takes the region of its
## home state, the way Tasmania and Canberra do.
const STATE_REGION := {"VIC": "VIC", "TAS": "VIC", "NSW": "NSW", "ACT": "NSW",
	"QLD": "QLD", "SA": "SA", "NT": "SA", "WA": "WA"}


## The region a club's practice match is played in: its own entry, else its state's.
static func practice_region(code: String) -> String:
	if PRACTICE_REGION.has(code):
		return str(PRACTICE_REGION[code])
	var row: Dictionary = GameDB.clubs.get(code, {})
	return str(STATE_REGION.get(str(row.get("state", "")), ""))


## The pre-season week of the practice match.
static func practice_week() -> int:
	return int(tune("practice_week"))


## The seed for one practice match.
static func practice_seed(career_seed: int, year: int, home: String, away: String) -> int:
	return hash(["preseason", "practice", career_seed, year, home, away])


## How many prospects a club may trial in it.
static func practice_guests() -> int:
	return int(tune("practice_guests"))


## Who plays whom: [[a, b], ...] for the clubs in `clubs`, yours first. Each
## club in turn takes the club of its region that the year's draw puts first
## (a hash of the career seed, the year and the club's code); whoever has no
## regional club left is drawn against another such club, and an odd club out
## has no match (never yours). The same career and year always give the same draw.
static func practice_pairs(clubs: Array, my_club: String, career_seed: int, year: int) -> Array:
	var rank := {}
	for c in clubs:
		rank[str(c)] = hash(["preseason", "practice-draw", career_seed, year, str(c)])
	var order := []
	for c in clubs:
		if str(c) != my_club:
			order.append(str(c))
	order.sort_custom(func(a, b):
		if rank[a] != rank[b]:
			return int(rank[a]) < int(rank[b])
		return a < b)
	if clubs.has(my_club):
		order.push_front(my_club)
	var taken := {}
	var pairs := []
	for a in order:
		if taken.has(a):
			continue
		var region := practice_region(a)
		if region == "":
			continue
		for b in order:
			if b != a and not taken.has(b) and practice_region(b) == region:
				taken[a] = true
				taken[b] = true
				pairs.append([a, b])
				break
	var left := []
	for a in order:
		if not taken.has(a):
			left.append(a)
	for i in range(0, left.size() - 1, 2):
		pairs.append([left[i], left[i + 1]])
	# Your club always has a match: a created club outside every region, left
	# alone once the regions pair off, takes the last-drawn pair's first club,
	# and that club's partner is the one without a match.
	if left.size() == 1 and str(left[0]) == my_club and not pairs.is_empty():
		var last: Array = pairs.pop_back()
		pairs.push_front([my_club, last[0]])
	return pairs


## The club `code` plays, or "".
static func practice_opponent(pairs: Array, code: String) -> String:
	for pr in pairs:
		if pr[0] == code:
			return str(pr[1])
		if pr[1] == code:
			return str(pr[0])
	return ""
# Plan familiarity (director, 2026-10-13: "Drill a plan, it works better",
# shown as "Plan fluency: high / medium / low"). A side knows each
# game plan at one of three levels. Drilling a plan in the pre-season moves it
# up a step; every plan slips a step over the off-season; a plan not played
# fades a step slowly through the year. A plan known less than well gives
# less of its upside in the match (MatchSim._pv); what a plan gives up does
# not change. Balanced is the base game and is always known well.
#
# Weeks short of a step count (director, 2026-11-08: "Partial weeks count",
# row 126). A side's record holds a fluency: the level and how far it is to the
# next (1.5 is medium, half way to high), in hundredths of a step so a save
# reads back the same number. Part of a step goes into the season and plays part
# way between the two levels (familiar_mult), and slips and fades with the rest.
# ---------------------------------------------------------------------------
## The fluency levels' words.
const LEVELS := ["barely", "partly", "well"]
## The top level.
const WELL := 2
## The plans that can be drilled.
const DRILL_PLANS := ["attacking", "defensive", "contest", "controlled"]


## l kept within the levels.
static func clamp_level(l: int) -> int:
	return clampi(l, 0, LEVELS.size() - 1)


## The level's word.
static func level_word(level: int) -> String:
	return str(LEVELS[clamp_level(level)])


## A fluency in range, to the hundredth of a step (a whole division, so it is the
## same number a save's text reads back as).
static func clamp_fluency(f: float) -> float:
	return float(roundi(clampf(f, 0.0, float(WELL)) * 100.0)) / 100.0


## What the coach reads (director, 2026-10-14): high / medium / low.
const FLUENCY := ["low", "medium", "high"]


## The level's fluency word.
static func fluency_word(level: int) -> String:
	return str(FLUENCY[clamp_level(level)])


## A fluency in a button's room: "medium", or "50% to high" part way to it.
static func fluency_short(f: float) -> String:
	var c := clamp_fluency(f)
	var pct := roundi((c - floorf(c)) * 100.0)
	if pct == 0:
		return fluency_word(int(c))
	return "%d%% to %s" % [pct, fluency_word(int(c) + 1)]


## The same in a sentence: "medium", or "50% of the way to high".
static func fluency_long(f: float) -> String:
	return fluency_short(f).replace("% to ", "% of the way to ")


## "Plan fluency: high", "Plan fluency: 50% to high".
static func known_line(f: float) -> String:
	return "Plan fluency: %s" % fluency_short(f)


## How much of a plan's upside a side at this fluency keeps (1.0 = all of it):
## part of a step plays that part of the way to the next level.
static func familiar_mult(f: float) -> float:
	var c := clamp_fluency(f)
	var table: Dictionary = tune("familiar_mult")
	var low := float(table.get(level_word(int(c)), 1.0))
	var part := c - floorf(c)
	if part <= 0.0:
		return low
	return lerpf(low, float(table.get(level_word(int(c) + 1), 1.0)), part)


## The starting level of a plan nobody has drilled: well for Balanced and
## for the club's usual plan, "familiar_default" for the rest.
static func start_level(plan: String, usual: String) -> int:
	if plan == "balanced" or plan == usual:
		return WELL
	return clamp_level(int(tune("familiar_default")))


## A new club record: every plan's level.
static func start_levels(usual: String) -> Dictionary:
	var out := {}
	for plan in ["balanced"] + DRILL_PLANS:
		out[plan] = start_level(str(plan), usual)
	return out


## The off-season: every plan but Balanced slips one step.
static func slip_levels(levels: Dictionary) -> Dictionary:
	var out := levels.duplicate()
	for plan in DRILL_PLANS:
		out[plan] = clamp_fluency(float(levels.get(plan, 0)) - 1.0)
	out["balanced"] = WELL
	return out


## Plans to drill, cleaned: real, unique, in order, at most drill_max_plans.
static func clean_drills(src: Variant) -> Array:
	var out := []
	if src is Array:
		for p in src:
			if DRILL_PLANS.has(str(p)) and not out.has(str(p)) and out.size() < int(tune("drill_max_plans")):
				out.append(str(p))
	return out


## What a Game plan block drills when the coach has not said: his usual plan
## if it takes drilling, else the plan the side knows least (first of equals).
static func default_drill(usual: String, levels: Dictionary) -> Array:
	if DRILL_PLANS.has(usual):
		return [usual]
	var best := str(DRILL_PLANS[0])
	for plan in DRILL_PLANS:
		if float(levels.get(plan, 0)) < float(levels.get(best, 0)):
			best = str(plan)
	return [best]


## The weeks of drilling each plan gets from a pre-season's weeks (week
## records, clean_week's): each drilling week is one week on its plan. A week
## split between the position groups counts each group's plan by its share in
## `shares` (group_shares); without shares (or an empty list) the week's own plan.
static func drill_credit(weeks_done: Array, shares := {}) -> Dictionary:
	var total := 0.0
	for g in shares:
		total += float(shares[g])
	var out := {}
	for wk in weeks_done:
		if not (wk is Dictionary) or str((wk as Dictionary).get("a", "")) != "drill":
			continue
		var parts := []   # [weight, drills]
		if total > 0.0 and not week_split(wk).is_empty():
			for g in GROUPS:
				parts.append([float(shares.get(g, 0.0)) / total, group_drills(wk, str(g))])
		else:
			parts.append([1.0, clean_drills((wk as Dictionary).get("d", []))])
		for part in parts:
			var drills: Array = part[1]
			if drills.is_empty() or float(part[0]) <= 0.0:
				continue
			var share := float(part[0]) / float(drills.size())
			for plan in drills:
				out[plan] = float(out.get(plan, 0.0)) + share
	return out


## A fluency after `credit` weeks of drilling: every week counts.
static func drilled_fluency(f: float, credit: float) -> float:
	return clamp_fluency(f + credit / float(tune("drill_step_weeks")))


## The level (low, medium, high) after `credit` weeks of drilling.
static func drilled_level(f: float, credit: float) -> int:
	return int(drilled_fluency(f, credit))


## "Fluency in High Press rises a step for every 2 weeks on it."
static func drill_sentence(plans: Array) -> String:
	var names := []
	for p in clean_drills(plans):
		names.append(CoachReport.plan_label(str(p)))
	if names.is_empty():
		return "Drills a game plan."
	if names.size() == 1:
		return "Fluency in %s rises a step for every %d weeks on it." % [names[0], int(tune("drill_step_weeks"))]
	return "Fluency in %s and %s rises a step for every %d weeks on each, sharing the weeks between them." % [names[0], names[1], int(tune("drill_step_weeks"))]


# ---------------------------------------------------------------------------
# The papers (director, 2026-10-13: "Predict, and you answer"). Week 8: the
# papers print a ladder and one story about your club; you answer it. Talking
# the club up lifts the board's mood now and puts a finish on the record: if
# the club is behind its own words by mid-season a card comes ("A reckoning
# later, no new target"). The board's goal never moves.
# ---------------------------------------------------------------------------
## The papers' story kinds.
## Note: nothing reads this constant (F-029).
const PAPER_KINDS := ["finish", "breakout", "pressure"]
## The card each story is, in data/stories/media.json.
const PAPER_CARD := {"finish": "media_papers_finish", "breakout": "media_papers_breakout",
		"pressure": "media_papers_pressure"}
## Who writes it: the ladder is Dev Mehta's; the doubts and the pressure are Gary Haddon's.
const PAPER_WRITER := {"finish": "stats", "breakout": "sycophant", "pressure": "muckraker"}


## The seed for the papers' story.
static func papers_seed(career_seed: int, year: int, club: String) -> int:
	return hash("%d|papers|%d|%s" % [career_seed, year, club])


## The paper's ladder, best first. `ratings`: club -> the side it would pick,
## as TeamRating reads it, with this pre-season's injuries counted. Near-ties
## go to last year's finish (0 = none, last), then the board's own list ranking
## (`expect`), then the code, so the same lists always print the same ladder.
static func predicted_order(ratings: Dictionary, last: Dictionary, expect: Dictionary) -> Array:
	var codes: Array = ratings.keys()
	codes.sort_custom(func(a, b):
		if int(ratings[a]) != int(ratings[b]):
			return int(ratings[a]) > int(ratings[b])
		var la := int(last.get(a, 0))
		var lb := int(last.get(b, 0))
		la = la if la > 0 else 99
		lb = lb if lb > 0 else 99
		if la != lb:
			return la < lb
		var ea := int(expect.get(a, 99))
		var eb := int(expect.get(b, 99))
		if ea != eb:
			return ea < eb
		return str(a) < str(b))
	return codes


## The places a practice result moves a club on the paper's ladder (director,
## 2026-11-12, "Nudge it"): a win by papers_practice_one points (four goals) or
## more lifts it one, by papers_practice_two (seven goals) two; a loss by the
## same drops it; anything closer, a draw or no match leaves it.
static func practice_shift(margin: int) -> int:
	var size := absi(margin)
	var steps := 0
	if size >= int(tune("papers_practice_two")):
		steps = 2
	elif size >= int(tune("papers_practice_one")):
		steps = 1
	return steps if margin > 0 else -steps


## The paper's ladder after the practice matches: each club with a result
## (`margins`: club -> its own points margin) earns practice_shift places, so
## its target is its listed place less what a win earned (or plus what a loss
## earned), kept on the ladder. The movers take their places first, closest to
## their targets, the higher target first and the higher-listed club first on a
## tie; no club moves further than it earned, no winner goes down and no loser
## goes up. Every other club then fills the places left, in its listed order.
## A club only falls short of what it earned when the ladder ends or another
## club's result took the place. Every place is filled once, the same results
## always print the same ladder, and every club is treated the same.
static func practice_nudge(order: Array, margins: Dictionary) -> Array:
	var n := order.size()
	var target := {}
	var lo := {}
	var hi := {}
	var movers: Array = []
	for i in range(n):
		var code := str(order[i])
		var earned := practice_shift(int(margins[code])) if margins.has(code) else 0
		if earned == 0:
			continue
		target[code] = clampi(i - earned, 0, n - 1)
		lo[code] = mini(i, int(target[code]))
		hi[code] = maxi(i, int(target[code]))
		movers.append(code)
	movers.sort_custom(func(a: String, b: String) -> bool:
		if int(target[a]) != int(target[b]):
			return int(target[a]) < int(target[b])
		return order.find(a) < order.find(b))
	var taken := {}
	var slot_of := {}
	for k in range(movers.size()):
		var code: String = movers[k]
		var home := order.find(code)
		var later := movers.slice(k + 1)
		var best := -1
		for s in range(int(lo[code]), int(hi[code]) + 1):
			if taken.has(s):
				continue
			taken[s] = true
			var fits := _places_fit(later, taken, lo, hi, n)
			taken.erase(s)
			if not fits:
				continue
			# Closest to the target; nearer its listed place on a tie.
			var d := absi(s - int(target[code]))
			if best < 0 or d < absi(best - int(target[code])) \
					or (d == absi(best - int(target[code])) and absi(s - home) < absi(best - home)):
				best = s
		if best < 0:
			best = home
		taken[best] = true
		slot_of[best] = code
	var out: Array = []
	var others: Array = []
	for code in order:
		if not target.has(str(code)):
			others.append(str(code))
	for s in range(n):
		out.append(slot_of[s] if slot_of.has(s) else others.pop_front())
	return out


## Can `clubs` each still take a free place inside its own [lo, hi]? (Free
## places top down, each to the club whose last allowed place comes first: if
## that fails, nothing does.)
static func _places_fit(clubs: Array, taken: Dictionary, lo: Dictionary, hi: Dictionary, n: int) -> bool:
	var left := clubs.duplicate()
	for s in range(n):
		if left.is_empty():
			return true
		if taken.has(s):
			continue
		var pick := ""
		for code in left:
			if int(hi[code]) < s:
				return false
			if int(lo[code]) <= s and (pick == "" or int(hi[code]) < int(hi[pick])):
				pick = code
		if pick != "":
			left.erase(pick)
	return left.is_empty()


## Every club its practice result earned a move, from the ladder as `listed`
## to the ladder printed (`order`, practice_nudge's): club -> {"places" it moved
## (up when positive), "margin", "earned" (practice_shift's), "by"}. "by" is ""
## for a club that moved all it earned; for one that fell short it is what
## stopped it: "top", "bottom", or the club printed in the next place that way.
static func practice_moves(listed: Array, order: Array, margins: Dictionary) -> Dictionary:
	var moves := {}
	for code in margins:
		var shift := practice_shift(int(margins[code]))
		var at := order.find(code)
		if shift == 0 or at < 0:
			continue
		var places := listed.find(code) - at
		var by := ""
		if absi(places) < absi(shift):
			if shift > 0:
				by = "top" if at == 0 else str(order[at - 1])
			else:
				by = "bottom" if at == order.size() - 1 else str(order[at + 1])
		moves[str(code)] = {"places": places, "margin": int(margins[code]), "earned": shift, "by": by}
	return moves


## The paper's word on a club whose practice result earned it `earned` places
## (up when positive) and moved it `places`, after a result by `margin` points:
## "Up a spot on the back of a 30-point practice win". The word follows the
## margin: a win or loss under papers_practice_two points, a thumping or a
## hiding from there. When the club moved less than it earned the line says
## what stopped it: `by` is "top", "bottom", or the name of the club printed in
## the next place that way (just ahead of a winner, just behind a loser), whose
## own margin is `by_margin`. "" for a club its result did not earn a move.
static func practice_move_line(places: int, margin: int, earned: int, by: String = "", by_margin: int = 0) -> String:
	if earned == 0 or margin == 0:
		return ""
	var pts := absi(margin)
	var heavy := pts >= int(tune("papers_practice_two"))
	var word := ("thumping" if heavy else "win") if margin > 0 else ("hiding" if heavy else "loss")
	var result := "%s-point practice %s" % [CopyRules.a_number(pts), word]
	var size := absi(places)
	var spots: String = {1: "a spot", 2: "two", 3: "three", 4: "four"}.get(size, "%d places" % size)
	var short := absi(places) < absi(earned)
	if places == 0:
		if by == "top":
			return "Stays top after %s" % result
		if by == "bottom":
			return "Stays last after %s" % result
		return _practice_why("Holds its place after %s" % result, earned, by, by_margin)
	if short and by == "top":
		return "Up %s to the top after %s" % [spots, result]
	if short and by == "bottom":
		return "Down %s to the bottom after %s" % [spots, result]
	var line := ""
	if places > 0:
		line = ("Up a spot on the back of %s" % result) if size == 1 else ("Up %s after %s" % [spots, result])
	else:
		line = "Down %s after %s" % [spots, result]
	return _practice_why(line, earned, by, by_margin) if short else line


## What stopped a club that moved less than its result earned: the club printed
## in the next place that way, and that club's own result. Each ending says only
## where that club sits and how it went, so it is true whether this club held
## its place or moved part of the way.
static func _practice_why(line: String, earned: int, by: String, by_margin: int) -> String:
	if by == "" or by == "top" or by == "bottom":
		return line
	var whose := CopyRules.possessive(by)
	if earned > 0:
		if by_margin > 0:
			return "%s; %s own win leaves them just ahead" % [line, whose]
		if by_margin < 0:
			return "%s; %s loss still leaves them just ahead" % [line, whose]
		return "%s; %s sit just ahead" % [line, by]
	if by_margin < 0:
		return "%s; %s own loss leaves them just behind" % [line, whose]
	if by_margin > 0:
		return "%s; %s win still leaves them just behind" % [line, whose]
	return "%s; %s sit just behind" % [line, by]


## The finish the coach names when he talks the club up: a few places above
## the paper's, never above first.
static func claim_rank(predicted: int) -> int:
	return clampi(predicted - int(tune("papers_claim_up")), 1, maxi(1, predicted))


## How far below its own words the club sits (0 when level or ahead).
static func places_behind(position: int, claim: int) -> int:
	if claim <= 0 or position <= 0:
		return 0
	return maxi(0, position - claim)


## Is the club behind its words enough for the papers to come back?
static func reckoning_due(position: int, claim: int) -> bool:
	return claim > 0 and places_behind(position, claim) >= int(tune("papers_places"))


## Does the paper rate the club below the board's goal? The goal's position
## for a ladder goal; for "win seven games" a finish outside the club's
## papers_short_wins_pos.
static func finishes_short(goal: Dictionary, predicted: int) -> bool:
	if goal.has("pos"):
		return predicted > int(goal["pos"])
	return predicted > int(tune("papers_short_wins_pos"))


## Which story the papers run: one of `eligible`, by the pre-season's own seed.
static func pick_paper(eligible: Array, seed: int) -> String:
	if eligible.is_empty():
		return "finish"
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	return str(eligible[rng.randi_range(0, eligible.size() - 1)])


## "13th".
static func ordinal(n: int) -> String:
	var suffix := "th"
	if n % 100 < 11 or n % 100 > 13:
		suffix = {1: "st", 2: "nd", 3: "rd"}.get(n % 10, "th")
	return "%d%s" % [n, suffix]
