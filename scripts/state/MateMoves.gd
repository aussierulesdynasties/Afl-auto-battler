class_name MateMoves
extends RefCounted
## Brothers and best mates move clubs together (director, 2026-12-31: "Build it", on the draft in
## docs/DIRECTOR_BIBLE.md 54h). Only brothers (twins too) and one best mate each (a close mate at
## full strength, Bonds). Every club by the same rule. Three things:
##   he follows     a contracted player asks for a trade to the one club where his brother plays, or
##                  where his best mate went the off-season before (ask_all). It is a trade request
##                  like any other, but he costs his full price: he isn't unhappy, so his club has no
##                  reason to let him go for less (price_kept, TradeRequests.kept).
##   he won't go    one of a club's best 23 isn't traded without his brother, and one time in three
##                  without his best mate (held_by). A deal that takes both is fine, and so is one for a
##                  man who has asked to leave.
##   out of contract the club his brother or best mate is at is worth more to him in free agency (pull,
##                  Contracts.offer_score), his own club too.
## Nothing here is saved: ties are GameState.bonds, who left for where is Departures, and each man's
## roll is fixed for the season in a career (_roll), so a reload never changes his answer.
## The odds and sizes are the agent's, the director's to change.

## The family words that count.
const BROTHERS := ["brother", "twin brother"]
## The chance, each season, that a man asks to join his brother at another club.
const BROTHER_ASKS := 0.15
## The chance that a man asks to follow his best mate the season after they were split.
const MATE_ASKS := 0.6
## The chance, each season, that a man won't be traded away from his best mate.
const MATE_HOLDS := 1.0 / 3.0
## What playing with him is worth in a free agent's score (Contracts.POINT_DOLLARS a point: about
## $120k a season for a brother, $60k for a best mate).
const PULL := {"brother": 1.0, "mate": 0.5}
## The least he must fit the side he asks to join (TradeValue.fit): a spot in its best 23, so it is a
## club that would play him.
const GETS_A_GAME := 0.6
## Packages the two clubs go through for a man who has asked for this, dearest first (GameState._negotiate).
const TRIES := 80


# ---------------------------------------------------------------------------
# Who counts
# ---------------------------------------------------------------------------

## The ids of his brothers in the game, by id.
static func brothers(bonds: Dictionary, id: String) -> Array:
	var out := []
	var ties := Bonds.of(bonds, id)
	for o in ties:
		if str(ties[o]["k"]) == "family" and BROTHERS.has(str((ties[o] as Dictionary).get("rel", ""))):
			out.append(str(o))
	out.sort()
	return out


## His best mate: the close mate he has had longest at full strength, "" when he has none. A mate at
## another club still counts while the tie lasts (Bonds "was").
static func best_mate(bonds: Dictionary, id: String) -> String:
	var ties := Bonds.of(bonds, id)
	var best := ""
	for o in ties:
		var e: Dictionary = ties[o]
		if str(e["k"]) != "mate" or maxi(int(e["s"]), int(e.get("was", 0))) < Bonds.STRENGTH_MAX:
			continue
		if best == "" or int(e.get("y", 0)) < int(ties[best].get("y", 0)) \
				or (int(e.get("y", 0)) == int(ties[best].get("y", 0)) and str(o) < best):
			best = str(o)
	return best


## Why he is tied to him: "brother", "mate" (his best mate) or "".
static func tie(bonds: Dictionary, id: String, other: String) -> String:
	if brothers(bonds, id).has(other):
		return "brother"
	return "mate" if other != "" and best_mate(bonds, id) == other else ""


## What he calls him: "brother", "twin" or "best mate".
static func word(bonds: Dictionary, id: String, other: String) -> String:
	if tie(bonds, id, other) == "mate":
		return "best mate"
	return "twin" if str((Bonds.of(bonds, id).get(other, {}) as Dictionary).get("rel", "")) == "twin brother" else "brother"


## His roll for the season in this career, in [0, 1): the same however often it is asked.
static func _roll(gs, id: String, why: String) -> float:
	return TradeRequests.roll(int(gs.season_year), id, "%s in %d" % [why, int(gs.career_seed)])


## The other man's name beside his: a brother with his surname goes by his first name ("Nick").
static func beside(p: Dictionary, other: Dictionary) -> String:
	var a := GameDB.player_display_name(p).split(" ", false)
	var name := GameDB.player_display_name(other)
	var b := name.split(" ", false)
	return str(b[0]) if a.size() > 1 and b.size() > 1 and str(a[-1]) == str(b[-1]) else name


# ---------------------------------------------------------------------------
# He won't go without him
# ---------------------------------------------------------------------------

