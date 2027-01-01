class_name Raids
extends RefCounted
## Going after a club's players when they have given up on their coach (director,
## 2026-12-31: "Build it both ways", on a draft he read; the numbers are the agent's).
##
## The spark is a group of unhappy players that gives up on its coach, or that he
## breaks up (Factions.gd, every club by the same rules, in the papers since then):
## the senior players, or men who no longer take his word, whoever they are. (It once
## took four of the club's best 18. Since good years with a coach last, GoodYears.gd, men
## picked every week mostly like him, and that rule left 16 of 24 test off-seasons with
## nobody to raid, against 1 without it; director, 2027-01-01: "Drop the rule".)
## Its leader asks for a trade, as before. When trades open, one more of that group
## can be got at:
##   you      at one rival, once an off-season. Ring him on the quiet, and he asks to
##            come to you alone, but his club won't trade with you again that
##            off-season. Or go through his club: no hard feelings, but he names two
##            other clubs as well, and yours has to be the best offer.
##   a rival  at your club, once an off-season, when a group gives up on you. A club
##            you rang behind goes first; otherwise the one that wants him most.
##   a rival  at another rival, once an off-season, by the same rules: the two won't
##            trade with each other again that off-season, and the club rung behind
##            goes first when its turn comes. While you have someone to ring they wait
##            until trades close, and none of those men is traded before then (director,
##            2027-01-01: "Let me ring first").
## His club gets its one try to keep him either way (TradeRequests.stay_chance: his
## opinion of his coach). From there he is a player who has asked out, at the price
## that has always been (TradePrice, TradeRequests.KEEP): a raid makes nobody cheaper. A club
## rung behind also likes the coach who did it less, you or a rival, and asks him for more
## from then on, for that man too (ClubTies.rang; director, 2027-01-01: "Yes").
##
## State, saved with the career: gs.raids =
##   {"groups": {club: {"y", "k", "leader", "ids", "you"}},   who gave up on whom
##    "yours": {"y", "by", "club", "id", "how", "stays", "bid"},   your raid this off-season
##    "theirs": {"y", "by", "club", "id", "back"},             the rival's raid on you
##    "past": [{"y", "by", "club", "id", "name", "got"}]}      who you rang on the quiet,
##            and with "rival": true, who a rival ("by") rang
##    "held": {"y", "ids"}}                                    the men rivals leave to you until trades close
## "by" is otherwise the club you coached. A save without it has none.

## The ways to go about it.
const WAYS := ["quiet", "front"]
## Other clubs he names when you go through his club.
const OTHERS := 2
## How many of the clubs he is worth most to put an offer together, to find those two.
const ASKED := 8
## How many of your quiet calls the clubs remember.
const PAST_KEPT := 12
## and how many of the calls between rivals.
const RIVALS_KEPT := 40


# ---------------------------------------------------------------------------
# The group
# ---------------------------------------------------------------------------

## A group has given up on its coach, or he broke it up (GameState.faction_answer).
## A second in one season at a club takes the first one's place.
static func note(gs, club: String, f: Dictionary) -> void:
	if not turned(f):
		return
	var all: Dictionary = gs.raids.get("groups", {})
	var ids: Array = (f.get("members", []) as Array).duplicate()
	all[club] = {"y": int(gs.season_year), "k": str(f.get("k", "")), "leader": str(f.get("leader", "")),
			"ids": ids, "you": club == str(gs.my_club)}
	gs.raids["groups"] = all


## A TV show had `ids` of `club` unhappy with a teammate or with their coach (Documentary.air): they can
## be got at as a turned group can. Nobody leads them, so `k` "show" has no leader.
static func seen_on_tv(gs, club: String, ids: Array, you: bool) -> void:
	var all: Dictionary = gs.raids.get("groups", {})
	all[club] = {"y": int(gs.season_year), "k": "show", "leader": "", "ids": ids.duplicate(), "you": you}
	gs.raids["groups"] = all


## Has this group turned on the coach himself? Men who only want a game haven't.
static func turned(f: Dictionary) -> bool:
	return Factions.TURNED.has(str(f.get("k", "")))


## The group that gave up on its coach at `club` this season, or {}.
static func group(gs, club: String) -> Dictionary:
	var g: Dictionary = (gs.raids.get("groups", {}) as Dictionary).get(club, {})
	return g if int(g.get("y", 0)) == int(gs.season_year) else {}


