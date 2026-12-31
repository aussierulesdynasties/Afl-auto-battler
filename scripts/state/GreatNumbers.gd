class_name GreatNumbers
extends RefCounted
## A club great's old number, handed to a kid (director, 2026-12-31: "Build it"). When a man
## Almanac.legend_marks calls a legend of his club retires, his number goes on the peg, and in the next
## pre-season it goes to a kid on the list. At your club you choose between up to three; every other club
## gives it to the kid its great would have picked. No number is ever retired (Bible 3.B 112): yours can
## stay on the peg for one year, once, and then it goes.
##
##   who       the great's own choice (a kid he mentored, or one who plays where he played), a high draft
##             pick, and one who grew up barracking for the club; the great's own son comes before that one
##   the kid   rates you for it, for good. For two seasons being left out hurts him half as much again
##   the rest  the other kids you could have given it to feel it for a few weeks
##   told      the news, the great's farewell page, the kid's profile, and his own farewell if he ends up a great
##   he goes   if he changes clubs or is let go the number is back on the peg, and it is given again
##
## Where it is kept: gs.great_numbers, a plain list of {"club", "num", "id" (the great), "games", "role",
## "kids" (those he mentored), "from" (the first season it can be given), "put_off" (the year you left it,
## 0), "kid" ("" on the peg), "year"}; and on the kid p["great_number"] = {"num", "id", "club", "year"}.
## A save from before it has none: the greats who had gone by then keep no number waiting.

## On the kid: whose number he wears, where and since when.
const KEY := "great_number"
## The news kind (NewsFront.story).
const NEWS_KIND := "great_number"
## The oldest a kid may be.
const MAX_AGE := 22
## With this many senior games a kid has made his own number his: he keeps it.
const OWN_GAMES := 50
## What the kid's opinion of you gains, out of 100, for good.
const RATES := 10
## Being left out counts this many times over with him...
const HEAVY := 1.5
## ...for this many seasons.
const HEAVY_YEARS := 2
## The mark the other kids carry (data/relations/modifiers.json).
const PASSED := "number_passed"
## How the kid's reason opens, and what it says of the jumper (jumper()).
const GAVE := "You gave him "


# ---------------------------------------------------------------------------
# On the peg
# ---------------------------------------------------------------------------

## A playing career is over (GameState._career_over). A great's number goes on the peg; a man who wore
## one and never became a great himself just takes it with him, and it is a number like any other.
static func leave(gs, p: Dictionary, how: String) -> void:
	var club := str(p.get("club", ""))
	var num := int(p.get("num", 0))
	if club == "" or num <= 0 or not how in ["retired", "medical"]:
		return
	var great := not Almanac.legend_marks(p, club).is_empty()
	var row := _row(gs, club, num)
	if not row.is_empty() and str(row["kid"]) == str(p.get("id", "")):
		_page(gs, str(row["id"]), "%s wore %s until %s retired." % [name_of(gs, str(p["id"])), jumper(gs, row),
				DraftClasses.surname(name_of(gs, str(p["id"])))])
	if great or str(row.get("kid", "")) == str(p.get("id", "")):
		_drop(gs, club, num)
	if great:
		gs.great_numbers.append({"club": club, "num": num, "id": str(p["id"]),
				"games": int(Almanac.club_totals(p, club)["games"]), "role": str(p.get("role", "")),
				"kids": Bonds.of(gs.bonds, str(p["id"])).keys().filter(func(o):
					return str(Bonds.of(gs.bonds, str(p["id"]))[o]["k"]) == "protege"),
				"from": int(gs.season_year) + 1, "put_off": 0, "kid": "", "year": 0})


## The great's number `id` was given at `club`, 0 for none: he keeps it when he signs again.
static func his(gs, club: String, id: String) -> int:
	for r in gs.great_numbers:
		if str(r["club"]) == club and str(r["kid"]) == id and id != "":
			return int(r["num"])
	return 0


## The numbers at `club` nobody new may be handed: on the peg, or a kid has one.
static func held(gs, club: String) -> Dictionary:
	var out := {}
	for r in gs.great_numbers:
		if str(r["club"]) == club:
			out[int(r["num"])] = true
	return out


