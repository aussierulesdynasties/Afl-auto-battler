class_name ClubEras
extends RefCounted
## The named eras of every club (director 2026-12-31: "All five", then "Add near misses too"): its
## great years, its terrible years and the years it kept losing Grand Finals, each with the coach
## and the players who made it. The same rules at every club, yours included.
##
## Only seasons of this career count: the years before it have their flags (ClubHistory) and nothing
## is made up about them. A great era may be named after a person; a terrible one never is.
##
## The book (GameState.club_eras), all of it saved:
##   {"years": {"2031": {code: {"pos", "of", "end" (flag, gf, finals or ""), "opp" (the other side in
##              the Grand Final), "cid" ("you", a coach's id or ""), "coach" (his name),
##              "sacked": true once he was, "bf": {"id", "name"}}}},
##    "eras": {code: [{"kind", "name", "from", "to" (the last season that belongs to it so far),
##              "who" (the id of the player it is named after), "named" (the season it got its name), "over" (the season that ended it, 0 while it
##              goes on), "how", "lines": [String]}]}}
## The lines are written at each season's end while the men in them can still be named, so an era
## reads the same after they have all gone.

const KINDS := ["great", "terrible", "near"]
## A place on the ladder that makes a top season, and how many from the bottom makes a low one.
const TOP := 4
const LOW := 4
## Great: this many flags in WINDOW seasons, or one flag and this many top seasons in them.
const WINDOW := 5
const FLAGS := 2
const TOPS := 4
## Near misses: this many lost Grand Finals in WINDOW seasons and no flag in them.
const LOST := 2
## Terrible: this many low seasons in LOW_WINDOW.
const LOW_WINDOW := 4
const LOWS := 3
## Seasons running that end an era, and seasons without a Grand Final that do.
const FADED := 2
const NO_GF := 5
## League medals one man must win in a great era for it to carry his name.
const HIS_MEDALS := 2
## The honours that tell who made an era: [honour roll key, one, more, weight].
const HONOURS := [["brownlow", "a Brownlow Medal", "%s Brownlow Medals", 10], ["norm_smith", "a Norm Smith Medal", "%s Norm Smith Medals", 8],
		["coleman", "a Coleman Medal", "%s Coleman Medals", 7], ["golden_fist", "a Golden Fist", "%s Golden Fists", 5],
		["bf", "a best and fairest", "%s best and fairests", 4]]
## A man drafted this many seasons or fewer before an era ends is still told as the kid they drafted.
const STILL_THE_KID := 8


# ---------------------------------------------------------------------------
# The season's end
# ---------------------------------------------------------------------------
## The season just closed goes in the book, and every club's eras move on it. Called once the season
## is on the honour roll.
static func season_end(gs) -> void:
	_ready_book(gs)
	if gs.honour_roll.is_empty():
		return
	var entry: Dictionary = gs.honour_roll[-1]
	var year := int(entry.get("year", 0))
	_mark_sackings(gs, year - 1)
	gs.club_eras["years"][str(year)] = _season(gs, entry, func(code: String) -> Array: return _coach_now(gs, code),
			gs.season_awards.get("best_and_fairest", {}))
	_move_on(gs, year, true)


## A save from before the book: the seasons on its honour roll, read as they were, with no news of it.
## A coach is known from his own record; a rival's best and fairest was never kept.
static func backfill(gs) -> void:
	gs.club_eras = {}
	_ready_book(gs)
	for entry in gs.honour_roll:
		if not (entry is Dictionary):
			continue
		var year := int(entry.get("year", 0))
		var mine := str(entry.get("my_club", ""))
		gs.club_eras["years"][str(year)] = _season(gs, entry, func(code: String) -> Array:
			return _you(gs) if code == mine else _coach_then(gs, code, year), {mine: entry.get("my_bf", [])} if mine != "" else {})
		_mark_sackings(gs, year)
		_move_on(gs, year, false)


