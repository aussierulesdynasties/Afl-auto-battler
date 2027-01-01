class_name ClubTies
extends RefCounted
## What each club thinks of the coaches it deals with (TODO row 155, first part; director
## 2026-12-31, Director Bible 5.166c). His rules, the numbers are the agent's:
## - "If you do balanced trades they will like you. If you do trades that favor them they
##   will really like you and probably do a favorable trade for you on a later trade period
##   if you maintain the good relations."
## - "Clubs that hate you will try to extract overs, clubs that like you will accept balanced
##   trades, clubs with a very good relationship to yours can give good deals sometimes if
##   you're willing to do the same."
## - "Grudges die." The whole club holds one. It fades every year, and halves when the club
##   changes its senior coach or its list manager.
## - A club you walk out on to coach another: "They'll be mad.." More so at a rival's.
## - A club that finds out you rang its player, or his manager, behind its back likes you less, on
##   top of not trading with you again that off-season (director, 2027-01-01: "Yes").
##
## It is about the coach, so yours goes with you to a new club. Every club keeps one of every
## coach it trades with, a rival's coach by the same rules as you. Your own club keeps none:
## who you deal with there is your call.
##
## It never makes a deal the price list wouldn't (TradePrice, Bible 54a-54g, 4.55): a club that
## hates you asks for more than the list, but no club, however close, goes under it. A good deal
## only gives up some of what the club itself would put on top.
##
## State, saved with the career: gs.club_ties =
##   {"of": {club: {who: [mark, ...]}},     who is "you" or a rival senior coach's cid
##    "office": {club: [senior coach, list manager]}}   as they stood last off-season
## A mark: {"k": "fair" | "gift" | "left" | "rang" | "text", "y": year, "v": points, "club": the club he
## coached then, "got", "gave": [names] and "ids": [players] in a trade, "extra": points it came out ahead by (a gift),
## "back": the year it returned the favour, "to": the club he left for,
## "player": whom he rang about, "boss": true when it was that player's manager}. A save without it
## has every club neutral.

## Your key: a rival coach's is his cid.
const YOU := "you"
## Seasons a mark takes to fade to nothing, the same amount each year.
const FADE := 5
## A trade the club thought was fair, for a good player or more (SIZE); less for less.
const FAIR := 20.0
## One it came out well ahead in.
const GIFT := 45.0
## A coach who walked out on it for another club, and for a rival's.
const LEFT := -60.0
const LEFT_RIVAL := -90.0
## One who rang its player behind its back. The good will it had for him goes as well (rang): it is
## unhappy with him however well they got on, and a second time it can't stand him.
const RANG := -30.0
## A change of senior coach or list manager leaves this much of a grudge.
const NEW_FACES := 0.5
## From here a club likes a coach, and from here it is close to him. The same the other way:
## unhappy with him, and can't stand him.
const LIKE := 12.0
const CLOSE := 35.0
## What a club unhappy with you asks on top of its usual price, and one that can't stand you.
const SOUR_ASK := 0.10
const HATE_ASK := 0.20
## The club came out well ahead when it got this many times what it gave, as it weighs them,
## and by at least GIFT_LEAST price-list points (a late fourth-round pick), and it got the better
## of it to anyone's eye too (plain).
const GIFT_RATIO := 1.2
const GIFT_LEAST := 150.0
## A trade this big in price-list points counts in full: a good player (a 70 is 785). The
## smallest counts for SIZE_LEAST of one.
const SIZE := 800.0
const SIZE_LEAST := 0.25
## A favour returned: at most this share of what the club gives up, never more than you gave it, and
## only in a deal where it gives up more than it gets to anyone's eye (plain), by this much at most:
## no 22-year-old with a POT of 88 for an 83 of 35 (_is_favour).
const FAVOUR := 0.15
const FAVOUR_MOST := 1.25
## The chance a close club that owes you one is ready to return it, each off-season.
const FAVOUR_CHANCE := 0.7
## Refusals over what a deal is worth: the ones a grudge can be behind.
const OVER_VALUE := ["trade_price", "trade_franchise", "trade_pick_price", "trade_rebuild_future", "trade_no_game",
		"trade_value_close", "trade_value_gap"]


# ---------------------------------------------------------------------------
# Reading it
# ---------------------------------------------------------------------------

## Who a club deals with at `club`: you, or its senior coach's cid ("" with none).
static func who(gs, club: String) -> String:
	if club == str(gs.my_club):
		return YOU
	return str(ClubMoves._senior_coach(gs, club).get("cid", ""))


