class_name Contracts
extends RefCounted
## Contracts, the salary cap, free agency and trade valuation.
##
## A contract is `contract_years` (seasons left, counting the current one)
## and `salary` (annual Australian dollars for list-management purposes,
## fixed when signed). Match payments/ASAs are deliberately outside this
## lightweight model. Every club's payroll counts against the same cap.
##
## Off-season (season over, before the national draft opens): contracts in
## their final year are up. Rivals decide straight away - keep a player who
## is worth his new price, let the rest go to free agency - and you decide in
## Trades & Contracts, where you negotiate salary and term with each player
## (see `wants`, `lowest` and `respond`). Players you leave undecided are
## re-signed for 2 years at their asking price if the cap allows; a player
## whose talks broke down goes to free agency. Contracts tick down at the
## rollover.

## The game's list minimum (2026 on: 36 senior and one rookie). A Legacy
## season reads its own year's minimum: min_list().
const MIN_LIST := 37
## The game's list limit (senior and Category A rookies). A Legacy season
## reads its own year's limit: max_list().
const MAX_LIST := 44
## The longest contract term counted, in seasons.
const MAX_YEARS := 4
## Rivals fill their lists from free agency up to this size.
const AI_FILL := 38
## The seasons a rookie contract runs.
const ROOKIE_YEARS := 2
## A trade has to leave the AI club at least this much better off.
const TRADE_MARGIN := 0.04

## 2027 is the first playable season. These are the real CBA anchors the
## simplified economy starts from; unknown future years grow by a modest
## game-world index rather than pretending future AFL agreements are known.
const CAP_2027 := 18440415
## The 2027 senior minimum wage (see the comment above CAP_2027).
const SENIOR_MIN_2027 := 155000
## The 2027 rookie minimum wage (see the comment above CAP_2027).
const ROOKIE_MIN_2027 := 105000
## One step in a contract offer - about what one point of the old 1-10
## salary scale was worth, so a step means as much to a player as it did.
const SALARY_STEP := 100000
## How much the cap and indexed money grow each year after 2027.
const FUTURE_GROWTH := 1.03


## Legacy mode (director 2026-11-12, "Dollars of the time"): a season the
## real record covers (data/legacy/era_rules.csv, EraRules) shows salaries,
## the cap and every money figure in that season's dollars. The model is
## priced in 2027 dollars; `dollars` scales it by that year's cap over the
## 2027 cap. Today's seasons (no era cap) scale by exactly 1, untouched.
## GameState sets `money_year` with the season (its season_year setter).
static var money_year := 0


## The season's list limit, senior and Category A rookies together: MAX_LIST
## in the game's league, the real limit of the year in a Legacy season
## (EraRules: 52 senior in 1993, no rookie list before 1997, ...).
static func max_list() -> int:
	return EraRules.list_max()


## The season's list minimum: MIN_LIST in the game's league, the year's own
## in a Legacy season (EraRules.list_min: 48 in 1993, 38 in 1994, ...).
static func min_list() -> int:
	return EraRules.list_min()


## The real cap for an era season, or 0 when the record has none (2026 on).
static func era_cap(year: int) -> int:
	if year <= 0 or year >= 2027:
		return 0
	return int(EraRules.value("salary_cap", year, 0.0))


## The share of every player's pay the league cut that season, 0 when none:
## 2020's 29.17% "across the board" (COVID-19, agreed with the AFLPA; bug bash
## batch B, director 2026-11-25). Its cap (salary_cap, 9,056,000) is the cut
## total, so contracts are written, and counted, against the cap before the
## cut: the same share of every deal and of the cap.
static func pay_cut(year: int) -> float:
	return EraRules.value("pay_cut_pct", year, 0.0) / 100.0


## Why a season paid every player less, for its note (pay_cut_note).
const PAY_CUT_WHY := {2020: "COVID-19"}


## The season's pay cut under the cap line, "" without one (director,
## 2026-11-25, "Contracts + note"): contracts show their full value, and the
## note says what every player is paid and what a club pays at most.
static func pay_cut_note(year: int) -> String:
	if pay_cut(year) <= 0.0:
		return ""
	var why := str(PAY_CUT_WHY.get(year, ""))
	return "%d: every player is paid %s%% less%s.\nClubs pay at most %s." % [year,
			str(EraRules.value("pay_cut_pct", year, 0.0)), " (%s)" % why if why != "" else "", money(era_cap(year))]


## What a season's contracts are written against: the real cap, before that
## season's pay cut (2020: 9,056,000 / (1 - 0.2917) = 12,786,000).
static func contract_cap(year: int) -> int:
	var cap := era_cap(year)
	var cut := pay_cut(year)
	if cap <= 0 or cut <= 0.0:
		return cap
	return int(round(float(cap) / (1.0 - cut) / 1000.0)) * 1000


## That season's dollars per 2027 dollar: 1.0 outside the era record.
static func era_scale(year: int) -> float:
	var cap := era_cap(year)
	return 1.0 if cap <= 0 else float(cap) / float(CAP_2027)


## `amount` 2027 model dollars in `year`'s dollars (default: the season being
## played), to the nearest $1k. Unchanged outside the era record.
static func dollars(amount: int, year := -1) -> int:
	var s := era_scale(money_year if year < 0 else year)
	if s == 1.0:
		return amount
	return int(round(float(amount) * s / 1000.0)) * 1000


## A player's pay per 2027 model dollar in `year`: the cap's scale spread over
## that year's list (EraRules.list_max). Today's model pays a 44-man list; a
## 1990 club carried 52 under its $1.5m cap, so each man drew less of it
## (audit 2026-11-15: era starts opened over the cap). Players only: club
## departments stay at dollars().
##
## After 2027 pay grows with the cap (FUTURE_GROWTH): before 12 Dec 2026 it
## stood still, and lists slid from 94% of the cap to 55% in ten seasons.
static func pay_scale(year: int) -> float:
	if year > 2027:
		return float(salary_cap_for_year(year)) / float(CAP_2027)
	var s := era_scale(year)
	if s == 1.0:
		return 1.0
	return s / (1.0 - pay_cut(year)) * float(MAX_LIST) / float(maxi(1, EraRules.list_max(year)))


## `amount` 2027 model dollars of player pay in `year`'s dollars (default:
## the season being played), to the nearest $1k. Unchanged in 2026 and 2027.
static func pay(amount: int, year := -1) -> int:
	var s := pay_scale(money_year if year < 0 else year)
	if s == 1.0:
		return amount
	return int(round(float(amount) * s / 1000.0)) * 1000


## The senior minimum wage and one offer step, in this season's dollars. The
## minimum is the CBA's own base payment where the record has it (senior_min).
static func senior_min(year := -1) -> int:
	var y := money_year if year < 0 else year
	if era_cap(y) > 0 and EraRules.has("senior_min", y):
		return int(EraRules.value("senior_min", y))
	return pay(SENIOR_MIN_2027, year)


## One offer step in this season's dollars, never under $1,000.
static func salary_step(year := -1) -> int:
	return maxi(1000, pay(SALARY_STEP, year))


## A season's salary cap: the era's own cap where the record has one, the 2027 cap through 2027, then grown each year by FUTURE_GROWTH, to the nearest $1,000.
static func salary_cap_for_year(year: int) -> int:
	var era := contract_cap(year)
	if era > 0:
		return era
	if year <= 2027:
		return CAP_2027
	var cap := float(CAP_2027)
	for y in range(2028, year + 1):
		cap *= FUTURE_GROWTH
	return int(round(cap / 1000.0)) * 1000


## A 2027 amount in a season's dollars: the era's scale where the record has a cap, otherwise grown each year after 2027 by FUTURE_GROWTH, to the nearest $1,000.
static func indexed_money_2027(amount: int, year: int) -> int:
	if era_cap(year) > 0:
		return pay(amount, year)
	var value := float(amount)
	for y in range(2028, year + 1):
		value *= FUTURE_GROWTH
	return int(round(value / 1000.0)) * 1000


