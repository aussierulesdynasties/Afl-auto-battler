class_name Combine
extends RefCounted
## The National Draft Combine (ARD-M5-014, director 2026-10-07): the tests a
## prospect sits before the draft, as results with units - the 20 m sprint,
## the 2 km time trial, the running vertical jump and the kicking test. Each
## result comes from what the game knows of him (the same reads as the
## scouts' Combine notes, DraftScouting) plus the day itself, so a quick
## player runs a quick time but not always the same one. Measured, so every
## club sees the same numbers; the scouts' read of his football stays their
## own. A prospect who missed testing has no result, never an invented one.
## Seeded by the draft and the player: a reload shows the same day.

## [key, name, unit, lower is better, what it says about his football]
const TESTS := [
	["sprint", "20 m sprint", "s", true, "Acceleration: getting away from an opponent, or running one down."],
	["trial", "2 km time trial", "", true, "Running capacity: covering the ground and backing up late in a game."],
	["leap", "Running vertical jump", "cm", false, "Spring: getting up in a marking contest or at a ruck contest."],
	["kick", "Kicking test", "/ 30", false, "Clean, accurate kicking over set distances while tired."],
]
## The share of a class that misses testing.
const MISSED := 0.07          # share of a class that misses testing (injury, illness)
## The spread of one day's form on each test, in the test's own units.
const DAY_SD := {"sprint": 0.025, "trial": 6.0, "leap": 2.5, "kick": 1.1}


## The TESTS row for key, or empty.
static func test(key: String) -> Array:
	for t in TESTS:
		if str(t[0]) == key:
			return t
	return []


## Did he test? Most of a class does.
static func tested(p: Dictionary, seed: int) -> bool:
	return DraftScouting._unit(_key(p, seed, "missed")) >= MISSED


## His result in one test, in its unit (seconds, cm, points out of 30); -1
## when he did not test.
static func result(p: Dictionary, key: String, seed: int) -> float:
	if not tested(p, seed) or not p.has("attr"):
		return -1.0
	var r := reads(p)
	var day := DraftScouting._normal(_key(p, seed, key)) * float(DAY_SD.get(key, 0.0))
	match key:
		"sprint":
			return snappedf(clampf(3.18 - float(r["move"]) / 100.0 * 0.36 + day, 2.78, 3.30), 0.01)
		"trial":
			return roundf(clampf(410.0 - float(r["repeat"]) / 100.0 * 70.0 + day, 335.0, 430.0))
		"leap":
			return roundf(clampf(56.0 + float(r["aerial"]) / 100.0 * 36.0 + day, 48.0, 98.0))
		"kick":
			return roundf(clampf(13.0 + float(r["kick"]) / 100.0 * 15.0 + day, 8.0, 30.0))
	return -1.0


## What one result says about the ability its test reads, back on that
## ability's 0-100 scale (the inverse of result(), so the day's form is in
## it): "move" from the sprint, "repeat" from the time trial, "aerial" from
## the leap. -1 when he did not test.
## Note: the four lines above describe measured() below; this map gives the test each ability is read from (F-028).
const MEASURES := {"move": "sprint", "repeat": "trial", "aerial": "leap"}


## His result on the test for ability turned back into that ability's 0-100 scale; -1 when he did not test (see the comment above MEASURES).
static func measured(p: Dictionary, ability: String, seed: int) -> float:
	var r := result(p, str(MEASURES.get(ability, "")), seed)
	if r < 0.0:
		return -1.0
	match ability:
		"move":
			return (3.18 - r) / 0.36 * 100.0
		"repeat":
			return (410.0 - r) / 70.0 * 100.0
		"aerial":
			return (r - 56.0) / 36.0 * 100.0
	return -1.0


## The modelled abilities each test reads (0-100), shared with the scouts'
## Combine notes.
static func reads(p: Dictionary) -> Dictionary:
	var a: Dictionary = p.get("attr", {})
	var height := float(p.get("height_cm", 0.0))
	var hs := 50.0 if height <= 0.0 else clampf((height - 170.0) / 38.0 * 100.0, 1.0, 99.0)
	var aerial := 0.45 * float(a.get("contested_marking", 50)) + 0.35 * float(a.get("contested_ball", 50)) + 0.20 * hs
	if str(p.get("role", "")) == "RUCK":
		aerial = 0.45 * float(a.get("ruck", 50)) + 0.30 * float(a.get("contested_ball", 50)) \
				+ 0.15 * float(a.get("contested_marking", 50)) + 0.10 * hs
	return {
		"move": 0.65 * float(a.get("speed", 50)) + 0.35 * float(a.get("pressure", 50)),
		"repeat": 0.65 * float(a.get("pressure", 50)) + 0.35 * float(a.get("endurance", 50)),
		"aerial": aerial,
		"kick": 0.60 * float(a.get("kicking", 50)) + 0.40 * float(a.get("goalkicking", 50)),
	}


