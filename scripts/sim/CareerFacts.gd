class_name CareerFacts
extends RefCounted
## One durable record of what happened in a player's career (ROADMAP §9.4,
## G7; audit: docs/research/RPG_G7_CAREER_FACTS_AUDIT.md). Pure rules;
## GameState keeps the store and saves it with the career.
##
## The store is keyed by player id, not kept on the player, so a fact outlives
## a trade, a delisting and retirement (into coaching or not), and a name
## change cannot touch it:
##
##   store = {player id: [row, ...]}, oldest first
##   row   = [y, at, k, club, d, out] - kept as a row, like Career's stints,
##           because every club's injuries go in it every season
##     y     the season
##     at    when in it: the match label ("Round 7", "Grand Final"), or ""
##           when the record never kept it (a fact moved from an older save)
##     k     what happened: KINDS
##     club  his club when it happened, or "" when not known
##     d     the coach's decision behind it, or ""
##     out   what came of it, or "" (an injury: its kind, "hamstring")
##
## Read it with of(), which hands back {y, at, k, club, d, out} dictionaries.
## Facts are written once, when they happen, from the full match result; the
## save's slimmed results are never read to rebuild one.

## What a fact can be. The other stores the audit lists move one at a time.
##   injury   out: the injury ("hamstring")
##   project  a development project (GameState.LEARN_JOBS): d the job he was
##            set ("key_def"), out "learned", "not taken" or "ended by a move"
##   talk     a sit-down (RPG-003): d what opened it and what you said
##            ("dropped|promise"), out after your next match: "played",
##            "waiting" or "injured"
##   left     he left a club (Departures.gd): d how, out the club he went to,
##            and a seventh column with the rest (who coached, what they got)
##   turn     his temperament changed (TemperTurns.gd): d what he was, out what he
##            became, and a seventh column with why and who coached him
const KINDS := ["injury", "project", "talk", "left", "turn"]

## Column of the year.
const Y := 0
## Column of when in the season.
const AT := 1
## Column of the kind.
const K := 2
## Column of the club.
const CLUB := 3
## Column of the detail.
const D := 4
## Column of the outcome.
const OUT := 5
## Column of the other details, on a "left" row (Departures.gd) or a "turn" (TemperTurns.gd).
const MORE := 6


## One fact as a stored row, in column order.
static func row(y: int, at: String, k: String, club: String, d := "", out := "") -> Array:
	return [y, at, k, club, d, out]


## Add one fact for a player.
static func add(store: Dictionary, id: String, r: Array) -> void:
	if id == "":
		return
	if not (store.get(id) is Array):
		store[id] = []
	(store[id] as Array).append(r)


## His facts as dictionaries, oldest first; only `kind` when one is given.
static func of(store: Dictionary, id: String, kind := "") -> Array:
	var out := []
	var rows = store.get(id, [])
	if not (rows is Array):
		return out
	for r in rows:
		if kind != "" and str(r[K]) != kind:
			continue
		out.append({"y": int(r[Y]), "at": str(r[AT]), "k": str(r[K]), "club": str(r[CLUB]),
				"d": str(r[D]), "out": str(r[OUT])})
	return out


## How many of his `kind` facts fall in `from_year` or later.
static func count_since(store: Dictionary, id: String, kind: String, from_year: int) -> int:
	var n := 0
	var rows = store.get(id, [])
	if rows is Array:
		for r in rows:
			if str(r[K]) == kind and int(r[Y]) >= from_year:
				n += 1
	return n


## An older save kept injuries on the player as bare years (p["injury_log"]).
## Move them here as injury facts with no label, club or kind - what the old
## record knew and nothing more - and drop the old key. Returns how many moved.
static func migrate_injury_log(store: Dictionary, p: Dictionary) -> int:
	var log = p.get("injury_log", [])
	p.erase("injury_log")
	if not (log is Array):
		return 0
	var id := str(p.get("id", ""))
	for y in log:
		add(store, id, row(int(y), "", "injury", ""))
	return (log as Array).size()


## The names a departed player is shown by, kept when he leaves the lists so
## an honour-roll or record line can still name him. Not his identity: the id
## is the key; these only feed GameDB.player_display_name.
static func name_card(p: Dictionary) -> Dictionary:
	var card := {"real_name": str(p.get("real_name", "")),
			"generic_name": str(p.get("generic_name", p.get("name", ""))),
			"first": str(p.get("first", "")), "last": str(p.get("last", ""))}
	# A made-up son or brother of a real man goes by that man's surname (GameDB.player_display_name).
	if str(p.get("family_real_last", "")) != "":
		card["family_real_last"] = str(p["family_real_last"])
	return card
