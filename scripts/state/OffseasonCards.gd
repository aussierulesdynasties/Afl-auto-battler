class_name OffseasonCards
extends RefCounted
## The four event cards of the trade period and draft night (director, 2026-12-31:
## "Good" to each, as worded to him; the numbers are the agent's).
##
##   shopped      he was on our trade table, nobody dealt for him before trades closed,
##                and he has found out. Own up, blame the list manager, or promise him
##                that he is staying. Dealt when trades close, answered on the draft screen.
##   star         a rival's star has fallen out with his coach. Ring his manager on the
##                quiet: RING times in 100 he asks for a trade to us, so his club no longer
##                asks double for him (TradePrice: one who asks never costs double); the
##                other times his club finds out, won't trade with us again this
##                off-season and likes us less (ClubTies.rang). Dealt when trades open, answered on the Trade tab.
##   first_pick   the list manager and the coach of a line want different kids with our
##                first pick. Back one of them or pick your own: it is settled by the kid
##                we really take, whatever was said first.
##   replacement  we drafted a kid who plays a veteran's position, and the veteran rings.
##                Ask him to teach the kid (and he is still here next year), or tell him to
##                fight for his spot.
##
## A rival rings our star's manager by the same rule and the same odds as "star".
##
## State, saved with the career: gs.offseason_cards =
##   {"y": season, "by": our club, "cards": {tid: card}, "shut": {club: {"id", "manager"}},
##    "theirs": {"club", "id", "manager", "asked"}}
## and each season starts it afresh. A card is a story card's shape (StoryEngine.build), so
## EventCardView draws it; what each answer does is here, not in the deck's ops. A save
## without the key has none.

## The cards.
const TIDS := ["shopped", "star", "first_pick", "replacement"]

## Owning up: his opinion of you falls this much, and your Respect grows.
const OWN_UP_OPINION := -6
const OWN_UP_RESPECT := 2
## Blaming the list manager: the percent of the time he finds out, and what that costs, for good.
const FOUND_OUT := 40
const FOUND_OUT_OPINION := -10
## A promise that he is staying: his opinion of you grows this much.
const STAYING_OPINION := 5
## Told to fight for his spot: his opinion of you falls this much, and your Authority grows.
const FIGHT_OPINION := -5
const FIGHT_AUTHORITY := 1
## The kid a veteran teaches: his development points (a senior game gives StoryEngine.SENIOR_GAME_XP).
const TAUGHT_XP := 26
## Percent of the time a manager talks his player into asking for a trade.
const RING := 40
## A star is unhappy with his coach at this opinion of him or under ("Wary").
const FALLEN_OUT := 40
## A star's rating, from which a club asks double and it matters.
const STAR := 80
## How far under the list manager's kid the coach's may rate for it to be a real argument.
const CLOSE := 5.0
## The youngest veteran who worries about a kid.
const VETERAN := 29.0
## The last pick whose kid worries a veteran.
const WORRY_PICK := 40


# ---------------------------------------------------------------------------
# The record
# ---------------------------------------------------------------------------

## This off-season's record at our club, started afresh when it is another season's or club's.
static func record(gs) -> Dictionary:
	var r: Dictionary = gs.offseason_cards
	if int(r.get("y", 0)) != int(gs.season_year) or str(r.get("by", "")) != str(gs.my_club):
		r = {"y": int(gs.season_year), "by": str(gs.my_club), "cards": {}, "shut": {}, "theirs": {}}
		gs.offseason_cards = r
	return r


## The same, read only: {} when there is none for this season and club.
static func _held(gs) -> Dictionary:
	var r: Dictionary = gs.offseason_cards
	return r if int(r.get("y", 0)) == int(gs.season_year) and str(r.get("by", "")) == str(gs.my_club) else {}


## Card `tid` while it waits for an answer, or {}.
static func waiting(gs, tid: String) -> Dictionary:
	var c: Dictionary = (_held(gs).get("cards", {}) as Dictionary).get(tid, {})
	return {} if c.is_empty() or bool(c.get("resolved", false)) else c


static func _deal(gs, card: Dictionary) -> void:
	(record(gs)["cards"] as Dictionary)[str(card["tid"])] = card
	gs.mark_dirty()


## A card in the shape EventCardView draws.
static func _card(gs, tid: String, title: String, text: String, options: Array, more := {}) -> Dictionary:
	var c := {"key": "offseason_" + tid, "tid": tid, "category": "contracts", "year": int(gs.season_year),
			"title": title, "text": text, "facts": {}, "options": options, "resolved": false}
	c.merge(more)
	return c


