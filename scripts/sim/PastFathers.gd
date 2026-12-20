class_name PastFathers
extends RefCounted
## Past greats who can be the father of a made-up father-son draftee (director,
## 2026-12-07: "Retired, real ages, plus past greats"): real men who retired
## before the career's first season with 100 games for a club. They are on no
## list and in no save; data/past_fathers.csv holds them, built from the
## legacy data by tools/past_fathers/build.py (never typed by hand). Bio only:
## nothing here reaches a match.

## The past fathers file: id, first, last, dob, last_season, games ("COL:260;BRL:20"), source,
## real_sons ("Josh Daicos;Nick Daicos", blank for none).
const PATH := "res://data/past_fathers.csv"
## The DNA each past father played, one row per DNA: id, first, last, dob, dna, source ("director" where he
## picked it on his approval page, "stats" where his boards' stats ranked it). Only the men who can father a
## made-up son are in it: born 1971 or later, no real AFL son (director, 2026-12-20, "Yes, dad's DNA").
const DNA_PATH := "res://data/past_fathers_dna.csv"

static var _rows: Array = []
static var _by_id := {}
static var _dna := {}
static var _loaded := false


## Reads PATH once per session. A file that will not open leaves no past fathers.
static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	_rows = []
	_by_id = {}
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		return
	var head := f.get_csv_line()
	var idx := {}
	for i in head.size():
		idx[str(head[i]).strip_edges()] = i
	while not f.eof_reached():
		var cells := f.get_csv_line()
		if cells.size() < head.size() or str(cells[0]).strip_edges() == "":
			continue
		var stints: Array = []
		for bit in str(cells[idx["games"]]).split(";", false):
			stints.append([bit.get_slice(":", 0), 0, 0, int(bit.get_slice(":", 1))])
		var row := {"id": str(cells[idx["id"]]), "first": str(cells[idx["first"]]),
				"last": str(cells[idx["last"]]), "dob": str(cells[idx["dob"]]),
				"last_season": int(str(cells[idx["last_season"]])),
				"club": str(stints[0][0]) if not stints.is_empty() else "",
				"fs": FamilyTies.fs_clubs({"stints": stints}),
				"real_sons": str(cells[idx["real_sons"]]).strip_edges() if idx.has("real_sons") else ""}
		_rows.append(row)
		_by_id[row["id"]] = row
	f.close()
	_dna = {}
	var d := FileAccess.open(DNA_PATH, FileAccess.READ)
	if d == null:
		return
	var dhead := d.get_csv_line()
	var didx := {}
	for i in dhead.size():
		didx[str(dhead[i]).strip_edges()] = i
	while not d.eof_reached():
		var cells := d.get_csv_line()
		if cells.size() < dhead.size() or str(cells[0]).strip_edges() == "":
			continue
		var id := str(cells[didx["id"]])
		if not _dna.has(id):
			_dna[id] = []
		(_dna[id] as Array).append(str(cells[didx["dna"]]))
	d.close()


## Father entries (FamilyTies' shape, all retired) for a class drafted in
## `year`: every man whose last season was before `before`, at his real age.
## `listed` holds key()s of men the game already has (on a list or retired in
## this career): they are left out, so nobody is in the pool twice. A man with
## real sons in the AFL is left out too (director, 2026-12-20: "if they already
## have real sons in the afl, you cant just add extra fictional ones").
static func entries(year: int, before: int, listed := {}) -> Array:
	_load()
	var out: Array = []
	for r in _rows:
		if int(r["last_season"]) >= before or (r["fs"] as Array).is_empty():
			continue
		if listed.has(key(str(r["first"]), str(r["last"]), str(r["dob"]))) or str(r["real_sons"]) != "":
			continue
		out.append({"id": str(r["id"]), "age": age_in(str(r["dob"]), year), "club": str(r["club"]),
				"retired": true, "generic": "", "real": str(r["last"]), "basketball": 0,
				"fs": (r["fs"] as Array).duplicate(), "dna": dna(str(r["id"]))})
	return out


## His age on draft night of `year` (20 November), the day a draftee's own
## age is counted to (Prospects), so the father-and-son gap is in real years.
static func age_in(dob: String, year: int) -> float:
	return float(Prospects.days_between(dob, "%d-11-20" % year)) / 365.25


## One man, by name and birth date (apostrophes and case ignored).
static func key(first: String, last: String, dob: String) -> String:
	return "%s|%s|%s" % [first.strip_edges().to_lower().replace("'", ""),
			last.strip_edges().to_lower().replace("'", ""), dob.strip_edges()]


## The name card of the past father with id `id` (CareerFacts.name_card's
## shape), or {} when the file has no such man.
static func card(id: String) -> Dictionary:
	_load()
	if not _by_id.has(id):
		return {}
	var r: Dictionary = _by_id[id]
	return {"real_name": "%s %s" % [r["first"], r["last"]], "generic_name": "",
			"first": str(r["first"]), "last": str(r["last"])}


## The birth date ("YYYY-MM-DD") of the past father with id `id`, or "".
static func dob(id: String) -> String:
	_load()
	return str((_by_id.get(id, {}) as Dictionary).get("dob", ""))


## The DNA the past father with id `id` played ("Playmaker", ...), or [] for
## a man with none on file. A made-up son of his inherits these, each a locked
## Bronze (docs/specs/dna-tiers.spec.md FR-14, built in phase 4).
static func dna(id: String) -> Array:
	_load()
	return (_dna.get(id, []) as Array).duplicate()


## How many men the file holds.
static func count() -> int:
	_load()
	return _rows.size()
