extends RefCounted
## What the brain's suites share (test_brain_centre, _with_ball, _without_ball, _contest): the guard each
## brain class is loaded through, worlds and men set where a check wants them, scripted minds, and the
## settings more than one of them checks against. Each suite extends this.

var failures: Array[String] = []
var checks := 0
const DIR := "res://scripts/sim/brain/"
const CLASSES := ["BrainData", "BrainGround", "BrainBall", "BrainMovement", "BrainCentreSetup", "BrainWorld",
		"BrainView", "BrainLog", "BrainRuckContest", "BrainTap", "BrainPlayer", "BrainBodies", "BrainDNA"]
## Test (b)'s grounds (implementation-plan.md, N3; director 11 Dec: "trace just
## the mcg and marvel"). Both lines are their published sizes, read like a
## traced line (data/ground_boundaries.json): Marvel by the director's pick of
## 29 Nov (the shut roof hides the painted line), the MCG by his words of 11 Dec
## ("the dimensions of the ground are easily googlable").
const GROUNDS := ["MCG", "Marvel Stadium"]
## Test (b)'s seeds (implementation-plan.md, N3).
const SEED_FROM := 40000
## Float slack for comparing a computed metre or m/s with its expected value.
## Test-only numerical setting, not football.
const EPS := 1e-6
## Slack for a ball position summed over many float32 steps. Test-only
## numerical setting, not football.
const STEP_EPS := 1e-4
## Slack for a distance between two placed positions (single-precision
## Vector2) anywhere on a ground up to 80 m from the centre. Test-only
## numerical setting, not football.
const PLACE_EPS := 1e-4
const WORLD_GROUND := "MCG"
const WORLD_SEED := 40000
## The position log's own resolution: positions to the millimetre (poslog
## version 1 frames come every 0.1 s). A setting of the log, not football.
const LOG_MM := 0.001
## The held-ball test: the height the test hands him the ball at, and where it
## sends him. Test settings, not football.
const HELD_Z := 1.0
## A contest is over long before 10 s of 1/40 s steps. A test setting.
const RUCK_MAX_STEPS := 400
const RUCK_SEED := 41000
const HOLD_SEEDS := 200
const HOLD_WAIT_S := 6.0
## Who wins a ball two or three reach together (DIR-2026-12-13-PACK): how often
## each is played, and how many binomial spreads a share may be out by. Test
## settings, not football.
const PACK_BALLS := 3000
const PACK_SPREADS := 3.0
## The tackle (DIR-2026-12-13-TACKLE): how often each is played, and a rating so
## small that the other man always wins. Test settings, not football.
const TACKLES := 2000
const NEXT_TO_NOTHING := 1.0e-9
var _s := {}
var _data = null


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)


const Ran := preload("res://tests/functions_ran.gd")


func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


## Each class through the exists/compile guard, so a missing class fails as a
## check, not a script error.
func _cls(name: String):
	if _s.has(name):
		return _s[name]
	var path: String = DIR + name + ".gd"
	if not ResourceLoader.exists(path):
		_check(false, "N3 class missing: %s does not exist yet" % path)
		return null
	var s = load(path)
	if s == null or not s.can_instantiate():
		_check(false, "N3 class %s failed to compile" % path)
		return null
	_s[name] = s
	return s


func _d():
	if _data != null:
		return _data
	var bd = _cls("BrainData")
	if bd == null:
		return null
	_data = bd.load_shipped()
	_check(_data.ok(), "data/brain and the ground files read clean: %s" % str(_data.errors))
	return _data


func _ground(name: String):
	var bg = _cls("BrainGround")
	var d = _d()
	if bg == null or d == null:
		return null
	return bg.named(name, d)


func _sides() -> Array:
	var h := Squad.new("Geelong", GameDB.club_list("GEE"), true, "GEE")
	var a := Squad.new("Hawthorn", GameDB.club_list("HAW"), false, "HAW")
	return [_no_roles(FormationView.assign(h.ground, h.bench)), _no_roles(FormationView.assign(a.ground, a.bench))]