## One line of what an answer does: `side` "gain" or "cost", `what` its picture (StakeIcons),
## `words` the few words on the card, `line` its whole sentence, `when` what it depends on.
static func _does(side: String, what: String, words: String, line: String, when := "") -> Dictionary:
	return {"op": "said", "side": side, "what": what, "words": words, "line": line, "when": when}


## "+5" or "-5", with a true minus.
static func _signed(n: int) -> String:
	return ("+%d" % n) if n >= 0 else "\u2212%d" % -n


static func _name(p: Dictionary) -> String:
	return GameDB.player_display_name(p)


## `full` after it has been said once on a card: the surname ("Dangerfield", "de Goey"), or the whole
## name again when one of `others` there shares it.
static func _short(full: String, others := []) -> String:
	var last := full.substr(full.find(" ") + 1)
	for o in others:
		if str(o) != full and str(o).substr(str(o).find(" ") + 1) == last:
			return full
	return last


## A name at the start of a sentence: "De Goey".
static func _start(name: String) -> String:
	return name.left(1).to_upper() + name.substr(1)


## What moving `p`'s opinion of us by `d` really does from where it stands (the ends of the scale stop it).
static func _opinion_step(gs, p: Dictionary, d: int) -> int:
	return Opinion.opinion_move(Opinion.value(gs.relations, Opinion.player_key(str(p["id"]))), d * Opinion.PER_POINT)


static func _opinion_line(who: String, d: int, for_good := false) -> String:
	return "%s opinion of you %s by %d out of 100%s." % [_start(CopyRules.possessive(who)), "rises" if d > 0 else "falls", absi(d),
			", for good" if for_good else ""]


## Moves his opinion of us by `d` points: fading as a card's move does, or for good.
static func _move_opinion(gs, p: Dictionary, d: int, why: String, for_good := false) -> void:
	Opinion.card_move(gs.relations, Opinion.player_key(str(p["id"])), d * Opinion.PER_POINT, why, int(gs.season_year),
			"Off-season", for_good, str(gs.my_club))


## Our council member in `job`, or {} (Council.members).
static func _member(gs, job: String) -> Dictionary:
	for m in Council.members(gs, str(gs.my_club)):
		if str(m["job"]) == job:
			return m
	return {}


## What breaking the promise that he is staying costs: [his opinion of us, our Respect].
static func _broken(gs, p: Dictionary) -> Array:
	return [_opinion_step(gs, p, int(Promises.CARD_BROKEN_TRUST["stays"]) / Opinion.PER_POINT), int(Promises.BROKEN["stays"][0])]


static func _promise_does(gs, p: Dictionary, who: String, when: String) -> Dictionary:
	var b := _broken(gs, p)
	return _does("cost", "promise", "A promise to keep",
			"If you trade or delist %s before next season ends, you've broken your promise. His opinion of you falls by %d out of 100, and your Respect falls by %d." % [
			who, absi(int(b[0])), absi(int(b[1]))], when)


## He leaves our list by our choice while we owe him the promise that he is staying: it breaks now,
## not a year later when the season's end would have looked for him (GameState.note_left).
static func left(gs, club: String, p: Dictionary, how: String) -> void:
	if club != str(gs.my_club) or not ["traded", "delisted"].has(how):
		return
	var id := str(p.get("id", ""))
	if Promises.owes(gs, id, "stays") and not gs.trade_requests.has(id):
		Promises.break_now(gs, id, "stays")


# ---------------------------------------------------------------------------
# The answers
# ---------------------------------------------------------------------------

## Answers card `tid` with choice `i`. Returns what happened, in words, "" when it can't be answered.
static func answer(gs, tid: String, i: int) -> String:
	var card := waiting(gs, tid)
	var opts: Array = card.get("options", [])
	if card.is_empty() or i < 0 or i >= opts.size():
		return ""
	var key := str((opts[i] as Dictionary)["key"])
	var out := ""
	match tid:
		"shopped":
			out = _answer_shopped(gs, card, key)
		"star":
			out = _answer_star(gs, card, key)
		"first_pick":
			# Said now, settled by the kid we take (settle_first_pick).
			card["said"] = key
			gs.mark_dirty()
			return key
		"replacement":
			out = _answer_replacement(gs, card, key)
	card["resolved"] = true
	card["choice"] = i
	card["outcome"] = out
	gs.mark_dirty()
	return out


# ---------------------------------------------------------------------------
# 1. You tried to trade him
# ---------------------------------------------------------------------------

