extends SceneTree
## godot --headless --path . --script tests/run_awards_count_tests.gd
## Awards night's count (T5.Q23b) on a phone in portrait, 390x844: the
## Brownlow counted a round at a tap and live (Watch, Pause, Skip round, Skip
## to the result), its rounds at a glance and the run home a game at a time,
## its stops (spec 4.4), Brownlow night on its own with joint medallists, your
## club's best and fairest game by game with its final, a night left part way
## picked up again, and Back. Every control is pressed with a real tap (tests/tap.gd). The
## season's record is made by hand (tests/award_count_fixture.gd) so the count
## is quick and the same every run; the record a played season leaves is
## proved in tests/test_awards.gd.
## Classes are reached through load() and autoload nodes (a --script runner
## compiles before the autoloads exist).

const SeasonReview := preload("res://tests/screens/season_review.gd")

var _state: Node
var _db: Node
var _checks := 0
var _failures: Array[String] = []
var _host: Control

const Tap := preload("res://tests/tap.gd")
const Fixture := preload("res://tests/award_count_fixture.gd")
const Count := preload("res://scripts/sim/AwardsCount.gd")
const PHONE := Vector2i(390, 844)
const BOLD_FONT := preload("res://assets/fonts/ARDSignwriter-Bold.ttf")
## Live, the clock runs this many times faster, so a season reads in seconds.
const FAST := 30.0
## The season under the hand-made record is seeded, so each run is the same.
const SUITE_SEED := 2026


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


func _run() -> void:
	await process_frame
	_state = root.get_node("GameState")
	_db = root.get_node("GameDB")
	View = load("res://scripts/ui/AwardsCountView.gd")
	_state.autosave_enabled = false
	_state.save_path = "user://test_awards_count.save"
	_state.settings_path = "user://test_awards_count.cfg"
	_state.replay_seed = SUITE_SEED
	_state.delete_saved_career()
	root.size = PHONE
	await _settle()

	await _t("_test_round_at_a_time")
	await _t("_test_rows_slide_whole")
	await _t("_test_live")
	await _t("_test_stops")
	await _t("_test_pace")
	await _t("_test_stop_slot")
	await _t("_test_ineligible_on_top")
	await _t("_test_brownlow_night")
	await _t("_test_skip_saves_on_the_way_out")
	await _t("_test_club_count")
	await _t("_test_fits_a_phone")
	await _t("_test_resume")
	await _t("_test_back")
	await _t("_test_older_save")

	Engine.time_scale = 1.0
	print(Ran.line("Awards count", self))
	for f in _failures:
		print("  FAIL: " + f)
	quit(1 if not _failures.is_empty() else 0)


# ---------------------------------------------------------------------------
# Helpers

## A Collingwood season with its whole record, and the night opened on it.
## The record is made again each time (Fixture.build replaces the whole of
## it: the count's place, the awards, the nominations), on one career started
## once; a test that saves and loads asks for a `fresh` one of its own
## (director 2026-11-14: "shrink the tests").
var _started := false
## The count's page script, loaded once the autoloads exist (its statics: the
## stops and the pace).
var View: GDScript
func _open(fresh := false) -> Control:
	Engine.time_scale = 1.0
	# The last night goes first: leaving it keeps its place in the season's
	# awards, which must not land in the season built next.
	if is_instance_valid(_host):
		_host.free()
	if fresh or not _started or _state.my_club != "COL" or _state.season == null:
		_state.reset()
		_state.start_season("COL", _db.club_list("COL"))
		_started = not fresh
	Fixture.build(_state, "COL")
	return await _show()


## The night opened over a fresh screen, on the season as it stands: the
## post-season night, or Brownlow night ("brownlow").
func _show(mode := "season") -> Control:
	if is_instance_valid(_host):
		_host.free()
	_host = Control.new()
	_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(_host)
	var c: Control = load("res://scripts/ui/SeasonAwards.gd").open(_host, mode)
	await _settle()
	return c


## The words on `n` (a control the screens' getters found), "" when there is none.
func _text(n: Node) -> String:
	return str(n.text) if n != null else ""


## Every label's words under n, in order.
func _words(n: Node) -> String:
	var out := ""
	if n == null or not is_instance_valid(n):
		return out
	for l in n.find_children("*", "Label", true, false):
		if (l as Label).is_visible_in_tree():
			out += (l as Label).text + " | "
	return out


func _shown(n: Node) -> bool:
	return n != null and (n as CanvasItem).is_visible_in_tree()


func _tap(n: Node) -> String:
	var why: String = await Tap.tap(n as Control)
	await _settle(2)
	return why


## Frames until done() is true (the clock running FAST); false if it never is.
func _until(done: Callable, frames := 3000) -> bool:
	for i in range(frames):
		if done.call():
			return true
		await process_frame
	return done.call()


func _name(id: String) -> String:
	return _state.award_name({"id": id})


## The board's first row: [name, total] as drawn, once its total has counted up.
func _top(c: Node) -> Array:
	# A total counts up over UiKit.Motion.DUR_COUNT (0.7 s).
	await create_timer(0.8, true, false, true).timeout
	await _settle(2)
	var row = SeasonReview.count_part(self, "Row_1", c, true)
	if row == null:
		return ["", -1]
	return [str(SeasonReview.count_cell(self, row, "Name", true).text), int(str(SeasonReview.count_cell(self, row, "Total", true).text))]


## The names on top of the board as drawn, level ones included ("1" or "=1"):
## level players are listed by name, so the stored leader is among them.
func _leaders(c: Node) -> Array:
	var out := []
	var board = SeasonReview.count_part(self, "Board", c, true)
	if board == null:
		return out
	for row in SeasonReview.count_rows(self, board):
		if str(SeasonReview.count_cell(self, row, "Rank", true).text) in ["1", "=1"]:
			out.append(str(SeasonReview.count_cell(self, row, "Name", true).text))
	return out


