class_name Documentary
extends RefCounted
## A documentary crew at a club for one season (director 2027-01-01: "Build it", on the
## draft he read: one club a year, your turn about once in 15 to 20 seasons, what you let
## her film, one cut before it goes on TV; the numbers are the agent's).
##
## Nina Farrelly is invented, and so is her show. Each season she films one club, asked
## before Round 1. Yours comes round every GAP to GAP_MOST seasons, never in your first at a club. Say no, or hear a rival's coach say no, and she asks another club.
##
##   how     what she may film: "all", or "ground" (training and games only)
##   scenes  only things the game did anyway: a fight at training, a feud, a promise broken
##           or kept, a group's meeting, a first game, a flag. With "all" she asks before
##           she films a private one, ASKS times a season at most; otherwise it stays out
##   cut     once your season and the Grand Final are over you see the show, and may have
##           one scene cut. Shown only when there is a scene worth cutting
##   air     as the off-season opens, before any club deals: men it shows at odds with a
##           teammate or with their coach can be rung by another club (Raids, by the rules
##           a turned group is), and free agents know who breaks his word (RecruitPromises)
##
## A rival's coach answers by his own Respect, and everything lands on him the same way.
##
## State, saved with the career: gs.documentary =
##   {"had": {club: the season it was last asked}, "yours": the season your next turn is due, "y": season, "club": who she is filming,
##    "how", "you": you said yes, "offer": {"next": the club she asks if you say no} while she
##    waits on you, "asks": times she has asked, "ask": what she wants to film next,
##    "scenes": [{"k", "ids", "names", "talk", "what"}], "cut": a scene's place or -1,
##    "asked_cut", "shown": you have seen the show,
##    "aired": {"y", "club", "you", "scenes", "cut", "respect", "known": [ids], "with": {id: id},
##    "word", "seen"}}
## A save without it has none until its next season starts.

const MAKER := "Nina Farrelly"
## Seasons before a rival is asked again, and from one turn of yours to the next.
const GAP := 15
const GAP_MOST := 20
## Your first turn comes by this many seasons into a career.
const FIRST_BY := 16
## Times she asks to film something private, in a season.
const ASKS := 3
## First games and kept promises in one show, each.
const GOOD := 2
## Scenes you can choose between when you have one cut.
const CUTS := 3
## Percent a camera in the room takes off the odds of two men making peace.
const CAMERA := -15
## Your Respect when the show goes on TV with you settling two players, or failing to.
const SETTLED := 3
const UNSETTLED := -2
## Your Respect for leaving every scene in.
const NO_CUT := 2
## The board's confidence, by your answer, and the group's togetherness when there are no cameras.
const BOARD := {"all": 6, "ground": 2, "no": -3}
const NO_CAMERAS := 2
## His opinion of you for answering him on camera, and for shutting the door on it.
const FRONTED := 5
const SHUT_OUT := -2
const FRONTED_RESPECT := 2
## Togetherness when a group's meeting is filmed, and when it isn't.
const OPEN_MEETING := 2
const SHUT_MEETING := -1
## What a club's promises count for with free agents after the show has one broken, or one kept.
const BROKE_SHARE := 0.5
const KEPT_SHARE := 1.5
## A rival's coach films what is private when his Respect is at least this.
const RIVAL_FILMS_AT := 50
## The worst first: what she asks about when a week has two, and the order you see the cuts in.
const RANK := ["promise", "group", "feud", "fight"]

const TID_OFFER := "documentary_offer"
const TID_ASK := "documentary_ask"
const TID_CUT := "documentary_cut"
## The news kind (NewsFront.story).
const KIND := "documentary"

## A promise in words, after "your promise". %s is the player.
const PROMISED := {
	"run": "to pick %s for a run of games", "game": "to give %s a game", "dev_games": "to play %s in a new position",
	"senior_game": "to give %s a senior game", "deal": "to give %s a new contract", "armband": "to keep %s as captain",
	"recruit_games": "to give %s 10 senior games in his first season here",
	"recruit_position": "to play %s in his own position", "recruit_captain": "to make %s captain",
}


# ---------------------------------------------------------------------------
# Who she films
# ---------------------------------------------------------------------------

static func show_name(club: String) -> String:
	var name := GameDB.club_name(club)
	return "\"A Winter With %s%s\"" % ["the " if name.ends_with("Bulldogs") or name.ends_with("Bears") else "", name]


## Is she filming `club` now, at least its training and its games?
static func filming(gs, club: String) -> bool:
	var d: Dictionary = gs.documentary
	return club != "" and str(d.get("club", "")) == club and int(d.get("y", 0)) == int(gs.season_year) \
			and str(d.get("how", "")) != "" and not gs.season_closed()