## A player who asked to go has been talked into staying (GameState._ask_to_stay): nobody
## rings him again this off-season.
static func talked_round(gs, id: String) -> void:
	gs.raids["talked"] = {"y": int(gs.season_year), "ids": _talked(gs) + [id]}


static func _talked(gs) -> Array:
	var t: Dictionary = gs.raids.get("talked", {})
	return t.get("ids", []) if int(t.get("y", 0)) == int(gs.season_year) else []


## Those of the group who can be got at: still there, under contract past this
## season, off their first deal (row 225), and not already asking to go or waiting
## on your answer about a teammate (Feuds). Never the leader, whom every club knows
## about. Best first.
static func men(gs, club: String) -> Array:
	var g := group(gs, club)
	if g.is_empty() or gs.season == null or not gs.season.lists.has(club):
		return []
	var moved: Dictionary = gs._traded_this_year()
	for e in between(gs):  # a man a rival rang and his club talked round has made up his mind
		moved[str(e["id"])] = true
	for id in _talked(gs):  # and so has anyone else who asked to go and was talked round
		moved[str(id)] = true
	var out: Array = (gs.season.lists[club] as Array).filter(func(p):
		var id := str(p["id"])
		return (g["ids"] as Array).has(id) and id != str(g["leader"]) and int(p.get("contract_years", 1)) > 1 \
				and not bool(p.get("resigned", false)) and not TradeRequests.first_contract(p, int(gs.season_year)) \
				and not gs.retiring_now(p) and not gs.trade_requests.has(id) and not moved.has(id) \
				and not (club == str(gs.my_club) and Feuds.held(gs, id)))
	out.sort_custom(func(a, b):
		if int(Rating.ovr(a)) != int(Rating.ovr(b)):
			return int(Rating.ovr(a)) > int(Rating.ovr(b))
		return str(a["id"]) < str(b["id"]))
	return out


# ---------------------------------------------------------------------------
# You raid a rival
# ---------------------------------------------------------------------------

## Your raid this off-season, or {}.
static func yours(gs) -> Dictionary:
	var r: Dictionary = gs.raids.get("yours", {})
	return r if int(r.get("y", 0)) == int(gs.season_year) and str(r.get("by", "")) == str(gs.my_club) else {}


## The clubs whose players you can go after now, in the ladder's own order of
## clubs: [] once you have rung one, and outside the trade period. Not the club
## you left: that group gave up on you.
static func open(gs) -> Array:
	if not gs.offseason_open() or gs.is_sacked() or not yours(gs).is_empty():
		return []
	return gs.season.lists.keys().filter(func(c): return str(c) != str(gs.my_club) \
			and not bool(group(gs, str(c)).get("you", true)) and not gettable(gs, str(c)).is_empty())


## men(), less any your challenge (Youth only, Rebuild) keeps you from bringing in.
static func gettable(gs, club: String) -> Array:
	return men(gs, club).filter(func(p): return Challenge.block_reason(gs, p) == "")


## The chance (percent) his club talks him round.
static func stay_chance(gs, p: Dictionary) -> int:
	return TradeRequests.stay_chance("unsettled", Factions.opinion_of(gs, p, false))


## What your list manager says as trades open.
static func pitch(gs, club: String) -> String:
	var g := group(gs, club)
	var leader: Dictionary = gs._find_player(str(g["leader"]))
	var first := ""
	if not leader.is_empty():
		var who := GameDB.player_display_name(leader)
		if gs.trade_requests.has(str(g["leader"])):
			first = " %s has asked for a trade, so every club is already after him." % who
		elif not (gs.season.lists[club] as Array).has(leader):
			first = " %s has already left the club." % who
	var names := PackedStringArray(gettable(gs, club).map(func(p): return GameDB.player_display_name(p)))
	var ask := "Do you want to go after %s?" % names[0] if names.size() == 1 else "Which of these players do you want to go after?"
	return "%s%s No other club has rung %s yet. %s" % [Documentary.learned(gs, club) if str(g["k"]) == "show" \
			else Factions.turned_words(GameDB.club_name(club), str(g["k"])) + ".", first, _or_list(names), ask]


