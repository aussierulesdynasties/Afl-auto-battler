class_name FamilyTree
extends RefCounted
## Footy families across the league (director, 2026-12-31: "Build it"): fathers, sons and brothers,
## and what each of them played. Look-up only, worked out when it is shown; nothing here moves
## anything in the game. Two sources, both already in the game:
##
##   real families     data/player_relations.csv (PlayerRelations) and data/past_fathers_sons.csv
##                     (PastFathers), for real players on a list or gone from one in this career
##   made-up families  FamilyTies' p["family"], kept on a man's card once he has gone
##                     (GameState._departed_card, with what he played)
##
## Only men on a list in this career bring a family in, with the fathers they had: a kid nobody
## drafted is left out. A man's brother has the same father he has. Cousins, uncles and
## grandfathers named by the file stay on a profile's own line: they have no place on a tree
## without the men between.
##
##   person = {"id", "name", "first", "born" (year, 0 unknown), "p" (his Dictionary while he is in
##            the game, else {}), "club" (where he is or last was), "played" [[club, games, goals], ...],
##            "sure" (his games are known), "goals" (his goals are known), "last" (his last season,
##            0 while he plays), "free" (no club now), "kid" (still to be drafted), "dad" (id or ""),
##            "is" (what he is to the man over him, or to the first brother: "Peter's son")}
##   family = {"key", "name", "men": [[person, depth], ...] each father over his sons, "ours"}

## A real father the past fathers file does not hold gets this in front of his name for an id.
const NAMED := "named:"


## Every family of two or more, ours first, then the biggest, then by name. `extra`: a player on no
## list yet to count as well (a draft prospect's own page).
static func all(gs, extra := {}) -> Array:
	var people := _people(gs, extra)
	var links := _links(people)
	_fill(gs, people, links)
	var out: Array = []
	var groups := _groups(people, links)
	var which := {}
	for i in range(groups.size()):
		for id in groups[i]:
			which[id] = i
	var theirs := groups.map(func(_ids): return [])
	for l in links:
		(theirs[int(which[l[1]])] as Array).append(l)
	for i in range(groups.size()):
		out.append(_family(people, theirs[i], groups[i], str(gs.my_club)))
	out.sort_custom(func(a, b):
		if bool(a["ours"]) != bool(b["ours"]):
			return bool(a["ours"])
		if (a["men"] as Array).size() != (b["men"] as Array).size():
			return (a["men"] as Array).size() > (b["men"] as Array).size()
		if str(a["name"]) != str(b["name"]):
			return str(a["name"]).naturalnocasecmp_to(str(b["name"])) < 0
		return str(a["key"]) < str(b["key"]))
	return out


## The family `p` belongs to, or {} for a man with none.
static func of(gs, p: Dictionary) -> Dictionary:
	var id := str(p.get("id", ""))
	for f in all(gs, p):
		for m in f["men"]:
			if str(m[0]["id"]) == id:
				return f
	return {}


# ---------------------------------------------------------------------------
# The people
# ---------------------------------------------------------------------------
## Everyone who can stand on a tree, by id: on a list, a free agent, or gone in this career. Each only
## as {"card" (his Dictionary or the card he left), "how" ("in", "free", "kid" or "gone")} until _fill, which
## makes a person of the few with family.
static func _people(gs, extra: Dictionary) -> Dictionary:
	var out := {}
	var groups: Array = []
	if gs.season != null:
		groups.append_array(gs.season.lists.values())
	groups.append_array(gs.league_lists.values())
	groups.append(gs.my_list)
	for arr in groups:
		for p in arr:
			if p is Dictionary and not out.has(str(p.get("id", ""))):
				out[str(p.get("id", ""))] = {"card": p, "how": "in"}
	for p in gs.free_agents:
		if p is Dictionary:
			out[str(p.get("id", ""))] = {"card": p, "how": "free"}
	if str(extra.get("id", "")) != "" and not out.has(str(extra["id"])):
		out[str(extra["id"])] = {"card": extra, "how": "kid"}
	for id in gs.departed_names:
		if gs.departed_names[id] is Dictionary and not out.has(str(id)):
			out[str(id)] = {"card": gs.departed_names[id], "how": "gone"}
	return out


