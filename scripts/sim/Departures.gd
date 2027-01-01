class_name Departures
extends RefCounted
## How every player left a club, kept for good (director 2026-12-31: "Why he
## left"). Every club, by the same rule. The rows live in the career facts
## (CareerFacts, kind "left"), so they outlive the player and save with the
## career. Pure rules: GameState says what happened, this writes and reads it.
##
## all() gives them back as dictionaries, oldest first:
##   y      the season he left in, or after (an off-season move is that season's)
##   at     when in it ("Round 7"), "" in the off-season
##   club   the club he left
##   how    HOW: "traded", "delisted", "free_agent", "retired", "medical"
##          (the medical panel ended his career), "merged" (his club folded)
##   to     the club he went to, "" while nobody has him or his career ended
##   coach  who coached the club he left: YOU, a coach's cid, or CLUB when it
##          settled the list itself (you left it alone). The call was the
##          coach's when he was traded or delisted; "free_agent" and
##          "retired" were the player's own
##   asked  he had asked for a trade: TradeRequests' reason ("home", "games",
##          "unsettled", "story", "brother", "mate", "pay"), else ""
##   why    "refused": he would not re-sign with you, else ""
##   got    what the club got in a trade, `with` who and what went with him:
##          a player's id, or a pick as "pick:2029:1:MEL#4=ND_12": its year,
##          round and first owner, its number when it was known, and once it
##          was used by the club that got it, who it became
##   own    true when he left by his own choice though he is recorded as
##          delisted: before free agency there was no other way to go
##   back   the season he next joined the coach who let him go, 0 until he does
##          (Comebacks)
##   buyer  YOU when you made the trade that brought him to `to`, else ""
##   then   his numbers that day, in THEN's order: a later look back takes them
##          from what he has now, or had when he next left (TradeVerdicts)
##   view   what he thought of that coach the day he left, for his sons (Sons.parting)
##
## A save from before this has no rows: an older move stays unknown, never
## guessed.

## The career facts' kind.
const KIND := "left"
## You, as the coach of the club he left.
const YOU := "you"
## The club itself, with nobody coaching it or its list left alone.
const CLUB := "club"
## Every way to leave.
const HOW := ["traded", "delisted", "free_agent", "retired", "medical", "merged"]
## What `then` keeps, all of it on his sheet: his rating, AFL games and goals,
## times All-Australian and club best and fairests.
const THEN := ["ovr", "games", "goals", "aa", "bf"]
## The most of one side of a trade named in a sentence.
const NAMED := 2


## Keep one departure. `more`: any of coach, asked, why, got, with, buyer, then, view.
static func add(store: Dictionary, id: String, year: int, at: String, club: String, how: String,
		to := "", more := {}) -> void:
	if club == "":
		return
	var r := CareerFacts.row(year, at, KIND, club, how, to)
	var kept := {}
	for k in more:
		if not (more[k] is String and more[k] == "") and not (more[k] is Array and (more[k] as Array).is_empty()) \
				and not (more[k] is Dictionary and (more[k] as Dictionary).is_empty()):
			kept[k] = more[k]
	r.append(kept)
	CareerFacts.add(store, id, r)


## His departures, oldest first; only from `club` when one is given.
static func all(store: Dictionary, id: String, club := "") -> Array:
	var out := []
	var rows = store.get(id, [])
	for r in (rows if rows is Array else []):
		if str(r[CareerFacts.K]) != KIND or (club != "" and str(r[CareerFacts.CLUB]) != club):
			continue
		var more: Dictionary = r[CareerFacts.MORE] if r.size() > CareerFacts.MORE else {}
		out.append({"y": int(r[CareerFacts.Y]), "at": str(r[CareerFacts.AT]), "club": str(r[CareerFacts.CLUB]),
				"how": str(r[CareerFacts.D]), "to": str(r[CareerFacts.OUT]), "coach": str(more.get("coach", "")),
				"own": bool(more.get("own", false)), "back": int(more.get("back", 0)),
				"asked": str(more.get("asked", "")), "why": str(more.get("why", "")),
				"got": more.get("got", []), "with": more.get("with", []),
				"buyer": str(more.get("buyer", "")), "then": more.get("then", []),
				"view": more.get("view", {})})
	return out