## "A", "A or B", "A, B or C".
static func _or_list(names: PackedStringArray) -> String:
	if names.size() < 2:
		return ", ".join(names)
	return "%s or %s" % [", ".join(names.slice(0, -1)), names[-1]]


## What one of a raid's men wants, on his card: where he has asked to go.
static func wants_line(gs, p: Dictionary) -> String:
	var to: Array = (gs.trade_requests[str(p["id"])] as Dictionary)["to"]
	var mate := Documentary.over(gs, str(p["id"]))
	return "%s wants to be traded to %s, because %s." % [GameDB.player_display_name(p),
			_or_list(PackedStringArray(to.map(func(c): return GameDB.club_name(str(c))))),
			"he has fallen out with his coach" if mate == "" else "he can't stand his teammate %s" % mate]


## The deal his club will still do after a quiet call.
static func only_him_line(gs) -> String:
	var r := yours(gs)
	return AiReasons.line("trade_shut_but_him", {"club": GameDB.club_name(str(r["club"])), "player": _past_name(gs, str(r["id"]))})


## You go after him, `how` one of WAYS. His club has its one try to keep him; if he
## still wants out he names his clubs. {"ok", "stays", "reason"}.
static func go(gs, club: String, id: String, how: String) -> Dictionary:
	var p := {}
	for q in (gettable(gs, club) if open(gs).has(club) else []):
		if str(q["id"]) == id:
			p = q
	if p.is_empty() or not WAYS.has(how):
		return {"ok": false, "stays": false, "reason": "You can't go after that player any more."}
	var me := str(gs.my_club)
	var who := GameDB.player_display_name(p)
	var them := GameDB.club_name(club)
	var r := {"y": int(gs.season_year), "by": me, "club": club, "id": id, "how": how, "stays": false}
	gs.raids["yours"] = r
	var others := _others(gs, club, p) if how == "front" else {"to": [], "bid": {}}
	gs.trade_requests[id] = {"why": "unsettled", "to": [me] + others["to"], "club": club, "raid": how, "over": Documentary.over(gs, id)}
	gs._captain_asked(club, id)
	if how == "quiet":
		_remember(gs, r, who)
		_offers_off(gs, club, id)
		ClubTies.rang(gs, club, me, who)
		PhoneTexts.caught(gs, club, p)
	r["stays"] = gs._ask_to_stay(id)
	gs.mark_dirty()
	if bool(r["stays"]):
		var made := "He made up with his coach" if Documentary.over(gs, id) == "" else "His coach talked him out of leaving"
		if how == "quiet":
			return {"ok": true, "stays": true, "reason": "%s is staying at %s. %s, and he told %s about our phone call. %s are angry with us, and won't trade with us again this off-season." % [who, them, made, them, them]}
		return {"ok": true, "stays": true, "reason": "%s is staying at %s. %s. %s aren't angry with us, and will still trade us other players." % [who, them, made, them]}
	if how == "quiet":
		return {"ok": true, "stays": false, "reason": "%s wants to leave %s, and he has only asked to come to us. %s are angry with us, and won't trade us any other player this off-season." % [who, them, them]}
	var bid: Dictionary = others["bid"]
	if not bid.is_empty():
		r["bid"] = {"club": str(bid["buyer"]), "ids": (bid["pkg"] as Array).map(func(a): return str(a["id"])), "gain": float(bid["gain"])}
	return {"ok": true, "stays": false, "reason": "%s wants to leave %s. %s" % [who, them, bid_line(gs)]}


