class_name TradePrice
extends RefCounted
## What a club asks for a player it trades away (director 2026-12-13, Director
## Bible 54a-54d). His "general rule of thumb", in first- and second-round
## picks or players of the same worth:
## - 90 and over: three first-round picks from 1-12, four from 95;
## - 80 to 89: two first-round picks, one in the top ten, one in the teens;
## - 70 to 79: a late first or an early second;
## - under 70: a third or a fourth.
## A franchise player costs double. One piece coming back has to be of his
## level (equal): "no package loopholes". His age never cuts the price
## ("Rating only"). Added up in the AFL's own points for each pick.
## A pick is held to the same list (director 2026-12-30, "Hold picks to it",
## Director Bible 54f): pick 1 (3,000 points) takes more than any 80s man on
## his own, where a club used to let it go for a reserve.
##
## TradeValue still says what a trade is worth to each club. This is the least
## the club giving up the best player or pick in the deal takes, and it binds
## every club but yours: who you sell, and for what, is your call.

## Points of a national draft pick, the AFL's draft value index (2015-2024):
## [pick, points], a straight line between each pair.
const PICK_POINTS := [[1, 3000], [2, 2517], [3, 2234], [5, 1878], [8, 1551], [12, 1268], [18, 985],
		[25, 756], [36, 502], [45, 347], [60, 146], [73, 9]]
## [rating, points], a straight line inside each band and a step between bands:
## the least his words allow at each end, so any picks he named are enough.
## Example: 80 is picks 10 and 18 (2,380), 89 is picks 10 and 13 (2,607); 70 is
## pick 24 (785), 79 is pick 18 (985); 90 is three pick 11s, 95 is four.
const BANDS := [
	[95, 5316, 99, 5316],
	[90, 3987, 95, 5316],
	[80, 2380, 89, 2607],
	[70, 785, 79, 985],
	[60, 146, 69, 429],
]
## The same words read by a club giving up a pick: the most a player of each
## rating fetches ([rating, points], as BANDS). An 80s man counts for picks 10
## and 13; a 79 for the first pick outside the top 12, a 70 for the first of
## the second round (19); a role player for a third (37) down to a fourth (55).
const MOST := [
	[90, 5316, 99, 5316],
	[80, 2607, 89, 2607],
	[70, 953, 79, 1221],
	[60, 213, 69, 485],
]
## A franchise player's price, times this.
const FRANCHISE := 2.0
## A pick in a super draft against the same pick in any other (director
## 2026-12-13: "they will value draft picks in that class much higher"): what one is
## worth to a club against the same spot in an ordinary year, picks 1 to 36
## (1.47 to 1.62, test_potential prints it).
const SUPER_PICK := 1.58
## What a first-rounder in the once-in-a-lifetime kid's draft is worth against the
## same pick in any other once the recruiters are on to him, and his own price once
## he has made it, times a franchise player's (LifetimeKid; director 2026-12-31).
const KID_PICK := 1.15
const LIFETIME := 2.0
## How far under him the best player coming back may rate.
const LEVEL := 4
## The same for a franchise player, asked out or not: "move heaven and earth"
## (54b). Example: Georgiades (87, counted at 89) takes an 87, not a 70 coming
## back from injury who is counted at 85.
const FRANCHISE_LEVEL := 2
## A star: his "superstars (90-99+)". Only another star is of a star's level.
const STAR := 90
## The rating from which a key forward or a ruckman is elite.
const ELITE := 80
## A generational talent: this old or younger, with this POT or more.
const GENERATIONAL_AGE := 23
const GENERATIONAL_POT := 95


## A pick's points. `positions` = [[overall pick, weight], ...], as
## TradeValue.pick_value reads it.
static func pick_points(positions: Array) -> float:
	var total := 0.0
	var weight := 0.0
	for pw in positions:
		total += _line(PICK_POINTS, float(pw[0])) * float(pw[1])
		weight += float(pw[1])
	return total / maxf(weight, 0.0001)


