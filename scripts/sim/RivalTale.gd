class_name RivalTale
extends RefCounted
## A rival coach's career told as a story, a chapter for each club he has been senior coach of
## (director, 2027-01-01, "Yes" to three examples). Your own story is CoachTale.gd; this is every
## other senior coach's, told by name: where he had been, what he won and lost, what happened
## against you, and how it ended.
##
## Only what the save keeps: his stints, who sacked him, the honour roll's ladders and Grand Finals.
## Nothing is written to it, nothing is guessed, no clock and no dice. When the save can't say why he
## left a club, neither does the story.
##
## tell() returns [{"club", "from", "to" (0: still there), "lines": [String], "text"}], oldest first,
## [] for a coach with nothing to tell yet. The words are data/tales/rivals.json.
##
## ctx (context() builds it from GameState):
##   coach     his record, from GameState.coaches or the archive
##   roll      the honour roll
##   you       your clubs, oldest first: [{code, from, to (0: now), left}], only since you became this coach
##   start     your first season
##   boss      Callable(code, year) -> the club's senior coach that season, "" for you or nobody known
##   club_name Callable(code) -> the club as a sentence says it

const FILE := "res://data/tales/rivals.json"
## The most sentences in a chapter.
const MAX_LINES := 6
## Seasons as an assistant between two senior jobs worth saying.
const LONG_WAIT := 4
## A list of years longer than this is only counted.
const MOST_YEARS := 4
## Lost Grand Finals that make a man still without a flag worth saying so.
const STILL_WAITING := 2
## What goes first when a chapter has too much to say.
const WEIGHT := {"coty": 1, "last": 2, "high": 2, "finals": 3, "never_low": 3, "first_pos": 3, "under_you": 4, "top": 4, "played": 2, "turn": 5}

static var _bank: Dictionary = {}


## The phrases, loaded once, in the shape CareerTale.validate checks.
static func bank() -> Dictionary:
	if _bank.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(FILE))
		if parsed is Dictionary:
			_bank = parsed
	return _bank


## The story's context for coach `c` from the running career.
static func context(c: Dictionary) -> Dictionary:
	var gs = GameState
	var since := Heirs.since(gs)
	var you := []
	for s in ClubMoves.record(gs)["clubs"]:
		if int(s["to"]) == 0 or int(s["to"]) >= since:
			you.append({"code": str(s["code"]), "from": maxi(int(s["from"]), since), "to": int(s["to"]), "left": str(s["why"])})
	return {"coach": c, "roll": gs.honour_roll, "you": you, "start": int(you[0]["from"]) if not you.is_empty() else 0,
			"boss": func(code, year): return boss(gs, str(code), int(year)), "club_name": func(code): return ClubEras.said(str(code))}


## Who coached `code` in `year` by the coaches' own records, "" for you or nobody known.
static func boss(gs, code: String, year: int) -> String:
	for book in [gs.coaches, gs.coach_archive]:
		for cid in book:
			for s in (book[cid] as Dictionary).get("stints", []):
				if str(s[0]) == code and str(s[1]) == "SC" and int(s[2]) <= year and (int(s[3]) == 0 or int(s[3]) >= year):
					return GameDB.player_display_name(book[cid])
	return ""


## The story of `c` as the game stands.
static func of(c: Dictionary) -> Array:
	return tell(context(c))


## "2033 to 2041", "2044", or "2033 on" while he is still there.
static func span(chapter: Dictionary) -> String:
	return CoachTale.span(chapter)


static func tell(ctx: Dictionary) -> Array:
	var out := []
	var told := false
	for ch in _chapters(ctx):
		var beats := _open(ch, ctx)
		beats.append_array(_results(ch, ctx))
		beats.append_array(_turns(ch, ctx))
		beats.append_array(_ending(ch, ctx))
		told = told or not (ch["seasons"] as Array).is_empty() or not (ch["aside"] as Array).is_empty()
		var lines := _say(_fit(beats), str(ch["name"]), Coaches.pronouns(ctx["coach"]))
		if not lines.is_empty():
			out.append({"club": ch["club"], "from": ch["from"], "to": ch["to"], "lines": lines, "text": " ".join(PackedStringArray(lines))})
	return out if told else []


