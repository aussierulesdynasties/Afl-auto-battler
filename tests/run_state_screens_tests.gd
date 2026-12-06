extends SceneTree
## godot --headless --path . --script tests/run_state_screens_tests.gd
## The state league career's screens (TODO row 128, part 2b), by real taps: the
## state start on the year step, Choose your club (a league to a tab, the
## sheet with the board's goal, Back keeping the old save and the state pick),
## the State Hub (Sim the week, the four views, Back to the title and Continue
## back), the AFL letter taken and turned down, the offers after a sack, a
## retirement and the end of the road. One seeded career runs through, in order.
## Classes are reached through load() and autoload nodes (a --script runner
## compiles before the autoloads exist).

const MainMenu := preload("res://tests/screens/main_menu.gd")
const NewCareer := preload("res://tests/screens/new_career.gd")
const Sheets := preload("res://tests/screens/sheets.gd")
const S := preload("res://tests/screens/screen.gd")
const Tap := preload("res://tests/tap.gd")

const SUITE_SEED := 4242
## Werribee: a standalone VFL club.
const CLUB := "WER"
const SAVE := "user://test_state_screens.save"

var _state: Node
var _router: Node
var _db: Node
var _checks := 0
var _failures: Array[String] = []
## The classes the checks read, loaded after the autoloads.
var _job
var _week


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
		push_error(message)

## Runs one test function; it must make at least one check (tests/functions_ran.gd).
const Ran := preload("res://tests/functions_ran.gd")
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func _settle(n := 6) -> void:
	for i in range(n):
		await process_frame


## Waits until no screen transition is running.
func _idle(limit := 3000) -> void:
	for i in range(limit):
		if not S.busy(self):
			break
		await process_frame
	await _settle()


func _run() -> void:
	await process_frame
	_state = root.get_node("GameState")
	_router = root.get_node("Router")
	_db = root.get_node("GameDB")
	_job = load("res://scripts/state/StateJob.gd")
	_week = load("res://scripts/state/StateWeek.gd")
	_state.autosave_enabled = false
	_state.event_sheets = false
	_state.save_path = SAVE
	_state.settings_path = "user://test_state_screens.cfg"
	for key in load("res://scripts/ui/FirstVisitIntro.gd").TEXT:
		_state.set_setting("seen_%s_intro" % key, true)
	_state.delete_saved_career()
	root.size = Vector2i(390, 844)
	await _settle()

	await _t("_test_start_keeps_old_save")
	await _t("_test_picker")
	await _t("_test_take")
	await _t("_test_hub_week")
	await _t("_test_views")
	await _t("_test_back_and_continue")
	await _t("_test_pc_width")
	await _t("_test_letter_taken")
	await _t("_test_letter_declined")
	await _t("_test_offers")
	await _t("_test_new_season")
	await _t("_test_retire")

	_state.delete_saved_career()
	print(Ran.line("State screens", self))
	quit(0 if _failures.is_empty() else 1)


func _md5() -> String:
	return FileAccess.get_md5(SAVE)


func _menu_mode() -> String:
	return str(current_scene.get("_mode")) if current_scene != null else ""


## New career, the state start on the year step, Start, and Yes to replace the
## old career: Choose your club opens and nothing is written to disk.
func _open_picker() -> String:
	var why: String = await MainMenu.new_career(self)
	if why != "":
		return why
	await _settle(8)
	why = await NewCareer.pick_year(self, "state")
	if why != "":
		return "state start: " + why
	await _settle(8)
	if not bool(current_scene.get("_pick_state")):
		return "the state start is not picked"
	var b := S.find(self, "StartCareer")
	if b == null:
		return "no StartCareer"
	NewCareer._into_view(b)
	await _settle()
	why = await S.tap(self, "StartCareer")
	if why != "":
		return why
	await _settle(8)
	if S.find(self, "ConfirmNewCareer") != null:
		why = await S.tap(self, "ConfirmNewCareer")
		if why != "":
			return why
	return "" if await S.at(self, "state_pick") else "Start did not reach Choose your club (at %s)" % _router.current()


