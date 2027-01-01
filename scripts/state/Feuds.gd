class_name Feuds
extends RefCounted
## Two teammates who can't stand each other, and the day one of them says "him or
## me" (director 2026-12-31, "All five", then "Build it" on the draft; the numbers
## are the agent's).
##
## Where it starts: a rivalry between two teammates (Bonds "rival"), over football
## only: one keeps being picked ahead of the other, one is made captain instead of
## the other, or they fight at training. Each such tie carries a heat, 0 to 100.
## It rises every week one of them plays and the other is fit and left out, and each
## time the coach backs one of them; it falls when they win together, and under a
## strong captain. At FEUD_AT they are bitter rivals (Bonds "feud") and the coach is
## told once; at COOL_AT it is over.
##
## The ultimatum: once the season is over, before trades open, a feud still at
## ULTIMATUM_AT comes to a head. The one who feels wronged tells his coach to move
## the other on, or he goes. Yours comes to you as a card (waiting, answer): promise
## to trade the other, say he is staying, or sit them both down. A rival's coach
## answers his own by the same odds and the same costs, and keeps the better player.
##
## Every club by the same rules. State, all plain dictionaries saved with the career:
##   the tie      GameState.bonds, both sides: "h" heat, "g" how often this man was
##                the one wronged, "why" CAUSES, "told" the season you were told in
##   gs.feuds     {"last": {club: season of its last ultimatum}, "card": the card,
##                "promise": {"y", "club", "who", "other"}}
##   p["feud_out"]  {"y": season he asks to leave in, "with": the other man,
##                "how": "asked" (he won't play with him) or "told" (his club chose
##                the other man), "shut": he can't be talked round}
## A save without any of it has no feuds, and every rivalry in it starts cold.

## What a feud can be over.
const CAUSES := ["spot", "captain", "fight"]
## The heat at which two rivals become bitter rivals.
const FEUD_AT := 60.0
## The heat at which bitter rivals have got over it.
const COOL_AT := 25.0
## The heat at which it comes to a head when the season ends.
const ULTIMATUM_AT := 65.0
## A week one played and the other, who plays in the same line, was fit and left out,
## before temperament.
const SPLIT := 9.0
## A final counts for this many weeks.
const FINAL_WEEKS := 3.0
## A week they won together.
const WON_TOGETHER := 1.5
## Winning the flag together.
const FLAG_TOGETHER := 40.0
## A week under a captain with CAPTAIN_FROM leadership or more.
const CAPTAIN := 0.5
const CAPTAIN_FROM := 75
## The coach backs one of them over the other.
const BACKED := 8.0
## One is made captain instead of the other.
const PASSED := 35.0
## They fight at training.
const FIGHT := 30.0
## Percent of the weeks two of a club's players fight at training. Yours can on a card too.
const FIGHT_CHANCE := 4.0
## Percent of those fights that are between two who are rivals already.
const FIGHT_RIVALS := 60.0
## The share of the heat left after a summer apart.
const SUMMER := 0.6
## How quick each temperament is to hold it against a teammate.
const TEMPER := {"fiery": 1.6, "competitor": 1.25, "mercurial": 1.25, "leader": 1.0, "mercenary": 0.9,
		"clubman": 0.7, "professional": 0.6, "quiet_achiever": 0.6}
## Both must be among this many of the club's best for it to come to a head.
const MATTERS := 30
## The fewest seasons between two ultimatums at a club.
const QUIET := 3
## The oldest man who gives one.
const OLDEST := 32.0

## The man who gave the ultimatum, promised his way: opinion points.
const PROMISED := 6
## The promise broken: his opinion, for good.
const BROKE := -10
## Told no: the man who asked, and the man you kept.
const REFUSED := -6
const KEPT_HIM := 6
## Sat down together and it failed: both.
const TALK_FAILED := -5
## What saying nothing at all costs the club's Togetherness.
const IGNORED_TOGETHER := -3
## The odds of peace: level, a point of each for the captain's leadership and for
## what the two of them think of the coach over 50, and the ends.
const PEACE := 35.0
const PEACE_CAPTAIN := 0.6
const PEACE_OPINION := 0.6
const PEACE_MIN := 10
const PEACE_MAX := 75
## A rival coach sits them down at these odds of peace or better.
const RIVAL_TALKS_AT := 50


# ---------------------------------------------------------------------------
# The tie
# ---------------------------------------------------------------------------

static func _tie(gs, a: String, b: String) -> Dictionary:
	return Bonds.of(gs.bonds, a).get(b, {})


static func _is_rivalry(e: Dictionary) -> bool:
	return str(e.get("k", "")) in ["rival", "feud"]


static func heat(gs, a: String, b: String) -> float:
	return float(_tie(gs, a, b).get("h", 0.0))


static func _name(p: Dictionary) -> String:
	return GameDB.player_display_name(p)