## Makes a whole person of everyone in `links`.
static func _fill(gs, people: Dictionary, links: Array) -> void:
	var book := {}
	for y in gs.draft_classes:
		for m in (gs.draft_classes[y] as Dictionary).get("men", []):
			if (m as Dictionary).has("games"):
				book[str(m["id"])] = m
	for l in links:
		for id in [l[0], l[1]]:
			var how := str(people[id].get("how", ""))
			if how == "":
				continue
			if how == "gone":
				people[id] = _gone(id, people[id]["card"], book.get(id, {}))
			else:
				people[id] = _playing(gs, people[id]["card"])
				people[id]["free"] = how == "free"
				people[id]["kid"] = how == "kid"


## The blank person every kind starts from.
static func _person(id: String, name: String) -> Dictionary:
	return {"id": id, "name": name, "first": name.get_slice(" ", 0), "born": 0, "p": {}, "card": {}, "club": "",
			"played": [], "sure": true, "goals": true, "last": 0, "free": false, "kid": false, "dad": "", "is": ""}


## A man still in the game, this season's games counted.
static func _playing(gs, p: Dictionary) -> Dictionary:
	var m := _person(str(p.get("id", "")), GameDB.player_display_name(p))
	m["p"] = p
	m["card"] = p
	m["born"] = _year(p)
	m["club"] = str(p.get("club", ""))
	var c: Dictionary = p["career"] if p.get("career") is Dictionary else {}
	m["sure"] = (c.get("unknown", []) as Array).is_empty()
	m["played"] = by_club(c)
	var t: Dictionary = gs.season_tally.get(m["id"], {})
	if int(c.get("through", 0)) < int(gs.season_year) and int(t.get("games", 0)) > 0:
		_count(m["played"], m["club"], int(t["games"]), int(t.get("goals", 0)))
	return m


## A man gone from the game, from his card; one from before the card kept what he played, from his
## line in the draft book (`line`), else with his games not known.
static func _gone(id: String, c: Dictionary, line: Dictionary) -> Dictionary:
	var m := _person(id, GameDB.player_display_name(c))
	m["card"] = c
	m["born"] = _year(c)
	m["club"] = str(c.get("club", ""))
	m["last"] = int(c.get("year", 0))
	if c.get("played") is Array:
		m["played"] = (c["played"] as Array).duplicate(true)
		m["sure"] = not bool(c.get("unsure", false))
	elif not line.is_empty() and str(line.get("at", "")) == str(m["club"]):
		# The book has his games in all, not by club: said without a club.
		m["played"] = [["", int(line["games"]), int(line.get("goals", 0))]]
	else:
		m["sure"] = false
	return m


## A past father from the file, who never played in this career.
static func _past(id: String) -> Dictionary:
	var row := PastFathers.row(id)
	if row.is_empty():
		return {}
	var m := _person(id, GameDB.player_display_name(PastFathers.card(id)))
	m["card"] = row
	m["born"] = _year(row)
	m["club"] = str(row["club"])
	m["last"] = int(row["last_season"])
	m["goals"] = false
	m["played"] = (row["stints"] as Array).map(func(s): return [str(s[0]), int(s[3]), 0])
	return m


## What a man played, a row a club in the order he first played there: [[club, games, goals], ...].
static func by_club(career: Dictionary) -> Array:
	var out: Array = []
	for s in career.get("stints", []):
		_count(out, str(s[0]), int(s[3]), int(s[4]))
	return out


## Adds games and goals for `club` to by_club rows.
static func _count(rows: Array, club: String, games: int, goals: int) -> void:
	for r in rows:
		if str(r[0]) == club:
			r[1] = int(r[1]) + games
			r[2] = int(r[2]) + goals
			return
	rows.append([club, games, goals])


## The year he was born, or 0.
static func _year(p: Dictionary) -> int:
	return int(str(p.get("dob", "")).get_slice("-", 0))


# ---------------------------------------------------------------------------
# Who is whose
# ---------------------------------------------------------------------------
## Every tie between `people` as [older or either, younger, "father" | "brother" | "twin"]. Adds the
## fathers who never played in this career to `people`.
static func _links(people: Dictionary) -> Array:
	var out: Array = []
	var by_key := {}
	for id in people:
		var c: Dictionary = people[id]["card"]
		if not bool(c.get("generated", false)) and str(c.get("dob", "")) != "" and str(c.get("first", "")) != "":
			by_key[PastFathers.key(str(c["first"]), str(c.get("last", "")), str(c["dob"]))] = str(id)
	for k in by_key:
		_real_links(people, by_key, str(k), out)
	for id in people.keys():
		for f in (people[id]["card"] as Dictionary).get("family", []):
			var other := str(f.get("id", ""))
			if not people.has(other):
				var m := _past(other)
				if m.is_empty():
					continue
				people[other] = m
			if str(f.get("relation", "")) == "son of":
				out.append([other, str(id), "father"])
			elif str(f.get("relation", "")) == "brother":
				out.append([other, str(id), "brother"])
	# A father who never played in this career may have had one of his own (Jobe Watson, son of Tim).
	var late := people.keys().filter(func(id): return str(id).begins_with("past_"))
	while not late.is_empty():
		var r := PastFathers.row(str(late.pop_back()))
		var k := PastFathers.key(str(r["first"]), str(r["last"]), str(r["dob"]))
		var dad := PastFathers.father_of_key(k)
		if dad == "" or by_key.has(k):
			continue
		if not people.has(dad):
			people[dad] = _past(dad)
			late.append(dad)
		out.append([dad, str(r["id"]), "father"])
	return out


