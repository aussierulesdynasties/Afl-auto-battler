class_name Sons
extends RefCounted
## Sons who remember how you treated their dads (director, 2026-12-31: "Build it, sons sooner",
## on the draft put to him that day). A draftee whose dad you coached starts with an opinion of you
## already made up, from what the game kept about his dad and nothing else:
##
##   parting()   what his dad thought of his coach the day he left, kept with why he left
##               (Departures, "view")
##   start       50, moved half as far as his dad's opinion was from 50 (HALF_MAX at most), and HOW
##               for the way he left. It is the lasting part of his opinion of you, with its reasons
##               (Opinion), so it goes with him to every club and only what you do moves it
##   nominate()  a bitter son (BITTER or under) won't nominate a club you coach: he goes into the open
##               draft and any club may take him with a pick, yours too. He is asked again on draft
##               night, so a son who wouldn't have you nominates once you have gone
##   the cards   one when he is on your list (data/stories/sons.json), grateful or bitter
##   won_over()  a bitter son who comes to trust you makes the news, once
##
## Every club by the same rule: a son judges the coach his dad had. A rival's coach has no lasting
## opinion on record, so what a son of theirs thinks of him is a live mark (MARK).
##
## The son carries p["son"] = {"dad": his id, "start": 0..100, "won": the year he came round}.
## No quote and nothing private is made up for his dad, who is nearly always a real player.

## The farthest his dad's opinion moves him from 50, and what the way his dad left adds.
const HALF_MAX := 15
const HOW := {"delisted": -5, "traded": -5, "retired": 5, "medical": 5}
## At this or under he is bitter (Opinion's "wary"), at this or over grateful ("trusts").
const BITTER := 40
const GRATEFUL := 60
## He has his card from here: a son is rare, so one with any real lean either way gets it.
const CARD_LOW := 45
const CARD_HIGH := 55
## A rival son's mark on his coach fades this much a round: about three seasons for the biggest.
const MARK := "dad"
const MARK_FADE := 0.25
## The most marks of a dad's kept, the ones that moved him most.
const MARKS := 3
## The smallest one worth saying (trust).
const MARK_LEAST := 4
## The flag that says he has had his card.
const MET := "met_son"


# ---------------------------------------------------------------------------
# His dad: what is kept
# ---------------------------------------------------------------------------
## What `p` thinks of the coach of `code` as he leaves: {"o": opinion out of 100}, and for a man of
## yours what you did ("marks" [[trust, what, year, when]]) and the flags he won with you. {} when he
## thinks nothing either way of a rival's coach.
static func parting(gs, code: String, p: Dictionary) -> Dictionary:
	var id := str(p.get("id", ""))
	var key := Opinion.player_key(id)
	if code == "" or id == "":
		return {}
	if code != str(gs.my_club):
		var o := Opinion.coach_opinion(gs.relations, key, false)
		return {} if o == 50 else {"o": o}
	var out := {"o": Opinion.coach_opinion(gs.relations, key, true), "you": true}
	var marks := marks_of(gs.relations, id)
	if not marks.is_empty():
		out["marks"] = marks
	var flags := []
	for e in gs.honour_roll:
		if e is Dictionary and str(e.get("my_club", "")) == code and str(e.get("premier", "")) == code \
				and (e.get("premier_side", []) as Array).has(id):
			flags.append(int(e.get("year", 0)))
	if not flags.is_empty():
		out["flags"] = flags
	if Captaincy.role_of(gs.captaincy.get(code, {}), id) == "captain":
		out["captain"] = true
	return out


## What you did to him that he still carries, the biggest first: [[trust, what, year, when]]. The
## lasting reasons, and a live mark Farewell would still say (left out of a final, or of the side).
static func marks_of(rel: Dictionary, id: String) -> Array:
	var out := []
	var key := Opinion.player_key(id)
	for r in Opinion.reasons(rel, key):
		var why := str(r.get("why", "")).strip_edges().trim_suffix(".")
		var d := int(r.get("d", 0))
		if absi(d) >= MARK_LEAST and retell(why, "x") != "":
			out.append([d, why, int(r.get("y", 0)), str(r.get("w", ""))])
	for m in Opinion.mods(rel, key):
		var said := str(Farewell.LIVE.get(str(m.get("k", "")), ""))
		var d := roundi(float(m.get("v", 0.0)) * Opinion.PER_POINT)
		if said != "" and d <= -MARK_LEAST:
			out.append([d, said, int(m.get("y", 0)), str(m.get("w", ""))])
	out.sort_custom(func(a, b):
		if absi(int(a[0])) != absi(int(b[0])):
			return absi(int(a[0])) > absi(int(b[0]))
		return int(a[2]) > int(b[2]))
	return out.slice(0, MARKS)


