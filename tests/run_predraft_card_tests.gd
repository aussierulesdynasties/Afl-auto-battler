extends SceneTree
## godot --headless --path . --script tests/run_predraft_card_tests.gd
## The recruiting panel's "Before the draft" card (what the list does well,
## the prospects recruiting liked) meets the coach before his first National
## Draft pick the first time he opens the draft, after the press interview, in
## every start that opens on the National Draft (a new club's start); backing
## out to the menu and coming back (in memory or from the save on disk) never
## shows it twice. The real 2027 lists open on no draft, so no card.
## Director, 2026-11-12: "on a fresh save i loaded the draft, didnt select any
## players, backed out to main menu, reloaded the save and Then and only then did
## a 'before the draft' card pop up". Every step is a finger's tap (tests/tap.gd).
const Tap := preload("res://tests/tap.gd")
const Ran := preload("res://tests/functions_ran.gd")
## The screens' buttons, by name, in one place (tests/screens/screen.gd).
const S := preload("res://tests/screens/screen.gd")
const MainMenu := preload("res://tests/screens/main_menu.gd")
const NewCareer := preload("res://tests/screens/new_career.gd")
const ClubPick := preload("res://tests/screens/club_pick.gd")
const Interview := preload("res://tests/screens/interview.gd")

const SUITE_SEED := 4117
const CLUB := "MEL"
const SAVE := "user://test_predraft_card.save"
const SETTINGS := "user://test_predraft_card_settings.cfg"

## Known broken: the 2030 start plays from a shipped history, and the one real
## rating scale (CAREER_VERSION 3, 12 Dec 2026) made the shipped histories
## stale. None can be remade while no match is played (MatchSim.ENGINE_ON,
## docs/TODO.md row 233). Director, 2026-12-12: mark the 2028 and 2030 starts
## known broken until the brain plays matches and the histories are remade;
## then call these two in _run again and empty this list.
const HISTORY_STARTS_OFF := ["_test_new_club_card_first_time", "_test_club_tap_without_interview"]

## The club taken: Melbourne, or Canberra on their own 2030 start (a club
## yet to play has no hub, so its draft is where Continue goes back to).
var _club := CLUB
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
	_state.save_path = SAVE
	_state.settings_path = SETTINGS
	root.size = Vector2i(390, 844)
	await _t("_test_real_lists_no_draft_no_card")
	# The 2030 start's two tests are known broken for now (HISTORY_STARTS_OFF).
	await _t("_test_redraft_never_shows_it")
	_state.autosave_enabled = false
	_state.delete_saved_career()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS))
	print("Predraft card: known broken, not run until matches return: " + ", ".join(PackedStringArray(HISTORY_STARTS_OFF)))
	print(Ran.line("Predraft card", self, [], HISTORY_STARTS_OFF))
	quit(0 if _failures.is_empty() else 1)


## A fresh device and a new career set on New career (by a tap), begun as its
## Start does (Main._start_new_career), autosave on as in the game. The 2030
## start ("2030") plays from a shipped history, which serves unseeded careers.
func _new_career(start: String, challenge := "none", year := "2026") -> void:
	_state.autosave_enabled = false
	_state.delete_saved_career()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS))
	_state.replay_seed = 0 if year == "2030" else SUITE_SEED
	_club = "CANB" if year == "2030" else CLUB
	_state.reset()
	_state.autosave_enabled = true
	await MainMenu.open(self)
	_check((await MainMenu.new_career(self)) == "", "New career takes a tap (%s)" % start)
	await NewCareer.pick_year(self, year)
	current_scene.set("_pick_start", start)
	current_scene.set("_pick_challenge", challenge)
	current_scene.call("_start_new_career")
	await _at("draft")
	_state.replay_seed = SUITE_SEED


func _at(route: String) -> void:
	await S.at(self, route)


func _off(route: String) -> void:
	await S.off(self, route)


