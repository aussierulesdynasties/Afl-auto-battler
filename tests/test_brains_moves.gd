extends RefCounted
## Run by tests/run_brains_moves_tests.gd.
## BrainsMoves picks the pack's starts and turns from a man's own decision, by the director's rules
## (scripts/sim/brains/BrainsMoves.gd). Made-up clips stand in for the private pack, so the rules are
## tested without it.

var db: Node
var checks := 0
var failures: Array[String] = []

const BM := preload("res://scripts/sim/brains/BrainsMoves.gd")


func run() -> void:
	failures.clear()
	checks = 0
	_t("_test_starts")
	_t("_test_turns")
	_t("_test_none")
	_t("_test_quit")
	print(Ran.line("Brains moves", self))


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)


## Runs one test function; it must make at least one check (tests/functions_ran.gd).
const Ran := preload("res://tests/functions_ran.gd")
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------
## Every start and turn name, each a made-up clip: 0.8 s, entered at 3.5 m/s, ending 1.2 m ahead and
## 1.0 m to the side.
static func _clips() -> Dictionary:
	var out := {}
	var names := []
	for kind in ["run", "jog"]:
		names.append("start_%s_f" % kind)
		for side in ["l", "r"]:
			for deg in [45, 90, 135, 180]:
				names.append("start_%s_%s%d" % [kind, side, deg])
			for deg in [90, 180]:
				names.append("turn_%s_%s%d" % [kind, side, deg])
	for n in names:
		out[n] = {"fps": 30.0, "len": 0.8, "pts": PackedVector3Array(), "vin": 3.5, "end": Vector2(1.2, 1.0)}
	return out


## A man at the origin running along `vel` (facing +x when standing), going for `want` at full effort
## with a top of 8 m/s (pace scales it).
static func _man(vel: Vector2, want: Vector2, pace := 1.0) -> Dictionary:
	return {"id": 3, "pos": Vector2.ZERO, "vel": vel, "face": vel.normalized() if vel.length() > 0.5 else Vector2.RIGHT,
			"want": want, "top": 8.0, "pace": pace, "down": 0.0}


static func _pick(p: Dictionary, has_ball := false, time := 10.0) -> Dictionary:
	return BM.pick(_clips(), p, time, BM.want_speed(p, 5.0), has_ball)


# ---------------------------------------------------------------------------
# Tests
# ---------------------------------------------------------------------------
func _test_starts() -> void:
	var c := _pick(_man(Vector2.ZERO, Vector2(10, 0)))
	_check(str(c.get("name", "")) == "start_run_f", "A standing man going flat out for a spot ahead plays start_run_f (%s)" % str(c.get("name", "")))
	_check(is_equal_approx(float(c.get("rate", 0.0)), 1.0), "A start plays at its filmed pace (Filmed speed, then speed up)")
	_check(float(c.get("t0", -1.0)) == 10.0 and float(c.get("c", -1.0)) == 0.0, "A clip begins now, at its first frame")
	# His right, facing +x, is +y (MatchMotion.move_off).
	c = _pick(_man(Vector2.ZERO, Vector2(0, 10)))
	_check(str(c.get("name", "")) == "start_run_r90", "A spot square to his right plays start_run_r90 (%s)" % str(c.get("name", "")))
	c = _pick(_man(Vector2.ZERO, Vector2(-7, -7)))
	_check(str(c.get("name", "")) == "start_run_l135", "A spot back over his left shoulder plays start_run_l135 (%s)" % str(c.get("name", "")))
	c = _pick(_man(Vector2.ZERO, Vector2(10, 0), 0.5))
	_check(str(c.get("name", "")) == "start_jog_f", "Going at half effort (4 m/s, under 18 km/h) he plays the jog start (%s)" % str(c.get("name", "")))
	var rested := _man(Vector2.ZERO, Vector2(10, 0))
	rested["move_rest"] = 10.5
	_check(_pick(rested).is_empty(), "Within a second of his last start he plays no other (wait 1 second)")


func _test_turns() -> void:
	var c := _pick(_man(Vector2(5, 0), Vector2(0, 10)))
	_check(str(c.get("name", "")) == "turn_run_r90", "Running at 5 m/s, a spot square to his right plays turn_run_r90 (%s)" % str(c.get("name", "")))
	_check(is_equal_approx(float(c.get("rate", 0.0)), 5.0 / 3.5), "A turn plays sped up to his pace (Same steps, quicker): %.2f" % float(c.get("rate", 0.0)))
	_check((c.get("h", Vector2.ZERO) as Vector2).is_equal_approx(Vector2.RIGHT), "A turn's clip points the way he was running")
	_check((c.get("goal", Vector2.ZERO) as Vector2) == Vector2(0, 10), "A clip remembers the spot it began for")
	c = _pick(_man(Vector2(5, 0), Vector2(-10, 1)))
	_check(str(c.get("name", "")) == "turn_run_r180", "A spot behind him plays the 180 clip (%s)" % str(c.get("name", "")))
	c = _pick(_man(Vector2(3, 0), Vector2(0, -10)))
	_check(str(c.get("name", "")) == "turn_jog_l90", "At 3 m/s (under 18 km/h) a spot to his left plays turn_jog_l90 (%s)" % str(c.get("name", "")))
	var on := _man(Vector2(5, 0), Vector2(0, 10))
	on["move_rest"] = 99.0
	_check(not _pick(on).is_empty(), "Turns are not held back by a recent start")


func _test_none() -> void:
	_check(_pick(_man(Vector2(5, 0), Vector2(10, 10))).is_empty(), "A 45 degree change he steers round (no clip under 70)")
	_check(_pick(_man(Vector2(5, 0), Vector2(-5.0, 8.66))).is_empty(), "A 120 degree change (between 110 and 135) he steers round")
	_check(_pick(_man(Vector2(5, 0), Vector2(0, 1.2))).is_empty(), "A spot nearer than the clip's end point plays none (Skip the clip)")
	_check(_pick(_man(Vector2(5, 0), Vector2(0, 10)), true).is_empty(), "The man with the ball plays none (the pack has no carry clips)")
	var down := _man(Vector2.ZERO, Vector2(10, 0))
	down["down"] = 1.0
	_check(_pick(down).is_empty(), "A man on the ground plays none")
	var on := _man(Vector2(5, 0), Vector2(0, 10))
	on["clip"] = {"name": "turn_run_r90"}
	_check(_pick(on).is_empty(), "A man on a clip begins no other")
	_check(_pick(_man(Vector2.ZERO, Vector2(10, 0), 0.2)).is_empty(), "A man ambling off at 1.6 m/s plays no start")
	_check(_pick(_man(Vector2(1.5, 0), Vector2(0, 10))).is_empty(), "A man between standing and running plays nothing")
	_check(BM.pick({}, _man(Vector2.ZERO, Vector2(10, 0)), 0.0, 8.0, false).is_empty(), "Without the private clips nobody plays one")


func _test_quit() -> void:
	var p := _man(Vector2(5, 0), Vector2(0, 10))
	p["clip"] = {"name": "turn_run_r90", "goal": Vector2(0, 10)}
	p["want"] = Vector2(0.5, 10.5)
	_check(not BM.quit(p), "A spot moved under 1 m: he finishes the clip")
	p["want"] = Vector2(1.5, 10)
	_check(BM.quit(p), "A spot moved over 1 m: he drops the clip")
	p["clip"] = {"name": "ruck_win"}
	_check(not BM.quit(p), "A clip with no spot of its own (the ruck contest) is never dropped")
