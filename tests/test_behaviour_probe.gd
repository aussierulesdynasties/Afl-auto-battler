extends RefCounted
## The behaviour harness (footballing-brain N2, tools/balance.sh behaviour): a
## position log (tools/balance/poslog.gd) read and checked, and scored by
## tools/balance/behaviour_probe.gd into totals a report marks against real AFL.
## Every answer here is known before the probe runs: the logs are written by
## hand in this file or sit in tests/fixtures/poslog/.
## Run through tests/run_behaviour_probe_tests.gd.
## Seeded by design: reads synthetic position logs only; no match, season or draft is played.

var failures: Array[String] = []
var checks := 0

const POSLOG_PATH := "res://tools/balance/poslog.gd"
const PROBE_PATH := "res://tools/balance/behaviour_probe.gd"
const SCORE_PATH := "res://tools/balance/behaviour_score.gd"
const SHAPE_PATH := "res://tools/balance/shape_probe.gd"
const FIXTURES := "res://tests/fixtures/poslog"

## What shape_probe.gd's _measure_side gave for the layout of _layout() with the
## ball at (10, 0) in the hands of man 10, on the fallback oval, before its
## geometry was lifted into side_shape (captured from origin/main, 2026-12-09).
const GOLD_SIDE0 := "{\"area\":3000.0,\"behind\":10,\"carrier_n\":1,\"carrier_opp\":15.0,\"cen_dx\":-7.5,\"cen_gap\":5.0,\"cen_x\":2.5,\"free_5\":12,\"in_zone\":14,\"len\":85.0,\"len_p\":68.0,\"near_opp\":9.02368927001953,\"opp_10\":0,\"opp_20\":5,\"own_10\":1,\"own_20\":3,\"spread\":28.550135506524,\"wid\":40.0,\"wid_p\":40.0}"
const GOLD_SIDE1 := "{\"area\":2400.0,\"behind\":6,\"cen_dx\":12.5,\"cen_gap\":5.0,\"cen_x\":2.5,\"free_5\":12,\"in_zone\":14,\"len\":85.0,\"len_p\":68.0,\"near_opp\":6.60900476243761,\"opp_10\":1,\"opp_20\":3,\"own_10\":0,\"own_20\":5,\"spread\":28.2412360509237,\"wid\":30.0,\"wid_p\":30.0}"


func run() -> void:
	failures.clear()
	checks = 0
	_t("_test_gather_then_kick_in_half_a_second")
	_t("_test_kick_long_after_a_mark")
	_t("_test_opponents_within_three_metres")
	_t("_test_top_speed_from_positions")
	_t("_test_step_across_a_setup_is_skipped")
	_t("_test_marked_kick_length")
	_t("_test_known_layout_length_width_zone")
	_t("_test_thirty_five_players_refused")
	_t("_test_wrong_step_refused")
	_t("_test_events_out_of_order_refused")
	_t("_test_same_log_twice_is_identical")
	_t("_test_section_d_counts_from_events")
	_t("_test_fixtures_read_write_and_score")
	_t("_test_shape_probe_unchanged_on_fallback_oval")
	_t("_test_carrier_speed_at_disposal")
	_t("_test_top_speed_is_the_fastest_step")
	_t("_test_centre_bounce_snapshot")
	_t("_test_throwups_filed_by_where")
	_t("_test_pressure_three_and_more")
	_t("_test_marked_kick_from_the_kick")
	_t("_test_open_play_sampling")
	_t("_test_width_is_the_widest_pair")
	_t("_test_attack_from_the_header")
	_t("_test_disposal_needs_his_own_take")
	_t("_test_scoring_leaves_the_log_unchanged")
	_t("_test_event_before_the_first_frame_refused")
	_t("_test_named_ground_is_its_real_size")
	_t("_test_shape_run_counts_by_the_grounds_arc")
	print(Ran.line("Behaviour probe", self))


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)


const Ran := preload("res://tests/functions_ran.gd")
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


## A harness script, loaded through a guard: a missing or broken file fails as a
## check, never as a script error.
func _script(path: String):
	if not ResourceLoader.exists(path):
		_check(false, "N2 missing: %s does not exist yet" % path)
		return null
	var s = load(path)
	if s == null or not s.can_instantiate():
		_check(false, "N2 %s failed to compile" % path)
		return null
	return s


func _has_static(s, method: String) -> bool:
	for m in s.get_script_method_list():
		if str(m["name"]) == method:
			return true
	return false


## The log's header: the fallback oval (MatchMotion's standard oval: 172.6 x
## 134.8 m to the boundary, goal lines 85 m from the middle), 18 men a side,
## side 0 kicking toward +x.
func _header(n_players := 36) -> Dictionary:
	var players := []
	for i in range(n_players):
		players.append({"id": "p%d" % i, "side": 0 if i < 18 else 1})
	return {"poslog": 1, "hz": 10, "kind": "synthetic", "label": "test", "seed": 1,
			"source": "tests/test_behaviour_probe.gd", "ground": "", "field": [172.6, 134.8],
			"goal_x": 85.0, "attack": [1, -1], "players": players}


## 36 men standing well apart and far from the play: side 0 along y = -60,
## side 1 along y = 60. A test moves the men it is about.
func _parked() -> Array:
	var pos := []
	for i in range(36):
		pos.append(Vector2(-68.0 + 8.0 * (i % 18), -60.0 if i < 18 else 60.0))
	return pos


