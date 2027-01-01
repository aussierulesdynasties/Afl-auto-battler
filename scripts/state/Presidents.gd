class_name Presidents
extends RefCounted
## The club presidents (director, 2026-12-31: "Build it like this", to the draft of six wants,
## turning on you, the vote and the new man). One at every club, by the same rules:
##   the want     one thing he asks for on top of the board's goal, for as long as he is there
##   the season   delivered or missed, it moves the board's confidence at the season's close
##   turning      two misses running and he turns on his coach; a third and he sacks him, goal met
##                or not, unless a flag in the last three seasons protects him
##   the vote     the year after he turns a challenger runs against him. You may back the
##                challenger, with the odds on the card (arc "president_vote" in coach_arcs.json)
##   the new man  he comes by a vote or when the last one steps down, wants something else, and
##                wants a word with you (arc "president_meets")
## The board's own goal never moves for him (DIRECTOR_BIBLE 5.59): his want sits beside it.
## Every president is invented. Nothing here reaches a match.
##
## gs.presidents: {"judged": the last season judged, club: {
##   "president"  his name            "want"     WANTS
##   "rival"      the club he can't stand ("enemy")
##   "from"       the first season he judges   "ends"  the season his last term ends
##   "coach"      whose misses these are: YOU, or a coach's cid      "misses"  running
##   "got"        what he got each of those seasons (debuts, for "kids")
##   "promise"    the season you promised him it     "vote"  the last season a vote was held
##   "tries"      challengers who have lost to him   "n"     how many the club has had
##   "new"        he hasn't had his first word with you     "backed"  you backed him in
##   "sack"       the season he sacked his coach     "said"  what he made of the last season
##   "in"         who has come since the last close, rated STAR or better
##   "out"        who was traded or cut since then with SERVED games for the club}}
## A save from before this has none: they are made as it loads and judge from the next season.

## The news kind (NewsFront.story).
const KIND := "president"
## The arcs: a new president's first word with you, and the vote against one who has turned.
const ARC_MEETS := "president_meets"
const ARC_VOTE := "president_vote"
## You, as the coach whose misses are counted.
const YOU := "you"
## What a president can want.
const WANTS := ["glory", "kids", "name", "books", "enemy", "loyal"]
## The wants settled in the off-season before the season he judges.
const OFFSEASON := ["name", "loyal"]
## Debuts by players MediaConference.is_young in a season.
const DEBUTS := 3
## The rating of a big name.
const STAR := 82
## Games for the club that make a man one of its own.
const SERVED := 150
## The board's confidence when he gets what he wants, and when he doesn't.
const MET := 5
const MISSED := -8
## The same when you had promised it to his face.
const MISSED_PROMISE := -12
## Misses running before he turns on his coach, and before he sacks him.
const TURNS := 2
const SACKS := 3
## A flag this season or in the ones before it, this many in all, protects a coach.
const FLAG_SAVES := 3
## The seasons a president serves if no vote ends it sooner.
const TERM := [3, 6]
## A challenger's chance out of 100: when the club made the finals last season, what a season out
## of them adds, and what your backing adds.
const VOTE := 35
const VOTE_OUT := 15
const VOTE_BACKED := 10
## The board's confidence when the man you backed loses, and the least he starts you on if he wins.
const LOST_VOTE := -8
const NEW_BOARD := 60


# ---------------------------------------------------------------------------
# Who they are
# ---------------------------------------------------------------------------

## `club`'s president, made if it has none.
static func of(gs, club: String) -> Dictionary:
	if not (gs.presidents.get(club) is Dictionary):
		gs.presidents[club] = _first(gs, club)
	return gs.presidents[club]


## Every club playing has one, and one whose club has gone is dropped.
static func ensure(gs) -> void:
	if gs.season == null:
		return
	for code in gs.season.clubs:
		of(gs, str(code))


## `club`'s president by name.
static func name_of(gs, club: String) -> String:
	return str(of(gs, club)["president"])


