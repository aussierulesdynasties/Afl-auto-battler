class_name AflHelp
extends RefCounted
## AFL help (row 195; director 2026-12-12): a club that wins under WINS games YEARS seasons
## running gets a pick at the end of round one and MONEY more for football for a year. Every club by the same rule, yours included.
## - The count starts with the real 2026 ladder (a career from the real lists).
## - Help starts the count again ("Start counting again", 2026-12-13): helped after 2028,
##   a club next qualifies after 2031.
## - The pick is the club's own: it is made that year and can't be traded.
## Legacy seasons have no help: it starts with the game's own league.
##
## `gs.afl_help`: {"year": the last season counted, "bad": {club: seasons running},
## "given": {club: the season it was last helped after}}.

const WINS := 5
const YEARS := 3
## The season's extra football money, in 2027 dollars.
const MONEY := 500000


## The count as it stands. Before its first season is counted, a career from the real
## lists has 2026 behind it; any other starts level.
static func book(gs) -> Dictionary:
	var b: Dictionary = gs.afl_help
	if not b.is_empty():
		return b
	var bad := {}
	if str(gs.start_mode) == "real" and int(gs.season_year) == GameDB.START_YEAR:
		for row in GameDB.ladder_of(GameDB.DATA_SEASON):
			if int(row["w"]) >= 0 and int(row["w"]) < WINS:
				bad[str(row["club"])] = 1
	return {"year": GameDB.DATA_SEASON, "bad": bad, "given": {}}


## The season is over: count it once for every club, and help those that qualify.
static func settle_season(gs) -> void:
	var year := int(gs.season_year)
	if year < GameDB.START_YEAR or not CapRules.on(year):
		return
	var was := book(gs)
	if int(was["year"]) >= year:
		return
	var bad := {}
	var given: Dictionary = (was["given"] as Dictionary).duplicate()
	for row in gs.season.ladder_sorted():
		var code := str(row["code"])
		if int(row["w"]) >= WINS:
			continue
		var run := int((was["bad"] as Dictionary).get(code, 0)) + 1
		if run < YEARS:
			bad[code] = run
			continue
		given[code] = year
		gs.add_news("club", "The AFL gives %s an extra pick at the end of round one and %s more for football, after %s seasons running under %s wins." % [
				GameDB.club_name(code), ClubMoney.text(MONEY, year + 1), MatchNotes.count_word(YEARS), MatchNotes.count_word(WINS)])
	gs.afl_help = {"year": year, "bad": bad, "given": given}


## The clubs helped after `year`'s season.
static func helped(gs, year: int) -> Array:
	var given: Dictionary = (gs.afl_help as Dictionary).get("given", {})
	return given.keys().filter(func(code): return int(given[code]) == year)


## What the AFL adds to `club`'s football money in `year`: the season after it was helped.
static func money(gs, club: String, year: int) -> int:
	return MONEY if helped(gs, year - 1).has(club) else 0


## This off-season's help picks as the draft takes its extra picks (Draft.add_compensation):
## straight after the last pick of round one, so ahead of a new club's extra round-two pick
## there (Expansion gives those 99), the lower club first.
## `order` is the draft's own (GameState.intake_order).
static func picks(gs, order: Array) -> Array:
	var year := int(gs.season_year)
	if int(gs.offseason_year) != year:
		return []
	var clubs := helped(gs, year).filter(func(code): return order.has(code))
	if clubs.is_empty():
		return []
	# A pick the league took is never made, so round one is that much shorter.
	var last := order.filter(func(code): return gs.pick_owner_of(year, 1, str(code)) != Draft.FORFEIT).size()
	clubs.sort_custom(func(a, b): return order.find(a) < order.find(b))
	return clubs.map(func(code): return {"club": str(code), "origin": str(code), "round": 1, "after": last,
			"value": 100.0, "afl_help": true})