static func _mine(gs) -> bool:
	var d: Dictionary = gs.documentary
	return bool(d.get("you", false)) and str(d.get("club", "")) == str(gs.my_club) and int(d.get("y", 0)) == int(gs.season_year)


static func _rng(gs, what: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["documentary", int(gs.career_seed), int(gs.season_year), what])
	return rng


## Your first season at a club: she waits until you have settled in.
static func _new_here(gs) -> bool:
	var clubs: Array = (gs.coach_arcs.get("coach", {}) as Dictionary).get("clubs", []) if gs.coach_arcs is Dictionary else []
	return clubs.is_empty() or int(clubs[-1].get("from", 0)) >= int(gs.season_year)


## A new season: she picks a club. A save that first meets her mid-season waits for the next.
static func _new_season(gs) -> void:
	var d: Dictionary = gs.documentary
	for k in ["club", "how", "you", "offer", "asks", "ask", "scenes", "cut", "asked_cut", "shown"]:
		d.erase(k)
	d["y"] = int(gs.season_year)
	if not d.has("had"):
		d["had"] = {}
	if int(gs.season.round_index) > 0:
		return
	var me := str(gs.my_club)
	if not d.has("yours"):
		d["yours"] = int(gs.season_year) + _rng(gs, "first").randi_range(1, FIRST_BY - 1)
	if int(gs.season_year) >= int(d["yours"]) and not _new_here(gs):
		d["yours"] = int(gs.season_year) + _rng(gs, "yours").randi_range(GAP, GAP_MOST)
		d["had"][me] = int(gs.season_year)
		d["offer"] = {"next": _pick(gs, [me], "next")}
		return
	_at_rival(gs, _pick(gs, [me], "who"))


## The rival she asks: one that hasn't been asked in GAP seasons, or the one asked longest ago.
static func _pick(gs, but: Array, what: String) -> String:
	var had: Dictionary = gs.documentary["had"]
	var clubs: Array = gs.season.lists.keys().map(func(c): return str(c)).filter(func(c): return not but.has(c))
	clubs.sort()
	var gap := clampi(gs.season.lists.size() - 3, 0, GAP)
	var due := clubs.filter(func(c): return not had.has(c) or int(gs.season_year) - int(had[c]) >= gap)
	if not due.is_empty():
		return due[_rng(gs, what).randi() % due.size()]
	clubs.sort_custom(func(a, b): return int(had[a]) < int(had[b]) if int(had[a]) != int(had[b]) else a < b)
	return "" if clubs.is_empty() else clubs[0]


## She asks a rival, and the next club when its coach says no: the less his players respect
## him, the likelier he is to keep her out.
static func _at_rival(gs, first: String) -> void:
	var d: Dictionary = gs.documentary
	var club := first
	var no := [str(gs.my_club)]
	while club != "":
		d["had"][club] = int(gs.season_year)
		var r := Promises.respect(gs, club)
		var rng := _rng(gs, "says|" + club)
		if rng.randi_range(0, 99) >= clampi(80 - r, 10, 50) or no.size() > 4:
			d.merge({"club": club, "how": "all" if rng.randi_range(0, 99) < r else "ground", "you": false, "asks": 0, "scenes": []}, true)
			_news(gs, club, "%s is filming %s this season" % [MAKER, GameDB.club_name(club)],
					"Her show, %s, goes on TV after the Grand Final." % show_name(club), 40)
			return
		no.append(club)
		club = _pick(gs, no, "after|" + club)


static func _news(gs, club: String, headline: String, standfirst: String, weight: int) -> void:
	gs.add_news(KIND, "%s. %s" % [headline, standfirst], "", {"club": club, "headline": headline, "standfirst": standfirst, "weight": weight})


# ---------------------------------------------------------------------------
# What happens while she is there
# ---------------------------------------------------------------------------

static func _named(gs, ids: Array) -> Array:
	return ids.map(func(id): return GameDB.player_display_name(gs._player_now(str(id))))


static func _scene(gs, k: String, ids: Array, more := {}) -> Dictionary:
	var s := {"k": k, "ids": ids, "names": _named(gs, ids), "at": str(gs.last_label)}
	s.merge(more, true)
	return s


static func _has(gs, k: String, ids: Array) -> bool:
	return (gs.documentary["scenes"] as Array).any(func(s): return str(s["k"]) == k and s["ids"] == ids)


static func _pair(a: String, b: String) -> Array:
	return [a, b] if a < b else [b, a]


