class_name PlayerCalls
extends RefCounted
## The new dilemmas about one of your players (TODO row 214, director 2026-12-31,
## from his interview answers), GameState's side of them:
##
## The mate (selection_mate_wants_him_back): a man you dropped has a close mate
## in the side, who asks you to think again. Say no and their mates may stand
## together against you (a group, Factions); say yes and he is promised a game.
##
## The bench (leadership_bench_clash): a fiery player and the coach of his line
## have a go at each other. Whoever you back, the other remembers it.
##
## The veteran (selection_veteran_twos): a kid is ready for his spot, the one he taught when there is one.
## You tell him he will play a lot more in the twos next year; at the season's
## end he stays, asks for a trade or retires, weighed from what he thinks of you,
## the clubs that would play him, and his body. Told he is still valued, he works
## it out if he hardly plays the year after.
##
## Pure reads and writes on GameState `gs`; the cards are in data/stories.

## The event a dropped man's card answers (StoryEngine.note_event), on him, his mate the other.
const MATE_EVENT := "mate_dropped"
## The coach of each line, by a player's position: [council seat's job, what he is called].
const LINE_COACH := {"MID": ["MID", "midfield coach"], "RUCK": ["MID", "midfield coach"],
		"FWD": ["FWD", "forwards coach"], "DEF": ["DEF", "backline coach"]}
## The opinion a banded group's men are brought to, under the line a group stands at (Factions leave_line).
const BAND_OPINION := 45
## The most men who stand together over one dropped mate.
const BAND_MAX := 5
## Told he is still valued: fewer senior games than this by the end of this round next year and he knows it was a lie.
const VALUED_GAMES := 3
## The round he judges it at (see the comment above VALUED_GAMES).
const VALUED_ROUND := 10
## Rounds he must have been fit and left out by then: a man who was injured was not lied to.
const VALUED_LEFT_OUT := 4
## What the lie costs, in opinion points, for good.
const LIE_COST := 10
## The most clubs that count towards a veteran's wish to go.
const VETERAN_CLUBS := 3


# ---------------------------------------------------------------------------
# The week
# ---------------------------------------------------------------------------
## After a round, before the week's cards are drawn: a mate has noticed a drop,
## and a veteran who was told he was valued works out whether he was.
static func week(gs) -> void:
	if gs.season == null or str(gs.my_club) == "":
		return
	_note_mate(gs)
	_check_valued(gs)


## The best man you dropped this round who has a close mate in the side that
## played: noted for his card. A man you only left on Auto-pick was not dropped
## by you (Promises.after_match), so nobody comes.
static func _note_mate(gs) -> void:
	var s: Dictionary = Promises.standing(gs, true)
	var dropped: Array = s.get("dropped", [])
	s.erase("dropped")
	var best := {}
	var mate := ""
	for id in dropped:
		var p: Dictionary = gs.list_player(str(id))
		if p.is_empty() or (not best.is_empty() and int(Rating.ovr(p, 0)) <= int(Rating.ovr(best, 0))):
			continue
		var m := close_mate_in_side(gs, str(id))
		if m != "":
			best = p
			mate = m
	if not best.is_empty():
		ClubStories.note_event(gs, MATE_EVENT, str(best["id"]), mate)


## His close mate if he played in your last side, or "".
static func close_mate_in_side(gs, id: String) -> String:
	for t in gs.bond_ties(id):
		if str(t["kind"]) == "mate" and (gs.last_side as Array).has(str(t["id"])) \
				and not (gs.list_player(str(t["id"])) as Dictionary).is_empty():
			return str(t["id"])
	return ""


# ---------------------------------------------------------------------------
# The mate: their mates stand together
# ---------------------------------------------------------------------------
## Who would stand with a dropped man and his mate: the two of them, then the
## close mates of either, then the men out of the side who think least of you,
## until there are enough to make a group (Factions min_members).
static func band_of(gs, id: String, mate_id: String) -> Array:
	var out := []
	for x in [id, mate_id]:
		if x != "" and not (gs.list_player(x) as Dictionary).is_empty():
			out.append(x)
	for x in out.duplicate():
		for t in gs.bond_ties(x):
			var tid := str(t["id"])
			if out.size() < BAND_MAX and str(t["kind"]) == "mate" and not out.has(tid) \
					and not (gs.list_player(tid) as Dictionary).is_empty():
				out.append(tid)
	if out.size() < Factions.num("min_members"):
		var left: Array = gs.my_list.filter(func(q): return not out.has(str(q["id"])) and not (gs.last_side as Array).has(str(q["id"])))
		left.sort_custom(func(a, b):
			var oa := Factions.opinion_of(gs, a, true)
			var ob := Factions.opinion_of(gs, b, true)
			return oa < ob if oa != ob else str(a["id"]) < str(b["id"]))
		for q in left:
			if out.size() >= Factions.num("min_members"):
				break
			out.append(str(q["id"]))
	return out


