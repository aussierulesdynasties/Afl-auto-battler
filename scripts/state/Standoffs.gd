class_name Standoffs
extends RefCounted
## A star who won't train until he is paid (director 2027-01-01, "Build it, all
## players", on a draft he read; the numbers are the agent's).
##
## The spark: one of a club's BEST players is on UNDERPAID or less of what he would
## ask for today, with more than this season left on his deal, and his club has just
## brought in a lesser player, or re-signed one, on more money. The first day of the pre-season he
## doesn't turn up. Those who care most about money are the likeliest to do it, and
## those who think least of their coach; a clubman never does, nor a draftee on his
## first contract. One a summer at most in the whole league, so it stays rare
## (Collingwood's captain and its best ruckman did it for three weeks in 1970).
##
## His coach pays him, promises him a trade when trades next open, or makes him wait:
##   pay      a new deal at what he would ask for today, under the cap as it stands.
##            The one way a man signed past this season gets a new deal
##   promise  he trains and plays. He asks for a trade when the season ends and nobody
##            talks him out of it; still here when trades close, you broke your word
##   wait     most are back in two or three weeks for nothing. A stubborn one misses
##            up to MISSES rounds. He is short of a summer's running (ListStings.legs),
##            and asks for a trade when the season ends unless he has come round
## Yours comes to you as a card on day one (answered); a rival's coach answers his own
## by the same rules, and you read about it. A man who asks for a trade over his pay
## will go to any club, and the one that gets him pays him what he asks
## (p["wants_pay"], Contracts.raise_due).
##
## State, saved with the career: gs.standoffs =
##   {"live": {club: {"y", "id", "over" (the man on more), "back" (the week he is due
##            back, 0 when he is stubborn), "rounds" (those he has still to miss), "how"}},
##    "past": {club: season of its last one}, "promise": {"y", "club", "id"}}
## and on the player: "away_pay" while he stays home, "short_prep" {the rounds he is
## still short of fitness}, "pay_out" {"y" the season he asks to go after, "club", "how"},
## "stood_out" the season he did it. A save without any of it has none.

## The card's id.
const TID := "standoff"
## The news kind.
const KIND := "standoff"
## His club's best players, as many as have a manager (PlayerManagers.A_CLUB).
const BEST := 5
## Nobody rated under this is a star.
const STAR := 80
## On this share or less of what he would ask for today, he is badly underpaid.
const UNDERPAID := 0.75
## The chance each of them does it, before temperament and what he thinks of his coach.
const CHANCE := 0.8
## How likely each temperament is to. Two on one man multiply; a clubman never does.
const TEMPER := {"mercenary": 2.0, "fiery": 1.4, "mercurial": 1.3, "competitor": 1.0, "leader": 0.5,
		"quiet_achiever": 0.7, "professional": 0.5, "clubman": 0.0}
## The fewest seasons between two at a club, and between two by one man.
const QUIET := 4

## Paid: his opinion of you, and that of each underpaid teammate who got nothing.
const PAID := 6
const PASSED_OVER := -4
## The most teammates who take it that way.
const OTHERS := 2
## Promised a trade: his opinion of you.
const PROMISED := 3
## The promise broken: his opinion, for good.
const BROKE := -10
## Made to wait: his opinion, each of his mates', each club leader's, and your Respect.
const WAITED := -8
const MATES := -3
const LEADERS := 3
const RESPECT := 3
const MATES_MOST := 3
## The week a man who isn't stubborn walks back in: one of these.
const BACK := [2, 3]
## The most home-and-away rounds a stubborn one misses.
const MISSES := 3
## The chance he is stubborn: level, more for a man who plays for the money and for each
## point under 50 his opinion of his coach is, and the ends.
const STUBBORN := 15.0
const STUBBORN_MONEY := 15.0
const STUBBORN_POINT := 0.5
const STUBBORN_MIN := 10
const STUBBORN_MAX := 45
## The rounds he is short of fitness for, back before Round 1 or not.
const SHORT := 4
const SHORT_STUBBORN := 8
## His opinion of his coach, out of 100, from which he no longer wants to leave when the season ends.
const COME_ROUND := 60
## A rival coach with the cap room pays this percent of the time; short of it, or the rest
## of the time, he promises a trade this percent of the time. Otherwise he waits.
const RIVAL_PAYS := 55
const RIVAL_PROMISES := 35
## The clubs that put an offer to you for him (GameState._offers_for_request).
const OFFERS := 3