## His surname, for a line or a card that has named him in full already. His full name when
## `other`, the man he is named beside, has the same one.
static func surname(p: Dictionary, other: Dictionary) -> String:
	var mine := _last(p)
	return _name(p) if mine == _last(other) else mine


static func _last(p: Dictionary) -> String:
	var full := _name(p)
	var last := GameDB.card_surname(p)
	return last if full.ends_with(" " + last) else full.get_slice(" ", full.get_slice_count(" ") - 1)


## How quick this man is to hold a grudge against a teammate.
static func temper(p: Dictionary) -> float:
	var t := Temperament.of(p)
	if t.is_empty():
		return 1.0
	var sum := 0.0
	for k in t:
		sum += float(TEMPER.get(str(k), 1.0))
	return sum / float(t.size())


## Moves the heat between two teammates who are rivals already. `wronged`: whose
## complaint it is, "" for neither.
static func _warm(gs, a: String, b: String, d: float, why := "", wronged := "") -> void:
	var e := _tie(gs, a, b)
	if not _is_rivalry(e):
		return
	var m := _tie(gs, b, a)
	var h := clampf(float(e.get("h", 0.0)) + d, 0.0, 100.0)
	for side in [[a, e], [b, m]]:
		side[1]["h"] = h
		if why != "":
			side[1]["why"] = why
		if str(side[0]) == wronged:
			side[1]["g"] = int(side[1].get("g", 0)) + 1


## Something happened between two teammates: they are rivals from now on, if they
## weren't, and it is this much worse. Family, mentors and close mates get past it.
static func clash(gs, a: String, b: String, d: float, why: String, wronged := "") -> void:
	gs.bonds = Bonds.ensure(gs.bonds)
	if a == "" or b == "" or a == b:
		return
	var e := _tie(gs, a, b)
	if not _is_rivalry(e):
		if str(e.get("k", "")) in ["family", "mate", "mentor", "protege"]:
			return
		Bonds.form(gs.bonds, a, b, "rival", 1, int(gs.season_year))
	_warm(gs, a, b, d, why, wronged)
	_settle_kind(gs, str(gs.my_club) if not (gs.list_player(a) as Dictionary).is_empty() else "", a, b)


## A card makes two of yours rivals (op "bond", kind "rival"): a feud they already
## have is never turned back into a plain rivalry.
static func card_rivals(gs, a: String, b: String, s: int, tid: String) -> void:
	gs.bonds = Bonds.ensure(gs.bonds)
	if not _is_rivalry(_tie(gs, a, b)):
		Bonds.form(gs.bonds, a, b, "rival", s, int(gs.season_year))
	if tid == "training_match_sim_heated":
		var filmed := Documentary.fight(gs, str(gs.my_club), a, b)
		clash(gs, a, b, FIGHT, "fight")
		Documentary.fought(gs, str(gs.my_club), filmed)
	else:
		# The card picks `a` for the spot `b` holds.
		clash(gs, a, b, BACKED, "spot", b)


## You backed one of yours with a run of games: his rivals take it badly.
static func backed(gs, id: String) -> void:
	for t in gs.bond_ties(id):
		if bool(t["same_club"]) and str(t["kind"]) in ["rival", "feud"]:
			clash(gs, id, str(t["id"]), BACKED, "spot", str(t["id"]))


## You named a captain and passed over the men in `passed`.
static func captain_named(gs, captain: String, passed: Array) -> void:
	for id in passed:
		if captain != "" and str(id) != captain:
			clash(gs, captain, str(id), PASSED, "captain", str(id))


## A rivalry turns bitter, or a feud ends, where the heat says so.
static func _settle_kind(gs, club: String, a: String, b: String) -> void:
	var e := _tie(gs, a, b)
	var h := float(e.get("h", 0.0))
	var k := str(e.get("k", ""))
	if k == "rival" and h >= FEUD_AT and not _has_feud(gs, a) and not _has_feud(gs, b):
		for side in [e, _tie(gs, b, a)]:
			side["k"] = "feud"
			side["s"] = 2
			side["fy"] = int(gs.season_year)
			if not side.has("why"):
				side["why"] = "spot"
		if club != "" and club == str(gs.my_club) and int(e.get("told", 0)) != int(gs.season_year):
			e["told"] = int(gs.season_year)
			_tie(gs, b, a)["told"] = int(gs.season_year)
			gs.add_news("club", warning_line(gs, a, b))
		Documentary.feud(gs, club, a, b)
	elif k == "feud" and h <= COOL_AT:
		_make_peace(gs, a, b)
		if club != "" and club == str(gs.my_club):
			gs.add_news("club", "%s and %s have put their feud behind them." % [_name(gs._player_now(a)), _name(gs._player_now(b))])


## Their coach has got them talking: they are rivals for a spot again, and nothing is held (Documentary).
static func make_up(gs, a: String, b: String) -> void:
	_make_peace(gs, a, b)


