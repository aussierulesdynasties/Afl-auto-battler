class_name TradeValue
extends RefCounted
## What a player is worth in a trade, to a particular club.
##
## Two parts, both from facts every club has (ratings, potential, age,
## contract, last season's games, its own list and ladder):
## - now: his football this season - rating, less a decline once he is past
##   30, times how available he is and how well he fits the club's side;
## - future: what he could become (part of the gap to his potential, for
##   the young) times the career he has left.
## A club weights the two by where it is in its cycle: contenders buy now,
## rebuilders protect the future. Value climbs steeply with rating, so two
## ordinary players never add up to a star, and a package of several players
## counts its lesser pieces for less (`package`).

## The phases of a club's cycle.
const PHASES := ["rebuilding", "building", "contending"]
## Weight on [now, future] by phase.
const WEIGHTS := {"rebuilding": [0.35, 1.0], "building": [0.8, 0.7], "contending": [1.0, 0.45]}
## The 2nd, 3rd, 4th... players in a package count for this much.
static var package_weights := [1.0, 0.6, 0.35, 0.2, 0.1]


## Value of a rating: steep, so stars are worth far more than the sum of
## ordinary players. Read on the part above Rating.SCALE_ZERO (the 1 Dec
## curve was (rating / 70) ^ 5), so the 12 Dec rescale left every value as it was.
static func curve(rating: float) -> float:
	return pow(maxf(0.72, rating - Rating.SCALE_ZERO) / 50.4, 5.0)


## His rating for the coming season. A star in his rehab year (back from an
## injury-shortened season, shown on his profile) closes most of the gap to
## his POT at the next rollover, by the rule every club's players follow
## (Potential.REHAB_PULL): judge him on that, not on the season he missed.
##
## `scouts` here and below: the club judging him (DraftScouting.eye). It knows
## its own players' POT and goes by its scouts' read of anyone else's, as you do
## (row 219, director 2026-12-30: "Same as you"). {}: his true POT.
static func rating(p: Dictionary, scouts := {}) -> float:
	var ovr := float(Rating.ovr(p, 64))
	if bool(p.get("rehab", false)):
		ovr += maxf(0.0, float(DraftScouting.pot_for(p, scouts)) - ovr) * Potential.REHAB_PULL
	return ovr


## His football now: rating less an ageing decline past 30 (0.72 a year).
## Form (Contracts.form) takes a fifth of it, as in the plan's AI selection
## (RATING_REBUILD.md Economy: 0.8 x OVR + 0.2 x Form); under five games
## Form is his OVR, so nothing moves.
static func now_rating(p: Dictionary, scouts := {}) -> float:
	var r := rating(p, scouts)
	r += 0.2 * (Contracts.form(p) - float(Rating.ovr(p, 64)))
	return r - 0.72 * maxf(0.0, float(p.get("age", 25.0)) - 30.0)


## What he could become: the rating the game's own development rule
## (Potential.outlook, at expected values, no breakouts) takes him to by
## GROWTH_TO_AGE, of which a club counts GROWTH_COUNTED of the gain, less the
## same ageing decline (Trade E "Rule, 60%", Director Bible item 36). A
## ceiling nobody has seen yet is not banked: with no senior games only half
## of that share counts, all of it once he has played PROVEN_GAMES.
const GROWTH_TO_AGE := 28.0
## The share of his projected gain counted.
const GROWTH_COUNTED := 0.6


## His rating now plus the counted share of his projected gain, less 0.72 for each year past 30.
static func future_rating(p: Dictionary, scouts := {}) -> float:
	var ovr := rating(p, scouts)
	var age := float(p.get("age", 25.0))
	return ovr + projected_gain(p, ovr, scouts) * GROWTH_COUNTED * proven(p) - 0.72 * maxf(0.0, age - 30.0)


