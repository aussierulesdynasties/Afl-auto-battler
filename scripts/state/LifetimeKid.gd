class_name LifetimeKid
extends RefCounted
## The once-in-a-lifetime kid (Director Bible 5 item 159; director, 2026-12-31:
## "Draft it that way", then "Build it" to the story as drafted). About once in
## 30 seasons a kid comes through who can reach 99, more than a super draft's
## star. The papers talk about him from when he is 15, once a season, and never
## give his name until he has been drafted. Every club reads the same papers.
##
## What nobody is told: until draft night he is on the board at the POT his
## place in the class gave him, so every club's scouts, yours included, read him
## about ten short and he looks like any other early pick. The true number
## (POT) is his only once he has been drafted and named. Nothing a scout, a
## price or a screen reads ever knows more than that, so nothing can leak it.
##
## Every clue is true. At the draft at least FIT kids answer to all of them.
## After that he grows like anyone else, and can come to nothing.
##
## Never in a super draft, never a father-son, academy or overseas kid, and
## never in a year whose class is the real one (a Legacy career waits for the
## first made-up class). Sizes are the agent's, the director's to change.
##
## GameState.lifetime_kid, saved, {} until the first look at it:
##   {"from": the season the wait counts from, "year": his draft,
##    "region": "bush" | "WA" | "SA", "told": [ages the papers have done],
##    "id": his, once his class is made,
##    "men": [{"id", "name", "year", "since", "club", "pick", "asked": bool, "headline", "line"}]}

## His ceiling, his from draft night.
const POT := 99
## The first is drafted this many seasons after the first at the soonest, and
## this many at the latest: season 4 to season 15 of the career.
const SOONEST := 3
const LATEST := 14
## No other for this many seasons after one, then this chance a year.
const APART := 30
const CHANCE := 0.1
## How old he is when the papers start, and at his draft.
const FIRST_AGE := 15
const DRAFT_AGE := 18
## The round after which each year's piece runs: the last for the under-18
## championships (MidseasonDraft.CARNIVAL_AFTER). The 18-year-old's waits for the
## season to close and the Combine.
const AFTER := {15: 18, 16: 16, 17: 10}
## How many kids at his draft fit every clue, him included.
const FIT := 3
## Where he is ranked in his class: an early pick, never the one on top.
const RANKS := [2, 5]
## Once he has made it (TradePrice.made) he asks for this much over the best paid
## man in the league. His price in a trade and his draft's picks': TradePrice.
const TOP_ASK := 1.05
## The papers ask what happened at this age if he is still under this rating.
const ASKED_AT := 25
const FLOP := 85

