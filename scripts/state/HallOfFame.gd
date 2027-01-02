class_name HallOfFame
extends RefCounted
## The Australian Football Hall of Fame (director 2027-01-01, on the draft put to him: "Build it, three
## years"). One night a year, in June: at most PLAYERS players and COACHES coach go in, from any club and by
## the same rules at every club. A player waits WAIT full seasons after his last one; a coach can go in once
## he has finished coaching. With more good enough than places, the best of the rest misses out and the
## papers say so.
##
##   who is good enough   players on their medals, flags, games and goals (score), coaches on their flags and
##                        Grand Finals (coach_score), all from what the save kept: the career's own honour
##                        roll, and for a real man what he won before it (PastHonours, data/coach_flags.csv).
##                        MARK was set on made-up careers to 2040 and on the real AFL from 1996 to 2025:
##                        two go in most years in the game, about one a year on the real medals, and a man left
##                        out waits a few years at most
##   your night           when one of them is a man you coached, or the coach you took over from (Heirs), the
##                        Hub opens the night itself (HallNight.gd). The one who rates you highest asks you to
##                        give a speech about him, and you choose what to talk about; a man who never forgave
##                        you says so in his own
##   every other year     a news story
##
## Never just "Hall of Fame" on screen: that is a tier of a player's DNA.
##
## The book (GameState.hall), all of it saved:
##   {"waiting": [row], "in": [row], "captains": {"2031": id of the premiers' captain},
##    "thoughts": {id: what a player who is or was yours thought of you when he last played for you}, "held": the last
##    season a night was held in, "night": {"year", "in": [ids], "missed": id or "", "state" ("none", "due",
##    "opened" or "done"), "asks": id or "", "options": [option], "said": the option taken, -1}}
##   row  {"id", "name", "coach": is one, "year" (his last season), "club" (the club he did most at), "spells"
##         [[club, from, to, games, goals]], "games", "goals", "flags": [[year, club]], "as_captain": [years],
##         "brownlow", "norm_smith", "coleman", "golden_fist": [years], "aa", "bf" (counts), "lost" (Grand
##         Finals lost as a coach), "draft" {"club", "year", "pick"}, "score", "missed": [years], "inducted",
##         "thought" (what he thought of you out of 100 when he last played for you, if he did)}

const CALLED := "Australian Football Hall of Fame"
const NEWS_KIND := "hall_of_fame"
## The round the night is held before: the AFL's first week of June.
const ROUND := 13
const WAIT := 3
const PLAYERS := 2
const COACHES := 1
## What a player must be worth (score), and what each thing he did is worth.
const MARK := 14.0
const WORTH := {"brownlow": 4.0, "norm_smith": 2.0, "coleman": 2.0, "golden_fist": 1.0, "aa": 1.5, "bf": 1.0, "flags": 0.75}
const GAMES := [200, 50.0]
const GOALS := [300, 125.0]
## Each year a man has missed out counts for him by this much, so nobody waits for ever.
const WAITED := 1.0
## What a coach must be worth: two flags, or one and three Grand Finals lost.
const COACH_MARK := 6
const COACH_FLAG := 3
## His opinion of you (out of 100) from which he thanks you, or asks you to speak, and at which he doesn't.
const RATES_YOU := 60
const HOLDS_IT := 40
## The seasons you coached him before he asks you to speak. A man who knew you less only thanks you.
const KNOWS_YOU := 3
## What a speech does (the agent's numbers): his old teammates on your list, your Respect, the young players.
const MATES := "hall_mates"
const MATES_HARD := "hall_mates_hard"
const KIDS := "hall_kids"
const HONEST := 2
const KID_AGE := 22
## The coaches of real flags before the career, by name.
const COACH_FLAGS := "res://data/coach_flags.csv"

static var _real_flags: Dictionary = {}


# ---------------------------------------------------------------------------
# The book
# ---------------------------------------------------------------------------

static func book(gs) -> Dictionary:
	var b: Dictionary = gs.hall
	for k in ["waiting", "in"]:
		if not (b.get(k) is Array):
			b[k] = []
	for k in ["captains", "thoughts", "night"]:
		if not (b.get(k) is Dictionary):
			b[k] = {}
	return b


## Everyone in it, the newest first.
static func members(gs) -> Array:
	var out: Array = (book(gs)["in"] as Array).duplicate()
	out.reverse()
	return out


static func member(gs, id: String) -> Dictionary:
	for k in ["in", "waiting"]:
		for r in book(gs)[k]:
			if str(r["id"]) == id:
				return r
	return {}


## A playing career is over (GameState._career_over): a man good enough goes in the book, on the last day
## his record is in hand.
static func leave(gs, p: Dictionary) -> void:
	var id := str(p.get("id", ""))
	if id == "" or not member(gs, id).is_empty():
		return
	var thoughts: Dictionary = book(gs)["thoughts"]
	var row := row_of(gs, p)
	var thought := _opinion(gs, id) if str(gs.my_club) != "" and str(p.get("club", "")) == str(gs.my_club) else int(thoughts.get(id, -1))
	if thought >= 0:
		row["thought"] = thought
	thoughts.erase(id)
	if float(row["score"]) >= MARK:
		book(gs)["waiting"].append(row)