func _bold(l: Node) -> bool:
	return l is Label and (l as Label).get_theme_font("font") == BOLD_FONT


# ---------------------------------------------------------------------------
# The tests

## A round at a tap: Round 1 read whole and at a glance (the board alone),
## on to the run home, whose rounds show their games; the board holds only the
## votes read.
func _test_round_at_a_time() -> void:
	var c := await _open()
	var view: Variant = SeasonReview.awards_count(self, c, true)
	var steps: Array = view.steps
	_check(steps.size() == _state.season.fixture.size(),
			"The Brownlow count reads every home-and-away round (%d)" % steps.size())
	var opening := _words(view)
	_check(opening.contains("sealed since Round 1, read round by round") and not opening.contains("Coleman"),
			"The night opens on the Brownlow alone (%s)" % opening.substr(0, 240))
	_check(_text(SeasonReview.awards_next(self, c, true)) == "Next round" and _text(SeasonReview.count_part(self, "Watch", c, true)) == "Watch"
			and _shown(SeasonReview.count_part(self, "SkipRound", c, true)) and _shown(SeasonReview.count_part(self, "SkipAll", c, true)) and _shown(SeasonReview.awards_skip_button(self, c, true)),
			"Before the first round: Watch, Skip round, Skip to the result and Next round")
	var why := await _tap(SeasonReview.awards_next(self, c, true))
	var games := (steps[0]["matches"] as Array).size()
	_check(why == "" and _text(SeasonReview.count_part(self, "Round", c, true)) == "Round 1"
			and _text(SeasonReview.count_part(self, "RoundLine", c, true)) == "of %d · all %d games" % [steps.size(), games],
			"A tap on Next round reads Round 1 whole (%s; %s, %s)" % [why, _text(SeasonReview.count_part(self, "Round", c, true)), _text(SeasonReview.count_part(self, "RoundLine", c, true))])
	var want: Array = Count.board(steps, 1, 0, view.order)
	var top := await _top(c)
	_check(top[0] == _name(str(want[0]["id"])) and top[1] == int(want[0]["total"]),
			"The board holds Round 1's votes only (%s %d)" % [top[0], top[1]])
	_check(SeasonReview.count_part(self, "Latest", c, true) == null and SeasonReview.count_part(self, "Earlier", c, true) == null
			and SeasonReview.count_part(self, "Stops", c, true) != null,
			"A round read at a glance shows its board, not its games; the stop line keeps its place")
	var glance: int = view.glance_rounds()
	_check(glance == steps.size() - View.SLOW_ROUNDS, "Every round but the last %d is read at a glance (%d)" % [View.SLOW_ROUNDS, glance])
	for i in range(glance - 1):
		await _tap(SeasonReview.awards_next(self, c, true))
	_check(int(view.rounds) == glance and SeasonReview.count_part(self, "Latest", c, true) == null,
			"A tap a round reaches Round %d, still at a glance (%s)" % [glance, _text(SeasonReview.count_part(self, "Round", c, true))])
	await _tap(SeasonReview.awards_next(self, c, true))
	_check(SeasonReview.count_part(self, "Latest", c, true) != null and SeasonReview.count_part(self, "Earlier", c, true) == null,
			"In the run home the game just read leads over the board, no list of earlier games")
	var at: Dictionary = _state.season_awards.get("count_at", {})
	_check(int(at.get("round", -1)) == glance + 1 and not at.has("break"),
			"The night's place is kept as it goes (%s)" % str(at))
	for i in range(steps.size() - glance - 1):
		await _tap(SeasonReview.awards_next(self, c, true))
	var last: Dictionary = steps[steps.size() - 1]
	_check(view.done() and _text(SeasonReview.count_part(self, "Round", c, true)) == str(last["label"]).get_slice(" · ", 0)
			and SeasonReview.count_part(self, "Latest", c, true) != null and _text(SeasonReview.count_part(self, "BoardHeading", c, true)) == "Final count",
			"The last round read stays up over the final count (%s, %s)" % [_text(SeasonReview.count_part(self, "Round", c, true)), _text(SeasonReview.count_part(self, "BoardHeading", c, true))])
	var stored: Dictionary = _state.season_awards["brownlow"][0]
	top = await _top(c)
	_check(_leaders(c).has(_name(str(stored["id"]))) and top[1] == int(stored["votes"]),
			"The count ends with the stored leader on top (%s %d)" % [str(_leaders(c)), top[1]])
	_check(_text(SeasonReview.awards_next(self, c, true)) == "Reveal winner" and not _shown(SeasonReview.count_part(self, "Watch", c, true)) and not _shown(SeasonReview.count_part(self, "SkipAll", c, true)),
			"With the count read, the one way on is Reveal winner")


## With motion on, a row that changes place slides there and ends as wide as
## the board, its club and total inside it (clip 6 Dec: a moved row ran past
## the board and lost both).
func _test_rows_slide_whole() -> void:
	for size in [PHONE, Vector2i(320, 640)]:
		root.size = size
		await _rows_slide_whole(size)
	root.size = PHONE
	await _settle()


