extends SceneTree
## godot --headless --path . --script tests/run_awards_count_tests.gd
## Awards night's count (T5.Q23b) on a phone in portrait, 390x844: the
## Brownlow counted a round at a tap and live (Watch, Pause, Skip round, Skip
## to the result), the Rising Star at the halfway break, your club's best and
## fairest game by game with its final, a night left part way picked up again,
## and Back. Every control is pressed with a real tap (tests/tap.gd). The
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
	_state.autosave_enabled = false
	_state.save_path = "user://test_awards_count.save"
	_state.settings_path = "user://test_awards_count.cfg"
	_state.replay_seed = SUITE_SEED
	_state.delete_saved_career()
	root.size = PHONE
	await _settle()

	await _t("_test_round_at_a_time")
	await _t("_test_live")
	await _t("_test_skip_before_the_break")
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
func _open(fresh := false) -> Control:
	Engine.time_scale = 1.0
	if fresh or not _started or _state.my_club != "COL" or _state.season == null:
		_state.reset()
		_state.start_season("COL", _db.club_list("COL"))
		_started = not fresh
	Fixture.build(_state, "COL")
	return await _show()


## The night opened over a fresh screen, on the season as it stands.
func _show() -> Control:
	if is_instance_valid(_host):
		_host.free()
	_host = Control.new()
	_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(_host)
	var c: Control = load("res://scripts/ui/SeasonAwards.gd").open(_host)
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

## A round at a tap: Round 1, Round 2, on to the halfway break and the Rising
## Star, then the next round whole; the board holds only the votes read.
func _test_round_at_a_time() -> void:
	var c := await _open()
	var view: Variant = SeasonReview.awards_count(self, c, true)
	var steps: Array = view.steps
	_check(steps.size() == _state.season.fixture.size(),
			"The Brownlow count reads every home-and-away round (%d)" % steps.size())
	var opening := _words(view)
	_check(opening.contains("read game by game from Round 1") and opening.contains("to win the Coleman Medal"),
			"The night opens on the Brownlow, the Coleman Medal named before it (%s)" % opening.substr(0, 240))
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
	var earlier := SeasonReview.count_part(self, "Earlier", c, true)
	_check(SeasonReview.count_part(self, "Latest", c, true) != null and earlier != null
			and _words(earlier).contains("Earlier in Round 1"),
			"The round's last game leads, the round's other games under the board")
	await _tap(SeasonReview.awards_next(self, c, true))
	_check(_text(SeasonReview.count_part(self, "Round", c, true)) == "Round 2", "The next tap reads Round 2 (%s)" % _text(SeasonReview.count_part(self, "Round", c, true)))
	var half: int = view.break_after
	for i in range(half - 2):
		await _tap(SeasonReview.awards_next(self, c, true))
	_check(_text(SeasonReview.count_part(self, "Round", c, true)) == "Round %d" % half and int(view.rounds) == half,
			"A tap a round reaches Round %d (%s)" % [half, _text(SeasonReview.count_part(self, "Round", c, true))])
	await _tap(SeasonReview.awards_next(self, c, true))
	var star: Dictionary = _state.season_awards["rising_star"][0]
	var card := _words(SeasonReview.count_part(self, "RisingStar", c, true))
	_check(card.contains("Rising Star") and card.contains(_name(str(star["id"])))
			and card.contains("nominated in Round %d" % Fixture.RISING_ROUND)
			and _text(SeasonReview.count_part(self, "BoardHeading", c, true)) == "After Round %d" % half,
			"At the halfway break the Rising Star is presented over the board (%s)" % card)
	await _tap(SeasonReview.awards_next(self, c, true))
	_check(SeasonReview.count_part(self, "RisingStar", c, true) == null and _text(SeasonReview.count_part(self, "Round", c, true)) == "Round %d" % (half + 1),
			"Next round after the break reads Round %d" % (half + 1))
	var at: Dictionary = _state.season_awards.get("count_at", {})
	_check(int(at.get("round", -1)) == half + 1 and bool(at.get("break", false)),
			"The night's place is kept as it goes (%s)" % str(at))
	for i in range(steps.size() - half - 1):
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