## The president a club has when the career first asks: the name an older save already gave him.
static func _first(gs, club: String) -> Dictionary:
	var name := ""
	if club == str(gs.my_club) and gs.coach_arcs is Dictionary:
		var st: Dictionary = gs.coach_arcs
		name = str((st.get("people", {}) as Dictionary).get("chairman", ""))
	if name == "":
		name = _new_name(gs, club, 0, 0)
	var year := int(gs.season_year)
	var r := _make(gs, club, name, "", 0)
	# Under way already, a want the last off-season settled, or no kids on the list to play: he
	# counts from the next season.
	r["from"] = year + 1 if gs.season == null or gs.season.round_index > 0 or OFFSEASON.has(str(r["want"])) \
			or (str(r["want"]) == "kids" and _yet_to_play(gs, club) < DEBUTS) else year
	# He was there before you came: part of his time is gone.
	r["ends"] = year + _roll(gs, "%s|ends|0" % club, 1, int(TERM[1]) - 1)
	return r


## How many of `club`'s players could still debut for him: 21 or under, and yet to play a senior game.
static func _yet_to_play(gs, club: String) -> int:
	var n := 0
	for p in gs.season.lists.get(club, []):
		if MediaConference.is_young(float(p.get("age", 99))) and gs.games_played(p) == 0:
			n += 1
	return n


## A president of `club`, the `n`th the career has seen there, who doesn't want what the last did.
static func _make(gs, club: String, name: String, last_want: String, n: int) -> Dictionary:
	var can := WANTS.filter(func(w): return w != last_want and _suits(gs, club, w))
	var want: String = can[_roll(gs, "%s|want|%d" % [club, n], 0, can.size() - 1)]
	return {"president": name, "want": want, "rival": rival_of(gs, club) if want == "enemy" else "", "from": 0, "ends": 0,
			"coach": _coach(gs, club), "misses": 0, "got": [], "promise": 0, "vote": 0, "tries": 0, "n": n,
			"new": false, "backed": false, "sack": 0, "said": "", "in": [], "out": []}


## Whether `want` means anything at `club`: a club with no rival has nobody to beat, and one
## that can't spend past the soft cap never pays the tax.
static func _suits(gs, club: String, want: String) -> bool:
	match want:
		"enemy":
			return rival_of(gs, club) != ""
		"books":
			return gs.season != null and gs.season.clubs.has(club) and ClubMoney.capped(int(gs.season_year)) \
					and ClubMoney.limit_for(gs, club, int(gs.season_year)) > ClubMoney.SOFT_CAP
	return true


## The club `club` most wants to beat: its first fixed rival, else the one it has the most history
## with, "" for none.
static func rival_of(gs, club: String) -> String:
	if gs.season == null:
		return ""
	for row in Rivalries.ESTABLISHED:
		for i in 2:
			if str(row[i]) == club and gs.season.clubs.has(str(row[1 - i])):
				return str(row[1 - i])
	var best := ""
	var most := 0
	for code in gs.season.clubs:
		var other := str(code)
		if other == club or not Rivalries.rivals(gs.rivalry_history, club, other):
			continue
		var score := Rivalries.hurts(gs.rivalry_history, club, other).size()
		if score > most:
			most = score
			best = other
	return best


## An invented name nobody in the career's football departments or boardrooms has.
static func _new_name(gs, club: String, n: int, tries: int) -> String:
	var taken := {}
	for cid in gs.coaches:
		var c: Dictionary = gs.coaches[cid]
		for k in ["name", "generic_name", "real_name"]:
			taken[str(c.get(k, ""))] = true
	for code in gs.presidents:
		if gs.presidents[code] is Dictionary:
			taken[str((gs.presidents[code] as Dictionary).get("president", ""))] = true
	var key := "president|" + club if n == 0 and tries == 0 else "president|%s|%d|%d" % [club, n, tries]
	var name := ClubArcs._gen_name(int(gs.career_seed), key)
	var again := 0
	while taken.has(name) and again < 20:
		again += 1
		name = ClubArcs._gen_name(int(gs.career_seed), "%s|again%d" % [key, again])
	return name


## A whole number from `low` to `high`, the same every time for this career and `key`.
static func _roll(gs, key: String, low: int, high: int) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("president|%d|%s" % [int(gs.career_seed), key])
	return rng.randi_range(low, maxi(low, high))


## Whose misses are being counted at `club`.
static func _coach(gs, club: String) -> String:
	if club == str(gs.my_club) and club != "":
		return YOU
	return "" if gs.coaches.is_empty() else str(Coaches.staff(gs.coaches, club).get("SC", ""))