## What Gary Haddon writes, for the player, and what Kev Pollard says, against him.
const FOR_HIM := [
	"{club} found {new_pay} a year for {new}. They can find the money for {name}.",
	"{new} gets more money than {name} at {club}. Ask the fans which one they come to watch.",
	"Every club says it looks after its best players. {club} can prove it by paying {name}.",
]
const AGAINST_HIM := [
	"{name} gets {pay} a year to kick a footy. I'd turn up to training for a pie and a parking spot.",
	"{name} is on {pay} a year and he's too upset to go to training. I'd love to be that upset.",
	"I once stayed home until my boss gave me a pay rise. He gave me the sack. Don't try it, {name}.",
]


# ---------------------------------------------------------------------------
# Who, and why
# ---------------------------------------------------------------------------

static func _name(p: Dictionary) -> String:
	return GameDB.player_display_name(p)


static func _first(p: Dictionary) -> String:
	return _name(p).get_slice(" ", 0)


## "$680,000" or "$1.28 million".
static func dollars(n: int) -> String:
	if n >= 1000000:
		return "$%s million" % String.num(snappedf(float(n) / 1000000.0, 0.01)).trim_suffix(".0")
	return "$%d,000" % roundi(float(n) / 1000.0)


## Is he staying home from his club over his pay?
static func away(p: Dictionary) -> bool:
	return p.has("away_pay")


## What `club` would have to pay him today.
static func worth(gs, club: String, p: Dictionary) -> int:
	return Contracts.asking_salary(p, gs.resign_off(club, p))


## Is he badly underpaid, with more than this season left on a deal that isn't his first?
static func underpaid(gs, club: String, p: Dictionary) -> bool:
	return int(p.get("contract_years", 1)) > 1 and p.has("salary") and not TradeRequests.first_contract(p, int(gs.season_year)) \
			and float(p["salary"]) <= UNDERPAID * float(worth(gs, club, p))


## A club's list, best first.
static func _ranked(gs, club: String) -> Array:
	var rows: Array = (gs.season.lists[club] as Array).map(func(p): return [int(Rating.ovr(p, 0)), str(p["id"]), p])
	rows.sort_custom(func(a, b): return a[0] > b[0] if a[0] != b[0] else a[1] < b[1])
	return rows.map(func(r): return r[2])


## The best-paid of the lesser men his club brought in or re-signed since last season who are on more
## than him, or {}.
static func newcomer(gs, club: String, p: Dictionary) -> Dictionary:
	var best := {}
	for q in gs.season.lists[club]:
		if maxi(int(q.get("joined", 0)), int(q.get("new_deal", 0))) == int(gs.season_year) - 1 and int(q.get("salary", 0)) > int(p["salary"]) \
				and int(Rating.ovr(q, 0)) < int(Rating.ovr(p, 0)) \
				and (best.is_empty() or int(q["salary"]) > int(best["salary"])):
			best = q
	return best


## How his club came to pay that man, "brought in" or "a new deal", in words.
static func _how_paid(gs, over: Dictionary) -> String:
	if int(over.get("joined", 0)) == int(gs.season_year) - 1:
		return "just brought in %s on %s a year" % [_name(over), dollars(int(over["salary"]))]
	return "just given %s a new deal worth %s a year" % [_name(over), dollars(int(over["salary"]))]


## How likely he is to stay home, 0 to 1.
static func chance(gs, club: String, p: Dictionary) -> float:
	var c := CHANCE
	for t in Temperament.of(p):
		c *= float(TEMPER.get(str(t), 1.0))
	var think := Factions.opinion_of(gs, p, club == str(gs.my_club))
	return clampf(c * (1.0 + float(50 - think) / 50.0), 0.0, 1.0)


