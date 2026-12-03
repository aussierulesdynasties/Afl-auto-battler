extends SceneTree
## godot --headless --path . --script tests/run_user_flows_tests.gd
## The critical journeys in docs/flows/user-flow.md, end to end
## (intake:testing-user-flows, 2026-12-03). Each journey is walked the way a
## coach walks it: real taps (tests/tap.gd) through the screen wrappers
## (tests/screens/), and the Escape key where the journey uses the device's
## Back. After each journey the career is read back from the save file on disk
## (CareerSave.read), never only from memory, so a button that shows success
## and saves nothing fails. Journeys and their layers:
##   J1 Continue from disk, a corrupt save, no save at all
##   J2 New career over a saved one (Cancel, then confirm), the interview's Back
##   J4 Sim the week on the hub, and the hub's Back with the career kept
##   J5 Play match, then Back on the preview: nothing starts
##   J6 The pre-season's Back, then Continue with the career still in memory
##   J7 Season end to the next season through Season review and the National
##      Draft; a sacked coach's Season review holds the draft
##   J9 Leaving from Settings: Main menu, Delete career (Cancel, then confirm)
## J7 and F-055's first path run in tests/run_user_flows_2_tests.gd (PARTS).
## J3 (Club Forge) is covered by back_nav's _test_cold_boot_forge and the forge
## suites, J8 (sacked, moving clubs) by career_ui_4's _test_sacked_job_choice_taps,
## and the full first route to Round 1 by full_route: they are not repeated here.
##
## Open finding F-055 (docs/intake-findings.md): a passing test of today's back
## stack and a strict expected-fail twin (_xfail) of the intended one. When a
## fix lands, the expected-fail check fails and says so: delete the _current
## test and make the _intended one a plain _check.
## Classes that reach an autoload are load()ed: a --script runner compiles
## before the autoloads exist.

const Ran := preload("res://tests/functions_ran.gd")
const Tap := preload("res://tests/tap.gd")
const S := preload("res://tests/screens/screen.gd")
const MainMenu := preload("res://tests/screens/main_menu.gd")
const NewCareer := preload("res://tests/screens/new_career.gd")
const ClubPick := preload("res://tests/screens/club_pick.gd")
const Interview := preload("res://tests/screens/interview.gd")
const Hub := preload("res://tests/screens/hub.gd")
const Preview := preload("res://tests/screens/match_preview.gd")
const Press := preload("res://tests/screens/press.gd")
const SeasonReview := preload("res://tests/screens/season_review.gd")
const DraftBoard := preload("res://tests/screens/draft_board.gd")
const Sheets := preload("res://tests/screens/sheets.gd")

## The coach's club in every journey, and the other career a journey replaces
## or restores, each on its own seed, so whose career is on disk is never a
## coincidence (no other suite here uses GEE with these seeds).
const CLUB := "GEE"
const OTHER := "SYD"
const SEED := {"season": 2028, "preseason": 2029, "season_end": 2030, "sacked_end": 2031, "other": 2032}

## The suite in two runners, each under the 4-minute mark: the season-end walks
## (a whole National Draft each) run in user_flows_2.
const PARTS := [
	{"label": "User flows", "fixtures": ["season", "preseason", "other"], "tests": [
		"_test_j1_continue_from_disk",
		"_test_j1_corrupt_save_stays_on_menu",
		"_test_j1_no_save_no_continue",
		"_test_j2_new_career_over_a_saved_one",
		"_test_j4_sim_the_week_saves",
		"_test_j5_preview_back_starts_nothing",
		"_test_j6_preseason_back_keeps_the_career",
		"_test_j9_settings_main_menu_then_delete",
		"_test_f055_earlier_save_leaves_two_hubs_current",
		"_test_f055_earlier_save_leaves_one_hub_intended",
	]},
	{"label": "User flows 2", "fixtures": ["season_end", "sacked_end"], "tests": [
		"_test_j7_season_end_to_next_season",
		"_test_j7_sacked_review_holds_the_draft",
		"_test_f055_review_draft_leaves_two_hubs_current",
		"_test_f055_review_draft_leaves_one_hub_intended",
	]},
]