# ---------------------------------------------------------------------------
# His career, cut up
# ---------------------------------------------------------------------------
## His stints as they were worked: one job kept is one stint, and a job he was signed for and never
## started is marked "aside".
static func _stints(c: Dictionary) -> Array:
	var out := []
	for s in c.get("stints", []):
		var st := {"club": str(s[0]), "job": str(s[1]), "from": int(s[2]), "to": int(s[3]), "aside": int(s[3]) > 0 and int(s[3]) < int(s[2])}
		if not out.is_empty() and not st["aside"] and not out[-1]["aside"] and out[-1]["club"] == st["club"] and out[-1]["job"] == st["job"] \
				and int(out[-1]["to"]) == int(st["from"]) - 1:
			out[-1]["to"] = st["to"]
			continue
		out.append(st)
	return out


## A chapter for each senior job: {club, from, to, name (his surname), seasons, before (the jobs since his
## last senior one), aside (senior jobs he never started, just before; later: the same, since), after (the jobs until his next
## senior one), bows_out (he retired from it), first (he had not been a senior coach), last (he has not been one since), here (he had
## the job before the first season the save knows)}.
static func _chapters(ctx: Dictionary) -> Array:
	var full := GameDB.player_display_name(ctx["coach"])
	var name := full.substr(full.find(" ") + 1) if full.contains(" ") else full
	var out := []
	var before := []
	var aside := []
	var known := 0   # the first season the save knows
	for e in ctx["roll"]:
		if e is Dictionary and (known == 0 or int(e.get("year", 0)) < known):
			known = int(e.get("year", 0))
	for st in _stints(ctx["coach"]):
		if st["job"] != "SC":
			before.append(st)
			if not out.is_empty():
				out[-1]["after"].append(st)
			continue
		if st["aside"]:
			aside.append(st)
			continue
		if not out.is_empty():
			out[-1]["last"] = false
			out[-1]["next"] = st
		out.append({"club": st["club"], "from": st["from"], "to": st["to"], "name": name, "his": Coaches.pronouns(ctx["coach"])["his"], "seasons": _seasons(ctx, st), "before": before,
				"aside": aside, "after": [], "first": out.is_empty(), "last": true, "next": {},
				"here": int(st["from"]) < known})
		before = []
		aside = []
	if not out.is_empty():
		out[-1]["later"] = aside
	for ch in out:
		ch["bows_out"] = ch["last"] and (ch["after"] as Array).is_empty() and int(ch["to"]) > 0 and retired(ctx["coach"], int(ch["to"]))
	return out


## The seasons he finished at `st`'s club: {y, pos, of, flag, lost, opp, yours (the other side in the
## Grand Final was your club), finals}.
static func _seasons(ctx: Dictionary, st: Dictionary) -> Array:
	var out := []
	var code := str(st["club"])
	for e in ctx["roll"]:
		if not (e is Dictionary):
			continue
		var y := int(e.get("year", 0))
		if y < int(st["from"]) or (int(st["to"]) > 0 and y > int(st["to"])):
			continue
		var order: Array = e.get("ladder_order", [])
		var flag := str(e.get("premier", "")) == code
		var lost := str(e.get("runner_up", "")) == code
		var opp := str(e.get("runner_up" if flag else "premier", "")) if flag or lost else ""
		out.append({"y": y, "pos": order.find(code) + 1, "of": order.size(), "flag": flag, "lost": lost, "opp": opp,
				"yours": opp != "" and _yours(ctx, opp, y), "finals": flag or lost or (e.get("finalists", []) as Array).has(code), "known": e.has("finalists")})
	out.sort_custom(func(a, b): return int(a["y"]) < int(b["y"]))
	return out


## `code` was your club in `y`.
static func _yours(ctx: Dictionary, code: String, y: int) -> bool:
	return (ctx["you"] as Array).any(func(s): return str(s["code"]) == code and int(s["from"]) <= y and (int(s["to"]) == 0 or int(s["to"]) >= y))


## Where `code` finished in `y`, 0 when the save can't say.
static func _place(ctx: Dictionary, code: String, y: int) -> int:
	for e in ctx["roll"]:
		if e is Dictionary and int(e.get("year", 0)) == y:
			return (e.get("ladder_order", []) as Array).find(code) + 1
	return 0