## The pre-season opens (GameState.open_preseason): numbers whose kid has gone are back on the peg, every
## rival gives out what it can, and yours wait for you.
static func open(gs) -> void:
	var year := int(gs.season_year)
	var told := {}
	for r in (gs.great_numbers as Array).duplicate():
		var club := str(r["club"])
		if not gs.season.lists.has(club) or not (gs.season.clubs as Array).has(club):
			gs.great_numbers.erase(r)
			continue
		if str(r["kid"]) != "" and _listed(gs, club, str(r["kid"])).is_empty():
			_back_on_the_peg(gs, r, "")
		_clear(gs, r)
		if str(r["kid"]) != "" or int(r["from"]) > year or club == str(gs.my_club):
			continue
		var could := candidates(gs, r)
		if not could.is_empty():
			give(gs, r, str(could[0]["p"]["id"]))
			if told.is_empty() or int(r["games"]) > int(told["games"]):
				told = r
	# The league's biggest name makes the news; the others are on the kids' profiles.
	if not told.is_empty():
		_say(gs, str(told["club"]), _given(gs, told), "%s has retired after %d games for %s." % [
				name_of(gs, str(told["id"])), int(told["games"]), GameDB.club_name(str(told["club"]))], 32)


## The number of yours waiting to be given this pre-season, {} for none.
static func waiting(gs) -> Dictionary:
	if gs.my_club == "" or gs.season == null:
		return {}
	var year := int(gs.season_year)
	for r in gs.great_numbers:
		if str(r["club"]) == str(gs.my_club) and str(r["kid"]) == "" and int(r["from"]) <= year \
				and int(r["put_off"]) != year and not candidates(gs, r).is_empty():
			return r
	return {}


## Whether it can stay on the peg for a year: once, then somebody gets it.
static func can_wait(r: Dictionary) -> bool:
	return int(r.get("put_off", 0)) == 0


## You leave it on the peg this year.
static func put_off(gs, r: Dictionary) -> bool:
	if not can_wait(r) or str(r["kid"]) != "":
		return false
	r["put_off"] = int(gs.season_year)
	_say(gs, str(r["club"]), "Nobody will wear %s this season" % jumper(gs, r),
			"%s will give the jumper to a young player before next season." % GameDB.club_name(str(r["club"])), 40)
	return true


## A pre-season played out without you: each number goes to the kid its great would have picked.
static func hands_off(gs) -> void:
	var r := waiting(gs)
	while not r.is_empty():
		give(gs, r, str(candidates(gs, r)[0]["p"]["id"]))
		r = waiting(gs)


# ---------------------------------------------------------------------------
# Who could wear it
# ---------------------------------------------------------------------------

## Up to three kids, the great's own choice first: [{"p", "why": "mentor" | "position" | "best" | "son" |
## "pick" | "fan"}].
static func candidates(gs, r: Dictionary) -> Array:
	var club := str(r["club"])
	var kids: Array = (gs.season.lists.get(club, []) as Array).filter(func(p):
		return int(float(p.get("age", 99.0))) <= MAX_AGE and int(Career.of(p).get("games", 0)) < OWN_GAMES \
				and wears(p).is_empty())
	kids.sort_custom(_better)
	var out := []
	var son := _first(kids, func(p): return is_son(p, str(r["id"])))
	if not son.is_empty():
		kids.erase(son)
	var his := _first(kids, func(p): return (r["kids"] as Array).has(str(p["id"])))
	var why := "mentor"
	if his.is_empty():
		his = _first(kids, func(p): return str(p.get("role", "")) == str(r["role"]))
		why = "position"
	if his.is_empty() and not kids.is_empty():
		his = kids[0]
		why = "best"
	if not his.is_empty():
		kids.erase(his)
		out.append({"p": his, "why": why})
	var top := {}
	for p in kids:
		if _pick(p) > 0 and (top.is_empty() or _pick(p) < _pick(top)):
			top = p
	if not top.is_empty():
		kids.erase(top)
		out.append({"p": top, "why": "pick"})
	if not son.is_empty():
		out.append({"p": son, "why": "son"})
		return out
	var fan := _first(kids, func(p): return FictionalIdentity.favourite_club(p) == club)
	if not fan.is_empty():
		out.append({"p": fan, "why": "fan"})
	return out


## The jumper in full, so any line with it stands by itself: "Scott Pendlebury's old number 10 jumper".
static func jumper(gs, r: Dictionary) -> String:
	return "%s old number %d jumper" % [CopyRules.possessive(name_of(gs, str(r["id"]))), int(r["num"])]


## What men of each line are called.
const LINE_MEN := {"RUCK": "rucks", "MID": "midfielders", "DEF": "defenders", "FWD": "forwards"}