var _state: Node
var _router: Node
var _db: Node
var _moves: GDScript
var _arcs: GDScript
var _save: GDScript
var _checks := 0
var _failures: Array[String] = []
## Finding ids whose intended-behaviour check still fails, as expected.
var _xfails: Array[String] = []
## Each starting career, exported once: fixture name -> save bytes.
var _fixture := {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	_state = root.get_node("GameState")
	_router = root.get_node("Router")
	_db = root.get_node("GameDB")
	_moves = load("res://scripts/state/ClubMoves.gd")
	_arcs = load("res://scripts/sim/CoachArcs.gd")
	_save = load("res://scripts/state/CareerSave.gd")
	# Its own files per process: every worktree shares one user:// folder.
	var tag := OS.get_process_id()
	_state.save_path = "user://test_user_flows_%d.save" % tag
	_state.settings_path = "user://test_user_flows_%d.cfg" % tag
	_quiet_settings()
	_state.delete_saved_career()
	root.size = Vector2i(390, 844)   # the reference phone, portrait
	var part: Dictionary = PARTS[_part() - 1]
	_make_fixtures(part["fixtures"])
	# The game saves as it does for a player: at screen changes, through autosave.
	_state.autosave_enabled = true
	for test in part["tests"]:
		await _t(test)
	_state.autosave_enabled = false
	_state.pending_match = {}
	_router.stack = []
	_state.reset()
	_state.delete_saved_career()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_state.settings_path))
	_state.replay_seed = 0   # every career here set its own seed (SEED)
	var elsewhere := []
	for other in PARTS:
		if other != part:
			elsewhere.append_array(other["tests"])
	print(Ran.line(str(part["label"]), self, [], elsewhere))
	print("%s expected failures: %d (%s)" % [part["label"], _xfails.size(), ", ".join(_xfails)])
	for f in _failures:
		print("  FAIL: " + f)
	quit(0 if _failures.is_empty() else 1)


## Which part this runner is: 1 here, 2 in tests/run_user_flows_2_tests.gd.
func _part() -> int:
	return 1


## The settings every journey starts from: no first-visit tips, no week's
## cards, no patch notes, no vignettes, the preview before a match. Each has
## its own suite; here the route is what is tested.
func _quiet_settings() -> void:
	_state.event_sheets = false
	_state.set_setting(load("res://scripts/core/PatchNotes.gd").SEEN_KEY, load("res://scripts/core/PatchNotes.gd").version())
	for key in load("res://scripts/ui/FirstVisitIntro.gd").TEXT:
		_state.set_setting("seen_%s_intro" % key, true)
	_state.set_setting("seen_weekly_loop_intro", true)
	_state.set_vignettes_on(false)
	_state.set_match_way("watch")
	_state.set_confirm_sim_round(false)


# ---------------------------------------------------------------------------
# Fixtures: each starting career built once through GameState and exported
# ---------------------------------------------------------------------------
func _make_fixtures(names: Array) -> void:
	_state.autosave_enabled = false
	var shapes := {
		"season": func(): pass,
		"preseason": func(): _state.open_preseason(),
		"season_end": func():
			_end_season()
			_make_draft_room(),
		"sacked_end": func():
			_end_season()
			_sack(),
		"other": func(): pass,
	}
	for name in names:
		_fixture[name] = _make(name, OTHER if name == "other" else CLUB, shapes[name])
	_state.delete_saved_career()
	_state.reset()


func _make(name: String, club: String, shape: Callable) -> PackedByteArray:
	_state.delete_saved_career()
	_state.reset()
	_state.career_seed = int(SEED[name])
	_state.replay_seed = int(SEED[name])
	_state.start_season(club, _db.club_list(club))
	_state.week_events = []
	shape.call()
	_check(_state.save_career(), "(setup) the %s career saves" % name)
	var bytes: PackedByteArray = _save.export_bytes(_state.save_path)
	_check(not bytes.is_empty(), "(setup) the %s career exports" % name)
	return bytes


## The home-and-away played and the finals done: the season is over.
func _end_season() -> void:
	_state.season.round_index = _state.season.fixture.size()
	_state.ensure_finals()
	_state.season.finals["done"] = true


## Sacked at season's end with jobs on offer (the setup the access matrix uses).
func _sack() -> void:
	_state.coach_arcs = _arcs.ensure(_state.coach_arcs)
	var st: Dictionary = _state.coach_arcs
	_state.board["sacked"] = true
	st["sack"] = {"from": CLUB, "year": int(_state.season_year), "heir": ""}
	st["offers"] = _moves._jobs_after_sack(_state, st)


