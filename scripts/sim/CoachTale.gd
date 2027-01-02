class_name CoachTale
extends RefCounted
## Your coaching career told as a story in short chapters (story idea "Your
## story"; director 2026-12-30: "Story is the most important part"). The coach's
## own version of the player's career story (CareerTale.gd) and the season's
## (SeasonTale.gd), on the same three layers: _facts proves the beats, _choose
## keeps the strongest, _say writes each from the phrase bank
## (data/tales/coach.json).
##
## Only what the save really keeps. Nothing is written to it, nothing is
## guessed, no clock and no dice: one save always tells one story, and a coach
## with nothing to tell yet gets none.
##
## A chapter is a spell at one club. A long spell is cut after a flag, unless
## the next season brought another, and after a lost Grand Final, unless you were
## back the next year. More than MAX_CHAPTERS, and the two
## quietest neighbours at one club become one.
##
## tell() returns [{"title", "club", "from", "to" (0: still there), "text",
## "beats": [{"text", "angle", "year", "facts"}]}], oldest first. Every number
## and name in a sentence is one of its facts.
##
## ctx (context() builds it from GameState):
##   clubs      your clubs, oldest first: {code, from, to (0: now), came, left}
##   roll       the honour roll (every season, yours and the ones without you)
##   verdicts   the board's history: [{year, verdict, met, ...}]
##   left       Departures' store
##   nemesis    the coach who missed out on your job and what came of it (Nemesis.tale), {} for none
##   state      your state league seasons: [{year, club, league, premier, ...}]
##   year       the season now
##   over       your coaching career is over
##   retired    the year you retired, 0 if you did not
##   coty       the years you were Coach of the Year
##   drafted    Callable(id) -> [year, pick, kind] when you drafted him, else []
##   player     Callable(id) -> his name, "" when the save can no longer name him
##   club_name  Callable(code) -> the club's name

## The phrases file.
const FILE := "res://data/tales/coach.json"
## The most chapters told.
const MAX_CHAPTERS := 8
## The most sentences in a chapter, its opening and its ending included.
const MAX_SENTENCES := 5
## Ladder places between two seasons worth calling a climb or a slide.
const LADDER_SWING := 6
## Seasons without finals on end worth a sentence.
const MISSED := 4
## Seasons after you left that your old club's flag still stings.
const STILL_STINGS := 5
## A player's games or honours are never weighed here: only what he won.
## The awards told, strongest first: [honour roll key, name, weight].
const AWARDS := [["brownlow", "the Brownlow", 9.0], ["norm_smith", "the Norm Smith", 7.5],
		["coleman", "the Coleman", 7.0], ["rising_star", "the Rising Star", 5.0]]
## How much each angle matters when there is more to say than room.
const WEIGHT := {"open": 20.0, "end": 20.0, "flag": 10.0, "gf_lost": 7.0, "flag_without_you": 8.5,
		"spoon": 5.5, "climb": 5.0, "slide": 5.0, "missed": 5.5, "warned": 6.0, "coty": 5.0, "made_it": 7.0,
		"got_away": 7.0, "asked_out": 5.5, "best": 4.0, "nem_over": 5.2, "nem_heir": 5.2, "nem_yours": 8.0, "nem_settled": 6.5, "nem_count": 7.2}

## The final a season ended in, by its tag.
const OUT := {"WC": "a wildcard final", "EF": "an elimination final", "QF": "a qualifying final",
		"SF": "a semi-final", "PF": "a preliminary final", "GF": "the Grand Final"}

static var _bank: Dictionary = {}


## The phrase bank's angles, loaded once. The same shape as the career story's
## bank, so CareerTale.validate checks it. The chapter titles sit beside it.
static func bank() -> Dictionary:
	if _bank.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(FILE))
		if parsed is Dictionary:
			_bank = parsed
	return _bank


## The story's context from the running career.
static func context() -> Dictionary:
	var gs = GameState
	var st := ClubArcs._st(gs)
	var clubs := []
	var rec: Array = ClubMoves.record(gs)["clubs"]
	var kept: Array = st["coach"]["clubs"]
	for i in rec.size():
		var came := str(kept[i].get("why", "")) if i < kept.size() else ""
		clubs.append({"code": str(rec[i]["code"]), "from": int(rec[i]["from"]), "to": int(rec[i]["to"]),
				"came": came, "left": str(rec[i]["why"])})
	return {"clubs": clubs, "roll": gs.honour_roll, "verdicts": gs.board.get("history", []),
			"nemesis": Nemesis.tale(gs), "left": gs.career_facts, "state": gs.state_job.get("history", []), "year": int(gs.season_year), "over": ClubMoves.career_over(gs),
			"retired": int(st["coach"]["retired"]), "coty": gs.my_coach_of_year_years(),
			"drafted": _your_draft, "player": func(id): return gs.season_player_name(str(id)),
			"club_name": func(code): return _said(str(code))}


