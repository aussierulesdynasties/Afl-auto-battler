class_name DraftClasses
extends RefCounted
## Every National Draft class by its own name, and how it turned out.
##
## Named on draft night from what anyone in the room could see: where the kids
## came from, who went in the order nobody expected, how many big men went
## early, who was picked first. The class's hidden strength and nobody's
## potential is ever read here (GameState.class_tiers stays out), so a name can
## never give a class away. Only a super draft says so, because every club was
## told (GameState.super_draft_known).
##
## Years on, a class can earn a second name from what its men did on the
## ground: a premiership for the club that drafted them, a Brownlow, or very
## little at all. It is renamed once, and the first name is kept.
##
## The book (GameState.draft_classes), all of it saved:
##   {"2027": {"year", "name", "why", "angle", "super": bool,
##             "men": [{"id", "pick", "club", and once he has left the game:
##                      "out" (season), "games", "goals", "aa", "bf", "at" (his last club)}],
##             "later": {"name", "why", "angle", "year"} once it has earned one,
##             "part": true for a class drafted before the book was kept}}
## A man still in the game is read as he stands; only a man leaving it is
## copied here (leave), because nothing else keeps what he did.

## How many of a class it is read by, about a first round: the first men taken, whatever picks were passed.
const EARLY := 20
## The drafts that are not the National Draft (GameState._mark_drafted).
const OTHER_DRAFTS := ["rookie", "midseason", "preseason", "top_up"]
## The country Talent League clubs.
const BUSH := ["Gippsland Power", "GWV Rebels", "Bendigo Pioneers", "Murray Bushrangers"]
## The nickname at the end of a junior club's name, dropped to leave the place.
const NICKNAMES := ["Dragons", "Knights", "Stingrays", "Power", "Ranges", "Cannons", "Chargers", "Rebels",
		"Pioneers", "Falcons", "Bushrangers", "Devils"]
## How many of the first EARLY it takes, each about once in ten or fifteen classes.
const FROM_SA := 8
const FROM_WA := 6
const FROM_NORTH := 6
const FROM_TAS := 3
const FROM_BUSH := 6
const FROM_ONE_CLUB := 4
const BIG_CM := 195
const BIG_MEN := 9
const MIDS := 10
const BACKS := 11
## A top-three kid still there this late slid; a No. 1 pick ranked this low was a bolter.
const SLID_TO := 15
const BOLTER_FROM := 8
## Sons at their fathers' old clubs among the first EARLY.
const SONS := 3

## A class is judged after this many seasons, and not before.
const JUDGED_AFTER := 8
## Games that make a career.
const GOOD_GAMES := 100
## A club's own picks from one class in its premiership side who make it the draft that built the club.
const FLAG_MEN := 4
## All-Australian jumpers that make a class known by one man.
const STAR_AA := 3
## A class with this many of its first EARLY making it by then, or fewer, was a dud: an ordinary one has 11 to 13.
const DUD_GOOD := 7
## A pick this late who turned out the best was a steal.
const STEAL_FROM := 40
## An early pick (to MISS_TO) gone from the game with fewer games than this didn't make it, told from this many seasons on.
const MISS_TO := 10
const MISS_GAMES := 40
const MISS_AFTER := 4


# ---------------------------------------------------------------------------
# Draft night: the first name
# ---------------------------------------------------------------------------
## Writes the class drafted in `year` into the book, once its picks are on their clubs' lists, and
## says its name in the news. The real draft a career opens on was held before it began: no news.
static func draft_night(gs, year: int) -> void:
	if gs.draft_classes.has(str(year)):
		return
	var rows := picked_in(gs.league_lists, year)
	if rows.is_empty():
		return
	var told: bool = not (gs.opening_draft and gs.real_after_draft)
	var super_known: bool = told and gs.super_draft_known(year)
	var called := first_name(rows, super_known, used_names(gs.draft_classes))
	gs.draft_classes[str(year)] = {"year": year, "name": called["name"], "why": called["why"],
			"angle": called["angle"], "super": super_known, "men": _men(rows)}
	if told:
		_tell(gs, "They're calling it %s" % in_a_sentence(str(called["name"])), str(called["why"]), 60, "National Draft")