## A coach answers only for his own seasons: a new one starts level with the president.
static func _sync(gs, club: String, r: Dictionary) -> void:
	var now := _coach(gs, club)
	if str(r.get("coach", "")) == now:
		return
	r.merge({"coach": now, "misses": 0, "got": [], "promise": 0, "new": false, "backed": false, "said": ""}, true)


# ---------------------------------------------------------------------------
# What he counts between one season's close and the next
# ---------------------------------------------------------------------------

## `p` is about to join `club` from somewhere else.
static func came(gs, club: String, p: Dictionary) -> void:
	if gs.season == null or not gs.season.clubs.has(club) or int(Rating.ovr(p, 0)) < STAR:
		return
	var r := of(gs, club)
	if not (r["in"] as Array).has(str(p.get("id", ""))):
		(r["in"] as Array).append(str(p.get("id", "")))


## `p` has left `club` (`how`: Departures.HOW). Only a trade or a cut is the coach's doing.
static func left(gs, club: String, p: Dictionary, how: String) -> void:
	if gs.season == null or not gs.season.clubs.has(club) or not ["traded", "delisted"].has(how) \
			or int((gs.club_tally(p, club) as Dictionary)["games"]) < SERVED:
		return
	(of(gs, club)["out"] as Array).append(GameDB.player_display_name(p))


## The most a rival's departments may cost, in $m, when its president wants no tax.
static func room_m(gs, club: String, year: int) -> float:
	if club == str(gs.my_club) or not ClubMoney.capped(year) or str(of(gs, club)["want"]) != "books":
		return INF
	return (ClubMoney.SOFT_CAP - ClubMoney.wages(gs, club)) / 1000000.0


# ---------------------------------------------------------------------------
# The season's close
# ---------------------------------------------------------------------------

## The season is over, before the board gives its verdict: any vote still owed is held, each
## president judges his coach, and those whose time is up make way. Once a season.
static func season_end(gs) -> void:
	var year := int(gs.season_year)
	if gs.season == null or int(gs.presidents.get("judged", 0)) >= year:
		return
	ensure(gs)
	gs.presidents["judged"] = year
	var rows: Array = gs.season.ladder_sorted()
	var debuts := _debuts(gs)
	var changed := []
	for i in rows.size():
		var club := str(rows[i]["code"])
		var r := of(gs, club)
		_sync(gs, club, r)
		var before := str(r["president"])
		if int(r["misses"]) >= TURNS and int(r["vote"]) != year:
			vote(gs, club, false)
			r = of(gs, club)
		if int(r["from"]) <= year:
			_judge(gs, club, r, i + 1, int(rows[i].get("w", 0)), rows.size(), int(debuts.get(club, 0)))
		if int(r["ends"]) <= year and int(r["misses"]) < TURNS:
			_make_way(gs, club, i + 1)
			r = of(gs, club)
		r["in"] = []
		r["out"] = []
		if club != str(gs.my_club) and str(r["president"]) != before:
			changed.append([str(r["president"]), GameDB.club_name(club)])
	if not changed.is_empty():
		gs.add_news(KIND, _rivals_news(changed))


## One season of `club`'s president: got it or not, the board's confidence, and what it does to the coach.
static func _judge(gs, club: String, r: Dictionary, place: int, wins: int, clubs: int, debuts: int) -> void:
	var year := int(gs.season_year)
	var mine := club == str(gs.my_club)
	var got := _got(gs, club, r, place, wins, clubs, debuts)
	var promised := int(r["promise"]) == year
	var d := MET if got else (MISSED_PROMISE if promised else MISSED)
	_move_board(gs, club, d)
	if promised:
		r["promise"] = 0
	var line := ""
	if got:
		line = _met_line(gs, club, r, debuts) if mine else ""
		r["misses"] = 0
		r["got"] = []
	else:
		r["misses"] = int(r["misses"]) + 1
		(r["got"] as Array).append(debuts)
		line = _missed_line(gs, club, r, debuts, promised) if mine else ""
	r["said"] = line
	if mine:
		gs.add_news(KIND, line)
	if int(r["misses"]) >= SACKS and (not mine or not gs.is_sacked()) and _flag_until(gs, club) < year:
		r["sack"] = year


## Why he hasn't sacked you when he would have. No year is named: the club, not a rule, is what stops him.
const SAVED := " He wants to sack you, but the club won't let him so soon after a premiership."