## A club's name as it is said in a sentence.
static func _said(code: String) -> String:
	return ("the " if code == "WBD" else "") + GameDB.club_name(code)


## How you drafted `id` ([year, pick, kind]), from him while he is in the game
## and from the honour roll's own note after (CoachLedger.snapshot).
static func _your_draft(id) -> Array:
	for e in GameState.honour_roll:
		var kept = (e as Dictionary).get("my_drafted", {})
		if kept is Dictionary and (kept as Dictionary).has(id):
			return kept[id]
	var p: Dictionary = GameState._any_player(str(id))
	if p.is_empty():
		return []
	return CoachLedger.your_draft(p, GameState.honour_roll, GameState.my_club, GameState.season_year,
			GameState.my_first_season, GameState.start_mode)


## Your story so far, or [] when there is none yet.
static func tell(ctx: Dictionary) -> Array:
	var parts := _chapters(ctx)
	var used := {}
	var out := []
	var told := false
	var again: Dictionary = bank().get("again", {})
	var titles := {}
	for ch in parts:
		var beats := _choose(_facts(ch, ctx, used))
		for b in beats:
			if b.has("who"):
				used[b["who"]] = true
			told = told or b["angle"] != "open"
		var said := _say(beats, ch, ctx)
		if said.is_empty():
			continue
		var title := _title(beats, ch, ctx)
		if titles.has(title):
			title = str(again.get(title, title))
		titles[title] = true
		out.append({"title": title, "club": ch["code"], "from": ch["from"],
				"to": ch["to"], "beats": said,
				"text": " ".join(PackedStringArray(said.map(func(b): return str(b["text"]))))})
	return out if told else []


## A chapter's years: "2027 to 2030", "2044", or "2038 on" while it is still going.
static func span(chapter: Dictionary) -> String:
	var from := int(chapter["from"])
	var to := int(chapter["to"])
	if to == 0:
		return "%d on" % from
	return str(from) if to == from else "%d to %d" % [from, to]


## The line a finished career closes on ("Eleven seasons, two clubs, one
## flag."), "" while you are still coaching.
static func last_line(ctx: Dictionary) -> String:
	if not bool(ctx.get("over", false)):
		return ""
	var seasons := 0
	var flags := 0
	for c in ctx.get("clubs", []):
		for s in _seasons(ctx, c):
			seasons += 1
			flags += 1 if bool(s["flag"]) else 0
	if seasons == 0:
		return ""
	var clubs := {}
	for c in ctx["clubs"]:
		clubs[c["code"]] = true
	var line := "%s, %s, %s." % [_count(seasons, "season"), _count(clubs.size(), "club"),
			_count(flags, "flag") if flags > 0 else "no flag"]
	return line.substr(0, 1).to_upper() + line.substr(1)


# ---------------------------------------------------------------------------
# Chapters
# ---------------------------------------------------------------------------
## Your seasons at `spell`, oldest first: {y, pos, of, flag, lost_gf, opp,
## finals}, from the honour roll.
static func _seasons(ctx: Dictionary, spell: Dictionary) -> Array:
	var out := []
	var to := int(spell["to"])
	for e in ctx.get("roll", []):
		if not (e is Dictionary):
			continue
		var y := int(e.get("year", 0))
		var code := str(spell["code"])
		if str(e.get("my_club", "")) != code or y < int(spell["from"]) or (to > 0 and y > to):
			continue
		var flag := str(e.get("premier", "")) == code
		var lost := str(e.get("runner_up", "")) == code
		out.append({"y": y, "pos": int(e.get("my_position", 0)), "of": (e.get("ladder_order", []) as Array).size(),
				"flag": flag, "lost_gf": lost, "finals": str(e.get("my_finals", "")) != "",
				"opp": str(e.get("runner_up" if flag else "premier", "")), "e": e})
	out.sort_custom(func(a, b): return int(a["y"]) < int(b["y"]))
	return out


## The career cut into chapters: {code, from, to, seasons, first (it opens the
## spell), last (it ends it), came, left, before (the club before it)}.
static func _chapters(ctx: Dictionary) -> Array:
	var out := []
	var before := ""
	for spell in ctx.get("clubs", []):
		var ss := _seasons(ctx, spell)
		var cuts := [[]]
		for i in ss.size():
			cuts[-1].append(ss[i])
			if i + 1 == ss.size():
				break
			var on: Dictionary = ss[i + 1]
			if (bool(ss[i]["flag"]) and not bool(on["flag"])) or (bool(ss[i]["lost_gf"]) and not bool(on["flag"]) and not bool(on["lost_gf"])):
				cuts.append([])
		for i in cuts.size():
			var part: Array = cuts[i]
			var last := i == cuts.size() - 1
			out.append({"code": str(spell["code"]), "seasons": part, "first": i == 0, "last": last,
					"from": int(spell["from"]) if i == 0 else int(part[0]["y"]),
					"to": int(spell["to"]) if last else int(part[-1]["y"]),
					"after_flag": i > 0 and bool(cuts[i - 1][-1]["flag"]), "came": str(spell["came"]), "left": str(spell["left"]) if last else "", "before": before})
		before = str(spell["code"])
	while out.size() > MAX_CHAPTERS:
		var at := _quietest(out)
		if at < 0:
			break
		var a: Dictionary = out[at]
		var b: Dictionary = out[at + 1]
		a["seasons"] = (a["seasons"] as Array) + (b["seasons"] as Array)
		a["to"] = b["to"]
		a["last"] = b["last"]
		a["left"] = b["left"]
		out.remove_at(at + 1)
	return out