func _rows_slide_whole(size: Vector2i) -> void:
	var feel = load("res://scripts/ui/Feel.gd")
	feel.test_motion = true
	var c := await _open()
	await _tap(SeasonReview.awards_next(self, c, true))
	await create_timer(0.6, true, false, true).timeout
	await _tap(SeasonReview.awards_next(self, c, true))
	await create_timer(View.SLIDE + 0.3, true, false, true).timeout
	await _settle(2)
	var lane := SeasonReview.count_part(self, "Rows", c, true)
	var bad := []
	var seen := 0
	var view: Variant = SeasonReview.awards_count(self, c, true)
	var row_h: float = view._row_h() if view != null else -1.0
	if lane != null:
		var edge := lane.get_global_rect().end.x + 0.5
		for row in lane.get_children():
			seen += 1
			var total := (row as Node).find_child("Total", true, false) as Control
			var club := (row as Node).find_child("Club", true, false) as Control
			if absf((row as Control).size.x - lane.size.x) > 0.5 or total == null or club == null \
					or total.get_global_rect().end.x > edge or club.get_global_rect().end.x > edge \
					or absf((row as Control).size.y - row_h) > 0.5:
				bad.append(str(row.name))
	feel.test_motion = false
	_check(seen > 0 and bad.is_empty(),
			"At %dx%d, after Round 2 every board row is the board's width and %d px high, its club and total on it (%d rows; off: %s)"
			% [size.x, size.y, row_h, seen, str(bad)])


## Live: Watch reads a round at a glance at a time, and turns to Pause; Pause
## holds the place; Skip round reads the rest of the round and keeps going; the
## run home is read a game at a time; Skip to the result shows the final board,
## which reveals the stored winner.
func _test_live() -> void:
	var c := await _open()
	var view: Variant = SeasonReview.awards_count(self, c, true)
	Engine.time_scale = FAST
	var why := await _tap(SeasonReview.count_part(self, "Watch", c, true))
	_check(why == "" and view.live and _text(SeasonReview.count_part(self, "Watch", c, true)) == "Pause",
			"Watch reads the count by itself; the button becomes Pause (%s)" % why)
	var whole := true
	_check(await _until(func() -> bool:
		whole = whole and int(view.matches) == 0
		return int(view.rounds) >= 3), "Live, the count reads on round after round")
	_check(whole, "Live, a round at a glance lands whole, never a game at a time")
	why = await _tap(SeasonReview.count_part(self, "Watch", c, true))
	var at: Dictionary = view.position()
	_check(why == "" and not view.live and _text(SeasonReview.count_part(self, "Watch", c, true)) == "Resume",
			"Pause stops the count; the button offers Resume (%s)" % why)
	await _settle(30)
	_check(view.position() == at, "A paused count stays where it was (%s, now %s)" % [str(at), str(view.position())])
	await _tap(SeasonReview.count_part(self, "Watch", c, true))
	_check(view.live and _text(SeasonReview.count_part(self, "Watch", c, true)) == "Pause", "Resume reads on")
	Engine.time_scale = 1.0
	var r := int(view.rounds)
	why = await _tap(SeasonReview.count_part(self, "SkipRound", c, true))
	_check(why == "" and int(view.rounds) == r + 1 and int(view.matches) == 0 and view.live,
			"Skip round reads the round at once and the count keeps going (round %d to %d)" % [r, int(view.rounds)])
	# Skip round on to the run home (a round read costs a board drawn again),
	# then live: its games are read one at a time.
	var glance: int = view.glance_rounds()
	while int(view.rounds) < glance:
		await _tap(SeasonReview.count_part(self, "SkipRound", c, true))
	Engine.time_scale = FAST
	var seen := []
	await _until(func() -> bool:
		if int(view.rounds) == glance and int(view.matches) > 0 \
				and (seen.is_empty() or int(seen.back()[0]) != int(view.matches)):
			seen.append([int(view.matches), _text(SeasonReview.count_part(self, "RoundLine", c, true))])
		return int(view.rounds) > glance)
	var steady := seen.size() >= 3
	for i in range(1, seen.size()):
		steady = steady and int(seen[i][0]) == int(seen[i - 1][0]) + 1 \
				and str(seen[i][1]).ends_with("game %d of %d" % [int(seen[i][0]), (view.steps[glance]["matches"] as Array).size()])
	_check(steady, "Live, a round of the run home is read a game at a time (%s)" % str(seen))
	Engine.time_scale = 1.0
	why = await _tap(SeasonReview.count_part(self, "SkipAll", c, true))
	_check(why == "" and view.done() and not view.live and _text(SeasonReview.count_part(self, "Round", c, true)) == "Final count"
			and SeasonReview.count_part(self, "BoardHeading", c, true) == null and SeasonReview.count_part(self, "Latest", c, true) == null
			and SeasonReview.count_part(self, "Stops", c, true) == null,
			"Skip to the result shows the final board alone, one Final count, no stop line (%s)" % why)
	var stored: Dictionary = _state.season_awards["brownlow"][0]
	var top := await _top(c)
	_check(_leaders(c).has(_name(str(stored["id"]))) and top[1] == int(stored["votes"]),
			"The final board's leaders include the stored one (%s %d)" % [str(_leaders(c)), top[1]])
	why = await _tap(SeasonReview.awards_next(self, c, true))
	var winner: Dictionary = _state.season_awards["brownlow_winner"]
	await _settle()
	_check(why == "" and _words(c).contains(_name(str(winner["id"]))) and SeasonReview.awards_count(self, c, true) == null,
			"Reveal winner names the stored medallist (%s)" % _name(str(winner["id"])))


## A hand-made club count of `n` games, AAA's alone (AwardsCount.club_steps'
## shape), game 1 holding `first` ([[id, points, club]]), the rest none.
static func _club_steps(n: int, first: Array) -> Array:
	var st := []
	for i in range(n):
		st.append({"label": "Round %d" % (i + 1), "final": false,
				"matches": [{"home": "AAA", "away": "BBB", "votes": first if i == 0 else []}]})
	return st


## A hand-made Brownlow of `n` rounds, two games a round (AAA v BBB, CCC v
## DDD); Round 1 holds `first` ([[id, votes, club]] in its first game) and
## `second` (its second game), every other game no votes.
static func _steps(n: int, first: Array, second: Array) -> Array:
	var st := []
	for i in range(n):
		st.append({"label": "Round %d" % (i + 1), "matches": [
			{"home": "AAA", "away": "BBB", "votes": first if i == 0 else []},
			{"home": "CCC", "away": "DDD", "votes": second if i == 0 else []}]})
	return st