## Two players are pulled apart at training (Feuds). Training is hers to film either way.
## Returns the scene, {} when she hasn't a new one.
static func fight(gs, club: String, a: String, b: String) -> Dictionary:
	if not filming(gs, club) or _has(gs, "fight", _pair(a, b)) or _has(gs, "feud", _pair(a, b)):
		return {}
	var s := _scene(gs, "fight", _pair(a, b))
	(gs.documentary["scenes"] as Array).append(s)
	return s


## Once the fight has done its harm between them: she wants to film the talk that follows.
static func fought(gs, club: String, s: Dictionary) -> void:
	if not s.is_empty():
		_want(gs, club, s)


## Two teammates have stopped speaking (Feuds).
static func feud(gs, club: String, a: String, b: String) -> void:
	if filming(gs, club) and not _has(gs, "fight", _pair(a, b)) and not _has(gs, "feud", _pair(a, b)):
		_want(gs, club, _scene(gs, "feud", _pair(a, b)))


## The coach kept or broke his word to `p` (Promises, and RecruitPromises at a rival).
static func word(gs, club: String, p: Dictionary, kind: String, out: String) -> void:
	if p.is_empty() or not PROMISED.has(kind) or not filming(gs, club) or str(gs.documentary["how"]) != "all":
		return
	var s := _scene(gs, "promise" if out == "broken" else "kept", [str(p["id"])], {"what": kind})
	if out == "broken":
		_want(gs, club, s)
	elif out == "kept" and _count(gs, "kept") < GOOD:
		(gs.documentary["scenes"] as Array).append(s)


## A group of unhappy players wants something from its coach (Factions).
static func group(gs, club: String, f: Dictionary) -> void:
	if not filming(gs, club) or _count(gs, "group") > 0:
		return
	var ids: Array = [str(f["leader"])] + (f["members"] as Array).map(func(i): return str(i)).filter(func(i): return i != str(f["leader"]))
	_want(gs, club, _scene(gs, "group", ids, {"what": str(f["k"])}))


static func _count(gs, k: String) -> int:
	return (gs.documentary["scenes"] as Array).filter(func(s): return str(s["k"]) == k).size()


## A round is played: a first game at the club she is filming.
static func after_round(gs, results: Array) -> void:
	var club := str(gs.documentary.get("club", ""))
	if not filming(gs, club):
		return
	for res in results:
		for side in mini(2, (res.get("roster", []) as Array).size()):
			if str(res.get("home" if side == 0 else "away", "")) != club:
				continue
			for r in res["roster"][side]:
				var p: Dictionary = gs._player_now(str(r["id"]))
				if _count(gs, "debut") < GOOD and not p.is_empty() and Career.complete(p) and int(gs.games_played(p)) == 1:
					(gs.documentary["scenes"] as Array).append(_scene(gs, "debut", [str(p["id"])]))


## She wants to film what comes of `s`. Yours waits for your answer; a rival's coach gives his.
static func _want(gs, club: String, s: Dictionary) -> void:
	var d: Dictionary = gs.documentary
	if str(d["how"]) != "all" or int(d.get("asks", 0)) >= ASKS:
		return
	if club != str(gs.my_club):
		d["asks"] = int(d.get("asks", 0)) + 1
		_settle(gs, club, s, Promises.respect(gs, club) >= RIVAL_FILMS_AT)
		return
	var had: Dictionary = d.get("ask", {})
	if had.is_empty() or RANK.find(str(s["k"])) < RANK.find(str(had["k"])):
		d["ask"] = s


## The percent chance the two men make peace.
static func _odds(gs, club: String, s: Dictionary, filmed: bool) -> int:
	return clampi(Feuds.peace_chance(gs, club, gs._player_now(str(s["ids"][0])), gs._player_now(str(s["ids"][1]))) + (CAMERA if filmed else 0),
			StoryDeck.ODDS_MIN, StoryDeck.ODDS_MAX)


