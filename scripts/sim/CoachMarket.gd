class_name CoachMarket
extends RefCounted
## The coaching world moving (Coaching Phase 3): one offseason at a time.
## Pure rules over GameState.coaches - the same canonical records Coaches.gd
## describes - driven once at the close of each season.
##
## An offseason, in order:
##   1. coaches develop and age; the population is re-anchored
##   2. reputations move with results and service
##   3. coaches retire (from 64, certainly by 70)
##   4. AI senior coaches are judged: contract expiry, sackings (after two
##      failed seasons, not in a first season, not while premiership-
##      protected; no league-wide cap - director 2026-11-03)
##   5. expansion clubs open all six jobs
##   6. every vacancy is filled, senior jobs first; a promotion elsewhere
##      opens the job it leaves, so a chain resolves top-down and stops
##      (each coach moves once, and only upward)
##   7. long-unemployed coaches leave; the notable are archived
##   8. the external pool is topped up with generated coaches
##
## Former players (CoachPathway) wait out of sight in the pathways, then join
## step 6 as ordinary candidates: only their starting reputation, a small
## edge at clubs they played for and their biography set them apart.
##
## Your club: no senior coach record (you are him). Your assistants can be
## poached for a genuine promotion (at most MAX_POACHED_FROM_YOU a year);
## those vacancies wait for you (shortlist, appoint or auto-fill) and are
## auto-filled when the next season starts.
##
## Determinism: every roll is seeded from the career seed, the year and
## what is being decided, so reloading never rerolls an offseason.

## Each job's level for promotions and moves: senior coach 4, senior assistant 3, the line coaches 2, development 1.
## The two office jobs stand beside the line coaches: nobody steps up to or down from them (Coaches.holds).
const LEVEL := {"SC": 4, "SA": 3, "MID": 2, "FWD": 2, "DEF": 2, "DEV": 1, "LM": 2, "HP": 2}
## Vacancies are filled top-down, so a promotion's vacancy is filled after it.
const FILL_ORDER := ["SC", "SA", "MID", "FWD", "DEF", "DEV", "LM", "HP"]

## Seasons a coach must hold his role before an ordinary step up (a senior assistant stepping up at his own club needs it too).
const MIN_TENURE := 2               # seasons in a role before an ordinary promotion
## Seasons after a flag that a premiership coach cannot be sacked.
const PREMIER_PROTECTION := 3      # seasons a premiership coach cannot be sacked
## Seasons before a coach sacked or let go by a club will go back there.
const SACKED_CLUB_COOLDOWN := 5    # seasons before a sacked coach returns to that club
## For this many seasons after a sacking, a senior coach's hiring score for a senior job drops by 0.06.
const SACKED_SC_PENALTY_YEARS := 3
## Seasons out of work before a coach leaves the game.
const UNEMPLOYED_YEARS := 4        # then an unemployed coach leaves the game
## The most of your assistants rival clubs may take in one offseason.
const MAX_POACHED_FROM_YOU := 2
## A well-regarded assistant (poaching and news use this reputation bar).
const ASSISTANT_KEEP_REP := 60
## The age a coach may start to retire: the yearly chance is 12% for each year from this age on.
const RETIRE_FROM := 64
## The age every coach has retired by.
const RETIRE_BY := 70
## A top-up is skipped while the available and away pool holds at least this many (or the target, if lower) and is within 6 of the target.
const POOL_MIN := 34               # available + away coaches kept in the market
## The pool a top-up fills to, plus 8 in the year before a new club enters, less the former players in the pathways.
const POOL_TOP := 40
## The lowest a top-up's target may fall once former players in the pathways are taken off it.
const POOL_FLOOR := 20             # generated top-up never lets the pool fall below this
## List managers, and heads of high performance, out of work that a top-up keeps:
## about POOL_TOP's share of 18 jobs, and one more in the year before a new club enters.
const OFFICE_POOL := 6
## The spread of the first list managers' and heads of high performance's skill,
## either side of its middle: the seeded coaches' (most Good, a quarter Strong or better).
const OFFICE_SPREAD := 18.0
## The middle of that spread (see the comment above OFFICE_SPREAD).
const OFFICE_CENTRE := 72.0
## The most coaching news lines one offseason returns.
const NEWS_CAP := 8

## Hiring score weights (sum 1.0 before penalties).
const W_FIT := 0.45
## The hiring score's weight on reputation.
const W_REP := 0.25
## The hiring score's weight on experience.
const W_EXP := 0.10
## The hiring score's weight on his path to the job.
const W_PATH := 0.10
## The hiring score's weight on his link to the club.
const W_LINK := 0.05
## What changing a coach costs a club, on the hiring-score scale: an expiring
## coach is renewed unless a candidate beats him by more than this.
const CHANGE_COST := 0.03
## The club-link share a former player of the club carries (of W_LINK).
const PLAYED_LINK := 0.5
## Former-player coaches worth keeping in the archive: coached this long, or
## played this many games, or this many for your club.
const EX_PLAYER_ARCHIVE_SEASONS := 3
## The games played that keep a former-player coach in the archive (see the comment above EX_PLAYER_ARCHIVE_SEASONS).
const EX_PLAYER_ARCHIVE_GAMES := 200
## The games for your club that keep a former-player coach in the archive (see the comment above EX_PLAYER_ARCHIVE_SEASONS).
const MY_PLAYER_GAMES := 100

## Skill scale and the population's anchor.
const SKILL_MIN := 55
## The highest a coach's skill can go.
const SKILL_MAX := 92
## The average skill the population is nudged back toward, at most one point a season.
const ANCHOR_MEAN := 70.0


# ---------------------------------------------------------------------------
# Move rules
# ---------------------------------------------------------------------------
## A job's level from LEVEL, 0 for an unknown job.
static func level(job: String) -> int:
	return int(LEVEL.get(job, 0))


## "promotion", "lateral" or "demotion": from a job to another.
static func move_kind(from_job: String, to_job: String) -> String:
	var a := level(from_job)
	var b := level(to_job)
	if b > a:
		return "promotion"
	if b == a:
		return "lateral"
	return "demotion"


## Seasons he has held his current role, counting `year` (a missing start date counts as one).
static func tenure(c: Dictionary, year: int) -> int:
	return year - int(c.get("since", year)) + 1


## Will this coach take this job? `year` is the season just finished.
static func would_take(c: Dictionary, club: String, job: String, year: int) -> bool:
	if not Coaches.holds(c, job):
		return false
	# Your nemesis won't work for you (Nemesis.gd).
	if club != "" and str(c.get("shuns", "")) == club:
		return false
	# Nor will a player who can't forgive the coach he once played for (OldPlayers).
	if OldPlayers.wont(c, club, job):
		return false
	var status := str(c.get("status", ""))
	if status == "club":
		# Employed coaches only move up, and not straight out of a new role.
		if move_kind(str(c["job"]), job) != "promotion":
			return false
		if str(c.get("club", "")) == club and job == "SC":
			pass  # internal succession: tenure still applies below
		if tenure(c, year) < MIN_TENURE and not (job == "SC" and exceptional_for_sc(c)):
			return false
		# A step up below senior level appeals only to a coach whose record has
		# earned it: his reputation at the job's bar (director 2026-11-03: coach
		# decisions follow performance, never a roll).
		if level(job) < 4 and int(c.get("rep", 0)) < keen_bar(job):
			return false
		# A development coach does not jump to a senior job.
		if str(c["job"]) == "DEV" and level(job) >= 3:
			return false
		# Line coaches reach senior coach only as an exception.
		if job == "SC" and str(c["job"]) != "SA" and not exceptional_for_sc(c):
			return false
	elif status == "out" and int(c.get("free_from", 0)) > year + 1:
		return false
	elif status != "free" and status != "away" and status != "out":
		return false
	# Sacked here recently: not back yet.
	var sacked: Dictionary = c.get("sacked_by", {})
	if sacked.has(club) and year + 1 - int(sacked[club]) < SACKED_CLUB_COOLDOWN:
		return false
	# Let go at the end of his contract here: the club does not hire him
	# straight back either (bug bash 4, L5).
	var let_go: Dictionary = c.get("not_renewed_by", {})
	if let_go.has(club) and year + 1 - int(let_go[club]) < SACKED_CLUB_COOLDOWN:
		return false
	if job == "SC" and not sc_eligible(c, year):
		return false
	return true


## Approached by `club` for `job` (row 191, director 11 Dec): a coach at
## another club listens to a step up by the usual rule (would_take), or to the
## same level of job once his contract has a year or less left. A club that
## sacked him or let him go waits as it would for a coach out of work.
static func would_listen(c: Dictionary, club: String, job: String, year: int) -> bool:
	if would_take(c, club, job, year):
		return true
	if str(c.get("status", "")) != "club" or str(c.get("club", "")) == club:
		return false
	if move_kind(str(c["job"]), job) != "lateral" or job == "SC":
		return false
	if int(c.get("contract_to", year + 2)) > year + 1:
		return false
	var probe := c.duplicate()
	probe["status"] = "free"
	return would_take(probe, club, job, year)


## Whether the coach in a job would take a lower one to make room for a
## newcomer (row 191, director 12 Dec: he moves down if he agrees). By his
## record, never a roll: a coach near the end of his career, or one whose
## reputation sits below the bar for the job he holds, agrees. Every club, yours
## included.
static func would_step_down(inc: Dictionary, year: int) -> bool:
	if age(inc, year + 1) >= RETIRE_FROM - 4:
		return true
	return int(inc.get("rep", 0)) < keen_bar(str(inc.get("job", "")))


## The lower job he would move to: the highest of the club's open jobs below
## his, "" when none is open (a club never has two in one job).
static func step_down_job(inc: Dictionary, open: Array) -> String:
	var mine := level(str(inc.get("job", "")))
	for job in FILL_ORDER:
		if job != "SC" and open.has(job) and level(job) < mine and Coaches.holds(inc, job):
			return job
	return ""


