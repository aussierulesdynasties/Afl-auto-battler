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
## each written after the frame of its moment. The ball in every frame is where
## the events put it: loose until someone gets it; in the hands of the man who
## gathered, marked or was paid it, up to and at the moment he kicks or
## handballs; then in flight from his boot or hand until the next man has it.
func _event_log(pos: Array, last: int, events: Array) -> Dictionary:
	var rows := []
	var holder := -1
	var side := -1
	var state := "loose"
	var ball := Vector2(0.0, 30.0)
	for k in range(last + 1):
		for e in events:
			if int(e[0]) == k and str(e[1]) in ["gather", "mark", "free"]:
				holder = int(e[2])
				side = 0 if holder < 18 else 1
				state = "held"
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