## The overall picks a pick may be, [[pick, weight], ...]: its number in the
## draft once it has one. On draft night "positions" counts from the pick on the
## clock instead (GameState._pick_asset_at), and pick 36 is not pick 1.
static func places(pick: Dictionary) -> Array:
	var spot := int(pick.get("spot", 0))
	return [[spot, 1.0]] if spot > 0 else pick["positions"]


## Where a pick is expected to fall, from its positions.
static func pick_spot(positions: Array) -> float:
	var total := 0.0
	var weight := 0.0
	for pw in positions:
		total += float(pw[0]) * float(pw[1])
		weight += float(pw[1])
	return total / maxf(weight, 0.0001)


static func _line(points: Array, at: float) -> float:
	if at <= float(points[0][0]):
		return float(points[0][1])
	for i in range(1, points.size()):
		if at <= float(points[i][0]):
			var a: Array = points[i - 1]
			var b: Array = points[i]
			return lerpf(float(a[1]), float(b[1]), (at - float(a[0])) / float(int(b[0]) - int(a[0])))
	return 0.0


## The rating his price is read at: today's, or for a young player the rating
## clubs count on him reaching (TradeValue.future_rating, half of it until he
## has played), so a top pick after one season is not priced as a fringe man.
## `known`: {id: rating} already worked out in this negotiation, filled here.
static func rated(p: Dictionary, known := {}) -> int:
	var id := str(p.get("id", ""))
	if id != "" and known.has(id):
		return int(known[id])
	var r := roundi(maxf(TradeValue.rating(p), TradeValue.future_rating(p)))
	if id != "":
		known[id] = r
	return r


## His rating today, with a comeback year counted (the director's Swadling for
## Weitering, 54d) but no growth still to come. Shared through `known` as rated is.
static func today(p: Dictionary, known := {}) -> int:
	var key := "today:" + str(p.get("id", ""))
	if not known.has(key):
		known[key] = roundi(TradeValue.rating(p))
	return int(known[key])


## The ratings (rated's `known`) a club puts on `players` when they aren't its
## own: its scouts' read of their POT, not the truth (TradeValue.rating).
static func seen_by(players: Array, scouts: Dictionary) -> Dictionary:
	var out := {}
	for p in players:
		if DraftScouting.reads(p, scouts):
			out[str(p["id"])] = roundi(maxf(TradeValue.rating(p, scouts), TradeValue.future_rating(p, scouts)))
			out["today:" + str(p["id"])] = roundi(TradeValue.rating(p, scouts))
	return out


## His price in points.
static func points(p: Dictionary, franchise := false, known := {}) -> float:
	return _band(BANDS, rated(p, known)) * (FRANCHISE if franchise else 1.0) * _lifetime(p)


## The once-in-a-lifetime kid who made it costs twice what another of his rating does.
static func _lifetime(p: Dictionary) -> float:
	return LIFETIME if made(p) else 1.0


## Has the once-in-a-lifetime kid (LifetimeKid) made it: a star?
static func made(p: Dictionary) -> bool:
	return bool(p.get("lifetime", false)) and int(Rating.ovr(p, 0)) >= STAR


## What the talk about the once-in-a-lifetime kid adds to a first-rounder in his draft ("kid").
static func talk(pick: Dictionary) -> float:
	return KID_PICK if bool(pick.get("kid", false)) else 1.0


## The points `bands` (BANDS or MOST) gives a rating; under them all, the last band's least.
static func _band(bands: Array, r: int) -> float:
	for b in bands:
		if r >= int(b[0]):
			return lerpf(float(b[1]), float(b[3]), clampf(float(r - int(b[0])) / float(int(b[2]) - int(b[0])), 0.0, 1.0))
	return float(bands[bands.size() - 1][1])


## What a club giving up a pick counts a player for (MOST): his price list is a
## range for each band, and any pick in it will do.
static func most_points(p: Dictionary, known := {}) -> float:
	return _band(MOST, rated(p, known))


