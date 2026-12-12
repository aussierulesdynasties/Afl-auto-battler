class_name CapRules
extends RefCounted
## The salary cap's four tools (row 194; director 2026-12-12, "Agreed, build it
## all"), by one set of rules for every club:
## - Loading: the same total over uneven seasons, none more than LOAD off the average.
## - The floor: a club pays at least FLOOR of the cap. A shortfall goes to its own players.
## - The bank: what a club spends under the cap (its floor counted as paid) it may spend
##   over the cap within BANK_YEARS, never past BANK_MAX over in one season. The last two
##   are the AFL's own rule (players' agreement 2023-2027, clause 6.3; director 2026-12-12,
##   "The real AFL rule").
## - A breach: a club may sign up to BREACH_MAX over. Each 1% over is a 10% chance the
##   AFL finds it. Found: its next first-round pick goes, and twice the overspend comes
##   off next season's cap.
## Legacy seasons keep their own rules: the tools start with the game's own league
## (EraRules.is_era).
##
## `gs.cap_book`: {club: {"year": the season it is for, "bank": {"2027": dollars}, "fine",
## "over"}}. "bank" holds each season's unspent room, "over" the most the club has chosen
## to go past its cap.

const FLOOR := 0.95
const BREACH_MAX := 0.05
const BANK_YEARS := 4
const BANK_MAX := 0.05
const LOAD := 0.25
## The chance of being found for each 1% over, in percent.
const FOUND_PER_PCT := 10
## Twice the overspend comes off next season's cap.
const FINE_TIMES := 2

const SHAPES := [["even", "Even"], ["front", "More early"], ["back", "More late"]]


static func on(year: int) -> bool:
	return year > 0 and not EraRules.is_era(year)


# --- Loading ---------------------------------------------------------------

## Whether a deal can be loaded: two seasons or more, its lowest at least the minimum wage.
static func can_load(average: int, years: int) -> bool:
	# $500 a season is what rounding each wage to $1,000 can take off the last one.
	return on(Contracts.money_year) and years >= 2 \
			and float(average) * (1.0 - LOAD) - 500.0 * years >= float(Contracts.senior_min())


## Each season's wage, first to last: the total is always `average` x `years`.
static func schedule(average: int, years: int, shape: String) -> Array:
	var out := []
	var n := maxi(1, years)
	if not shape in ["front", "back"] or not can_load(average, n):
		out.resize(n)
		out.fill(average)
		return out
	var total := 0
	for i in n - 1:
		var lean := LOAD - 2.0 * LOAD * float(i) / float(n - 1)
		var wage := int(round(float(average) * (1.0 + (lean if shape == "front" else -lean)) / 1000.0)) * 1000
		out.append(wage)
		total += wage
	out.append(average * n - total)
	return out


## What he is paid in the deal's first season.
static func first_wage(average: int, years: int, shape: String) -> int:
	return int(schedule(average, years, shape)[0])


## Signs him on `average` a season for `years`, paid in this shape.
static func sign(p: Dictionary, average: int, years: int, shape: String) -> void:
	var wages := schedule(average, years, shape)
	p["salary"] = int(wages[0])
	if not shape in ["front", "back"] or not can_load(average, years):
		p.erase("wages")
	else:
		p["wages"] = wages


## His seasons' wages from the one `salary` is for, or [] on an even deal. A deal
## rewritten since (an extension, a rookie upgrade) is even again.
static func wages_of(p: Dictionary) -> Array:
	var w: Array = p.get("wages", [])
	return w if not w.is_empty() and int(w[0]) == int(p.get("salary", 0)) else []


## The season is over: each loaded deal moves to its next season's wage.
static func season_over(list: Array) -> void:
	for p in list:
		if not p.has("wages"):
			continue
		var left := wages_of(p).slice(1)
		if left.is_empty():
			p.erase("wages")
		else:
			p["wages"] = left
			p["salary"] = int(left[0])


## What he is paid a season on average over the rest of his deal.
static func average(p: Dictionary, fallback := 0) -> int:
	var w := wages_of(p)
	if w.is_empty():
		return int(p.get("salary", fallback))
	var total := 0
	for v in w:
		total += int(v)
	return int(float(total) / float(w.size()))


## Off-season: his wage `ahead` seasons after the coming one, 0 once his deal is up.
static func wage_ahead(p: Dictionary, ahead: int) -> int:
	if ahead >= int(p.get("contract_years", 1)) - 1:
		return 0
	var w := wages_of(p)
	return int(p.get("salary", 0)) if w.is_empty() else int(w[mini(ahead, w.size() - 1)])


