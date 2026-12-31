class_name Grudges
extends RefCounted
## What a player can still bring up with his coach seasons later (docs/TODO.md
## row 214, "scar callbacks"). A lasting mark on his opinion (Opinion.gd,
## DIRECTOR_BIBLE 5.170) keeps its reason, its year and its week. This reads the
## saved reason back, in the words the profile shows it in, for the cards in
## data/stories/grudges.json. It never makes a mark and never words one that is
## not on the record. A story card's private marks (a sick parent, a birth) are
## not here: those cards never touch a player shown under his real name.

## How a saved reason opens, by what kind of thing it was. `open` is matched
## against the start of the reason, so a card's own words can follow it.
const KINDS := {
	# Your word to him: every broken promise (GameState._after_match,
	# _dev_promise_break, Promises._card_settle).
	"word": ["You promised him ", "You broke your promise to give him ", "You broke your word on his "],
	# The captaincy (GameState.set_captaincy).
	"captaincy": ["You took the armband off him", "You made him share the captaincy", "You passed him over for the captaincy"],
	# A final he missed by your call (the cards marked a scar).
	"final": ["You left him out of the final", "You ruled him out of a final", "You didn't risk him in the Grand Final"],
}
## The mark a fit man takes when a final is played without him (modifiers.json):
## it fades slowly, so it can outlast the season.
const LEFT_OUT_MARK := "dropped_final"
## That mark in the words a card uses.
const LEFT_OUT_DID := "left him out of a final"


## His newest mark of `kind` from a season before `year`:
## {"did", "year", "when", "ago"}, or {} when he has none.
## did: what you did, as the record has it, without the "You".
static func of(rel: Dictionary, pid: String, kind: String, year: int) -> Dictionary:
	var key := Opinion.player_key(pid)
	var out := {}
	for r in Opinion.reasons(rel, key):
		if int(r.get("d", 0)) >= 0 or int(r.get("y", year)) >= year:
			continue
		var why := str(r.get("why", ""))
		for open in KINDS.get(kind, []):
			if why.begins_with(str(open)):
				out = _mark(why.trim_prefix("You "), r, year)
				break
		if not out.is_empty():
			break
	if kind == "final":
		for m in Opinion.mods(rel, key):
			if str((m as Dictionary).get("k", "")) == LEFT_OUT_MARK and int(m.get("y", year)) < year \
					and int(m.get("y", 0)) > int(out.get("year", 0)):
				out = _mark(LEFT_OUT_DID, m, year)
	return out


## One saved mark as the cards read it.
static func _mark(did: String, r: Dictionary, year: int) -> Dictionary:
	var y := int(r.get("y", 0))
	return {"did": did, "year": y, "when": when_words(str(r.get("w", "")), y), "ago": year - y}


## When it happened, as a thing he hasn't forgotten: "Round 5, 2027".
static func when_words(label: String, year: int) -> String:
	if label.ends_with("Round") or label.begins_with("Round "):
		return "%s, %d" % [label, year]
	if label == "Pre-season":
		return "the %d pre-season" % year
	if label == "Off-season" or label == "":
		return str(year)
	return "the %d finals" % year


## The cards' facts for one player (StoryDeck.PLAYER_FACTS): for each kind,
## old_<kind>_ago (0 when there is nothing), _did, _when and _year.
static func facts(rel: Dictionary, pid: String, year: int) -> Dictionary:
	var out := {}
	for kind in KINDS:
		var g := of(rel, pid, str(kind), year)
		out["old_%s_ago" % kind] = int(g.get("ago", 0))
		out["old_%s_did" % kind] = str(g.get("did", ""))
		out["old_%s_when" % kind] = str(g.get("when", ""))
		out["old_%s_year" % kind] = int(g.get("year", 0))
	return out
