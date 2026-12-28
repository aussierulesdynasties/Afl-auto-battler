class_name StateSeason
extends Season
## One state league's season (VFL, SANFL or WAFL; TODO row 128), played beside
## the AFL's. The ladder, its tie-breaks and the finals brackets are the game's
## own (Season); only the draw, the calendar and how a match is decided differ.
##
## Draw: the league's real draw of the data season (GameDB.state_fixtures). A
## later year plays the same draw with the league's clubs shuffled by the
## season seed: the same rounds, byes and weeks, other pairings.
##
## Calendar: each round is played in the AFL week its real date fell in,
## counted back from the AFL's last home-and-away round (afl_weeks_left), so
## a 24-round AFL year keeps the same gap to its end. The finals start the
## week after the last round, one week each: they end before the AFL Grand
## Final (the VFL's five weeks end in the AFL's preliminary final week).
##
## Matches: every one is decided on the quick result model (quick_result),
## measured from the full engine on state-rated sides
## (data/state_leagues/quick_model.csv), from each side's strength this week
## (set_strengths: the average rating of the side the game's picker names).

## The league's id ("VFL", "SANFL", "WAFL").
var league := ""
## The AFL week (1-based, the AFL's home-and-away rounds then its finals
## weeks) each home-and-away round is played in, by round.
var weeks: Array = []
## Each club's strength this week, by code (set_strengths). Never saved.
var strengths := {}
## A standalone club's [strength, named ids], worked out once a season in a
## league that develops once a season (StateLeagues.strengths). Never saved.
var fixed := {}
## Quick-model numbers (GameDB.state_quick), read when the season is made.
var quick := {}
## The club a state coach runs in this league (StateJob), "" for none. Never saved.
var his := ""
## Decides his club's matches on the full engine: (home, away, edge, seed) ->
## result (StateJob.play_match). Unset, his matches go on the quick model too. Never saved.
var his_play := Callable()

## The league files' finals formats, as SeasonRules brackets.
const FORMATS := {"wildcard_top10": "wildcard10", "final_five": "mcintyre5"}


## A state season of `league_id` for `p_year`, its AFL year having
## `afl_rounds` home-and-away rounds.
func _init(league_id: String, p_seed: int, p_year: int, afl_rounds: int) -> void:
	super(GameDB.league_clubs(league_id), {}, p_seed, p_year)
	league = league_id
	var row: Dictionary = GameDB.state_leagues.get(league_id, {})
	rules = {"year": p_year, "rounds": int(row.get("rounds", 0)), "games": int(row.get("games_each", 0)),
			"finalists": int(row.get("finals_teams", 0)),
			"finals": str(FORMATS.get(str(row.get("finals_format", "")), "mcintyre5")),
			"gf_venue": str(row.get("gf_venue", "")), "drawn_finals": "extra_time"}
	quick = GameDB.state_quick.duplicate()
	_draw(afl_rounds)


## No AFL draw: the state draw is laid in by _draw once the league is known.
func build_fixture() -> Array:
	return []


## The real draw (shuffled after the data season) and the week of each round.
func _draw(afl_rounds: int) -> void:
	var rows: Array = GameDB.state_fixtures.get(league, [])
	var swap := {}
	if year > GameDB.DATA_SEASON:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed * 31 + 7
		var shuffled := _shuffled(clubs, rng)
		for i in range(clubs.size()):
			swap[clubs[i]] = shuffled[i]
	var by_round := {}
	var left := {}
	for r in rows:
		var n := int(r["round"])
		if not by_round.has(n):
			by_round[n] = []
			left[n] = int(r["afl_weeks_left"])
		by_round[n].append({"home": str(swap.get(r["home"], r["home"])),
				"away": str(swap.get(r["away"], r["away"]))})
		left[n] = maxi(int(left[n]), int(r["afl_weeks_left"]))
	var order: Array = by_round.keys()
	order.sort()
	fixture = []
	weeks = []
	for n in order:
		fixture.append(by_round[n])
		var w := maxi(1, afl_rounds - int(left[n]))
		if not weeks.is_empty():
			w = maxi(w, int(weeks[-1]))
		weeks.append(w)