## `club`'s marks on `whom`, oldest first (the stored list: do not change it).
static func marks(gs, club: String, whom: String) -> Array:
	return ((gs.club_ties.get("of", {}) as Dictionary).get(club, {}) as Dictionary).get(whom, [])


## What a mark is worth this year.
static func worth(m: Dictionary, year: int) -> float:
	return float(m["v"]) * clampf(1.0 - float(year - int(m["y"])) / float(FADE), 0.0, 1.0)


## What `club` thinks of `whom`, -100 to 100, 0 for no view.
static func score(gs, club: String, whom: String) -> float:
	var s := 0.0
	for m in marks(gs, club, whom):
		s += worth(m, int(gs.season_year))
	return clampf(s, -100.0, 100.0)


## "hates", "sour", "", "likes" or "close": what `club` thinks of `whom`.
static func band(gs, club: String, whom: String) -> String:
	var s := score(gs, club, whom)
	if s >= CLOSE:
		return "close"
	if s >= LIKE:
		return "likes"
	if s <= -CLOSE:
		return "hates"
	return "sour" if s <= -LIKE else ""


## The favour `club` is ready to return to `whom` this off-season: the trade it came out well
## ahead in, in an earlier year, while they are still close. {} when it owes none, or not yet.
static func favour(gs, club: String, whom: String) -> Dictionary:
	if band(gs, club, whom) != "close":
		return {}
	var year := int(gs.season_year)
	for m in marks(gs, club, whom):
		if str(m["k"]) == "gift" and int(m["y"]) < year and not m.has("back"):
			var rng := RandomNumberGenerator.new()
			rng.seed = hash("favour|%d|%d|%s|%s" % [int(gs.career_seed), year, club, whom])
			return m if rng.randf() < FAVOUR_CHANCE else {}
	return {}


## How `club` deals with `other` now: {"ask": what it wants on top of its usual price (0 to 1),
## "fair": it takes an even trade, "favour": the favour it is ready to return, or {}}.
static func stance(gs, club: String, other: String) -> Dictionary:
	var out := {"ask": 0.0, "fair": false, "favour": {}}
	if club == str(gs.my_club) or not (gs.club_ties.get("of", {}) as Dictionary).has(club):
		return out
	var whom := who(gs, other)
	match band(gs, club, whom):
		"hates":
			out["ask"] = HATE_ASK
		"sour":
			out["ask"] = SOUR_ASK
		"likes":
			out["fair"] = true
		"close":
			out["fair"] = true
			out["favour"] = favour(gs, club, whom)
	return out


## The margin a club trades at, from its usual one.
static func margin(usual: float, how: Dictionary) -> float:
	return minf(usual, 0.0) if bool(how["fair"]) else usual + float(how["ask"])


## The most `club` would pay `other` for something worth `value` to it.
static func most(gs, club: String, other: String, value: float, usual: float) -> float:
	var how := stance(gs, club, other)
	return value / (1.0 + margin(usual, how) - (0.0 if (how["favour"] as Dictionary).is_empty() else FAVOUR))


## The favour in a deal, as a share of what the club `gives`: no more than it was given, and none
## for a player who is a star or could be (a 90, or a POT of 90): no real club gives him up to be
## nice. Example: an 84 of 22 with a POT of 96 for an 87 of 30.
static func favour_share(how: Dictionary, gives: Array) -> float:
	var m: Dictionary = how["favour"]
	if m.is_empty() or gives.any(func(a): return not Contracts.is_pick(a) \
			and maxi(TradePrice.rated(a), int(a.get("potential", 0))) >= TradePrice.STAR):
		return 0.0
	return minf(FAVOUR, float(m.get("extra", 0.0)) / maxf(1.0, _points(gives)))


## The price list's points for `assets` together.
static func _points(assets: Array, known := {}) -> float:
	var t := 0.0
	for a in assets:
		t += TradePrice.asset_points(a, known)
	return t


