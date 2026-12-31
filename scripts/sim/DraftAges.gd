class_name DraftAges
extends RefCounted
## How old a draft prospect of this career is, always worked out from his birth date: a made-up
## kid, or a real one drafted in a career that starts in a past year.
## A real player's age is his age on 1 March of the season (GameDB.START_DATE).
## A prospect reads his age on draft night, 20 November, until a club takes him;
## from then on he follows the same 1 March rule as everyone else on a list.
## Example: born 14 June 2009, he is 18 at the 2027 draft and 18 when the 2028
## season starts, and 19 when the 2029 season starts.
##
## Before 31 Dec 2026 a class read its draft-night age and was then given
## another year for its year in the pool, so that kid was 19 at his own draft
## and 20 when his first season started. A real kid of a past-year career was a
## year too old from his first season on: James Hird, born 4 February 1973, was
## 19 as the 1991 season started, not 18. So was a real man of a new club's
## first list (Ben Hart at Adelaide), made at his first season's age and then aged into it.

## The day the draft is held, which the whole class shares.
const DRAFT_DAY := "%d-11-20"
## The day a season's ages are read.
const SEASON_DAY := "%d-03-01"


## A prospect of one of this career's draft classes, made-up (the career's own
## prospect included) or real (LegacyRollover.real_class), wherever he is now,
## or a real man a new club starts with (LegacyRollover.foundation, FND_).
## The men on the real lists a career starts with and the made-up state-league
## signings (Prospects.generate_expansion_list) are not: their ages were always right.
static func is_ours(p: Dictionary) -> bool:
	if str(p.get("dob", "")).length() < 10:
		return false
	if bool(p.get("real_class", false)):
		return true
	var id := str(p.get("id", ""))
	if not bool(p.get("generated", false)):
		return id.begins_with("FND_")
	return id.begins_with("D") or id.begins_with("C")


## Whole birthdays to `day` plus the part of a year since the last one.
static func on_day(dob: String, day: String) -> float:
	var years := int(day.left(4)) - int(dob.left(4))
	if day.right(5) < dob.substr(5, 5):
		years -= 1
	var last := "%04d-%s" % [int(dob.left(4)) + years, dob.substr(5, 5)]
	return float(years) + minf(0.999, float(Prospects.days_between(last, day)) / 365.25)


## His age on draft night of `year`.
static func at_draft(p: Dictionary, year: int) -> float:
	return on_day(str(p["dob"]).left(10), DRAFT_DAY % year)


## His age as the season `year` starts.
static func in_season(p: Dictionary, year: int) -> float:
	return on_day(str(p["dob"]).left(10), SEASON_DAY % year)


## How old he would be in the draft after `year`'s, if nobody takes him in this one: at 22 he is
## past the draft (Prospects.age_pool).
static func next_draft(p: Dictionary, year: int) -> float:
	return at_draft(p, year + 1) if is_ours(p) else float(p.get("age", 30.0)) + 1.0


## A man on a list, or a free agent, for the season `year`.
static func set_listed(p: Dictionary, year: int) -> void:
	if is_ours(p):
		p["age"] = in_season(p, year)


## A man waiting for the draft of `year`.
static func set_waiting(p: Dictionary, year: int) -> void:
	if is_ours(p):
		p["age"] = at_draft(p, year)


## A year older for the season `year`: from his birth date for one of this
## career's draft prospects, one on from last season for everyone else.
static func turn_year(p: Dictionary, year: int) -> void:
	p["age"] = in_season(p, year) if is_ours(p) else float(p.get("age", 26.0)) + 1.0


## Older saves hold the ages the old way: every draft prospect (is_ours) among
## `players` gets his right one. `listed` holds the id of everyone on a list
## or a free agent; the rest are waiting for the draft of `year`.
static func mend(players: Array, listed: Dictionary, year: int) -> int:
	var n := 0
	for p in players:
		if not is_ours(p):
			continue
		p["age"] = in_season(p, year) if listed.has(str(p["id"])) else at_draft(p, year)
		n += 1
	return n
