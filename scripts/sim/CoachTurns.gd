class_name CoachTurns
extends RefCounted
## A rival senior coach changes with what happens to him (director, 2027-01-01, "Yes" to all three ways;
## Director Bible 175: a coach's type is an "initial bias, not permanent rails"). Before, his type settled how
## he answered his players for as long as he coached (Factions.ai_answer), and two in three types never gave
## a group anything.
##
##   losing players  he says no two seasons running, a man he told to go has gone, and the club has not made
##                   the finals in both or won a flag: he says yes to the next group to ask, and goes on saying it
##   getting sacked  his players turned on him in that season or the one before: at his next club he starts
##                   with the Respect and Authority of a coach who gives ground
##   losing games    he has only ever said yes for two seasons, and both missed the finals: he says no
##
## A coach who says no and keeps winning stays as he is. Your own coach has none of this: his type already
## moves with what you do (Archetypes).
##
## It is kept on his own record, so it goes with him from club to club:
##   coach["turns"] = {"said": {year: "yes" | "no"}, "at": the club those were said at,
##       "gone": [[player id, name, year]], "side": "" | "softer" | "yes" | "no",
##       "due": {"k": "heed" | "sacked" | "tough", ...}, "log": [{"k", "y", "club", ...}]}
## "due" is a change the league has not seen yet: the news is his first answer that shows it.

const KEY := "turns"
## How many seasons in a row make up his mind.
const SEASONS := 2
## Changes kept for his story.
const LOG_KEEP := 12


## The senior coach of `club`, {} for yours or a club without one.
static func _boss(gs, club: String) -> Dictionary:
	if club == "" or club == str(gs.my_club):
		return {}
	return gs.coaches.get(str(Coaches.staff(gs.coaches, club).get("SC", "")), {})


## His record here, made when missing. At a new club his answers start again.
static func _of(c: Dictionary, club: String) -> Dictionary:
	if not (c.get(KEY) is Dictionary):
		c[KEY] = {"said": {}, "at": club, "gone": [], "side": "", "due": {}, "log": []}
	var t: Dictionary = c[KEY]
	if str(t["at"]) != club:
		t["at"] = club
		t["said"] = {}
		t["gone"] = []
		if str((t["due"] as Dictionary).get("k", "")) in ["heed", "tough"]:
			t["due"] = {}   # that was about the club he has left
	return t


## The [Respect, Authority] he starts from at a club: his type's, or the same two the other way round for a
## coach who was sacked once his players had turned on him.
static func base(gs, club: String, by_type: Array) -> Array:
	var side := str((_boss(gs, club).get(KEY, {}) as Dictionary).get("side", ""))
	return [maxi(int(by_type[0]), int(by_type[1])), mini(int(by_type[0]), int(by_type[1]))] if side == "softer" else by_type


## How a rival's coach answers a group: by his standing (Factions.ai_answer), unless something has changed him.
static func answer(gs, club: String, f: Dictionary) -> String:
	var c := _boss(gs, club)
	if not (c.get(KEY) is Dictionary):
		return Factions.ai_answer(gs, club, f)
	var t := _of(c, club)
	if str(t["side"]) == "yes" or str((t["due"] as Dictionary).get("k", "")) == "heed":
		return "meet"
	if str(t["side"]) == "no":
		return "split" if str(f["state"]) == "ultimatum" else "refuse"
	return Factions.ai_answer(gs, club, f)


## He has answered a group. Returns the league news when it is the first sign that he has changed, "" otherwise.
static func answered(gs, club: String, f: Dictionary, how: String, leader: Dictionary) -> String:
	var c := _boss(gs, club)
	if c.is_empty():
		return ""
	var t := _of(c, club)
	var y := str(int(gs.season_year))
	var said := "yes" if how == "meet" else "no"
	if said == "no" or not t["said"].has(y):
		t["said"][y] = said
	if how == "split" and not leader.is_empty():
		(t["gone"] as Array).append([str(leader["id"]), GameDB.player_display_name(leader), int(y)])
	var due: Dictionary = t["due"]
	if due.is_empty() or (said == "yes") == (str(due["k"]) == "tough"):
		if not due.is_empty() and str(due["k"]) == "sacked":
			t["due"] = {}   # his first answer at the new club is the old one: nothing to tell
		return ""
	t["due"] = {}
	if str(due["k"]) == "heed":
		t["side"] = "yes"
		t["said"] = {y: "yes"}
		t["gone"] = []
	due["y"] = int(y)
	due["club"] = club
	due["who"] = str(f["k"])
	var log: Array = t["log"]
	log.append(due)
	while log.size() > LOG_KEEP:
		log.pop_front()
	return line(c, due)