## A club fills a job a coach has just left mid-window (you took him): the
## best coach out of work who would take it, or a new coach when nobody
## would. Nobody is taken from a third club, so nothing chains on. `most`: what the
## club may pay all its coaches (2027 dollars). Returns his cid.
static func fill_club_job(coaches: Dictionary, club: String, job: String, year: int, seed: int,
		most := 1000000000) -> String:
	var room := most - ClubMoney.staff_wages(coaches, club, job)
	var best := ""
	var best_score := -INF
	for cid in coaches:
		var c: Dictionary = coaches[cid]
		if str(c.get("status", "")) == "club" or not would_take(c, club, job, year) \
				or ClubMoney.counted(ClubMoney.coach_ask(c, job), job) > room:
			continue
		var s := hire_score(c, club, job, year, seed)
		if s > best_score:
			best_score = s
			best = str(cid)
	if best == "":
		best = str(_generate(coaches, year, seed, {"emergency": 0}, job)["cid"])
	_appoint(coaches[best], club, job, year, seed)
	return best


## Credible for a senior coaching job.
static func sc_eligible(c: Dictionary, year: int) -> bool:
	if bool(c.get("former_sc", false)):
		return true
	var status := str(c.get("status", ""))
	if status == "club" and str(c.get("job", "")) == "SA" and tenure(c, year) >= MIN_TENURE:
		return true
	if held_level(c) >= 3 and int(c.get("rep", 0)) >= 55:
		return true
	return exceptional_for_sc(c)


## An exceptional line coach or outsider: big reputation and a senior coach's fit.
static func exceptional_for_sc(c: Dictionary) -> bool:
	return int(c.get("rep", 0)) >= 72 and Coaches.role_fit(c, "SC") >= 74.0 \
			and str(c.get("job", "")) != "DEV"


## The highest job level he has held (from his stints, his current job and
## senior coaching before the records began).
static func held_level(c: Dictionary) -> int:
	var best := level(str(c.get("job", ""))) if str(c.get("status", "")) == "club" else 0
	for s in c.get("stints", []):
		best = maxi(best, level(str(s[1])))
	if bool(c.get("former_sc", false)):
		best = 4
	return best


# ---------------------------------------------------------------------------
# Hiring score
# ---------------------------------------------------------------------------
## How a club rates a candidate for a job: role fit first, then reputation,
## experience at that level, a natural next step, a small club link, and a
## seeded dash of chance that never outweighs a big gap in fit.
static func hire_score(c: Dictionary, club: String, job: String, year: int, seed: int) -> float:
	var fit := clampf((Coaches.role_fit(c, job) - 55.0) / 37.0, 0.0, 1.0)
	var rep := clampf(float(c.get("rep", 40)) / 100.0, 0.0, 1.0)
	var held := held_level(c)
	var lv := level(job)
	var exp := 1.0 if held >= lv else (0.5 if held == lv - 1 else 0.0)
	var path := 0.0
	var employed := str(c.get("status", "")) == "club"
	var cur := level(str(c.get("job", ""))) if employed else 0
	if employed and cur == lv - 1:
		path = 1.0
	var link := 0.0
	# A former player of the club: a small edge, never more than a coaching
	# connection there.
	if CoachPathway.played_for(c.get("played", {}), club):
		link = PLAYED_LINK
	if employed and str(c.get("club", "")) == club:
		link = 1.0
		# Internal succession: a settled senior assistant stepping up.
		if job == "SC" and str(c["job"]) == "SA" and tenure(c, year) >= MIN_TENURE:
			path += 0.3
	else:
		for s in c.get("stints", []):
			if str(s[0]) == club:
				link = maxf(link, 0.6)
	var score := W_FIT * fit + W_REP * rep + W_EXP * exp + W_PATH * path + W_LINK * link
	# A senior coach sacked in the last few years is a harder sell.
	if job == "SC" and year + 1 - int(c.get("last_sacked", -99)) <= SACKED_SC_PENALTY_YEARS:
		score -= 0.06
	# A coach he once played for and liked, or an old teammate after this club's staff (OldPlayers).
	return score + OldPlayers.score(c, club, job)


## Does a club renew its expiring coach `inc`? Only if no candidate who would
## take the job outscores him (hire_score, no chance) by more than
## CHANGE_COST. No dice: a club keeps the best coach it can have.
static func renews(coaches: Dictionary, inc: Dictionary, year: int, seed: int, my_club := "") -> bool:
	var club := str(inc["club"])
	var job := str(inc["job"])
	var own := hire_score(inc, club, job, year, seed)
	return own + CHANGE_COST > best_candidate_score(coaches, club, job, year, seed, str(inc["cid"]), my_club)


## The best hiring score among coaches who would take `club`'s `job` (not
## `skip`, and never one of your staff), or -INF.
static func best_candidate_score(coaches: Dictionary, club: String, job: String, year: int, seed: int,
		skip := "", my_club := "") -> float:
	var best := -INF
	for cid in coaches:
		if str(cid) == skip:
			continue
		var c: Dictionary = coaches[cid]
		if my_club != "" and str(c.get("status", "")) == "club" and str(c.get("club", "")) == my_club:
			continue
		if not would_take(c, club, job, year):
			continue
		best = maxf(best, hire_score(c, club, job, year, seed))
	return best


## `a` scored `sa` beats the current best `b` scored `sb`: higher score, ties
## to the lower cid.
static func _beats(sa: float, a: Dictionary, sb: float, b: Dictionary) -> bool:
	if sa != sb:
		return sa > sb
	return b.is_empty() or str(a.get("cid", "")) < str(b.get("cid", ""))


## A seeded roll from 0 to 1 for `key`: the same key always gives the same roll.
static func _roll(seed: int, key: String) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d|%s" % [seed, key])
	return rng.randf()


# ---------------------------------------------------------------------------
# Record upkeep
# ---------------------------------------------------------------------------
## New Phase 3 fields with safe defaults (older saves and the seed).
static func ensure_fields(c: Dictionary, year: int) -> void:
	var cid := str(c.get("cid", ""))
	if not c.has("born"):
		# The seed has no birthdays: a steady age from the record, senior
		# coaches a little older on average.
		var senior := str(c.get("job", "")) == "SC" or bool(c.get("former_sc", false))
		var base := 42 if senior else 32
		c["born"] = year - (base + int(_roll(7, "age|" + cid) * (14.0 if senior else 22.0)))
	if not c.has("rep"):
		var lv := held_level(c)
		var r: int = [30, 38, 46, 56, 66][clampi(lv, 0, 4)]
		c["rep"] = int(r + _roll(7, "rep|" + cid) * 12.0)
	if not c.has("since"):
		c["since"] = year - 1 if str(c.get("status", "")) == "club" else year
	if str(c.get("job", "")) == "SC" and str(c.get("status", "")) == "club":
		if not c.has("sc_since"):
			c["sc_since"] = year - 1
		if not c.has("contract_to"):
			c["contract_to"] = year + int(_roll(7, "con|" + cid) * 3.0)
	elif str(c.get("status", "")) == "club" and not c.has("contract_to"):
		# Assistants' terms are staggered: about a third end each season.
		c["contract_to"] = year + int(_roll(7, "acon|" + cid) * 3.0)
	for k in ["fail_streak", "protect_to"]:
		if not c.has(k):
			c[k] = 0
	if not c.has("sacked_by"):
		c["sacked_by"] = {}
	if not c.has("moves"):
		c["moves"] = []
	if not c.has("unemployed_since") and str(c.get("status", "")) != "club":
		c["unemployed_since"] = year
	# A save from before coaches were paid: what he would ask for the job he holds.
	if str(c.get("status", "")) == "club" and not c.has("wage"):
		c["wage"] = ClubMoney.coach_ask(c, str(c.get("job", "")))


## His age in `year` (45 when no birth year is on the record).
static func age(c: Dictionary, year: int) -> int:
	return year - int(c.get("born", year - 45))


## Ends his open stint (the one with no end year) at `year`.
static func _close_stint(c: Dictionary, year: int) -> void:
	for s in c.get("stints", []):
		if int(s[3]) == 0:
			s[3] = year


## `club` let him go at the end of his contract in `year` (would_take).
static func _not_renewed(c: Dictionary, club: String, year: int) -> void:
	if club == "":
		return
	if not (c.get("not_renewed_by") is Dictionary):
		c["not_renewed_by"] = {}
	(c["not_renewed_by"] as Dictionary)[club] = year


## Takes him out of his job: closes the stint, clears club, job and contract, sets his status and starts his time out of work from next season.
static func _leave_job(c: Dictionary, year: int, status := "free") -> void:
	_close_stint(c, year)
	c["status"] = status
	c["club"] = ""
	c["job"] = ""
	c["unemployed_since"] = year + 1
	c.erase("contract_to")
	c.erase("wage")
	c.erase("over_ask")


## The reputation a settled coach needs before a step up to `job` (below
## senior coach) appeals: KEEN_BASE + KEEN_PER_LEVEL a level.
const KEEN_BASE := 30
## The extra reputation the keen bar asks for each job level (see the comment above KEEN_BASE).
const KEEN_PER_LEVEL := 10


## The reputation a settled coach needs before a step up to `job` appeals.
static func keen_bar(job: String) -> int:
	return KEEN_BASE + KEEN_PER_LEVEL * level(job)


## A contract's length in seasons, by his performance: two, plus one for a
## goal met (or a flag) and one for a reputation at REP_LONG_TERM; an
## assistant at most three.
const REP_LONG_TERM := 70


## A new contract's length in seasons (see the comment above REP_LONG_TERM): at most four for a senior coach, three for an assistant.
static func term_years(c: Dictionary, job: String, met := false) -> int:
	var years := 2
	if met:
		years += 1
	if int(c.get("rep", 0)) >= REP_LONG_TERM:
		years += 1
	return mini(years, 4 if job == "SC" else 3)