## The stops (spec 4.4, AC-05), worked on a hand-made season: who hits the
## front, an ineligible man on top, a level top, your players, the order on
## one read, each once-only line once, and the leader who can't be caught.
func _test_stops() -> void:
	var none := func(_id: String) -> bool: return false
	var st := _steps(24, [["r", 36, "AAA"]], [["d", 29, "CCC"]])
	var flags := {}
	var kinds := []
	for l in View.stops_between(st, 0, 0, 1, 0, flags, "votes", none, ""):
		kinds.append(l["kind"])
	_check(kinds == ["leader"], "Round 1 read: the new outright leader is the one stop (%s)" % str(kinds))
	_check(View.stops_between(st, 1, 0, 2, 0, flags, "votes", none, "").is_empty(),
			"The same leader a round on stops nothing")
	var out_r := func(id: String) -> bool: return id == "r"
	kinds = []
	for l in View.stops_between(st, 0, 0, 1, 0, {}, "votes", out_r, "AAA"):
		kinds.append(l["kind"])
	_check(kinds == ["ineligible", "leader", "ours"],
			"One read's lines come ineligible, new leader, ours, in that order (%s)" % str(kinds))
	var lines: Array = View.stops_between(st, 0, 0, 1, 0, {}, "votes", none, "AAA")
	_check(str(lines.back()["text"]).begins_with("3 votes: ") and str(lines.back()["text"]).ends_with("(ours)"),
			"Your player best on ground reads with his 3 votes (%s)" % str(lines.back()))
	# The same man taking the lead and out of reach in one read: one line.
	kinds = []
	for l in View.stops_between(st, 0, 0, 22, 0, {}, "votes", none, ""):
		kinds.append(l["kind"])
	_check(kinds == ["caught"], "Leader and out of reach on one read: \"can't be caught\" alone (%s)" % str(kinds))
	# Yours stop the count only for best on ground: 3 votes in one game.
	var split := _steps(24, [["a", 2, "AAA"]], [["a", 1, "CCC"]])
	split[0]["matches"][1]["votes"] = [["a", 1, "AAA"]]
	kinds = []
	for l in View.stops_between(split, 0, 0, 1, 0, {}, "votes", none, "AAA"):
		kinds.append(l["kind"])
	_check(not kinds.has("ours"), "2 votes and 1 vote in two games: no stop for ours (%s)" % str(kinds))
	var bog := _steps(24, [["a", 3, "AAA"]], [["d", 2, "CCC"]])
	lines = View.stops_between(bog, 0, 0, 1, 0, {}, "votes", none, "AAA")
	_check(str(lines.back()["kind"]) == "ours" and str(lines.back()["text"]) == "3 votes: %s (ours)" % View._name("a"),
			"Best on ground stops the count for ours (%s)" % str(lines.back()))
	var level := _steps(24, [["r", 30, "AAA"]], [["d", 30, "CCC"]])
	_check(View.stops_between(level, 0, 0, 1, 0, {}, "votes", none, "").is_empty(), "A level top stops nothing")
	# AC-05: after Round 22 of 24, every club two games left. Rowell 36,
	# Daicos 29: 29 + 6 = 35 < 36, so Rowell can't be caught; Daicos 30 makes 36
	# and he can.
	var t: Dictionary = Count.totals(st, 22, 0)
	_check(View.caught(st, 22, 0, t, none) == "r", "36 against 29 with two games left: can't be caught (AC-05)")
	var close := _steps(24, [["r", 36, "AAA"]], [["d", 30, "CCC"]])
	_check(View.caught(close, 22, 0, Count.totals(close, 22, 0), none) == "", "36 against 30 with two games left: he can still be caught (AC-05)")
	_check(View.caught(st, 21, 1, Count.totals(st, 21, 1), none) == "",
			"With Daicos's club three games left (29 + 9 = 38), not yet")
	_check(View.caught(st, 24, 0, Count.totals(st, 24, 0), none) == "", "Every game read: the final board says it, no stop")
	_check(View.caught(st, 22, 0, t, out_r) == "d",
			"With the leader ineligible, the eligible man below him is the one who can't be caught")
	var said: Dictionary = View.flags_at(st, 22, 0, "votes", none, 20)
	_check(bool(said.get("caught", false)) and str(said.get("leader", "")) == "r",
			"Picked up after Round 22, the night knows what it has already said (%s)" % str(said))
	# Your club's count (spec 4.5): a man hits the front or can't be caught,
	# at most 5 votes a game; never "ours" (every man is yours), never
	# "ineligible". After game 1, Smith 30 and Jones 10: four games left,
	# 10 + 20 = 30 reaches him; three left, 10 + 15 = 25 doesn't.
	var five := _club_steps(5, [["a", 30, "AAA"], ["b", 10, "AAA"]])
	kinds = []
	var out_a := func(id: String) -> bool: return id == "a"
	for l in View.stops_between(five, 0, 0, 1, 0, {}, "bf", out_a, "AAA"):
		kinds.append(l["kind"])
	_check(kinds == ["leader"], "Club count, four games left: he hits the front, no ours, no ineligible (%s)" % str(kinds))
	var four := _club_steps(4, [["a", 30, "AAA"], ["b", 10, "AAA"]])
	kinds = []
	for l in View.stops_between(four, 0, 0, 1, 0, {}, "bf", none, "AAA"):
		kinds.append(l["kind"])
	_check(kinds == ["caught"], "Club count, three games left: he can't be caught (%s)" % str(kinds))
	_check(View.caught(five, 1, 0, Count.totals(five, 1, 0), none, 5) == ""
			and View.caught(five, 1, 0, Count.totals(five, 1, 0), none, 3) == "a",
			"At 5 votes a game Jones can still catch him; at the umpires' 3 he couldn't")


