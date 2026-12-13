extends RefCounted
## A 2000 career never ends (director 2026-11-13: "campaigns can go for
## eternity"). A seeded career begun at Geelong in 2000 rolls season after
## season past 2027: Gold Coast enter in 2011 and GWS in 2012 as the sim's own
## expansion, every club keeps a full list, and the career is still the one
## begun in 2000. About 28 seasons with every match played (96 minutes on a CI
## runner in nightly 47113952258), so it runs nightly (tools/ci_long_suites.txt).
##
## In two halves, one after the other (director 2026-12-04: "split
## legacy_2000_long before it times out"): part 1 (legacy_2000_long, through
## tests/run_legacy_2000_long_tests.gd) plays 2000 to 2014 and saves the career;
## part 2 (legacy_2000_long_2, tests/run_legacy_2000_long_2_tests.gd) loads that
## save and plays 2014 to 2028. The save is at $LEGACY_2000_SAVE, else in user://,
## so part 2 needs part 1 run first (the nightly's legacy_2000 jobs, or
## tools/run_tests.sh legacy_2000_long legacy_2000_long_2).

const Ran := preload("res://tests/functions_ran.gd")

var failures: Array[String] = []
var checks := 0
## 1: 2000 to SPLIT, then save. 2: load, SPLIT to PAST.
var part := 1

const SUITE_SEED := 2000
const CLUB := "GEE"
const SPLIT := 2014
const PAST := 2028
const DEFAULT_SAVE := "user://legacy_2000_long_2014.save"


func run() -> void:
	failures.clear()
	checks = 0
	_t("_test_rolls_past_2027")
	GameState.reset()
	print(Ran.line("Legacy 2000 long" + ("" if part == 1 else " part 2"), self))


func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)
		push_error(what)


static func _save_file() -> String:
	var env := OS.get_environment("LEGACY_2000_SAVE")
	return env if env != "" else DEFAULT_SAVE


func _start() -> void:
	GameState.reset("2000")
	GameState.replay_seed = SUITE_SEED
	GameState.career_seed = SUITE_SEED
	GameState.begin_real_lists()
	GameState.choose_real_club(CLUB)
	GameState.close_first_offseason()   # trades first, then the draft, as the draft screen's Start runs them
	var guard := 0
	while GameState.draft != null and not GameState.draft.is_finished() and guard < 400:
		guard += 1
		if GameState.draft.is_user_turn():
			var board: Array = GameState.draft.board("", "", "", "overall", true)
			if board.is_empty() or not GameState.draft.pick(board[0]):
				break
	GameState.finish_intake_draft()


## Plays the season out as Sim the week does (GameState.skip_season), so the
## board judges games that were played: skipping the rounds left every club on
## no wins, a certain miss of a "win 7 games" goal, and the board sacked the
## coach for seasons nobody played.
##
## The board never sacks this coach (director 2026-11-26: "Board never sacks").
## He only sims each week and takes "Pick for me", and no club's board kept
## such a coach to 2028 (0 of 32 starts in 2000 and 2010), so each season
## starts with no poor seasons counted and the final warning never comes. The
## game is unchanged: the sack is tested in the club and coach_arcs suites, and
## this suite proves the calendar, the new clubs and the lists.
func _to_offseason() -> void:
	if not GameState.board.is_empty():
		GameState.board["poor_seasons"] = 0
		GameState.board["warned"] = false
	GameState.skip_season()
	while not GameState.season.is_season_over() and not GameState.is_sacked():
		GameState.advance()


## The rollover goes through the National Draft, as the game's does (Hub,
## SeasonReview): retirees leave every list each year, and the draft is where
## each club, yours included, fills their places.
func _roll_through_draft() -> bool:
	if not GameState.begin_intake_draft():
		return GameState.start_next_season()
	var draft: Draft = GameState.draft
	var guard := 0
	draft.auto_until_user_turn()
	while not draft.is_finished() and guard < 4000:
		guard += 1
		# His pick: "Pick for me", the player the assistant would take, as a
		# rival takes at the same pick (a coach who passes every pick is no coach).
		if draft.is_user_turn() and draft.pick_for_me():
			draft.auto_until_user_turn()
			continue
		var cand := draft._best_ai_pick(draft.current_club())
		if cand.is_empty() or not draft._draft_pick(draft.current_club(), cand):
			draft._skip_current_pick()
		draft.auto_until_user_turn()
	if not GameState.finish_intake_draft():
		return false
	# The Rookie Draft: he takes the first man left, as each rival does
	# (RookieList._run), while he has a rookie spot to fill.
	var rguard := 0
	while RookieList.waiting(GameState) and rguard < 40:
		rguard += 1
		var left := MidseasonDraft.pool(GameState)
		if left.is_empty() or not RookieList.choose(GameState, str(left[0]["id"])):
			RookieList.choose(GameState, "")
	# Lists are lodged after the Rookie Draft (1997 on), and a list still
	# short is filled then (RookieList._finish), so the sizes below are the
	# season's own.
	RookieList.settle(GameState)
	return true