## His dad's id: the made-up tie on him (FamilyTies), or for a real son his real dad, found among the
## men who have finished in this career by name and birth date. "" for neither.
static func dad_of(gs, p: Dictionary) -> String:
	for f in p.get("family", []):
		if str(f.get("relation", "")) == "son of":
			return str(f.get("id", ""))
	var past := "" if bool(p.get("generated", false)) else PastFathers.father_of(p)
	if past == "":
		return ""
	var man := PastFathers.card(past)
	var want := PastFathers.key(str(man.get("first", "")), str(man.get("last", "")), PastFathers.dob(past))
	for id in gs.departed_names:
		var c: Variant = gs.departed_names[id]
		if c is Dictionary and PastFathers.key(str(c.get("first", "")), str(c.get("last", "")), str(c.get("dob", ""))) == want:
			return str(id)
	return ""


## The last time his dad left a club under `coach` (Departures.YOU or a cid): {"how", "year", "to",
## "club", "view"}. For you, a dad from before this was kept is read from the opinion of you still on
## record, with how he left "" when that is not known. {} when that coach never had him.
static func dad_left(gs, dad: String, coach: String) -> Dictionary:
	var rows := Departures.all(gs.career_facts, dad)
	rows.reverse()
	for r in rows:
		var view: Dictionary = r["view"]
		var his := str(r["coach"]) == coach
		if not his and not (coach == Departures.YOU and view.has("you")):
			continue
		var how := str(r["how"]) if his else ""   # the club settled that list, not you
		if how == "traded" and str(r["asked"]) != "":
			how = "asked"
		if view.is_empty() and coach == Departures.YOU:
			view = _old_view(gs, dad)
		return {"how": how, "year": int(r["y"]), "to": str(r["to"]), "club": str(r["club"]), "view": view}
	if coach == Departures.YOU and Heirs.since(gs) == 0 and (gs.relations.get(Opinion.player_key(dad), {}) as Dictionary).has("t"):
		return {"how": "", "year": 0, "to": "", "club": "", "view": _old_view(gs, dad)}
	return {}


## A coach who took over from another (Heirs) has no such record: that opinion was made by the man before him.
static func _old_view(gs, dad: String) -> Dictionary:
	if Heirs.since(gs) > 0:
		return {"o": 50, "you": true}
	var out := {"o": Opinion.opinion(Opinion.base(gs.relations, Opinion.player_key(dad))), "you": true}
	var marks := marks_of(gs.relations, dad)
	if not marks.is_empty():
		out["marks"] = marks
	return out


# ---------------------------------------------------------------------------
# What the son makes of it
# ---------------------------------------------------------------------------
## Where he starts out of 100 with a coach who had his dad.
static func start_from(left: Dictionary) -> int:
	if left.is_empty():
		return 50
	return 50 + _from_dad(left) + int(HOW.get(str(left["how"]), 0))


## The part that is his dad's opinion: half of how far it was from 50.
static func _from_dad(left: Dictionary) -> int:
	return clampi(roundi((float((left["view"] as Dictionary).get("o", 50)) - 50.0) / 2.0), -HALF_MAX, HALF_MAX)


## A draft class arrives: every son of a man you coached has his mind made up about you, and every
## son nominates his dad's club or won't. Safe to run again (an older save's class, on draft night).
static func class_in(gs, cls: Array) -> void:
	for p in cls:
		if not (p.get("son") is Dictionary):
			_make_up_his_mind(gs, p)
	nominate(gs, cls)


static func _make_up_his_mind(gs, p: Dictionary) -> void:
	var dad := dad_of(gs, p)
	if dad == "":
		return
	var left := dad_left(gs, dad, Departures.YOU)
	if left.is_empty():
		return
	var start := start_from(left)
	p["son"] = {"dad": dad, "start": start}
	var key := Opinion.player_key(str(p["id"]))
	if start == 50 or gs.relations.has(key):
		return
	var name := GameDB.player_display_name_by_id(dad, "his dad")
	var log := []
	for part in [[_from_dad(left), _why_dad(left, name)], [int(HOW.get(str(left["how"]), 0)), _why_left(left, name)]]:
		if int(part[0]) != 0:
			log.append({"y": int(p.get("draft_year", gs.season_year)), "w": "Before the draft",
					"d": int(part[0]) * Opinion.PER_POINT, "o": int(part[0]), "why": str(part[1])})
	gs.relations[key] = {"t": (start - 50) * Opinion.PER_POINT, "log": log}


