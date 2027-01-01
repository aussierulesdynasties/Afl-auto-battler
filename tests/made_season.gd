extends RefCounted
## A season finished without a match engine (docs/TODO.md row 233), for suites
## and captures that need what comes after one. The results are made up and the
## same every time: in the AFL the better placed club in `order` wins every
## match; in the state leagues the quick model's own margin decides each match
## (StateSeason.quick_result, which needs no engine). The ladders, finals and
## season over are then the game's own rules on those results.
## The season's close (GameState._close_season_awards) is left to the caller.


## Finishes `gs`'s AFL season with the clubs in `order` (best first), and every state season with it.
static func finish(gs, order: Array) -> void:
	for id in gs.state_seasons:
		_state(gs, gs.state_seasons[id])
	var s = gs.season
	var win := func(m: Dictionary) -> Dictionary:
		var home: bool = order.find(str(m["home"])) < order.find(str(m["away"]))
		var gap := absi(order.find(str(m["home"])) - order.find(str(m["away"])))
		var lost := 70 - gap
		var won := 80 + gap
		return {"home": str(m["home"]), "away": str(m["away"]), "score": [won, lost] if home else [lost, won]}
	_play(s, win)


## A state season on the quick model, on this week's own strengths.
static func _state(gs, s) -> void:
	s.set_strengths(load("res://scripts/state/StateLeagues.gd").strengths(gs, s.clubs))
	_play(s, func(m: Dictionary) -> Dictionary: return s.quick_result(str(m["home"]), str(m["away"]), 1.0, 0))


## Every round and final of `s`, each match's result from `result`.
static func _play(s, result: Callable) -> void:
	while s.round_index < s.fixture.size():
		var played := []
		for m in s.fixture[s.round_index]:
			var res: Dictionary = result.call(m)
			res["round"] = s.round_index + 1
			res["label"] = "Round %d" % (s.round_index + 1)
			s.record_regular(res)
			played.append(res)
		s.results.append(played)
		s.round_index += 1
	s.recalc_ladder()
	s.start_finals()
	var guard := 0
	while not s.is_season_over() and guard < 12:
		guard += 1
		var played := []
		for pair in s._finals_ready():
			var res: Dictionary = result.call(pair[1])
			s.record_final(pair[1], res)
			played.append(res)
		s.complete_finals_week(played)
