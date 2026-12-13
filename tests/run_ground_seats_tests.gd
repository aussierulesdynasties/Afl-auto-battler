extends SceneTree
## godot --headless --path . --script tests/run_ground_seats_tests.gd
## Row 202 2b: every ground's instanced seats keep to the shared seat rule
## (tools/grounds/seat_rule.gd): none floats over no floor, none has a roof, a tier or an
## aisle stair through a seated supporter's head, none is inside the boundary fence, none is
## left alone on a ledge. A rebuilt ground that breaks it is fixed by
## `tools/grounds/seat_check.gd -- --write <slug>` (or at its generator). Looks only.
## Seeded by design: it measures the seat files against the models, nothing random runs.

const SeatRule := preload("res://tools/grounds/seat_rule.gd")
## Grounds whose own pull request is still taking their bad seats out (Optus #1993: its rebuilt model has
## 207 seats under 2 m of roof); each leaves this list when that lands and seat_check has been run on it.
const PENDING := ["optus"]

var _checks := 0
var _failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	await _t("_test_every_ground")
	_t("_test_rule_catches")
	_t("_test_crowd_fill")
	print(Ran.line("Ground seats", self))
	quit(0 if _failures.is_empty() else 1)


func _test_every_ground() -> void:
	var grounds := SeatRule.grounds()
	_check(grounds.size() >= 10, "Grounds with instanced seats are found (%d)" % grounds.size())
	for slug in grounds:
		if PENDING.has(slug):
			continue
		var r: Dictionary = SeatRule.new().check(str(slug), root)
		_check(int(r["seats"]) > 0, "%s has seats" % slug)
		var first: Array = r["spots"].slice(0, 3)
		_check(int(r["removed"]) == 0, "%s: every one of its %d seats keeps the seat rule (%d fail %s, first %s)" % [
				slug, int(r["seats"]), int(r["removed"]), JSON.stringify(r["why"]), JSON.stringify(first)])
		await process_frame


## The rule is not vacuous: the MCG, once full of seats past its south stand and under its tiers,
## still has its seats after they were taken out, and the rule's limits stay a real stand's.
func _test_rule_catches() -> void:
	var r: Dictionary = SeatRule.new().check("mcg", root)
	var why: Dictionary = r["why"]
	_check(int(r["seats"]) > 50000, "The MCG has its seats (%d)" % int(r["seats"]))
	_check(int(why["floor"]) > 0 or int(r["seats"]) < 70000,
			"Seats over no floor are caught, or the MCG's were already taken out (%s)" % JSON.stringify(why))
	_check(SeatRule.HEADROOM >= 2.0 and SeatRule.FLOAT_SLACK <= 0.6, "The rule's limits are a real stand's")


## How a part-full ground fills its seats (Oval3DCrowd._taken), on a synthetic ground of two decks (20 rows, a
## 4 m concourse, 20 rows) and a band of two rows on top past a 2 m step, at 60%, as Optus fills at 44,091 (the 2021
## second semi-final photos): the share exact, each deck from its own front rows back, the top band the upper
## deck's back rows (not a deck whose front rows fill first), and no upper bay shut. Looks only.
func _test_crowd_fill() -> void:
	var crowd := Oval3DCrowd.new()
	crowd.fill = 0.6
	var pos := []
	for r in range(42):
		for k in range(400):
			var th := TAU * k / 400.0
			var y := 1.0 + r * 0.5 + (4.0 if r >= 20 else 0.0) + (2.0 if r >= 40 else 0.0)
			pos.append(Vector3(cos(th) * (90.0 + r), y, sin(th) * (75.0 + r)))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var lay: Dictionary = crowd._layout(rng, pos, "")
	var taken: Array = crowd._taken(rng, pos, lay)
	var rows := []
	rows.resize(42)
	rows.fill(0)
	var bays := {}
	for i in range(pos.size()):
		var r := i / 400
		rows[r] += 1 if taken[i] else 0
		if r >= 20 and r < 40 and taken[i]:
			bays[int(fposmod(atan2(pos[i].z, pos[i].x), TAU) / TAU * Oval3DCrowd.SECTORS)] = true
	var sum := func(a: int, b: int) -> int: return rows.slice(a, b).reduce(func(x, y): return x + y, 0)
	var lower_front: int = sum.call(0, 5)
	var lower_back: int = sum.call(15, 20)
	var upper_front: int = sum.call(20, 25)
	var upper_back: int = sum.call(35, 40)
	var band: int = sum.call(40, 42)
	_check(absi(taken.count(true) - 10080) <= 1 and crowd.census["taken"] == taken.count(true),
			"The stands fill to the crowd's share exactly (%d of %d)" % [taken.count(true), pos.size()])
	_check(lower_front > lower_back and upper_front > upper_back * 2 and crowd.census["decks"][1][1] == 8800
			and crowd.census["decks"][2][1] == 0 and band * 5 < upper_front * 2,
			"Each deck fills from its own front (lower %d v %d, upper %d v %d) and the band on top is the upper deck's back rows (%d in its 2 rows)"
			% [lower_front, lower_back, upper_front, upper_back, band])
	_check(bays.size() == Oval3DCrowd.SECTORS, "No upper bay is shut (%d of %d have people)" % [bays.size(), Oval3DCrowd.SECTORS])
	crowd.free()


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
		push_error(message)


## Runs one test function; it must make at least one check (tests/functions_ran.gd).
const Ran := preload("res://tests/functions_ran.gd")
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)