## The profile's two reasons.
static func _why_dad(left: Dictionary, name: String) -> String:
	var o := int((left["view"] as Dictionary).get("o", 50))
	return "His dad, %s, %s" % [name, "trusted you" if o >= GRATEFUL else ("liked having you as his coach" if o > 50
			else ("didn't trust you" if o <= BITTER else "had doubts about you as a coach"))]


static func _why_left(left: Dictionary, name: String) -> String:
	match str(left["how"]):
		"delisted":
			return "You delisted his dad, %s, in %d" % [name, left["year"]]
		"traded":
			return "You traded his dad, %s, in %d" % [name, left["year"]]
	return "You were still coaching his dad, %s, when his dad's career ended" % name


# ---------------------------------------------------------------------------
# Nominating
# ---------------------------------------------------------------------------
## Who coaches `code` as the draft sees it: you, wherever you are going next, or its coach's cid.
static func coach_at(gs, code: String) -> String:
	var to := str((ClubArcs._st(gs)["move"] as Dictionary).get("to", "")) if ClubArcs.on(gs) else ""
	if to == "":
		to = str(gs.state_job.get("joins", ""))
	if code == (to if to != "" else str(gs.my_club)) and code != "":
		return Departures.YOU
	return str(Coaches.staff(gs.coaches, code).get("SC", ""))


## Every father-son prospect in `pool` nominates his dad's club, or won't while the coach there is one
## he is bitter about: then no club holds a tie to him, and p["no_nomination"] keeps the club.
static func nominate(gs, pool: Array) -> void:
	for p in pool:
		if str(p.get("tied_type", "")) != "FS":
			continue
		var kept := str(p.get("no_nomination", ""))
		var club := kept if kept != "" else str(p.get("tied_club", ""))
		if club == "":
			continue
		if _bitter_about(gs, p, coach_at(gs, club)):
			p["no_nomination"] = club
			p["tied_club"] = ""
		elif kept != "":
			p["tied_club"] = club
			p.erase("no_nomination")


static func _bitter_about(gs, p: Dictionary, coach: String) -> bool:
	if coach == "":
		return false
	if coach == Departures.YOU:
		return p.get("son") is Dictionary and int((p["son"] as Dictionary)["start"]) <= BITTER
	return start_from(dad_left(gs, dad_of(gs, p), coach)) <= BITTER


## Draft night: the sons still to be drafted this year are asked again, and the ones who won't
## nominate their dad's club are news.
static func draft_night(gs, pool: Array) -> void:
	class_in(gs, pool)
	for p in pool:
		var club := str(p.get("no_nomination", ""))
		if club != "" and int(p.get("draft_year", 0)) == int(gs.season_year):
			gs.add_news("draft", no_nomination_line(gs, p))


## The news on draft night, "" when he will: who he is, why he won't come, and what it means.
static func no_nomination_line(gs, p: Dictionary) -> String:
	var club := str(p.get("no_nomination", ""))
	if club == "":
		return ""
	var name := GameDB.player_display_name(p)
	var first := name.get_slice(" ", 0)
	var dad := GameDB.player_display_name_by_id(dad_of(gs, p), "a former player")
	if coach_at(gs, club) == Departures.YOU:
		return "%s won't join us under the father-son rule, because of how you treated his dad, %s. Any club can draft %s." % [
				name, dad, first]
	return "%s won't join %s under the father-son rule, because of how their coach treated %s dad, %s. Any club can draft %s." % [
			name, GameDB.club_name(club), CopyRules.possessive(first), dad, first]


## The draft is done: a son who joined a rival whose coach had his dad carries that as a live mark.
static func drafted(gs, code: String, p: Dictionary) -> void:
	if code == str(gs.my_club) or dad_of(gs, p) == "":
		return
	var left := dad_left(gs, dad_of(gs, p), coach_at(gs, code))
	var gap := start_from(left) - 50
	if gap != 0:
		Opinion.add_raw(gs.relations, Opinion.player_key(str(p["id"])), MARK, float(gap), MARK_FADE, "family",
				"The coach treated his dad %s" % ("well" if gap > 0 else "badly"), int(gs.season_year), "National Draft", code)