## Compact football money for phone UI.
static func money(amount: int) -> String:
	var n := maxi(0, amount)
	if n >= 1000000:
		var m := float(n) / 1000000.0
		return "$%.2fm" % m if n % 100000 != 0 else ("$%.1fm" % m)
	return "$%dk" % int(round(float(n) / 1000.0))


## Convert one old 1-10 cap-point salary into the equivalent rung of the new
## dollar curve. Used only for save migration.
static func old_points_to_salary(points: int) -> int:
	var map := {
		1: 155000, 2: 225000, 3: 325000, 4: 425000, 5: 525000,
		6: 650000, 7: 775000, 8: 900000, 9: 1050000, 10: 1250000,
	}
	if points <= 10:
		return int(map.get(maxi(1, points), SENIOR_MIN_2027))
	# Old negotiations could push a star beyond the 10-point base tier.
	return 1250000 + (points - 10) * 100000


## Salary represented on the old roughly 1-10 market scale. Free-agent
## preference and compensation use this normalised value so moving to dollars
## does not make money overwhelm role, security, rating or age.
static func salary_score(salary: int) -> float:
	# Read in 2027 dollars, so an era season's offers weigh the same.
	var s := float(salary) / pay_scale(money_year)
	# The real spread of pay runs past the old curve's top (12, about $1.49m), so a dearer
	# offer still counts as dearer. Legacy keeps the old top.
	return clampf(1.0 + 9.0 * (s - 155000.0) / (1250000.0 - 155000.0), 1.0, 12.0 if EraRules.is_era(money_year) else 30.0)


## First contracts for a list: younger players on longer deals. Seeded by
## id, so the same career always gets the same contracts. Returns the players
## it gave a contract (fit_to_cap reads them).
static func assign_initial(list: Array) -> Array:
	var fresh := []
	for p in list:
		if p.has("contract_years"):
			continue
		fresh.append(p)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("contract|" + str(p["id"]))
		var age := float(p.get("age", 25.0))
		var years := 1
		if age <= 22.0:
			years = rng.randi_range(2, 3)
		elif age <= 29.0:
			years = rng.randi_range(1, 4)
		else:
			years = rng.randi_range(1, 2)
		p["contract_years"] = years
		p["salary"] = pay(Ratings.value_of(p))
	return fresh


## A club's first contracts fit under its cap, as a real club's must (bug bash
## 2026-11-23: the 2010 lists priced at rating opened Geelong at 122% of the
## cap, Collingwood at 105%, so a strong list could keep none of its stars
## out of contract). When `list` with the contracts in `fresh` costs more
## than `room`, every fresh salary is cut by the same share, never under the
## senior minimum: the best sides' players are on less than their rating
## would fetch on the open market. A list that fits is left as it is.
static func fit_to_cap(list: Array, fresh: Array, room: int) -> void:
	if fresh.is_empty() or payroll(list) <= room:
		return
	var fresh_pay := 0
	for p in fresh:
		fresh_pay += int(p["salary"])
	if fresh_pay <= 0:
		return
	var share := clampf(float(room - (payroll(list) - fresh_pay)) / float(fresh_pay), 0.0, 1.0)
	var floor_pay := senior_min()
	for p in fresh:
		p["salary"] = maxi(mini(floor_pay, int(p["salary"])), int(floor(float(p["salary"]) * share / 1000.0)) * 1000)


## A first-year National Draft deal (a draftee's, on the senior list; the
## rookie list's wage is RookieList.wage). The 2027 CBA base bands are used
## as the starting point and indexed in later game-world seasons.
static func draftee_deal(p: Dictionary, year := 2027) -> void:
	p["contract_years"] = ROOKIE_YEARS
	p["salary"] = draftee_salary(int(p.get("draft_pick", 0)), year)


## A National Draft pick's first-year wage in `year`'s dollars (draftee_deal):
## the earlier the pick, the more he is paid; 0 or less is a pre-season pick.
static func draftee_salary(pick: int, year := 2027) -> int:
	var base := 125000
	if pick > 0 and pick <= 10:
		base = 150000
	elif pick <= 20 and pick > 0:
		base = 140000
	elif pick <= 50 and pick > 0:
		base = 130000
	elif pick <= 0:
		base = ROOKIE_MIN_2027
	return indexed_money_2027(base, year)


## The least a club values its own draftee at while he is on his first
## contract (TradeRequests.first_contract): what his draft spot is worth in
## this year's draft, by the club's read of the class (`prospects`: {year:
## ranked class}) and its phase (director, 2026-12-05, row 226: rivals gave last
## year's high draftees away for future third-round picks). 0 for anyone else
## and for a draftee with no National Draft pick. Once this year's draft is
## done, the next class stands in.
static func draft_spot_floor(p: Dictionary, year: int, prospects: Dictionary, phase: String) -> float:
	var spot := int(p.get("draft_pick", 0))
	if spot < 1:
		spot = int(p.get("drafted_pick", 0))
	if spot < 1 or year <= 0 or not TradeRequests.first_contract(p, year):
		return 0.0
	var cls: Array = prospects.get(str(year), [])
	if cls.is_empty():
		var later := 0
		for y in prospects:
			if int(y) > year and (later == 0 or int(y) < later) and not (prospects[y] as Array).is_empty():
				later = int(y)
		if later > 0:
			cls = prospects[str(later)]
	if cls.is_empty():
		return 0.0
	# A club pricing many packages reads the same class each time: each spot is
	# valued once per class (GameState.trade_prospects builds a new one per read).
	if not is_same(cls, _spot_class) or int(_spot_values.get("size", -1)) != cls.size():
		_spot_class = cls
		_spot_values = {"size": cls.size()}
	var key := "%s|%d" % [phase, spot]
	if not _spot_values.has(key):
		_spot_values[key] = TradeValue.pick_value([[spot, 1.0]], cls, phase)
	return float(_spot_values[key])


## draft_spot_floor's last class read and its spot values ({"phase|spot": value}).
static var _spot_class = null
static var _spot_values := {}


## The cap room a club keeps while it settles its list (director, 2026-11-25,
## "Hold room"): enough to fill the list to the minimum and, with the National
## Draft still to come, to take `draft_take` draftees. Each spot is held at
## held_wage. `size` is next season's list once the deal is done (next_size).
static func held_room(size: int, draft_take: int, year := -1) -> int:
	var spots := maxi(maxi(0, min_list() - size), draft_take)
	return spots * held_wage(year)


## What one spot is held at: the most a draftee is paid (pick 1) or the senior
## minimum a list filler signs for, whichever is more.
static func held_wage(year := -1) -> int:
	var y := money_year if year < 0 else year
	return maxi(senior_min(y), draftee_salary(1, y))


## Next season's list: the players who are not retiring at this rollover (as
## payroll counts it).
static func next_size(list: Array) -> int:
	var n := 0
	for p in list:
		if not retired_by(p, money_year):
			n += 1
	return n


## What re-signing (or signing) this player costs now. `off`: the share his own club's
## list manager takes off when he re-signs with it (GameState.resign_off), to the
## nearest $1,000; 0 anywhere else.
static func asking_salary(p: Dictionary, off := 0.0) -> int:
	var ask := asking_at(p, clampi(int(round(worth(p))), 1, 99))
	return ask if off == 0.0 else maxi(senior_min(), int(round(ask * (1.0 - off) / 1000.0)) * 1000)


## What he would ask once his OVR is `lift` points higher (ClubLife.wait_words):
## the OVR part of Worth moves; Form moves with it while Form is still his OVR
## (under FORM_MIN_GAMES games); POT moves once he would pass it.
static func asking_after(p: Dictionary, lift: int) -> int:
	var dur := durability_factor(float((p.get("attr", {}) as Dictionary).get("durability", 75)))
	var ov := float(Rating.ovr(p, 64))
	var pot := maxf(ov, float(p.get("potential", ov)))
	var up := 0.5 * float(lift)
	if (p.get("worth_form", []) as Array).size() < FORM_MIN_GAMES:
		up += 0.2 * float(lift)
	up += 0.3 * maxf(0.0, ov + float(lift) - pot)
	return asking_at(p, clampi(int(round(worth(p) + up * dur)), 1, 99))


