extends RefCounted
## The match engine with player brains, milestone 1: one passage from a centre bounce to a score
## or a turnover (docs/specs/todo/discovery/player-brains/match-engine.md, AC-001 to AC-008).
## Every passage is seeded, so every number here is the same on every run. Run through
## tests/run_brains_tests.gd.

var failures: Array[String] = []
var checks := 0
## The GameDB autoload, handed in by the runner (the lists the two sides are picked from).
var db: Node = null

const HOME := "GEE"
const AWAY := "HAW"
## Passages per arm of each comparison: enough that one seed's luck can't decide it.
const RUNS := 200


func run() -> void:
	failures.clear()
	checks = 0
	_t("_test_passages_end")
	_t("_test_same_seed_same_passage")
	_t("_test_speed_and_ball")
	_t("_test_vision")
	_t("_test_reading")
	_t("_test_work_rate")
	_t("_test_forward_craft")
	print(Ran.line("Brains", self))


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
## The two sides' line-ups, each a fresh copy so a test can change one man's ratings.
func _sides() -> Array:
	var out: Array = []
	for code in [HOME, AWAY]:
		var side: Array = BrainsEngine.line_up(db.club_list(code))
		var copy: Array = []
		for e in side:
			copy.append({"p": (e["p"] as Dictionary).duplicate(true), "slot": e["slot"]})
		out.append(copy)
	return out


## Sets one attribute on the men in the given slots of one side.
static func _rate(sides: Array, side: int, slots: Array, key: String, value: float) -> void:
	for e in sides[side]:
		if slots.is_empty() or slots.has(str(e["slot"])):
			var p: Dictionary = e["p"]
			var a: Dictionary = p.get("attr", {})
			a[key] = value
			p["attr"] = a


func _passage(sides: Array, rng_seed: int) -> BrainsEngine:
	var e := BrainsEngine.new()
	e.setup(sides, rng_seed)
	e.run()
	return e


## The engine's id for the man in a slot.
static func _id_of(e: BrainsEngine, side: int, slot: String) -> int:
	for p in e.players:
		if int(p["side"]) == side and str(p["slot"]) == slot:
			return int(p["id"])
	return -1


static func _pct(n: int, of: int) -> String:
	return "%d%%" % roundi(100.0 * n / maxf(of, 1))


# ---------------------------------------------------------------------------
# AC-001: every passage ends in a score or a turnover, and every possession is taken by a man
# who is at the ball.
# ---------------------------------------------------------------------------
func _test_passages_end() -> void:
	var sides := _sides()
	_check(sides[0].size() == 18 and sides[1].size() == 18, "two sides of 18")
	var ends := {}
	var far: Array = []
	for k in range(RUNS):
		var e := BrainsEngine.new()
		e.setup(sides, 1000 + k)
		var n := 0
		while not e.done and n < 2000:
			var ref := _ball_ref(e)
			var before := e.events.size()
			e.step()
			n += 1
			for i in range(before, e.events.size()):
				var ev: Dictionary = e.events[i]
				var kind := str(ev["kind"])
				if kind in ["mark", "gather", "handball_receive"]:
					var d := (e.players[int(ev["id"])]["pos"] as Vector2).distance_to(ref)
					if d > 3.0:
						far.append("seed %d %.1f s %s %s %.1f m from the ball" % [1000 + k, ev["t"], kind, ev["name"], d])
				elif kind == "tackle":
					var d := (e.players[int(ev["id"])]["pos"] as Vector2).distance_to(e.players[int(ev["other"])]["pos"])
					if d > BrainsEngine.TACKLE_AT + 0.6:
						far.append("seed %d %.1f s tackle by %s from %.1f m" % [1000 + k, ev["t"], ev["name"], d])
		var kind_end := str(e.end.get("kind", "none"))
		ends[kind_end] = int(ends.get(kind_end, 0)) + 1
	print("  AC-001 ends over %d passages: %s" % [RUNS, ends])
	var good := int(ends.get("goal", 0)) + int(ends.get("behind", 0)) + int(ends.get("turnover", 0))
	_check(good == RUNS, "every passage ends in a goal, behind or turnover; got %s" % ends)
	_check(far.is_empty(), "every possession is taken at the ball: %s" % [far.slice(0, 5)])


## Where the ball will be met this step: a kick's landing spot, else the ball itself.
static func _ball_ref(e: BrainsEngine) -> Vector2:
	if str(e.ball["mode"]) in ["flight", "up"]:
		return e.ball["to"]
	return e.ball["pos"]


