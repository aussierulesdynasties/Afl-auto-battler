class_name TradeRumours
extends RefCounted
## The papers link players to clubs before the trade period.
##
## One rumour a round, from the last LEAD_ROUNDS home-and-away rounds to the week before the
## Grand Final, each by a journalist the coach already knows (MediaConference.JOURNALISTS). A rumour
## starts from something true about the player: he plays away from his home state, he can't get a
## game, his season went sour, or his contract is up. Whether he then asks for a trade is a
## different matter: how often a journalist is right is RIGHT.
##
## What a rumour never says: what a club means to do. The club it names is one the player himself
## would name (a right one), or one that is at home or whose side he'd walk into, which anyone can
## see from the lists. It is only ever about football. Nothing here changes a rating, a morale or
## a trade: it reads the league and writes a line of news.

## How many home-and-away rounds before the finals the talk starts.
const LEAD_ROUNDS := 6
## How often each journalist's word on a player who wants out is right.
const RIGHT := {"stats": 0.8, "muckraker": 0.5, "bogan": 0.25}
## How often each writes one, against the others (the stats man has the free agents as well).
const WRITES := {"stats": 0.7, "muckraker": 1.0, "bogan": 1.0}
## The chance that a round's rumour is about a player out of contract, when there is one.
const MARKET_CHANCE := 0.2
## The papers don't shop around a free agent older than this.
const MARKET_AGE := 33.0
## The chance that a round's rumour is about the coach's own club, when there is one.
const OURS_CHANCE := 0.34
## Nobody rated under this makes the papers.
const MIN_OVR := 64
## Out hurt for this many games this season, he isn't stuck in the twos.
const HURT_WEEKS := 4

## Clubs the papers call by nickname.
const PAPER_NAMES := {"GWS": "the Giants", "WBD": "the Bulldogs"}
## Kev Pollard's dig when he tips a player to join a club, on the director's angle for each (31 Dec
## 2026: "every club needs one or else it's just mean").
const DIGS := {
	"ADE": "Everyone will know his business by Tuesday, and nobody will say hello.",
	"BRL": "The fans are rusted on. Some have been there since the last flag.",
	"CANB": "Hope he likes roundabouts. That's the nightlife.",
	"CAR": "Two wins in a row and they'll be planning the parade.",
	"COL": "Congratulations, everyone hates you now.",
	"ESS": "He can book his September holidays now. Every year. Lol.",
	"FRE": "It's Wharfie Time! Shame there's still four minutes to play.",
	"GCS": "Dad's the AFL. He'll be looked after.",
	"GEE": "He'll take a pay cut and somehow end up with a bigger house.",
	"GWS": "Tens of people will be thrilled. The TikTok will be great, though.",
	"HAW": "The fans will love him, right up until they lose two in a row.",
	"MEL": "One flag in 60 years, and they had to go to Perth to win it. The members watched from the chalet.",
	"NTH": "He'll know every fan by name by Easter.",
	"PAD": "He'll hear all about the proud history. It won't take long to get through the recent stuff.",
	"RIC": "Welcome to Ninthmond. Keep your membership away from the microwave.",
	"STK": "Our thoughts are with his family.",
	"SYD": "Bring back the COLA. The rent's a million bucks and there's nothing to do.",
	"TAS": "He'll be retired before they stop arguing about the stadium.",
	"WBD": "I tried to write a joke about the Bulldogs, but nobody minds them.",
	"WCE": "Biggest club in the land. Just don't tell Collingwood.",
}
## His dig at a state, for a player new to it: the director's own line.
const STATE_DIGS := {"SA": "Get ready to learn South Australian, buddy."}
## The digs are about football as it stands today, so a career in the past goes without.
const DIGS_FROM := 2027
## Digs that a club's results in this career can make untrue: by what ends them.
const UNTIL_FINALS := ["ESS", "STK"]
const UNTIL_FLAG := ["MEL", "FRE", "PAD"]


