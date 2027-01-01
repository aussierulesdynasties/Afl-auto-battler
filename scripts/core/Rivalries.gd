class_name Rivalries
extends RefCounted
## Club rivalries: the fixed ones, and the ones a career makes (director, 2026-12-31:
## "Build it", on a draft he read; "Grudges die. Rivalries endure."). A rivalry never
## changes ratings, match odds or trade prices. What it does is in ClubRivals.gd.
##
## How two clubs become rivals: they hurt each other twice within WITHIN seasons. A hurt is
##   "gf"      losing the other club a Grand Final
##   "final"   losing them a final by less than CLOSE points
##   "traded"  one of your best players, in his prime, traded to them (ClubRivals.is_star, PRIME)
##   "signed"  one of your best players, in his prime, signing with them as a free agent
## Either club can be the one hurt, both times or once each. One off-season's moves from one
## club to the other are one hurt. From then on they are rivals for good, and every later
## final and star who changes sides is kept too, as it is for a fixed rivalry.
##
## Every club by the same rules. The store is gs.rivalry_history, saved with the career:
##   {pair_key: {"clubs": [code, code], "since": the year they became rivals or 0,
##               "made": the two hurts that did it,
##               "hurts": [{"y", "k", "club": who was hurt, "by": the other club,
##                          "m": margin, "label": which final,          for a final
##                          "id", "name", "role", "ovr"}]}}             for a player

## The fixed rivalries: [club code, club code, name]. A pair matches either way round.
const ESTABLISHED := [
	["COL", "CAR", "Collingwood–Carlton"],
	["ADE", "PAD", "The Showdown"],
	["HAW", "GEE", "Hawthorn–Geelong"],
	["FRE", "WCE", "The Western Derby"],
	["ESS", "COL", "Essendon–Collingwood"],
	["RIC", "CAR", "Richmond–Carlton"],
	["SYD", "GWS", "Sydney Derby"],
	["GWS", "WBD", "GWS–Western Bulldogs"],
	["BRL", "GCS", "The Pineapple Grapple"],
	["MEL", "COL", "Melbourne–Collingwood"],
	["WBD", "COL", "Western Bulldogs–Collingwood"],
	["PAD", "COL", "Port Adelaide–Collingwood"],
	["TAS", "CANB", "Expansion Cup"],
]


## The fixed rivalry between `a` and `b`, either way round:
## {"clubs": [code, code], "name"}, or {} when they have none.
static func established(a: String, b: String) -> Dictionary:
	for row in ESTABLISHED:
		if (str(row[0]) == a and str(row[1]) == b) or (str(row[0]) == b and str(row[1]) == a):
			return {"clubs": [str(row[0]), str(row[1])], "name": str(row[2])}
	return {}


## True when `a` and `b` are a fixed rivalry. Shared history is not counted here.
static func are_rivals(a: String, b: String) -> bool:
	return not established(a, b).is_empty()


## The fixed rivalry's name, or "" for a pair that has none.
static func label(a: String, b: String) -> String:
	return str(established(a, b).get("name", ""))


## Seasons within which two hurts make two clubs rivals.
const WITHIN := 5
## A final lost by less than this (two goals) hurts.
const CLOSE := 12
## The most hurts kept for a pair, the newest.
const KEPT := 40
## The hurts that are a player changing sides.
const MOVES := ["traded", "signed"]


## The store key for a pair: both codes sorted and joined by "|", so either
## order gives the same key.
static func pair_key(a: String, b: String) -> String:
	var pair := [a, b]
	pair.sort()
	return "%s|%s" % [pair[0], pair[1]]


## The pair's record in `store`, or {}.
static func record(store: Dictionary, a: String, b: String) -> Dictionary:
	var rec = store.get(pair_key(a, b), {})
	return rec if rec is Dictionary else {}


## The year the career made them rivals, 0 for a fixed rivalry or none.
static func since(store: Dictionary, a: String, b: String) -> int:
	return 0 if are_rivals(a, b) else int(record(store, a, b).get("since", 0))


## Are the two clubs rivals, fixed or made in this career?
static func rivals(store: Dictionary, a: String, b: String) -> bool:
	return are_rivals(a, b) or since(store, a, b) > 0