## The layout of the shape checks: side 0 from x = -40 to 45 on three lines
## 20 m apart, side 1 from x = -45 to 40 on two lines 30 m apart.
func _layout() -> Array:
	var pos := []
	for i in range(18):
		pos.append(Vector2(-40.0 + 5.0 * i, (i % 3 - 1) * 20.0))
	for j in range(18):
		pos.append(Vector2(-45.0 + 5.0 * j, (j % 2) * 30.0 - 15.0))
	return pos


func _frame(tenths: int, pos: Array, ball: Vector2, state: String, holder: int, poss: int) -> Dictionary:
	var p := []
	for v in pos:
		p.append(float(v.x))
		p.append(float(v.y))
	return {"t": tenths / 10.0, "q": 1, "p": p, "b": [ball.x, ball.y, 0.0], "bs": state, "h": holder,
			"poss": poss}


func _event(tenths: int, kind: String, who := -1) -> Dictionary:
	var e := {"t": tenths / 10.0, "e": kind}
	if who >= 0:
		e["i"] = who
	return e


## Frames 0..last tenths with everyone still, and `events` ([tenths, kind, who])
## each written after the frame of its moment (_moving_log).
func _event_log(pos: Array, last: int, events: Array) -> Dictionary:
	return _moving_log(func(_k: int) -> Array: return pos, last, events)


## Frames 0..last tenths with the men where `place` puts them (place.call(k): the
## 36 places in frame k), and `events` ([tenths, kind, who]) each written after
## the frame of its moment. The ball in every frame is where the events put it:
## loose until someone gets it; in the hands of the man who gathered, marked or
## was paid it, up to and at the moment he kicks or handballs; then in flight
## from his boot or hand until the next man has it.
func _moving_log(place: Callable, last: int, events: Array) -> Dictionary:
	var rows := []
	var holder := -1
	var side := -1
	var state := "loose"
	var ball := Vector2(0.0, 30.0)
	for k in range(last + 1):
		var pos: Array = place.call(k)
		for e in events:
			if int(e[0]) == k and str(e[1]) in ["gather", "mark", "free"]:
				holder = int(e[2])
				side = 0 if holder < 18 else 1
				state = "held"
		if holder >= 0:
			ball = pos[holder]
		rows.append(_frame(k, pos, ball, state, holder, side))
		for e in events:
			if int(e[0]) == k:
				rows.append(_event(k, str(e[1]), int(e[2])))
				if str(e[1]) in ["kick", "handball"] and int(e[2]) == holder:
					holder = -1
					state = "flight"
	return {"header": _header(), "rows": rows}


func _measure(log: Dictionary) -> Dictionary:
	var poslog = _script(POSLOG_PATH)
	var probe = _script(PROBE_PATH)
	if poslog == null or probe == null:
		return {}
	var fault: String = poslog.check(log)
	_check(fault == "", "a good log is refused: %s" % fault)
	if fault != "":
		return {}
	var m: Dictionary = probe.measure(log)
	return m


func _test_gather_then_kick_in_half_a_second() -> void:
	var m := _measure(_event_log(_parked(), 10, [[0, "gather", 3], [5, "kick", 3]]))
	if m.is_empty():
		return
	var tip: Dictionary = m["teams"][0]["tip"]
	_check(tip["gen"] == [1, 0, 0, 0], "gather at 0.0 s, kick at 0.5 s: general play 0-1 s band, got %s" % str(tip["gen"]))
	_check(tip["stop"] == [0, 0, 0, 0], "no disposal after a mark or free here, got %s" % str(tip["stop"]))
	_check(int(m["teams"][0]["disposals"]) == 1 and int(m["teams"][1]["disposals"]) == 0,
			"one disposal, by side 0")


func _test_kick_long_after_a_mark() -> void:
	var m := _measure(_event_log(_parked(), 50, [[10, "mark", 20], [44, "kick", 20]]))
	if m.is_empty():
		return
	var tip: Dictionary = m["teams"][1]["tip"]
	_check(tip["stop"] == [0, 0, 0, 1], "a kick 3.4 s after a mark: the over-3 s after-mark band, got %s" % str(tip["stop"]))
	_check(tip["gen"] == [0, 0, 0, 0], "a marked ball is not general play, got %s" % str(tip["gen"]))
	# A free kick is the paper's other stoppage possession: 1.5 s after it is the 1-2 s band.
	var free := _measure(_event_log(_parked(), 30, [[5, "free", 2], [20, "handball", 2]]))
	if not free.is_empty():
		_check(free["teams"][0]["tip"]["stop"] == [0, 1, 0, 0], "a handball 1.5 s after a free kick: the 1-2 s after-free band")


func _test_opponents_within_three_metres() -> void:
	var pos := _parked()
	pos[3] = Vector2(0.0, 0.0)
	pos[18] = Vector2(2.0, 0.0)
	pos[19] = Vector2(0.0, 2.9)
	pos[20] = Vector2(-3.1, 0.0)
	pos[4] = Vector2(1.0, 1.0)      # a teammate beside him is not pressure
	var m := _measure(_event_log(pos, 10, [[0, "gather", 3], [5, "handball", 3]]))
	if m.is_empty():
		return
	_check(m["teams"][0]["pressure"] == [0, 0, 1, 0, 0],
			"opponents 2.0, 2.9 and 3.1 m away count 2, got %s" % str(m["teams"][0]["pressure"]))