## A save from before the book was kept: each draft of this career from the men still in the game,
## marked "part". The ones who left are lost, so it is named only for the kid who went first.
static func backfill(gs) -> void:
	for year in range(GameDB.DATA_SEASON, int(gs.season_year) + 1):
		var rows := picked_in(gs.season.lists if gs.season != null else gs.league_lists, year)
		if rows.is_empty():
			continue
		var called := {"name": "The %d draft" % year, "why": "", "angle": "year"}
		if int(rows[0]["pick"]) == 1:
			called = first_name([rows[0]], false, used_names(gs.draft_classes))
		gs.draft_classes[str(year)] = {"year": year, "name": called["name"], "why": called["why"],
				"angle": called["angle"], "super": false, "part": true, "men": _men(rows)}


## The National Draft's picks of `year` on `lists`, earliest first: [{"p", "pick", "club" (who drafted him)}].
## A father-son or academy pick is one of them; a man who had already played and was drafted again is not.
static func picked_in(lists: Dictionary, year: int) -> Array:
	var out := []
	for code in lists:
		for p in lists[code]:
			if int(p.get("drafted_year", 0)) != year or int(p.get("drafted_pick", 0)) <= 0 \
					or OTHER_DRAFTS.has(str(p.get("drafted_type", ""))):
				continue
			var stints: Array = Career.of(p).get("stints", [])
			if stints.is_empty() or int(stints[0][1]) > year:
				out.append({"p": p, "pick": int(p["drafted_pick"]), "club": str(p.get("drafted_club", code))})
	out.sort_custom(func(a, b): return int(a["pick"]) < int(b["pick"]))
	return out


## The class's lines in the book.
static func _men(rows: Array) -> Array:
	return rows.map(func(r): return {"id": str(r["p"].get("id", "")), "pick": int(r["pick"]), "club": str(r["club"])})


## A class's name in the news: the headline, and why under it.
static func _tell(gs, headline: String, why: String, news_weight: int, when := "") -> void:
	gs.add_news("draft_class", "%s. %s" % [headline, why], when, {"headline": headline, "standfirst": why, "weight": news_weight})


## Every name the book has given, so no two classes share one.
static func used_names(book: Dictionary) -> Dictionary:
	var out := {}
	for y in book:
		out[str(book[y].get("name", ""))] = true
		if book[y].get("later") is Dictionary:
			out[str(book[y]["later"].get("name", ""))] = true
	return out


## The class's name from the night itself: {"name", "why", "angle"}. `rows` as draft_night has
## them, earliest pick first. The first angle that holds and whose name is not `used` wins; the
## kid who went first always has one.
static func first_name(rows: Array, known_super: bool, used := {}) -> Dictionary:
	for a in angles(rows, known_super):
		if not used.has(str(a["name"])):
			return a
	var one: Dictionary = rows[0]["p"]
	return {"name": "The %s draft" % GameDB.player_display_name(one), "why": _went_first(rows), "angle": "first"}