## `assigned` with no man's retired 13 Dec roles and no DNA (copies): these tests check the
## physics and the play of a man with none; what the DNA changes is tests/test_brain_dna.gd.
func _no_roles(assigned: Array) -> Array:
	return assigned.map(func(e):
		var c: Dictionary = (e as Dictionary).duplicate()
		c["player"] = (c["player"] as Dictionary).duplicate()
		(c["player"] as Dictionary).erase("roles")
		(c["player"] as Dictionary).erase("dna")
		return c)


## Step B's world on `ground_name`, from the two team sheets the game's own team
## screen deals (Geelong v Hawthorn unless `sides` is given), its dice seeded
## with `seed`, every man decided by `mind`, handing its frames to `log` (or to
## nobody), starting with a centre ball-up when `ball_up`. Null when a class is
## missing.
func _world(mind, dice_seed := WORLD_SEED, log = null, sides := [], ground_name := WORLD_GROUND, ball_up := false):
	var bw = _cls("BrainWorld")
	var d = _d()
	var g = _ground(ground_name)
	if bw == null or d == null or g == null:
		return null
	var two: Array = sides if not sides.is_empty() else _sides()
	return bw.make(d, g, two[0], two[1], dice_seed, mind if mind is Array else _minds(mind), log, ball_up)


## The 36 men's own minds (BrainPlayer) for `sides` (Geelong v Hawthorn when
## none are given), [] with a failed check when they cannot be made.
func _players(sides := []) -> Array:
	var bp = _cls("BrainPlayer")
	var d = _d()
	if bp == null or d == null:
		return []
	var two: Array = sides if not sides.is_empty() else _sides()
	var made: Array = bp.both_sides(d, two[0], two[1])
	var bad := ""
	for m in made:
		if not (m.problems as Array).is_empty():
			bad = str(m.problems)
	_check(made.size() == 36 and bad == "", "all 36 men have a mind of their own: %d, %s" % [made.size(), bad])
	if made.size() == 36 and bad == "":
		_no_tilt(made)
	return made if made.size() == 36 and bad == "" else []


## Every man in `minds` weighs his options as they are, holder or not (the match's table
## says a holder tries his DNA's thing as often as anyone), so these tests see the play his
## DNA aside: what the DNA tilts is tests/test_brain_dna.gd.
func _no_tilt(minds: Array) -> void:
	var t = minds[0].dna_table()
	for th in t.pulls:
		t.pulls[th] = 1.0


## The same mind for all 36 men.
func _minds(mind) -> Array:
	var out: Array = []
	for i in 36:
		out.append(mind)
	return out


func _log():
	var bl = _cls("BrainLog")
	return bl.new() if bl != null else null


## A world that built whole, else a failed check naming why (and null).
func _whole(w, what: String):
	if w == null:
		return null
	if not w.ok():
		_check(false, "%s: the world was not built: %s" % [what, str(w.problems)])
		return null
	return w


## A world's problems as they were written, one a line (str() of the list
## escapes each apostrophe, so "man 0's mind" would never match).
func _said(w) -> String:
	return "\n".join(PackedStringArray(w.problems))


## Where `key` stands in the team screen's slot order (FormationView.SLOTS).
func _slot_index(key: String) -> int:
	for i in FormationView.SLOTS.size():
		if str(FormationView.SLOTS[i]["key"]) == key:
			return i
	return -1


## `assigned` with the man in `slot` changed by `change` (on a copy of him; the
## club's own list is not touched).
func _with_change(assigned: Array, slot: String, change: Callable) -> Array:
	var out: Array = []
	for e in assigned:
		var c: Dictionary = (e as Dictionary).duplicate()
		if not bool(c.get("bench", false)) and str((c["slot"] as Dictionary)["key"]) == slot:
			var p: Dictionary = (c["player"] as Dictionary).duplicate(true)
			change.call(p)
			c["player"] = p
		out.append(c)
	return out


## Every man's position and speed, and the ball's, exactly.
func _state(w) -> Array:
	var pos := PackedVector2Array()
	var vel := PackedVector2Array()
	for m in w.men:
		pos.append(m["move"].pos)
		vel.append(m["move"].vel)
	return [pos, vel, w.ball.pos, w.ball.vel, int(w.ball.mode), int(w.ball.holder), int(w.steps)]