## What `assets` are worth to `club` as footballers and picks alone: rating, age and growth, by what
## its scouts see, and nothing about its own gaps or which way it is building.
static func plain(gs, club: String, assets: Array) -> float:
	var w: Array = TradeValue.WEIGHTS["building"]
	var scouts: Dictionary = gs.scouts_of(club)
	var values := []
	for a in assets:
		if Contracts.is_pick(a):
			var prospects: Dictionary = gs.trade_prospects(club)
			values.append(TradeValue.pick_value(a["positions"], prospects.get(str(a["year"]), []), "building") * TradePrice.talk(a))
		else:
			values.append(float(w[0]) * TradeValue.curve(TradeValue.now_rating(a, scouts))
					+ float(w[1]) * TradeValue.curve(TradeValue.future_rating(a, scouts)) * TradeValue.runway(a))
	return TradeValue.package(values)


## Would anyone call it a favour from `club` to give this for that: it gives up more than it gets
## (plain), but is not robbed, and the price list doesn't say it came out well ahead. Its own sums
## can say otherwise when it has no room for the man: Hawthorn, full of forwards, called it a favour
## to take a 75 of 20 with a POT of 86 for a 77 of 29.
static func _is_favour(gs, club: String, gives: Array, gets: Array) -> bool:
	var ratio := plain(gs, club, gives) / maxf(plain(gs, club, gets), 0.0001)
	return ratio > 1.0 and ratio <= FAVOUR_MOST \
			and _points(gets, TradePrice.seen_by(gets, gs.scouts_of(club))) <= _points(gives) * GIFT_RATIO


## Is one of these players a man the club traded with `whom` in the last few years? Nobody goes
## easy on a deal that sends him back: without this a star went to a club and home again a year later.
static func _swapped_back(gs, club: String, whom: String, assets: Array) -> bool:
	var ids := {}
	for m in marks(gs, club, whom):
		for id in m.get("ids", []):
			ids[str(id)] = true
	return assets.any(func(a): return ids.has(str(a["id"])))


## A club's answer to a deal, with what it thinks of `other`'s coach in it. `weigh` is
## Contracts.evaluate_trade for this deal: call(margin, extra asked on the price list). When
## only a grudge turned the deal down, or only a favour got it done, the answer says so.
static func answer(gs, club: String, other: String, gives: Array, gets: Array, usual: float, weigh: Callable) -> Dictionary:
	var how := stance(gs, club, other)
	if bool(how["fair"]) and _swapped_back(gs, club, who(gs, other), gives + gets):
		how = {"ask": 0.0, "fair": false, "favour": {}}
	var ask := float(how["ask"])
	var share := favour_share(how, gives)
	if share > 0.0 and not _is_favour(gs, club, gives, gets):
		share = 0.0
	var v: Dictionary = weigh.call(margin(usual, how) - share, ask)
	var facts := {"club": GameDB.club_name(club)}
	if not bool(v["ok"]) and ask > 0.0 and OVER_VALUE.has(str(v["code"])) and bool((weigh.call(usual, 0.0) as Dictionary)["ok"]):
		v["code"] = "trade_grudge"
	elif bool(v["ok"]) and share > 0.0 and not bool((weigh.call(margin(usual, how), 0.0) as Dictionary)["ok"]):
		v["code"] = "trade_favour"
		facts["year"] = int((how["favour"] as Dictionary)["y"])
	else:
		return v
	v["reason"] = AiReasons.line(str(v["code"]), facts)
	return v


# ---------------------------------------------------------------------------
# What moves it
# ---------------------------------------------------------------------------

## `a` and `b` are about to trade (GameState._execute_trade): each remembers how it did.
static func traded(gs, a: String, b: String, a_gives: Array, b_gives: Array) -> void:
	var made := []
	for side in [[a, b, a_gives, b_gives], [b, a, b_gives, a_gives]]:
		var m := _of_trade(gs, side[0], side[1], side[2], side[3])
		if not m.is_empty():
			made.append([side[0], who(gs, side[1]), m])
	for row in made:
		_add(gs, row[0], row[1], row[2])