## The book with both its parts.
static func _ready_book(gs) -> void:
	for part in ["years", "eras"]:
		if not (gs.club_eras.get(part) is Dictionary):
			gs.club_eras[part] = {}


## One season of every club from its honour roll entry. `coach` gives a club's coach as [id, name], `best`
## its best and fairest rows by club. An old entry without the ladder has only the clubs it names.
static func _season(gs, entry: Dictionary, coach: Callable, best: Dictionary) -> Dictionary:
	var order: Array = entry.get("ladder_order", [])
	var finalists: Array = entry.get("finalists", [])
	var flag := str(entry.get("premier", ""))
	var lost := str(entry.get("runner_up", ""))
	var mine := str(entry.get("my_club", ""))
	var codes := order.duplicate()
	for code in [flag, lost, mine]:
		if code != "" and not codes.has(code):
			codes.append(code)
	var out := {}
	for c in codes:
		var code := str(c)
		var row := {"pos": order.find(c) + 1, "of": order.size(), "end": "", "cid": "", "coach": ""}
		if order.is_empty() and code == mine:
			row["pos"] = int(entry.get("my_position", 0))
		if code == flag or code == lost:
			row["end"] = "flag" if code == flag else "gf"
			row["opp"] = lost if code == flag else flag
		elif finalists.has(c) or (code == mine and str(entry.get("my_finals", "")) != ""):
			row["end"] = "finals"
		var who: Array = coach.call(code)
		row["cid"] = who[0]
		row["coach"] = who[1]
		var bf: Array = best.get(code, [])
		if not bf.is_empty():
			row["bf"] = {"id": str(bf[0].get("id", "")), "name": gs.season_player_name(str(bf[0].get("id", "")))}
		out[code] = row
	return out


## You, as [id, name].
static func _you(gs) -> Array:
	return ["you", str(gs.coach_name)]


## A club's senior coach now, as [id, name].
static func _coach_now(gs, code: String) -> Array:
	if code == str(gs.my_club):
		return _you(gs)
	var cid := str(Coaches.staff(gs.coaches, code).get("SC", ""))
	return [cid, GameDB.player_display_name(gs.coaches[cid])] if gs.coaches.has(cid) else ["", ""]


## The club's senior coach in `year` from the coaches' own records, as [id, name].
static func _coach_then(gs, code: String, year: int) -> Array:
	for book in [gs.coaches, gs.coach_archive]:
		for cid in book:
			for s in book[cid].get("stints", []):
				if str(s[0]) == code and str(s[1]) == "SC" and int(s[2]) <= year and (int(s[3]) == 0 or int(s[3]) >= year):
					return [str(cid), GameDB.player_display_name(book[cid])]
	return ["", ""]


## Marks the coaches of `year` who were sacked after it: by then the off-season has settled them.
static func _mark_sackings(gs, year: int) -> void:
	var rows: Dictionary = gs.club_eras["years"].get(str(year), {})
	var yours: Array = ClubMoves.record(gs)["clubs"] if not rows.is_empty() else []
	for code in rows:
		var row: Dictionary = rows[code]
		if str(row["cid"]) == "you":
			if yours.any(func(h): return str(h["code"]) == code and int(h["to"]) == year and str(h["why"]) == "sacked"):
				row["sacked"] = true
		elif int((gs.coaches.get(row["cid"], {}).get("sacked_by", {}) as Dictionary).get(code, 0)) == year:
			row["sacked"] = true


## You are another coach from now on (Heirs): what the old one did goes under his own `name`, as `was`, and
## what the new one did as the senior coach `cid` is yours. The written lines say so too.
static func new_you(gs, was: String, name: String, cid: String) -> void:
	_ready_book(gs)
	_mark_sackings(gs, int(gs.season_year))
	var his := ""
	for y in gs.club_eras["years"]:
		for row in (gs.club_eras["years"][y] as Dictionary).values():
			if str(row["cid"]) == "you":
				row["cid"] = was
				row["coach"] = name
			elif cid != "" and str(row["cid"]) == cid:
				row["cid"] = "you"
				his = str(row["coach"])
	var you := RegEx.create_from_string("\\b[Yy]ou\\b")
	for code in gs.club_eras["eras"]:
		for era in gs.club_eras["eras"][code]:
			for i in (era["lines"] as Array).size():
				var line := you.sub(str(era["lines"][i]), name, true)
				line = line.left(1).to_upper() + line.substr(1)
				if his != "":
					line = ("You" + line.trim_prefix(his) if line.begins_with(his + " ") else line).replace(his, "you")
				era["lines"][i] = line