# ---------------------------------------------------------------------------
# Telling it
# ---------------------------------------------------------------------------
## What you did to his dad, as a son's card says it, by the reason on the record. The record's own words
## are for the man himself, on his own page; here they are read years later about someone else.
## {dad} is his dad's name. A reason that is not here is read back as it was kept (retell).
const SAID := {
	"You told him to be there for the birth": "you told {dad} to miss a game and be there when his child was born",
	"You asked him to play while his dad was in hospital": "you asked {dad} to play while his own dad was in hospital",
	"You dropped him after the papers pushed": "you dropped {dad} after the papers said you had to",
	"You ruled him out of a final against his word": "you ruled {dad} out of a final when he said he was fit",
	"You gave him his chance to play in the Grand Final": "you gave {dad} the chance to play in the Grand Final",
	"You didn't risk him in the Grand Final": "you left {dad} out of the Grand Final because he was carrying an injury",
	"You gave him the final he'd missed": "you picked {dad} for a final, after leaving him out of one before",
	"You told him you got the captaincy wrong": "you told {dad} you had been wrong about the captaincy",
	"You told him you'd make the same call on the captaincy again": "you told {dad} you had been right about the captaincy",
	"You sent him back to the twos": "you sent {dad} back to play in the twos",
	"You held him when he asked to go": "you wouldn't trade {dad} when he asked to leave",
	"You took the armband off him": "you took the captaincy off {dad}",
	"You took the armband you'd promised him": "you promised {dad} he would stay captain, then took the captaincy off him",
	"You passed him over for the captaincy": "you made someone else captain ahead of {dad}",
	"You called him out in the press": "you criticised {dad} in the media",
	"You backed him in the press after calling him out": "you backed {dad} in the media after criticising him",
	"You broke your word on his run of games": "you promised {dad} a run of games, then left him out",
	"You promised him a game and left him out": "you promised {dad} a game, then left him out",
	"You promised him games in his new position and left him out": "you promised {dad} games in his new position, then left him out",
	"You told him he was still valued, and it wasn't true": "you told {dad} you still wanted him in the side, then hardly played him",
}


## A reason on his dad's record with his name in it: "You left him out of a final" and "Col" make
## "you left Col out of a final". "" for one that never says him.
static func retell(why: String, who: String) -> String:
	if SAID.has(why):
		return str(SAID[why]).replace("{dad}", who)
	if not why.begins_with("You "):
		return ""
	var re := RegEx.create_from_string("\\b(him|his)\\b")
	var m := re.search(why)
	if m == null:
		return ""
	return "you " + why.substr(4, m.get_start() - 4) + (who if m.get_string() == "him" else CopyRules.possessive(who)) \
			+ why.substr(m.get_end()).replace(" and it didn't come", ", but it never happened")


## That reason dated, as a sentence with no full stop: "You left Col out of the 2031 Grand Final",
## "In 2030, you took the captaincy off Col".
static func _dated(mark: Array, who: String) -> String:
	var said := retell(str(mark[1]), who)
	var when := str(mark[3])
	if when.ends_with("Final"):
		for one in ["a final", "the final", "the Grand Final"]:
			if said.ends_with(" " + one):
				return "Y" + said.trim_suffix(one).substr(1) + "the %d %s" % [int(mark[2]), when]
	return "In %d, %s" % [int(mark[2]), said]


## What his card and the profile call his dad once he has been named: his first name, or "his dad" when
## they share it.
static func _short(p: Dictionary, dad: String) -> String:
	var first := dad.get_slice(" ", 0)
	return first if first != GameDB.player_display_name(p).get_slice(" ", 0) else "his dad"


static func _dad_name(p: Dictionary) -> String:
	return GameDB.player_display_name_by_id(str((p["son"] as Dictionary)["dad"]), "a former player")