## The real ties of the man under key `k` (name and birth date), from both files.
static func _real_links(people: Dictionary, by_key: Dictionary, k: String, out: Array) -> void:
	var id := str(by_key[k])
	var dad := PastFathers.father_of_key(k)
	if dad != "":
		# His father may be on a list or gone in this career (an older start): then he is that man.
		var r := PastFathers.row(dad)
		var there := str(by_key.get(PastFathers.key(str(r["first"]), str(r["last"]), str(r["dob"])), dad))
		if not people.has(there):
			people[there] = _past(there)
		out.append([there, id, "father"])
	for t in PlayerRelations.sourced(k):
		var other := str(by_key.get(PastFathers.key(str(t["first"]), str(t["last"]), str(t["dob"])), ""))
		match str(t["relation"]):
			"brother", "twin brother":
				if other != "":
					out.append([other, id, "twin" if str(t["relation"]) == "twin brother" else "brother"])
			"son of":
				if dad != "":
					continue
				if other == "":
					other = NAMED + "%s %s" % [t["first"], t["last"]]
				if not people.has(other):
					people[other] = _named(other, t)
				out.append([other, id, "father"])


## A father only his son's row names: his club and games as it has them.
static func _named(id: String, t: Dictionary) -> Dictionary:
	var m := _person(id, "%s %s" % [t["first"], t["last"]])
	m["club"] = str(t["club"])
	m["goals"] = false
	m["sure"] = int(t["games"]) > 0
	m["played"] = [[str(t["club"]), int(t["games"]), 0]] if int(t["games"]) > 0 else []
	return m


## The ids of each family of two or more, joined by `links`.
static func _groups(people: Dictionary, links: Array) -> Array:
	var near := {}
	for l in links:
		for way in [[l[0], l[1]], [l[1], l[0]]]:
			if not near.has(way[0]):
				near[way[0]] = []
			(near[way[0]] as Array).append(way[1])
	var out: Array = []
	var seen := {}
	for id in near:
		if seen.has(id):
			continue
		var ids := [id]
		seen[id] = true
		var i := 0
		while i < ids.size():
			for n in near[ids[i]]:
				if not seen.has(n) and people.has(n):
					seen[n] = true
					ids.append(n)
			i += 1
		if ids.size() > 1:
			out.append(ids)
	return out


## One family from its `ids` and the ties between them: each father over his sons, brothers oldest first.
static func _family(people: Dictionary, links: Array, ids: Array, mine: String) -> Dictionary:
	for l in links:
		if l[2] == "father" and str(people[l[1]]["dad"]) == "":
			people[l[1]]["dad"] = l[0]
	# A brother has the same father, however many brothers along the known one is.
	var moved := true
	while moved:
		moved = false
		for l in links:
			for way in [[l[0], l[1]], [l[1], l[0]]]:
				if l[2] != "father" and str(people[way[0]]["dad"]) != "" and str(people[way[1]]["dad"]) == "" \
						and str(people[way[0]]["dad"]) != str(way[1]):
					people[way[1]]["dad"] = people[way[0]]["dad"]
					moved = true
	var men: Array = []
	var tops := ids.filter(func(id): return str(people[id]["dad"]) == "")
	_stand(people, ids, tops, 0, men)
	for i in range(1, tops.size()):
		var twin := links.any(func(l): return l[2] == "twin" and [l[0], l[1]].has(tops[0]) and [l[0], l[1]].has(tops[i]))
		people[tops[i]]["is"] = "%s's %sbrother" % [people[tops[0]]["first"], "twin " if twin else ""]
	_tell_apart(men)
	var keys := ids.duplicate()
	keys.sort()
	return {"key": str(keys[0]), "name": _surname(men[0][0]), "men": men,
			"ours": men.any(func(m): return _was_at(m[0], mine))}