## The 2027 price of a new contract at `ovr`: the real spread of AFL pay
## (Ratings.market_value). A Legacy season keeps the old curve until Legacy's
## own money is worked out (row 194, "After: Legacy L3 era money").
static func market_price(ovr: int) -> int:
	return Ratings.salary_value(ovr) if EraRules.is_era(money_year) else Ratings.market_value(ovr)


## What he would ask at an OVR of `ovr` (ClubLife.wait_words: his rating at
## the off-season). OVR is read from the attributes, so a later rating is
## passed in, never written onto him.
static func asking_at(p: Dictionary, ovr: int) -> int:
	var price := pay(market_price(ovr))
	# The once-in-a-lifetime kid who made it asks for more than anyone is on (LifetimeKid).
	price = maxi(price, int(p.get("top_ask", 0)))
	# An unhappy player wants paying to stay.
	if ClubLife.morale(p) < 40:
		price = ceili(price * 1.25)
	return price


# ---------------------------------------------------------------------------
# Negotiation. No dice: the same offer always gets the same answer, and what
# a player wants is shown in full, and how far he would bend is shown with
# its size under the words in `stance` (bend_line).
# ---------------------------------------------------------------------------
## Failed offers before a player gives up on talks and tests free agency.
const MAX_OFFERS := 3
## An offer under INSULT_NUM / INSULT_DEN of his lowest is an insult: it counts
## as INSULT_STRIKES failed offers and costs him INSULT_MORALE morale.
const INSULT_NUM := 2
## The bottom of the insult share (see the comment above INSULT_NUM).
const INSULT_DEN := 3
## The failed offers an insult counts as (see the comment above INSULT_NUM).
const INSULT_STRIKES := 2
## The morale an insult costs him (see the comment above INSULT_NUM).
const INSULT_MORALE := 5
## Refusing to re-sign (director 2026-11-08): a player whose opinion of you
## (Trust.opinion) is under REFUSE_BELOW may refuse to re-sign or extend with
## you, REFUSE_PER_POINT percent for every point under it (46 gives 4%, 0
## gives 50%). At REFUSE_BELOW or over, never.
const REFUSE_BELOW := 50
## The refusal chance, in percent, for each point of opinion under REFUSE_BELOW (see the comment above REFUSE_BELOW).
const REFUSE_PER_POINT := 1
## What the talks say before you decide, and what happens when he refuses.
const REFUSE_ODDS := "Opinion of you: %d out of 100. %d%% that %s won't re-sign with us."
## The news line (name, opinion), then where he goes.
const REFUSED := "%s won't re-sign with us. Opinion of you: %d out of 100."
## Where he goes now, with free agency in the game.
const REFUSED_GOES := "He goes to free agency."
## Where he goes when the season ends, with free agency in the game.
const REFUSED_SEASON_END := "He goes to free agency when the season ends."
## The line for a player who refuses you and stays on the market (GameState).
const REFUSED_STAYS := "He stays on the market."
## Before free agency (to 2011, EraRules) a player who won't re-sign is delisted.
const REFUSED_DELISTED := "He is delisted."
## Where he goes when the season ends, before free agency (see the comment above REFUSED_DELISTED).
const REFUSED_DELISTED_SEASON_END := "He is delisted when the season ends."


## Where a player who refuses you goes now: free agency, or before it, off the list.
static func refused_goes() -> String:
	return REFUSED_GOES if EraRules.on("free_agency") else REFUSED_DELISTED


## Where he goes when the season ends: free agency, or before it, off the list.
static func refused_season_end() -> String:
	return REFUSED_SEASON_END if EraRules.on("free_agency") else REFUSED_DELISTED_SEASON_END


## What talks with him say once he has refused.
const REFUSED_TALKS := "Won't re-sign with us. Opinion of you: %d out of 100."
## On his contract card once he has refused.
const REFUSED_CARD := "Won't re-sign with us. Opinion of you: %d out of 100"


## The chance (percent) he refuses to re-sign with us, from his opinion of you.
static func refuse_chance(opinion: int) -> int:
	return maxi(0, REFUSE_BELOW - opinion) * REFUSE_PER_POINT


## His opening position: his asking price over the term he would like.
## Players up to 29 want three years of security; older players two. `off` as in asking_salary.
static func wants(p: Dictionary, off := 0.0) -> Dictionary:
	return {"salary": asking_salary(p, off), "years": 3 if float(p.get("age", 25.0)) < 30.0 else 2}


## How much leverage he has, from 0 (a fringe player glad of a contract) to 1
## (one of the best in the game, or a young gun). Scales smoothly with his
## worth - rating, potential and age - so no single rating changes the rules.
static func leverage(p: Dictionary) -> float:
	return clampf((worth(p) - 67.2) / 21.6, 0.0, 1.0)


## What a coach or manager would say about his position. Read off the same
## numbers as `lowest`, so the words never promise a discount he won't give.
static func stance(p: Dictionary) -> String:
	# Leverage first: a minimum-wage fringe player's lowest is clamped up to
	# his ask by the senior floor, but he is fighting for a spot, not firm.
	if leverage(p) < 0.35:
		return "He's fighting for a list spot. He'll take less."
	var want := wants(p)
	if lowest(p, int(want["years"])) >= int(want["salary"]):
		return "He knows his worth. He won't take less."
	return "He'd give a little on salary for the security he wants."


## How far he would bend, in the sizes the talks use (bible §4, director
## 2026-10-18: the gate says the size; "B: percentages"): under the stance
## line in contract talks. `floor_share` is the share of his lowest your
## club's culture takes off (GameState.culture_effect "resign_floor"), so the
## line quotes the very floor `respond` is given. Every figure comes from
## `lowest`, the insult rule and MAX_OFFERS; the templates hold none.
const BEND_DOWN := "For %s or more, he'd sign for %s a season. That is %s under his ask."
## The bend line when he won't go under his ask (see the comment above BEND_DOWN).
const BEND_FIRM := "He won't go under his ask for %s or more."
## The bend line for the least a shorter deal costs a season (see the comment above BEND_DOWN).
const BEND_SHORT := "Fewer seasons cost at least %s a season."
## The bend line for the insult rule (see the comment above BEND_DOWN).
const BEND_INSULT := "Offer under %s and he's insulted. It uses up %d of our %d offers. His morale drops %d%%."


## His lowest for this term, less the share your club's culture takes off.
static func floor_after(p: Dictionary, years: int, floor_share := 0.0, off := 0.0) -> int:
	var low := lowest(p, years, off)
	return low - int(round(float(low) * floor_share))


## The least that is not an insult against a floor (respond's rule).
static func insult_line(floor_price: int) -> int:
	return ceili(float(floor_price * INSULT_NUM) / float(INSULT_DEN))


## How far he would bend, in words: how far under his ask he would sign (or that he won't), what a shorter deal costs when he wants more than one season, and the insult line.
static func bend_line(p: Dictionary, floor_share := 0.0, off := 0.0) -> String:
	var want := wants(p, off)
	var ask := int(want["salary"])
	var years := int(want["years"])
	var term := "%d season%s" % [years, "" if years == 1 else "s"]
	var low := floor_after(p, years, floor_share, off)
	var parts: PackedStringArray = []
	if low < ask:
		parts.append(BEND_DOWN % [term, money(low), "%d%%" % roundi(100.0 * float(ask - low) / float(ask))])
	else:
		parts.append(BEND_FIRM % term)
	if years > 1:
		parts.append(BEND_SHORT % money(floor_after(p, years - 1, floor_share, off)))
	parts.append(BEND_INSULT % [money(insult_line(low)), INSULT_STRIKES, MAX_OFFERS, INSULT_MORALE])
	return " ".join(parts)