## Where the two shortest neighbouring chapters at one club start, -1 for none.
static func _quietest(chapters: Array) -> int:
	var best := -1
	var least := 0
	for i in chapters.size() - 1:
		if bool(chapters[i + 1]["first"]):
			continue
		var n: int = (chapters[i]["seasons"] as Array).size() + (chapters[i + 1]["seasons"] as Array).size()
		if best < 0 or n < least:
			best = i
			least = n
	return best


# ---------------------------------------------------------------------------
# Facts: one beat for each thing the chapter's seasons prove
# ---------------------------------------------------------------------------
static func _facts(ch: Dictionary, ctx: Dictionary, used: Dictionary) -> Array:
	var beats := []
	var named: Callable = ctx["club_name"]
	var club := str(named.call(ch["code"]))
	var ss: Array = ch["seasons"]
	var base := {"club": club}
	if bool(ch["first"]):
		var f := {"club": club, "year": int(ch["from"]), "before": str(named.call(ch["before"]))}
		var how := "open_first"
		var was := _place(ctx, str(ch["code"]), int(ch["from"]) - 1)
		if was > 0:
			f["was"] = _ordinal(was)
		if str(ch["before"]) != "":
			how = {"sacked": "open_second", "poached": "open_poached", "letter": "open_letter"}.get(ch["came"], "open_first")
		if how != "open_first" and was <= 0:
			how += "_bare"
		var state := _state_job(ctx, int(ch["from"]))
		if not state.is_empty():
			f["state"] = str(named.call(state["club"]))
			f["league"] = str(state["league"])
			f["flag"] = int(state["flag"])
			how = "open_state_flag" if int(state["flag"]) > 0 else "open_state"
			if str(ch["before"]) != "":
				how = "open_back_flag" if int(state["flag"]) > 0 else "open_back"
		# The first job says how its first season went, so the climb starts from it.
		# A short stay that made finals says it whole instead ("best_finals").
		if how == "open_first" and not ss.is_empty() and int(ss[0]["pos"]) > 0 \
				and not (ss.size() <= 2 and bool(ss[0]["finals"])):
			f["pos"] = _ordinal(int(ss[0]["pos"]))
			how = "open_first_spoon" if int(ss[0]["pos"]) == int(ss[0]["of"]) else "open_first_pos"
		beats.append(_beat("open", int(ch["from"]), f, how))
	_ladder(beats, ch, base)
	_grand_finals(beats, ch, ctx, base)
	_board(beats, ch, ctx, base)
	_players(beats, ch, ctx, used)
	_old_clubs(beats, ch, ctx)
	_nemesis(beats, ch, ctx)
	for y in ctx.get("coty", []):
		if ss.any(func(s): return int(s["y"]) == int(y)):
			beats.append(_beat("coty", int(y), {"year": int(y)}))
			break
	if bool(ch["last"]) and int(ch["to"]) > 0:
		_ending(beats, ch, ctx, club)
	return beats


## Where `code` finished in season `y`, 0 when the save does not know (a club
## yet to play, a season before the career).
static func _place(ctx: Dictionary, code: String, y: int) -> int:
	for e in ctx.get("roll", []):
		if e is Dictionary and int(e.get("year", 0)) == y:
			return (e.get("ladder_order", []) as Array).find(code) + 1
	return 0


## The state league job you came from when you started in season `from`: {club,
## league, flag (the last premiership there, 0 for none)}, {} when you did not.
static func _state_job(ctx: Dictionary, from: int) -> Dictionary:
	var out := {}
	for h in ctx.get("state", []):
		if h is Dictionary and int(h.get("year", 0)) == from - 1:
			out = {"club": str(h.get("club", "")), "league": str(h.get("league", "")), "flag": 0}
	if out.is_empty():
		return {}
	for h in ctx["state"]:
		if str(h.get("club", "")) == out["club"] and bool(h.get("premier", false)) and int(h.get("year", 0)) < from:
			out["flag"] = int(h["year"])
	return out