## Trades have closed (GameState._close_free_agency): the best player we put on the trade table
## and still have knows about it. Not one who had asked to go himself, or who is retiring.
static func trades_closed(gs) -> void:
	if str(gs.my_club) == "" or gs.season == null or gs.is_sacked() or (_held(gs).get("cards", {}) as Dictionary).has("shopped"):
		return
	var best := {}
	for id in gs.trade_table:
		var p: Dictionary = gs.list_player(str(id))
		if p.is_empty() or gs.trade_requests.has(str(id)) or gs.retiring_now(p) or int(p.get("contract_years", 1)) < 1:
			continue
		if best.is_empty() or int(Rating.ovr(p)) > int(Rating.ovr(best)) \
				or (int(Rating.ovr(p)) == int(Rating.ovr(best)) and str(p["id"]) < str(best["id"])):
			best = p
	if not best.is_empty():
		_deal(gs, shopped_card(gs, best))


static func shopped_card(gs, p: Dictionary) -> Dictionary:
	var who := _name(p)
	var lm := _member(gs, "LM")
	var boss := str(lm.get("name", ""))
	var last := _short(who, [boss])
	var own := _opinion_step(gs, p, OWN_UP_OPINION)
	var stay := _opinion_step(gs, p, STAYING_OPINION)
	var opts := [{"key": "own_up", "label": "Tell him it was your idea", "effects": [
			_does("gain", "respect", "%s Respect" % _signed(OWN_UP_RESPECT), "Your Respect rises by %d, because you told him the truth." % OWN_UP_RESPECT),
			_does("cost", "opinion-", "%s opinion" % _signed(own), _opinion_line(last, own), _start(last))]}]
	if not lm.is_empty():
		var boss_last := _short(boss, [who])
		var lost := int(round(float(Opinion.def("took_the_blame").get("v", 0))))
		var caught := _opinion_step(gs, p, FOUND_OUT_OPINION)
		opts.append({"key": "blame", "label": "Blame our list manager, %s" % boss, "effects": [
				_does("gain", "opinion", "He believes you", "%s believes you, and doesn't blame you." % _start(last), "%d%% chance" % (100 - FOUND_OUT)),
				_does("cost", "loyalty-", "%s loyalty" % _signed(lost), "%s loyalty to you falls by %d out of 100." % [_start(CopyRules.possessive(boss_last)), absi(lost)], _start(boss_last)),
				_does("cost", "opinion-", "%s opinion, for good" % _signed(caught),
						"%s finds out that you lied. His opinion of you falls by %d out of 100, for good." % [_start(last), absi(caught)], "%s, %d%% chance" % [_start(last), FOUND_OUT])]})
	opts.append({"key": "stay", "label": "Promise him he's staying", "effects": [
			_does("gain", "opinion", "%s opinion" % _signed(stay), _opinion_line(last, stay), _start(last)), _promise_does(gs, p, last, "He's here next season")]})
	return _card(gs, "shopped", "%s knows you tried to trade him" % who,
			"You offered %s to other clubs, but nobody took him. Now he's found out, and he wants to know why." % who, opts,
			{"player_id": str(p["id"]), "plain": [boss, _short(boss)]})


static func _answer_shopped(gs, card: Dictionary, key: String) -> String:
	var p: Dictionary = gs.list_player(str(card["player_id"]))
	if p.is_empty():
		return "The player has already left our club."
	var who := _name(p)
	match key:
		"own_up":
			_move_opinion(gs, p, OWN_UP_OPINION, "You told him you had tried to trade him")
			Promises.move(gs, OWN_UP_RESPECT, 0, "You were straight with %s about trying to trade him" % who)
			return "%s isn't happy, but he thanks you for being honest." % _start(_short(who))
		"blame":
			var lm := _member(gs, "LM")
			if lm.is_empty():
				return "There's no list manager to blame."
			var boss := str(lm["name"])
			var last := _short(who, [boss])
			Opinion.add(gs.relations, str(lm["key"]), "took_the_blame", int(gs.season_year), "Off-season", str(gs.my_club), 1.0,
					"shopped:%d" % int(gs.season_year), 1.0, "You blamed our list manager for trying to trade %s" % who)
			if StoryEngine.risk_hit(int(gs.career_seed), int(gs.season_year), 0, "shopped|" + str(p["id"]), FOUND_OUT):
				_move_opinion(gs, p, FOUND_OUT_OPINION, "You tried to trade him, then lied to him about it", true)
				return "%s asked %s about it, and %s said it was your idea. Now %s knows you lied to him." % [_start(last), boss, _short(boss, [who]), last]
			return "%s believes you. %s heard what you said, and isn't happy with you." % [_start(last), boss]
	_move_opinion(gs, p, STAYING_OPINION, "You promised him he was staying")
	Promises.card_made(gs, p, {"kind": "stays"})
	return "%s takes you at your word. He expects to be here next season." % _start(_short(who))


# ---------------------------------------------------------------------------
# 2. A rival's unhappy star, and ours
# ---------------------------------------------------------------------------

