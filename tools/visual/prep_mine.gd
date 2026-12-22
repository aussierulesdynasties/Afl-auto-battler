extends RefCounted
## States for the lead's own screens (ui_walk --prep). run(walk, state):
##   plan=<week>   the season stands at that week (13 = round 14, 20 = the last month, 6 = locked)
##   quiet         no press conference, card or report waiting over the hub
##   peak          Peak for September is the plan in force
##   report        a training report of last month, with risers, fallers and learners
##   reportfull    the same, two already learning
##   culture       things have moved the culture, over three seasons
##   results       (after weeks and open:hub) the round's results sheet; resultsall, resultsloss
##   pitch         this week's card has a coach backing one answer; clash: two who disagree
static func run(walk: SceneTree, state: String) -> void:
	var gs = walk.root.get_node("GameState")
	match state.get_slice("=", 0):
		"quiet":
			gs.skip_media_conference()
			load("res://scripts/state/TrainingReport.gd").dismiss(gs)
			gs.week_events = []
		"plan":
			gs.season.round_index = int(state.get_slice("=", 1))
		"peak":
			gs.set_fitness_plan("peak")
		"report", "reportfull":
			_report(gs, state == "reportfull")
		"culture":
			_culture(gs)
		"pitch", "clash":
			_pitch(gs, state == "clash")
		"results", "resultsall", "resultsloss":
			await _results(walk, gs, state.trim_prefix("results"))


static func _report(gs, full: bool) -> void:
	var Rate = load("res://scripts/sim/Rating.gd")
	var risers := []; var fallers := []; var rises := []
	var words := [["One-on-one defence", 62, 65], ["Contested marking", 58, 61], ["Endurance", 74, 75], ["Forward craft", 29, 32]]
	for i in 8:
		var p: Dictionary = gs.my_list[i * 3]
		var o := int(Rate.ovr(p))
		risers.append({"id": str(p["id"]), "ovr0": o - (1 if i < 3 else 0), "ovr1": o, "points": 6, "stats": words.slice(0, 1 + i % 4)})
		if i < 3:
			rises.append([str(p["id"]), o - 1, o])
	for i in 3:
		var p: Dictionary = gs.my_list[i * 3 + 1]
		var o := int(Rate.ovr(p))
		fallers.append({"id": str(p["id"]), "ovr0": o + (1 if i < 2 else 0), "ovr1": o, "stats": [["Goalkicking", 60, 58], ["Durability", 71, 70]].slice(0, 1 + i % 2)})
	var fresh := []
	for p in gs.my_list:
		if not gs.open_jobs(p).is_empty() and fresh.size() < 2:
			fresh.append(str(p["id"]))
	gs.training_report = {"year": gs.season_year, "from": 1, "to": 4, "label": "Rounds 1-4", "risers": risers, "fallers": fallers,
			"reserves": {"count": 14, "each": 40}, "new_retrain": fresh, "dismissed": true}
	gs.last_training_report = {"label": "Round 4, beat Carlton", "count": 23, "reserves_count": 14, "auto": {"rises": rises, "traits": [], "at_pot": []}, "projects": [], "rows": []}


static func _culture(gs) -> void:
	var C = load("res://scripts/sim/Culture.gd")
	var y: int = gs.season_year
	for m in [["standards", 6, "A run of four wins", y, "Round 6"], ["standards", -4, "You kept a player who missed training", y, "Round 3"],
			["together", -8, "Two leaders asked for a trade", y - 1, "Off-season"], ["together", 5, "You backed a young captain", y, "Round 1"],
			["ambition", 7, "We played in a grand final", y - 1, "Grand final"]]:
		C.change(gs.relations, gs.my_club, str(m[0]), int(m[1]), str(m[2]), int(m[3]), str(m[4]))


static func _pitch(gs, clash: bool) -> void:
	var who: Dictionary = gs.my_list[4]
	var card: Dictionary = gs.story_card("family_homesick", who)
	card["pitch"] = {"name": "Kevin Lawson", "role": "Senior assistant", "option": 0, "line": "He is no good to us homesick"}
	if clash:
		card["clash"] = {"name": "Sam Priddis", "role": "Head of fitness", "option": 1, "line": "We need him on the park this week"}
	gs.week_events = [card]


## After "open:hub": the sheet of a round just played, as Sim the week opens it. all: the
## round without your match in front; loss: a loss with everything that can be said of it.
static func _results(walk: SceneTree, gs, how: String) -> void:
	var rows: Array = gs.last_results
	if how == "all":
		gs.last_match = {}
	if how == "loss":
		var res: Dictionary = gs.last_match
		var me := 0 if str(res["home"]) == gs.my_club else 1
		res["goals"][me] = 7; res["behinds"][me] = 11; res["goals"][1 - me] = 22; res["behinds"][1 - me] = 9
		res["score"][me] = 53; res["score"][1 - me] = 141
		var a: Dictionary = gs.my_list[7]; var b: Dictionary = gs.my_list[9]
		gs.last_injuries = [{"club": gs.my_club, "id": str(a["id"]), "kind": "Hamstring strain", "weeks": 3},
				{"club": gs.my_club, "id": str(b["id"]), "kind": "Broken collarbone", "weeks": 7}]
		gs.last_mro = [{"club": gs.my_club, "id": str(gs.my_list[3]["id"]), "name": "", "outcome": "suspension", "weeks": 2}]
	walk.current_scene.call("_show_results", rows)
	for i in 30:
		await walk.process_frame
