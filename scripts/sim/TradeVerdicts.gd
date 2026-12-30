class_name TradeVerdicts
extends RefCounted
## Years after a big trade of yours, the papers judge who won it (director,
## 2026-12-31: story comes first).
##
## Pure rules over what really happened. A trade is read back from how its
## players left (Departures), so there is no second record of it. Each side is
## judged on what the players it got did for it since, picks included: games,
## the rating everyone can see, All-Australians, medals, flags. Never on
## potential. Your board reads the verdict too (director 2026-12-31: "Move the
## board too"); nothing else moves, no rating, morale or trade.

## Seasons played since the trade before the papers judge it.
const AFTER := 3
## One waiting on a first-round pick can be judged later, up to this many seasons on.
const LATEST := 5
## A trade worth remembering has a player rated this much on the day, or since.
const BIG := 80
## Or a pick this early.
const BIG_PICK := 10
## One side won when its men gave it this many times what the other's did.
const CLEAR := 1.4
## A side worth less than this got little; both over GOOD did well out of it.
const LITTLE := 60.0
const GOOD := 80.0
## What the board's confidence in you moves by, up when you won and down when
## you lost (director 2026-12-31). Nothing when both clubs won, or neither.
const BOARD := 3
## What an honour counts for, in games of a good player.
const HONOUR := {"brownlow": 40.0, "norm_smith": 20.0, "coleman": 20.0, "aa": 15.0, "flag": 15.0, "bf": 10.0}


## Your trades on record: [{y, us, them, gave, got}], the oldest first. `us` is
## the club you were at; `gave` and `got` are assets as Departures keeps them.
static func yours(facts: Dictionary) -> Array:
	return trades(facts, true)


## Every trade on record that moved a player, or only yours.
static func trades(facts: Dictionary, only_yours := false) -> Array:
	var by_key := {}
	for id in facts:
		for d in Departures.all(facts, str(id)):
			if str(d["how"]) != "traded" or str(d["to"]) == "":
				continue
			var sold := str(d["coach"]) == Departures.YOU
			if only_yours and not sold and str(d["buyer"]) != Departures.YOU:
				continue
			var out: Array = [str(id)] + (d["with"] as Array)
			var t := {"y": int(d["y"]), "us": str(d["club"]), "them": str(d["to"]), "gave": out, "got": (d["got"] as Array).duplicate()}
			if not sold and (only_yours or str(d["club"]) > str(d["to"])):
				t = {"y": t["y"], "us": t["them"], "them": t["us"], "gave": t["got"], "got": out}
			var key := "%d|%s|%s|%s" % [t["y"], t["us"], t["them"], ",".join(PackedStringArray(_plain(t["gave"]) + ["for"] + _plain(t["got"])))]
			if by_key.has(key):
				_fill(by_key[key]["gave"], t["gave"])
				_fill(by_key[key]["got"], t["got"])
			else:
				by_key[key] = t
	var keys := by_key.keys()
	keys.sort()
	return keys.map(func(k): return by_key[k])


## A side's assets without what became of the picks, in a fixed order.
static func _plain(side: Array) -> Array:
	var out := side.map(func(a): return str(Departures.pick(str(a)).get("key", str(a))))
	out.sort()
	return out


## Two rows of one trade can know different picks: `side` takes what `other` knows.
static func _fill(side: Array, other: Array) -> void:
	for i in range(side.size()):
		var p := Departures.pick(str(side[i]))
		if p.is_empty() or str(p["became"]) != "":
			continue
		for o in other:
			var q := Departures.pick(str(o))
			if str(q.get("key", "")) == str(p["key"]) and str(q["became"]) != "":
				side[i] = o