func _test_top_speed_from_positions() -> void:
	var rows := []
	for k in range(11):
		var pos := _parked()
		pos[5] = Vector2(0.8 * k, 0.0)
		rows.append(_frame(k, pos, Vector2(0.0, 30.0), "loose", -1, -1))
	var m := _measure({"header": _header(), "rows": rows})
	if m.is_empty():
		return
	var top: Array = m["top_speed"]
	_check(top.size() == 36, "a top speed for each of the 36 players, got %d" % top.size())
	if top.size() == 36:
		_check(is_equal_approx(float(top[5]), 8.0) and "%.3f" % float(top[5]) == "8.000",
				"0.8 m a frame at 10 frames a second is 8.000 m/s, got %s" % str(top[5]))
		_check(float(top[6]) == 0.0, "a man who never moves has top speed 0")


func _test_step_across_a_setup_is_skipped() -> void:
	var rows := []
	for k in range(4):
		var pos := _parked()
		pos[5] = Vector2(0.5 * k, 0.0)
		rows.append(_frame(k, pos, Vector2(0.0, 30.0), "loose", -1, -1))
	rows.append(_event(3, "setup"))
	for k in range(4, 8):
		var pos := _parked()
		pos[5] = Vector2(50.0 + 0.5 * (k - 4), 0.0)      # put somewhere else by the set-up
		rows.append(_frame(k, pos, Vector2(0.0, 30.0), "loose", -1, -1))
	var m := _measure({"header": _header(), "rows": rows})
	if m.is_empty():
		return
	_check("%.3f" % float(m["top_speed"][5]) == "5.000",
			"the 48.5 m step across the set-up is not a run: top speed 5.000 m/s, got %s" % str(m["top_speed"][5]))


## A marked kick as the source of its 25.0 m counts it (Spencer et al. 2019, Front
## Psychol 10:1777, "all kicks that were preceded and resulted in a mark"; the
## length is from the kicker to the receiver): man 2 marks and kicks from (0,0);
## man 7, his teammate, marks it at (25,0): one marked kick of 25.0 m, whether it
## is read off the two men or off the ball. Man 7's kick is marked by an opponent,
## and that opponent's kick is gathered off the ground: neither is a marked kick
## to a teammate. A kick by a man who gathered the ball, marked by a teammate, is
## not one either: it was not preceded by a mark.
func _test_marked_kick_length() -> void:
	var pos := _parked()
	pos[2] = Vector2(0.0, 0.0)
	pos[7] = Vector2(25.0, 0.0)
	pos[25] = Vector2(30.0, 40.0)
	pos[20] = Vector2(40.0, 45.0)
	var rows := []
	for k in range(36):
		var ball: Vector2
		var state := "held"
		var holder := -1
		var poss := 0
		if k <= 5:
			holder = 2
			ball = pos[2]
		elif k < 15:
			state = "flight"
			ball = pos[2].lerp(pos[7], (k - 5) / 10.0)
		elif k <= 20:
			holder = 7
			ball = pos[7]
		elif k < 24:
			state = "flight"
			ball = pos[7].lerp(pos[25], (k - 20) / 4.0)
		elif k <= 27:
			holder = 25
			poss = 1
			ball = pos[25]
		elif k < 33:
			state = "flight"
			poss = 1
			ball = pos[25].lerp(pos[20], (k - 27) / 6.0)
		else:
			holder = 20
			poss = 1
			ball = pos[20]
		rows.append(_frame(k, pos, ball, state, holder, poss))
		match k:
			0: rows.append(_event(k, "mark", 2))
			5: rows.append(_event(k, "kick", 2))
			15: rows.append(_event(k, "mark", 7))
			20: rows.append(_event(k, "kick", 7))
			24: rows.append(_event(k, "mark", 25))
			27: rows.append(_event(k, "kick", 25))
			33: rows.append(_event(k, "gather", 20))
	var m := _measure({"header": _header(), "rows": rows})
	if m.is_empty():
		return
	var mk: Dictionary = m["teams"][0]["marked_kicks"]
	_check(int(mk["n"]) == 1 and is_equal_approx(float(mk["len"]), 25.0),
			"one marked kick, (0,0) to (25,0), 25.0 m; got %s" % str(mk))
	_check(is_equal_approx(float(mk["len2"]), 625.0), "its square is kept for the spread")
	_check(int(m["teams"][1]["marked_kicks"]["n"]) == 0, "a kick gathered off the ground is not a marked kick")
	var loose := _measure(_event_log(pos, 20, [[0, "gather", 2], [5, "kick", 2], [15, "mark", 7]]))
	if not loose.is_empty():
		_check(int(loose["teams"][0]["marked_kicks"]["n"]) == 0,
				"a kick by a man who gathered the ball is not one of the source's marked kicks, got %s" % str(loose["teams"][0]["marked_kicks"]))


func _test_known_layout_length_width_zone() -> void:
	var pos := _layout()
	var m := _measure({"header": _header(), "rows": [_frame(0, pos, Vector2(10.0, 0.0), "held", 10, 0)]})
	if m.is_empty():
		return
	var b: Dictionary = m["buckets"]
	_check(b.has("att_amid") and b.has("def_dmid") and b.size() == 2,
			"ball 10 m past the centre in side 0's hands: its att_amid, side 1's def_dmid; got %s" % str(b.keys()))
	if not (b.has("att_amid") and b.has("def_dmid")):
		return
	var s0: Dictionary = b["att_amid"][0]
	var s1: Dictionary = b["def_dmid"][1]
	_check(int(s0["n"]) == 1 and int(s1["n"]) == 1, "one snapshot a side")
	_check(is_equal_approx(float(s0["len"]), 85.0) and is_equal_approx(float(s0["wid"]), 40.0),
			"side 0 is 85 m long and 40 m wide, got %s x %s" % [s0["len"], s0["wid"]])
	_check(is_equal_approx(float(s1["len"]), 85.0) and is_equal_approx(float(s1["wid"]), 30.0),
			"side 1 is 85 m long and 30 m wide, got %s x %s" % [s1["len"], s1["wid"]])
	# The ball is between the centre and the 50 m arc it is short of (35 m out, the goal
	# line being 85 m out): seven of each side stand there, x from 0 up to 35.
	_check(is_equal_approx(float(s0["in_zone"]), 14.0) and is_equal_approx(float(s1["in_zone"]), 14.0),
			"14 men of both teams in the ball's zone, got %s and %s" % [s0["in_zone"], s1["in_zone"]])
	_check(is_equal_approx(float(s0["carrier_opp"]), 15.0), "the carrier's nearest opponent is 15 m away")