## His last departure from `club`, {} when none is on record.
static func last_from(store: Dictionary, id: String, club: String) -> Dictionary:
	var rows := all(store, id, club)
	return rows[-1] if not rows.is_empty() else {}


## The stored row of a player let go and not yet at a club, [] when there is none.
static func _open(store: Dictionary, id: String) -> Array:
	var rows = store.get(id, [])
	if rows is Array:
		for i in range((rows as Array).size() - 1, -1, -1):
			var r: Array = rows[i]
			if str(r[CareerFacts.K]) == KIND:
				return r if str(r[CareerFacts.OUT]) == "" and not str(r[CareerFacts.D]) in ["retired", "medical"] else []
	return []


## Let go, and at no club since.
static func waiting(store: Dictionary, id: String) -> bool:
	return not _open(store, id).is_empty()


## The delisting just recorded was the player's own choice (`own`).
static func own_choice(store: Dictionary, id: String) -> void:
	var r := _open(store, id)
	if not r.is_empty() and str(r[CareerFacts.D]) == "delisted":
		(r[CareerFacts.MORE] as Dictionary)["own"] = true


## He plays for `coach` again, from `year`: kept on the last time he left him.
static func came_back(store: Dictionary, id: String, coach: String, year: int) -> void:
	var rows: Array = store.get(id, [])
	for i in range(rows.size() - 1, -1, -1):
		var r: Array = rows[i]
		if str(r[CareerFacts.K]) == KIND and r.size() > CareerFacts.MORE and str((r[CareerFacts.MORE] as Dictionary).get("coach", "")) == coach:
			(r[CareerFacts.MORE] as Dictionary)["back"] = year
			return


## He is on `code`'s list: the club that let him go is told where he went. A
## free agent who tested the market in `year` and stayed never left.
static func joined(store: Dictionary, id: String, code: String, year: int) -> void:
	var r := _open(store, id)
	if r.is_empty():
		return
	if str(r[CareerFacts.CLUB]) == code and str(r[CareerFacts.D]) == "free_agent" and int(r[CareerFacts.Y]) == year:
		(store[id] as Array).erase(r)
		if (store[id] as Array).is_empty():
			store.erase(id)
		return
	r[CareerFacts.OUT] = code


## His career is over. A man let go whom nobody signed keeps how he was let go;
## one who retires while out of contract this year retired.
static func ended(store: Dictionary, id: String, year: int, at: String, club: String, how: String,
		coach := "", then := [], view := {}) -> void:
	var r := _open(store, id)
	if r.is_empty():
		var rows := all(store, id)
		if rows.is_empty() or not str(rows[-1]["how"]) in ["retired", "medical"]:
			add(store, id, year, at, club, how, "", {"coach": coach, "then": then, "view": view})
	elif how in ["retired", "medical"] and int(r[CareerFacts.Y]) == year:
		r[CareerFacts.D] = how


## A player's numbers today, in THEN's order. `extra`: games and goals of a
## season not yet on his career record.
static func numbers(p: Dictionary, extra := [0, 0]) -> Array:
	var c: Dictionary = p["career"] if p.get("career") is Dictionary else {}
	var h: Dictionary = p["honours"] if p.get("honours") is Dictionary else {}
	var bf := 0
	for n in (h.get("bf", {}) as Dictionary).values():
		bf += int(n)
	return [int(Rating.ovr(p, 0)), int(c.get("games", 0)) + int(extra[0]), int(c.get("goals", 0)) + int(extra[1]),
			int(h.get("aa", 0)), bf]