## Watched live, the night's length is its beats: 3 s a round at a glance, 2 s
## a game in the run home and 1 s more as each of its rounds ends, and 1.5 s
## for each stop line; the final board holds only for its own lines.
func _test_pace() -> void:
	var none := func(_id: String) -> bool: return false
	var st := _steps(24, [["r", 36, "AAA"]], [["d", 29, "CCC"]])
	var live: Dictionary = View.live_seconds(st, none, "")
	# 20 rounds at a glance; run home: 3 rounds of two games and the pause
	# between rounds, and the last round's first game; two stops (Rowell hits
	# the front, then can't be caught). 15% quicker than the first build's 80 s.
	_check(absf(View.ROUND_BEAT - 3.0 / 1.15) < 0.02 and absf(View.GAME_PACE - 2.0 / 1.15) < 0.02
			and absf(View.ROUND_PAUSE - 1.0 / 1.15) < 0.02 and absf(View.STOP_HOLD - 1.5 / 1.15) < 0.02
			and is_equal_approx(View.CLUB_PACE, 2.0),
			"Each Brownlow wait is the first build's / 1.15; the club count's pace is unchanged (%.2f %.2f %.2f %.2f %.2f)"
			% [View.ROUND_BEAT, View.GAME_PACE, View.ROUND_PAUSE, View.STOP_HOLD, View.CLUB_PACE])
	var want: float = 20 * View.ROUND_BEAT + 3 * (2 * View.GAME_PACE + View.ROUND_PAUSE) + View.GAME_PACE \
			+ 2 * View.STOP_HOLD
	_check(is_equal_approx(float(live["seconds"]), want) and absf(want - 80.0 / 1.15) < 0.5
			and live["stops"] == {"leader": 1, "caught": 1},
			"A season reads %.1f s live (80 s / 1.15) with its two stops (%s)" % [want, str(live)])
	var short := _steps(View.SLOW_ROUNDS, [["r", 3, "AAA"]], [])
	_check(is_equal_approx(float(View.live_seconds(short, none, "")["seconds"]),
			3 * (2 * View.GAME_PACE + View.ROUND_PAUSE) + View.GAME_PACE + View.STOP_HOLD),
			"A count of %d rounds or fewer is all read a game at a time" % View.SLOW_ROUNDS)


## The stop line's one slot: each read's first line in it, never more than
## one; live, the next line takes its place.
func _test_stop_slot() -> void:
	var c := await _open()
	var view: Variant = SeasonReview.awards_count(self, c, true)
	var with_lines := 0
	var bad := []
	while not view.done():
		await _tap(SeasonReview.awards_next(self, c, true))
		var slot := SeasonReview.count_part(self, "Stops", c, true)
		var up: Array = slot.find_children("CountStop_*", "Label", true, false) if slot != null else []
		if view.done() and (view.stop_lines as Array).is_empty():
			continue
		var has_lines := not (view.stop_lines as Array).is_empty()
		if slot == null or up.size() > 1 or (up.size() == 1) != has_lines \
				or (up.size() == 1 and (up[0] as Label).text != str(view.stop_lines[0]["text"])):
			bad.append("round %d: %d up of %s" % [int(view.rounds), up.size(), str(view.stop_lines)])
		if not up.is_empty():
			with_lines += 1
	_check(bad.is_empty() and with_lines > 0,
			"A tapped read shows its first stop line alone, in the one slot (%d reads with lines; %s)" % [with_lines, str(bad)])
	view.stop_lines = [{"kind": "leader", "text": "First line.", "club": ""}, {"kind": "ours", "text": "Second line.", "club": ""}]
	view._line = 0
	view.render()
	view._next_line()
	var slot := SeasonReview.count_part(self, "Stops", c, true)
	var up: Array = slot.find_children("CountStop_*", "Label", true, false)
	_check(up.size() == 1 and (up[0] as Label).text == "Second line.", "Live, the next line replaces the last in the slot")


## An ineligible man with the most votes: "ineligible" beside his club on the
## board, named under the final count and at the reveal; the medal goes to
## the eligible player below him.
func _test_ineligible_on_top() -> void:
	await _open()
	var aw: Dictionary = _state.season_awards
	var top: Dictionary = aw["brownlow"][0]
	top["brownlow_eligible"] = false
	aw["brownlow_winner"] = aw["brownlow"][1]
	var more := int(top["votes"]) > int(aw["brownlow"][1]["votes"])
	var c := await _show()
	await _tap(SeasonReview.count_part(self, "SkipAll", c, true))
	var row = SeasonReview.count_part(self, "Row_1", c, true)
	_check(row != null and SeasonReview.count_cell(self, row, "Ineligible", true) != null,
			"The ineligible man on top is marked ineligible on the board")
	# Below 360 wide "ineligible" sits under his name, whole (director, "B: two lines").
	root.size = Vector2i(320, 640)
	var narrow := await _show()
	await _tap(SeasonReview.count_part(self, "SkipAll", narrow, true))
	var nrow = SeasonReview.count_part(self, "Row_1", narrow, true)
	var nm := SeasonReview.count_cell(self, nrow, "Name", true) as Control if nrow != null else null
	var inel := SeasonReview.count_cell(self, nrow, "Ineligible", true) as Label if nrow != null else null
	var whole := inel != null and inel.get_theme_font("font").get_string_size(inel.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
			inel.get_theme_font_size("font_size")).x <= inel.size.x + 0.5
	_check(nm != null and inel != null and whole
			and inel.get_global_rect().position.y >= nm.get_global_rect().end.y - 0.5
			and (nrow as Control).get_global_rect().grow(0.5).encloses(inel.get_global_rect()),
			"At 320 wide, \"ineligible\" sits whole under his name, inside his row")
	root.size = PHONE
	c = await _show()
	await _tap(SeasonReview.count_part(self, "SkipAll", c, true))
	_check((SeasonReview.count_part(self, "MostVotes", c, true) != null) == more,
			"Under the final count he is named only when he polled more than the medallist (%s)" % str(more))
	await _tap(SeasonReview.awards_next(self, c, true))
	await _settle()
	var said := _words(c)
	_check(said.contains(_name(str(aw["brownlow"][1]["id"]))) and said.contains("Most votes: ") == more,
			"The medal goes to the eligible player below him (%s)" % said.substr(0, 200))


