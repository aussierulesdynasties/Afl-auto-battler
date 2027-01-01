class_name TradeRequests
extends RefCounted
## Players who ask to be traded when a season ends, as real players do: to go
## home, or to get a game. A request names the clubs he would go to; only
## they can trade for him, and his own club, knowing it can't keep an
## unhappy player, lets him go for less (KEEP). A request nobody meets lapses
## when the trade period closes: he stays, with no other effect.
## Real AFL, 2019-2025: about 21 trades a year move a player
## (tools/balance/afl_trade_volume.json), and a stated request or a move home
## is behind some of them, not most.

## The chance, each season, that a contracted player of 20-29 living away
## from his home state asks to go home (when a club there would have him).
const HOME_CHANCE := 0.04
## The chance that a fringe player who'd start elsewhere asks for a trade.
const GAMES_CHANCE := 0.35
## At most this many games last season, outside his club's best 22, to ask
## for a trade to get a game.
const FRINGE_GAMES := 8
## What his club still counts a player who has asked out for, of his usual
## value.
const KEEP := 0.6


## The share of his usual value his club asks for a player in `asked` ({id: true, or his own share}):
## all of it for one not in it, or for one who only wants to join his brother or best mate (MateMoves).
static func kept(asked: Dictionary, id: String) -> float:
	if not asked.has(id):
		return 1.0
	return float(asked[id]) if asked[id] is float else KEEP


## The share of the usual talk-round chance left when he asked to go home or
## to get a game: liking his coach fixes neither (director 2026-12-13).
const OTHER_REASON := 0.5
## Most clubs a request names.
const MAX_CLUBS := 3
## Youngest age at which a player asks to be traded.
const MIN_AGE := 20.0
## Oldest age at which a player asks to be traded.
const MAX_AGE := 29.9

## Each club's home state.
const CLUB_STATES := {"ADE": "SA", "BRL": "QLD", "CAR": "VIC", "COL": "VIC", "ESS": "VIC",
		"FRE": "WA", "GEE": "VIC", "GCS": "QLD", "GWS": "NSW", "HAW": "VIC", "MEL": "VIC",
		"NTH": "VIC", "PAD": "SA", "RIC": "VIC", "STK": "VIC", "SYD": "NSW", "WCE": "WA",
		"WBD": "VIC", "TAS": "TAS"}


## A player's home state, where it is known: the state he was drafted from
## (metro and country Victoria are both Victoria; Canberra is Giants
## country). "" when nobody knows.
static func home_state(p: Dictionary) -> String:
	for key in ["home_state", "draft_state"]:
		var s := str(p.get(key, "")).strip_edges().to_upper()
		if s.begins_with("VIC"):
			return "VIC"
		if s == "ACT":
			return "NSW"
		if s != "":
			return s
	return ""


## Is `p` still on the contract he was drafted on, as `year` ends? Drafted in
## one of the last Contracts.ROOKIE_YEARS drafts, with no senior football
## before that draft (a delisted veteran drafted again is on a new deal, not
## his first). Real AFL draftees don't ask to be traded on their first
## contracts (row 225, director 2026-12-04), so he never asks, whatever soured.
static func first_contract(p: Dictionary, year: int) -> bool:
	if not p.has("drafted_year"):
		return false
	var drafted := int(p["drafted_year"])
	if year - drafted > Contracts.ROOKIE_YEARS:
		return false
	for s in (p.get("career", {}) as Dictionary).get("stints", []):
		if int(s[1]) < drafted:
			return false
	return true


## A roll in [0, 1) that is the same for a player in a season, however often
## it's asked: a request can't be rerolled by reloading.
static func roll(year: int, id: String, why: String) -> float:
	# The hash seeds a generator rather than being the roll itself: over
	# sequential ids a raw hash clumps (one year 13 of 669 under 4%, the next 38).
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([year, "trade_request", why, id])
	return rng.randf()