## What each of your players thinks of you as the season closes, once it has counted (GoodYears). The good years
## are wiped when he leaves the club, when you do and when he retires (Opinion.drop_other_clubs), so without this
## nobody would remember by his night, three years on, that he loved playing for you.
static func remember(gs) -> void:
	if gs.season == null or str(gs.my_club) == "" or gs.is_sacked():
		return
	for p in gs.season.lists.get(str(gs.my_club), []):
		book(gs)["thoughts"][str(p["id"])] = _opinion(gs, str(p["id"]))


## The season has closed, once it is on the honour roll: who captained the premiers, and a night nobody
## opened is over.
static func season_end(gs) -> void:
	var b := book(gs)
	if gs.honour_roll.is_empty():
		return
	var e: Dictionary = gs.honour_roll[-1]
	for s in (gs.captaincy.get(str(e.get("premier", "")), {}) as Dictionary).get("slots", []):
		if str(s.get("role", "")) == "captain" and (e.get("premier_side", []) as Array).has(str(s.get("id", ""))):
			b["captains"][str(int(e["year"]))] = str(s["id"])
	if str(b["night"].get("state", "")) in ["due", "opened"]:
		b["night"]["state"] = "done"


## A save from before it: the men who had already finished, from what it kept of them. Nothing is guessed: where
## the save kept no games for a real man, his games are the ones he had played when the career began, told as
## "more than". A rival's best and fairests are there only where the club's seasons have them (ClubEras).
static func backfill(gs) -> void:
	gs.hall = {}
	var b := book(gs)
	for id in gs.departed_names:
		var p := _gone(gs, str(id), gs.departed_names[id])
		if p.is_empty():
			continue
		var row := row_of(gs, p, int(p["year"]))
		if bool(p.get("part", false)):
			row["part"] = true
		if float(row["score"]) >= MARK:
			b["waiting"].append(row)


## A man who had gone, as far as the save knows him, in a player's own shape. {} when it knows no career of his.
static func _gone(gs, id: String, card: Dictionary) -> Dictionary:
	var end := int(card.get("year", 0))
	if end <= 0:
		return {}
	var p := card.duplicate()
	p["id"] = id
	var career := Career.fresh()
	if card.get("played") is Array:
		for c in card["played"]:
			career["games"] += int(c[1])
			career["goals"] += int(c[2])
			career["stints"].append([str(c[0]), end - maxi(0, ceili(int(c[1]) / 20.0) - 1), end, int(c[1]), int(c[2])])
	else:
		var then: Variant = GameDB.player_by_id(id)
		if then is Dictionary and not (then as Dictionary).is_empty():
			career = Career.of(then).duplicate(true)
			if not career["stints"].is_empty() and str(career["stints"][-1][0]) == str(card.get("club", "")):
				career["stints"][-1][2] = end
			p["part"] = true
	p["honours"] = {"bf": {}, "aa": 0}
	var bye := Departures.all(gs.career_facts, id)
	var nums: Array = bye[-1]["then"] if not bye.is_empty() else []
	if nums.size() == Departures.THEN.size():
		career["games"] = int(nums[1])
		career["goals"] = int(nums[2])
		p["honours"] = {"bf": {str(card.get("club", "")): int(nums[4])}, "aa": int(nums[3])}
		p.erase("part")
	else:
		for y in (gs.club_eras.get("years", {}) as Dictionary):
			for code in gs.club_eras["years"][y]:
				if str((gs.club_eras["years"][y][code].get("bf", {}) as Dictionary).get("id", "")) == id:
					p["honours"]["bf"][code] = int(p["honours"]["bf"].get(code, 0)) + 1
	p["career"] = career
	return p if int(career["games"]) > 0 else {}


# ---------------------------------------------------------------------------
# Who is good enough
# ---------------------------------------------------------------------------