static func _roll(gs, id: String, why: String) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["standoff", int(gs.career_seed), int(gs.season_year), why, id])
	return rng.randf()


## Who stays home this summer: {"club", "p", "over"}, or {}. Of those who would, the one surest of it.
static func pick(gs) -> Dictionary:
	var best := {}
	var surest := 1.0
	var year := int(gs.season_year)
	for c in gs.season.lists:
		var club := str(c)
		var last := int((gs.standoffs.get("past", {}) as Dictionary).get(club, 0))
		if (last > 0 and year - last < QUIET) or (club == str(gs.my_club) and (not gs.stories_on or gs.is_sacked())):
			continue
		for p in _ranked(gs, club).slice(0, BEST):
			if int(Rating.ovr(p, 0)) < STAR or not underpaid(gs, club, p) or int(p.get("injury_weeks", 0)) > 0 \
					or (p.has("stood_out") and year - int(p["stood_out"]) < QUIET):
				continue
			var odds := chance(gs, club, p)
			var at := _roll(gs, str(p["id"]), "starts")
			if odds <= 0.0 or at >= odds or at / odds >= surest:
				continue
			var over := newcomer(gs, club, p)
			if over.is_empty():
				continue
			surest = at / odds
			best = {"club": club, "p": p, "over": over}
	return best


# ---------------------------------------------------------------------------
# The pre-season
# ---------------------------------------------------------------------------

## The pre-season opens (GameState.open_preseason): one star somewhere may not turn up.
static func open(gs) -> void:
	if gs.season == null:
		return
	for club in live(gs).keys():
		_over(gs, str(club))   # last season never finished it
	gs.standoffs.erase("live")
	PlayerManagers.ensure(gs)
	var hit := pick(gs)
	if hit.is_empty():
		return
	var club := str(hit["club"])
	var p: Dictionary = hit["p"]
	var stubborn := is_stubborn(gs, club, p)
	gs.standoffs["live"] = {club: {"y": int(gs.season_year), "id": str(p["id"]), "over": str(hit["over"]["id"]), "how": "",
			"back": 0 if stubborn else int(BACK[int(_roll(gs, str(p["id"]), "back") * BACK.size())]),
			"rounds": 1 + int(_roll(gs, str(p["id"]), "rounds") * MISSES) if stubborn else 0}}
	if not gs.standoffs.has("past"):
		gs.standoffs["past"] = {}
	gs.standoffs["past"][club] = int(gs.season_year)
	p["stood_out"] = int(gs.season_year)
	p["away_pay"] = true
	_tell(gs, club, "%s refuses to train until he gets a pay rise" % _name(p),
			"%s is on %s a year at %s, and the club has %s." % [_name(p), dollars(int(p["salary"])), GameDB.club_name(club),
			_how_paid(gs, hit["over"])], p)
	if club == str(gs.my_club):
		_deal(gs, card(gs, p, hit["over"]))


static func live(gs) -> Dictionary:
	return gs.standoffs.get("live", {})


## Puts a card in front of you at once; Round 1's wait aside, as the bonding week's do.
static func _deal(gs, c: Dictionary) -> void:
	if bool(gs.preseason.get("story_pending", false)):
		gs.week_events.append(c)
		return
	if not gs.preseason.has("round1"):
		gs.preseason["round1"] = gs.week_events
	gs.week_events = [c]
	gs.preseason["story_pending"] = true


static func _tell(gs, club: String, headline: String, standfirst: String, p: Dictionary) -> void:
	gs.add_news(KIND, "%s%s %s" % [headline, "" if headline.ends_with("”") else ".", standfirst], "Pre-season" if gs.preseason_active() else "",
			{"club": club, "name": _name(p), "headline": headline, "standfirst": standfirst})


static func _man(gs, club: String, id: String) -> Dictionary:
	for p in gs.season.lists.get(club, []):
		if str(p["id"]) == id:
			return p
	return {}