## An asset in a trade as it is kept: a player's id, or a pick's with its number when known.
static func asset(a: Dictionary) -> String:
	var at := int(a.get("spot", 0))
	return str(a.get("id", "")) + ("#%d" % at if at > 0 else "")


## The draft is done: a pick on record says who it became, when the club that
## got it in the trade used it. `used`: "2029:1:MEL" -> [club, player id, number].
static func picks_used(store: Dictionary, used: Dictionary) -> void:
	for id in store:
		for r in store[id]:
			if str(r[CareerFacts.K]) != KIND or r.size() <= CareerFacts.MORE:
				continue
			var more: Dictionary = r[CareerFacts.MORE]
			for side in [["got", CareerFacts.CLUB], ["with", CareerFacts.OUT]]:
				var kept: Array = more.get(side[0], [])
				for i in range(kept.size()):
					var p := pick(str(kept[i]))
					var u: Array = used.get(str(p.get("key", "")), [])
					if not u.is_empty() and str(u[0]) == str(r[side[1]]):
						kept[i] = "pick:%s#%d=%s" % [p["key"], int(u[2]), str(u[1])]


## A kept pick read back: {"key", "year", "round", "from", "at" (0: not known),
## "became" (a player id or "")}, {} for a player.
static func pick(kept: String) -> Dictionary:
	if not kept.begins_with("pick:"):
		return {}
	var became := kept.get_slice("=", 1) if kept.contains("=") else ""
	var body := kept.get_slice("=", 0)
	var at := int(body.get_slice("#", 1)) if body.contains("#") else 0
	var key := body.get_slice("#", 0).trim_prefix("pick:")
	var parts := key.split(":")
	if parts.size() != 3:
		return {}
	return {"key": key, "year": int(parts[0]), "round": int(parts[1]), "from": parts[2], "at": at, "became": became}


## A trade's pieces in words: "pick 4 (Joe Day) and Sam Hill", "Melbourne's
## 2031 first-round pick", "A, B and 2 more". `first` opens the list ("him").
## `player_name` is Callable(id), `club_name` Callable(code); `giver` is the club
## giving them, whose own pick is "a 2031 first-round pick". A player nobody can
## name any more is counted, not named. "" for nothing.
static func words(kept: Array, player_name: Callable, club_name: Callable, giver := "", first := "") -> String:
	var said := [first] if first != "" else []
	var more := 0
	for g in kept:
		var one := ""
		var p := pick(str(g))
		if p.is_empty():
			one = str(player_name.call(str(g)))
		else:
			var who := str(player_name.call(p["became"])) if str(p["became"]) != "" else ""
			one = "pick %d" % p["at"] if int(p["at"]) > 0 else "%s %d %s-round pick" % [
					"a" if str(p["from"]) == giver else CopyRules.possessive(str(club_name.call(p["from"]))), p["year"],
					["first", "second", "third", "fourth"][clampi(int(p["round"]) - 1, 0, 3)]]
			if who != "":
				one += " (%s)" % who
		if one == "" or said.size() >= NAMED + (1 if first != "" else 0):
			more += 1
		else:
			said.append(one)
	if more > 0 and not said.is_empty():
		said.append("%d more" % more)
	if said.size() <= 1:
		return "".join(PackedStringArray(said))
	return "%s and %s" % [", ".join(PackedStringArray(said.slice(0, said.size() - 1))), said[-1]]


## How he left you, as the one who got away is told: "until we traded him in
## 2029". "" when it is not on record or he did not leave for another club.
static func until_words(row: Dictionary) -> String:
	if row.is_empty():
		return ""
	var said := ""
	match str(row["how"]):
		"traded":
			said = "he asked out" if str(row["asked"]) != "" else "we traded him"
		"delisted":
			said = "we delisted him"
		"free_agent":
			said = "he turned down a new deal" if str(row["why"]) == "refused" else "he left as a free agent"
	return "until %s in %d" % [said, int(row["y"])] if said != "" else ""
