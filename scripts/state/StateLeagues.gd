class_name StateLeagues
extends RefCounted
## The state leagues' seasons beside the AFL's (TODO row 128): the VFL, SANFL
## and WAFL each play a StateSeason in step with the AFL's weeks, every match
## on the quick result model.
##
##   start      (with the AFL season, GameState.start_season): a season for
##              each loaded league of the year.
##   play_week  (after each AFL week, GameState._play_week): every state round
##              and finals week due by the AFL weeks played so far. Once the
##              AFL season is over, whatever is left is played out.
##
## A side's strength is the average rating of the side the game's picker
## (Ratings.select_side) names from its men, worked out the week it plays. A
## standalone club picks from its own men. A reserves or aligned side picks
## from its state-only men plus its AFL club's fit, unsuspended men outside
## the side that club last played (its 22 and anyone who came on); before that
## club's first game, the side its picker names now stands in. Nothing a state
## match does is written back to an AFL man. A club's state men are the
## career's own (StateLists): they earn XP from each match, train and age.
## The league a state coach coaches in develops week by week, so every club's
## strength there is worked out again each week it plays; every other league
## develops once at its season's end (director 2026-12-06, "Your league
## weekly", to keep a state round under 5% of Sim the week), so its standalone
## clubs' sides are picked once a season.
##
## A state coach's club (StateJob) plays its matches on the full engine
## (StateSeason.his_play); his board hears each result (StateJob.after_week).
##
## `gs` is GameState; its state lives in gs.state_seasons (league id ->
## StateSeason) and gs.state_last_22 (AFL club -> the ids of its last side).


## Starts this AFL year's state seasons (none for a dataset without state lists).
static func start(gs) -> void:
	gs.state_seasons = {}
	gs.state_last_22 = {}
	gs.state_results = []
	if gs.season == null or GameDB.state_quick.is_empty():
		return
	var i := 0
	for id in GameDB.STATE_LEAGUE_IDS:
		i += 1
		if not live(id):
			continue
		gs.state_seasons[id] = StateSeason.new(id, gs._clock_seed(40 + i), gs.season_year,
				gs.season.regular_rounds())
	# A state coach's board sets its goal for the new season.
	StateJob.open_board(gs)


## True when league `id` can be played: its draw is loaded and every club has rated men.
static func live(id: String) -> bool:
	if (GameDB.state_fixtures.get(id, []) as Array).is_empty():
		return false
	for code in GameDB.league_clubs(id):
		if GameDB.state_rated(code).is_empty():
			return false
	return true


## The AFL weeks played so far this season: its home-and-away rounds, then
## one a finals week. A season over counts every week there is.
static func afl_weeks_played(season: Season) -> int:
	if season == null:
		return 0
	if season.is_season_over():
		return 1 << 20
	if not season.is_regular_done():
		return season.round_index
	var fin_week := int(season.finals.get("week", 1)) if not season.finals.is_empty() else 1
	return season.regular_rounds() + fin_week - 1


## The AFL weeks played once the coming AFL week is played (the least it can
## be: a season that ends with it counts every week there is): what play_week
## reads after it. -1 with no AFL week to come.
static func next_afl_week(season: Season) -> int:
	if season == null or season.is_season_over():
		return -1
	if not season.is_regular_done():
		return season.round_index + 1
	var fin_week := int(season.finals.get("week", 1)) if not season.finals.is_empty() else 1
	return season.regular_rounds() + fin_week


## Plays every state round and finals week due by the AFL weeks played, after
## noting the sides the AFL clubs just played. Returns the state results, in order.
static func play_week(gs) -> Array:
	var t0 := Time.get_ticks_usec()
	note_sides(gs, gs.last_results)
	var week := afl_weeks_played(gs.season)
	var out := []
	for id in gs.state_seasons:
		var s: StateSeason = gs.state_seasons[id]
		var due := s.clubs_due(week)
		if due.is_empty():
			continue
		var picked := {}
		var weekly := StateJob.league(gs) == str(id)
		if weekly and not s.fixed.is_empty():
			# He took a club in a league that was banking its season: it pays
			# what it banked now, and its sides are picked afresh from here.
			StateLists.develop_season(gs, str(id))
			s.fixed.clear()
		s.set_strengths(strengths(gs, due, picked, {} if weekly else s.fixed))
		s.his = StateJob.club(gs) if StateJob.league(gs) == str(id) else ""
		s.his_play = func(h: String, a: String, edge: float, sd: int) -> Dictionary:
			var t1 := Time.get_ticks_usec()
			var res := StateJob.play_match(gs, h, a, edge, sd)
			his_usec += Time.get_ticks_usec() - t1
			return res
		var before := s.round_index
		var played := s.play_to(week)
		if weekly:
			StateLists.grant_week(gs, played, picked, s.his)
			StateLists.age_rounds(gs, str(id), s.round_index - before, s.fixture.size())
		else:
			StateLists.note_week(gs, str(id), played, picked, s.round_index - before, s.fixture.size())
			if s.is_season_over():
				StateLists.develop_season(gs, str(id))
		out.append_array(played)
	StateJob.after_week(gs, out)
	spent_usec += Time.get_ticks_usec() - t0
	return out