## Who on `list` each man there won't be traded without this season: {id: [ids]}. Only one of the
## club's best 23 digs in (TradeValue.side_of); a man retiring at the rollover holds nobody.
static func holds(gs, list: Array) -> Dictionary:
	var here := {}
	for p in list:
		if not gs.retiring_now(p):
			here[str(p["id"])] = true
	var side := TradeValue.side_of(list)
	var out := {}
	for q in (side["ground"] as Array) + (side["bench"] as Array):
		var id := str(q["id"])
		if Bonds.of(gs.bonds, id).is_empty():
			continue
		var with := brothers(gs.bonds, id).filter(func(o): return here.has(o))
		var mate := best_mate(gs.bonds, id)
		if here.has(mate) and _roll(gs, id, "stays with " + mate) < MATE_HOLDS:
			with.append(mate)
		if not with.is_empty():
			out[id] = with
	return out


## Why one of `assets`, all going from the same club, won't be split from a man they leave behind:
## "Josh Daicos won't leave Collingwood without Nick.", or "" when nobody minds.
static func wont_split(gs, assets: Array) -> String:
	var going := {}
	for a in assets:
		going[str(a["id"])] = true
	for a in assets:
		if Contracts.is_pick(a) or gs.trade_requests.has(str(a["id"])):
			continue
		for o in gs.mates_held(str(a.get("club", ""))).get(str(a["id"]), []):
			if not going.has(str(o)):
				return holds_line(gs, a, str(o))
	return ""


## "Josh Daicos won't leave Collingwood without Nick." / "... without his best mate, Sam Hart."
static func holds_line(gs, p: Dictionary, other: String) -> String:
	var q: Dictionary = gs._player_now(other)
	var name := beside(p, q)
	if tie(gs.bonds, str(p["id"]), other) == "mate":
		name = "his best mate, " + name
	elif name == GameDB.player_display_name(q):
		name = "his %s, %s" % [word(gs.bonds, str(p["id"]), other), name]
	return AiReasons.line("trade_wont_split", {"player": GameDB.player_display_name(p),
			"club": GameDB.club_name(str(p.get("club", ""))), "other": name})


## The same, short, for his row on the trade table: "Won't go without Nick", "" when he would.
static func holds_tag(gs, p: Dictionary) -> String:
	var id := str(p.get("id", ""))
	if gs.trade_requests.has(id):
		return ""
	var with: Array = gs.mates_held(str(p.get("club", ""))).get(id, [])
	if with.is_empty():
		return ""
	return "Won't go without %s" % beside(p, gs._player_now(str(with[0])))


## Whether a package a club would pay with splits nobody. `held` is that club's holds.
static func keeps_together(gs, pkg: Array, held: Dictionary) -> bool:
	for a in pkg:
		var id := str(a["id"])
		if held.has(id) and not gs.trade_requests.has(id) \
				and (held[id] as Array).any(func(o): return not pkg.any(func(b): return str(b["id"]) == str(o))):
			return false
	return true


# ---------------------------------------------------------------------------
# He follows
# ---------------------------------------------------------------------------

## The season is over and everyone else who wants out has asked: who asks to join his brother or best
## mate. Adds them to gs.trade_requests as {"why": "brother" or "mate", "to": [club], "club",
## "who": the other man, "left": how the mate left (Departures' words)}; the ids it added, in order.
## `bars` is club -> TradeValue.selection_bars, `codes` the clubs in order.
static func ask_all(gs, codes: Array, bars: Dictionary) -> Array:
	var men := {}
	for code in codes:
		for p in gs.season.lists.get(code, []):
			men[str(p["id"])] = p
	var out := []
	for code in codes:
		for p in gs.season.lists.get(code, []):
			var ask := _ask(gs, p, str(code), men, bars)
			if not ask.is_empty():
				gs.trade_requests[str(p["id"])] = ask
				out.append(str(p["id"]))
	return out


## The request of one man, {} for none.
static func _ask(gs, p: Dictionary, club: String, men: Dictionary, bars: Dictionary) -> Dictionary:
	var id := str(p["id"])
	var year := int(gs.season_year)
	var age := float(p.get("age", 25.0))
	if gs.trade_requests.has(id) or Bonds.of(gs.bonds, id).is_empty() or age < TradeRequests.MIN_AGE \
			or age > TradeRequests.MAX_AGE or int(p.get("contract_years", 1)) <= 1 \
			or gs.retiring_now(p) or TradeRequests.first_contract(p, year):
		return {}
	for o in brothers(gs.bonds, id):
		if _roll(gs, id, "brother " + str(o)) < BROTHER_ASKS and _would_have_him(gs, p, club, men.get(o, {}), bars):
			return {"club": club, "why": "brother", "to": [str(men[o]["club"])], "who": str(o)}
	var mate := best_mate(gs.bonds, id)
	if mate == "" or not _would_have_him(gs, p, club, men.get(mate, {}), bars):
		return {}
	# Split last off-season, and the other man was the one who went: only the man left behind follows.
	var left := Departures.last_from(gs.career_facts, mate, club)
	if left.is_empty() or int(left["y"]) != year - 1 or str(left["to"]) != str(men[mate]["club"]) \
			or _roll(gs, id, "mate " + mate) >= MATE_ASKS:
		return {}
	return {"club": club, "why": "mate", "to": [str(left["to"])], "who": mate, "left": _how(left)}