## The stars of `club` who have fallen out with their coach: players their club asks double for,
## with a manager to ring, contracted past this season, off their first deal (row 225), who haven't
## asked to go and haven't moved. Best first.
static func unhappy_stars(gs, club: String) -> Array:
	if gs.season == null or not gs.season.lists.has(club):
		return []
	var mine := club == str(gs.my_club)
	var stars: Dictionary = gs.franchise_players(club)
	var moved: Dictionary = gs._traded_this_year()
	var out: Array = (gs.season.lists[club] as Array).filter(func(p):
		var id := str(p["id"])
		return stars.has(id) and str(stars[id]) != "captain" and TradePrice.rated(p) >= STAR and PlayerManagers.of(p) != "" \
				and int(p.get("contract_years", 1)) > 1 and not bool(p.get("resigned", false)) \
				and not TradeRequests.first_contract(p, int(gs.season_year)) and not gs.retiring_now(p) \
				and not gs.trade_requests.has(id) and not moved.has(id) \
				and Factions.opinion_of(gs, p, mine) <= FALLEN_OUT)
	out.sort_custom(func(a, b):
		if TradePrice.rated(a) != TradePrice.rated(b):
			return TradePrice.rated(a) > TradePrice.rated(b)
		return str(a["id"]) < str(b["id"]))
	return out


## Trades are about to open (GameState.open_offseason): a rival may ring our star's manager, and
## the best of the rivals' unhappy stars who would play for us is there to be rung about.
static func trades_open(gs) -> void:
	if str(gs.my_club) == "" or gs.season == null or gs.is_sacked():
		return
	record(gs)
	_rival_rings(gs)
	var best := {}
	var at := ""
	for c in gs.season.lists:
		var club := str(c)
		if club == str(gs.my_club) or YearEvents.trade_banned(gs, str(gs.my_club)):
			continue
		for p in unhappy_stars(gs, club):
			# One who can't stand us either wouldn't come, and a challenge may bar him.
			if Opinion.base(gs.relations, Opinion.player_key(str(p["id"]))) <= -20 or Challenge.block_reason(gs, p) != "":
				continue
			if best.is_empty() or TradePrice.rated(p) > TradePrice.rated(best) \
					or (TradePrice.rated(p) == TradePrice.rated(best) and str(p["id"]) < str(best["id"])):
				best = p
				at = club
	if not best.is_empty():
		_deal(gs, star_card(gs, best, at))


static func _manager(p: Dictionary) -> String:
	return str((PlayerManagers.ALL[PlayerManagers.of(p)] as Dictionary)["name"])


static func star_card(gs, p: Dictionary, club: String) -> Dictionary:
	var who := _name(p)
	var them := GameDB.club_name(club)
	var boss := _manager(p)
	var kind := "%s best player" % CopyRules.possessive(them) if str(gs.franchise_players(club).get(str(p["id"]), "")) == "best" \
			else "one of %s best players" % CopyRules.possessive(them)
	return _card(gs, "star", "%s is unhappy at %s" % [who, them],
			"%s is %s, and he's unhappy with his coach. %s don't want to lose him, so they're asking twice what he's worth. You could ring his manager, %s, without telling %s." % [
			who, kind, them, boss, them],
			[{"key": "ring", "label": "Ring his manager on the quiet", "effects": [
				_does("gain", "money", "He asks to join us, for half the price",
						"%s asks for a trade to us, and %s halve their price for him." % [_start(_short(who)), them], "%d%% chance" % RING),
				_does("cost", "leaves", "%s won't trade with us" % them,
						"%s find out you rang %s. They won't trade with us again this off-season." % [them, _short(boss, [who])], "%d%% chance" % (100 - RING)),
				_does("cost", "money", "%s want more from us in later trades" % them,
						"%s are unhappy with you. For the next few years, they want more from us in a trade than they would from another club." % them, "%d%% chance" % (100 - RING))]},
			{"key": "leave", "label": "Leave him alone", "effects": [
				_does("gain", "together", "%s will still trade with us" % them, "%s will still trade with us this off-season." % them),
				_does("cost", "money", "He still costs double", "%s still want twice what %s is worth." % [them, _short(who)])]}],
			{"star_id": str(p["id"]), "club": club, "plain": [boss, _short(boss)]})