func _test_thirty_five_players_refused() -> void:
	var poslog = _script(POSLOG_PATH)
	if poslog == null:
		return
	var log := {"header": _header(35), "rows": [_frame(0, _parked(), Vector2.ZERO, "loose", -1, -1)]}
	var fault: String = poslog.check(log)
	_check(fault.contains("35") and fault.contains("36") and fault.contains("players"),
			"a 35-player log is refused by name, got '%s'" % fault)


func _test_wrong_step_refused() -> void:
	var poslog = _script(POSLOG_PATH)
	if poslog == null:
		return
	var good := [_frame(0, _parked(), Vector2.ZERO, "loose", -1, -1), _frame(1, _parked(), Vector2.ZERO, "loose", -1, -1)]
	_check(str(poslog.check({"header": _header(), "rows": good})) == "", "two frames 0.1 s apart are a good log")
	var rows := [_frame(0, _parked(), Vector2.ZERO, "loose", -1, -1), _frame(2, _parked(), Vector2.ZERO, "loose", -1, -1)]
	var fault: String = poslog.check({"header": _header(), "rows": rows})
	_check(fault.contains("0.2") and fault.contains("0.1") and fault.contains("step"),
			"a 0.2 s step is refused by name, got '%s'" % fault)
	# The header's own faults, each on a log whose frames are good.
	var hz := _header()
	hz["hz"] = 5
	fault = poslog.check({"header": hz, "rows": good})
	_check(fault.contains("hz"), "a log not at 10 frames a second is refused by name, got '%s'" % fault)
	var no_field := _header()
	no_field.erase("field")
	fault = poslog.check({"header": no_field, "rows": good})
	_check(fault.contains("field"), "a header with no field is refused by name, got '%s'" % fault)


func _test_events_out_of_order_refused() -> void:
	var poslog = _script(POSLOG_PATH)
	if poslog == null:
		return
	var rows := [_frame(0, _parked(), Vector2.ZERO, "loose", -1, -1), _frame(1, _parked(), Vector2.ZERO, "loose", -1, -1),
			_event(0, "gather", 3)]
	var fault: String = poslog.check({"header": _header(), "rows": rows})
	_check(fault.contains("order"), "an event written after a later frame is refused by name, got '%s'" % fault)
	rows = [_frame(0, _parked(), Vector2.ZERO, "loose", -1, -1), _event(0, "cartwheel", 3)]
	fault = poslog.check({"header": _header(), "rows": rows})
	_check(fault.contains("cartwheel"), "an event the log does not know is refused by name, got '%s'" % fault)
	var short := _frame(0, _parked(), Vector2.ZERO, "loose", -1, -1)
	(short["p"] as Array).resize(70)
	fault = poslog.check({"header": _header(), "rows": [short]})
	_check(fault.contains("72"), "a frame without 72 numbers is refused by name, got '%s'" % fault)
	# A ball in a man's hands is his side's ball.
	var wrong := _frame(0, _parked(), _parked()[25], "held", 25, 0)
	fault = poslog.check({"header": _header(), "rows": [wrong]})
	_check(fault.contains("poss"), "a ball held by side 1's man and called side 0's is refused by name, got '%s'" % fault)


func _test_same_log_twice_is_identical() -> void:
	var poslog = _script(POSLOG_PATH)
	var probe = _script(PROBE_PATH)
	if poslog == null or probe == null:
		return
	var path := FIXTURES + "/passage_mcg.poslog.jsonl"
	var a: Dictionary = poslog.read(path)
	var b: Dictionary = poslog.read(path)
	_check(str(a.get("error", "?")) == "", "the fixture reads clean: %s" % str(a.get("error", "?")))
	if str(a.get("error", "?")) != "":
		return
	var one := JSON.stringify(probe.measure(a))
	var two := JSON.stringify(probe.measure(b))
	_check(one == two and one.length() > 100, "the same log scored twice is byte-identical")
	_check(JSON.stringify(probe.measure(a)) == one, "scoring a log does not change it")


func _test_section_d_counts_from_events() -> void:
	var events := [[0, "gather", 3], [2, "handball", 3], [3, "gather", 4], [5, "kick", 4], [6, "mark", 5],
			[8, "kick", 5], [8, "inside50", 5], [9, "spoil", 22], [9, "gather", 23], [10, "tackle", 6],
			[10, "handball", 23]]
	var m := _measure(_event_log(_parked(), 12, events))
	if m.is_empty():
		return
	var e0: Dictionary = m["teams"][0]["events"]
	var e1: Dictionary = m["teams"][1]["events"]
	_check(int(e0.get("kick", 0)) == 2 and int(e0.get("handball", 0)) == 1 and int(e0.get("mark", 0)) == 1
			and int(e0.get("inside50", 0)) == 1 and int(e0.get("tackle", 0)) == 1,
			"side 0: 2 kicks, 1 handball, 1 mark, 1 inside 50, 1 tackle; got %s" % str(e0))
	_check(int(e1.get("spoil", 0)) == 1 and int(e1.get("handball", 0)) == 1 and int(e1.get("kick", 0)) == 0,
			"side 1: 1 spoil, 1 handball; got %s" % str(e1))
	_check(int(m["teams"][0]["disposals"]) == 3 and int(m["teams"][1]["disposals"]) == 1, "3 disposals and 1")