## The climb, the slide, the wooden spoon and the years without finals.
static func _ladder(beats: Array, ch: Dictionary, base: Dictionary) -> void:
	var ss: Array = (ch["seasons"] as Array).filter(func(s): return int(s["pos"]) > 0)
	if ss.is_empty():
		return
	var opened := bool(ch["first"]) and str(ch["before"]) == ""
	for s in ss:
		if int(s["of"]) > 0 and int(s["pos"]) == int(s["of"]) and not (opened and s == ss[0]):
			beats.append(_beat("spoon", int(s["y"]), {"club": base["club"], "year": int(s["y"])}))
			break
	var low: Dictionary = ss[0]
	var high: Dictionary = ss[0]
	for s in ss:
		if int(s["pos"]) < int(high["pos"]):
			high = s
	if int(low["pos"]) - int(high["pos"]) >= LADDER_SWING:
		beats.append(_beat("climb", int(high["y"]), {"club": base["club"], "from": _ordinal(int(low["pos"])),
				"year": int(low["y"]), "to": _ordinal(int(high["pos"])), "by": int(high["y"])},
				"climb_on" if opened else "climb"))
	# A short stay with nothing bigger in it: how the best of it went.
	if ss.size() <= 2 and not (opened and high == ss[0] and not bool(high["finals"])):
		beats.append(_beat("best", int(high["y"]), {"club": base["club"], "year": int(high["y"]), "pos": _ordinal(int(high["pos"])),
				"out": str(OUT.get(str(high["e"].get("my_finals", "")).substr(0, 2), ""))},
				("best_finals" if bool(high["finals"]) else "best") + ("_top" if int(high["pos"]) == 1 else "")))
	var last: Dictionary = ss[-1]
	if int(last["pos"]) - int(high["pos"]) >= LADDER_SWING and int(last["y"]) > int(high["y"]):
		beats.append(_beat("slide", int(last["y"]), {"club": base["club"], "from": _ordinal(int(high["pos"])),
				"year": int(high["y"]), "to": _ordinal(int(last["pos"])), "by": int(last["y"])}))
	var run := 0
	var best := 0
	var end := 0
	for s in ss:
		run = 0 if bool(s["finals"]) else run + 1
		if run > best:
			best = run
			end = int(s["y"])
	if best >= MISSED:
		beats.append(_beat("missed", end, {"club": base["club"], "n": _word(best), "year": end}))


## Flags won and Grand Finals lost.
static func _grand_finals(beats: Array, ch: Dictionary, ctx: Dictionary, base: Dictionary) -> void:
	var ss: Array = ch["seasons"]
	var named: Callable = ctx["club_name"]
	var won := ss.filter(func(s): return bool(s["flag"]))
	var lost := ss.filter(func(s): return bool(s["lost_gf"]))
	if lost.size() == 1:
		beats.append(_beat("gf_lost", int(lost[0]["y"]), {"club": base["club"], "year": int(lost[0]["y"]),
				"opp": str(named.call(lost[0]["opp"]))}, _against(ch, ctx, lost[0], "gf_lost")))
	elif lost.size() > 1:
		beats.append(_beat("gf_lost", int(lost[0]["y"]), {"club": base["club"], "n": _word(lost.size()),
				"years": _and(lost.map(func(s): return str(s["y"])))}, "gf_lost_many"))
	if won.size() == 1:
		var how := _against(ch, ctx, won[0], "flag")
		if how == "flag" and lost.any(func(s): return int(s["y"]) == int(won[0]["y"]) - 1):
			how = "flag_after_loss"
		beats.append(_beat("flag", int(won[0]["y"]), {"club": base["club"], "year": int(won[0]["y"]),
				"opp": str(named.call(won[0]["opp"]))}, _opp_known(won[0], how)))
		if beats[-1]["phrase"] == "flag" and _won_before(ctx, ch):
			beats[-1]["phrase"] = "flag_again"
	elif won.size() > 1:
		beats.append(_beat("flag", int(won[0]["y"]), {"club": base["club"], "n": _word(won.size()),
				"years": _and(won.map(func(s): return str(s["y"])))}, "flag_many"))


## Whether you had won a flag at this club before the chapter began.
static func _won_before(ctx: Dictionary, ch: Dictionary) -> bool:
	for e in ctx["roll"]:
		if int(e.get("year", 0)) < int(ch["from"]) and str(e.get("my_club", "")) == str(ch["code"]) \
				and str(e.get("premier", "")) == str(ch["code"]):
			return true
	return false


## `angle`, or its version for a Grand Final against a club you used to coach.
static func _against(ch: Dictionary, ctx: Dictionary, s: Dictionary, angle: String) -> String:
	for c in ctx["clubs"]:
		if str(c["code"]) == str(s["opp"]) and int(c["to"]) > 0 and int(c["to"]) < int(s["y"]) and str(c["code"]) != str(ch["code"]):
			return angle + ("_sacked_you" if str(c["left"]) == "sacked" else "_old_club")
	return angle