## What the two clubs have done to each other, the oldest first.
static func hurts(store: Dictionary, a: String, b: String) -> Array:
	var h = record(store, a, b).get("hurts", [])
	return h if h is Array else []


## Keeps `hurt`, done to `club` by `by` ("y" and "k" set, and what goes with its kind).
## True when it makes the two clubs rivals.
static func add(store: Dictionary, club: String, by: String, hurt: Dictionary) -> bool:
	if club == "" or by == "" or club == by:
		return false
	var key := pair_key(club, by)
	var rec: Dictionary = record(store, club, by)
	if rec.is_empty():
		rec = {"clubs": Array(key.split("|")), "since": 0, "hurts": []}
	var h := hurt.duplicate()
	h["club"] = club
	h["by"] = by
	var kept: Array = rec["hurts"]
	for i in range(kept.size()):
		if _same(kept[i], h):
			# Two of a club's stars gone to the other in one off-season: the better one is told.
			if MOVES.has(str(h["k"])) and int(h.get("ovr", 0)) > int((kept[i] as Dictionary).get("ovr", 0)):
				kept[i] = h
			return false
	kept.append(h)
	store[key] = rec
	if rivals(store, club, by):
		while kept.size() > KEPT:
			kept.pop_front()
		return false
	rec["hurts"] = kept.filter(func(e): return int(e["y"]) > int(h["y"]) - WITHIN)
	if (rec["hurts"] as Array).size() < 2:
		return false
	rec["since"] = int(h["y"])
	rec["made"] = (rec["hurts"] as Array).slice(-2).map(func(e): return (e as Dictionary).duplicate())
	return true


## The same hurt told twice: the same final, or one off-season's players from one club to the other.
static func _same(a: Dictionary, b: Dictionary) -> bool:
	if int(a["y"]) != int(b["y"]) or str(a["club"]) != str(b["club"]):
		return false
	if MOVES.has(str(a["k"])):
		return MOVES.has(str(b["k"]))
	return str(a["k"]) == str(b["k"]) and str(a.get("label", "")) == str(b.get("label", ""))


## A final has been played (`res` as Season.record_final leaves it). Between rivals every one
## is kept; between other clubs a Grand Final, or one lost by less than CLOSE. A final still to
## be replayed is no one's yet. True when it makes the two clubs rivals.
static func final_played(store: Dictionary, res: Dictionary, year: int) -> bool:
	if not res.has("tag") or bool(res.get("replay_due", false)):
		return false
	var home := str(res.get("home", ""))
	var away := str(res.get("away", ""))
	var score: Array = res.get("score", [0, 0])
	var margin := absi(int(score[0]) - int(score[1])) if score.size() >= 2 else 0
	if margin == 0:
		return false
	var label := str(res.get("label", ""))
	var big := str(res["tag"]) == "GF"
	if not big and margin >= CLOSE and not rivals(store, home, away):
		return false
	var lost := away if int(score[0]) > int(score[1]) else home
	return add(store, lost, home if lost == away else away, {"y": year, "k": "gf" if big else "final", "m": margin, "label": label})


## A career saved before 2026-12-31 kept a score for each pair instead, from close games and
## finals, and called far too many pairs rivals. Its finals are judged by today's rule, in
## order; who won one was never kept, except a Grand Final's (`honours`, the honour roll).
static func upgraded(store: Dictionary, honours: Array) -> Dictionary:
	var out := {}
	for key in store:
		var rec = store[key]
		if not rec is Dictionary:
			continue
		if rec.has("hurts"):
			out[key] = rec
			continue
		var pair := str(key).split("|")
		if pair.size() != 2:
			continue
		for e in rec.get("events", []):
			var why := str((e as Dictionary).get("reason", ""))
			var h := {"y": int(e.get("year", 0)), "m": int(e.get("margin", 0)), "label": _label_in(str(e.get("id", "")))}
			var lost := pair[0]
			if why == "Grand Final meeting":
				h["k"] = "gf"
				var flag := honours.filter(func(r): return int(r.get("year", 0)) == int(h["y"]))
				if flag.is_empty() or not pair.has(str(flag[0].get("premier", ""))):
					continue
				lost = pair[1] if str(flag[0]["premier"]) == pair[0] else pair[0]
			elif why == "close final" and int(h["m"]) < CLOSE:
				h["k"] = "final"
				h["unknown"] = true
			else:
				continue
			add(out, lost, pair[1] if lost == pair[0] else pair[0], h)
	return out