## Pre-season week `w` is done: rival coaches make up their minds, the papers take sides
## over yours, and those who have had enough walk back in.
static func week(gs, w: int) -> void:
	for c in live(gs).keys():
		var club := str(c)
		var e: Dictionary = live(gs)[c]
		var p := _man(gs, club, str(e["id"]))
		if p.is_empty():
			_over(gs, club)
			continue
		if str(e["how"]) == "":
			# A rival's, or yours that you never answered: saying nothing makes him wait.
			_settle(gs, club, p, rival_call(gs, club, p) if club != str(gs.my_club) else "wait")
			if not live(gs).has(club):
				continue
		if club == str(gs.my_club) and w <= 2:
			_papers(gs, club, p, _man(gs, club, str(e["over"])), "muckraker" if w == 1 else "bogan")
		if int(e["back"]) > 0 and w >= int(e["back"]):
			_walks_in(gs, club, p, "%s weeks" % MatchNotes.count_word(w), SHORT)


## A round has been played: one fewer for a man still at home to miss, and for one short of fitness.
static func after_round(gs, regular: bool) -> void:
	for code in gs.season.lists:
		for p in gs.season.lists[code]:
			if p.has("short_prep"):
				p["short_prep"] = int(p["short_prep"]) - 1
				if int(p["short_prep"]) <= 0:
					p.erase("short_prep")
	if not regular:
		return
	for c in live(gs).keys():
		var e: Dictionary = live(gs)[c]
		var p := _man(gs, str(c), str(e["id"]))
		e["missed"] = int(e.get("missed", 0)) + 1
		if p.is_empty():
			_over(gs, str(c))
		elif int(e["missed"]) >= int(e["rounds"]):
			var n := int(e["missed"])
			_walks_in(gs, str(c), p, "the whole pre-season and %s" % ("Round 1" if n == 1 else "the first %s rounds" % MatchNotes.count_word(n)),
					SHORT_STUBBORN)


## He is back with no new deal.
static func _walks_in(gs, club: String, p: Dictionary, after: String, short: int) -> void:
	_over(gs, club)
	p["short_prep"] = short
	var mine := club == str(gs.my_club)
	_tell(gs, club, "%s is back at training with no pay rise" % _name(p),
			"%s stayed home for %s. %s never offered him a new deal." % [_name(p), after, "You" if mine else GameDB.club_name(club)], p)
	if mine and gs.preseason_active():
		var pals := mates(gs, p)
		_deal(gs, {"tid": TID + "_back", "category": "contracts", "player_id": str(p["id"]), "title": "%s is back at training" % _name(p),
				"text": "", "options": [], "facts": {}, "resolved": true, "choice": -1,
				"outcome": "%s walks back into training after %s at home, with no new deal. %s shakes his hand. %s walks straight past you." % [
				_name(p), after, _name(pals[0]) if not pals.is_empty() else "Every teammate he passes", _first(p)]})


## It is over at `club`, however it ended.
static func _over(gs, club: String) -> void:
	var e: Dictionary = live(gs).get(club, {})
	live(gs).erase(club)
	for code in gs.season.lists:
		var p := _man(gs, str(code), str(e.get("id", "")))
		if not p.is_empty():
			p.erase("away_pay")


static func _papers(gs, club: String, p: Dictionary, over: Dictionary, by: String) -> void:
	if over.is_empty():
		return
	var lines: Array = FOR_HIM if by == "muckraker" else AGAINST_HIM
	var said := str(lines[int(_roll(gs, str(p["id"]), by) * lines.size())]).format({"name": _name(p), "club": GameDB.club_name(club),
			"pay": dollars(int(p["salary"])), "new": _name(over), "new_pay": dollars(int(over["salary"]))})
	_tell(gs, club, "“%s”" % said, "%s, on %s staying home from training." % [MediaConference.byline(by), _name(p)], p)


# ---------------------------------------------------------------------------
# What his coach does
# ---------------------------------------------------------------------------

## What a new deal adds to the club's cap, and does it fit?
static func rise(gs, club: String, p: Dictionary) -> int:
	return worth(gs, club, p) - int(p["salary"])


static func can_pay(gs, club: String, p: Dictionary) -> bool:
	return Contracts.payroll(gs.season.lists[club]) + gs.dead_for(club) + rise(gs, club, p) <= gs.cap_for(club)