## A roll in [0, 1) that is the same every time it's asked, so a reload never changes the papers.
static func roll(gs, why: String) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([int(gs.career_seed), int(gs.season_year), "trade_rumour", why])
	return rng.randf()


## The rumours of `year` so far, oldest first: [{"id", "club", "to", "why", "by", "right", "when"}].
static func of(gs, year: int) -> Array:
	return gs.trade_rumours.get("list", []) if int(gs.trade_rumours.get("year", 0)) == year else []


## Are the papers on to trades this week?
static func open(gs) -> bool:
	return gs.season != null and not gs.season.is_season_over() \
			and gs.season.round_index > gs.season.regular_rounds() - LEAD_ROUNDS


## The round is over: this week's rumour goes in the news. {} for none.
static func week(gs) -> Dictionary:
	if not open(gs):
		return {}
	var r := pick(gs)
	if r.is_empty():
		return {}
	if int(gs.trade_rumours.get("year", 0)) != int(gs.season_year):
		gs.trade_rumours = {"year": int(gs.season_year), "list": []}
	r["when"] = str(gs.last_label)
	var p: Dictionary = r["p"]
	r.erase("p")
	var dig := dig_for(gs, p, r)
	if dig != "":
		r["dig"] = dig
	(gs.trade_rumours["list"] as Array).append(r)
	var said := words(p, r)
	gs.add_news("rumour", "%s. %s" % [said["headline"], said["words"]],
			"", {"headline": said["headline"], "words": said["words"], "by": r["by"], "club": r["club"], "to": r["to"]})
	return r


## This week's rumour, with the player on it ("p"), or {}.
static func pick(gs) -> Dictionary:
	var wk := "%d|%d" % [gs.season.round_index, (gs.season.finals.get("weeks", []) as Array).size()]
	var had := of(gs, int(gs.season_year)).map(func(r): return str(r["id"]))
	var pools := candidates(gs)
	for k in pools:
		pools[k] = (pools[k] as Array).filter(func(c): return not had.has(str(c["p"]["id"])))
	var ours: bool = str(gs.my_club) != "" and roll(gs, wk + "ours") < OURS_CHANCE
	if not (pools["market"] as Array).is_empty() and roll(gs, wk + "market") < MARKET_CHANCE:
		return _made(gs, _draw(gs, _near_home(gs, pools["market"], ours), wk), "stats", true, wk)
	var by := _writer(roll(gs, wk + "by"))
	var right: bool = roll(gs, wk + "right") < float(RIGHT[by])
	# A player who will ask sets the bar either way, so a wrong one reads like a right one.
	var like := _draw(gs, _one_reason(gs, _near_home(gs, pools["asks"], ours and right), wk), wk)
	if right and not like.is_empty():
		return _made(gs, like, by, true, wk)
	var wrong := _near_home(gs, pools["idle"], ours)
	if wrong.is_empty():
		return {}
	if like.is_empty():
		return _made(gs, _draw(gs, wrong, wk), by, false, wk)
	var same := wrong.filter(func(c): return str(c["why"]) == str(like["why"]))
	return _made(gs, _closest(gs, wrong if same.is_empty() else same, like, wk), by, false, wk)


## Who the papers could write about: {"asks": those who would ask for a trade if the season ended
## today, "idle": those with the same reasons who wouldn't, "market": the best players about to
## test free agency}, each [{"p", "club", "why", "to": [clubs]}].
static func candidates(gs) -> Dictionary:
	# No list or rating changes while this reads them, so each best 22 is worked out once.
	var remembering := TradeValue.remembering()
	if not remembering:
		TradeValue.remember_bars(true)
	var out := _candidates(gs)
	if not remembering:
		TradeValue.remember_bars(false)
	return out


