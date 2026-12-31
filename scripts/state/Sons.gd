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
	if coach == Departures.YOU and (gs.relations.get(Opinion.player_key(dad), {}) as Dictionary).has("t"):
		return {"how": "", "year": 0, "to": "", "club": "", "view": _old_view(gs, dad)}
	return {}


static func _old_view(gs, dad: String) -> Dictionary:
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
			log.append({"y": int(p.get("draft_year", gs.season_year)), "w": "Before his draft",
					"d": int(part[0]) * Opinion.PER_POINT, "o": int(part[0]), "why": str(part[1])})
	gs.relations[key] = {"t": (start - 50) * Opinion.PER_POINT, "log": log}


## The profile's two reasons.
static func _why_dad(left: Dictionary, name: String) -> String:
	var o := int((left["view"] as Dictionary).get("o", 50))
	return "His dad, %s, %s you" % [name, "trusted" if o >= GRATEFUL else ("thought well of" if o > 50
			else ("didn't trust" if o <= BITTER else "had his doubts about"))]


static func _why_left(left: Dictionary, name: String) -> String:
	match str(left["how"]):
		"delisted":
			return "You delisted his dad, %s, in %d" % [name, left["year"]]
		"traded":
			return "You traded his dad, %s, in %d" % [name, left["year"]]
	return "His dad, %s, finished his career with you" % name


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


## "Tom Brandt won't nominate us as a father-son. He goes into the open draft." "" when he will.
static func no_nomination_line(gs, p: Dictionary) -> String:
	var club := str(p.get("no_nomination", ""))
	if club == "":
		return ""
	return "%s won't nominate %s as a father-son. He goes into the open draft." % [GameDB.player_display_name(p),
			"us" if coach_at(gs, club) == Departures.YOU else GameDB.club_name(club)]


## The draft is done: a son who joined a rival whose coach had his dad carries that as a live mark.
static func drafted(gs, code: String, p: Dictionary) -> void:
	if code == str(gs.my_club) or dad_of(gs, p) == "":
		return
	var left := dad_left(gs, dad_of(gs, p), coach_at(gs, code))
	var gap := start_from(left) - 50
	if gap != 0:
		Opinion.add_raw(gs.relations, Opinion.player_key(str(p["id"])), MARK, float(gap), MARK_FADE, "family",
				"How his coach treated his dad", int(gs.season_year), "National Draft", code)


# ---------------------------------------------------------------------------
# Telling it
# ---------------------------------------------------------------------------
## A reason on his dad's record with his name in it: "You left him out of a final" and "Col Brandt"
## make "You left Col Brandt out of a final". "" for one that never says him.
static func retell(why: String, who: String) -> String:
	if not why.begins_with("You "):
		return ""
	var re := RegEx.create_from_string("\\b(him|his)\\b")
	var m := re.search(why)
	if m == null:
		return ""
	return why.substr(0, m.get_start()) + (who if m.get_string() == "him" else CopyRules.possessive(who)) \
			+ why.substr(m.get_end())


## That reason dated: "You left Col Brandt out of the 2031 Grand Final", "You dropped ... in 2030".
static func _dated(mark: Array, who: String) -> String:
	var said := retell(str(mark[1]), who)
	var when := str(mark[3])
	if when.ends_with("Final"):
		for one in ["a final", "the final", "the Grand Final"]:
			if said.ends_with(" " + one):
				return said.trim_suffix(one) + "the %d %s" % [int(mark[2]), when]
	return "%s in %d" % [said, int(mark[2])]


## The sentence his card opens with: what you did for his dad, or to him. Worded when it is read, so
## "here" is always the club you coach now.
static func did(gs, p: Dictionary) -> String:
	var dad := str((p["son"] as Dictionary)["dad"])
	var start := int((p["son"] as Dictionary)["start"])
	var left := dad_left(gs, dad, Departures.YOU)
	if left.is_empty():
		return ""
	var name := GameDB.player_display_name_by_id(dad, "His dad")
	var view: Dictionary = left["view"]
	var marks: Array = view.get("marks", [])
	var how := str(left["how"])
	var year := int(left["year"])
	if start < 50:
		var bad := marks.filter(func(m): return int(m[0]) < 0)
		var out_verb := "delisted" if how == "delisted" else ("traded" if how == "traded" else "")
		if bad.is_empty():
			if out_verb == "":
				return "%s %s you by the end." % [name, "didn't trust" if int(view.get("o", 50)) <= BITTER else "had his doubts about"]
			return "You %s %s in %d." % [out_verb, name, year]
		var said := _dated(bad[0], name)
		if out_verb == "":
			return said + "."
		return "%s, then %s him%s." % [said, out_verb, "" if int(bad[0][2]) == year else " in %d" % year]
	var stayed := how in ["retired", "medical"]
	var tail := "" if not stayed else (" and finished here" if str(left["club"]) == str(gs.my_club) else " and finished his career with you")
	var flags: Array = view.get("flags", [])
	if not flags.is_empty():
		var won := "the %d flag" % flags[0]
		if flags.size() == 2:
			won = "the %d and %d flags" % flags
		elif flags.size() > 2:
			won = "%s flags" % MatchNotes.count_word(flags.size())
		return "%s won %s with you%s." % [name, won, tail]
	var good := marks.filter(func(m): return int(m[0]) > 0)
	if not good.is_empty():
		return _dated(good[0], name) + (", and he finished with you." if stayed else ".")
	if int(view.get("o", 50)) >= GRATEFUL:
		return "%s trusted you%s." % [name, tail]
	return "%s finished %s." % [name, "here" if str(left["club"]) == str(gs.my_club) else "his career with you"] if stayed \
			else "%s thought well of you." % name


## His side of it for the player sheet and the draft: "You delisted Col Brandt in 2031. Tom's
## opinion of you starts at 40, so he won't nominate us as a father-son. He's in the open draft." "" for a son with nothing on you.
static func line(gs, p: Dictionary) -> String:
	if not (p.get("son") is Dictionary) or int((p["son"] as Dictionary)["start"]) == 50:
		return ""
	var out := "%s %s opinion of you starts at %d" % [did(gs, p),
			CopyRules.possessive(GameDB.player_display_name(p).get_slice(" ", 0)), int((p["son"] as Dictionary)["start"])]
	var club := str(p.get("no_nomination", ""))
	if club == "":
		return out + "."
	return "%s, so he won't nominate %s as a father-son. He's in the open draft." % [out,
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
	out["son_came"] = "You've just drafted his son." if fresh else "His son is on our list."
	return out


## Each week: a bitter son on your list who has come to trust you makes the news, once.
static func week(gs) -> void:
	for p in gs.my_list:
		if p.get("son") is Dictionary and int((p["son"] as Dictionary)["start"]) <= BITTER \
				and not (p["son"] as Dictionary).has("won") \
				and Opinion.coach_opinion(gs.relations, Opinion.player_key(str(p["id"])), true) >= GRATEFUL:
			(p["son"] as Dictionary)["won"] = int(gs.season_year)
			gs.add_news("club", "%s came here with every reason not to trust you. He does now." % GameDB.player_display_name(p))