## The coach of `club` lets her film it, or doesn't. What the card's own effects do for you
## (opinion, Respect, togetherness) is done here for a rival. Returns how it went, in words, for yours.
static func _settle(gs, club: String, s: Dictionary, film: bool) -> String:
	var mine := club == str(gs.my_club)
	var scenes: Array = gs.documentary["scenes"]
	match str(s["k"]):
		"fight", "feud":
			var made: bool = StoryEngine.risk_hit(int(gs.career_seed), int(gs.season_year), 0, "documentary|" + "|".join(PackedStringArray(s["ids"])), _odds(gs, club, s, film))
			if made:
				Feuds.make_up(gs, str(s["ids"][0]), str(s["ids"][1]))
			var talk := {"talk": ("peace" if made else "shout") if film else ("quiet" if made else "no")}
			var at := scenes.find_custom(func(x): return x["k"] == s["k"] and x["ids"] == s["ids"])
			if at >= 0:
				(scenes[at] as Dictionary).merge(talk, true)
			elif film:
				s.merge(talk, true)
				scenes.append(s)
			var both := "%s and %s" % [s["names"][0], s["names"][1]]
			if film:
				return "It takes an hour, but %s shake hands, and %s films it." % [both, MAKER] if made \
						else "%s end up shouting at each other, and %s films it." % [both, MAKER]
			return "%s waits outside. It takes an hour, but %s shake hands." % [MAKER, both] if made \
					else "%s waits outside. %s end up shouting at each other." % [MAKER, both]
		"promise":
			if film:
				scenes.append(s)
			if not mine:
				Opinion.card_move(gs.relations, Opinion.player_key(str(s["ids"][0])), FRONTED if film else SHUT_OUT,
						"The coach answered him on camera" if film else "The coach wouldn't answer him on camera", int(gs.season_year), str(gs.last_label), false, club)
				if film:
					Promises.move(gs, FRONTED_RESPECT, 0, "Answered a player on camera about a broken promise", club)
		"group":
			if film:
				scenes.append(s)
			if not mine:
				gs._culture_move(club, "together", OPEN_MEETING if film else SHUT_MEETING, "A players' meeting %s filmed for TV" % ("was" if film else "wasn't"))
	return ""


# ---------------------------------------------------------------------------
# Your cards
# ---------------------------------------------------------------------------

## Dealing the week's cards (GameState._next_week_event): hers comes first.
static func week(gs) -> void:
	if gs.season == null or str(gs.my_club) == "" or gs.is_sacked():
		return
	var d: Dictionary = gs.documentary
	if int(d.get("y", 0)) != int(gs.season_year):
		_new_season(gs)
	var card := {}
	if d.has("offer"):
		card = offer_card(gs)
	elif _mine(gs) and gs.season.is_season_over():
		card = cut_card(gs)
	elif not (d.get("ask", {}) as Dictionary).is_empty():
		card = ask_card(gs)
	if not card.is_empty():
		gs.week_events.push_front(card)


static func _card(tid: String, title: String, text: String, options: Array, left: int, more := {}) -> Dictionary:
	var c := {"key": tid, "tid": tid, "story": true, "category": "media", "default": left, "facts": {}, "title": title, "text": text, "options": options}
	c.merge(more, true)
	return c


static func _opt(key: String, label: String, effects: Array, result := "") -> Dictionary:
	return {"key": key, "label": label, "effects": effects, "result": result}


## One line of what an answer does, as the card shows it. answered() is what does it.
static func _told(kind: String, what: String, fig: String, when: String, text: String) -> Dictionary:
	var e := {"op": "told", "kind": kind, "what": what, "fig": fig, "when": when, "text": text}
	# A figure is read with what it moves ("+3 Respect"); anything else is the chip's whole words.
	if not (fig.begins_with("+") or fig.begins_with("−")):
		e["words"] = fig
	return e


static func offer_card(gs) -> Dictionary:
	var show := show_name(str(gs.my_club))
	return _card(TID_OFFER, "A film-maker wants to follow us this season",
			"%s films one club every year for her TV show, and this year she has asked for us. %s would go on TV after the Grand Final." % [MAKER, show], [
		_opt("all", "Let her film everything", [{"op": "board", "d": BOARD["all"]},
				_told("cost", "other", "Talks get filmed", "", "Team meetings and talks in your office could end up on TV. She asks you before she films one.")],
				"%s and her crew will be at the club all season." % MAKER),
		_opt("ground", "Let her film training and games only", [{"op": "board", "d": BOARD["ground"]},
				_told("gain", "locked", "Private talks stay private", "", "She can't film team meetings or talks in your office."),
				_told("cost", "other", "Training filmed", "", "If two players fight at training, it could end up on TV.")],
				"%s and her crew will be at training and at our games all season." % MAKER),
		_opt("no", "Say no", [{"op": "culture", "strand": "together", "d": NO_CAMERAS, "why": "You kept the TV cameras out"},
				{"op": "board", "d": BOARD["no"]}], "The players are happy to have no cameras around. %s will film %s instead." % [
				MAKER, GameDB.club_name(str(gs.documentary["offer"]["next"]))])], 2)