## The middle value of `values`.
func _median(values: Array) -> float:
	var v := values.duplicate()
	v.sort()
	return float(v[v.size() / 2]) if v.size() % 2 == 1 else (float(v[v.size() / 2 - 1]) + float(v[v.size() / 2])) / 2.0


## The same ball at the middle (`up` m off the grass) PACK_BALLS times over, with
## only the men of `there` ([man, place, Contested ball, height in cm or 0 for
## his own]) near it: {won: {man: times}, packs, rolled (balls that used the
## world's dice)}, {} when no world was built.
func _shared(there: Array, up := 0.0) -> Dictionary:
	var rules = _cls("BrainRules")
	var two := _sides()
	var mind := PlanMind.new()
	for t in there:
		var side := 0 if int(t[0]) < 18 else 1
		two[side] = _with_change(two[side], str(rules.SLOT_KEYS[int(t[0]) % 18]), func(p):
			(p["attr"] as Dictionary)["contested_ball"] = t[2]
			if int(t[3]) > 0:
				p["height_cm"] = int(t[3]))
		mind.targets[int(t[0])] = t[1]
	var w = _whole(_world(mind, WORLD_SEED, null, two), "a shared ball")
	if w == null:
		return {}
	var won := {}
	var rolled := 0
	for n in PACK_BALLS:
		for t in there:
			var mv = w.men[int(t[0])]["move"]
			mv.pos = t[1]
			mv.set_velocity(Vector2.ZERO)
			mv.set_target(t[1])
		if up > 0.0:
			w.ball.launch(Vector3(0.0, 0.0, up), Vector3.ZERO, false, Vector3.ZERO)
		else:
			w.ball.roll(Vector2.ZERO, Vector2.ZERO)
		var dice: int = w._dice.state
		w.step()
		if not w.ok():
			_check(false, "a shared ball: %s" % _said(w))
			return {}
		rolled += 1 if int(w._dice.state) != dice else 0
		var who := int(w.ball.holder)
		won[who] = int(won.get(who, 0)) + 1
	return {"won": won, "packs": int(w.pack_gathers), "rolled": rolled}


## The men of `there` ([man, place, Pressure, Strength], and for the man with the ball his
## Handballing and Contested ball if they matter) with the ball in
## `holder`'s hands, everyone else where the setup put him and each man heading
## for `to` (man -> place) or standing still. Null when no world was built.
func _tackle_world(holder: int, there: Array, to := {}, log = null):
	var rules = _cls("BrainRules")
	var two := _sides()
	var mind := PlanMind.new()
	for t in there:
		var side := 0 if int(t[0]) < 18 else 1
		two[side] = _with_change(two[side], str(rules.SLOT_KEYS[int(t[0]) % 18]), func(p):
			(p["attr"] as Dictionary)["pressure"] = t[2]
			(p["attr"] as Dictionary)["strength"] = t[3]
			(p["attr"] as Dictionary)["speed"] = 70
			if (t as Array).size() > 4:
				(p["attr"] as Dictionary)["handballing"] = t[4]
				(p["attr"] as Dictionary)["contested_ball"] = t[5])
		mind.targets[int(t[0])] = to.get(int(t[0]), t[1])
	var w = _whole(_world(mind, WORLD_SEED, log, two), "a tackle")
	if w == null:
		return null
	_stand(w, there, to)
	_hand_ball(w, holder)
	return w


func _stand(w, there: Array, to := {}) -> void:
	for t in there:
		var mv = w.men[int(t[0])]["move"]
		mv.pos = t[1]
		mv.set_velocity(Vector2.ZERO)
		mv.set_target(to.get(int(t[0]), t[1]))


func _hand_ball(w, holder: int) -> void:
	var at: Vector2 = w.men[holder]["move"].pos
	w.ball.hold(holder, Vector3(at.x, at.y, HELD_Z))


## Man `h` has the ball and `t` has had him for his 0.7 s, everyone in `there` ([man,
## place, ...]) standing where it says: the next step settles it.
func _caught(w, h: int, t: int, there: Array) -> void:
	_stand(w, there)
	_hand_ball(w, h)
	w._holder = h
	w._held_from = w.steps - w.react_steps
	w._took_at = HELD_Z
	w.gone_at = [t]
	w.caught_by = t
	w._caught_from = w.steps + 1 - w.react_steps
	w._caught_pace = Vector2.ZERO