## The seasons his new deal runs, this one counted: never fewer than he had.
static func years(p: Dictionary) -> int:
	return maxi(int(p["contract_years"]), ClubLife.early_years(p))


## The percent chance he stays home into the season.
static func stubborn_chance(gs, club: String, p: Dictionary) -> int:
	var think := Factions.opinion_of(gs, p, club == str(gs.my_club))
	return clampi(roundi(STUBBORN + (STUBBORN_MONEY if Temperament.has(p, "mercenary") else 0.0) + maxf(0.0, 50.0 - think) * STUBBORN_POINT),
			STUBBORN_MIN, STUBBORN_MAX)


## Does he? The same answer however often it is asked.
static func is_stubborn(gs, club: String, p: Dictionary) -> bool:
	return StoryEngine.risk_hit(int(gs.career_seed), int(gs.season_year), 0, "standoff_stubborn|" + str(p["id"]), stubborn_chance(gs, club, p))


## A rival coach's answer.
static func rival_call(gs, club: String, p: Dictionary) -> String:
	if can_pay(gs, club, p) and _roll(gs, str(p["id"]), "pays") * 100.0 < RIVAL_PAYS:
		return "pay"
	return "promise" if _roll(gs, str(p["id"]), "promises") * 100.0 < RIVAL_PROMISES else "wait"


## The best of his teammates as badly underpaid as he is, who got nothing.
static func others(gs, club: String, p: Dictionary) -> Array:
	return _ranked(gs, club).slice(0, 22).filter(func(q): return q["id"] != p["id"] and underpaid(gs, club, q)).slice(0, OTHERS)


## His mates at the club.
static func mates(gs, p: Dictionary) -> Array:
	var out := []
	for t in gs.bond_ties(str(p["id"])):
		if bool(t["same_club"]) and str(t["kind"]) in ["mate", "family", "mentor", "protege"] and out.size() < MATES_MOST:
			var q: Dictionary = gs._player_now(str(t["id"]))
			if not q.is_empty():
				out.append(q)
	return out


## The club's captain and vice-captains, less him and his mates.
static func leaders(gs, club: String, p: Dictionary) -> Array:
	var ids: Dictionary = ClubStories.leader_ids(gs, club, gs.season.lists[club])
	var pals := mates(gs, p).map(func(q): return str(q["id"]))
	return (gs.season.lists[club] as Array).filter(func(q): return ids.has(str(q["id"])) and q["id"] != p["id"] and not pals.has(str(q["id"])))


static func _move(gs, club: String, p: Dictionary, d: int, why: String, for_good := false) -> void:
	Opinion.card_move(gs.relations, Opinion.player_key(str(p["id"])), d * Opinion.PER_POINT, why, int(gs.season_year),
			"Pre-season" if gs.preseason_active() else "Off-season", for_good, club)


## The coach of `club` answers him: "pay", "promise" or "wait".
static func _settle(gs, club: String, p: Dictionary, how: String) -> void:
	var mine := club == str(gs.my_club)
	match how:
		"pay":
			var left_out := others(gs, club, p)
			p["salary"] = worth(gs, club, p)
			p["contract_years"] = years(p)
			p.erase("wages")
			_over(gs, club)
			_move(gs, club, p, PAID, "You gave him the pay rise he wanted")
			PlayerManagers.note(gs, club, p, "full")
			for q in left_out:
				_move(gs, club, q, PASSED_OVER, "You gave %s a pay rise and not him" % _name(p))
			_tell(gs, club, "%s gets his pay rise" % _name(p), "%s is back at training on a new deal worth %s a year." % [_name(p), dollars(int(p["salary"]))], p)
		"promise":
			_over(gs, club)
			p["pay_out"] = {"y": int(gs.season_year), "club": club, "how": "promised"}
			_move(gs, club, p, PROMISED, "You promised him a trade")
			if mine:
				gs.standoffs["promise"] = {"y": int(gs.season_year), "club": club, "id": str(p["id"])}
				Promises.log_made(gs, p, "trade_him")
			_tell(gs, club, "%s will be traded after this season" % _name(p),
					"%s is back at training, because %s promised to trade him when trades open." % [_name(p), "you" if mine else GameDB.club_name(club)], p)
		_:
			live(gs)[club]["how"] = "wait"
			p["pay_out"] = {"y": int(gs.season_year), "club": club, "how": "waited"}
			# His mates and the leaders before him: what he thinks doesn't change who they are.
			for q in mates(gs, p):
				_move(gs, club, q, MATES, "You made his mate %s wait for a pay rise" % _name(p))
			for q in leaders(gs, club, p):
				_move(gs, club, q, LEADERS, "You didn't give in when %s refused to train" % _name(p))
			_move(gs, club, p, WAITED, "You made him wait for a pay rise")
			Promises.move(gs, RESPECT, 0, "You didn't give in when %s refused to train" % _name(p), "" if mine else club)
			PlayerManagers.note(gs, club, p, "wait")