## She wants to film something private. {} when it has passed: a man has gone, or they have made up.
static func ask_card(gs) -> Dictionary:
	var d: Dictionary = gs.documentary
	var s: Dictionary = d["ask"]
	d.erase("ask")
	if (s["ids"] as Array).slice(0, 2).any(func(id): return (gs.list_player(str(id)) as Dictionary).is_empty()):
		return {}
	d["asks"] = int(d.get("asks", 0)) + 1
	var a := str(s["names"][0])
	match str(s["k"]):
		"fight", "feud":
			return _talk_card(gs, s)
		"promise":
			var p: Dictionary = gs.list_player(str(s["ids"][0]))
			return _card(TID_ASK, "%s wants to film your talk with %s" % [MAKER, a],
					"You broke your promise %s. %s has come to your office to ask why, and %s asks if she can film the talk." % [
					str(PROMISED[s["what"]]) % a, a, MAKER], [
				_opt("film", "Let her film it", [
						{"op": "trust", "d": FRONTED * Opinion.PER_POINT, "why": "You answered him on camera"},
						{"op": "standing", "r": FRONTED_RESPECT, "why": "You answered a player on camera about a broken promise"},
						_told("cost", "promise", "Free agents trust us less", "once it's on TV",
						"Once the show is on TV, free agents will know that you broke a promise. They'll trust our promises half as much that off-season.")],
						"%s asks you why, and you answer with the camera on." % a),
				_opt("leave", "Ask her to leave", [
						_told("gain", "locked", "It stays private", "", "Nobody outside the club finds out that you broke your promise."),
						{"op": "trust", "d": SHUT_OUT * Opinion.PER_POINT, "why": "You wouldn't answer him on camera"}],
						"%s waits outside. %s thinks you have something to hide." % [MAKER, a])], 1,
				{"player_id": str(s["ids"][0]), "scene": s, "facts": {"name": a, "first": str(p.get("first", a.get_slice(" ", 0))),
				"trust": Opinion.value(gs.relations, Opinion.player_key(str(p["id"]))), "round": int(gs.season.round_index) + 1}})
		"group":
			var n: int = (s["ids"] as Array).size() - 1
			var who := "%s and %d other %s" % [a, n, "player" if n == 1 else "players"]
			return _card(TID_ASK, "%s wants to film a players' meeting" % MAKER,
					"%s want %s. They have asked for a meeting with you, and %s asks if she can film it." % [
					who, str(Factions.kind_cfg(str(s["what"])).get("demand", "to talk")), MAKER], [
				_opt("film", "Let her film it", [
						{"op": "culture", "strand": "together", "d": OPEN_MEETING, "why": "You let a players' meeting be filmed"},
						_told("cost", "leaves", "Other clubs may ring them", "once it's on TV",
						"Once the show is on TV, other clubs will know that these players are unhappy, and could try to trade for one of them.")],
						"The players say what they think with the camera on."),
				_opt("leave", "Ask her to leave", [
						_told("gain", "locked", "It stays private", "", "Nobody outside the club finds out that these players are unhappy."),
						{"op": "culture", "strand": "together", "d": SHUT_MEETING, "why": "You kept the camera out of a players' meeting"}],
						"%s waits outside. Some of the players wanted the camera in there." % MAKER)], 1, {"scene": s})
	return {}


static func _talk_card(gs, s: Dictionary) -> Dictionary:
	var me := str(gs.my_club)
	var one: Dictionary = gs.list_player(str(s["ids"][0]))
	var two: Dictionary = gs.list_player(str(s["ids"][1]))
	var a := Feuds.surname(one, two)
	var b := Feuds.surname(two, one)
	var both := "%s and %s" % [s["names"][0], s["names"][1]]
	var fought := str(s["k"]) == "fight"
	var on := _odds(gs, me, s, true)
	var off := _odds(gs, me, s, false)
	var why := Feuds.cause_line(gs, str(one["id"]), str(two["id"]))
	var film := [
		_told("gain", "together", "They make peace", "%d%% chance" % on, "There's a %d%% chance that %s and %s make peace. It's harder to get them talking with a camera in the room." % [on, a, b]),
		_told("gain", "respect", "+%d" % SETTLED, "if they make peace", "If they make peace, everyone sees it on TV and your Respect goes up %d points." % SETTLED),
		_told("cost", "respect", "−%d" % -UNSETTLED, "%d%% chance" % (100 - on), "There's a %d%% chance that they don't make peace. Everyone sees that on TV too, and your Respect goes down %d points." % [100 - on, -UNSETTLED]),
		_told("cost", "leaves", "Other clubs may ring them", "%d%% chance" % (100 - on), "If they don't make peace, other clubs will know it once the show is on TV, and could try to trade for either player.")]
	var leave := [_told("gain", "together", "They make peace", "%d%% chance" % off, "There's a %d%% chance that %s and %s make peace." % [off, a, b])]
	if fought:
		leave.append(_told("cost", "respect", "−%d" % -UNSETTLED, "once it's on TV", "The show still has the fight, without you sorting it out. Your Respect goes down %d points when it's on TV." % -UNSETTLED))
		leave.append(_told("cost", "leaves", "Other clubs may ring them", "%d%% chance" % (100 - off), "If they don't make peace, other clubs could try to trade for either player once the fight is on TV."))
	else:
		leave.append(_told("gain", "locked", "It stays private", "", "Nobody outside the club finds out that they aren't speaking."))
		leave.append(_told("cost", "together", "They still don't speak", "%d%% chance" % (100 - off), "There's a %d%% chance that they don't make peace." % (100 - off)))
	return _card(TID_ASK, "%s filmed a fight at training" % MAKER if fought else "%s wants to film a talk in your office" % MAKER,
			"%s%s You call both players into your office, and %s asks if she can film the talk." % [
			"%s had to be pulled apart at training." % both if fought else "%s aren't speaking." % both, " " + why if why != "" else "", MAKER],
			[_opt("film", "Let her film the talk", film), _opt("leave", "Ask her to leave", leave)], 1,
			{"player_id": str(one["id"]), "player_b_id": str(two["id"]), "scene": s})