static func _answer_star(gs, card: Dictionary, key: String) -> String:
	var club := str(card["club"])
	var them := GameDB.club_name(club)
	var id := str(card["star_id"])
	var p: Dictionary = gs._find_player(id)
	if not gs.offseason_open() or p.is_empty() or not (gs.season.lists[club] as Array).has(p) or gs._traded_this_year().has(id):
		return "It's too late to ring the player's manager now."
	var who := _name(p)
	if key == "leave":
		return "You leave %s alone. %s don't know you thought about it." % [_short(who), them]
	var boss := _manager(p)
	if StoryEngine.risk_hit(int(gs.career_seed), int(gs.season_year), 0, "star|" + id, RING):
		gs.trade_requests[id] = {"why": "unsettled", "to": [str(gs.my_club)], "club": club, "talked": true, "rung": true}
		gs._captain_asked(club, id)
		gs.add_news("trade", wants_line(gs, p))
		return "%s had a word with %s, and now %s has asked %s for a trade to us. %s have halved their price for him." % [boss, _short(who, [boss]), _short(who, [boss]), them, them]
	(record(gs)["shut"] as Dictionary)[club] = {"id": id, "manager": boss}
	for o in gs.trade_offers:
		if str(o["status"]) == "open" and str(o["club"]) == club:
			o["status"] = "withdrawn"
	ClubTies.rang(gs, club, str(gs.my_club), who, true)
	PhoneTexts.caught(gs, club, p)
	gs.add_news("trade", "%s found out you rang %s manager behind their back. They won't trade with us again this off-season." % [them, CopyRules.possessive(who)])
	return "%s found out you rang %s. They're angry, and they won't trade with us again this off-season." % [them, boss]


## Where a star whose manager was rung wants to go, on his request's card.
static func wants_line(gs, p: Dictionary) -> String:
	var ask: Dictionary = gs.trade_requests[str(p["id"])]
	var from := GameDB.club_name(str(ask["club"]))
	if str(ask["club"]) == str(gs.my_club):
		var t: Dictionary = _held(gs).get("theirs", {})
		var them := GameDB.club_name(str(t.get("club", "")))
		var who := _name(p)
		var boss := str(t.get("manager", ""))
		return "%s rang %s manager, %s, behind our back. Now %s has asked for a trade to %s, because he's unhappy with you." % [
				them, CopyRules.possessive(who), boss, _short(who, [boss]), them]
	return "%s has asked %s for a trade to us, because he's unhappy with his coach. You rang his manager, %s." % [_name(p), from, _manager(p)]


## Did a quiet call to his manager start this request?
static func rung(gs, id: String) -> bool:
	return bool((gs.trade_requests.get(id, {}) as Dictionary).get("rung", false))


## Won't `club` trade with us this off-season, because it found out we rang its star's manager?
static func shut(gs, club: String) -> bool:
	return (_held(gs).get("shut", {}) as Dictionary).has(club)


## Why, or "" while it still trades with us.
static func refusal(gs, club: String) -> String:
	if not shut(gs, club):
		return ""
	var s: Dictionary = (_held(gs)["shut"] as Dictionary)[club]
	return AiReasons.line("trade_shut_star", {"club": GameDB.club_name(club),
			"whose": CopyRules.possessive(_name(gs._find_player(str(s["id"]))))})


## Our own star has fallen out with us: the rival he is worth most to rings his manager, at the
## odds we have. Never for a player we marked untouchable or who waits on our answer about a teammate
## (Feuds), or when a rival has raided us already.
static func _rival_rings(gs) -> void:
	if not Raids.theirs(gs).is_empty() or not (record(gs)["theirs"] as Dictionary).is_empty():
		return
	var stars := unhappy_stars(gs, str(gs.my_club)).filter(func(p): return not gs.untouchable.has(str(p["id"])) \
			and not Feuds.held(gs, str(p["id"])))
	if stars.is_empty():
		return
	var p: Dictionary = stars[0]
	var id := str(p["id"])
	gs._freeze_league(true)
	var keen := []
	for c in gs.season.lists:
		var code := str(c)
		if code != str(gs.my_club) and not YearEvents.trade_banned(gs, code):
			var worth := float(gs._worth_to(code, p, {}, true))
			if worth > 0.0:
				keen.append([code, worth])
	keen.sort_custom(func(a, b): return float(a[1]) > float(b[1]) if float(a[1]) != float(b[1]) else str(a[0]) < str(b[0]))
	var them := ""
	for k in keen:
		if not gs._bid(str(k[0]), p, float(k[1]), 1.0, {}).is_empty():
			them = str(k[0])
			break
	gs._freeze_league(false)
	if them == "":
		return
	var asked := StoryEngine.risk_hit(int(gs.career_seed), int(gs.season_year), 0, "star|" + id, RING)
	record(gs)["theirs"] = {"club": them, "id": id, "manager": _manager(p), "asked": asked}
	if asked:
		gs.trade_requests[id] = {"why": "unsettled", "to": [them], "club": str(gs.my_club), "rung": true}
		gs._captain_asked(str(gs.my_club), id)
	gs.add_news("trade", their_line(gs))