## The board's final warning, once a chapter, and only when you outlived it.
static func _board(beats: Array, ch: Dictionary, ctx: Dictionary, base: Dictionary) -> void:
	for h in ctx.get("verdicts", []):
		var y := int(h.get("year", 0))
		if not str(h.get("verdict", "")).begins_with("Final warning"):
			continue
		if not (ch["seasons"] as Array).any(func(s): return int(s["y"]) == y):
			continue
		if str(ch["left"]) == "sacked" and int(ch["to"]) <= y + 1:
			continue   # the sacking says it
		beats.append(_beat("warned", y, {"club": base["club"], "year": y}))
		return


## The kids who made it for you, and the ones who got away.
static func _players(beats: Array, ch: Dictionary, ctx: Dictionary, used: Dictionary) -> void:
	var player: Callable = ctx["player"]
	var named: Callable = ctx["club_name"]
	var made := {}
	for s in ch["seasons"]:
		for id in _winners(s["e"], str(ch["code"])):
			if used.has(id) or made.has(id):
				continue
			var d: Array = (ctx["drafted"] as Callable).call(id)
			var name := str(player.call(id))
			var got := {} if d.size() >= 3 else _recruited(ctx, str(id), str(ch["code"]), int(s["y"]))
			if name == "" or (d.size() < 3 and got.is_empty()):
				continue
			var best := _best(ctx, id, str(ch["code"]), int(ch["from"]), int(ch["seasons"][-1]["y"]))
			if best.is_empty():
				continue
			made[id] = true
			if not got.is_empty():
				var g := _beat("recruit", int(best["year"]), {"name": name, "old": str(named.call(got["club"])),
						"in": int(got["y"]), "won": best["won"], "year": best["year"]}, "recruit_" + str(got["how"]))
				g["weight"] = float(best["weight"])
				g["at"] = int(got["y"])
				g["who"] = id
				beats.append(g)
				continue
			var f := {"name": name, "drafted": int(d[0]), "won": best["won"], "year": best["year"]}
			var how := "made_it"
			if int(d[1]) > 0:
				f["pick"] = int(d[1])
			else:
				how = "made_it_nopick"
			# The later the pick, the better the story.
			var b := _beat("made_it", int(best["year"]), f, how)
			b["weight"] = float(best["weight"]) + mini(int(d[1]), 60) / 60.0
			b["who"] = id
			beats.append(b)
	for id in ctx.get("left", {}):
		if used.has(id) or made.has(id):
			continue
		for r in Departures.all(ctx["left"], str(id), str(ch["code"])):
			if str(r["coach"]) != Departures.YOU or not (ch["seasons"] as Array).any(func(s): return int(s["y"]) == int(r["y"])) \
					or str(r["to"]) == "" or not str(r["how"]) in ["traded", "delisted", "free_agent"]:
				continue
			var name := str(player.call(id))
			if name == "":
				continue
			var way := str(r["how"])
			if way == "traded" and str(r["asked"]) != "":
				way = "asked" if str(r["asked"]) in ["story", "brother", "mate"] else str(r["asked"])
			var f := {"name": name, "to": str(named.call(r["to"])), "year": int(r["y"])}
			var later := _best(ctx, str(id), str(r["to"]), int(r["y"]) + 1, int(ctx["year"]))
			if not later.is_empty() and float(later["weight"]) >= 4.0:
				f["won"] = later["won"]
				f["by"] = later["year"]
				var b := _beat("got_away", int(r["y"]), f, "got_away_" + way)
				b["weight"] = float(later["weight"]) + 0.5
				b["who"] = id
				beats.append(b)
				break
			var was := _best(ctx, str(id), str(ch["code"]), int(ch["from"]), int(r["y"]))
			if way in ["asked", "home", "games", "unsettled", "feud", "pay", "free_agent"] and not was.is_empty():
				f["had"] = was["had"]
				var b := _beat("asked_out", int(r["y"]), f, "left_" + way)
				b["weight"] = minf(6.5, float(was["weight"]))
				b["who"] = id
				beats.append(b)
				break


## How you got him from another club: his departure to `code` in a season (or
## the off-season before one) you coached it, {} when you did not.
static func _recruited(ctx: Dictionary, id: String, code: String, by: int) -> Dictionary:
	var rows := Departures.all(ctx.get("left", {}), id)
	for i in range(rows.size() - 1, -1, -1):
		var r: Dictionary = rows[i]
		if str(r["to"]) != code or int(r["y"]) >= by or not str(r["how"]) in ["traded", "free_agent", "delisted"]:
			continue
		for c in ctx["clubs"]:
			if str(c["code"]) == code and int(r["y"]) >= int(c["from"]) - 1 and (int(c["to"]) == 0 or int(r["y"]) < int(c["to"])):
				return r
		return {}
	return {}


## Everyone at `code` with an honour in one season's entry, once each.
static func _winners(e: Dictionary, code: String) -> Array:
	var ids := []
	for a in AWARDS:
		for r in (e.get(a[0], []) if e.get(a[0]) is Array else []):
			if r is Dictionary and str(r.get("club", "")) == code:
				ids.append(str(r.get("id", "")))
	for id in e.get("my_aa", []):
		ids.append(str(id))
	for r in e.get("my_bf", []):
		if r is Dictionary:
			ids.append(str(r.get("id", "")))
	var out := []
	for id in ids:
		if id != "" and not out.has(id):
			out.append(id)
	return out