## The mark a trade leaves at `club`, or {}: none at your club, and none for a deal it was
## pushed into and lost.
static func _of_trade(gs, club: String, other: String, gives: Array, gets: Array) -> Dictionary:
	if club == str(gs.my_club) or who(gs, other) == "" or gives.is_empty() or gets.is_empty():
		return {}
	# It only sells a man who was rung behind its back because he wants to go: no thanks for that.
	if Raids.rung_behind(gs, other, club, gives):
		return {}
	var usual := float(gs.difficulty_rules()["trade_margin"]) if other == str(gs.my_club) else Contracts.TRADE_MARGIN
	var v: Dictionary = gs._club_verdict(club, other, gives, gets, usual, gs._night_prospects(club))
	if str(v["code"]) == "trade_favour":
		var owed := favour(gs, club, who(gs, other))
		owed["back"] = int(gs.season_year)
		owed["v"] = FAIR   # square: back to a club that likes you
		owed["ids"] = (owed.get("ids", []) as Array) + (gets + gives).filter(func(a): return not Contracts.is_pick(a)).map(func(a): return str(a["id"]))
		return {}
	var ratio := float(v.get("in", 1.0)) / maxf(float(v.get("out", 1.0)), 0.0001)
	if ratio < 0.995:
		return {}
	var gave := _points(gives)
	var extra := minf(ratio - 1.0, 1.0) * gave
	var gift := ratio >= GIFT_RATIO and extra >= GIFT_LEAST and plain(gs, club, gets) > plain(gs, club, gives)
	var size := clampf(maxf(gave, _points(gets)) / SIZE, SIZE_LEAST, 1.0)
	var m := {"k": "gift" if gift else "fair", "y": int(gs.season_year), "v": (GIFT if gift else FAIR) * size, "club": other,
			"got": gets.map(_name), "gave": gives.map(_name),
			"ids": (gets + gives).filter(func(a): return not Contracts.is_pick(a)).map(func(a): return str(a["id"]))}
	if gift:
		m["extra"] = extra
	return m


## You walk out on `from` to coach `to` (ClubMoves.apply_move): not after a sacking.
static func walked_out(gs, from: String, to: String) -> void:
	var rival := ClubRivals.rivals(gs, from, to)
	_add(gs, from, YOU, {"k": "left", "y": int(gs.season_year), "v": LEFT_RIVAL if rival else LEFT, "club": from, "to": to})
	gs.add_news("club", "%s are furious with you for leaving to coach %s." % [GameDB.club_name(from), GameDB.club_name(to)])


## `club` found out that `by`'s coach rang `player` (or his manager, with `boss`) without telling it
## (Raids, OffseasonCards): you or a rival, by the same rule.
static func rang(gs, club: String, by: String, player: String, boss := false) -> void:
	var whom := who(gs, by)
	if whom == "" or club == str(gs.my_club):
		return
	var m := {"k": "rang", "y": int(gs.season_year), "v": RANG - maxf(0.0, score(gs, club, whom)), "club": by, "player": player}
	if boss:
		m["boss"] = true
	_add(gs, club, whom, m)


## You texted `club`'s coach something its people will remember (PhoneTexts.reply): `v` for what it
## is worth, `why` in words with no full stop.
static func texted(gs, club: String, v: float, why: String) -> void:
	_add(gs, club, YOU, {"k": "text", "y": int(gs.season_year), "v": v, "club": str(gs.my_club), "why": why})


## Files a mark.
static func _add(gs, club: String, whom: String, m: Dictionary) -> void:
	var of: Dictionary = gs.club_ties.get("of", {})
	var book: Dictionary = of.get(club, {})
	book[whom] = (book.get(whom, []) as Array) + [m]
	of[club] = book
	gs.club_ties["of"] = of


## An off-season opens (GameState.open_offseason, after the coaches have moved): a grudge from
## an earlier year halves at a club with a new senior coach or list manager, and what has
## faded is forgotten.
static func new_offseason(gs) -> void:
	var year := int(gs.season_year)
	var office: Dictionary = gs.club_ties.get("office", {})
	var of: Dictionary = gs.club_ties.get("of", {})
	for club in gs.season.lists:
		var staff := Coaches.staff(gs.coaches, club)
		var now := [str(staff.get("SC", "")), str(staff.get("LM", ""))]
		var fresh: bool = office.has(club) and office[club] != now
		office[club] = now
		var book: Dictionary = of.get(club, {})
		for whom in book.keys():
			book[whom] = (book[whom] as Array).filter(func(m): return year - int(m["y"]) < FADE)
			if (book[whom] as Array).is_empty():
				book.erase(whom)
				continue
			for m in book[whom]:
				if fresh and float(m["v"]) < 0.0 and int(m["y"]) < year:
					m["v"] = float(m["v"]) * NEW_FACES
	gs.club_ties = {"of": of, "office": office}
	var ready := of.keys().filter(func(c): return str(c) != str(gs.my_club) and not favour(gs, str(c), YOU).is_empty())
	if ready.size() == 1:
		gs.add_news("trade", favour_line(ready[0], favour(gs, ready[0], YOU)))
	elif not ready.is_empty():
		gs.add_news("trade", "%s did very well out of trades you made with them, and might give us good deals in return." % _and(
				ready.map(func(c): return GameDB.club_name(str(c)))))


