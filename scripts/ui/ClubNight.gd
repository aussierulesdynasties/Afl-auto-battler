class_name ClubNight
extends RefCounted
## Your club's best-and-fairest night, after the match that ends your season
## (awards season spec 4.5): an elimination final, the Grand Final, or Round 24
## when you missed the finals (then after AFL Awards night, never before it).
## Its state sits with the other nights', in GameState.awards_nights:
##   "club": "due" (your season just ended, not yet opened), "opened" (left part
##       way) or "done" (seen or skipped to the end); absent until it comes;
##   "club_at": the count's place while it is left part way;
##   "club_rows": your club's top three as they stood when your season ended
##       (no later game changes your club's votes, so the close agrees);
##   "club_weeks": the finals weeks played when it came;
##   "club_code": the club whose night it is. A coach who has left that club
##       since (poached or sacked when the season closed, then hired) has none.
## The night waits for its week: once the next finals week is played it counts
## as skipped (spec 8), and the season review replays it. After the Grand Final
## it waits until the next season. A season with no AFL Awards night (an older
## save already in the finals) never has one: its post-season night keeps your
## club's award. A coach with no club (sacked) has none. Presentation only:
## nothing here touches a vote.


## The night's state this season: "due", "opened", "done", or "" before it came.
static func state() -> String:
	if not _ours():
		return ""
	return str(GameState.awards_nights.get("club", ""))


## Whether the nights on record are this season's, and their club night (if
## any) is the club you coach now.
static func _ours() -> bool:
	var n: Dictionary = GameState.awards_nights
	return int(n.get("year", 0)) == GameState.season_year \
			and str(n.get("club_code", GameState.my_club)) == GameState.my_club


## Whether `club`'s season is over in `s`: the Grand Final played, out of the
## finals, or the home-and-away season done without a place in them.
static func season_ended(s: Season, club: String) -> bool:
	if s == null or club == "" or not s.is_regular_done():
		return false
	if s.is_season_over():
		return true
	if s.finals.is_empty():
		# Round 24 just counted: the finals are made ready at the next week.
		return not s.finals_top(YearEvents.finals_banned(GameState)).has(club)
	return not (s.finals.get("top", []) as Array).has(club) or s.finals_eliminated(club)


## Whether the night should be marked due now for season `y`: a season with AFL
## Awards night, your season just over, a club to coach, not marked yet.
static func arrives(s: Season, nights: Dictionary, y: int, club: String) -> bool:
	return int(nights.get("year", 0)) == y and not nights.has("club") and club != "" \
			and not GameState.is_sacked() and season_ended(s, club)


## While the night waits (due, or left part way) in its week, with a club to
## coach.
static func due() -> bool:
	if state() not in ["due", "opened"] or GameState.my_club == "" or GameState.is_sacked():
		return false
	var s: Season = GameState.season
	return s != null and (s.finals.get("weeks", []) as Array).size() \
			== int(GameState.awards_nights.get("club_weeks", 0))


## Whether the hub opens it by itself: due, never opened, and the league's
## nights of the same week (AFL Awards night, Brownlow night) seen or skipped.
static func opens_itself() -> bool:
	return due() and state() == "due" and not AwardsNight.due() and not BrownlowNight.due()


## Whether season `y` had its club night (due, opened, done or passed by): then
## the post-season night leaves your club's award out.
static func came(y: int) -> bool:
	var n: Dictionary = GameState.awards_nights
	return int(n.get("year", 0)) == y and n.has("club") \
			and str(n.get("club_code", GameState.my_club)) == GameState.my_club


## Your club's top three for the night: as kept when it came, else the
## season's (an older save).
static func rows() -> Array:
	var n: Dictionary = GameState.awards_nights
	if _ours() and n.has("club_rows"):
		return n["club_rows"]
	var bf: Dictionary = GameState.season_awards.get("best_and_fairest", {})
	return bf.get(GameState.my_club, [])


## The season the night belongs to.
static func year() -> int:
	return int(GameState.awards_nights.get("year", GameState.season_year))


## Marks the night opened (the hub opens it by itself only once).
static func opened() -> void:
	if state() == "due":
		GameState.awards_nights["club"] = "opened"
		GameState.mark_dirty()


## Marks the night done and forgets its place.
static func finished() -> void:
	if state() == "":
		return
	GameState.awards_nights["club"] = "done"
	GameState.awards_nights.erase("club_at")
	GameState.mark_dirty()
