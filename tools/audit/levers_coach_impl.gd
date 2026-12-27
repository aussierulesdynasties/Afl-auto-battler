extends RefCounted
## A lever a coach pulls that the career bots don't (FLAGS_EVIDENCE): keeping
## development projects running. (Selecting for synergies went with the old
## Football DNA, 21 Dec 2026.) One career per run, the dynasty harness's upside
## League Draft, then seasons with your club coached on match day and working
## its list (contracts and free agency, dynasty "list"). LEVERS (env) adds:
##   proj - keep both development-project places busy (highest POT first,
##          preferring a job in a line he doesn't have yet)
## Args after the impl name: seeds (comma-separated) seasons. Prints each
## season and a SUMMARY per career.

var dyn = load("res://tools/balance/dynasty.gd").new()
var levers := {}


func _fill_projects(gs) -> void:
	while gs.active_projects() < gs.PROJECT_MAX:
		var cands := []
		for p in gs.my_list:
			var jobs: Array = gs.learnable_jobs(p)
			if not jobs.is_empty():
				cands.append([p, jobs])
		if cands.is_empty():
			return
		cands.sort_custom(func(a, b): return int(a[0].get("potential", 0)) > int(b[0].get("potential", 0)))
		var p: Dictionary = cands[0][0]
		var job := str(cands[0][1][0])
		var have := Ratings.positions(p)
		for j in cands[0][1]:
			var role := str(gs.LEARN_JOBS[j]["role"])
			if role in ["FWD", "MID", "DEF"] and not have.has(role):
				job = str(j)
				break
		gs.set_player_plan(str(p["id"]), gs.LEARN_PREFIX + job)


## Args: comma-separated seeds (one career each), then seasons.
func run() -> void:
	var args := OS.get_cmdline_user_args()
	var seeds := str(args[1]) if args.size() > 1 else "301"
	var seasons := int(args[2]) if args.size() > 2 else 6
	for k in OS.get_environment("LEVERS").split(",", false):
		levers[k.strip_edges()] = true
	for sd in seeds.split(",", false):
		_career(int(sd), seasons)


func _career(seed: int, seasons: int) -> void:
	var gs := GameDB.get_tree().root.get_node("GameState")
	gs.autosave_enabled = false
	gs.reset()
	gs.career_seed = seed
	gs.replay_seed = seed
	var d: Draft = dyn.make_upside_draft(seed, 5)
	var user := d.user_club if d.user_club != "" else str(d.draft_order[0])
	gs.draft = d
	gs.start_season(user, [])
	var tag := ",".join(levers.keys()) if not levers.is_empty() else "base"
	var ladders := []
	var flags := 0
	var top4 := 0
	var unicorns := 0
	for y in range(seasons):
		while not gs.season.is_season_over():
			if levers.has("proj"):
				_fill_projects(gs)
			dyn._play_week(gs, user, true)
		var pos: int = gs.club_position(user)
		var prem: bool = gs.premier() == user
		ladders.append(pos)
		flags += 1 if prem else 0
		top4 += 1 if pos <= 4 else 0
		var u := 0
		for p in gs.my_list:
			if Traits.is_unicorn(p):
				u += 1
		unicorns = u
		print("%s seed %d %d %s | ladder %d%s | unicorns %d" % [
				tag, seed, gs.season_year, user, pos, " PREMIERS" if prem else "", u])
		if y == seasons - 1:
			break
		var mgmt: Dictionary = dyn._manage(gs, user, "list")
		gs.set_selection({})
		if not dyn._offseason(gs, user, mgmt):
			push_error("levers_coach: off-season %d of seed %d did not complete" % [y, seed])
			break
	var mean := 0.0
	for x in ladders:
		mean += float(x) / ladders.size()
	print("SUMMARY %s seed %d seasons %d | mean ladder %.2f | top4 %d | flags %d | unicorns at end %d | ladders %s" % [
			tag, seed, ladders.size(), mean, top4, flags, unicorns, str(ladders)])