# ---------------------------------------------------------------------------
# The rules
# ---------------------------------------------------------------------------
## Every club's eras after season `year`: one that goes on is written up or ends, and a club without one
## may start one.
static func _move_on(gs, year: int, tell: bool) -> void:
	var eras: Dictionary = gs.club_eras["eras"]
	for code in gs.club_eras["years"][str(year)]:
		var rows := seasons(gs.club_eras, code)
		if not eras.has(code):
			eras[code] = []
		var mine: Array = eras[code]
		if not mine.is_empty() and int(mine[-1]["over"]) == 0:
			_go_on(gs, code, mine[-1], rows, tell)
		var after := int(mine[-1]["to"]) if not mine.is_empty() else 0
		if mine.is_empty() or int(mine[-1]["over"]) > 0:
			var found := begins(rows.filter(func(r): return int(r["year"]) > after))
			if not found.is_empty():
				found.merge({"name": "", "named": year, "over": 0, "how": "", "lines": []})
				mine.append(found)
				_name(gs, code, found, rows)
				_write(gs, code, found, rows)
				if tell:
					_tell(gs, code, "Fans are calling these %s at %s" % [DraftClasses.in_a_sentence(str(found["name"])), said(code)],
							_first_told(found), 72)
		if mine.is_empty():
			eras.erase(code)


## A club's seasons in the book, oldest first, each with its "year".
static func seasons(book: Dictionary, code: String) -> Array:
	var years: Array = (book.get("years", {}) as Dictionary).keys().map(func(y): return int(str(y)))
	years.sort()
	var out := []
	for y in years:
		var row: Dictionary = book["years"][str(y)].get(code, {})
		if not row.is_empty():
			var r := row.duplicate()
			r["year"] = y
			out.append(r)
	return out


static func is_top(r: Dictionary) -> bool:
	return is_gf(r) or (int(r["pos"]) >= 1 and int(r["pos"]) <= TOP)


static func is_gf(r: Dictionary) -> bool:
	return ["flag", "gf"].has(str(r["end"]))


static func is_low(r: Dictionary) -> bool:
	return int(r["of"]) > 0 and int(r["pos"]) > int(r["of"]) - LOW and str(r["end"]) == ""


## The place is on record: an old save's early seasons may not have it.
static func _known(r: Dictionary) -> bool:
	return int(r["pos"]) > 0 or is_gf(r)


## The era the last of `rows` starts, {"kind", "from", "to"}, or {}. `rows` are the club's seasons since its last era.
static func begins(rows: Array) -> Dictionary:
	if rows.is_empty():
		return {}
	var last: Dictionary = rows[-1]
	var year := int(last["year"])
	var five := rows.filter(func(r): return int(r["year"]) > year - WINDOW)
	var tops := five.filter(is_top)
	var flags := five.filter(func(r): return str(r["end"]) == "flag").size()
	if is_top(last):
		var kind := ""
		if flags >= FLAGS or (flags > 0 and tops.size() >= TOPS):
			kind = "great"
		elif flags == 0 and str(last["end"]) == "gf" and five.filter(is_gf).size() >= LOST:
			kind = "near"
		return {"kind": kind, "from": int(tops[0]["year"]), "to": year} if kind != "" else {}
	var lows := rows.filter(func(r): return int(r["year"]) > year - LOW_WINDOW and is_low(r))
	if is_low(last) and lows.size() >= LOWS:
		return {"kind": "terrible", "from": int(lows[0]["year"]), "to": year}
	return {}