## An asset's points: a pick's or a player's own price. A super draft's pick
## pays for SUPER_PICK times as much.
static func asset_points(a: Dictionary, known := {}) -> float:
	if Contracts.is_pick(a):
		return pick_points(places(a)) * (SUPER_PICK if bool(a.get("super", false)) else 1.0) * talk(a)
	return points(a, false, known)


## Is one piece of `back` of his level? A player within LEVEL points of him,
## or an early enough pick: for a 90 a top-five pick or three from 1-12, for
## an 80 a top-ten pick, for a 70 a second-rounder. Under 70 anything is.
## For a star the player has to be that good today, or already counted as a
## star himself: a kid who may get there is not "another star player" (54d;
## director 2026-12-30, "All those trades are unacceptable": a 90 for an 80
## with a POT of 92 and a 77, a 91 for an 81 with a POT of 94 and an 80).
## `held`: he is a franchise player (FRANCHISE_LEVEL).
static func equal(p: Dictionary, back: Array, known := {}, held := false) -> bool:
	var r := rated(p, known)
	var least := r - (FRANCHISE_LEVEL if held else LEVEL)
	if r < 70:
		return true
	var early := 0
	for a in back:
		if not Contracts.is_pick(a):
			if rated(a, known) >= least and (r < STAR or rated(a, known) >= STAR or today(a, known) >= least):
				return true
			continue
		var at := pick_spot(places(a))
		if at <= (5.0 if r >= 90 else (10.0 if r >= 80 else 36.0)):
			return true
		if at <= 12.0:
			early += 1
	return r >= 90 and early >= 3


## Is one piece of `back` of a pick's level? equal() read from the other side:
## a top-ten pick takes a player of 80 or more or another first-rounder, one
## down to 36 a player of 70 or more or another pick to 36. Later ones take
## anything.
static func pick_equal(pick: Dictionary, back: Array, known := {}) -> bool:
	var at := pick_spot(places(pick))
	if at > 36.0:
		return true
	for a in back:
		if Contracts.is_pick(a):
			if pick_spot(places(a)) <= (18.0 if at <= 10.0 else 36.0):
				return true
		elif rated(a, known) >= (80 if at <= 10.0 else 70):
			return true
	return false


## Why a club says no to `back` for `gives`: {} when the price is met, else
## {"code", "player", "price"}. `franchise`: {player id: true} at the club
## selling (its values say why); `asked`: {player id: true} for those who have
## asked out, who go for TradeRequests.KEEP of their price. A franchise player
## who asks costs his full price, not double and not less: "ARE gettable,
## especially if they dont get along with their coach, but youll have to move
## heaven and earth" (54b). A captain gets "no special treatment" (54b). Only the side giving up the best piece
## in the deal, a player or a pick, asks for its price: the other is buying, and
## TradeValue guards it. Example: a 75 (896 points) for pick 5 (1,878) is the
## pick's club selling, and it says no.
## Who is best is read at full price: a 90 who has asked out (2,392 points at
## KEEP) is still a better player than an 83 (2,448), and still needs a piece
## of his level back. `known`: ratings to share between the bids of one
## negotiation (rated): thousands are put up, from the same few players. `ask`: what
## a club with a grudge wants on top of the price, as a share of it (ClubTies).
static func refuses(gives: Array, back: Array, franchise: Dictionary, asked: Dictionary, known := {},
		ask := 0.0) -> Dictionary:
	var best := {}
	var best_points := 0.0
	var total := 0.0
	for a in gives:
		var id := str(a["id"])
		var pick := Contracts.is_pick(a)
		var v := asset_points(a, known) if pick else points(a, franchise.has(id) and not asked.has(id), known)
		total += v * (TradeRequests.KEEP if asked.has(id) and not pick and not _prized(id, franchise) else 1.0)
		if best.is_empty() or v > best_points:
			best = a
			best_points = v
	if best.is_empty():
		return {}
	total *= 1.0 + ask
	if Contracts.is_pick(best):
		return _pick_refuses(best, best_points, total, back, known)
	var got := 0.0
	for a in back:
		var v := asset_points(a, known)
		if v >= best_points:
			return {}
		got += v
	var id := str(best["id"])
	var held := franchise.has(id) and not asked.has(id)
	if not equal(best, back, known, held or _prized(id, franchise)):
		return {"code": "trade_no_equal", "player": id, "price": words(best, held)}
	if got < total:
		return {"code": "trade_franchise" if held else "trade_price", "player": id, "price": words(best, held)}
	return {}


