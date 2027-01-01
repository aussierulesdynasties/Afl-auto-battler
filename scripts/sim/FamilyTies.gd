class_name FamilyTies
extends RefCounted
## Generated families (director, 2026-10-13: "yes of course", fathers and sons
## "doesn't need to be based on reality"). Now and then a generated draftee is
## the brother of a listed player or the son of a retired one (director,
## 2026-12-07: "Retired, real ages, plus past greats": never a man still on a
## list). The tie is bio only: it is stored on the draftee as p["family"],
## a list of {"relation": "brother" | "son of", "id", "club", "former"}, and
## the draftee takes the other man's surname. It changes no rating and nothing
## a match reads; a son of a man with 100 games for a club is that club's
## father-son prospect (assign_fs), bid on at the draft. The rolls use their own seeded stream, so
## the football RNG never moves.
##
## Rates are the director's to call; these are proposals (see the PR body).
const SON_RATE := 0.03
## The chance a draftee is a past player's brother.
const BROTHER_RATE := 0.04
## The oldest a father may be.
const FATHER_MAX_AGE := 56.0
## The fewest years a father must be older than the son (director, 2026-12-07):
## a son drafted at 18 has a father of 43 to 56.
const FATHER_MIN_GAP := 25.0
## The youngest a brother may be.
const BROTHER_MIN_AGE := 18.0
## The most years apart brothers may be.
const BROTHER_MAX_GAP := 10.0
## Father-son (row 214 part C, the real AFL rule): a son may join a club his
## father played this many senior games for, matching any bid with draft points.
const FS_GAMES := 100
## Father-son sons in a generated class a year (director, 2026-12-06: "About 4
## a year, as real"; the real drafts of 2012-2026 took 62 in 15 years).
const FS_PER_YEAR := 4.0
## Clubs whose father-son line another carries on (Fitzroy and the Bears: Brisbane).
const FS_HEIR := {"FIT": "BRL", "BRB": "BRL"}


## Entries for the people a draftee could be related to: {"id", "age" (at the
## draft), "club", "retired", "generic", "real"}. A listed man can be a brother,
## never a father. One whose real father or brothers the game knows ("real_family", Nick Daicos)
## is given no made-up brother (director, 2026-12-31), as his father is given no made-up son.
static func listed_entries(players: Array, age_shift: float) -> Array:
	var out: Array = []
	for p in players:
		out.append({"id": str(p.get("id", "")), "age": float(p.get("age", 0.0)) + age_shift,
				"club": str(p.get("club", "")), "retired": false,
				"generic": str(p.get("generic_name", p.get("name", ""))),
				"real": _real_last(p), "basketball": Traits.basketball_tier(p),
				"fs": fs_clubs(Career.of(p)), "real_family": PlayerRelations.has_real_family(p)})
	return out


## Retired players kept in departed_names (the card carries age, year, club).
## Past greats who retired before the career began come from PastFathers.
static func retired_entries(cards: Dictionary, year: int) -> Array:
	var out: Array = []
	for id in cards:
		var c: Dictionary = cards[id]
		if not c.has("age"):
			continue
		# A card with his birth date gives his age on draft night; an older
		# save's card has only the age it was written with.
		var age := float(c["age"]) + float(year - int(c.get("year", year)))
		if str(c.get("dob", "")) != "":
			age = PastFathers.age_in(str(c["dob"]), year)
		out.append({"id": str(id), "age": age,
				"club": str(c.get("club", "")), "retired": true,
				"generic": str(c.get("generic_name", "")), "real": _real_last(c),
				"basketball": int(c.get("basketball", 0)), "fs": c.get("fs_clubs", []),
				"dna": (c.get("dna", []) as Array).duplicate(), "career": true, "sons": int(c.get("sons", 0))})
	return out


## A man whose career ended in this one comes ahead of the past greats until he has had a son in a
## draft (director, 2026-12-31: "sons sooner"), so the sons who turn up are the sons of men you saw
## play. After his first he waits in the pool with everyone. Every club alike; the same number of sons.
static func first_up(cands: Array) -> Array:
	var due := cands.filter(func(e): return bool(e.get("career", false)) and int(e.get("sons", 0)) == 0)
	return cands if due.is_empty() else due