## What candidates gives, read from the lists as they stand.
static func _candidates(gs) -> Dictionary:
	var out := {"asks": [], "idle": [], "market": []}
	var year := int(gs.season_year)
	var league: Dictionary = gs.trade_ask_league()
	var states: Dictionary = league["states"]
	for code in league["sides"]:
		var list: Array = gs.season.lists[code]
		for p in list:
			if int(Rating.ovr(p)) < MIN_OVR or gs.retiring_now(p):
				continue
			if int(p.get("contract_years", 1)) <= 1:
				if float(p.get("age", 0.0)) < MARKET_AGE and gs.tests_market(p, list):
					_add(out["market"], p, code, "market", gs.trade_suitors(p, code, league["bars"]))
				continue
			if TradeRequests.first_contract(p, year):
				continue
			var ask: Dictionary = gs.trade_ask(p, code, league)
			if not ask.is_empty():
				if str(ask["why"]) != "games" or _left_out(gs, p):
					_add(out["asks"], p, code, str(ask["why"]), ask["to"])
				continue
			var age := float(p.get("age", 25.0))
			if age < TradeRequests.MIN_AGE or age > TradeRequests.MAX_AGE:
				continue
			var home := TradeRequests.home_state(p)
			if Ambitions.soured(p, year):
				_add(out["idle"], p, code, "unsettled", gs.trade_suitors(p, code, league["bars"]))
			elif not (league["sides"][code] as Dictionary).has(str(p["id"])) and _left_out(gs, p):
				_add(out["idle"], p, code, "games", gs.trade_suitors(p, code, league["bars"]))
			elif home != "" and home != str(states.get(code, "")):
				_add(out["idle"], p, code, "home", states.keys().filter(func(c): return str(states[c]) == home))
	return out


## Adds a candidate the papers can name a club for.
static func _add(pool: Array, p: Dictionary, club: String, why: String, to: Array) -> void:
	if not to.is_empty():
		pool.append({"p": p, "club": club, "why": why, "to": to.slice(0, 8)})


## Has he been fit and not picked? Few games, and not because he was hurt.
static func _left_out(gs, p: Dictionary) -> bool:
	return gs.season_games(str(p["id"])) <= TradeRequests.FRINGE_GAMES and int(p.get("games_missed_injured", 0)) < HURT_WEEKS


## The candidates at the coach's club, or who'd come to it, when `ours` and there are any.
static func _near_home(gs, pool: Array, ours: bool) -> Array:
	if not ours:
		return pool
	var me := str(gs.my_club)
	var near := pool.filter(func(c): return str(c["club"]) == me or (c["to"] as Array).has(me))
	return pool if near.is_empty() else near


## The candidates who share one reason, each reason as likely as the next: unhappy players far
## outnumber the rest, and a paper that only wrote about them would be dull.
static func _one_reason(gs, pool: Array, wk: String) -> Array:
	var whys := []
	for c in pool:
		if not whys.has(str(c["why"])):
			whys.append(str(c["why"]))
	if whys.size() < 2:
		return pool
	whys.sort()
	var why := str(whys[int(roll(gs, wk + "why") * whys.size())])
	return pool.filter(func(c): return str(c["why"]) == why)


## One of `pool`, the better players likelier. {} from an empty pool.
static func _draw(gs, pool: Array, wk: String) -> Dictionary:
	var best := {}
	var top := -1.0
	for c in pool:
		var weight := pow(maxf(1.0, float(Rating.ovr(c["p"])) - MIN_OVR + 1.0), 1.5)
		var s := pow(roll(gs, wk + "who" + str(c["p"]["id"])), 1.0 / weight)
		if s > top:
			top = s
			best = c
	return best


## The one of `pool` rated nearest to `like`, give or take a few points.
static func _closest(gs, pool: Array, like: Dictionary, wk: String) -> Dictionary:
	var best := {}
	var least := INF
	for c in pool:
		var d := absf(float(Rating.ovr(c["p"])) - float(Rating.ovr(like["p"]))) + 4.0 * roll(gs, wk + "near" + str(c["p"]["id"]))
		if d < least:
			least = d
			best = c
	return best