# ---------------------------------------------------------------------------
# How he got the job
# ---------------------------------------------------------------------------
static func _open(ch: Dictionary, ctx: Dictionary) -> Array:
	var said: Callable = ctx["club_name"]
	var club := str(said.call(ch["club"]))
	var from := int(ch["from"])
	var f := {"club": club, "name": ch["name"], "year": from}
	if ch["here"]:
		if int(ch["to"]) > 0 and int(ch["to"]) < int(ctx["start"]):
			var out := [_beat("here_gone", f)]
			for s in ctx["you"]:
				if str(s["code"]) == ch["club"] and int(s["from"]) == int(ctx["start"]) and int(ch["to"]) == int(s["from"]) - 1:
					out = [_beat("here_yours", {"club": club, "name": ch["name"], "year": int(s["from"])})]
			return out
		return [_beat("here", {"club": club, "name": ch["name"], "year": int(ctx["start"])})]
	var beats := []
	var played: Dictionary = ctx["coach"].get("played", {})
	if ch["first"] and int(played.get("games", 0)) > 0:
		var at: Array = played.get("stints", [])
		var one := at.size() == 1
		beats.append(_beat("played_one" if one else "played", {"name": ch["name"], "games": _count(int(played["games"]), "game"),
				"old": str(said.call(str(at[0][0]))) if one else ""}, "played"))
	var aside: Dictionary = ch["aside"][-1] if not (ch["aside"] as Array).is_empty() else {}
	# The club he was first signed by, when it then hired you instead.
	var signed := str(said.call(aside["club"])) if not aside.is_empty() else club
	var at_year := int(aside["from"]) if not aside.is_empty() else from
	var jobs: Array = ch["before"]
	var n := 0
	var clubs := {}
	for j in jobs:
		n += int(j["to"]) - int(j["from"]) + 1 if int(j["to"]) > 0 else 0
		clubs[j["club"]] = true
	var g := {"club": signed, "year": at_year, "name": ch["name"], "seasons": _count(n, "season"), "clubs": _count(clubs.size(), "different club")}
	var was := _place(ctx, ch["club"], from - 1) if aside.is_empty() else 0
	var was_said := false
	if n > 0 and (ch["first"] or n >= LONG_WAIT):
		var how := "assistant_clubs"
		if clubs.size() == 1:
			g["old"] = str(said.call(jobs[0]["club"]))
			how = "assistant_one"
			if jobs[-1]["club"] == (aside["club"] if not aside.is_empty() else ch["club"]):
				how = "assistant_same"
				if jobs.size() == 1:
					g["owner"] = CopyRules.possessive(signed)
					g["job"] = _job(jobs[0]["job"])
					how = "assistant_same_job"
		beats.append(_beat(how + ("" if ch["first"] else "_again"), g, "open"))
	elif was > 0:
		f["was"] = Almanac.ordinal(was)
		beats.append(_beat("made_was" + _how_high(ctx, ch["club"], from - 1), f, "open"))
		was_said = true
	else:
		beats.append(_beat("made", g, "open"))
	var yours := _under_you(jobs, ctx)
	if not yours.is_empty():
		beats.append(_beat("under_you" if yours[1] != yours[2] else "under_you_one", {"name": ch["name"], "who": "", "old": str(said.call(yours[0])),
				"from": yours[1], "to": yours[2]}, "under_you"))
	if not aside.is_empty():
		beats.append(_beat("aside" if _yours(ctx, aside["club"], int(aside["from"])) else "aside_bare", {"name": ch["name"], "who": "", "club": signed}, "aside"))
	for s in ctx["you"]:
		if str(s["code"]) == ch["club"] and int(s["to"]) == from - 1 and int(s["to"]) > 0:
			beats.append(_beat(("your_job_sacked" if str(s["left"]) == "sacked" else "your_job") + ("" if aside.is_empty() else "_aside"), f, "your_job"))
			if aside.is_empty():
				# That says who made him coach: the plain line for it goes.
				beats = beats.filter(func(b): return not str(b["phrase"]).begins_with("made"))
				was_said = false
			break
	ch["was"] = 0 if was_said else was
	return beats


## How a club finished when its place alone would say less: "_flag", "_top", "_last", else "".
static func _how_high(ctx: Dictionary, code: String, y: int) -> String:
	for e in ctx["roll"]:
		if e is Dictionary and int(e.get("year", 0)) == y:
			var order: Array = e.get("ladder_order", [])
			if str(e.get("premier", "")) == code:
				return "_flag"
			if not order.is_empty() and str(order[0]) == code:
				return "_top"
			if not order.is_empty() and str(order[-1]) == code:
				return "_last"
	return ""