## The rise from `from` to his projected rating at GROWTH_TO_AGE (none from
## then on).
static func projected_gain(p: Dictionary, from: float, scouts := {}) -> float:
	var age := float(p.get("age", 25.0))
	var seasons := int(ceil(GROWTH_TO_AGE - age))
	if seasons <= 0:
		return 0.0
	return maxf(0.0, _outlook_end(p, age, seasons + 1, scouts) - from)


## Potential.outlook's last rating, remembered: the outlook reads nothing but
## these inputs, so two players alike in all of them get the same answer. A
## trade market values the same men many times over, and running the outlook
## each time made it about 16 times slower (2026-12-03). Same results, only
## faster; cleared when it grows past _OUTLOOK_MEMO_MAX.
static var _outlook_memo := {}
const _OUTLOOK_MEMO_MAX := 50000


static func _outlook_end(p: Dictionary, age: float, years: int, scouts := {}) -> float:
	var r := float(Rating.ovr(p, 64))
	var pot := float(DraftScouting.pot_for(p, scouts))
	var key := [r, pot, age, bool(p.get("rehab", false)),
			Traits.fine_wine(p), Rating.apos_of(p), years]
	if _outlook_memo.has(key):
		return _outlook_memo[key]
	var path: Array = Potential.outlook(p, years, pot)
	var end := float((path.back() as Array)[0])
	if _outlook_memo.size() >= _OUTLOOK_MEMO_MAX:
		_outlook_memo.clear()
	_outlook_memo[key] = end
	return end


## Senior games after which all the counted gain is banked.
const PROVEN_GAMES := 50.0


## How much of his ceiling a club banks: 0.5 before a senior game, 1 by
## PROVEN_GAMES (career games; the season's games when there is no record).
static func proven(p: Dictionary) -> float:
	var c = p.get("career", null)
	var games := float((c as Dictionary).get("games", 0)) if c is Dictionary else float(p.get("gm", 0.0))
	return 0.5 + 0.5 * clampf(games / PROVEN_GAMES, 0.0, 1.0)


## The share of a full career he has left: 1 under 26, falling to 0.15 at 33.
static func runway(p: Dictionary) -> float:
	return clampf((33.0 - float(p.get("age", 25.0))) / 7.0, 0.15, 1.0)


## How available he is this season: last season's games when the club has
## seen him play a season (`games` < 0: no season to go on), and a current
## injury. Durability is not here: it is one factor on his whole value
## (`value`), so a rebuilder discounts a fragile young player the same 15% a
## contender does (director 2026-11-28, ratings decision 3, option B).
static func availability(p: Dictionary, games: int) -> float:
	var a := 1.0
	if games >= 0 and float(p.get("age", 25.0)) > 20.0:
		a *= 0.85 + 0.15 * clampf(float(games) / 15.0, 0.0, 1.0)
	if int(p.get("injury_weeks", 0)) > 0:
		a *= 0.9
	return a


## A contract that pays him less than his rating is worth adds a little; one
## that overpays takes a little off, more the longer it runs. The gap is read
## on the market's 1-10 scale (Contracts.salary_score: a point is about
## $120k), so a few thousand dollars either way counts for nothing.
static func contract_factor(p: Dictionary) -> float:
	var ovr := roundi(rating(p))
	# A Legacy season keeps the old 2027 price until its own money is worked out (row 194).
	var fair := Ratings.salary_value(ovr) if EraRules.is_era(Contracts.money_year) else Contracts.pay(Contracts.market_price(ovr))
	var paid := CapRules.average(p, fair)
	var years := float(clampi(int(p.get("contract_years", 1)), 1, 4))
	var gap := Contracts.salary_score(fair) - Contracts.salary_score(paid)
	return 1.0 + 0.03 * clampf(gap, -4.0, 4.0) * minf(years, 3.0) / 3.0