## The season is over, and the sackings are done. Runs before the clubs' standings settle (Promises.season_end),
## so a coach arrives at his next club already changed.
static func season_end(gs) -> void:
	var year := int(gs.season_year)
	for cid in gs.coaches:
		var c: Dictionary = gs.coaches[cid]
		if not (c.get(KEY) is Dictionary):
			continue
		var t: Dictionary = c[KEY]
		for y in (t["said"] as Dictionary).keys():
			if int(y) <= year - SEASONS:
				t["said"].erase(y)
		t["gone"] = (t["gone"] as Array).filter(func(m): return int(m[2]) > year - SEASONS)
		var club := str(t["at"])
		if int((c.get("sacked_by", {}) as Dictionary).get(club, 0)) == year and not (t["gone"] as Array).is_empty():
			t["side"] = "softer"
			t["due"] = {"k": "sacked", "from": club, "when": year}
			continue
		if not is_same(_boss(gs, club), c) or str(t["side"]) == "no":
			continue
		var missed := 0
		for i in SEASONS:
			missed += 1 if _said(t, year - i) == "yes" and _finals(gs, club, year - i) == 0 else 0
		if missed == SEASONS:
			t["side"] = "no"
			t["due"] = {"k": "tough", "years": [year - 1, year]}


## The lists for the new season are in: a coach who said no two seasons running has lost the men he told to go.
static func season_start(gs) -> void:
	var last := int(gs.season_year) - 1
	for code in gs.season.lists:
		var c := _boss(gs, str(code))
		if c.is_empty() or not (c.get(KEY) is Dictionary):
			continue
		var t := _of(c, str(code))
		if str((t["due"] as Dictionary).get("k", "")) == "heed":
			continue
		var winning := 0
		var no := 0
		for i in SEASONS:
			no += 1 if _said(t, last - i) == "no" else 0
			winning += 1 if _finals(gs, str(code), last - i) == 1 else 0
			winning += SEASONS if _flag(gs, str(code), last - i) else 0
		if no < SEASONS or winning >= SEASONS:
			continue
		var left := []
		for m in t["gone"]:
			var p: Dictionary = gs._find_player(str(m[0]))
			if not p.is_empty() and not (gs.season.lists[code] as Array).any(func(q): return str(q["id"]) == str(m[0])) \
					and not left.has(str(m[1])):
				left.append(str(m[1]))
		if not left.is_empty():
			t["due"] = {"k": "heed", "years": [last - 1, last], "left": left}


static func _said(t: Dictionary, year: int) -> String:
	return str((t["said"] as Dictionary).get(str(year), ""))


## `club` won the premiership in `year`.
static func _flag(gs, club: String, year: int) -> bool:
	return gs.honour_roll.any(func(e): return e is Dictionary and int(e.get("year", 0)) == year and str(e.get("premier", "")) == club)


## 1 when `club` made the finals in `year`, 0 when it did not, -1 when the save can't say.
static func _finals(gs, club: String, year: int) -> int:
	for e in gs.honour_roll:
		if e is Dictionary and int(e.get("year", 0)) == year and e.has("finalists"):
			return 1 if (e["finalists"] as Array).has(club) else 0
	return -1


# ---------------------------------------------------------------------------
# In words
# ---------------------------------------------------------------------------
## The news of a change.
static func line(c: Dictionary, due: Dictionary) -> String:
	var name := GameDB.player_display_name(c)
	var last := surname(name)
	var club := ClubEras.said(str(due["club"]))
	var k := str(due["who"])
	var group := "%s who wanted %s" % [Factions.rival_word(k), str(Factions.kind_cfg(k).get("wanted", "a fair go")).format({"coach": last})]
	var said := ""
	match str(due["k"]):
		"heed":
			said = "%s said no to %s unhappy players in %d and %d, and %s, left the club. This season %s said yes to %s." % [
					name, CopyRules.possessive(club), int(due["years"][0]), int(due["years"][1]), of_them(due["left"]), last, group]
		"sacked":
			var old := ClubEras.said(str(due["from"]))
			said = "%s sacked %s in %d after %s players turned on %s. This season, %s %s, %s said yes to %s." % [
					old, name, int(due["when"]), CopyRules.possessive(old), Coaches.pronouns(c)["him"], "back at" if str(due["from"]) == str(due["club"]) else "at", club, last, group]
		"tough":
			said = "%s said yes to every group of %s players that asked for something in %d and %d, and %s missed the finals both years. This season %s said no to %s." % [
					name, club.trim_prefix("the "), int(due["years"][0]), int(due["years"][1]), club, last, group]
	return said.left(1).to_upper() + said.substr(1)


## "one of them, Sam Jones" or "two of them, Sam Jones and Ned Kerr".
static func of_them(names: Array) -> String:
	return "%s of them, %s" % [DraftClasses.count_word(names.size()), DraftClasses._and(names)]


## The changes he made at `club` from `from` to `to` (0: still there), oldest first, for his story (RivalTale).
static func at_club(c: Dictionary, club: String, from: int, to: int) -> Array:
	return ((c.get(KEY, {}) as Dictionary).get("log", []) as Array).filter(func(e): return str(e["club"]) == club and int(e["y"]) >= from and (to == 0 or int(e["y"]) <= to))


## "Kevin Talbot" as "Talbot".
static func surname(name: String) -> String:
	return name.substr(name.find(" ") + 1) if name.contains(" ") else name