## Time spent in play_week since the game started, in microseconds: what the
## state leagues add to a week (measured for TODO row 128). Never saved.
static var spent_usec := 0
## The part of spent_usec a state coach's own matches took on the full engine:
## his week's match, as the AFL coach's is, not the leagues' cost. Never saved.
static var his_usec := 0


## Remembers the side each AFL club fielded in `results` (who took the field).
static func note_sides(gs, results: Array) -> void:
	for res in results:
		var roster: Array = (res as Dictionary).get("roster", [])
		if roster.size() != 2:
			continue
		for side in [0, 1]:
			var code := str(res["home"] if side == 0 else res["away"])
			var ids := []
			for r in roster[side]:
				ids.append(str(r["id"]))
			gs.state_last_22[code] = ids


## Each of these state clubs' strength this week (side_strength of side_pool).
## `picked` gets each club's side for the week (code -> the ids named).
## `fixed`: a league developing once a season keeps each standalone club's
## [strength, ids] here for the season (its men do not change until its end);
## a fresh {} keeps nothing.
static func strengths(gs, codes: Array, picked := {}, fixed := {}) -> Dictionary:
	var out := {}
	var his := StateJob.club(gs)
	for code in codes:
		var c := str(code)
		var alone := str(GameDB.state_clubs.get(c, {}).get("afl_club", "")) == ""
		if alone and fixed.has(c):
			out[c] = float(fixed[c][0])
			picked[c] = fixed[c][1]
			continue
		# A state coach's club names the side he picked, as his match fields it.
		var side := Ratings.select_side(side_pool(gs, c), gs.state_job.get("selection", {}) if c == his else {})
		var men: Array = side["ground"] + side["bench"]
		out[c] = _average(men)
		picked[c] = men.map(func(p): return str(p["id"]))
		if alone:
			fixed[c] = [out[c], picked[c]]
	return out


## The men state club `code` picks from this week (see the class doc).
static func side_pool(gs, code: String) -> Array:
	var men: Array = StateLists.men(gs, code)
	var afl := str(GameDB.state_clubs.get(code, {}).get("afl_club", ""))
	if afl == "" or gs.season == null or not gs.season.lists.has(afl):
		return men
	var list: Array = gs.season.lists[afl]
	var named: Array = gs.state_last_22.get(afl, [])
	if named.is_empty():
		var side := Ratings.select_side(list)
		for p in side["ground"] + side["bench"]:
			named.append(str(p["id"]))
	var out := men.duplicate()
	for p in list:
		if Ratings.available(p) and not named.has(str(p["id"])):
			out.append(p)
	return out


## The average rating of the side the game's picker names from `men` (ground and bench).
static func side_strength(men: Array) -> float:
	var side := Ratings.select_side(men)
	return _average(side["ground"] + side["bench"])


## The average rating of `men`.
static func _average(men: Array) -> float:
	var t := 0.0
	for p in men:
		t += float(Rating.ovr(p, 0))
	return t / maxf(1.0, men.size())


## The state leagues for the save.
static func to_save(gs) -> Dictionary:
	var seasons := {}
	for id in gs.state_seasons:
		seasons[id] = (gs.state_seasons[id] as StateSeason).to_save()
	return {"seasons": seasons, "last_22": gs.state_last_22}


## The state leagues from a save. A save from before them, or holding an
## earlier year's, starts this year's and plays them up to the AFL week the
## save is at.
static func restore(gs, d) -> void:
	gs.state_seasons = {}
	gs.state_last_22 = {}
	gs.state_results = []
	if gs.season == null:
		return
	if not (d is Dictionary) or (d as Dictionary).is_empty():
		start(gs)
		play_week(gs)
		return
	var rounds: int = gs.season.regular_rounds()
	var seasons: Dictionary = d.get("seasons", {})
	for id in seasons:
		var s := StateSeason.from_save(seasons[id], rounds)
		if s != null:
			gs.state_seasons[id] = s
	gs.state_last_22 = (d.get("last_22", {}) as Dictionary).duplicate()
	# A save whose state seasons are an earlier year's (rolled over before the
	# rollover started new ones) starts this year's and catches up.
	for id in gs.state_seasons:
		if int((gs.state_seasons[id] as StateSeason).year) != int(gs.season_year):
			start(gs)
			play_week(gs)
			return