## Everything true of the night that could name it, strongest first.
static func angles(rows: Array, known_super: bool) -> Array:
	var out := []
	var one: Dictionary = rows[0]["p"]
	if known_super:
		out.append({"angle": "super", "name": "The %s super draft" % _last(one), "why": _went_first(rows)})
	var first_ones := rows.slice(0, EARLY)
	var sons := first_ones.filter(func(r): return str(r["p"].get("tied_type", "")) == "FS" \
			and str(r["p"].get("tied_club", "")) == str(r["club"])).size()
	if first_ones.size() == EARLY and sons >= SONS:
		out.append({"angle": "sons", "name": "The father-son draft",
				"why": "%s of the first %d went to their fathers' old clubs." % [count_word(sons).capitalize(), EARLY]})
	for r in rows:
		var rank := _rank(r["p"])
		if rank >= 1 and rank <= 3 and int(r["pick"]) >= SLID_TO:
			out.append({"angle": "slid", "name": "The %s slide" % _last(r["p"]),
					"why": "%s was ranked %s and lasted until pick %d." % [GameDB.player_display_name(r["p"]),
					Almanac.ordinal(rank), int(r["pick"])]})
			break
	if _rank(one) >= BOLTER_FROM:
		out.append({"angle": "bolter", "name": "The bolter's draft",
				"why": "%s was ranked %s and went first." % [GameDB.player_display_name(one), Almanac.ordinal(_rank(one))]})
	var early := first_ones.map(func(r): return r["p"])
	var from := func(states: Array) -> int:
		return early.filter(func(p): return states.has(_state(p))).size()
	for t in [["tassie", "The Tassie draft", from.call(["TAS"]), FROM_TAS, "came from Tasmania"],
			["sa", "The Croweaters' draft", from.call(["SA"]), FROM_SA, "came from South Australia"],
			["wa", "The Sandgropers' draft", from.call(["WA"]), FROM_WA, "came from Western Australia"],
			["north", "The northern draft", from.call(["QLD", "NSW", "ACT", "NT"]), FROM_NORTH, "came from up north"],
			["bush", "The bush draft", early.filter(func(p): return BUSH.has(str(p.get("draft_team", "")))).size(),
					FROM_BUSH, "came from the Victorian bush"]]:
		_early_angle(out, t, early.size())
	var teams := {}
	for p in early:
		var team := str(p.get("draft_team", ""))
		if team != "" and not team.to_lower().contains("academ"):
			teams[team] = int(teams.get(team, 0)) + 1
	var top := ""
	for team in teams:
		if top == "" or int(teams[team]) > int(teams[top]) or (int(teams[team]) == int(teams[top]) and str(team) < top):
			top = team
	if top != "":
		_early_angle(out, ["one_club", "The %s draft" % _place(top), int(teams[top]), FROM_ONE_CLUB, "played for %s" % top], early.size())
	for t in [["big", "The big men's draft", early.filter(func(p): return float(p.get("height_cm", 0.0)) >= BIG_CM).size(),
					BIG_MEN, "stood %d centimetres or taller" % BIG_CM],
			["mids", "The midfielders' draft", early.filter(func(p): return str(p.get("role", "")) == "MID").size(), MIDS, "were midfielders"],
			["backs", "The backmen's draft", early.filter(func(p): return str(p.get("role", "")) == "DEF").size(), BACKS, "were backmen"]]:
		_early_angle(out, t, early.size())
	out.append({"angle": "first", "name": "The %s draft" % _last(one), "why": _went_first(rows)})
	return out


## Adds [angle, name, count, needed, what they did] when the count is reached in a full first EARLY.
static func _early_angle(out: Array, t: Array, of: int) -> void:
	if of == EARLY and int(t[2]) >= int(t[3]):
		out.append({"angle": t[0], "name": t[1], "why": "%s of the first %d %s." % [count_word(int(t[2])).capitalize(), EARLY, t[4]]})


## "Jack Ashby went first, to Carlton."
static func _went_first(rows: Array) -> String:
	return "%s went first, to %s." % [GameDB.player_display_name(rows[0]["p"]), GameDB.club_name(str(rows[0]["club"]))]


## Where a made-up kid was ranked before the draft, as his card says; 0 when it says nothing. A
## real kid's is one paper's list on one day, so his class is never named from it.
static func _rank(p: Dictionary) -> int:
	return int(p.get("draft_rank", 0)) if bool(p.get("generated", false)) and not bool(p.get("unranked", false)) else 0


## The state he came from.
static func _state(p: Dictionary) -> String:
	return str(p.get("draft_state", p.get("state", "")))


## A junior club without its nickname: "Sandringham Dragons" is Sandringham.
static func _place(team: String) -> String:
	var last := team.get_slice(" ", team.get_slice_count(" ") - 1)
	return team.trim_suffix(" " + last) if NICKNAMES.has(last) else team


## His surname as a name uses it.
static func _last(p: Dictionary) -> String:
	return GameDB.card_surname(p)


## A class's name inside a sentence: "the Croweaters' draft".
static func in_a_sentence(called: String) -> String:
	return "the " + called.trim_prefix("The ")


## A small count in words, a large one in figures.
static func count_word(n: int) -> String:
	var words := ["none", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve",
			"thirteen", "fourteen", "fifteen", "sixteen", "seventeen", "eighteen", "nineteen", "twenty"]
	return words[n] if n >= 0 and n < words.size() else str(n)


