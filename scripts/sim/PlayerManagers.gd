class_name PlayerManagers
extends RefCounted
## The six player managers, who remember how each senior coach deals (director, 2026-12-31: "All
## players"). They look after the best few players at every club; everyone else deals for himself.
##
## All six are made up. A manager only ever brings up what the game recorded: an offer, a promise, a
## deal or a trade that happened. He never makes up a call, a rival's interest or what his player
## wants (director, 2026-11-06, "Cut it": the card that made up a real player's manager taking calls).
##
## A player's manager is p["manager"], for good once he has one. What a manager thinks of a coach is
## in gs.relations under "m:<manager>:<coach>", <coach> being Departures.YOU or a rival coach's cid,
## so it goes with the coach from club to club. Same shape as an Opinion entry ({"t", "log"}), each
## log row also saying what kind of thing it was ("k") and whose deal ("id").
##
## On good terms his players ask PRICE less of that coach and he puts the club on a player's list
## when he asks for a trade; on bad terms PRICE more, and he leaves it off. Every club by one rule.
## Sizes are proposals: balance is the director's call.

## The key prefix in gs.relations.
const KEY_PREFIX := "m:"
## The player's key for his manager.
const KEY := "manager"
## The best players at each club who have a manager.
const A_CLUB := 5
## The managers. `twice`: the kind of thing that counts double. `wears`: seasons a thing stays on
## his mind (0 for good). `kids`: how much likelier he is to take on a player of KID_AGE or under.
const ALL := {
	"tully": {"name": "Merv Tully", "style": "Merv Tully hates broken promises. Each broken promise takes {points} points off his opinion of you.", "twice": "word"},
	"rakic": {"name": "Dragan Rakic", "style": "Dragan Rakic hates low offers. Each low offer takes {points} points off his opinion of you.", "twice": "low"},
	"sayers": {"name": "Bron Sayers", "style": "Bron Sayers loves full-price offers. Each full-price offer adds {points} points to her opinion of you.", "twice": "full"},
	"stavrou": {"name": "Con Stavrou", "style": "Con Stavrou loves a coach who agrees to trade requests. Each request you agree to adds {points} points to his opinion of you.", "twice": "sent"},
	"pruitt": {"name": "Lachie Pruitt", "style": "Lachie Pruitt forgets everything you did, good or bad, after two years.", "wears": 2},
	"costigan": {"name": "Faye Costigan", "style": "Faye Costigan looks after young players. Each one aged {age} or younger who plays {games} senior games for you in a season adds {points} points to her opinion of you.", "kids": 4},
}
## What each kind of thing moves, in points of his opinion (out of 100).
const MOVES := {"full": 5, "kept": 5, "sent": 5, "kids": 10, "low": -6, "wait": -6, "broke": -5, "word": -10}
## Each kind in words: whose deal it was, then the year.
const SAID := {
	"full": "You paid %s the full asking price in %d",
	"kept": "You kept a promise to %s in %d",
	"sent": "You traded %s in %d to a club he had asked to join",
	"kids": "You gave %s regular senior games in %d",
	"low": "You insulted %s with a low offer in %d",
	"wait": "You made %s wait for a pay rise in %d",
	"broke": "Your contract talks with %s broke down in %d",
	"word": "You broke a promise to %s in %d",
}
## The kept promises worth remembering: a game this week is not.
const KEPT_KINDS := ["run", "dev_games", "deal"]
## His opinion runs from 50 less this to 50 plus this: no grudge is past mending.
const MOST := 30
## His opinion from which a coach is on good terms with him, and at which he is on bad.
const GOOD := 60
## His opinion at or under which a coach is on bad terms with him.
const BAD := 40
## The share his players' price moves on good or bad terms.
const PRICE := 0.05
## A young player to a manager who looks after them, and the senior games in a season that count.
const KID_AGE := 22
## The senior games in a season a young player needs for his manager to remember it.
const KID_GAMES := 12
## Things remembered about one coach: the smallest goes first, so a big one is never lost.
const LOG_KEEP := 8


## The player's manager key, "" when he deals for himself.
static func of(p: Dictionary) -> String:
	var mid := str(p.get(KEY, ""))
	return mid if ALL.has(mid) else ""