# ---------------------------------------------------------------------------
# What a scene says about the club, as things stand now
# ---------------------------------------------------------------------------

## The men in scene `s` whom other clubs would now know to ring.
static func known(gs, club: String, s: Dictionary) -> Array:
	var here := {}
	for p in gs.season.lists.get(club, []):
		here[str(p["id"])] = p
	var ids: Array = (s["ids"] as Array).filter(func(id): return here.has(str(id)))
	match str(s["k"]):
		"fight", "feud":
			return ids if ids.size() == 2 and not str(s.get("talk", "")) in ["peace", "quiet"] and Feuds.at_odds(gs, str(ids[0]), str(ids[1])) else []
		"group":
			var line := Factions.num("join_line")
			return ids.filter(func(id): return Factions.opinion_of(gs, here[id], club == str(gs.my_club)) < line)
	return []


## What scene `s` moves the coach's Respect by when it goes on TV.
static func respect_for(s: Dictionary) -> int:
	if not str(s["k"]) in ["fight", "feud"]:
		return 0
	return SETTLED if str(s.get("talk", "")) == "peace" else UNSETTLED


## The scenes a coach may want out, the worst first: their places in the show.
static func worst(gs, club: String) -> Array:
	var scenes: Array = gs.documentary.get("scenes", [])
	var out := range(scenes.size()).filter(func(i): return str(scenes[i]["k"]) == "promise" or respect_for(scenes[i]) < 0 or not known(gs, club, scenes[i]).is_empty())
	out.sort_custom(func(x, y):
		var a := RANK.find(str(scenes[x]["k"]))
		var b := RANK.find(str(scenes[y]["k"]))
		return a < b if a != b else x < y)
	return out


## You see the show before it goes on TV. {} when there is nothing in it you would cut.
static func cut_card(gs) -> Dictionary:
	var d: Dictionary = gs.documentary
	if bool(d.get("shown", false)):
		return {}
	d["shown"] = true
	var me := str(gs.my_club)
	var at := worst(gs, me).slice(0, CUTS)
	if at.is_empty():
		return {}
	var opts := []
	for i in at:
		var s: Dictionary = d["scenes"][i]
		var fx := []
		if str(s["k"]) == "promise":
			fx.append(_told("gain", "promise", "Free agents don't find out", "", "Free agents won't find out from the show that you broke your promise to %s." % s["names"][0]))
		if respect_for(s) < 0:
			fx.append(_told("gain", "respect", "You don't lose %d Respect" % -UNSETTLED, "", "Your Respect doesn't go down %d points, because nobody sees this scene." % -UNSETTLED))
		if not known(gs, me, s).is_empty():
			fx.append(_told("gain", "locked", "Other clubs don't find out", "", "Other clubs won't find out from the show that %s." % _unhappy(s)))
		fx.append(_told("cost", "other", "The papers hear about it", "", "The papers will report that you asked for a scene to be cut."))
		opts.append(_opt("cut", "Cut %s" % _called(s), fx, "%s cuts the scene. The papers report that you asked her to." % MAKER))
	opts.append(_opt("none", "Cut nothing", [{"op": "standing", "r": NO_CUT, "why": "You let the TV show go out uncut"},
			_told("cost", "other", "Everyone sees it", "", "%s on TV, with everything that comes from it." % (
			"This scene goes" if at.size() == 1 else "All of these scenes go"))], "You tell %s to leave it all in." % MAKER))
	return _card(TID_CUT, "You watch the show before it goes on TV",
			"%s will cut one scene from %s if you ask her to. If you do, the papers will report that you asked." % [MAKER, show_name(me)],
			opts, opts.size() - 1, {"at": at})