## Live: Watch reads the games on by themselves and turns to Pause; Pause
## holds the place; Skip round reads the rest of the round and keeps going;
## the Rising Star break holds, then the count reads on; Skip to the result
## shows the final board, which reveals the stored winner.
func _test_live() -> void:
	var c := await _open()
	var view: Variant = SeasonReview.awards_count(self, c, true)
	Engine.time_scale = FAST
	var why := await _tap(SeasonReview.count_part(self, "Watch", c, true))
	_check(why == "" and view.live and _text(SeasonReview.count_part(self, "Watch", c, true)) == "Pause",
			"Watch reads the count by itself; the button becomes Pause (%s)" % why)
	# Round 1 as it is read, a frame at a time: [game, its line].
	var seen := []
	await _until(func() -> bool:
		if int(view.rounds) == 0 and int(view.matches) > 0 \
				and (seen.is_empty() or int(seen.back()[0]) != int(view.matches)):
			seen.append([int(view.matches), _text(SeasonReview.count_part(self, "RoundLine", c, true))])
		return int(view.rounds) > 0)
	var steady := seen.size() >= 3
	for i in range(1, seen.size()):
		steady = steady and int(seen[i][0]) == int(seen[i - 1][0]) + 1 \
				and str(seen[i][1]).ends_with("game %d of %d" % [int(seen[i][0]), (view.steps[0]["matches"] as Array).size()])
	_check(steady, "Live, a round's games are read one at a time (%s)" % str(seen))
	_check(await _until(func() -> bool: return int(view.rounds) >= 3), "Live, the count reads on round after round")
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
	_check(why == "" and int(view.rounds) == r + 1 and int(view.matches) <= 1 and view.live,
			"Skip round reads the rest of the round at once and the count keeps going (round %d to %d)" % [r, int(view.rounds)])
	# Skip round on to the last round before halfway (a game read costs a
	# board drawn again), then live: the break must still hold there.
	for i in range(int(view.break_after)):
		if int(view.rounds) >= int(view.break_after) - 1:
			break
		await _tap(SeasonReview.count_part(self, "SkipRound", c, true))
	Engine.time_scale = FAST
	_check(await _until(func() -> bool: return view.at_break) and SeasonReview.count_part(self, "RisingStar", c, true) != null,
			"Live, the count stops at halfway for the Rising Star")
	_check(await _until(func() -> bool: return not view.at_break and int(view.matches) > 0)
			and SeasonReview.count_part(self, "RisingStar", c, true) == null and view.live,
			"After a moment the count reads on by itself")
	Engine.time_scale = 1.0
	why = await _tap(SeasonReview.count_part(self, "SkipAll", c, true))
	_check(why == "" and view.done() and not view.live and _text(SeasonReview.count_part(self, "Round", c, true)) == "Final count"
			and SeasonReview.count_part(self, "BoardHeading", c, true) == null and SeasonReview.count_part(self, "Latest", c, true) == null
			and SeasonReview.count_part(self, "RisingStar", c, true) == null,
			"Skip to the result after the break shows the final board alone, one Final count (%s)" % why)
	var stored: Dictionary = _state.season_awards["brownlow"][0]
	var top := await _top(c)
	_check(_leaders(c).has(_name(str(stored["id"]))) and top[1] == int(stored["votes"]),
			"The final board's leaders include the stored one (%s %d)" % [str(_leaders(c)), top[1]])
	why = await _tap(SeasonReview.awards_next(self, c, true))
	var winner: Dictionary = _state.season_awards["brownlow_winner"]
	await _settle()
	_check(why == "" and _words(c).contains(_name(str(winner["id"]))) and SeasonReview.awards_count(self, c, true) == null,
			"Reveal winner names the stored medallist (%s)" % _name(str(winner["id"])))


## Skip to the result before the halfway break: the Rising Star is still
## presented, under the final board on his own heading (row 223), and stays there when the night is picked
## up again after a save; one tap on goes to the winner.
func _test_skip_before_the_break() -> void:
	var c := await _open(true)
	await _tap(SeasonReview.awards_next(self, c, true))
	var why := await _tap(SeasonReview.count_part(self, "SkipAll", c, true))
	var view: Variant = SeasonReview.awards_count(self, c, true)
	var star: Dictionary = _state.season_awards["rising_star"][0]
	var card := _words(SeasonReview.count_part(self, "RisingStar", c, true))
	var star_at: int = SeasonReview.count_part(self, "RisingStar", c, true).get_index()
	_check(star_at > SeasonReview.count_part(self, "Board", c, true).get_index()
			and star_at > SeasonReview.count_part(self, "Round", c, true).get_index(),
			"Skipped before the break, the Rising Star comes after the final count and its board (row 223)")
	_check(why == "" and view.done() and card.contains(_name(str(star["id"])))
			and card.contains("nominated in Round %d" % Fixture.RISING_ROUND)
			and _text(SeasonReview.count_part(self, "Round", c, true)) == "Final count" and SeasonReview.count_part(self, "BoardHeading", c, true) == null
			and _text(SeasonReview.awards_next(self, c, true)) == "Reveal winner",
			"Skipped before the break, the Rising Star is presented with the final board (%s)" % card)
	_state.save_career()
	_host.free()
	_state.load_career()
	c = await _show()
	_check(SeasonReview.count_part(self, "RisingStar", c, true) != null and _text(SeasonReview.count_part(self, "Round", c, true)) == "Final count",
			"Picked up again, the skipped night still shows the Rising Star under the final board")
	why = await _tap(SeasonReview.awards_next(self, c, true))
	await _settle()
	var winner: Dictionary = _state.season_awards["brownlow_winner"]
	_check(why == "" and SeasonReview.awards_count(self, c, true) == null and _words(c).contains(_name(str(winner["id"]))),
			"One tap on from there reveals the medallist")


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
	var marked := []
	for i in range(games):
		await _tap(SeasonReview.awards_next(self, c, true))
		if i == 0:
			first = _text(SeasonReview.count_part(self, "RoundLine", c, true))
		if i == 2:
			# Every name is yours: none is marked out as yours, only the leader in bold.
			for row in SeasonReview.count_rows(self, view):
				var flat := (row as PanelContainer).get_theme_stylebox("panel") as StyleBoxFlat
				if flat.border_width_left != 3 \
						or (_bold(SeasonReview.count_cell(self, row, "Name", true)) and str(SeasonReview.count_cell(self, row, "Rank", true).text) not in ["1", "=1"]):
					marked.append(str(row.name))
			for l in SeasonReview.count_part(self, "Latest", c, true).find_children("*", "Label", true, false):
				if _bold(l) and not (l as Label).text.is_valid_int():
					marked.append((l as Label).text)
	_check(marked.is_empty(), "The club count marks no name out as yours, the leader alone in bold (%s)" % str(marked))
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
			for part in ["Name", "Club", "Ineligible"]:
				var l := SeasonReview.count_cell(self, row, part, true) as Label
				if l == null:
					continue
				var need := l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
						l.get_theme_font_size("font_size")).x
				if need > l.size.x + 0.5 or not rr.grow(0.5).encloses(l.get_global_rect()):
					off.append("%s %s '%s' %d of %d" % [row.name, part, l.text, l.size.x, need])
	_check(off.is_empty(), "At %dx%d, %s: the board fits the width, every name whole (%s)" % [size.x, size.y, when, str(off)])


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