## Where a manager's opinion of `coach` (Departures.YOU or a cid) sits in gs.relations.
static func key(mid: String, coach: String) -> String:
	return "%s%s:%s" % [KEY_PREFIX, mid, coach]


# ---------------------------------------------------------------------------
# Who looks after whom
# ---------------------------------------------------------------------------

## The A_CLUB best players on every list have a manager; one who has a manager keeps him.
static func ensure(gs) -> void:
	if gs.season == null:
		return
	for code in gs.season.lists:
		var best: Array = (gs.season.lists[code] as Array).map(func(p): return [int(Rating.ovr(p, 0)), str(p.get("id", "")), p])
		best.sort_custom(func(a, b): return a[0] > b[0] if a[0] != b[0] else a[1] < b[1])
		for row in best.slice(0, A_CLUB):
			if of(row[2]) == "":
				row[2][KEY] = _pick(int(gs.career_seed), row[2])


## The manager who takes him on: the same for the same player in the same career.
static func _pick(career: int, p: Dictionary) -> String:
	var kid := float(p.get("age", 25.0)) < KID_AGE + 1.0
	var pool := []
	for mid in ALL:
		var n := int((ALL[mid] as Dictionary).get("kids", 0))
		for i in (n if n > 0 and kid else (1 if n > 0 else 2)):
			pool.append(mid)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([career, "manager", str(p.get("id", ""))])
	return str(pool[rng.randi_range(0, pool.size() - 1)])


# ---------------------------------------------------------------------------
# What he remembers
# ---------------------------------------------------------------------------

## `code`'s coach did a thing of `kind` (MOVES) with player `p`. Counted once a season for a player.
static func note(gs, code: String, p: Dictionary, kind: String) -> void:
	var mid := of(p)
	var coach := str(gs.coach_of_record(code)) if mid != "" and code != "" else Departures.CLUB
	if coach == Departures.CLUB or (kind == "kids" and not (ALL[mid] as Dictionary).has("kids")):
		return
	var k := key(mid, coach)
	var entry: Dictionary = gs.relations.get(k, {"t": 0, "log": []})
	var log: Array = entry["log"]
	var year := int(gs.season_year)
	var id := str(p.get("id", ""))
	for r in log:
		if str(r["k"]) == kind and str(r["id"]) == id and int(r["y"]) == year:
			return
	var before := int(entry["t"])
	entry["t"] = clampi(before + size(mid, kind) * Opinion.PER_POINT, -MOST * Opinion.PER_POINT, MOST * Opinion.PER_POINT)
	log.append({"y": year, "w": "Off-season" if gs.offseason_open() else str(gs.last_label), "d": size(mid, kind) * Opinion.PER_POINT,
			"o": size(mid, kind), "why": SAID[kind] % [GameDB.player_display_name(p), year], "k": kind, "id": id})
	_trim(log)
	entry["log"] = log
	gs.relations[k] = entry
	if coach == Departures.YOU:
		PhoneTexts.talks(gs, p, kind)


## You texted him something that moves his opinion of you by `d` points (PhoneTexts.reply).
static func told(gs, mid: String, d: int, why: String) -> void:
	var k := key(mid, Departures.YOU)
	var entry: Dictionary = gs.relations.get(k, {"t": 0, "log": []})
	entry["t"] = clampi(int(entry["t"]) + d * Opinion.PER_POINT, -MOST * Opinion.PER_POINT, MOST * Opinion.PER_POINT)
	var log: Array = entry["log"]
	log.append({"y": int(gs.season_year), "w": "Off-season" if gs.offseason_open() else str(gs.last_label),
			"d": d * Opinion.PER_POINT, "o": d, "why": why, "k": "text", "id": ""})
	_trim(log)
	entry["log"] = log
	gs.relations[k] = entry


## Keeps a log to LOG_KEEP: the smallest goes first.
static func _trim(log: Array) -> void:
	if log.size() <= LOG_KEEP:
		return
	var least := 0
	for i in range(log.size()):
		if absi(int(log[i]["o"])) < absi(int(log[least]["o"])):
			least = i
	log.remove_at(least)