## The weakest player a club picks in each position of its side, and on its
## bench: the bar a newcomer has to clear (see `fit`). `projected`: rate the
## side at what its players are expected to become (`future_rating`: part
## of the way to potential, never all of it), for judging future cover.
static func selection_bars(list: Array, projected := false, scouts := {}) -> Dictionary:
	if not _bars_memo_on:
		return _selection_bars(list, projected, scouts)
	var side_k := _side_key(list)
	var k := ("1," if projected else "0,") + side_k + _reads_key(list, scouts)
	if not _bars_memo.has(k):
		# The bars now and projected read the same side: it is picked once.
		if not _side_memo.has(side_k):
			_side_memo[side_k] = Ratings.select_22(list)
		_bars_memo[k] = _bars_of(_side_memo[side_k], projected, scouts)
		if not projected:
			_bars_memo[k]["grown"] = grown_bars(list, scouts)
	return (_bars_memo[k] as Dictionary).duplicate()


## While the trade market runs, the league is frozen (GameState._freeze_league):
## no rating, injury or role changes until it closes, so the bars of a given
## list (same players in the same order) cannot change. The market asks for
## the same list's bars thousands of times; remember them until it closes.
## A trade changes the list, so it changes the key: nothing to invalidate.
static var _bars_memo := {}
static var _side_memo := {}
static var _bars_memo_on := false


## A list's best 22 (Ratings.select_22): while the market is frozen, picked
## once per list and shared by everyone who asks, the bars included. Read
## it, never change it.
static func side_of(list: Array) -> Dictionary:
	if not _bars_memo_on:
		return Ratings.select_22(list)
	var side_k := _side_key(list)
	if not _side_memo.has(side_k):
		_side_memo[side_k] = Ratings.select_22(list)
	return _side_memo[side_k]


## A memo key for a list: each player's id and rating.
static func _side_key(list: Array) -> String:
	var key := PackedStringArray()
	for q in list:
		key.append("%s:%d" % [str(q["id"]), int(Rating.ovr(q, 0))])
	return ",".join(key)


## What a club reads for the players in a list who aren't its own yet (a
## newcomer it is weighing): "" when they all are.
static func _reads_key(list: Array, scouts: Dictionary) -> String:
	var key := ""
	for q in list:
		if DraftScouting.reads(q, scouts):
			key += "|%s~%d" % [str(q["id"]), DraftScouting.pot_for(q, scouts)]
	return key


## How many times the bars were worked out from scratch (perf guard in tests).
static var bars_built := 0


## Whether the lists' best 22 are being remembered (remember_bars).
static func remembering() -> bool:
	return _bars_memo_on


## Turns the bars memo on or off, clearing it.
static func remember_bars(on: bool) -> void:
	_bars_memo_on = on
	_bars_memo.clear()
	_side_memo.clear()
	_grown_memo.clear()
	_class_memo.clear()


## The bars of the list's best 22.
static func _selection_bars(list: Array, projected: bool, scouts := {}) -> Dictionary:
	var bars := _bars_of(Ratings.select_22(list), projected, scouts)
	if not projected:
		bars["grown"] = grown_bars(list, scouts)
	return bars


## The lowest rating at each role on the ground and on the bench (0 for an empty bench), counting each build.
static func _bars_of(side: Dictionary, projected: bool, scouts := {}) -> Dictionary:
	bars_built += 1
	var bars := {}
	for q in side["ground"]:
		var r := str(q["role"])
		bars[r] = mini(int(bars.get(r, 999)), _bar_rating(q, projected, scouts))
	var bench := 999
	for q in side["bench"]:
		bench = mini(bench, _bar_rating(q, projected, scouts))
	bars["bench"] = bench if bench < 999 else 0
	return bars


## Seasons until a good kid is grown, for `makes_it`.
const GROWN_IN := 4
## A man older than this by then has finished, and is in nobody's way.
const LAST_AGE := 33.0