## The best thing he won at `code` from season `from` to `to`: {"won" ("won the
## Brownlow in 2031"), "had" ("our 2031 Brownlow medallist"), "year", "weight"},
## {} for nothing. A rival's best and fairest and All-Australians are not kept,
## so away from you only the league's own awards and a premiership count.
static func _best(ctx: Dictionary, id: String, code: String, from: int, to: int) -> Dictionary:
	var years := {}
	for e in ctx.get("roll", []):
		var y := int(e.get("year", 0))
		if y < from or y > to:
			continue
		for a in AWARDS:
			for r in (e.get(a[0], []) if e.get(a[0]) is Array else []):
				if r is Dictionary and str(r.get("id", "")) == id and str(r.get("club", "")) == code:
					_add(years, a[0], y)
		if str(e.get("my_club", "")) == code:
			if (e.get("my_aa", []) as Array).any(func(x): return str(x) == id):
				_add(years, "aa", y)
			if (e.get("my_bf", []) as Array).any(func(r): return r is Dictionary and str(r.get("id", "")) == id):
				_add(years, "bf", y)
		elif str(e.get("premier", "")) == code and (e.get("premier_side", []) as Array).has(id):
			_add(years, "flag", y)
	for a in AWARDS:
		if years.has(a[0]):
			var ys: Array = years[a[0]]
			return {"won": "won %s in %s" % [a[1], _and(ys.map(func(y): return str(y)))], "year": int(ys[0]),
					"had": "%s winner" % str(a[1]).trim_prefix("the "), "weight": float(a[2]) + 0.3 * (ys.size() - 1)}
	if years.has("flag"):
		var ys: Array = years["flag"]
		return {"won": "won a flag there in %d" % int(ys[0]) if ys.size() == 1 else "won %s flags there" % _word(ys.size()),
				"had": "", "year": int(ys[0]), "weight": 5.0 + 0.3 * (ys.size() - 1)}
	if years.has("aa"):
		var ys: Array = years["aa"]
		return {"won": "made the All-Australian team in %d" % int(ys[0]) if ys.size() == 1
				else "made %s All-Australian teams" % _word(ys.size()), "had": "All-Australian", "year": int(ys[0]),
				"weight": 4.0 + 0.6 * (ys.size() - 1)}
	if years.has("bf"):
		var ys: Array = years["bf"]
		return {"won": "won the best and fairest in %d" % int(ys[0]) if ys.size() == 1
				else "won %s best and fairests" % _word(ys.size()), "had": "best and fairest winner", "year": int(ys[0]),
				"weight": 3.5 + 0.6 * (ys.size() - 1)}
	return {}


static func _add(d: Dictionary, k: String, y: int) -> void:
	if not d.has(k):
		d[k] = []
	(d[k] as Array).append(y)


## A flag your old club won without you, soon after you left.
static func _old_clubs(beats: Array, ch: Dictionary, ctx: Dictionary) -> void:
	var named: Callable = ctx["club_name"]
	var closing: bool = bool(ch["last"]) and bool(ctx["over"]) and ch["code"] == ctx["clubs"][-1]["code"]
	for c in ctx["clubs"]:
		var gone := int(c["to"])
		if gone == 0 or (c["code"] == ch["code"] and not closing):
			continue
		for e in ctx["roll"]:
			var y := int(e.get("year", 0))
			if str(e.get("premier", "")) != str(c["code"]) or y <= gone or y > gone + STILL_STINGS \
					or str(e.get("my_club", "")) == str(c["code"]):
				continue
			if y < int(ch["from"]) or (int(ch["to"]) > 0 and y > int(ch["to"]) and not closing):
				continue
			if str(e.get("runner_up", "")) == str(ch["code"]) and str(e.get("my_club", "")) == str(ch["code"]):
				continue   # the Grand Final you lost to them says it
			var ago := y - gone
			beats.append(_beat("flag_without_you", y, {"old": str(named.call(c["code"])), "year": y,
					"after": "the year after" if ago == 1 else "%s years after" % _word(ago)},
					"flag_without_you_sacked" if str(c["left"]) == "sacked" else "flag_without_you"))
			return