## Whether an era is over after the last of `rows`: {"to", "how"} (faded, no_gf, finals, clear or flag), or {} when it goes on.
static func ends(era: Dictionary, rows: Array) -> Dictionary:
	var kind := str(era["kind"])
	var last: Dictionary = rows[-1]
	var year := int(last["year"])
	var belongs := is_low if kind == "terrible" else is_top
	var its := rows.filter(func(r): return int(r["year"]) >= int(era["from"]))
	var to := int(era["to"])
	for r in its:
		if belongs.call(r) and not (kind == "near" and str(r["end"]) == "flag"):
			to = maxi(to, int(r["year"]))
	if kind == "terrible" and str(last["end"]) != "":
		return {"to": to, "how": "flag" if str(last["end"]) == "flag" else "finals"}
	if kind == "near" and str(last["end"]) == "flag":
		return {"to": to, "how": "flag"}
	if kind != "terrible":
		var gfs := its.filter(is_gf)
		if not gfs.is_empty() and year - int(gfs[-1]["year"]) >= NO_GF:
			return {"to": int(gfs[-1]["year"]), "how": "no_gf"}
	var since := rows.slice(-FADED)
	if since.size() == FADED and since.all(func(r): return int(r["year"]) > int(era["from"]) and _known(r) and not belongs.call(r)):
		return {"to": to, "how": "clear" if kind == "terrible" else "faded"}
	return {}


## One more season of an era that goes on: a stronger name when it has earned one, its lines, or its end.
static func _go_on(gs, code: String, era: Dictionary, rows: Array, tell: bool) -> void:
	var over := ends(era, rows)
	if over.is_empty():
		var last: Dictionary = rows[-1]
		if is_low(last) if str(era["kind"]) == "terrible" else is_top(last):
			era["to"] = int(last["year"])
		var was := str(era["name"])
		_name(gs, code, era, rows)
		_write(gs, code, era, rows)
		if tell and was != str(era["name"]):
			_tell(gs, code, "%s at %s are now called %s" % [was, said(code), DraftClasses.in_a_sentence(str(era["name"]))],
					_first_told(era), 60)
		return
	era.merge({"to": over["to"], "how": over["how"], "over": int(rows[-1]["year"])}, true)
	_write(gs, code, era, rows)
	if tell:
		_tell(gs, code, "%s are over at %s" % [era["name"], said(code)], str(era["lines"][-1]), 66)


## What the news says under an era's new name: its first line, and the line about the player it is named after.
static func _first_told(era: Dictionary) -> String:
	var who := str(era["name"]).trim_prefix("The ").trim_suffix(" years")
	for i in range(1, era["lines"].size()):
		var line := str(era["lines"][i])
		if era.has("who") and line.contains(who) and line.contains(" won "):
			return "%s %s" % [era["lines"][0], line]
	return str(era["lines"][0])


static func _tell(gs, code: String, headline: String, under: String, news_weight: int) -> void:
	gs.add_news("club_era", "%s. %s" % [headline, under], "",
			{"headline": headline, "standfirst": under, "weight": news_weight, "club": code})


# ---------------------------------------------------------------------------
# Its name
# ---------------------------------------------------------------------------
## Gives an era its name, or a stronger one than it has (names_for has the strongest first): it never
## goes back to a weaker one, and no two eras of a club share a name.
static func _name(gs, code: String, era: Dictionary, rows: Array) -> void:
	var used := {}
	for e in gs.club_eras["eras"][code]:
		if e != era:
			used[str(e["name"])] = true
	var men := honours(gs, code, era, rows)
	var could := names_for(era, _its(era, rows), men)
	for n in could:
		if str(n) == str(era["name"]):
			return
		if not used.has(n) and (str(era["name"]) == "" or STRONGER.has(n)):
			era["name"] = n
			era.erase("who")
			if n == _his(men):
				era["who"] = str(men[0]["id"])
			return
	if str(era["name"]) == "":
		for word in ["second", "third", "fourth", "fifth", "sixth"]:
			var n := "The %s %s" % [word, str(could[-1]).trim_prefix("The ")]
			if not used.has(n):
				era["name"] = n
				return
		era["name"] = "The %d to %d years" % [int(era["from"]), int(era["to"])]