## An AFL career on disk; the state start runs to Choose your club and the old
## save is untouched; Back returns to the options with the state start picked.
func _test_start_keeps_old_save() -> void:
	_state.reset()
	_state.replay_seed = SUITE_SEED
	_state.start_season("COL", _db.club_list("COL"))
	_check(_state.save_career(), "(setup) an old AFL career is saved")
	var was := _md5()
	_state.reset()
	_check(await MainMenu.open(self), "The title opens")
	var why := await _open_picker()
	_check(why == "", "The state start opens Choose your club (%s)" % why)
	_check(_md5() == was and str(_state.saved_career_meta().get("club", "")) == "COL",
			"Choosing a state club writes nothing over the old career")
	_check(bool(_state.state_picking) and _state.season != null and str(_state.my_club) == ""
			and int(_state.season_year) == 2027,
			"The 2027 season is set up with every AFL club run by its own staff (%d)" % int(_state.season_year))
	why = await Sheets.tap_back(self)
	_check(why == "" and await S.at(self, "main"), "Back on Choose your club returns to the title (%s)" % why)
	_check(_menu_mode() == "setup" and bool(current_scene.get("_pick_state")),
			"Back returns to the options with the state start still picked (%s)" % _menu_mode())
	_check(_md5() == was and not bool(_state.state_picking),
			"Back drops the unsaved career and keeps the old one on disk")


## The leagues a tab each, the tiles and the sheet's facts.
func _test_picker() -> void:
	_state.replay_seed = SUITE_SEED
	_state.career_seed = SUITE_SEED
	var why := ""
	var b := S.find(self, "StartCareer")
	if b != null:
		NewCareer._into_view(b)
		await _settle()
		why = await S.tap(self, "StartCareer")
		await _settle(8)
		if S.find(self, "ConfirmNewCareer") != null:
			why += await S.tap(self, "ConfirmNewCareer")
	_check(why == "" and await S.at(self, "state_pick"), "Start again opens Choose your club (%s)" % why)
	var counts := {}
	for id in ["SANFL", "WAFL", "VFL"]:
		why = await S.tap(self, "StateLeague_" + id)
		await _settle()
		var tiles := S.find_all(self, "StatePick_*")
		counts[id] = tiles.size()
		var all_there := true
		for code in _job.standalone(id):
			all_there = all_there and S.find(self, "StatePick_" + str(code)) != null
		_check(why == "" and tiles.size() == _job.standalone(id).size() and tiles.size() == 8 and all_there,
				"The %s tab shows its 8 standalone clubs (%d)" % [id, tiles.size()])
	# A tile's sheet: the club's 2026, its list and the board's goal, as the game sets them.
	var tile := S.find(self, "StatePick_" + CLUB)
	_check(tile != null, "Werribee's tile is on the VFL tab")
	if tile == null:
		return
	var sc := S.find(self, "StatePickScroll") as ScrollContainer
	if sc != null:
		sc.ensure_control_visible(tile)
		await _settle()
	why = await S.tap(self, "StatePick_" + CLUB)
	var sheet := S.find(self, "StatePickSheet")
	_check(why == "" and sheet != null, "A tap on Werribee opens its sheet (%s)" % why)
	var rank := int(_job.ranks(_state, "VFL").get(CLUB, 0))
	var goal: Dictionary = _job.first_goal(_state, CLUB, rank)
	var g := S.find(self, "SheetGoal") as Label
	_check(g != null and not goal.is_empty() and g.text.contains(str(goal["text"]).to_lower()),
			"The sheet gives the board's goal the job starts with (%s)" % (g.text if g != null else "none"))
	var row: Dictionary = _db.state_ladder.get(CLUB, {})
	var f := S.find(self, "SheetFinish") as Label
	_check(f != null and not row.is_empty() and f.text.contains(_state.ordinal(int(row["pos"]))),
			"The sheet gives Werribee's 2026 finish (%s)" % (f.text if f != null else "none"))
	why = await S.tap(self, "StatePickCancel")
	await _settle()
	_check(why == "" and S.find(self, "StatePickSheet") == null and _router.current() == "state_pick",
			"Back on the sheet closes it and stays on Choose your club (%s)" % why)
	# Android Back with the sheet open closes only the sheet; the unsaved career stays.
	why = await S.tap(self, "StatePick_" + CLUB)
	_router.handle_back(true)
	await _settle()
	_check(why == "" and S.find(self, "StatePickSheet") == null and _router.current() == "state_pick"
			and _state.state_picking and _state.season != null,
			"Android Back closes the open sheet and keeps Choose your club (%s)" % _router.current())


