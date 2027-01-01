class_name ClubRivals
extends RefCounted
## What happens around a rivalry (director, 2026-12-31: "Build it", on a draft he read; the
## numbers are the agent's). Rivalries.gd says how two clubs become rivals, and keeps what they
## have done to each other. This hands it the finals and the moves as they happen, and does
## what follows, the same for a fixed rivalry and one the career made:
##   the news    the day two clubs become rivals, and each star who goes from a club to its rival
##   your board  a win over a rival, or a loss to one, moves it MATCH further. Trading one of your
##               stars to a rival costs you SOLD, and the trade page says so first
##   the screens the week you play them (Hub), and what has happened between you (ClubPage)
## Every pair of clubs by the same rules. Only you have a board with a number, so the board's
## part is yours alone. No rating, match or trade price reads any of it.

## The news kind (NewsFront.story).
const KIND := "rivalry"
## A star is one of his club's best this many, by the rating everyone can see.
const TOP := 3
## A star has to be younger than this for losing him to start a rivalry. Free agency opens to a
## club's best from 28 (GameState.TEST_MARKET_AGE), so about eight stars a year leave that way by
## design, most of them 30 or older: over 80 test seasons, counting them all made two new pairs
## of rivals every season. With this it is about three in five seasons (110 seasons). Between
## rivals a star of any age counts.
const PRIME := 29.0
## What your board's confidence moves by on top of the result, up for a win over a rival and
## down for a loss to one.
const MATCH := 1
## What it costs you to trade a star to a rival.
const SOLD := 6
## The mark a star carries into free agency, {"club", "y"}, until he signs.
const MARK := "star_left"
## The most of what happened between two clubs the club page tells, the newest.
const TOLD := 3


## Is `p` one of the best players at `club` today?
static func is_star(gs, club: String, p: Dictionary) -> bool:
	if gs.season == null or not gs.season.lists.has(club):
		return false
	var ovr := int(Rating.ovr(p, 0))
	var better := 0
	for q in gs.season.lists[club]:
		if str(q["id"]) != str(p["id"]) and int(Rating.ovr(q, 0)) > ovr:
			better += 1
	return better < TOP


## Are these two clubs rivals?
static func rivals(gs, a: String, b: String) -> bool:
	return Rivalries.rivals(gs.rivalry_history, a, b)


# ---------------------------------------------------------------------------
# What happens
# ---------------------------------------------------------------------------
## A round's or a finals week's results are in.
static func played(gs, results: Array) -> void:
	for res in results:
		if res is Dictionary and Rivalries.final_played(gs.rivalry_history, res, int(gs.season_year)):
			_now_rivals(gs, str(res["home"]), str(res["away"]))


## `p` is leaving `club` (GameState.note_left, while he is still on its list).
static func left(gs, club: String, p: Dictionary, how: String, to: String) -> void:
	if not how in ["traded", "free_agent"] or not is_star(gs, club, p):
		return
	if how == "free_agent" and to == "":
		p[MARK] = {"club": club, "y": int(gs.season_year)}
		return
	_moved(gs, club, to, p, "traded" if how == "traded" else "signed", int(gs.season_year))


## `p` has joined `club` (GameState._join): a star out of free agency is known by the mark he left with.
static func joined(gs, club: String, p: Dictionary) -> void:
	if not p.has(MARK):
		return
	var from: Dictionary = p[MARK]
	p.erase(MARK)
	if str(from.get("club", "")) != club:
		_moved(gs, str(from["club"]), club, p, "signed", int(from["y"]))


## A star of `club` is off to `to`.
static func _moved(gs, club: String, to: String, p: Dictionary, k: String, year: int) -> void:
	var already := rivals(gs, club, to)
	if not already and float(p.get("age", 0)) >= PRIME:
		return
	var name := GameDB.player_display_name(p)
	if Rivalries.add(gs.rivalry_history, club, to, {"y": year, "k": k, "id": str(p["id"]), "name": name,
			"role": str(p.get("role", "")), "ovr": int(Rating.ovr(p, 0))}):
		_now_rivals(gs, club, to)
	if already:
		var said := "%s has traded %s to its rival, %s" % [GameDB.club_name(club), name, GameDB.club_name(to)] if k == "traded" \
				else "%s has left %s to play for its rival, %s" % [name, GameDB.club_name(club), GameDB.club_name(to)]
		_news(gs, club, to, said, Rivalries.since_line(gs.rivalry_history, club, to, GameDB.club_name))