## The names an era may still take after it has one: what it is best known for only happened later.
const STRONGER := ["The six-in-a-row years", "The five-in-a-row years", "The four-in-a-row years", "The three-peat years", "The wooden spoon years", "The heartbreak years"]


## Every name true of the era, the strongest first. `its` are its seasons, `men` as honours() has them.
static func names_for(era: Dictionary, its: Array, men: Array) -> Array:
	var kind := str(era["kind"])
	if kind == "terrible":
		var out := []
		if its.filter(_was_last).size() >= 2:
			out.append("The wooden spoon years")
		return out + ["The dark years", "The lean years", "The hard years"]
	if kind == "near":
		var out := []
		if its.filter(func(r): return str(r["end"]) == "gf").size() >= 3:
			out.append("The heartbreak years")
		return out + ["The nearly years", "The so-close years"]
	var names := []
	var running := longest_run(its)
	for n in range(mini(running, 6), 3, -1):
		names.append("The %s-in-a-row years" % DraftClasses.count_word(n))
	if running >= 3:
		names.append("The three-peat years")
	if _his(men) != "":
		names.append(_his(men))
	var boss := coaches_of(its)
	if boss.size() == 1 and str(boss[0]["name"]) != "":
		names.append("The %s years" % DraftClasses.surname(str(boss[0]["name"])))
	if running == 2:
		names.append("The back-to-back years")
	names.append("The glory years")
	return names


## The name a great era takes from the man who won the most in it, "" when nobody won enough.
static func _his(men: Array) -> String:
	return "The %s years" % DraftClasses.surname(str(men[0]["name"])) if not men.is_empty() and int(men[0]["league"]) >= HIS_MEDALS else ""


## The most flags won in seasons running.
static func longest_run(its: Array) -> int:
	var best := 0
	var run := 0
	for r in its:
		run = run + 1 if str(r["end"]) == "flag" else 0
		best = maxi(best, run)
	return best


static func _was_last(r: Dictionary) -> bool:
	return int(r["of"]) > 0 and int(r["pos"]) == int(r["of"])


## The seasons that belong to an era.
static func _its(era: Dictionary, rows: Array) -> Array:
	return rows.filter(func(r): return int(r["year"]) >= int(era["from"]) and int(r["year"]) <= int(era["to"]))


# ---------------------------------------------------------------------------
# Who made it
# ---------------------------------------------------------------------------
## Its coaches in order: [{"cid", "name", "from", "to", "sacked": bool}]. [] when a season's coach is not on record.
static func coaches_of(its: Array) -> Array:
	var out := []
	for r in its:
		if str(r["cid"]) == "":
			return []
		if out.is_empty() or str(out[-1]["cid"]) != str(r["cid"]):
			out.append({"cid": str(r["cid"]), "name": str(r["coach"]), "from": int(r["year"]), "to": 0, "sacked": false})
		out[-1]["to"] = int(r["year"])
		out[-1]["sacked"] = bool(r.get("sacked", false))
	return out


