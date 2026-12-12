class_name ClubMoney
extends RefCounted
## Club revenue, the football department's soft cap and tax, and what coaches
## cost (row 193, director 2026-12-12). Every club by the same rules. Revenue is
## shown and sets how far a club may spend: no balance, no debt, nobody goes
## broke. All figures are 2027 dollars, as ClubBudget's are.

## What each club took in 2025, in dollars: its own report where it publishes one,
## the press otherwise. Brisbane is less its social clubs ($29.6m) and Richmond less
## Aligned Leisure ($75m). Gold Coast, GWS and Richmond are estimates.
const REVENUE_2025 := {
	"ADE": 68670000, "BRL": 78810000, "CAR": 97830000, "COL": 96460000, "ESS": 81640000, "FRE": 83600000,
	"GEE": 76900000, "GCS": 57480000, "GWS": 60000000, "HAW": 67760000, "MEL": 55200000, "NTH": 58600000,
	"PAD": 70300000, "RIC": 69000000, "STK": 63080000, "SYD": 76000000, "WCE": 96750000, "WBD": 61410000,
}
## The soft cap on football department spending, the same for every club.
const SOFT_CAP := 8775000
## The share of the soft cap the smallest and the largest club may spend.
const LIMIT_LOW := 0.92
## The largest club's share (see the comment above LIMIT_LOW).
const LIMIT_HIGH := 1.12
## What a season does to revenue, by where the club finished.
const GROWTH := {"flag": 0.03, "grand_final": 0.02, "prelim": 0.01, "bottom_four": -0.01}
## Tax on each dollar over the soft cap, and the rate when the club was over the year before too.
const TAX := 0.375
## The repeat rate (see the comment above TAX).
const TAX_REPEAT := 0.75

## The share of a senior coach's wage outside the soft cap.
const SC_OUTSIDE := 0.20
## An assistant's wage at ASSISTANT_AT, and what each rating point adds.
const ASSISTANT_WAGE := 500000
## The rating ASSISTANT_WAGE is for.
const ASSISTANT_AT := 76.35
## Dollars a rating point for an assistant.
const ASSISTANT_POINT := 21000
## The least an assistant is paid.
const ASSISTANT_MIN := 150000
## A senior coach's wage at SENIOR_AT, and what each rating point adds.
const SENIOR_WAGE := 1100000
## The rating SENIOR_WAGE is for.
const SENIOR_AT := 86.0
## Dollars a rating point for a senior coach.
const SENIOR_POINT := 77000
## The least a senior coach is paid.
const SENIOR_MIN := 500000
## The most reputation moves a wage, either way.
const REP_MOVE := 0.15
## Reputation points from the usual one that move a wage the full REP_MOVE.
const REP_SPAN := 30.0
## The usual reputation in the job (the 2026 coaches' median).
const REP_USUAL := {"SC": 72.0, "assistant": 52.0}
## Wages are in steps of this many dollars.
const WAGE_STEP := 10000
## The most a club may pay over a coach's ask.
const OVER_ASK_MAX := 0.20
## Points out of 100 each 10% over his ask takes off what holds him at his club.
const OVER_ASK_POINTS := 5


## The revenue a club starts on: its own, or the middle club's for one with no record.
static func start_revenue(club: String) -> int:
	if REVENUE_2025.has(club):
		return int(REVENUE_2025[club])
	var all: Array = REVENUE_2025.values()
	all.sort()
	return int((int(all[all.size() / 2 - 1]) + int(all[all.size() / 2])) / 2.0)


## Revenue after a season that ended in `finish` (a GROWTH key, "" for anything else).
static func grown(revenue: int, finish: String) -> int:
	return int(round(revenue * (1.0 + float(GROWTH.get(finish, 0.0)))))


## What a club with `revenue` may spend on football, on a straight line from the
## smallest of `league` (every club's revenue) to the largest.
static func limit(revenue: int, league: Array) -> int:
	if league.is_empty() or league.max() == league.min():
		return SOFT_CAP
	var t := clampf(float(revenue - int(league.min())) / float(int(league.max()) - int(league.min())), 0.0, 1.0)
	return int(round(SOFT_CAP * lerpf(LIMIT_LOW, LIMIT_HIGH, t)))


## The tax on `spent`; `repeated` when the club was over the year before as well.
static func tax(spent: int, repeated: bool) -> int:
	return int(round(maxi(0, spent - SOFT_CAP) * (TAX_REPEAT if repeated else TAX)))


## What a coach asks a season for `job`: his rating for it, moved up to 15% either
## way by his reputation.
static func coach_ask(c: Dictionary, job: String) -> int:
	var senior := job == "SC"
	var fit := Coaches.role_fit(c, job)
	var least := SENIOR_MIN if senior else ASSISTANT_MIN
	var base := SENIOR_WAGE + SENIOR_POINT * (fit - SENIOR_AT) if senior \
			else ASSISTANT_WAGE + ASSISTANT_POINT * (fit - ASSISTANT_AT)
	var usual := float(REP_USUAL["SC" if senior else "assistant"])
	var name_share := clampf((float(c.get("rep", usual)) - usual) / REP_SPAN, -1.0, 1.0) * REP_MOVE
	return maxi(least, int(round(maxf(base, least) * (1.0 + name_share) / WAGE_STEP)) * WAGE_STEP)


## What a coach on `wage` in `job` counts against the soft cap.
static func counted(wage: int, job: String) -> int:
	return int(round(wage * (1.0 - SC_OUTSIDE))) if job == "SC" else wage


## Points (of 100) an offer of `wage` takes off what holds him at his club.
static func over_ask_points(wage: int, ask: int) -> int:
	if ask <= 0 or wage <= ask:
		return 0
	return int(round(minf(float(wage) / ask - 1.0, OVER_ASK_MAX) * 10.0 * OVER_ASK_POINTS))