## What a player did, as the book keeps it.
static func row_of(gs, p: Dictionary, last := 0) -> Dictionary:
	var id := str(p.get("id", ""))
	var career := Career.of(p)
	var past := PastHonours.of(p, gs.honour_roll)
	var h: Dictionary = p["honours"] if p.get("honours") is Dictionary else {}
	var spells: Array = (career.get("stints", []) as Array).filter(func(s): return int(s[3]) > 0).duplicate(true)
	var row := {"id": id, "name": GameDB.player_display_name(p), "coach": false, "year": last if last > 0 else int(gs.season_year),
			"spells": spells, "games": int(career.get("games", 0)), "goals": int(career.get("goals", 0)),
			"flags": (past["flags"] as Array).duplicate(true), "as_captain": [], "golden_fist": [],
			"brownlow": (past["brownlow"] as Array).duplicate(), "norm_smith": (past["norm_smith"] as Array).duplicate(),
			"coleman": (past["coleman"] as Array).duplicate(), "aa": (past["aa"] as Array).size() + int(h.get("aa", 0)),
			"bf": 0, "draft": {}, "missed": [], "inducted": 0}
	for c in past["bf"]:
		row["bf"] += (past["bf"][c] as Array).size()
	for n in (h.get("bf", {}) as Dictionary).values():
		row["bf"] += int(n)
	for e in gs.honour_roll:
		if not (e is Dictionary):
			continue
		var year := int(e.get("year", 0))
		for k in ["brownlow", "norm_smith", "coleman", "golden_fist"]:
			if (e.get(k, []) as Array).any(func(m): return m is Dictionary and str(m.get("id", "")) == id):
				(row[k] as Array).append(year)
		if (e.get("premier_side", []) as Array).has(id):
			(row["flags"] as Array).append([year, str(e["premier"])])
			if str(book(gs)["captains"].get(str(year), "")) == id:
				(row["as_captain"] as Array).append(year)
	if str(p.get("drafted_club", "")) != "" and int(p.get("drafted_pick", 0)) > 0:
		row["draft"] = {"club": str(p["drafted_club"]), "year": int(p.get("drafted_year", 0)), "pick": int(p["drafted_pick"])}
	row["club"] = _main_club(spells, str(p.get("club", "")))
	row["score"] = score(row)
	return row


## The club he played the most games for.
static func _main_club(spells: Array, or_else: String) -> String:
	var by := {}
	for s in spells:
		by[str(s[0])] = int(by.get(str(s[0]), 0)) + int(s[3])
	var best := or_else
	for c in by:
		if int(by[c]) > int(by.get(best, 0)):
			best = c
	return best


## What a player's career is worth, against MARK.
static func score(row: Dictionary) -> float:
	var s := maxf(0.0, float(int(row["games"]) - int(GAMES[0])) / float(GAMES[1])) \
			+ maxf(0.0, float(int(row["goals"]) - int(GOALS[0])) / float(GOALS[1]))
	for k in WORTH:
		s += float(WORTH[k]) * float((row[k] as Array).size() if row[k] is Array else int(row[k]))
	return s


## The coaches who have finished, aren't in yet and are good enough, as rows.
static func finished_coaches(gs) -> Array:
	var by := {}
	for y in (gs.club_eras.get("years", {}) as Dictionary):
		for code in gs.club_eras["years"][y]:
			var r: Dictionary = gs.club_eras["years"][y][code]
			var cid := str(r.get("cid", ""))
			if cid in ["", "you"]:
				continue
			if not by.has(cid):
				by[cid] = {"id": cid, "name": str(r["coach"]), "coach": true, "flags": [], "lost": 0, "years": []}
			by[cid]["years"].append([int(y), str(code)])
			if str(r["end"]) == "flag":
				by[cid]["flags"].append([int(y), str(code)])
			elif str(r["end"]) == "gf":
				by[cid]["lost"] += 1
	var out := []
	for cid in by:
		var row: Dictionary = by[cid]
		if not _finished(gs, cid) or not member(gs, cid).is_empty():
			continue
		for f in real_flags().get(str(row["name"]), []):
			if int(f[0]) < GameDB.START_YEAR and not (row["flags"] as Array).has(f):
				row["flags"].append(f)
		row["flags"].sort_custom(func(a, b): return int(a[0]) < int(b[0]))
		row["years"].sort_custom(func(a, b): return int(a[0]) < int(b[0]))
		row["year"] = int(row["years"][-1][0])
		row["score"] = float(coach_score(row))
		if row["score"] < COACH_MARK:
			continue
		row["spells"] = []
		for y in row["years"]:
			if row["spells"].is_empty() or str(row["spells"][-1][0]) != str(y[1]) or int(y[0]) > int(row["spells"][-1][2]) + 1:
				row["spells"].append([y[1], int(y[0]), int(y[0]), 0, 0])
			row["spells"][-1][2] = int(y[0])
		row["club"] = str(row["flags"][-1][1]) if not row["flags"].is_empty() else str(row["spells"][-1][0])
		row.erase("years")
		row.merge({"missed": [], "inducted": 0})
		out.append(row)
	out.sort_custom(func(a, b): return float(a["score"]) > float(b["score"]) if a["score"] != b["score"] else int(a["year"]) < int(b["year"]))
	return out


static func coach_score(row: Dictionary) -> int:
	return (row["flags"] as Array).size() * COACH_FLAG + int(row["lost"])


## Whether a coach has finished for good: out of the game's records, retired, or the one you took over from.
static func _finished(gs, cid: String) -> bool:
	return not gs.coaches.has(cid) or str(gs.coaches[cid].get("status", "")) == "retired"