## What is left on his deal, from the off-season.
static func still_owed(p: Dictionary) -> int:
	var total := 0
	for i in maxi(0, int(p.get("contract_years", 1)) - 1):
		total += wage_ahead(p, i)
	return total


## In season: what his deal pays over the `left` seasons after this one.
static func owed_after(p: Dictionary, left: int) -> int:
	var w := wages_of(p)
	var total := 0
	for i in range(1, left + 1):
		total += int(p.get("salary", 0)) if w.is_empty() else int(w[mini(i, w.size() - 1)])
	return total


## The first season after the coming one that `wages` for `p` would push past the cap,
## {"year", "over"}, or {} when every one fits. A back-loaded deal must fit them all.
static func later_over(gs, code: String, p: Dictionary, wages: Array) -> Dictionary:
	for ahead in range(1, wages.size()):
		var total := int(wages[ahead])
		for q in gs.season.lists.get(code, []):
			if not is_same(q, p) and not gs.retiring_now(q):
				total += wage_ahead(q, ahead)
		var y := Contracts.money_year + ahead
		var cap := Contracts.salary_cap_for_year(y)
		if total > cap:
			return {"year": y, "over": total - cap}
	return {}


# --- The club's book -------------------------------------------------------

## `code`'s entry for the season money is in now, or {}.
static func entry(gs, code: String) -> Dictionary:
	var e: Dictionary = gs.cap_book.get(code, {})
	return e if int(e.get("year", -1)) == Contracts.money_year else {}


## Unspent room the club still has from earlier seasons.
static func banked(gs, code: String) -> int:
	var total := 0
	for v in (entry(gs, code).get("bank", {}) as Dictionary).values():
		total += int(v)
	return total


## How much of its bank the club may spend this season.
static func bank_room(gs, code: String) -> int:
	return mini(banked(gs, code), int(float(gs.salary_cap) * BANK_MAX))


## What earlier seasons do to `code`'s cap: its banked room, less any penalty.
static func shift(gs, code: String) -> int:
	return bank_room(gs, code) - int(entry(gs, code).get("fine", 0))


## How far past its cap the club has chosen to go this season.
static func chosen_over(gs, code: String) -> int:
	return int(entry(gs, code).get("over", 0))


## The furthest past its cap any club may go.
static func most_over(gs) -> int:
	return int(float(gs.salary_cap) * BREACH_MAX) if on(Contracts.money_year) else 0


## How far past its cap the club ends if its list costs `more` a season more, with the
## room it holds to fill a list of `size` counted; 0 or less when it fits.
static func over_after(gs, code: String, more: int, size: int) -> int:
	return Contracts.payroll(gs.season.lists.get(code, [])) + gs.dead_for(code) + more \
			+ gs.held_room(size) - gs.cap_for(code)


## The club chooses to go up to `over` past its cap.
static func choose_over(gs, code: String, over: int) -> void:
	var e := entry(gs, code)
	if e.is_empty():
		e = {"year": Contracts.money_year, "bank": {}, "fine": 0, "over": 0}
		gs.cap_book[code] = e
	e["over"] = clampi(maxi(over, int(e["over"])), 0, most_over(gs))


## Free agency is closed: a club whose man signed elsewhere is no longer past its cap,
## so filling its list never uses a breach it did not need.
static func settle_chosen(gs) -> void:
	for code in gs.season.lists:
		var e := entry(gs, str(code))
		if int(e.get("over", 0)) > 0:
			e["over"] = clampi(over_after(gs, str(code), 0, Contracts.next_size(gs.season.lists[code])), 0, int(e["over"]))


## Your man signed elsewhere: what you chose to go over comes down to what the list and
## your other offers still need, so the odds you agreed to for him are not left open.
static func drop_chosen(gs, code: String) -> void:
	var e := entry(gs, code)
	if int(e.get("over", 0)) <= 0:
		return
	var more := 0
	var size := Contracts.next_size(gs.season.lists[code])
	for p in gs.free_agents:
		for o in p.get("offers", []):
			if str(o["club"]) == code and not bool(o.get("withdrawn", false)):
				more += first_wage(int(o["salary"]), int(o["years"]), str(o.get("shape", "even")))
				size += 1
	e["over"] = clampi(over_after(gs, code, more, size), 0, int(e["over"]))


## The chance the AFL finds a club `over` dollars past its cap, in percent.
static func found_chance(over: int, cap: int) -> int:
	if over <= 0 or cap <= 0:
		return 0
	return clampi(roundi(float(over) / float(cap) * 100.0 * FOUND_PER_PCT), 1, 100)


