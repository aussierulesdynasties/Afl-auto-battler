class_name Farewell
extends RefCounted
## A club great's goodbye when he retires (director, 2026-12-31: a proper
## farewell for club greats, told from his real career and what passed between
## him and his coach). For the men Almanac.legend_marks calls legends of your
## club, and nobody else.
##
## Only from what is on record: his spells (Career), how he left and what for
## (Departures), the honour roll, his honours before the game began
## (PastHonours), and the lasting part of his opinion of you with its reasons
## (Opinion). It invents nothing, quotes nobody and moves nothing. The words are
## in data/tales/farewell.json, in the coach's voice: we and our for the club,
## you for what was between the two of you.
##
## tell() returns {"kind", "title", "paras": [text]}: what kind of goodbye it is
## (fell_out, came_back, one_club, premier, no_flag or games), its headline, and up to three short paragraphs - who he was and how he
## came, what he won, and you and him. {} when he never played for the club.
##
## ctx is CareerTale.context() with (context() adds them):
##   relations   GameState.relations
##   last_year   the season he finished in
##   medical     the medical panel ended his career
##   number_from the great whose number he was given (GreatNumbers), "" for none

## The phrases.
const FILE := "res://data/tales/farewell.json"
## A pick this late is a story by itself: how many men were taken first.
const LATE := 40
## Goals for us that make him a goalkicker, said beside his games.
const GOALS := 200
## A lasting mark this big (in trust) is said, the MARKS biggest of them.
const MARK := 4
const MARKS := 2
## A logged reason that reads wrong once he has finished, as it is said here (he may
## have gone around again after his "last season").
const SAID := {"You dropped him in his last season": "You dropped him near the end"}
## Reasons that are a bigger part of his story than the trust they cost: said as if
## they had cost this much.
const STORY := {"You took the armband off him": 16, "You passed him over for the captaincy": 8}
## Best and fairests and All-Australian sides (a Brownlow counts EVERYTHING of them)
## that make a man without a premiership one who won everything else.
const EVERYTHING := 4
## The live marks worth saying when they are still heavy as he goes, in the words a
## logged reason has: a final he was left out of is kept as one (Opinion.mods).
const LIVE := {"dropped_final": "You left him out of a final", "dropped_star": "You left him out of the side",
		"dropped": "You left him out of the side"}

static var _bank: Dictionary = {}


## The goodbye's facts from the running career, for a man of yours finishing after
## this season.
static func context(p: Dictionary, medical := false) -> Dictionary:
	var ctx := CareerTale.context()
	ctx.merge({"name": GameDB.player_display_name(p), "relations": GameState.relations,
			"last_year": int(GameState.season_year), "medical": medical,
			"number_from": GameState.season_player_name(str(GreatNumbers.wears(p).get("id", "")))}, true)
	return ctx


## The phrase bank's parts, loaded once.
static func bank() -> Dictionary:
	if _bank.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(FILE))
		if parsed is Dictionary and (parsed as Dictionary).get("angles") is Dictionary:
			_bank = parsed["angles"]
	return _bank


