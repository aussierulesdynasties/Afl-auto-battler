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
## Each real AFL son of a past father, with his birth date: father_id, first, last, dob, how (where the birth
## date was read). Built by tools/past_fathers/build.py, so a son is found by name and birth date, never by name
## alone (two Callum Browns are on the lists).
const SONS_PATH := "res://data/past_fathers_sons.csv"

static var _rows: Array = []
static var _by_id := {}
static var _with_sons := {}
static var _dna := {}
static var _son_of := {}
static var _sons := {}
static var _best := {}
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
				"clubs": stints.map(func(st): return str(st[0])), "stints": stints,
				"real_sons": str(cells[idx["real_sons"]]).strip_edges() if idx.has("real_sons") else ""}
		_rows.append(row)
		_by_id[row["id"]] = row
		if str(row["real_sons"]) != "":
			_with_sons[key(str(row["first"]), str(row["last"]), str(row["dob"]))] = true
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
	_son_of = {}
	_sons = {}
	_best = {}
	for r in _csv(SONS_PATH):
		if not _sons.has(str(r["father_id"])):
			_sons[str(r["father_id"])] = []
		(_sons[str(r["father_id"])] as Array).append({"first": str(r["first"]), "last": str(r["last"]), "dob": str(r["dob"])})
		_son_of[key(str(r["first"]), str(r["last"]), str(r["dob"]))] = str(r["father_id"])


## The rows of the CSV at `path` as Dictionaries keyed by its header ([] when it will not open).
static func _csv(path: String) -> Array:
	var out: Array = []
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return out
	var head := f.get_csv_line()
	while not f.eof_reached():
		var cells := f.get_csv_line()
		if cells.size() < head.size() or str(cells[0]).strip_edges() == "":
			continue
		var row := {}
		for i in head.size():
			row[str(head[i]).strip_edges()] = str(cells[i]).strip_edges()
		out.append(row)
	f.close()
	return out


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


## Whether this man (by name and birth date) has real sons in the AFL.
static func has_real_sons(first: String, last: String, born: String) -> bool:
	_load()
	return _with_sons.has(key(first, last, born))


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


## The id of the past father whose real AFL son `p` is (SONS_PATH, by his
## name and birth date), or "" for a man who is nobody's son on file.
static func father_of(p: Dictionary) -> String:
	return father_of_key(key(str(p.get("first", "")), str(p.get("last", "")), str(p.get("dob", ""))))


## father_of for a man by his key() (name and birth date).
static func father_of_key(k: String) -> String:
	_load()
	return str(_son_of.get(k, ""))


## The real AFL sons of the past father with id `id`, each {"first", "last", "dob"}.
static func sons_of(id: String) -> Array:
	_load()
	return _sons.get(id, [])


## The whole row of the past father with id `id` ({"id", "first", "last", "dob", "last_season", "club",
## "stints" [[club, 0, 0, games], ...]}), or {}.
static func row(id: String) -> Dictionary:
	_load()
	return _by_id.get(id, {})


## The DNA (names) of the past father `id` in his best form (director, 21 Dec
## 2026: "sons should get the dna of the best form of their father"), judged
## by his strongest DNA (his question-box pick, "Strongest DNA"). Every start
## that rates him (each Datasets row's "player_dna" file, his rows matched on
## his name and a club he played for) is one form of him; the strongest wins
## (_stronger). [] when no start rates him. Example: Marcus Ashcroft, 1990 a
## locked Bronze Dasher, 2000 Contested Bull Bronze, Engine Silver and Two Way
## Runner Silver: 2000 wins, so his sons get Contested Bull, Engine and Two
## Way Runner.
static func best_form_dna(id: String) -> Array:
	_load()
	if _best.has(id):
		return (_best[id] as Array).duplicate()
	var man: Dictionary = _by_id.get(id, {})
	var best: Array = []
	if not man.is_empty():
		var first := str(man["first"]).to_lower()
		var last := str(man["last"]).to_lower()
		var clubs: Array = man["clubs"]
		for ds in Datasets.ready_ids():   # oldest first
			# Only a start he played in: Geelong's Gary Ablett in the 2010 start is his son, not Gary Ablett
			# senior, who last played in 1996.
			if int(Datasets.get_set(str(ds)).get("start_year", 0)) > int(man.get("last_season", 9999)):
				continue
			var path := Datasets.file(str(ds), "player_dna")
			if path == "" or not FileAccess.file_exists(path):
				continue
			var form: Array = []
			for r in _csv(path):
				if str(r.get("first", "")).to_lower() == first and str(r.get("last", "")).to_lower() == last \
						and clubs.has(str(r.get("club", ""))):
					form.append({"dna": str(r["dna"]), "tier": str(r.get("tier", "")),
							"locked": str(r.get("locked", "")) == "yes"})
			if not form.is_empty() and not _stronger(best, form):
				best = form   # a later start wins a tie
	var names: Array = []
	for d in best:
		names.append(str(d["dna"]))
	_best[id] = names
	return names.duplicate()


## Whether DNA list `a` ({dna, tier, locked}) is stronger than `b`: his best
## DNA first (one he has earned beats a locked one, then the higher tier:
## Legend, Hall of Fame, Gold, Silver, Bronze), then his second best, and so
## on; when one list runs out first, the longer one (more DNA) is stronger.
## Equal lists: neither.
static func _stronger(a: Array, b: Array) -> bool:
	var sa := _strengths(a)
	var sb := _strengths(b)
	for i in mini(sa.size(), sb.size()):
		if sa[i] != sb[i]:
			return sa[i] > sb[i]
	return sa.size() > sb.size()


## Each DNA's strength, strongest first: an earned DNA scores 10 more than any
## locked one, plus its tier's place in GameDB.DNA_TIERS (Bronze 0 ... Legend 4).
static func _strengths(list: Array) -> Array:
	var out: Array = []
	for d in list:
		var t := (["Bronze", "Silver", "Gold", "Hall of Fame", "Legend"] as Array).find(str(d.get("tier", "")))
		out.append((0 if bool(d.get("locked", false)) else 10) + maxi(t, 0))
	out.sort()
	out.reverse()
	return out


## How many men the file holds.
static func count() -> int:
	_load()
	return _rows.size()