## The least he would sign for over `years`. Given the term he wants (or
## longer) he gives up to a fifth of his price, less the more leverage he has;
## a shorter deal costs one normal negotiation step more for anyone. `off` as in asking_salary.
static func lowest(p: Dictionary, years: int, off := 0.0) -> int:
	var want := wants(p, off)
	var price := int(want["salary"])
	if years < int(want["years"]):
		return price + salary_step()
	return maxi(senior_min(), int(round(float(price) * (1.0 - 0.2 * (1.0 - leverage(p))) / 5000.0)) * 5000)


## His answer to `salary` over `years`, given how many offers have already
## failed (and, for a free agent, the `premium` his options add). Returns {"answer": "accept" | "counter" | "walk", "salary": int,
## "insult": bool}. An offer at or above his lowest is accepted; anything else
## gets his lowest for that term as a counter. An offer under two-thirds of
## it is an insult and counts as two failures. Run out of offers and he walks.
static func respond(p: Dictionary, salary: int, years: int, failed := 0, premium := 0, off := 0.0) -> Dictionary:
	var floor_price := lowest(p, years, off) + premium
	if salary >= floor_price:
		return {"answer": "accept", "salary": salary, "insult": false}
	var insult := salary * INSULT_DEN < floor_price * INSULT_NUM
	var strikes := failed + (INSULT_STRIKES if insult else 1)
	if strikes >= MAX_OFFERS:
		return {"answer": "walk", "salary": floor_price, "insult": insult}
	return {"answer": "counter", "salary": floor_price, "insult": insult}


## Would this free agent turn you down flat? A player who would not make
## your best 23 won't come while a club that would play him has an offer on
## the table. `facts` = {"in_best22": bool, "rivals": offers from clubs that
## would play him, "promised": you promise him games, which gets you a hearing
## (RecruitPromises)}. Returns {"refuse": bool, "reasons": [words]}. His price
## is settled by the offers themselves (see the market below).
static func free_agent_terms(_p: Dictionary, facts: Dictionary) -> Dictionary:
	var reasons := []
	var refuse := false
	var code := ""
	if not bool(facts.get("in_best22", true)) and not bool(facts.get("promised", false)):
		if int(facts.get("rivals", 0)) > 0:
			refuse = true
			reasons.append("He wants senior football. He wouldn't make our best 23. A club that would play him has made an offer.")
			code = "fa_wants_senior_football"
		else:
			reasons.append("He wouldn't make our best 23. No club that would play him has made an offer.")
	return {"premium": 0, "refuse": refuse, "reasons": reasons, "code": code}


# ---------------------------------------------------------------------------
# The free-agent market. Clubs that want a free agent put real offers on the
# table (salary and years, visible to everyone); he weighs them on money,
# security, his role at the club and how the club went last year. No dice:
# the same offers always produce the same choice.
# ---------------------------------------------------------------------------
## Offers you can make that rivals answer: the second is your final offer.
const FA_ROUNDS := 2
## What his role at a club adds to an offer's score: a best-23 spot, a bench spot or depth.
const ROLE_WEIGHT := {"ground": 1.5, "bench": 0.75, "depth": 0.0}
## The roles in order, for breaking a tie between offers.
const ROLE_RANK := {"ground": 2, "bench": 1, "depth": 0}


## How he rates an offer: salary normalised back to the old market scale,
## plus security (0.4 a year, up to the term he wants), role and club context.
## This keeps the pre-conversion bargaining balance intact. It adds the offer's
## `amb` (the club culture's pull on free agents), its `word` (what the club has
## promised him is worth to him, RecruitPromises.points), its `mgr` (how its coach stands
## with his manager, PlayerManagers.points) and up to 0.8 for a club
## that finished high last year (`finish_t`: 0 premiers, 1 wooden spoon).
## Never shown as a number; `offer_view` puts it in words.
static func offer_score(p: Dictionary, o: Dictionary) -> float:
	var wanted := int(wants(p)["years"])
	return salary_score(int(o["salary"])) + 0.4 * float(mini(int(o["years"]), wanted)) + float(o.get("amb", 0.0)) + float(o.get("mgr", 0.0)) + float(o.get("word", 0.0)) \
			+ float(ROLE_WEIGHT.get(str(o.get("role", "depth")), 0.0)) \
			+ 0.8 * (1.0 - clampf(float(o.get("finish_t", 0.5)), 0.0, 1.0)) \
			+ float(o.get("tie", 0.0)) \
			+ float(o.get("boss", 0.0))  # his brother or best mate plays there (MateMoves.PULL); an old teammate coaches it (OldPlayers.pull)


## Does he prefer offer `a` to `b`? Ties go to more money, then the longer
## deal, then the bigger role, then the club that finished higher - never
## to a club's place in any list.
static func prefers(p: Dictionary, a: Dictionary, b: Dictionary) -> bool:
	return bool(prefers_why(p, a, b, false)[0])


## `prefers` with its reason: [prefers a, code], the code naming the branch
## that settled it (P-18, data/ai_reasons.json): on the score, the part of
## it that favours the winner most (`score_edge`); on a tie, the tie-break
## that decided it; "fa_first" when nothing separates them (the earlier
## offer stands). `why` false: the answer only, same branches.
static func prefers_why(p: Dictionary, a: Dictionary, b: Dictionary, why := true) -> Array:
	var sa := snappedf(offer_score(p, a), 0.001)
	var sb := snappedf(offer_score(p, b), 0.001)
	if sa != sb:
		if not why:
			return [sa > sb, ""]  # the market's many comparisons skip the words
		return [sa > sb, score_edge(p, a, b) if sa > sb else score_edge(p, b, a)]
	if int(a["salary"]) != int(b["salary"]):
		return [int(a["salary"]) > int(b["salary"]), "fa_money"]
	if int(a["years"]) != int(b["years"]):
		return [int(a["years"]) > int(b["years"]), "fa_security"]
	var ra := int(ROLE_RANK.get(str(a.get("role", "depth")), 0))
	var rb := int(ROLE_RANK.get(str(b.get("role", "depth")), 0))
	if ra != rb:
		return [ra > rb, "fa_role"]
	var fa := float(a.get("finish_t", 1.0))
	var fb := float(b.get("finish_t", 1.0))
	if fa != fb:
		return [fa < fb, "fa_club"]
	return [false, "fa_first"]


## The part of his score (offer_score: money, security, role, last season,
## a club pushing to win, a promise) by which `win` beats `lose` most, as a reason code.
static func score_edge(p: Dictionary, win: Dictionary, lose: Dictionary) -> String:
	var wanted := int(wants(p)["years"])
	var gaps := {
		"fa_money": salary_score(int(win["salary"])) - salary_score(int(lose["salary"])),
		"fa_security": 0.4 * float(mini(int(win["years"]), wanted) - mini(int(lose["years"]), wanted)),
		"fa_role": float(ROLE_WEIGHT.get(str(win.get("role", "depth")), 0.0)) - float(ROLE_WEIGHT.get(str(lose.get("role", "depth")), 0.0)),
		"fa_club": 0.8 * (clampf(float(lose.get("finish_t", 0.5)), 0.0, 1.0) - clampf(float(win.get("finish_t", 0.5)), 0.0, 1.0)),
		"fa_push": float(win.get("amb", 0.0)) - float(lose.get("amb", 0.0)),
		"fa_promise": float(win.get("word", 0.0)) - float(lose.get("word", 0.0)),
		"fa_manager": float(win.get("mgr", 0.0)) - float(lose.get("mgr", 0.0)),
		"fa_boss": float(win.get("boss", 0.0)) - float(lose.get("boss", 0.0)),
	}
	var top := "fa_money"
	for k in ["fa_money", "fa_role", "fa_security", "fa_club", "fa_push", "fa_manager", "fa_promise", "fa_boss"]:
		if float(gaps[k]) > float(gaps[top]):
			top = k
	# Playing with his brother or best mate (MateMoves) settles it only when it counts for more than all of these.
	return "fa_tie" if float(win.get("tie", 0.0)) - float(lose.get("tie", 0.0)) > float(gaps[top]) else top