## Put `c` in `club`'s `job` from next season (year + 1), on what he asks for it
## and `over` more (0.10 is 10% over) until this deal ends (row 193).
static func _appoint(c: Dictionary, club: String, job: String, year: int, seed: int, over := 0.0) -> void:
	if str(c.get("status", "")) == "club":
		_close_stint(c, year)
	# A promise is kept by the job, and moot once he leaves the club.
	if c.has("promise"):
		var pr: Dictionary = c["promise"]
		if str(pr.get("club", "")) != club or str(pr.get("job", "")) == job:
			c.erase("promise")
	c["status"] = "club"
	c["club"] = club
	c["job"] = job
	c["since"] = year + 1
	c["note"] = ""
	c.erase("unemployed_since")
	# A record made before these lists were kept (an old save, a mid-season move) has neither.
	if not c.has("stints"):
		c["stints"] = []
	if not c.has("moves"):
		c["moves"] = []
	(c["stints"] as Array).append([club, job, year + 1, 0])
	(c["moves"] as Array).append(year + 1)
	if job == "SC":
		c["former_sc"] = true
		c["sc_since"] = year + 1
		c["fail_streak"] = 0
		c["contract_to"] = year + term_years(c, "SC")
	else:
		# An assistant signs for two or three seasons, by his reputation.
		c["contract_to"] = year + term_years(c, job)
	_pay(c, over)


## Sets his wage for the deal he has just signed: his ask for the job, `over` on top.
static func _pay(c: Dictionary, over := 0.0) -> void:
	c["wage"] = ClubMoney.offer(ClubMoney.coach_ask(c, str(c.get("job", ""))), over)
	if over > 0.0:
		c["over_ask"] = over
	else:
		c.erase("over_ask")


# ---------------------------------------------------------------------------
# A rival's approach for one of your coaches (director, 2026-10-07)
# ---------------------------------------------------------------------------
## Not a bidding war: you answer with an opportunity, and he weighs it against
## the job he has been offered. The chance he stays, by what you offer and
## the level of the rival job (SC 4 .. DEV 1); his years with you add to it.
## A senior coach's job is hard to turn down; a sideways move is not.
const STAY_CHANCE := {
	"promote": {4: 0.30, 3: 0.65, 2: 0.85, 1: 0.90},
	"promise": {4: 0.20, 3: 0.45, 2: 0.60, 1: 0.70},
	"stay": {4: 0.10, 3: 0.25, 2: 0.35, 1: 0.45},
}
## A succession promise (T5.Q16, director 2026-11-10): the senior assistant's
## job within PROMISE_SEASONS seasons. Not money: a role with a timeframe.
const PROMISE_SEASONS := 2
## Each promise a club has broken him takes this off the weight any later
## offer from that club carries.
const BROKEN_TRUST := 0.15
## What each season with you adds to the chance he stays.
const STAY_LOYALTY_PER_YEAR := 0.03
## The most his seasons with you can add to the chance he stays.
const STAY_LOYALTY_MAX := 0.10


## A winning club holds him better: its board goal met, finals, a flag
## (`result`: {"met", "finals", "flag"}, the club's season as it stands).
const STAY_WIN := {"met": 0.10, "finals": 0.05, "flag": 0.15}


## The chance he stays when a rival comes: the base for your offer against the rival job's level, plus his years with you and your season, less BROKEN_TRUST for each promise this club broke him and `points` (of 100) for what the rival pays over his ask (ClubMoney.over_ask_points), held between 0 and 0.95.
static func stay_chance(c: Dictionary, offer: String, rival_job: String, year: int, result := {}, points := 0) -> float:
	var by: Dictionary = STAY_CHANCE.get(offer, {})
	var p := float(by.get(level(rival_job), 0.0))
	p += minf(STAY_LOYALTY_MAX, STAY_LOYALTY_PER_YEAR * float(tenure(c, year)))
	for k in STAY_WIN:
		if bool(result.get(k, false)):
			p += float(STAY_WIN[k])
	p -= BROKEN_TRUST * float(broken_by(c, str(c.get("club", ""))))
	p -= points / 100.0
	return clampf(snappedf(p, 0.0001), 0.0, 0.95)   # the points land on the bar exactly


## Promises `club` has broken him.
static func broken_by(c: Dictionary, club: String) -> int:
	return int((c.get("broken", {}) as Dictionary).get(club, 0))


## Promise him his club's senior assistant job: his by the start of season
## year + PROMISE_SEASONS (`year` is the season being played or just ended).
static func make_promise(c: Dictionary, year: int) -> void:
	c["promise"] = {"club": str(c.get("club", "")), "job": "SA", "by": year + PROMISE_SEASONS}


## Whether he holds a promise from `club`.
static func holds_promise(c: Dictionary, club: String) -> bool:
	var pr: Dictionary = c.get("promise", {})
	return not pr.is_empty() and str(pr.get("club", "")) == club


## Clears his promise and counts one more broken promise against the club that made it.
static func break_promise(c: Dictionary) -> void:
	var club := str((c.get("promise", {}) as Dictionary).get("club", ""))
	c.erase("promise")
	if club == "":
		return
	if not c.has("broken"):
		c["broken"] = {}
	(c["broken"] as Dictionary)[club] = broken_by(c, club) + 1


## `club` has just put `appointee` in `job`. Anyone there promised that job is
## let down (a promise kept is cleared in _appoint). Returns the news line for
## each one let down.
static func settle_promises(coaches: Dictionary, club: String, job: String, appointee: String) -> Array:
	var out := []
	for cid in coaches:
		var c: Dictionary = coaches[cid]
		if cid == appointee or not holds_promise(c, club):
			continue
		if str((c["promise"] as Dictionary).get("job", "")) == job:
			out.append(_broken_line(c))
			break_promise(c)
	return out


## What a club offers to keep him: a succession promise to a line coach, a plea
## to a senior assistant, a coach already promised the job, or a list manager or head
## of high performance, who can't hold it.
static func club_answer(c: Dictionary) -> String:
	return "stay" if str(c.get("job", "")) == "SA" or c.has("promise") or Coaches.office(c) != "" else "promise"


## The steps a club may go over a coach's ask (director 2026-12-12: up to 20%).
const OVER_STEPS := [0.0, 0.10, 0.20]


## How far over his ask a rival club goes for another club's coach: the least of
## OVER_STEPS that outweighs what his club offers, and nothing over unless its
## money covers it with every department at Standard. -1 when he would stay anyway.
## `pull`: what liking that club's coach is worth (OldPlayers.pull_points).
static func over_needed(c: Dictionary, job: String, year: int, result: Dictionary, easy: int, paid: int, pull := 0) -> float:
	var ask := ClubMoney.coach_ask(c, job)
	for over in OVER_STEPS:
		var wage := ClubMoney.offer(ask, over)
		if over > 0.0 and paid + ClubMoney.counted(wage, job) > easy:
			break
		if not stays(c, club_answer(c), job, year, 0, result, ClubMoney.over_ask_points(over) + pull):
			return over
	return -1.0


## An AI club's answer when a rival comes for one of its coaches: the same
## choices you have (a succession promise to a line coach, a plea to the
## senior assistant), weighed by the same rule. True when he stays.
static func ai_counter(c: Dictionary, rival_job: String, year: int, result: Dictionary, points := 0) -> bool:
	var offer := club_answer(c)
	if not stays(c, offer, rival_job, year, 0, result, points):
		return false
	if offer == "promise":
		make_promise(c, year)
	return true


## Does he stay? When what you offer, his years with you and your club's
## season (result) outweigh the rival job (stay_chance at least STAY_BAR). No roll: the same answer every time.
const STAY_BAR := 0.5


## Whether he stays: stay_chance at least STAY_BAR. `_seed` is not used.
static func stays(c: Dictionary, offer: String, rival_job: String, year: int, _seed: int, result := {}, points := 0) -> bool:
	return stay_chance(c, offer, rival_job, year, result, points) >= STAY_BAR


## Your coach steps up to senior assistant at your club, from next season.
static func promote_to_sa(c: Dictionary, club: String, year: int, seed: int) -> void:
	_appoint(c, club, "SA", year, seed)