## What an asset did for the club that got it, from the trade in `y` on:
##   id, at       who he is, and the pick he was taken with (0: a player)
##   then, now    his rating on the day (0: not in the AFL yet) and at the last look
##   games, goals, aa, bf   for that club since
##   brownlow, coleman, norm_smith, flags   the years he won them there
##   age          his age now, 0 when his career is over
##   left         {} while he is there, else how he left it (a Departures row)
## {} when it can't be told: a pick not used yet, passed on or lost track of.
## `find` is Callable(id) -> the player, {} once he is gone.
static func did(asset: String, club: String, y: int, facts: Dictionary, roll: Array, find: Callable) -> Dictionary:
	var pk := Departures.pick(asset)
	var id := str(pk.get("became", "")) if not pk.is_empty() else asset
	if id == "":
		return {}
	var start := [0, 0, 0, 0, 0]
	var end := []
	var left := {}
	var seen := not pk.is_empty()
	for d in Departures.all(facts, id):
		if not seen:
			if int(d["y"]) == y and str(d["to"]) == club and str(d["how"]) == "traded":
				seen = true
				start = d["then"]
			continue
		if str(d["club"]) == club and int(d["y"]) >= y:
			left = d
			end = d["then"]
			break
	var p: Dictionary = find.call(id) if left.is_empty() else {}
	if left.is_empty():
		if p.is_empty():
			return {}
		end = Departures.numbers(p)
	if start.size() < Departures.THEN.size() or end.size() < Departures.THEN.size():
		return {}
	var until := int(left["y"]) if not left.is_empty() else 9999
	var out := {"id": id, "at": int(pk.get("at", 0)), "then": int(start[0]), "now": int(end[0]), "left": left,
			"games": int(end[1]) - int(start[1]), "goals": int(end[2]) - int(start[2]), "aa": int(end[3]) - int(start[3]),
			"bf": int(end[4]) - int(start[4]), "age": int(p.get("age", 0)), "flags": []}
	for k in ["brownlow", "coleman", "norm_smith"]:
		out[k] = []
	for e in roll:
		var year := int(e.get("year", 0))
		if year <= y or year > until:
			continue
		for k in ["brownlow", "coleman", "norm_smith"]:
			for w in e.get(k, []):
				if str((w as Dictionary).get("id", "")) == id:
					out[k].append(year)
		if str(e.get("premier", "")) == club and (e.get("premier_side", []) as Array).has(id):
			out["flags"].append(year)
	return out


## What he has been worth to that club, in games of a good player: his games by
## how good he was, his honours, and the years left in him if he is still there.
static func worth(d: Dictionary) -> float:
	var level := float(d["now"]) if int(d["then"]) == 0 else (float(d["then"]) + float(d["now"])) / 2.0
	var w := float(d["games"]) * _class(level)
	for k in ["brownlow", "coleman", "norm_smith"]:
		w += HONOUR[k] * (d[k] as Array).size()
	w += HONOUR["flag"] * (d["flags"] as Array).size() + HONOUR["aa"] * int(d["aa"]) + HONOUR["bf"] * int(d["bf"])
	if (d["left"] as Dictionary).is_empty():
		w += 22.0 * _class(float(d["now"])) * clampf((31.0 - float(d["age"])) / 4.0, 0.0, 1.5)
	return w


## A rating as a share of a good player's: 0 at 60, 1 at 80, over 2 for a star.
static func _class(rating: float) -> float:
	return pow(maxf(0.0, rating - 60.0) / 20.0, 1.7)


## The papers' judgement on a trade, {} when it can't be judged fairly yet:
## {"y", "us", "them", "who": "us" | "them" | "both" | "neither", "size",
##  "ours", "theirs"}, each side what it got, the best first, as did() says it.
static func judge(t: Dictionary, facts: Dictionary, roll: Array, find: Callable) -> Dictionary:
	var out := t.duplicate()
	var sums := []
	var big := false
	for side in [["got", "us", "ours"], ["gave", "them", "theirs"]]:
		var men := []
		var sum := 0.0
		for a in t[side[0]]:
			var d := did(str(a), str(t[side[1]]), int(t["y"]), facts, roll, find)
			if d.is_empty():
				# A late pick nobody can follow is no loss. A first-rounder is.
				if int(Departures.pick(str(a)).get("round", 1)) == 1:
					return {}
				continue
			d["worth"] = worth(d)
			sum += float(d["worth"])
			big = big or maxi(int(d["then"]), int(d["now"])) >= BIG or (int(d["at"]) > 0 and int(d["at"]) <= BIG_PICK)
			men.append(d)
		men.sort_custom(func(a, b): return float(a["worth"]) > float(b["worth"]))
		out[side[2]] = men
		sums.append(sum)
	if not big or (out["ours"] as Array).is_empty() or (out["theirs"] as Array).is_empty():
		return {}
	out["size"] = maxf(sums[0], sums[1])
	out["sums"] = sums
	if sums[0] < LITTLE and sums[1] < LITTLE:
		out["who"] = "neither"
	elif maxf(sums[0], sums[1]) >= CLEAR * minf(sums[0], sums[1]):
		out["who"] = "us" if sums[0] > sums[1] else "them"
	elif minf(sums[0], sums[1]) >= GOOD:
		out["who"] = "both"
	else:
		return {}   # close, and nothing to say about it
	return out


## The trade of yours the papers judge as season `year` closes: the biggest of
## those that can be judged. {} for none. `told`: the keys of those done with;
## the ones passed over this time are added to it, so they never come up late.
static func due(facts: Dictionary, roll: Array, year: int, find: Callable, told: Dictionary) -> Dictionary:
	var best := {}
	for t in yours(facts):
		var since := year - int(t["y"])
		if since < AFTER or since > LATEST or told.has(key(t)):
			continue
		var j := judge(t, facts, roll, find)
		if j.is_empty():
			continue
		told[key(t)] = true
		if float(j["size"]) > float(best.get("size", 0.0)):
			best = j
	return best