# ---------------------------------------------------------------------------
# AC-002: the same seed plays the same passage, step for step.
# ---------------------------------------------------------------------------
func _test_same_seed_same_passage() -> void:
	var sides := _sides()
	for rng_seed in [7, 21, 3003]:
		var a := BrainsEngine.new()
		var b := BrainsEngine.new()
		a.setup(sides, rng_seed)
		b.setup(sides, rng_seed)
		var same := true
		var n := 0
		while not a.done and n < 2000:
			a.step()
			b.step()
			n += 1
			for i in range(a.players.size()):
				if a.players[i]["pos"] != b.players[i]["pos"]:
					same = false
			if a.ball["pos"] != b.ball["pos"] or a.done != b.done:
				same = false
			if not same:
				break
		_check(same and a.events.size() == b.events.size(),
			"seed %d plays the same twice (diverged at step %d)" % [rng_seed, n])


# ---------------------------------------------------------------------------
# AC-006: nobody runs faster than his Speed allows, and the ball only moves when it is kicked,
# handballed, knocked, carried or in the air.
# ---------------------------------------------------------------------------
func _test_speed_and_ball() -> void:
	var sides := _sides()
	var fast: Array = []
	var ball_moved: Array = []
	var top_seen := 0.0
	for k in range(40):
		var e := BrainsEngine.new()
		e.setup(sides, 2000 + k)
		var n := 0
		while not e.done and n < 2000:
			var was: Array = []
			for p in e.players:
				was.append(p["pos"])
			var mode0 := str(e.ball["mode"])
			var ball0: Vector2 = e.ball["pos"]
			var marker0 := int(e.ball.get("marker", -1))
			e.step()
			n += 1
			if e.done:
				break
			for i in range(e.players.size()):
				var p: Dictionary = e.players[i]
				var v := (p["pos"] as Vector2).distance_to(was[i]) / BrainsEngine.STEP
				top_seen = maxf(top_seen, v)
				if v > float(p["top"]) + 0.05:
					fast.append("seed %d %.1f s %s %.2f m/s (top %.2f)" % [2000 + k, e.time, p["name"], v, p["top"]])
			if mode0 == "dead" and str(e.ball["mode"]) == "dead" and marker0 < 0 \
					and (e.ball["pos"] as Vector2) != ball0:
				ball_moved.append("seed %d %.1f s dead ball moved" % [2000 + k, e.time])
	print("  AC-006 fastest man seen %.2f m/s" % top_seen)
	_check(fast.is_empty(), "nobody faster than his top speed: %d cases, %s" % [fast.size(), fast.slice(0, 4)])
	_check(ball_moved.is_empty(), "a dead ball stays put: %s" % [ball_moved.slice(0, 4)])
	_check(top_seen > 7.0 and top_seen < 9.8, "runners reach 7-9 m/s; fastest %.2f" % top_seen)


# ---------------------------------------------------------------------------
# AC-003: the same mid in the same spot, once with elite Vision and once with bad Vision.
# ---------------------------------------------------------------------------
func _test_vision() -> void:
	var rows := {}
	for vision in [90.0, 15.0]:
		var sides := _sides()
		_rate(sides, 0, ["C"], "vision", vision)
		var found := 0
		var free := 0
		var blaze := 0
		var all := 0
		# One man wins the ball only so often, so this arm plays four times as many passages.
		for k in range(RUNS * 4):
			var e := _passage(sides, 3000 + k)
			var me := _id_of(e, 0, "C")
			for i in range(e.events.size()):
				var ev: Dictionary = e.events[i]
				if int(ev["id"]) != me or not str(ev["kind"]) in ["kick", "handball"]:
					continue
				if str(ev["how"]) == "in the tackle":
					continue
				all += 1
				if str(ev["how"]) == "to a free man":
					free += 1
				elif str(ev["how"]) == "long to a contest":
					blaze += 1
				# He found a team-mate: the next thing that happens is one of his own taking it.
				if i + 1 < e.events.size():
					var nx: Dictionary = e.events[i + 1]
					if int(nx["side"]) == 0 and str(nx["kind"]) in ["mark", "gather", "handball_receive"]:
						found += 1
		rows[vision] = [found, blaze, all, free]
		print("  AC-003 Vision %d: %d disposals, %s found a team-mate, %s long to a contest, %s to a man with no one near" % [
			vision, all, _pct(found, all), _pct(blaze, all), _pct(free, all)])
	var hi: Array = rows[90.0]
	var lo: Array = rows[15.0]
	_check(hi[2] >= 80 and lo[2] >= 80, "enough disposals to compare: %d and %d" % [hi[2], lo[2]])
	var hi_found := float(hi[0]) / maxf(hi[2], 1)
	var lo_found := float(lo[0]) / maxf(lo[2], 1)
	var hi_blaze := float(hi[1]) / maxf(hi[2], 1)
	var lo_blaze := float(lo[1]) / maxf(lo[2], 1)
	_check(hi_found - lo_found >= 0.08, "elite Vision finds a team-mate clearly more (%.2f vs %.2f)" % [hi_found, lo_found])
	_check(lo_blaze - hi_blaze >= 0.10, "bad Vision kicks long to a contest clearly more (%.2f vs %.2f)" % [lo_blaze, hi_blaze])