## Brownlow night on its own: the count alone, its place kept apart from the
## post-season night's, no outside tap to leave it, and joint medallists
## walking on in turn, A to Z, before Done.
func _test_brownlow_night() -> void:
	await _open(true)
	var aw: Dictionary = _state.season_awards
	var a: Dictionary = aw["brownlow"][0].duplicate()
	var b: Dictionary = aw["brownlow"][1].duplicate()
	b["votes"] = int(a["votes"])
	aw["brownlow_winners"] = [a, b]
	var c := await _show("brownlow")
	_state.season_awards.erase("count_at")  # the post-season night just left
	_check(SeasonReview.awards_count(self, c, true) != null and SeasonReview.awards_skip_button(self, c, true) == null,
			"Brownlow night opens on the count, with no way to skip the whole night")
	await _tap(SeasonReview.awards_next(self, c, true))
	await _tap(SeasonReview.awards_next(self, c, true))
	_host.free()
	var at: Dictionary = _state.awards_nights.get("brownlow_at", {})
	_check(int(at.get("round", -1)) == 2 and not _state.season_awards.has("count_at"),
			"Left part way, its place is kept with the night, not the season's awards (%s)" % str(at))
	c = await _show("brownlow")
	_check(_text(SeasonReview.count_part(self, "Round", c, true)) == "Round 2", "Opened again, it picks up at Round 2")
	await _tap(SeasonReview.count_part(self, "SkipAll", c, true))
	await _tap(SeasonReview.awards_next(self, c, true))
	await _settle()
	var names := [_name(str(a["id"])), _name(str(b["id"]))]
	names.sort_custom(func(x, y): return str(x).naturalnocasecmp_to(str(y)) < 0)
	_check(SeasonReview.awards_count(self, c, true) == null and _words(c).contains("Joint medallists")
			and _words(c).contains(names[0]) and _text(SeasonReview.awards_next(self, c, true)) == "Next medallist",
			"Joint medallists: the first by name walks on, then Next medallist (%s)" % names[0])
	await _tap(SeasonReview.awards_next(self, c, true))
	await _settle()
	_check(_words(c).contains(names[1]) and _text(SeasonReview.awards_next(self, c, true)) == "Done",
			"The second walks on, and Done ends the night (%s)" % names[1])
	await _tap(SeasonReview.awards_next(self, c, true))
	await _settle()
	_check(not is_instance_valid(c), "Done closes Brownlow night")


## Skip answers at once: the night is marked seen and saved on the way out (the
## next screen change, or the app closing or going to the background), not on
## the tap (director, 2026-11-25, bug bash batch F: the save held Skip 0.8-1.2 s).
func _test_skip_saves_on_the_way_out() -> void:
	var c := await _open(true)
	_state.save_career()
	_state.autosave_enabled = true
	var writes: int = _state.saves_written
	var why := await _tap(SeasonReview.awards_skip_button(self, c, true))
	_check(why == "" and bool(_state.season_awards.get("presentation_seen", false)),
			"A real tap on Skip closes the night (%s)" % why)
	_check(_state.saves_written == writes and _state._dirty,
			"Skip writes nothing on the tap and leaves the night to be saved (%d writes)" % (_state.saves_written - writes))
	# What every screen change does first (Router._swap).
	_state.autosave_if_dirty()
	_check(_state.saves_written == writes + 1 and not _state._dirty,
			"The next screen change saves it (%d writes)" % (_state.saves_written - writes))
	_state.autosave_enabled = false
	_state.load_career()
	_check(bool(_state.season_awards.get("presentation_seen", false)),
			"Loaded again, the night stays seen")