# ---------------------------------------------------------------------------
# The years after: what each man did
# ---------------------------------------------------------------------------
## He has left the game (GameState._career_over): his career goes on his line in the book, from
## the last day he is in hand. His line is found by his id, not his draft year: a man let go and
## drafted again carries the later year, and still belongs to the class he came from.
static func leave(gs, p: Dictionary) -> void:
	var id := str(p.get("id", ""))
	for y in gs.draft_classes:
		for m in gs.draft_classes[y].get("men", []):
			if str(m["id"]) == id:
				m.merge(_playing(p), true)
				m["out"] = int(gs.season_year)


## What his own record says he has done: {"games", "goals", "aa", "bf", "at"}.
static func _playing(p: Dictionary) -> Dictionary:
	var c := Career.of(p)
	var h: Dictionary = p.get("honours", {}) if p.get("honours") is Dictionary else {}
	var bf := 0
	for code in h.get("bf", {}):
		bf += int(h["bf"][code])
	return {"games": int(c.get("games", 0)), "goals": int(c.get("goals", 0)), "aa": int(h.get("aa", 0)), "bf": bf,
			"at": str(p.get("club", ""))}


## The medals and flags on the honour roll, by player id: {"brownlow", "norm_smith", "coleman", "flags": count}.
static func medals(honour_roll: Array) -> Dictionary:
	var out := {}
	for e in honour_roll:
		if not (e is Dictionary):
			continue
		for key in ["brownlow", "norm_smith", "coleman"]:
			for r in e.get(key, []):
				_count(out, str((r as Dictionary).get("id", "")), key)
		for id in e.get("premier_side", []):
			_count(out, str(id), "flags")
	return out


## One more of `key` for the player `id`.
static func _count(out: Dictionary, id: String, key: String) -> void:
	if id == "":
		return
	if not out.has(id):
		out[id] = {}
	out[id][key] = int(out[id].get(key, 0)) + 1


## The class's men as they stand, earliest pick first: each his line in the book with "name",
## "here" (still in the game), what he has done and his medals. `players` is id -> player for everyone in the game.
static func standing(gs, cls: Dictionary, players: Dictionary, won: Dictionary) -> Array:
	var out := []
	for m in cls.get("men", []):
		var row: Dictionary = (m as Dictionary).duplicate()
		var id := str(row["id"])
		var p: Dictionary = players.get(id, {})
		row["here"] = not p.is_empty()
		if not p.is_empty():
			row.merge(_playing(p), true)
			row["name"] = GameDB.player_display_name(p)
		else:
			row["name"] = GameDB.player_display_name(gs.departed_names.get(id, {}))
		for k in ["games", "goals", "aa", "bf"]:
			row[k] = int(row.get(k, 0))
		row.merge({"brownlow": 0, "norm_smith": 0, "coleman": 0, "flags": 0})
		row.merge(won.get(id, {}), true)
		if str(row["name"]) != "":
			out.append(row)
	return out


## Everyone in the game, by id.
static func everyone(gs) -> Dictionary:
	var out := {}
	for arr in (gs.season.lists.values() if gs.season != null else []) + gs.league_lists.values() + [gs.free_agents, gs.draftee_pool, gs.my_list]:
		for p in arr:
			out[str(p.get("id", ""))] = p
	return out


## How a career weighs against another's: games, and what medals are worth in them.
static func weight(r: Dictionary) -> int:
	return int(r["games"]) + 100 * int(r["brownlow"]) + 40 * int(r["aa"]) + 30 * int(r["bf"]) \
			+ 30 * int(r["norm_smith"]) + 30 * int(r["coleman"]) + 5 * int(r["flags"])


## Did he make it: a hundred games, or a medal, or an All-Australian jumper.
static func made_it(r: Dictionary) -> bool:
	return int(r["games"]) >= GOOD_GAMES or weight(r) - int(r["games"]) - 5 * int(r["flags"]) > 0