## How far this verdict moves the board's confidence in you.
static func board_move(j: Dictionary) -> int:
	return {"us": BOARD, "them": -BOARD}.get(str(j["who"]), 0)


## The board's side of it, "" when it did not move.
static func board_line(moved: int) -> String:
	if moved == 0:
		return ""
	return "The board's confidence in you %s %d%%." % ["rises" if moved > 0 else "drops", absi(moved)]


## A trade's name in the told book (the milestone log's, as Milestones.tell_once keeps it).
static func key(t: Dictionary) -> String:
	return "trade_verdict|%d|%s|%s|%s" % [int(t["y"]), t["us"], t["them"], ",".join(PackedStringArray(_plain(t["gave"]) + ["for"] + _plain(t["got"])))]


# ---------------------------------------------------------------------------
# The words
# ---------------------------------------------------------------------------
## Who writes each kind (MediaConference.JOURNALISTS): Haddon when it went
## against you, Lomax when it went your way, Mehta when nobody won and Ashby
## when both clubs did.
const WRITER := {"them": "muckraker", "us": "sycophant", "neither": "stats", "both": "philosopher"}
## Each writer's headlines and last words. {us} your club that day, {them} the
## other, {star} the player the trade is known by, {best} the winner's best man.
const HEADS := {
	"them": ["{them} won the {star} trade", "{us} got the {star} trade wrong"],
	"us": ["{us} won the {star} trade", "{us} got it right on {star}"],
	"neither": ["Nobody won the {star} trade", "No winner in the {star} trade"],
	"both": ["The {star} trade suited both clubs", "No loser in the {star} trade"],
}
const LAST := {
	"them": ["{us} would want that one back.", "That one goes to {them}."],
	"us": ["{us} got that one dead right.", "What a trade that was for {us}."],
	"neither": ["I can't give it to either of them.", "Neither club got the best of it."],
	"both": ["Both clubs would do it again.", "Not every trade needs a loser."],
}
## Haddon's and Lomax's last word when it was one-sided: LOPSIDED times what the other club got.
const LOPSIDED := 3.0
const LAST_LOPSIDED := {"them": "{them} won it, and it wasn't close.", "us": "{them} would love that one back."}
## The second man of a side is named when he did this much of what the best did, or went this early.
const NAME_GAP := 3
const SHARE := 0.2
const EARLY := 20
## A man this young and this good has his age told.
const YOUNG := 22
const YOUNG_GOOD := 80
## Clubs the papers call by nickname.
const PAPER_NAMES := {"GWS": "the Giants", "WBD": "the Bulldogs"}


## The story as the news carries it: {"headline", "standfirst", "by"}. `names`:
## Callable(id) -> a player's name; `club_name`: Callable(code). `turn` picks
## between a writer's lines. The ratings follow the story, so the coach can see
## what the judgement rests on.
static func words(j: Dictionary, year: int, names: Callable, club_name: Callable, turn := 0) -> Dictionary:
	var who := str(j["who"])
	var paper := func(code): return str(PAPER_NAMES.get(str(code), club_name.call(code)))
	var f := {"us": paper.call(j["us"]), "them": paper.call(j["them"]), "star": _last(str(names.call(_known_by(j))))}
	var first := "ours" if who == "us" else "theirs"
	var second := "theirs" if first == "ours" else "ours"
	var said := ["%s years ago %s sent %s to %s for %s." % [MatchNotes.count_word(year - int(j["y"])), f["us"],
			Departures.words(_in_order(j["gave"], j["theirs"]), names, paper, str(j["us"])), f["them"],
			Departures.words(_in_order(j["got"], j["ours"]), names, paper, str(j["them"]))]]
	said.append_array(_men(j[first], names))
	said.append_array(_men(j[second], names))
	var sums: Array = j["sums"]
	var lopsided: bool = LAST_LOPSIDED.has(who) and maxf(sums[0], sums[1]) >= LOPSIDED * minf(sums[0], sums[1])
	said.append((str(LAST_LOPSIDED[who]) if lopsided else str(LAST[who][turn % LAST[who].size()])).format(f))
	return {"headline": _cap(str(HEADS[who][turn % HEADS[who].size()]).format(f)), "by": WRITER[who],
			"standfirst": "%s: \"%s\" %s" % [MediaConference.byline(WRITER[who]), " ".join(PackedStringArray(said.map(_cap))),
			_ratings(_named(j[first]) + _named(j[second]), names)]}


