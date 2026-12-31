class_name PassedOn
extends RefCounted
## The kid you passed on (director, 2026-12-31, "Yes"): a player you could have
## drafted, and didn't, becomes a star. The papers bring it up, and the player
## you took instead asks if you would pick him again. The papers tell the other
## side too: a player another club left for you becomes a star at your club.
##
## Pure rules over what really happened: every pick is in the book of draft
## classes (DraftClasses), the honours are the season's own awards. Nobody's
## potential is read, and nothing here touches a rating or a match.
##
## "You could have had him": he went in a National Draft you ran at the club you
## still coach, after one of your picks and within WITHIN of it, and he was not a
## father-son or academy prospect going to his own club. The player named beside
## him is your last pick before he went.

## He went at most this many picks after yours (a round of 18 clubs).
const WITHIN := 18
## Seasons from one story of a side to its next. Ten years into a career there is a star you could have
## had nearly every season, and a story told every season is no story.
const REST := 3
## The honours that make a star, the biggest first, as a sentence tells them.
const HONOURS := {
	"brownlow": "won the Brownlow",
	"norm_smith": "won the Norm Smith",
	"coleman": "won the Coleman",
	"all_australian": "made the All-Australian team",
}
## Who writes each side of it (MediaConference.JOURNALISTS).
const WRITER := {"missed": "muckraker", "found": "bogan"}
## What a player's record is kept under until his card has come (note).
const KEY := "passed_on"


# ---------------------------------------------------------------------------
# The season's end
# ---------------------------------------------------------------------------
## Files the season's stories, at most one of each side, and leaves the player you took instead with
## what his card needs. A star is told once in a career, and a player is said to be taken instead once.
static func season_end(gs) -> void:
	if str(gs.my_club) == "" or gs.season == null:
		return
	var found := stories(gs)
	for side in ["missed", "found"]:
		if not found.has(side) or not Milestones.tell_once(gs, "passed_on|%s" % found[side]["star"]["id"]):
			continue
		var s: Dictionary = found[side]
		gs.milestone_log["told"]["passed_on_man|%s" % s["man"]["id"]] = true
		gs.milestone_log["told"]["passed_on_last|" + side] = int(gs.season_year)
		var w := words(s, side, str(gs.my_club))
		gs.add_news(KEY, "%s. %s" % [w["headline"], w["standfirst"]], "", {"headline": w["headline"],
				"standfirst": w["standfirst"], "by": WRITER[side], "club": str(gs.my_club)})
		if side == "missed":
			for p in gs.my_list:
				if str(p.get("id", "")) == str(s["man"]["id"]):
					p[KEY] = note(s, int(gs.season_year), str(gs.my_club))


## The best story of each side this season has made: {"missed": {...}, "found": {...}}, either left out
## when there is none. Each is {"year" (the draft's), "did" (an HONOURS key), "star", "man"}: the star's
## line in the book of classes and the line of the player taken before him, as DraftClasses.standing
## reads them, with "on" (the club whose list he is on now, "" for none) and "tied".
static func stories(gs) -> Dictionary:
	var out := {}
	var told: Dictionary = gs.milestone_log.get("told", {}) if gs.milestone_log.get("told") is Dictionary else {}
	var players := DraftClasses.everyone(gs)
	var won := DraftClasses.medals(gs.honour_roll)
	var lists := {}
	for code in gs.season.lists:
		for p in gs.season.lists[code]:
			lists[str(p.get("id", ""))] = str(code)
	var honoured := season_stars(gs.season_awards, players)
	for y in gs.draft_classes:
		var cls: Dictionary = gs.draft_classes[y]
		if not (cls.get("men", []) as Array).any(func(m): return honoured.has(str(m["id"]))) or not yours(gs, int(cls["year"])):
			continue
		var rows := DraftClasses.standing(gs, cls, players, won)
		for r in rows:
			r["on"] = str(lists.get(str(r["id"]), ""))
			# A father-son or academy prospect who went to his own club: nobody else could have had him.
			r["tied"] = str((players.get(str(r["id"]), {}) as Dictionary).get("tied_club", "")) == str(r["club"])
		for star in rows:
			var id := str(star["id"])
			if not honoured.has(id) or told.has("passed_on|" + id):
				continue
			var s := {"year": int(cls["year"]), "did": honoured[id], "star": star}
			var side := side_of(star, str(gs.my_club))
			s["man"] = before(star, rows, str(gs.my_club), side)
			if side == "" or int(gs.season_year) - int(told.get("passed_on_last|" + side, 0)) < REST \
					or told.has("passed_on_man|%s" % s["man"].get("id", "")):
				continue
			if not (s["man"] as Dictionary).is_empty() and (not out.has(side) or bigger(s, out[side])):
				out[side] = s
	return out