## What a rival did about our star, or "": it rang his manager, and he asked to go or we found out.
static func their_line(gs) -> String:
	var t: Dictionary = _held(gs).get("theirs", {})
	if t.is_empty():
		return ""
	var p: Dictionary = gs._find_player(str(t["id"]))
	if bool(t["asked"]):
		return wants_line(gs, p) if gs.trade_requests.has(str(t["id"])) else ""
	var who := _name(p)
	var last := _short(who, [str(t["manager"])])
	return "%s rang %s manager, %s, to try to get %s to leave us. We found out, and %s hasn't asked for a trade." % [
			GameDB.club_name(str(t["club"])), CopyRules.possessive(who), str(t["manager"]), last, last]


# ---------------------------------------------------------------------------
# 3. Our staff disagree on our first pick
# ---------------------------------------------------------------------------

## A prospect's worth as our own scouts read him (Draft.user_view): never his true ratings.
static func _read(draft, p: Dictionary) -> float:
	var v: Dictionary = draft.user_view(p)
	return lerpf(float(v["overall_mid"]), float(v["potential_mid"]), Draft.AI_POT_WEIGHT_INTAKE)


## We are on the clock with our first pick of the National Draft: the list manager wants the best
## kid our scouts have left, whatever he plays. A line coach whose line is short of players wants
## one for it. Dealt when those are two different kids and there isn't much between them.
static func first_pick_due(gs) -> void:
	var draft = gs.draft
	if draft == null or not draft.intake_mode or gs.season == null or (_held(gs).get("cards", {}) as Dictionary).has("first_pick") \
			or not draft.is_user_turn() or draft.bid_waiting() or str(draft.user_club) != str(gs.my_club) or draft.count_for(gs.my_club) > 0:
		return
	var card := first_pick_card(gs)
	if card.is_empty():
		# Asked and answered: they agree. Kept, so it isn't worked out at every redraw.
		(record(gs)["cards"] as Dictionary)["first_pick"] = {"tid": "first_pick", "resolved": true, "options": []}
		return
	_deal(gs, card)


static func first_pick_card(gs) -> Dictionary:
	var draft = gs.draft
	var lm := _member(gs, "LM")
	if lm.is_empty():
		return {}
	var top := {}
	var by_line := {}
	for p in draft.pool:
		if draft.picked.has(str(p["id"])) or not draft.can_pick_player(p) or not (draft.tie_of(str(p["id"])) in ["", str(gs.my_club)]):
			continue
		var row := [p, _read(draft, p)]
		if top.is_empty() or _ahead(row, top["row"]):
			top = {"row": row}
		var line := str((PlayerCalls.LINE_COACH.get(str(p["role"]), [""]) as Array)[0])
		if not by_line.has(line) or _ahead(row, by_line[line]):
			by_line[line] = row
	if top.is_empty():
		return {}
	var his: Array = top["row"]
	var his_line := str((PlayerCalls.LINE_COACH.get(str(his[0]["role"]), [""]) as Array)[0])
	var needs: Dictionary = draft.position_status()
	var best := {}
	for job in ["MID", "FWD", "DEF"]:
		var coach := _member(gs, job)
		var need: Dictionary = needs.get(job, {})
		var short := int(need.get("short", 0)) + int(need.get("light", 0))
		if job == his_line or coach.is_empty() or not by_line.has(job) or short <= 0:
			continue
		var row: Array = by_line[job]
		if str(row[0]["role"]) != job or float(his[1]) - float(row[1]) > CLOSE:
			continue
		if best.is_empty() or short > int(best["short"]) or (short == int(best["short"]) and float(row[1]) > float(best["row"][1])):
			best = {"coach": coach, "row": row, "short": short, "job": job}
	if best.is_empty():
		return {}
	var a: Dictionary = his[0]
	var b: Dictionary = best["row"][0]
	var boss := str(lm["name"])
	var coach_name := str(best["coach"]["name"])
	var up := int(round(float(Opinion.def("advice_taken").get("v", 0))))
	var down := int(round(float(Opinion.def("advice_passed_over").get("v", 0))))
	var both := int(round(float(Opinion.def("advice_both_overruled").get("v", 0))))
	var said := [boss, coach_name, _name(a), _name(b)]
	var short := func(full: String) -> String: return _short(full, said)
	var side := func(kid: Dictionary, won: String, lost: String) -> Dictionary:
		return {"key": "lm" if won == boss else "coach", "label": "Take %s" % short.call(_name(kid)), "effects": [
				_does("gain", "loyalty", "%s loyalty" % _signed(up), "%s loyalty to you rises by %d out of 100." % [_start(CopyRules.possessive(short.call(won))), up], _start(short.call(won))),
				_does("cost", "loyalty-", "%s loyalty" % _signed(down), "%s loyalty to you falls by %d out of 100." % [_start(CopyRules.possessive(short.call(lost))), absi(down)], _start(short.call(lost)))]}
	var pick := int(draft.pick_index) + 1
	return _card(gs, "first_pick", "Your staff disagree on pick %d" % pick,
			"%s, our list manager, wants %s, %s. Our scouts rate %s the best kid left. %s, our %s, wants %s, %s, because we don't have enough %s." % [
			boss, _name(a), _kid_words(a), short.call(_name(a)), coach_name, str(best["coach"]["role"]), _name(b), _kid_words(b), Draft.role_noun(str(best["job"]), 2)],
			[side.call(a, boss, coach_name), side.call(b, coach_name, boss), {"key": "own", "label": "Pick someone else", "effects": [
				_does("gain", "authority", "%s Authority" % _signed(int(Council.OWN_WAY[1])), "Your Authority rises by %d." % int(Council.OWN_WAY[1])),
				_does("cost", "loyalty-", "%s loyalty each" % _signed(both), "%s and %s both get less loyal to you, by %d out of 100 each." % [_start(short.call(boss)), short.call(coach_name), absi(both)],
						"%s and %s" % [_start(short.call(boss)), short.call(coach_name)])]}],
			{"plain": said + said.map(func(n): return _short(str(n))), "lm": str(a["id"]), "coach": str(b["id"]), "coach_job": str(best["job"]), "at": int(draft.pick_history.size())})