## Take: the job starts, the career saves for the first time and the hub opens.
func _test_take() -> void:
	var was := _md5()
	var rank := int(_job.ranks(_state, "VFL").get(CLUB, 0))
	var goal: Dictionary = _job.first_goal(_state, CLUB, rank)
	var why := await S.tap(self, "StatePick_" + CLUB)
	why += await S.tap(self, "StatePickTake")
	_check(why == "" and await S.at(self, "state_hub"), "Take opens the State Hub (%s)" % why)
	_check(_job.on(_state) and _job.club(_state) == CLUB and not bool(_state.state_picking),
			"He coaches Werribee")
	_check(_md5() != was and str(_state.saved_career_meta().get("club", "")) == CLUB,
			"Take saves the new career over the old one (club on the title: %s)" % _state.saved_career_meta().get("club", ""))
	var b: Dictionary = _state.state_job.get("board", {})
	_check(str(b.get("goal", {}).get("text", "")) == str(goal.get("text", "-")),
			"The board's goal is the one the sheet showed (%s)" % b.get("goal", {}).get("text", ""))
	_check(_state.resume_screen() == "state_hub", "A saved state career resumes on the State Hub")
	_check(_router.stack.count("state_pick") == 0, "Choose your club is off the back stack")


## Sim the week plays one AFL week and saves.
func _test_hub_week() -> void:
	_state.autosave_enabled = true
	var wk: Dictionary = _week.next(_state)
	_check(S.find(self, "StateWeek") != null and S.find(self, "StateBoardLine") != null
			and S.find(self, "StateStanding") != null and S.find(self, "StateHubSim") != null,
			"The hub shows his week, the board, where he stands and Sim the week (%s)" % wk.get("kind", ""))
	_check(S.find(self, "StateNoGames") != null and S.find(self, "StateLadderPosition") == null,
			"Before his first game, no ladder place is given")
	var board := S.find(self, "StateBoardLine") as Label
	_check(board != null and board.text.contains(str(_state.state_job["board"]["goal"]["text"])),
			"The board line gives the goal (%s)" % (board.text if board != null else "none"))
	var week0: int = _week.afl_week(_state)
	var was := _md5()
	var why := await S.tap(self, "StateHubSim")
	await _idle()
	_check(why == "" and _week.afl_week(_state) == week0 + 1 and _router.current() == "state_hub",
			"Sim the week plays one AFL week (%d to %d)" % [week0, _week.afl_week(_state)])
	_check(_md5() != was, "The week is saved")
	# Weeks until his first result shows.
	var n := 0
	while n < 6 and S.find(self, "StateLastResult") == null:
		await S.tap(self, "StateHubSim")
		await _idle()
		n += 1
	var last := S.find(self, "StateLastResult") as Label
	var res: Dictionary = _week.last(_state)
	_check(last != null and not res.is_empty() and last.text.contains(_week.result_line(CLUB, res)),
			"His last result shows on the hub (%s)" % (last.text if last != null else "none"))
	_check(S.find(self, "StateLadderPosition") != null, "Once he has played, his ladder place shows")
	_state.autosave_enabled = false


## The four views open from the foot and close by Close and by Back.
func _test_views() -> void:
	for spec in [["StateHubLadder", "StateLadderSheet"], ["StateHubList", "StateListSheet"],
			["StateHubNews", "StateNewsSheet"], ["StateHubClub", "StateClubSheet"]]:
		var why := await S.tap(self, str(spec[0]))
		var open := S.find(self, str(spec[1])) != null
		why += await S.tap(self, str(spec[1]) + "Close")
		await _settle()
		_check(why == "" and open and S.find(self, str(spec[1])) == null,
				"%s opens its view and Close shuts it (%s)" % [spec[0], why])
	await S.tap(self, "StateHubList")
	var sheet := S.find(self, "StateListSheet")
	var men: Array = load("res://scripts/state/StateLists.gd").men(_state, CLUB)
	var names := 0
	if sheet != null:
		var want := {}
		for p in men:
			want[_db.player_display_name(p)] = true
		for l in sheet.find_children("*", "Label", true, false):
			names += 1 if want.has((l as Label).text) else 0
	_check(men.size() > 0 and names >= men.size() - 1, "The list view names his men (%d of %d)" % [names, men.size()])
	_router.handle_back(true)
	await _settle()
	_check(S.find(self, "StateListSheet") == null and _router.current() == "state_hub",
			"Android Back closes a view and stays on the hub")


