class_name BrownlowNight
extends RefCounted
## Brownlow night, in Grand Final week (awards season spec 4.4). Its state sits
## with AFL Awards night's, in GameState.awards_nights:
##   "brownlow": "due" (the week began, not yet opened), "opened" (left part way)
##       or "done" (seen or skipped to the end); absent until its week begins;
##   "brownlow_at": the count's place while it is left part way.
## The night is due from the start of Grand Final week until the Grand Final is
## played; passed by unopened, it counts as skipped (spec 8): the season review
## replays it and Stats shows its result. A season with no AFL Awards night (an
## older save already in the finals) never has one: its post-season night keeps
## the Brownlow. Presentation only: nothing here touches a vote.


## The night's state this season: "due", "opened", "done", or "" before its week.
static func state() -> String:
	var n: Dictionary = GameState.awards_nights
	if int(n.get("year", 0)) != GameState.season_year:
		return ""
	return str(n.get("brownlow", ""))


## Whether Grand Final week is under way and its Grand Final not yet played
## (a drawn one's replay week included: the night was that first week's).
static func gf_week(s: Season) -> bool:
	if s == null or s.finals.is_empty() or s.is_season_over():
		return false
	return int(s.finals.get("week", 0)) == s.finals_weeks() and not gf_played(s)


## Whether a Grand Final has been played this season (a draw counts).
static func gf_played(s: Season) -> bool:
	if s == null or s.finals.is_empty():
		return false
	for wk in s.finals.get("weeks", []):
		for res in wk:
			if str((res as Dictionary).get("tag", "")) == "GF":
				return true
	return false


## Whether the week has come for season `y`'s night and it should be marked due:
## a season with AFL Awards night, in Grand Final week, not marked yet.
static func arrives(s: Season, nights: Dictionary, y: int) -> bool:
	return int(nights.get("year", 0)) == y and not nights.has("brownlow") and gf_week(s)


## While the night waits (due, or left part way) in its week.
static func due() -> bool:
	return state() in ["due", "opened"] and gf_week(GameState.season)


## Whether the hub opens it by itself: due and never opened.
static func opens_itself() -> bool:
	return due() and state() == "due"


## Whether season `y` had its Brownlow night (due, opened, done or passed by):
## then the post-season night leaves the Brownlow out.
static func came(y: int) -> bool:
	var n: Dictionary = GameState.awards_nights
	return int(n.get("year", 0)) == y and n.has("brownlow")


## Whether the Brownlow's result is out: its night seen or skipped to the end,
## or its week passed by with the Grand Final played.
static func result_out() -> bool:
	var st := state()
	return st == "done" or (st != "" and gf_played(GameState.season)) \
			or (GameState.season != null and GameState.season.is_season_over())


## Marks the night opened (the hub opens it by itself only once).
static func opened() -> void:
	if state() == "due":
		GameState.awards_nights["brownlow"] = "opened"
		GameState.mark_dirty()


## Marks the night done and forgets its place.
static func finished() -> void:
	if state() == "":
		return
	GameState.awards_nights["brownlow"] = "done"
	GameState.awards_nights.erase("brownlow_at")
	GameState.mark_dirty()