# ---------------------------------------------------------------------------
# Your card
# ---------------------------------------------------------------------------

static func _does(side: String, what: String, words: String, line: String, when := "") -> Dictionary:
	return {"op": "said", "side": side, "what": what, "words": words, "line": line, "when": when}


static func _signed(n: int) -> String:
	return ("+%d" % n) if n >= 0 else "−%d" % -n


static func _step(gs, p: Dictionary, d: int) -> int:
	return Opinion.opinion_move(Opinion.value(gs.relations, Opinion.player_key(str(p["id"]))), d * Opinion.PER_POINT)


static func _opinion_does(gs, p: Dictionary, d: int) -> Dictionary:
	var n := _step(gs, p, d)
	var whose := CopyRules.possessive(_name(p))
	return _does("gain" if d > 0 else "cost", "opinion" if d > 0 else "opinion-", "%s opinion of you %s" % [whose, _signed(n)],
			"%s opinion of you %s by %d out of 100." % [whose, "rises" if d > 0 else "falls", absi(n)])


static func _list(men: Array) -> String:
	var names: Array = men.map(_name)
	return str(names[0]) if names.size() == 1 else "%s and %s" % [", ".join(names.slice(0, -1)), names[-1]]


## The card on day one.
static func card(gs, p: Dictionary, over: Dictionary) -> Dictionary:
	var club := str(gs.my_club)
	var n := _name(p)
	var f := _first(p)
	var ask := worth(gs, club, p)
	var top: bool = str(_ranked(gs, club)[0]["id"]) == str(p["id"])
	var manager := str((PlayerManagers.ALL.get(PlayerManagers.of(p), {}) as Dictionary).get("name", ""))
	var rings := "%s manager, %s, rings you." % [CopyRules.possessive(n), manager] if manager != "" else "%s manager rings you." % CopyRules.possessive(n)
	var opts := []
	var back := _does("gain", "running", "%s trains tomorrow" % f, "%s is back at training tomorrow, and he doesn't miss a game over this." % n)
	if can_pay(gs, club, p):
		var left := years(p)
		var pays := [back, _opinion_does(gs, p, PAID),
				_does("cost", "money", "%s more a year on our salary cap" % dollars(rise(gs, club, p)),
				"%s goes from %s to %s a year, for this season and the next %s." % [n, dollars(int(p["salary"])), dollars(ask),
				"one" if left == 2 else MatchNotes.count_word(left - 1)])]
		for q in others(gs, club, p):
			pays.append(_opinion_does(gs, q, PASSED_OVER))
			pays[-1]["line"] = "%s is underpaid too, and he gets nothing. %s" % [_name(q), pays[-1]["line"]]
		opts.append({"key": "pay", "label": "Pay %s %s a year" % [f, dollars(ask)], "effects": pays})
	opts.append({"key": "promise", "label": "Promise %s a trade after this season" % f, "effects": [back, _opinion_does(gs, p, PROMISED),
			_does("cost", "promise", "Your promise: you trade %s when trades open" % f,
			"If %s is still one of our players when trades close, you've broken your promise. %s opinion of you falls by %d out of 100 for good, and your Respect falls by %d." % [
			n, CopyRules.possessive(f), absi(_step(gs, p, BROKE)), absi(int(Promises.BROKEN["trade_him"][0]))])]})
	var odds := stubborn_chance(gs, club, p)
	var wait := [_does("gain", "respect", "Your Respect %s" % _signed(RESPECT), "The players see that you don't give in. Your Respect rises by %d out of 100." % RESPECT)]
	var heads := leaders(gs, club, p)
	if heads.size() == 1:
		wait.append(_opinion_does(gs, heads[0], LEADERS))
	elif not heads.is_empty():
		wait.append(_does("gain", "opinion", "Our captains' opinion of you %s" % _signed(LEADERS),
				"%s agree with you. Their opinion of you rises by %d out of 100." % [_list(heads), LEADERS]))
	wait.append(_opinion_does(gs, p, WAITED))
	var pals := mates(gs, p)
	if not pals.is_empty():
		wait.append(_does("cost", "opinion-", "%s mates' opinion of you %s" % [CopyRules.possessive(f), _signed(MATES)],
				"%s %s with %s. %s opinion of you falls by %d out of 100." % [_list(pals), "sides" if pals.size() == 1 else "side", n,
				"Their" if pals.size() > 1 else CopyRules.possessive(_name(pals[0])), absi(MATES)]))
	wait.append(_does("cost", "legs", "%s tires 10%% faster for his first %s games" % [f, MatchNotes.count_word(SHORT)],
			"%s misses weeks of running, so he tires 10%% faster for the first %s rounds after he comes back." % [n, MatchNotes.count_word(SHORT)]))
	wait.append(_does("cost", "games", "%s misses up to the first %s rounds" % [f, MatchNotes.count_word(MISSES)],
			"Most players come back within three weeks. There is a %d%% chance that %s stays home until after the season starts and misses up to the first %s rounds." % [
			odds, n, MatchNotes.count_word(MISSES)], "%d%% chance" % odds))
	wait.append(_does("cost", "leaves", "%s asks for a trade after this season" % f,
			"%s asks for a trade when the season ends, unless he likes you a lot more by then." % n, "unless you win him back"))
	opts.append({"key": "wait", "label": "Make %s wait" % f, "effects": wait})
	return {"tid": TID, "category": "contracts", "player_id": str(p["id"]), "facts": {}, "coach_only": true,
			"title": "%s hasn't turned up to training" % n,
			"text": "%s \"%s is %s, and you pay him %s a year. You've %s. %s comes back to training when you pay him what he's worth.\"%s" % [
			rings, f, "the best player at the club" if top else "one of the best players at the club", dollars(int(p["salary"])),
			_how_paid(gs, over), f, "" if can_pay(gs, club, p) else " We don't have the room under the salary cap to give %s a pay rise." % n],
			"options": opts,
			"unanswered": {"hint": "If you don't answer, %s waits at home." % n, "text": "You don't ring back. %s stays home." % n}}