## Your club's best and fairest: after the league's awards, its games one at
## a tap, the final last, ending on the stored winner; then the review.
func _test_club_count() -> void:
	var c := await _open()
	await _tap(SeasonReview.count_part(self, "SkipAll", c, true))
	for i in range(12):
		var v = SeasonReview.awards_count(self, c, true)
		if v != null and v.kind == "bf":
			break
		await _tap(SeasonReview.awards_next(self, c, true))
		await _settle()
	var view: Variant = SeasonReview.awards_count(self, c, true)
	_check(view != null and view.kind == "bf" and _text(SeasonReview.count_part(self, "Title", c, true)) == "Copeland Trophy",
			"After the league's awards, Collingwood's Copeland Trophy is counted (%s)" % _text(SeasonReview.count_part(self, "Title", c, true)))
	if view == null:
		return
	_check(_words(view).contains("finals included") and _text(SeasonReview.awards_next(self, c, true)) == "Next game"
			and _shown(SeasonReview.count_part(self, "Watch", c, true)) and not _shown(SeasonReview.count_part(self, "SkipRound", c, true)),
			"The club count reads a game at a tap; Skip round is not offered (%s)" % _text(SeasonReview.awards_next(self, c, true)))
	var games: int = view.steps.size()
	var first := ""
	var stop := ""
	var marked := []
	for i in range(games):
		await _tap(SeasonReview.awards_next(self, c, true))
		if i == 0:
			first = _text(SeasonReview.count_part(self, "RoundLine", c, true))
			stop = _words(SeasonReview.count_part(self, "Stops", c, true))
		if i == mini(4, games - 1) or i == games - 1:
			# A full board under the game's five votes still fits the phone.
			await _fits(c, PHONE, "the club count, game %d" % (i + 1))
		if i == 2:
			# Every name is yours: none is marked out as yours, only the leader in bold.
			for row in SeasonReview.count_rows(self, view):
				var flat := (row as PanelContainer).get_theme_stylebox("panel") as StyleBoxFlat
				if flat.border_width_left != load("res://scripts/ui/stats/StatsSide.gd").EDGE \
						or (_bold(SeasonReview.count_cell(self, row, "Name", true)) and str(SeasonReview.count_cell(self, row, "Rank", true).text) not in ["1", "=1"]):
					marked.append(str(row.name))
			for l in SeasonReview.count_part(self, "Latest", c, true).find_children("*", "Label", true, false):
				if _bold(l) and not (l as Label).text.is_valid_int():
					marked.append((l as Label).text)
	_check(marked.is_empty(), "The club count marks no name out as yours, the leader alone in bold (%s)" % str(marked))
	_check(stop.contains("hits the front."), "After its first game, the club count stops on who hits the front (%s)" % stop)
	_check(first.begins_with("v ") and _text(SeasonReview.count_part(self, "Round", c, true)) == Fixture.FINAL_LABEL
			and _text(SeasonReview.count_part(self, "RoundLine", c, true)) == "v %s" % _db.club_name(Fixture.FINAL_VS)
			and _text(SeasonReview.count_part(self, "BoardHeading", c, true)) == "Final count",
			"Each game reads against its opponent, the final last (%s; %s)" % [first, _text(SeasonReview.count_part(self, "Round", c, true))])
	var stored: Dictionary = _state.season_awards["best_and_fairest"]["COL"][0]
	var top := await _top(c)
	_check(_leaders(c).has(_name(str(stored["id"]))) and top[1] == int(stored["bf"]),
			"The club count ends with the stored winner on top (%s %d)" % [str(_leaders(c)), top[1]])
	await _tap(SeasonReview.awards_next(self, c, true))
	await _settle()
	_check(_words(c).contains(_name(str(stored["id"]))), "Reveal winner presents the club's winner")
	for i in range(6):
		if not is_instance_valid(c):
			break
		await _tap(SeasonReview.awards_next(self, c, true))
		await _settle()
	_check(not is_instance_valid(c) and bool(_state.season_awards.get("presentation_seen", false))
			and not _state.season_awards.has("count_at"),
			"The night ends on the season review, marked seen")


## Every control at least 48 px tall, on the screen, its words whole, at the
## opening, part way through, live, and at the final board, from 390 down to
## 320 wide; the board never runs off the side.
func _test_fits_a_phone() -> void:
	for size in [PHONE, Vector2i(360, 800), Vector2i(320, 640)]:
		root.size = size
		var c := await _open()
		await _fits(c, size, "the opening")
		await _tap(SeasonReview.awards_next(self, c, true))
		await _tap(SeasonReview.awards_next(self, c, true))
		await _fits(c, size, "Round 2")
		await _tap(SeasonReview.count_part(self, "Watch", c, true))
		await _fits(c, size, "live")
		await _tap(SeasonReview.count_part(self, "Watch", c, true))
		await _fits(c, size, "paused")
		var view: Variant = SeasonReview.awards_count(self, c, true)
		while view != null and int(view.rounds) < view.glance_rounds() + 1:
			await _tap(SeasonReview.awards_next(self, c, true))
		await _fits(c, size, "the run home")
		await _tap(SeasonReview.count_part(self, "SkipAll", c, true))
		await _fits(c, size, "the final count")
	root.size = PHONE
	await _settle()


func _fits(c: Control, size: Vector2i, when: String) -> void:
	await _settle(3)
	var screen := Rect2(Vector2.ZERO, Vector2(size))
	var bad := []
	var rects := []
	for b in c.find_children("*", "Button", true, false):
		var button := b as Button
		if not button.is_visible_in_tree():
			continue
		var r := button.get_global_rect()
		var font := button.get_theme_font("font")
		var wide := font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
				button.get_theme_font_size("font_size")).x
		var box := button.get_theme_stylebox("normal")
		var room := r.size.x - box.get_margin(SIDE_LEFT) - box.get_margin(SIDE_RIGHT)
		if r.size.y < 48 or not screen.encloses(r.grow(-0.5)) or wide > room + 0.5:
			bad.append("%s %s h%d w%d text%d" % [button.name, button.text, r.size.y, r.size.x, wide])
		for other in rects:
			if (other as Rect2).grow(-0.5).intersects(r.grow(-0.5)):
				bad.append("%s overlaps" % button.name)
		rects.append(r)
	_check(bad.is_empty(), "At %dx%d, %s: every control 48 px or more, on screen, words whole (%s)" % [size.x, size.y, when, str(bad)])
	var view: Variant = SeasonReview.awards_count(self, c, true)
	var off := []
	if view != null:
		for row in SeasonReview.count_rows(self, view, true):
			var rr := (row as Control).get_global_rect()
			if rr.end.x > size.x + 0.5 or rr.position.x < -0.5:
				off.append(row.name)
			var total := SeasonReview.count_cell(self, row, "Total", true) as Control
			if total != null and not rr.grow(0.5).encloses(total.get_global_rect()):
				off.append("%s total" % row.name)
			# The name may be cut short ("...") on a phone 360 wide or more; the
			# club and "ineligible" never, and below 360 not the name either
			# (director 2026-12-06, "B: two lines": the club goes under it).
			var narrow: bool = size.x < 360
			for part in ["Name", "Club", "Ineligible"]:
				var l := SeasonReview.count_cell(self, row, part, true) as Label
				if l == null:
					continue
				var need := l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
						l.get_theme_font_size("font_size")).x
				if ((part != "Name" or narrow) and need > l.size.x + 0.5) or not rr.grow(0.5).encloses(l.get_global_rect()):
					off.append("%s %s '%s' %d of %d" % [row.name, part, l.text, l.size.x, need])
			var nm := SeasonReview.count_cell(self, row, "Name", true) as Control
			var cl := SeasonReview.count_cell(self, row, "Club", true) as Control
			if nm != null and cl != null:
				var under := cl.get_global_rect().position.y >= nm.get_global_rect().end.y - 0.5
				if under != narrow:
					off.append("%s club %s the name" % [row.name, "under" if under else "beside"])
	# No board row sits over another (the board at rest; a climber passes over
	# only while it slides).
	var shown := []
	if view != null:
		for row in SeasonReview.count_rows(self, view, false):
			if (row as Control).is_visible_in_tree():
				var rr := (row as Control).get_global_rect()
				for other in shown:
					if (other as Rect2).grow(-0.5).intersects(rr.grow(-0.5)):
						off.append("%s over another row" % row.name)
				shown.append(rr)
	_check(off.is_empty(), "At %dx%d, %s: the board fits the width, club and ineligible whole, under the name below 360 (%s)" % [size.x, size.y, when, str(off)])
	# On the reference phone the count never scrolls (Director Bible 41).
	if size == PHONE and view != null:
		var sc := _scroll_of(view as Control)
		var over := sc.get_v_scroll_bar().max_value - sc.size.y if sc != null else 0.0
		_check(over <= 0.5, "At %dx%d, %s: the page fits without scrolling (%d px over)" % [size.x, size.y, when, over])