## Are these two still at each other?
static func at_odds(gs, a: String, b: String) -> bool:
	var e := _tie(gs, a, b)
	return _is_rivalry(e) and float(e.get("h", 0.0)) > COOL_AT


static func _has_feud(gs, id: String) -> bool:
	var o := Bonds.of(gs.bonds, id)
	for x in o:
		if str(o[x]["k"]) == "feud":
			return true
	return false


## The feud is over: they are rivals for a spot again, and nothing is held.
static func _make_peace(gs, a: String, b: String) -> void:
	for side in [_tie(gs, a, b), _tie(gs, b, a)]:
		side["k"] = "rival"
		side["s"] = 1
		side["h"] = 0.0
		side["g"] = 0
		side.erase("why")
		side.erase("fy")


# ---------------------------------------------------------------------------
# The weeks
# ---------------------------------------------------------------------------

## After a round (GameState._opinion_after_round): every club's rivals.
static func after_round(gs, results: Array) -> void:
	if gs.season == null:
		return
	gs.bonds = Bonds.ensure(gs.bonds)
	for res in results:
		var roster: Array = (res as Dictionary).get("roster", [])
		var score: Array = (res as Dictionary).get("score", [0, 0])
		for side in roster.size():
			var code := str(res.get("home" if side == 0 else "away", ""))
			if not gs.season.lists.has(code):
				continue
			var played := {}
			for r in roster[side]:
				played[str(r["id"])] = true
			club_round(gs, code, played, int(score[side]) > int(score[1 - side]), (res as Dictionary).has("tag"),
					str((res as Dictionary).get("tag", "")) == "GF")


## One club's week: `played` {id: true}, `won`, a final or the Grand Final.
static func club_round(gs, code: String, played: Dictionary, won: bool, final := false, grand := false) -> void:
	var by_id := {}
	for p in gs.season.lists[code]:
		by_id[str(p["id"])] = p
	var cap := _captain(gs, code, [])
	var calm := CAPTAIN if not cap.is_empty() and Leadership.of(cap) >= CAPTAIN_FROM else 0.0
	for pair in pairs(gs, by_id):
		var a := str(pair[0])
		var b := str(pair[1])
		var d := -calm if not str(cap.get("id", "")) in [a, b] else 0.0
		var out := ""
		if played.has(a) and played.has(b):
			if won:
				d -= FLAG_TOGETHER if grand else WON_TOGETHER
		elif played.has(a) or played.has(b):
			out = b if played.has(a) else a
			if _fit(gs, by_id[out]) and str(by_id[a].get("role", "")) == str(by_id[b].get("role", "")):
				d += SPLIT * temper(by_id[out]) * (FINAL_WEEKS if final else 1.0)
			else:
				out = ""
		if d == 0.0:
			continue
		_warm(gs, a, b, d, "spot" if out != "" and not _tie(gs, a, b).has("why") else "", out)
		_settle_kind(gs, code, a, b)
	_training_fight(gs, code, by_id)


## The rivalries inside one club, each pair once.
static func pairs(gs, by_id: Dictionary) -> Array:
	var out := []
	var ids := by_id.keys()
	ids.sort()
	for a in ids:
		var ties := Bonds.of(gs.bonds, str(a))
		for b in ties:
			if str(a) < str(b) and by_id.has(str(b)) and _is_rivalry(ties[b]):
				out.append([str(a), str(b)])
	return out


static func _fit(gs, p: Dictionary) -> bool:
	return int(p.get("injury_weeks", 0)) <= 0 and not gs._round_unavailable.has(str(p["id"])) \
			and not gs._round_no_room.has(str(p["id"]))


## Two of a club's players may fight at training. Yours is in the news. Its own seeded roll.
static func _training_fight(gs, code: String, by_id: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["feud_fight", int(gs.career_seed), int(gs.season_year), int(gs.story_week()), code])
	if rng.randf() * 100.0 >= FIGHT_CHANCE:
		return
	# The men who train with the side: its best MATTERS who are fit.
	var men := by_id.values().filter(func(p): return int(p.get("injury_weeks", 0)) <= 0)
	men.sort_custom(func(x, y):
		var ox := int(Rating.ovr(x, 0))
		var oy := int(Rating.ovr(y, 0))
		return ox > oy if ox != oy else str(x["id"]) < str(y["id"]))
	var ids := men.slice(0, MATTERS).map(func(p): return str(p["id"]))
	if ids.size() < 2:
		return
	var two := pairs(gs, by_id).filter(func(x): return ids.has(x[0]) and ids.has(x[1]))
	if not two.is_empty() and rng.randf() * 100.0 < FIGHT_RIVALS:
		var pair: Array = two[rng.randi() % two.size()]
		_fight(gs, code, pair[0], pair[1])
		return
	var a := str(ids[rng.randi() % ids.size()])
	ids.erase(a)
	_fight(gs, code, a, str(ids[rng.randi() % ids.size()]))