## {coach: [[year, club]]}, the real flags on file.
static func real_flags() -> Dictionary:
	if _real_flags.is_empty():
		var f := FileAccess.open(COACH_FLAGS, FileAccess.READ)
		if f == null:
			push_warning("HallOfFame: no %s" % COACH_FLAGS)
			return {}
		f.get_csv_line()
		while not f.eof_reached():
			var c := f.get_csv_line()
			if c.size() >= 3:
				if not _real_flags.has(c[2]):
					_real_flags[c[2]] = []
				_real_flags[c[2]].append([int(c[0]), c[1]])
	return _real_flags


# ---------------------------------------------------------------------------
# The night
# ---------------------------------------------------------------------------

## Each week of the season (GameState._next_week_event): the year's night, in its week.
static func week(gs) -> void:
	if gs.season != null and not gs.preseason_active() and int(gs.season.round_index) >= ROUND - 1 \
			and not gs.season.is_regular_done() and int(book(gs).get("held", 0)) < int(gs.season_year):
		hold(gs)


## The night itself: who goes in, who misses out, the news, and yours when you coached one of them.
static func hold(gs) -> void:
	var b := book(gs)
	var year := int(gs.season_year)
	b["held"] = year
	b["night"] = {}
	var ready: Array = (b["waiting"] as Array).filter(func(r): return int(r["year"]) + WAIT < year)
	ready.sort_custom(_ahead)
	var new: Array = ready.slice(0, PLAYERS)
	for r in new:
		b["waiting"].erase(r)
	for r in ready.slice(PLAYERS):
		r["missed"].append(year)
	new = new + finished_coaches(gs).slice(0, COACHES)
	if new.is_empty():
		return
	for r in new:
		r["inducted"] = year
	b["in"].append_array(new)
	var left: Array = ready.slice(PLAYERS)
	var night := {"year": year, "in": new.map(func(r): return str(r["id"])), "missed": str(left[0]["id"]) if not left.is_empty() else "",
			"state": "none", "asks": "", "options": [], "said": -1}
	b["night"] = night
	_tell(gs, new, left[0] if not left.is_empty() else {})
	if str(gs.my_club) == "" or gs.is_sacked():
		return
	var yours: Array = new.filter(func(r): return is_yours(gs, r))
	if yours.is_empty():
		return
	night["state"] = "due"
	yours.sort_custom(func(a, c): return _close(gs, a) > _close(gs, c))
	yours = yours.filter(func(r): return _close(gs, r) >= RATES_YOU and (was_you(gs, r) or years_with_you(gs, r).size() >= KNOWS_YOU))
	if not yours.is_empty():
		night["asks"] = str(yours[0]["id"])
		night["options"] = options(gs, yours[0])


static func _ahead(a: Dictionary, b: Dictionary) -> bool:
	var of := func(r): return float(r["score"]) + WAITED * (r["missed"] as Array).size()
	return of.call(a) > of.call(b) if of.call(a) != of.call(b) else str(a["id"]) < str(b["id"])


## The seasons you coached him, oldest first: [[year, club]].
static func years_with_you(gs, row: Dictionary) -> Array:
	var out := []
	var since := Heirs.since(gs)
	for e in gs.honour_roll:
		var y := int(e.get("year", 0))
		for s in row["spells"]:
			if y >= since and str(e.get("my_club", "")) == str(s[0]) and y >= int(s[1]) and y <= int(s[2]):
				out.append([y, str(s[0])])
				break
	return out


## The coach you took over from (Heirs).
static func was_you(gs, row: Dictionary) -> bool:
	return bool(row["coach"]) and not Heirs.past(gs).is_empty() and str(row["id"]) == "was_you_%d" % (int(Heirs.line(gs)["n"]) - 1)


static func is_yours(gs, row: Dictionary) -> bool:
	return was_you(gs, row) or (not bool(row["coach"]) and not years_with_you(gs, row).is_empty())


## What he thinks of you, out of 100: what he thought when he last played for you, where the save kept it. The
## coach you took over from comes first of all.
static func _close(gs, row: Dictionary) -> int:
	return 101 if was_you(gs, row) else int(row.get("thought", _opinion(gs, str(row["id"]))))


static func _opinion(gs, id: String) -> int:
	return Opinion.opinion(Opinion.value(gs.relations, Opinion.player_key(id)))


# ---------------------------------------------------------------------------
# Your speech
# ---------------------------------------------------------------------------

## What you could talk about: {"kind", "words" (the button), "about" (the fact behind it, "" for none), "said"
## (what happened once you had)}. Only from what the save recorded, and always at least two.
static func options(gs, row: Dictionary) -> Array:
	var out := [_best(gs, row)]
	var hard := _hard(gs, row)
	if not hard.is_empty():
		out.append(hard)
	out.append(_start(gs, row))
	return out