## The season just over, when he got what he wants. Every line here and below is written to be
## read cold: whole sentences, and nobody called "he" where two men could be meant, and
## no numbers but the ones a choice turns on (director, 2026-12-31: "You can't just say 'his 10'",
## and "You always putting our mechanics in as player facing copy for no reason").
static func _met_line(gs, club: String, r: Dictionary, debuts: int) -> String:
	var name := str(r["president"])
	var line := "President %s is happy with you. He wanted %s, %s." % [name, wants(gs, club, "this"), _how_it_went(r, true, debuts)]
	if int(r["misses"]) >= TURNS:
		line += " %s is no longer planning to sack you." % name
	return line


## The season just over, when he missed out (`r` already counts it), and what happens next.
static func _missed_line(gs, club: String, r: Dictionary, debuts: int, promised: bool) -> String:
	var name := str(r["president"])
	var n := int(r["misses"])
	var line := "President %s %s. He wanted %s, %s." % [name, "is unhappy with you" if n < TURNS else "has turned on you",
			wants(gs, club, "this"), _how_it_went(r, false, debuts)]
	if promised:
		line += " You broke your promise to %s." % name
	if n < TURNS:
		return line
	var until := _flag_until(gs, club)
	line += " We have now let %s down %s seasons running." % [name, MatchNotes.count_word(n)]
	if n >= SACKS:
		return line + (SAVED if until >= int(gs.season_year) else "")
	if until > int(gs.season_year):
		return line + SAVED
	return line + " If we let him down again next season, he will sack you."


## How the season went for what he wants, after "this season, ": "but only two did".
static func _how_it_went(r: Dictionary, got: bool, debuts: int) -> String:
	match str(r["want"]):
		"kids":
			if got:
				return "and %s did" % MatchNotes.count_word(debuts)
			return "but none did" if debuts == 0 else "but only %s did" % MatchNotes.count_word(debuts)
		"loyal":
			return "and none was" if got else "but %s was" % str(r["out"][0]) if (r["out"] as Array).size() == 1 \
					else "but %s were" % _listed(r["out"])
	return "and we did" if got else "but we didn't"


## Whether `club`'s president got what he wants this season.
static func _got(gs, club: String, r: Dictionary, place: int, wins: int, clubs: int, debuts: int) -> bool:
	match str(r["want"]):
		"glory":
			return gs.club_goal_met(club, target(gs, club), place, wins, clubs)
		"kids":
			return debuts >= DEBUTS
		"name":
			return not (r["in"] as Array).is_empty()
		"books":
			return not (ClubMoney.entry(gs, club)["over"] as Array).any(func(y): return int(y) == int(gs.season_year))
		"enemy":
			return beat(gs, club, str(r["rival"])) != ""
	return (r["out"] as Array).is_empty()


## One step above `club`'s goal this season (ClubLife.GOAL_LADDER); above the flag there is none.
static func target(gs, club: String) -> Dictionary:
	return ClubLife.raised(gs.club_goals.get(club, {}), gs.season.clubs.size(), gs.season.finalists())


## Where `club` beat `other` this season ("Round 5", "Grand Final"), "" when it hasn't.
static func beat(gs, club: String, other: String) -> String:
	var weeks: Array = (gs.season.results as Array) + ((gs.season.finals.get("weeks", []) as Array) if gs.season.finals is Dictionary else [])
	for week in weeks:
		for m in week:
			var home := str(m.get("home", "")) == club
			if str(m.get("away" if home else "home", "")) != other or (not home and str(m.get("away", "")) != club):
				continue
			var s: Array = m.get("score", [0, 0])
			if int(s[0 if home else 1]) > int(s[1 if home else 0]):
				return str(m.get("label", "Round %d" % int(m.get("round", 0))))
	return ""


## club -> how many of its players aged 21 or under played their first senior game this season.
static func _debuts(gs) -> Dictionary:
	var out := {}
	for code in gs.season.clubs:
		out[str(code)] = debuts_at(gs, str(code))
	return out


## The same for one club: every senior game he has played was this season.
static func debuts_at(gs, club: String) -> int:
	var n := 0
	for p in gs.season.lists.get(club, []):
		var games := int((gs.season_tally.get(str(p.get("id", "")), {}) as Dictionary).get("games", 0))
		if games > 0 and Career.complete(p) and MediaConference.is_young(float(p.get("age", 99))) and gs.games_played(p) == games:
			n += 1
	return n


