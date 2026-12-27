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
## Seats taken out by ruling (ground orchestrator, Board R3, 13 Dec 2026) because they were not seats on a stand: their
## origins in the model's own metres. A rebuilt seat file must not put one back (no seat within REMOVED_CLEAR m).
## mcg: the end column at bearing 15.8 hanging on the end wall (19) and the end seats at 304.5 past the stepped end
## wall (8). scg: 3 seats at bearing 190 with nothing under them for 6 m, behind a tier front.
const REMOVED := {
	"mcg": [
		Vector3(-86.08, 12.58, -59.28),
		Vector3(-85.45, 12.17, -58.84),
		Vector3(-84.82, 11.77, -58.40),
		Vector3(-84.23, 11.36, -57.91),
		Vector3(-83.59, 10.96, -57.47),
		Vector3(-82.96, 10.55, -57.04),
		Vector3(-82.27, 10.14, -56.56),
		Vector3(-81.64, 9.74, -56.12),
		Vector3(28.12, 19.51, -98.83),
		Vector3(28.22, 20.24, -99.17),
		Vector3(28.57, 20.39, -99.92),
		Vector3(29.13, 22.03, -102.38),
		Vector3(29.26, 22.28, -102.92),
		Vector3(29.45, 22.64, -103.65),
		Vector3(29.66, 23.09, -104.43),
		Vector3(29.79, 23.21, -104.88),
		Vector3(30.08, 23.91, -105.94),
		Vector3(30.29, 24.31, -106.68),
		Vector3(30.48, 24.99, -107.37),
		Vector3(30.71, 25.13, -108.19),
		Vector3(30.82, 25.52, -108.59),
		Vector3(31.51, 27.41, -111.13),
		Vector3(31.85, 27.91, -112.34),
		Vector3(32.18, 28.38, -113.54),
		Vector3(32.89, 30.39, -116.12),
		Vector3(33.40, 30.82, -117.25),
		Vector3(33.81, 31.22, -118.40)
	],
	"scg": [
		Vector3(-23.92, 11.15, 134.34),
		Vector3(-24.11, 11.21, 135.12),
		Vector3(-24.30, 11.27, 135.89)
	],
}
const REMOVED_CLEAR := 0.2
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
	_t("_test_crowd_fill")
	_t("_test_removed_stay_out")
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


## The ruled removals stay out: no seat in any of the ground's seat files within REMOVED_CLEAR of a removed seat.
func _test_removed_stay_out() -> void:
	for slug in REMOVED:
		var dir := GroundModels.DIR + str(slug) + "/"
		var near := []
		for f in DirAccess.get_files_at(dir):
			if not (f.begins_with("seats_") and f.ends_with(".bin")):
				continue
			var buf := FileAccess.get_file_as_bytes(dir + f).to_float32_array()
			for i in range(0, buf.size() - 11, 12):
				var o := Vector3(buf[i + 3], buf[i + 7], buf[i + 11])
				for gone in REMOVED[slug]:
					if o.distance_to(gone) <= REMOVED_CLEAR:
						near.append([f, i / 12, gone])
		_check(near.is_empty(), "%s: the %d seats removed by ruling stay out (back: %s)" % [slug, (REMOVED[slug] as Array).size(), JSON.stringify(near.slice(0, 3))])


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