# ---------------------------------------------------------------------------
# The offseason
# ---------------------------------------------------------------------------
## One offseason. `ctx`:
##   coaches     cid -> record (mutated in place)
##   archive     cid -> slim record of notable departed coaches (mutated)
##   year        the season just finished
##   my_club     your club ("" in a probe with no human club)
##   clubs       clubs active next season (expansion clubs included)
##   results     club -> {"met": bool, "severe": bool, "finals": bool}
##   premier     this season's premier
##   seed        the career seed
##   release     cids you released this offseason (already free)
##   protected   cids of your coaches no rival may take this offseason: every
##               one you kept or were never asked about (GameState approaches)
##   promised    cid -> [club, job, over]: your coaches leaving for a job agreed
##               in the finals, and how far over his ask he was offered; that job
##               is his when it opens, and no other
##   money       club -> {"most", "easy"}: what it may pay its coaches with every
##               department at Minimal, and at Standard (ClubMoney.market_money);
##               left out, no club is short of money
## Returns {"news": [...], "vacancies": [{job, reason}], "log": {...}} where
## vacancies are your club's jobs left for you to fill.
static func offseason(ctx: Dictionary) -> Dictionary:
	var coaches: Dictionary = ctx["coaches"]
	var archive: Dictionary = ctx.get("archive", {})
	var year := int(ctx["year"])
	var my_club := str(ctx.get("my_club", ""))
	var clubs: Array = ctx["clubs"]
	var results: Dictionary = ctx.get("results", {})
	var seed := int(ctx.get("seed", 0))
	var news: Array = []   # [priority, text]
	var log := {"sackings": 0, "retired": 0, "expired": 0, "sc_changes": 0, "internal_sc": 0,
			"promotions": 0, "poached_from_you": 0, "held": 0, "broken": 0, "generated": 0, "emergency": 0,
			"line_to_sc": 0, "archived": 0, "pruned": 0}
	var my_vacancies: Array = []
	var kept_by_you: Dictionary = ctx.get("protected", {})
	var promised: Dictionary = ctx.get("promised", {})
	var money: Dictionary = ctx.get("money", {})

	for cid in coaches:
		ensure_fields(coaches[cid], year)
	OldPlayers.mark(coaches, my_club)

	_develop(coaches, year, seed)
	_develop_offices(coaches, year, seed)
	_reputation(coaches, results, str(ctx.get("premier", "")), year)

	# Retirements.
	for cid in coaches.keys():
		var c: Dictionary = coaches[cid]
		var a := age(c, year + 1)
		var go := a >= RETIRE_BY or (a >= RETIRE_FROM
				and _roll(seed, "retire|%d|%s" % [year, cid]) < float(a - RETIRE_FROM + 1) * 0.12)
		if not go:
			continue
		var was_club := str(c.get("club", ""))
		var was_job := str(c.get("job", ""))
		if str(c.get("status", "")) == "club":
			_leave_job(c, year, "retired")
			if was_club == my_club:
				my_vacancies.append({"job": was_job, "reason": "%s has retired." % _name(c)})
				news.append([1, "Our %s, %s, has retired." % [_job_word(was_job), _name(c)]])
			elif was_job == "SC":
				news.append([2, "%s coach %s has retired." % [GameDB.club_name(was_club), _name(c)]])
		c["status"] = "retired"
		log["retired"] += 1

	# Senior coaches: contract expiry and sackings.
	var sack_list: Array = []
	for cid in coaches:
		var c: Dictionary = coaches[cid]
		if str(c.get("status", "")) != "club" or str(c.get("job", "")) != "SC":
			continue
		var club := str(c["club"])
		if club == my_club or not results.has(club):
			continue
		var r: Dictionary = results[club]
		var first := int(c.get("sc_since", year)) >= year
		if bool(r.get("met", true)):
			c["fail_streak"] = 0
		elif not first:
			c["fail_streak"] = int(c.get("fail_streak", 0)) + 1
		if str(ctx.get("premier", "")) == club:
			c["protect_to"] = year + PREMIER_PROTECTION
		var protected := int(c.get("protect_to", 0)) > year
		var fails := int(c["fail_streak"])
		if not protected and not first and (str(r.get("president", "")) != "" or fails >= 2 or (fails >= 1 and bool(r.get("severe", false))
				and year - int(c.get("sc_since", year)) >= 2)):
			sack_list.append([fails + (1 if bool(r.get("severe", false)) else 0), cid])
		elif int(c.get("contract_to", year + 1)) <= year:
			# A coach who met his goal has earned his renewal; otherwise the club
			# keeps him only if no better candidate would take the job.
			if _can_keep(coaches, c, money) and (bool(r.get("met", false)) or renews(coaches, c, year, seed, my_club)):
				var won := str(ctx.get("premier", "")) == club
				c["contract_to"] = year + term_years(c, "SC", bool(r.get("met", false)) or won)
				_pay(c)
			else:
				_not_renewed(c, club, year)
				_leave_job(c, year)
				log["expired"] += 1
				news.append([2, "%s have not renewed %s's contract." % [GameDB.club_name(club), _name(c)]])
	# Assistants at the end of their term (AI clubs; yours wait for you):
	# a club keeps him unless a better candidate would take the job (renews).
	for cid in coaches.keys():
		var c: Dictionary = coaches[cid]
		if str(c.get("status", "")) != "club" or str(c.get("job", "")) == "SC" \
				or str(c.get("club", "")) == my_club or int(c.get("contract_to", year + 1)) > year:
			continue
		if _can_keep(coaches, c, money) and renews(coaches, c, year, seed, my_club):
			c["contract_to"] = year + term_years(c, str(c["job"]))
			_pay(c)
		else:
			_not_renewed(c, str(c.get("club", "")), year)
			_leave_job(c, year)
			log["assistant_expired"] = int(log.get("assistant_expired", 0)) + 1
	sack_list.sort_custom(func(a, b): return int(a[0]) > int(b[0]))
	for i in range(sack_list.size()):
		var c: Dictionary = coaches[str(sack_list[i][1])]
		var club := str(c["club"])
		(c["sacked_by"] as Dictionary)[club] = year
		c["last_sacked"] = year
		c["rep"] = maxi(20, int(c.get("rep", 50)) - 8)
		_leave_job(c, year)
		log["sackings"] += 1
		# His president's doing, when it was (Presidents.sack_reason).
		var why := str((results.get(club, {}) as Dictionary).get("president", ""))
		news.append([2, "%s have sacked senior coach %s.%s" % [GameDB.club_name(club), _name(c), "" if why == "" else " %s." % why]])

	# Coaches you released are already free; nothing else to do for them.

	# Former players whose pathway years are up join the market.
	_enter_from_pathway(coaches, year, my_club, clubs, news, log)

	# Fill every vacancy, senior jobs first. A promotion from another club
	# opens his old job, which joins the queue; each coach moves at most once.
	var moved := {}
	var held := {}
	var poached_from_you := _ai_make_room(coaches, clubs, my_club, year, seed, results, promised,
			kept_by_you, moved, held, my_vacancies, news, log, money)
	var guard := 0
	while guard < 2000:
		guard += 1
		var vac := _next_vacancy(coaches, clubs, my_club)
		if vac.is_empty():
			break
		var club := str(vac["club"])
		var job := str(vac["job"])
		if club == my_club:
			# Your jobs wait for you; they are not filled here.
			if not _has_pending(my_vacancies, job):
				my_vacancies.append({"job": job, "reason": ""})
			_block(coaches, club, job)
			continue
		var best := {}
		var best_score := -INF
		var purse: Dictionary = money.get(club, NO_LIMIT)
		var paid := ClubMoney.staff_wages(coaches, club, job)
		var overs := {}
		for cid in promised:
			var deal: Array = promised[cid]
			if str(deal[0]) == club and str(deal[1]) == job and not moved.has(cid) and coaches.has(cid):
				best = coaches[cid]
				best_score = INF
				overs[cid] = float(deal[2]) if deal.size() > 2 else 0.0
		# A promise his club made him comes first (the same rule for every club).
		if best_score != INF:
			for cid in coaches:
				var h: Dictionary = coaches[cid]
				if not moved.has(cid) and str(h.get("status", "")) == "club" and str(h.get("club", "")) == club \
						and holds_promise(h, club) and str(h["promise"]["job"]) == job:
					best = h
					best_score = INF
					break
		for cid in coaches:
			if best_score == INF:
				break
			var c: Dictionary = coaches[cid]
			# A step up, or the same job with a year or less on his contract
			# (would_listen): the rule you play by.
			if moved.has(cid) or promised.has(cid) or held.has(cid) or not would_listen(c, club, job, year):
				continue
			if club != my_club and job != "SC" and OldPlayers.waits(coaches, c, my_club, year):
				continue
			var home := str(c.get("club", "")) if str(c.get("status", "")) == "club" else ""
			var others := paid - (ClubMoney.paid_to(c) if home == club else 0)
			if others + ClubMoney.counted(ClubMoney.coach_ask(c, job), job) > int(purse["most"]):
				continue   # out of its reach with every department at Minimal
			if home not in ["", club, my_club]:
				# A rival's approach is answered once a season, by the same rule as yours.
				held[cid] = true
				var over := over_needed(c, job, year, results.get(home, {}), int(purse["easy"]), paid, OldPlayers.pull_points(c, club))
				if over < 0.0:
					ai_counter(c, job, year, results.get(home, {}), OldPlayers.pull_points(c, club))
					log["held"] += 1
					continue
				overs[cid] = over
				held.erase(cid)
			elif home == my_club and home != "":
				# You answer for yours (GameState approaches): he is offered what would beat the usual answer.
				overs[cid] = maxf(0.0, over_needed(c, job, year, results.get(home, {}), int(purse["easy"]), paid, OldPlayers.pull_points(c, club)))
			if str(c.get("status", "")) == "club" and str(c["club"]) == my_club \
					and (poached_from_you >= MAX_POACHED_FROM_YOU or kept_by_you.has(cid)):
				continue
			var s := hire_score(c, club, job, year, seed)
			# A club takes a man for the job he already does elsewhere only when
			# he is clearly the better pick (CHANGE_COST), as it renews.
			if home not in ["", club] and move_kind(str(c.get("job", "")), job) == "lateral":
				s -= CHANGE_COST
			if _beats(s, c, best_score, best):
				best_score = s
				best = c
		if best.is_empty():
			best = _generate(coaches, year, seed, log, job)
			log["emergency"] += 1
		var from_club := str(best.get("club", "")) if str(best.get("status", "")) == "club" else ""
		var from_job := str(best.get("job", "")) if from_club != "" else ""
		var outside_sc := job == "SC" and from_club != club
		var first_job := (best.get("stints", []) as Array).is_empty()
		var paid_over := float(overs.get(str(best["cid"]), 0.0))
		if paid_over > 0.0:
			log["over_ask"] = int(log.get("over_ask", 0)) + 1
		_appoint(best, club, job, year, seed, paid_over)
		for line in settle_promises(coaches, club, job, str(best["cid"])):
			log["broken"] += 1
			if club == my_club:
				news.append([1, line])
		if first_job and str(best.get("former_player_id", "")) != "" and job != "SC":
			_first_job_news(best, club, job, my_club, news)
		moved[str(best["cid"])] = true
		if from_club != "":
			log["promotions"] += 1
			if from_club != club and move_kind(from_job, job) == "lateral":
				log["lateral"] = int(log.get("lateral", 0)) + 1
			if from_club == my_club:
				poached_from_you += 1
				log["poached_from_you"] += 1
				my_vacancies.append({"job": from_job, "reason": "%s left to become %s at %s." % [
						_name(best), _job_phrase(job), GameDB.club_name(club)]})
				news.append([1, "Our %s, %s, has accepted the %s role at %s." % [
						_job_word(from_job), _name(best), _job_word(job), GameDB.club_name(club)]])
		if job == "SC":
			OldPlayers.mark(coaches, my_club)
			log["sc_changes"] += 1
			if from_club == club:
				log["internal_sc"] += 1
				news.append([2, "%s have promoted %s to senior coach." % [GameDB.club_name(club), _name(best)]])
			else:
				if from_job in ["MID", "FWD", "DEF"]:
					log["line_to_sc"] += 1
				news.append([2, "%s have appointed %s as senior coach." % [GameDB.club_name(club), _name(best)]])
			# A new senior coach from outside brings his own assistant when a
			# better one would take the job (renews: no roll).
			if outside_sc:
				for cid in coaches:
					var sa: Dictionary = coaches[cid]
					if str(sa.get("status", "")) == "club" and str(sa["club"]) == club \
							and str(sa["job"]) == "SA" and not moved.has(cid):
						if not renews(coaches, sa, year, seed, my_club):
							_leave_job(sa, year)
						break
		elif GameDB.enter_year(club) == year + 1:
			news.append([3, "%s appoint %s (%s)." % [GameDB.club_name(club), _name(best), _job_word(job)]])
	_unblock(coaches)
	# A job agreed in the finals that never came open: he stays where he is.
	for cid in promised:
		if not moved.has(cid) and coaches.has(cid):
			news.append([1, "%s's move to %s fell through when the job never came up. %s stays with us." % [
					_name(coaches[cid]), GameDB.club_name(str((promised[cid] as Array)[0])), Coaches.said("He", coaches[cid])]])

	# Promises whose time ran out: the job never came, and he remembers.
	for cid in coaches:
		var c: Dictionary = coaches[cid]
		if not c.has("promise"):
			continue
		var pr: Dictionary = c["promise"]
		if str(c.get("status", "")) != "club" or str(c.get("club", "")) != str(pr.get("club", "")):
			c.erase("promise")
		elif int(pr.get("by", 0)) <= year + 1 and str(pr.get("club", "")) != my_club:
			# Your open jobs wait for you, so yours are judged when the season
			# starts (GameState._expire_my_promises).
			break_promise(c)
			log["broken"] += 1

	_prune(coaches, archive, year, my_club, log)
	_top_up(coaches, year, seed, log, clubs)
	_top_up_offices(coaches, year, seed, log, clubs)

	news.sort_custom(func(a, b): return int(a[0]) < int(b[0]))
	var texts: Array = []
	for n in news.slice(0, NEWS_CAP):
		texts.append(str(n[1]))
	return {"news": texts, "vacancies": my_vacancies, "log": log}