## The least a club must pay its players this season: a penalty lowers it with the cap.
static func floor_pay(gs, code: String) -> int:
	return int(float(gs.salary_cap - int(entry(gs, code).get("fine", 0))) * FLOOR)


## The season is over, before the off-season moves the money on: every club's year is
## checked, and next season's book opened. Runs once, from GameState.open_offseason.
static func settle_season(gs) -> void:
	var year := int(gs.season_year)
	var next := {}
	if on(year):
		for code in gs.season.lists:
			next[code] = _settle_club(gs, str(code), year)
	gs.cap_book = next


static func _settle_club(gs, code: String, year: int) -> Dictionary:
	var mine: bool = code == str(gs.my_club)
	var paid: int = Contracts.payroll(gs.season.lists[code]) + gs.dead_for(code)
	var cap: int = gs.cap_for(code)
	var least := floor_pay(gs, code)
	# The cap every club has, less a penalty: banked room and a new club's extra are on top.
	var own_cap: int = int(gs.salary_cap) - int(entry(gs, code).get("fine", 0))
	var spare := maxi(0, own_cap - maxi(paid, least))
	var bank := _bank_after(gs, code, year, spare, paid - (cap - bank_room(gs, code)))
	var fine := 0
	var over := mini(paid - cap, chosen_over(gs, code))
	if over > 0:
		var chance := found_chance(over, int(gs.salary_cap))
		if StoryEngine.risk_hit(int(gs.career_seed), year, 0, "cap_breach|" + code, chance):
			fine = over * FINE_TIMES
			_found(gs, code, year, over, fine)
		elif mine:
			gs.add_news("club", "We finished %s over the salary cap. The AFL didn't find it." % Contracts.money(over))
	if mine and paid < least:
		gs.add_news("club", "We paid %s in wages, under the %s minimum. The other %s goes to our players." % [
				Contracts.money(paid), Contracts.money(least), Contracts.money(least - paid)])
	if mine and spare > 0:
		gs.add_news("club", "We bank %s of cap room we didn't spend. It lasts until %d." % [Contracts.money(spare), year + BANK_YEARS])
	return {"year": year + 1, "bank": bank, "fine": fine, "over": 0}


## The bank next season opens with: this one's `spare` in, what went past the club's cap
## (`used`) out, oldest first, and anything older than BANK_YEARS gone.
static func _bank_after(gs, code: String, year: int, spare: int, used: int) -> Dictionary:
	var old: Dictionary = entry(gs, code).get("bank", {})
	var years := old.keys()
	years.sort()
	var out := {}
	for y in years:
		var left := int(old[y])
		var spent := clampi(used, 0, left)
		used -= spent
		left -= spent
		if left > 0 and int(y) + BANK_YEARS > year:
			out[y] = left
	if spare > 0:
		out[str(year)] = spare
	return out


## Found: the club's next first-round pick goes and the news says so.
static func _found(gs, code: String, year: int, over: int, fine: int) -> void:
	var lost := 0
	for y in range(year, year + 3):
		if _holds_first(gs, code, y):
			YearEvents.lose_pick(gs, code, y, 1, "")
			lost = y
			break
	var pick := " and loses its %d first-round pick" % lost if lost > 0 else ""
	gs.add_news("club", "%s: found %s over the salary cap. The club loses %s from its %d cap%s." % [
			GameDB.club_name(code), Contracts.money(over), Contracts.money(fine), year + 1, pick])


## Does the club hold a first-round pick in `year`'s draft, its own or another's?
static func _holds_first(gs, code: String, year: int) -> bool:
	if not GameDB.active_clubs(year).has(code):
		return false
	for origin in GameDB.active_clubs(year):
		if gs.pick_owner_of(year, 1, str(origin)) == code:
			return true
	return false


# --- How a rival uses them -------------------------------------------------

## How a rival pays a man it signs for `average` a season with `room` to spend on him:
## even when that fits, back-loaded when only that fits, front-loaded when it would
## finish under the floor even so (money it must pay out anyway). "" when nothing fits.
## A back-loaded deal must also fit under every later cap (later_over, `p` being him).
static func rival_shape(gs, code: String, average: int, years: int, room: int, already := 0, p := {}) -> String:
	if average > room:
		var wages := schedule(average, years, "back")
		return "back" if int(wages[0]) <= room and later_over(gs, code, p, wages).is_empty() else ""
	if can_load(average, years):
		var first := first_wage(average, years, "front")
		var bill: int = Contracts.payroll(gs.season.lists.get(code, [])) + gs.dead_for(code) - already + first
		if first <= room and bill <= floor_pay(gs, code):
			return "front"
	return "even"