## Counts this class's sons on their dads' cards (GameState.departed_names), for first_up.
static func count_sons(cls: Array, cards: Dictionary) -> void:
	for p in cls:
		for t in p.get("family", []):
			if str(t.get("relation", "")) == "son of" and cards.get(str(t.get("id", ""))) is Dictionary:
				var c: Dictionary = cards[str(t["id"])]
				c["sons"] = int(c.get("sons", 0)) + 1


## The clubs a man played at least FS_GAMES senior games for (his Career
## record): his sons may join them as father-son picks.
static func fs_clubs(career: Dictionary) -> Array:
	var games := {}
	for s in career.get("stints", []):
		var club := str(s[0])
		club = str(FS_HEIR.get(club, club))
		games[club] = int(games.get(club, 0)) + int(s[3])
	var out: Array = []
	for club in games:
		if int(games[club]) >= FS_GAMES:
			out.append(club)
	out.sort()
	return out


## Whether `e` can be the father of a draftee aged `son_age`: retired, at
## least FATHER_MIN_GAP years older, and no older than FATHER_MAX_AGE.
static func can_father(e: Dictionary, son_age: float) -> bool:
	var a := float(e["age"])
	return bool(e["retired"]) and a >= son_age + FATHER_MIN_GAP and a <= FATHER_MAX_AGE


## His real surname: the "last" field, else the second word of his real name; empty for a player with no real name.
static func _real_last(p: Dictionary) -> String:
	if str(p.get("real_name", "")).strip_edges() == "":
		return ""
	var last := str(p.get("last", "")).strip_edges()
	if last != "":
		return last
	return str(p["real_name"]).strip_edges().get_slice(" ", 1)


## The last word of a name of two words or more, else empty.
static func _surname(label: String) -> String:
	var bits := label.strip_edges().split(" ", false)
	return bits[bits.size() - 1] if bits.size() > 1 else ""


## Roll the class. Returns how many ties were made. Deterministic from the
## year and the career seed.
static func assign(cls: Array, year: int, career_seed: int, entries: Array) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["family", year, career_seed])
	var pool := entries.duplicate()
	pool.sort_custom(func(a, b): return str(a["id"]) < str(b["id"]))
	var used := {}
	var made := 0
	for p in cls:
		if not bool(p.get("generated", false)) or p.has("family"):
			continue
		var roll := rng.randf()
		var pick := rng.randf()   # always drawn, so a change elsewhere never shifts later rolls
		if p.has("intl"):
			continue   # an international's relatives are not on an AFL list
		var age := float(p.get("age", 18.0))
		var relation := ""
		var cands: Array = []
		if roll < SON_RATE:
			relation = "son of"
			for e in pool:
				if not used.has(e["id"]) and can_father(e, age):
					cands.append(e)
		elif roll < SON_RATE + BROTHER_RATE:
			relation = "brother"
			for e in pool:
				var a: float = e["age"]
				if not used.has(e["id"]) and not bool(e["retired"]) and a >= BROTHER_MIN_AGE \
						and absf(a - age) <= BROTHER_MAX_GAP and str(e["generic"]) != "" \
						and not bool(e.get("real_family", false)):
					cands.append(e)
		if relation == "" or cands.is_empty():
			continue
		if relation == "son of":
			cands = first_up(cands)
		var other: Dictionary = cands[int(pick * cands.size()) % cands.size()]
		used[other["id"]] = true
		_relate(p, relation, other)
		made += 1
	return made


## `p` becomes `other`'s son or brother: the tie, his surname, his Basketball
## background and his DNA (a son).
static func _relate(p: Dictionary, relation: String, other: Dictionary) -> void:
	p["family"] = [{"relation": relation, "id": str(other["id"]), "club": str(other["club"]),
			"former": bool(other["retired"])}]
	var last := _surname(str(other["generic"]))
	if last != "":
		var first := str(p.get("generic_name", "")).get_slice(" ", 0)
		p["generic_name"] = "%s %s" % [first, last]
		p["name"] = p["generic_name"]
	if str(other["real"]) != "":
		p["family_real_last"] = str(other["real"])
	# A father's Basketball background passes to his son (director #2344
	# sign-off: "inherited by his father-son children").
	if relation == "son of" and int(other.get("basketball", 0)) > 0:
		Traits.give_basketball(p, int(other["basketball"]))
	# His sons inherit his DNA, each a locked Bronze (director, 18 Dec 2026,
	# "Locked Bronze"; docs/specs/dna-tiers.spec.md FR-14).
	if relation == "son of":
		inherit_dna(p, other.get("dna", []))