## A scene by name, for its cut: "the fight between A and B".
static func _called(s: Dictionary) -> String:
	var a := str(s["names"][0])
	match str(s["k"]):
		"fight":
			return "the fight between %s and %s" % [a, s["names"][1]]
		"feud":
			return "the scene with %s and %s" % [a, s["names"][1]]
		"promise":
			return "the scene about your broken promise to %s" % a
	return "the meeting with %s and the other unhappy players" % a


## What other clubs learn from scene `s`, after "that".
static func _unhappy(s: Dictionary) -> String:
	if str(s["k"]) in ["fight", "feud"]:
		return "%s and %s can't stand each other" % [s["names"][0], s["names"][1]]
	var n: int = (s["ids"] as Array).size() - 1
	return "%s and %d other %s are unhappy with their coach" % [s["names"][0], n, "player" if n == 1 else "players"]


## One of her cards is answered (GameState.resolve_card). Returns what happened when the card doesn't say it itself.
static func answered(gs, c: Dictionary, choice: int) -> String:
	var d: Dictionary = gs.documentary
	var key := str(c["options"][choice].get("key", "")) if choice >= 0 and choice < (c.get("options", []) as Array).size() else ""
	match str(c.get("tid", "")):
		TID_OFFER:
			var next := str((d.get("offer", {}) as Dictionary).get("next", ""))
			d.erase("offer")
			if key == "all" or key == "ground":
				d.merge({"club": str(gs.my_club), "how": key, "you": true, "asks": 0, "scenes": []}, true)
			elif next != "":
				_at_rival(gs, next)
				# He may have said no as well: the card says who she films in the end.
				return "The players are happy to have no cameras around. %s will film %s instead." % [MAKER, GameDB.club_name(str(d["club"]))]
		TID_ASK:
			return _settle(gs, str(gs.my_club), c["scene"], key == "film")
		TID_CUT:
			if key == "cut":
				d["cut"] = int(c["at"][choice])
				d["asked_cut"] = true
				_news(gs, str(gs.my_club), "%s coach asks for a scene to be cut" % GameDB.club_name(str(gs.my_club)),
						"%s says the scene won't be in %s." % [MAKER, show_name(str(gs.my_club))], 70)
	return ""


# ---------------------------------------------------------------------------
# It goes on TV
# ---------------------------------------------------------------------------

## The off-season opens (GameState.open_offseason), before any club settles a contract or rings a player.
static func air(gs) -> void:
	var d: Dictionary = gs.documentary
	var club := str(d.get("club", ""))
	if int(d.get("y", 0)) != int(gs.season_year) or str(d.get("how", "")) == "" or not gs.season.lists.has(club) \
			or int((d.get("aired", {}) as Dictionary).get("y", 0)) == int(gs.season_year):
		return
	var mine := _mine(gs)
	var bad := worst(gs, club)
	if not bool(d["you"]) and not bad.is_empty():
		# A rival's coach, by the same choice: one short of Respect asks for the cut.
		if Promises.respect(gs, club) < RIVAL_FILMS_AT:
			d["cut"] = bad[0]
		else:
			Promises.move(gs, NO_CUT, 0, "Let the TV show go out uncut", club)
	var scenes: Array = (d["scenes"] as Array).duplicate()
	if int(d.get("cut", -1)) >= 0:
		scenes.remove_at(int(d["cut"]))
	if not gs.honour_roll.is_empty() and int(gs.honour_roll[-1]["year"]) == int(gs.season_year) and str(gs.honour_roll[-1]["premier"]) == club:
		scenes.append({"k": "flag", "ids": [], "names": []})
	var ring := []
	var with := {}
	var moved := 0
	var said := 0
	for s in scenes:
		moved += respect_for(s)
		var ids := known(gs, club, s)
		s["known"] = not ids.is_empty()
		for id in ids:
			if not ring.has(id):
				ring.append(id)
				if str(s["k"]) != "group":
					with[id] = str(s["ids"][1] if str(s["ids"][0]) == id else s["ids"][0])
		if str(s["k"]) == "promise":
			said = -1
		elif str(s["k"]) == "kept" and said == 0:
			said = 1
	# A coach who has left the club since takes none of it with him.
	if moved != 0 and (mine or not bool(d["you"])):
		Promises.move(gs, moved, 0, "Players saw on TV how you dealt with the trouble between teammates" if mine else "Players saw on TV how the coach dealt with the trouble between teammates", "" if mine else club)
	d["aired"] = {"y": int(gs.season_year), "club": club, "you": bool(d["you"]), "scenes": scenes, "cut": bool(d.get("asked_cut", false)),
			"respect": moved if mine else 0, "known": ring, "with": with, "word": said, "seen": false}
	if not ring.is_empty() and Raids.group(gs, club).is_empty():
		Raids.seen_on_tv(gs, club, ring, bool(d["you"]))
	var lines := scenes.map(func(s): return line(s, mine))
	_news(gs, club, "%s goes on TV" % show_name(club), " ".join(PackedStringArray(lines.slice(0, 2))) if not lines.is_empty() else QUIET, 83 if mine else 60)