## The coach has already delisted enough for the National Draft's rule (clubs
## take at least three: draft_room_line). The gate itself, with its Delist and
## Trade routes, is intake_ui's _test_full_list_before_and_during_draft; here the route goes on.
func _make_draft_room() -> void:
	_state.open_offseason()
	for p in (_state.my_list as Array).duplicate():
		if _state.draft_room_short() <= 0:
			break
		_state.release_player(str(p["id"]))
	_check(_state.draft_room_short() <= 0, "(setup) the list has room for the draft (short %d)" % _state.draft_room_short())


## Makes `name`'s career the only save on disk, with nothing in memory: a
## fresh launch. `earlier` (save bytes) goes in first, as its earlier save.
func _put(name: String, earlier := PackedByteArray()) -> bool:
	_state.pending_match = {}
	_router.stack = []
	_state.delete_saved_career()
	if not earlier.is_empty() and _save.import_bytes(earlier, _state.save_path) != "":
		return false
	var ok: bool = _save.import_bytes(_fixture[name], _state.save_path) == ""
	_state.reset()
	_quiet_settings()
	return ok and _state.has_saved_career() and not _state.has_career()


func _disk() -> Dictionary:
	return _save.read(_state.save_path)


func _disk_bytes() -> PackedByteArray:
	if not FileAccess.file_exists(_state.save_path):
		return PackedByteArray()
	return FileAccess.get_file_as_bytes(_state.save_path)


func _disk_round() -> int:
	var d := _disk()
	var season = d.get("season", {})
	return int((season as Dictionary).get("round_index", -1)) if season is Dictionary else -1


## A fresh launch's Continue, by a tap on the menu, then past the press if it
## calls and whatever the week put over the screen. Returns where it landed.
func _continue() -> String:
	if not await MainMenu.open(self):
		return "no menu"
	if not MainMenu.has_continue(self):
		return "no Continue"
	var why: String = await MainMenu.continue_saved(self)
	if why != "":
		return "Continue: " + why
	await S.off(self, "main")
	await _settle_screen()
	return _router.current()


## Waits out a screen change, skips a press conference that calls, and closes
## the week's sheets by their own buttons.
func _settle_screen() -> void:
	for i in range(30):
		if not S.busy(self):
			break
		await process_frame
	await S.settle(self, 8)
	if Press.is_up(self):
		await Press.skip(self)
		await S.settle(self, 8)
	await Hub.clear_sheets(self)


## Escape, the desktop's Back (OP-006): the key goes in as input, the way a
## keyboard sends it, and reaches Router.handle_back.
func _key_escape() -> void:
	for down in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = KEY_ESCAPE
		ev.physical_keycode = KEY_ESCAPE
		ev.pressed = down
		Input.parse_input_event(ev)
		Input.flush_buffered_events()
		await process_frame
	await S.settle(self, 8)


func _hubs() -> int:
	return (_router.stack as Array).count("hub")


func _stack() -> String:
	return ", ".join(PackedStringArray((_router.stack as Array).map(func(k): return str(k))))


# ---------------------------------------------------------------------------
# J1 Launch and Continue
# ---------------------------------------------------------------------------
## Continue on a fresh launch loads the career on disk (OP-015) and opens its
## screen: the hub, over the menu.
func _test_j1_continue_from_disk() -> void:
	_check(_put("season"), "J1: the %s career is on disk and nothing is in memory" % CLUB)
	var at := await _continue()
	_check(at == "hub", "J1: Continue opens the hub (at %s)" % at)
	_check(str(_state.my_club) == CLUB and _state.season != null, "J1: the career in play is %s's (%s)" % [CLUB, _state.my_club])
	_check(_stack() == "main, hub", "J1: the back stack is the menu then the hub (%s)" % _stack())
	_check(str(_disk().get("my_club", "")) == CLUB, "J1: the save on disk is still %s's" % CLUB)


## Negative: a save file that cannot be read. The menu offers no Continue and
## says why on the home itself (T5.Q24); no career loads, and the file is left
## as it was.
func _test_j1_corrupt_save_stays_on_menu() -> void:
	_check(_put("season"), "J1 corrupt: a career is on disk")
	var junk := PackedByteArray()
	for i in range(256):
		junk.append((i * 37 + 11) % 256)
	var f := FileAccess.open(_state.save_path, FileAccess.WRITE)
	f.store_buffer(junk)
	f.close()
	var before := _disk_bytes()
	_check(await MainMenu.open(self), "J1 corrupt: the menu opens")
	_check(not MainMenu.has_continue(self) and not MainMenu.has_resume(self),
			"J1 corrupt: the menu offers no Continue for the unreadable file")
	_check(not _state.load_career(), "J1 corrupt: load_career refuses the file")
	var problem := S.find(self, "SaveProblem")
	_check(_router.current() == "main", "J1 corrupt: the game stays on the menu (at %s)" % _router.current())
	_check(problem != null and str((problem as Label).text) == str(_state.SAVE_UNREADABLE),
			"J1 corrupt: the menu says the career could not be read (%s)" % (str((problem as Label).text) if problem != null else "no line"))
	_check(not _state.has_career(), "J1 corrupt: no career is in play")
	_check(_disk_bytes() == before, "J1 corrupt: the file on disk is unchanged")