func _test_fixtures_read_write_and_score() -> void:
	var poslog = _script(POSLOG_PATH)
	var score = _script(SCORE_PATH)
	if poslog == null or score == null:
		return
	var out: Dictionary = score.score_dir(FIXTURES)
	var rows: Array = out.get("rows", [])
	_check((out.get("errors", ["?"]) as Array).is_empty(), "every fixture scores clean: %s" % str(out.get("errors", [])))
	_check(rows.size() >= 2, "at least two fixture logs in %s, got %d" % [FIXTURES, rows.size()])
	for r in rows:
		_check((r["behaviour"]["top_speed"] as Array).size() == 36, "%s: a speed for each of the 36 players" % str(r["log"]))
	# Written out and read back, a log is the same log.
	var log: Dictionary = poslog.read(FIXTURES + "/passage_mcg.poslog.jsonl")
	var path := "user://behaviour_probe_roundtrip.poslog.jsonl"
	var fault: String = poslog.write(path, log)
	_check(fault == "", "a good log is written: %s" % fault)
	var back: Dictionary = poslog.read(path)
	_check(str(back.get("error", "?")) == "" and JSON.stringify(back.get("header", {})) == JSON.stringify(log.get("header", {}))
			and JSON.stringify(back.get("rows", [])) == JSON.stringify(log.get("rows", [])),
			"written and read back, the log is unchanged")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var bad: Dictionary = poslog.parse("{\"poslog\":1,\"hz\":10}\nnot json\n")
	_check(str(bad.get("error", "")).contains("line 2"), "a line that is not JSON is refused with its line, got '%s'" % str(bad.get("error", "")))


func _test_shape_probe_unchanged_on_fallback_oval() -> void:
	var shape = _script(SHAPE_PATH)
	if shape == null:
		return
	if not _has_static(shape, "side_shape"):
		_check(false, "N2 missing: shape_probe.gd has no side_shape(...) yet")
		return
	var pos := _layout()
	for side in range(2):
		var dirv := 1.0 if side == 0 else -1.0
		var own := PackedVector2Array()
		var opp := PackedVector2Array()
		for i in range(36):
			var v := Vector2(pos[i].x * dirv, pos[i].y)
			if (i < 18) == (side == 0):
				own.append(v)
			else:
				opp.append(v)
		var ball := Vector2(10.0 * dirv, 0.0)
		# 35 m: the fallback oval's 50 m arc from the centre (goal line 85 m).
		var carrier := Vector2(10.0, 0.0) if side == 0 else Vector2.INF
		var got := JSON.stringify(shape.side_shape(own, opp, ball, 35.0, carrier))
		var want := GOLD_SIDE0 if side == 0 else GOLD_SIDE1
		_check(got == want, "side %d's shape totals are unchanged on the fallback oval:\n got %s\nwant %s" % [side, got, want])


## The carrier's speed at his disposal is his speed over the 0.1 s step into that
## frame: man 3 runs 0.75 m a frame (7.5 m/s) and handballs at 0.5 s; man 4 stands
## and kicks at 0.8 s (0 m/s, counted: standing still is a speed).
func _test_carrier_speed_at_disposal() -> void:
	var place := func(k: int) -> Array:
		var pos := _parked()
		pos[3] = Vector2(0.75 * k, 0.0)
		return pos
	var m := _measure(_moving_log(place, 10, [[2, "gather", 3], [5, "handball", 3], [6, "gather", 4], [8, "kick", 4]]))
	if m.is_empty():
		return
	var mv: Dictionary = m["teams"][0]["move"]
	_check(int(mv["n"]) == 2, "two disposals with a speed, got %s" % str(mv))
	_check(is_equal_approx(float(mv["speed"]), 7.5) and is_equal_approx(float(mv["speed2"]), 56.25),
			"speeds 7.5 and 0 m/s: sum 7.5, sum of squares 56.25; got %s" % str(mv))
	_check(mv["hist"] == [1, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0],
			"one disposal in the 0-1 m/s band and one in the 7-8 m/s band, got %s" % str(mv["hist"]))
	_check(int(m["teams"][1]["move"]["n"]) == 0, "side 1 made no disposal")


## Top speed is the fastest step, along the ground and across it: man 5 runs 0.375 m
## along and 0.5 m across a frame (0.625 m, 6.25 m/s) for half a second, then jogs
## 0.125 m a frame (1.25 m/s).
func _test_top_speed_is_the_fastest_step() -> void:
	var rows := []
	for k in range(11):
		var pos := _parked()
		pos[5] = Vector2(0.375 * k, 0.5 * k) if k <= 5 else Vector2(1.875 + 0.125 * (k - 5), 2.5)
		rows.append(_frame(k, pos, Vector2(0.0, 30.0), "loose", -1, -1))
	var m := _measure({"header": _header(), "rows": rows})
	if m.is_empty():
		return
	_check("%.3f" % float(m["top_speed"][5]) == "6.250",
			"0.375 m along and 0.5 m across in 0.1 s is 6.250 m/s, the fastest step; got %s" % str(m["top_speed"][5]))