## Who writes it, by WRITES.
static func _writer(at: float) -> String:
	var total := 0.0
	for by in WRITES:
		total += float(WRITES[by])
	var left := at * total
	for by in WRITES:
		left -= float(WRITES[by])
		if left < 0.0:
			return str(by)
	return str(WRITES.keys()[-1])


## The rumour on candidate `c`, linked to one of his first few clubs.
static func _made(gs, c: Dictionary, by: String, right: bool, wk: String) -> Dictionary:
	if c.is_empty():
		return {}
	var to: Array = c["to"]
	var pick_from := to.slice(0, TradeRequests.MAX_CLUBS)
	var named := str(pick_from[int(roll(gs, wk + "to") * pick_from.size())])
	return {"p": c["p"], "id": str(c["p"]["id"]), "club": str(c["club"]), "to": named,
			"why": str(c["why"]), "by": by, "right": right}


## Which dig runs with rumour `r` on `p`: its key in DIGS or STATE_DIGS, or "" for none. Only Kev
## Pollard makes them, and each runs once a season.
static func dig_for(gs, p: Dictionary, r: Dictionary) -> String:
	if str(r["by"]) != "bogan" or int(gs.season_year) < DIGS_FROM:
		return ""
	var had := of(gs, int(gs.season_year)).map(func(q): return str(q.get("dig", "")))
	var to := str(r["to"])
	var fits := []
	if DIGS.has(to) and _still_true(gs, to):
		fits.append(to)
	var there := _state_of(to)
	if STATE_DIGS.has(there) and there != _state_of(str(r["club"])) and there != TradeRequests.home_state(p):
		fits.append(there)
	fits = fits.filter(func(k): return not had.has(k))
	return "" if fits.is_empty() else str(fits[int(roll(gs, "dig" + str(r["id"])) * fits.size())])


## Has nothing `club` did in this career made the dig at it untrue?
static func _still_true(gs, club: String) -> bool:
	if UNTIL_FINALS.has(club) and (gs.season.finals.get("top", []) as Array).has(club):
		return false
	for h in gs.honour_roll:
		if (UNTIL_FLAG.has(club) or UNTIL_FINALS.has(club)) and str(h.get("premier", "")) == club:
			return false
		if UNTIL_FINALS.has(club) and (h.get("finalists", []) as Array).has(club):
			return false
	return true


## The state a club plays out of.
static func _state_of(code: String) -> String:
	return str(TradeRequests.CLUB_STATES.get(code, GameDB.club(code).get("state", "")))


## Rumour `r` on `p` as it runs: {"headline": the plain tip, "words": who says so, with any dig}.
static func words(p: Dictionary, r: Dictionary) -> Dictionary:
	var said := MediaConference.byline(str(r["by"]))
	var key := str(r.get("dig", ""))
	var dig := str(DIGS.get(key, STATE_DIGS.get(key, "")))
	return {"headline": "%s linked to %s" % [GameDB.player_display_name(p), paper_name(str(r["to"]))],
			"words": said + "." if dig == "" else "%s: \"%s\"" % [said, dig]}


## A club as the papers write it.
static func paper_name(code: String) -> String:
	return str(PAPER_NAMES.get(code, GameDB.club_name(code)))


## `p` has asked for a trade to `to`: the journalist who said so gets his due. "" when nobody did.
static func called_it(gs, p: Dictionary, to: Array) -> String:
	for r in of(gs, int(gs.season_year)):
		if str(r["id"]) == str(p["id"]) and to.has(str(r["to"])):
			var j: Dictionary = MediaConference.JOURNALISTS[str(r["by"])]
			var when := str(r["when"])
			return "%s of %s was the first to report that %s wanted to leave, %s." % [str(j["name"]), str(j["outlet"]),
					GameDB.player_display_name(p), "back in " + when if when.begins_with("Round") else "during the finals"]
	return ""