## What a thing of `kind` moves this manager's opinion, in points.
static func size(mid: String, kind: String) -> int:
	return int(MOVES[kind]) * (2 if str((ALL[mid] as Dictionary).get("twice", "")) == kind else 1)


## A deal is done: remembered when the coach paid his ask with no haggling, no other club was bidding
## and he would have taken less. Outbidding a rival is the market's price, not a favour.
static func signed(gs, code: String, p: Dictionary, salary: int, ask: int, least: int, failed: int) -> void:
	if failed == 0 and least < ask and salary >= ask and not contested(p, code):
		note(gs, code, p, "full")


## Another club has an offer on the table for him.
static func contested(p: Dictionary, code: String) -> bool:
	return (p.get("offers", []) as Array).any(func(o): return str(o["club"]) != code)


## The season is over: every young player who got his games, for a manager who looks after them.
static func season_end(gs) -> void:
	if gs.season == null:
		return
	for code in gs.season.lists:
		for p in gs.season.lists[code]:
			if of(p) != "" and float(p.get("age", 25.0)) < KID_AGE + 1.0 and gs.season_games(str(p["id"])) >= KID_GAMES:
				note(gs, str(code), p, "kids")


## The things still on his mind about a coach.
static func _live(rel: Dictionary, mid: String, coach: String, year: int) -> Array:
	var log: Array = (rel.get(key(mid, coach), {}) as Dictionary).get("log", [])
	var wears := int((ALL[mid] as Dictionary).get("wears", 0))
	return log if wears == 0 else log.filter(func(r): return year - int(r["y"]) < wears)


## His opinion of a coach, out of 100.
static func opinion(rel: Dictionary, mid: String, coach: String, year: int) -> int:
	var t := int((rel.get(key(mid, coach), {}) as Dictionary).get("t", 0)) / Opinion.PER_POINT
	if int((ALL[mid] as Dictionary).get("wears", 0)) > 0:
		t = 0
		for r in _live(rel, mid, coach, year):
			t += int(r["o"])
	return 50 + clampi(t, -MOST, MOST)


## How `code`'s coach stands with this player's manager: 1 good terms, -1 bad, 0 neither.
static func terms(gs, code: String, p: Dictionary) -> int:
	var mid := of(p)
	if mid == "" or code == "":
		return 0
	var coach := str(gs.coach_of_record(code))
	if coach == Departures.CLUB:
		return 0
	var o := opinion(gs.relations, mid, coach, int(gs.season_year))
	return 1 if o >= GOOD else (-1 if o <= BAD else 0)


# ---------------------------------------------------------------------------
# What it does
# ---------------------------------------------------------------------------

## The share off his price at `code`: PRICE on good terms, minus PRICE on bad.
static func off(gs, code: String, p: Dictionary) -> float:
	return PRICE * float(terms(gs, code, p))


## What that share is worth on a free agent's scale of offers (Contracts.offer_score), so an
## offer from a club on good terms wins at PRICE less than the same offer from anyone else.
static func points(gs, code: String, p: Dictionary) -> float:
	var share := off(gs, code, p)
	return 0.0 if share == 0.0 else share * float(Contracts.asking_salary(p)) / (Contracts.POINT_DOLLARS * Contracts.pay_scale(Contracts.money_year))


## {club: 1 or -1} for every club on good or bad terms with his manager (TradeRequests.choose).
static func terms_all(gs, p: Dictionary, clubs: Array) -> Dictionary:
	var out := {}
	if of(p) != "":
		for c in clubs:
			var t := terms(gs, str(c), p)
			if t != 0:
				out[str(c)] = t
	return out


# ---------------------------------------------------------------------------
# In words
# ---------------------------------------------------------------------------

## What he brings up with you over `p`: the biggest thing on his mind that fits how you stand (the
## newest when level), "" when there is nothing. "You broke a promise to Tom Green in 2028", with no full stop.
static func brings_up(gs, p: Dictionary) -> String:
	var mid := of(p)
	if mid == "":
		return ""
	var side := terms(gs, str(gs.my_club), p)
	var best := {}
	for r in _live(gs.relations, mid, Departures.YOU, int(gs.season_year)):
		var fits := side == 0 or signi(int(r["o"])) == side
		if fits and (best.is_empty() or (side != 0 and absi(int(r["o"])) > absi(int(best["o"])))
				or ((side == 0 or absi(int(r["o"])) == absi(int(best["o"]))) and int(r["y"]) >= int(best["y"]))):
			best = r
	return str(best.get("why", ""))