## The day two clubs become rivals: the news, and why.
static func _now_rivals(gs, a: String, b: String) -> void:
	var said := PackedStringArray(Rivalries.made_by(gs.rivalry_history, a, b).map(
			func(h): return Rivalries.sentence(h, GameDB.club_name)))
	_news(gs, a, b, "%s and %s are now rivals" % [GameDB.club_name(a), GameDB.club_name(b)], " ".join(said))
	PhoneSocial.rivals(gs, a, b)


static func _news(gs, a: String, b: String, headline: String, standfirst: String) -> void:
	var mine := str(gs.my_club) in [a, b]
	gs.add_news(KIND, ("%s. %s" % [headline, standfirst]).strip_edges(), "",
			{"headline": headline, "standfirst": standfirst, "club": str(gs.my_club) if mine else "", "mine": mine})


# ---------------------------------------------------------------------------
# Your board
# ---------------------------------------------------------------------------
## After your match against `opp`, won or lost by `margin`: what more it means to your board,
## [confidence, a sentence], [0, ""] when they are no rival of yours or nobody won.
static func match_board(gs, opp: String, margin: int) -> Array:
	if margin == 0 or not rivals(gs, str(gs.my_club), opp):
		return [0, ""]
	return [MATCH if margin > 0 else -MATCH, "The board cares even more about this result because %s is our rival." % GameDB.club_name(opp)]


## Your stars among `ids`, when `club` is your rival: the trade your board won't like.
static func sold_to(gs, club: String, ids: Array) -> Array:
	if str(gs.my_club) == "" or not rivals(gs, str(gs.my_club), club):
		return []
	return (gs.my_list as Array).filter(func(p): return ids.has(str(p["id"])) and is_star(gs, str(gs.my_club), p))


## What the trade page says before you trade `ids` to `club`, "" when nobody would mind.
static func warning(gs, club: String, ids: Array) -> String:
	var men := sold_to(gs, club, ids)
	if men.is_empty():
		return ""
	var us := GameDB.club_name(str(gs.my_club))
	var them := GameDB.club_name(club)
	return "%s is %s rival. If you trade %s to %s, %s board will be angry with you." % [
			them, CopyRules.possessive(us), _named(men), them, CopyRules.possessive(us)]


## You have traded `men` (sold_to, asked before they left) to `club`. What to tell you, "" for nothing.
static func sold(gs, club: String, men: Array) -> String:
	if men.is_empty() or (gs.board as Dictionary).is_empty():
		return ""
	gs.board["confidence"] = clampi(int(gs.board_confidence()) - SOLD, 0, 100)
	var said := "The board is angry that you traded %s to our rival, %s." % [_named(men), GameDB.club_name(club)]
	gs.board["why"] = said
	return said


static func _named(men: Array) -> String:
	var names := PackedStringArray(men.map(func(p): return GameDB.player_display_name(p)))
	return names[0] if names.size() == 1 else ", ".join(names.slice(0, -1)) + " and " + names[-1]


# ---------------------------------------------------------------------------
# The screens
# ---------------------------------------------------------------------------
## The week the two clubs play: {"title", "detail"}, {} when they aren't rivals. A fixed rivalry
## goes by its name. The detail is how they became rivals, or the last thing that happened between them.
static func context(gs, a: String, b: String) -> Dictionary:
	if not rivals(gs, a, b):
		return {}
	var name := Rivalries.label(a, b)
	var line := Rivalries.since_line(gs.rivalry_history, a, b, GameDB.club_name)
	var since := _since_then(gs, a, b)
	if line == "" and not since.is_empty():
		line = Rivalries.sentence(since[-1], GameDB.club_name)
	return {"title": name if name != "" else "Rivals", "detail": line}


## What there is to tell of your rivalry with `club`, a sentence each: since when and why, then
## the newest of what has happened since. [] when it is no rival of yours.
static func story(gs, club: String) -> PackedStringArray:
	var us := str(gs.my_club)
	if club == us or not rivals(gs, us, club):
		return PackedStringArray()
	var first := Rivalries.since_line(gs.rivalry_history, us, club, GameDB.club_name)
	if first == "":
		first = "%s and %s are rivals." % [GameDB.club_name(us), GameDB.club_name(club)]
	var out := PackedStringArray([first])
	for h in _since_then(gs, us, club).slice(-TOLD):
		out.append(Rivalries.sentence(h, GameDB.club_name))
	return out


## What has happened between them that isn't already told as how they became rivals.
static func _since_then(gs, a: String, b: String) -> Array:
	var made := Rivalries.made_by(gs.rivalry_history, a, b)
	return Rivalries.hurts(gs.rivalry_history, a, b).filter(func(h): return made.is_empty() or h != made[-1])