static func _fight(gs, code: String, a: String, b: String) -> void:
	var before := _tie(gs, a, b)
	if str(before.get("k", "")) in ["family", "mate", "mentor", "protege"]:
		return
	if code == str(gs.my_club):
		gs.add_news("club", "%s and %s had to be pulled apart at training." % [_name(gs._player_now(a)), _name(gs._player_now(b))])
	var filmed := Documentary.fight(gs, code, a, b)
	clash(gs, a, b, FIGHT, "" if before.has("why") else "fight")
	Documentary.fought(gs, code, filmed)


## A new season (GameState._bonds_refresh): a summer apart takes some heat out.
static func new_season(gs) -> void:
	if int(gs.feuds.get("cooled", 0)) == int(gs.season_year):
		return
	gs.feuds["cooled"] = int(gs.season_year)
	var by: Dictionary = gs.bonds.get("by", {})
	for a in by:
		for b in by[a]:
			var e: Dictionary = by[a][b]
			if e.has("h"):
				e["h"] = float(e["h"]) * SUMMER
				e["g"] = int(ceil(float(e.get("g", 0)) * SUMMER))


# ---------------------------------------------------------------------------
# The ultimatum: who gives it
# ---------------------------------------------------------------------------

## The man who gives it: the one wronged more often. After a fight, where neither
## was, the quicker-tempered of the two. {} when he couldn't go anywhere.
static func _speaker(gs, a: Dictionary, b: Dictionary) -> Dictionary:
	var ea := _tie(gs, str(a["id"]), str(b["id"]))
	var eb := _tie(gs, str(b["id"]), str(a["id"]))
	var ga := int(ea.get("g", 0))
	var gb := int(eb.get("g", 0))
	var first := a if ga > gb or (ga == gb and temper(a) >= temper(b)) else b
	if _can_go(gs, first):
		return first
	var other := b if first == a else a
	return other if str(ea.get("why", "")) == "fight" and _can_go(gs, other) else {}


## Off his first contract (row 225), of an age to move, and not retiring.
static func _can_go(gs, p: Dictionary) -> bool:
	var age := float(p.get("age", 25.0))
	return age >= TradeRequests.MIN_AGE and age <= OLDEST and not TradeRequests.first_contract(p, int(gs.season_year)) \
			and not gs.retiring_now(p) and not _going(gs, p)


## Has he had enough already, over something else (a broken group, an ambition gone sour)?
static func _going(gs, p: Dictionary) -> bool:
	return int(p.get("faction_out", 0)) == int(gs.season_year) or Ambitions.asks_out(p, int(gs.season_year))


## The feud that comes to a head at `code` this off-season: [speaker, other], or [].
static func coming_to_a_head(gs, code: String) -> Array:
	var last := int((gs.feuds.get("last", {}) as Dictionary).get(code, 0))
	if last > 0 and int(gs.season_year) - last < QUIET:
		return []
	var list: Array = gs.season.lists[code]
	var by_id := {}
	for p in list:
		by_id[str(p["id"])] = p
	var best := []
	var hot := ULTIMATUM_AT
	var rated := []
	for pair in pairs(gs, by_id):
		var e := _tie(gs, pair[0], pair[1])
		if str(e["k"]) != "feud" or float(e.get("h", 0.0)) < hot or (not best.is_empty() and float(e["h"]) <= hot):
			continue
		if rated.is_empty():
			rated = list.map(func(p): return int(Rating.ovr(p, 0)))
			rated.sort()
			rated.reverse()
		var a: Dictionary = by_id[pair[0]]
		var b: Dictionary = by_id[pair[1]]
		var bar := int(rated[mini(MATTERS, rated.size()) - 1])
		if int(Rating.ovr(a, 0)) < bar or int(Rating.ovr(b, 0)) < bar or gs.retiring_now(a) or gs.retiring_now(b) \
				or _going(gs, a) or _going(gs, b):
			continue
		var who := _speaker(gs, a, b)
		if who.is_empty():
			continue
		best = [who, b if who == a else a]
		hot = float(e["h"])
	return best


## The season is over, before any club settles its contracts (GameState.open_offseason):
## each club's worst feud comes to a head. Yours waits for you on a card.
static func season_end(gs) -> void:
	if gs.season == null:
		return
	gs.bonds = Bonds.ensure(gs.bonds)
	gs.feuds.erase("card")
	# One of yours made his mind up last year, and now his contract is up as well: he walks.
	for p in gs.my_list:
		var f := out_of(gs, str(gs.my_club), p)
		if not f.is_empty() and _unsigned(p) and not gs.retiring_now(p):
			_walks(gs, p, gs.list_player(str(f["with"])))
	for code in gs.season.lists:
		var club := str(code)
		var two := coming_to_a_head(gs, club)
		if two.is_empty():
			continue
		if not gs.feuds.has("last"):
			gs.feuds["last"] = {}
		gs.feuds["last"][club] = int(gs.season_year)
		if club == str(gs.my_club) and not gs.is_sacked():
			gs.feuds["card"] = _card(gs, two[0], two[1])
		else:
			_rival_answers(gs, club, two[0], two[1])