## A centre bounce (the ball at the centre, loose) files one "centre" snapshot a
## side: in the layout, seven of each side stand from the centre to 35 m out.
func _test_centre_bounce_snapshot() -> void:
	var rows := [_frame(0, _layout(), Vector2.ZERO, "loose", -1, -1), _event(0, "bounce")]
	var m := _measure({"header": _header(), "rows": rows})
	if m.is_empty():
		return
	var b: Dictionary = m["buckets"]
	_check(b.has("centre"), "a centre bounce files a 'centre' snapshot, got %s" % str(b.keys()))
	if not b.has("centre"):
		return
	for side in range(2):
		var c: Dictionary = b["centre"][side]
		_check(int(c["n"]) == 1 and is_equal_approx(float(c["in_zone"]), 14.0),
				"side %d: one centre snapshot with 14 men in the ball's zone, got %s" % [side, str(c)])
		_check(is_equal_approx(float(c["len"]), 85.0) and is_equal_approx(float(c["wid"]), 40.0 if side == 0 else 30.0),
				"side %d's length and width at the bounce, got %s x %s" % [side, c["len"], c["wid"]])


## A throw-up is a "stoppage" snapshot, filed again as stp_50 when the ball is at or
## past a 50 m arc (35 m out on the fallback oval) and stp_mid when it is not.
func _test_throwups_filed_by_where() -> void:
	var rows := [_frame(0, _layout(), Vector2(40.0, 0.0), "loose", -1, -1), _event(0, "throwup"),
			_frame(1, _layout(), Vector2(10.0, 0.0), "loose", -1, -1), _event(1, "throwup")]
	var m := _measure({"header": _header(), "rows": rows})
	if m.is_empty():
		return
	var b: Dictionary = m["buckets"]
	_check(b.has("stoppage") and b.has("stp_50") and b.has("stp_mid"),
			"throw-ups at 40 m and 10 m out: stoppage, stp_50 and stp_mid; got %s" % str(b.keys()))
	if not (b.has("stoppage") and b.has("stp_50") and b.has("stp_mid")):
		return
	for side in range(2):
		_check(int(b["stoppage"][side]["n"]) == 2 and int(b["stp_50"][side]["n"]) == 1 and int(b["stp_mid"][side]["n"]) == 1,
				"side %d: two stoppages, one in a 50 and one in midfield" % side)
	# At 40 m out side 0's 50 holds 3 of its men (35, 40, 45) and 2 of side 1's (35, 40);
	# side 1 sees the ball 40 m into its defensive 50: 1 of its men (-40) and 2 of side 0's.
	_check(is_equal_approx(float(b["stp_50"][0]["in_zone"]), 5.0) and is_equal_approx(float(b["stp_50"][1]["in_zone"]), 3.0),
			"5 and 3 men in the 50 at the throw-up 40 m out, got %s and %s" % [b["stp_50"][0]["in_zone"], b["stp_50"][1]["in_zone"]])
	_check(is_equal_approx(float(b["stp_mid"][0]["in_zone"]), 14.0) and is_equal_approx(float(b["stp_mid"][1]["in_zone"]), 14.0),
			"14 men in the ball's zone at the throw-up 10 m out")


## Pressure is counted at the disposal: four opponents 2 m from man 3 when he
## handballs (more than 3), and three within 3 m of man 4 when he kicks, a fourth
## 3.5 m away. In the first frame nobody is near either man.
func _test_pressure_three_and_more() -> void:
	var place := func(k: int) -> Array:
		var pos := _parked()
		pos[3] = Vector2(0.0, 0.0)
		pos[4] = Vector2(30.0, 0.0)
		if k >= 1:
			pos[18] = Vector2(2.0, 0.0)
			pos[19] = Vector2(0.0, 2.0)
			pos[20] = Vector2(-2.0, 0.0)
			pos[21] = Vector2(0.0, -2.0)
			pos[22] = Vector2(32.0, 0.0)
			pos[23] = Vector2(30.0, 2.5)
			pos[24] = Vector2(28.0, 0.0)
			pos[25] = Vector2(30.0, -3.5)
		return pos
	var m := _measure(_moving_log(place, 10, [[2, "gather", 3], [4, "handball", 3], [6, "gather", 4], [8, "kick", 4]]))
	if m.is_empty():
		return
	_check(m["teams"][0]["pressure"] == [0, 0, 0, 1, 1],
			"one disposal under 3 opponents and one under more than 3, got %s" % str(m["teams"][0]["pressure"]))


## A marked kick's length runs from where the kicker kicks it: man 2 marks and
## kicks from (0, 0), having stood at (-10, 0) in the first frame; man 7 marks it at
## (25, 0): 25.0 m, not the 35 m from where man 2 first stood.
func _test_marked_kick_from_the_kick() -> void:
	var place := func(k: int) -> Array:
		var pos := _parked()
		pos[2] = Vector2(-10.0, 0.0) if k == 0 else Vector2(0.0, 0.0)
		pos[7] = Vector2(25.0, 0.0)
		return pos
	var m := _measure(_moving_log(place, 20, [[2, "mark", 2], [5, "kick", 2], [15, "mark", 7]]))
	if m.is_empty():
		return
	var mk: Dictionary = m["teams"][0]["marked_kicks"]
	_check(int(mk["n"]) == 1 and is_equal_approx(float(mk["len"]), 25.0),
			"one marked kick of 25.0 m from the kick to the mark, got %s" % str(mk))