## The two other clubs he names when his own club handles it: the ones who would put up
## the best offers for him, then those whose side he would walk into, or two his id
## picks. {"to": [codes], "bid": the best of those offers (GameState._best_request_bid), or {}}.
static func _others(gs, club: String, p: Dictionary) -> Dictionary:
	var id := str(p["id"])
	var fits := []
	var rest := []
	for c in gs.season.lists:
		var code := str(c)
		if code == club or code == str(gs.my_club):
			continue
		rest.append(code)
		var f := TradeValue.fit(p, TradeValue.selection_bars(gs.season.lists[code]))
		if f >= 1.0:
			fits.append([code, f])
	fits.sort_custom(func(a, b):
		if float(a[1]) != float(b[1]):
			return float(a[1]) > float(b[1])
		return str(a[0]) < str(b[0]))
	# He has to be asking out for his club to weigh an offer as it will then.
	var was: Dictionary = gs.trade_requests.get(id, {})
	var bids := []
	gs._freeze_league(true)
	var worth := {}
	for code in rest:
		worth[code] = float(gs._worth_to(code, p, {}))
	var keen := rest.filter(func(c): return float(worth[c]) > 0.0)
	keen.sort_custom(func(a, b): return float(worth[a]) > float(worth[b]) if float(worth[a]) != float(worth[b]) else str(a) < str(b))
	for code in keen.slice(0, ASKED):
		gs.trade_requests[id] = {"why": "unsettled", "to": [code], "club": club}
		var bid: Dictionary = gs._best_request_bid(id, {}, true)
		if not bid.is_empty():
			bids.append(bid)
	gs._freeze_league(false)
	if was.is_empty():
		gs.trade_requests.erase(id)
	else:
		gs.trade_requests[id] = was
	bids.sort_custom(func(a, b):
		if float(a["gain"]) != float(b["gain"]):
			return float(a["gain"]) > float(b["gain"])
		return str(a["buyer"]) < str(b["buyer"]))
	var to := bids.map(func(b): return str(b["buyer"])).slice(0, OTHERS)
	for code in TradeRequests.unsettled(p, fits.map(func(k): return k[0]), rest, int(gs.season_year)).get("to", []):
		if to.size() < OTHERS and not to.has(code):
			to.append(code)
	return {"to": to, "bid": {} if bids.is_empty() else bids[0]}


## The best offer from the other clubs he named, while everything in it is still theirs.
static func rival_bid(gs) -> Dictionary:
	var r := yours(gs)
	var b: Dictionary = r.get("bid", {})
	if b.is_empty() or not gs.trade_requests.has(str(r["id"])) or str(gs._trade_assets(b["ids"], str(b["club"]))["error"]) != "":
		return {}
	return b


## What you have to beat, in words, or that nobody else is in it.
static func bid_line(gs) -> String:
	var r := yours(gs)
	var b := rival_bid(gs)
	var them := GameDB.club_name(str(r["club"]))
	var who := GameDB.player_display_name(gs._find_player(str(r["id"])))
	if b.is_empty():
		return "No other club has made %s an offer for %s yet." % [them, who]
	var other := GameDB.club_name(str(b["club"]))
	return "%s have offered %s to %s for %s. If we don't make %s a better offer, %s will go to %s when trades close." % [other,
			ClubMoves._and_list(PackedStringArray((b["ids"] as Array).map(func(i): return gs._ask_name(str(i), "their")))),
			them, who, them, who, other]


## Won't `club` trade with you this off-season, because you rang one of its players on the quiet?
static func shut(gs, club: String) -> bool:
	var r := yours(gs)
	return OffseasonCards.shut(gs, club) or (not r.is_empty() and str(r["how"]) == "quiet" and str(r["club"]) == club)


## Why `club` won't make this deal with you, or "": `gives` are the ids it would give
## up. The man you rang is still for sale, on his own.
static func refusal(gs, club: String, gives: Array) -> String:
	if not shut(gs, club):
		return ""
	if OffseasonCards.shut(gs, club):
		return OffseasonCards.refusal(gs, club)
	var id := str(yours(gs)["id"])
	var asking: bool = gs.trade_requests.has(id)
	if gives.size() == 1 and str(gives[0]) == id and asking:
		return ""
	return AiReasons.line("trade_shut_but_him" if asking else "trade_shut", {"club": GameDB.club_name(club), "player": str(_past_name(gs, id))})


## `club` would take `verdict` (Contracts.evaluate_trade), but is another club's offer for
## the same man better for it? Why, or "".
static func outbid(gs, club: String, gives: Array, verdict: Dictionary) -> String:
	var r := yours(gs)
	if r.is_empty() or str(r["club"]) != club or not gives.has(str(r["id"])) or not verdict.has("in"):
		return ""
	var b := rival_bid(gs)
	if b.is_empty() or float(verdict["in"]) - float(verdict["out"]) >= float(b["gain"]):
		return ""
	return AiReasons.line("trade_outbid", {"club": GameDB.club_name(club), "other": GameDB.club_name(str(b["club"])),
			"player": GameDB.player_display_name(gs._find_player(str(r["id"])))})