## The jobs he had on your staff: [club, first season, last season] of the last of them, [] for none.
static func _under_you(jobs: Array, ctx: Dictionary) -> Array:
	var out := []
	for j in jobs:
		for s in ctx["you"]:
			if str(s["code"]) != j["club"] or int(j["to"]) == 0:
				continue
			var a := maxi(int(j["from"]), int(s["from"]))
			var b := mini(int(j["to"]), int(s["to"])) if int(s["to"]) > 0 else int(j["to"])
			if a <= b:
				out = [j["club"], out[1] if not out.is_empty() and out[0] == j["club"] and int(out[2]) == a - 1 else a, b]
	return out


# ---------------------------------------------------------------------------
# What he won and lost
# ---------------------------------------------------------------------------
static func _results(ch: Dictionary, ctx: Dictionary) -> Array:
	var ss: Array = ch["seasons"]
	if ss.is_empty():
		return []
	var beats := []
	var said: Callable = ctx["club_name"]
	var n := ss.size()
	var f := {"club": str(said.call(ch["club"])), "name": ch["name"], "who": "", "they": "", "n": _word(n), "all": _all(ch), "of": _of(ch)}
	var won := ss.filter(func(s): return s["flag"])
	var lost := ss.filter(func(s): return s["lost"])
	var gfs := won.size() + lost.size()
	var fresh: bool = not ch["here"]
	var every := gfs == n and n >= 3
	# The first season, when it was a Grand Final.
	if fresh and ss[0]["flag"] and not ss[0]["yours"]:
		beats.append(_beat("first_flag_all" if every else "first_flag", f, "first"))
	elif every:
		beats.append(_beat("every_gf", f, "every"))
	if fresh and ss[0]["lost"] and not ss[0]["yours"]:
		var g := f.duplicate()
		g["opp"] = str(said.call(ss[0]["opp"]))
		var high := _how_high(ctx, ch["club"], int(ch["from"]) - 1)
		if int(ch["was"]) > 0:
			g["was"] = Almanac.ordinal(int(ch["was"]))
		beats.append(_beat("first_lost" if int(ch["was"]) == 0 or high in ["_flag", "_top"] else "first_lost_was" + high, g, "first"))
	elif fresh and n > 1 and gfs > 0 and not ss[0]["flag"] and not ss[0]["finals"] and ss[0]["known"] and int(ss[0]["pos"]) > 0:
		beats.append(_beat("first_pos", _with(f, {"pos": _finished(ss[0])}), "first_pos"))
	beats.append_array(_flags(ch, ctx, won, f))
	beats.append_array(_losses(ch, ctx, lost, won, f))
	var placed := ss.filter(func(s): return int(s["pos"]) > 0)
	if placed.is_empty():
		return beats
	var worst: Dictionary = placed[0]
	for s in placed:
		worst = s if int(s["pos"]) > int(worst["pos"]) else worst
	var tops := placed.filter(func(s): return int(s["pos"]) == 1 and not s["flag"] and not s["lost"])
	if not tops.is_empty():
		beats.append(_beat("top", _with(f, {"years": _years(tops)}), "top"))
	if gfs == 0 and tops.is_empty():
		beats.append_array(_quiet(ch, placed, f))
	elif fresh and n >= 4 and not every and int(worst["pos"]) <= 4:
		beats.append(_beat("never_low" if int(ch["to"]) > 0 else "never_low_now", _with(f, {"pos": Almanac.ordinal(int(worst["pos"]))}), "never_low"))
	# The ending says where they finished in his last season.
	var lasts := placed.filter(func(s): return int(s["pos"]) == int(s["of"]) and int(s["y"]) != int(ch["to"]))
	if beats.any(func(b): return b["kind"] == "first_pos"):
		lasts = lasts.filter(func(s): return s != ss[0])
	if not lasts.is_empty() and n > 1:
		beats.append(_beat("last", _with(f, {"years": _years(lasts)}), "last"))
	var coty: Array = (ctx["coach"].get("coty", []) as Array).filter(func(y): return ss.any(func(s): return int(s["y"]) == int(y)))
	if not coty.is_empty():
		beats.append(_beat("coty", _with(f, {"years": CoachTale._and(coty.map(func(y): return str(int(y))))}), "coty"))
	return beats


