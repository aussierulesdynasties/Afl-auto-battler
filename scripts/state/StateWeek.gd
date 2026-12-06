class_name StateWeek
extends RefCounted
## What a state coach's week holds, read from his league's season for the
## State Hub (TODO row 128): his match in the AFL week about to be played, a
## bye, his last result, how his season ended, and where his career stands
## (the phase the hub shows). Reads only; nothing here changes the career.

## The hub's phases, in the order they are tested (phase).
const OVER := "over"           # his coaching career is over
const LETTER := "letter"       # an AFL board's letter waits for his answer
const OFFERS := "offers"       # sacked, with jobs to choose from
const JOINS := "joins"         # he took a joining club's job: its first National Draft is next
const NEW_SEASON := "new"      # the AFL season is over: the next season starts
const WAIT := "wait"           # his league's season is over, the AFL's is not
const SEASON := "season"       # his league's season is on


## Where his career stands for the hub (see the constants above).
static func phase(gs) -> String:
	if StateJob.over(gs):
		return OVER
	if StateJob.letter_open(gs):
		return LETTER
	if not StateJob.offers(gs).is_empty():
		return OFFERS
	if str(gs.state_job.get("joins", "")) != "":
		return JOINS
	if gs.season == null or gs.season.is_season_over():
		return NEW_SEASON
	var s := StateJob.season_of(gs)
	if s == null or s.is_season_over():
		return WAIT
	return SEASON


## The AFL week the next Sim the week plays (StateLeagues.afl_weeks_played + 1).
static func afl_week(gs) -> int:
	return StateLeagues.afl_weeks_played(gs.season) + 1


## His club's week: {kind, home, away, label, ground}. kind is "match" (a
## match this AFL week), "bye" (none this week; `next` names the next one's
## label when known), "out" (his finals are over or never came) or "done"
## (his league's season is over).
static func next(gs) -> Dictionary:
	var s := StateJob.season_of(gs)
	var code := StateJob.club(gs)
	if s == null or code == "":
		return {"kind": "done"}
	if s.is_season_over():
		return {"kind": "done"}
	var w := afl_week(gs)
	if not s.is_regular_done():
		var later := ""
		for r in range(s.round_index, s.fixture.size()):
			for m in s.fixture[r]:
				if str(m["home"]) != code and str(m["away"]) != code:
					continue
				var label := "Round %d" % (r + 1)
				if int(s.weeks[r]) <= w:
					return {"kind": "match", "home": str(m["home"]), "away": str(m["away"]), "label": label,
							"ground": _ground(str(m["home"]))}
				if later == "":
					later = label
			if later != "":
				break
		if later != "":
			return {"kind": "bye", "next": later}
		return {"kind": "bye", "next": "the finals" if _makes_top(s, code) else ""}
	if s.finals.is_empty():
		return {"kind": "bye" if _makes_top(s, code) else "out", "next": "the finals"}
	if not (s.finals.get("top", []) as Array).has(code) or s.finals_eliminated(code):
		return {"kind": "out"}
	for m in s.finals_week_matches():
		if str(m["home"]) == code or str(m["away"]) == code:
			if s.finals_afl_week(int(s.finals["week"])) <= w:
				return {"kind": "match", "home": str(m["home"]), "away": str(m["away"]),
						"label": str(m["label"]), "ground": s.finals_venue(m)}
			return {"kind": "bye", "next": str(m["label"])}
	# A side with a week off (the final five's minor premier).
	return {"kind": "bye", "next": "the finals"}


## True while `code` sits inside its league's finals places.
static func _makes_top(s: StateSeason, code: String) -> bool:
	var table := s.ladder_sorted()
	for i in range(mini(s.finalists(), table.size())):
		if str(table[i]["code"]) == code:
			return true
	return false


## A state club's home ground's name.
static func _ground(code: String) -> String:
	return str(GameDB.state_clubs.get(code, {}).get("ground", ""))


## His club's last result this season ({} for none): the result, with "label".
static func last(gs) -> Dictionary:
	var s := StateJob.season_of(gs)
	var code := StateJob.club(gs)
	if s == null or code == "":
		return {}
	var rounds: Array = s.results.duplicate()
	rounds.append_array(s.finals.get("weeks", []))
	for i in range(rounds.size() - 1, -1, -1):
		for res in rounds[i]:
			if str(res.get("home", "")) == code or str(res.get("away", "")) == code:
				return res
	return {}


## A result as his club saw it: "Beat Box Hill by 23, 12.10 (82) to 9.5 (59)".
static func result_line(code: String, res: Dictionary) -> String:
	var side := 0 if str(res["home"]) == code else 1
	var opp := str(res["away"]) if side == 0 else str(res["home"])
	var g: Array = res.get("goals", [0, 0])
	var b: Array = res.get("behinds", [0, 0])
	var mine := UiKit.scoreline(int(g[side]), int(b[side]))
	var theirs := UiKit.scoreline(int(g[1 - side]), int(b[1 - side]))
	var sc: Array = res["score"]
	var margin := int(sc[side]) - int(sc[1 - side])
	var who := GameDB.club_short(opp)
	if margin > 0:
		return "Beat %s by %d, %s to %s" % [who, margin, mine, theirs]
	if margin < 0:
		return "Lost to %s by %d, %s to %s" % [who, -margin, mine, theirs]
	return "Drew with %s, %s each" % [who, mine]


## How his league's season ended for his club, once it has: "Premiers",
## "3rd, out in the preliminary final", "9th, missed the finals".
static func season_line(gs) -> String:
	var s := StateJob.season_of(gs)
	var code := StateJob.club(gs)
	if s == null or code == "" or not s.is_season_over():
		return ""
	var pos := position(gs)
	if str(s.finals.get("premier", "")) == code:
		return "Premiers, %s on the ladder" % GameState.ordinal(pos)
	if not (s.finals.get("top", []) as Array).has(code):
		return "%s, missed the finals" % GameState.ordinal(pos)
	var lost := ""
	for wk in s.finals.get("weeks", []):
		for res in wk:
			if str(res.get("home", "")) == code or str(res.get("away", "")) == code:
				lost = str(res.get("label", ""))
	if lost == "Grand Final":
		return "%s, lost the Grand Final" % GameState.ordinal(pos)
	# "Semi Final 2" is a semi final to a coach.
	var words := lost.split(" ")
	if words.size() > 1 and words[-1].is_valid_int():
		words.remove_at(words.size() - 1)
	return "%s, out in the %s" % [GameState.ordinal(pos), " ".join(words).to_lower()]


## His club's place on its league's ladder now (0 for none).
static func position(gs) -> int:
	var s := StateJob.season_of(gs)
	var code := StateJob.club(gs)
	if s == null or code == "":
		return 0
	var table := s.ladder_sorted()
	for i in range(table.size()):
		if str(table[i]["code"]) == code:
			return i + 1
	return 0


## The board's confidence in words, as the AFL board's (GameState.board_state):
## "Very secure" to "Under pressure".
static func board_state(gs) -> String:
	return ClubLife.board_state(StateJob.confidence(gs), int(gs.difficulty_rules()["poor_season_below"]))