## The mates stand together: a group of the fringe kind with these men in it,
## each brought to think little enough of you to stay. Returns how many, 0 when
## the club already has such a group (they join that one) or there are too few.
static func band_together(gs, id: String, mate_id: String) -> int:
	var club := str(gs.my_club)
	var ids := band_of(gs, id, mate_id)
	if ids.size() < Factions.num("min_members"):
		return 0
	var groups := Factions.of_club(gs, club)
	var f := {}
	for g in groups:
		if str(g["k"]) == "fringe":
			f = g
	var by_id := {}
	for q in gs.my_list:
		by_id[str(q["id"])] = q
	for x in ids:
		if not Factions.of_player(gs, club, str(x)).is_empty():
			continue
		var gap := BAND_OPINION - Factions.opinion_of(gs, by_id[x], true)
		if gap < 0:
			Opinion.add_raw(gs.relations, Opinion.player_key(str(x)), "banded", float(gap), 0.5, "selection",
					"He stood with his mates over a man you dropped", int(gs.season_year), str(gs.last_label), club)
		if not f.is_empty() and (f["members"] as Array).size() < Factions.num("max_members"):
			(f["members"] as Array).append(str(x))
	if f.is_empty():
		f = {"k": "fringe", "members": ids.filter(func(x): return Factions.of_player(gs, club, str(x)).is_empty()),
				"leader": "", "pressure": 0, "since": gs.story_week(), "state": "forming"}
		if (f["members"] as Array).size() < Factions.num("min_members"):
			return 0
		f["leader"] = Factions._pick_leader(f["members"], by_id, int(gs.season_year))
		groups.append(f)
		gs.factions[club] = groups
	return ids.size()


# ---------------------------------------------------------------------------
# The bench: the coach of his line
# ---------------------------------------------------------------------------
## The coach who looks after his line: {"job", "name", "role"}, or {} when that job is open.
static func line_coach(gs, p: Dictionary) -> Dictionary:
	var row: Array = LINE_COACH.get(str(p.get("role", "")), [])
	if row.is_empty() or not gs.has_method("club_staff"):
		return {}
	var c: Dictionary = gs.club_staff(str(gs.my_club)).get(str(row[0]), {})
	return {} if c.is_empty() else {"job": str(row[0]), "name": GameDB.player_display_name(c), "role": str(row[1])}


## His line coach's loyalty to you moves by a mark (data/relations/modifiers.json).
static func coach_mark(gs, p: Dictionary, mark: String) -> void:
	var c := line_coach(gs, p)
	if c.is_empty():
		return
	for m in Council.members(gs, str(gs.my_club)):
		if str(m["job"]) == str(c["job"]):
			Opinion.add(gs.relations, str(m["key"]), mark, int(gs.season_year), str(gs.last_label), str(gs.my_club), 1.0,
					"bench:%d" % int(gs.story_week()))
			return


# ---------------------------------------------------------------------------
# The veteran: told he will play in the twos
# ---------------------------------------------------------------------------
## What your state-league side plays in, as a coach says it: "VFL", "SANFL" or
## "WAFL"; before 2000, when the AFL ran its own reserves, "reserves".
static func twos_word(gs) -> String:
	if int(gs.season_year) < 2000:
		return "reserves"
	var st := str(TradeRequests.CLUB_STATES.get(str(gs.my_club), GameDB.club(str(gs.my_club)).get("state", "")))
	return {"SA": "SANFL", "WA": "WAFL"}.get(st, "VFL")


## You have told him: `how` is "valued" or "straight".
static func told(gs, p: Dictionary, how: String) -> void:
	p["twos_talk"] = {"year": int(gs.season_year), "how": how, "out": 0}


## A round he was fit and left out in the season after the talk (GameState._opinion_after_round).
static func left_out(gs, p: Dictionary) -> void:
	var t: Dictionary = p.get("twos_talk", {})
	if not t.is_empty() and int(t["year"]) == int(gs.season_year) - 1:
		t["out"] = int(t.get("out", 0)) + 1


