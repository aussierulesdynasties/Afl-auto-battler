class_name RecruitPromises
extends RefCounted
## What a club promises a free agent to land him, and what keeping or breaking
## it does (director, 2026-12-31: "Build it", on the draft he was shown; the
## numbers below are that draft's). Every club by the same rules.
##
## A club chasing a free agent another club is also after may promise him one
## thing on top of its money, and can't take it back once it is on the table:
##   "games"     GAMES senior games in his first season
##   "position"  his own line in his first season (broken the MOVED-th time he is
##               named in another)
##   "captain"   the captaincy, by Round 1 and through his first season
## The offer carries it ("promise"), with what it is worth to him in the points
## he weighs every offer in ("word", Contracts.offer_score), so it reads in the
## same dollars as a best-23 spot. A man who would turn you down flat because he
## would not make your best 23 hears you out if you promise him games.
##
## Once he signs the promise is on him, saved with him:
##   p["recruit_promise"] = {"k", "club", "y": the season it is for, "line": his
##     line, "mine": you made it, "state": open|kept|broken|lapsed, "have":
##     games played, "benched": matches he was fit for and left out of, "moved":
##     times named out of his line, "ended": year}
## Broken: his opinion of the coach falls for good (sized by his temperament),
## the coach loses Respect, his line-mates think less of him, the player may ask
## for a trade at season's end (ASK_OUT), and the club's promises count for
## WORD_SHARE with every other recruit for HALF_SEASONS off-seasons (kept in the
## club's standing, "recruit_broke"). Kept: his opinion and the coach's Respect
## go up. Injury never breaks one: it lapses.
##
## Nothing here reaches MatchSim.

## The player key his promise is kept under.
const KEY := "recruit_promise"
## The promises, in the order the talks list them.
const KINDS := ["games", "position", "captain"]
## Senior games promised in his first season.
const GAMES := 10
## Named out of his own line this many times, a promised position is broken.
const MOVED := 3
## What promised games are worth to him by the role he would have without them,
## in the points of his offer score (Contracts.ROLE_WEIGHT): they lift a man who
## would be depth, or on the bench, to what a best-23 spot is worth.
const GAMES_POINTS := {"depth": 1.5, "bench": 0.75, "ground": 0.25}
## What his own position is worth to him.
const POSITION_POINTS := 0.5
## What the captaincy is worth to him, and to a man with the leader temperament.
const CAPTAIN_POINTS := 1.0
## The captaincy to a leader.
const CAPTAIN_LEADER_POINTS := 1.5
## The Leadership and the age from which a man can be promised the captaincy:
## the bar his own ambition for a leadership role sets (ambitions.json).
const CAPTAIN_LEADERSHIP := 60
## See CAPTAIN_LEADERSHIP.
const CAPTAIN_AGE := 23.0
## A rival promises its captaincy only to a man this far ahead of its captain on
## Leadership: no club hands it to a newcomer for nothing.
const RIVAL_CAPTAIN_EDGE := 10
## The chance a man whose promise was broken asks for a trade at season's end.
const ASK_OUT := 0.5
## After a broken promise, what the club's next promises count for...
const WORD_SHARE := 0.5
## ...and for how many off-seasons.
const HALF_SEASONS := 2
## The chance a rival that is behind thinks to promise him something rather than pay more.
const RIVAL_CHANCE := 0.35
## A rival coach whose Respect is at least this keeps a promise of games when it
## comes down to the last few rounds; one below it picks his best side.
const RIVAL_KEEPS_AT := 50
## The trust the old captain loses when his armband goes to a man it was promised to.
const HANDED_TRUST := -8
## The trust he loses when he is kept on beside that man, as co-captains.
const SHARED_TRUST := -4
## How near the end the coach hears about promised games: this many rounds to
## spare or fewer.
const TIGHT := 1
## Each promise as Promises.gd keeps it on the coach's record.
const RECORD := {"games": "recruit_games", "position": "recruit_position", "captain": "recruit_captain"}
## Where each line plays, as a promise says it.
const LINE_WORDS := {"MID": "the midfield", "DEF": "the back line", "FWD": "the forward line", "RUCK": "the ruck"}