## What you did for his dad, or to him, in one or two whole sentences. His dad has been named by the
## sentence before (facts, line).
static func did(gs, p: Dictionary) -> String:
	var left := dad_left(gs, str((p["son"] as Dictionary)["dad"]), Departures.YOU)
	if left.is_empty():
		return ""
	var who := _short(p, _dad_name(p))
	var head := who.substr(0, 1).to_upper() + who.substr(1)
	var view: Dictionary = left["view"]
	var marks: Array = view.get("marks", [])
	var how := str(left["how"])
	var year := int(left["year"])
	if int((p["son"] as Dictionary)["start"]) < 50:
		var bad := marks.filter(func(m): return int(m[0]) < 0)
		var let_go := "delisted %s" if how == "delisted" else ("traded %s" + (" to %s" % GameDB.club_name(str(left["to"]))
				if str(left["to"]) != "" else "") if how == "traded" else "")
		if bad.is_empty():
			if let_go == "":
				return "%s %s." % [head, "didn't trust you" if int(view.get("o", 50)) <= BITTER else "had doubts about you as a coach"]
			return "You %s in %d." % [let_go % who, year]
		var said := _dated(bad[0], who)
		if let_go == "":
			return said + "."
		return "%s, and you %s %s." % [said, let_go % "him", "later that year" if int(bad[0][2]) == year else "in %d" % year]
	var still := ""
	if how in ["retired", "medical"]:
		still = " You were still coaching %s when he %s in %d." % [who, "retired" if how == "retired" else "was forced to stop playing", year]
	var flags: Array = view.get("flags", [])
	if not flags.is_empty():
		var won := "the premiership side you coached in %d" % flags[0]
		if flags.size() == 2:
			won = "the premiership sides you coached in %d and %d" % flags
		elif flags.size() > 2:
			won = "%s premiership sides that you coached" % MatchNotes.count_word(flags.size())
		return "%s played in %s.%s" % [head, won, still]
	var good := marks.filter(func(m): return int(m[0]) > 0)
	if not good.is_empty():
		return _dated(good[0], who) + "." + still
	if int(view.get("o", 50)) > 50:
		return "%s %s.%s" % [head, "trusted you" if int(view["o"]) >= GRATEFUL else "liked having you as his coach", still]
	return still.strip_edges()


## His side of it for the player sheet and the draft: who his dad is to you, what you did, what the son
## thinks of you now and, for a bitter one, that he won't join his dad's club. "" for a son with nothing on you.
static func line(gs, p: Dictionary) -> String:
	if not (p.get("son") is Dictionary) or int((p["son"] as Dictionary)["start"]) == 50:
		return ""
	var first := GameDB.player_display_name(p).get_slice(" ", 0)
	var out := "You used to coach %s dad, %s. %s %s opinion of you is %d out of 100." % [CopyRules.possessive(first), _dad_name(p),
			did(gs, p), CopyRules.possessive(first), Opinion.opinion(Opinion.base(gs.relations, Opinion.player_key(str(p["id"]))))]
	var club := str(p.get("no_nomination", ""))
	if club == "":
		return out
	return "%s %s won't join %s under the father-son rule, but any club can draft him." % [out, first,
			"us" if coach_at(gs, club) == Departures.YOU else GameDB.club_name(club)]


## The name index for a card about him (NameInk), his dad's name held as plain words: they share a
## surname, and a tap on his dad's must not open the son. `names` itself for anyone else.
static func hold_dad(gs, id: String, names: Dictionary) -> Dictionary:
	var p: Dictionary = gs.list_player(id) if id != "" else {}
	if not (p.get("son") is Dictionary):
		return names
	var dad := GameDB.player_display_name_by_id(str((p["son"] as Dictionary)["dad"]))
	if dad == "" or names.has(dad):
		return names
	var out := names.duplicate()
	out[dad] = ""
	return out


## The cards' facts for one player (StoryDeck.PLAYER_FACTS).
static func facts(gs, p: Dictionary) -> Dictionary:
	var out := {"son_side": "", "son_did": "", "son_came": ""}
	if not (p.get("son") is Dictionary):
		return out
	var s: Dictionary = p["son"]
	var start := int(s["start"])
	out["son_side"] = "bitter" if start <= CARD_LOW else ("grateful" if start >= CARD_HIGH else "")
	out["son_did"] = did(gs, p) if out["son_side"] != "" else ""
	var fresh := int(p.get("drafted_year", 0)) >= int(gs.season_year) - 1 and str(p.get("drafted_club", "")) == str(gs.my_club)
	var name := GameDB.player_display_name(p)
	out["son_came"] = "You've just drafted %s. You used to coach his dad, %s." % [name, _dad_name(p)] if fresh \
			else "You used to coach %s dad, %s." % [CopyRules.possessive(name), _dad_name(p)]
	return out


## Each week: a bitter son on your list who has come to trust you makes the news, once.
static func week(gs) -> void:
	for p in gs.my_list:
		if p.get("son") is Dictionary and int((p["son"] as Dictionary)["start"]) <= BITTER \
				and not (p["son"] as Dictionary).has("won") \
				and Opinion.coach_opinion(gs.relations, Opinion.player_key(str(p["id"])), true) >= GRATEFUL:
			(p["son"] as Dictionary)["won"] = int(gs.season_year)
			gs.add_news("club", "%s now trusts you. When he was drafted, he was angry about how you treated his dad, %s." % [
					GameDB.player_display_name(p), _dad_name(p)])