## Your answer (GameState.resolve_card): what happened, in words, or "" when the card isn't this one.
static func answered(gs, c: Dictionary, i: int) -> String:
	if str(c.get("tid", "")) != TID:
		return ""
	var club := str(gs.my_club)
	var p: Dictionary = gs.list_player(str(c["player_id"]))
	if p.is_empty() or str((live(gs).get(club, {}) as Dictionary).get("id", "")) != str(c["player_id"]) or str(live(gs)[club]["how"]) != "":
		return ""
	var how := str(c["options"][i]["key"]) if i >= 0 else "wait"
	_settle(gs, club, p, how)
	match how:
		"pay":
			return "%s signs the new deal that afternoon. He's first onto the track in the morning." % _name(p)
		"promise":
			return "%s shakes your hand and says he'll give you everything he's got this season. Then you have to trade him." % _name(p)
	return "You tell the manager that the answer is no. %s stays home." % _name(p)


# ---------------------------------------------------------------------------
# The season's end
# ---------------------------------------------------------------------------

## The season is over, before trades open: a man made to wait who has come round wants to stay.
static func season_end(gs) -> void:
	for c in live(gs).keys():
		_over(gs, str(c))
	for code in gs.season.lists:
		for p in gs.season.lists[code]:
			p.erase("short_prep")
			var o: Dictionary = p.get("pay_out", {})
			if o.is_empty():
				continue
			if int(o["y"]) < int(gs.season_year) or str(o["club"]) != str(code):
				p.erase("pay_out")
			elif int(o["y"]) == int(gs.season_year) and str(o["how"]) == "waited" \
					and Factions.opinion_of(gs, p, str(code) == str(gs.my_club)) >= COME_ROUND:
				p.erase("pay_out")
				if str(code) == str(gs.my_club):
					_tell(gs, str(code), "%s wants to stay with us" % _name(p),
							"%s refused to train before the season because of his pay. He has told the club he doesn't want to leave any more." % _name(p), p)