## The last season a flag protects `club`'s coach from his president, 0 for none.
static func _flag_until(gs, club: String) -> int:
	var year := int(gs.season_year)
	if gs.premier() == club:
		return year + FLAG_SAVES - 1
	if club != str(gs.my_club):
		var c: Dictionary = gs.coaches.get(_coach(gs, club), {})
		return int(c.get("protect_to", 0)) - 1
	var last := 0
	for h in gs.honour_roll:
		if str(h.get("my_club", "")) == club and str(h.get("premier", "")) == club:
			last = maxi(last, int(h.get("year", 0)))
	return last + FLAG_SAVES - 1 if last > 0 else 0


## `club`'s board thinks `d` more or less of its coach, by the board each club keeps (BoardPitch).
## What yours moved by, inside 0 to 100.
static func _move_board(gs, club: String, d: int) -> int:
	if club == str(gs.my_club):
		if gs.board.is_empty():
			return 0
		var before: int = gs.board_confidence()
		gs.board["confidence"] = clampi(before + d, 0, 100)
		return int(gs.board["confidence"]) - before
	var b := BoardPitch.rival_board(gs, club).duplicate()
	b["conf"] = clampi(int(b["conf"]) + d, 0, 100)
	BoardPitch._keep(gs, club, b)
	return d


## Whether `club`'s president sacks its coach at this season's close.
static func sacks(gs, club: String) -> bool:
	return club != "" and int(of(gs, club)["sack"]) == int(gs.season_year)


## Why, as the board's verdict on you.
static func sack_verdict(gs) -> String:
	return "President %s has sacked you." % name_of(gs, str(gs.my_club))


## Why, as the league's news of a rival's coach. `met`: he met the board's goal all the same.
static func sack_reason(gs, club: String, met: bool) -> String:
	var r := of(gs, club)
	var name := str(r["president"])
	var years := MatchNotes.count_word(int(r["misses"]))
	if club == str(gs.my_club):
		return "President %s wanted %s. We let %s down %s seasons running, so he sacked you" % [name, wants(gs, club, "every"), name, years]
	return "%s %s wanted %s, and the club let %s down %s seasons running" % [
			"The coach met the board's goal, but president" if met else "President", name, wants(gs, club, "every"), name, years]


# ---------------------------------------------------------------------------
# Votes and new presidents
# ---------------------------------------------------------------------------

## Who is running against `club`'s president.
static func challenger(gs, club: String) -> String:
	var r := of(gs, club)
	return _new_name(gs, club, int(r["n"]) + 1, int(r["tries"]))


## His chance out of 100.
static func odds(gs, club: String, backed := false) -> int:
	var missed: bool = int(gs.last_finish_of(club)) > int(gs.season.finalists())
	return VOTE + (VOTE_OUT if missed else 0) + (VOTE_BACKED if backed else 0)


## The members vote. `backed`: you put your name to the challenger. True when he won.
static func vote(gs, club: String, backed: bool) -> bool:
	var r := of(gs, club)
	var year := int(gs.season_year)
	r["vote"] = year
	if _roll(gs, "%s|vote|%d" % [club, year], 1, 100) <= odds(gs, club, backed):
		take_over(gs, club, backed)
		return true
	r["tries"] = int(r["tries"]) + 1
	if backed:
		_move_board(gs, club, LOST_VOTE)
	return false


## The challenger wins `club`'s presidency. `backed`: with your name to it.
static func take_over(gs, club: String, backed: bool) -> void:
	var mine := club == str(gs.my_club)
	var old := name_of(gs, club)
	var r := _succeed(gs, club, challenger(gs, club))
	r["vote"] = int(gs.season_year)
	r["backed"] = backed and mine
	if backed and mine and not gs.board.is_empty():
		gs.board["confidence"] = maxi(gs.board_confidence(), NEW_BOARD)
	if mine:
		gs.add_news(KIND, "%s has beaten %s in the vote for president of %s. %s wants %s." % [
				str(r["president"]), old, GameDB.club_name(club), str(r["president"]), wants(gs, club)])