## How far a coach who would come must outscore the man in a filled job
## (hire_score) before a club makes room for him: well past CHANGE_COST, the
## gap that ends a renewal, since this ends a contract with time left on it.
const ROOM_MARGIN := 0.25
## Whether a rival can pay what its coach `c` asks to re-sign, beside the rest of its staff
## (your staff are checked the same way: GameState._settle_staff_contracts).
static func _can_keep(coaches: Dictionary, c: Dictionary, money: Dictionary) -> bool:
	var club := str(c["club"])
	var job := str(c["job"])
	var purse: Dictionary = money.get(club, NO_LIMIT)
	return ClubMoney.staff_wages(coaches, club, job) + ClubMoney.counted(ClubMoney.coach_ask(c, job), job) <= int(purse["most"])


## A club whose money the caller did not give (the `money` context): never short.
const NO_LIMIT := {"most": 1000000000, "easy": 1000000000}


## The club's jobs nobody holds right now.
static func _open_jobs(coaches: Dictionary, club: String) -> Array:
	var staff := Coaches.staff(coaches, club)
	var out := []
	for job in FILL_ORDER:
		if not staff.has(job):
			out.append(job)
	return out


## Rival clubs make room by your rule (row 191 step 5, director 11-12 Dec):
## at most once a club an off-season, for an assistant's job, when a coach who
## would come (would_listen: out of work, or a rival's coach for a step up or
## for the same job with a year or less left) beats the man in it by
## ROOM_MARGIN. His club answers first (ai_counter), as yours does; if it
## keeps him, nothing moves. Otherwise the man in the job steps down to an
## open lower job if he agrees (would_step_down), or leaves as one the club
## let go, and the newcomer takes the job. Your coaches go only as the
## vacancy fill takes them: not one you kept or were never asked about, at
## most MAX_POACHED_FROM_YOU, and a deal you agreed in the finals for a
## filled job is honoured here first. Returns how many of yours went.
static func _ai_make_room(coaches: Dictionary, clubs: Array, my_club: String, year: int, seed: int,
		results: Dictionary, promised: Dictionary, kept_by_you: Dictionary, moved: Dictionary,
		held: Dictionary, my_vacancies: Array, news: Array, log: Dictionary, money := {}) -> int:
	var poached := 0
	var done := {}
	# A deal you agreed in the finals for a job someone holds: room is made.
	for cid in promised:
		var deal: Array = promised[cid]
		var club := str(deal[0])
		var job := str(deal[1])
		var inc_id := str(Coaches.staff(coaches, club).get(job, ""))
		if job == "SC" or inc_id == "" or done.has(club) or moved.has(cid) or not coaches.has(cid):
			continue
		_room_move(coaches, coaches[inc_id], coaches[cid], club, job, year, seed, my_club, moved,
				my_vacancies, news, log, float(deal[2]) if deal.size() > 2 else 0.0)
		poached += 1
		done[club] = true
	for club in clubs:
		if club == my_club or done.has(club) or GameDB.enter_year(club) == year + 1:
			continue
		var staff := Coaches.staff(coaches, club)
		for job in FILL_ORDER:
			if job == "SC" or not staff.has(job) or moved.has(str(staff[job])):
				continue
			var inc: Dictionary = coaches[str(staff[job])]
			var bar := hire_score(inc, club, job, year, seed) + ROOM_MARGIN
			var best := {}
			var best_score := -INF
			var purse: Dictionary = money.get(club, NO_LIMIT)
			var paid := ClubMoney.staff_wages(coaches, club, job)
			# The man who steps down is still paid, at his new job's wage.
			var lower := step_down_job(inc, _open_jobs(coaches, club)) if would_step_down(inc, year) else ""
			if lower != "":
				paid += ClubMoney.coach_ask(inc, lower)
			for cid in coaches:
				var c: Dictionary = coaches[cid]
				if moved.has(cid) or promised.has(cid) or held.has(cid):
					continue
				var home := str(c.get("club", "")) if str(c.get("status", "")) == "club" else ""
				if home == club:
					continue
				if home == my_club and (kept_by_you.has(cid) or poached >= MAX_POACHED_FROM_YOU):
					continue
				if not would_listen(c, club, job, year):
					continue
				if paid + ClubMoney.counted(ClubMoney.coach_ask(c, job), job) > int(purse["most"]):
					continue
				var sc := hire_score(c, club, job, year, seed)
				if sc >= bar and _beats(sc, c, best_score, best):
					best_score = sc
					best = c
			if best.is_empty():
				continue
			var from := str(best.get("club", "")) if str(best.get("status", "")) == "club" else ""
			var over := 0.0
			if from not in ["", my_club]:
				# His club answers once a season, by the same rule as yours.
				held[str(best["cid"])] = true
				over = over_needed(best, job, year, results.get(from, {}), int(purse["easy"]), paid, OldPlayers.pull_points(best, club))
				if over < 0.0:
					ai_counter(best, job, year, results.get(from, {}), OldPlayers.pull_points(best, club))
					log["held"] += 1
					continue
				held.erase(str(best["cid"]))
			if from == my_club and from != "":
				over = maxf(0.0, over_needed(best, job, year, results.get(from, {}), int(purse["easy"]), paid, OldPlayers.pull_points(best, club)))
				poached += 1
			_room_move(coaches, inc, best, club, job, year, seed, my_club, moved, my_vacancies, news, log, over)
			done[club] = true
			break
	log["poached_from_you"] += poached
	return poached


## One room made at `club`: the man in `job` steps down or leaves, and `who`
## takes the job (his old job, if he had one, joins the vacancies).
static func _room_move(coaches: Dictionary, inc: Dictionary, who: Dictionary, club: String, job: String,
		year: int, seed: int, my_club: String, moved: Dictionary, my_vacancies: Array, news: Array,
		log: Dictionary, over := 0.0) -> void:
	var from := str(who.get("club", "")) if str(who.get("status", "")) == "club" else ""
	var from_job := str(who.get("job", "")) if from != "" else ""
	var lower := ""
	if would_step_down(inc, year):
		var open := _open_jobs(coaches, club)
		lower = step_down_job(inc, open)
	if lower != "":
		_appoint(inc, club, lower, year, seed)
	else:
		(inc["sacked_by"] as Dictionary)[club] = year
		_leave_job(inc, year)
	moved[str(inc["cid"])] = true
	_appoint(who, club, job, year, seed, over)
	if over > 0.0:
		log["over_ask"] = int(log.get("over_ask", 0)) + 1
	settle_promises(coaches, club, job, str(who["cid"]))
	moved[str(who["cid"])] = true
	log["room"] = int(log.get("room", 0)) + 1
	if lower != "":
		log["room_stepped_down"] = int(log.get("room_stepped_down", 0)) + 1
	if from != "":
		log["promotions"] += 1
		if move_kind(from_job, job) == "lateral":
			log["lateral"] = int(log.get("lateral", 0)) + 1
	if from == my_club:
		my_vacancies.append({"job": from_job, "reason": "%s left to become %s at %s." % [
				_name(who), _job_phrase(job), GameDB.club_name(club)]})
		news.append([1, "Our %s, %s, has accepted the %s role at %s." % [
				_job_word(from_job), _name(who), _job_word(job), GameDB.club_name(club)]])
	elif job == "SA":
		var went := "moves down to %s" % _job_word(lower) if lower != "" else "has left"
		news.append([3, "%s have brought in %s as senior assistant; %s %s." % [
				GameDB.club_name(club), _name(who), _name(inc), went]])