## The coach who missed out on your job: where it began, when he got your old one, the night you
## made peace, and once your career is over how the two of you finished.
static func _nemesis(beats: Array, ch: Dictionary, ctx: Dictionary) -> void:
	var n: Dictionary = ctx.get("nemesis", {})
	if n.is_empty():
		return
	var named: Callable = ctx["club_name"]
	var name := str(n["name"])
	var from := int(ch["from"])
	var to := int(ch["to"]) if int(ch["to"]) > 0 else 9999
	if str(n["over"]) == str(ch["code"]) and int(n["year"]) == from:
		beats.append(_beat("nem_over", from, {"club": str(named.call(ch["code"])), "name": name}))
	elif str(n["who"]) != "you" and ch["code"] == ctx["clubs"][0]["code"] and from == int(ctx["clubs"][0]["from"]):
		beats.append(_beat("nem_heir", from, {"club": str(named.call(n["over"])), "name": name, "who": str(n["who"]), "year": int(n["year"])}))
	for e in n["log"]:
		var y := int(e["y"])
		if y < from or y > to:
			continue
		if str(e["k"]) == "yours" and str(e["club"]) == str(ch["code"]):
			var first := str(n["over"]) == str(ch["code"])
			beats.append(_beat("nem_yours", y, {"club": str(named.call(ch["code"])), "name": name, "year": int(n["year"])},
					"nem_yours_first" if first else "nem_yours"))
		elif str(e["k"]) == "settled":
			beats.append(_beat("nem_settled", y, {"name": name}))
	if bool(ch["last"]) and bool(ctx["over"]) and ch["code"] == ctx["clubs"][-1]["code"] and str(n["stand"]) != "first":
		var how: String = {"level": "nem_count_level", "yours": "nem_count_yours", "one_yours": "nem_count_yours"}.get(str(n["stand"]), "nem_count_his")
		beats.append(_beat("nem_count", int(ch["to"]), {"name": name, "count": str(n["count"])}, how))


## How the spell ended.
static func _ending(beats: Array, ch: Dictionary, ctx: Dictionary, club: String) -> void:
	var ss: Array = ch["seasons"]
	var y := int(ch["to"])
	var f := {"club": club, "year": y}
	var how := ""
	var clubs: Array = ctx["clubs"]
	var next := ""
	for i in clubs.size() - 1:
		if str(clubs[i]["code"]) == str(ch["code"]) and int(clubs[i]["to"]) == y:
			next = str((ctx["club_name"] as Callable).call(clubs[i + 1]["code"]))
	if int(ctx["retired"]) == y and bool(ctx["over"]) and next == "" and str(ch["left"]) != "sacked":
		how = "end_retired"
	elif str(ch["left"]) == "sacked":
		how = "end_sacked"
		if not ss.is_empty() and int(ss[-1]["pos"]) > 0:
			f["pos"] = _ordinal(int(ss[-1]["pos"]))
		else:
			how = "end_sacked_bare"
		var flag := 0
		for e in ctx["roll"]:
			if str(e.get("my_club", "")) == str(ch["code"]) and str(e.get("premier", "")) == str(ch["code"]) and int(e.get("year", 0)) <= y:
				flag = int(e["year"])
		if flag > 0 and y > flag:
			f["n"] = "a year" if y - flag == 1 else "%s years" % _word(y - flag)
			how = "end_sacked_after_flag"
	elif str(ch["left"]) in ["poached", "letter"] and next != "":
		f["next"] = next
		how = "end_left"
	if how == "end_sacked" and bool(ctx["over"]) and next == "" and int(ctx["retired"]) == 0:
		how = "end_over"
	if how != "":
		beats.append(_beat("end", y, f, how))


## `phrase`, or its bare version when an older season never kept who the other side was.
static func _opp_known(s: Dictionary, phrase: String) -> String:
	return phrase if str(s["opp"]) != "" else "flag_bare"


static func _beat(angle: String, year: int, facts: Dictionary, phrase := "") -> Dictionary:
	return {"angle": angle, "year": year, "facts": facts, "phrase": phrase if phrase != "" else angle,
			"weight": float(WEIGHT.get(angle, 1.0))}


# ---------------------------------------------------------------------------
# Choose
# ---------------------------------------------------------------------------
## The strongest beats, one or two of a kind, in the order they happened: the
## opening first, the ending last.
static func _choose(beats: Array) -> Array:
	for i in beats.size():
		beats[i]["i"] = i
	var ranked := beats.duplicate()
	ranked.sort_custom(func(a, b):
		if float(a["weight"]) != float(b["weight"]):
			return float(a["weight"]) > float(b["weight"])
		return int(a["i"]) < int(b["i"]))
	_join(ranked)
	var kept := []
	var kinds := {}
	for b in ranked:
		if kept.size() >= MAX_SENTENCES:
			break
		if int(kinds.get(b["angle"], 0)) >= 1:
			continue
		# The way up said by the spoon or the flag is not said again by the ladder.
		if b["angle"] == "slide" and kinds.has("missed"):
			continue
		if b["angle"] == "best" and str(b["facts"]["out"]) == "" and ranked.any(func(e): return str(e["phrase"]) in ["end_sacked", "end_over"]):
			continue
		if b["angle"] == "best" and ["climb", "slide", "flag", "gf_lost", "spoon"].any(func(k): return kinds.has(k)):
			continue
		kinds[b["angle"]] = 1
		kept.append(b)
	# The slide, or a first season that was the only one, has said where they
	# finished: the sack does not say it again.
	var one: bool = kept.any(func(b): return str(b["phrase"]) in ["open_first_pos", "open_first_spoon"] \
			and beats.any(func(e): return e["angle"] == "end" and int(e["year"]) == int(b["year"])))
	for b in kept:
		if (one or kinds.has("slide")) and str(b["phrase"]) in ["end_sacked", "end_over"]:
			b["phrase"] += "_bare"
	var rank := {"open": 0, "end": 2, "nem_yours": 3, "nem_count": 3}
	kept.sort_custom(func(a, b):
		var ra := int(rank.get(a["angle"], 1))
		var rb := int(rank.get(b["angle"], 1))
		if ra != rb:
			return ra < rb
		var ya := int(a.get("at", a["year"]))
		var yb := int(b.get("at", b["year"]))
		if ya != yb:
			return ya < yb
		return int(a["i"]) < int(b["i"]))
	return kept