## A president's time is up: he steps down, or loses a vote when the club missed the finals.
static func _make_way(gs, club: String, place: int) -> void:
	if place > int(gs.season.finalists()):
		take_over(gs, club, false)
		return
	var old := name_of(gs, club)
	var r := _succeed(gs, club, challenger(gs, club))
	if club == str(gs.my_club):
		gs.add_news(KIND, "%s has stepped down as president of %s. %s is the new president, and wants %s." % [
				old, GameDB.club_name(club), str(r["president"]), wants(gs, club)])


## A new president of `club`, who judges from next season.
static func _succeed(gs, club: String, name: String) -> Dictionary:
	var was := of(gs, club)
	var year := int(gs.season_year)
	var r := _make(gs, club, name, str(was["want"]), int(was["n"]) + 1)
	r["from"] = year + 1
	r["ends"] = year + _roll(gs, "%s|ends|%d" % [club, int(r["n"])], int(TERM[0]), int(TERM[1]))
	r["new"] = club == str(gs.my_club) and not gs.is_sacked()
	gs.presidents[club] = r
	if club == str(gs.my_club) and gs.coach_arcs is Dictionary and (gs.coach_arcs as Dictionary).get("people") is Dictionary:
		gs.coach_arcs["people"]["chairman"] = name
	return r


# ---------------------------------------------------------------------------
# The two cards
# ---------------------------------------------------------------------------

## Whether arc `kind` starts now: a new president wants his first word before or during the first
## season he judges; the vote comes in the second half of a season he starts turned on you.
static func trigger(gs, kind: String, ctx: Dictionary) -> Dictionary:
	var r := of(gs, str(gs.my_club))
	var year := int(gs.season_year)
	if str(r["coach"]) != YOU:
		return {}
	if kind == ARC_MEETS:
		return {"mem": {}} if bool(r["new"]) and int(r["from"]) == year else {}
	var rd := int((ctx["club"] as Dictionary).get("round", 0))
	return {"mem": {"ran": challenger(gs, str(gs.my_club))}} if int(r["misses"]) >= TURNS and int(r["vote"]) != year and str(ctx["phase"]) == "regular" and rd >= 12 else {}


## What the cards may name.
static func facts(gs) -> Dictionary:
	var club := str(gs.my_club)
	if club == "" or gs.season == null:
		return {}
	var r := of(gs, club)
	return {"challenger": challenger(gs, club), "president_backed": bool(r["backed"]), "president_says": _says(gs, r),
			"president_wants": wants(gs, club), "president_no": str(NO[r["want"]]),
			"president_odds": odds(gs, club), "president_odds_backed": odds(gs, club, true)}


## How you tell him no, by what he wants.
const NO := {"glory": "Tell him to be happy with the board's goal", "kids": "Tell him you pick the team",
		"enemy": "Tell him every game matters the same", "name": "Tell him you decide who we sign",
		"loyal": "Tell him you decide who we keep", "books": "Tell him you'll spend what we need"}


## What he wants, in his words.
static func _says(gs, r: Dictionary) -> String:
	match str(r["want"]):
		"glory":
			var goal := _aim(gs.board.get("goal", {}))
			var more := _aim(target(gs, str(gs.my_club)))
			return "The board wants us to %s this season. I want us to %s." % [goal, more] if more != goal else "I want us to %s this season." % goal
		"kids":
			return "I want three of our players aged 21 or under to make their AFL debuts this season."
		"name":
			return "I want us to bring in a star player before next season starts, someone rated %d or better." % STAR
		"books":
			return "I want us to keep our football spending under the soft cap this season, so the club pays no tax."
		"enemy":
			return "I want us to beat %s this season." % GameDB.club_name(str(r["rival"]))
	return "I don't want us to trade or cut any player who has played %d games for this club." % SERVED


## A card's president effect: you promise him, or the members vote with or without your backing.
## What to add to the card's result.
static func act(gs, what: String) -> String:
	var club := str(gs.my_club)
	var r := of(gs, club)
	if what == "promise":
		r["promise"] = int(gs.season_year) + (1 if OFFSEASON.has(str(r["want"])) else 0)
		return ""
	var old := str(r["president"])
	var ran := challenger(gs, club)
	if vote(gs, club, what == "back"):
		return "%s wins the vote and is our new president.%s" % [ran, " %s is grateful for your support." % ran if what == "back" else ""]
	return "%s loses the vote, and %s stays as president.%s" % [ran, old, " %s is angry that you supported %s." % [old, ran] if what == "back" else ""]