static func _flags(ch: Dictionary, ctx: Dictionary, won: Array, f: Dictionary) -> Array:
	if won.is_empty():
		return []
	var said: Callable = ctx["club_name"]
	var beats := []
	var yours := won.filter(func(s): return s["yours"])
	if won.size() > 1:
		beats.append(_beat(("flags" if won.size() <= MOST_YEARS else "flags_many") + ("_now" if int(ch["to"]) == 0 else ""), _with(f, {"k": _word(won.size()), "years": _years(won)}), "flags"))
		if not yours.is_empty():
			var beat := "flags_you" if yours.size() > 1 else "flags_you_one"
			beats.append(_beat(beat, _with(f, {"years": _years(yours), "yours": _your(ctx, yours[0])}), "flags_you"))
		return beats
	var s: Dictionary = won[0]
	var g := _with(f, {"year": s["y"], "owner": CopyRules.possessive(str(ch["name"])), "bare": _bare(f["club"])})
	if s["yours"]:
		return [_beat("flag_you", _with(g, {"yours": _your(ctx, s)}), "flags")]
	if not ch["here"] and s == ch["seasons"][0]:
		return []   # said already
	if s["opp"] == "":
		return [_beat("flag_bare", g, "flags")]
	g["opp"] = str(said.call(s["opp"]))
	return [_beat("flag_sacked_him" if _sacked_before(ctx, s["opp"], int(s["y"])) else "flag", g, "flags")]


static func _losses(ch: Dictionary, ctx: Dictionary, lost: Array, won: Array, f: Dictionary) -> Array:
	if lost.is_empty():
		return []
	var said: Callable = ctx["club_name"]
	var beats := []
	var yours := lost.filter(func(s): return s["yours"])
	var g := _with(f, {"owner": CopyRules.possessive(str(ch["name"])), "bare": _bare(f["club"]), "k": _word(lost.size()), "years": _years(lost)})
	var now := int(ch["to"]) == 0
	if yours.size() == lost.size():
		var one := yours.all(func(s): return s["opp"] == yours[0]["opp"])
		g["yours"] = _your(ctx, yours[0])
		if lost.size() == 1:
			return [_beat("lost_you", _with(g, {"year": lost[0]["y"]}), "lost")]
		g["times"] = "both times" if lost.size() == 2 else "every time"
		return [_beat(("lost_yous" if won.size() < lost.size() else "lost_yous_only") if one else "lost_yous_clubs", g, "lost")]
	if lost.size() == 1:
		if not ch["here"] and lost[0] == ch["seasons"][0]:
			return []   # said already
		g["year"] = lost[0]["y"]
		g["opp"] = str(said.call(lost[0]["opp"]))
		return [_beat("lost_sacked_him" if _sacked_before(ctx, lost[0]["opp"], int(lost[0]["y"])) else "lost", g, "lost")]
	var by := {}
	for s in lost:
		by[s["opp"]] = int(by.get(s["opp"], 0)) + 1
	g["opp"] = str(said.call(lost[0]["opp"]))
	g["won_all"] = "won both" if lost.size() == 2 else "won all %s" % _word(lost.size())
	var how := "losts_one" if by.size() == 1 else ("losts" if lost.size() <= MOST_YEARS else "losts_many")
	beats.append(_beat(how + ("_now" if now else ""), g, "lost"))
	if by.size() == 1:
		beats.append_array(_same_man(ctx, lost, g))
	if not yours.is_empty():
		beats.append(_beat("losts_you" if yours.size() > 1 else "losts_you_one", _with(g, {"years": _years(yours), "yours": _your(ctx, yours[0])}), "lost_you"))
	return beats


## The coach who beat him in most of his lost Grand Finals, when it was one club every time.
static func _same_man(ctx: Dictionary, lost: Array, g: Dictionary) -> Array:
	var men := {}
	for s in lost:
		var who := str((ctx["boss"] as Callable).call(s["opp"], s["y"]))
		if who != "":
			men[who] = int(men.get(who, 0)) + 1
	for who in men:
		if int(men[who]) < 2 or int(men[who]) * 2 < lost.size():
			continue
		var of := "both of them" if lost.size() == 2 else ("all of them" if int(men[who]) == lost.size() else "%s of them" % _word(int(men[who])))
		return [_beat("same_man", _with(g, {"man": who, "times": of}), "same_man")]
	return []