## His goodbye from `club`, {} when he never played a game for it.
static func tell(p: Dictionary, club: String, ctx: Dictionary) -> Dictionary:
	var id := str(p.get("id", ""))
	var stints: Array = Career.of(p).get("stints", [])
	var ours := stints.filter(func(s): return str(s[0]) == club and int(s[3]) > 0)
	if id == "" or ours.is_empty():
		return {}
	var past := PastHonours.of(p, ctx.get("honour_roll", []))
	var flags := _flags(id, club, p, past, ctx)
	var won := _won(id, p, club, past, ctx)
	var marks := _marks(id, ctx)
	var hurt := marks.any(func(m): return int(m["d"]) < 0)
	var band := Opinion.band(Opinion.value(ctx.get("relations", {}), Opinion.player_key(id)))
	var one := stints.all(func(s): return str(s[0]) == club) and Career.complete(p)
	var back_flag := []   # the year of a premiership told as what he came back for
	var away := _away(id, club, stints, flags, ctx, back_flag)

	var kind := "games"
	if hurt and band in ["wary", "lost"]:
		kind = "fell_out"
	elif not away.is_empty():
		kind = "came_back"
	elif flags["none"] and won != "":
		kind = "no_flag"
	elif one:
		kind = "one_club"
	elif not (flags["played"] as Array).is_empty() or not (flags["here"] as Array).is_empty():
		kind = "premier"

	var t := Almanac.club_totals(p, club)
	var name := str(ctx.get("name", ""))
	var games := CareerTale._n(int(t["games"]), "game")
	var tally := games + (" and %d goals" % int(t["goals"]) if int(t["goals"]) >= GOALS else "")
	var first := [_line("open_one" if one else "open", id, {"name": name, "tally": tally})]
	first.append(_arrival(id, p, club, stints, ctx))
	first.append_array(away)
	# A great's number he was given as a kid (GreatNumbers), and is a great in himself.
	var worn := GreatNumbers.wears(p)
	if not worn.is_empty() and str(worn["club"]) == club and str(ctx.get("number_from", "")) != "":
		first.append(_line("number", id, {"num": int(worn["num"]), "great": str(ctx["number_from"]),
				"name": name, "year": int(worn["year"])}))
	var second := _flag_lines(id, flags, marks, back_flag, ctx)
	if won != "":
		second.append(_line("won", id, {"won": won}))
	var third := _you(id, p, club, ours, marks, flags, band, ctx)
	var paras := []
	for lines in [first, second, third]:
		var said := " ".join(PackedStringArray((lines as Array).filter(func(l): return str(l) != "")))
		if said != "":
			paras.append(said)
	var n := (flags["played"] as Array).size() + (flags["here"] as Array).size()
	var title := _line("title_" + kind + ("_short" if kind == "no_flag" and _count_won(id, p, club, past, ctx) < EVERYTHING else ""), id, {"games": games,
			"flags": "A premiership" if n == 1 else "%s premierships" % MatchNotes.count_word(n).capitalize()})
	return {"kind": kind, "title": title, "paras": paras}


## How he came: our pick, or a grown man from somewhere else.
static func _arrival(id: String, p: Dictionary, club: String, stints: Array, ctx: Dictionary) -> String:
	if str(stints[0][0]) != club:
		var from := ""
		for s in stints:
			if str(s[0]) == club:
				return _line("came", id, {"from": _club(ctx, from), "year": int(s[1])})
			from = str(s[0])
	var pick := int(p.get("drafted_pick", 0))
	var dy := int(p.get("drafted_year", 0))
	var type := str(p.get("drafted_type", ""))
	var by := str(p.get("drafted_club", club))
	if dy <= 0 or (by != "" and by != club) or not CareerTale.DRAFT_WORDS.has(type):
		return ""
	# The national draft is for next season: a man who played in its own year was a
	# rookie being moved up at a late pick, so its number says nothing about him. A
	# veteran put back on the rookie list had played long before that draft.
	if int(stints[0][1]) < dy + (1 if type == "national" else 0):
		return ""
	var f := {"year": dy, "pick": pick, "before": pick - 1, "draft": str(CareerTale.DRAFT_WORDS[type])}
	if pick > 0 and type == "national":
		return _line("draft_late" if pick >= LATE else "draft", id, f)
	return _line("draft_other", id, f)