## What each does, as a card's gains and costs, from the card's own facts (facts).
static func effect_parts(told: Dictionary, what: String) -> Array:
	if what == "promise":
		return [["cost", "If you break this promise, the board's confidence in you drops %d%%. Without a promise, it would drop %d%%." % [-MISSED_PROMISE, -MISSED]]]
	var ran := str(told.get("challenger", "the challenger"))
	var him := str(told.get("chairman", "the president"))
	var backed := what == "back"
	var win := int(told.get("president_odds_backed" if backed else "president_odds", VOTE))
	return [["gain", "There is a %d%% chance that %s wins. %s" % [win, ran,
			"The board's confidence in you would then be at least %d%%." % NEW_BOARD if backed else "You would then have a new president, who has no reason to sack you."]],
			["cost", "There is a %d%% chance that %s stays as president. %s" % [100 - win, him,
			"The board's confidence in you would then drop %d%%." % -LOST_VOTE if backed else "He could still sack you after this season."]]]


## The same as chips.
static func effect_chips(told: Dictionary, what: String) -> Array:
	if what == "promise":
		return [["board", "−%d%%" % -MISSED_PROMISE, "if you break the promise"]]
	var win := int(told.get("president_odds_backed" if what == "back" else "president_odds", VOTE))
	return [["board", "New president", "%d%% chance" % win],
			["board", "−%d%%" % -LOST_VOTE if what == "back" else "Same president", "%d%% chance" % (100 - win)]]


## One of the two cards was settled; `key` is "" when you gave no answer. An unanswered vote goes ahead without you.
static func answered(gs, arc: String, key: String) -> void:
	var r := of(gs, str(gs.my_club))
	r["new"] = false
	if arc == ARC_VOTE and key == "" and int(r["vote"]) != int(gs.season_year):
		vote(gs, str(gs.my_club), false)


# ---------------------------------------------------------------------------
# In words
# ---------------------------------------------------------------------------

## What `club`'s president wants in full, after "wants": "three of our players aged 21 or under to
## make their AFL debuts each season". `when`: "each" season, "this" one, just over,
## or "every" one of several gone by.
static func wants(gs, club: String, when := "each") -> String:
	var r := of(gs, club)
	var mine := club == str(gs.my_club)
	var us := "us" if mine else "the club"
	match str(r["want"]):
		"glory":
			# Before he starts judging there is no goal to be a step above yet, nor at a club you don't coach.
			if mine and when != "every" and gs.season != null and int(r["from"]) <= int(gs.season_year):
				var aim := _aim(target(gs, club))
				var above := when == "each" and aim != _aim(gs.board.get("goal", {}))
				return "us to %s this season%s" % [aim, ", which is more than the board expects" if above else ""]
			return "%s to do better than the board expects %s season" % [us, when]
		"kids":
			return "%s of %s players aged 21 or under to make their AFL debuts %s season" % [MatchNotes.count_word(DEBUTS), "our" if mine else "the club's", when]
		"name":
			return "%s to bring in a star player %s" % [us, "every off-season" if when != "this" else "before this season"]
		"books":
			return "%s to keep football spending under the soft cap %s season" % [us, when]
		"enemy":
			return "%s to beat %s %s" % [us, GameDB.club_name(str(r["rival"])), "at least once a season" if when != "this" else "this season"]
	return "no player with %d games for the club to be traded or cut" % SERVED


## A job offer's line on who you would work for.
static func offer_line(gs, club: String) -> String:
	return "President %s wants %s." % [name_of(gs, club), wants(gs, club)]


## The same as an order, for under his name on the coach page: "We must beat Geelong at least once a season."
static func ask(gs, club: String) -> String:
	match str(of(gs, club)["want"]):
		"kids":
			return "%s of our players aged 21 or under must make their AFL debuts each season." % MatchNotes.count_word(DEBUTS).capitalize()
		"name":
			return "We must bring in a star player, rated %d or better, every off-season." % STAR
		"loyal":
			return "No player with %d games for the club can be traded or cut." % SERVED
	return "We must %s." % wants(gs, club).trim_prefix("us to ")


## A goal of the board's ladder after "to": "finish in the top four".
static func _aim(goal: Dictionary) -> String:
	var text := str(goal.get("text", "meet the board's goal"))
	return text.left(1).to_lower() + text.substr(1)