## The offer he prefers among `offers` (standing ones only), or {}.
static func best_offer(p: Dictionary, offers: Array) -> Dictionary:
	var best := {}
	for o in offers:
		if bool(o.get("withdrawn", false)):
			continue
		if best.is_empty() or prefers(p, o, best):
			best = o
	return best


## The most a club will pay him a season, from his role there and his
## asking price - never his potential: a starter up to two $25k steps over
## his ask, a bench player one, a depth signing only his lowest.
##
## A rebuilding club (`phase`) pays one step more for a player 23 or under
## whose projected rating is 3.6 or more above his rating now: it is buying the
## player he will be (TradeValue.future_rating / now_rating).
static func club_max(p: Dictionary, role: String, cap_room: int, phase := "") -> int:
	var ask := asking_salary(p)
	var step := salary_step()
	var most := ask + 2 * step if role == "ground" else (ask + step if role == "bench" else lowest(p, ai_years(p)))
	if growth_premium(p, phase):
		most += step
	return mini(most, cap_room)


## Whether a club in `phase` pays the growth step for him (club_max).
static func growth_premium(p: Dictionary, phase: String) -> bool:
	return phase == "rebuilding" and float(p.get("age", 25.0)) <= 23.0 \
			and TradeValue.future_rating(p) - TradeValue.now_rating(p) >= 3.6


## A club's opening offer: his lowest price for the term he wants (a depth
## signing: the club's usual term).
static func opening_offer(p: Dictionary, role: String) -> Dictionary:
	var years := int(wants(p)["years"]) if role != "depth" else ai_years(p)
	return {"salary": lowest(p, years), "years": years}


## A rival's answer when `leader` is ahead of its offer `own`: the cheapest
## offer up to `most` a season that he would prefer (it may lengthen the
## deal to the term he wants first). Returns {"action": "improve" |
## "match" | "hold" | "withdraw", "salary", "years"}: "match" when it only
## draws level on money, "withdraw" once the leading salary is past what he
## is worth to the club, "hold" otherwise.
static func rival_response(p: Dictionary, own: Dictionary, leader: Dictionary, most: int) -> Dictionary:
	var wanted := int(wants(p)["years"])
	var years_options := [int(own["years"])]
	if wanted > int(own["years"]):
		years_options.append(wanted)
	for salary in range(int(own["salary"]), most + 1, salary_step()):
		for years in years_options:
			var trial: Dictionary = own.duplicate()
			trial["salary"] = salary
			trial["years"] = years
			if prefers(p, trial, leader):
				var action := "match" if salary == int(leader["salary"]) else "improve"
				if salary == int(own["salary"]) and years == int(own["years"]):
					action = "hold"
				return {"action": action, "salary": salary, "years": years}
	if int(leader["salary"]) > most:
		return {"action": "withdraw", "salary": int(own["salary"]), "years": int(own["years"])}
	return {"action": "hold", "salary": int(own["salary"]), "years": int(own["years"])}


## Why he likes `o` more than `other`, in a few words: the factor that
## favours it most. "" when nothing does.
static func offer_view(p: Dictionary, o: Dictionary, other: Dictionary, club_name: String, who := "This player") -> String:
	if other.is_empty():
		return "The only offer."
	var wanted := int(wants(p)["years"])
	var gaps := {
		"money": salary_score(int(o["salary"])) - salary_score(int(other["salary"])),
		"security": 0.4 * float(mini(int(o["years"]), wanted) - mini(int(other["years"]), wanted)),
		"role": float(ROLE_WEIGHT.get(str(o.get("role", "depth")), 0.0)) - float(ROLE_WEIGHT.get(str(other.get("role", "depth")), 0.0)),
		"club": 0.8 * (float(other.get("finish_t", 0.5)) - float(o.get("finish_t", 0.5))),
		"push": float(o.get("amb", 0.0)) - float(other.get("amb", 0.0)),
		"promise": float(o.get("word", 0.0)) - float(other.get("word", 0.0)),
		"manager": float(o.get("mgr", 0.0)) - float(other.get("mgr", 0.0)),
		"boss": float(o.get("boss", 0.0)) - float(other.get("boss", 0.0)),
	}
	var top := ""
	for k in ["money", "role", "security", "club", "push", "manager", "promise", "boss"]:
		if float(gaps[k]) > 0.0 and (top == "" or float(gaps[k]) > float(gaps[top])):
			top = k
	var tie := float(o.get("tie", 0.0)) - float(other.get("tie", 0.0))
	if tie > (0.0 if top == "" else float(gaps[top])):
		top = "tie"
	match top:
		"money":
			return "The most money."
		"role":
			return "Clearer path into the best 23."
		"security":
			return "More contract security."
		"tie":
			return "His %s, plays for %s." % [str(o.get("tie_with", "best mate")), club_name]
		"push":
			return "Prefers %s offer. They are pushing to win now." % CopyRules.possessive(club_name)
		"promise":
			return "He likes what %s promised him." % club_name
		"boss":
			return "His old teammate, %s, coaches %s." % [str(o.get("boss_with", "")), club_name]
		"manager":
			return "%s manager gets on better with %s coach." % [CopyRules.possessive(who), CopyRules.possessive(club_name)]
		"club":
			return "Prefers %s offer after their stronger season." % CopyRules.possessive(club_name)
	return ""


## One point of his offer score in dollars a season: the salary_score slope
## ($155k is 1 point, $1.25m is 10). Row T1.R26 FA weights: every part of
## what he weighs is shown in these dollars.
const POINT_DOLLARS := (1250000.0 - 155000.0) / 9.0


## Dollars a season that `points` of his score are worth, to the nearest $10k.
static func points_money(points: float) -> int:
	var s := pay_scale(money_year)
	var unit := 10000.0 if s == 1.0 else 1000.0
	return int(round(points * POINT_DOLLARS * s / unit)) * int(unit)


## What offer `o` is worth to him a season, in dollars: its salary plus his
## role there, security up to the term he wants, the club's finish last year
## and its push to win, each at its offer_score weight. A higher worth is the
## offer he prefers (`prefers`), ties aside.
static func worth_to_him(p: Dictionary, o: Dictionary) -> int:
	var s := pay_scale(money_year)
	var unit := 10000.0 if s == 1.0 else 1000.0
	return int(round(((offer_score(p, o) - 1.0) * POINT_DOLLARS * s + float(senior_min())) / unit)) * int(unit)


## How he weighs any offer besides its salary, each part in dollars a season
## (row T1.R26): one rule, the same for every club.
const WEIGH_LINE := "Besides salary, he counts a best-23 spot as %s a season. A bench spot is %s. Each season up to the %d he wants is %s. A club's finish last year is worth up to %s, from the wooden spoon to the flag."


## Your free-agency offer as a gate (row T1.R26: "Gain / Cost everywhere"):
## Gain, he signs with you if yours is worth the most to him once rivals have
## answered; Cost, its salary on our cap for its term.
const FA_GAIN := "he signs with us if ours is still worth the most to him after rivals answer. Ours is worth %s a season to him, the best other %s. Only just ahead, we still lead about %d times in 10 once they answer. Once they go past us, leading again costs about %s a season more"
## The odds on that Gain, measured (row T1.R26 L3, tools/balance/rival_reads.gd:
## 931 talks over six seeded careers, tools/balance/rival_reads_measured.json):
## the cheapest offer that leads still led after rivals answered in 380 of
## 931 talks, about 4 in 10; when overtaken, the cheapest second offer that
## led again cost a median $100k a season more in salary. It names the odds,
## never the limit that wins him outright (director 2026-10-18: the gate gives
## the size and the odds, never which option is better). tests/test_contracts.gd
## holds both to the measured counts.
const FA_HOLDS_IN_10 := 4
## The measured median extra salary, a season, for leading again once overtaken (see the comment above FA_HOLDS_IN_10).
const FA_RELEAD_EXTRA := 100000
## The Gain line when no other club has offered.
const FA_GAIN_ALONE := "no other club has offered, so he signs with us. Ours is worth %s a season to him"
## The Cost line: the salary a season on our cap, its term and the total.
const FA_COST := "%s a season on our cap for %d season%s. %s in all"