## Clubs with nobody on staff - a created club in a new career's first season,
## or one an older save brought in that way - are staffed the way an expansion
## club is before it plays (step 6): from coaches out of work, best fit first,
## a newly made coach when nobody suits. Nobody is taken from another club, and
## your senior coach's job is yours. `year` is the season before the one about
## to be played. Returns what was filled: [{club, job, cid}].
static func staff_new_clubs(coaches: Dictionary, clubs: Array, my_club: String, year: int, seed: int) -> Array:
	var filled := []
	var log := {"generated": 0}
	for club in clubs:
		var held := Coaches.staff(coaches, club)
		if Coaches.JOBS.any(func(j): return held.has(j)):
			continue
		for job in FILL_ORDER:
			if held.has(job) or (job == "SC" and club == my_club):
				continue
			if job == "SC":
				var first := _foundation_coach(coaches, str(club), year)
				if not first.is_empty():
					ensure_fields(first, year + 1)
					_appoint(first, club, job, year, seed)
					filled.append({"club": club, "job": job, "cid": str(first["cid"])})
					continue
			var best := {}
			var best_score := -INF
			for cid in coaches:
				var c: Dictionary = coaches[cid]
				if str(c.get("status", "")) == "club" or not would_take(c, club, job, year):
					continue
				var probe := c.duplicate(true)
				ensure_fields(probe, year + 1)
				var s := hire_score(probe, club, job, year, seed)
				if _beats(s, c, best_score, best):
					best_score = s
					best = c
			if best.is_empty():
				best = _generate(coaches, year, seed, log, job)
			ensure_fields(best, year + 1)
			_appoint(best, club, job, year, seed)
			filled.append({"club": club, "job": job, "cid": str(best["cid"])})
	return filled


## A new club's real first senior coach, in a past season (bug bash 2026-11-23:
## the Crows' first coach was Graham Cornes, not whoever the market offered).
## Season the club first played -> its coach, from each club's Wikipedia page.
const FOUNDATION_SC := {
	"ADE|1991": "Graham Cornes", "FRE|1995": "Gerard Neesham", "PAD|1997": "John Cahill",
	"GCS|2011": "Guy McKenna", "GWS|2012": "Kevin Sheedy",
}


## The real first coach of `club`, entering after season `year`, when he is
## free to take the job: his record from the pool, or a new one at the era
## senior coaches' skills. {} when the club has none on record, or he holds a
## senior job in this career (the market then chooses, as for any club).
static func _foundation_coach(coaches: Dictionary, club: String, year: int) -> Dictionary:
	var name := str(FOUNDATION_SC.get("%s|%d" % [club, year + 1], ""))
	if name == "" or not EraRules.is_era(year + 1):
		return {}
	for cid in coaches:
		var c: Dictionary = coaches[cid]
		if str(c.get("real_name", "")) == name:
			if str(c.get("status", "")) == "club" and str(c.get("job", "")) == "SC":
				return {}
			return c
	var cid := "C_" + name.to_lower().replace(" ", "_")
	var c := {
		"cid": cid, "real_name": name, "generic_name": _gen_name(cid, 0), "former_player_id": "",
		"skills": Coaches.ERA_SC_SKILLS.duplicate(), "spec": "", "status": "free", "club": "", "job": "",
		"free_from": 0, "stints": [], "former_sc": false, "note": "", "origin": "seed", "played": {},
	}
	coaches[cid] = c
	return c


## Every job nobody holds at `clubs` (your senior job aside) taken by a new
## coach, generated as a new club's are: a past season's start, whose file
## names only the senior coaches (Coaches.seed_era). `year` is the season
## before the first.
static func fill_with_new(coaches: Dictionary, clubs: Array, my_club: String, year: int, seed: int) -> void:
	var log := {"generated": 0}
	for club in clubs:
		var held := Coaches.staff(coaches, club)
		for job in FILL_ORDER:
			if held.has(job) or (job == "SC" and club == my_club):
				continue
			var c := _generate(coaches, year, seed, log, job)
			ensure_fields(c, year + 1)
			_appoint(c, club, job, year, seed)


## The highest vacancy left: a job at an active club nobody holds.
static func _next_vacancy(coaches: Dictionary, clubs: Array, my_club: String) -> Dictionary:
	var held := {}
	for cid in coaches:
		var c: Dictionary = coaches[cid]
		if str(c.get("status", "")) == "club" or str(c.get("status", "")) == "blocked":
			held["%s|%s" % [str(c["club"]), str(c["job"])]] = true
	for job in FILL_ORDER:
		for club in clubs:
			if job == "SC" and club == my_club:
				continue
			if not held.has("%s|%s" % [club, job]):
				return {"club": club, "job": job}
	return {}


## Your vacancies are held open while the league fills around them: a
## placeholder record, removed again before returning.
static func _block(coaches: Dictionary, club: String, job: String) -> void:
	coaches["__block_%s_%s" % [club, job]] = {"cid": "__block", "status": "blocked",
			"club": club, "job": job, "skills": {}, "stints": []}


## Removes every placeholder record _block added.
static func _unblock(coaches: Dictionary) -> void:
	for cid in coaches.keys():
		if str(cid).begins_with("__block_"):
			coaches.erase(cid)


## Whether `vacancies` already holds a vacancy for `job`.
static func _has_pending(vacancies: Array, job: String) -> bool:
	for v in vacancies:
		if str(v["job"]) == job:
			return true
	return false


# ---------------------------------------------------------------------------
# Development, reputation, departures, generation
# ---------------------------------------------------------------------------
## A season in a job: the skill the job leans on grows 0-2, another 0-1,
## slower near the top; from 60 a coach slowly declines. Coaches out of
## work drift a little. Then the population is re-anchored so the average
## stays in the low 70s and Elite stays rare.
static func _develop(coaches: Dictionary, year: int, seed: int) -> void:
	var main_for := {"SC": "tactics", "SA": "manage", "MID": "teach", "FWD": "teach",
			"DEF": "teach", "DEV": "teach"}
	for cid in coaches:
		var c: Dictionary = coaches[cid]
		var status := str(c.get("status", ""))
		if status == "retired" or CoachPathway.in_pathway(c) or Coaches.office(c) != "":
			continue
		var sk: Dictionary = c["skills"]
		var r: Callable = func(k: String) -> float: return _roll(seed, "dev|%d|%s|%s" % [year, cid, k])
		if status == "club":
			var main := str(main_for.get(str(c["job"]), "teach"))
			if str(c["job"]) == "DEV" and r.call("devmix") < 0.4:
				main = "manage"
			var g := int(r.call("main") * 2.5)
			if int(sk.get(main, 70)) >= 80 and r.call("slow") < 0.65:
				g = maxi(0, g - 1)
			sk[main] = int(sk.get(main, 70)) + g
			var others := ["teach", "tactics", "manage"]
			others.erase(main)
			var other := str(others[int(r.call("which") * 2.0)])
			sk[other] = int(sk.get(other, 70)) + int(r.call("other") * 2.0)
		elif r.call("drift") < 0.3:
			var k := str(["teach", "tactics", "manage"][int(r.call("dk") * 3.0)])
			sk[k] = int(sk.get(k, 70)) - 1
		if age(c, year + 1) >= 60:
			for k in ["teach", "tactics", "manage"]:
				if r.call("old" + k) < 0.4:
					sk[k] = int(sk.get(k, 70)) - 1
	# Re-anchor: shift the active population's mean back to ANCHOR_MEAN.
	var total := 0.0
	var n := 0
	for cid in coaches:
		var c: Dictionary = coaches[cid]
		if str(c.get("status", "")) == "retired" or CoachPathway.in_pathway(c) or Coaches.office(c) != "":
			continue
		for k in ["teach", "tactics", "manage"]:
			total += float(c["skills"].get(k, 70))
			n += 1
	var shift := 0.0
	if n > 0:
		shift = ANCHOR_MEAN - total / float(n)
	var step := int(round(clampf(shift, -1.0, 1.0)))
	for cid in coaches:
		var c: Dictionary = coaches[cid]
		if CoachPathway.in_pathway(c) or Coaches.office(c) != "":
			continue
		for k in ["teach", "tactics", "manage"]:
			c["skills"][k] = clampi(int(c["skills"].get(k, 70)) + step, SKILL_MIN, SKILL_MAX)


## The same season for the list managers, and then for the heads of high
## performance: the one skill grows, drifts and declines as a coach's main one
## does, and each group is held to ANCHOR_MEAN by itself. No slowing near the top:
## with one skill to a man that emptied the Elite grade within a few seasons.
static func _develop_offices(coaches: Dictionary, year: int, seed: int) -> void:
	for job in Coaches.OFFICE_JOBS:
		var k := str(Coaches.OFFICE_SKILL[job])
		var them := []
		var total := 0.0
		for cid in coaches:
			var c: Dictionary = coaches[cid]
			if Coaches.office(c) != job or str(c.get("status", "")) == "retired":
				continue
			var r: Callable = func(what: String) -> float: return _roll(seed, "dev|%d|%s|%s" % [year, cid, what])
			var v := Coaches.skill(c, k)
			if str(c.get("status", "")) == "club":
				v += int(r.call("main") * 2.5)
			elif r.call("drift") < 0.3:
				v -= 1
			if age(c, year + 1) >= 60 and r.call("old" + k) < 0.4:
				v -= 1
			c["skills"][k] = v
			total += v
			them.append(c)
		var step := 0 if them.is_empty() else int(round(clampf(ANCHOR_MEAN - total / them.size(), -1.0, 1.0)))
		for c in them:
			c["skills"][k] = clampi(int(c["skills"][k]) + step, SKILL_MIN, SKILL_MAX)