## A result as it reads: "2.94 s", "6:12", "78 cm", "24 / 30", or "Did not test".
static func text(key: String, value: float) -> String:
	if value < 0.0:
		return "Did not test"
	match key:
		"sprint":
			return "%.2f s" % value
		"trial":
			return "%d:%02d" % [int(value) / 60, int(value) % 60]
		"leap":
			return "%d cm" % int(value)
		"kick":
			return "%d / 30" % int(value)
	return str(value)


## Where a result sits in this class, in words: best in the class, top ten,
## above or below the middle. `field` is every tested result in the class.
static func standing(key: String, value: float, field: Array) -> String:
	if value < 0.0 or field.is_empty():
		return ""
	var low_best := bool(test(key)[3])
	var better := 0
	for f in field:
		if (float(f) < value) if low_best else (float(f) > value):
			better += 1
	if better == 0:
		return "Best in the class"
	if better < 10:
		return "Top ten"
	var share := float(better) / float(field.size())
	if share < 0.25:
		return "Top quarter"
	if share < 0.5:
		return "Above the middle"
	if share < 0.75:
		return "Below the middle"
	return "Bottom quarter"


## Every tested result in `pool` for one test.
static func field(pool: Array, key: String, seed: int) -> Array:
	var out := []
	for p in pool:
		var r := result(p, key, seed)
		if r >= 0.0:
			out.append(r)
	return out


## The seeded key for one of his combine rolls.
static func _key(p: Dictionary, seed: int, suffix: String) -> String:
	return "combine|%d|%s|%s" % [seed, str(p.get("id", "")), suffix]


## The test's short name in a sentence ("top ten in the sprint and the jump").
const SHORT := {"sprint": "sprint", "trial": "time trial", "leap": "jump", "kick": "kicking test"}


## The class in one test, best first: [{"p", "result", "rank"}]. Level results
## share a rank. Those who did not test are left out (untested()).
static func ranked(pool: Array, key: String, seed: int) -> Array:
	var low_best := bool(test(key)[3])
	var rows := []
	for p in pool:
		var r := result(p, key, seed)
		if r >= 0.0:
			rows.append({"p": p, "result": r})
	rows.sort_custom(func(a, b):
		if float(a["result"]) != float(b["result"]):
			return (float(a["result"]) < float(b["result"])) == low_best
		return str(a["p"].get("id", "")) < str(b["p"].get("id", "")))
	for i in rows.size():
		var level: bool = i > 0 and float(rows[i - 1]["result"]) == float(rows[i]["result"])
		rows[i]["rank"] = int(rows[i - 1]["rank"]) if level else i + 1
	return rows


## Those in `pool` with no results on the day.
static func untested(pool: Array, seed: int) -> Array:
	return pool.filter(func(p): return not tested(p, seed) or not p.has("attr"))


## The middle result of a ranked class, or -1 for an empty one.
static func middle(rows: Array) -> float:
	return -1.0 if rows.is_empty() else float(rows[rows.size() / 2]["result"])


## A testing-day line about the best in one test, read straight off the results:
## how far clear of the next man he was. "" with nobody to compare him to.
static func day_line(key: String, rows: Array, next_name: String) -> String:
	if rows.size() < 2:
		return ""
	var gap := absf(float(rows[0]["result"]) - float(rows[1]["result"]))
	var next := text(key, float(rows[1]["result"]))
	if gap == 0.0:
		return "%s matched him." % next_name
	if gap < float(DAY_SD.get(key, 0.0)) * 1.5:
		return "%s pushed him all the way, on %s." % [next_name, next]
	match key:
		"sprint":
			return "Nobody else got near him. The next best was %s." % next
		"trial":
			return "He had the field strung out. The next best was %s." % next
		"leap":
			return "He got up above the rest. The next best was %s." % next
		"kick":
			return "Nobody else kicked as cleanly. The next best was %s." % next
	return ""


## Prospects in the top ten of two or more tests, most tests first: [{"p", "tests"}].
static func all_rounders(pool: Array, seed: int, limit := 3) -> Array:
	var counts := {}
	for t in TESTS:
		var key := str(t[0])
		for row in ranked(pool, key, seed):
			if int(row["rank"]) > 10:
				break
			var id := str(row["p"].get("id", ""))
			if not counts.has(id):
				counts[id] = {"p": row["p"], "tests": []}
			counts[id]["tests"].append(key)
	var out: Array = counts.values().filter(func(c): return (c["tests"] as Array).size() >= 2)
	out.sort_custom(func(a, b):
		if (a["tests"] as Array).size() != (b["tests"] as Array).size():
			return (a["tests"] as Array).size() > (b["tests"] as Array).size()
		return str(a["p"].get("id", "")) < str(b["p"].get("id", "")))
	return out.slice(0, limit)


## "Top ten in the sprint and the jump"; "... the sprint, the jump and the kicking test".
static func top_ten_words(tests: Array) -> String:
	var names: Array = tests.map(func(k): return "the " + str(SHORT.get(k, k)))
	if names.size() < 2:
		return "Top ten in " + "".join(names)
	return "Top ten in %s and %s" % [", ".join(names.slice(0, names.size() - 1)), names[-1]]