## Whether the National Draft of `year` was yours to pick in, at the club you coach now.
static func yours(gs, year: int) -> bool:
	# A career on today's lists opens with the real 2026 draft already held.
	if bool(gs.real_after_draft) and year == GameDB.DATA_SEASON:
		return false
	# Nor was one before you took over from another coach (Heirs), who takes over ahead of that season's draft.
	if year < Heirs.since(gs) - 1:
		return false
	var pick := {"drafted_club": str(gs.my_club), "drafted_year": year, "drafted_pick": 1, "drafted_type": "national"}
	return not CoachLedger.your_draft(pick, gs.honour_roll, str(gs.my_club), int(gs.season_year),
			int(gs.my_first_season), str(gs.start_mode)).is_empty()


## This season's new stars, id -> the biggest honour (an HONOURS key). An All-Australian jumper counts
## the first time only.
static func season_stars(awards: Dictionary, players: Dictionary) -> Dictionary:
	var out := {}
	var norm: Dictionary = awards.get("norm_smith", {})
	for t in [["brownlow", Awards.brownlow_medallists(awards)], ["norm_smith", [] if norm.is_empty() else [norm]],
			["coleman", (awards.get("coleman", []) as Array).slice(0, 1)], ["all_australian", awards.get("all_australian", [])]]:
		for r in t[1]:
			var id := str((r as Dictionary).get("id", ""))
			var honours: Variant = (players.get(id, {}) as Dictionary).get("honours", {})
			if out.has(id) or not players.has(id) or (t[0] == "all_australian"
					and honours is Dictionary and int(honours.get("aa", 1)) > 1):
				continue
			out[id] = t[0]
	return out


## Which side of it this star is on for `club`: "missed" when another club drafted him and he plays for
## another club, "found" when `club` drafted him and still has him, else "".
static func side_of(star: Dictionary, club: String) -> String:
	if bool(star.get("tied", false)):
		return ""
	if str(star["club"]) != club:
		return "" if str(star["on"]) == club else "missed"
	return "found" if str(star["on"]) == club else ""


## The player taken instead of `star`, {} when there is none to tell of: `club`'s last pick before him
## when it missed him, the last pick any other club made before him when it found him. A player who is a
## star himself was no mistake.
static func before(star: Dictionary, rows: Array, club: String, side: String) -> Dictionary:
	var best := {}
	for r in rows:
		if (str(r["club"]) == club) != (side == "missed") or bool(r.get("tied", false)):
			continue
		if int(r["pick"]) < int(star["pick"]) and int(r["pick"]) > int(best.get("pick", 0)):
			best = r
	if best.is_empty() or int(star["pick"]) - int(best["pick"]) > WITHIN or star_already(best):
		return {}
	return best


## Whether he has an honour of the kind that makes a star.
static func star_already(r: Dictionary) -> bool:
	return int(r["aa"]) + int(r["brownlow"]) + int(r["norm_smith"]) + int(r["coleman"]) > 0


## Whether story `a` is the one to tell before `b`: the bigger honour, then the closer picks, then the earlier.
static func bigger(a: Dictionary, b: Dictionary) -> bool:
	var rank := func(s: Dictionary) -> Array:
		return [HONOURS.keys().find(s["did"]), int(s["star"]["pick"]) - int(s["man"]["pick"]), int(s["star"]["pick"]), int(s["year"])]
	return rank.call(a) < rank.call(b)