## The clubs he names, MAX_CLUBS of `pool` (the clubs he would go to, keenest first): those on good
## terms with his manager first, none on bad terms unless they are all he has (`stands`: {club: 1 or
## -1}, PlayerManagers.terms_all). {"why", "to"}, with "put" and "cut": the clubs that changed.
static func choose(why: String, pool: Array, stands := {}) -> Dictionary:
	var usual := pool.slice(0, MAX_CLUBS)
	var good := pool.filter(func(c): return int(stands.get(str(c), 0)) > 0)
	var rest := pool.filter(func(c): return int(stands.get(str(c), 0)) == 0)
	var to := (good + rest).slice(0, MAX_CLUBS)
	if to.is_empty():
		to = usual
	var out := {"why": why, "to": to}
	var put := to.filter(func(c): return int(stands.get(str(c), 0)) > 0 and not usual.has(c))
	var cut := usual.filter(func(c): return int(stands.get(str(c), 0)) < 0 and not to.has(c))
	if not put.is_empty():
		out["put"] = put
	if not cut.is_empty():
		out["cut"] = cut
	return out


## The chance (percent) his club talks a player who asked out into staying
## (director 2026-12-13, "Opinion, plus why he asked"): his opinion of his
## coach out of 100, or half of it when he wants to go home or get a game.
## One try an off-season, the same odds at every club. Example: opinion 40,
## fell out with the coach, 40%; wants to go home, 20%. A Legacy story's move
## is not talked around (0).
static func stay_chance(why: String, opinion: int) -> int:
	if why == "story":
		return 0
	return roundi(clampf(float(opinion), 0.0, 100.0) * (1.0 if why == "unsettled" else OTHER_REASON))


## Would `p` (on `club`'s list, contracted beyond this season) ask for a
## trade this year? `states`: {club: state} for the league's clubs;
## `starts_at`: the clubs whose side he'd walk into, keenest first;
## `in_side`: he is in his club's best 22; `games`: his games last season.
## {"why": "home" or "games", "to": [clubs]} or {}. A promise his club broke this season
## comes first: "why" is then "unsettled", with "word", what he was promised (RecruitPromises).
static func asks(p: Dictionary, club: String, year: int, states: Dictionary,
		starts_at: Array, in_side: bool, games: int, stands := {}) -> Dictionary:
	if RecruitPromises.asks_out(p, year):
		var out := unsettled(p, starts_at, states.keys().filter(func(c): return str(c) != club), year, stands)
		if not out.is_empty():
			out["word"] = RecruitPromises.what(RecruitPromises.of(p))
			return out
	var age := float(p.get("age", 25.0))
	if age < MIN_AGE or age > MAX_AGE or int(p.get("contract_years", 1)) <= 1:
		return {}
	var id := str(p.get("id", ""))
	var home := home_state(p)
	if home != "" and str(states.get(club, "")) != home:
		var there := []
		for c in states:
			if str(states[c]) == home and str(c) != club:
				there.append(str(c))
		# His own order of the clubs at home, not the alphabet's: otherwise
		# every Victorian names the same three.
		there.sort_custom(func(x, y): return roll(year, id, "home " + str(x)) < roll(year, id, "home " + str(y)))
		if not there.is_empty() and roll(year, id, "home") < HOME_CHANCE:
			return choose("home", there, stands)
	if not in_side and games <= FRINGE_GAMES and not starts_at.is_empty() \
			and roll(year, id, "games") < GAMES_CHANCE:
		return choose("games", starts_at, stands)
	return {}


## A player who stood with a group the coach broke up, or that gave up on him
## (Factions), asks out at season's end, contracted or not: to the clubs
## whose side he would walk into, else three clubs his id picks (the same
## every time). {"why": "unsettled", "to": [clubs]}, or {} with nowhere to go.
static func unsettled(p: Dictionary, starts_at: Array, others: Array, year: int, stands := {}) -> Dictionary:
	var to := starts_at
	if to.is_empty():
		var id := str(p.get("id", ""))
		var pool := others.map(func(c): return str(c))
		pool.sort_custom(func(x, y): return roll(year, id, "unsettled " + str(x)) < roll(year, id, "unsettled " + str(y)))
		to = pool
	return {} if to.is_empty() else choose("unsettled", to, stands)