## The junior clubs each region's kids play for.
const REGIONS := {
	"bush": [["Gippsland Power", "Talent League", "VICC"], ["GWV Rebels", "Talent League", "VICC"],
			["Bendigo Pioneers", "Talent League", "VICC"], ["Murray Bushrangers", "Talent League", "VICM"]],
	"WA": [["Swan Districts", "WAFL", "WA"], ["Claremont", "WAFL", "WA"], ["East Perth", "WAFL", "WA"], ["Subiaco", "WAFL", "WA"]],
	"SA": [["South Adelaide", "SANFL", "SA"], ["North Adelaide", "SANFL", "SA"], ["Woodville-West Torrens", "SANFL", "SA"],
			["Central District", "SANFL", "SA"], ["Glenelg", "SANFL", "SA"], ["West Adelaide", "SANFL", "SA"]],
}
const FROM := {"bush": "country Victoria", "WA": "Western Australia", "SA": "South Australia"}
## Two tests of the Combine, by the names the Combine screen gives them.
const PAIRS := [["sprint", "trial"], ["sprint", "leap"], ["trial", "leap"], ["sprint", "kick"], ["trial", "kick"], ["leap", "kick"]]
## One test by itself.
const SINGLES := [["sprint", "sprint"], ["trial", "trial"], ["leap", "leap"], ["kick", "kick"]]
## A clue is sharp while it says top this many.
const SHARP := 20
## How far down a test's results the papers will go for "the top N".
const TOPS := [5, 10, 15, 20, 25, 30, 40, 50, 60]
const WORDS := ["none", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten"]
const LINES := {"MID": "midfielder", "FWD": "forward", "DEF": "defender", "RUCK": "ruckman"}
const KIND := "lifetime_kid"


# ---------------------------------------------------------------------------
# When he comes
# ---------------------------------------------------------------------------
## Books the next one, if none is booked. `closing`: this season's close is
## where we are, so its own piece can still run.
static func _book(gs, closing := false) -> Dictionary:
	var kid: Dictionary = gs.lifetime_kid
	if kid.has("year"):
		return kid
	var from := int(gs.season_year)
	if gs.season != null and gs.season.is_season_over() and not closing:
		from += 1   # an older save opened in its off-season
	while LegacyRollover.has_class(from):
		from += 1
	kid["from"] = from
	kid["men"] = kid.get("men", [])
	_start(gs, first_year(gs.career_seed, from))
	return kid


static func _start(gs, year: int) -> void:
	var kid: Dictionary = gs.lifetime_kid
	kid["year"] = year
	kid["region"] = REGIONS.keys()[_roll(gs.career_seed, year, "region") % REGIONS.size()]
	kid["told"] = []
	kid["id"] = ""


## The first one's draft year for a career counted from `from`.
static func first_year(career_seed: int, from: int) -> int:
	var years := range(from + SOONEST, from + LATEST + 1).filter(func(y): return not Prospects.super_draft(career_seed, y))
	return int(years[_roll(career_seed, from, "first") % years.size()])


## The next one's after one drafted in `year`.
static func next_year(career_seed: int, year: int) -> int:
	var y := year + APART + 1
	while Prospects.super_draft(career_seed, y) or _roll(career_seed, y, "next") % 1000 >= int(CHANCE * 1000.0):
		y += 1
	return y


static func _roll(career_seed: int, year: int, use: String) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("lifetime|%s|%d|%d" % [use, career_seed, year])
	rng.randi()
	return rng.randi() & 0x7fffffff


## Is `year` the draft the recruiters are on to, from the second piece on?
static func hyped(gs, year: int) -> bool:
	return int(gs.lifetime_kid.get("year", 0)) == year and (gs.lifetime_kid.get("told", []) as Array).has(FIRST_AGE + 1)


# ---------------------------------------------------------------------------
# His class
# ---------------------------------------------------------------------------
## Picks him out of `cls`, the class to be drafted in `year`, as it is made.
## He keeps the rating, the position and the POT his place gave him; only his
## name, and the junior club and birthday of him and a few like him, change, so
## the clues fit him and at least FIT - 1 others.
static func place(gs, cls: Array, year: int) -> void:
	var kid := _book(gs)
	if int(kid["year"]) != year or str(kid["id"]) != "":
		return
	var seed: int = gs.prospect_read_seed(year)
	var free := cls.filter(func(p): return _his_age(p, year) and str(p.get("tied_club", "")) == "" and not p.has("intl") \
			and not p.has("family"))
	# He is tested against everyone in that draft: those passed over in earlier ones too.
	var everyone := cls + _undrafted(gs)
	var ranks := _all_ranks(everyone, seed)
	var likes := []
	for last in [RANKS[1], RANKS[1] * 3]:   # further down only when no early pick will do
		for p in free:
			var at := int(p.get("draft_rank", 0))
			if at < RANKS[0] or at > last:
				continue
			var line := everyone.filter(func(q): return str(q["role"]) == str(p["role"]))
			var own := {}   # the tests that say most of him
			for tests in PAIRS + SINGLES:
				var like := _like(free, p, tests, ranks, line)
				if not like.is_empty() and (own.is_empty() or like["blunt"] < own["blunt"]):
					own = like
			if not own.is_empty():
				likes.append(own)
		if not likes.is_empty():
			break
	if likes.is_empty():
		_start(gs, _after(gs, year))   # no kid the clues could fit: he comes another year
		return
	# A year's class is the same kids in every career, so which of them he is goes by the
	# career: any with a clue in the top SHARP, or else the one with the sharpest.
	likes.sort_custom(func(a, b): return a["blunt"] < b["blunt"])
	var sharp := likes.filter(func(l): return int(l["blunt"][0]) == 0)
	var best: Dictionary = likes[0] if sharp.is_empty() else sharp[_roll(gs.career_seed, year, "who") % sharp.size()]
	var p: Dictionary = best["men"][0]
	kid["id"] = str(p["id"])
	# And his name: he swaps with another of them, or a year would always bring the same one.
	var other: Dictionary = free[_roll(gs.career_seed, year, "name") % free.size()]
	for k in ["generic_name", "name"]:
		var his = p.get(k, "")
		p[k] = other.get(k, "")
		other[k] = his
	var teams: Array = REGIONS[kid["region"]]
	for i in (best["men"] as Array).size():
		var team: Array = teams[(_roll(gs.career_seed, year, "team") + i) % teams.size()]
		var q: Dictionary = best["men"][i]
		q["club"] = str(team[0])
		q["draft_team"] = str(team[0])
		q["draft_league"] = str(team[1])
		q["draft_state"] = str(team[2])
		q["state"] = str(team[2])
		# Born in the first half of the year, so each was as old as the papers said, and
		# shown at DRAFT_AGE on the night (Prospects.age_pool adds its year to the class).
		var dob := str(q["dob"])
		q["dob"] = "%s-%02d-%s" % [dob.left(4), (int(dob.substr(5, 2)) - 1) % 6 + 1, dob.right(2)]
		q["age"] = float(Prospects.days_between(str(q["dob"]), "%d-11-20" % year)) / 365.25 - Prospects.POOL_YEAR


## Does he turn DRAFT_AGE in `year`, as the papers have it?
static func _his_age(p: Dictionary, year: int) -> bool:
	return int(str(p.get("dob", "")).left(4)) == year - DRAFT_AGE


## The first ordinary draft after `year`.
static func _after(gs, year: int) -> int:
	var y := year + 1
	while Prospects.super_draft(gs.career_seed, y):
		y += 1
	return y


## {test: {id: how many others did as well or better}} over everyone in `pool` who
## tested: ties all count, so no more than ten men are ever "the top ten".
static func _all_ranks(pool: Array, seed: int) -> Dictionary:
	var out := {}
	for t in Combine.TESTS:
		var rows := {}
		for p in pool:
			var r := Combine.result(p, str(t[0]), seed)
			if r >= 0.0:
				rows[str(p["id"])] = r
		var all := rows.values()
		var place := {}
		for id in rows:
			place[id] = all.filter(func(o): return o <= rows[id] if bool(t[3]) else o >= rows[id]).size() - 1
		out[str(t[0])] = place
	return out


## The worse of his places in the two tests, or 9999 when he did not sit them.
static func _worse(p: Dictionary, pair: Array, ranks: Dictionary) -> int:
	var id := str(p["id"])
	return maxi(int((ranks[pair[0]] as Dictionary).get(id, 9999)), int((ranks[pair[1]] as Dictionary).get(id, 9999)))


## Him and the FIT - 1 others of his line who did best in these tests: {"men": [him, ...],
## "blunt": [in no top SHARP, how many of `line` did as well, the place the last came]}, the
## less the sharper a clue; {} when too few tested.
static func _like(free: Array, p: Dictionary, pair: Array, ranks: Dictionary, line: Array) -> Dictionary:
	var own := _worse(p, pair, ranks)
	var rest := free.filter(func(q): return q != p and str(q["role"]) == str(p["role"]) and _worse(q, pair, ranks) < 9999)
	if own == 9999 or rest.size() < FIT - 1:
		return {}
	rest.sort_custom(func(a, b):
		var wa := _worse(a, pair, ranks)
		var wb := _worse(b, pair, ranks)
		return wa < wb if wa != wb else str(a["id"]) < str(b["id"]))
	rest = rest.slice(0, FIT - 1)
	var last := maxi(own, _worse(rest[-1], pair, ranks))
	return {"men": [p] + rest, "blunt": [int(last >= SHARP), line.filter(func(q): return _worse(q, pair, ranks) <= last).size(), last]}


# ---------------------------------------------------------------------------
# The papers
# ---------------------------------------------------------------------------
## Runs this year's piece once its round is in, or at the season's close.
## GameState calls it after every round, and as the season closes.
static func check(gs, closing := false) -> void:
	if gs.season == null:
		return
	var kid := _book(gs, closing)
	var age := DRAFT_AGE - (int(kid["year"]) - int(gs.season_year))
	if age < FIRST_AGE or age > DRAFT_AGE or (kid["told"] as Array).has(age):
		return
	if not closing and (not AFTER.has(age) or int(gs.season.round_index) < mini(int(AFTER[age]), gs.season.regular_rounds())):
		return
	var a := piece(gs, age)
	if a.is_empty():
		return
	(kid["told"] as Array).append(age)
	_file(gs, a)


## This year's piece: {"by", "headline", "standfirst"}, {} when there is none.
static func piece(gs, age: int) -> Dictionary:
	var kid: Dictionary = gs.lifetime_kid
	var from: String = FROM[kid["region"]]
	match age:
		15:
			return _said("bogan", "Radio caller says a 15-year-old will be the best player in the AFL",
					"A bloke from %s rang my show this week. He reckons a 15-year-old at his local footy club will end up better than any player in the AFL today. Someone rings me with a story like that every year." % from)
		16:
			return _said("muckraker", "Six AFL recruiters went to watch the same 16-year-old",
					"Six AFL recruiters went to an under-16s game in %s on Saturday. All six went to watch the same 16-year-old. Nobody at the ground would tell me the kid's name." % from,
					"AFL clubs now want first-round picks in the %d National Draft, because the 16-year-old can be drafted in %d." % [int(kid["year"]), int(kid["year"])])
		17:
			return _said("philosopher", "The best player at the under-18 championships is only 17",
					"The best player at the under-18 championships was a 17-year-old from %s. He can't be drafted until next year. His family asked me not to print his name, so I won't." % from)
		18:
			return _combine_piece(gs)
	return {}


## What the Combine says of him, true of him and of at least FIT - 1 others from
## his part of the country: the shortest "top N" that is. It says again how old he
## is and where he is from, because the feed has long dropped the earlier pieces.
static func _combine_piece(gs) -> Dictionary:
	var kid: Dictionary = gs.lifetime_kid
	var pool := _undrafted(gs)
	var him := _find(pool, str(kid["id"]))
	if him.is_empty():
		return {}
	var ranks := _all_ranks(pool, gs.prospect_read_seed())
	var same := pool.filter(func(p): return str(p["role"]) == str(him["role"]))
	var home: Array = REGIONS[kid["region"]].map(func(t): return t[0])
	var best := []   # [blunt, how many did it, top, tests]: the fewest men, in a top SHARP when it can be
	for tests in PAIRS + SINGLES:
		for top in TOPS:
			var fit := same.filter(func(p): return _worse(p, tests, ranks) < top)
			if not fit.has(him) or fit.filter(func(p): return int(p["age"]) == DRAFT_AGE \
					and home.has(str(p.get("draft_team", "")))).size() < FIT:
				continue
			var row := [int(top > SHARP), fit.size(), top, tests]
			if best.is_empty() or row.slice(0, 3) < best.slice(0, 3):
				best = row
			break   # further down the results only more men did it
	return _said("stats", "Recruiters rate one kid in this year's draft above the rest", _tested_words(kid, str(him["role"]), best))


static func _tested_words(kid: Dictionary, role: String, best: Array) -> String:
	var line := str(LINES[role])
	var who := "Recruiters have talked about one kid in this year's draft since he was %d. They won't tell me his name. They did tell me he is an %d-year-old %s from %s" % [
			FIRST_AGE, DRAFT_AGE, line, FROM[kid["region"]]]
	if best.is_empty():
		return who + ", and that his results at the Draft Combine didn't stand out."
	var top := _word(best[2])
	var both: bool = best[3][0] != best[3][1]
	var tests := "%s%s" % ["both " if both else "", _test_name(best[3][0])]
	if both:
		tests += " and " + _test_name(best[3][1])
	return "%s, and that he finished in the top %s of %s at the Draft Combine. %s %s finished in the top %s of %s, so I can't say which of them he is." % [who, top, tests,
			_cap(_word(best[1])), "ruckmen" if role == "RUCK" else line + "s", top, "both tests" if both else "that test"]


## "the 20 m sprint", as the Combine screen has it.
static func _test_name(key: String) -> String:
	var name := str(Combine.test(key)[1])
	return "the " + (name.left(1).to_lower() + name.substr(1))


static func _cap(s: String) -> String:
	return s.left(1).to_upper() + s.substr(1)


## Everyone who can still be drafted.
static func _undrafted(gs) -> Array:
	return gs.draftee_pool.filter(func(p): return not gs.drafted_draftees.has(str(p["id"])))


static func _find(pool: Array, id: String) -> Dictionary:
	for p in pool:
		if str(p["id"]) == id:
			return p
	return {}


static func _said(who: String, headline: String, words: String, more := "") -> Dictionary:
	var by := MediaConference.byline(who)
	return {"by": by, "headline": headline, "standfirst": ("%s: \"%s\" %s" % [by, words, more]).strip_edges()}


static func _file(gs, a: Dictionary) -> void:
	var stop := "" if str(a["headline"]).ends_with("?") else "."
	gs.add_news(KIND, "%s%s %s" % [a["headline"], stop, a["standfirst"]], "", a)
	gs.mark_dirty()


static func _word(n: int) -> String:
	return WORDS[n] if n < WORDS.size() else str(n)


# ---------------------------------------------------------------------------
# Draft night, and after
# ---------------------------------------------------------------------------
## The last pick is in: the papers name him, he is as good as he is, and the
## wait for the next one starts. Called with the drafted players on their lists
## and the draft's picks (Draft.pick_history).
static func draft_night(gs, history: Array) -> void:
	var kid: Dictionary = gs.lifetime_kid
	var id := str(kid.get("id", ""))
	if id == "" or int(kid["year"]) != int(gs.season_year):
		return
	var p: Dictionary = gs._any_player(id)
	if p.is_empty():
		p = _find(gs.draftee_pool, id)
	if p.is_empty():
		return
	p["potential"] = POT
	p["lifetime"] = true
	var since := int(kid["year"]) - (DRAFT_AGE - FIRST_AGE)
	var club := str(gs.drafted_draftees.get(id, ""))
	var name: String = GameDB.player_display_name(p)
	var pick := 0
	var passed := {}
	for e in history:
		if str(e.get("player_id", "")) == id:
			pick = int(e.get("pick", 0))
			break
		passed[str(e.get("club", ""))] = true
	passed.erase(club)
	var line := "Recruiters first talked about %s in %d, when he was %d, but they kept his name secret until the draft." % [name, since, FIRST_AGE]
	if pick == 0:
		line += " No club drafted him."
	else:
		line += " %s drafted him with pick %d." % [GameDB.club_name(club), pick]
	if pick > 0 and passed.size() == 1:
		line += " One other club picked before %s and chose someone else." % GameDB.club_name(club)
	elif pick > 0 and passed.size() > 1:
		line += " %s other clubs picked before %s, and %s chose someone else." % [_cap(_word(passed.size())), GameDB.club_name(club),
				"both" if passed.size() == 2 else "all of them"]
	var headline := "%s is the kid recruiters have talked about since %d" % [name, since]
	_file(gs, {"headline": headline, "standfirst": line, "club": club})
	(kid["men"] as Array).append({"id": id, "name": name, "year": int(kid["year"]), "since": since, "club": club, "pick": pick, "asked": false,
			"headline": headline, "line": line})
	_start(gs, next_year(gs.career_seed, int(kid["year"])))


## Who was named at the draft before season `year`, for the wrap before Round 1; {} for nobody.
static func named(gs, year: int) -> Dictionary:
	for m in gs.lifetime_kid.get("men", []):
		if int(m["year"]) == year - 1:
			return m
	return {}


## The season closes: this year's piece if it has not run, what each of them
## would ask for next, and the question at ASKED_AT.
static func season_end(gs) -> void:
	check(gs, true)
	for m in gs.lifetime_kid.get("men", []):
		var p: Dictionary = gs._any_player(str(m["id"]))
		if not p.is_empty():
			_price(gs, p)
		if not bool(m["asked"]) and int(gs.season_year) - int(m["year"]) >= ASKED_AT - DRAFT_AGE:
			m["asked"] = true
			if p.is_empty() or int(Rating.ovr(p, 0)) < FLOP:
				_file(gs, _what_happened(gs, m, p))


## Once he has made it he asks for more than any man in the league is on.
static func _price(gs, p: Dictionary) -> void:
	p.erase("top_ask")
	if not TradePrice.made(p):
		return
	var top := 0
	for code in gs.season.lists:
		for q in gs.season.lists[code]:
			if q["id"] != p["id"]:
				top = maxi(top, int(q.get("salary", 0)))
	p["top_ask"] = int(ceil(float(top) * TOP_ASK / 5000.0)) * 5000


static func _what_happened(gs, m: Dictionary, p: Dictionary) -> Dictionary:
	var name := str(m["name"])
	var words := "Recruiters told us %s would be better than any player in the AFL. " % name
	if p.is_empty():
		var card = gs.departed_names.get(str(m["id"]), {})
		var age := int(float((card as Dictionary).get("age", 0.0))) if card is Dictionary else 0
		words += "His AFL career ended when he was %d." % age if age > 0 else "His AFL career is over."
	else:
		var games := int((p.get("career", {}) as Dictionary).get("games", 0))
		var played := "%d AFL games" % games if games != 1 else "one AFL game"
		words += "He is %d now, and he %s." % [ASKED_AT, "has played %s, but he hasn't become a star" % played if games > 0 else "hasn't played an AFL game"]
	var a := _said("muckraker", "Why didn't %s become a star?" % name, words)
	a["club"] = str(p.get("club", ""))
	return a
