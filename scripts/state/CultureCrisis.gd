class_name CultureCrisis
extends RefCounted
## The culture crisis (TODO row 214; director 2026-12-31, his words in
## docs/DIRECTOR_BIBLE.md): "a major culture failure should trigger massive media
## witch hunt and board pressure and player exodus / But throughout that, you will
## be given opportunities to win back the team / Like a probation period where
## everything must go right / "Full support of the board", the infamous kiss of
## death."
##
## The spark is the club's culture falling to its lowest band (Culture.BANDS):
## a divided group, or one that has let its standards slip. From there it is an
## arc (data/arcs/coach_arcs.json, "culture_crisis") that lasts the rest of the
## season. Every week of it the papers run a headline and the board cools. To keep
## the job you must do what he set for a club like yours: a rebuilding club
## finishes tenth or better, a club in between wins a final, a contender makes the
## Grand Final. Miss it and you are sacked, whatever the board's patience says.
##
## GameState asks verdict() when the board judges the season.

## The arc's id.
const ID := "culture_crisis"
## The arcs about your job or the press that a crisis replaces while it runs.
const REPLACES := ["hot_seat", "board_feud", "media_darling"]
## Where a rebuilding club must finish.
const REBUILD_PLACE := 10
## Board confidence lost each week of it.
const WEEKLY_BOARD := -1
## The board's confidence after you keep the job, at least.
const KEPT_BOARD := 55
## The culture strand that failed comes back to at least this when you keep the job.
const KEPT_CULTURE := -10
## Players who think this little of you ask to go when the crisis ends badly, this many at most.
const EXODUS_OPINION := 35
const EXODUS_MAX := 4
## The papers and the talkback, one a week, in turn. About the club and you, never about a player.
const HEADLINES := [
	"Talkback spent the whole morning on {club} and the coach.",
	"{journalist} says {club}'s coach has lost the players.",
	"The cameras are camped outside {club} training.",
	"{journalist} asks who at {club} is in charge.",
	"{club} are on the back page again, and it isn't about footy.",
	"{journalist} has a list of coaches who could take over at {club}.",
	"Every footy show led with {club} this week.",
	"{journalist} says the {club} job will be open by the end of the season.",
]


## The running crisis's record in the arcs' state, or {}.
static func record(gs) -> Dictionary:
	if str(gs.my_club) == "" or not (gs.coach_arcs is Dictionary) or (gs.coach_arcs as Dictionary).is_empty():
		return {}
	return (ClubArcs._st(gs)["active"] as Dictionary).get(ID, {})


## Is one running?
static func on(gs) -> bool:
	return not record(gs).is_empty()


## The strand in its lowest band, "together" before "standards", or "".
static func spark(gs) -> String:
	for pair in [["together", "split"], ["standards", "slack"]]:
		if Culture.band_key(str(pair[0]), Culture.value(gs.relations, str(gs.my_club), str(pair[0]))) == str(pair[1]):
			return str(pair[0])
	return ""


## Is this his first season at a club he moved to? The clubs that hire a sacked
## coach are often divided already, and that is the last coach's mess, not his. A
## career's first club starts level, so there it can come in the first season.
static func first_year_there(gs) -> bool:
	var clubs: Array = (gs.coach_arcs.get("coach", {}) as Dictionary).get("clubs", [])
	return clubs.size() > 1 and str(clubs[-1].get("code", "")) == str(gs.my_club) and int(clubs[-1].get("from", 0)) == int(gs.season_year)


## What starts it and what it will take: {"mem": ...}, or {} when culture holds.
static func trigger(gs, tr: Dictionary, ctx: Dictionary, season_start: bool) -> Dictionary:
	var rd := int((ctx["club"] as Dictionary).get("round", 0))
	if season_start or str(ctx["phase"]) != "regular" or rd < int(tr.get("round_min", 2)) or rd > int(tr.get("round_max", 14)):
		return {}
	if first_year_there(gs):
		return {}
	var strand := spark(gs)
	if strand == "":
		return {}
	var goal := goal_for(str(gs.club_phase(str(gs.my_club))), gs.season.clubs.size(), gs.season.finalists())
	return {"mem": {"strand": strand, "goal": goal, "crisis_goal": goal_words(goal),
			"crisis_spark": "a divided group" if strand == "together" else "a group that has let its standards slip"}}


## Clears the way for it: the arcs it replaces stop where they stand, with no ending of their own.
static func clear_way(gs, st: Dictionary) -> void:
	for id in REPLACES:
		if (st["active"] as Dictionary).has(id):
			CoachArcs.log_line(st, int(gs.season_year), ClubArcs._label(gs), str(id), "(overtaken by the culture crisis)")
			CoachArcs.finish(st, str(id), "overtaken", int(gs.season_year))


## What a club of this phase must do: {"key": "place", "place": n}, {"key": "win_final"}
## or {"key": "grand_final"}. A small league of the past has fewer places in its
## finals, so there a rebuilding club must make them.
static func goal_for(phase: String, clubs: int, finalists: int) -> Dictionary:
	match phase:
		"contending":
			return {"key": "grand_final"}
		"rebuilding":
			return {"key": "place", "place": REBUILD_PLACE if clubs >= 16 else mini(REBUILD_PLACE, finalists)}
	return {"key": "win_final"}


## The goal as a coach says it: "finish 10th or better".
static func goal_words(goal: Dictionary) -> String:
	match str(goal.get("key", "")):
		"grand_final":
			return "make the Grand Final"
		"place":
			return "finish %s or better" % Almanac.ordinal(int(goal["place"]))
	return "win a final"