## Back on the hub goes to the title with the career kept; Continue returns.
func _test_back_and_continue() -> void:
	_state.save_career()
	_router.handle_back(true)
	_check(await S.at(self, "main"), "Back on the hub goes to the title")
	_check(MainMenu.has_continue(self) or MainMenu.has_resume(self), "The title offers the state career")
	var meta := MainMenu.career_meta(self, true) as Label
	_check(meta != null and meta.text.contains(_db.club_name(CLUB)),
			"The title names Werribee (%s)" % (meta.text if meta != null else "none"))
	var why := await MainMenu.resume(self) if MainMenu.has_resume(self) else await MainMenu.continue_saved(self)
	_check(why == "" and await S.at(self, "state_hub"), "Continue opens the State Hub (%s)" % why)


## On a PC the ladder sits beside the week.
func _test_pc_width() -> void:
	root.size = Vector2i(1280, 720)
	await _settle(10)
	_check(S.find(self, "StateHubColumns") != null and S.find(self, "StateLadder") != null,
			"On a PC the hub's ladder sits in its own column")
	root.size = Vector2i(390, 844)
	await _settle(10)
	_check(S.find(self, "StateHubColumns") == null and S.find(self, "StateLadder") != null,
			"On a phone the ladder sits under the week")


## To the AFL season's close; a letter, taken by a tap.
func _test_letter_taken() -> void:
	var n := 0
	while n < 80 and not _state.season.is_season_over():
		_job.step(_state)
		n += 1
	var h: Dictionary = (_state.state_job["history"] as Array)[-1]
	if not _job.letter_open(_state):
		# The seed's season was not strong enough for a letter; the rule is
		# the state career suite's to check. Here the screens need one.
		h["met"] = true
		h["finals"] = true
		_job._letter(_state)
	_check(_job.letter_open(_state), "A letter is open at the AFL season's close")
	_check(_state.save_career(), "The career saves with the letter open")
	_router.replace("state_hub")
	await _settle(8)
	var l: Dictionary = _job.letter(_state)
	var code := str(l.get("code", ""))
	var head := S.find(self, "StateLetterHead") as Label
	_check(head != null and head.text.contains(str(l.get("name", "-"))) and S.find(self, "StateVerdict") != null,
			"The hub shows his season's verdict and the letter from %s" % l.get("name", ""))
	var joins := int(l.get("joins", 0)) > 0
	var why := await S.tap(self, "StateLetterTake")
	await _idle()
	if joins:
		_check(why == "" and _router.current() == "state_hub" and S.find(self, "StateHubDraft") != null,
				"Taking a joining club's job leads on to its first National Draft (%s)" % why)
		why = await S.tap(self, "StateHubDraft")
		await _idle()
	_check(why == "" and _router.current() != "state_hub" and str(_state.my_club) == code and not _job.on(_state),
			"Taking the job makes him %s's senior coach and leaves the State Hub (at %s)" % [code, _router.current()])


## Loaded back to the letter, he stays: the next season starts at Werribee.
func _test_letter_declined() -> void:
	_check(_state.load_career() and _job.letter_open(_state), "The career loads back to the open letter")
	_router.stack = ["main"]
	_router.replace("state_hub")
	await _settle(8)
	var why := await S.tap(self, "StateLetterStay")
	await _idle()
	var answered := S.find(self, "StateLetterAnswered") as Label
	_check(why == "" and answered != null and answered.text.contains("You stay at"),
			"Stay answers the letter (%s)" % (answered.text if answered != null else why))
	_check(S.find(self, "StateHubNewSeason") != null, "Then the next season is the decision")
	_check(_state.save_career(), "(setup) the 2027 close is saved, the letter answered")


