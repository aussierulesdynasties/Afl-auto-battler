class_name GoodYears
extends RefCounted
## Good years with a coach last (director 2026-12-31, "No player ever liked their coach
## enough is the bug", then "Build it"). Every good mark used to fade while a broken
## promise stayed for good, so nobody ever came to love his coach. Now, when a season
## closes, every player who was a regular that season thinks a bit more of his coach for
## good, and so does every player who won the flag with him. At every club, by the same
## rules (Opinion.grow; sizes in data/relations/modifiers.json: good_years, flag_together).
##
## The marks belong to the coach they were earned under: they go when he leaves, and
## when the player changes clubs (Opinion.drop_other_clubs).

const SEASONS := "good_years"
const FLAGS := "flag_together"
## The coach's name on a mark when he is you.
const YOU := "you"


## Who coaches `club`: "you", a coach's id, or "" while the job is open.
static func coach_of(gs, club: String) -> String:
	return YOU if club == str(gs.my_club) else str(_seats(gs).get(club, ""))


## Every club's senior coach, club -> his id.
static func _seats(gs) -> Dictionary:
	var out := {}
	for cid in gs.coaches:
		var c: Dictionary = gs.coaches[cid]
		if str(c.get("status", "")) == "club" and str(c.get("job", "")) == "SC":
			out[str(c.get("club", ""))] = str(cid)
	return out


## The season is over: this one counts. Before TemperTurns.season_end, which reads it.
static func season_end(gs) -> void:
	drop_old_coaches(gs)
	var year := int(gs.season_year)
	var seats := _seats(gs)
	var winners := {}
	for id in gs.premiership_side():
		winners[str(id)] = true
	for code in gs.season.lists:
		var club := str(code)
		if club == str(gs.my_club) and ClubMoves.just_arrived(gs):
			continue   # the season was the coach before you's
		var coach := YOU if club == str(gs.my_club) else str(seats.get(club, ""))
		for p in gs.season.lists[code]:
			var id := str(p["id"])
			var key := Opinion.player_key(id)
			var size := Temperament.scale(p, "backed")
			if TemperTurns.regular(p, club, year, int(gs.season_games(id)), 1):
				Opinion.grow(gs.relations, key, SEASONS, year, "Off-season", club, size, coach, why)
			if winners.has(id) and club == str(gs.premier()):
				Opinion.grow(gs.relations, key, FLAGS, year, "Off-season", club, size, coach, why)


## A new coach starts with none of the old one's good years.
static func drop_old_coaches(gs) -> void:
	var seats := _seats(gs)
	seats[str(gs.my_club)] = YOU
	for key in gs.relations:
		var e: Variant = gs.relations[key]
		if not (e is Dictionary) or not ((e as Dictionary).get("mods") is Array):
			continue
		var kept: Array = (e["mods"] as Array).filter(func(m): return not [SEASONS, FLAGS].has(str(m.get("k", ""))) \
				or str(seats.get(str(m.get("c", "")), "")) == str(m.get("src", "")))
		if kept.is_empty():
			(e as Dictionary).erase("mods")
		elif kept.size() < (e["mods"] as Array).size():
			e["mods"] = kept


## Mark `k` in words, for `n` seasons or flags.
static func why(k: String, n: int) -> String:
	if k == SEASONS:
		return "You picked him regularly for %s" % ("a season" if n == 1 else "%s seasons" % MatchNotes.count_word(n))
	return "You won %s together" % ("a flag" if n == 1 else "%s flags" % MatchNotes.count_word(n))