## "Rated then and now: Young 82 and 84, Kako 77 and 80." A drafted kid has only a now.
static func _ratings(men: Array, names: Callable) -> String:
	var said := men.map(func(d): return "%s %s" % [_last(str(names.call(d["id"]))),
			"%d and %d" % [d["then"], d["now"]] if int(d["then"]) > 0 else str(d["now"])])
	return "Rated then and now: %s." % ", ".join(PackedStringArray(said))


## A side's assets with the men who did most first, then what nobody can follow.
static func _in_order(side: Array, men: Array) -> Array:
	var ids := men.map(func(d): return str(d["id"]))
	var at := func(a) -> int:
		var i := ids.find(str(Departures.pick(str(a)).get("became", a)))
		return i if i >= 0 else 99
	var out := range(side.size())
	out.sort_custom(func(x, y): return at.call(side[x]) < at.call(side[y]) or (at.call(side[x]) == at.call(side[y]) and x < y))
	return out.map(func(i): return side[i])


## `s` with its first letter capitalised.
static func _cap(s: String) -> String:
	return s.substr(0, 1).to_upper() + s.substr(1)


## The player a trade is known by: the biggest name on the day, or of several
## within NAME_GAP of him the one who has done most since.
static func _known_by(j: Dictionary) -> String:
	var men: Array = (j["ours"] as Array) + (j["theirs"] as Array)
	var top := 0
	for d in men:
		top = maxi(top, int(d["then"]))
	var best := {}
	for d in men:
		if int(d["then"]) >= top - NAME_GAP and float(d["worth"]) > float(best.get("worth", -1.0)):
			best = d
	return str(best["id"])


## The men of a side worth naming, two at most: the best, and one who did a fair
## share beside him or cost an early pick.
static func _named(men: Array) -> Array:
	if men.size() < 2:
		return men
	var d: Dictionary = men[1]
	var early := int(d["at"]) > 0 and int(d["at"]) <= EARLY
	return men.slice(0, 2 if early or float(d["worth"]) >= SHARE * float(men[0]["worth"]) else 1)


## A sentence on each of them.
static func _men(men: Array, names: Callable) -> Array:
	return _named(men).map(func(d): return record(d, _last(str(names.call(d["id"])))))


## What he did for that club, in a sentence: "Taylor has played 64 games and been
## All-Australian twice.", "Burke played nine games before he was delisted."
static func record(d: Dictionary, who: String) -> String:
	var there: bool = (d["left"] as Dictionary).is_empty()
	var n := int(d["games"])
	var gone := ""
	if not there:
		gone = " before he %s" % str({"traded": "was traded on", "delisted": "was delisted", "free_agent": "left as a free agent",
				"retired": "retired", "medical": "had to retire", "merged": "left"}.get(str(d["left"]["how"]), "left"))
	if n == 0:
		return "%s %s played a game%s." % [who, "hasn't" if there else "never", gone.replace(" before he ", " there and ") if gone != "" else ""]
	var did := ["played %s game%s" % [MatchNotes.count_word(n), "" if n == 1 else "s"]]
	for k in [["brownlow", "won the %s Brownlow"], ["norm_smith", "won the %s Norm Smith"], ["coleman", "won the %s Coleman"]]:
		if not (d.get(k[0], []) as Array).is_empty():
			did.append(k[1] % _years(d[k[0]]))
	if int(d["aa"]) > 0:
		did.append(("been " if there else "was ") + "All-Australian" + _times(int(d["aa"])))
	if not (d["flags"] as Array).is_empty():
		did.append("won the %s flag%s" % [_years(d["flags"]), "" if (d["flags"] as Array).size() == 1 else "s"])
	did = did.slice(0, 3)
	var list: String = did[0] if did.size() == 1 else ", ".join(PackedStringArray(did.slice(0, did.size() - 1))) + " and " + str(did[-1])
	var young: String = ", and he's only %d" % d["age"] if there and int(d["age"]) <= YOUNG and int(d["now"]) >= YOUNG_GOOD else ""
	return "%s %s%s%s%s." % [who, "has " if there else "", list, gone, young]


## "2030", "2030 and 2031", "2029, 2030 and 2031".
static func _years(ys: Array) -> String:
	var s := ys.map(func(y): return str(y))
	return s[0] if s.size() == 1 else ", ".join(PackedStringArray(s.slice(0, s.size() - 1))) + " and " + str(s[-1])


## "" once, " twice", " three times".
static func _times(n: int) -> String:
	return "" if n == 1 else (" twice" if n == 2 else " %s times" % MatchNotes.count_word(n))


## His surname, as the papers call him.
static func _last(name: String) -> String:
	return name.get_slice(" ", 1) if name.count(" ") == 1 else name.substr(name.find(" ") + 1)