## Whether `other` is settled at another club that would give `p` a game: staying on there, and not
## asking to leave himself.
static func _would_have_him(gs, p: Dictionary, club: String, other: Dictionary, bars: Dictionary) -> bool:
	if other.is_empty() or gs.trade_requests.has(str(other["id"])) or gs.retiring_now(other) \
			or int(other.get("contract_years", 1)) <= 1:
		return false
	var there := str(other.get("club", ""))
	return there != club and bars.has(there) and TradeValue.fit(p, bars[there]) >= GETS_A_GAME


## How the mate left, for the line: "traded", "delisted" or "left" when it was his own call.
static func _how(left: Dictionary) -> String:
	if str(left["how"]) == "traded" and str(left["asked"]) == "":
		return "traded"
	return "delisted" if str(left["how"]) == "delisted" else "left"


## His request in a line. "Ben McKay (Essendon) has asked for a trade to Carlton, to play with his twin,
## Harry." Your own man following a mate you let go says so: "You traded Sam Hart last year. Now his
## best mate, Jack Lowe, wants to follow him to Fremantle."
static func request_line(gs, p: Dictionary, ask: Dictionary) -> String:
	var q: Dictionary = gs._player_now(str(ask["who"]))
	var who := GameDB.player_display_name(p)
	var to := GameDB.club_name(str(ask["to"][0]))
	var at := GameDB.club_name(str(ask["club"]))
	if str(ask["why"]) == "brother":
		return "%s (%s) has asked for a trade to %s, to play with his %s, %s." % [who, at, to,
				word(gs.bonds, str(p["id"]), str(ask["who"])), beside(p, q)]
	var mate := GameDB.player_display_name(q)
	if str(ask["club"]) == str(gs.my_club):
		var began: String = {"traded": "You traded %s last year.", "delisted": "You delisted %s last year."}.get(
				str(ask.get("left", "")), "%s left us last year.")
		return "%s Now his best mate, %s, wants to follow him to %s." % [began % mate, who, to]
	return "%s (%s) has asked for a trade to %s, to follow his best mate, %s." % [who, at, to, mate]


## Whether a request is one of these: he is not unhappy, so his club asks full price.
static func full_price(why: String) -> bool:
	return why == "brother" or why == "mate"


# ---------------------------------------------------------------------------
# Out of contract
# ---------------------------------------------------------------------------

## What `code` has for a free agent besides its offer: {"tie": points, "tie_kind": "brother", "twin" or
## "mate"} when his brother or best mate is there (a brother first, never both), {} otherwise.
static func pull(gs, p: Dictionary, code: String) -> Dictionary:
	var id := str(p.get("id", ""))
	if Bonds.of(gs.bonds, id).is_empty():
		return {}
	var here := {}
	for q in gs.season.lists.get(code, []):
		if not gs.retiring_now(q):
			here[str(q["id"])] = true
	for o in brothers(gs.bonds, id):
		if here.has(o):
			return {"tie": PULL["brother"], "tie_kind": word(gs.bonds, id, o)}
	var mate := best_mate(gs.bonds, id)
	return {"tie": PULL["mate"], "tie_kind": "mate"} if here.has(mate) else {}


## What he counts for playing with them, for the talks: [["His twin, Harry, at Carlton", dollars a season]].
static func pull_facts(gs, p: Dictionary) -> Array:
	var id := str(p.get("id", ""))
	var out := []
	var mate := best_mate(gs.bonds, id)
	for o in brothers(gs.bonds, id) + ([] if mate == "" else [mate]):
		var q: Dictionary = gs._player_now(str(o))
		var club := str(q.get("club", ""))
		if q.is_empty() or not gs.season.lists.has(club) or not (gs.season.lists[club] as Array).has(q) or gs.retiring_now(q):
			continue
		out.append(["Playing with his %s, %s, at %s" % [word(gs.bonds, id, str(o)), beside(p, q), GameDB.club_name(club)],
				Contracts.points_money(float(PULL[tie(gs.bonds, id, str(o))]))])
	return out