## Parity, the hidden control: with no save the menu has no Continue, and the
## call behind it (load_career, OP-015) refuses with nothing in play.
func _test_j1_no_save_no_continue() -> void:
	_state.pending_match = {}
	_state.delete_saved_career()
	_state.reset()
	_quiet_settings()
	_check(await MainMenu.open(self), "J1 no save: the menu opens")
	_check(not MainMenu.has_continue(self) and not MainMenu.has_resume(self), "J1 no save: the menu offers no Continue")
	_check(not _state.load_career(), "J1 no save: load_career refuses")
	_check(not _state.has_career() and _state.season == null, "J1 no save: no career is in play after the refused load")
	_check(not FileAccess.file_exists(_state.save_path), "J1 no save: no file was written")


# ---------------------------------------------------------------------------
# J2 New career over a saved one
# ---------------------------------------------------------------------------
## New career with a career on disk asks first. Cancel leaves the save as it
## was; Start new career goes on to Choose your club. The interview cannot be
## left by Back. Once the coach has a club, the save on disk is the new career.
func _test_j2_new_career_over_a_saved_one() -> void:
	_check(_put("other"), "J2: %s's career is on disk" % OTHER)
	var before := _disk_bytes()
	_check(await MainMenu.open(self), "J2: the menu opens")
	var why: String = await MainMenu.new_career(self)
	_check(why == "", "J2: New career takes a tap (%s)" % why)
	why = await NewCareer.pick_year(self, "2026")
	_check(why == "", "J2: today's league takes a tap (%s)" % why)
	why = await NewCareer.pick_start(self, "real")
	_check(why == "", "J2: Real lists takes a tap (%s)" % why)
	why = await _tap_start()
	_check(why == "" and MainMenu.confirm_new_career_button(self) != null,
			"J2: Start asks before replacing the saved career (%s)" % why)
	why = await S.tap_text(self, "Cancel")
	_check(why == "", "J2: Cancel takes a tap (%s)" % why)
	_check(_router.current() == "main" and MainMenu.confirm_new_career_button(self) == null,
			"J2: Cancel stays on the setup (at %s)" % _router.current())
	_check(_disk_bytes() == before, "J2: after Cancel the saved career on disk is unchanged")
	_check(str(_disk().get("my_club", "")) == OTHER, "J2: the save is still %s's" % OTHER)
	# Again, and this time start the new career.
	why = await _tap_start()
	_check(why == "", "J2: Start again (%s)" % why)
	why = await MainMenu.confirm_new_career(self)
	_check(why == "", "J2: Start new career takes a tap (%s)" % why)
	_check(await S.at(self, "draft"), "J2: Choose your club opens (at %s)" % _router.current())
	why = await ClubPick.choose(self, CLUB)
	_check(why == "" and _router.current() == "interview",
			"J2: a tap on %s leads to the press interview (%s, at %s)" % [CLUB, why, _router.current()])
	if _router.current() != "interview":
		return
	# Negative: Back on the interview (Escape) is refused; the interview stays due.
	var stack_before := _stack()
	await _key_escape()
	_check(_router.current() == "interview" and bool(_state.interview_due),
			"J2: Back does not leave the interview (at %s, due %s)" % [_router.current(), str(_state.interview_due)])
	_check(_stack() == stack_before, "J2: Back leaves the stack as it was (%s)" % _stack())
	why = await Interview.sit(self, "Pat Reid")
	_check(why == "" and not bool(_state.interview_due), "J2: the interview is answered by taps (%s)" % why)
	await S.off(self, "interview")
	await S.off(self, "draft")
	await _settle_screen()
	_check(_router.current() in ["hub", "preseason"], "J2: the new career reaches its first season (at %s)" % _router.current())
	_check(str(_state.my_club) == CLUB, "J2: the coach is %s's (%s)" % [CLUB, _state.my_club])
	var disk := _disk()
	_check(str(disk.get("my_club", "")) == CLUB, "J2: the save on disk is now the new %s career (%s)" % [CLUB, str(disk.get("my_club", ""))])


