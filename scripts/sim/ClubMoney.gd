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
## The soft cap on football department spending, the same for every club. $8.775m until the list
## manager and the head of high performance were paid out of it (director, 2026-12-30: lifted to
## cover both, two Good wages).
const SOFT_CAP := 9600000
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
## The first season with a soft cap (Legacy: before it, no cap and no tax; a club
## still spends what its revenue allows).
const SOFT_CAP_FROM := 2015
## What your own club pays you: the average senior coach's wage in 2026, at every
## club (director 2026-12-13, "Average senior coach").
const YOUR_WAGE := 650000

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


## Points (of 100) an offer `over` his ask takes off what holds him at his club.
static func over_ask_points(over: float) -> int:
	return int(round(clampf(over, 0.0, OVER_ASK_MAX) * 10.0 * OVER_ASK_POINTS))


## An offer `over` his ask (0.10 is 10% over), in wage steps.
static func offer(ask: int, over: float) -> int:
	return ask if over <= 0.0 else int(round(ask * (1.0 + over) / WAGE_STEP)) * WAGE_STEP


## A 2027 figure as season `year` shows it.
static func text(amount: int, year := -1) -> String:
	return Contracts.money(Contracts.dollars(amount, year))


# ---------------------------------------------------------------------------
# What a club pays its coaches
# ---------------------------------------------------------------------------
## What a coach in a job counts against the department; 0 out of work.
static func paid_to(c: Dictionary) -> int:
	if str(c.get("status", "")) != "club":
		return 0
	var job := str(c.get("job", ""))
	return counted(int(c["wage"]) if c.has("wage") else coach_ask(c, job), job)


## What `club`'s coaches count against the department, the one in `but` left out.
static func staff_wages(coaches: Dictionary, club: String, but := "") -> int:
	var total := 0
	for cid in coaches:
		var c: Dictionary = coaches[cid]
		if str(c.get("status", "")) == "club" and str(c.get("club", "")) == club and str(c.get("job", "")) != but:
			total += paid_to(c)
	return total


## The same at a club in the game, your own wage in at yours.
static func wages(gs, club: String) -> int:
	if club == str(gs.my_club) and club != "":
		return staff_wages(gs.coaches, club, "SC") + counted(YOUR_WAGE, "SC")
	return staff_wages(gs.coaches, club)


# ---------------------------------------------------------------------------
# The club's book: gs.club_money, {club: {"revenue", "was", "finish", "over"}}
# ---------------------------------------------------------------------------
## "was" is last season's revenue, "finish" the GROWTH key that moved it, "over" the
## seasons the club spent past the soft cap. Beside the clubs: "settled" the last
## season revenue moved on, "locked" the last whose spending was counted, and
## "kept" the season an older save was in when money came in (its split stands).

## Opens the book for every club playing that has none.
static func open(gs) -> void:
	for code in gs.season.clubs:
		if not gs.club_money.has(str(code)):
			gs.club_money[str(code)] = {"revenue": start_revenue(str(code)), "was": 0, "finish": "", "over": []}


## `club`'s entry, as it would open for one without.
static func entry(gs, club: String) -> Dictionary:
	return gs.club_money.get(club, {"revenue": start_revenue(club), "was": 0, "finish": "", "over": []})


## `club`'s revenue now.
static func revenue(gs, club: String) -> int:
	return int(entry(gs, club)["revenue"])


## Whether season `year` has a soft cap and a tax.
static func capped(year: int) -> bool:
	return year >= SOFT_CAP_FROM


## A league fine's cut to `club`'s limit in `year` (YearEvents).
static func fine_cut(gs, club: String, year: int) -> int:
	var cut := YearEvents.budget_cut_m(gs, year) if club == str(gs.my_club) else YearEvents.rival_cut_m(gs, club, year)
	return int(round(cut * 1000000.0))


## One season's extra on `club`'s limit in `year`: AFL help and what its board gave it.
static func extra(gs, club: String, year: int) -> int:
	return AflHelp.money(gs, club, year) + BoardPitch.money(gs, club, year)


## What `club` may spend on football in `year`, tax included, after any fine and extra.
static func limit_for(gs, club: String, year: int) -> int:
	var league: Array = gs.season.clubs.map(func(code): return revenue(gs, str(code)))
	return limit(revenue(gs, club), league) - fine_cut(gs, club, year) + extra(gs, club, year)


## Whether `club` was past the soft cap the season before `year`.
static func repeated(gs, club: String, year: int) -> bool:
	return (entry(gs, club)["over"] as Array).any(func(y): return int(y) == year - 1)


## The most `club` can spend on wages and departments in `year` and still pay the tax
## on it inside its limit. `more`: with that much more to spend.
static func spendable(gs, club: String, year: int, more := 0) -> int:
	var most := limit_for(gs, club, year) + more
	if not capped(year) or most <= SOFT_CAP:
		return most
	return SOFT_CAP + int((most - SOFT_CAP) / (1.0 + (TAX_REPEAT if repeated(gs, club, year) else TAX)))