## A rival's coach: he sits them down when he likes his odds, and otherwise keeps
## the player worth more. The other one goes.
static func _rival_answers(gs, club: String, who: Dictionary, other: Dictionary) -> void:
	var odds := peace_chance(gs, club, who, other)
	if odds >= RIVAL_TALKS_AT and _hit(gs, who, odds):
		_make_peace(gs, str(who["id"]), str(other["id"]))
		return
	if TradePrice.points(other) >= TradePrice.points(who) or not _can_go(gs, other):
		_wants_out(who, other, "asked", int(gs.season_year))
	else:
		_wants_out(other, who, "told", int(gs.season_year))


static func _hit(gs, who: Dictionary, odds: int) -> bool:
	return StoryEngine.risk_hit(int(gs.career_seed), int(gs.season_year), 0, "feud_peace|" + str(who["id"]), odds)


static func _wants_out(p: Dictionary, other: Dictionary, how: String, year: int, shut := false) -> void:
	p["feud_out"] = {"y": year, "with": str(other["id"]), "how": how, "shut": shut}


## Why `p` of `club` wants to leave this off-season, {} when he doesn't: what he said
## stands only while the other man is still his teammate.
static func out_of(gs, club: String, p: Dictionary) -> Dictionary:
	var f: Dictionary = p.get("feud_out", {})
	if f.is_empty() or int(f["y"]) != int(gs.season_year):
		return {}
	return f if (gs.season.lists.get(club, []) as Array).any(func(q): return str(q["id"]) == str(f["with"])) else {}


## The club's captain, or its best leader when he is one of `not_in` ([ids]) or there is none.
static func _captain(gs, club: String, not_in: Array) -> Dictionary:
	var ids := Captaincy.ids(gs.captaincy.get(club, {}), "captain")
	var best := {}
	for p in gs.season.lists.get(club, []):
		if not_in.has(str(p["id"])):
			continue
		if ids.has(str(p["id"])):
			return p
		if best.is_empty() or Leadership.of(p) > Leadership.of(best):
			best = p
	return best


## The percent chance that sitting the two of them down ends it: better under a strong
## captain, and when both of them rate their coach.
static func peace_chance(gs, club: String, who: Dictionary, other: Dictionary) -> int:
	var mine := club == str(gs.my_club)
	var cap := _captain(gs, club, [str(who["id"]), str(other["id"])])
	var lead := float(Leadership.of(cap)) if not cap.is_empty() else 50.0
	var think := (float(Factions.opinion_of(gs, who, mine)) + float(Factions.opinion_of(gs, other, mine))) / 2.0
	return clampi(roundi(PEACE + (lead - 50.0) * PEACE_CAPTAIN + (think - 50.0) * PEACE_OPINION), PEACE_MIN, PEACE_MAX)


# ---------------------------------------------------------------------------
# Your card
# ---------------------------------------------------------------------------

## The card while it waits for you, or {}: both men have to be here still.
static func waiting(gs) -> Dictionary:
	var c: Dictionary = gs.feuds.get("card", {})
	if c.is_empty() or bool(c.get("resolved", false)) or int(c["year"]) != int(gs.season_year) or str(c["club"]) != str(gs.my_club) \
			or not gs.offseason_open():
		return {}
	for k in ["player_id", "player_b_id"]:
		if (gs.list_player(str(c[k])) as Dictionary).is_empty():
			return {}
	return c


## One of the two men on the card, until you answer it: neither asks for a trade over anything else.
static func held(gs, id: String) -> bool:
	var c: Dictionary = gs.feuds.get("card", {})
	return not c.is_empty() and not bool(c.get("resolved", false)) and id in [str(c["player_id"]), str(c["player_b_id"])]


## The man you have promised to move on this off-season.
static func promised_out(gs, id: String) -> bool:
	var pr: Dictionary = gs.feuds.get("promise", {})
	return str(pr.get("other", "")) == id and str(pr["club"]) == str(gs.my_club) and int(pr["y"]) == int(gs.season_year)


## One line of what an answer does: `side` "gain" or "cost", `what` its picture, `words` the few
## words on the card, `line` its whole sentence, `when` what it depends on.
static func _does(side: String, what: String, words: String, line: String, when := "") -> Dictionary:
	return {"op": "said", "side": side, "what": what, "words": words, "line": line, "when": when}


static func _signed(n: int) -> String:
	return ("+%d" % n) if n >= 0 else "\u2212%d" % -n


## What moving his opinion of you by `d` points really does from where it stands.
static func _step(gs, p: Dictionary, d: int) -> int:
	return Opinion.opinion_move(Opinion.value(gs.relations, Opinion.player_key(str(p["id"]))), d * Opinion.PER_POINT)