## Every time he left us and came back: how, when it is on record, where he went,
## and the premiership he came back for.
static func _away(id: String, club: String, stints: Array, flags: Dictionary, ctx: Dictionary,
		back_flag: Array) -> Array:
	var who: Callable = ctx.get("player_name", func(_id): return "")
	var name_call: Callable = ctx.get("club_name", func(code): return str(code))
	var out := []
	var last := -1
	for i in stints.size():
		if str(stints[i][0]) != club:
			continue
		if last >= 0 and i > last + 1:
			var back := int(stints[i][1])
			var f := {"to": _club(ctx, str(stints[last + 1][0])), "left": int(stints[last][2]), "back": back}
			var part := "away"
			for d in Departures.all(ctx.get("facts", {}), id, club):
				if int(d["y"]) < int(stints[last][2]) or int(d["y"]) >= back:
					continue
				f["left"] = int(d["y"])
				match str(d["how"]):
					"traded":
						f["got"] = Departures.words(d["got"], who, name_call, str(d["to"]))
						f["want"] = str(CareerTale.WANT_WORDS.get(d["asked"], "He asked out"))
						part = "away" if f["got"] == "" else ("away_asked" if str(d["asked"]) != "" else "away_traded")
					"delisted":
						part = "away_delisted"
					"free_agent":
						part = "away_free"
			out.append(_line(part, id, f))
			var after := (flags["played"] as Array).filter(func(y): return int(y) >= back)
			if after.is_empty() or back_flag.has(int(after[0])):
				out.append(_line("back", id, {"back": back}))
			else:
				back_flag.append(int(after[0]))
				out.append(_line("back_flag", id, {"back": back, "flag": int(after[0])}))
		last = i
	return out


## The premierships of his time here: "played" in, "missed" the side, or only
## "here" that season when the side is not on record. "away" [[year, club]] are
## the ones he was at another club for; "none" is true when his whole career is
## on record and it has no premiership anywhere.
static func _flags(id: String, club: String, p: Dictionary, past: Dictionary, ctx: Dictionary) -> Dictionary:
	var out := {"played": [], "missed": [], "here": [], "away": [], "none": false}
	var stints: Array = Career.of(p).get("stints", [])
	for r in past["flags"]:
		if str(r[1]) == club:
			(out["here"] as Array).append(int(r[0]))
		else:
			(out["away"] as Array).append(r)
	for e in ctx.get("honour_roll", []):
		var premier := str(e.get("premier", "")) if e is Dictionary else ""
		if premier == "":
			continue
		var y := int(e.get("year", 0))
		if not stints.any(func(s): return str(s[0]) == premier and int(s[3]) > 0 and y >= int(s[1]) and y <= int(s[2])):
			continue
		var side: Array = e.get("premier_side", [])
		if premier != club:
			if side.is_empty() or side.has(id):
				(out["away"] as Array).append([y, premier])
		else:
			(out["here" if side.is_empty() else ("played" if side.has(id) else "missed")] as Array).append(y)
	out["none"] = Career.complete(p) and ["played", "missed", "here", "away"].all(func(k): return (out[k] as Array).is_empty())
	return out


## What is said of them. A premiership told elsewhere is not told again: the one
## he came back for (`back_flag`), or the one your call kept him out of (`marks`).
static func _flag_lines(id: String, flags: Dictionary, marks: Array, back_flag: Array, ctx: Dictionary) -> Array:
	var out := []
	var here: Array = flags["here"]
	var played: Array = (flags["played"] as Array).filter(func(y): return not back_flag.has(int(y)))
	var f := {"here": _said_years(here), "here_flags": "flag" if here.size() == 1 else "flags",
			"played": _said_years(played), "played_flags": "premiership" if played.size() == 1 else "premierships"}
	if not here.is_empty() and not played.is_empty():
		out.append(_line("flags_both", id, f))
	elif not here.is_empty():
		out.append(_line("flags_here", id, f))
	elif not played.is_empty():
		out.append(_line("flags_played", id, f))
	var missed: Array = (flags["missed"] as Array).filter(func(y):
		return not marks.any(func(m): return int(m["y"]) == int(y) and _of_a_final(m)))
	if not missed.is_empty():
		out.append(_line("flags_missed", id, {"years": _said_years(missed), "flags": "flag" if missed.size() == 1 else "flags"}))
	if bool(flags["none"]):
		out.append(_line("flags_none", id, {}))
	elif here.is_empty() and (flags["played"] as Array).is_empty() and (flags["missed"] as Array).is_empty() \
			and not (flags["away"] as Array).is_empty():
		var last: Array = (flags["away"] as Array)[-1]
		out.append(_line("flags_away", id, {"club": _club(ctx, str(last[1])), "year": int(last[0])}))
	return out