## The side a list will have in GROWN_IN seasons: the lowest rating that holds
## a place on the ground in each line, everyone rated as the game expects him to
## be by then and the older men gone. 0 for a line with nobody left to fill it.
static func grown_bars(list: Array, scouts := {}) -> Dictionary:
	var lines := {}
	for q in list:
		if float(q.get("age", 25.0)) + GROWN_IN > LAST_AGE:
			continue
		var r := str(q.get("role", ""))
		if not lines.has(r):
			lines[r] = []
		(lines[r] as Array).append(grown_rating(q, scouts))
	var out := {}
	for slot in Ratings.GROUND_SLOTS:
		var line: Array = lines.get(str(slot[0]), [])
		line.sort()
		line.reverse()
		out[str(slot[0])] = float(line[int(slot[1]) - 1]) if line.size() >= int(slot[1]) else 0.0
	return out


## What the game expects him to be rated in GROWN_IN seasons. Remembered by
## player while the market is frozen, unless a club's scouts read him their own way.
static func grown_rating(p: Dictionary, scouts := {}) -> float:
	if not _bars_memo_on or DraftScouting.reads(p, scouts):
		return _outlook_end(p, float(p.get("age", 25.0)), GROWN_IN + 1, scouts)
	var id := str(p["id"])
	if not _grown_memo.has(id):
		_grown_memo[id] = _outlook_end(p, float(p.get("age", 25.0)), GROWN_IN + 1, scouts)
	return _grown_memo[id]


static var _grown_memo := {}


## How far a club looks past the men in front of him, 0 to 1: a kid who would
## hold a place in its side once he is grown (grown_bars) counts in full to
## KID_AGE and less each year after, nothing from GROWN_AGE. 0 for anyone else:
## a kid who won't make that side even then is one more spare player there.
## Example: Hawthorn, with six better forwards today, still wants a 75 of 20 with
## a POT of 86.
const KID_AGE := 22.0
const GROWN_AGE := 26.0


static func makes_it(p: Dictionary, bars: Dictionary, scouts := {}) -> float:
	var young := clampf((GROWN_AGE - float(p.get("age", 25.0))) / (GROWN_AGE - KID_AGE), 0.0, 1.0)
	if young <= 0.0 or not bars.has("grown"):
		return 0.0
	var grown: Dictionary = bars["grown"]
	var r := grown_rating(p, scouts)
	for line in [str(p.get("role", ""))] + Traits.positions_of(p):
		if grown.has(line) and r > float(grown[line]):
			return young
	return 0.0


## The least a kid who will make the side counts for this season (fit): a man
## just good enough to start.
const KID_ROOM := 0.8


## How much of his football counts for a club this season: what its side has
## room for now (fit), and no less than KID_ROOM for a good kid who will make it
## (makes_it).
static func room(p: Dictionary, bars: Dictionary, scouts := {}) -> float:
	var f := fit(p, bars, scouts)
	return f if f >= KID_ROOM else lerpf(f, KID_ROOM, makes_it(p, bars, scouts))


## His rating, or the higher of it and his future rating when projected.
static func _bar_rating(q: Dictionary, projected: bool, scouts := {}) -> int:
	if not projected:
		return roundi(rating(q, scouts))
	return maxi(roundi(rating(q, scouts)), roundi(future_rating(q, scouts)))


## Will he still have a place once the club's young players grow? His
## projected rating against the side's projected bars: 1 if he would start,
## 0.85 on the bench, 0.7 if young players already cover his position. Only
## the future part of his value uses this, and it never reaches zero:
## projections are not promises.
static func cover(p: Dictionary, projected_bars: Dictionary, scouts := {}) -> float:
	var fut := roundi(future_rating(p, scouts))
	for r in [str(p.get("role", ""))] + Traits.positions_of(p):  # learned positions count too
		if r != "" and projected_bars.has(r) and fut > int(projected_bars[r]):
			return 1.0
	return 0.85 if fut > int(projected_bars.get("bench", 0)) else 0.7