## The names of the DNA `p` holds (p["dna"], locked ones too), in his order.
static func dna_names(p: Dictionary) -> Array:
	var out: Array = []
	for d in p.get("dna", []):
		if d is Dictionary and str(d.get("dna", "")) != "":
			out.append(str(d["dna"]))
	return out


## Give `p` each DNA in `names` he does not already hold, as a locked Bronze
## (director, 18 Dec 2026: a son arrives with each of his father's DNA as a
## "Locked Bronze"). A DNA he holds keeps his own tier. Example: a father with
## Contested Bull and Goalsneak, a son with a Silver Goalsneak of his own: the
## son adds a locked Bronze Contested Bull and keeps his Silver Goalsneak.
static func inherit_dna(p: Dictionary, names: Array) -> void:
	var held := dna_names(p)
	var dna: Array = (p.get("dna", []) as Array).duplicate(true)
	for n in names:
		if str(n) == "" or held.has(str(n)):
			continue
		held.append(str(n))
		dna.append({"dna": str(n), "tier": "Bronze", "locked": true})
	if not dna.is_empty():
		p["dna"] = dna


## Father-son ties for a generated class (after assign): every son of a man
## with FS_GAMES games for a club in `active` is tied to that club, and more
## sons of such men are made until the class holds about FS_PER_YEAR; with
## too few retired fathers of the right age, fewer or none are made. Every
## club alike. Its own seeded stream (two draws a prospect), so the family
## rolls and the football RNG never move. Returns how many sons are tied.
static func assign_fs(cls: Array, year: int, career_seed: int, entries: Array, active: Array) -> int:
	var by_id := {}
	var fathers: Array = []
	for e in entries:
		var clubs := (e.get("fs", []) as Array).filter(func(c): return active.has(str(c)))
		if clubs.is_empty():
			continue
		var f: Dictionary = e.duplicate()
		f["fs"] = clubs
		by_id[str(e["id"])] = f
		fathers.append(f)
	fathers.sort_custom(func(a, b): return str(a["id"]) < str(b["id"]))
	var used := {}
	var made := 0
	var open: Array = []
	for p in cls:
		if not bool(p.get("generated", false)):
			continue
		var father_id := ""
		for t in p.get("family", []):
			if str(t.get("relation", "")) == "son of":
				father_id = str(t.get("id", ""))
		if father_id != "":
			used[father_id] = true
			if by_id.has(father_id) and str(p.get("tied_club", "")) == "":
				_tie_fs(p, by_id[father_id]["fs"], year)
				made += 1
			continue
		if not p.has("family") and not p.has("intl") and str(p.get("tied_club", "")) == "":
			open.append(p)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["family_fs", year, career_seed])
	var rate := clampf((FS_PER_YEAR - float(made)) / maxf(1.0, float(open.size())), 0.0, 1.0)
	for p in open:
		var roll := rng.randf()
		var pick := rng.randf()   # always drawn, as in assign
		if roll >= rate:
			continue
		var age := float(p.get("age", 18.0))
		var cands := fathers.filter(func(f): return not used.has(f["id"]) and can_father(f, age))
		if cands.is_empty():
			continue
		cands = first_up(cands)
		var father: Dictionary = cands[int(pick * cands.size()) % cands.size()]
		used[father["id"]] = true
		_relate(p, "son of", father)
		_tie_fs(p, father["fs"], year)
		made += 1
	return made


## `p` is a father-son prospect of one of `clubs` (two or more: one by his id).
static func _tie_fs(p: Dictionary, clubs: Array, year: int) -> void:
	p["tied_club"] = str(clubs[posmod(hash([str(p.get("id", "")), year]), clubs.size())])
	p["tied_type"] = "FS"
	p["draft_year"] = year