## The best day the two of you had.
static func _best(gs, row: Dictionary) -> Dictionary:
	var who := last(row)
	var ours := years_with_you(gs, row)
	if was_you(gs, row):
		return {"kind": "best", "words": "Talk about the %s %s won as a coach" % ["flag" if row["flags"].size() == 1 else "flags", who],
				"about": coached(row), "said": "You talked about the %s %s won as a coach." % ["flag" if row["flags"].size() == 1 else "flags", who]}
	for f in row["flags"]:
		if ours.has(f):
			var y := int(f[0])
			var did := "%s won the Norm Smith Medal that day." % who if (row["norm_smith"] as Array).has(y) \
					else ("%s was the captain that day." % who if (row["as_captain"] as Array).has(y) else "You and %s won that flag together." % who)
			return {"kind": "best", "words": "Talk about the %d Grand Final" % y, "about": did,
					"said": "You talked about the day you and %s won the %d Grand Final." % [who, y]}
	for y in row["brownlow"]:
		if ours.any(func(o): return int(o[0]) == int(y)):
			return {"kind": "best", "words": "Talk about the night he won the Brownlow Medal", "about": "%s won the Brownlow Medal in %d, when you were his coach." % [who, int(y)],
					"said": "You talked about the night %s won the %d Brownlow Medal." % [who, int(y)]}
	var n := ours.size()
	return {"kind": "best", "words": "Talk about the years you coached him",
			"about": "You coached %s for %s." % [who, "one season" if n == 1 else "%s seasons" % DraftClasses.count_word(n)],
			"said": "You talked about the years you coached %s." % who}


## The worst thing you did to him that he still remembers, {} for nothing worth a speech.
static func _hard(gs, row: Dictionary) -> Dictionary:
	if bool(row["coach"]):
		return {}
	var m := worst(gs, row)
	if m.is_empty():
		return {}
	return {"kind": "hard", "words": "Talk about the hard times too", "about": "In %d %s." % [int(m["y"]), lower_you(str(m["why"]))],
			"said": "You admitted in front of everyone what you did to %s in %d." % [last(row), int(m["y"])]}


## The worst mark he holds against you: {"why" (in full, with his name), "y"}, {} for none.
static func worst(gs, row: Dictionary) -> Dictionary:
	var since := Heirs.since(gs)
	var best := {}
	for r in Opinion.reasons(gs.relations, Opinion.player_key(str(row["id"]))):
		var why := str(r.get("why", "")).strip_edges().trim_suffix(".")
		if int(r.get("d", 0)) <= -Farewell.MARK and int(r.get("y", 0)) >= since and plain(why) \
				and (best.is_empty() or int(r["d"]) < int(best["d"])):
			best = {"d": int(r["d"]), "y": int(r["y"]), "why": named(why, last(row))}
	return best


## Whether a logged reason reads as a sentence about you and him.
static func plain(why: String) -> bool:
	return why.begins_with("You ") and (why.contains(" him") or why.contains(" his")) and not why.contains(",") and not why.contains(" he ")


## The reason with his name for the first "him" or "his".
static func named(why: String, who: String) -> String:
	var re := RegEx.create_from_string("\\b(him|his)\\b")
	var m := re.search(why)
	return why if m == null else why.substr(0, m.get_start()) + (who if m.get_string() == "him" else CopyRules.possessive(who)) + why.substr(m.get_end())


static func lower_you(s: String) -> String:
	return "you" + s.substr(3) if s.begins_with("You") else s


## Where it began: the draft when you picked him, else what the kids can learn from him.
static func _start(gs, row: Dictionary) -> Dictionary:
	var who := last(row)
	var d: Dictionary = row.get("draft", {})
	if not d.is_empty() and gs.honour_roll.any(func(e): return int(e.get("year", 0)) in [int(d["year"]), int(d["year"]) + 1] and str(e.get("my_club", "")) == str(d["club"]) \
			and int(e["year"]) >= Heirs.since(gs)) and years_with_you(gs, row).any(func(y): return str(y[1]) == str(d["club"])):
		return {"kind": "start", "words": "Talk about him as a kid", "about": "%s drafted %s with pick %d in %d." % [ClubEras.said(str(d["club"]), true), who, int(d["pick"]), int(d["year"])],
				"said": "You talked about what %s was like as a kid, and the young players in the room loved it." % who}
	# Only the coach you took over from can be a coach here.
	var words := "Talk about how hard he worked"
	return {"kind": "start", "words": Coaches.said(words, Heirs.past(gs)[0]) if was_you(gs, row) else words, "about": "",
			"said": "You talked about how hard %s worked, and the young players in the room listened." % who}


## Who on your list it reaches: his old teammates for "best" and "hard", the young players for "start".
static func audience(gs, row: Dictionary, kind: String) -> Array:
	if kind == "start":
		return gs.my_list.filter(func(p): return float(p.get("age", 99)) < KID_AGE + 1.0)
	return gs.my_list.filter(func(p):
		for a in Career.of(p).get("stints", []):
			for s in row["spells"]:
				if str(a[0]) == str(s[0]) and int(a[1]) <= int(s[2]) and int(a[2]) >= int(s[1]):
					return true
		return false)


