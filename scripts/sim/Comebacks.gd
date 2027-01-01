class_name Comebacks
extends RefCounted
## A player let go who never asked to leave, and who later plays for the same
## coach again (director 2026-12-31: "a very mild relationship hit, more hurt
## feelings than actually angry"). He thinks a little less of the coach who
## traded or delisted him, and it fades over his first weeks back: the mark
## "let_go" in data/relations/modifiers.json. Its size is the same for every
## player, so it stays mild with a fiery one; his temperament only sets how
## long he holds it, as with every other mark.
##
## Every club and every coach by the same rule, read from the record of why he
## left (Departures.gd). A player who asked for the trade, or left by his own
## choice, has nothing to be hurt about. Neither has one whose old coach has
## gone, nor one from a save older than the record. It is felt once for each time
## he is let go. `gs` is GameState.

## The mark (Opinion.def).
const MARK := "let_go"
## The ways of leaving that were the coach's call.
const HIS_CALL := ["traded", "delisted"]
## What the coach did, by how the player left.
const DID := {
	"traded": "traded {who} to {to} in {year}",
	"delisted": "delisted {who} in {year}",
}
## The mark's reason on his page.
const WHY := "You {did}, and he is still a little hurt"
## His page before he comes back.
const PAGE := "{name} is still a little hurt that you {did}."
## The news when he comes back to the club he left, and when he joins you at another.
const NEWS_BACK := "{name} is back at {club}, but he is still a little hurt that you {did}."
const NEWS_JOINS := "{name} joins {club}, but he is still a little hurt that you {did}."


## Who coaches `club`: Departures.YOU, his cid, or "" with nobody in the job.
static func coach_of(gs, club: String) -> String:
	if club == str(gs.my_club):
		return Departures.YOU if club != "" else ""
	return str(Coaches.staff(gs.coaches, club).get("SC", ""))


## The departure `coach` still has to answer for with this player, {} for none:
## the last time he left him, when that was the coach's call, the player had not
## asked to go, and he has not been back since.
static func owed(facts: Dictionary, id: String, coach: String) -> Dictionary:
	if coach == "" or coach == Departures.CLUB:
		return {}
	var last := {}
	for d in Departures.all(facts, id):
		if str(d["coach"]) == coach:
			last = d
	if last.is_empty() or not HIS_CALL.has(str(last["how"])) or str(last["asked"]) != "" \
			or bool(last["own"]) or int(last["back"]) > 0:
		return {}
	return last


## He joins `club` (GameState._join, and the rollover for a drafted one), before
## the record is told where he went: if its coach is the one who let him go, he
## takes the mark. Yours is news. Returns whether he took it.
static func joins(gs, club: String, p: Dictionary) -> bool:
	var id := str(p.get("id", ""))
	var coach := coach_of(gs, club)
	_keep_only(gs.relations.get(Opinion.player_key(id), {}), func(_club): return coach)
	var left := owed(gs.career_facts, id, coach)
	if left.is_empty():
		return false
	var year := int(gs.season_year)
	Departures.came_back(gs.career_facts, id, coach, year)
	var when := str(gs._left_when())
	var yours := coach == Departures.YOU
	var name := GameDB.player_display_name(p)
	Opinion.add(gs.relations, Opinion.player_key(id), MARK, year, when if when != "" else "Off-season", club, 1.0, coach,
			Temperament.scale(p, "decay"), said(WHY, left, name) if yours else "")
	if yours:
		gs.add_news("club", said(NEWS_BACK if club == str(left["club"]) else NEWS_JOINS, left, name, GameDB.club_name(club)))
	return true


## The line on the page of a player who is not yours, "" when there is nothing
## between you.
static func page_line(gs, p: Dictionary) -> String:
	var left := owed(gs.career_facts, str(p.get("id", "")), coach_of(gs, str(gs.my_club)))
	return "" if left.is_empty() else said(PAGE, left, GameDB.player_display_name(p))


## A line filled in for one departure.
static func said(line: String, left: Dictionary, name: String, club := "") -> String:
	# His name once: where the line opens with it, "him" can only be him.
	var did := str(DID[str(left["how"])]).format({"who": "him" if line.begins_with("{name}") else name, "to": GameDB.club_name(str(left["to"])), "year": int(left["y"])})
	return line.format({"did": did}).format({"name": name, "club": club})


## Coaches have changed clubs. A new coach did not let the player go, so a mark
## left by the one before him is gone. One who takes over a club that already has
## a player he once let go starts level with him: they are together again and
## nobody brought him back, so it can't come up years later. Once a round, and
## whenever you take a job.
static func new_coaches(gs) -> void:
	var seats := {}
	var coach_at := func(club: String) -> String:
		if not seats.has(club):
			seats[club] = coach_of(gs, club)
		return seats[club]
	for key in gs.relations:
		_keep_only(gs.relations[key], coach_at)
	if gs.season == null:
		return
	for club in gs.season.lists:
		var coach: String = coach_at.call(str(club))
		for p in gs.season.lists[club]:
			var id := str(p["id"])
			if gs.career_facts.has(id) and not owed(gs.career_facts, id, coach).is_empty():
				Departures.came_back(gs.career_facts, id, coach, int(gs.season_year))


## Of one player's opinion, only the marks of this kind left by the coach he has
## now: `coach_at` is Callable(club) -> that coach.
static func _keep_only(e: Variant, coach_at: Callable) -> void:
	if not (e is Dictionary) or not ((e as Dictionary).get("mods") is Array):
		return
	var list: Array = (e as Dictionary)["mods"]
	var kept := list.filter(func(m): return str(m.get("k", "")) != MARK \
			or str(coach_at.call(str(m.get("c", "")))) == str(m.get("src", "")))
	if kept.is_empty():
		(e as Dictionary).erase("mods")
	elif kept.size() < list.size():
		(e as Dictionary)["mods"] = kept