## Plays and rolls each season until the career reaches `to`, checking every
## rollover. Board sackings are added to `sackings`. False if a rollover failed.
func _roll_to(to: int, sackings: Array) -> bool:
	while GameState.season_year < to:
		var from := GameState.season_year
		_to_offseason()
		# A sacked coach is never put back in his job (director 2026-11-17: "never
		# reappoint the same coach after sacking"). The board never sacks this
		# coach (_to_offseason), so a sacking here is a failure, not waved off.
		if GameState.is_sacked():
			sackings.append(from)
		_check(not GameState.is_sacked(), "The Geelong board keeps its coach after %d" % from)
		if not _roll_through_draft():
			_check(false, "%d rolls into %d" % [from, from + 1])
			return false
		var y := GameState.season_year
		var want_clubs := 16 if y < 2011 else (17 if y == 2011 else (18 if y < 2028 else 19))  # Tasmania enters in 2028 (data/clubs.csv)
		var short := []
		for code in GameState.season.clubs:
			if GameState.season.lists.get(code, []).size() < Contracts.min_list():
				short.append("%s %d" % [code, GameState.season.lists.get(code, []).size()])
		_check(y == from + 1 and GameDB.dataset_id == "2000" and GameState.my_club == CLUB,
				"%d rolls into %d at Geelong, still the 2000 career (%d, %s, set %s)" % [
					from, from + 1, y, GameState.my_club, GameDB.dataset_id])
		_check(GameState.season.clubs.size() == want_clubs and short.is_empty(),
				"%d: %d clubs with full lists (%d clubs; short: %s)" % [
					y, want_clubs, GameState.season.clubs.size(), ", ".join(short)])
	return true


## Part 1 plays 2000 to SPLIT and saves; part 2 loads that save and plays on
## past 2027.
func _test_rolls_past_2027() -> void:
	if part == 1:
		_rolls_to_split()
	else:
		_rolls_on_from_split()


## Part 1: begins the career in 2000, plays to SPLIT and saves it there, with
## the ids of the players listed in 2000 beside it (for part 2's count).
func _rolls_to_split() -> void:
	_start()
	_check(GameState.season_year == 2000 and GameDB.dataset_id == "2000",
			"The career begins in 2000 (%d, set %s)" % [GameState.season_year, GameDB.dataset_id])
	var originals := []
	for code in GameState.season.lists:
		for p in GameState.season.lists[code]:
			originals.append(str(p["id"]))
	var sackings := []
	if not _roll_to(SPLIT, sackings):
		return
	var file := _save_file()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(file).get_base_dir())
	var was: String = GameState.save_path
	GameState.save_path = file
	var saved := GameState.save_career()
	GameState.save_path = was
	var ids := FileAccess.open(file + ".ids.json", FileAccess.WRITE)
	if ids != null:
		ids.store_string(JSON.stringify({"originals": originals, "sackings": sackings}))
		ids.close()
	_check(saved and ids != null, "The %d career saves for part 2 (%s)" % [SPLIT, file])
	print("Legacy 2000 long: reached %d and saved to %s; board sackings in %s"
			% [GameState.season_year, file, str(sackings)])


## Part 2: loads part 1's save and plays on past 2027.
func _rolls_on_from_split() -> void:
	var file := _save_file()
	var was: String = GameState.save_path
	GameState.save_path = file
	var loaded := GameState.load_career()
	GameState.save_path = was
	_check(loaded and GameState.season_year == SPLIT and GameDB.dataset_id == "2000"
			and GameState.my_club == CLUB,
			"Part 1's %d career loads (%s: loaded %s, %d, %s, set %s)" % [
				SPLIT, file, str(loaded), GameState.season_year, GameState.my_club, GameDB.dataset_id])
	if not loaded:
		return
	var side = JSON.parse_string(FileAccess.get_file_as_string(file + ".ids.json"))
	var originals := {}
	var sackings := []
	if side is Dictionary:
		for id in side.get("originals", []):
			originals[str(id)] = true
		sackings = side.get("sackings", [])
	if not _roll_to(PAST, sackings):
		return
	var left := 0
	for code in GameState.season.lists:
		for p in GameState.season.lists[code]:
			if originals.has(str(p["id"])):
				left += 1
	print("Legacy 2000 long: reached %d; %d of the 2000 players still listed; board sackings in %s"
			% [GameState.season_year, left, str(sackings)])
	_check(GameState.season_year >= PAST, "The 2000 career reaches %d (%d)" % [PAST, GameState.season_year])
	_check(GameState.season.clubs.has("GCS") and GameState.season.clubs.has("GWS"),
			"Gold Coast and GWS are in the league by %d" % GameState.season_year)
