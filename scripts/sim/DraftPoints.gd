class_name DraftPoints
extends RefCounted
## The real AFL draft points (the Draft Value Index) and the 2026 rules for
## matching a bid on a father-son or academy prospect (row 214 part C;
## director, 2026-12-06: "Real draft points", then "Real 2026 rules").
##
## A rival calls a tied prospect at its pick: that is a bid. His club may
## match: it takes him at that pick and pays the bid's points with its next
## picks. Sources: afl.com.au news 1508308 (2026 rules), 1428548, 1640232
## (explainers); the table is the AFL's 2025 Draft Value Index, picks 1-54
## (2026 "changed slightly", the same ends: pick 1 = 3,000, pick 54 = 14).

## The first draft run on draft points (era rules by era): before it, a
## father-son or academy prospect joins his club free.
const BIDS_FROM := 2015
## Points of picks 1 to 54; every later pick is worth nothing.
const DVI := [3000, 2481, 2178, 1962, 1795, 1659, 1543, 1443, 1355, 1276, 1205, 1140, 1080, 1024,
		973, 924, 879, 836, 796, 757, 721, 686, 653, 621, 590, 561, 533, 505, 479, 454, 429, 405,
		382, 360, 338, 317, 297, 277, 257, 238, 220, 202, 184, 167, 150, 134, 118, 102, 86, 71, 57,
		42, 28, 14]
## The most points a club may still owe after matching; owed points come off
## its first pick at the next draft.
const MAX_DEFICIT := 412
## A bid up to this pick is matched with at most two picks.
const TWO_PICKS_TO := 36
## The ladder loading applies to bids up to this pick (the first round).
const LOADING_TO := 18


## The points of pick `n` (1 = the first pick).
static func points(n: int) -> int:
	if n < 1 or n > DVI.size():
		return 0
	return int(DVI[n - 1])


## What a bid costs a club for its ladder finish (1 = minor premier): top two
## pay 20% more and third and fourth 10% more on a first-round bid; fifth to
## tenth pay the points; the rest pay 10% less.
static func loading(ladder_pos: int, bid_pick: int) -> float:
	if ladder_pos >= 11:
		return 0.9
	if bid_pick > LOADING_TO or ladder_pos <= 0:
		return 1.0
	if ladder_pos <= 2:
		return 1.2
	if ladder_pos <= 4:
		return 1.1
	return 1.0


## The price of a bid at pick `bid_pick` for a club that finished `ladder_pos`.
static func price(bid_pick: int, ladder_pos: int) -> int:
	return roundi(float(points(bid_pick)) * loading(ladder_pos, bid_pick))


## The first pick worth no more than `pts`: where a pick with that many points
## left sits. 55 (past the table) below the last pick's 14.
static func pick_for_points(pts: int) -> int:
	for i in DVI.size():
		if int(DVI[i]) <= pts:
			return i + 1
	return DVI.size() + 1


## How a club pays a bid of `cost` points at `bid_pick` with its later picks
## (`later`, pick numbers in order): {"ok", "pays" (pick numbers), "short"
## (points still owed), "change" (points left on the last pick paid)}. A bid
## worth nothing (after pick 54) costs the club its next pick, if it has one.
static func plan(cost: int, bid_pick: int, later: Array) -> Dictionary:
	var pays: Array = []
	var got := 0
	if cost <= 0:
		if not later.is_empty():
			pays.append(int(later[0]))
		return {"ok": true, "pays": pays, "short": 0, "change": 0}
	var limit := 2 if bid_pick <= TWO_PICKS_TO else later.size()
	for n in later:
		if got >= cost or pays.size() >= limit:
			break
		if points(int(n)) <= 0:
			continue   # a pick past the table pays nothing
		pays.append(int(n))
		got += points(int(n))
	var short := maxi(0, cost - got)
	return {"ok": short <= MAX_DEFICIT, "pays": pays, "short": short, "change": maxi(0, got - cost)}