## What an answer does, for its card: {"gain": [[kind, words, when]], "cost": [...]}.
static func does(gs, row: Dictionary, kind: String) -> Dictionary:
	var n := audience(gs, row, kind).size()
	var who := last(row)
	var them := ("played under %s" if bool(row["coach"]) else "played with %s") % who
	var mark := {"best": MATES, "hard": MATES_HARD, "start": KIDS}[kind] as String
	var by := roundi(absf(float(Opinion.def(mark)["v"])))
	var fades := "The change fades over a few weeks."
	match kind:
		"hard":
			return {"gain": [["respect", "Your Respect goes up by %d" % HONEST, ""]], "cost": [] if n == 0 else [["opinion-",
					_moved(n, them, "down", by), fades]]}
		"start":
			return {"gain": [["opinion", _moved(n, "are %d or younger" % KID_AGE, "up", by), fades]], "cost": []}
	return {"gain": [["respect", "Your Respect goes up by 1", ""]] if n == 0 else [["opinion",
			_moved(n, them, "up", by), fades]], "cost": []}


## "3 of your players played with Hargrave, and their opinion of you goes up by 3".
static func _moved(n: int, them: String, how: String, by: int) -> String:
	return "%s %s, and %s opinion of you goes %s by %d" % ["One of your players" if n == 1 else "%d of your players" % n,
			them.replace("are ", "is ") if n == 1 else them, "his" if n == 1 else "their", how, by]


## You give the speech: option `i` of the night. Returns what happened, "" when there was nothing to answer.
static func speak(gs, i: int) -> String:
	var n: Dictionary = book(gs)["night"]
	if not str(n.get("state", "")) in ["due", "opened"] or int(n.get("said", 0)) != -1 or i < 0 or i >= (n["options"] as Array).size():
		return ""
	var row := member(gs, str(n["asks"]))
	var o: Dictionary = n["options"][i]
	var kind := str(o["kind"])
	n["said"] = i
	n["state"] = "done"
	var who := str(row["name"])
	var them := audience(gs, row, kind)
	var mark := {"best": MATES, "hard": MATES_HARD, "start": KIDS}[kind] as String
	var why := "You told everyone at the %s what you did to %s" % [CALLED, who] if kind == "hard" \
			else "You gave a good speech about %s at the %s" % [who, CALLED]
	for p in them:
		Opinion.add(gs.relations, Opinion.player_key(str(p["id"])), mark, int(gs.season_year), str(gs.last_label),
				str(gs.my_club), 1.0, "", 1.0, why)
	if kind == "hard":
		Promises.move(gs, HONEST, 0, why)
	elif kind == "best" and them.is_empty():
		Promises.move(gs, 1, 0, why)
	return str(o["said"])


## The night is seen and there is nothing to answer, or it has been answered.
static func finish(gs) -> void:
	book(gs)["night"]["state"] = "done"


## Whether your night is waiting: not seen yet, or not answered.
static func waiting(gs) -> bool:
	var n: Dictionary = book(gs)["night"]
	return str(n.get("state", "")) in ["due", "opened"] and int(n.get("year", 0)) == int(gs.season_year)


# ---------------------------------------------------------------------------
# The words
# ---------------------------------------------------------------------------

## His surname.
static func last(row: Dictionary) -> String:
	return DraftClasses.surname(str(row["name"]))


static func _times(n: int) -> String:
	return "once" if n == 1 else ("twice" if n == 2 else "%s times" % DraftClasses.count_word(n))


static func _count(n: int, one: String, more: String) -> String:
	return "%s %s" % ["a" if n == 1 else DraftClasses.count_word(n), one if n == 1 else more]


## The biggest things he did, the biggest first, each as the end of a sentence about him.
static func feats(row: Dictionary) -> Array:
	var got := []   # [how big, words]
	var cap: Array = row["as_captain"]
	var add := func(n: int, each: float, words: String) -> void:
		if n > 0:
			got.append([n * each, words])
	add.call(row["brownlow"].size(), 13.0, "won %s" % _count(row["brownlow"].size(), "Brownlow Medal", "Brownlow Medals"))
	if not cap.is_empty():
		var at := ""
		for f in row["flags"]:
			if int(f[0]) == int(cap[0]):
				at = ClubEras.said(str(f[1]))
		add.call(cap.size(), 8.0, "captained %s to %s" % [at, "the %d flag" % int(cap[0]) if cap.size() == 1 else "%s flags" % DraftClasses.count_word(cap.size())])
	if (row["flags"] as Array).size() > cap.size():
		add.call(row["flags"].size(), 2.5, "won %s" % _count(row["flags"].size(), "flag", "flags"))
	add.call(row["norm_smith"].size(), 3.5, "won %s" % _count(row["norm_smith"].size(), "Norm Smith Medal", "Norm Smith Medals"))
	add.call(row["coleman"].size(), 4.0, "won %s" % _count(row["coleman"].size(), "Coleman Medal", "Coleman Medals"))
	add.call(int(row["aa"]), 1.5, "made the All-Australian team %s" % _times(int(row["aa"])))
	add.call(int(row["bf"]), 0.5, "won %s" % _count(int(row["bf"]), "best and fairest", "best and fairests"))
	got.sort_custom(func(a, b): return a[0] > b[0] if a[0] != b[0] else str(a[1]) < str(b[1]))
	return got.map(func(g): return g[1])