## The scroll box a control sits in, or null.
static func _scroll_of(n: Node) -> ScrollContainer:
	while n != null and not n is ScrollContainer:
		n = n.get_parent()
	return n as ScrollContainer


## A night left part way is picked up where it was, after a save and a
## reload; a replay starts again from Round 1 and leaves the place alone.
func _test_resume() -> void:
	var c := await _open(true)
	for i in range(3):
		await _tap(SeasonReview.awards_next(self, c, true))
	var at: Dictionary = _state.season_awards.get("count_at", {})
	_check(int(at.get("round", -1)) == 3 and int(at.get("stage", -1)) == 0, "Round 3 read, the place is kept (%s)" % str(at))
	_check(_state.save_career(), "The career saves mid count")
	_host.free()
	_check(_state.load_career(), "The career loads")
	c = await _show()
	_check(_text(SeasonReview.count_part(self, "Round", c, true)) == "Round 3" and _text(SeasonReview.awards_next(self, c, true)) == "Next round",
			"Opened again, the night picks up at Round 3 (%s)" % _text(SeasonReview.count_part(self, "Round", c, true)))
	var view: Variant = SeasonReview.awards_count(self, c, true)
	Engine.time_scale = FAST
	await _tap(SeasonReview.count_part(self, "Watch", c, true))
	await _until(func() -> bool: return int(view.matches) > 1)
	Engine.time_scale = 1.0
	await _tap(SeasonReview.count_part(self, "Watch", c, true))
	var where: Dictionary = view.position()
	_state.save_career()
	_host.free()
	_state.load_career()
	c = await _show()
	view = SeasonReview.awards_count(self, c, true)
	_check(view != null and int(view.rounds) == int(where["round"]) and int(view.matches) == int(where["match"])
			and not view.live and _text(SeasonReview.count_part(self, "Watch", c, true)) == "Watch",
			"Paused part way through a round, it picks up on that game (%s, now %s)" % [str(where), str(view.position() if view != null else {})])
	_state.season_awards["presentation_seen"] = true
	var kept: Dictionary = (_state.season_awards.get("count_at", {}) as Dictionary).duplicate()
	c = await _show()
	view = SeasonReview.awards_count(self, c, true)
	_check(view != null and int(view.rounds) == 0 and SeasonReview.count_part(self, "Opening", c, true) != null,
			"A replay starts again from Round 1")
	await _tap(SeasonReview.awards_next(self, c, true))
	_check(_state.season_awards.get("count_at", {}) == kept, "A replay leaves the kept place alone")


## Skip to season review, by a real tap, ends the night at once and marks it
## seen. Android Back on the season review closes it and keeps its place, as a
## tap outside it does (tests/run_back_nav_tests.gd drives Back itself).
func _test_back() -> void:
	var c := await _open()
	await _tap(SeasonReview.awards_next(self, c, true))
	_check(bool(c.get_meta("keeps_place", false)), "A counted night keeps its place when Back closes it")
	var why := await _tap(SeasonReview.awards_skip_button(self, c, true))
	await _settle()
	_check(why == "" and not is_instance_valid(c) and bool(_state.season_awards.get("presentation_seen", false))
			and not _state.season_awards.has("count_at"),
			"Skip to season review closes the night, marked seen (%s)" % why)


## A season recorded part way (a save from before the record, or one loaded
## during the season) keeps the winner-by-winner reveal.
func _test_older_save() -> void:
	_started = false
	_state.reset()
	_state.start_season("COL", _db.club_list("COL"))
	Fixture.build(_state, "COL")
	_state.award_counts["from"] = 5
	var c := await _show()
	_check(SeasonReview.awards_count(self, c, true) == null and SeasonReview.count_part(self, "Watch", c, true) == null
			and _text(SeasonReview.awards_next(self, c, true)) == "Reveal winner",
			"Without the whole season's record, the winners are revealed one by one")
	await _tap(SeasonReview.awards_next(self, c, true))
	var winner: Dictionary = _state.season_awards["brownlow_winner"]
	_check(_words(c).contains(_name(str(winner["id"]))) and _words(c).contains("Final placings"),
			"The reveal names the stored medallist and the placings")
	if is_instance_valid(_host):
		_host.free()