## Loaded back to the 2027 close at Werribee: Start the 2028 season.
func _test_new_season() -> void:
	_check(_state.load_career() and _job.club(_state) == CLUB, "The career loads back to the 2027 close")
	_router.stack = ["main"]
	_router.replace("state_hub")
	await _settle(8)
	var why := await S.tap(self, "StateHubNewSeason")
	await _idle()
	_check(why == "" and int(_state.season_year) == 2028 and _job.club(_state) == CLUB
			and S.find(self, "StateHubSim") != null,
			"Start the 2028 season: Werribee again, a week to play (%d)" % int(_state.season_year))
	_check(_state.season_wrap.is_empty() and not _state.needs_season_wrap(),
			"No AFL off-season briefing is left waiting for a state coach")
	_check(_state.save_career(), "(setup) the 2028 season is saved")


## True when a label under `node` reads exactly `t`.
func _has_text(node: Node, t: String) -> bool:
	if node is Label and (node as Label).text == t:
		return true
	for c in node.get_children():
		if _has_text(c, t):
			return true
	return false


## Sacked at the 2027 close with a reprieve left: the offers, and a job taken
## by a tap.
func _test_offers() -> void:
	_state.state_job["reprieves"] = 1
	_job._sacked(_state)
	var offers: Array = _job.offers(_state)
	_router.replace("state_hub")
	await _settle(8)
	_check(offers.size() > 0 and S.find(self, "StateOffers") != null, "Sacked, the hub shows %d job offers" % offers.size())
	var shown := 0
	for o in offers:
		shown += 1 if S.find(self, "StateTakeOffer_" + str(o["code"])) != null else 0
	_check(shown == offers.size(), "Each offer has its own Take (%d of %d)" % [shown, offers.size()])
	if offers.is_empty():
		return
	var to := str(offers[0]["code"])
	var b := S.find(self, "StateTakeOffer_" + to)
	var sc := S.find(self, "StateHubScroll") as ScrollContainer
	if sc != null and b != null:
		sc.ensure_control_visible(b)
		await _settle()
	var why := await S.tap(self, "StateTakeOffer_" + to)
	await _idle()
	_check(why == "" and _job.club(_state) == to and _router.current() == "state_hub",
			"He takes the job at %s (%s)" % [to, why])
	# The season gone is still his old club's; the new job is a line of its own.
	var gone: Dictionary = (_state.state_job["history"] as Array)[-1]
	var new_job := S.find(self, "StateNewJob") as Label
	_check(str(gone.get("club", "")) == CLUB and new_job != null and new_job.text.contains(_db.club_name(to))
			and _has_text(root, "Your %d season at %s" % [int(_state.season_year), _db.club_short(CLUB)]),
			"The hub shows Werribee's season and then the new job (%s)" % (new_job.text if new_job != null else "none"))
	var ui = load("res://scripts/ui/UiKit.gd")
	_check(str(ui.club_override) == to, "The hub now wears %s's colours (%s)" % [to, str(ui.club_override)])


## Sacked again from a saved career: Retire ends it; the menu, and Continue
## shows the record.
func _test_retire() -> void:
	_check(_state.load_career() and _job.club(_state) == CLUB, "The career loads back at Werribee")
	_state.state_job["reprieves"] = 1
	_job._sacked(_state)
	_router.stack = ["main"]
	_router.replace("state_hub")
	await _settle(8)
	var b := S.find(self, "StateRetire")
	var sc := S.find(self, "StateHubScroll") as ScrollContainer
	if sc != null and b != null:
		sc.ensure_control_visible(b)
		await _settle()
	var why := await S.tap(self, "StateRetire")
	await _settle()
	_check(why == "" and _job.over(_state) and S.find(self, "StateCareerOver") != null
			and S.find(self, "StateSeason_2027") != null,
			"Retire ends his coaching career and shows his record (%s)" % why)
	_check(_has_text(root, "Your coaching career") and S.find(self, "StateHubLadder") == null
			and S.find(self, "StateHubList") == null and S.find(self, "StateHubNews") != null,
			"With no club, the page is his coaching career: no ladder or list to open")
	why = await S.tap(self, "StateHubMenu")
	_check(why == "" and await S.at(self, "main"), "Main menu goes to the title (%s)" % why)
	var ui = load("res://scripts/ui/UiKit.gd")
	_check(str(ui.club_override) == "", "His club's colours end with the hub (%s)" % str(ui.club_override))
	_check(_state.resume_screen() == "state_hub", "A finished state career still opens on its record")