# ---------------------------------------------------------------------------
# Before he signs
# ---------------------------------------------------------------------------

## What `club` could promise free agent `p` today, in KINDS order: nothing
## unless another club has an offer in for him.
static func open_to(gs, p: Dictionary, club: String) -> Array:
	if p.is_empty() or not (p.get("offers", []) as Array).any(func(o):
			return str(o["club"]) != club and not bool(o.get("withdrawn", false))):
		return []
	var out := ["games"]
	if LINE_WORDS.has(str(p.get("role", ""))):
		out.append("position")
	if can_captain(p) and _captain_promised(gs, club, str(p.get("id", ""))) == "":
		out.append("captain")
	return out


## Could he be promised the captaincy at all: old enough, with the Leadership.
static func can_captain(p: Dictionary) -> bool:
	return Leadership.of(p) >= CAPTAIN_LEADERSHIP and float(p.get("age", 0.0)) >= CAPTAIN_AGE


## The other man `club` has already promised its captaincy to (an offer still on
## the table, or a promise still open), or "".
static func _captain_promised(gs, club: String, but: String) -> String:
	for q in gs.free_agents:
		if str(q["id"]) != but and str(_offer(q, club).get("promise", "")) == "captain":
			return str(q["id"])
	if gs.season != null:
		for q in gs.season.lists.get(club, []):
			var r := of(q)
			if str(q["id"]) != but and str(r.get("k", "")) == "captain" and str(r.get("state", "")) == "open":
				return str(q["id"])
	return ""


## `club`'s offer standing on free agent `p`, or {}.
static func _offer(p: Dictionary, club: String) -> Dictionary:
	for o in p.get("offers", []):
		if str(o["club"]) == club and not bool(o.get("withdrawn", false)):
			return o
	return {}


## What promise `k` from `club` is worth to `p`, in the points of his offer
## score: `role` is the one he would have there without it. Half after the club
## broke its word to a recruit (share).
static func points(gs, p: Dictionary, club: String, k: String, role: String) -> float:
	var v := 0.0
	match k:
		"games":
			v = float(GAMES_POINTS.get(role, 0.0))
		"position":
			v = POSITION_POINTS
		"captain":
			v = CAPTAIN_LEADER_POINTS if Temperament.has(p, "leader") else CAPTAIN_POINTS
	return v * share(gs, club)


## What `club`'s promises count for with a recruit this off-season: 1, or
## WORD_SHARE for HALF_SEASONS off-seasons after it broke one.
static func share(gs, club: String) -> float:
	var y := broke_year(gs, club)
	return Documentary.word_share(gs, club, WORD_SHARE if y > 0 and int(gs.season_year) - y < HALF_SEASONS else 1.0)


## Why `who` takes your promise for less, or for more, than it says.
static func believed_line(gs, who: String) -> String:
	var tv := Documentary.word_share(gs, str(gs.my_club), 1.0)
	if tv > 1.0:
		return "%s saw on TV that you keep your promises, so this one means more to him." % who
	if tv < 1.0:
		return "%s saw on TV that you broke a promise to another player, so he only half believes this one." % who
	return "You broke a promise to another player in %d, so %s only half believes this one." % [broke_year(gs, str(gs.my_club)), who]


## The season `club` last broke its word to a recruit, 0 for never.
static func broke_year(gs, club: String) -> int:
	var s: Dictionary = Promises.standing(gs, false, "" if club == str(gs.my_club) else club)
	return int(s.get("recruit_broke", 0))


## Puts promise `k` ("" for none) on `offer`, with what it is worth to him.
static func put(gs, p: Dictionary, offer: Dictionary, k: String) -> void:
	if k == "":
		offer.erase("promise")
		offer.erase("word")
		return
	offer["promise"] = k
	offer["word"] = points(gs, p, str(offer["club"]), k, str(offer.get("role", "depth")))


