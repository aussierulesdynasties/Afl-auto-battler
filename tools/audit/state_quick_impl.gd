extends RefCounted
## Measures the state leagues' quick result model from the full match engine
## (TODO row 128, step 3): plays state sides against each other on MatchSim, as
## a coach's own state game is played, and prints each match. The fit
## (tools/state_leagues/quick_fit.py) turns the lines into
## data/state_leagues/quick_model.csv: the margin for a gap in side strength
## (the average rating of the side the game's picker names), the home side's
## edge, the margin's spread, the total and its spread, and goal accuracy.
## Measurement only.
##
##   gh workflow run audit.yml --ref <branch> -f impl=state_quick_impl -f args="1 3000"
##   gh run download <id> -n audit-state_quick_impl -D <dir>
##   python tools/state_leagues/quick_fit.py <dir>/audit.log
##
## Args: first seed, match count. Each match draws two clubs of one league
## (the league by its share of the three leagues' games) from their rated men
## (GameDB.state_rated), the first at home, in perfect weather.
## Prints "SQ <league> <home> <away> <home strength> <away strength> <home g.b>
## <away g.b>" a match and a SUMMARY line.


func run() -> void:
	var a := OS.get_cmdline_user_args()
	var from := int(a[1]) if a.size() > 1 else 1
	var count := int(a[2]) if a.size() > 2 else 100
	var db: Node = Engine.get_main_loop().root.get_node("GameDB")
	var leagues: Array = db.STATE_LEAGUE_IDS.filter(func(id): return db.state_leagues.has(id))
	var pool := []   # [league, code] weighted by the league's games a season
	for id in leagues:
		var codes: Array = db.league_clubs(id)
		var games := int(db.state_leagues[id]["clubs"]) * int(db.state_leagues[id]["games_each"]) / 2
		for i in range(games):
			pool.append(id)
	var played := 0
	for n in range(count):
		var rng := RandomNumberGenerator.new()
		rng.seed = (from + n) * 7919 + 17
		var id: String = pool[rng.randi_range(0, pool.size() - 1)]
		var codes: Array = db.league_clubs(id)
		var h: String = codes[rng.randi_range(0, codes.size() - 1)]
		var w: String = h
		while w == h:
			w = codes[rng.randi_range(0, codes.size() - 1)]
		var home := Squad.new(db.club_name(h), db.state_rated(h), true, h, {})
		var away := Squad.new(db.club_name(w), db.state_rated(w), false, w, {})
		var sim := MatchSim.new(home, away, (from + n) * 1000003 + 13)
		sim.set_day("perfect")
		sim.season_year = 2026
		var res: Dictionary = sim.run()
		var g: Array = res["goals"]
		var b: Array = res["behinds"]
		print("SQ %s %s %s %.3f %.3f %d.%d %d.%d" % [id, h, w, side_rating(home), side_rating(away),
				g[0], b[0], g[1], b[1]])
		played += 1
	print("SUMMARY state_quick from %d count %d played %d" % [from, count, played])


## The average rating of the side the picker named (ground and bench).
static func side_rating(sq: Squad) -> float:
	var men: Array = sq.ground + sq.bench
	var t := 0.0
	for p in men:
		t += float(Rating.ovr(p, 0))
	return t / maxf(1.0, men.size())