## Start on the setup: scrolled into reach, then tapped.
func _tap_start() -> String:
	var b := S.find(self, "StartCareer")
	if b == null:
		return "no StartCareer"
	var p := b.get_parent()
	while p != null and not (p is ScrollContainer):
		p = p.get_parent()
	if p != null:
		(p as ScrollContainer).ensure_control_visible(b)
	await S.settle(self)
	return await S.tap(self, "StartCareer")


# ---------------------------------------------------------------------------
# J4 The coaching week
# ---------------------------------------------------------------------------
## Sim the week plays the round, its results come up, and the save on disk
## holds the round. Then Back on
## the hub goes to the menu with the career kept: Continue there reopens it
## without loading from disk.
func _test_j4_sim_the_week_saves() -> void:
	_check(_put("season"), "J4: the %s career is on disk" % CLUB)
	var at := await _continue()
	_check(at == "hub", "J4: Continue opens the hub (at %s)" % at)
	var round_before := int(_state.season.round_index)
	var results_before := (_state.season.results as Array).size()
	_check(S.find(self, "SimRound") != null, "J4: the hub offers Sim the week")
	var why: String = await Hub.sim_week(self)
	_check(why == "", "J4: Sim the week takes a tap (%s)" % why)
	for i in range(600):
		if not S.busy(self) and int(_state.season.round_index) != round_before:
			break
		await process_frame
	await S.settle(self, 8)
	# The round's results come up over the hub; Continue closes them.
	_check(S.find(self, "RoundResults") != null, "J4: the round's results come up")
	why = await S.tap(self, "ResultsContinue")
	_check(why == "", "J4: Continue on the results takes a tap (%s)" % why)
	await _settle_screen()
	var round_after := int(_state.season.round_index)
	_check(round_after == round_before + 1 and (_state.season.results as Array).size() > results_before,
			"J4: the round is played (round %d to %d)" % [round_before, round_after])
	_check(_disk_round() == round_after, "J4: the save on disk holds the played round (disk %d, memory %d)" % [_disk_round(), round_after])
	# Negative of a kind: Back on the hub leaves for the menu but keeps the career.
	var season_id: int = _state.season.get_instance_id()
	await Hub.clear_sheets(self)
	await _key_escape()
	await S.at(self, "main")
	_check(_router.current() == "main" and _state.has_career(), "J4: Back on the hub goes to the menu with the career kept (at %s)" % _router.current())
	_check(MainMenu.has_resume(self) and not MainMenu.has_continue(self), "J4: the menu offers Continue for the career in memory")
	why = await MainMenu.resume(self)
	_check(why == "", "J4: Continue takes a tap (%s)" % why)
	await S.off(self, "main")
	await _settle_screen()
	_check(_router.current() == "hub", "J4: Continue reopens the hub (at %s)" % _router.current())
	_check(_state.season != null and _state.season.get_instance_id() == season_id,
			"J4: the same career in memory, not loaded again from disk")


# ---------------------------------------------------------------------------
# J5 Match day: the preview
# ---------------------------------------------------------------------------
## Play match opens the preview; Back there returns to the hub with no match
## started and nothing played.
func _test_j5_preview_back_starts_nothing() -> void:
	_check(_put("season"), "J5: the %s career is on disk" % CLUB)
	var at := await _continue()
	_check(at == "hub", "J5: Continue opens the hub (at %s)" % at)
	var round_before := int(_state.season.round_index)
	var disk_round := _disk_round()
	_check(Hub.can_play(self), "J5: the hub offers Play match")
	var why: String = await Hub.play_match(self)
	_check(why == "", "J5: Play match opens the preview (%s)" % why)
	_check(_stack() == "main, hub, preview", "J5: the preview is over the hub (%s)" % _stack())
	why = await Preview.back(self)
	_check(why == "", "J5: Back leaves the preview (%s)" % why)
	await _settle_screen()
	_check(_router.current() == "hub" and _stack() == "main, hub", "J5: Back returns to the hub (%s)" % _stack())
	_check((_state.pending_match as Dictionary).is_empty() and _state.pending_sim == null, "J5: no match was started")
	_check(int(_state.season.round_index) == round_before, "J5: no round was played (%d)" % int(_state.season.round_index))
	_check(_disk_round() == disk_round, "J5: the save on disk holds the same round (%d)" % _disk_round())