## The tax `club` pays in `year` on `spent`.
static func tax_for(gs, club: String, year: int, spent: int) -> int:
	return tax(spent, repeated(gs, club, year)) if capped(year) else 0


## What coach wages leave `club`'s three departments in `year`, in $m. `more`: with that much more to spend.
static func dial_room_m(gs, club: String, year: int, more := 0) -> float:
	return (spendable(gs, club, year, more) - wages(gs, club)) / 1000000.0


## What `club` spends on football in the season set: wages and its departments.
static func spent(gs, club: String) -> int:
	return wages(gs, club) + dials(gs, club)


## What `club`'s three departments cost as set.
static func dials(gs, club: String) -> int:
	var split: Dictionary = gs.department_budget if club == str(gs.my_club) else gs.rival_budgets.get(club, {})
	return int(round(ClubBudget.total_m(split) * 1000000.0))


## `club`'s football department in `year` as its bar shows it: {"limit", "wages",
## "dials", "tax", "left"}, the last four adding up to the first. `wages` and `dials`
## stand in for what is set now when given.
static func book(gs, club: String, year: int, wage_bill := -1, dial_bill := -1) -> Dictionary:
	var w := wages(gs, club) if wage_bill < 0 else wage_bill
	var d := dials(gs, club) if dial_bill < 0 else dial_bill
	var most := limit_for(gs, club, year)
	var t := tax_for(gs, club, year, w + d)
	return {"limit": most, "wages": w, "dials": d, "tax": t, "left": most - w - d - t}


## What every club may pay its coaches in `year`: {"most": with its departments at
## Minimal, "easy": with them at Standard}, for CoachMarket.offseason.
static func market_money(gs, year: int) -> Dictionary:
	var out := {}
	var each := ClubBudget.AREA_ORDER.size()
	for code in GameDB.active_clubs(year):
		var all := spendable(gs, str(code), year)
		out[str(code)] = {"most": all - int(round(each * ClubBudget.cost_m(0) * 1000000.0)),
				"easy": all - int(round(each * ClubBudget.cost_m(ClubBudget.STANDARD) * 1000000.0))}
	return out


## What `club` may pay its coaches now: once the National Draft has started its
## departments stay as they are, before it they can still drop to Minimal.
static func wage_limit(gs, club: String, year: int) -> int:
	var all := spendable(gs, club, year)
	if gs.offseason_open():
		return all - int(round(ClubBudget.AREA_ORDER.size() * ClubBudget.cost_m(0) * 1000000.0))
	return all - dials(gs, club)


## Round 1: the season's spending is set, and a club past the soft cap is marked,
## so next year's tax is the repeat rate. Once a season.
static func lock_season(gs) -> void:
	var year := int(gs.season_year)
	if gs.season.round_index != 0 or int(gs.club_money.get("locked", 0)) >= year \
			or int(gs.club_money.get("kept", 0)) >= year:
		return
	open(gs)
	gs.club_money["locked"] = year
	for code in gs.season.clubs:
		var e: Dictionary = gs.club_money[str(code)]
		e["over"] = (e["over"] as Array).filter(func(y): return int(y) >= year - 1)
		if capped(year) and spent(gs, str(code)) > SOFT_CAP:
			(e["over"] as Array).append(year)


## The season is over: every club's revenue moves with where it finished. Once a season.
static func settle_season(gs) -> void:
	var year := int(gs.season_year)
	if int(gs.club_money.get("settled", 0)) >= year:
		return
	open(gs)
	gs.club_money["settled"] = year
	for code in gs.season.clubs:
		var e: Dictionary = gs.club_money[str(code)]
		e["was"] = int(e["revenue"])
		e["finish"] = finish_of(gs, str(code))
		e["revenue"] = grown(int(e["was"]), str(e["finish"]))


## Where `club`'s season ended, as a GROWTH key, "" for anything else.
static func finish_of(gs, club: String) -> String:
	var f: Dictionary = gs.season.finals
	if str(f.get("premier", "")) == club:
		return "flag"
	if str(f.get("runner_up", "")) == club:
		return "grand_final"
	if bool(f.get("done", false)):
		for k in (f.get("slots", {}) as Dictionary):
			if str(k).begins_with("L_PF") and str(f["slots"][k]) == club:
				return "prelim"
	var order: Array = gs.season.ladder_sorted().map(func(r): return str(r["code"]))
	return "bottom_four" if order.find(club) >= order.size() - 4 else ""


## Why revenue moved, in words: "up 3% for the flag".
const FINISH_WORDS := {"flag": "up 3% for the flag", "grand_final": "up 2% for a losing Grand Final",
		"prelim": "up 1% for a preliminary final", "bottom_four": "down 1% for a bottom-four finish"}


## Our club's revenue and where it came from.
static func revenue_line(gs, club: String, year: int) -> String:
	var e := entry(gs, club)
	var now := text(int(e["revenue"]), year)
	if int(e["was"]) == 0:
		return "Our revenue is %s." % now
	var why := str(FINISH_WORDS.get(str(e["finish"]), ""))
	return "Our revenue is %s, the same as last year." % now if why == "" else "Our revenue is %s, %s." % [now, why]