## Adds `row` (brothers) to `men` at `depth`, oldest first, each with his own sons under him.
static func _stand(people: Dictionary, ids: Array, row: Array, depth: int, men: Array) -> void:
	row.sort_custom(func(a, b):
		var x := int(people[a]["born"])
		var y := int(people[b]["born"])
		return x < y if x != y else str(a) < str(b))
	for id in row:
		var m: Dictionary = people[id]
		men.append([m, depth])
		var sons := ids.filter(func(s): return str(people[s]["dad"]) == str(id))
		for s in sons:
			people[s]["is"] = "%s's son" % m["first"]
		_stand(people, ids, sons, depth + 1, men)


## A father and a son of the same name (Gary Ablett) are "senior" and "junior".
static func _tell_apart(men: Array) -> void:
	var by := {}
	for m in men:
		by[str(m[0]["id"])] = m[0]
	for m in men:
		var dad: Dictionary = by.get(str(m[0]["dad"]), {})
		if not dad.is_empty() and str(dad["name"]) == str(m[0]["name"]):
			dad["name"] = str(dad["name"]) + " senior"
			m[0]["name"] = str(m[0]["name"]) + " junior"


## His surname: all of it after the first word ("De Koning").
static func _surname(m: Dictionary) -> String:
	var full := str(m["name"]).trim_suffix(" senior")
	return full.substr(full.find(" ") + 1)


## Whether he has played for `club` or is there now.
static func _was_at(m: Dictionary, club: String) -> bool:
	return club != "" and (str(m["club"]) == club or (m["played"] as Array).any(func(r): return str(r[0]) == club))


# ---------------------------------------------------------------------------
# The words
# ---------------------------------------------------------------------------
## The first names of a family, as its row says them: "Peter, Josh and Nick"; more than four end
## "and 3 more".
static func first_names(f: Dictionary) -> String:
	var names: Array = (f["men"] as Array).map(func(m): return str(m[0]["first"]))
	if names.size() > 4:
		names = names.slice(0, 3) + ["%d more" % (names.size() - 3)]
	return _and(names)


## What he has done, as whole sentences: "Josh Daicos has played 175 games for Collingwood and kicked
## 68 goals." The club he is at now is named when none of his games are for it.
static func told(m: Dictionary) -> String:
	var name := str(m["name"])
	var gone := int(m["last"]) > 0 or str(m["id"]).begins_with(NAMED)
	var played: Array = (m["played"] as Array).filter(func(r): return int(r[1]) > 0)
	var at := _club(str(m["club"])) if str(m["club"]) != "" else ""
	var last := " His last season was %d." % int(m["last"]) if int(m["last"]) > 0 else ""
	if bool(m["kid"]):
		return "%s is hoping to be drafted." % name
	if at == "" and gone and played.is_empty():
		return "%s has finished playing.%s" % [name, last]
	if not bool(m["sure"]):
		if gone:
			return "%s played for %s.%s" % [name, at, last]
		return "%s has no club at the moment." % name if bool(m["free"]) else "%s plays for %s." % [name, at]
	if played.is_empty():
		if gone:
			return "%s was at %s but never played a senior game.%s" % [name, at, last]
		if bool(m["free"]):
			return "%s has no club at the moment and has never played a senior game." % name
		return "%s is at %s and hasn't played a senior game yet." % [name, at]
	var goals := 0
	for r in played:
		goals += int(r[2])
	var line := "%s %s %s" % [name, "played" if gone else "has played", _and(played.map(func(r): return _games(r)))]
	if bool(m["goals"]) and goals > 0:
		line += "%s and kicked %d goal%s" % ["," if played.size() > 1 else "", goals, "" if goals == 1 else "s"]
	line += "."
	if gone:
		return line + last
	if bool(m["free"]):
		return line + " He has no club at the moment."
	return line if played.any(func(r): return str(r[0]) == str(m["club"])) else line + " He is now at %s." % at


## "95 games for Collingwood"; without the club when only his total was kept.
static func _games(r: Array) -> String:
	var n := "%d game%s" % [int(r[1]), "" if int(r[1]) == 1 else "s"]
	return n if str(r[0]) == "" else "%s for %s" % [n, _club(str(r[0]))]


## A club's name in a sentence ("the Western Bulldogs").
static func _club(code: String) -> String:
	return ("the " if code == "WBD" else "") + GameDB.club_name(code)


## "A", "A and B", "A, B and C".
static func _and(bits: Array) -> String:
	return str(bits[0]) if bits.size() == 1 else "%s and %s" % [", ".join(bits.slice(0, -1)), bits[-1]]