## A world of the men's own minds with man `h` holding the ball and everyone in `there`
## ([man, place, Speed, Strength], then Vision and Pressure if it matters) standing where it
## says, the rest far from all of them. Nobody presses, so nobody misses an open man,
## unless the test says he does.
func _choice_world(h: int, there: Array):
	var rules = _cls("BrainRules")
	var two := _sides()
	var all: Array = there.duplicate()
	for k in 36:
		if not there.any(func(t): return int(t[0]) == k):
			all.append([k, Vector2(-45.0 if k < 18 else 45.0, 24.0 - 2.5 * float(k % 18)), 70, 50])
	for t in there:
		var side := 0 if int(t[0]) < 18 else 1
		two[side] = _with_change(two[side], str(rules.SLOT_KEYS[int(t[0]) % 18]), func(p):
			(p["attr"] as Dictionary)["speed"] = t[2]
			(p["attr"] as Dictionary)["strength"] = t[3]
			(p["attr"] as Dictionary)["vision"] = t[4] if (t as Array).size() > 4 else 50
			(p["attr"] as Dictionary)["pressure"] = t[5] if (t as Array).size() > 5 else NEXT_TO_NOTHING
			if (t as Array).size() > 6:
				(p["attr"] as Dictionary).merge(t[6], true))
	var w = _whole(_world(_players(two), WORLD_SEED, null, two), "a choice")
	if w == null:
		return null
	_stand(w, all)
	_hand_ball(w, h)
	return w


## A world after the hit (or with `hit` false, with the throw up) with the men in `there` ([man, place])
## standing where it says and the rest far off, null with a failed check when it can't be built. Geelong v Hawthorn
## unless `sides` is given.
func _after_the_hit(there: Array, hit := true, sides := []):
	var w = _whole(_world(_players(sides), WORLD_SEED, null, sides), "a scene")
	if w == null:
		return null
	var all: Array = there.duplicate()
	for i in 36:
		if not there.any(func(t): return int(t[0]) == i):
			all.append([i, Vector2(-45.0 if i < 18 else 45.0, 24.0 - 2.5 * float(i % 18))])
	_stand(w, all)
	w.happen("throwup")
	if hit:
		w.happen("hitout", w.HOME_RUCK)
	return w


## The rest of the 36 men in `there` ([man, place, ...]) too, each far from the middle, 50 for everything.
func _and_the_rest(there: Array) -> Array:
	var all := there.duplicate()
	for k in 36:
		if not there.any(func(t): return int(t[0]) == k):
			all.append([k, Vector2(-45.0 if k < 18 else 45.0, 24.0 - 2.5 * float(k % 18)), 50, 50])
	return all


## What has happened in `w` by its last step only, [kind, man] each.
func _just_now(w) -> Array:
	return (w.happenings as Array).filter(func(h): return absf(float(h["t"]) - w.now()) < EPS).map(func(h): return [h["kind"], h["i"]])


## The time `kind` first happened in `w`, -1 when it has not.
func _time_of(w, kind: String) -> float:
	for h in w.happenings:
		if str(h["kind"]) == kind:
			return float(h["t"])
	return -1.0


## Each man to the target the test sets for him (where he stands when it sets
## none), answering the happening the test names for him at his next think
## only; noting the step he last thought at and the news he was handed.
class PlanMind extends RefCounted:
	var targets := {}
	var thought := {}
	## Man -> the time of the happening his next think answers (used once).
	var answers := {}
	## Man -> the news his last think was handed.
	var heard := {}
	## Man -> {ball, to}: what he means to do with the ball when he has it.
	var plays := {}

	func think(i: int, view, _ground, _dice) -> Dictionary:
		thought[i] = int(view.steps)
		heard[i] = view.news
		var out := {"target": targets.get(i, view.pos_of(i))}
		out.merge(plays.get(i, {}))
		if answers.has(i):
			out["react_at"] = answers[i]
			answers.erase(i)
		return out
