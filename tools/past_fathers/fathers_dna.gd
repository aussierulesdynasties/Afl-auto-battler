extends SceneTree
## godot --headless --path . --script tools/past_fathers/fathers_dna.gd
## Writes into each older start's DNA file (data/legacy/<year>/player_dna_<year>.csv) the DNA of every real
## son's father (data/past_fathers_sons.csv) whom no start's file rates: a man who was only ever a list addition
## there, with no game before the start. In the game he holds his best-suited DNA, dormant ("Yes, give them one",
## director 21 Dec 2026; GameDB.mark_player_dna). Written down, his son finds it too: a real son gets each of his
## father's DNA as a locked Bronze, in every start (director 19 Dec, "Locked Bronze, like game sons";
## pf.best_form_dna). Patrick Naish gets Chris Naish's. Source "best suited". Rerun after the ratings
## or the lists change.

const STARTS := ["1990", "2000", "2010", "2020"]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# Loaded once the autoloads are up: a --script compiles its class names before they are.
	var db: Node = root.get_node("GameDB")
	var pf: Script = load("res://scripts/sim/PastFathers.gd")
	var ds: Script = load("res://scripts/core/Datasets.gd")
	var fathers := {}   # "first|last|dob" lower -> id
	for r in db._read_dicts(pf.SONS_PATH):
		var id: String = str(r["father_id"])
		if not pf.best_form_dna(id).is_empty():
			continue
		for m in db._read_dicts(pf.PATH):
			if str(m["id"]) == id:
				fathers[("%s|%s|%s" % [m["first"], m["last"], m["dob"]]).to_lower()] = id
	var wrote := 0
	for y in STARTS:
		db.reload(y)
		var path: String = ds.file(y, "player_dna")
		var lines: Array = []
		for p in db.list_additions:
			var k := ("%s|%s|%s" % [p["first"], p["last"], p.get("dob", "")]).to_lower()
			if not fathers.has(k):
				continue
			# A man rated as a new player has no data club: his own club, which his son's check reads.
			var club := str(p.get("data_club", ""))
			if club == "":
				club = str(p.get("club", ""))
			for d in p.get("dna", []):
				lines.append("%s,%s,%s,%s,Bronze,yes,best suited" % [club, p["first"], p["last"], d["dna"]])
				print("%s %s %s %s: %s" % [y, club, p["first"], p["last"], d["dna"]])
		if lines.is_empty():
			continue
		var f := FileAccess.open(path, FileAccess.READ_WRITE)
		var text := f.get_as_text()
		for line in lines:
			if not text.contains(line):
				f.seek_end()
				f.store_string(line + "\n")
				wrote += 1
		f.close()
	print("wrote %d rows; fathers with no rated form: %d" % [wrote, fathers.size()])
	quit()