## Why a kid is one of the three, in a line under his name. Every line names both men: it is read by
## itself (director, 2026-12-31: "Every single sentence must make sense in context").
static func why_line(gs, r: Dictionary, c: Dictionary) -> String:
	var great := name_of(gs, str(r["id"]))
	var kid := GameDB.player_display_name(c["p"])
	var wants := "%s wants %s to have the jumper" % [great, kid]
	match str(c["why"]):
		"mentor":
			return "%s, because %s mentored %s." % [wants, DraftClasses.surname(great), DraftClasses.surname(kid)]
		"position":
			return "%s, because they are both %s." % [wants, str(LINE_MEN.get(str(r["role"]), "footballers"))]
		"best":
			return "%s." % wants
		"son":
			return "%s is %s son." % [kid, CopyRules.possessive(great)]
		"fan":
			return "%s barracked for %s when he was growing up." % [kid, GameDB.club_name(str(r["club"]))]
	return "%s was taken with pick %d in the %d national draft." % [kid, _pick(c["p"]),
			int((c["p"] as Dictionary).get("drafted_year", 0))]


## Whether he is `id`'s son.
static func is_son(p: Dictionary, id: String) -> bool:
	return (p.get("family", []) as Array).any(func(f):
		return f is Dictionary and str(f.get("relation", "")) == "son of" and str(f.get("id", "")) == id)


static func _better(a: Dictionary, b: Dictionary) -> bool:
	var pa := int(a.get("potential", 0))
	var pb := int(b.get("potential", 0))
	return pa > pb if pa != pb else str(a["id"]) < str(b["id"])


static func _first(kids: Array, is_him: Callable) -> Dictionary:
	for p in kids:
		if is_him.call(p):
			return p
	return {}


static func _pick(p: Dictionary) -> int:
	return int(p.get("drafted_pick", 0)) if str(p.get("drafted_type", "")) == "national" else 0


# ---------------------------------------------------------------------------
# Giving it
# ---------------------------------------------------------------------------

## The kid `id` gets the number. False when he is not one of those it can go to.
static func give(gs, r: Dictionary, id: String) -> bool:
	var could := candidates(gs, r)
	var got := could.filter(func(c): return str(c["p"]["id"]) == id)
	if str(r["kid"]) != "" or got.is_empty():
		return false
	var year := int(gs.season_year)
	var club := str(r["club"])
	var p: Dictionary = got[0]["p"]
	p["num"] = int(r["num"])
	p[KEY] = {"num": int(r["num"]), "id": str(r["id"]), "club": club, "year": year}
	r["kid"] = id
	r["year"] = year
	r["put_off"] = 0
	for c in could:
		if str(c["p"]["id"]) != id:
			Opinion.add(gs.relations, Opinion.player_key(str(c["p"]["id"])), PASSED, year, "Pre-season", club,
					1.0, "", 1.0, "You gave %s to %s instead" % [jumper(gs, r), GameDB.player_display_name(p)])
	if club != str(gs.my_club):
		return true
	Opinion.change(gs.relations, Opinion.player_key(id), RATES * Opinion.PER_POINT,
			GAVE + jumper(gs, r), year, "Pre-season")
	var great := name_of(gs, str(r["id"]))
	var line := "%s now wears %s" % [name_of(gs, id), jumper(gs, r)]
	if str(could[0]["p"]["id"]) == id:
		line += ", which is what %s wanted." % DraftClasses.surname(great)
	else:
		line += ". %s wanted %s to have the jumper." % [DraftClasses.surname(great), name_of(gs, str(could[0]["p"]["id"]))]
	_page(gs, str(r["id"]), line)
	_say(gs, club, _given(gs, r), _fans(gs, r, got[0], could[0]), 66)
	return true


## The headline when a kid has it.
static func _given(gs, r: Dictionary) -> String:
	return "%s will wear %s" % [name_of(gs, str(r["kid"])), jumper(gs, r)]


## What the great wanted and what the fans make of it: the news line under the headline.
static func _fans(gs, r: Dictionary, got: Dictionary, his: Dictionary) -> String:
	var fans := "%s fans" % GameDB.club_name(str(r["club"]))
	var wanted := "%s wanted %s to have the jumper" % [name_of(gs, str(r["id"])), name_of(gs, str(his["p"]["id"]))]
	if str(got["p"]["id"]) == str(his["p"]["id"]):
		return "%s, and %s love the choice." % [wanted, fans]
	if str(got["why"]) in ["son", "fan"]:
		return "%s %s love the choice. %s." % [why_line(gs, r, got), fans, wanted]
	return "%s, and %s are arguing about the choice." % [wanted, fans]