# ---------------------------------------------------------------------------
# The words
# ---------------------------------------------------------------------------
## The papers' story: {"headline", "standfirst"}. `mine` is your club's code.
static func words(s: Dictionary, side: String, mine: String) -> Dictionary:
	var star: Dictionary = s["star"]
	var man: Dictionary = s["man"]
	var gap := int(star["pick"]) - int(man["pick"])
	var f := {"star": star["name"], "star_last": last(star["name"], man["name"]), "man": man["name"], "did": HONOURS[s["did"]],
			"year": s["year"], "pick": man["pick"], "us": paper(mine), "them": paper(str(star["club"] if side == "missed" else man["club"])),
			"later": "with the very next pick" if gap == 1 else "%s picks later" % MatchNotes.count_word(gap),
			"games": games_line(man, last(man["name"], star["name"]))}
	var head := "{us} could have had {star}"
	var said := "{star} {did} this year. {us} took {man} ahead of him with pick {pick} in the {year} draft, " \
			+ "and {them} grabbed {star_last} {later}. {games}"
	if side == "found":
		head = "{them} could have had {star}"
		said = "{us} can thank {them} for {star}. {them} took {man} with pick {pick} in the {year} draft, " \
				+ "and {us} grabbed {star_last} {later}. {star_last} {did} this year. {games}"
	return {"headline": _cap(head.format(f)), "standfirst": "%s: \"%s\"" % [MediaConference.byline(WRITER[side]),
			_sentences(said.format(f))]}


## What the player taken instead has done, in one sentence. `who`: what the story calls him by then.
static func games_line(man: Dictionary, who: String) -> String:
	var n := int(man["games"])
	var count := "one game" if n == 1 else "%s games" % MatchNotes.count_word(n)
	var on := str(man["on"])
	if on == "":
		return "%s never played a game." % who if n == 0 else "%s played %s and is no longer in the AFL." % [who, count]
	if on != str(man["club"]):
		return "%s is now at %s and %s." % [who, paper(on), "is yet to play a game" if n == 0 else "has played " + count]
	return "%s %s." % [who, "is yet to play a game" if n == 0 else "has played " + count]


## His surname, once the story has given his full name; the full name again when `other` shares it.
static func last(name: String, other: String) -> String:
	var own := TradeVerdicts._last(name)
	return name if own == TradeVerdicts._last(other) else own


## A club as the papers say it inside a sentence: "the Bulldogs", "Fremantle".
static func paper(code: String) -> String:
	return str(TradeVerdicts.PAPER_NAMES.get(code, GameDB.club_name(code)))


## `s` with its first letter capitalised.
static func _cap(s: String) -> String:
	return s.substr(0, 1).to_upper() + s.substr(1)


## Every sentence of `s` with its first letter capitalised ("the Bulldogs took ...").
static func _sentences(s: String) -> String:
	return ". ".join(PackedStringArray(Array(s.split(". ")).map(_cap)))


# ---------------------------------------------------------------------------
# His card
# ---------------------------------------------------------------------------
## What the player you took keeps until his card: the star, the honour, the draft and the year it was in the papers.
static func note(s: Dictionary, year: int, club: String) -> Dictionary:
	return {"y": year, "at": club, "draft": int(s["year"]), "did": str(s["did"]), "star": str(s["star"]["name"]),
			"star_last": last(str(s["star"]["name"]), str(s["man"]["name"]))}


## The facts his card reads (StoryDeck.PLAYER_FACTS). `passed_new` holds for the season after the papers
## had it, at the club that drafted him.
static func facts(p: Dictionary, year: int, club: String) -> Dictionary:
	var n: Dictionary = p.get(KEY, {}) if p.get(KEY) is Dictionary else {}
	return {"passed_new": not n.is_empty() and int(n.get("y", 0)) == year - 1 and str(n.get("at", "")) == club,
			"passed_star": str(n.get("star", "")), "passed_star_last": str(n.get("star_last", "")),
			"passed_did": str(HONOURS.get(str(n.get("did", "")), "")), "passed_year": int(n.get("draft", 0))}