# --- What the screens say ---------------------------------------------------

const LESS := "%s less on our %d cap"
const MORE := "%s more on our %d cap"
const OVER_GAIN := "we sign him"
const OVER_COST := "%d%% chance the AFL finds we're over the cap"
const OVER_PICK := "if found, we lose our next first-round pick"
const OVER_FINE := "if found, %s comes off our %d cap"
const LATER_OVER := "This takes us %s over our %d cap. Pay him more early."


## [gain, cost] for a loaded deal against an even one; [] when even.
static func load_lines(average_wage: int, years: int, shape: String) -> Array:
	if shape == "even" or not can_load(average_wage, years):
		return []
	var first := Contracts.money_year
	var last := first + years - 1
	var gap := Contracts.money(absi(first_wage(average_wage, years, shape) - average_wage))
	var front := shape == "front"
	return [GateOdds.gain(LESS % [gap, last if front else first]), GateOdds.cost(MORE % [gap, first if front else last])]


## [gain, the odds, the pick, the cap room] for signing while `over` past the cap.
static func over_lines(gs, over: int) -> Array:
	return [GateOdds.gain(OVER_GAIN % Contracts.money(over)),
			GateOdds.cost(OVER_COST % found_chance(over, int(gs.salary_cap))),
			GateOdds.cost(OVER_PICK),
			GateOdds.cost(OVER_FINE % [Contracts.money(over * FINE_TIMES), Contracts.money_year + 1])]


## Why a back-loaded deal can't be offered, "" when it can.
static func later_line(gs, code: String, p: Dictionary, average_wage: int, years: int, shape: String) -> String:
	if shape != "back":
		return ""
	var past := later_over(gs, code, p, schedule(average_wage, years, shape))
	return "" if past.is_empty() else LATER_OVER % [Contracts.money(int(past["over"])), int(past["year"])]


## "2028 $1.66m, 2029 $1.45m": each season of a loaded deal, "" when even.
static func season_line(average_wage: int, years: int, shape: String) -> String:
	if shape == "even" or not can_load(average_wage, years):
		return ""
	var bits := []
	var wages := schedule(average_wage, years, shape)
	for i in wages.size():
		bits.append("%d\u00a0%s" % [Contracts.money_year + i, Contracts.money(int(wages[i]))])
	return ", ".join(PackedStringArray(bits))


## "2029 after this deal: $12.4m signed of a $19.6m cap.": the season after the coming
## one, with him on `wages`.
static func next_year_line(gs, code: String, p: Dictionary, wages: Array) -> String:
	var total := int(wages[1]) if wages.size() > 1 else 0
	for q in gs.season.lists.get(code, []):
		if not is_same(q, p) and not gs.retiring_now(q):
			total += wage_ahead(q, 1)
	var y := Contracts.money_year + 1
	return "%d after this deal: %s signed of a %s cap." % [y, Contracts.money(total),
			Contracts.money(Contracts.salary_cap_for_year(y))]


## What earlier seasons did to your cap, how far under the floor you are and how far over, "" when neither.
static func book_line(gs) -> String:
	var bits := []
	var e := entry(gs, str(gs.my_club))
	var code := str(gs.my_club)
	if bank_room(gs, code) > 0:
		bits.append("Our cap includes %s of banked room." % Contracts.money(bank_room(gs, code)))
		var last := int((e["bank"] as Dictionary).get(str(Contracts.money_year - BANK_YEARS), 0))
		if last > 0:
			bits.append("%s of our bank runs out this season." % Contracts.money(last))
	var short := floor_pay(gs, code) - int(gs.my_payroll())
	if on(Contracts.money_year) and gs.offseason_open() and short > 0:
		bits.append("We're %s under the minimum wage bill. Any shortfall is paid to our players." % Contracts.money(short))
	if int(e.get("fine", 0)) > 0:
		bits.append("%s taken off for last season's breach." % Contracts.money(int(e["fine"])))
	var over := mini(int(gs.my_payroll()) - int(gs.cap_for(str(gs.my_club))), int(e.get("over", 0)))
	if over > 0:
		bits.append("We're %s over: %d%% chance the AFL finds it at season's end." % [Contracts.money(over),
				found_chance(over, int(gs.salary_cap))])
	return " ".join(PackedStringArray(bits))