## Your free-agency offer's [Gain, Cost] lines, unlabelled; the alone Gain line when no other club has offered.
static func fa_lines(salary: int, years: int, worth: int, best_other: int) -> Array:
	var g := FA_GAIN_ALONE % money(worth) if best_other <= 0 else FA_GAIN % [money(worth), money(best_other), FA_HOLDS_IN_10, money(FA_RELEAD_EXTRA)]
	# Plain lines: the screen labels them with GateOdds.gain / cost (Contracts
	# stays free of GameDB, so standalone runners compile it).
	return [g, FA_COST % [money(salary), years, "" if years == 1 else "s", money(salary * years)]]


## WEIGH_LINE filled in with this player's figures in dollars a season.
static func weigh_line(p: Dictionary) -> String:
	return WEIGH_LINE % [money(points_money(float(ROLE_WEIGHT["ground"]))), money(points_money(float(ROLE_WEIGHT["bench"]))),
			int(wants(p)["years"]), money(points_money(0.4)), money(points_money(0.8))]


## A number with its ordinal ending: 1st, 2nd, 3rd, 11th, 21st.
static func _ordinal(n: int) -> String:
	var suffix := "th"
	if n % 100 < 11 or n % 100 > 13:
		suffix = {1: "st", 2: "nd", 3: "rd"}.get(n % 10, "th")
	return "%d%s" % [n, suffix]


# ---------------------------------------------------------------------------
# Free-agency compensation. A club that loses an out-of-contract player it
# wanted to keep - he walked, or it could not fit him under the cap - gets a
# national draft pick when he signs elsewhere. A delisted player earns
# nothing, and nor does one who had been at the club under two seasons.
# ---------------------------------------------------------------------------
## Seasons a player must have been at a club before losing him earns a pick.
const COMP_TENURE := 2


## Why a rival lets an expiring player go: "" (it keeps him), "delist" or "cap"
## (wanted, but no room for his price - he walks to free agency and can earn a
## pick). It delists a player outside its best 22 who is no high-POT kid
## (high_upside) when he is worth less than the best replacement it can get at
## his position (`replacement`: the top free agent there or what its next pick
## buys), or when he is a fringe man of 23 to 27 (moves_on) and anyone at all
## can come in. Room is measured against what the club re-signs him for
## (ai_price), the price it then pays: measured against his full ask, Geelong
## let Corey Enright and Matthew Scarlett go in 2010 for want of room it had
## (bug bash 2026-11-23).
static func ai_release_reason(p: Dictionary, list: Array, cap: int, replacement: float = -INF) -> String:
	if (not needed(p, list) or rarely_fit(p, list)) and not high_upside(p, list) \
			and (worth(p) < replacement or (replacement > -INF and moves_on(p))):
		return "delist"
	if ai_price(p, list) > cap - payroll(list) + int(p.get("salary", 0)):
		return "cap"
	return ""


## The ages a club keeps a fringe player for what he may become, and then
## moves on from him (director 2026-12-13, "tune to real"). The real lists of
## 2012-2025 lose 13% of their 23-25s and 11% of their 26-27s a year: over a
## third of those with durability under 30, a tenth up to 60, almost none above.
const PATIENCE_TO := 22
const UPSIDE_TO := 25
const MOVE_ON_FROM := 23
const MOVE_ON_TO := 27
const RARELY_FIT := 30
const MOVE_ON_DURABILITY := 60


## A young player his club never delists by choice, however low his rating
## (director 2026-12-13: "make sure they arent delisting high pot, low ovr
## young players"): 25 or under, with a POT at least the average rating of its
## best 22; to 22, at least the weakest of them. Example: at a club whose 22
## average 80 and bottom out at 75, a 21-year-old 64 with POT 76 stays and so
## does a 24-year-old 70 with POT 84; a 24-year-old 70 with POT 76 gets no
## such cover.
static func high_upside(p: Dictionary, list: Array) -> bool:
	var age := int(float(p.get("age", 25.0)))
	if age > UPSIDE_TO:
		return false
	var side := TradeValue.side_of(list)
	var men: Array = (side["ground"] as Array) + (side["bench"] as Array)
	if men.is_empty():
		return false
	var sum := 0.0
	var least := INF
	for q in men:
		var r := TradeValue.rating(q)
		sum += r
		least = minf(least, r)
	return float(p.get("potential", 0.0)) >= (least if age <= PATIENCE_TO else sum / men.size())


## Out of contract, outside the best 22, past the age a club waits on him and
## no sure thing to be on the park (durability MOVE_ON_DURABILITY or less): it
## gives the spot to a new player even when that player is no better yet.
static func moves_on(p: Dictionary) -> bool:
	var age := int(float(p.get("age", 25.0)))
	return age >= MOVE_ON_FROM and age <= MOVE_ON_TO \
			and int((p.get("attr", {}) as Dictionary).get("durability", 75)) <= MOVE_ON_DURABILITY


## Good enough for its bench, never its starting side, and hardly ever fit:
## 23 to 27 with durability under RARELY_FIT. The real lists lose over a third
## of them a year; rated on his good days alone, a club kept nearly all.
## Example: a 26-year-old 76 with durability 22, behind two better wingers.
static func rarely_fit(p: Dictionary, list: Array) -> bool:
	if not moves_on(p) or int((p.get("attr", {}) as Dictionary).get("durability", 75)) >= RARELY_FIT:
		return false
	return not (TradeValue.side_of(list)["ground"] as Array).any(func(q): return str(q["id"]) == str(p["id"]))


## What a rival club re-signs him for: the least he takes for its term
## (lowest), as you can offer it to yours.
static func ai_price(p: Dictionary, list: Array) -> int:
	return lowest(p, ai_term(p, list))


## In his club's best 22: his rating clears the weakest starter picked at his
## position (or his second one), or its weakest bench player
## (TradeValue.selection_bars).
static func needed(p: Dictionary, list: Array) -> bool:
	var bars := TradeValue.selection_bars(list)
	var ovr := roundi(TradeValue.rating(p))
	for r in [str(p.get("role", "")), str(p.get("role2", ""))]:
		if r != "" and bars.has(r) and ovr >= int(bars[r]):
			return true
	return ovr >= int(bars.get("bench", 999))   # or on its bench


## The term a rival club offers a man outside its best 22: two years to a kid
## it is waiting on, then a year at a time, so it can move on from him
## (moves_on). On the two and three years it used to give to 30, only a third
## of them came out of contract each off-season.
static func ai_years(p: Dictionary) -> int:
	return 1 if float(p.get("age", 25.0)) >= MOVE_ON_FROM else 2


## The term a club signing him from elsewhere is expected to offer, longer for
## the young: what a new club offers (ExpansionBuild.terms) and what losing him
## is projected to bring (GameState.projected_compensation).
static func signing_years(p: Dictionary) -> int:
	var age := float(p.get("age", 25.0))
	return 3 if age <= 25.0 else (2 if age <= 30.0 else 1)


## The term a rival offers a player it keeps or signs: the term he wants when
## he is in its best 22 (a club locks in the players it picks), else its
## usual term for his age.
static func ai_term(p: Dictionary, list: Array) -> int:
	return int(wants(p)["years"]) if needed(p, list) else ai_years(p)