## The clubs he was at, in the order he got there: "Carlton", "Carlton and Geelong".
static func clubs(row: Dictionary) -> String:
	var seen := []
	for s in row["spells"]:
		if not seen.has(ClubEras.said(str(s[0]))):
			seen.append(ClubEras.said(str(s[0])))
	return DraftClasses._and(seen) if not seen.is_empty() else ClubEras.said(str(row["club"]))


## What a coach won: "Sam Doyle coached Carlton to the 2031 and 2034 flags."
static func coached(row: Dictionary) -> String:
	var by := {}
	for f in row["flags"]:
		if not by.has(f[1]):
			by[f[1]] = []
		by[f[1]].append(int(f[0]))
	if by.is_empty():
		return "%s coached %s in %s Grand Finals." % [row["name"], clubs(row), DraftClasses.count_word(int(row["lost"]))]
	var bits := []
	for c in by:
		bits.append("%s to %s" % [ClubEras.said(str(c)), "the %d flag" % by[c][0] if by[c].size() == 1 \
				else ("the %s flags" % DraftClasses._and(by[c]) if by[c].size() < 4 else "%s flags" % DraftClasses.count_word(by[c].size()))])
	return "%s coached %s." % [row["name"], DraftClasses._and(bits)]


## What a man did, in one or two sentences: "Billy Hargrave played 214 games for Carlton and kicked 310
## goals. Hargrave won a Brownlow Medal, captained Carlton to the 2031 flag and made the All-Australian team
## four times."
static func about(row: Dictionary) -> String:
	if bool(row["coach"]):
		return coached(row)
	var n := "more than %d" if bool(row.get("part", false)) else "%d"
	var s := ("%s played " + n + " games for %s") % [row["name"], int(row["games"]), clubs(row)]
	if int(row["goals"]) >= 200:
		s += (" and kicked " + n + " goals") % int(row["goals"])
	var did := _told_once(feats(row).slice(0, 3))
	if did.is_empty():
		return s + "."
	var said := DraftClasses._and(did)
	if did.size() > 1 and did.any(func(d): return str(d).contains(" and ")):
		said = "%s, and %s" % [", ".join(PackedStringArray(did.slice(0, -1))), did[-1]]
	return "%s. %s %s." % [s, last(row), said]


## What he won said as one thing: "won a Brownlow Medal and a flag".
static func _told_once(did: Array) -> Array:
	var wins := did.filter(func(d): return str(d).begins_with("won "))
	if wins.size() < 2:
		return did
	var out := []
	for d in did:
		if not wins.has(d):
			out.append(d)
		elif d == wins[0]:
			out.append("won " + DraftClasses._and(wins.map(func(w): return str(w).trim_prefix("won "))))
	return out


## Who went in, as a sentence: "Billy Hargrave and Corey Vance".
static func names(rows: Array) -> String:
	return DraftClasses._and(rows.map(func(r): return str(r["name"])))


## The man who missed out: "Luke Pascall kicked 700 goals for Richmond and missed out for the second year in a row."
static func missed_line(row: Dictionary) -> String:
	var n := (row["missed"] as Array).size()
	var did := "kicked %d goals for %s" % [int(row["goals"]), clubs(row)] if int(row["goals"]) >= 600 \
			else ("%s" % feats(row)[0] if not feats(row).is_empty() else "played %d games for %s" % [int(row["games"]), clubs(row)])
	return "%s %s, but he missed out%s." % [row["name"], did, "" if n < 2 else " for the %s year in a row" % _nth(n)]


static func _nth(n: int) -> String:
	var words := ["", "first", "second", "third", "fourth", "fifth", "sixth", "seventh", "eighth", "ninth", "tenth"]
	return words[n] if n < words.size() else Almanac.ordinal(n)


## What Gary Haddon writes about it.
static func snub_quote(row: Dictionary) -> String:
	var who := str(row["name"])
	if int(row["goals"]) >= 600:
		return "If %d goals can't get %s in, they might as well shut the place." % [int(row["goals"]), who]
	if (row["brownlow"] as Array).size() > 1:
		return "%s won %s Brownlow Medals. What else does the bloke have to do?" % [who, DraftClasses.count_word(row["brownlow"].size())]
	if (row["brownlow"] as Array).size() == 1:
		return "%s was good enough to win a Brownlow Medal, but he's not good enough for these people. What a joke." % who
	if (row["flags"] as Array).size() >= 3:
		return "%s won %s flags. I know a few blokes in there who never won one." % [who, DraftClasses.count_word(row["flags"].size())]
	if int(row["aa"]) >= 4:
		return "%s made the All-Australian team %s. Somebody explain to me how he missed out." % [who, _times(int(row["aa"]))]
	if int(row["bf"]) >= 3:
		return "%s won %s best and fairests. Everyone at his club knew how good he was, so why don't these people?" % [who, DraftClasses.count_word(int(row["bf"]))]
	return "%s played %d games and they still left him out. I'd love to hear the reason." % [who, int(row["games"])]