## The match label in an old event's id, "year:label:home:away".
static func _label_in(id: String) -> String:
	var parts := id.split(":")
	return str(parts[1]) if parts.size() == 4 else ""


# ---------------------------------------------------------------------------
# In words. Every sentence is read cold (director, 2026-12-31): both clubs and the player are
# named each time, and nothing says how the rule works. `club_name` gives a club's name from
# its code.
# ---------------------------------------------------------------------------
## What one of them did to the other, as a sentence with its year: "Geelong beat Brisbane by 4
## points in the 2028 preliminary final."
static func sentence(h: Dictionary, club_name: Callable) -> String:
	var club := str(club_name.call(str(h["club"])))
	var by := str(club_name.call(str(h["by"])))
	var year := int(h["y"])
	match str(h["k"]):
		"traded":
			return "%s traded %s to %s at the end of the %d season." % [club, _star(h), by, year]
		"signed":
			return "%s left to play for %s at the end of the %d season." % [_star(h, club), by, year]
	if bool(h.get("unknown", false)):
		return "%s and %s played %s decided by %s in %d." % [club, by, _a_final(h), _points(h), year]
	return "%s beat %s by %s in the %d %s." % [by, club, _points(h), year, _which(h)]


## "Brisbane and Geelong have been rivals since 2029, when Will Ashcroft left Brisbane for
## Geelong.", or "" when the career didn't make them rivals.
static func since_line(store: Dictionary, a: String, b: String, club_name: Callable) -> String:
	var year := since(store, a, b)
	if year == 0:
		return ""
	var pair := "%s and %s" % [club_name.call(a), club_name.call(b)]
	var made := made_by(store, a, b)
	if made.is_empty():
		return "%s have been rivals since %d." % [pair, year]
	return "%s have been rivals since %d, when %s." % [pair, year, _what(made[-1], club_name)]


## The two hurts that made them rivals, the first one first; [] for a fixed rivalry or none.
static func made_by(store: Dictionary, a: String, b: String) -> Array:
	var made = record(store, a, b).get("made", [])
	return made if made is Array else []


## The same as `sentence`, to follow "when": no year, no full stop.
static func _what(h: Dictionary, club_name: Callable) -> String:
	var club := str(club_name.call(str(h["club"])))
	var by := str(club_name.call(str(h["by"])))
	match str(h["k"]):
		"traded":
			return "%s traded %s to %s" % [club, str(h.get("name", "")), by]
		"signed":
			return "%s left %s for %s" % [str(h.get("name", "")), club, by]
	if bool(h.get("unknown", false)):
		return "the two clubs played %s decided by %s" % [_a_final(h), _points(h)]
	return "%s beat %s by %s in the %s" % [by, club, _points(h), _which(h)]


## "its star midfielder Will Ashcroft", or for `club`, "Brisbane's star midfielder Will Ashcroft".
static func _star(h: Dictionary, club := "") -> String:
	var line := str({"MID": "midfielder", "DEF": "defender", "FWD": "forward", "RUCK": "ruckman"}.get(str(h.get("role", "")), "player"))
	return "%s star %s %s" % ["its" if club == "" else CopyRules.possessive(club), line, str(h.get("name", ""))]


## "Grand Final", "preliminary final": which final it was, a numbered one without its number.
static func _which(h: Dictionary) -> String:
	if str(h["k"]) == "gf":
		return "Grand Final"
	var label := str(h.get("label", "")).trim_suffix(" Replay").rstrip("0123456789 ").to_lower()
	return label if label.ends_with("final") else "final"


## "a preliminary final", "an elimination final".
static func _a_final(h: Dictionary) -> String:
	var which := _which(h)
	return ("an " if which.begins_with("e") else "a ") + which


static func _points(h: Dictionary) -> String:
	return "%d point%s" % [int(h.get("m", 0)), "" if int(h.get("m", 0)) == 1 else "s"]