## The men who won something for the club in its seasons, the most first: [{"id", "name", "league" (league
## medals), "weight", and a count under each HONOURS key}].
static func honours(gs, code: String, era: Dictionary, rows: Array) -> Array:
	var by := {}
	var add := func(id: String, called: String, key: String, worth: int) -> void:
		if id == "":
			return
		if not by.has(id):
			by[id] = {"id": id, "name": called, "league": 0, "weight": 0}
		by[id][key] = int(by[id].get(key, 0)) + 1
		by[id]["weight"] += worth
		by[id]["league"] += 0 if key == "bf" else 1
	for r in _its(era, rows):
		if r.has("bf"):
			add.call(str(r["bf"]["id"]), str(r["bf"]["name"]), "bf", 4)
	for e in gs.honour_roll:
		if int(e.get("year", 0)) < int(era["from"]) or int(e.get("year", 0)) > int(era["to"]):
			continue
		for h in HONOURS:
			for m in e.get(h[0], []):
				if m is Dictionary and str(m.get("club", "")) == code:
					add.call(str(m.get("id", "")), gs.season_player_name(str(m.get("id", ""))), h[0], int(h[3]))
	var out := by.values().filter(func(m): return str(m["name"]) != "")
	out.sort_custom(func(a, b): return int(a["weight"]) > int(b["weight"]) if int(a["weight"]) != int(b["weight"]) else str(a["id"]) < str(b["id"]))
	return out


## "won a Brownlow Medal and two best and fairests": the two biggest things he won.
static func won(m: Dictionary) -> String:
	var bits := []
	for h in HONOURS:
		var n := int(m.get(h[0], 0))
		if n > 0:
			bits.append(str(h[1]) if n == 1 else str(h[2]) % DraftClasses.count_word(n))
	return "won " + " and ".join(PackedStringArray(bits.slice(0, 2)))


# ---------------------------------------------------------------------------
# Its story
# ---------------------------------------------------------------------------
## Writes the era's lines from its seasons as they stand.
static func _write(gs, code: String, era: Dictionary, rows: Array) -> void:
	var its := _its(era, rows)
	var men := honours(gs, code, era, rows)
	var lines := []
	match str(era["kind"]):
		"great":
			lines = _great(gs, code, its) + _men(gs, code, era, men)
		"near":
			lines = _near(code, its) + _men(gs, code, era, men)
		"terrible":
			lines = _terrible(code, its)
			var loyal := men.filter(func(m): return int(m.get("bf", 0)) >= 2 or int(m["league"]) > 0)
			lines.append(_stayed(gs, code, era, loyal[0] if not loyal.is_empty() else {}))
	if int(era["over"]) > 0:
		lines.append(_end(code, era, rows))
	era["lines"] = lines.filter(func(l): return str(l) != "")


## The flags, who coached them and how many men won more than one.
static func _great(gs, code: String, its: Array) -> Array:
	var years := its.filter(func(r): return str(r["end"]) == "flag").map(func(r): return int(r["year"]))
	var boss := coaches_of(its)
	var one := _who(boss[0], true) if boss.size() == 1 and _who(boss[0], true) != "" else ""
	var lead := "%s coached %s to" % [one, said(code)] if one != "" else "%s won" % said(code, true)
	var out := []
	if years.size() >= 2:
		var span := "a row" if longest_run(its) == years.size() \
				else "%s seasons" % DraftClasses.count_word(int(its[-1]["year"]) - int(its[0]["year"]) + 1)
		out.append("%s %s flags in %s, in %s." % [lead, DraftClasses.count_word(years.size()), span, DraftClasses._and(years)])
	else:
		out.append("%s the %d flag." % [lead, years[0]])
		out.append(_tops(code, its))
	var lost := its.filter(func(r): return str(r["end"]) == "gf")
	if not lost.is_empty():
		out.append("%s also lost %s." % [said(code, true), _losses(lost)])
	if one == "":
		out.append(_coaches(code, boss))
	if years.size() >= 2:
		var sides := {}
		for e in gs.honour_roll:
			if years.has(int(e.get("year", 0))):
				for id in e.get("premier_side", []):
					sides[str(id)] = int(sides.get(str(id), 0)) + 1
		var n := sides.values().filter(func(k): return int(k) == years.size()).size()
		if n > 1:
			out.append("%s men played in %s of those Grand Finals." % [DraftClasses.count_word(n).capitalize() if n <= 20 else str(n),
					"both" if years.size() == 2 else "all %s" % DraftClasses.count_word(years.size())])
	return out


## "Fremantle finished in the top four in four of the five seasons from 2031 to 2035."
static func _tops(code: String, its: Array) -> String:
	return "%s finished in the top four %s." % [said(code, true), _share(its.filter(is_top).size(), its)]