## Why `p` of `club` asks to leave this off-season over his pay, or {}.
static func out_of(gs, club: String, p: Dictionary) -> Dictionary:
	var o: Dictionary = p.get("pay_out", {})
	return o if not o.is_empty() and int(o["y"]) == int(gs.season_year) and str(o["club"]) == club \
			and int(p.get("contract_years", 1)) > 1 and not gs.retiring_now(p) else {}


## His request: any club will do, those whose side he would walk into first, if it pays him what he asks.
static func request(gs, club: String, p: Dictionary, suitors: Array) -> Dictionary:
	var o := out_of(gs, club, p)
	if o.is_empty():
		return {}
	var to := suitors.duplicate()
	for c in gs.season.lists:
		if str(c) != club and not to.has(str(c)):
			to.append(str(c))
	p["wants_pay"] = maxi(int(p["salary"]), Contracts.asking_salary(p))
	return {"why": "pay", "to": to, "how": str(o["how"]), "shut": str(o["how"]) != "waited"}


## The request in a line, for the news and his card.
static func request_line(p: Dictionary, ask: Dictionary, at: String) -> String:
	var why := "because he wants to be paid what he's worth"
	match str(ask.get("how", "")):
		"promised":
			why = "because the club promised him one before the season"
		"broken":
			why = "because the club promised him one last year and didn't do it"
	return "%s (%s) has asked for a trade, %s. Any club that trades for %s has to pay him %s a year." % [
			_name(p), at, why, _name(p), dollars(int(p.get("wants_pay", p.get("salary", 0))))]


## He has joined `club`, which pays him what he asked for (GameState._move_asset).
static func joined(p: Dictionary) -> void:
	if p.has("wants_pay"):
		p["salary"] = int(p["wants_pay"])
		p.erase("wages")
	for k in ["wants_pay", "pay_out", "away_pay", "short_prep"]:
		p.erase(k)


## Trades close (GameState._close_free_agency): a promise is kept or broken, and nobody is asking any more.
static func close(gs) -> void:
	for code in gs.season.lists:
		for p in gs.season.lists[code]:
			p.erase("wants_pay")
	var pr: Dictionary = gs.standoffs.get("promise", {})
	if pr.is_empty():
		return
	gs.standoffs.erase("promise")
	if str(pr["club"]) != str(gs.my_club) or int(pr["y"]) != int(gs.season_year):
		return
	var p: Dictionary = gs.list_player(str(pr["id"]))
	if p.is_empty():
		Promises.settle(gs, gs._player_now(str(pr["id"])), "trade_him", "kept")
		return
	if gs.retiring_now(p):
		return
	Promises.settle(gs, p, "trade_him", "broken")
	_move(gs, str(gs.my_club), p, BROKE, "You promised him a trade and didn't do it", true)
	p["pay_out"] = {"y": int(gs.season_year) + 1, "club": str(gs.my_club), "how": "broken"}
	_tell(gs, str(gs.my_club), "You broke your promise to trade %s" % _name(p),
			"%s is still with us now that trades have closed. He says he'll ask to leave again after next season." % _name(p), p)


## What you owe him, for his profile (Promises.of), or "".
static func promise_line(gs, id: String) -> String:
	var pr: Dictionary = gs.standoffs.get("promise", {})
	if str(pr.get("id", "")) != id or str(pr.get("club", "")) != str(gs.my_club):
		return ""
	return "Promised a trade when this season ends."