## A rival behind `leader` for `p` thinks again: what it promises him to get in
## front, with the answer it then makes (Contracts.rival_response), or {} when it
## promises nothing. One man a club an off-season. `offer` is not changed.
## {"k", "action", "salary", "years"}.
static func rival_pitch(gs, p: Dictionary, offer: Dictionary, leader: Dictionary, most: int) -> Dictionary:
	var club := str(offer["club"])
	if bool(offer.get("filler", false)) or offer.has("promise") or str(offer.get("role", "depth")) == "depth" \
			or club == str(gs.my_club) or _used(gs, club) \
			or TradeRequests.roll(int(gs.season_year), "%d|%s|%s" % [int(gs.career_seed), club, str(p["id"])], "recruit_promise") >= RIVAL_CHANCE:
		return {}
	var open := open_to(gs, p, club)
	for k in _rival_order(gs, p, club, str(offer["role"])):
		if not open.has(k):
			continue
		var trial := offer.duplicate()
		put(gs, p, trial, k)
		var r := Contracts.rival_response(p, trial, leader, most)
		trial["salary"] = int(r["salary"])
		trial["years"] = int(r["years"])
		if str(r["action"]) != "withdraw" and Contracts.prefers(p, trial, leader):
			return {"k": k, "action": str(r["action"]), "salary": int(r["salary"]), "years": int(r["years"])}
	return {}


## The promises a rival would mean, the one it finds easiest to keep first: his
## own position for a man it would start, games for one it would have on the
## bench, its captaincy only for a clearly better leader than the captain it has.
static func _rival_order(gs, p: Dictionary, club: String, role: String) -> Array:
	var out := ["position"] if role == "ground" else ["games", "position"]
	var best := -1
	for q in gs.season.lists.get(club, []):
		if Captaincy.role_of(gs.captaincy_record(club), str(q["id"])) == "captain":
			best = maxi(best, Leadership.of(q))
	if Leadership.of(p) >= best + RIVAL_CAPTAIN_EDGE:
		out.append("captain")
	return out


## Has this rival made its promise this off-season (on the table, or to a man it signed)?
static func _used(gs, club: String) -> bool:
	for q in gs.free_agents:
		if _offer(q, club).has("promise"):
			return true
	var y := first_season(gs)
	for q in gs.season.lists.get(club, []):
		var r := of(q)
		if str(r.get("club", "")) == club and int(r.get("y", 0)) == y:
			return true
	return false


## The season a man signed today plays first.
static func first_season(gs) -> int:
	return int(gs.season_year) + (1 if int(gs.offseason_year) == int(gs.season_year) else 0)


# ---------------------------------------------------------------------------
# Once he has signed
# ---------------------------------------------------------------------------

## The promise he was signed on, or {}.
static func of(p: Dictionary) -> Dictionary:
	var r: Variant = p.get(KEY, {})
	return r if r is Dictionary else {}


## His promise if `club` still owes him it, else {}.
static func owed(p: Dictionary, club: String) -> Dictionary:
	var r := of(p)
	return r if str(r.get("state", "")) == "open" and str(r.get("club", "")) == club else {}


## He signs with `club` on `offer` (GameState._sign_fa): what it promised him is
## his from here, for his first season. Yours goes on your record.
static func signed(gs, p: Dictionary, club: String, offer: Dictionary, yours: bool) -> void:
	p.erase(KEY)
	var k := str(offer.get("promise", ""))
	if k == "":
		return
	p[KEY] = {"k": k, "club": club, "y": first_season(gs), "line": str(p.get("role", "")), "mine": yours,
			"state": "open", "have": 0, "benched": 0, "moved": 0}
	if yours:
		Promises.log_made(gs, p, str(RECORD[k]))


## Does your man need every game left? On your order (the card) or, at a rival,
## its coach's, he is first in line until he has them (Ratings.select_22).
static func must_play(p: Dictionary) -> bool:
	return Backing.recruit_first(p)


