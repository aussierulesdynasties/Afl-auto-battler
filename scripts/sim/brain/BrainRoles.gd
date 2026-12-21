class_name BrainRoles
extends RefCounted
## Which part each man plays at a centre ball-up, and whom a mid goes head to
## head with (TODO row 232, DIR-2026-12-13-ROLES17, DIR-2026-12-13-MIDROLES,
## DIR-2026-12-13-FWDROLES, DIR-2026-12-13-DEFROLES). Pure static functions:
## everything comes in as arguments, so matches played side by side share
## nothing.
##
## A man's roles are the game's own (player["roles"], the director's list:
## [first] or [first, second]). Each line has its own: five for the six
## forwards (FORWARD_PARTS), five for the six backs (BACK_PARTS), and three for
## the three mids in the square:
## - Inside mid: goes in, gets the ground ball, and scrubs a quick kick or
##   feeds the playmaker;
## - Playmaker: holds off the pack and takes the ball on the run;
## - Defensive mid: head to head with the other side's best mid, and puts his
##   body in the way for his own ball winners.
## A man plays his first role. His second fills a hole (DIR-2026-12-13-SECOND):
## when nobody in his line has a part and one of them holds it second, he plays
## it, so long as another man still has the one he leaves. A man whose first
## role is no part in his line plays his second if that is one.
## A man with no such role (a generated player has none yet, and a mid can be
## named in the forward line) has no part, "", and plays his position as he did
## before there were roles. A utility the director lets play forward, with no
## forward role of his own, is a General forward there, as Nick Daicos is
## (DIR-2026-12-13-ROLES17); he named no role for one playing back.
## A ruck's part goes by the first of his roles that is a ruck's
## (ruck_part_of, DIR-2026-12-13-RUCKTYPES): a Tap ruck blocks, a Mobile ruck
## goes in as an Inside mid does, a Power ruck holds the other ruck off and
## tackles.
##
## The other side's best mid is the highest rated (Rating.ovr) of their three
## who is not a Defensive mid himself: two taggers do not tag each other (the
## builder's reading). With two Defensive mids on one side the one with more
## Pressure takes the best and the other the next.

const INSIDE := "Inside mid"
const PLAYMAKER := "Playmaker"
const DEFENSIVE := "Defensive mid"
const WING := "Wing"
## The three parts in the square, in the order a hole is filled: somebody to win
## it, somebody to run with it, somebody on their best man.
const PARTS := [INSIDE, PLAYMAKER, DEFENSIVE]
const MIDS := ["C", "IL", "IR"]
## The forwards' parts and the backs', in the order he listed them, which is the order a hole
## is filled.
const KEY_FORWARD := "Key forward"
const GENERAL := "General forward"
const HIGH_HALF := "High half forward"
const PRESSURE := "Pressure forward"
const SNEAK := "Goal sneak"
const FORWARD_PARTS := [KEY_FORWARD, GENERAL, HIGH_HALF, PRESSURE, SNEAK]
const KEY_DEFENDER := "Key defender"
const DASHING := "Dashing half back"
const INTERCEPTOR := "Interceptor"
const LOCKDOWN := "Lockdown small defender"
const DISTRIBUTOR := "Distributor"
const BACK_PARTS := [KEY_DEFENDER, DASHING, INTERCEPTOR, LOCKDOWN, DISTRIBUTOR]
const TAP := "Tap ruck"
const MOBILE := "Mobile ruck"
const POWER := "Power ruck"
## What each ruck plays like once the ball has been hit.
const RUCK_PARTS := {TAP: TAP, MOBILE: INSIDE, POWER: POWER}


## `player`'s roles, [] for a man with none.
static func roles_of(player: Dictionary) -> Array:
	var roles = player.get("roles", [])
	return roles if roles is Array else []


## The part each of the three mids plays: slot -> one of PARTS, or "".
## `by_slot` is slot -> player.
static func parts_of(by_slot: Dictionary) -> Dictionary:
	return _parts_in(by_slot, MIDS, PARTS)


## The part each of the six forwards plays, and each of the six backs: slot -> one of
## FORWARD_PARTS or BACK_PARTS, or "".
static func line_parts_of(by_slot: Dictionary) -> Dictionary:
	var out := _parts_in(by_slot, BrainCentreSetup.FORWARDS, FORWARD_PARTS)
	for slot in out:
		var man: Dictionary = by_slot.get(slot, {})
		var lines = man.get("utility", [])
		if out[slot] == "" and not roles_of(man).is_empty() and lines is Array and lines.has("FWD"):
			out[slot] = GENERAL
	out.merge(_parts_in(by_slot, BrainCentreSetup.BACKS, BACK_PARTS))
	return out


## The part of `parts` each man in `slots` plays, his second role filling a hole.
static func _parts_in(by_slot: Dictionary, slots: Array, parts: Array) -> Dictionary:
	var out := {}
	for slot in slots:
		out[slot] = ""
		for role in roles_of(by_slot.get(slot, {})):
			if out[slot] == "" and parts.has(role):
				out[slot] = role
	for part in parts:
		if out.values().has(part):
			continue
		for slot in slots:
			var roles := roles_of(by_slot.get(slot, {}))
			if roles.size() > 1 and roles[1] == part and out.values().count(out[slot]) > 1:
				out[slot] = part
				break
	return out


## The part a side's ruck plays once the ball has been hit, out of the first of his roles that
## is a ruck's; "" for a man with none.
static func ruck_part_of(player: Dictionary) -> String:
	for role in roles_of(player):
		if RUCK_PARTS.has(role):
			return RUCK_PARTS[role]
	return ""


## Whom each of one side's three minds, slot -> the other side's slot: its
## Defensive mids take the other side's best; a man a Defensive mid has picked
## out minds him back; the rest take who is left, the man in the position
## opposite first (`opposite`, slot -> slot). {} when neither side has a part.
static func minded(mine: Dictionary, theirs: Dictionary, opposite: Dictionary) -> Dictionary:
	var parts := parts_of(mine)
	var their_parts := parts_of(theirs)
	if parts.values().count("") == MIDS.size() and their_parts.values().count("") == MIDS.size():
		return {}
	var out := _tags(parts, mine, their_parts, theirs)
	var back := _tags(their_parts, theirs, parts, mine)
	for slot in back:
		if not out.has(back[slot]) and not out.values().has(slot):
			out[back[slot]] = slot
	for pass_opposite in [true, false]:
		for slot in MIDS:
			if out.has(slot):
				continue
			for his in ([opposite[slot]] if pass_opposite else MIDS):
				if not out.values().has(his):
					out[slot] = his
					break
	return out


## The man each Defensive mid of a side picks out: slot -> the other side's slot.
static func _tags(parts: Dictionary, mine: Dictionary, their_parts: Dictionary, theirs: Dictionary) -> Dictionary:
	var taggers: Array = MIDS.filter(func(s): return parts[s] == DEFENSIVE)
	taggers.sort_custom(func(a, b): return _pressure(mine[a]) > _pressure(mine[b]))
	var stars: Array = MIDS.filter(func(s): return their_parts[s] != DEFENSIVE)
	stars.sort_custom(func(a, b): return _ovr(theirs[a]) > _ovr(theirs[b]))
	var out := {}
	for k in mini(taggers.size(), stars.size()):
		out[taggers[k]] = stars[k]
	return out


static func _pressure(player: Dictionary) -> float:
	return float((player.get("attr", {}) as Dictionary).get("pressure", 0.0))


static func _ovr(player: Dictionary) -> float:
	return float(Rating.ovr(player, 0))