static func _opinion_does(gs, p: Dictionary, called: String, d: int) -> Dictionary:
	var n := _step(gs, p, d)
	return _does("gain" if d > 0 else "cost", "opinion" if d > 0 else "opinion-", "%s opinion of you %s" % [CopyRules.possessive(called), _signed(n)],
			"%s opinion of you %s by %d out of 100." % [CopyRules.possessive(called), "rises" if d > 0 else "falls", absi(n)])


## What he says he will do.
static func _threat(year_out: bool) -> String:
	return "I won't sign another contract" if year_out else "I'll ask for a trade myself"


## His complaint in his own words, straight after he has named the other man. You may have taken over
## since the season ended: then it was the coach before you who picked the side and named the captain.
static func complaint(gs, who: Dictionary, other: Dictionary) -> String:
	var yours := not ClubMoves.just_arrived(gs)
	match str(_tie(gs, str(who["id"]), str(other["id"])).get("why", "spot")):
		"captain":
			if not yours:
				return "He was made captain instead of me." if int(_tie(gs, str(who["id"]), str(other["id"])).get("g", 0)) > 0 \
						else "We've been at each other since he was made captain."
			return "You made him captain instead of me." if int(_tie(gs, str(who["id"]), str(other["id"])).get("g", 0)) > 0 \
					else "We've been at each other since you named the captain."
		"fight":
			return "We've had to be pulled apart at training, and nothing has changed since."
	return "You keep picking him ahead of me." if yours else "He kept getting picked ahead of me."


static func _card(gs, who: Dictionary, other: Dictionary) -> Dictionary:
	# The title names both in full, and he says the other man's whole name; the rest is surnames.
	var w := surname(who, other)
	var o := surname(other, who)
	var done := _unsigned(who)
	var goes := "%s won't re-sign" % w if done else "%s asks to leave" % w
	var goes_line := "%s won't sign another contract with us, so he leaves when his contract ends." % w if done \
			else "%s asks for a trade. Clubs offer less for a player who has asked to leave." % w
	# The other man's own contract is up: he is let go, not traded.
	var up := _unsigned(other)
	var way := "let %s go" % o if up else "trade %s" % o
	var odds := peace_chance(gs, str(gs.my_club), who, other)
	var promise := [_opinion_does(gs, who, w, PROMISED),
			_does("cost", "promise", "Your promise: %s is gone %s" % [o, "when his contract ends" if up else "before trades close"],
			"You let %s go when his contract ends. If you sign him again, you've broken your promise. %s opinion of you falls by %d out of 100, your Respect falls by %d, and %s asks to leave." % [
			o, CopyRules.possessive(w), absi(_step(gs, who, BROKE)), absi(int(Promises.BROKEN["him_out"][0])), w] if up else "If %s is still one of our players when trades close, you've broken your promise. %s opinion of you falls by %d out of 100, your Respect falls by %d, and %s asks to leave." % [
			o, CopyRules.possessive(w), absi(_step(gs, who, BROKE)), absi(int(Promises.BROKEN["him_out"][0])), w])]
	for f in gs.bond_fallout_moves(str(other["id"]), "delist" if up else "trade"):
		if str(f["id"]) != str(who["id"]) and int(f["opinion"]) < 0:
			var m: Dictionary = gs.list_player(str(f["id"]))
			promise.append(_does("cost", "opinion-", "%s opinion of you %s" % [CopyRules.possessive(_name(m)), _signed(int(f["opinion"]))],
					"%s is close to %s. If you %s, %s opinion of you falls by %d out of 100." % [_name(m), o, way,
					CopyRules.possessive(_name(m) if _last(m) == _last(who) else surname(m, other)), absi(int(f["opinion"]))], "if you %s" % way))
	if Promises.owes(gs, str(other["id"]), "stays"):
		promise.append(_does("cost", "promise", "You promised %s he was staying" % o,
				"You promised %s that he was staying. If he goes, you've broken that promise." % o))
	return {"key": "feud", "tid": "feud_ultimatum", "category": "contracts", "year": int(gs.season_year), "club": str(gs.my_club),
			"player_id": str(who["id"]), "player_b_id": str(other["id"]), "facts": {}, "resolved": false,
			"title": "%s won't play with %s again" % [_name(who), _name(other)],
			"text": "%s walks into your office and shuts the door. \"I'm not playing another season with %s. %s %s, or %s.\"" % [
					w, _name(other), complaint(gs, who, other), "Let him go when his contract ends" if up else "Trade him", _threat(done)],
			"unanswered": {"hint": "If you haven't answered when trades close, %s makes up his mind to leave, and you can't talk him out of it. The whole team is less united." % w},
			"options": [
				{"key": "promise", "label": "Promise %s you'll %s" % [w, way], "effects": promise},
				{"key": "refuse", "label": "Tell %s that %s is staying" % [w, o], "effects": [
					_opinion_does(gs, other, o, KEPT_HIM), _does("cost", "leaves", goes, goes_line), _opinion_does(gs, who, w, REFUSED)]},
				{"key": "talk", "label": "Sit them both down", "effects": [
					_does("gain", "together", "%s and %s make peace" % [w, o], "%s and %s agree to put it behind them, and both of them stay." % [w, o],
							"%d%% chance" % odds),
					_does("cost", "leaves", goes, "It doesn't work. " + goes_line, "%d%% chance" % (100 - odds)),
					_does("cost", "opinion-", "Both players' opinion of you %s" % _signed(TALK_FAILED),
							"It doesn't work. %s opinion of you falls by %d out of 100, and %s opinion of you falls by %d out of 100." % [
							CopyRules.possessive(w), absi(_step(gs, who, TALK_FAILED)), CopyRules.possessive(o), absi(_step(gs, other, TALK_FAILED))],
							"%d%% chance" % (100 - odds))]}],
			"odds": odds}