## The rows, the best career first; a tie goes to the later pick.
static func best_first(rows: Array) -> Array:
	var out := rows.duplicate()
	out.sort_custom(func(a, b):
		var x := weight(a)
		var y := weight(b)
		return x > y if x != y else int(a["pick"]) > int(b["pick"]))
	return out


# ---------------------------------------------------------------------------
# The name it earns
# ---------------------------------------------------------------------------
## At a season's end: every class that has earned its lasting name gets it, with the news of it.
static func season_end(gs) -> void:
	var players := everyone(gs)
	var won := medals(gs.honour_roll)
	for y in gs.draft_classes:
		var cls: Dictionary = gs.draft_classes[y]
		if cls.has("later") or int(cls["year"]) >= int(gs.season_year):
			continue
		var called := later_name(cls, standing(gs, cls, players, won), gs.honour_roll, int(gs.season_year))
		if called.is_empty() or used_names(gs.draft_classes).has(str(called["name"])):
			continue
		called["year"] = int(gs.season_year)
		cls["later"] = called
		_tell(gs, "The %d draft is now %s" % [int(cls["year"]), in_a_sentence(str(called["name"]))], str(called["why"]), 70)


## The lasting name a class has earned by `year`, or {}: the flag its men won the club that drafted
## them, its star, or, once it can be judged, a late pick who was the best of it or how little came of it.
static func later_name(cls: Dictionary, rows: Array, honour_roll: Array, year: int) -> Dictionary:
	if not honour_roll.is_empty():
		var last: Dictionary = honour_roll[-1]
		var premier := str(last.get("premier", ""))
		var side: Array = last.get("premier_side", [])
		var n := rows.filter(func(r): return str(r["club"]) == premier and side.has(str(r["id"]))).size()
		if int(last.get("year", 0)) == year and n >= FLAG_MEN:
			return {"angle": "flag", "name": "The draft that built %s" % GameDB.club_name(premier),
					"why": "%s of their picks from it won the %d flag." % [count_word(n).capitalize(), year]}
	var ranked := best_first(rows)
	if ranked.is_empty():
		return {}
	var one: Dictionary = ranked[0]
	var stars := ranked.filter(func(r): return int(r["brownlow"]) > 0 or int(r["aa"]) >= STAR_AA)
	if not stars.is_empty():
		var called := "The %s draft" % surname(str(stars[0]["name"]))
		if stars.size() > 1 and surname(str(stars[0]["name"])) != surname(str(stars[1]["name"])):
			called = "The %s and %s draft" % [surname(str(stars[0]["name"])), surname(str(stars[1]["name"]))]
		if called != str(cls.get("name", "")):
			return {"angle": "star", "name": called, "why": "%s went at pick %d. %s" % [stars[0]["name"], int(stars[0]["pick"]),
					_medal_line(stars[0])]}
		return {}
	if year - int(cls["year"]) < JUDGED_AFTER:
		return {}
	var good := rows.slice(0, EARLY).filter(func(r): return made_it(r)).size()
	if rows.size() >= EARLY and good <= DUD_GOOD:
		return {"angle": "dud", "name": "The super draft that wasn't" if bool(cls.get("super", false)) else "The dud draft",
				"why": "Only %s of the first %d made it." % [count_word(good), EARLY] if good > 0 else "None of the first %d made it." % EARLY}
	if int(one["pick"]) >= STEAL_FROM and made_it(one):
		return {"angle": "steal", "name": "The %s draft" % surname(str(one["name"])),
				"why": "%s went at pick %d and was the best of them." % [one["name"], int(one["pick"])]}
	return {}


## The name a class goes by now: the one it earned, else the one it was given.
static func shown_name(cls: Dictionary) -> String:
	return str(cls["later"]["name"]) if cls.get("later") is Dictionary else str(cls.get("name", ""))


## How it got its name, a line to each: the reason, and the first name when it has earned another. A
## class known by its best man leaves the reason to its story, which opens with him.
static func why_lines(cls: Dictionary) -> Array:
	var out := []
	if cls.get("later") is Dictionary:
		if not ["star", "steal"].has(str(cls["later"].get("angle", ""))):
			out.append(str(cls["later"].get("why", "")))
		out.append(("On the night it was %s. %s" % [in_a_sentence(str(cls.get("name", ""))), cls.get("why", "")]).strip_edges())
	else:
		out.append(str(cls.get("why", "")))
	return out.filter(func(l): return l != "")


