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
## The one-seat file _test_rule_catches puts in the MCG's folder for a moment (a seat over nothing).
const PROBE_FILE := "seats_zz_floor_probe.bin"

var _checks := 0
var _failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	await _t("_test_every_ground")
	_t("_test_rule_catches")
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
## still has its seats after they were taken out, none of them over no floor, a seat put over nothing
## is caught, and the rule's limits stay a real stand's. (Was: "floor > 0 or under 70,000 seats", a
## stand-in for "no seat floats" that the MCC's re-spaced rows outgrew at 72,4xx; ground orchestrator,
## 14 Dec 2026.)
func _test_rule_catches() -> void:
	var dir := GroundModels.DIR + "mcg/"
	var probe := ProjectSettings.globalize_path(dir + PROBE_FILE)
	if FileAccess.file_exists(dir + PROBE_FILE):
		DirAccess.remove_absolute(probe)  # a run that stopped half way left it
	var r: Dictionary = SeatRule.new().check("mcg", root)
	var why: Dictionary = r["why"]
	_check(int(r["seats"]) > 50000, "The MCG has its seats (%d)" % int(r["seats"]))
	_check(int(why["floor"]) == 0, "No MCG seat floats over no floor (%s)" % JSON.stringify(why))
	# One seat 34 m over the middle of the field (nothing under it for LOOK_DOWN), in a file of its own, taken out after.
	var fh := FileAccess.open(probe, FileAccess.WRITE)
	fh.store_buffer(PackedFloat32Array([1, 0, 0, 0.5, 0, 1, 0, 30.0, 0, 0, 1, 0.4]).to_byte_array())
	fh.close()
	var p: Dictionary = SeatRule.new().check("mcg", root)
	DirAccess.remove_absolute(probe)
	_check(int(p["why"]["floor"]) == 1 and int(p["removed"]) == int(r["removed"]) + 1,
			"A seat put over no floor is caught (%s)" % JSON.stringify(p["why"]))
	_check(SeatRule.HEADROOM >= 2.0 and SeatRule.FLOAT_SLACK <= 0.6, "The rule's limits are a real stand's")


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
		push_error(message)


## Runs one test function; it must make at least one check (tests/functions_ran.gd).
const Ran := preload("res://tests/functions_ran.gd")
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)