const QUIET := "It was a quiet season, so the show is mostly training and games."


## This off-season's show, or {}.
static func aired(gs) -> Dictionary:
	var a: Dictionary = gs.documentary.get("aired", {})
	return a if int(a.get("y", 0)) == int(gs.season_year) else {}


## The show about your club, until you have read what was in it.
static func unseen(gs) -> Dictionary:
	var a := aired(gs)
	return a if not a.is_empty() and bool(a["you"]) and str(a["club"]) == str(gs.my_club) and not bool(a["seen"]) and gs.offseason_open() else {}


## What `club`'s promises count for with free agents after this off-season's show, on top of `share`.
static func word_share(gs, club: String, share: float) -> float:
	var a := aired(gs)
	if a.is_empty() or str(a["club"]) != club or int(a["word"]) == 0:
		return share
	return minf(share, BROKE_SHARE) if int(a["word"]) < 0 else share * KEPT_SHARE


## The teammate the show had `id` at odds with, by name, or "".
static func over(gs, id: String) -> String:
	var other := str((aired(gs).get("with", {}) as Dictionary).get(id, ""))
	return "" if other == "" else GameDB.player_display_name(gs._player_now(other))


## What the show told everyone about `club`'s unhappy players (Raids.pitch).
static func learned(gs, club: String) -> String:
	var a := aired(gs)
	if str(a.get("club", "")) != club:
		return ""
	return " ".join(PackedStringArray((a["scenes"] as Array).filter(func(s): return bool(s.get("known", false))).map(func(s):
		return "%s showed that %s." % [show_name(club), _unhappy(s)])))


# ---------------------------------------------------------------------------
# In words
# ---------------------------------------------------------------------------

## Scene `s` as anyone would tell it: at your club, or at a rival's.
static func line(s: Dictionary, mine: bool) -> String:
	var names: Array = s["names"]
	var coach := "you" if mine else "their coach"
	match str(s["k"]):
		"fight", "feud":
			var both := "%s and %s" % [names[0], names[1]]
			var said := "%s had to be pulled apart at training." % both if str(s["k"]) == "fight" else "%s had stopped speaking to each other." % both
			match str(s.get("talk", "")):
				"peace":
					return said + " %s sat them down together, and they shook hands." % coach.left(1).to_upper().insert(1, coach.substr(1))
				"shout":
					return said + " %s sat them down together, and they shouted at each other." % coach.left(1).to_upper().insert(1, coach.substr(1))
			return said
		"promise":
			return "%s asked %s why %s promise %s." % [names[0], "you" if mine else "the coach",
					"you broke your" if mine else "the club broke its", str(PROMISED[s["what"]]) % "him"]
		"kept":
			return "%s kept a promise %s." % ["You" if mine else "The coach", str(PROMISED[s["what"]]) % names[0]]
		"group":
			var n: int = (s["ids"] as Array).size() - 1
			return "%s and %d other %s told %s that they were unhappy." % [names[0], n, "player" if n == 1 else "players", coach]
		"debut":
			return "%s played his first AFL game." % names[0]
		"flag":
			return "We won the premiership." if mine else "They won the premiership."
	return ""


## What came of your show, a line each.
static func came_of_it(gs) -> Array:
	var a := aired(gs)
	var out := []
	var r := int(a["respect"])
	if r != 0:
		out.append("Your players saw on TV how you dealt with the trouble between teammates, and they respect you %s for it." % ("more" if r > 0 else "less"))
	for s in a["scenes"]:
		if bool(s.get("known", false)):
			out.append("Other clubs know that %s." % _unhappy(s).replace("their coach", "you"))
	var raid := Raids.theirs(gs)
	if not raid.is_empty() and (a["known"] as Array).has(str(raid["id"])):
		out.append(Raids.on_you_line(gs, gs._find_player(str(raid["id"]))))
	if int(a["word"]) != 0:
		var k := "promise" if int(a["word"]) < 0 else "kept"
		var who := str((a["scenes"] as Array).filter(func(s): return str(s["k"]) == k)[0]["names"][0])
		out.append("Free agents know that you broke your promise to %s, and they're less likely to believe what you promise them this off-season." % who if k == "promise" \
				else "Free agents know that you kept your promise to %s, and they're more likely to believe what you promise them this off-season." % who)
	if bool(a["cut"]):
		out.append("The papers reported that you asked for a scene to be cut.")
	return out
