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

## A home state as the papers write it.
const STATE_WORDS := {"VIC": "Victoria", "SA": "South Australia", "WA": "Western Australia", "QLD": "Queensland",
		"NSW": "New South Wales", "TAS": "Tasmania"}
## What a club gets with him, by the line he plays on.
const LINE_WORDS := {"MID": "another midfielder", "DEF": "another defender", "FWD": "another forward",
		"RUCK": "another ruck"}
## Clubs the papers call by nickname.
const PAPER_NAMES := {"GWS": "the Giants", "WBD": "the Bulldogs"}
## Small numbers in words.
const COUNT := ["no", "one", "two", "three", "four", "five", "six", "seven", "eight"]

## Each journalist's lines, by why the player is in the papers: [headline, words]. {who} his name,
## {last} his surname, {club} his club, {to} the club named, {state} his home state, {games} a
## sentence on his games this season, {deal} one on his contract
## ({deal_last} by surname), {line} what the club gets.
## Every line stands by itself: it names the player, both clubs and who says so, and never says
## "he", which could be the journalist.
const LINES := {
	"muckraker": {
		"home": [["Will {who} leave {club} for {to}?", "Gary Haddon of The Siren has heard that {who} wants to go home to {state} and play for {to}. {deal_last}"],
			["Is {who} going home to {state}?", "Gary Haddon of The Siren says {who} is tired of living away from {state}. Haddon expects {last} to ask {club} for a trade to {to}."]],
		"games": [["Does {who} want to leave {club}?", "{games} Gary Haddon of The Siren has heard that {last} wants a trade to {to} to play more football."],
			["{who} could leave {club} for {to}", "Gary Haddon of The Siren says {who} is sick of being left out of {club_poss} side. Haddon thinks {last} would play every week for {to}."]],
		"unsettled": [["{who} is unhappy at {club}", "Gary Haddon of The Siren says {who} is angry about how this season at {club} has gone. Haddon has heard that {last} wants to play for {to}."],
			["{club} could lose {who}", "Gary Haddon of The Siren says {who} has fallen out with {club}. Haddon expects {last} to ask for a trade to {to}."]],
	},
	"bogan": {
		"home": [["Is {who} going home to {state}?", "Kev Pollard of Outer Wing Radio met a bloke at the footy who said {who} is going home to {state}. The bloke told Pollard that {last} will leave {club} and play for {to}."],
			["Radio caller says {who} is off to {to}", "A caller told Kev Pollard on Outer Wing Radio that {who} is leaving {club} to go home to {state} and play for {to}. Pollard believed every word."]],
		"games": [["Why won't {club} pick {who}?", "{games} Kev Pollard of Outer Wing Radio reckons {last} will ask {club} for a trade to {to}."],
			["{who} tipped to join {to}", "Kev Pollard of Outer Wing Radio says {who} is wasted in {club_poss} reserves. Pollard reckons {last} will be playing for {to} next year."]],
		"unsettled": [["Has {who} had enough of {club}?", "Kev Pollard of Outer Wing Radio says {who} is fed up with {club}. Pollard reckons {last} will be playing for {to} next year."],
			["Could {who} end up at {to}?", "A mate of Kev Pollard says {who} is filthy on {club} and wants to play for {to}. Pollard told his Outer Wing Radio listeners that his mate has been wrong before."]],
	},
	"stats": {
		"home": [["{who} linked to {to}", "{deal} Dev Mehta of Ladder Watch has been told that {last} still wants to go home to {state} and play for {to}."],
			["{who} may ask to go home to {state}", "Dev Mehta of Ladder Watch has been told that {who} may ask {club} for a trade home to {state}. Mehta says {last} would like to play for {to}."]],
		"games": [["{who} linked to {to}", "{games} Dev Mehta of Ladder Watch has been told that {last} may ask for a trade to {to} to play more football."],
			["{who} may leave {club} to play more football", "Dev Mehta of Ladder Watch says {who} is good enough to play for {to} every week. Mehta has been told that {last} may ask {club} for a trade to {to}."]],
		"unsettled": [["{who} may ask to leave {club}", "{deal} Dev Mehta of Ladder Watch has been told that {last} may still ask for a trade to {to}."],
			["{who} linked to {to}", "Dev Mehta of Ladder Watch says {who} is disappointed with this season at {club}. Mehta has been told that {last} would like to play for {to}."]],
		"market": [["{who} has not signed a new contract", "{who_poss} contract with {club} ends after this season. Dev Mehta of Ladder Watch says {to} could do with {line}, and {last} would fit in well."],
			["{who} will soon be a free agent", "{who} has not signed a new contract with {club} for next year. Dev Mehta of Ladder Watch says {last} is good enough to play for {to} every week."],
			["Would {who} suit {to}?", "{who_poss} contract with {club} ends after this season. Dev Mehta of Ladder Watch says {to} could do with {line}, and {last} could join them as a free agent."]],
	},
}