# ---------------------------------------------------------------------------
# In words
# ---------------------------------------------------------------------------

## A player's name, or a pick as a sentence says it: "a 2028 second-round pick".
static func _name(a: Dictionary) -> String:
	if not Contracts.is_pick(a):
		return GameDB.player_display_name(a)
	return "a %d %s-round pick" % [int(a["year"]), ["first", "second", "third", "fourth"][clampi(int(a["round"]) - 1, 0, 3)]]


## What `club` thinks of you, in a sentence, and "" for no view.
static func view_line(gs, club: String) -> String:
	var said: String = {"close": "%s really like dealing with you.", "likes": "%s like dealing with you.",
			"sour": "%s are unhappy with you.", "hates": "%s can't stand you."}.get(band(gs, club, YOU), "")
	return said % GameDB.club_name(club) if said != "" else ""


## What `club` thinks of you and what that means for a trade with it now, for the trade page. ""
## for no view. `shut`: the words before it say that the club won't trade with you, and why
## (DealParts.club_view), so this is only how unhappy it is, and nothing when it isn't.
static func trade_line(gs, club: String, shut := false) -> String:
	if shut:
		return "%s, and will want more from us than they would from another club." % view_line(gs, club).trim_suffix(".") \
				if ["sour", "hates"].has(band(gs, club, YOU)) else ""
	var owed := favour(gs, club, YOU)
	if not owed.is_empty():
		return favour_line(club, owed)
	var view := view_line(gs, club).trim_suffix(".")
	match band(gs, club, YOU):
		"close", "likes":
			return "%s, and will take an even trade from us." % view
		"sour", "hates":
			var year := int(gs.season_year)
			var why := marks(gs, club, YOU).filter(func(m): return worth(m, year) < 0.0)
			why.sort_custom(func(a, b): return worth(a, year) < worth(b, year))
			return "%s %s, and want more from us than they would from another club." % [_reason(club, why[0]), view]
	return ""


## A club that wants to return a favour.
static func favour_line(club: String, m: Dictionary) -> String:
	return "%s did very well out of the trade you made with them in %d, and might give us a good deal in return." % [
			GameDB.club_name(club), int(m["y"])]


## What `club` makes of the trade it has just done with you, when there is something to say.
static func after_trade(gs, club: String) -> String:
	var all := marks(gs, club, YOU)
	return " %s are very happy with it." % GameDB.club_name(club) if not all.is_empty() and str(all[-1]["k"]) == "gift" \
			and int(all[-1]["y"]) == int(gs.season_year) else ""


## Why `club` thinks what it does of you, a sentence each, what weighs most first.
static func reasons(gs, club: String, most_of := 3) -> Array:
	var year := int(gs.season_year)
	var all := marks(gs, club, YOU).filter(func(m): return worth(m, year) != 0.0)
	all.sort_custom(func(a, b):
		var va := absf(worth(a, year))
		var vb := absf(worth(b, year))
		return va > vb if va != vb else int(a["y"]) > int(b["y"]))
	return all.slice(0, most_of).map(func(m): return _reason(club, m))


## One mark as a sentence.
static func _reason(club: String, m: Dictionary) -> String:
	var name := GameDB.club_name(club)
	if str(m["k"]) == "text":
		return str(m["why"]) + "."
	if str(m["k"]) == "rang":
		return "You rang %s in %d without telling %s." % [CopyRules.possessive(str(m["player"])) + " manager" if m.has("boss") else str(m["player"]),
				int(m["y"]), name]
	if str(m["k"]) == "left":
		return "You walked out on %s in %d to coach %s." % [name, int(m["y"]), GameDB.club_name(str(m["to"]))]
	var deal := "In %d %s traded %s to %s for %s" % [int(m["y"]), name, _and(m["gave"]), GameDB.club_name(str(m["club"])), _and(m["got"])]
	if m.has("back"):
		return "%s and did very well out of it. They returned the favour in %d." % [deal, int(m["back"])]
	return "%s and did very well out of it." % deal if str(m["k"]) == "gift" else "%s, and thought it was a fair trade." % deal


## "A", "A and B" or "A, B and C".
static func _and(names: Array) -> String:
	return ClubMoves._and_list(PackedStringArray(names))