# ---------------------------------------------------------------------------
# J6 Pre-season
# ---------------------------------------------------------------------------
## Continue on a career in its pre-season opens the pre-season (the hub sends
## it on). Back there goes to the menu with the career kept; Continue reopens
## the pre-season from memory.
func _test_j6_preseason_back_keeps_the_career() -> void:
	_check(_put("preseason"), "J6: the %s career in its pre-season is on disk" % CLUB)
	var at := await _continue()
	if at == "hub":
		await S.at(self, "preseason", 300)
		at = _router.current()
	_check(at == "preseason" and _state.preseason_active(), "J6: Continue opens the pre-season (at %s)" % at)
	_check(_stack() == "main, preseason", "J6: the hub replaced itself with the pre-season (%s)" % _stack())
	var season_id: int = _state.season.get_instance_id()
	await _key_escape()
	await S.at(self, "main")
	_check(_router.current() == "main" and _state.has_career(), "J6: Back on the pre-season goes to the menu, career kept (at %s)" % _router.current())
	var why: String = await MainMenu.resume(self)
	_check(why == "", "J6: Continue takes a tap (%s)" % why)
	await S.off(self, "main")
	await S.at(self, "preseason", 300)
	_check(_router.current() == "preseason", "J6: Continue reopens the pre-season (at %s)" % _router.current())
	_check(_state.season.get_instance_id() == season_id, "J6: the same career in memory, not loaded again")
	_check(str(_disk().get("my_club", "")) == CLUB and _state.preseason_active(), "J6: the save on disk is still %s's" % CLUB)


# ---------------------------------------------------------------------------
# J7 Season end to the next season
# ---------------------------------------------------------------------------
## Hub (season over), Season review, National Draft, the draft by Pick for
## me, Finish draft, the new season's hub. Returns the year the draft finished
## in, or 0 when the walk broke (its checks say where).
func _review_draft_to_new_season(label: String) -> int:
	if not _put("season_end"):
		_check(false, "%s: the %s career at season's end is on disk" % [label, CLUB])
		return 0
	var at := await _continue()
	_check(at == "hub" and _state.season.is_season_over(), "%s: Continue opens the hub with the season over (at %s)" % [label, at])
	var year := int(_state.season_year)
	var why: String = await S.tap_text(self, "Season review")
	_check(why == "" and await S.at(self, "season_review"), "%s: Season review opens from the hub (%s, at %s)" % [label, why, _router.current()])
	why = await SeasonReview.skip_awards(self)
	why += await S.tap(self, "NationalDraft")
	_check(why == "", "%s: a finger reaches National Draft (%s)" % [label, why])
	await S.settle(self, 8)
	if DraftBoard.spots_start_button(self) != null:
		why = await DraftBoard.spots_start(self)
		_check(why == "", "%s: Start on the list-spots sheet (%s)" % [label, why])
	_check(await S.at(self, "draft", 1800) and _state.draft != null and bool(_state.draft.intake_mode),
			"%s: the National Draft opens (at %s)" % [label, _router.current()])
	if _router.current() != "draft":
		return 0
	await DraftBoard.close_meeting(self)
	why = await DraftBoard.finish_draft(self, 60)
	_check(why == "", "%s: Pick for me runs the draft to its end (%s)" % [label, why])
	var fin := S.find(self, "StartSeason")
	_check(fin != null and not (fin as BaseButton).disabled, "%s: Finish draft is on offer" % label)
	why = await S.tap(self, "StartSeason")
	_check(why == "", "%s: Finish draft takes a tap (%s)" % [label, why])
	await S.off(self, "draft", 1800)
	await _settle_screen()
	return year


func _test_j7_season_end_to_next_season() -> void:
	var year := await _review_draft_to_new_season("J7")
	if year == 0:
		return
	_check(_router.current() == "hub", "J7: Finish draft lands on the new season's hub (at %s)" % _router.current())
	_check(int(_state.season_year) == year + 1, "J7: the new season is %d (%d)" % [year + 1, int(_state.season_year)])
	_check(not (_state.draft != null and bool(_state.draft.intake_mode)), "J7: no draft is left open")
	var disk := _disk()
	_check(int(disk.get("season_year", 0)) == year + 1, "J7: the save on disk is in %d (%d)" % [year + 1, int(disk.get("season_year", 0))])
	var drafted := 0
	for p in (_state.season.lists.get(CLUB, []) as Array):
		if int((p as Dictionary).get("draft_year", 0)) == year:
			drafted += 1
	_check(drafted > 0, "J7: %s's new list holds players drafted in %d (%d)" % [CLUB, year, drafted])