static func _move(gs, p: Dictionary, d: int, why: String, for_good := false) -> void:
	Opinion.card_move(gs.relations, Opinion.player_key(str(p["id"])), d * Opinion.PER_POINT, why, int(gs.season_year),
			"Off-season", for_good, str(gs.my_club))


## You answer with choice `i`. Returns what happened, in words, "" when it can't be answered.
static func answer(gs, i: int) -> String:
	var c := waiting(gs)
	if c.is_empty() or i < 0 or i >= (c["options"] as Array).size():
		return ""
	var who: Dictionary = gs.list_player(str(c["player_id"]))
	var other: Dictionary = gs.list_player(str(c["player_b_id"]))
	var w := surname(who, other)
	var o := surname(other, who)
	var out := ""
	match str(c["options"][i]["key"]):
		"promise":
			_move(gs, who, PROMISED, "You promised him that %s would go" % _name(other))
			gs.feuds["promise"] = {"y": int(gs.season_year), "club": str(gs.my_club), "who": str(who["id"]), "other": str(other["id"])}
			gs._mates_cache = {}   # no brother or best mate holds him here now (MateMoves.holds)
			Promises.made(gs, who, "him_out")
			out = "%s shakes your hand and says he'll hold you to it. %s" % [w, "%s can look for a new club when his contract ends." % o \
					if _unsigned(other) else "You have until trades close to trade %s." % o]
		"refuse":
			_move(gs, other, KEPT_HIM, "You kept him when %s wanted him gone" % _name(who))
			_move(gs, who, REFUSED, "You chose %s over him" % _name(other))
			out = "%s hears that you stood by him. %s" % [o, _goes(gs, who, other)]
		"talk":
			if _hit(gs, who, int(c["odds"])):
				_make_peace(gs, str(who["id"]), str(other["id"]))
				out = "It takes two hours, but %s and %s shake hands. Both of them are staying." % [w, o]
			else:
				_move(gs, who, TALK_FAILED, "You made him sit down with %s" % _name(other))
				_move(gs, other, TALK_FAILED, "You made him sit down with %s" % _name(who))
				out = "%s and %s end up shouting at each other. %s" % [w, o, _goes(gs, who, other)]
	c["resolved"] = true
	c["choice"] = i
	c["outcome"] = out
	gs.mark_dirty()
	return out


## He is leaving now: his contract is up and he won't sign another, or he asks for a
## trade and the clubs he names make their offers. Returns it in words.
static func _goes(gs, who: Dictionary, other: Dictionary) -> String:
	var w := surname(who, other)
	if _unsigned(who):
		_walks(gs, who, other)
		return _wont_sign(w, surname(other, who))
	_wants_out(who, other, "asked", int(gs.season_year))
	var ask: Dictionary = gs.ask_out_now(str(who["id"]))
	if ask.is_empty():
		return "%s wants to leave, but no other club would have him." % w
	return "%s asks for a trade." % w


## Is his contract up, with nothing new signed?
static func _unsigned(p: Dictionary) -> bool:
	return int(p.get("contract_years", 1)) <= 1 and not bool(p.get("resigned", false))


## Is his contract up, and has he told us he won't sign another?
static func walked_out(p: Dictionary) -> bool:
	return _unsigned(p) and bool((p.get("talks", {}) as Dictionary).get("walked", false))


static func _walks(gs, who: Dictionary, other: Dictionary) -> void:
	var talks: Dictionary = who.get("talks", {})
	talks["walked"] = true
	talks["refused"] = gs.opinion_of_you(str(who["id"]))
	who["talks"] = talks
	gs.add_news("contract", _wont_sign(_name(who), _name(other)))


static func _wont_sign(w: String, o: String) -> String:
	return "%s won't sign another contract with us, because he won't play another season with %s." % [w, o]