## The AFL week this season's finals week `i` (1-based) is played in.
func finals_afl_week(i: int) -> int:
	return (int(weeks[-1]) if not weeks.is_empty() else 0) + i


## Each club's strength for the matches about to be played.
func set_strengths(by_code: Dictionary) -> void:
	strengths = by_code


## Plays every round and finals week due by AFL week `afl_week`. Returns the
## results played, in order.
func play_to(afl_week: int) -> Array:
	if not MatchSim.ENGINE_ON:   # no match engine (row 233): no round is played, nothing changes
		return []
	var out := []
	while round_index < fixture.size() and int(weeks[round_index]) <= afl_week:
		out.append_array(play_round())
	if is_regular_done() and not is_season_over():
		if finals.is_empty():
			start_finals()
		while not is_season_over() and finals_afl_week(int(finals["week"])) <= afl_week:
			out.append_array(play_finals_week())
	return out


## Plays whatever is left of the season.
func play_out() -> Array:
	return play_to(1 << 20)


## The clubs with a match due by AFL week `afl_week` (their strengths are
## needed); [] when nothing is due.
func clubs_due(afl_week: int) -> Array:
	var out := {}
	var r := round_index
	while r < fixture.size() and int(weeks[r]) <= afl_week:
		for m in fixture[r]:
			out[m["home"]] = true
			out[m["away"]] = true
		r += 1
	var fin_week := int(finals.get("week", 1)) if not finals.is_empty() else 1
	if r >= fixture.size() and not is_season_over() and finals_afl_week(fin_week) <= afl_week:
		# The finals: only the finalists can play. Rounds still to play first
		# (a save catching up) leave the finalists unknown: every club.
		var top: Array = clubs
		if round_index >= fixture.size():
			top = finals.get("top", []) if not finals.is_empty() else ladder_sorted().slice(0, finalists()).map(
					func(row): return str(row["code"]))
		for c in top:
			out[c] = true
	return out.keys()


## Club `code`'s first match among the rounds and finals week due by AFL week
## `afl_week`, as play_to will decide it: {"home", "away", "edge", "seed",
## "round", "label", "final"}, the edge and seed those decide gets. {} when it
## has none due, or when rounds still to play leave the finalists unknown.
## Changes nothing.
func next_match_of(code: String, afl_week: int) -> Dictionary:
	var r := round_index
	while r < fixture.size() and int(weeks[r]) <= afl_week:
		var round_matches: Array = fixture[r]
		for i in range(round_matches.size()):
			var m: Dictionary = round_matches[i]
			if str(m["home"]) == code or str(m["away"]) == code:
				# next_seed reads the round being played.
				var at := round_index
				round_index = r
				var sd := next_seed(i)
				round_index = at
				return {"home": str(m["home"]), "away": str(m["away"]), "edge": 1.0, "seed": sd,
						"round": r + 1, "label": "Round %d" % (r + 1), "final": false}
		r += 1
	if round_index < fixture.size() or finals.is_empty() or is_season_over():
		return {}
	if finals_afl_week(int(finals["week"])) > afl_week:
		return {}
	for pair in _finals_ready():
		var fm: Dictionary = pair[1]
		if str(fm["home"]) != code and str(fm["away"]) != code:
			continue
		var home_at: Array = finals_at_home(fm)
		return {"home": str(fm["home"]), "away": str(fm["away"]),
				"edge": (1.0 if bool(home_at[0]) else 0.0) - (1.0 if bool(home_at[1]) else 0.0),
				"seed": finals_seed(int(pair[0])), "round": finals_round(), "label": str(fm.get("label", "Final")),
				"final": true}
	return {}


## No threads: the quick model is decided here (play_round, play_finals_week).
func start_week() -> Dictionary:
	return {}


## The current round on the quick model, in fixture order.
func _round_sims() -> Array:
	return []


func play_round() -> Array:
	if round_index >= fixture.size():
		return []
	var played := []
	var round_matches: Array = fixture[round_index]
	for i in range(round_matches.size()):
		var m: Dictionary = round_matches[i]
		var res := decide(m["home"], m["away"], 1.0, next_seed(i))
		res["round"] = round_index + 1
		res["label"] = "Round %d" % (round_index + 1)
		record_regular(res)
		played.append(res)
	results.append(played)
	round_index += 1
	recalc_ladder()
	return played


