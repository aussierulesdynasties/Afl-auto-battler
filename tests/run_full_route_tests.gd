extends SceneTree
## godot --headless --path . --script tests/run_full_route_tests.gd
## The full route a new player takes, end to end, every step a finger's tap
## (tests/tap.gd) through the screen wrappers (tests/screens/): the main menu,
## New career, today's league on the Real 2027 lists, Melbourne, the press
## interview, the 2027 pre-season simmed to Round 1, Play match, the preview,
## the match skipped to full time, Continue, and back on the hub with the
## result on the ladder and the next round ready to play.
## Director, 2026-12-02: "yes, add the full-route test". The other suites prove
## each screen on its own; this one proves they join up.

const Ran := preload("res://tests/functions_ran.gd")
const S := preload("res://tests/screens/screen.gd")
const MainMenu := preload("res://tests/screens/main_menu.gd")
const NewCareer := preload("res://tests/screens/new_career.gd")
const ClubPick := preload("res://tests/screens/club_pick.gd")
const Interview := preload("res://tests/screens/interview.gd")
const PreSeason := preload("res://tests/screens/preseason.gd")
const Hub := preload("res://tests/screens/hub.gd")
const Preview := preload("res://tests/screens/match_preview.gd")
const Match := preload("res://tests/screens/match.gd")
const Press := preload("res://tests/screens/press.gd")

## Every season in this suite starts from a fixed seed (C15), never the clock.
const SUITE_SEED := 2027
const CLUB := "MEL"
const SAVE := "user://test_full_route.save"
const SETTINGS := "user://test_full_route_settings.cfg"

var _state: Node
var _router: Node
var _checks := 0
var _failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	_state = root.get_node("GameState")
	_router = root.get_node("Router")
	_state.autosave_enabled = false
	_state.save_path = SAVE
	_state.settings_path = SETTINGS
	_state.delete_saved_career()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS))
	root.size = Vector2i(390, 844)   # the reference phone, portrait
	await _t("_test_menu_to_first_match_and_back")
	_state.delete_saved_career()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS))
	_state.replay_seed = 0
	print(Ran.line("Full route", self))
	quit(0 if _failures.is_empty() else 1)


## A fresh install to the hub after Round 1, by taps. The first-visit tips,
## the week's club cards and the pre-match scene each have their own suites;
## here they are switched off so the route itself is what is tested, and a
## sheet that still comes up is closed by its own button, as a player would.
func _test_menu_to_first_match_and_back() -> void:
	_state.reset()
	_state.replay_seed = SUITE_SEED
	_state.event_sheets = false
	for key in load("res://scripts/ui/FirstVisitIntro.gd").TEXT:
		_state.set_setting("seen_%s_intro" % key, true)
	_state.set_setting("seen_weekly_loop_intro", true)
	_state.set_vignettes_on(false)
	_state.set_match_way("watch")
	_state.set_confirm_sim_round(true)

	# The menu, a fresh install: no career to continue.
	_check(await MainMenu.open(self), "The game opens on the main menu (at %s)" % _router.current())
	_check(not MainMenu.has_continue(self), "A fresh install offers no Continue")

	# New career: today's league, the real lists, Start.
	var why := await MainMenu.new_career(self)
	_check(why == "", "New career takes a tap (%s)" % why)
	why = await NewCareer.pick_year(self, "2026")
	_check(why == "", "Today's league takes a tap on the year step (%s)" % why)
	why = await NewCareer.pick_start(self, "real")
	_check(why == "", "Real 2027 lists takes a tap (%s)" % why)
	why = await NewCareer.start(self)
	_check(why == "", "Start opens Choose your club (%s)" % why)
	if why != "":
		return

	# The club, then the press interview for the job.
	_check(ClubPick.has(self, CLUB), "Choose your club offers %s" % CLUB)
	why = await ClubPick.choose(self, CLUB)
	_check(why == "" and _router.current() == "interview",
			"A tap on %s leads to the press interview (%s, at %s)" % [CLUB, why, _router.current()])
	if _router.current() != "interview":
		return
	why = await Interview.sit(self, "Pat Reid")
	_check(why == "" and not bool(_state.interview_due), "The interview is answered by taps (%s)" % why)
	await S.off(self, "interview")
	await S.off(self, "draft")
	_check(_state.my_club == CLUB and int(_state.season_year) == 2027,
			"The coach of %s starts in 2027 (club %s, year %d)" % [CLUB, _state.my_club, _state.season_year])

	# The real lists have no draft: straight into the 2027 pre-season.
	if _router.current() == "hub":
		await S.at(self, "preseason", 300)
	_check(_router.current() == "preseason", "The real lists open on the 2027 pre-season (at %s)" % _router.current())
	if _router.current() != "preseason":
		return
	why = await PreSeason.sim_to_round_one(self)
	_check(why == "" and not _state.preseason_active(), "Sim to Round 1 takes the pre-season to the hub (%s)" % why)
	if _router.current() != "hub":
		return

	# Round 1 on the hub.
	var closed := await Hub.clear_sheets(self)
	var season = _state.season
	var round_before: int = int(season.round_index)
	var played_before: int = (season.results as Array).size()
	_check(round_before == 0 and played_before == 0,
			"Round 1 is next and nothing is played yet (round %d, results %d)" % [round_before, played_before])
	_check(Hub.can_play(self), "The hub offers Play match for Round 1 (sheets closed: %s)" % closed)

	# Play match, the preview, kick off, skip to full time.
	why = await Hub.play_match(self)
	_check(why == "", "Play match opens the preview (%s)" % why)
	if why != "":
		return
	why = await Preview.kick_off(self)
	_check(why == "", "Continue on the preview starts the match (%s)" % why)
	if why != "":
		return
	why = await Match.start_quarter(self)
	_check(why == "", "Start on the coach's box starts the first quarter (%s)" % why)
	why = await Match.skip_to_full_time(self)
	_check(why == "" and Match.at_full_time(self), "Skip to full time reaches the siren (%s)" % why)

	# The result is recorded at the siren, before Continue.
	season = _state.season
	var row: Dictionary = (season.ladder as Dictionary).get(CLUB, {})
	var games := int(row.get("w", 0)) + int(row.get("l", 0)) + int(row.get("d", 0))
	_check(int(season.round_index) == round_before + 1 and (season.results as Array).size() == played_before + 1,
			"Round 1 is recorded (round %d, results %d)" % [season.round_index, (season.results as Array).size()])
	_check(games == 1 and int(row.get("pf", 0)) + int(row.get("pa", 0)) > 0,
			"%s has one game on the ladder with a score (%s)" % [CLUB, str(row)])
	_check(_state.pending_sim == null, "No match is left half played")

	# Continue: back to the hub (by way of the press, if it calls).
	why = await Match.leave(self)
	_check(why == "", "Continue on full time leaves the match (%s)" % why)
	if Press.is_up(self):
		why = await Press.skip(self)
		_check(why == "", "The press conference after the match can be skipped (%s)" % why)
	await S.at(self, "hub", 300)
	closed = await Hub.clear_sheets(self)
	_check(_router.current() == "hub", "Back on the hub after the match (at %s)" % _router.current())
	_check(Hub.can_play(self) or S.find(self, "SimByeRound") != null,
			"The hub is ready for Round 2 (sheets closed: %s)" % closed)


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures.append(what)
		push_error(what)


func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)