## Trades close (GameState._close_free_agency), before the lists are settled: a promise
## is kept or broken, and a card you never answered answers itself.
static func close(gs) -> void:
	var c := waiting(gs)
	if not c.is_empty():
		var who: Dictionary = gs.list_player(str(c["player_id"]))
		var other: Dictionary = gs.list_player(str(c["player_b_id"]))
		c["resolved"] = true
		c["outcome"] = "You never gave %s an answer." % surname(who, other)
		gs._culture_move(str(gs.my_club), "together", IGNORED_TOGETHER, "You never answered %s about %s" % [_name(who), _name(other)])
		_goes_later(gs, who, other)
	var pr: Dictionary = gs.feuds.get("promise", {})
	if pr.is_empty():
		return
	gs.feuds.erase("promise")
	if str(pr["club"]) != str(gs.my_club) or int(pr["y"]) != int(gs.season_year):
		return
	var man: Dictionary = gs.list_player(str(pr["who"]))
	if man.is_empty():
		return   # he has gone himself: there is nobody left to keep it to
	var out: Dictionary = gs.list_player(str(pr["other"]))
	if not out.is_empty() and _unsigned(out):
		# You promised to let him go, and you signed nothing: he goes to free agency.
		var talks: Dictionary = out.get("talks", {})
		talks["walked"] = true
		out["talks"] = talks
		out = {}
	if out.is_empty():
		Promises.settle(gs, man, "him_out", "kept")
		return
	Promises.settle(gs, man, "him_out", "broken")
	_move(gs, man, BROKE, "You promised him that %s would go, and %s is still here" % [_name(out), surname(out, man)], true)
	gs.add_news("club", "You promised %s that %s would go, and %s is still here." % [_name(man), _name(out), surname(out, man)])
	_goes_later(gs, man, out)


## Trades are closed: out of contract he walks now, otherwise he asks for a trade when
## they next open, and nobody talks him out of it.
static func _goes_later(gs, who: Dictionary, other: Dictionary) -> void:
	if _unsigned(who):
		_walks(gs, who, other)
		return
	_wants_out(who, other, "asked", int(gs.season_year) + 1, true)
	gs.add_news("club", "%s says he'll ask for a trade after next season if %s is still here." % [_name(who), _name(other)])


# ---------------------------------------------------------------------------
# The words
# ---------------------------------------------------------------------------

## You are told once, when it turns bitter.
static func warning_line(gs, a: String, b: String) -> String:
	var ea := _tie(gs, a, b)
	var eb := _tie(gs, b, a)
	var first := a if int(ea.get("g", 0)) >= int(eb.get("g", 0)) else b
	var one: Dictionary = gs._player_now(first)
	var two: Dictionary = gs._player_now(b if first == a else a)
	var w := surname(one, two)
	var o := surname(two, one)
	var why := cause_line(gs, a, b)
	if why == "":
		why = "The two of them had to be pulled apart at training, and neither has let it go."
	return "%s and %s aren't speaking. %s If it gets worse, one of them could want to leave." % [_name(one), _name(two), why]


## What one of them holds against the other, in a sentence, or "" when it is only that they fought.
static func cause_line(gs, a: String, b: String) -> String:
	var ea := _tie(gs, a, b)
	var eb := _tie(gs, b, a)
	var first := a if int(ea.get("g", 0)) >= int(eb.get("g", 0)) else b
	var one: Dictionary = gs._player_now(first)
	var two: Dictionary = gs._player_now(b if first == a else a)
	match str(ea.get("why", "spot")):
		"spot":
			return "%s is angry that %s keeps getting picked ahead of him." % [surname(one, two), surname(two, one)]
		"captain":
			return "%s is angry that %s was made captain instead of him." % [surname(one, two), surname(two, one)]
	return ""


## A trade request over a feud, for the news and his card.
static func request_line(gs, p: Dictionary, ask: Dictionary, at: String, to: String) -> String:
	var other: Dictionary = gs._player_now(str(ask.get("with", "")))
	var o := _name(other) if not other.is_empty() else "one of his teammates"
	var why := "has asked for a trade, because he won't play another season with his teammate %s" % o
	if str(ask.get("how", "asked")) == "told":
		why = "has been told he can leave, because his teammate %s won't play another season with him" % o
	var called := surname(p, other)
	var ours := ""
	if (ask.get("put", []) as Array).has(str(gs.my_club)):
		ours = PlayerManagers.put_line(p, called)
	elif (ask.get("cut", []) as Array).has(str(gs.my_club)):
		ours = " " + PlayerManagers.cut_why(gs, p, called)
	return "%s (%s) %s. %s would go to %s.%s" % [_name(p), at, why, called, to, ours]


## What you owe him, for his profile (Promises.of), or "".
static func promise_line(gs, id: String) -> String:
	var pr: Dictionary = gs.feuds.get("promise", {})
	if str(pr.get("who", "")) != id or str(pr.get("club", "")) != str(gs.my_club):
		return ""
	return "Promised that %s will be gone when trades close." % _name(gs._player_now(str(pr["other"])))