## A round is played: every club's promised men move. `results` are its matches,
## `out` the ids who could not have played. Returns [{"club", "p", "out"}] for
## the news.
static func after_round(gs, results: Array, out: Dictionary) -> Array:
	var ev := []
	if gs.season == null:
		return ev
	var left := maxi(0, int(gs.season.regular_rounds()) - int(gs.season.round_index))
	for res in results:
		var roster: Array = (res as Dictionary).get("roster", [[], []])
		for side in range(mini(2, roster.size())):
			var club := str(res.get("home" if side == 0 else "away", ""))
			if not gs.season.lists.has(club):
				continue
			var named := {}
			for r in roster[side]:
				named[str(r["id"])] = str(r.get("role", ""))
			for p in gs.season.lists[club]:
				var r := owed(p, club)
				if r.is_empty() or int(r["y"]) != int(gs.season_year):
					continue
				var how := _step(gs, club, p, r, named, out.has(str(p["id"])) or int(p.get("injury_weeks", 0)) > 0, left)
				if how != "":
					settle(gs, club, p, how)
					ev.append({"club": club, "p": p, "out": how})
	return ev


## One match for one promised man: "" while his promise still stands.
static func _step(gs, club: String, p: Dictionary, r: Dictionary, named: Dictionary, unfit: bool, left: int) -> String:
	var id := str(p["id"])
	if bool(r["mine"]) != (club == str(gs.my_club)):
		return "lapsed"   # the coach who gave his word has gone
	if named.has(id):
		r["have"] = int(r["have"]) + 1
		if str(named[id]) != str(r["line"]) and LINE_WORDS.has(str(named[id])):
			r["moved"] = int(r["moved"]) + 1
	elif not unfit:
		r["benched"] = int(r["benched"]) + 1
	match str(r["k"]):
		"games":
			var short := GAMES - int(r["have"])
			if short <= 0:
				return "kept"
			if short > left:
				return "broken" if short <= left + int(r["benched"]) else "lapsed"
			if club != str(gs.my_club) and short >= left - TIGHT and Promises.respect(gs, club) >= RIVAL_KEEPS_AT:
				r["hold"] = true
		"position":
			if int(r["moved"]) >= MOVED:
				return "broken"
	return ""


## The season before Round 1 is over: a man promised the captaincy has it, or the
## promise is broken; one moved on before he played had his word broken too
## (left). Returns the settled, as after_round.
static func round_one(gs) -> Array:
	var ev := []
	if gs.season == null:
		return ev
	for club in gs.season.lists:
		for p in gs.season.lists[club]:
			var r := owed(p, str(club))
			if str(r.get("k", "")) != "captain" or int(r["y"]) != int(gs.season_year):
				continue
			var how := "kept" if Captaincy.role_of(gs.captaincy_record(str(club)), str(p["id"])) == "captain" else "broken"
			if bool(r["mine"]) != (str(club) == str(gs.my_club)):
				how = "lapsed"
			settle(gs, str(club), p, how)
			ev.append({"club": str(club), "p": p, "out": how})
	return ev


## The season is over: a promise still open is judged where it stands. His
## position was kept if he played at all; games he never got lapse if injury
## took them.
static func season_end(gs) -> Array:
	var ev := []
	if gs.season == null:
		return ev
	for club in gs.season.lists:
		for p in gs.season.lists[club]:
			var r := owed(p, str(club))
			if r.is_empty() or int(r["y"]) != int(gs.season_year):
				continue
			var how := "lapsed"
			if bool(r["mine"]) == (str(club) == str(gs.my_club)):
				match str(r["k"]):
					"position":
						how = "kept" if int(r["have"]) > 0 else "lapsed"
					"games":
						how = "broken" if GAMES - int(r["have"]) <= int(r["benched"]) else "lapsed"
			settle(gs, str(club), p, how)
			ev.append({"club": str(club), "p": p, "out": how})
	return ev


## He leaves `club` (traded or let go) with a promise still open: broken, on the
## club that made it.
static func left(gs, club: String, p: Dictionary) -> void:
	if not owed(p, club).is_empty():
		settle(gs, club, p, "broken", true)


## Would taking the armband off `id` break the captaincy you signed him on? It
## would in his first season, before Round 1 or after it.
static func captain_bound(gs, p: Dictionary) -> bool:
	var r := of(p)
	return str(r.get("k", "")) == "captain" and bool(r.get("mine", false)) and str(r.get("club", "")) == str(gs.my_club) \
			and int(r.get("y", 0)) == int(gs.season_year) and str(r.get("state", "")) == "kept"