## Open play is sampled every fifth frame (0.5 s) while the ball is not dead, and
## filed by who has it: frame 0 loose (con_), frame 5 dead (not sampled), frame 10
## in side 0's hands (att_ for side 0, def_ for side 1). The ball is 10 m into
## side 0's half: amid for side 0, dmid for side 1.
func _test_open_play_sampling() -> void:
	var pos := _parked()
	pos[3] = Vector2(10.0, 0.0)
	var rows := []
	for k in range(11):
		if k < 5:
			rows.append(_frame(k, pos, Vector2(10.0, 0.0), "loose", -1, -1))
		elif k < 10:
			rows.append(_frame(k, pos, Vector2(10.0, 0.0), "dead", -1, -1))
		else:
			rows.append(_frame(k, pos, Vector2(10.0, 0.0), "held", 3, 0))
	var m := _measure({"header": _header(), "rows": rows})
	if m.is_empty():
		return
	var b: Dictionary = m["buckets"]
	var keys := b.keys()
	keys.sort()
	_check(keys == ["att_amid", "con_amid", "con_dmid", "def_dmid"],
			"frames 0 and 10 sampled: con_amid, con_dmid, att_amid, def_dmid; got %s" % str(keys))
	if keys != ["att_amid", "con_amid", "con_dmid", "def_dmid"]:
		return
	_check(int(b["con_amid"][0]["n"]) == 1 and int(b["con_dmid"][1]["n"]) == 1,
			"the loose ball at frame 0 is a contest for both sides")
	_check(int(b["att_amid"][0]["n"]) == 1 and int(b["def_dmid"][1]["n"]) == 1,
			"side 0's ball at frame 10: side 0 attacks, side 1 defends")
	for side in range(2):
		var n := 0
		for name in b:
			n += int(b[name][side]["n"])
		_check(n == 2, "side %d: two open-play snapshots in 1.1 s with the dead ball skipped, got %d" % [side, n])


## A side's width is from its widest man on one flank to the other: in the layout
## with man 0 moved out to y = -50, side 0 is 70 m wide (-50 to 20), and 40 m wide
## from its 10th to its 90th percentile.
func _test_width_is_the_widest_pair() -> void:
	var pos := _layout()
	pos[0] = Vector2(-40.0, -50.0)
	var m := _measure({"header": _header(), "rows": [_frame(0, pos, Vector2(10.0, 0.0), "held", 10, 0)]})
	if m.is_empty() or not m["buckets"].has("att_amid"):
		_check(false, "side 0's ball 10 m past the centre is its att_amid")
		return
	var s0: Dictionary = m["buckets"]["att_amid"][0]
	_check(is_equal_approx(float(s0["wid"]), 70.0) and is_equal_approx(float(s0["wid_p"]), 40.0),
			"side 0 is 70 m wide and 40 m wide 10th to 90th, got %s and %s" % [s0["wid"], s0["wid_p"]])


## The header says which way each side kicks: with attack [-1, 1] side 0 kicks
## toward -x, so the ball at x = 10 is 10 m into its defensive half.
func _test_attack_from_the_header() -> void:
	var head := _header()
	head["attack"] = [-1, 1]
	var m := _measure({"header": head, "rows": [_frame(0, _layout(), Vector2(10.0, 0.0), "held", 10, 0)]})
	if m.is_empty():
		return
	var keys: Array = m["buckets"].keys()
	keys.sort()
	_check(keys == ["att_dmid", "def_amid"],
			"side 0 kicking to -x with the ball at x = 10: its att_dmid, side 1's def_amid; got %s" % str(keys))


## A disposal is timed only from the same man's take: a handball with no take is in
## no band, and neither is man 4's handball after man 3's gather.
func _test_disposal_needs_his_own_take() -> void:
	var none := _measure(_event_log(_parked(), 10, [[5, "handball", 3]]))
	if not none.is_empty():
		var tip: Dictionary = none["teams"][0]["tip"]
		_check(tip["gen"] == [0, 0, 0, 0] and tip["stop"] == [0, 0, 0, 0] and int(none["teams"][0]["disposals"]) == 1,
				"a handball with no logged take is a disposal in no band, got %s" % str(tip))
	var other := _measure(_event_log(_parked(), 10, [[0, "gather", 3], [5, "handball", 4]]))
	if not other.is_empty():
		var tip: Dictionary = other["teams"][0]["tip"]
		_check(tip["gen"] == [0, 0, 0, 0] and tip["stop"] == [0, 0, 0, 0] and int(other["teams"][0]["disposals"]) == 1,
				"man 4's handball after man 3's gather is in no band, got %s" % str(tip))


## measure reads the log and leaves it as it was.
func _test_scoring_leaves_the_log_unchanged() -> void:
	var poslog = _script(POSLOG_PATH)
	var probe = _script(PROBE_PATH)
	if poslog == null or probe == null:
		return
	var log: Dictionary = poslog.read(FIXTURES + "/passage_mcg.poslog.jsonl")
	_check(str(log.get("error", "?")) == "", "the fixture reads clean: %s" % str(log.get("error", "?")))
	if str(log.get("error", "?")) != "":
		return
	var before := JSON.stringify(log)
	probe.measure(log)
	_check(JSON.stringify(log) == before and (log["rows"] as Array).size() > 10, "the log is unchanged after it is scored")


func _test_event_before_the_first_frame_refused() -> void:
	var poslog = _script(POSLOG_PATH)
	if poslog == null:
		return
	var rows := [_event(0, "gather", 3), _frame(0, _parked(), Vector2.ZERO, "loose", -1, -1)]
	var fault: String = poslog.check({"header": _header(), "rows": rows})
	_check(fault.contains("before the first frame"), "an event before any frame is refused by name, got '%s'" % fault)


