class_name PastHonours
extends RefCounted
## What a real player won before this career began: his Brownlows, Norm Smiths
## and Colemans, his club best and fairests, his All-Australian jumpers and the
## premierships of the clubs he was at. Read from the sourced files
## (data/legacy/honours/, data/club_premierships.csv via ClubHistory), for the
## seasons before the first one the career plays; a season on the career's own
## honour roll is never read here, so nothing is counted twice.
## A premiership here means he was at the club that season: the files do not say
## who played in the Grand Final, so nothing built on this may say he did.

## Each file, and the honour every row of it is ("" where the row says: its
## `honour` column, "brownlow", "norm_smith", "coleman", "aa" or "bf").
const FILES := [
	["res://data/legacy/honours/club_bf.csv", "bf"],
	["res://data/legacy/honours/all_australian.csv", "aa"],
	["res://data/legacy/honours/team_of_the_year.csv", "aa"],   # 1989-90, counted as All-Australian
	["res://data/legacy/honours/league_honours.csv", ""],
]
## The files' club codes that the game writes another way.
const CODES := {"PTA": "PAD", "BRB": "BRL"}

## "first|last" -> [[year, club, honour], ...], loaded once.
static var _rows: Dictionary = {}


## Every honour on file, by name.
static func rows() -> Dictionary:
	if not _rows.is_empty():
		return _rows
	for file in FILES:
		var f := FileAccess.open(str(file[0]), FileAccess.READ)
		if f == null:
			push_warning("PastHonours: no %s" % file[0])
			continue
		var head := f.get_csv_line()
		while not f.eof_reached():
			var c := f.get_csv_line()
			if c.size() < head.size():
				continue
			var k := _key(c[head.find("first")], c[head.find("last")])
			if not _rows.has(k):
				_rows[k] = []
			var club := str(c[head.find("club")])
			(_rows[k] as Array).append([int(c[head.find("year")]), str(CODES.get(club, club)),
					str(file[1]) if str(file[1]) != "" else str(c[head.find("honour")])])
	return _rows


## His name as the files and the game are matched: no case, no apostrophe (one
## source writes OKeefe) and no Sr. or Jr. (his seasons tell the Abletts apart).
static func _key(first: String, last: String) -> String:
	return "%s|%s" % [first.strip_edges().to_lower(),
			last.strip_edges().to_lower().replace("'", "").trim_suffix(" jr.").trim_suffix(" sr.")]


## A real player's honours before the career, oldest first; all empty for anyone
## who had not played by then:
##   {"brownlow", "norm_smith", "coleman", "aa": [years], "bf": {club: [years]},
##    "flags": [[year, club], ...]}
## Each needs a season of his at that club, so a namesake's is never his.
static func of(p: Dictionary, honour_roll: Array = []) -> Dictionary:
	var out := {"brownlow": [], "norm_smith": [], "coleman": [], "aa": [], "bf": {}, "flags": []}
	var to := GameDB.START_YEAR - 1
	for e in honour_roll:
		if e is Dictionary and int(e.get("year", 0)) > 0:
			to = mini(to, int(e["year"]) - 1)
	var spells: Array = (Career.of(p).get("stints", []) as Array).filter(func(s): return int(s[1]) <= to and int(s[3]) > 0)
	for r in rows().get(_key(str(p.get("first", "")), str(p.get("last", ""))), []):
		var y := int(r[0])
		if y > to or not spells.any(func(s): return str(s[0]) == str(r[1]) and y >= int(s[1]) and y <= int(s[2])):
			continue
		if str(r[2]) == "bf":
			if not (out["bf"] as Dictionary).has(r[1]):
				out["bf"][r[1]] = []
			(out["bf"][r[1]] as Array).append(y)
		else:
			(out[str(r[2])] as Array).append(y)
	for s in spells:
		for y in (ClubHistory.table().get(str(s[0]), {}) as Dictionary).get("years", []):
			if int(y) >= int(s[1]) and int(y) <= mini(int(s[2]), to):
				(out["flags"] as Array).append([int(y), str(s[0])])
	for k in ["brownlow", "norm_smith", "coleman", "aa"]:
		(out[k] as Array).sort()
	return out