## What losing him is worth, from what the market paid for him and who he
## is - nothing hidden: his new salary and its length, his rating and his
## age. Two parts in five are the salary he signed for, three his rating on
## the same scale (so a rating point moves it smoothly, where salaries step); a
## longer deal and a younger player each count for more. Roughly 1 to 14.
static func compensation_value(p: Dictionary, salary: int, years: int) -> float:
	var rating := clampf((float(Rating.ovr(p, 64)) - 52.8) / 3.96, 1.0, 10.0)
	var base := 0.4 * salary_score(salary) + 0.6 * rating
	var term := 0.85 + 0.1 * float(clampi(years, 1, MAX_YEARS))
	var youth := clampf(1.0 + (27.0 - float(p.get("age", 27.0))) * 0.03, 0.85, 1.15)
	return base * term * youth


## Where the pick goes: right after regular pick `after` in the national
## draft (0 = no pick). It slides evenly with the value - the best
## departures land mid first round, an ordinary starter around the end of
## the first, a role player in the second - and a value too small to reach
## the end of the second round earns nothing.
static func compensation_after(value: float, clubs: int) -> int:
	var after := roundi(float(clubs) * (0.5 + (12.0 - value) / 4.0))
	after = maxi(after, roundi(clubs * 0.5))
	return after if after <= clubs * 2 else 0


## "after pick 18, at the end of the first round".
static func pick_words(after: int, clubs: int) -> String:
	var rnd := (after - 1) / maxi(1, clubs) + 1
	var nth: String = ["first", "second", "third", "fourth"][clampi(rnd - 1, 0, 3)]
	var at := after - (rnd - 1) * clubs
	var where := "at the end of the %s round" % nth if at == clubs else \
			("early in the %s round" % nth if at <= clubs / 3 else "in the %s round" % nth)
	return "after pick %d, %s" % [after, where]


## What `list` costs against the cap. In the off-season (money_year is then
## next season, GameState._sync_money_year) a player retiring at the rollover
## is off the books: his salary was this season's, and counting it left a
## Legacy club with ten retirees no room to re-sign anyone.
static func payroll(list: Array) -> int:
	var total := 0
	for p in list:
		if retired_by(p, money_year):
			continue
		total += int(p["salary"]) if p.has("salary") else pay(Ratings.value_of(p))
	return total


## What a club trading for these players pays on top of their wages: one who asked to leave
## over his pay gets what he asks from his new club (Standoffs, p["wants_pay"]).
static func raise_due(list: Array) -> int:
	var total := 0
	for p in list:
		total += maxi(0, int(p.get("wants_pay", 0)) - int(p.get("salary", 0))) if p.has("wants_pay") else 0
	return total


## Retiring at the start of season `year`, and not talked round to play it.
static func retired_by(p: Dictionary, year: int) -> bool:
	return year > 0 and int(p.get("retiring", 0)) == year and int(p.get("play_on", 0)) != year


## The players on the list with one season or less left on their contracts.
static func expiring(list: Array) -> Array:
	var out := []
	for p in list:
		if int(p.get("contract_years", 1)) <= 1:
			out.append(p)
	return out


## Worth to a club, for re-signing and trades (RATING_REBUILD.md, Economy):
## 0.50 x his OVR at his best position (the headline, Rating.ovr) + 0.20 x
## Form + 0.30 x POT, less 1.08 a year past 29, times the durability factor
## (director, 2026-11-28, decision 6) on the part above Rating.SCALE_ZERO, so
## the 12 Dec rescale left every price as it was.
static func worth(p: Dictionary) -> float:
	var ov := float(Rating.ovr(p, 64))
	var pot := maxf(ov, float(p.get("potential", ov)))
	var w := ov * 0.50 + form(p) * 0.20 + pot * 0.30
	w -= 1.08 * maxf(0.0, float(p.get("age", 25.0)) - 29.0)
	return (w - Rating.SCALE_ZERO) * durability_factor(float((p.get("attr", {}) as Dictionary).get("durability", 75))) + Rating.SCALE_ZERO


## Games of Form kept on a player ("worth_form", newest last).
const FORM_GAMES := 10
## Under this many games, Form is his OVR.
const FORM_MIN_GAMES := 5


## One game on the OVR scale (GameState.form_game) onto his Form record.
static func note_form(p: Dictionary, v: float) -> void:
	var f: Array = (p.get("worth_form", []) as Array).duplicate()
	f.append(snappedf(v, 0.1))
	while f.size() > FORM_GAMES:
		f.pop_front()
	p["worth_form"] = f


## His Form on the OVR scale: the mean of his last FORM_GAMES games against
## his line's league average (GameState.form_game); his OVR under
## FORM_MIN_GAMES games.
static func form(p: Dictionary) -> float:
	var f: Array = p.get("worth_form", [])
	if f.size() < FORM_MIN_GAMES:
		return float(Rating.ovr(p, 64))
	var t := 0.0
	for v in f:
		t += float(v)
	return t / float(f.size())


## The durability discount (director, 2026-11-28, decision 6): 0.85 at
## Durability 20 or less, 1.00 at 75, 1.05 at 95 or more, straight lines between.
## The same factor in TradeValue.availability.
static func durability_factor(dur: float) -> float:
	if dur <= 75.0:
		return lerpf(0.85, 1.00, clampf((dur - 20.0) / 55.0, 0.0, 1.0))
	return lerpf(1.00, 1.05, clampf((dur - 75.0) / 20.0, 0.0, 1.0))


## Would a rival keep this expiring player at his asking price? Keep good
## players the cap can carry; let the rest go.
static func ai_keeps(p: Dictionary, list: Array, cap: int) -> bool:
	return ai_release_reason(p, list, cap) == ""

## A draft pick in a trade: {"pick": true, "id", "year", "round", "origin",
## "owner", "positions": [[overall pick, weight]...]} (GameState.pick_asset).
static func is_pick(a: Dictionary) -> bool:
	return bool(a.get("pick", false))