## Has the club done it, from its ladder place and its finals ("slots": {"W_WC1": code, ...})?
static func met(goal: Dictionary, club: String, position: int, finals: Dictionary) -> bool:
	match str(goal.get("key", "")):
		"place":
			return position > 0 and position <= int(goal["place"])
		"grand_final":
			return club in [str(finals.get("premier", "")), str(finals.get("runner_up", ""))]
	var slots: Dictionary = finals.get("slots", {})
	for k in slots:
		if str(k).begins_with("W_") and str(slots[k]) == club:
			return true
	return false


## A week of it: a headline, and the board cools. Not the week it starts, whose card says it.
static func week(gs) -> void:
	var rec := record(gs)
	if rec.is_empty() or is_verdict_in(rec) or gs.season.is_season_over():
		return
	var n: int = gs.story_week() - int(rec.get("start_w", 0))
	if n <= 0 or int(rec.get("last_headline", 0)) == gs.story_week():
		return
	rec["last_headline"] = gs.story_week()
	if not _played_out(gs):
		var facts := {"club": GameDB.club_name(str(gs.my_club)), "journalist": str((ClubArcs._st(gs)["people"] as Dictionary).get("journalist", "The papers"))}
		gs.add_news(ClubArcs.NEWS_KIND, StoryEngine.fill(str(HEADLINES[(n - 1) % HEADLINES.size()]), facts))
	if not gs.board.is_empty():
		gs.board["confidence"] = clampi(gs.board_confidence() + WEEKLY_BOARD, 0, 100)


## The finals are on without you: there is no training for the cameras to camp outside.
static func _played_out(gs) -> bool:
	var top: Array = gs.season.finals.get("top", [])
	var club := str(gs.my_club)
	return not top.is_empty() and (not top.has(club) or gs.season.finals_eliminated(club))


## Has the season already settled it?
static func is_verdict_in(rec: Dictionary) -> bool:
	var f: Dictionary = rec.get("flags", {})
	return f.has("kept") or f.has("lost")


## You ask the president what it will take: he tells you, and it is on the record.
static func told(gs) -> String:
	var rec := record(gs)
	if rec.is_empty():
		return ""
	rec["flags"]["told"] = gs.story_week()
	return "%s says it plainly: %s, or you're gone." % [str((ClubArcs._st(gs)["people"] as Dictionary).get("chairman", "The president")),
			str((rec["mem"] as Dictionary).get("crisis_goal", ""))]


## The season is over (GameState._board_season_end): "" with no crisis, "kept" when
## you did it, "lost" when you did not. Kept, the group is with you again and some
## who asked out change their minds; lost, more of the men who don't like you want out.
static func verdict(gs) -> String:
	var rec := record(gs)
	if rec.is_empty() or is_verdict_in(rec):
		return ""
	var mem: Dictionary = rec["mem"]
	var out := "kept" if met(mem["goal"], str(gs.my_club), gs.my_position(), gs.season.finals) else "lost"
	rec["flags"][out] = gs.story_week()
	if out == "kept":
		_won_back(gs, rec)
	else:
		_walk_out(gs)
	return out


## The group is yours again: the strand that failed lifts out of its low bands, and
## each man who asked out in the crisis may stay, by what he thinks of you now.
static func _won_back(gs, rec: Dictionary) -> void:
	var strand := str((rec["mem"] as Dictionary)["strand"])
	while Culture.value(gs.relations, str(gs.my_club), strand) < KEPT_CULTURE:
		var before := Culture.value(gs.relations, str(gs.my_club), strand)
		Culture.change(gs.relations, str(gs.my_club), strand, mini(Culture.STEP_MAX, KEPT_CULTURE - before),
				"You won the group back", int(gs.season_year), "Season end")
		if Culture.value(gs.relations, str(gs.my_club), strand) == before:
			break
	for p in gs.my_list:
		if int(p.get("crisis_out", 0)) != int(gs.season_year):
			continue
		if TradeRequests.roll(int(gs.season_year), str(p["id"]), "crisis") * 100.0 < float(Factions.opinion_of(gs, p, true)):
			p.erase("faction_out")
			gs.add_news(ClubArcs.NEWS_KIND, "%s wanted out, and has changed his mind." % GameDB.player_display_name(p))


## It ended badly: the men who think least of you ask to go.
static func _walk_out(gs) -> void:
	var going: Array = gs.my_list.filter(func(p): return may_ask_out(gs, p) and Factions.opinion_of(gs, p, true) <= EXODUS_OPINION)
	going.sort_custom(func(a, b):
		var oa := Factions.opinion_of(gs, a, true)
		var ob := Factions.opinion_of(gs, b, true)
		return oa < ob if oa != ob else str(a["id"]) < str(b["id"]))
	for p in going.slice(0, EXODUS_MAX):
		ask_out(gs, p)


## Can he ask for a trade at the season's end: under contract beyond it, not on his
## first deal (row 225), and not already asking?
static func may_ask_out(gs, p: Dictionary) -> bool:
	return int(p.get("contract_years", 1)) > 1 and not TradeRequests.first_contract(p, int(gs.season_year)) \
			and int(p.get("faction_out", 0)) != int(gs.season_year)


## He will ask for a trade when the season ends (GameState._collect_trade_requests).
static func ask_out(gs, p: Dictionary) -> void:
	p["faction_out"] = int(gs.season_year)
	p["crisis_out"] = int(gs.season_year)


## Another man follows one you let go: the one who thinks least of you of those who can ask. His name, or "".
static func follow(gs, first_id: String) -> String:
	var best := {}
	for p in gs.my_list:
		if str(p["id"]) == first_id or not may_ask_out(gs, p):
			continue
		if best.is_empty() or Factions.opinion_of(gs, p, true) < Factions.opinion_of(gs, best, true):
			best = p
	if best.is_empty():
		return ""
	ask_out(gs, best)
	return GameDB.player_display_name(best)