## How many of its seasons: "in three of the four seasons from 2027 to 2030".
static func _share(n: int, its: Array) -> String:
	var from := int(its[0]["year"])
	var to := int(its[-1]["year"])
	if n == its.size() and n == 2:
		return "in both %d and %d" % [from, to]
	if n == its.size():
		return "in every season from %d to %d" % [from, to]
	return "in %s of the %s seasons from %d to %d" % [DraftClasses.count_word(n), DraftClasses.count_word(its.size()), from, to]


## The Grand Finals lost, and who coached in them.
static func _near(code: String, its: Array) -> Array:
	var lost := its.filter(func(r): return str(r["end"]) == "gf")
	var out := ["%s lost %s." % [said(code, true), _losses(lost)],
			_tops(code, its).trim_suffix(".") + ", and never won the flag."]
	var boss := coaches_of(its)
	if boss.size() == 1 and _who(boss[0], true) != "":
		out.append("%s coached %s in %s of those Grand Finals." % [_who(boss[0], true), said(code), "both" if lost.size() == 2 else "all"])
	else:
		out.append(_coaches(code, boss))
	return out


## "the 2035 Grand Final to Geelong and the 2037 Grand Final to Brisbane", "the 2035 and 2037 Grand Finals to Geelong".
static func _losses(lost: Array) -> String:
	if lost.size() > 1 and lost.all(func(r): return str(r["opp"]) == str(lost[0]["opp"])):
		return "the %s Grand Finals to %s" % [DraftClasses._and(lost.map(func(r): return int(r["year"]))), said(str(lost[0]["opp"]))]
	return DraftClasses._and(lost.map(func(r): return "the %d Grand Final to %s" % [int(r["year"]), said(str(r["opp"]))]))


## Where the club finished, and what became of its coaches.
static func _terrible(code: String, its: Array) -> Array:
	var spoons := its.filter(_was_last).map(func(r): return int(r["year"]))
	var lows := its.filter(is_low).size()
	var out := []
	var club := said(code, true)
	var down := "%s finished in the bottom four %s" % [club, _share(lows, its)]
	if spoons.size() == 2:
		out.append("%s finished last in %d and last again in %d." % [club, spoons[0], spoons[1]])
	elif spoons.size() > 2:
		out.append("%s finished last %s times, in %s." % [club, DraftClasses.count_word(spoons.size()), DraftClasses._and(spoons)])
	if spoons.size() < its.size():
		out.append(down + (", and finished last in %d." % spoons[0] if spoons.size() == 1 else "."))
	var boss := coaches_of(its)
	var gone := boss.filter(func(c): return bool(c["sacked"]))
	if gone.is_empty():
		if boss.size() == 1 and _who(boss[0], true) != "":
			out.append("%s coached %s in all %s of those seasons." % [_who(boss[0], true), said(code), DraftClasses.count_word(its.size())])
		else:
			out.append(_coaches(code, boss))
	elif gone.size() == 1:
		if _who(gone[0]) != "":
			out.append("%s sacked %s after the %d season." % [club, _who(gone[0]), int(gone[0]["to"])])
	else:
		out.append("%s sacked %s coaches in those years: %s." % [club, DraftClasses.count_word(gone.size()),
				DraftClasses._and(gone.map(func(c): return _who(c)))])
	return out


## The coaches when there was more than one.
static func _coaches(code: String, boss: Array) -> String:
	if boss.size() < 2 or boss.any(func(c): return _who(c) == ""):
		return ""
	if boss.size() == 2:
		return "%s coached %s until %d, and %s took over in %d." % [_who(boss[0], true), said(code), int(boss[0]["to"]),
				_who(boss[1]), int(boss[1]["from"])]
	return "%s had %s coaches in those years: %s." % [said(code, true), DraftClasses.count_word(boss.size()),
			DraftClasses._and(boss.map(func(c): return _who(c)))]