## The man at your club still waiting for the captaincy you promised him, or {}.
static func captain_due(gs, club: String) -> Dictionary:
	if gs.season == null:
		return {}
	for p in gs.season.lists.get(club, []):
		var r := owed(p, club)
		if str(r.get("k", "")) == "captain" and int(r["y"]) == int(gs.season_year) \
				and Captaincy.role_of(gs.captaincy_record(club), str(p["id"])) != "captain":
			return p
	return {}


## Settle his promise: `how` "kept", "broken" or "lapsed". `gone`: he is leaving
## as it breaks, so nobody at the club is left to watch it.
static func settle(gs, club: String, p: Dictionary, how: String, gone := false) -> void:
	var r := of(p)
	if r.is_empty():
		return
	r["state"] = how
	r["ended"] = int(gs.season_year)
	r.erase("hold")
	var k := str(r["k"])
	var mine := bool(r["mine"]) and club == str(gs.my_club)
	var year := int(gs.season_year)
	var when := _when(gs)
	if how == "broken":
		Promises.standing(gs, true, "" if mine else club)["recruit_broke"] = year
	if not mine:
		Documentary.word(gs, club, p, str(RECORD[k]), how)
	if mine:
		Promises.settle(gs, p, str(RECORD[k]), how)
		if how == "broken":
			Trust.change(gs.relations, Trust.player_key(str(p["id"])), Promises.broken_trust(p, str(RECORD[k])),
					"You broke your promise to give him %s%s" % [what(r), " by letting him go" if gone else ""], year, when)
		return
	if how == "lapsed" or club == str(gs.my_club):
		return
	# A rival's coach, by the same sizes. A rival's player keeps his opinion of
	# his own coach in live marks (Opinion.coach_opinion).
	var m: Array = Promises.KEPT[RECORD[k]] if how == "kept" else Promises.BROKEN[RECORD[k]]
	Promises.move(gs, int(m[0]), int(m[1]), "%s his promise to give %s %s" % ["Kept" if how == "kept" else "Broke",
			GameDB.player_display_name(p), what(r)], club)
	var key := Opinion.player_key(str(p["id"]))
	if how == "kept":
		Opinion.add(gs.relations, key, "promise_kept", year, when, club, Temperament.scale(p, "promise_kept"), "promise",
				Temperament.scale(p, "decay"))
		return
	if gone:
		return
	Opinion.add_raw(gs.relations, key, "promise_broken", float(Promises.broken_trust(p, str(RECORD[k]))) / float(Opinion.PER_POINT), 0.0,
			"promise", "The club broke its promise to give him %s" % what(r), year, when, club, "promise")
	var saw := 0
	for q in gs.season.lists.get(club, []):
		if saw < Promises.WITNESS_MAX and str(q["id"]) != str(p["id"]) and str(q.get("role", "")) == str(p.get("role", "")):
			saw += 1
			Opinion.add(gs.relations, Opinion.player_key(str(q["id"])), "saw_promise_broken", year, when, club,
					Temperament.scale(q, "promise_broken"), "promise", Temperament.scale(q, "decay"))


## Now, as a mark on the record says it.
static func _when(gs) -> String:
	if gs.has_method("preseason_active") and (gs.preseason_active() or int(gs.season.round_index) == 0):
		return "Pre-season"
	return str(gs.last_label) if str(gs.last_label) != "" else "Round %d" % int(gs.season.round_index)


## Does he ask for a trade this off-season over a promise broken this season?
## Rolled once, so a reload never changes it.
static func asks_out(p: Dictionary, year: int) -> bool:
	var r := of(p)
	return str(r.get("state", "")) == "broken" and int(r.get("ended", 0)) == year \
			and str(r.get("club", "")) == str(p.get("club", "")) \
			and TradeRequests.roll(year, str(p.get("id", "")), "recruit_word") < ASK_OUT


# ---------------------------------------------------------------------------
# Words
# ---------------------------------------------------------------------------