## A flag tells the way up to it itself: from the wooden spoon, or from where
## the club started. The climb is then not said twice.
static func _join(beats: Array) -> void:
	var by := {}
	for b in beats:
		if not by.has(b["angle"]):
			by[b["angle"]] = b
	if not by.has("flag") or by["flag"]["phrase"] != "flag":
		return
	var flag: Dictionary = by["flag"]
	var spoon: Dictionary = by.get("spoon", {})
	var climb: Dictionary = by.get("climb", {})
	if not spoon.is_empty() and int(spoon["year"]) < int(flag["year"]):
		var n := int(flag["year"]) - int(spoon["year"])
		flag["facts"]["n"] = "a year" if n == 1 else "%s years" % _word(n)
		flag["phrase"] = "flag_from_spoon"
		spoon["weight"] = float(flag["weight"]) - 0.1
	elif not climb.is_empty() and climb["phrase"] == "climb":
		flag["facts"]["from"] = climb["facts"]["from"]
		flag["facts"]["start"] = climb["facts"]["year"]
		flag["phrase"] = "flag_from"
	else:
		return
	beats.erase(climb)


# ---------------------------------------------------------------------------
# Say
# ---------------------------------------------------------------------------
static func _say(beats: Array, ch: Dictionary, _ctx: Dictionary) -> Array:
	var out := []
	var angles: Dictionary = bank().get("angles", {})
	for b in beats:
		var def: Dictionary = angles.get(b["phrase"], {})
		var phrases: Array = def.get("coach", [])
		if phrases.is_empty():
			continue
		var slots := {}
		for s in def.get("slots", []):
			slots[s] = str(b["facts"].get(s, ""))
		var said := str(phrases[_pick(ch, b["phrase"], phrases.size())]).format(slots)
		out.append({"text": said.substr(0, 1).to_upper() + said.substr(1), "angle": b["angle"], "year": b["year"],
				"facts": b["facts"]})
	return out


## The chapter's name, from the strongest thing in it.
static func _title(beats: Array, ch: Dictionary, ctx: Dictionary) -> String:
	var titles: Dictionary = bank().get("titles", {})
	var key := "start"
	var has := {}
	for b in beats:
		has[b["phrase"]] = true
		has[b["angle"]] = true
	if has.has("flag"):
		key = "flags" if has.has("flag_many") else ("again" if has.has("flag_again") else "flag")
	elif str(ch["left"]) == "sacked":
		key = "last_sack" if bool(ctx["over"]) and ch["code"] == ctx["clubs"][-1]["code"] else "sack"
	elif has.has("end_left"):
		key = "walked"
	elif has.has("gf_lost"):
		key = "close"
	elif not bool(ch["first"]):
		key = "after" if bool(ch["after_flag"]) else "long"
	elif str(ch["before"]) != "":
		key = {"sacked": "second", "letter": "back"}.get(str(ch["came"]), "new_job")
	var opts: Array = titles.get(key, [])
	return str(opts[_pick(ch, "title", opts.size())]) if not opts.is_empty() else ""


static func _pick(ch: Dictionary, key: String, n: int) -> int:
	return absi(hash("coach|%s|%d|%s" % [ch["code"], int(ch["from"]), key])) % maxi(1, n)


# ---------------------------------------------------------------------------
# Words
# ---------------------------------------------------------------------------
const WORDS := ["no", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve"]


## "three", or "14" past twelve.
static func _word(n: int) -> String:
	return WORDS[n] if n >= 0 and n < WORDS.size() else str(n)


## "one club", "three clubs"
static func _count(n: int, noun: String) -> String:
	return "%s %s%s" % [_word(n), noun, "" if n == 1 else "s"]


static func _ordinal(n: int) -> String:
	return Almanac.ordinal(n)


## "2030", "2030 and 2032", "2028, 2030 and 2032"
static func _and(said: Array) -> String:
	if said.size() <= 1:
		return "".join(PackedStringArray(said))
	return "%s and %s" % [", ".join(PackedStringArray(said.slice(0, said.size() - 1))), said[-1]]