## Reputation follows results for senior coaches and service for assistants;
## it opens doors, it does not make anyone a better coach.
static func _reputation(coaches: Dictionary, results: Dictionary, premier: String, year: int) -> void:
	for cid in coaches:
		var c: Dictionary = coaches[cid]
		var status := str(c.get("status", ""))
		if CoachPathway.in_pathway(c):
			continue   # out of sight in the pathways: nothing to judge yet
		var rep := int(c.get("rep", 40))
		# A playing name opens early doors; over his first seasons in coaching
		# it washes out and his coaching record takes over.
		var fame_left := int(c.get("fame_left", 0))
		if fame_left > 0:
			var d := mini(fame_left, maxi(1, int(ceil(float(c.get("fame", 0)) / float(CoachPathway.FAME_FADE_YEARS)))))
			rep -= d
			c["fame_left"] = fame_left - d
		if status == "club":
			var club := str(c["club"])
			var r: Dictionary = results.get(club, {})
			if str(c["job"]) == "SC":
				rep += 4 if bool(r.get("met", false)) else -4
				if bool(r.get("finals", false)):
					rep += 2
				if premier == club:
					rep += 10
			else:
				rep += 2 if str(c["job"]) == "SA" else 1
				if premier == club:
					rep += 2
		elif status == "free" or status == "away" or status == "out":
			rep -= 2
		c["rep"] = clampi(rep, 10, 99)


## Coaches out of work for UNEMPLOYED_YEARS, and the retired, leave the
## records; the notable are kept in the archive.
static func _prune(coaches: Dictionary, archive: Dictionary, year: int, my_club: String, log: Dictionary) -> void:
	for cid in coaches.keys():
		var c: Dictionary = coaches[cid]
		var status := str(c.get("status", ""))
		var gone := status == "retired"
		if (status == "free" or status == "away") \
				and year + 1 - int(c.get("unemployed_since", year + 1)) >= UNEMPLOYED_YEARS:
			gone = true
		if not gone:
			continue
		if _notable(c, my_club):
			archive[cid] = {"cid": cid, "real_name": c.get("real_name", ""),
					"generic_name": c.get("generic_name", ""), "stints": c.get("stints", []),
					"former_sc": c.get("former_sc", false), "left": year + 1,
					"former_player_id": c.get("former_player_id", ""), "spec": c.get("spec", ""),
					"played": c.get("played", {}), "coty": c.get("coty", []),
					# How each job ended and how he went, for his career story (RivalTale).
					"sacked_by": c.get("sacked_by", {}), "not_renewed_by": c.get("not_renewed_by", {}), "retired": status == "retired",
					CoachTurns.KEY: {"log": (c.get(CoachTurns.KEY, {}) as Dictionary).get("log", [])}}
			log["archived"] += 1
		else:
			log["pruned"] += 1
		coaches.erase(cid)


## Whether a departing coach is worth keeping in the archive: a former senior coach, a seeded coach, anyone who coached your club, a former player past the archive bars, or eight seasons coaching.
static func _notable(c: Dictionary, my_club: String) -> bool:
	if bool(c.get("former_sc", false)) or str(c.get("origin", "")) == "seed":
		return true
	var seasons := 0
	for s in c.get("stints", []):
		if str(s[0]) == my_club:
			return true
		seasons += maxi(1, int(s[3]) - int(s[2]) + 1) if int(s[3]) > 0 else 1
	# A former player's two careers together are worth keeping sooner: a few
	# seasons coaching, a long playing career, or one of your own players.
	var played: Dictionary = c.get("played", {})
	if not played.is_empty():
		if seasons >= EX_PLAYER_ARCHIVE_SEASONS or int(played.get("games", 0)) >= EX_PLAYER_ARCHIVE_GAMES:
			return true
		if my_club != "" and CoachPathway.games_for(played, my_club) >= MY_PLAYER_GAMES:
			return true
	return seasons >= 8


## Keep the market deep: generated state-league and pathway coaches when the
## available/away pool runs short (more in an expansion year).
static func _top_up(coaches: Dictionary, year: int, seed: int, log: Dictionary, clubs: Array) -> void:
	var pool := 0
	for cid in coaches:
		var s := str(coaches[cid].get("status", ""))
		if (s == "free" or s == "away") and Coaches.office(coaches[cid]) == "":
			pool += 1
	var target := POOL_TOP
	for club in clubs:
		if GameDB.enter_year(club) == year + 2:
			target += 8   # next year's new club will hire six
	# Generated coaches are the top-up, not a fixed supply: former players
	# coming through the pathways take their place as the pipeline fills.
	var coming := 0
	for cid in coaches:
		if CoachPathway.in_pathway(coaches[cid]):
			coming += 1
	target = maxi(POOL_FLOOR, target - coming)
	if pool >= mini(POOL_MIN, target) and pool >= target - 6:
		return
	while pool < target:
		_generate(coaches, year, seed, log, "")
		pool += 1


## Keeps OFFICE_POOL list managers and as many heads of high performance out of
## work, one more each before a new club enters.
static func _top_up_offices(coaches: Dictionary, year: int, seed: int, log: Dictionary, clubs: Array) -> void:
	var coming := clubs.filter(func(club): return GameDB.enter_year(club) == year + 2).size()
	for job in Coaches.OFFICE_JOBS:
		var pool := 0
		for cid in coaches:
			if Coaches.office(coaches[cid]) == job and str(coaches[cid].get("status", "")) in ["free", "away"]:
				pool += 1
		while pool < OFFICE_POOL + coming:
			_generate(coaches, year, seed, log, job)
			pool += 1


## A list manager or head of high performance (`job`) as a new record: a made-up
## name, never a real person's (none is researched), and the one skill, `centre`
## with `spread` either side, most near the middle. He is out of work until appointed.
static func _new_office(coaches: Dictionary, cid: String, job: String, year: int, seed: int,
		centre: float, spread: float) -> Dictionary:
	var v := centre + (_roll(seed, "gen|%s|s1" % cid) + _roll(seed, "gen|%s|s2" % cid) - 1.0) * spread
	var c := {
		"cid": cid, "real_name": "", "generic_name": _gen_name(cid, seed), "former_player_id": "",
		"office": job, "skills": {str(Coaches.OFFICE_SKILL[job]): clampi(int(round(v)), SKILL_MIN, SKILL_MAX)},
		"spec": "", "status": "free", "club": "", "job": "", "free_from": 0, "stints": [],
		"former_sc": false, "note": "", "origin": "generated", "played": {}, "unemployed_since": year + 1,
	}
	coaches[cid] = c
	return c


## Every club in `clubs` its list manager and head of high performance, where it has
## none and `skip` (our open jobs) doesn't hold the job for us, and the first of them
## out of work when there are none at all: a career's start, or a save from before they
## joined the market. `old` is the Council's record of who held them in such a save,
## {club: {job: {id, name, agenda, manner, since}}}: they stay who they were. `year` is
## the season being played. Returns how many jobs were filled.
static func open_offices(coaches: Dictionary, clubs: Array, my_club: String, skip: Array, year: int, seed: int,
		old := {}) -> int:
	var added := 0
	for job in Coaches.OFFICE_JOBS:
		if not coaches.values().any(func(c): return Coaches.office(c) == job):
			for i in OFFICE_POOL:
				var spare := _new_office(coaches, "O_G%d_%s_%d" % [year, job, i], job, year - 1, seed, OFFICE_CENTRE, OFFICE_SPREAD)
				ensure_fields(spare, year)
		for club in clubs:
			if Coaches.staff(coaches, club).has(job) or (club == my_club and skip.has(job)):
				continue
			var was: Dictionary = (old.get(club, {}) as Dictionary).get(job, {})
			var cid := str(was.get("id", "O_%s_%s" % [club, job]))
			while coaches.has(cid):
				cid += "b"
			var c := _new_office(coaches, cid, job, year - 1, seed, OFFICE_CENTRE, OFFICE_SPREAD)
			for k in ["agenda", "manner"]:
				if was.has(k):
					c[k] = was[k]
			if was.has("name"):
				c["generic_name"] = was["name"]
			c.erase("unemployed_since")
			c["status"] = "club"
			c["club"] = club
			c["job"] = job
			c["since"] = int(was.get("since", year - 1))
			c["stints"] = [[club, job, int(c["since"]), 0]]
			ensure_fields(c, year)
			added += 1
	return added


## A generated coach from outside the AFL: 32-48, skills 58-74, a plausible
## specialty. `for_job` biases the specialty when he is made to fill a job.
static func _generate(coaches: Dictionary, year: int, seed: int, log: Dictionary, for_job: String) -> Dictionary:
	var n := 0
	if Coaches.OFFICE_JOBS.has(for_job):
		while coaches.has("O_G%d_%s_%d" % [year + 1, for_job, n]):
			n += 1
		log["generated"] = int(log.get("generated", 0)) + 1
		var o := _new_office(coaches, "O_G%d_%s_%d" % [year + 1, for_job, n], for_job, year, seed,
				CoachPathway.SKILL_CENTRE, CoachPathway.SKILL_SPREAD)
		ensure_fields(o, year + 1)
		return o
	while coaches.has("C_G%d_%d" % [year + 1, n]):
		n += 1
	var cid := "C_G%d_%d" % [year + 1, n]
	var r: Callable = func(k: String) -> float: return _roll(seed, "gen|%s|%s" % [cid, k])
	var specs := ["MID", "MID", "RUCK", "FWD", "FWD", "DEF", "DEF", "DEV", "DEV", ""]
	var spec := str(specs[int(r.call("spec") * specs.size())])
	match for_job:
		"MID":
			spec = "MID"
		"FWD", "DEF", "DEV":
			spec = for_job
		"SC", "SA":
			spec = ""
	# New to AFL coaching, like a former player out of the pathways: the same
	# starting spread (52-72, most near 62), so neither is favoured.
	var sk := {}
	for k in ["teach", "tactics", "manage"]:
		var v := CoachPathway.SKILL_CENTRE + (float(r.call("s1" + k)) + float(r.call("s2" + k)) - 1.0) * CoachPathway.SKILL_SPREAD
		sk[k] = clampi(int(round(v)), CoachPathway.SKILL_FLOOR, CoachPathway.SKILL_CEIL)
	var c := {
		"cid": cid, "real_name": "", "generic_name": _gen_name(cid, seed),
		"former_player_id": "", "spec": spec,
		"skills": sk,
		"status": "free" if r.call("status") < 0.65 else "away",
		"club": "", "job": "", "free_from": 0, "stints": [], "former_sc": false,
		"note": "" , "origin": "generated", "played": {},
		"born": year + 1 - (32 + int(r.call("age") * 17.0)),
		"rep": 25 + int(r.call("rep") * 25.0),
		"since": year + 1, "unemployed_since": year + 1,
		"fail_streak": 0, "protect_to": 0, "sacked_by": {}, "moves": [],
	}
	if str(c["status"]) == "away":
		c["note"] = "Coaching in the state league"
	if for_job == "SC" or for_job == "SA":
		c["rep"] = 60
		c["skills"]["tactics"] = maxi(int(c["skills"]["tactics"]), 70)
		c["skills"]["manage"] = maxi(int(c["skills"]["manage"]), 70)
	coaches[cid] = c
	log["generated"] = int(log.get("generated", 0)) + 1
	return c