## What was promised, after "promised him": "10 senior games", "the midfield",
## "the captaincy".
static func what(r: Dictionary) -> String:
	match str(r.get("k", r.get("promise", ""))):
		"games":
			return "%d senior games" % GAMES
		"position":
			return "a spot %s" % _where(str(r.get("line", "")))
		"captain":
			return "the captaincy"
	return ""


## The same for promise `k` to a man who has not signed.
static func what_kind(k: String, p: Dictionary) -> String:
	return what({"k": k, "line": str(p.get("role", ""))})


## What you promise, for the talks, with its season named: "You promise to pick Jack Smith for at
## least 10 senior games in 2028".
static func pledge_words(k: String, p: Dictionary, year: int) -> String:
	var who := GameDB.player_display_name(p)
	match k:
		"games":
			return "You promise to pick %s for at least %d senior games in %d" % [who, GAMES, year]
		"position":
			return "You promise to play %s %s in %d" % [who, _where(str(p.get("role", ""))), year]
	return "You promise to make %s captain before Round 1 of %d" % [who, year]


## Where he plays, in a sentence: "in the midfield", "on the back line".
static func _where(role: String) -> String:
	return str({"MID": "in the midfield", "DEF": "on the back line", "FWD": "on the forward line", "RUCK": "in the ruck"}.get(role, "in his own position"))


## What breaks it, for the talks: "Jack Smith plays fewer than 10 senior games in 2028 ...".
static func break_words(k: String, p: Dictionary, year: int) -> String:
	var who := GameDB.player_display_name(p)
	match k:
		"games":
			return "%s plays fewer than %d senior games in %d (games he misses through injury don't count against you)" % [who, GAMES, year]
		"position":
			return "you name %s away from %s %s times in %d" % [who, str(LINE_WORDS.get(str(p.get("role", "")), "his own position")), MatchNotes.count_word(MOVED), year]
	return "%s isn't captain for Round 1 of %d, or if you replace him as captain later that season" % [who, year]


## What breaking it costs in one short line, for the talks: "Break it: ...".
static func short_cost(k: String, p: Dictionary, trust: int) -> String:
	return "If you break this promise: %d opinion of you, %d Respect, %d%% chance he asks for a trade" % [
			Trust.opinion_move(trust, Promises.broken_trust(p, str(RECORD[k]))), int(Promises.BROKEN[RECORD[k]][0]), roundi(ASK_OUT * 100.0)]


## The Consequence side of a promise you're about to make, one cost a sentence.
static func stake_words(k: String, p: Dictionary, trust: int, year: int) -> String:
	var who := GameDB.player_display_name(p)
	return "You break the promise if %s. %s opinion of you would then fall %d points for good. Your Respect score would then fall %d points. %d%% chance %s would then ask for a trade. Free agents would then trust your promises half as much for %s off-seasons" % [
			break_words(k, p, year), CopyRules.possessive(who), -Trust.opinion_move(trust, Promises.broken_trust(p, str(RECORD[k]))), -int(Promises.BROKEN[RECORD[k]][0]),
			roundi(ASK_OUT * 100.0), who, MatchNotes.count_word(HALF_SEASONS)]


## What breaking a promise you've already made costs, in whole sentences, with his own
## sizes. `trust` is where his trust in you stands today.
static func cost_words(p: Dictionary, k: String, trust: int) -> String:
	var who := GameDB.player_display_name(p)
	return "%s opinion of you falls %d points for good, and your Respect score falls %d points. There is a %d%% chance %s asks for a trade. Free agents trust your promises half as much for %s off-seasons" % [
			CopyRules.possessive(who), -Trust.opinion_move(trust, Promises.broken_trust(p, str(RECORD[k]))), -int(Promises.BROKEN[RECORD[k]][0]),
			roundi(ASK_OUT * 100.0), who, MatchNotes.count_word(HALF_SEASONS)]