## The offers `club` had with you are off, all but one for `id`.
static func _offers_off(gs, club: String, id: String) -> void:
	for o in gs.trade_offers:
		if str(o["status"]) == "open" and str(o["club"]) == club and (o["give"] as Array) != [id]:
			o["status"] = "withdrawn"


## Trades close: the man you went after through his club goes to the best of the
## others, if you never made a deal for him. Then the rivals who waited for you ring.
static func close(gs) -> void:
	var waited := not _held(gs).is_empty()
	gs.raids.erase("held")
	_settle_yours(gs)
	if not waited:
		return
	rivals(gs)
	gs._freeze_league(true)
	for e in between(gs):
		var id := str(e["id"])
		if gs._ask_to_stay(id):
			continue
		var best: Dictionary = gs._best_request_bid(id, {}, true)
		if not best.is_empty():
			gs._log_ai_trade(str(best["buyer"]), str(e["club"]), best["target"], best["pkg"], "unsettled")
	gs._freeze_league(false)
	tell(gs)


static func _settle_yours(gs) -> void:
	var r := yours(gs)
	var b := rival_bid(gs)
	if b.is_empty():
		return
	var man: Dictionary = gs._find_player(str(r["id"]))
	var pkg: Array = gs._trade_assets(b["ids"], str(b["club"]))["assets"]
	if not not_talking(gs, str(b["club"]), str(r["club"]), [man], [man] + pkg) and bool(gs._club_verdict(str(r["club"]), str(b["club"]), [man], pkg, Contracts.TRADE_MARGIN, {})["ok"]):
		gs._log_ai_trade(str(b["club"]), str(r["club"]), man, pkg, "unsettled")


# ---------------------------------------------------------------------------
# What they remember
# ---------------------------------------------------------------------------

static func _past(gs) -> Array:
	if not (gs.raids.get("past") is Array):
		gs.raids["past"] = []
	return gs.raids["past"]


static func _remember(gs, r: Dictionary, name: String) -> void:
	var past := _past(gs)
	var e := {"y": int(r["y"]), "by": str(r["by"]), "club": str(r["club"]), "id": str(r["id"]), "name": name, "got": false}
	var rival := bool(r.get("rival", false))
	if rival:
		e["rival"] = true
	past.append(e)
	# Yours and the rivals' are counted apart: a busy league never crowds yours out.
	var kept := past.filter(func(x): return bool(x.get("rival", false)) == rival)
	if kept.size() > (RIVALS_KEPT if rival else PAST_KEPT):
		past.erase(kept[0])


static func _past_name(gs, id: String) -> String:
	for e in _past(gs):
		if str(e["id"]) == id:
			return str(e["name"])
	return ""


## You made a trade that brought `ids` in: a man you rang on the quiet is yours.
static func got(gs, ids: Array) -> void:
	for e in _past(gs):
		if int(e["y"]) == int(gs.season_year) and ids.has(str(e["id"])) and not bool(e.get("rival", false)):
			e["got"] = true


## Did `by` ring one of `men`, players of `club`, behind its back this off-season?
static func rung_behind(gs, by: String, club: String, men: Array) -> bool:
	return _past(gs).any(func(e): return int(e["y"]) == int(gs.season_year) and str(e["by"]) == by and str(e["club"]) == club \
			and men.any(func(p): return str(p["id"]) == str(e["id"])))


## Your last quiet call to a player at `club`, or {}.
static func last_call(gs, club: String) -> Dictionary:
	var past := _past(gs)
	for i in range(past.size() - 1, -1, -1):
		if str(past[i]["club"]) == club and str(past[i]["by"]) != club and not bool(past[i].get("rival", false)):
			return past[i]
	return {}


# ---------------------------------------------------------------------------
# A rival raids you
# ---------------------------------------------------------------------------

## The rival's raid on you this off-season, or {}.
static func theirs(gs) -> Dictionary:
	var r: Dictionary = gs.raids.get("theirs", {})
	return r if int(r.get("y", 0)) == int(gs.season_year) and str(r.get("by", "")) == str(gs.my_club) else {}