func _card() -> Node:
	var n := current_scene.find_child("DraftMeeting", true, false)
	return null if n == null or n.is_queued_for_deletion() else n


## The coach's picks so far in this draft.
func _my_picks() -> int:
	var n := 0
	var d = _state.draft
	if d != null:
		for pk in d.pick_history:
			n += 1 if str(pk["club"]) == _state.coach_club() else 0
	return n


## The club tile, by a tap; the press interview after it, every answer tapped.
## `then` is where its Continue lands: the draft, or the hub on a start with
## no draft before it.
func _take_club_and_sit_interview(label: String, then := "draft") -> void:
	_check(ClubPick.has(self, _club), "%s: Choose your club offers %s" % [label, _club])
	_check(_card() == null, "%s: no card over Choose your club" % label)
	_check((await ClubPick.choose(self, _club)) == "", "%s: the club tile takes a tap" % label)
	await _off("draft")
	_check(_router.current() == "interview", "%s: the press interview comes first (at %s)" % [label, _router.current()])
	if _router.current() != "interview":
		return
	var taps: String = await Interview.sit(self, "Pat Reid", [1, 0, 2, 1, 3, 0, 1])
	await _at(then)
	_check(taps == "" and not _state.interview_due, "%s: the interview is answered by taps (%s)" % [label, taps])


## A career saved on the old real-lists start opens its off-season before the
## draft (row 199): no card over it, and its Start the draft (a tap) brings the
## board and the card. A new club's start opens on the board.
func _start_draft(label: String) -> void:
	var start: Control = current_scene.find_child("FirstOffseasonStart", true, false)
	if start == null:
		return
	_check(_card() == null, "%s: no card over the off-season" % label)
	await _settle()
	var why: String = await Tap.tap(start)
	_check(why == "", "%s: Start the draft takes a tap (%s)" % [label, why])
	await _settle()


## On the board with the card up: it is the first thing, before any pick; its
## To the draft closes it, the draft's tip after it, then Back to the menu.
func _card_first_then_back(label: String) -> void:
	await _start_draft(label)
	var card := _card()
	_check(_router.current() == "draft" and str(current_scene.get("_phase")) == "board" and card != null
			and _my_picks() == 0,
			"%s: 'Before the draft' meets the coach on the board, before his first pick (at %s, phase %s, card %s, picks %d)" % [
				label, _router.current(), current_scene.get("_phase"), card != null, _my_picks()])
	if card != null:
		_check(_text(card).contains("Before the draft"), "%s: the card is the recruiting panel's 'Before the draft'" % label)
		_check(int(_state.draft_meeting_year) == int(_state.season_year), "%s: the meeting is recorded for this draft" % label)
		_check((await Tap.tap(card.find_child("MeetingDone", true, false))) == "", "%s: To the draft takes a tap" % label)
		await _settle()
		_check(_card() == null, "%s: the card closes" % label)
	await _close_tips()
	_check((await Tap.tap(current_scene.find_child("BackToMenu", true, false))) == "", "%s: Back to the menu takes a tap" % label)
	await _at("main")


## Back on the draft, in memory (Continue) and from the save on disk (a fresh
## launch's Continue): no second card.
func _no_repeat(label: String) -> void:
	var live := MainMenu.has_resume(self)
	_check(live, "%s: the menu offers the draft to resume" % label)
	if live:
		_check((await MainMenu.resume(self)) == "", "%s: Continue takes a tap" % label)
		await _at("draft")
		_check(_router.current() == "draft" and _card() == null and _my_picks() == 0,
				"%s: back on the draft in memory, the card does not come again (at %s, card %s)" % [label, _router.current(), _card() != null])
		await _close_tips()
		await Tap.tap(current_scene.find_child("BackToMenu", true, false))
		await _at("main")
	# A fresh launch: nothing in memory, the career on disk.
	_state.reset()
	await MainMenu.open(self)
	var cont := MainMenu.has_continue(self)
	_check(cont, "%s: a fresh launch offers the saved career" % label)
	if not cont:
		return
	_check((await MainMenu.continue_saved(self)) == "", "%s: Continue (from the save) takes a tap" % label)
	await _at("draft")
	_check(_router.current() == "draft" and _state.my_club == _club and _card() == null,
			"%s: the reloaded save opens the draft without a second card (at %s, club %s, card %s)" % [
				label, _router.current(), _state.my_club, _card() != null])