func play_finals_week() -> Array:
	if finals.is_empty() or bool(finals["done"]):
		return []
	var played := []
	for pair in _finals_ready():
		var m: Dictionary = pair[1]
		# The edge goes to a side at its own ground (the host; at the Grand
		# Final only a side whose ground it is), as in an AFL final.
		var at: Array = finals_at_home(m)
		var edge := (1.0 if bool(at[0]) else 0.0) - (1.0 if bool(at[1]) else 0.0)
		var res := decide(m["home"], m["away"], edge, finals_seed(int(pair[0])))
		record_final(m, res)
		played.append(res)
	complete_finals_week(played)
	return played


## One match: his club's on the full engine (his_play), every other on the
## quick model, both from the same match seed.
func decide(home_code: String, away_code: String, edge: float, match_seed: int) -> Dictionary:
	if not MatchSim.ENGINE_ON:   # no match engine (the dice were removed, director 2026-12-10; row 233)
		push_error(MatchSim.NO_ENGINE_NOTE)
		return {}
	if his != "" and his_play.is_valid() and (home_code == his or away_code == his):
		return his_play.call(home_code, away_code, edge, match_seed)
	return quick_result(home_code, away_code, edge, match_seed)


## One match on the quick model: the margin from the gap in strength and the
## home ground edge (`edge`: 1 the home side has it, -1 the away side, 0
## neither), the total from the two sides' average strength (the spread was dice,
## removed 2026-12-10); points become goals and behinds at the measured accuracy.
func quick_result(home_code: String, away_code: String, edge: float, _match_seed: int) -> Dictionary:
	var hs := float(strengths.get(home_code, quick.get("total_centre", 69.36)))
	var aw := float(strengths.get(away_code, quick.get("total_centre", 69.36)))
	var margin := float(quick.get("slope", 0.0)) * (hs - aw) \
			+ float(quick.get("home", 0.0)) * edge
	var total := float(quick.get("total_base", 130.0)) \
			+ float(quick.get("total_slope", 0.0)) * ((hs + aw) / 2.0 - float(quick.get("total_centre", 69.36)))
	total = maxf(total, absf(margin) + 2.0)
	var hp := maxi(1, roundi((total + margin) / 2.0))
	var ap := maxi(1, roundi((total - margin) / 2.0))
	var acc := clampf(float(quick.get("accuracy", 0.55)), 0.2, 0.9)
	var hg := goals_in(hp, acc)
	var ag := goals_in(ap, acc)
	return {"home": home_code, "away": away_code, "score": [hp, ap], "goals": [hg, ag],
			"behinds": [hp - 6 * hg, ap - 6 * ag], "winner": 0 if hp > ap else (1 if ap > hp else -1),
			"margin": absi(hp - ap), "quick": true}


## Goals in a score of `points` kicked at `accuracy` (goals over shots), so
## that 6 goals plus behinds is exactly the score.
static func goals_in(points: int, accuracy: float) -> int:
	var g := clampi(roundi(points / (6.0 + (1.0 - accuracy) / accuracy)), 0, points / 6)
	return g


## The season for a save: its place in the draw, ladder, results and finals.
func to_save() -> Dictionary:
	return {"league": league, "year": year, "seed": seed, "fixture": fixture, "weeks": weeks,
			"results": results, "ladder": ladder, "round_index": round_index, "finals": finals}


## A saved season, or null if its league is not loaded.
static func from_save(sv: Dictionary, afl_rounds: int) -> StateSeason:
	var id := str(sv.get("league", ""))
	if not GameDB.state_leagues.has(id):
		return null
	var s := StateSeason.new(id, int(sv.get("seed", 0)), int(sv.get("year", 0)), afl_rounds)
	for k in ["fixture", "weeks", "results", "ladder", "finals"]:
		if sv.has(k):
			s.set(k, sv[k])
	s.round_index = int(sv.get("round_index", 0))
	return s