static func _tell(gs, new: Array, missed: Dictionary) -> void:
	var head := "%s %s into the %s" % [names(new), "goes" if new.size() == 1 else "go", CALLED]
	var stand := " ".join(PackedStringArray(new.map(about)))
	if not missed.is_empty():
		var again := (missed["missed"] as Array).size()
		var h := "%s misses out on the %s%s" % [missed["name"], CALLED, " again" if again > 1 else ""]
		var s := "%s: \"%s\"" % [MediaConference.byline("muckraker"), snub_quote(missed)]
		gs.add_news(NEWS_KIND, "%s. %s" % [h, s], "", {"headline": h, "standfirst": s, "club": str(missed["club"]), "weight": 50, "by": "muckraker"})
	gs.add_news(NEWS_KIND, "%s. %s" % [head, stand], "", {"headline": head, "standfirst": stand, "club": str(new[0]["club"]), "weight": 64})


## A man of yours on the night, when you weren't the one he asked to speak: what he said about you, "" for a
## man who says nothing of you. The year's own night always reads the same.
static func thanks(gs, row: Dictionary) -> String:
	if bool(row["coach"]):
		return ""
	var who := last(row)
	var you := str(gs.coach_name).strip_edges()
	var o := _close(gs, row)
	var pick := absi(hash("hall|%s|%d" % [row["id"], int(row["inducted"])]))
	if o >= RATES_YOU:
		if you == "":
			return "%s thanked you in his speech." % who
		return ["%s thanked you in his speech. \"I'd still run through a brick wall for %s,\" he said.",
				"%s thanked you in his speech. \"I never said thanks to %s when I was playing, so I'm saying it now,\" he said.",
				"%s thanked you in his speech. \"If you didn't like playing for %s, you didn't like footy,\" he said."][pick % 3] % [who, you]
	if o > HOLDS_IT:
		return "%s thanked his teammates, his coaches and the %s fans in his speech." % [who, GameDB.club_name(str(row["club"]))]
	var why := _why(gs, row)
	var only := _coaches_had(gs, row) < 2
	var but_you := Coaches.said("I want to thank every coach I ever had except one, and he knows who he is", Heirs.your_record(gs))
	var said: String = "I had one coach for my whole career, so I won't be thanking any coaches tonight" if only \
			else [but_you, "People keep asking me if I'm over it. I'm not"][pick % 2]
	if why == "" and not only:
		said = but_you
	return "%s%s has never forgiven you. \"%s,\" %s said in his speech." % [why + " " if why != "" else "", who, said, who]


## Why he holds it against you: the way he left you, else the worst thing you did.
static func _why(gs, row: Dictionary) -> String:
	for d in Departures.all(gs.career_facts, str(row["id"])):
		if str(d["coach"]) == Departures.YOU and int(d["y"]) >= Heirs.since(gs) and not bool(d["own"]) and str(d["asked"]) == "":
			if str(d["how"]) == "traded" and str(d["to"]) != "":
				return "You traded %s to %s in %d." % [last(row), ClubEras.said(str(d["to"])), int(d["y"])]
			if str(d["how"]) == "delisted":
				return "You delisted %s in %d." % [last(row), int(d["y"])]
	var m := worst(gs, row)
	return "" if m.is_empty() else "In %d %s." % [int(m["y"]), lower_you(str(m["why"]))]


## How many senior coaches he had, as far as the club seasons say; two when they can't.
static func _coaches_had(gs, row: Dictionary) -> int:
	var seen := {}
	for s in row["spells"]:
		for y in range(int(s[1]), int(s[2]) + 1):
			var r: Dictionary = ((gs.club_eras.get("years", {}) as Dictionary).get(str(y), {}) as Dictionary).get(str(s[0]), {})
			if str(r.get("cid", "")) == "":
				return 2
			seen[str(r["cid"])] = true
	return seen.size()


## The line asking you to speak.
static func ask_line(gs, row: Dictionary) -> String:
	if was_you(gs, row):
		var son := str(Heirs.line(gs)["heir"]["rel"]) == "son"
		return Coaches.said("%s has asked you to give the speech about him. What will you talk about?", Heirs.past(gs)[0]) \
				% ("Your dad" if son else "%s, your old boss," % row["name"])
	return "%s has asked you to give a speech about him. What will you talk about?" % row["name"]