## Is he a franchise player for more than the captaincy?
static func _prized(id: String, franchise: Dictionary) -> bool:
	return franchise.has(id) and str(franchise[id]) != "captain"


## refuses() for a club whose best piece is a pick: {} when `back` meets the
## price of all it gives, or holds a piece worth more than the pick (it is
## buying).
static func _pick_refuses(pick: Dictionary, worth: float, total: float, back: Array, known: Dictionary) -> Dictionary:
	var got := 0.0
	for a in back:
		if asset_points(a, known) >= worth:
			return {}
		got += asset_points(a, known) if Contracts.is_pick(a) else most_points(a, known)
	if got < total or not pick_equal(pick, back, known):
		return {"code": "trade_pick_price", "player": str(pick["id"]), "price": pick_words(pick)}
	return {}


## His price in words, as a club quotes it.
static func words(p: Dictionary, franchise := false) -> String:
	var r := rated(p)
	if r >= 90:
		var n := 4 if r >= 95 else 3
		return "%s first-round picks in the top 12" % _count(roundi(float(n * 2 if franchise else n) * _lifetime(p)))
	if r >= 80:
		return "four first-round picks, two in the top 10" if franchise else "two first-round picks, one in the top 10"
	if r >= 70:
		return "two late first-round picks" if franchise else "a late first-round or early second-round pick"
	return "two third-round picks" if franchise else "a third-round or fourth-round pick"


## A pick's price in words: the least of his four kinds of player worth it.
static func pick_words(pick: Dictionary) -> String:
	var v := asset_points(pick)
	if v > float(MOST[1][3]):
		return "a star"
	if v > float(MOST[2][3]):
		return "an elite player"
	return "a good player" if v > float(MOST[3][3]) else "a role player"


static func _count(n: int) -> String:
	return {3: "three", 4: "four", 6: "six", 8: "eight"}.get(n, str(n))


## A generational talent (director 2026-12-13): 23 or under, POT 95 or more.
static func generational(p: Dictionary) -> bool:
	return int(float(p.get("age", 25.0))) <= GENERATIONAL_AGE and int(p.get("potential", 0)) >= GENERATIONAL_POT


## A club's franchise players, {player id: why}: its best player, an elite key
## forward or ruckman, a generational talent, and its captains in `captains`
## (GameState leaves them out when a new senior coach is rebuilding).
static func franchise_of(list: Array, captains: Array) -> Dictionary:
	var out := {}
	var best := {}
	for p in list:
		var r := roundi(TradeValue.rating(p))
		if best.is_empty() or r > roundi(TradeValue.rating(best)) \
				or (r == roundi(TradeValue.rating(best)) and str(p["id"]) < str(best["id"])):
			best = p
		if generational(p) or made(p):
			out[str(p["id"])] = "generational"
		elif r >= ELITE and str(p.get("role", "")) == "RUCK":
			out[str(p["id"])] = "ruck"
		elif r >= ELITE and Matchups.is_key_forward(p):
			out[str(p["id"])] = "key_forward"
		elif captains.has(str(p["id"])):
			out[str(p["id"])] = "captain"
	if not best.is_empty() and str(out.get(str(best["id"]), "captain")) == "captain":
		out[str(best["id"])] = "best"
	return out