## Does the AI club accept `give` (its players and picks, to you) for `take`
## (yours, to it)? Picks are valued as the prospect a club expects to get
## with them (TradeValue.pick_value, from ctx "prospects": {year: ranked
## class}) and join the package like players. It weighs both sides by TradeValue from its own position: `ctx` =
## {"phase": its cycle, "games": {player id: last season's games}, "name":
## its club name, "names": {player id: display name}, "scouts": what it knows of
## your players' POT (DraftScouting.eye; unset: the truth), "ask": what it wants on top of the
## price list, as a share (ClubTies; unset: nothing)}. What it receives is
## judged against its side without the players it gives up, and counted as
## a package (its lesser pieces for less); what it gives up is counted in
## full. Returns {"ok": bool,
## "code": the reason code (data/ai_reasons.json, chosen at the branch taken),
## "reason": its sentence, "in": value received, "out": value given}.
static func evaluate_trade(ai_list: Array, give: Array, take: Array, cap: int,
		my_list: Array, my_cap: int, margin := TRADE_MARGIN, ctx := {}) -> Dictionary:
	if give.is_empty() or take.is_empty():
		return _verdict(false, "trade_empty", ctx)
	# Draft picks ride along with players: no list spot, no salary.
	var give_picks := give.filter(func(a): return is_pick(a))
	var take_picks := take.filter(func(a): return is_pick(a))
	give = give.filter(func(a): return not is_pick(a))
	take = take.filter(func(a): return not is_pick(a))
	var ai_after := ai_list.size() - give.size() + take.size()
	var my_after := my_list.size() - take.size() + give.size()
	# The 44 (senior and Category A lists; a Category B rookie is outside it):
	# no side may end past it, unless it was already past it and the trade
	# leaves it no further over (a real list seeded over it can still deal).
	var ai_block := RookieList.trade_block(ai_list, give, take)
	var my_block := RookieList.trade_block(my_list, take, give)
	if ai_block == "list" or my_block == "list":
		return _verdict(false, "trade_list_over", ctx, {"n": max_list()})
	# Every player traded in lands on the senior list (row 88): a side may not
	# end past its senior spots, unless it was already past them and the trade
	# leaves it no further over (a list seeded over the cap can still deal).
	if ai_block == "senior" or my_block == "senior":
		return _verdict(false, "trade_senior_over", ctx, {"n": RookieList.senior_spots()})
	# No trade takes a side under the minimum. A side already under it stays
	# able to deal as long as the trade leaves its list no smaller: only a
	# medical retirement (GameState._medical_retire) puts a club there, and it
	# stays a player short until its next intake (director, 2026-11-11).
	if (ai_after < min_list() and ai_after < ai_list.size()) or (my_after < min_list() and my_after < my_list.size()):
		return _verdict(false, "trade_list_under", ctx, {"n": min_list()})
	var ai_pay := payroll(ai_list) - payroll(give) + payroll(take) + raise_due(take)
	if ai_pay > cap:
		return _verdict(false, "trade_their_cap", ctx)
	var my_pay := payroll(my_list) - payroll(take) + payroll(give) + raise_due(give)
	if my_pay > my_cap:
		return _verdict(false, "trade_your_cap", ctx)
	# Each side also keeps the room to fill its list to the minimum and take
	# its draftees (held_room; ctx "hold_take" is how many draftees, director
	# 2026-11-25, "Hold room"). Unset, as in a test of the bare rules: no hold.
	if ctx.has("hold_take"):
		var draft_take := int(ctx["hold_take"])
		if ai_pay > cap - held_room(next_size(ai_list) - give.size() + take.size(), draft_take):
			return _verdict(false, "trade_their_room", ctx)
		if my_pay > my_cap - held_room(next_size(my_list) - take.size() + give.size(), draft_take):
			return _verdict(false, "trade_your_room", ctx)
	var phase := str(ctx.get("phase", "building"))
	var games: Dictionary = ctx.get("games", {})
	var scouts: Dictionary = ctx.get("scouts", {})
	var remaining := ai_list.filter(func(q): return not give.has(q))
	# Newcomers are fitted one at a time, the most valuable first, each into
	# the side with the earlier ones already in it: two players for one
	# gap don't both fill it, and the order you pick them in changes nothing.
	var ranked := take.duplicate()
	var standalone := {}
	var start_bars := TradeValue.selection_bars(remaining, false, scouts)
	var start_proj := TradeValue.selection_bars(remaining, true, scouts)
	for p in ranked:
		standalone[str(p["id"])] = float(TradeValue.value(p, {"phase": phase, "bars": start_bars, "proj": start_proj,
				"games": int(games.get(str(p["id"]), -1)), "scouts": scouts})["total"])
	ranked.sort_custom(func(a, b):
		var va := float(standalone[str(a["id"])])
		var vb := float(standalone[str(b["id"])])
		if va != vb:
			return va > vb
		return str(a["id"]) < str(b["id"]))
	var in_values := []
	var benchwarmer := ""
	var side := remaining.duplicate()
	for p in ranked:
		var bars := TradeValue.selection_bars(side, false, scouts)
		var v := TradeValue.value(p, {"phase": phase, "bars": bars, "proj": TradeValue.selection_bars(side, true, scouts),
				"games": int(games.get(str(p["id"]), -1)), "scouts": scouts})
		in_values.append(float(v["total"]))
		if TradeValue.room(p, bars, scouts) < 0.5 and benchwarmer == "":
			benchwarmer = str((ctx.get("names", {}) as Dictionary).get(str(p["id"]), p.get("name", "")))
		side.append(p)
	var prospects: Dictionary = ctx.get("prospects", {})
	for pk in take_picks:
		in_values.append(TradeValue.pick_value(pk["positions"], prospects.get(str(pk["year"]), []), phase,
				int(pk["year"]) - int(ctx.get("year", pk["year"]))) * TradePrice.talk(pk))
	var in_value := TradeValue.package(in_values)
	var out_value := 0.0
	var cornerstone := ""
	var best_future := 0.0
	var asked: Dictionary = ctx.get("asked", {})
	for p in give:
		var without := ai_list.filter(func(q): return q != p)
		var v := TradeValue.value(p, {"phase": phase, "bars": TradeValue.selection_bars(without),
				"proj": TradeValue.selection_bars(without, true), "games": int(games.get(str(p["id"]), -1)), "own": true})
		# A player who has asked out can't be kept happy: he goes for less.
		# A draftee on his first contract never goes for less than his draft
		# spot is worth in this year's draft (draft_spot_floor).
		out_value += maxf(float(v["total"]) * TradeRequests.kept(asked, str(p["id"])),
				draft_spot_floor(p, int(ctx.get("year", 0)), prospects, phase))
		if float(v["future"]) > best_future and TradeValue.future_rating(p) > TradeValue.now_rating(p) + 2.16:
			best_future = float(v["future"])
			cornerstone = str((ctx.get("names", {}) as Dictionary).get(str(p["id"]), p.get("name", "")))
	for pk in give_picks:
		out_value += TradeValue.pick_value(pk["positions"], prospects.get(str(pk["year"]), []), phase,
				int(pk["year"]) - int(ctx.get("year", pk["year"]))) * TradePrice.talk(pk)
	# Picks for picks: the price list's own points on both sides (TradePrice;
	# director 2026-12-30, "Hold picks to it"), a contender counting a later
	# draft's for less, as pick_value does. Example: pick 6 (1,769 points) is
	# worth pick 12 and pick 33 (1,867), not pick 12 and pick 60.
	if give.is_empty() and take.is_empty() and ctx.has("franchise"):
		in_value = _pick_points(take_picks, phase, int(ctx.get("year", 0)))
		out_value = _pick_points(give_picks, phase, int(ctx.get("year", 0)))
	var out := {}
	# What the club asks for a player or pick it gives up, before what the trade
	# is worth to it (TradePrice; director 2026-12-13, 2026-12-30).
	var price := {}
	if ctx.has("franchise"):
		price = TradePrice.refuses(give + give_picks, take + take_picks, ctx["franchise"], asked, TradePrice.seen_by(take, scouts),
				float(ctx.get("ask", 0.0)))
	if not price.is_empty():
		var who := str(price["player"])
		out = _verdict(false, str(price["code"]), ctx, {"price": str(price["price"]),
				"player": str((ctx.get("names", {}) as Dictionary).get(who, "he"))})
	elif in_value < out_value * (1.0 + margin):
		# The reason is the branch taken here (P-18): a rebuilder keeping its
		# young cornerstone, a newcomer it wouldn't pick, or the value itself.
		if phase == "rebuilding" and cornerstone != "":
			out = _verdict(false, "trade_rebuild_future", ctx, {"player": cornerstone})
		elif benchwarmer != "" and in_value < 0.9 * out_value:
			out = _verdict(false, "trade_no_game", ctx, {"player": benchwarmer})
		elif in_value >= 0.9 * out_value:
			out = _verdict(false, "trade_value_close", ctx)
		else:
			out = _verdict(false, "trade_value_gap", ctx)
	else:
		out = _verdict(true, "trade_accept", ctx)
	out["in"] = in_value
	out["out"] = out_value
	return out


## The price list's points for `picks` to a club in `phase`, as `year`'s drafts stand.
static func _pick_points(picks: Array, phase: String, year: int) -> float:
	var total := 0.0
	for pk in picks:
		var far := phase == "contending" and int(pk["year"]) > year
		total += TradePrice.asset_points(pk) * (TradeValue.CONTENDER_FAR_PICK if far else 1.0)
	return total


## A trade answer: {"ok", "code", "reason"}, the reason the code's sentence
## (AiReasons) with the club's name from `ctx` and any `facts`.
static func _verdict(ok: bool, code: String, ctx: Dictionary, facts := {}) -> Dictionary:
	var f: Dictionary = facts.duplicate()
	f["club"] = str(ctx.get("name", "They"))
	return {"ok": ok, "code": code, "reason": AiReasons.line(code, f)}