static func _said_years(ys: Array) -> String:
	return "" if ys.is_empty() else CareerTale._and_years(ys)


## A mark about a final you picked him for, or left him out of.
static func _of_a_final(m: Dictionary) -> bool:
	return str(m["why"]).to_lower().contains("final")


## How much he won with us, for EVERYTHING.
static func _count_won(id: String, p: Dictionary, club: String, past: Dictionary, ctx: Dictionary) -> int:
	var h: Dictionary = p.get("honours", {}) if p.get("honours") is Dictionary else {}
	var medals := (past["brownlow"] as Array).size() + CareerTale._award_years(ctx.get("honour_roll", []), id, "brownlow").size()
	return medals * EVERYTHING + ((past["bf"] as Dictionary).get(club, []) as Array).size() + (past["aa"] as Array).size() \
			+ int((h.get("bf", {}) as Dictionary).get(club, 0)) + int(h.get("aa", 0))


## Everything he won with us and led, to follow "He"; "" for nothing.
static func _won(id: String, p: Dictionary, club: String, past: Dictionary, ctx: Dictionary) -> String:
	var h: Dictionary = p.get("honours", {}) if p.get("honours") is Dictionary else {}
	var won := []
	for pair in [["brownlow", "Brownlow"], ["norm_smith", "Norm Smith"], ["coleman", "Coleman"]]:
		var ys: Array = (past[pair[0]] as Array) \
				+ CareerTale._award_years(ctx.get("honour_roll", []), id, pair[0])
		if not ys.is_empty():
			won.append("the %s %s" % [CareerTale._and_years(ys), str(pair[1]) + ("" if ys.size() == 1 else "s")])
	var bf := ((past["bf"] as Dictionary).get(club, []) as Array).size() + int((h.get("bf", {}) as Dictionary).get(club, 0))
	if bf > 0:
		won.append("%s%s" % [BestAndFairest.won_phrase(club, "our best and fairest"), _times(bf)])
	var out := []
	var aa := (past["aa"] as Array).size() + int(h.get("aa", 0))
	if aa > 0:
		out.append("made %s All-Australian side%s" % [MatchNotes.count_word(aa), "" if aa == 1 else "s"])
	var cap := int((h.get("captain", {}) as Dictionary).get(club, 0))
	if cap > 0:
		out.append("captained us for %s" % _years(cap))
	if won.is_empty():
		return _list(out)
	var first := "won " + _list(won)
	if won.size() > 1 and out.size() == 1:
		return "%s, and %s" % [first, out[0]]
	return _list([first] + out)


## The biggest lasting things you did, good or bad, in the order they happened:
## {"why", "y", "d"}, the reason in the record's own words.
static func _marks(id: String, ctx: Dictionary) -> Array:
	var by_why := {}
	var log := Opinion.reasons(ctx.get("relations", {}), Opinion.player_key(id))
	for i in log.size():
		var m: Dictionary = (log[i] as Dictionary).duplicate()
		var why := str(m.get("why", "")).strip_edges().trim_suffix(".")
		m["d"] = signi(int(m.get("d", 0))) * maxi(absi(int(m.get("d", 0))), int(STORY.get(why, 0)))
		if absi(int(m["d"])) < MARK or not why.begins_with("You ") \
				or (why.begins_with(GreatNumbers.GAVE) and why.contains(" old number ")):
			continue
		m["why"] = str(SAID.get(why, why))
		m["at"] = -i   # the log is newest first
		# The same thing done twice is said once, the time it cost most.
		if not by_why.has(why) or absi(int(m["d"])) > absi(int(by_why[why]["d"])):
			by_why[why] = m
	for r in Opinion.mods(ctx.get("relations", {}), Opinion.player_key(id)):
		var said := str(LIVE.get(str(r.get("k", "")), ""))
		var d := roundi(float(r.get("v", 0.0)) * Opinion.PER_POINT)
		if said == "" or d > -MARK or by_why.values().any(func(m): return _of_a_final(m) and int(m["y"]) == int(r["y"])):
			continue
		if not by_why.has(said) or d < int(by_why[said]["d"]):
			by_why[said] = {"why": said, "y": int(r["y"]), "d": d, "at": 1}
	var top := by_why.values()
	top.sort_custom(func(a, b):
		if absi(int(a["d"])) != absi(int(b["d"])):
			return absi(int(a["d"])) > absi(int(b["d"]))
		return int(a["at"]) > int(b["at"]))
	top = top.slice(0, MARKS)
	top.sort_custom(func(a, b): return int(a["y"]) * 100 + int(a["at"]) < int(b["y"]) * 100 + int(b["at"]))
	return top