## How much of his football a club can use this season, from its own side as
## it is now - its own needs, by quality, not a count of position tags. A
## starter counts from 0.8 (barely better than the man he replaces) to 1.3
## (a big upgrade where the club is weakest): a club with a poor ruckman pays
## more for a good one. A bench player counts 0.65; a player who would not
## get a game, 0.4.
static func fit(p: Dictionary, bars: Dictionary, scouts := {}) -> float:
	var ovr := roundi(rating(p, scouts))
	var gain := -999
	for r in [str(p.get("role", ""))] + Traits.positions_of(p):  # learned positions count too
		if r != "" and bars.has(r):
			gain = maxi(gain, ovr - int(bars[r]))
	if gain > 0:
		return 0.8 + 0.5 * clampf(float(gain) / 7.2, 0.0, 1.0)
	if ovr > int(bars.get("bench", 0)):
		return 0.65
	return 0.4


## His value to a club: {"now", "future", "total"}. `ctx` = {"phase",
## "bars" and "proj" (the club's side now and projected - without him for
## its own players, as it would be for a newcomer), "games" (last season's
## games or -1), "own" (true for a player the club would be giving up),
## "scouts" (the club judging him, DraftScouting.eye; none: his true POT)}.
## Now and future stay separate: this season's fit judges the now part,
## future cover the future part.
static func value(p: Dictionary, ctx: Dictionary) -> Dictionary:
	var w: Array = WEIGHTS.get(str(ctx.get("phase", "building")), WEIGHTS["building"])
	var scouts: Dictionary = ctx.get("scouts", {})
	var now := curve(now_rating(p, scouts)) * availability(p, int(ctx.get("games", -1))) * room(p, ctx.get("bars", {}), scouts)
	var future := curve(future_rating(p, scouts)) * runway(p)
	if ctx.has("proj"):
		future *= lerpf(cover(p, ctx["proj"], scouts), 1.0, makes_it(p, ctx.get("bars", {}), scouts))
	# Durability once, on the whole value and outside the curve (decision 3):
	# Contracts.durability_factor, 0.85 at 20 to 1.05 at 95.
	var total := (float(w[0]) * now + float(w[1]) * future) * contract_factor(p) \
			* Contracts.durability_factor(float((p.get("attr", {}) as Dictionary).get("durability", 75)))
	# A club guards the young talent it already has: giving away a player with
	# real growth ahead of him costs it a quarter more. A rebuilding club guards
	# them all, any other the good kids who will make its side (makes_it): a
	# contender doesn't give up a 73 of 19 with a POT of 87 for a 77 of 32.
	if bool(ctx.get("own", false)) and future_rating(p, scouts) >= now_rating(p, scouts) + 3.6:
		total *= 1.25 if str(ctx.get("phase", "")) == "rebuilding" else 1.0 + 0.25 * makes_it(p, ctx.get("bars", {}), scouts)
	return {"now": now, "future": future, "total": total}


## A package of players, best first: the lesser pieces count for less, so
## four ordinary players never buy a cornerstone by arithmetic.
static func package(values: Array) -> float:
	var sorted := values.duplicate()
	sorted.sort()
	sorted.reverse()
	var total := 0.0
	for i in range(sorted.size()):
		total += float(sorted[i]) * float(package_weights[mini(i, package_weights.size() - 1)])
	return total


## Where a club is in its cycle, from what anyone can see: `finish_t` (0
## premiers .. 1 wooden spoon, or -1 before a game is played), `strength_t`
## (its list's rank, 0 best .. 1 weakest) and the average age of its best
## 22. High on both and it contends; low on both, or middling with a young
## side, and it rebuilds.
static func phase(finish_t: float, strength_t: float, best22_age: float) -> String:
	var standing := 1.0 - strength_t if finish_t < 0.0 else 0.5 * (1.0 - finish_t) + 0.5 * (1.0 - strength_t)
	if standing >= 0.65:
		return "contending"
	if standing <= 0.35 or (standing <= 0.5 and best22_age <= 24.5):
		return "rebuilding"
	return "building"