## A chapter without a Grand Final: how often they made the finals, or how high they got.
static func _quiet(ch: Dictionary, placed: Array, f: Dictionary) -> Array:
	var n := placed.size()
	if not placed.all(func(s): return s["known"]):
		return []
	var made := placed.filter(func(s): return s["finals"])
	var best: Dictionary = placed[0]
	for s in placed:
		best = s if int(s["pos"]) < int(best["pos"]) else best
	if n == 1:
		if int(ch["to"]) == int(placed[0]["y"]) and not ch["bows_out"]:
			return []   # the ending says it
		return [_beat("only_season", _with(f, {"pos": _finished(best), "year": best["y"]}), "finals")]
	if made.is_empty():
		return [_beat("finals_none_here" if ch["here"] else ("finals_none" if int(ch["to"]) > 0 else "finals_none_now"), f, "finals")]
	if made.size() == n:
		return [_beat("finals_all", f, "finals")]
	var beats := [_beat("finals_some", _with(f, {"k": _word(made.size())}), "finals")]
	# The ending says it when it was his last season there.
	if int(best["pos"]) > 1 and int(best["y"]) != int(ch["to"]):
		beats.append(_beat("high", _with(f, {"pos": Almanac.ordinal(int(best["pos"])), "year": best["y"]}), "high"))
	return beats


# ---------------------------------------------------------------------------
# How it ended
# ---------------------------------------------------------------------------
static func _ending(ch: Dictionary, ctx: Dictionary) -> Array:
	var c: Dictionary = ctx["coach"]
	var said: Callable = ctx["club_name"]
	var ss: Array = ch["seasons"]
	var club := str(said.call(ch["club"]))
	var f := {"club": club, "name": ch["name"], "who": "", "they": "", "year": int(ch["to"])}
	if int(ch["to"]) == 0:
		var flags := 0
		var lost := 0
		for x in _chapters(ctx):
			flags += (x["seasons"] as Array).filter(func(s): return s["flag"]).size()
			lost += (x["seasons"] as Array).filter(func(s): return s["lost"]).size()
		return [_beat("waiting", f, "end")] if flags == 0 and lost >= STILL_WAITING else []
	if ch["here"] and ss.is_empty():
		return _after(ch, ctx, f)
	var y := int(ch["to"])
	var last: Dictionary = ss[-1] if not ss.is_empty() and int(ss[-1]["y"]) == y else {}
	var pos := int(last.get("pos", 0))
	if pos > 0:
		f["pos"] = _finished(last)
		if f["pos"] == "last" and ss.any(func(s): return s != last and int(s["pos"]) == int(s["of"])):
			f["pos"] = "last again"
	var gf: bool = bool(last.get("flag", false)) or bool(last.get("lost", false))
	var you_next: bool = (ctx["you"] as Array).any(func(s): return str(s["code"]) == ch["club"] and int(s["from"]) == y + 1)
	var how := ""
	if ch["bows_out"]:
		how = "end_retired"
		if last.get("flag", false):
			how = "end_retired_flag" if ss.filter(func(s): return s["flag"]).size() > 1 else "end_retired_then"
		return [_beat(how, f, "end")]
	if int((c.get("sacked_by", {}) as Dictionary).get(ch["club"], 0)) == y:
		how = "end_sacked"
		var flag := 0
		var flags := 0
		for s in ss:
			flag = int(s["y"]) if s["flag"] else flag
			flags += 1 if s["flag"] else 0
		if gf or pos == 0:
			how = "end_sacked_bare"
		elif flag > 0:
			f["ago"] = "a year" if y - flag == 1 else "%s years" % _word(y - flag)
			how = "end_sacked_flag" if flags == 1 else "end_sacked_flags"
		elif ss.size() >= 2 and ss.all(func(s): return s["finals"] and not s["lost"] and int(s["pos"]) > 1):
			how = "end_sacked_anyway"
	elif _let_go(c, ch["club"]) == y:
		how = "end_not_renewed" if pos > 0 and not gf else "end_not_renewed_bare"
	var out := []
	if how != "":
		out.append(_beat(how + ("_you" if you_next else ""), f, "end"))
	elif you_next:
		out.append(_beat("end_you", _with(f, {"next": y + 1}), "end"))
	var next := _after(ch, ctx, f)
	# Nothing says why he went: where they finished, and where he was next.
	if out.is_empty() and pos > 0 and not gf:
		if not next.is_empty() and next[0]["phrase"] in ["next_job", "next_yours"]:
			next[0]["facts"]["pos"] = f["pos"]
			next[0]["facts"]["last"] = y
			next[0]["phrase"] += "_pos"
		else:
			out.append(_beat("end_pos", _with(f, {"whose": CopyRules.possessive(str(ch["name"]))}), "end"))
	return out + next


## Where he went when he was no longer a senior coach.
static func _after(ch: Dictionary, ctx: Dictionary, f: Dictionary) -> Array:
	var out := _jobs_after(ch, ctx, f)
	for st in ch.get("later", []):
		if _yours(ctx, st["club"], int(st["from"])):
			out.append(_beat("aside_later", _with(f, {"club": str((ctx["club_name"] as Callable).call(st["club"])), "year": int(st["from"])}), "aside"))
	return out