## You and him: the years you coached him, what you did, one more season on your
## word, and how he left it with you.
static func _you(id: String, p: Dictionary, club: String, ours: Array, marks: Array, flags: Dictionary,
		band: String, ctx: Dictionary) -> Array:
	# His seasons with us, and the last one even if he never got a game in it.
	var his := {int(ctx.get("last_year", 0)): true}
	for s in ours:
		for y in range(int(s[1]), int(s[2]) + 1):
			his[y] = true
	var seasons := his.keys().filter(func(y): return str((ctx.get("coached", {}) as Dictionary).get(y, "")) == club).size()
	if seasons == 0:
		return []
	var out := [_line("coached", id, {"years": _years(seasons)})]
	for m in marks:
		var y := int(m["y"])
		var final := _of_a_final(m)
		var part := "mark"
		if final and (flags["played"] as Array).has(y):
			part = "mark_won"
		elif final and (flags["missed"] as Array).has(y):
			part = "mark_without"
		out.append(_line(part, id, {"did": m["why"], "year": y}))
	var hurt := marks.any(func(m): return int(m["d"]) < 0)
	var left := _line("left_%s%s" % [band, "_after" if hurt else ""], id, {})
	# What he got past is said with it; how he stood with you at the end closes it.
	var got_past := hurt and not band in ["wary", "lost"]
	if got_past:
		out.append(left)
	if bool(ctx.get("medical", false)):
		out.append(_line("end_medical", id, {}))
	elif p.has("talked_round") and int(p.get("play_on", 0)) == int(ctx.get("last_year", -1)):
		var lines: Array = Career.of(p).get("lines", [])
		if not lines.is_empty() and int(lines[-1][0]) == int(ctx["last_year"]) and str(lines[-1][1]) == club:
			out.append(_line("end_again", id, {"games": CareerTale._n(int(lines[-1][2]), "game")}))
	if not got_past:
		out.append(left)
	return out


static func _club(ctx: Dictionary, code: String) -> String:
	return str((ctx.get("club_name", func(c): return str(c)) as Callable).call(code))


static func _years(n: int) -> String:
	return "%s year%s" % [MatchNotes.count_word(n), "" if n == 1 else "s"]


## " twice", " six times", "" for once.
static func _times(n: int) -> String:
	return "" if n == 1 else (" twice" if n == 2 else " %s times" % MatchNotes.count_word(n))


static func _list(a: Array) -> String:
	if a.size() <= 1:
		return "".join(PackedStringArray(a))
	return "%s and %s" % [", ".join(PackedStringArray(a.slice(0, a.size() - 1))), str(a[-1])]


## One phrase of `part` with its facts in, the same one every time for the same
## man; "" for a part with nothing to say.
static func _line(part: String, id: String, f: Dictionary) -> String:
	var phrases: Array = (bank().get(part, {}) as Dictionary).get("coach", [])
	if phrases.is_empty():
		return ""
	return str(phrases[absi(hash("farewell|%s|%s" % [id, part])) % phrases.size()]).format(f)