## The great's farewell page says who wears his number: `line`, in place of the last one.
static func _page(gs, great: String, line: String) -> void:
	for page in gs.almanac:
		for lg in (page as Dictionary).get("legends", []):
			if str(lg.get("id", "")) == great:
				lg["number"] = line


# ---------------------------------------------------------------------------
# Wearing it, and going
# ---------------------------------------------------------------------------

## The great's number he wears at his club now, {} for none.
static func wears(p: Dictionary) -> Dictionary:
	var g: Dictionary = p[KEY] if p.get(KEY) is Dictionary else {}
	return g if not g.is_empty() and str(g["club"]) == str(p.get("club", "")) and int(g["num"]) == int(p.get("num", 0)) else {}


## How much heavier being left out is with him this season: HEAVY in his first seasons in the number.
static func heavy(p: Dictionary, year: int) -> float:
	var g := wears(p)
	return HEAVY if not g.is_empty() and year < int(g["year"]) + HEAVY_YEARS else 1.0


## The line on his profile, "" for none.
static func profile_line(gs, p: Dictionary) -> String:
	var g := wears(p)
	if g.is_empty():
		return ""
	var name := GameDB.player_display_name(p)
	var line := "%s wears %s." % [name, jumper(gs, g)]
	if heavy(p, int(gs.season_year)) > 1.0:
		line += " Leaving %s out of the team upsets him 50%% more than usual until the end of the %d season." % [
				name, int(g["year"]) + HEAVY_YEARS - 1]
	return line


## He joins `to` from another club (GameState._join, before his number changes).
static func moved(gs, p: Dictionary, to: String) -> void:
	for r in gs.great_numbers:
		if str(r["kid"]) == str(p.get("id", "")) and str(r["club"]) != to:
			_back_on_the_peg(gs, r, to)
	if his(gs, to, str(p.get("id", ""))) == 0:
		p.erase(KEY)


static func _back_on_the_peg(gs, r: Dictionary, to: String) -> void:
	var kid := name_of(gs, str(r["kid"]))
	r["kid"] = ""
	r["from"] = int(gs.season_year) + (1 if to != "" and not _in_time(gs) else 0)
	r["kids"] = []
	var ours := GameDB.club_name(str(r["club"]))
	var wore := "%s wore the jumper" % (kid if kid != "" else "A young player")
	_page(gs, str(r["id"]), "Nobody at %s wears %s now. %s before leaving the club." % [ours, jumper(gs, r), wore])
	if str(r["club"]) == str(gs.my_club):
		var gone := "before moving to %s" % GameDB.club_name(to) if to != "" else "but is no longer on %s list" % CopyRules.possessive(ours)
		_say(gs, str(r["club"]), "%s will choose another player to wear %s" % [ours, jumper(gs, r)],
				"%s %s. Another young player will get the jumper in the pre-season." % [wore, gone], 45)


## Whether this season's pre-season still has its choices to make.
static func _in_time(gs) -> bool:
	return gs.preseason_active() and int(gs.preseason_week()) == 0


## Anyone else in the number takes the next free one: it was not theirs to be handed.
static func _clear(gs, r: Dictionary) -> void:
	var list: Array = gs.season.lists[str(r["club"])]
	for p in list:
		if int(p.get("num", 0)) == int(r["num"]) and str(p["id"]) != str(r["kid"]):
			p["num"] = gs._next_jumper_number(list, str(r["club"]), p)


static func _row(gs, club: String, num: int) -> Dictionary:
	for r in gs.great_numbers:
		if str(r["club"]) == club and int(r["num"]) == num:
			return r
	return {}


static func _drop(gs, club: String, num: int) -> void:
	gs.great_numbers = (gs.great_numbers as Array).filter(func(r): return str(r["club"]) != club or int(r["num"]) != num)


static func _listed(gs, club: String, id: String) -> Dictionary:
	return _first(gs.season.lists.get(club, []), func(p): return str(p["id"]) == id)


## A man's name as the game shows it, still in it or not.
static func name_of(gs, id: String) -> String:
	return str(gs.season_player_name(id))


static func _say(gs, club: String, headline: String, stand: String, weight: int) -> void:
	gs.add_news(NEWS_KIND, "%s. %s" % [headline, stand], "Pre-season" if gs.preseason_active() else "",
			{"headline": headline, "standfirst": stand, "club": club, "weight": weight})