## Told he was still valued and he has hardly played: he knows now, and it stays with him.
static func _check_valued(gs) -> void:
	if int(gs.season.round_index) < VALUED_ROUND or gs.season.is_regular_done():
		return
	for p in gs.my_list:
		var t: Dictionary = p.get("twos_talk", {})
		if t.is_empty() or str(t["how"]) != "valued" or int(t["year"]) != int(gs.season_year) - 1 or bool(t.get("judged", false)):
			continue
		t["judged"] = true
		if gs.season_games(str(p["id"])) >= VALUED_GAMES or int(t.get("out", 0)) < VALUED_LEFT_OUT:
			continue
		Opinion.change(gs.relations, Opinion.player_key(str(p["id"])), -LIE_COST * Opinion.PER_POINT,
				"You told him he was still valued, and it wasn't true", int(gs.season_year), str(gs.last_label))
		gs.add_news("club", "%s has worked out he was never in your plans. He won't forget it." % GameDB.player_display_name(p))


## How a veteran leans, as weights: {"stay", "trade", "retire"}. `opinion` is his
## opinion of you (0 to 100), `clubs` how many would play him, `injuries` those on
## record over two seasons, `hurt` injured now. Being told straight counts for a little.
static func veteran_weights(age: float, opinion: int, clubs: int, injuries: int, hurt: bool, how: String) -> Dictionary:
	var stay := float(opinion) + (10.0 if how == "straight" else 0.0)
	var trade := 0.0 if clubs <= 0 else (20.0 + 15.0 * mini(clubs, VETERAN_CLUBS)) * (1.5 - float(opinion) / 100.0)
	var retire := 10.0 + 8.0 * maxf(0.0, age - 31.0) + 15.0 * mini(injuries, 3) + (20.0 if hurt else 0.0)
	return {"stay": stay, "trade": trade, "retire": retire}


## The answer those weights give for a roll in [0, 1).
static func veteran_answer(w: Dictionary, roll: float) -> String:
	var total := float(w["stay"]) + float(w["trade"]) + float(w["retire"])
	var x := roll * total
	for k in ["stay", "trade", "retire"]:
		x -= float(w[k])
		if x < 0.0:
			return k
	return "stay"


## Clubs whose side he would walk into, by the bars a trade request reads.
static func clubs_that_would_play(gs, p: Dictionary) -> int:
	var n := 0
	for code in gs.season.lists:
		if str(code) != str(gs.my_club) and TradeValue.fit(p, TradeValue.selection_bars(gs.season.lists[code])) >= 1.0:
			n += 1
	return n


## The season is over: each veteran you told this year decides. A retirement goes
## with the rest of them (GameState._decide_retirements), a trade with the requests
## (GameState._collect_trade_requests, the same mark a broken group's leader has).
static func season_end(gs) -> void:
	if gs.season == null or str(gs.my_club) == "":
		return
	for p in gs.my_list:
		var t: Dictionary = p.get("twos_talk", {})
		if t.is_empty() or int(t["year"]) != int(gs.season_year) or t.has("answer") or gs.retiring_now(p):
			continue
		var w := veteran_weights(float(p.get("age", 30.0)), Factions.opinion_of(gs, p, true), clubs_that_would_play(gs, p),
				Retirement.recent_injuries(p, int(gs.season_year), gs.career_facts), int(p.get("injury_weeks", 0)) > 0, str(t["how"]))
		t["answer"] = veteran_answer(w, TradeRequests.roll(int(gs.season_year), str(p["id"]), "twos"))
		var name := GameDB.player_display_name(p)
		match str(t["answer"]):
			"retire":
				p["retiring"] = int(gs.season_year) + 1
				gs.add_news("retirement", "%s has decided to retire rather than play in the %s." % [name, twos_word(gs)])
			"trade":
				p["faction_out"] = int(gs.season_year)
			_:
				gs.add_news("club", "%s is staying to fight for his spot." % name)


# ---------------------------------------------------------------------------
# What the cards can read
# ---------------------------------------------------------------------------
## The facts these cards test and print about a player (StoryDeck.PLAYER_FACTS).
static func facts(gs, p: Dictionary) -> Dictionary:
	var id := str(p.get("id", ""))
	var c := line_coach(gs, p)
	return {"played_last": (gs.last_side as Array).has(id), "has_line_coach": not c.is_empty(),
			"his_coach": str(c.get("name", "his line coach")), "his_coach_role": str(c.get("role", "line coach")),
			"twos": twos_word(gs), "asked_out": int(p.get("faction_out", 0)) == int(gs.season_year),
			"on_first_deal": TradeRequests.first_contract(p, int(gs.season_year)),
			"twos_told": p.has("twos_talk")}