## A group gave up on you: one club rings one of them before its offers go in
## (GameState.open_offseason).
static func on_you(gs) -> void:
	var me := str(gs.my_club)
	if me == "" or gs.season == null or not bool(group(gs, me).get("you", false)) or not theirs(gs).is_empty():
		return
	var hits := _rung(gs, [me])
	if hits.is_empty():
		return
	var hit: Dictionary = hits[0]
	var id := str(hit["p"]["id"])
	gs.raids["theirs"] = {"y": int(gs.season_year), "by": me, "club": str(hit["club"]), "id": id, "back": int(hit["back"]) > 0}
	gs.trade_requests[id] = {"why": "unsettled", "to": [str(hit["club"])], "club": me, "raid": "quiet", "over": Documentary.over(gs, id)}
	gs._captain_asked(me, id)
	gs.add_news("trade", on_you_line(gs, hit["p"]))


## Who rings whom when the groups at `sold` have given up on their coach, one man from
## each: [{"club" (that rings), "from", "p", "worth", "back" (the year it was rung behind
## itself, or 0)}]. A club `from` once rang behind goes first, the latest first; then the
## one that wants its man most. A club rings once an off-season, and only with an offer
## it would stand by. Never yours: you do your own ringing (go).
static func _rung(gs, sold: Array) -> Array:
	var me := str(gs.my_club)
	var wants := []
	gs._freeze_league(true)
	for s in sold:
		var from := str(s)
		for p in men(gs, from):
			if from == me and gs.untouchable.has(str(p["id"])):
				continue
			for c in gs.season.lists:
				var code := str(c)
				if code == from or code == me or YearEvents.trade_banned(gs, code):
					continue
				var worth := float(gs._worth_to(code, p, {}, true))
				if worth > 0.0:
					var call := last_call(gs, code) if from == me else _rival_call(gs, code, from)
					wants.append({"club": code, "from": from, "p": p, "worth": worth, "back": int(call.get("y", 0))})
	wants.sort_custom(func(a, b):
		if int(a["back"]) != int(b["back"]):
			return int(a["back"]) > int(b["back"])
		if float(a["worth"]) != float(b["worth"]):
			return float(a["worth"]) > float(b["worth"])
		return str(a["club"]) + str(a["p"]["id"]) < str(b["club"]) + str(b["p"]["id"]))
	var rang := {str(theirs(gs).get("club", "")): true}
	var done := {}
	var out := []
	for w in wants:
		if out.size() == sold.size():
			break
		if rang.has(w["club"]) or done.has(w["from"]) or gs._bid(str(w["club"]), w["p"], float(w["worth"]), 1.0, {}, str(w["from"])).is_empty():
			continue
		rang[w["club"]] = true
		done[w["from"]] = true
		out.append(w)
	gs._freeze_league(false)
	return out


## The raid on you in words: who rang him, and what they haven't forgotten.
static func on_you_line(gs, p: Dictionary) -> String:
	var r := theirs(gs)
	var them := GameDB.club_name(str(r["club"]))
	var said := "%s rang %s, and now he has asked to be traded to %s." % [them, GameDB.player_display_name(p), them]
	var call := last_call(gs, str(r["club"])) if bool(r["back"]) else {}
	if not call.is_empty():
		said += " %s are still angry that %s in %d." % [them, "you pinched %s from them" % str(call["name"]) if bool(call["got"]) \
				else "you rang %s without telling %s" % [str(call["name"]), them], int(call["y"])]
	return said


# ---------------------------------------------------------------------------
# Rivals raid each other
# ---------------------------------------------------------------------------

## The rivals' raids on each other this off-season: [{"y", "by" (that rang), "club" (his),
## "id", "name", "got", "rival": true}], as they are remembered.
static func between(gs) -> Array:
	return _past(gs).filter(func(e): return bool(e.get("rival", false)) and int(e["y"]) == int(gs.season_year))


## Trades open. A rival may ring one of yours; the rivals ring each other's now only when
## there is nobody for you to go after first.
static func trades_open(gs) -> void:
	on_you(gs)
	var clubs := open(gs) if gs.season.lists.has(str(gs.my_club)) else []
	if clubs.is_empty():
		rivals(gs)
		return
	var ids := []
	for c in clubs:
		ids.append_array(men(gs, str(c)).map(func(p): return str(p["id"])))
	gs.raids["held"] = {"y": int(gs.season_year), "ids": ids}