## His manager on the contract talks sheet, {} when he has none. who and style: who it is and how he
## works. opinion: his of you, out of 100. past: what he brings up, and what it does to the price.
## side: 1 good terms, -1 bad, 0 neither. moves: what these talks can do to that opinion, [[what you
## do, points], ...].
static func talk(gs, p: Dictionary) -> Dictionary:
	var mid := of(p)
	if mid == "":
		return {}
	var manager := str(ALL[mid]["name"])
	var name := GameDB.player_display_name(p)
	var side := terms(gs, str(gs.my_club), p)
	var past := brings_up(gs, p)
	if past == "":
		past = "You haven't dealt with %s before" % manager
	if side != 0:
		past += ", so %s players now ask us for %d%% %s money" % [CopyRules.possessive(manager), roundi(PRICE * 100.0), "less" if side > 0 else "more"]
	var want := Contracts.wants(p, off(gs, str(gs.my_club), p))
	var moves := []
	# Full price is no favour once he has turned an offer down, with another club bidding or when he won't take less.
	if not contested(p, str(gs.my_club)) and int((p.get("talks", {}) as Dictionary).get("failed", 0)) == 0 \
			and Contracts.lowest(p, int(want["years"])) < Contracts.asking_salary(p):
		moves.append(["You pay the full asking price in your first offer", size(mid, "full")])
	moves.append(["You insult %s with a low offer" % name, size(mid, "low")])
	moves.append(["These contract talks break down", size(mid, "broke")])
	return {"who": "%s is %s manager." % [manager, CopyRules.possessive(name)],
			"style": str(ALL[mid]["style"]).replace("{age}", str(KID_AGE)).replace("{games}", str(KID_GAMES)) \
					.replace("{points}", str(absi(size(mid, str((ALL[mid] as Dictionary).get("twice", "kids")))))),
			"past": past + ".", "side": side, "opinion": opinion(gs.relations, mid, Departures.YOU, int(gs.season_year)),
			"opinion_line": "%s opinion of you" % CopyRules.possessive(manager),
			"moves_title": "How these talks can change %s opinion of you" % CopyRules.possessive(manager), "moves": moves}


## Added to a trade request that names us because of his manager.
## `called`: how the line names him, his full name unless told otherwise.
static func put_line(p: Dictionary, called := "") -> String:
	return " %s would join our club, because his manager, %s, has a high opinion of you." % [
			called if called != "" else GameDB.player_display_name(p), ALL[of(p)]["name"]] if of(p) != "" else ""


## The news when his manager keeps us off a list we would have been on.
static func cut_line(gs, p: Dictionary, club_name: String) -> String:
	var who := GameDB.player_display_name(p)
	return "%s (%s) has asked for a trade. %s" % [who, club_name, cut_why(gs, p, who)]


## Why he won't come to us, as its own sentence, naming him as `called`.
static func cut_why(gs, p: Dictionary, called: String) -> String:
	var past := brings_up(gs, p)
	return "%s won't join our club, because his manager, %s, has a low opinion of you.%s" % [
			called, str(ALL[of(p)]["name"]), " " + past + "." if past != "" else ""]


# ---------------------------------------------------------------------------
# Undo (RecruitUndo): what the managers remembered before a signing
# ---------------------------------------------------------------------------

## A copy of everything the managers remember.
static func kept(rel: Dictionary) -> Dictionary:
	var out := {}
	for k in rel:
		if str(k).begins_with(KEY_PREFIX):
			out[k] = (rel[k] as Dictionary).duplicate(true)
	return out


## Puts it back as `kept` had it.
static func put_back(rel: Dictionary, was: Dictionary) -> void:
	for k in rel.keys():
		if str(k).begins_with(KEY_PREFIX):
			rel.erase(k)
	rel.merge(was.duplicate(true))