## The last word of a shown name.
static func surname(shown: String) -> String:
	return shown.get_slice(" ", shown.get_slice_count(" ") - 1)


## "He won a Brownlow and made three All-Australian sides."
static func _medal_line(r: Dictionary) -> String:
	var bits := []
	var b := int(r["brownlow"])
	if b > 0:
		bits.append("won a Brownlow" if b == 1 else "won %s Brownlows" % count_word(b))
	var a := int(r["aa"])
	if a > 0:
		bits.append("made %s All-Australian %s" % ["an" if a == 1 else count_word(a), "side" if a == 1 else "sides"])
	return "He %s." % " and ".join(PackedStringArray(bits))


# ---------------------------------------------------------------------------
# The look back
# ---------------------------------------------------------------------------
## The class told in a few plain sentences from what its men did: the best of them, the best late
## one, who else came good, the early one who didn't make it, and how many did. [] before any of them has played.
static func story(cls: Dictionary, rows: Array, year: int) -> Array:
	var ranked := best_first(rows)
	if ranked.is_empty() or int(ranked[0]["games"]) <= 0:
		return []
	var out := []
	var age := year - int(cls["year"])
	var one: Dictionary = ranked[0]
	var done := not bool(one["here"])
	out.append("%s, pick %d, %s: %s." % [one["name"], int(one["pick"]),
			"was the best of them" if done else ("is the best of them" if age >= JUDGED_AFTER else "leads the lot"), feats(one)])
	var steal := {}
	for r in ranked:
		if steal.is_empty() and int(r["pick"]) >= STEAL_FROM and made_it(r) and r != one:
			steal = r
			out.append("%s was the steal at pick %d: %s." % [r["name"], int(r["pick"]), feats(r)])
	var others := ranked.filter(func(r): return made_it(r) and r != one and r != steal).slice(0, 3).map(func(r): return str(r["name"]))
	if not others.is_empty():
		out.append("%s came good%s." % [_and(others), " too" if made_it(one) else ""])
	if age >= MISS_AFTER:
		var missed := rows.filter(func(r): return int(r["pick"]) <= MISS_TO and not bool(r["here"]) and int(r["games"]) < MISS_GAMES)
		if not missed.is_empty():
			var m: Dictionary = missed[0]
			out.append("%s went at pick %d and %s." % [m["name"], int(m["pick"]),
					"never played a game" if int(m["games"]) == 0 else "played %s" % n_games(int(m["games"]))])
	if age >= JUDGED_AFTER:
		var good := rows.filter(func(r): return made_it(r)).size()
		var here := rows.filter(func(r): return bool(r["here"])).size()
		out.append("%s of the %d made it." % [count_word(good).capitalize(), rows.size()])
		out.append("The last of them has retired." if here == 0 else ("One is still going." if here == 1
				else "%s are still going." % count_word(here).capitalize()))
	return out


## "162 games, a Brownlow, two All-Australians".
static func feats(r: Dictionary) -> String:
	var bits := [n_games(int(r["games"]))]
	for t in [["brownlow", "a Brownlow", "%s Brownlows"], ["aa", "an All-Australian jumper", "%s All-Australian jumpers"],
			["norm_smith", "a Norm Smith", "%s Norm Smiths"], ["coleman", "a Coleman", "%s Colemans"],
			["bf", "a best and fairest", "%s best and fairests"], ["flags", "a flag", "%s flags"]]:
		var n := int(r[t[0]])
		if n > 0:
			bits.append(str(t[1]) if n == 1 else str(t[2]) % count_word(n))
	return ", ".join(PackedStringArray(bits.slice(0, 3)))


## "A", "A and B", "A, B and C".
static func _and(names: Array) -> String:
	return str(names[0]) if names.size() == 1 else "%s and %s" % [", ".join(PackedStringArray(names.slice(0, -1))), names[-1]]


## "1 game", "57 games", "no games".
static func n_games(n: int) -> String:
	return "no games" if n == 0 else ("1 game" if n == 1 else "%d games" % n)