## Negative: a sacked coach's Season review holds the National Draft. Its
## button reads Back and returns to the hub; no draft opens and the season
## does not roll over, in memory or on disk.
func _test_j7_sacked_review_holds_the_draft() -> void:
	_check(_put("sacked_end"), "J7 sacked: the sacked %s career at season's end is on disk" % CLUB)
	var at := await _continue()
	_check(at == "hub" and _state.is_sacked(), "J7 sacked: Continue opens the sacked coach's hub (at %s)" % at)
	var year := int(_state.season_year)
	var disk_year := int(_disk().get("season_year", 0))
	var why: String = await S.tap(self, "SackedSeasonReview")
	_check(why == "" and await S.at(self, "season_review"), "J7 sacked: Season review opens from the sacked card (%s)" % why)
	await SeasonReview.skip_awards(self)
	var b := S.find(self, "NationalDraft")
	_check(b != null and str((b as Button).text) == "Back", "J7 sacked: the draft button reads Back (%s)" % (str((b as Button).text) if b != null else "none"))
	why = await S.tap(self, "NationalDraft")
	_check(why == "", "J7 sacked: a finger reaches it (%s)" % why)
	await S.at(self, "hub", 300)
	await _settle_screen()
	_check(_router.current() == "hub" and _stack() == "main, hub", "J7 sacked: it returns to the hub (%s)" % _stack())
	_check(not (_state.draft != null and bool(_state.draft.intake_mode)), "J7 sacked: no National Draft opened")
	_check(int(_state.season_year) == year, "J7 sacked: the season did not roll over (%d)" % int(_state.season_year))
	_check(int(_disk().get("season_year", 0)) == disk_year, "J7 sacked: the save on disk is in the same year (%d)" % int(_disk().get("season_year", 0)))


# ---------------------------------------------------------------------------
# J9 Leaving a career from Settings
# ---------------------------------------------------------------------------
## Settings, Main menu: the career is saved and cleared from memory, and
## Continue loads it back. Settings, Delete career, Cancel: nothing changes.
## Delete career confirmed: the save is gone and the menu has no Continue.
func _test_j9_settings_main_menu_then_delete() -> void:
	_check(_put("season"), "J9: the %s career is on disk" % CLUB)
	var at := await _continue()
	_check(at == "hub", "J9: Continue opens the hub (at %s)" % at)
	var why: String = await Hub.open_settings(self)
	_check(why == "" and Sheets.settings(self) != null, "J9: Settings opens on the hub (%s)" % why)
	why = await _reveal_tap(Sheets.options_main_menu(self, null, true))
	_check(why == "", "J9: a finger reaches Main menu (%s)" % why)
	await S.at(self, "main")
	_check(_router.current() == "main" and _stack() == "main", "J9: Main menu empties the stack to the menu (%s)" % _stack())
	_check(not _state.has_career(), "J9: the career is cleared from memory")
	_check(str(_disk().get("my_club", "")) == CLUB, "J9: the career is on disk")
	_check(MainMenu.has_continue(self), "J9: the menu offers Continue for the saved career")
	at = await _continue()
	_check(at == "hub" and str(_state.my_club) == CLUB, "J9: Continue loads it back (at %s)" % at)
	# Delete, then Cancel: the save stays byte for byte.
	var before := _disk_bytes()
	why = await Hub.open_settings(self)
	_check(why == "", "J9: Settings opens again (%s)" % why)
	why = await _reveal_tap(Sheets.options_delete(self, null, true))
	_check(why == "", "J9: a finger reaches Delete career (%s)" % why)
	why = await _reveal_tap(Sheets.options_delete_cancel(self, null, true))
	_check(why == "", "J9: a finger reaches Cancel on the question (%s)" % why)
	_check(_router.current() == "hub" and _state.has_career(), "J9: Cancel stays on the hub with the career (at %s)" % _router.current())
	_check(_disk_bytes() == before, "J9: after Cancel the save on disk is unchanged")
	# Delete, confirmed.
	why = await _reveal_tap(Sheets.options_delete(self, null, true))
	_check(why == "", "J9: Delete career again (%s)" % why)
	why = await _reveal_tap(Sheets.options_delete_confirm(self, null, true))
	_check(why == "", "J9: a finger reaches Delete on the question (%s)" % why)
	await S.at(self, "main")
	_check(_router.current() == "main" and not _state.has_career(), "J9: Delete goes to the menu with no career (at %s)" % _router.current())
	_check(not _state.has_saved_career() and not FileAccess.file_exists(_state.save_path), "J9: the save file is gone")
	_check(not _state.load_career(), "J9: a load after Delete finds nothing")
	_check(not MainMenu.has_continue(self) and not MainMenu.has_resume(self), "J9: the menu offers no Continue")