## A draft pick, valued as the player a club expects to get with it: the
## prospects around that spot in the class (best first by projected rating,
## the five spots around it - who goes first is never certain), through the club's own phase weights, so a rebuilder values
## good picks more than a contender does. `positions` = [[overall pick,
## weight], ...]: one exact spot for this year's draft, a spread for a pick
## whose spot isn't known yet. A pick past the end of the class is worth
## nothing.
## A contender counts a pick in a later draft for this much of its worth: its
## window is now, and that player arrives after it (director 2026-11-03,
## "Contenders discount far picks"). Rebuilders and builders count it in full;
## this year's picks are never discounted.
const CONTENDER_FAR_PICK := 0.8


## `years_out`: how many drafts after this year's the pick is in (0 = this year).
static func pick_value(positions: Array, prospects: Array, phase: String, years_out := 0) -> float:
	if prospects.is_empty():
		return 0.0
	var keep := CONTENDER_FAR_PICK if phase == "contending" and years_out > 0 else 1.0
	return keep * _pick_value(positions, prospects, phase)


## The weighted value of the picks at positions: each the average value of the
## prospects from three places before to one after it, and never less than any
## later pick in the same draft by the same read - with pick 7 a club can still
## take anyone pick 15 could (director 2026-12-03, "earlier >= later": Richmond
## swapped pick 7 for pick 15 because its need-ordered board put low-value kids
## around 7). Picks past the class count nothing.
static func _pick_value(positions: Array, prospects: Array, phase: String) -> float:
	var n := prospects.size()
	var first := n + 1
	for pw in positions:
		var at := int(pw[0])
		if at >= 1 and at <= n:
			first = mini(first, at)
	if first > n:
		return 0.0
	var best := _class_best(prospects, phase) if _bars_memo_on else _best_from(prospects, phase, first)
	var total := 0.0
	var weight := 0.0
	for pw in positions:
		var at := int(pw[0])
		var w := float(pw[1])
		weight += w
		if at < 1 or at > n:
			continue
		total += w * best[at]
	return total / maxf(weight, 0.0001)


## What every spot in a class is worth to a club in `phase`, while the market
## is frozen (remember_bars): a class of 110 read afresh for each pick made an
## off-season twice as slow (2026-12-13). [class, size, phase, values]; the
## class is known by being the same array, never by its contents.
static var _class_memo: Array = []


static func _class_best(prospects: Array, phase: String) -> PackedFloat64Array:
	for e in _class_memo:
		if is_same(e[0], prospects) and int(e[1]) == prospects.size() and str(e[2]) == phase:
			return e[3]
	var best := _best_from(prospects, phase, 1)
	_class_memo.append([prospects, prospects.size(), phase, best])
	return best


## Each spot's worth from `first` to the class's end, by spot.
static func _best_from(prospects: Array, phase: String, first: int) -> PackedFloat64Array:
	var n := prospects.size()
	# Each prospect's value once, then each spot's window from the class's end
	# back to the earliest spot asked for, keeping the best window so far.
	var vals := PackedFloat64Array()
	vals.resize(n)
	for i in range(maxi(0, first - 3), n):
		vals[i] = float(value(prospects[i], {"phase": phase})["total"])
	var best := PackedFloat64Array()
	best.resize(n + 1)
	var run := 0.0
	for at in range(n, first - 1, -1):
		var lo := maxi(0, at - 3)
		var hi := mini(n - 1, at + 1)
		var sum := 0.0
		for i in range(lo, hi + 1):
			sum += vals[i]
		run = maxf(run, sum / float(hi - lo + 1))
		best[at] = run
	return best


## Prospects best first by what a club can see of them (projected rating).
static func rank_prospects(pool: Array) -> Array:
	# Each prospect's projection once, not once a comparison (the same order).
	var rows := []
	for p in pool:
		rows.append([future_rating(p), str(p["id"]), p])
	rows.sort_custom(func(a, b):
		if a[0] != b[0]:
			return a[0] > b[0]
		return a[1] < b[1])
	var ranked := []
	for r in rows:
		ranked.append(r[2])
	return ranked