static func _ahead(a: Array, b: Array) -> bool:
	return float(a[1]) > float(b[1]) if float(a[1]) != float(b[1]) else str(a[0]["id"]) < str(b[0]["id"])


## "a key forward from the Sandringham Dragons".
static func _kid_words(p: Dictionary) -> String:
	var from := DraftNight.from_words(p)
	return "a " + DraftNight.position_words(p) + ("" if from == "" else " " + from)


## The kid an answer to the first-pick card takes, "" for one of our own.
static func first_pick_kid(gs, key: String) -> String:
	return str(waiting(gs, "first_pick").get(key, "")) if key in ["lm", "coach"] else ""


## Our first pick is made: whoever wanted him has been backed, and the other passed over; anyone
## else, and both have been. Traded or passed, nobody has.
static func settle_first_pick(gs) -> void:
	var card := waiting(gs, "first_pick")
	if card.is_empty() or gs.draft == null:
		return
	var got := {}
	for i in range(int(card["at"]), gs.draft.pick_history.size()):
		if str(gs.draft.pick_history[i]["club"]) == str(gs.my_club) and str(gs.draft.pick_history[i].get("player_id", "")) != "":
			got = gs.draft.pick_history[i]
			break
	if got.is_empty():
		if gs.draft.is_finished():
			card["resolved"] = true
		return
	var id := str(got["player_id"])
	var lm := _member(gs, "LM")
	var coach := _member(gs, str(card["coach_job"]))
	card["resolved"] = true
	card["took"] = id
	gs.mark_dirty()
	if lm.is_empty() or coach.is_empty():
		return
	var who := _name(gs.draft._pool_player(id))
	var src := "first_pick:%d" % int(gs.season_year)
	var mark := func(m: Dictionary, k: String, why: String) -> void:
		Opinion.add(gs.relations, str(m["key"]), k, int(gs.season_year), "Draft night", str(gs.my_club), 1.0, src, 1.0, why)
	if id in [str(card["lm"]), str(card["coach"])]:
		var won: Dictionary = lm if id == str(card["lm"]) else coach
		var lost: Dictionary = coach if won == lm else lm
		mark.call(won, "advice_taken", "You drafted %s, as advised" % who)
		mark.call(lost, "advice_passed_over", "You drafted %s against the advice" % who)
		gs.add_news("draft", "You drafted %s with our first pick, as %s wanted. %s wanted %s." % [who, str(won["name"]), str(lost["name"]),
				_name(gs.draft._pool_player(str(card["coach"] if won == lm else card["lm"])))])
		return
	mark.call(lm, "advice_both_overruled", "You drafted %s against the advice" % who)
	mark.call(coach, "advice_both_overruled", "You drafted %s against the advice" % who)
	Promises.move(gs, int(Council.OWN_WAY[0]), int(Council.OWN_WAY[1]), "You drafted %s over the players %s and %s wanted" % [who, str(lm["name"]), str(coach["name"])])


# ---------------------------------------------------------------------------
# 4. "Is that kid my replacement?"
# ---------------------------------------------------------------------------