## Scrolls `c` into its sheet's view, then a finger's tap.
func _reveal_tap(c: Control) -> String:
	if c == null:
		return "no control"
	var p := c.get_parent()
	while p != null:
		if p is ScrollContainer:
			(p as ScrollContainer).ensure_control_visible(c)
			break
		p = p.get_parent()
	await S.settle(self)
	var why: String = await Tap.tap(c)
	await S.settle(self, 8)
	return why


# ---------------------------------------------------------------------------
# F-055: a second "hub" on the back stack
# ---------------------------------------------------------------------------
# F-055 current: after Season review's National Draft and Finish draft, the
# stack holds the first hub, the review and a second hub.
func _test_f055_review_draft_leaves_two_hubs_current() -> void:
	var year := await _review_draft_to_new_season("F-055 path 1")
	if year == 0:
		return
	_check(_router.current() == "hub", "F-055 path 1: on the new season's hub (at %s)" % _router.current())
	_check(_stack() == "main, hub, season_review, hub", "F-055 path 1: the stack reads main, hub, season_review, hub (%s)" % _stack())


# F-055 intended: one hub on the stack after the same walk.
func _test_f055_review_draft_leaves_one_hub_intended() -> void:
	var year := await _review_draft_to_new_season("F-055 path 1 intended")
	if year == 0:
		return
	_xfail("F-055", _hubs() == 1 and _router.current() == "hub", "one hub on the stack after the review's draft (%s)" % _stack())


## Settings on the hub, then Restore on an earlier save (OP-016): the hub the
## restore opens. Returns false when the walk broke.
func _earlier_save_from_hub(label: String) -> bool:
	if not _put("season", _fixture["other"]):
		_check(false, "%s: %s's career with %s's as its earlier save is on disk" % [label, CLUB, OTHER])
		return false
	var at := await _continue()
	_check(at == "hub" and _stack() == "main, hub", "%s: Continue opens the hub (%s)" % [label, _stack()])
	var why: String = await Hub.open_settings(self)
	_check(why == "", "%s: Settings opens (%s)" % [label, why])
	var line := Sheets.earlier_save(self, 1, null, true)
	_check(line != null, "%s: Settings lists the earlier save" % label)
	if line == null:
		return false
	why = await _reveal_tap(Sheets.restore_save(self, line))
	_check(why == "", "%s: a finger reaches Restore (%s)" % [label, why])
	for i in range(600):
		if not S.busy(self) and str(_state.my_club) == OTHER:
			break
		await process_frame
	await _settle_screen()
	_check(str(_state.my_club) == OTHER and str(_disk().get("my_club", "")) == OTHER,
			"%s: the earlier %s career is in play and on disk" % [label, OTHER])
	return true


# F-055 current: the restored career's hub is pushed over the first hub.
func _test_f055_earlier_save_leaves_two_hubs_current() -> void:
	if not await _earlier_save_from_hub("F-055 path 3"):
		return
	_check(_router.current() == "hub" and _stack() == "main, hub, hub",
			"F-055 path 3: the stack reads main, hub, hub (%s)" % _stack())


# F-055 intended: one hub on the stack after the restore.
func _test_f055_earlier_save_leaves_one_hub_intended() -> void:
	if not await _earlier_save_from_hub("F-055 path 3 intended"):
		return
	_xfail("F-055", _hubs() == 1 and _router.current() == "hub", "one hub on the stack after a restore from the hub (%s)" % _stack())


# ---------------------------------------------------------------------------
func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures.append(what)
		push_error(what)


## A strict expected failure: passes while the intended behaviour of finding
## `id` does not hold, and fails (saying so) once it does.
func _xfail(id: String, intended_holds: bool, message: String) -> void:
	_check(not intended_holds, "%s: intended behaviour now holds (%s); delete its characterization test and make this a plain check" % [id, message])
	if not intended_holds:
		_xfails.append(id)


func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)