## A seeded made-up name for a generated coach: a coach first name and a fictional last name.
static func _gen_name(cid: String, seed: int) -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("name|%d|%s" % [seed, cid])
	var first: String = Coaches.COACH_FIRST_NAMES[rng.randi_range(0, Coaches.COACH_FIRST_NAMES.size() - 1)]
	var last: String = GameDB.FICTIONAL_LAST_NAMES[rng.randi_range(0, GameDB.FICTIONAL_LAST_NAMES.size() - 1)]
	return "%s %s" % [first, last]


## His name as the game shows it.
static func _name(c: Dictionary) -> String:
	return GameDB.player_display_name(c)


## The news when a promise to him is broken.
static func _broken_line(c: Dictionary) -> String:
	var pr: Dictionary = c.get("promise", {})
	return "You promised %s the senior assistant's job by %d. It went elsewhere, and %s will weigh your word less from now on." % [
			_name(c), int(pr.get("by", 0)), _name(c)]


## A job in lower-case words for the news ("senior coach", "forwards coach").
static func _job_word(job: String) -> String:
	return Coaches.job_name(job)


## The same words as _job_word.
static func _job_phrase(job: String) -> String:
	return _job_word(job)


# ---------------------------------------------------------------------------
# Former players
# ---------------------------------------------------------------------------
## Former players whose pathway years end this offseason become ordinary
## available coaches (a season later when the market is badly overloaded).
static func _enter_from_pathway(coaches: Dictionary, year: int, my_club: String, clubs: Array,
		news: Array, log: Dictionary) -> void:
	var pool := 0
	for cid in coaches:
		var st := str(coaches[cid].get("status", ""))
		if (st == "free" or st == "away") and Coaches.office(coaches[cid]) == "":
			pool += 1
	var target := POOL_TOP
	for club in clubs:
		if GameDB.enter_year(club) == year + 2:
			target += 8
	for cid in coaches.keys():
		var c: Dictionary = coaches[cid]
		if not CoachPathway.in_pathway(c) or int(c.get("free_from", 0)) > year + 1:
			continue
		if not CoachPathway.enter_market(c, year, pool, target):
			continue
		pool += 1
		log["ex_players_in"] = int(log.get("ex_players_in", 0)) + 1
		var played: Dictionary = c.get("played", {})
		var mine := my_club != "" and CoachPathway.played_for(played, my_club)
		if mine or int(played.get("games", 0)) >= 150:
			var club := my_club if mine else CoachPathway.main_club(played)
			news.append([1 if mine else 3, "Former %s %s %s has joined the coaching ranks." % [
					GameDB.club_name(club), CoachPathway.position_word(played), _name(c)]])


## "Lachlan Mercer, who played 241 games for Adelaide, has been appointed
## Fremantle's forwards coach." Only for a notable former player or one of
## yours: not every retiree's first job is news.
static func _first_job_news(c: Dictionary, club: String, job: String, my_club: String, news: Array) -> void:
	var line := first_job_line(c, club, job, my_club)
	if line != "":
		var mine := my_club != "" and CoachPathway.played_for(c.get("played", {}), my_club)
		news.append([1 if mine or club == my_club else 3, line])


## That news, "" when his first job is none.
static func first_job_line(c: Dictionary, club: String, job: String, my_club: String) -> String:
	var played: Dictionary = c.get("played", {})
	var mine := my_club != "" and CoachPathway.played_for(played, my_club)
	if not mine and int(played.get("games", 0)) < 150:
		return ""
	var home := my_club if mine else CoachPathway.main_club(played)
	var n := CoachPathway.games_for(played, home)
	var who := "%s, who played %d game%s for %s," % [_name(c), n, "" if n == 1 else "s", GameDB.club_name(home)]
	var where := "%s's %s" % [GameDB.club_name(club), _job_word(job)]
	if club == my_club:
		where = "our %s" % _job_word(job)
	return "%s has been appointed %s." % [who, where]


# ---------------------------------------------------------------------------
# Your vacancies
# ---------------------------------------------------------------------------
## A shortlist for one of your jobs: the best 3-5 by the same hiring score
## the AI uses, from coaches free to take it (and your own staff stepping up).
static func shortlist(coaches: Dictionary, my_club: String, job: String, year: int, seed: int, n := 4) -> Array:
	var scored := []
	for cid in coaches:
		var c: Dictionary = coaches[cid]
		var status := str(c.get("status", ""))
		if status == "club" and str(c.get("club", "")) != my_club:
			continue   # no poaching from rivals for your jobs: no chain to follow
		if status == "club" and move_kind(str(c["job"]), job) != "promotion":
			continue
		if not would_take(c, my_club, job, year):
			continue
		scored.append([hire_score(c, my_club, job, year, seed), cid])
	scored.sort_custom(func(a, b): return float(a[0]) > float(b[0]))
	var out := []
	for s in scored.slice(0, n):
		out.append(str(s[1]))
	# An old player who has asked for the job is always there to choose (OldPlayers).
	for s in scored.slice(n):
		if coaches[s[1]].get("wants", []) == [year, job] and not out.is_empty():
			out[-1] = str(s[1])
	return out


## Appoint `cid` to your `job`. Returns the job he left at your club ("" if none).
static func appoint_mine(coaches: Dictionary, cid: String, my_club: String, job: String, year: int, seed: int,
		over := 0.0) -> String:
	var c: Dictionary = coaches[cid]
	ensure_fields(c, year)
	var left := ""
	if str(c.get("status", "")) == "club" and str(c.get("club", "")) == my_club:
		left = str(c["job"])
	_appoint(c, my_club, job, year, seed, over)
	return left


## Auto-fill: auto_pick's choice, or a generated coach when there is none.
static func auto_fill(coaches: Dictionary, my_club: String, job: String, year: int, seed: int,
		most := 1000000000) -> String:
	var cid := auto_pick(coaches, my_club, job, year, seed, most)
	if cid == "":
		cid = str(_generate(coaches, year, seed, {}, job)["cid"])
	return appoint_mine(coaches, cid, my_club, job, year, seed)


## Who Auto-fill takes for your `job`: the coach the club promised it to, else the best on
## the shortlist (the AI's pick), of those it can pay. `most`: what the club may pay all
## its coaches (2027 dollars). "" when there is nobody.
static func auto_pick(coaches: Dictionary, my_club: String, job: String, year: int, seed: int,
		most := 1000000000) -> String:
	var paid := ClubMoney.staff_wages(coaches, my_club, job)
	var fits := func(k) -> bool:
		var c: Dictionary = coaches[k]
		var others := paid - (ClubMoney.paid_to(c) if str(c.get("club", "")) == my_club else 0)
		return others + ClubMoney.coach_ask(c, job) <= most
	# The club keeps a promise it made, as every club does.
	for k in coaches:
		var h: Dictionary = coaches[k]
		if str(h.get("status", "")) == "club" and str(h.get("club", "")) == my_club and holds_promise(h, my_club) \
				and str(h["promise"]["job"]) == job and fits.call(k):
			return str(k)
	for k in shortlist(coaches, my_club, job, year, seed, coaches.size()):
		if fits.call(k):
			return str(k)
	return ""


## Your assistant at the end of his term, in his own words: how long he will
## sign for. {"key", "years", "text"}.
static func assistant_stance(c: Dictionary, year: int) -> Dictionary:
	if age(c, year + 1) >= RETIRE_FROM - 2:
		return {"key": "winding", "years": 1, "text": Coaches.said("Near the end of his career: he will sign for one more season.", c)}
	if str(c.get("job", "")) in ["MID", "FWD", "DEF", "DEV"] and int(c.get("rep", 0)) >= ASSISTANT_KEEP_REP \
			and tenure(c, year) >= MIN_TENURE:
		return {"key": "ambitious", "years": 1, "text": Coaches.said("Wants a bigger role: he will only commit for a season.", c)}
	return {"key": "keen", "years": 2, "text": Coaches.said("Keen to stay: he will sign for two more seasons.", c)}


## Your assistant re-signs on his terms (assistant_stance).
static func resign(c: Dictionary, year: int) -> void:
	c["contract_to"] = year + int(assistant_stance(c, year)["years"])
	_pay(c)


## Release one of your assistants (offseason only): he joins the market. His
## old club is marked as having let him go and he leaves the job. Returns the
## job he held.
static func release(coaches: Dictionary, cid: String, year: int) -> String:
	var c: Dictionary = coaches[cid]
	var job := str(c.get("job", ""))
	# Let go: he is not straight back at the club that released him.
	(c["sacked_by"] as Dictionary)[str(c.get("club", ""))] = year
	_leave_job(c, year)
	return job