## Before you trade or release your man with a promise still open: what it breaks, or "".
static func part_words(gs, p: Dictionary) -> String:
	var r := owed(p, str(gs.my_club))
	if r.is_empty() or not bool(r["mine"]):
		return ""
	var who := GameDB.player_display_name(p)
	return "You promised %s %s when he signed, and letting him go breaks that promise. %s opinion of you falls %d points for good. Your Respect score falls %d points." % [
			who, what(r), CopyRules.possessive(who), -Trust.opinion_move(Trust.value(gs.relations, Trust.player_key(str(p["id"]))), Promises.broken_trust(p, str(RECORD[str(r["k"])]))),
			-int(Promises.BROKEN[RECORD[str(r["k"])]][0])]


## The profile's line on a promise still open: "You promised him 10 senior games in
## 2028. He has played 4 of them.", or "".
static func line(gs, p: Dictionary) -> String:
	var r := owed(p, str(gs.my_club))
	if r.is_empty():
		return ""
	var year := int(r["y"])
	var who := GameDB.player_display_name(p)
	match str(r["k"]):
		"games":
			var have := int(r["have"])
			return "You promised %s %d senior games in %d. He has played %s of them." % [who, GAMES, year, "none" if have == 0 else str(have)]
		"position":
			var n := int(r["moved"])
			return "You promised %s %s in %d.%s" % [who, what(r), year, "" if n == 0 else
					" You have named him somewhere else %s, and a third time would break your promise." % ("once" if n == 1 else "twice")]
	return "You promised to make %s captain before Round 1 of %d." % [who, year]


## The news when a promise settles ("" when nothing is worth saying).
static func news(gs, club: String, p: Dictionary, how: String) -> String:
	var r := of(p)
	var who := GameDB.player_display_name(p)
	var k := str(r.get("k", ""))
	if club == str(gs.my_club):
		match how:
			"kept":
				return "You have kept your promise to give %s %s." % [who, what(r)]
			"broken":
				return "You have broken your promise to give %s %s, and he is angry with you." % [who, what(r)]
			"lapsed":
				return "%s missed too many games through injury to play the %d senior games you promised him. He doesn't blame you." % [who, GAMES] if k == "games" else ""
		return ""
	if how != "broken":
		return ""
	var at := GameDB.club_name(club)
	match k:
		"games":
			return "%s have broken a promise to %s. They promised him %d senior games this season. He has played %s, and there aren't enough rounds left for him to reach %d." % [
					at, who, GAMES, "none" if int(r["have"]) == 0 else str(int(r["have"])), GAMES]
		"position":
			return "%s have broken a promise to %s. They promised him %s, and have named him somewhere else %s times." % [at, who, what(r), MatchNotes.count_word(int(r["moved"]))]
	return "%s have broken a promise to %s. They promised to make him captain, and picked someone else." % [at, who]


## What the card about your promised man reads (StoryDeck.PLAYER_FACTS):
## recruit_owed (the kind still open this season, "" for none), the games he has
## had, in words, the rounds left, whether he now needs nearly all of them, how
## many he is short and what breaking it does to his opinion of you.
static func facts(gs, p: Dictionary) -> Dictionary:
	var r := owed(p, str(gs.my_club))
	var mine: bool = not r.is_empty() and int(r["y"]) == int(gs.season_year)
	var out := {"recruit_owed": str(r["k"]) if mine else "", "recruit_played": "no games", "recruit_rounds": "", "recruit_tight": false, "recruit_held": false,
			"recruit_short": GAMES, "recruit_drop": 8}
	if not mine or gs.season == null:
		return out
	var left := maxi(0, int(gs.season.regular_rounds()) - int(gs.season.round_index))
	var short := GAMES - int(r["have"])
	out["recruit_played"] = "no games" if int(r["have"]) == 0 else ("one game" if int(r["have"]) == 1 else "%s games" % MatchNotes.count_word(int(r["have"])))
	out["recruit_rounds"] = "There is one round left" if left == 1 else "There are %s rounds left" % MatchNotes.count_word(left)
	out["recruit_tight"] = str(r["k"]) == "games" and short <= left and short >= left - TIGHT
	out["recruit_held"] = must_play(p)
	out["recruit_short"] = maxi(1, short)
	out["recruit_drop"] = -Trust.opinion_move(Trust.value(gs.relations, Trust.player_key(str(p["id"]))), Promises.broken_trust(p, str(RECORD[str(r["k"])])))
	return out