## What Kev Pollard tells a player he tips to move, by club and by state. South Australia's is the
## director's, and every club has one ("every club needs one or else it's just mean", 31 Dec 2026).
const SEND_OFFS := {
	"SA": "Get ready to learn South Australian, buddy.",
	"WA": "When you land in Perth, champ, set your watch back twenty years.",
	"QLD": "Get ready to explain the rules of AFL to all your neighbours, mate.",
	"NSW": "Enjoy Sydney, mate, because nobody up there will know who you are.",
	"TAS": "Pack a jumper for Tassie, mate, then pack three more.",
	"VIC": "Pack sunscreen, a coat and an umbrella, mate, because you'll need all three before lunch in Melbourne.",
	"ADE": "Everybody in Adelaide will ask which school you went to, mate.",
	"BRL": "Leave your jacket at home, champ, because twenty degrees is the middle of winter in Brisbane.",
	"CAR": "If Carlton win two games in a row, the supporters will book their Grand Final tickets.",
	"COL": "Say goodbye to your friends, mate, because everybody hates Collingwood.",
	"ESS": "If you win one final for Essendon, mate, they'll build you a statue.",
	"FRE": "Fremantle supporters will expect everything you own to be purple, mate, and that includes your car.",
	"GCS": "Good luck getting to training, buddy, when you live next door to the beach on the Gold Coast.",
	"GEE": "I hope you like traffic, mate, because you'll be driving to Geelong every day.",
	"GWS": "Your mum will get a great seat at every Giants home game, because she'll have the whole row to herself.",
	"HAW": "Brown and gold stripes look terrible on everybody, mate, but good luck.",
	"MEL": "The Melbourne supporters can't wait to meet you, mate, as soon as they get back from the snow.",
	"NTH": "You'll know every North Melbourne supporter by name after one week, mate.",
	"PAD": "Somebody at Port Adelaide will bring up the prison bar jumper before you've even sat down.",
	"RIC": "If you play one bad game for Richmond, somebody will put their membership in the microwave.",
	"STK": "St Kilda supporters don't ask for much, mate, because they've learned not to.",
	"SYD": "Even a footballer can't afford a house in Sydney, champ, so bring a tent.",
	"WBD": "If you say one bad word about Footscray, the Bulldogs supporters will drive you to the airport.",
	"WCE": "You'll catch so many planes with West Coast that the pilots will start asking you for directions.",
}
## Said only to a player new to the state, as every state's is: he neither plays there nor comes from there.
const NEWCOMER_ONLY := ["ADE", "BRL"]
## Said only to a player already at another club in the state.
const LOCAL_ONLY := ["GEE"]
## The line a send-off runs in.
const SEND_OFF_LINE := ["{who} tipped to join {to}", "Kev Pollard of Outer Wing Radio reckons {who} will leave {club} for {to}. Pollard's message to {last} was: \"{send_off}\""]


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
	var off := send_off_for(gs, p, r)
	if off != "":
		r["send_off"] = off
	(gs.trade_rumours["list"] as Array).append(r)
	var said := words(gs, p, r)
	gs.add_news("rumour", "%s %s" % [said["headline"] + ("" if str(said["headline"]).ends_with("?") else "."), said["words"]],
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


## Which of Pollard's SEND_OFFS runs with rumour `r` on `p`: its key, or "" for none. Each runs once a season.
static func send_off_for(gs, p: Dictionary, r: Dictionary) -> String:
	if str(r["by"]) != "bogan":
		return ""
	var had := of(gs, int(gs.season_year)).map(func(q): return str(q.get("send_off", "")))
	var fits := send_offs_that_fit(p, str(r["club"]), str(r["to"])).filter(func(k): return not had.has(k))
	return "" if fits.is_empty() else str(fits[int(roll(gs, "send_off" + str(r["id"])) * fits.size())])


## The SEND_OFFS true of `p` moving from `club` to `to`: the club's, then the state's.
static func send_offs_that_fit(p: Dictionary, club: String, to: String) -> Array:
	var here := _state_of(club)
	var there := _state_of(to)
	var newcomer := there != here and there != TradeRequests.home_state(p)
	var out := []
	if SEND_OFFS.has(to) and to != there and (newcomer or not NEWCOMER_ONLY.has(to)) \
			and (here == there or not LOCAL_ONLY.has(to)):
		out.append(to)
	# Geelong isn't Melbourne.
	if newcomer and SEND_OFFS.has(there) and to != "GEE":
		out.append(there)
	return out


## The state a club plays out of.
static func _state_of(code: String) -> String:
	return str(TradeRequests.CLUB_STATES.get(code, GameDB.club(code).get("state", "")))


## Rumour `r` on `p` in its journalist's words: {"headline", "words"}.
static func words(gs, p: Dictionary, r: Dictionary) -> Dictionary:
	var sets: Array = LINES[str(r["by"])][str(r["why"])]
	# Each of his lines is used once before one comes around again.
	var used := 0
	for q in of(gs, int(gs.season_year)):
		if str(q["id"]) != str(r["id"]) and str(q["by"]) == str(r["by"]) and str(q["why"]) == str(r["why"]):
			used += 1
	var pair: Array = sets[(used + int(roll(gs, "words" + str(r["by"]) + str(r["why"])) * sets.size())) % sets.size()]
	if r.has("send_off"):
		pair = SEND_OFF_LINE
	var who := GameDB.player_display_name(p)
	var last := who.substr(who.find(" ") + 1)
	var club := paper_name(str(r["club"]))
	var left := int(p.get("contract_years", 1)) - 1
	var f := {"who": who, "who_poss": CopyRules.possessive(who), "last": last,
			"club": club, "club_poss": CopyRules.possessive(club), "to": paper_name(str(r["to"])),
			"line": str(LINE_WORDS.get(str(p.get("role", "")), "another good player")),
			"state": str(STATE_WORDS.get(TradeRequests.home_state(p), "his home state")),
			"send_off": str(SEND_OFFS.get(str(r.get("send_off", "")), "")),
			"games": _games_line(who, club, int(gs.season_games(str(p["id"])))),
			"deal": _deal_line(who, club, left), "deal_last": _deal_line(last, club, left)}
	var head := (pair[0] as String).format(f)
	return {"headline": head.substr(0, 1).to_upper() + head.substr(1), "words": (pair[1] as String).format(f)}


## How often he has played this season, as a sentence.
static func _games_line(who: String, club: String, games: int) -> String:
	if games <= 0:
		return "%s has not played a senior game for %s this season." % [who, club]
	return "%s has played only %s senior game%s for %s this season." % [who, COUNT[mini(games, 8)], "" if games == 1 else "s", club]


## How long his contract runs once this season is over, as a sentence.
static func _deal_line(who: String, club: String, left: int) -> String:
	if left <= 1:
		return "%s is under contract with %s until the end of next season." % [who, club]
	return "%s is under contract with %s for another %s seasons after this one." % [who, club, COUNT[mini(left, 8)]]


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