## A named ground's field is its real size in data/grounds.json (the MCG 160 x 141 m),
## and a named ground must be there.
func _test_named_ground_is_its_real_size() -> void:
	var poslog = _script(POSLOG_PATH)
	if poslog == null:
		return
	var rows := [_frame(0, _parked(), Vector2.ZERO, "loose", -1, -1)]
	var head := _header()
	head["ground"] = "MCG"
	head["field"] = [160.0, 141.0]
	head["goal_x"] = 80.0
	var fault: String = poslog.check({"header": head, "rows": rows})
	_check(fault == "", "the MCG at 160 x 141 m is a good log, got '%s'" % fault)
	head["field"] = [170.0, 141.0]
	fault = poslog.check({"header": head, "rows": rows})
	_check(fault.contains("field") and fault.contains("MCG") and fault.contains("160"),
			"the MCG logged as 170 m long is refused by name, got '%s'" % fault)
	head["field"] = [160.0, 141.0]
	head["ground"] = "Nowhere Park"
	fault = poslog.check({"header": head, "rows": rows})
	_check(fault.contains("Nowhere Park"), "a ground not in data/grounds.json is refused by name, got '%s'" % fault)


## The shape run (shape_probe.gd on a director) counts men in the ball's zone by the
## ground's own 50 m arc, 50 m in from its goal line, as the behaviour run does. On
## the fallback oval the arc is 35 m out and the totals are the gold ones. On The
## Gabba (156 m goal line to goal line: goal line 78 m out, arc 28 m) the zone from
## the centre to the arc holds 6 of each side for side 0 (x 0 to 25) and 5 of each
## for side 1 (x -5 to -25), and a throw-up 30 m out is in the 50.
func _test_shape_run_counts_by_the_grounds_arc() -> void:
	var shape = _script(SHAPE_PATH)
	if shape == null:
		return
	if not _has_static(shape, "arc_x"):
		_check(false, "shape_probe.gd has no arc_x(): the shape run does not count by the ground's arc")
		return
	var d := MatchDirector.new()
	var pos := _layout()
	for i in range(36):
		d.tokens.append({"side": 0 if i < 18 else 1, "pos": pos[i]})
	d.ball = {"mode": "held", "holder": 10, "pos": Vector2(10.0, 0.0)}
	var at := Vector2(10.0, 0.0)
	MatchMotion.use_field(Vector2.ZERO)
	var std_arc: float = shape.arc_x()
	var std := [JSON.stringify(shape._measure_side(d, 0, at)), JSON.stringify(shape._measure_side(d, 1, at))]
	var std_stp := {"buckets": {}}
	shape._add_stoppage(std_stp, 0, {}, Vector2(30.0, 0.0))
	MatchMotion.use_field(Vector2(78.0 + MatchMotion.GOAL_IN, 69.0))
	var gabba_arc: float = shape.arc_x()
	var gabba: Array = [shape._measure_side(d, 0, at), shape._measure_side(d, 1, at)]
	var stp := {"buckets": {}}
	shape._add_stoppage(stp, 0, {}, Vector2(30.0, 0.0))
	MatchMotion.use_field(Vector2.ZERO)
	_check(std_arc == 35.0, "the fallback oval's arc is 35 m out, got %s" % std_arc)
	_check(std[0] == GOLD_SIDE0 and std[1] == GOLD_SIDE1,
			"the shape run's totals on the fallback oval are the gold ones:\n got %s\n     %s" % std)
	_check(std_stp["buckets"].has("stp_mid") and not std_stp["buckets"].has("stp_50"),
			"a throw-up 30 m out on the fallback oval is midfield")
	_check(is_equal_approx(gabba_arc, 28.0), "The Gabba's arc is 28 m out, got %s" % gabba_arc)
	_check(is_equal_approx(float(gabba[0]["in_zone"]), 12.0) and is_equal_approx(float(gabba[1]["in_zone"]), 10.0),
			"on The Gabba 12 and 10 men in the ball's zone, got %s and %s" % [gabba[0]["in_zone"], gabba[1]["in_zone"]])
	_check(stp["buckets"].has("stp_50") and not stp["buckets"].has("stp_mid"), "a throw-up 30 m out on The Gabba is in the 50")
	# Everything else is the ground's size and not its arc: unchanged.
	for side in range(2):
		var rest: Dictionary = gabba[side].duplicate()
		rest["in_zone"] = 14
		_check(JSON.stringify(rest) == (GOLD_SIDE0 if side == 0 else GOLD_SIDE1),
				"side %d: only the men in the ball's zone change on The Gabba" % side)
	# The behaviour run on a log at The Gabba (goal line 78 m out) counts the same men.
	var head := _header()
	head["ground"] = "The Gabba"
	head["field"] = [156.0, 138.0]
	head["goal_x"] = 78.0
	var m := _measure({"header": head, "rows": [_frame(0, pos, at, "held", 10, 0)]})
	if m.is_empty() or not (m["buckets"].has("att_amid") and m["buckets"].has("def_dmid")):
		_check(false, "the log at The Gabba files att_amid and def_dmid")
		return
	_check(int(m["buckets"]["att_amid"][0]["in_zone"]) == int(gabba[0]["in_zone"])
			and int(m["buckets"]["def_dmid"][1]["in_zone"]) == int(gabba[1]["in_zone"]),
			"the behaviour run counts the same men in the zone at The Gabba as the shape run: %s and %s" % [
			m["buckets"]["att_amid"][0]["in_zone"], m["buckets"]["def_dmid"][1]["in_zone"]])