## The National Draft is over: the best veteran in our side who plays the position of a kid we took
## early rings about him. The earliest such pick, one call a draft.
static func draft_done(gs) -> void:
	if gs.draft == null or not gs.draft.intake_mode or gs.season == null or str(gs.my_club) == "" \
			or (_held(gs).get("cards", {}) as Dictionary).has("replacement"):
		return
	var side := {}
	for q in Ratings.select_22(gs.my_list)["ground"]:
		side[str(q["id"])] = true
	# The one we tried to trade has had his say tonight.
	side.erase(str(((_held(gs).get("cards", {}) as Dictionary).get("shopped", {}) as Dictionary).get("player_id", "")))
	for e in gs.draft.pick_history:
		if str(e["club"]) != str(gs.my_club) or str(e.get("player_id", "")) == "" or int(e["pick"]) > WORRY_PICK:
			continue
		var kid: Dictionary = gs.draft._pool_player(str(e["player_id"]))
		if kid.is_empty():
			continue
		var plays := DraftNight.position_words(kid)
		var best := {}
		for p in gs.my_list:
			if float(p.get("age", 0.0)) < VETERAN or not side.has(str(p["id"])) or DraftNight.position_words(p) != plays \
					or gs.retiring_now(p) or Promises.owes(gs, str(p["id"]), "stays") or Bonds.kind(Bonds.ensure(gs.bonds), str(p["id"]), str(kid["id"])) == "family":
				continue
			if best.is_empty() or int(Rating.ovr(p)) > int(Rating.ovr(best)) \
					or (int(Rating.ovr(p)) == int(Rating.ovr(best)) and str(p["id"]) < str(best["id"])):
				best = p
		if not best.is_empty():
			_deal(gs, replacement_card(gs, best, kid, int(e["pick"])))
			return


static func replacement_card(gs, p: Dictionary, kid: Dictionary, pick: int) -> Dictionary:
	var who := _name(p)
	var young := _name(kid)
	var last := _short(who, [young])
	var kid_last := _short(young, [who])
	var hurt := _opinion_step(gs, p, FIGHT_OPINION)
	return _card(gs, "replacement", "\"Is that kid my replacement?\"",
			"%s rang you tonight. You drafted %s with pick %d, and he's a %s too. %s is %d, and he wants to know if %s is here to take his spot." % [
			who, young, pick, DraftNight.position_words(p), _start(last), int(float(p["age"])), kid_last],
			[{"key": "teach", "label": "Ask %s to teach %s" % [last, kid_last], "effects": [
				_does("gain", "development", "+%d development" % TAUGHT_XP, "%s gets %d development points. A senior game gives %d." % [_start(kid_last), TAUGHT_XP, StoryEngine.SENIOR_GAME_XP], _start(kid_last)),
				_does("gain", "bond", "A mentor for %s" % kid_last, "%s becomes %s mentor." % [_start(last), CopyRules.possessive(kid_last)]),
				_promise_does(gs, p, last, "%s is here next season" % _start(last))]},
			{"key": "fight", "label": "Tell %s to fight for his spot" % last, "effects": [
				_does("gain", "authority", "%s Authority" % _signed(FIGHT_AUTHORITY), "Your Authority rises by %d." % FIGHT_AUTHORITY),
				_does("cost", "opinion-", "%s opinion" % _signed(hurt), _opinion_line(last, hurt), _start(last)),
				_does("cost", "bond", "They become rivals", "%s and %s become rivals for the same spot." % [_start(last), kid_last], "%s and %s" % [_start(last), kid_last])]}],
			{"player_id": str(p["id"]), "kid_id": str(kid["id"]), "plain": [young, kid_last]})


static func _answer_replacement(gs, card: Dictionary, key: String) -> String:
	var p: Dictionary = gs.list_player(str(card["player_id"]))
	var kid: Dictionary = gs.draft._pool_player(str(card["kid_id"])) if gs.draft != null else gs.list_player(str(card["kid_id"]))
	if p.is_empty() or kid.is_empty():
		return "The player has already left our club."
	var who := _name(p)
	var young := _name(kid)
	var last := _short(who, [young])
	var kid_last := _short(young, [who])
	gs.bonds = Bonds.ensure(gs.bonds)
	if key == "teach":
		Bonds.form(gs.bonds, str(kid["id"]), str(p["id"]), "mentor", 2, int(gs.season_year))
		kid["xp"] = int(kid.get("xp", 0)) + TAUGHT_XP
		if not kid.has("xp_games"):
			kid["xp_games"] = 0
		Promises.card_made(gs, p, {"kind": "stays"})
		return "%s says he'll pick %s up for the first day of training. %s expects to be here next season." % [_start(last), kid_last, _start(last)]
	Bonds.form(gs.bonds, str(p["id"]), str(kid["id"]), "rival", 2, int(gs.season_year))
	_move_opinion(gs, p, FIGHT_OPINION, "You told him to fight a draftee for his spot")
	Promises.move(gs, 0, FIGHT_AUTHORITY, "You told %s nobody's spot was safe" % who)
	return "%s says %s will have to earn a spot in the team, then hangs up." % [_start(last), kid_last]