## The men the rivals leave alone until trades close, or {}.
static func _held(gs) -> Dictionary:
	var h: Dictionary = gs.raids.get("held", {})
	return h if int(h.get("y", 0)) == int(gs.season_year) else {}


## Every rival whose group gave up on its coach has one man rung by another rival, by the
## rules a rival raids you by (director, 2026-12-31: "Yes obviously"). He asks to go there
## alone; the rivals' trades (GameState._requested_trades) settle it like any request.
static func rivals(gs) -> void:
	if gs.season == null or not between(gs).is_empty():
		return
	var sold := []
	for c in gs.season.lists:
		if str(c) != str(gs.my_club) and not group(gs, str(c)).is_empty():
			sold.append(str(c))
	for hit in _rung(gs, sold):
		var id := str(hit["p"]["id"])
		var from := str(hit["from"])
		gs.trade_requests[id] = {"why": "unsettled", "to": [str(hit["club"])], "club": from, "raid": "quiet", "over": Documentary.over(gs, id)}
		gs._captain_asked(from, id)
		_remember(gs, {"y": int(gs.season_year), "by": str(hit["club"]), "club": from, "id": id, "rival": true},
				GameDB.player_display_name(hit["p"]))
		ClubTies.rang(gs, from, str(hit["club"]), GameDB.player_display_name(hit["p"]))


## The last time `from` rang a player at `club`, a rival's, behind its back, or {}.
static func _rival_call(gs, club: String, from: String) -> Dictionary:
	var past := _past(gs)
	for i in range(past.size() - 1, -1, -1):
		var e: Dictionary = past[i]
		if bool(e.get("rival", false)) and str(e["club"]) == club and str(e["by"]) == from and int(e["y"]) < int(gs.season_year):
			return e
	return {}


## Does a raid stand in the way of rivals `a` and `b` trading `moving`, everyone and every
## pick in the deal? Once one rang the other's player they deal for him alone, while he is
## still asking to go. A man talked into staying stays, whoever wants him, and a man
## you could still ring waits for you.
static func not_talking(gs, a: String, b: String, got: Array, moving: Array) -> bool:
	if [a, b].has(str(gs.my_club)):  # yours answers to refusal() instead
		return false
	var held: Array = _held(gs).get("ids", [])
	if moving.any(func(x): return held.has(str(x["id"])) and not gs.trade_requests.has(str(x["id"]))):
		return true
	for e in between(gs):
		var id := str(e["id"])
		if not bool(e["got"]) and not gs.trade_requests.has(id) and moving.any(func(x): return str(x["id"]) == id):
			return true
		if [a, b].has(str(e["by"])) and [a, b].has(str(e["club"])):
			if got.size() != 1 or str(got[0]["id"]) != id:
				return true
	return false


## `buyer` traded for `id`, a rival's: if it had rung him, it got him.
static func went(gs, id: String, buyer: String) -> void:
	for e in between(gs):
		if str(e["id"]) == id and str(e["by"]) == buyer:
			e["got"] = true


## The rivals have dealt: how each raid turned out, in the news.
static func tell(gs) -> void:
	for done in [false, true]:  # the newest leads the page: a man who has moved
		for e in between(gs):
			if bool(e["got"]) == done:
				gs.add_news("trade", between_line(gs, e))


## One raid between rivals in words: who rang him, what came of it, and what was behind it.
static func between_line(gs, e: Dictionary) -> String:
	var by := GameDB.club_name(str(e["by"]))
	var from := GameDB.club_name(str(e["club"]))
	var who := str(e["name"])
	var said := "%s rang %s without telling %s, " % [by, who, from]
	if bool(e["got"]):
		said += "and %s traded %s to %s." % [from, who, by]
	elif gs.trade_requests.has(str(e["id"])) and gs.fa_closed_year == gs.season_year:
		said += "but %s and %s couldn't agree on a trade." % [by, from]
	elif gs.trade_requests.has(str(e["id"])):
		said += "and %s has asked to be traded to %s." % [who, by]
	else:
		said += "but %s talked %s into staying." % [from, who]
	var call := _rival_call(gs, str(e["by"]), str(e["club"]))
	if not call.is_empty():
		said += " %s are still angry that %s %s in %d." % [by, from, "pinched %s from them" % str(call["name"]) if bool(call["got"]) \
				else "rang %s without telling %s" % [str(call["name"]), by], int(call["y"])]
	return said