static func _who(c: Dictionary, first := false) -> String:
	if str(c["cid"]) == "you":
		return "You" if first else "you"
	return str(c["name"])


## The two men who won the most, a line to each: the one it is named after first, the other only with a league medal.
static func _men(gs, code: String, era: Dictionary, men: Array) -> Array:
	var first := men.filter(func(m): return str(m["id"]) == str(era.get("who", "")))
	var told := (first + men.filter(func(m): return not first.has(m) and int(m["league"]) > 0)).slice(0, 2)
	if told.is_empty():
		told = men.slice(0, 1)
	return told.map(func(m): return _man(gs, code, era, m))


## A man and what he won: "Samuel Moore, the kid Fremantle drafted at pick 2 in 2027, won two Brownlow Medals in those years."
static func _man(gs, code: String, era: Dictionary, m: Dictionary) -> String:
	if m.is_empty():
		return ""
	var from := ""
	for y in gs.draft_classes:
		for d in gs.draft_classes[y].get("men", []):
			if str(d["id"]) == str(m["id"]) and str(d["club"]) == code and int(era["to"]) - int(str(y)) <= STILL_THE_KID:
				from = ", the kid %s drafted at pick %d in %s," % [said(code), int(d["pick"]), y]
	return "%s%s %s in those years." % [m["name"], from, won(m)]


## The best of them through the bad years: "Ned Farrant stayed at Carlton through all of it and won four best and fairests."
static func _stayed(gs, code: String, era: Dictionary, m: Dictionary) -> String:
	if m.is_empty():
		return ""
	var p: Dictionary = gs._any_player(str(m["id"]))
	for s in Career.of(p).get("stints", []) if not p.is_empty() else []:
		if str(s[0]) == code and int(s[1]) <= int(era["from"]) and int(s[2]) >= int(era["to"]):
			return "%s stayed at %s through all of it and %s." % [m["name"], said(code), won(m)]
	return _man(gs, code, era, m)


## How it ended: "Fremantle finished 9th in 2036 and 12th in 2037, and the Prentice years were over."
static func _end(code: String, era: Dictionary, rows: Array) -> String:
	var club := said(code, true)
	var last: Dictionary = rows.filter(func(r): return int(r["year"]) == int(era["over"]))[0]
	var before: Array = rows.filter(func(r): return int(r["year"]) < int(era["over"]))
	var what := ""
	match str(era["how"]):
		"flag":
			what = "%s beat %s in the %d Grand Final" % [club, said(str(last["opp"])), int(last["year"])]
		"finals":
			what = "%s made the %s in %d" % [club, "Grand Final" if is_gf(last) else "finals", int(last["year"])]
		"no_gf":
			what = "%s went %s seasons without making another Grand Final" % [club, DraftClasses.count_word(NO_GF)]
		_:
			var was := Almanac.ordinal(int(before[-1]["pos"]))
			var now := Almanac.ordinal(int(last["pos"]))
			what = "%s finished %s in both %d and %d" % [club, now, int(before[-1]["year"]), int(last["year"])] if was == now \
					else "%s finished %s in %d and %s in %d" % [club, was, int(before[-1]["year"]), now, int(last["year"])]
	return "%s, and %s were over." % [what, DraftClasses.in_a_sentence(str(era["name"]))]


## A club's name as a sentence says it.
static func said(code: String, first := false) -> String:
	return (("The " if first else "the ") if code == "WBD" else "") + GameDB.club_name(code)


# ---------------------------------------------------------------------------
# For the pages
# ---------------------------------------------------------------------------
## A club's eras, newest first.
static func of(gs, code: String) -> Array:
	var out: Array = (gs.club_eras.get("eras", {}) as Dictionary).get(code, []).duplicate()
	out.reverse()
	return out


## "2031 to 2035", "Since 2031" while it goes on.
static func when(era: Dictionary) -> String:
	if int(era["over"]) == 0:
		return "Since %d" % int(era["from"])
	return "%d to %d" % [int(era["from"]), int(era["to"])]