## How your president's want is going this season, "" when there is nothing to say yet.
static func progress(gs) -> String:
	var club := str(gs.my_club)
	var r := of(gs, club)
	if gs.season_closed():
		return ""
	if int(r["from"]) > int(gs.season_year):
		return "%s wants this to start next season." % str(r["president"])
	match str(r["want"]):
		"kids":
			var n := debuts_at(gs, club)
			if n == 0:
				return "No young player has made his AFL debut yet this season."
			return "%s young %s so far this season." % [MatchNotes.count_word(n).capitalize(),
					"player has made his AFL debut" if n == 1 else "players have made their AFL debuts"]
		"name":
			return "We brought in a star player before this season." if not (r["in"] as Array).is_empty() \
					else "We didn't bring in a star player before this season."
		"loyal":
			return "We haven't traded or cut any player with %d games for the club." % SERVED if (r["out"] as Array).is_empty() \
					else "We traded or cut %s, who had played %d games or more for the club." % [str(r["out"][0]), SERVED]
		"books":
			if gs.season.round_index == 0:
				return "Our football spending is %s the soft cap right now." % (
						"over" if int(ClubMoney.book(gs, club, int(gs.season_year))["tax"]) > 0 else "under")
			return "Our football spending %s the soft cap this season." % ("is under" if _got(gs, club, r, 0, 0, 0, 0) else "went over")
		"enemy":
			var other := GameDB.club_name(str(r["rival"]))
			var where := beat(gs, club, str(r["rival"]))
			return "We haven't beaten %s yet this season." % other if where == "" \
					else "We beat %s in %s." % [other, "the " + where if where.contains("Final") else where]
	return ""


## Where you stand with him, "" when level: what the next miss means (rule 60).
static func standing(gs) -> String:
	var r := of(gs, str(gs.my_club))
	if str(r["coach"]) != YOU or gs.is_sacked():
		return ""
	var next := _next_miss(gs, r)
	if int(r["promise"]) < int(gs.season_year):
		return next
	var name := str(r["president"])
	return ("You promised to give %s what he wants. %s" % [name, next]).strip_edges()


## What missing out again would do.
static func _next_miss(gs, r: Dictionary) -> String:
	var name := str(r["president"])
	match int(r["misses"]):
		0:
			return ""
		1:
			return "%s is unhappy with you, because we let him down last season." % name
	var until := _flag_until(gs, str(gs.my_club))
	var line := "%s has turned on you, because we have let him down %s seasons running." % [name, MatchNotes.count_word(int(r["misses"]))]
	if until >= int(gs.season_year) + (1 if gs.season_closed() else 0):
		return line + SAVED
	return line + " If we let him down once more, he will sack you, even if the board is happy with you."


## The hub's warning: what he wants and what he will do, with nothing else on the page to explain it.
static func warning(gs) -> String:
	var club := str(gs.my_club)
	return "%s %s" % [offer_line(gs, club), standing(gs)] if at_risk(gs) else ""


## What he made of the season just over, "" when he wasn't judging it.
static func last_word(gs) -> String:
	return str(of(gs, str(gs.my_club))["said"]) if str(gs.my_club) != "" and int(gs.presidents.get("judged", 0)) == int(gs.season_year) else ""


## Has he turned on you with nothing to protect you? The hub says so until it is settled.
static func at_risk(gs) -> bool:
	var r := of(gs, str(gs.my_club))
	return str(r["coach"]) == YOU and int(r["misses"]) >= TURNS and _flag_until(gs, str(gs.my_club)) < int(gs.season_year) + (1 if gs.season_closed() else 0)


## The news of rivals' new presidents, each [name, club].
static func _rivals_news(changed: Array) -> String:
	if changed.size() == 1:
		return "%s have a new president: %s." % [str(changed[0][1]), str(changed[0][0])]
	return "There are new presidents at %s clubs: %s." % [MatchNotes.count_word(changed.size()),
			_listed(changed.map(func(c): return "%s at %s" % c))]


## Whether `text` is that news.
static func is_rivals_news(text: String) -> bool:
	return text.contains(" have a new president: ") or text.begins_with("There are new presidents at ")


## "A, B and C".
static func _listed(all: Array) -> String:
	if all.size() < 2:
		return "".join(PackedStringArray(all))
	return "%s and %s" % [", ".join(PackedStringArray(all.slice(0, -1))), str(all[-1])]