## The real 2027 lists and their Rebuild (director, 2026-12-02: "there should
## be no draft AFTER the draft / just begin pre season with real life lists"):
## the club, the interview, then the 2027 pre-season, with no draft and no card.
func _test_real_lists_no_draft_no_card() -> void:
	for challenge in ["none", "rebuild"]:
		var label := "Real 2027 lists" if challenge == "none" else "Rebuild"
		await _new_career("real", challenge)
		var club: String = str((_state.challenge as Dictionary).get("club", CLUB)) if challenge == "rebuild" else CLUB
		_check(ClubPick.has(self, club) and (await ClubPick.choose(self, club)) == "", "%s: the club tile takes a tap" % label)
		await _off("draft")
		_check(_router.current() == "interview", "%s: the interview comes first (at %s)" % [label, _router.current()])
		_state.finish_interview([1, 0, 2, 1, 3, 0, 1])   # the answers are tapped in the new club's start
		_router.replace("draft")
		await _off("draft")
		_check(_router.current() in ["hub", "preseason"] and _state.season_year == 2027 and _card() == null
				and int(_state.draft_meeting_year) == 0,
				"%s: the 2027 pre-season, no draft and no card (at %s, %d)" % [label, _router.current(), _state.season_year])


## A new club's start (Canberra, 2030): Canberra taken at the 2029 National
## Draft, the interview, then the card, once.
func _test_new_club_card_first_time() -> void:
	await _new_career("real", "none", "2030")
	await _take_club_and_sit_interview("The 2030 start")
	await _card_first_then_back("The 2030 start")
	await _no_repeat("The 2030 start")


## A club taken on the draft screen with the interview already behind the
## coach (a career saved before the interview moved ahead of the draft): the
## card comes straight after the tap, not only once the draft is opened again.
func _test_club_tap_without_interview() -> void:
	await _new_career("real", "none", "2030")
	_state.interview_due = false
	_check(ClubPick.has(self, _club) and (await ClubPick.tap_club(self, _club)) == "", "No interview due: the club tile takes a tap")
	_check(_router.current() == "draft" and str(current_scene.get("_phase")) == "board",
			"No interview due: the tap goes straight to the board (at %s)" % _router.current())
	await _card_first_then_back("No interview due")
	await _no_repeat("No interview due")


## The League redraft has no recruiting panel (it meets before a National
## Draft): not the first time, and not after a reload either.
func _test_redraft_never_shows_it() -> void:
	await _new_career("redraft")
	await _take_club_and_sit_interview("League redraft")
	_check(_router.current() == "draft" and _card() == null, "League redraft: no 'Before the draft' card")
	await _close_tips()
	await Tap.tap(current_scene.find_child("BackToMenu", true, false))
	await _at("main")
	_state.reset()
	await MainMenu.open(self)
	_check(MainMenu.has_continue(self) and (await MainMenu.continue_saved(self)) == "", "League redraft: Continue from the save takes a tap")
	await _at("draft")
	_check(_router.current() == "draft" and _card() == null, "League redraft: still no card after a reload")


## Close the first-visit tips over the screen by their Got it.
func _close_tips() -> void:
	await S.close_tips(self)


func _text(n: Node) -> String:
	var out := []
	for c in n.find_children("*", "Label", true, false):
		out.append((c as Label).text)
	return " ".join(PackedStringArray(out))


func _settle() -> void:
	for i in range(4):
		await process_frame


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures.append(what)
		push_error(what)


func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)