# ---------------------------------------------------------------------------
# AC-004: the same defender in the same spot, once a high reader and once a low one.
# ---------------------------------------------------------------------------
func _test_reading() -> void:
	var rows := {}
	for reading in [95.0, 20.0]:
		var sides := _sides()
		_rate(sides, 1, ["CHB"], "reading_play", reading)
		var won := 0
		var reads := 0
		var drifts := 0
		# A kick comes near one defender only so often: three times the passages.
		for k in range(RUNS * 3):
			var e := _passage(sides, 4000 + k)
			var me := _id_of(e, 1, "CHB")
			for a in e.actions:
				if int(a["id"]) == me:
					if str(a["kind"]) == "intercept":
						reads += 1
					elif str(a["kind"]) == "drift":
						drifts += 1
			# He took the ball off a Geelong kick: a mark or a gather straight from it.
			for i in range(1, e.events.size()):
				var ev: Dictionary = e.events[i]
				if int(ev["id"]) == me and str(ev["kind"]) in ["mark", "gather"] \
						and int(e.events[i - 1]["side"]) == 0 and str(e.events[i - 1]["kind"]) == "kick":
					won += 1
		rows[reading] = [won, reads, drifts]
		print("  AC-004 Reading %d: %d intercept possessions, %d times went for the ball, %d drifts off his man" % [
			reading, won, reads, drifts])
	var hi: Array = rows[95.0]
	var lo: Array = rows[20.0]
	_check(hi[1] > lo[1], "the high reader goes for the ball more (%d vs %d)" % [hi[1], lo[1]])
	_check(hi[0] > lo[0], "the high reader intercepts more (%d vs %d)" % [hi[0], lo[0]])


# ---------------------------------------------------------------------------
# AC-007: a tackled man gets up and chases, or walks; Work rate decides.
# ---------------------------------------------------------------------------
func _test_work_rate() -> void:
	var rows := {}
	for wr in [90.0, 10.0]:
		var sides := _sides()
		_rate(sides, 0, [], "work_rate", wr)
		_rate(sides, 1, [], "work_rate", wr)
		var chase := 0
		var walk := 0
		for k in range(RUNS):
			var e := _passage(sides, 5000 + k)
			for a in e.actions:
				if str(a["kind"]) == "chase":
					chase += 1
				elif str(a["kind"]) == "walk":
					walk += 1
		rows[wr] = [chase, walk]
		print("  AC-007 Work rate %d: of %d men tackled, %s got up and chased" % [wr, chase + walk, _pct(chase, chase + walk)])
	var hi: Array = rows[90.0]
	var lo: Array = rows[10.0]
	_check(hi[0] + hi[1] >= 20 and lo[0] + lo[1] >= 20, "enough tackled men to compare")
	var hi_rate := float(hi[0]) / maxf(hi[0] + hi[1], 1)
	var lo_rate := float(lo[0]) / maxf(lo[0] + lo[1], 1)
	_check(hi_rate - lo_rate >= 0.30, "high Work rate chases clearly more (%.2f vs %.2f)" % [hi_rate, lo_rate])


# ---------------------------------------------------------------------------
# AC-008: a forward who can't mark the kick still works for the team: blocks and decoy leads.
# ---------------------------------------------------------------------------
func _test_forward_craft() -> void:
	var fwd := ["FF", "CHF", "FPL", "FPR", "HFL", "HFR"]
	var rows := {}
	for craft in [90.0, 15.0]:
		var sides := _sides()
		_rate(sides, 0, fwd, "forward_craft", craft)
		var count := {"lead": 0, "block": 0, "decoy": 0}
		for k in range(RUNS):
			var e := _passage(sides, 6000 + k)
			for a in e.actions:
				var kind := str(a["kind"])
				if count.has(kind) and int(e.players[int(a["id"])]["side"]) == 0:
					count[kind] = int(count[kind]) + 1
		rows[craft] = count
		print("  AC-008 Forward craft %d: %s" % [craft, count])
	var hi: Dictionary = rows[90.0]
	var lo: Dictionary = rows[15.0]
	_check(int(hi["block"]) + int(hi["decoy"]) > 0, "high Forward craft forwards block or decoy: %s" % hi)
	_check(int(hi["block"]) + int(hi["decoy"]) > int(lo["block"]) + int(lo["decoy"]),
		"they do it more than low Forward craft forwards (%s vs %s)" % [hi, lo])