static func _jobs_after(ch: Dictionary, ctx: Dictionary, f: Dictionary) -> Array:
	var c: Dictionary = ctx["coach"]
	var jobs: Array = ch["after"]
	var said: Callable = ctx["club_name"]
	if jobs.is_empty():
		if not ch["last"] or int(ch["to"]) == 0:
			return []
		if c.has("left"):
			return [_beat("no_job", f, "after")] if c.has("retired") and not bool(c["retired"]) else []
		return [_beat("no_job_now", f, "after")] if str(c.get("status", "")) != "club" and not (ctx["roll"] as Array).is_empty() \
				and int(ctx["roll"][-1].get("year", 0)) > int(ch["to"]) else []
	var j: Dictionary = jobs[0]
	var out := []
	if not ch["last"] or jobs.size() == 1:
		out.append(_job_beat("next", j, ctx, f))
	else:
		var clubs := {}
		for x in jobs:
			clubs[x["club"]] = true
		var end: Dictionary = jobs[-1]
		if int(end["to"]) == 0:
			var b := _job_beat("now", end, ctx, f)
			if clubs.size() == 1:
				b["phrase"] = "now_same_yours" if _yours(ctx, end["club"], int(end["from"])) else "now_same"
				return [_job_beat("next", j, ctx, f), b] if str(j["job"]) != str(end["job"]) else [_job_beat("next", j, ctx, f)]
			out.append(_beat("since", _with(f, {"clubs": _count(clubs.size(), "club")}), "after"))
			var back := int((c.get("sacked_by", {}) as Dictionary).get(end["club"], 0))
			if back > 0 and not _yours(ctx, end["club"], int(end["from"])):
				b["phrase"] = "now_back"
				b["facts"]["back"] = back
			out.append(b)
			return out
		out.append(_beat("until_one" if clubs.size() == 1 else "until", _with(f, {"clubs": _count(clubs.size(), "club"), "old": str(said.call(j["club"])),
				"last": int(end["to"])}), "after"))
	if ch["last"] and int(jobs[-1]["to"]) > 0 and retired(c, int(jobs[-1]["to"])):
		out.append(_beat("end_retired", _with(f, {"year": int(jobs[-1]["to"])}), "end"))
	return out


static func _job_beat(phrase: String, j: Dictionary, ctx: Dictionary, f: Dictionary) -> Dictionary:
	var club := str((ctx["club_name"] as Callable).call(j["club"]))
	var mine := _yours(ctx, j["club"], int(j["from"]))
	return _beat(phrase + ("_yours" if mine else "_job"), _with(f, {"next": int(j["from"]), "to": club, "owner": CopyRules.possessive(club),
			"job": _job(j["job"])}), "after")


## He retired from the job that ended in `y`. An archive from before that was kept still shows it: a coach
## out of work is not put away for years (CoachMarket.UNEMPLOYED_YEARS), a retired one is at once.
static func retired(c: Dictionary, y: int) -> bool:
	if c.has("retired") and not bool(c["retired"]):
		return false
	if c.has("left"):
		return int(c["left"]) == y + 1
	return str(c.get("status", "")) == "retired"


## The season after which `club` let his contract run out, 0 for never.
static func _let_go(c: Dictionary, club: String) -> int:
	var by = c.get("not_renewed_by", {})
	return int((by as Dictionary).get(club, 0)) if by is Dictionary else 0


## `club` had sacked him before season `y`.
static func _sacked_before(ctx: Dictionary, club: String, y: int) -> bool:
	var at := int((ctx["coach"].get("sacked_by", {}) as Dictionary).get(club, 0))
	return at > 0 and at < y


## How what happened to him changed the way he treats his players (CoachTurns): the last two times.
static func _turns(ch: Dictionary, ctx: Dictionary) -> Array:
	var said: Callable = ctx["club_name"]
	return CoachTurns.at_club(ctx["coach"], str(ch["club"]), int(ch["from"]), int(ch["to"])).slice(-2).map(func(e):
		var f := {"club": str(said.call(ch["club"])), "name": ch["name"], "who": "", "him": "", "year": int(e["y"])}
		if e.has("years"):
			f["one"] = int(e["years"][0])
			f["two"] = int(e["years"][1])
		if e.has("left"):
			f["left"] = CoachTurns.of_them(e["left"])
		if e.has("from"):
			f["old"] = str(said.call(e["from"]))
			f["owner"] = CopyRules.possessive(f["old"])
			f["when"] = int(e["when"])
			f["at"] = "Back at" if str(e["from"]) == str(ch["club"]) else "At"
		return _beat("turn_" + str(e["k"]), f, "turn"))


