class_name BoardPitch
extends RefCounted
## The off-season pitch to the board (row 195; director 2026-12-12 and 2026-12-13): ask for
## ASK more to spend on football for one season. The chance is the board's confidence. A yes
## raises that season's goal to one better than last season's finish, and by one step at the
## least (ClubLife.raised); a no costs REFUSED confidence.
## Once an off-season, until the National Draft starts. Every club by the same rule:
## - a rival's board keeps the same score as yours ("Same score as yours"): it starts at the
##   same figure, moves on the same results by the same steps, and starts again with a new
##   senior coach, as yours does when you take a new club;
## - a rival asks only when the money is what pays for its next department step ("When it
##   buys a step").
##
## `gs.board_pitch`: {"boards": {rival: {"conf", "losing", "warned", "poor", "coach"}},
## "asked": {club: {"year": the season the money is for, "yes", "chance",
## "least": the least goal a yes asks for}}}.

## What a club asks for, in 2027 dollars.
const ASK := 500000
## What a refusal costs in confidence.
const REFUSED := 5


## `club`'s board: yours is the board itself, a rival's its own entry.
static func confidence(gs, club: String) -> int:
	return gs.board_confidence() if club == str(gs.my_club) else int(rival_board(gs, club)["conf"])


## A rival's board as it stands, new for a club that has none or has changed its senior coach.
static func rival_board(gs, club: String) -> Dictionary:
	var sc := "" if gs.coaches.is_empty() else str(Coaches.staff(gs.coaches, club).get("SC", ""))
	var b: Dictionary = (gs.board_pitch.get("boards", {}) as Dictionary).get(club, {})
	if not b.is_empty() and str(b.get("coach", "")) == sc:
		return b
	return {"conf": ClubLife.START_CONFIDENCE, "losing": 0, "warned": false, "poor": 0, "coach": sc}


## Keeps a rival's board.
static func _keep(gs, club: String, b: Dictionary) -> void:
	(gs.board_pitch.get_or_add("boards", {}) as Dictionary)[club] = b


## A round is over: each rival's board weighs its result as yours does (ClubLife.after_match).
static func after_round(gs, results: Array) -> void:
	for res in results:
		for side in 2:
			var club := str(res["home"] if side == 0 else res["away"])
			if club == str(gs.my_club):
				continue
			var margin := int(res["score"][side]) - int(res["score"][1 - side])
			var b := rival_board(gs, club).duplicate()
			b["losing"] = int(b["losing"]) + 1 if margin < 0 else 0
			b["conf"] = int(ClubLife.after_match(int(b["conf"]), margin, ClubLife.goal_steps(gs.club_goals.get(club, {})),
					int(b["losing"]))["confidence"])
			_keep(gs, club, b)


## The season is over: each rival's board judges its goal as yours does, as patient as this
## career's boards are set to be.
static func after_season(gs) -> void:
	var rows: Array = gs.season.ladder_sorted()
	for i in rows.size():
		var club := str(rows[i]["code"])
		if club == str(gs.my_club):
			continue
		var b := rival_board(gs, club).duplicate()
		var met: bool = gs.club_goal_met(club, gs.club_goals.get(club, {}), i + 1, int(rows[i].get("w", 0)), rows.size())
		var end := ClubLife.season_end(ClubLife.after_season(int(b["conf"]), met, gs.premier() == club), met,
				bool(b["warned"]), int(b["poor"]), gs.difficulty_rules())
		b.merge({"conf": int(end["confidence"]), "losing": 0, "warned": bool(end["warned"]), "poor": int(end["poor_seasons"])}, true)
		_keep(gs, club, b)


## `club`'s pitch for season `year`, {} when it hasn't asked.
static func asked(gs, club: String, year: int) -> Dictionary:
	var a: Dictionary = (gs.board_pitch.get("asked", {}) as Dictionary).get(club, {})
	return a if int(a.get("year", 0)) == year else {}


## Whether `club`'s board said yes for season `year`.
static func granted(gs, club: String, year: int) -> bool:
	return bool(asked(gs, club, year).get("yes", false))


## What the board adds to `club`'s limit in `year`.
static func money(gs, club: String, year: int) -> int:
	return ASK if granted(gs, club, year) else 0


## The least goal a yes asks of `club`: one better than the season just finished
## (a ClubLife.GOAL_LADDER key).
static func least(gs, club: String) -> String:
	var rows: Array = gs.season.ladder_sorted()
	for i in rows.size():
		if str(rows[i]["code"]) == club:
			return ClubLife.one_better(i + 1, int(rows[i].get("w", 0)), rows.size(), gs.season.finalists(), ClubMoney.finish_of(gs, club))
	return ""


## `club` asks for season `year`. The answer comes from the career's own seed, so a reload
## can't change it. Returns the kept pitch.
static func ask(gs, club: String, year: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["board_pitch", gs.career_seed, year, club])
	var chance := confidence(gs, club)
	var a := {"year": year, "yes": rng.randi_range(1, 100) <= chance, "chance": chance, "least": least(gs, club)}
	(gs.board_pitch.get_or_add("asked", {}) as Dictionary)[club] = a
	if a["yes"]:
		return a
	if club == str(gs.my_club):
		gs.board["confidence"] = maxi(0, chance - REFUSED)
	else:
		var b := rival_board(gs, club).duplicate()
		b["conf"] = maxi(0, chance - REFUSED)
		_keep(gs, club, b)
	return a


## Whether the money is what pays for a rival's next department step in `year`.
static func buys_a_step(gs, club: String, phase: String, year: int) -> bool:
	var now := ClubBudget.ai_allocation(phase, ClubMoney.dial_room_m(gs, club, year))
	var then := ClubBudget.ai_allocation(phase, ClubMoney.dial_room_m(gs, club, year, ASK))
	return ClubBudget.total_m(then) > ClubBudget.total_m(now) + 0.000001


## The most of the money tax takes in `year`, when `club` spends all it has.
static func taxed(gs, club: String, year: int) -> int:
	return ASK - (ClubMoney.spendable(gs, club, year, ASK) - ClubMoney.spendable(gs, club, year))