# ---------------------------------------------------------------------------
# Words
# ---------------------------------------------------------------------------
static func _beat(phrase: String, facts: Dictionary, kind := "") -> Dictionary:
	return {"phrase": phrase, "facts": facts.duplicate(), "kind": kind if kind != "" else phrase}


static func _with(f: Dictionary, more: Dictionary) -> Dictionary:
	var out := f.duplicate()
	out.merge(more, true)
	return out


## No more than MAX_LINES, the least of them left out first.
static func _fit(beats: Array) -> Array:
	var out := beats.duplicate()
	while out.size() > MAX_LINES:
		var at := -1
		for i in out.size():
			if WEIGHT.has(out[i]["kind"]) and (at < 0 or int(WEIGHT[out[i]["kind"]]) < int(WEIGHT[out[at]["kind"]])):
				at = i
		if at < 0:
			break
		out.remove_at(at)
	return out


## The sentences. He is "He" only straight after a sentence about him that names no other man, and the
## club is "They" only straight after a sentence that starts with it: otherwise both are named.
static func _say(beats: Array, name: String, words_for: Dictionary) -> Array:
	var angles: Dictionary = bank().get("angles", {})
	var out := []
	var him := false
	var them := false
	for b in beats:
		var def: Dictionary = angles.get(b["phrase"], {})
		if def.is_empty():
			push_error("RivalTale: no words for %s" % b["phrase"])
			continue
		var words := str(def["coach"][0])
		var slots := {}
		for s in def["slots"]:
			slots[s] = str(b["facts"].get(s, ""))
		if slots.has("who"):
			slots["who"] = str(words_for["he"]) if him else name
		for k in ["him", "his"]:
			if slots.has(k):
				slots[k] = str(words_for[k])
		if slots.has("they"):
			slots["they"] = "they" if them else str(b["facts"]["club"])
		var said := words.format(slots)
		out.append(said.substr(0, 1).to_upper() + said.substr(1))
		him = (words.contains("{name}") or words.contains("{who}")) and not words.contains("{man}")
		them = words.begins_with("{club}") or words.begins_with("{they}")
	return out


## Your club in a Grand Final, as "your Fremantle".
static func _your(ctx: Dictionary, s: Dictionary) -> String:
	return "your " + _bare(str((ctx["club_name"] as Callable).call(s["opp"])))


## A club without its "the": "Western Bulldogs".
static func _bare(club: String) -> String:
	return club.trim_prefix("the ")


static func _years(ss: Array) -> String:
	return CoachTale._and(ss.map(func(s): return str(s["y"])))


## Every season of a chapter: "all three of his seasons", or the ones the save knows of a job he had before you.
static func _all(ch: Dictionary) -> String:
	var ss: Array = ch["seasons"]
	if ch["here"]:
		if ss.size() == 2:
			return "both %d and %d" % [int(ss[0]["y"]), int(ss[1]["y"])]
		return "every season from %d to %d" % [int(ss[0]["y"]), int(ss[-1]["y"])]
	return ("both of %s seasons" % ch["his"] if ss.size() == 2 else "all %s of %s seasons" % [_word(ss.size()), ch["his"]]) + (" so far" if int(ch["to"]) == 0 else "")


static func _of(ch: Dictionary) -> String:
	var ss: Array = ch["seasons"]
	if ch["here"]:
		return "the %s seasons from %d to %d" % [_word(ss.size()), int(ss[0]["y"]), int(ss[-1]["y"])]
	return "%s %s seasons%s" % [ch["his"], _word(ss.size()), " so far" if int(ch["to"]) == 0 else ""]


## Where a club finished that season: "last", or its place.
static func _finished(s: Dictionary) -> String:
	return "last" if int(s["pos"]) == int(s["of"]) else Almanac.ordinal(int(s["pos"]))


## His job as it is said: "midfield and ruck coach".
static func _job(job: String) -> String:
	return Coaches.job_name(job).replace("&", "and")


## A count in words up to ten, in figures after.
static func _word(n: int) -> String:
	return DraftClasses.count_word(n) if n <= 10 else str(n)


static func _count(n: int, noun: String) -> String:
	return "%s %s%s" % [_word(n), noun, "" if n == 1 else "s"]
